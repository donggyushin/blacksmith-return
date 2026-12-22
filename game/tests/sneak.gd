extends Node
## 동굴의 잠입 시험. 여러 판을 이어서 합니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --sneak [--shots=폴더]
## 산에서 굴로 들어가기 → cave.py 가 찾은 길(ghost)로 들키지 않고 끝까지 가기 → 그냥 뛰면(rush) 들키기 →
## 기습 → 동료가 쓰러지는 것을 본 보초가 같은 무리만 깨우기 → 쓰러졌다가 쉼터에서 다시 하기 → 싸워 이기면 다시 몰래 나아가기.
## 끝까지 가면 SNEAK OK, 어긋나면 SNEAK FAIL.

var world: Fight
var _shots := ""
var _time := 0.0
var _all := 0.0
var _next := 0.0
var _tap := 0.0
var _part := "enter"
var _peak := 0.0

static var _came := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func _start(part: String) -> void:
	print("시험 %s %.1f" % [part, _all])
	_part = part
	_time = 0.0
	_tap = 0.0
	_peak = 0.0
	world.restart()


func think(dt: float) -> Vector2:
	var hero := world.hero
	_all += dt
	_tap -= dt
	if _shots != "" and _all > _next:
		_next = _all + (0.5 if _part == "ghost" else 0.2)
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%s_%05d.jpg" % [_part, int(_all * 100.0)]), 0.92)
	if _time > 60.0:
		return _end("FAIL %s 에서 멈춤 %s" % [_part, hero.position], 1)
	for foe in world.foes:
		_peak = maxf(_peak, foe.noticed)
	var out := _act(hero)
	_time += dt
	return out


func _act(hero: Hero) -> Vector2:
	match _part:
		"enter":
			if not _came and not world._data.has("ghost"):
				_came = true
				for foe: Bandit in world.foes:
					foe.hp = 0.0
				world.fighting = true
				hero.position = Vector2(1580, 520)
				hero.hp = 61.0
				hero.bag.add("potion", 4)
			if not world._data.has("ghost"):
				return (Vector2(1560, 400) - hero.position).normalized()
			if hero.hp != 61.0 or hero.bag.count("potion") != Items.START.potion + 4:
				return _end("FAIL 굴로 들어오며 짐이 달라짐", 1)
			_start("ghost")
		"ghost":
			var out := _follow(world._data.ghost)
			if world.fighting:
				return _end("FAIL 숨어 가는 길에서 들킴 %.1f초 %s" % [_time, hero.position], 1)
			if hero.position.distance_to(Fight._point(world._data.ghost[-1])) < 20.0:
				print("숨어서 끝까지 %.1f초, 가장 많이 찬 눈치 %.2f" % [_time, _peak])
				_start("rush")
			return out
		"rush":
			if world.fighting:
				print("그냥 뛰면 %.1f초에 들킴 %s" % [_time, hero.position])
				_start("ambush")
				hero.position = Fight._point(world._data.fights[0].enemies[1].slice(1, 3)) + Vector2(70, 0)
				hero.facing = Vector2.LEFT
				return Vector2.ZERO
			if hero.position.distance_to(Fight._point(world._data.rush[-1])) < 20.0:
				return _end("FAIL 그냥 뛰어도 들키지 않음", 1)
			return _follow(world._data.rush)
		"ambush":
			if _time < 0.05:
				hero.press("attack")
			if world.fighting:
				return _end("FAIL 아무도 못 본 기습이 싸움이 됨", 1)
			if _time > 0.8:
				if world.foes.any(func(f: Bandit) -> bool: return f.number == 1 and f.alive()):
					return _end("FAIL 기습이 한 번에 끝나지 않음", 1)
				_start("fallen")
				hero.position = Fight._point(world._data.fights[0].enemies[0].slice(1, 3)) + Vector2(70, 0)
				hero.facing = Vector2.LEFT
		"fallen":
			if _time < 0.05:
				hero.press("attack")
			if _time > 1.0:
				if not world.fighting:
					return _end("FAIL 쓰러지는 동료를 보고도 모름", 1)
				if world.foes.any(func(f: Bandit) -> bool: return f.awake and f.group != 0):
					return _end("FAIL 다른 무리까지 깨어남", 1)
				hero.safe = 0.0
				hero.take(999.0, Vector2.DOWN)
				_part = "again"
				_time = 0.0
		"again":
			if not hero.alive():
				_tap = 0.3
				return Vector2.ZERO
			if _tap > 0.2:
				if world.foes.size() != world._data.fights[0].enemies.size() - 1 or hero.position.distance_to(Fight._point(world._data.camps[0])) > 20.0:
					return _end("FAIL 다시 일어난 자리나 남은 보초가 다름 %s %d" % [hero.position, world.foes.size()], 1)
				return Vector2.ZERO
			var foe: Bandit
			for other in world.foes:
				if other.number == 1 and other.alive():
					foe = other
			if foe == null:
				if world.fighting or world.fight != 0:
					return _end("FAIL 한 무리를 이긴 뒤 잠입으로 돌아오지 않음", 1)
				return _end("OK time=%.1f hp=%d" % [_all, hero.hp], 0)
			if not foe.awake:
				hero.position = foe.position + Vector2(-120, 0)
				return Vector2.ZERO
			var to := foe.position - hero.position
			if foe.can_be_hit() and Rules.span(to) < 110.0:
				if _tap <= 0.0:
					_tap = 0.15
					hero.press("attack")
				return to.normalized() * 0.01
			return to.normalized()
	return Vector2.ZERO


## 0.1초에 한 점씩 적힌 길을 그 때에 맞춰 따라갑니다.
func _follow(route: Array) -> Vector2:
	var at := _time * 10.0
	var i := mini(int(at), route.size() - 1)
	var goal := Fight._point(route[i]).lerp(Fight._point(route[mini(i + 1, route.size() - 1)]), at - int(at))
	return ((goal - world.hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)


func _end(text: String, code: int) -> Vector2:
	print("SNEAK " + text)
	get_tree().quit(code)
	return Vector2.ZERO
