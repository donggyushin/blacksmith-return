extends Node
## 감옥에서 눈을 뜨는 장면의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=jail --jail [--shots=폴더]
## 누운 채 어둠이 걷힘 → 대화 창을 눌러 넘김 → 리드가 문을 엶 → 대화가 끝나면 문으로 걸어 나감.
## 끝까지 가면 JAIL OK, 어긋나면 JAIL FAIL.

const MOST := 120.0

var world: Fight
var _shots := ""
var _time := 0.0
var _next := 0.0
var _tap := 0.0
var _said: Array[String] = []
var _shut_at_first := false
var _opened_on := ""
var _blocked := false
var _free := 0.0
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
	var out := Vector2((gap[0] + gap[2]) * 0.5, gap[3] + 90.0)
	if hero.position.y > gap[3] + 40.0:
		if _said.size() != world._data.wake.talk.size():
			return _end("FAIL 말이 %d줄만 나옴" % _said.size(), 1)
		if not _shut_at_first:
			return _end("FAIL 처음에 누워 있지 않았거나 문이 열려 있었음", 1)
		if not _opened_on.begins_with("입도"):
			return _end("FAIL 문이 엉뚱한 때에 열림: %s" % _opened_on, 1)
		return _end("OK %.1f초, 말 %d줄, 문은 \"%s\" 뒤에 열림" % [_time, _said.size(), _opened_on], 0)
	if _free > 9.0:
		return _end("FAIL 열린 문으로 나가지 못함 %s" % hero.position, 1)
	var to := (out if absf(hero.position.x - out.x) < 14.0 else Vector2(out.x, hero.position.y)) - hero.position
	return to.normalized()


func _end(text: String, code: int) -> Vector2:
	print("JAIL " + text)
	get_tree().quit(code)
	return Vector2.ZERO
