extends Node
## 동굴 첫 방의 잠입 시험. 여러 판을 이어서 합니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --sneak [--shots=폴더]
## 산에서 굴로 들어가기 → 뒤로 지나가기 → 시야를 스치기 → 기습 → 오래 머물러 들키고, 쓰러졌다가, 다시 들켜 싸워 이기기.
## 끝까지 가면 SNEAK OK, 어긋나면 SNEAK FAIL.

var world: Fight
var _shots := ""
var _time := 0.0
var _all := 0.0
var _next := 0.0
var _tap := 0.0
var _part := "enter"
var _path: Array[Vector2] = []
var _peak := 0.0
var _saw := 0.0

static var _came := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func _start(part: String, path: Array[Vector2]) -> void:
	print("시험 ", part, " %.1f" % _all)
	_part = part
	_path = path
	_time = 0.0
	_peak = 0.0
	_saw = 0.0
	world.restart()


func think(dt: float) -> Vector2:
	var hero := world.hero
	_time += dt
	_all += dt
	_tap -= dt
	if _shots != "" and _all > _next:
		_next = _all + (0.12 if _part in ["ambush", "seen", "again"] else 0.5)
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%s_%05d.jpg" % [_part, int(_all * 100.0)]), 0.92)
	if _time > 25.0:
		return _end("FAIL %s 에서 멈춤 %s" % [_part, hero.position], 1)
	var foe: Bandit = world.foes[0] if not world.foes.is_empty() else null
	if foe:
		_peak = maxf(_peak, foe.noticed)
		if foe.sneaky and not foe.awake and world.sees(foe, hero.position):
			_saw += dt
	match _part:
		"enter":
			if not _came and world.map_size.x > 3000.0:
				_came = true
				for other: Bandit in world.foes:
					other.hp = 0.0
				world.fighting = true
				hero.position = Vector2(1580, 520)
				hero.hp = 61.0
				hero.bag.add("potion", 4)
				_path = [Vector2(1560, 400)]
			elif _came and world.map_size.x < 3000.0:
				if hero.hp != 61.0 or hero.bag.count("potion") != Items.START.potion + 4:
					return _end("FAIL 굴로 들어오며 짐이 달라짐", 1)
				_start("pass", [Vector2(625, 1080), Vector2(900, 960), Vector2(1100, 945), Vector2(1205, 830), Vector2(1240, 720), Vector2(1370, 480), Vector2(1395, 210)])
		"pass":
			if _path.is_empty():
				if world.fighting or foe == null or foe.awake or _peak > 0.0:
					return _end("FAIL 뒤로 지나갔는데 들킴", 1)
				_start("graze", [Vector2(625, 1080), Vector2(570, 800), Vector2(590, 650), Vector2(660, 600), Vector2(580, 650)])
		"graze":
			if _path.is_empty():
				if world.fighting or _peak <= 0.0 or _peak >= 1.0:
					return _end("FAIL 시야를 스쳤는데 noticed 가 %.2f" % _peak, 1)
				_start("ambush", [Vector2(625, 1080), Vector2(770, 960), Vector2(770, 800)])
		"ambush":
			if _path.is_empty() and _tap <= 0.0 and foe and foe.alive():
				_tap = 9.0
				hero.press("attack")
			if world.fighting:
				return _end("FAIL 기습했는데 싸움이 됨", 1)
			if world.foes.is_empty():
				if world.fight != 1:
					return _end("FAIL 기습한 뒤 방이 끝나지 않음", 1)
				_tap = 0.0
				_start("seen", [Vector2(625, 1080), Vector2(900, 900), Vector2(970, 720), Vector2(800, 640)])
		"seen":
			if world.fighting:
				if _saw < Rules.SIGHT.notice - 0.05 or _saw > Rules.SIGHT.notice + 0.35:
					return _end("FAIL 시야에 %.2f초 있다가 들킴" % _saw, 1)
				if _tap <= 0.0:
					_tap = 1.2
				elif _tap < 0.1 and hero.alive():
					hero.safe = 0.0
					hero.take(999.0, Vector2.DOWN)
					_part = "again"
					_time = 0.0
			elif world.deaths > 0:
				return _end("FAIL 쓰러진 뒤가 이상함", 1)
		"again":
			if not hero.alive():
				_path = [Vector2(625, 1080), Vector2(900, 900), Vector2(970, 720), Vector2(800, 640)]
				return Vector2.ZERO
			if world.fight == 1 and not world.fighting:
				return _end("OK time=%.1f hp=%d" % [_all, hero.hp], 0)
			if world.fighting and foe and foe.can_be_hit():
				var to := foe.position - hero.position
				if Rules.span(to) < 110.0:
					if _tap <= 0.0:
						_tap = 0.15
						hero.press("attack")
					return to.normalized() * 0.01
				return to.normalized()
	if _path.is_empty():
		return Vector2.ZERO
	if hero.position.distance_to(_path[0]) < 14.0:
		_path.pop_front()
		return Vector2.ZERO
	return (_path[0] - hero.position).normalized()


func _end(text: String, code: int) -> Vector2:
	print("SNEAK " + text)
	get_tree().quit(code)
	return Vector2.ZERO
