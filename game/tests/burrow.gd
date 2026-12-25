extends Node
## 맨손으로 숨어 가는 새 굴의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=jail --burrow [--shots=폴더]
## 감옥의 서쪽 길로 들어가기 → burrow.py 가 찾은 길(ghost)로 들키지 않고 끝까지 가기(리드는 보초 앞을 앞장서 걸어 먼저 도착)
## → 그냥 뛰면(rush) 들키고, 리드가 정해진 횟수만큼 둘러댐 → 그 뒤에 또 들키면 잡혀서 어귀에서 다시 하기. 끝까지 가면 BURROW OK, 어긋나면 BURROW FAIL.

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

var _said: Array[String] = []
var _times := 0
var _was_busy := false
var _free := 0.0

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
			if world.over or world.cinema.busy:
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
				return _end("FAIL 리드가 둘러대지 않고 잡힘", 1)
			if world.cinema.busy:
				print("그냥 뛰면 %.1f초에 들킴 %s" % [_time, hero.position])
				_part = "excuse"
				_time = 0.0
				return Vector2.ZERO
			if hero.position.distance_to(Fight._point(world._data.rush[-1])) < 20.0:
				return _end("FAIL 그냥 뛰어도 들키지 않음", 1)
			return _follow(world._data.rush)
		"excuse":
			# 들킨 자리에 그대로 서서, 정해진 횟수만큼 둘러대 준 뒤에 잡히는지 봅니다
			var all: Array = world._data.fights[0].excuses
			for line: String in world.speech.showing():
				if line != "!" and not _said.has(line):
					_said.append(line)
					if all.any(func(talk: Array) -> bool: return talk.any(func(l: Array) -> bool: return l[0] == "guest" and l[1] == line)):
						if world.guest.position.distance_to(hero.position) > 130.0:
							return _end("FAIL 리드가 곁에 오지 않고 말함 %s %s" % [world.guest.position, hero.position], 1)
			if world.cinema.busy:
				if not _was_busy:
					_times += 1
				_free = 0.0
			elif not world.over:
				_free += 1.0 / 60.0
				if _free < Rules.EXCUSE.fooled - 0.2 and world.foes.any(func(f: Bandit) -> bool: return f.group == 0 and f.noticed > 0.0):
					return _end("FAIL 넘어간 보초가 바로 다시 봄", 1)
				if _free > 1.5 and world.guest.dashing() and world.guest._speed < 1.0:
					return _end("FAIL 리드가 제 길로 돌아가지 못함 %s" % world.guest.position, 1)
			_was_busy = world.cinema.busy
			if world.over:
				if _times != all.size() or world.excuses_left() != 0:
					return _end("FAIL 둘러댄 횟수가 다름 %d" % _times, 1)
				for talk: Array in all:
					for line: Array in talk:
						if not _said.has(line[1]):
							return _end("FAIL 나오지 않은 말: " + line[1], 1)
				print("둘러댄 횟수 %d, 잡히기까지 %.1f초" % [_times, _time])
				_part = "again"
				_time = 0.0
			return Vector2.ZERO
		"again":
			if hero.hp < Rules.HERO.hp and hero.hp != 61.0:
				return _end("FAIL 들킨 뒤에 베임", 1)
			if world.over:
				return Vector2.ZERO if _time < 5.0 else _end("FAIL 들킨 뒤에 다시 시작하지 않음", 1)
			var start := Fight._point(world._data.fights[0].retry)
			if hero.position.distance_to(start) > 20.0 or world.guest.position.distance_to(_guest_from) > 40.0 or world.foes.any(func(f: Bandit) -> bool: return f.awake):
				return _end("FAIL 다시 할 때 처음 모습이 아님 %s 리드 %s" % [hero.position, world.guest.position], 1)
			if world.excuses_left() != world.excuses():
				return _end("FAIL 다시 할 때 변명이 채워지지 않음", 1)
			if hero.bag.count("potion") != Items.START.potion + 4:
				return _end("FAIL 다시 할 때 짐이 달라짐", 1)
			# 굴의 어디에서 들켜도 리드가 기다리는 자리에서 올 수 있어야 합니다
			var longest := 0.0
			for i in range(0, world._data.ghost.size(), 6):
				hero.position = world.settle(Fight._point(world._data.ghost[i]))
				for stop: Array in world._data.lead:
					for foe: Bandit in world.foes:
						var from := Vector2(stop[0], stop[1])
						if foe.position.distance_to(hero.position) > 460.0 or from.distance_to(hero.position) > 700.0:
							continue
						var to := world.beside_hero(foe)
						if to == hero.position:
							return _end("FAIL 리드가 끼어들 자리가 없음 %s" % hero.position, 1)
						var far := 0.0
						for at: Vector2 in world.way_to(from, to):
							if from.distance_to(at) > 60.0:
								return _end("FAIL 리드가 올 길이 끊김 %s → %s" % [from, at], 1)
							far += from.distance_to(at)
							from = at
						longest = maxf(longest, far)
			print("리드가 달려올 가장 먼 길 %d (%.1f초)" % [longest, longest / Rules.EXCUSE.rush])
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
