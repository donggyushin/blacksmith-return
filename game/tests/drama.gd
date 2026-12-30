extends "res://tests/allies.gd"
## 싸움의 앞뒤에 나오는 장면(scripts/world/drama.gd 를 이어받은 것)을 시험하는 손입니다. 맵마다의 시험이 이어받습니다: unsheathe.gd(들꽃 고개), sack.gd(붉은 안개 숲). 혼자서는 돌지 않습니다.
## 이어받은 쪽은 _ready 에서 _parts, _beats(장면의 차례), _long(장면마다 알맞은 길이, 초), _snaps(마디가 시작되고 몇 초 뒤에 찍는지. 적지 않은 것은 0.4초)를 적고 _play 를 부릅니다. 어느 시험에서나 쓸 수 있는 것:
##   --part=whole,again    그것만 봅니다.   --from=draw    그 장면의 앞에서 시작합니다.   --until=draw    그 장면까지만 합니다.
##   --read=1.2    말마다 읽는 시간(적지 않으면 글자 수만큼. 0 이면 바로 넘김)
##   --shots 와 --every=0.1 을 함께 적으면 장면을 촘촘히 찍습니다. --only=draw 는 그 장면만(fight 는 싸움). 적지 않으면 마디(moment)마다 한 장씩 찍습니다
##   --arm=great    대검으로 합니다.   --set=draw.stab:3170,2210    표의 자리를 바꿔 봅니다

var _beats: Array = []
var _long := {}
var _snaps := {}
var _start := ""
var _until_beat := ""
var _read := -1.0
var _only_beats: PackedStringArray = []
var _rolling := false
var _since := 0.0
var _shot := 0
var _said: Array[String] = []


## 시험을 돌립니다. title 은 끝에 적는 이름입니다.
func _play(title: String) -> void:
	_read_args()
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--from="):
			_start = value
		elif arg.begins_with("--until="):
			_until_beat = value
		elif arg.begins_with("--read="):
			_read = float(value)
		elif arg.begins_with("--only="):
			_only_beats = value.split(",")
		elif arg.begins_with("--every="):
			_rolling = _shots != ""
		elif arg.begins_with("--set="):
			for pair in value.split(";"):
				var spot := pair.get_slice(":", 0)
				var at := pair.get_slice(":", 1).split_floats(",")
				world.drama._rules[spot.get_slice(".", 0)][spot.get_slice(".", 1)] = Array(at)
	for card: String in Coach.CARDS:      # 처음 보는 예고에서 시간이 느려지는 안내를 끕니다
		world.coach.done[card] = true
	if DisplayServer.get_name() == "headless":      # 창이 없으면 화면이 정사각형으로 잡힙니다
		get_window().size = Vector2i(1280, 720)
	await _frames(3)
	for part in _parts:
		await call("_part_" + part)
	print("%s %s" % [title, "OK" if _failed == 0 else "FAIL %d" % _failed])
	get_tree().quit(_failed)


## 촘촘히 찍습니다(--every).
func _process(delta: float) -> void:
	if not _rolling:
		return
	_since += delta
	var beat := world.drama.beat if world.drama.beat != "" else ("fight" if world.fighting else "walk")
	if _since < _every - 0.001 or not (_only_beats.is_empty() or _only_beats.has(beat)):
		return
	_since = 0.0
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join("%04d_%s_%s.png" % [_shot, beat, world.drama.moment]))
	_shot += 1


func _until_near(to: Vector2, sec := 40.0) -> bool:
	var from := world.clock
	while world.hero.position.distance_to(to) > 20.0 and world.clock - from < sec and world.drama.beat == "" and not world.fighting and not world.passage.busy:
		_move = _way(to)
		await _frames(1)
	_move = Vector2.ZERO
	return world.hero.position.distance_to(to) <= 20.0


## 장면이 끝날 때까지, 말마다 읽고 넘깁니다. 걸린 시간을 돌려주고, 나온 말은 _said 에 모읍니다.
func _watch(beat: String, sec := 150.0) -> float:
	var gone := 0.0
	var since := 0.0
	var moment := ""
	var snap := 0.0
	_said.clear()
	while world.drama.beat == beat and gone < sec:
		await _frames(1)
		if world.drama.beat != beat:      # 바로 이어지는 싸움에서 하는 말은 세지 않습니다
			break
		var dt := get_process_delta_time()
		gone += dt
		since += dt
		snap -= dt
		if world.drama.moment != moment:
			moment = world.drama.moment
			snap = _snaps.get(moment, 0.4)
			print("  %5.1f초 %s" % [gone, moment])
		if snap <= 0.0 and snap > -dt and not _rolling and moment != "":
			_shoot("%s_%02d_%s" % [beat, _snaps.keys().find(moment), moment])
		var now: String = world.dialog.showing() if world.dialog.open else ""
		for text: String in world.speech.showing():
			now = text
		if now != "" and (_said.is_empty() or _said[-1] != now):
			_said.append(now)
			since = 0.0
			print("        %5.1f초 「%s」" % [gone, now])
		if world.dialog.open and world.dialog.full() and since > (_read if _read >= 0.0 else Speech.reading(now)):
			world.dialog.press()
			since = 0.0
		elif _read == 0.0 and not world.dialog.open:
			world.drama.press()
	return gone


## 장면의 길이가 알맞은지. 읽는 시간을 따로 적었으면 재지 않습니다.
func _fits(beat: String, sec: float) -> bool:
	return _read >= 0.0 or (sec >= _long[beat][0] and sec <= _long[beat][1])


## 봇이 이 싸움을 끝까지 합니다. 이겼으면 true.
func _win(index: int, sec := 200.0) -> bool:
	var deaths := world.deaths
	var from := world.clock
	_mind = _fight
	while world.fight == index and world.clock - from < sec and world.deaths == deaths:
		await _frames(1)
	_mind = Callable()
	_move = Vector2.ZERO
	print("  싸움 %.1f초, 남은 체력 %d" % [world.clock - from, world.hero.hp])
	return world.fight > index


## 장면이 끝난 뒤에 남아 있으면 안 되는 것들.
func _check_clean(what: String, posing := false) -> void:
	var left: Array[String] = []
	for who: Node2D in [world.hero, _mate("reed"), _mate("elf"), _mate("priest")]:
		if who.get("staged") != "":
			left.append("%s 의 몸짓 %s" % [who.name, who.get("staged")])
		if not (who.get("figure") as Figure).modulate.is_equal_approx(Color.WHITE):
			left.append("%s 의 그늘" % who.name)
	for mate in world.party.mates:
		if mate.figure.position != Vector2.ZERO:
			left.append("%s 의 뜬 발" % mate.id)
	for foe in world.foes:
		if foe is Beast and (foe as Beast).staged != "" and not posing:
			left.append("%s 의 몸짓" % foe.kind)
	for mate in world.party.mates:
		if not mate.following:
			left.append("%s 가 따라오지 않음" % mate.id)
	if world.over or world.drama.beat != "":
		left.append("장면이 닫히지 않음")
	if world.drama._held.visible:
		left.append("머리 위에 든 물건")
	left.append_array(_litter())
	_check("%s 뒤에 남은 것이 없다 %s" % [what, ", ".join(left)], left.is_empty())


## 그 맵의 장면에만 있는 것 가운데, 끝난 뒤에 남아 있으면 안 되는 것들.
func _litter() -> Array[String]:
	return []


## 체력을 다 잃고, 다시 일어설 때까지 기다립니다.
func _fall() -> void:
	var deaths := world.deaths
	world.hero.safe = 0.0
	world.hero.hp = 1.0
	world.hero.take(50.0, Vector2.RIGHT, 0.0)
	await _until(func() -> bool: return world.deaths > deaths, 1.0)
	await _until(func() -> bool: return world.hero.alive() and not world.over and world.foes.all(func(foe: Bandit) -> bool: return foe.alive()), 8.0)
	await _frames(6)
