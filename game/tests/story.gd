extends Node
## 이야기 쇼츠(tools/promo/story.py)의 장면을 찍습니다. 게임의 연출을 그대로 틀거나, 사람을 자리에 세우고 때맞춰 움직이게 합니다.
## promo.gd 가 --story=<json> 을 보면 이것에 맡깁니다. 무엇을 찍을지는 모두 그 json 에 있고, 표는 tools/promo/story.py 에만 적습니다. 때는 모두 장면이 열린 뒤의 초입니다.
##   eye    카메라가 볼 자리 [[초, x, y, 잇는 법], ...]. 자리는 정수로 맞추고 크기는 늘 1 입니다. 다가가고 물러나는 것은 story.py 가 찍은 장을 오려서 합니다
##   acts   [[초, "식"], ...]. 식은 Godot 의 Expression 이고, NAMES 에 적은 이름과 이 파일의 함수(put, stand, look, sit, hide, ...)를 부를 수 있습니다
##   every  매 장마다 부르는 식
##   tell   표로 움직이는 맵(첫 마을과 여관. world/town.gd)의 장면을 때맞춰 틉니다 [[초, [줄, ...]], ...]. 줄은 게임의 표와 같은 모양이고(tools/promo/town.py 가 맵 json 에서 꺼냄), 말하는 줄에는 다섯째 칸에 머무는 초를 적습니다.
##          말할 때마다 기록에 "STORY say <초> <말>" 이 남습니다. 저절로 시작하는 장면은 그칩니다
##   track  eye 대신, 사람들을 따라가는 카메라 [[이름, ...], 옆으로, 아래로]. 그 사람들의 가운데에서 그만큼 떨어진 자리를 봅니다. 찍은 장마다의 정확한 자리는 eye.json 에 적어 story.py 가 읽습니다
##   bot    싸움을 시험 봇에게 맡깁니다 [시험의 이름(chief, flail), 그때부터]
##   play   플레이 쇼츠의 싸움(play.gd. 칸은 그 파일의 첫머리). 장마다의 모습과 소리를 trace.json 에 적습니다. --trace=<파일> 을 주면 찍지 않고 그것만 적습니다(tools/promo/play.sh)
##   seed   싸움의 운. 적지 않으면 7 입니다
##   press  대화 창의 말을 넘기는 때 [초, ...]. 비우면 넘기지 않습니다
##   read   press 대신, 대화 창의 말마다 머무는 초 [첫 말, 둘째 말, ...]. 앞의 말이 늦어져도 어긋나지 않습니다
##   walk   주인공이 걸어갈 자리 [[초, x, y], ...]
##   skip, sec  저장하지 않는 앞부분과, 끝나는 때
## 화면 틀, 안내, 이름표, 검은 띠, 대화 창, 말풍선, 배경음악은 감춥니다(show 에 적은 것은 남김). 효과음은 --write-movie 가 녹음합니다.

const NAMES := ["world", "hero", "ferry", "camp", "folk", "reed", "ending", "Sound", "town", "stage", "party"]

var world: Fight
var _plan := {}
var _time := 0.0
var _frame := 0
var _folder := ""
var _saving: Array[int] = []
var _pressed := 0
var _said := ""
var _read := 0             # read 의 몇째 말까지 넘겼는지와, 지금 말이 나온 때
var _said_at := 0.0
var _heard: Array[String] = []
var _beat := ""           # 게임의 연출이 지금 어느 마디인지. 바뀔 때마다 기록에 적어, 자를 자리를 찾습니다
var _held := {}            # hold_frame 으로 붙잡아 둔 [사람, 동작, 장]
var _exact := Vector2.ZERO # 이 장의 카메라가 정수로 맞추기 전에 보던 자리
var _eyes: Array = []
var _bot: Node
var _lean := Vector2.ZERO  # 제자리에서 이쪽을 겨눕니다(slam)
var _lap := 0.0            # 이어지는 망치질의 한 바퀴(hammering). 0 이면 치지 않습니다
var _blow := 0.0           # 큰 망치가 다음에 닿을 때
var _tapped := false       # 그 앞의 작은 망치를 짚었는지
var _hand: Node            # 플레이 쇼츠의 싸움을 맡은 손(play.gd)
var _trace := ""           # 장마다의 모습을 적을 파일


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000            # 게임이 카메라를 옮긴 뒤에 제자리로 돌려놓습니다
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--story="):
			_plan = JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--story=")))
		elif arg.begins_with("--trace="):
			_trace = arg.trim_prefix("--trace=")
		elif arg.begins_with("--frames="):
			_folder = arg.trim_prefix("--frames=")
			RenderingServer.frame_post_draw.connect(_save)
			ProjectSettings.set_setting("rendering/textures/webp_compression/compression_method", 0)
			ProjectSettings.set_setting("rendering/textures/webp_compression/lossless_compression_factor", 0.0)
	assert(not _plan.is_empty(), "--story 의 json 을 읽지 못했습니다")
	seed(int(_plan.get("seed", 7)))
	if _plan.has("play"):
		for way in 15:      # 창이 있을 때만 알갱이를 미리 그려 보며(rehearsal.gd) 난수를 하나씩 뽑습니다. 그러면 창 없이 해 본 판과 싸움이 달라지므로, 그려 본 것으로 칩니다
			Rehearsal._made["%d-%d/grain" % [way / 3, way % 3]] = null
		Rehearsal._made["/grain"] = null
		_hand = load("res://tests/play.gd").new()
		_hand.set("world", world)
		_hand.set("plan", _plan.play)
		add_child(_hand)
		if _trace == "":
			_trace = _folder + "/trace.json"
	for act: Array in _plan.get("first", []):      # 맵이 자리를 잡기 전에 할 일
		_run(act[1])


## 찍은 장을 무손실 WebP 로 저장합니다(promo.gd 의 것과 같음). 앞의 skip 초는 저장하지 않습니다.
func _save() -> void:
	if _time < float(_plan.get("skip", 0.0)) or _time <= 0.0:
		return
	var shot := get_viewport().get_texture().get_image()
	var path := "%s/f%05d.webp" % [_folder, _frame]
	_eyes.append([_exact.x, _exact.y])
	_saving.append(WorkerThreadPool.add_task(func() -> void: shot.save_webp(path), true))
	var glass: Image = _hand.call("glass") if _hand else null
	if glass:
		var beside := "%s/h%05d.webp" % [_folder, _frame]
		_saving.append(WorkerThreadPool.add_task(func() -> void: glass.save_webp(beside), true))
	if _frame == 0:
		print("STORY first %.4f" % _time)
	_frame += 1
	while _saving.size() > 16:
		WorkerThreadPool.wait_for_task_completion(_saving.pop_front())


func _exit_tree() -> void:
	for task in _saving:
		WorkerThreadPool.wait_for_task_completion(task)
	if _folder != "":
		FileAccess.open(_folder + "/eye.json", FileAccess.WRITE).store_string(JSON.stringify(_eyes))
	if _hand:
		_hand.call("write", _trace)


func think(dt: float) -> Vector2:
	if _time == 0.0:
		Sound.music("")
		for card: String in Coach.CARDS:      # 안내는 모두 이미 본 것으로 칩니다. 처음 보는 예고에서 시간이 느려지지 않습니다
			world.coach.done[card] = true
	_time += dt
	if _hand and _folder != "":      # 저장하지 않는 앞부분은 그리지 않고 달려갑니다
		RenderingServer.render_loop_enabled = _time > float(_plan.get("skip", 0.0)) - 0.2
	if _time > float(_plan.sec):
		get_tree().quit()
	while not _plan.get("acts", []).is_empty() and _plan.acts[0][0] <= _time:
		_run(_plan.acts.pop_front()[1])
	while not _plan.get("tell", []).is_empty() and _plan.tell[0][0] <= _time:
		tell(_plan.tell.pop_front()[1])
	for code: String in _plan.get("every", []):
		_run(code)
	if _lap > 0.0:
		_keep_time()
	var press: Array = _plan.get("press", [])
	if _pressed < press.size() and press[_pressed] <= _time and world.dialog.open and not world.dialog.passed:
		_pressed += 1
		world.dialog.press()
		world.dialog.press()
	if world.dialog.showing() != _said:
		_said = world.dialog.showing()
		_said_at = _time
		print("STORY say %.3f %s" % [_time, _said])
	var read: Array = _plan.get("read", [])
	if _read < read.size() and world.dialog.open and not world.dialog.passed and _time - _said_at >= read[_read]:
		_read += 1
		world.dialog.press()
		world.dialog.press()
	for word: String in world.speech.showing():      # 말풍선의 말은 감추지만, 언제 하는지는 적습니다
		if not _heard.has(word):
			_heard.append(word)
			print("STORY say %.3f %s" % [_time, word])
	var beat: String = "%s %s %s %s %s %s" % [world.ending.beat, world.grasp.beat, world.comeback.beat, world.lockup.beat, world.drama.beat, world.drama.moment]
	if beat != _beat:
		_beat = beat
		print("STORY beat %.3f %s" % [_time, beat])
	if _hand:
		return _hand.call("think", dt, _time)
	if _plan.has("bot") and _time >= float(_plan.bot[1]):
		return _duel(dt)
	if _lean != Vector2.ZERO:
		return _lean * 0.01
	var at := _along(_plan.get("walk", []))
	if at == Vector2.INF:
		return Vector2.ZERO
	var way := at - world.hero.position
	return way.normalized() * minf(way.length() / 40.0, 1.0) if way.length() > 6.0 else Vector2.ZERO


## 화면에는 땅과 사람과 빛만 남깁니다.
func _process(_dt: float) -> void:
	var show: Array = _plan.get("show", [])
	var tune: AudioStreamPlayer = Sound.get("_music")
	if tune != null and not show.has("music"):
		tune.stream_paused = true
	if _hand and _time > 0.0:
		_hand.call("note", _time)
	world.hud.visible = show.has("hud") or _plan.get("play", {}).get("hud", false)
	world.coach.visible = false
	world.dialog._face.modulate.a = 1.0 if show.has("dialog") else 0.0
	world.dialog._stand.modulate.a = world.dialog._face.modulate.a      # 초상화도 함께
	for bar: ColorRect in world.cinema._bars:
		bar.visible = false
	world.speech.visible = show.has("speech")
	world.kiln.tally.visible = show.has("tally")      # 숯가마의, 되찾은 칼의 셈
	for layer: CanvasItem in world.ending._cuts.values() + [world.ending._sparkle, world.ending._white, world.ending._title, world.ending._again, world.ending._black]:
		layer.visible = false           # 일러스트와 어둠은 story.py 가 얹습니다
	if world.ferry != null and world.ferry.panel != null:
		world.ferry.panel.visible = show.has("panel")
	if _in_town():
		world.town.panel.visible = false
		world.town.ledger.visible = show.has("ledger")
		world.town.glass.visible = show.has("glass")
		for id: String in ["bar", "shop"]:      # 박자의 막대와 가게의 나무판
			if world.town.stage.get(id) is CanvasLayer:
				world.town.stage.get(id).visible = show.has(id)
	if not show.has("clear"):      # 나무 뒤를 지나갈 때 나무가 비치지 않게 합니다. 놀 때는 필요하지만 영상에서는 어색합니다
		for prop: Prop in world.props:
			if prop.hides(world.hero.position):
				prop.fade(false, 100.0)
	for id: String in _held:
		var one: Array = _held[id]
		one[0].set("hold", one[1])
	var eye := _along(_plan.get("eye", []))
	if _plan.has("track"):
		eye = Vector2.ZERO
		for id: String in _plan.track[0]:
			eye += (_person(id) as Node2D).position / _plan.track[0].size()
		eye += Vector2(_plan.track[1], _plan.track[2])
	if eye == Vector2.INF:
		return
	_exact = eye
	eye = eye.round()
	world.ferry.set("_gaze", eye)
	world.ending.look = eye
	world.ending.zoom = 1.0
	world._camera.position = eye
	world._camera.zoom = Vector2.ONE
	world._camera.offset = world._camera.offset.round() if show.has("shake") else Vector2.ZERO


## 표의 자리들 사이에서 지금의 자리. 잇는 법은 뒤의 점에 적습니다: soft(기본. 서서히 떠나 서서히 멎음), line(고르게), cut(그때 바로 옮김). story.py 의 along 과 같은 계산입니다.
func _along(keys: Array) -> Vector2:
	if keys.is_empty() or _time < keys[0][0] and keys.size() > 1 and keys[0].size() > 3 and keys[0][3] == "wait":
		return Vector2.INF
	var was: Array = keys[0]
	for key: Array in keys:
		if key[0] > _time:
			var how: String = key[3] if key.size() > 3 else "soft"
			var k: float = clampf((_time - was[0]) / maxf(key[0] - was[0], 0.0001), 0.0, 1.0)
			if how == "cut":
				k = 0.0
			elif how == "soft":
				k = k * k * (3.0 - 2.0 * k)
			return Vector2(was[1], was[2]).lerp(Vector2(key[1], key[2]), k) if _time >= was[0] else Vector2(was[1], was[2])
		was = key
	return Vector2(was[1], was[2])


func _run(code: String) -> void:
	var expression := Expression.new()
	if expression.parse(code, NAMES) != OK:
		printerr("STORY 식을 읽지 못했습니다: ", code, "  ", expression.get_error_text())
		return
	expression.execute([world, world.hero, world.ferry, world.ferry.camp, _folk(), _person("reed"), world.ending, Sound, world.town, world.town.stage, world.party], self)
	if expression.has_execute_failed():
		printerr("STORY 식이 실패했습니다: ", code, "  ", expression.get_error_text())


func _person(id: String) -> Object:
	match id:
		"hero":
			return world.hero
		"chief":
			return world.chief()
		"captive":
			return world.lockup.captive
	if world.party.on():      # 넷이 함께 걷는 맵. 걷는 동안에는 동료가, 장면에서는 연기하는 사람이 그 사람입니다
		return world.town.who(id)
	return _folk().get(id, world.guest)


## 이 맵이 표로 움직이는지(첫 마을, 여관).
func _in_town() -> bool:
	return world.town != null and not world.town.folk.is_empty()


func _folk() -> Dictionary:
	return world.town.folk if _in_town() else world.ferry.folk


## 우두머리와의 싸움을 시험 봇의 솜씨로 합니다. 주인공은 쓰러지지 않습니다.
func _duel(dt: float) -> Vector2:
	if _bot == null:
		_bot = load("res://tests/%s.gd" % _plan.bot[0]).new()
		_bot.set("world", world)
	world.hero.hp = Rules.HERO.hp
	var boss := world.chief()
	if boss == null or not boss.alive() or not world.fighting or world.over:
		return Vector2.ZERO
	_bot.set("_tap", _bot.get("_tap") - dt)
	return _bot.call("_play", boss)


# --- 첫 마을 ---

## 줄들을 차례로 틉니다(tell). 대화 창은 열지 않고, 말은 story.py 가 자막으로 얹습니다. 빈 목록이면 저절로 시작하던 장면을 그치고 사람들을 그 자리에 세워 두기만 합니다.
func tell(lines: Array) -> void:
	var town := world.town
	town._run += 1
	var run: int = town._run
	town._quiet()
	town.playing = "film"      # 장면이 나오는 중으로 쳐야 주인공이 표대로 걷습니다
	town._partner = ""
	town._before = ""
	town._turned.clear()
	town._cast.assign([])
	for line: Variant in lines:
		if line is Array and not town._cast.has(line[0]):
			town._cast.append(line[0])
	world.over = true
	world.hero.enter("idle")
	world.ending.walk = Vector2.ZERO
	for id: String in town.folk:
		if town._walks(id):      # 함께 걷던 동료를 연기하는 사람으로 바꿔 세웁니다
			town._trade(id, false)
	for one: Traveler in town.folk.values():
		one.halt()
		one.following = false
	for line: Variant in lines:
		if line is Dictionary:
			if not await town.happen(line, run):
				return
			continue
		if line.size() > 2 and not await town.happen(line[2], run):
			return
		town._attend(line[0], line[3] if line.size() > 3 else "")
		print("STORY say %.3f %s" % [_time, line[1]])
		if not await town.wait(line[4] if line.size() > 4 else Speech.reading(line[1]), run, true):
			return
	print("STORY told %.3f" % _time)


## 저절로 흐르던 움직임(Tween)을 모두 그칩니다. 연출이 천천히 다가가는 그림을 한자리에 붙잡아 두고 찍을 때 씁니다(다락방의 밤).
func still() -> void:
	for one: Tween in get_tree().get_processed_tweens():
		one.kill()


## 밤의 대장간에서 두 사람이 망치를 주고받고 리드가 풀무를 밟습니다. 큰 망치는 first 초부터 lap 초마다, 작은 망치는 그 반 박 앞에 닿으므로 곡의 박에 맞출 수 있습니다. burn 은 화덕의 불입니다.
func hammering(first := 1.0, lap := 1.2, burn := 1.2) -> void:
	var stage = world.town.stage
	stage._line_up()
	stage._to_bellows()
	stage.forge.lay(true)
	stage.forge.burn(burn)
	stage.mode = "listen"      # 게임의 박자는 쉬게 합니다
	stage._raise = true
	_lap = lap
	_blow = first
	stage._tap_next = stage._t + maxf(first - lap * 0.5 - _time, 0.0)


func _keep_time() -> void:
	var stage = world.town.stage
	if not _tapped and _time >= _blow - _lap * 0.5 - 0.001:
		_tapped = true
		stage._tap()
		stage._tap_next = stage._t + _lap
	if _time >= _blow - 0.001:
		_tapped = false
		_blow += _lap
		stage._strike(false)


# --- 들꽃 고개 ---

## 네 장면(world/unsheathe.gd 의 flower, honey, draw, won) 가운데 하나의 앞에 넷을 세웁니다. 그 앞의 일은 다 한 것으로 칩니다. honey 와 won 은 곧바로, flower 와 draw 는 주인공이 싸움터로 걸어 들어가면(walk) 시작합니다.
func before(beat: String, at: Vector2, way := Vector2.RIGHT) -> void:
	var index: int = ["flower", "honey", "draw", "won"].find(beat)
	world.restart()
	for i in 3:
		await get_tree().process_frame
	for weapon: String in ["sword", "great"]:
		world.hero.own(weapon)
	world.hero.cool()
	world.remarks.skip()
	if index >= 1:
		world._seen[0] = true
		if index >= 2:
			world.drama._mark("honey")
		if index >= 3:
			world._seen[1] = true
		world.begin(1 if index < 3 else 2, true)
		world._calm = 0.0
	stand(world.hero, at, way)
	world.party.gather()


# --- 식에서 부르는 함수 ---

## one 의 property 를 바꿉니다. Expression 에는 대입이 없습니다.
func put(one: Object, property: String, value: Variant) -> void:
	one.set(property, value)


## one 을 at 에 세우고 way 를 보게 합니다. 주인공에게도 씁니다.
func stand(one: Object, at: Vector2, way := Vector2.DOWN) -> void:
	if one is Traveler:
		one.put(at)
	else:
		one.position = at
	one.visible = true
	one.facing = way.normalized()


## one 이 정해 준 점들을 차례로 밟고 갑니다. calm 이면 달리지 않고 걷습니다.
func tread(one: Traveler, points: Array, speed: float, calm := true) -> void:
	var road: Array[Vector2] = []
	road.assign(points)
	one.motion = ""
	one.gentle = calm
	one.tread(road, speed)


## one 이 그 자리(또는 그 사람)를 봅니다.
func look(one: Node2D, at: Variant) -> void:
	one.facing = ((at.position if at is Node2D else at) - one.position).normalized()


func hide(one: Object) -> void:
	one.visible = false


## 진행 중이던 게임의 연출을 거기서 멈춥니다. 뒤는 acts 가 이어 갑니다.
func freeze_story() -> void:
	world.ferry.set("_run", world.ferry.get("_run") + 1)
	world.over = true
	world.dialog.close()
	world.speech.clear()


## 말풍선 없이, 게임의 소리를 냅니다.
func play(id: String, db := 0.0) -> void:
	Sound.play(id, db, 0.0)


## 그 사람의 동작을 그 장에 붙잡아 둡니다(frame 이 음수면 풂).
func hold_frame(one: Object, frame: int) -> void:
	_held[str(one.get_instance_id())] = [one, frame]
	one.set("hold", frame)


## 어두워진 막을 걷습니다.
func bright(camp: Object) -> void:
	if camp.get("_veil"):
		camp.get("_veil").kill()
	camp.get("_black").color.a = 0.0


## 나루터에서 오크들과 맞서는 장면을 from 번째 말부터 봅니다. spots 는 그때 서 있을 자리(맵 json 의 clash)입니다.
func stand_off(from: int, spots: Array) -> void:
	var parley = world.ferry.get("parley")
	var clash: Dictionary = world._data.ferry.clash
	for spot: String in spots:
		for id: String in clash[spot]:
			if id == "hero":
				world.hero.position = Fight._point(clash[spot][id])
			else:
				stand(world.ferry.folk[id], Fight._point(clash[spot][id]), Vector2.RIGHT if parley.ORCS.has(id) else Vector2.LEFT)
	world.ferry.folk.runt.held = "catch"
	clash.talk = clash.talk.slice(from)
	parley._storm()
	parley._sun_to(parley.TENSE, 0.01)
	if spots.has("line"):
		parley._line_up(clash.line, 260.0, 200.0)


## ids 를 배의 뱃머리 쪽부터 앉히고 등불을 켭니다. "" 는 빈자리이고, "hero" 는 주인공 대신 앉는 그림입니다.
func embark(ids: Array) -> void:
	var ferry = world.ferry
	for i in ids.size():
		ferry.boat.light(i, true)
		if ids[i] == "":
			continue
		var one: Traveler = ferry._double if ids[i] == "hero" else ferry.folk[ids[i]]
		if ids[i] == "hero":
			one.figure.who = world.hero.figure.who
			one.visible = true
			world.hero.visible = false
		one.seat = i
		one.aboard = true
		ferry.seats[i] = ids[i]


## 나루터의 해를 그만큼(0 낮, 1 밤) 기울입니다. sec 초에 걸쳐 거기까지 갑니다(0 이면 곧바로).
func sink(sun: float, sec := 0.0) -> void:
	var camp = world.ferry.camp
	camp.set("_sun_to", sun)
	if sec == 0.0:
		camp.set("_sun", sun - 0.001)
	else:
		create_tween().tween_property(camp, "_sun", sun, sec)


## 이 맵의 적을 모두 치우고, 싸움을 다 이긴 것으로 칩니다. 걷다가 저절로 나누는 말도 끕니다(자막은 story.py 가 얹음).
func clear_foes() -> void:
	for foe: Bandit in world.foes.duplicate():
		world.remove(foe)
	world.fight = world._data.fights.size()
	world.remarks.skip()


## 지금 싸움의 적을 그대로 둔 채 보이지만 않게 합니다. 바닥의 시야도 감춥니다.
func veil_foes() -> void:
	for foe: Bandit in world.foes:
		foe.visible = false
	world._marks.visible = false


## 졸개를 모두 물리친 것으로 치고, 다음 싸움(우두머리)이 나타나는 장면을 엽니다.
func beat_foes() -> void:
	for foe: Bandit in world.foes.duplicate():
		world.remove(foe)
	world.fighting = true


## 장면의 표(맵 json 의 싸움)에서 그 칸을 바꿉니다. 장면이 시작되기 전에 부릅니다.
func rewrite(fight: int, scene: String, key: String, value: Variant) -> void:
	world._data.fights[fight][scene][key] = value


## 숯가마의 세 싸움을 다 이긴 것으로 치고, 항복한 졸개들이 줄지어 앉는 장면을 엽니다(--map=kiln --fight=2). home 이면 그 장면도 끝난 것으로 치고, 꾸러미를 안고 산등성이 길을 내려가는 데부터입니다.
func win_kiln(home := false) -> void:
	world.save._win()
	if home:
		world.kiln._mark()


## 우두머리와 바로 맞붙습니다. 앞의 장면은 이미 본 것으로 칩니다. heat 는 대검의 열입니다.
func square_off(boss_at: Vector2, hero_at: Vector2, heat := 0.4) -> void:
	var boss := world.chief()
	world._seen[world.fight] = true
	world.fighting = true
	boss.awake = true
	boss.position = boss_at
	boss.set("_pause", 0.5)
	stand(world.hero, hero_at, boss_at - hero_at)
	world.hero.heat = heat


## 이 싸움의 적들과 곧바로 싸웁니다. 앞의 장면과 대화는 건너뜁니다. spots 를 적으면 이 싸움의 적 대신 그들을 불러 세웁니다 [[이름, x, y, 체력], ...]. 체력은 적지 않으면 본디의 것입니다.
func brawl(hero_at: Vector2, way: Vector2, heat := 0.4, spots := []) -> void:
	world._seen[world.fight] = true
	stand(world.hero, hero_at, way)
	world.hero.heat = heat
	if not spots.is_empty():
		world._data.fights = world._data.fights.slice(0, world.fight + 1)      # 다 쓰러뜨려도 다음 싸움으로 넘어가지 않습니다
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)
		for spot: Array in spots:
			var foe := world.join(spot[0], Vector2(spot[1], spot[2]))
			foe.hp = spot[3] if spot.size() > 3 else foe.hp
	for foe: Bandit in world.foes:
		foe.seated = false
		foe.awake = true
		look(foe, world.hero)
	world.fighting = true


## 슬라임들을 불러 세웁니다 [[x, y, 색, 크기], ...]. more 가 아니면 있던 적을 먼저 치웁니다. calm 이면 알아차리지 못한 채 그 자리에 앉아 숨만 쉽니다.
## hp 를 적으면 체력을 그만큼으로 둡니다(10 이면 칼 한 번에 갈라짐).
func slimes(spots: Array, calm := false, hp := 0.0, more := false) -> void:
	if not more:
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)
	world.fighting = true
	for spot: Array in spots:
		var one := world.join("slime", Vector2(spot[0], spot[1]), {"color": spot[2], "size": spot[3] if spot.size() > 3 else "big"}) as WildSlime
		one.awake = not calm
		look(one, world.hero)
		one.set("_wait", 1e6 if calm else randf_range(0.0, 0.5))
		if hp > 0.0:
			one.hp = hp


## 슬라임들이 rest 초보다 오래 쉬지 않고 튀게 합니다(every 에 적음).
func hurry(rest := 0.05) -> void:
	for foe: Bandit in world.foes:
		if foe is WildSlime and foe.awake:
			foe.set("_wait", minf(foe.get("_wait"), rest))


## 넷째 단을 곧바로 칩니다.
func slam(way: Vector2) -> void:
	blow(4, way)


## nth 째 단(1~4)을 곧바로 칩니다.
func blow(nth: int, way: Vector2) -> void:
	_lean = way
	world.hero.stage = nth - 2
	world.hero._grace = 1.0 if nth > 1 else 0.0
	world.hero.facing = way.normalized()
	world.hero.press("attack")


## 싸움의 붉은 예고를 감춥니다. 바닥의 금은 남깁니다.
func veil_marks() -> void:
	world._marks.self_modulate.a = 0.0
