extends Node
## 맨손으로 숨어 가는 새 굴의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=jail --burrow [--shots=폴더]
## 감옥의 서쪽 길로 들어가기 → burrow.py 가 찾은 길(ghost)로 들키지 않고 끝까지 가기(리드는 보초 앞을 앞장서 걸어 먼저 도착)
## → 그냥 뛰면(rush) 들켜서 어귀에서 다시 하기. 끝까지 가면 BURROW OK, 어긋나면 BURROW FAIL.

var world: Fight
var _shots := ""
var _time := 0.0
var _all := 0.0
var _next := 0.0
var _part := "enter"
var _peak := 0.0
var _guest_from := Vector2.ZERO
var _guest_seen := false
var _stuck := 0.0
var _guest_was := Vector2.ZERO

static var _came := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func _start(part: String) -> void:
	print("시험 %s %.1f" % [part, _all])
	_part = part
	_time = 0.0
	_peak = 0.0
	world.restart()


func think(dt: float) -> Vector2:
	_all += dt
	if _shots != "" and _all > _next:
		_next = _all + 0.4
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%s_%05d.jpg" % [_part, int(_all * 100.0)]), 0.92)
	if _time > 38.0:
		return _end("FAIL %s 에서 멈춤 %s, 리드 %s" % [_part, world.hero.position, world.guest.position], 1)
	for foe in world.foes:
		_peak = maxf(_peak, foe.noticed)
	var out := _act(world.hero)
	_time += dt
	return out


func _act(hero: Hero) -> Vector2:
	var burrow: bool = world._data.has("ghost")
	match _part:
		"enter":
			if not burrow:
				if not _came:
					# 눈을 뜨는 장면은 감옥의 시험이 봅니다. 여기서는 가방까지 챙긴 뒤부터 합니다
					_came = true
					world.ending.stop()
					world.over = false
					hero.staged = ""
					world.packed = true
					hero.hp = 61.0
					hero.bag.add("potion", 4)
					hero.position = Vector2(420, 925)
				if _time > 6.0:
					return _end("FAIL 감옥의 서쪽 길에서 나가지 못함 %s" % hero.position, 1)
				return Vector2.LEFT
			if hero.hp != 61.0 or hero.bag.count("potion") != Items.START.potion + 4 or not world.packed:
				return _end("FAIL 굴로 들어오며 짐이 달라짐", 1)
			if hero.figure.who != "hero_bare" or world.guest == null:
				return _end("FAIL 맨손이 아니거나 리드가 없음", 1)
			_start("ghost")
			_guest_from = world.guest.position
			_guest_was = _guest_from
		"ghost":
			var guest := world.guest
			for foe in world.foes:
				if world.sees(foe, guest.position):
					_guest_seen = true
			# 걷는 중인데 나아가지 못하면 무언가에 걸린 것입니다
			_stuck = _stuck + 1.0 / 60.0 if guest._speed > 100.0 and guest.position.distance_to(_guest_was) < 0.5 else 0.0
			_guest_was = guest.position
			if _stuck > 0.6:
				return _end("FAIL 리드가 %s 에서 걸림(다음 자리 %d)" % [guest.position, guest._next], 1)
			if world.over:
				return _end("FAIL 숨어 가는 길에서 들킴 %.1f초 %s" % [_time, hero.position], 1)
			if hero.position.distance_to(Fight._point(world._data.ghost[-1])) < 20.0 and (guest.arrived() or _time > 36.0):
				if not guest.arrived():
					return _end("FAIL 리드가 끝까지 가지 않음 %s(다음 자리 %d)" % [guest.position, guest._next], 1)
				if not _guest_seen:
					return _end("FAIL 리드가 보초의 앞을 지나가지 않음", 1)
				print("숨어서 끝까지 %.1f초, 가장 많이 찬 눈치 %.2f" % [world._data.ghost.size() * 0.1, _peak])
				_start("rush")
			return _follow(world._data.ghost)
		"rush":
			if world.over:
				print("그냥 뛰면 %.1f초에 들킴 %s" % [_time, hero.position])
				_part = "again"
				_time = 0.0
				return Vector2.ZERO
			if hero.position.distance_to(Fight._point(world._data.rush[-1])) < 20.0:
				return _end("FAIL 그냥 뛰어도 들키지 않음", 1)
			return _follow(world._data.rush)
		"again":
			if hero.hp < Rules.HERO.hp and hero.hp != 61.0:
				return _end("FAIL 들킨 뒤에 베임", 1)
			if world.over:
				return Vector2.ZERO if _time < 5.0 else _end("FAIL 들킨 뒤에 다시 시작하지 않음", 1)
			var start := Fight._point(world._data.fights[0].retry)
			if hero.position.distance_to(start) > 20.0 or world.guest.position.distance_to(_guest_from) > 40.0 or world.foes.any(func(f: Bandit) -> bool: return f.awake):
				return _end("FAIL 다시 할 때 처음 모습이 아님 %s 리드 %s" % [hero.position, world.guest.position], 1)
			if hero.bag.count("potion") != Items.START.potion + 4:
				return _end("FAIL 다시 할 때 짐이 달라짐", 1)
			return _end("OK time=%.1f" % _all, 0)
	return Vector2.ZERO


## 0.1초에 한 점씩 적힌 길을 그 때에 맞춰 따라갑니다.
func _follow(route: Array) -> Vector2:
	var at := _time * 10.0
	var i := mini(int(at), route.size() - 1)
	var goal := Fight._point(route[i]).lerp(Fight._point(route[mini(i + 1, route.size() - 1)]), at - int(at))
	return ((goal - world.hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)


func _end(text: String, code: int) -> Vector2:
	print("BURROW " + text)
	get_tree().quit(code)
	return Vector2.ZERO
