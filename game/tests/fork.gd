extends Node
## T자 굴의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=burrow --fork [--shots=폴더]
## 새 굴의 서쪽 끝에서 넘어가기 → 리드를 따라 갈림길로 → 줄기가 아니라 서쪽으로 가면 리드가 말하며 막고 곁으로 돌아옴
## → 줄기의 끝까지 걸어가면 리드가 따라옴 → 처음부터 다시: 서쪽에 들르지 않으면 리드가 줄기의 끝까지 앞장섬.
## 끝까지 가면 FORK OK, 어긋나면 FORK FAIL.

var world: Fight
var _shots := ""
var _time := 0.0
var _all := 0.0
var _next := 0.0
var _part := "enter"
var _asked := 0
var _was_asking := false
var _walked := 0.0
var _late := false      # 리드가 줄기로 내려간 뒤에 서쪽으로 가는 차례인지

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
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%05d_%s.jpg" % [int(_all * 100.0), _part]), 0.92)
	if _time > 16.0:
		return _end("FAIL %s 에서 멈춤 %s, 리드 %s" % [_part, world.hero.position, world.guest.position], 1)
	return _act(world.hero, world.guest)


func _act(hero: Hero, guest: Companion) -> Vector2:
	if not world._data.has("barred"):
		if not _came:
			_came = true
			hero.hp = 61.0
			hero.bag.add("potion", 4)
			hero.position = Vector2(330, 1150)
		return Vector2.LEFT
	var edge := Vector2(world._data.barred.edge[0], world._data.barred.edge[1])
	var far: float = world._data.barred.edge[2]
	var fork := Fight._point(world._data.lead[1])
	var end := Fight._point(world._data.lead[-1])
	if hero.position.distance_to(edge) < far - 3.0:
		return _end("FAIL 서쪽 팔로 들어감 %s" % hero.position, 1)
	match _part:
		"enter":
			if not _came:
				return _end("FAIL 새 굴에서 넘어오지 않음", 1)
			if hero.hp != 61.0 or hero.bag.count("potion") != Items.START.potion + 4 or not world.packed:
				return _end("FAIL 넘어오며 짐이 달라짐", 1)
			if hero.figure.who != "hero_bare" or not world.foes.is_empty():
				return _end("FAIL 맨손이 아니거나 적이 있음", 1)
			_start("arm")
		"arm":
			# 리드가 갈림길에서 기다리고, 주인공이 다가가면 아래로 내려갑니다
			if _late and guest.position.distance_to(end) < 20.0:
				_start("west")
			elif not _late and hero.position.distance_to(fork) < 90.0:
				_start("west")
			if hero.position.x > fork.x + 200.0 and guest.position.x > hero.position.x:
				return _end("FAIL 달리는 주인공이 리드를 앞지름 %s, 리드 %s" % [hero.position, guest.position], 1)
			return _to(hero, fork + Vector2(60, 0))
		"west":
			# 막힌 뒤에도 위아래로 비비며 계속 밀어 봅니다
			var asking: bool = world.speech.showing().has(world._data.barred.ask)
			if asking and not _was_asking:
				_asked += 1
				print("막힘 %s, 리드 %s 에서 말함" % [hero.position, guest.position])
				if hero.position.distance_to(edge) > far + 12.0:
					return _end("FAIL 서쪽으로 가지 않았는데 말함", 1)
			_was_asking = asking
			if _time > 6.0:
				if _asked == 0:
					return _end("FAIL 서쪽을 막으며 말하지 않음", 1)
				if Rules.span(guest.position - hero.position) > Companion.FAR + 10.0:
					return _end("FAIL 리드가 곁으로 돌아오지 않음 %s, 주인공 %s" % [guest.position, hero.position], 1)
				_walked = 0.0
				_start("down")
			return Vector2(-1.0, sin(_time * 2.5)).normalized()
		"down":
			var out := _to(hero, end if hero.position.y > 640.0 else Vector2(1000, 660))
			if hero.position.distance_to(end) < 20.0:
				_walked += 1.0 / 60.0
				if _walked > 1.5:
					if Rules.span(guest.position - hero.position) > Companion.FAR + 10.0:
						return _end("FAIL 리드가 줄기로 따라오지 않음 %s" % guest.position, 1)
					if _late:
						_part = "lead"
						world.restart()
						_start("lead")
					else:
						_late = true
						_asked = 0
						world.restart()
						_start("arm")
			return out
		"lead":
			if hero.position.distance_to(end) < 60.0 and guest.arrived():
				if guest.following:
					return _end("FAIL 서쪽에 들르지 않았는데 앞장서기를 그만둠", 1)
				print("리드를 따라 걸어서 %.1f초" % _time)
				return _end("OK time=%.1f" % _all, 0)
			# 리드의 뒤를 따라갑니다
			return _to(hero, guest.position) if guest.position.distance_to(hero.position) > 55.0 else Vector2.ZERO
	return Vector2.ZERO


func _to(hero: Hero, at: Vector2) -> Vector2:
	return ((at - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)


func _end(text: String, code: int) -> Vector2:
	print("FORK " + text)
	get_tree().quit(code)
	return Vector2.ZERO
