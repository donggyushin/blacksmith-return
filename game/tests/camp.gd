extends "res://tests/ferry.gd"
## 나루터에서 보내는 하룻밤의 시험. 해가 지고 오크들이 떠나는 데서부터 아침에 동쪽 끝으로 나갈 때까지, 방향키와 Q 만 눌러 지나갑니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=ferry --camp --camp=stew [--shots=폴더]
## 다 지나가면 CAMP OK, 어긋나면 CAMP FAIL. 도중에 껐다 켜는 것은 tests/save.gd(--part=night)가, 앞의 놀이에서 이어지는 것은 tests/journey.gd 가 봅니다.
##   --camp=fire        그 대목부터(stew, fire, talk, watch, morning. talk 는 더운물을 다 마신 뒤부터).
##   --order=elf,reed,priest   모닥불에서 말을 거는 차례.
##   --orders           모닥불의 대목만, 말을 거는 여섯 가지 차례로 되풀이합니다.
##   --stop             시작한 대목이 끝나면 멈춥니다. 대목마다 나눠 동시에 찍어 볼 때 씁니다.
##   --every=0.1        촘촘히 찍음. --beat=farewell 을 더하면 그 대목에서만(대목은 camp.gd 의 part).
##   --read=0.6         말마다 읽는 시간(초).

const FOUR := ["boss", "axe", "club", "runt"]
const TIRED := 41.0        # 자기 전에 이만큼 지쳐 있습니다. 푹 자면 가득 찹니다

## 다른 시험이 손만 빌려 쓸 때 켭니다. 제 차례의 시험은 하지 않습니다.
var lent := false
var _order: Array[String] = ["elf", "priest", "reed"]
var _orders := false
var _stop := false


func _init() -> void:
	_read = 0.5      # 말마다 읽는 시간. ferry.gd 의 것을 함께 씁니다


func _ready() -> void:
	if lent:
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--order="):
			_order.assign(arg.trim_prefix("--order=").split(","))
		elif arg.begins_with("--read="):
			_read = float(arg.trim_prefix("--read="))
		elif arg == "--orders":
			_orders = true
		elif arg == "--stop":
			_stop = true
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		elif arg.begins_with("--beat="):
			_beat = arg.trim_prefix("--beat=")
	await _frames(1)
	world._bot = null      # 사람과 똑같이 키 입력으로 움직입니다
	if not await _wait_for("야영이 시작된다", func() -> bool: return world.ferry.camp.part != "", 3.0):
		return
	if _orders:
		_every_order()
	else:
		_pass_night()


func _process(delta: float) -> void:
	if not is_instance_valid(world) or not world.is_inside_tree():
		return
	for text: String in world.speech.showing():
		if not _heard.has(text):
			_heard.append(text)
	if lent:
		return
	_clock += delta
	if _every > 0.0 and _clock >= _next and _beat in ["", world.ferry.camp.part]:
		_next = _clock + _every
		_shoot("t%06.2f" % _clock)


## 지금의 대목부터 끝까지.
func _pass_night() -> void:
	var from := _clock
	while true:
		var here := world.ferry.camp.part
		if not await pass_part():
			return
		if here == "gone":
			print("하룻밤 %.0f초" % (_clock - from))
			_end("OK")
			return
		if _stop:
			await _frames(60)
			_shoot("next")
			await _frames(3)
			_end("OK %s 까지" % here)
			return


## 지금의 대목 하나를 끝까지 지나갑니다.
func pass_part() -> bool:
	var here := world.ferry.camp.part
	var ways := {"farewell": _see_off, "fire": _by_the_fire, "watch": _keep_watch, "morning": _wake_up, "gone": _walk_out}
	if not ways.has(here):
		return _end("FAIL 모르는 대목 '%s'" % here)
	if not await ways[here].call():
		return false
	return here == "gone" or world.ferry.camp.part != here or _end("FAIL %s 이 끝나지 않음" % here)


## 셋에게 말을 거는 여섯 가지 차례. 한 번 할 때마다 멈춤 화면의 "처음부터"로 되돌립니다. 되돌아온 밤은 처음과 같아야 합니다.
func _every_order() -> void:
	_read = 0.05
	for first: String in ["reed", "priest", "elf"]:
		for second: String in ["reed", "priest", "elf"]:
			if first == second:
				continue
			_order = [first, second, ["reed", "priest", "elf"].filter(func(id: String) -> bool: return id != first and id != second)[0]]
			if not await _by_the_fire():
				return
			print("%s: 다 이야기하고 잠들었습니다" % [_order])
			_heard.clear()
			world.menu.restart.emit()
			await _frames(2)
			var camp := world.ferry.camp
			if camp.part != "fire" or not camp.met.is_empty() or camp.awake().size() != 3:
				_end("FAIL 처음부터 다시 한 밤이 처음과 다름(%s, %s, 앉은 사람 %s)" % [camp.part, camp.met, camp.awake()])
				return
	_end("OK")


# --- 대목마다 ---

## 오크들을 보내고, 자고 가기로 할 때까지.
func _see_off() -> bool:
	var ferry := world.ferry
	var rules: Dictionary = world._data.ferry.camp
	var cliff: Dictionary = rules.farewell.cliff
	var from := _clock
	var seen := ""
	var tags := [Names.tag("elf"), Names.tag("priest")]      # 이름을 나누기 전
	var gone := {}      # 떠난 오크 → 그때 나오던 말
	while ferry.camp.part == "farewell" and _clock - from < 100.0:
		await _frames(1)
		for id: String in FOUR:
			if not gone.has(id) and not ferry.folk[id].visible:
				gone[id] = seen
		var now := world.speech.showing()
		if now.is_empty() or now[0] == seen:
			continue
		seen = now[0]
		await _frames(int(_read * 60.0))
		_shoot("line")
		if not world.speech.in_frame():
			return _end("FAIL 말풍선이 화면을 벗어남 %s" % seen)
		if seen == rules.farewell.talk[4][1]:
			for id: String in cliff:
				var one: Traveler = ferry.folk[id]
				if one.position.distance_to(Fight._point(cliff[id])) > 4.0 or one.facing.y < 0.9 or one._acting != "salute":
					return _end("FAIL 인사하는데 %s 이 절벽 끝에서 이쪽을 보고 주먹을 들지 않음 %s %s" % [id, one.position, one._acting])
	for line: Array in rules.farewell.talk + rules.stay.talk:
		if not _heard.has(line[1]):
			return _end("FAIL 작별에서 하지 않은 말 %s" % line[1])
	for id: String in FOUR:
		if not gone.has(id):
			return _end("FAIL %s 이 걸어서 떠나지 않고 어둠 속에서 사라짐" % id)
	if tags != [Names.WHO.elf.role, Names.WHO.priest.role] or not Names.known("elf") or not Names.known("priest"):
		return _end("FAIL 이름을 나누기 전후의 이름표가 다름 %s → %s, %s" % [tags, Names.tag("elf"), Names.tag("priest")])
	print("작별과 천막 치기 %.0f초" % (_clock - from))
	return true


## 모닥불 둘레의 셋과 정해진 차례로 이야기하고, 잠자리에 듭니다.
func _by_the_fire() -> bool:
	var ferry := world.ferry
	var camp := ferry.camp
	var rules: Dictionary = world._data.ferry.camp
	var from := _clock
	if not camp.tea and not await _drink():
		return false
	if not await _free("모닥불 둘레에서 움직일 수 있다"):
		return false
	_shoot("fire")
	if not _gone_orcs() or not _night("night_lullaby"):
		return false
	if not _orders and not lent and camp.met.is_empty() and (not await _bare() or not await _leash()):
		return false
	for id: String in _order:
		if camp.met.has(id):
			continue
		if not _orders and not await _no_bed():
			return false
		if not await _talk_to(id, rules.sits[id].talk):
			return false
		if not camp.met.has(id):
			return _end("FAIL %s 와 이야기한 것이 적히지 않음" % id)
	if not await _wait_for("리드와 성직자가 잠자리에 든다", func() -> bool: return camp.awake() == ["elf"] and not ferry.folk.reed.visible and not ferry.folk.priest.visible, 14.0):
		return false
	_shoot("abed")
	if not await _go_to(Fight._point(rules.beds.hero), func() -> bool: return ferry.target.get("do", "") == "sleep"):
		return false
	await _frames(10)
	_shoot("tent")
	world.hero.hp = TIRED
	await _tap(KEY_Q, false)
	print("모닥불 둘레 %.0f초" % (_clock - from))
	return await _wait_for("깊은 밤이 된다", func() -> bool: return camp.part == "watch", 6.0)


## 밤이 열리면 넷이 더운물을 나눠 마시며 이야기합니다. 모루의 컵은 놀라는 동안에만 엎어져 있고, 끝나면 도로 서 있습니다.
func _drink() -> bool:
	var camp := world.ferry.camp
	var spilt: Array = []      # 컵이 엎어져 있는 동안의 말
	if not await _read_out("더운물을 마시며", world._data.ferry.camp.tea.talk, "tea", func() -> void: if camp._cups.spilt.visible: spilt.append(world.dialog.showing())):
		return false
	if spilt.is_empty() or camp._cups.spilt.visible or not camp._cups.hero.visible:
		return _end("FAIL 모루가 컵을 엎지르지 않았거나 그대로 엎어져 있음")
	return await _wait_for("더운물을 다 마시고 셋이 제자리에 앉는다", func() -> bool: return camp.tea and camp.awake().size() == 3, 4.0)


## 셋과 다 이야기하기 전에는 천막 앞에 서도 잘 수 없습니다.
func _no_bed() -> bool:
	if not await _go_to(Fight._point(world._data.ferry.camp.beds.hero)):
		return false
	await _tap(KEY_Q, false)
	return true if world.ferry.target.get("do", "") != "sleep" and world.ferry.camp.part == "fire" else _end("FAIL 셋과 다 이야기하기 전에 잘 수 있음 %s" % [world.ferry.camp.met])


## 밤에는 무기를 내려놓고 쉽니다. 바꿔 드는 키를 눌러도 맨손입니다.
func _bare() -> bool:
	await _tap(KEY_A, false)
	await _frames(20)
	await _tap(KEY_Q, false)
	await _frames(10)
	return true if world.hero.held == "" and world.hero.figure.who == "hero_bare" and not world.over else _end("FAIL 밤인데 무기를 들었음 '%s' %s" % [world.hero.held, world.hero.figure.who])


## 모닥불의 빛이 닿는 데를 벗어나려 하면 한마디 듣고 멈춥니다.
func _leash() -> bool:
	var rules: Dictionary = world._data.ferry.camp
	var edge: float = rules.yard[2]
	if not await _go_to(Vector2(edge - 120.0, 1330)):
		return false
	_hold(KEY_RIGHT, true)
	await _frames(100)
	_let_go()
	if world.hero.position.x > edge + 1.0 or not _heard.has(rules.leash.fire[1]):
		return _end("FAIL 밤에 불빛 밖으로 나갈 수 있거나 말리지 않음 %s %s" % [world.hero.position, _heard.slice(-2)])
	_shoot("leash")
	return true


func _keep_watch() -> bool:
	var camp := world.ferry.camp
	var rules: Dictionary = world._data.ferry.camp
	var from := _clock
	if not _heard.has(rules.watch.wake[1]):      # 이 대목에 껐다 켠 판은 이미 들었습니다
		if not await _hears(rules.watch.snore, 9.0):
			return false
		await _frames(20)
		_shoot("snore")
		if not await _hears(rules.watch.wake[1], 6.0):
			return false
		await _frames(20)
		_shoot("wake")
	if not await _free("깬 뒤에 움직일 수 있다") or not _gone_orcs() or not _night("night_lullaby"):
		return false
	_shoot("deep")
	if camp.awake() != ["elf"]:
		return _end("FAIL 깊은 밤에 깨어 있는 사람이 엘프뿐이 아님 %s" % [camp.awake()])
	if not await _talk_to("elf", rules.watch.talk, true):
		return false
	await _frames(150)
	_shoot("valley")
	await _frames(120)
	_shoot("valley")
	print("깊은 밤 %.0f초" % (_clock - from))
	return await _wait_for("아침이 온다", func() -> bool: return camp.part == "morning", 12.0)


func _wake_up() -> bool:
	var camp := world.ferry.camp
	var rules: Dictionary = world._data.ferry.camp
	var from := _clock
	var seen := ""
	while camp.part == "morning" and _clock - from < 40.0:
		await _frames(1)
		var now := world.speech.showing()
		if not now.is_empty() and now[0] != seen:
			seen = now[0]
			await _frames(int(_read * 60.0))
			_shoot("morning")
	await _frames(30)
	_shoot("set_out")
	for line: Array in rules.morning.talk:
		if not _heard.has(line[1]):
			return _end("FAIL 아침에 하지 않은 말 %s" % line[1])
	return true


## 셋을 따라 동쪽 끝까지 걸어가 맵을 떠납니다.
func _walk_out() -> bool:
	if not await _free("아침에 움직일 수 있다") or not _gone_orcs():
		return false
	var hero := world.hero
	var ferry := world.ferry
	if hero.hp < Rules.HERO.hp or hero.held != ferry.camp._arms or hero.held == "" or not ferry.camp._gear.is_empty() or world.vista.night > 0.0 or Sound.music_id != world._data.music[0]:
		return _end("FAIL 아침인데 지쳤거나(%s), 무기를 되찾지 못했거나('%s', 자기 전 '%s'), 천막이나 밤이 남아 있음(곡 %s)" % [hero.hp, hero.held, ferry.camp._arms, Sound.music_id])
	if not await _go_to(Vector2(5700, 1320)):
		return false
	_shoot("road")
	if not await _go_to(Vector2(6060, 1290)):
		return false
	_shoot("ahead")
	if not ferry.folk.reed.following:
		return _end("FAIL 길목에서 기다리던 리드가 따라오지 않음 %s" % ferry.folk.reed.position)
	if not await _go_to(Vector2(6300, 1270), func() -> bool: return world.passage.busy, 20.0):
		return false
	if ferry.folk.elf.visible and ferry.folk.elf.idle():
		return _end("FAIL 앞서 간 엘프가 동쪽 끝에 멈춰 서 있음 %s" % ferry.folk.elf.position)
	_shoot("leave")
	var to_town := func(exit: Dictionary) -> bool: return exit.to == "village" and Rules.span(hero.position - Fight._point(exit.at)) < exit.near
	return world._data.exits.any(to_town) or _end("FAIL 동쪽 끝의 길이 마을로 이어지지 않음")


# --- 거들기 ---

## 그 사람에게 걸어가 말을 걸고, 대화 창의 말을 끝까지 읽습니다.
func _talk_to(id: String, lines: Array, last := false) -> bool:
	var ferry := world.ferry
	var one: Traveler = ferry.folk[id]
	if not await _go_to(one.position, func() -> bool: return ferry.target == {"do": "talk", "who": id}):
		return false
	await _frames(12)
	_shoot("call_" + id)
	await _tap(KEY_Q, false)
	if not await _read_out("%s 와" % id, lines, "talk_" + id):
		return false
	return last or (await _free("%s 와 이야기한 뒤 움직일 수 있다" % id) and _folded())


## 대화 창의 말을 끝까지 읽습니다. 표의 말과 차례까지 같아야 합니다. watch 는 말마다 살펴볼 것입니다.
func _read_out(what: String, lines: Array, tag: String, watch := Callable()) -> bool:
	var said: Array = []
	var from := _clock
	while said.size() < lines.size() and _clock - from < 120.0:
		await _frames(1)
		if world.dialog.open and not world.dialog.passed and world.dialog.full():
			said.append(world.dialog.showing())
			if watch.is_valid():
				watch.call()
			await _frames(int(_read * 60.0))
			_shoot(tag)
			await _tap(KEY_Q, false)
	return said == lines.map(func(line: Array) -> String: return line[1]) or _end("FAIL %s 나눈 말이 다름 %s" % [what, said])


## 펴 본 지도는 이야기가 끝나기 전에 접혀 있어야 합니다.
func _folded() -> bool:
	return true if not world.plan.map.visible else _end("FAIL 이야기가 끝났는데 지도가 펴져 있음")


func _free(what: String) -> bool:
	return await _wait_for(what, func() -> bool: return not world.over and world.hud.visible and world.hero.staged == "", 9.0)


## 밤의 모습. 천막 셋이 서 있고, 골짜기에 불이 켜지고, 밤의 곡이 흐릅니다.
func _night(tune: String) -> bool:
	var gear := world.ferry.camp._gear
	if world.vista.night < 1.0 or world.breeze.night < 1.0 or Sound.music_id != tune or not ["tent_a", "tent_b", "tent_c"].all(func(id: String) -> bool: return gear.has(id) and gear[id].visible):
		return _end("FAIL 밤의 모습이 아님(골짜기 %.1f, 곡 %s, 물건 %s)" % [world.vista.night, Sound.music_id, gear.keys()])
	return true


## 오크 넷과 슬라임이 정말 떠났는지.
func _gone_orcs() -> bool:
	for id: String in FOUR:
		if world.ferry.folk[id].visible:
			return _end("FAIL %s 이 아직 남아 있음 %s" % [id, world.ferry.folk[id].position])
	return true if not world.ferry.pet.visible else _end("FAIL 슬라임이 아직 남아 있음")


## 촘촘히 찍을 때는 빨리 적히는 jpg 로 둡니다.
func _shoot(label: String) -> void:
	if _shots == "":
		return
	var index := _count
	_count += 1
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if _every > 0.0:
		image.save_jpg(_shots.path_join("%04d_%s.jpg" % [index, label]), 0.92)
	else:
		image.save_png(_shots.path_join("%04d_%s.png" % [index, label]))


func _end(text: String) -> bool:
	_let_go()
	print("CAMP %s" % text)
	get_tree().quit(0 if text.begins_with("OK") else 1)
	return false
