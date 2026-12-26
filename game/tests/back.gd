extends Node
## 돌아온 공터의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=fork --back [--shots=폴더]
## T자 굴의 줄기로 내려가 넘어가기 → 북쪽 길에서 리드의 뒤를 따라 공터로 → 리드가 대검 곁에서 멈춤
## → 사방에서 대검으로 다가가도 리드가 말하며 막음 → 북쪽 길로 되돌아갔다가 다시 공터로. 끝까지 가면 BACK OK, 어긋나면 BACK FAIL.

const SIDES := [Vector2(-1, -0.4), Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0.6)]

var world: Fight
var _shots := ""
var _time := 0.0
var _all := 0.0
var _next := 0.0
var _part := "enter"
var _side := 0
var _around := false      # 대검에 막히지 않게 바깥으로 돌아가는 중인지
var _asked := false

static var _came := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func _start(part: String) -> void:
	print("시험 %s %.1f 주인공 %s 리드 %s" % [part, _all, world.hero.position, world.guest.position])
	_part = part
	_time = 0.0


func think(dt: float) -> Vector2:
	_all += dt
	_time += dt
	if _shots != "" and _all > _next:
		_next = _all + 0.3
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%d_%05d_%s.jpg" % [int(_came and world._data.has("hot")), int(_all * 100.0), _part]), 0.92)
	if _time > 16.0:
		return _end("FAIL %s 에서 멈춤 %s, 리드 %s" % [_part, world.hero.position, world.guest.position], 1)
	return _act(world.hero, world.guest)


func _act(hero: Hero, guest: Companion) -> Vector2:
	if not world._data.has("hot"):
		if not _came:
			_came = true
			hero.hp = 61.0
			hero.bag.add("potion", 4)
			hero.position = Fight._point(world._data.exits[2].at) + Vector2(0, -160)      # 나란히 걷는 대화를 지나친 줄기의 끝
		return Vector2.DOWN
	var edge := Vector2(world._data.barred.edge[0], world._data.barred.edge[1])
	var far: float = world._data.barred.edge[2]
	if hero.position.distance_to(edge) < far - 3.0:
		return _end("FAIL 달아오른 대검에 닿음 %s" % hero.position, 1)
	match _part:
		"enter":
			if not _came:
				return _end("FAIL T자 굴에서 넘어오지 않음", 1)
			if hero.hp != 61.0 or hero.bag.count("potion") != Items.START.potion + 4 or not world.packed:
				return _end("FAIL 넘어오며 짐이 달라짐", 1)
			if hero.figure.who != "hero_bare" or not world.foes.is_empty():
				return _end("FAIL 맨손이 아니거나 적이 있음", 1)
			_start("follow")
		"follow":
			if guest.arrived() and hero.position.distance_to(guest.position) < 80.0:
				if world.fighting or world.cinema.busy:
					return _end("FAIL 첫 싸움이 다시 시작됨", 1)
				_start("sword")
			return _to(hero, guest.position) if guest.position.distance_to(hero.position) > 55.0 else Vector2.ZERO
		"sword":
			# 바깥을 돌아 다음 쪽으로 간 다음, 대검으로 곧장 다가갑니다
			var from: Vector2 = edge + (SIDES[_side] as Vector2).normalized() * (far + 60.0)
			if not _around:
				_around = hero.position.distance_to(from) < 12.0
				_asked = false
				var spin := (hero.position - edge).angle_to(from - edge)
				if absf(spin) < 0.35:
					return _to(hero, from)
				return _to(hero, edge + (hero.position - edge).normalized().rotated(signf(spin) * 0.3) * (far + 60.0))
			_asked = _asked or world.speech.showing().has(world._data.barred.ask)
			if _time > 4.0 * (_side + 1) - 0.5 and not _asked:
				return _end("FAIL %d 번째 쪽에서 막으며 말하지 않음 %s" % [_side, hero.position], 1)
			if _asked and hero.position.distance_to(edge) < far + 3.0:
				print("막힘 %s, 리드 %s" % [hero.position, guest.position])
				_around = false
				_side += 1
				_time = 0.0
				if _side == SIDES.size():
					_start("north")
				return Vector2.ZERO
			return _to(hero, edge)
		"north":
			var top := Vector2(1300, 330)
			var way := top if hero.position.x > 1220.0 and hero.position.x < 1380.0 and hero.position.y < 1100.0 else Vector2(1300, 1000)
			if hero.position.distance_to(edge) < far + 40.0:
				way = hero.position + (hero.position - edge).normalized() * 60.0 + Vector2(-60, 0)
			if hero.position.distance_to(top) < 20.0 and guest.following and Rules.span(guest.position - hero.position) < Companion.FAR + 10.0:
				return _end("OK time=%.1f" % _all, 0)
			return _to(hero, way)
	return Vector2.ZERO


func _to(hero: Hero, at: Vector2) -> Vector2:
	return ((at - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)


func _end(text: String, code: int) -> Vector2:
	print("BACK " + text)
	get_tree().quit(code)
	return Vector2.ZERO
