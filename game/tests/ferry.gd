extends Node
## 하늘 나룻배의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=ferry --ferry [--shots=폴더]
## 1. 모든 태우는 방법을 게임의 판정(Ferry.danger, refuses)으로 훑습니다: 슬라임 없이는 끝까지 갈 수 없고, 있으면 되는 차례가 하나뿐인지.
## 2. 사람처럼 방향키와 Q 만 눌러 끝까지 풉니다. 잘못 태우는 네 가지(이쪽 1:4, 이쪽 2:3, 배 1:2, 저쪽 2:4)를 먼저 해 보고, 되는 차례로 건넙니다.
## 끝까지 가면 FERRY OK(누른 횟수와 걸린 시간), 어긋나면 FERRY FAIL.
##   --only=solve  잘못 태우는 것 없이 되는 차례로만.
##   --only=hunt   슬라임 몰기만 되풀이해 걸리는 시간을 잽니다(--tries=30). --naive 는 돌아가서 몰 줄 모르고 곧장 쫓아가기만 하는 사람입니다.
##   --every=0.5   촘촘히 찍음.

const STEP := 12.0         # 가려는 자리에 이만큼 가까우면 다 온 것으로 봅니다

var world: Fight
var _shots := ""
var _every := 0.0
var _only := ""
var _tries := 20
var _naive := false
var _clock := 0.0
var _next := 0.0
var _count := 0
var _pressed := 0
var _heard: Array[String] = []
var _spent: Array[String] = []      # 대목마다 누른 횟수와 걸린 시간
var _down: Array[Key] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg.begins_with("--tries="):
			_tries = int(arg.trim_prefix("--tries="))
		elif arg == "--naive":
			_naive = true
	await _frames(1)
	world._bot = null      # 사람과 똑같이 키 입력으로 움직입니다
	if _only != "hunt" and not _every_way():
		return
	if _only == "hunt":
		await _hunts()
	else:
		await _play()


func _process(delta: float) -> void:
	_clock += delta
	for text: String in world.speech.showing():
		if _heard.is_empty() or _heard[-1] != text:
			_heard.append(text)
	if _every > 0.0 and _clock >= _next:
		_next = _clock + _every
		_shoot("t%05.1f" % _clock)


# --- 1. 모든 방법 ---

func _every_way() -> bool:
	var rules: Dictionary = world._data.ferry
	var sides: Dictionary = world.ferry.sides
	var everyone := sides.keys().filter(func(id: String) -> bool: return id != "slime")
	for with_slime: bool in [false, true]:
		var won: Array = []
		var tally: Array = []      # 배마다 [태울 수 있는 방법, 되는 방법]
		_search(everyone, [], [], rules, sides, with_slime, won, tally)
		var ways := won.map(func(way: Array) -> String: return " → ".join(way.map(func(crew: Array) -> String: return "·".join(crew))))
		print("%s: 끝까지 가는 차례 %d가지 %s, 배마다 [태우는 방법, 되는 방법] %s" % ["슬라임이 있으면" if with_slime else "슬라임이 없으면", won.size(), ways, tally])
		if won.size() != (1 if with_slime else 0):
			return _end("FAIL 되는 차례가 %d가지" % won.size())
		if with_slime and won[0].map(func(crew: Array) -> Array: return crew.duplicate()) != [["dad", "mom", "bro"], ["reed", "elf", "priest"], ["kid", "hero", "slime"]]:
			return _end("FAIL 되는 차례가 다름 %s" % [won[0]])
	return true


## near 의 사람들을 태워 보내는 모든 방법을 끝까지 따라갑니다. 막힌 곳에서 남은 사람이 정원보다 적으면 거기서 끝입니다.
func _search(near: Array, far: Array, way: Array, rules: Dictionary, sides: Dictionary, with_slime: bool, won: Array, tally: Array) -> void:
	if near.is_empty() or (near.size() == 1 and near[0] == "slime"):
		won.append(way)
		return
	var here := near.duplicate()
	if with_slime and near.size() < int(rules.seats):      # 슬라임은 딱 하나가 모자랄 때 잡아 옵니다
		here.append("slime")
	for crew: Array in _choose(here, int(rules.seats)):
		if crew.any(func(id: String) -> bool: return id != "slime" and Ferry.refuses(id, here, rules, sides)):
			continue
		while tally.size() <= way.size():
			tally.append([0, 0])
		tally[way.size()][0] += 1
		var stay := here.filter(func(id: String) -> bool: return not crew.has(id))
		if Ferry.danger(stay, crew, far, sides) == "":
			tally[way.size()][1] += 1
			_search(stay, far + crew, way + [crew], rules, sides, with_slime, won, tally)


func _choose(from: Array, many: int) -> Array:
	if many == 0:
		return [[]]
	var out: Array = []
	for i in from.size() - many + 1:
		for rest: Array in _choose(from.slice(i + 1), many - 1):
			out.append([from[i]] + rest)
	return out


# --- 2. 사람처럼 풀기 ---

func _play() -> void:
	var ferry := world.ferry
	if ferry.beat != "arrive":
		return _end("FAIL 처음 마디가 %s" % ferry.beat)
	_shoot("arrive")
	if not await _go_to(Fight._point(world._data.ferry.meet.stand), func() -> bool: return ferry.beat != "arrive"):
		return
	var lines: Array = []
	while ferry.beat == "meet":
		await _frames(1)
		if world.dialog.open and not world.dialog.passed and world.dialog.full():
			lines.append(world.dialog.showing())
			_shoot("meet")
			await _tap(KEY_Q, false)
	if lines != world._data.ferry.meet.talk.map(func(line: Array) -> String: return line[1]):
		return _end("FAIL 만남의 대화가 다름 %s" % [lines])
	await _frames(40)
	_shoot("ready")
	_pressed = 0
	var from := _clock
	if _only != "solve":
		# 아직 아무도 없는 배에 주인공이 먼저 타려 하면
		await _stand_by_edge()
		await _tap(KEY_Q)
		if not await _hears(world._data.ferry.say.steer[1]):
			return
		_shoot("steer")
		for wrong: Array in [[["reed", "elf", "priest"], "near", [1, 4]], [["reed", "elf", "dad"], "near", [2, 3]], [["elf", "dad", "mom"], "boat", [1, 2]]]:
			if not await _fail_with(wrong[0], wrong[1], wrong[2]):
				return
		if not await _hears(world._data.ferry.hints[0][2][3]):      # 세 번째 실수에 리드가 귀띔합니다
			return
		# 뛰어오르는 사람을 도로 내리게 해도 물가로 돌아옵니다
		if not await _call("elf") or not await _wait_for("엘프가 뛰어오른다", ferry.folk.elf.airborne, 4.0):
			return
		ferry.target = {"do": "off", "who": "elf"}
		ferry.press()
		if not await _wait_for("엘프가 제자리로 돌아온다", func() -> bool: return ferry.crew.is_empty() and ferry.folk.elf.position.distance_to(ferry.folk.elf.home) < 2.0, 6.0) \
				or ferry.boat.lit.any(func(on: bool) -> bool: return on):
			return
		# 첫 배에 막내를 태우면 뛰어내려 돌아옵니다
		if not await _refused():
			return
	if not await _cross(["dad", "mom", "bro"]):
		return
	if not await _wait_for("막내가 제가 먼저 탄다", func() -> bool: return ferry.crew == ["kid"] and ferry.folk.kid.aboard, 6.0):
		return
	_shoot("kid_first")
	if _only != "solve":
		if not await _fail_with(["reed", "elf"], "far", [2, 4]):
			return
		if not await _wait_for("막내가 또 먼저 탄다", func() -> bool: return ferry.crew == ["kid"] and ferry.folk.kid.aboard, 6.0):
			return
	await _stand_by_edge()
	await _tap(KEY_Q)
	if not ferry.crew.is_empty():
		return _end("FAIL 막내가 내리지 않음 %s" % [ferry.crew])
	if not await _cross(["reed", "elf", "priest"]):
		return
	await _frames(150)
	_shoot("settled")
	if not await _wait_for("배가 돌아온다", func() -> bool: return ferry._docked, 6.0):
		return
	await _stand_by_edge()
	await _tap(KEY_Q)
	if not await _wait_for("둘만 탄다", func() -> bool: return ferry.boat.lit == [true, true, false] or ferry.boat.lit == [true, true], 5.0):
		return
	await _frames(100)
	_shoot("short")
	if not await _wait_for("슬라임을 쫓기 시작한다", func() -> bool: return ferry.beat == "chase", 20.0):
		return
	_shoot("chase")
	var began := _clock
	if not await _herd():
		return
	var hunted := _clock - began
	if not await _wait_for("막내와 슬라임이 탄다", func() -> bool: return ferry.beat == "last" and ferry.crew.size() == 2, 15.0, func() -> void:
		_go_edge()
		if ferry.beat == "last" and ferry.crew.size() < 2 and not ferry.target.is_empty():
			_end("FAIL 막내가 타기 전에 할 일이 보임 %s" % ferry.target)):
		return
	_shoot("slime_aboard")
	await _stand_by_edge()
	await _tap(KEY_Q)
	if not await _wait_for("마지막 배가 뜬다", func() -> bool: return ferry.boat.lit.all(func(on: bool) -> bool: return on), 6.0):
		return
	await _frames(70)
	_shoot("last")
	if not await _wait_for("모두 건넌다", func() -> bool: return ferry.beat == "over", 12.0):
		return
	var crossed := _clock
	var seen := ""
	while ferry.beat == "over" and _clock - crossed < 60.0:
		await _frames(1)
		var now := world.speech.showing()
		if not now.is_empty() and now[0] != seen:
			seen = now[0]
			await _frames(30)
			_shoot("feast")
	if ferry.beat != "free" or world.over:
		return _end("FAIL 반전이 끝나지 않음(마디 %s)" % ferry.beat)
	for line: Array in world._data.ferry.feast.talk:
		if not _heard.has(line[1]):
			return _end("FAIL 반전에서 하지 않은 말 %s" % line[1])
	await _frames(60)
	_shoot("done")
	# 끝난 뒤에는 돌아다닐 수 있고, 오른쪽 끝으로 나갑니다
	var stood := world.hero.position
	_hold(KEY_RIGHT, true)
	await _frames(40)
	_let_go()
	if world.hero.position.x < stood.x + 80.0:
		return _end("FAIL 끝난 뒤에 걷지 못함 %s → %s" % [stood, world.hero.position])
	print("대목마다 ", " / ".join(_spent))
	print("누른 횟수 %d, 만남 뒤 다 건널 때까지 %.0f초(슬라임 몰기 %.0f초), 스튜 장면 %.0f초" % [_pressed, crossed - from, hunted, _clock - crossed])
	_end("OK")


## 태워 보냈다가 where 에서 number 로 밀려 되돌아오는지.
func _fail_with(crew: Array, where: String, number: Array) -> bool:
	var ferry := world.ferry
	var before := ferry.crew.duplicate()
	var from := [_pressed, _clock]
	if not await _fill(crew):
		return false
	await _cast()
	if not await _wait_for("%s 에서 밀린다" % where, func() -> bool: return not ferry.clash.is_empty(), 6.0):
		return false
	if ferry.clash.at != where or [ferry.clash.us, ferry.clash.orc] != number:
		_end("FAIL %s 을 태웠는데 %s" % [crew, ferry.clash])
		return false
	await _frames(35)
	_shoot("danger_" + where)
	await _frames(75)
	_shoot("scream_" + where)
	if not await _wait_for("되돌아온다", func() -> bool: return ferry.beat == "load" and ferry.folk.values().all(func(one: Traveler) -> bool: return one.following or one.idle() or one.aboard), 20.0):
		return false
	_shoot("back")
	_note("%s %d:%d 로 밀림" % [where, number[0], number[1]], from)
	if not ferry.far.size() == ferry.trip * 3 or not ferry.crew.all(func(id: String) -> bool: return id == "kid"):
		_end("FAIL 되돌아온 뒤의 자리가 다름 %s %s (전에는 %s)" % [ferry.crew, ferry.far, before])
		return false
	return true


func _refused() -> bool:
	var ferry := world.ferry
	var kid: Traveler = ferry.folk.kid
	await _go_to(Vector2(720, 440))
	if not await _wait_for("막내가 곁에 온다", func() -> bool: return ferry.target.get("who", "") == "kid", 3.0):
		return false
	await _tap(KEY_Q)
	if not await _wait_for("막내가 배에 오른다", func() -> bool: return not kid.following and kid.position.distance_to(ferry.boat.seat(0)) < 30.0, 4.0):
		return false
	_shoot("refuse")
	if not await _wait_for("막내가 돌아온다", func() -> bool: return kid.following and ferry.crew.is_empty(), 4.0):
		return false
	return await _hears(world._data.ferry.say.clingy[1])


## 되는 배를 태워 건네 보냅니다.
func _cross(crew: Array) -> bool:
	var ferry := world.ferry
	var from := [_pressed, _clock]
	if not await _fill(crew):
		return false
	_shoot("full")
	await _cast()
	await _frames(130)
	_shoot("sail")
	if not await _wait_for("건너간다", func() -> bool: return ferry.beat == "load", 9.0):
		return false
	if ferry.far.slice(-3) != crew:
		_end("FAIL 건너간 사람이 다름 %s" % [ferry.far])
		return false
	_note("%s 건넘" % "·".join(crew), from)
	return true


func _note(what: String, from: Array) -> void:
	_spent.append("%s: %d번, %.0f초" % [what, _pressed - from[0], _clock - from[1]])


func _fill(crew: Array) -> bool:
	for id: String in crew:
		if not await _call(id):
			return false
	return await _wait_for("셋이 다 탄다", world.ferry._full, 6.0)


## 그 사람 곁으로 가서 Q 를 눌러 태웁니다.
func _call(id: String) -> bool:
	var ferry := world.ferry
	var one: Traveler = ferry.folk[id]
	if not await _go_to(one.position, func() -> bool: return ferry.target.get("who", "") == id):
		return false
	if ferry.target != {"do": "board", "who": id}:
		_end("FAIL %s 곁인데 할 일이 %s" % [id, ferry.target])
		return false
	if _count < 400:
		await _frames(3)
		_shoot("call_" + id)
	await _tap(KEY_Q)
	if not ferry.crew.has(id):
		_end("FAIL %s 이 타지 않음" % id)
		return false
	return true


func _cast() -> void:
	await _go_to(world.ferry._post.position, func() -> bool: return world.ferry.target.get("do", "") == "cast")
	await _tap(KEY_Q)


func _stand_by_edge() -> void:
	await _go_to(_edge(), func() -> bool: return world.ferry.target.get("do", "") in ["off", "ride", "steer"])


func _edge() -> Vector2:
	return Fight._point(world._data.ferry.near_edge[0]).lerp(Fight._point(world._data.ferry.near_edge[1]), 0.7)


func _go_edge() -> void:
	_steer_to(_edge())


## 슬라임을 막내 쪽으로 몹니다: 막내의 반대쪽으로 돌아가 슬라임에게 다가갑니다.
func _herd() -> bool:
	var ferry := world.ferry
	var trap := Fight._point(world._data.ferry.slime.trap)
	var left := 60.0
	while ferry.beat == "chase" and left > 0.0:
		var slime := ferry.slime.position
		var behind := slime + (slime - trap).normalized() * 120.0
		var hero := world.hero.position
		# 뒤로 돌아갔으면 곧장 다가가고, 아니면 멀찍이 돌아갑니다
		_steer_to(slime if _naive or (hero - slime).normalized().dot((slime - trap).normalized()) > 0.72 else world.settle(behind))
		left -= get_process_delta_time()
		await _frames(1)
	_let_go()
	if ferry.beat == "chase":
		_end("FAIL 슬라임을 60초 안에 잡지 못함 %s" % ferry.slime.position)
		return false
	await _frames(28)
	_shoot("caught")
	return true


## 슬라임 몰기만 되풀이해 걸리는 시간을 잽니다.
func _hunts() -> void:
	var ferry := world.ferry
	var times: Array[float] = []
	for i in _tries:
		ferry.reset()
		world.speech.clear()
		world.over = false
		ferry.trip = 2
		world.hero.position = Fight._point(world._data.ferry.post) + Vector2(-46, 12)
		ferry.folk.kid.following = false
		ferry.folk.kid.put(Fight._point(world._data.ferry.slime.trap))
		ferry.folk.kid.held = "lid"
		ferry.slime.state = "flee"
		ferry.beat = "chase"
		var from := _clock
		if not await _herd():
			return
		times.append(_clock - from)
		await _frames(20)
	times.sort()
	print("슬라임 몰기 %d번: 가운데 %.1f초, 가장 짧게 %.1f초, 가장 길게 %.1f초 %s" % [_tries, times[times.size() / 2], times[0], times[-1], times.map(func(t: float) -> int: return roundi(t))])
	_end("OK" if times[-1] < 45.0 else "FAIL 너무 오래 걸림")


# --- 손과 눈 ---

func _go_to(at: Vector2, there := Callable()) -> bool:
	var left := 12.0
	var road: Array[Vector2] = world.way_to(world.hero.position, at)
	while left > 0.0:
		if (there.is_valid() and there.call()) or (not there.is_valid() and world.hero.position.distance_to(at) < STEP):
			_let_go()
			await _frames(2)
			return true
		while road.size() > 1 and world.hero.position.distance_to(road[0]) < STEP:
			road.pop_front()
		_steer_to(road[0])
		left -= get_process_delta_time()
		await _frames(1)
	_let_go()
	_end("FAIL %s 까지 가지 못함(지금 %s, 마디 %s, 할 일 %s)" % [at, world.hero.position, world.ferry.beat, world.ferry.target])
	return false


## 방향키 네 개만으로 at 쪽으로 걷습니다.
func _steer_to(at: Vector2) -> void:
	var way := at - world.hero.position
	var dead := 6.0
	_hold(KEY_LEFT, way.x < -dead)
	_hold(KEY_RIGHT, way.x > dead)
	_hold(KEY_UP, way.y < -dead)
	_hold(KEY_DOWN, way.y > dead)


func _hold(code: Key, on: bool) -> void:
	if on == _down.has(code):
		return
	if on:
		_down.append(code)
	else:
		_down.erase(code)
	_send(code, on)


func _let_go() -> void:
	for code: Key in _down.duplicate():
		_hold(code, false)


func _tap(code: Key, counted := true) -> void:
	_let_go()
	if counted:
		_pressed += 1
	_send(code, true)
	await _frames(3)
	_send(code, false)
	await _frames(2)


func _send(code: Key, on: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = on
	Input.parse_input_event(event)


func _hears(text: String) -> bool:
	return await _wait_for("\"%s\" 하고 말한다" % text, func() -> bool: return world.speech.showing().has(text), 4.0)


func _wait_for(what: String, done: Callable, sec: float, meanwhile := Callable()) -> bool:
	while sec > 0.0:
		if done.call():
			_let_go()
			return true
		if meanwhile.is_valid():
			await meanwhile.call()
		sec -= get_process_delta_time()
		await _frames(1)
	_let_go()
	_end("FAIL %s 를 기다렸으나 아님(마디 %s, 배 %s, 등불 %s, 저쪽 %s, 마지막 말 %s)" % [what, world.ferry.beat, world.ferry.crew, world.ferry.boat.lit, world.ferry.far, _heard.slice(-3)])
	return false


func _frames(many: int) -> void:
	for i in many:
		await get_tree().process_frame


func _shoot(label: String) -> void:
	if _shots == "":
		return
	var index := _count
	_count += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join("%03d_%s.png" % [index, label]))


func _end(text: String) -> bool:
	print("FERRY " + text)
	get_tree().quit(0 if text.begins_with("OK") else 1)
	return false
