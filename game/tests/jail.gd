extends Node
## 감옥에서 눈을 뜨는 장면의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=jail --jail [--shots=폴더]
## 누운 채 어둠이 걷힘 → 대화 창을 눌러 넘김 → 리드가 문을 엶 → 대화가 끝나면 문으로 걸어 나감
## → 가방 없이 떠나려다 리드에게 불려 세워짐 → 돌아가 가방을 챙김 → 다시 떠남(리드가 따라옴).
## 끝까지 가면 JAIL OK, 어긋나면 JAIL FAIL.

const MOST := 120.0

var world: Fight
var _shots := ""
var _time := 0.0
var _next := 0.0
var _tap := 0.0
var _said: Array[String] = []
var _tags: Array[String] = []      # 리드의 말에 붙은 이름표
var _shut_at_first := false
var _opened_on := ""
var _blocked := false
var _free := 0.0
var _stage := "bars"
var _route: Array[Vector2] = []
var _since := 0.0
var _asked_gap := 0.0
var _n := 0


func _ready() -> void:
	seed(3)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func think(dt: float) -> Vector2:
	var hero := world.hero
	_time += dt
	_tap -= dt
	_next -= dt
	if _time > MOST:
		return _end("FAIL %s 에서 멈춤 %s, 말 %d줄" % [world.ending.beat, hero.position, _said.size()], 1)
	var line := world.dialog.showing()
	if line != "" and not _said.has(line):
		_said.append(line)
		_next = 0.0 if world.dialog.full() else _next
		if _said.size() == 1:
			_shut_at_first = not world.door_open() and hero.staged == "down"
	var tag := world.dialog.tag()
	if tag not in ["", Names.WHO.hero.name] and not _tags.has(tag):
		_tags.append(tag)
	if world.door_open() and _opened_on == "":
		_opened_on = _said[-1] if _said.size() > 0 else "(말 없음)"
	if _shots != "" and _next <= 0.0 and world.ending._black.modulate.a < 0.95:
		_next = 0.45
		_n += 1
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%03d_%s.jpg" % [_n, world.ending.beat if world.ending.beat != "" else "walk"]), 0.9)
	if world.dialog.open and not world.dialog.passed and _tap <= 0.0:
		_tap = 0.35
		world.dialog.press()
	if world.over or world.ending.beat != "":
		return Vector2.ZERO
	# 대화가 끝났습니다. 먼저 철창을 그대로 뚫고 나갈 수 없는지 보고, 열린 문으로 나갑니다
	_free += dt
	var gap: Array = world._data.door.gap
	if _free < 1.2:
		if hero.position.y > world._data.door.ajar[2]:
			return _end("FAIL 철창을 뚫고 나감 %s" % hero.position, 1)
		_blocked = true
		return Vector2(-0.8, 1.0).normalized()
	_since += dt
	if _since > 16.0:
		return _end("FAIL %s 단계에서 멈춤 %s, 리드 %s" % [_stage, hero.position, world.guest.position], 1)
	var door := Vector2((gap[0] + gap[2]) * 0.5, (gap[1] + gap[3]) * 0.5)
	var pack: Dictionary = world._data.pack
	var edge := Vector2(pack.edge[0], pack.edge[1])
	var out: Array[Vector2] = [door + Vector2(0, -34), door + Vector2(0, 66), Vector2(700, 900), Vector2(390, 920), edge + Vector2(20, 0)]
	match _stage:
		"bars":
			if _said.size() != world._data.wake.talk.size():
				return _end("FAIL 말이 %d줄만 나옴" % _said.size(), 1)
			if _tags != [Names.WHO.reed.role, Names.WHO.reed.name]:      # 이름을 말하기 전에는 하는 일로, 말한 뒤에는 이름으로 나옵니다
				return _end("FAIL 리드의 이름표가 %s" % [_tags], 1)
			if not _shut_at_first:
				return _end("FAIL 처음에 누워 있지 않았거나 문이 열려 있었음", 1)
			if not _opened_on.begins_with("입도"):
				return _end("FAIL 문이 엉뚱한 때에 열림: %s" % _opened_on, 1)
			if world.packed or world.bag_window.visible:
				return _end("FAIL 가방을 챙기기 전인데 가방이 있음", 1)
			Input.action_press("bag")      # 가방이 없으면 가방 창이 열리지 않아야 합니다
			_stage = "locked"
		"locked":
			Input.action_release("bag")
			if world.bag_window.visible:
				return _end("FAIL 가방 없이 가방 창이 열림", 1)
			_start("leave", out)
		"leave":
			if world.speech.showing().has(pack.ask):
				_asked_gap = hero.position.distance_to(world.guest.position)
				if hero.position.distance_to(edge) < pack.edge[2] - 3.0:
					return _end("FAIL 가방 없이 떠날 수 있음 %s" % hero.position, 1)
				if _asked_gap > 260.0:
					return _end("FAIL 리드가 따라오지 않음(떨어진 거리 %d)" % _asked_gap, 1)
				_start("fetch", [Vector2(700, 900), door + Vector2(0, 66), door + Vector2(0, -34), Vector2(pack.at[0], pack.at[1])])
		"fetch":
			if world.packed:
				_start("go", out)
		"go":
			if hero.position.distance_to(edge) < pack.edge[2] - 40.0:
				var gap_now := hero.position.distance_to(world.guest.position)
				if gap_now > 260.0:
					return _end("FAIL 리드가 따라오지 않음(떨어진 거리 %d)" % gap_now, 1)
				return _end("OK %.1f초, 말 %d줄, 문은 \"%s\" 뒤에 열림, 가방 없이는 막히고(리드와 %dpx) 챙긴 뒤에는 지나감(리드와 %dpx)" % [_time, _said.size(), _opened_on, _asked_gap, gap_now], 0)
	while _route.size() > 1 and hero.position.distance_to(_route[0]) < 16.0:
		_route.remove_at(0)
	return (_route[0] - hero.position).normalized() if not _route.is_empty() and hero.position.distance_to(_route[0]) > 4.0 else Vector2.ZERO


func _start(stage: String, route: Array) -> void:
	_stage = stage
	_since = 0.0
	_route.assign(route)


func _end(text: String, code: int) -> Vector2:
	print("JAIL " + text)
	get_tree().quit(code)
	return Vector2.ZERO
