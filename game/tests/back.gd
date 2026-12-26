extends Node
## 돌아온 공터의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=fork --back [--shots=폴더]
## T자 굴의 줄기로 내려가 넘어가기 → 북쪽 길의 어귀에서 기다리는 동안 리드가 보초들 앞에 가서 등을 돌려 놓기
## → den.py 가 찾은 길(ghost)로 들키지 않고 대검에 닿기 → 다시 시작 → 리드를 기다리지 않고 뛰면 들키고 리드가 둘러댄 뒤 제자리로 돌아감
## → 변명이 바닥나면 잡혀서 다시 하기. 끝까지 가면 BACK OK, 어긋나면 BACK FAIL.

var world: Fight
var _shots := ""
var _time := 0.0
var _all := 0.0
var _next := 0.0
var _part := "enter"
var _said: Array[String] = []
var _times := 0
var _was_busy := false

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
		_next = _all + 0.4
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%d_%05d_%s.jpg" % [int(_came and world._data.has("hot")), int(_all * 100.0), _part]), 0.92)
	if _time > 24.0:
		return _end("FAIL %s 에서 멈춤 %s, 리드 %s" % [_part, world.hero.position, world.guest.position], 1)
	for line: String in world.speech.showing():
		if not _said.has(line):
			_said.append(line)
	return _act(world.hero, world.guest)


func _act(hero: Hero, guest: Companion) -> Vector2:
	if not world._data.has("hot"):
		if not _came:
			_came = true
			hero.hp = 61.0
			hero.bag.add("potion", 4)
			hero.position = Fight._point(world._data.exits[2].at) + Vector2(0, -160)      # 나란히 걷는 대화를 지나친 줄기의 끝
		return Vector2.DOWN
	var rules: Dictionary = world._data.fights[0]
	var here := Vector2(world._data.lead[0][0], world._data.lead[0][1])
	match _part:
		"enter":
			if not _came:
				return _end("FAIL T자 굴에서 넘어오지 않음", 1)
			if hero.hp != 61.0 or hero.bag.count("potion") != Items.START.potion + 4 or not world.packed:
				return _end("FAIL 넘어오며 짐이 달라짐", 1)
			if hero.figure.who != "hero_bare" or world.foes.size() != rules.enemies.size():
				return _end("FAIL 맨손이 아니거나 보초의 수가 다름", 1)
			_start("wait")
		"wait":
			if world.foes.any(func(f: Bandit) -> bool: return f.noticed > 0.0):
				return _end("FAIL 기다리는 자리에서 들킴 %s" % hero.position, 1)
			if world.lure.on:
				if not _said.has(rules.lure.beckon):
					return _end("FAIL 리드가 떠나며 말하지 않음", 1)
				_start("ghost")
				return _follow(world._data.ghost)
			return _to(hero, here) if guest.position.distance_to(here) < 20.0 or guest._next > 0 or hero.position.y < here.y - 130.0 else Vector2.ZERO
		"ghost":
			if world.lure.reached:
				if _said.size() < 4:
					return _end("FAIL 리드와 보초가 말을 나누지 않음 %s" % [_said], 1)
				print("대검까지 %.1f초, 나눈 말 %s" % [_time, _said])
				_start("again")
				return Vector2.ZERO
			if world.over or world.cinema.busy:
				return _end("FAIL 숨어 가는 길에서 들킴 %.1f초 %s" % [_time, hero.position], 1)
			return _follow(world._data.ghost)
		"again":
			if world.over:
				return Vector2.ZERO
			if hero.position.distance_to(Fight._point(rules.retry)) > 20.0 or world.lure.on or world.excuses_left() != world.excuses():
				return _end("FAIL 다시 할 때 처음 모습이 아님 %s" % hero.position, 1)
			_said.clear()
			_start("rush")
		"rush":
			# 리드가 보초들 앞에 서기 전에 곧장 뛰어듭니다. 들킨 뒤에는 그 자리에 서서 변명이 바닥나기를 기다립니다
			if world.lure.reached:
				return _end("FAIL 리드가 등을 돌려 놓기 전에 대검에 닿음", 1)
			if world.cinema.busy and not _was_busy:
				_times += 1
				_time = 0.0
			_was_busy = world.cinema.busy
			if world.over:
				return _end("FAIL 한 번 들켰는데 바로 잡힘", 1)
			if _times == 1 and not world.cinema.busy:      # 한 번 둘러댄 뒤에는 물러나, 리드가 제자리로 돌아가 다시 등을 돌려 놓는지 봅니다
				if world.lure.on and guest.arrived() and not guest.dashing() and hero.position.distance_to(here) < 20.0:
					var post := Vector2(world._data.lead[-1][0], world._data.lead[-1][1])
					if guest.position.distance_to(post) > 20.0:
						return _end("FAIL 리드가 제자리로 돌아가지 않음 %s" % guest.position, 1)
					_start("stand")
				return _to(hero, here)
			return Vector2.ZERO if _times > 0 else _to(hero, Vector2(1300, 1230))
		"stand":
			# 등을 돌린 뒤에도 트인 자리에 서 있으면 들킵니다
			if world.cinema.busy and not _was_busy:
				_times += 1
			_was_busy = world.cinema.busy
			if world.over:
				if world.lure.reached:
					return _end("FAIL 서 있기만 했는데 대검에 닿음", 1)
				if _times != world.excuses():
					return _end("FAIL 둘러댄 횟수가 다름 %d" % _times, 1)
				for talk: Array in rules.excuses:
					for line: Array in talk:
						if not _said.has(line[1]):
							return _end("FAIL 나오지 않은 말: " + line[1], 1)
				_start("caught")
			return _to(hero, Vector2(1310, 1130)) if not world.cinema.busy else Vector2.ZERO
		"caught":
			if world.over:
				return Vector2.ZERO
			if hero.position.distance_to(Fight._point(rules.retry)) > 20.0 or world.excuses_left() != world.excuses() or world.foes.any(func(f: Bandit) -> bool: return f.awake):
				return _end("FAIL 잡힌 뒤 다시 할 때 처음 모습이 아님 %s" % hero.position, 1)
			return _end("OK time=%.1f" % _all, 0)
	return Vector2.ZERO


## 0.1초에 한 점씩 적힌 길을 그 때에 맞춰 따라갑니다.
func _follow(route: Array) -> Vector2:
	var at := _time * 10.0
	var i := mini(int(at), route.size() - 1)
	return _to(world.hero, Fight._point(route[i]).lerp(Fight._point(route[mini(i + 1, route.size() - 1)]), at - int(at)))


func _to(hero: Hero, at: Vector2) -> Vector2:
	return ((at - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)


func _end(text: String, code: int) -> Vector2:
	print("BACK " + text)
	get_tree().quit(code)
	return Vector2.ZERO
