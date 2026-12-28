extends Node
## 돌아온 공터의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=fork --back [--shots=폴더]
## T자 굴의 줄기로 내려가 넘어가기 → 북쪽 길의 어귀에서 기다리는 동안 리드가 보초들 앞에 가서 등을 돌려 놓기
## → den.py 가 찾은 길(ghost)로 들키지 않고 대검에 닿기 → 누를 때까지 기다렸다가 대검을 쥐기 → 보초들과 싸워 이기기 → 우두머리가 돌아오는 장면이 나오고 말이 끝나자마자 싸움이 시작됨 → 다시 쥐고 일부러 쓰러지면 쥔 자리에서 다시 함 → 처음부터 다시 시작 → 리드를 기다리지 않고 뛰면 들키고 리드가 둘러댄 뒤 제자리로 돌아감
## → 변명이 바닥나면 잡혀서 다시 하기. 끝까지 가면 BACK OK, 어긋나면 BACK FAIL.
## 쥐고 싸우는 것부터 시작하는 짧은 시험:  ... -- --map=den_back --fight=1 --back  (보초들과 싸우기 → 우두머리가 돌아와 말을 나눔 → 이어서 우두머리도 이김 → 보초들에게 쓰러지면 다시 보초들과 싸움)

var world: Fight
var _shots := ""
var _time := 0.0
var _all := 0.0
var _next := 0.0
var _part := "enter"
var _said: Array[String] = []
var _times := 0
var _was_busy := false
var _beats: Array[String] = []
var _short := false       # 쥐고 싸우는 것부터 시작했는지(--fight=1)
var _pro: Node            # 우두머리와 싸우는 솜씨. 철퇴 시험의 봇을 빌립니다
var _warm := Vector2.ZERO      # 보초들과 싸우는 동안의 대검의 열과 남은 불
var _quiet := 0           # 대검에 닿을 때까지 나온 말의 수. 그 뒤에는 리드의 속말 하나뿐이어야 합니다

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
	if _pro:
		_pro._tap -= dt
	if _time > (150.0 if _part == "duel" else 24.0):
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
			if world.fight == 1:
				if _time < 0.2:
					return Vector2.ZERO
				_short = true
				if world.unarmed() or not _brawling(4):
					return _end("FAIL 쥐고 싸우는 것부터 시작했는데 보초들이 덤비지 않음", 1)
				_start("sweep")
				return Vector2.ZERO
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
			if world.lure.on and world.lure._clock >= rules.lure.again[0]:      # 어귀에서 한 바퀴를 기다리며 잡담을 듣고, 차례가 처음으로 돌아올 때 나섭니다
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
				_quiet = _said.size()
				_start("grasp")
				return Vector2.ZERO
			if world.over or world.cinema.busy:
				return _end("FAIL 숨어 가는 길에서 들킴 %.1f초 %s" % [_time, hero.position], 1)
			return _follow(world._data.ghost)
		"grasp":
			var beat := world.grasp.beat
			if beat != "" and not _beats.has(beat):
				_beats.append(beat)
				_time = 0.0
			if beat == "wait":
				if world.hud.visible or hero.figure.who != "hero_bare" or not world.unarmed():
					return _end("FAIL 쥐기 전인데 이미 무기를 들었거나 화면 틀이 보임", 1)
				if _time > 3.0:      # 누르지 않으면 넘어가지 않습니다
					world.grasp.press()
			elif beat == "" and not world.over:
				if _beats != ["hush", "aside", "glove", "wait", "grip", "rise"]:
					return _end("FAIL 장면의 차례가 다름 %s" % [_beats], 1)
				if world.unarmed() or hero.figure.who != "hero_great" or not world.fighting or world.foes.size() != rules.enemies.size() or not world.foes.all(func(f: Bandit) -> bool: return f.awake):
					return _end("FAIL 대검을 쥔 뒤 싸움이 시작되지 않음", 1)
				if world.ending.brought() != ["grip"] or Ending.needs(world._data) != ["grip"]:
					return _end("FAIL 읽은 일러스트가 맵에 적힌 것과 다름 %s" % [world.ending.brought()], 1)
				if _said.slice(_quiet) != [rules.grasp.aside]:
					return _end("FAIL 쥐는 장면의 말이 다름 %s" % [_said.slice(_quiet)], 1)
				_start("sweep")
		"sweep":
			if world.fight == 2:
				print("쓸어버리기 %.1f초, 남은 체력 %.0f, 대검의 열 %.2f, 남은 불 %.1f초" % [_time, hero.hp, hero.heat, hero.ablaze])
				if hero.heat < _warm.x - 0.01 and hero.ablaze <= 0.0 or hero.ablaze < _warm.y - 0.2:      # 대검은 다음 싸움까지 식지 않고 이어집니다
					return _end("FAIL 싸움이 이어질 때 대검이 식음 %s" % _warm, 1)
				_warm = Vector2(hero.heat, hero.ablaze)
				_start("after")
				return Vector2.ZERO
			_warm = Vector2(hero.heat, hero.ablaze)
			if not hero.alive():
				return _end("FAIL 대검을 들고도 쓰러짐", 1)
			return _fight(hero)
		"after":
			# 소란에 우두머리가 철퇴를 들고 돌아와 말을 나눕니다. 장면은 tests/comeback.gd 가, 싸움은 tests/flail.gd 가 자세히 봅니다
			if world.over:
				if world.comeback.beat == "":
					return _end("FAIL 이긴 뒤 우두머리가 돌아오는 장면이 나오지 않음", 1)
				if world.dialog.full() and not world.dialog.passed:
					_said.append(world.dialog.showing())
					world.dialog.press()
				return Vector2.ZERO
			if not world.chief() is FlailChief or world.foes.size() != 1 or world.unarmed() or hero.figure.who != "hero_great":
				return _end("FAIL 이긴 뒤 우두머리가 돌아오지 않거나 대검이 사라짐", 1)
			if _said[-1] != world._data.fights[2].comeback.talk[-1][1] or not is_equal_approx(hero.heat, _warm.x) or not is_equal_approx(hero.ablaze, _warm.y):
				return _end("FAIL 장면의 말이 끝까지 나오지 않거나 대검의 열이 바뀜 %s" % [_said[-1]], 1)
			_start("meet")
		"meet":
			if not world.fighting:      # 말이 끝나면 기다리지 않고 시작됩니다
				return Vector2.ZERO if _time < 0.3 else _end("FAIL 말이 끝났는데 싸움이 시작되지 않음", 1)
			if _short:      # 보초들과 싸운 뒤에 끊지 않고 이어서 끝까지 합니다
				_pro = load("res://tests/flail.gd").new()
				_pro.world = world
				add_child(_pro)
				_start("duel")
				return Vector2.ZERO
			return _fall(hero)
		"duel":
			if not hero.alive():
				return _end("FAIL 읽고 피하는 봇이 우두머리에게 쓰러짐", 1)
			if world.fight == 2:
				return _pro._play(world.chief())
			print("우두머리까지 이김 %.1f초, 남은 체력 %.0f" % [_time, hero.hp])
			_start("won")
		"won":
			if _time < 3.0 or ((guest.dashing() or world.lockup.beat == "kneel") and _time < 4.5):      # 두 사람이 자리에 설 때까지 많아야 3.4초입니다
				return Vector2.ZERO
			if world.fight != 3 or world.fighting or world.lockup.beat != "mercy" or guest.position.distance_to(hero.position) > 150.0:
				return _end("FAIL 이긴 뒤에도 싸움이 남거나, 가두는 장면이 시작되지 않거나, 리드가 곁에 오지 않음 %s" % world.lockup.beat, 1)
			return _fall(hero)
		"fallen":
			if _time < 2.2:
				return Vector2.ZERO
			if not hero.alive() or world.fight != 1 or world.unarmed() or hero.position.distance_to(Fight._point(world._data.fights[1].retry)) > 60.0:
				return _end("FAIL 쓰러진 뒤 대검을 쥔 자리에서 다시 하지 않음 %s" % hero.position, 1)
			if not _brawling(4):
				return _end("FAIL 쓰러진 뒤 다시 할 때 보초들이 덤비지 않음", 1)
			if _short:
				return _end("OK time=%.1f" % _all, 0)
			world.restart()
			_start("again")
		"again":
			if world.over:
				return Vector2.ZERO
			if not world.unarmed() or hero.figure.who != "hero_bare" or hero.position.distance_to(Fight._point(world._data.start)) > 20.0 or world.lure.on or world.excuses_left() != world.excuses():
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


## 보초들과 싸우다 쓰러집니다.
func _fall(hero: Hero) -> Vector2:
	world.begin(1)
	hero.hp = 1.0
	hero.safe = 0.0
	hero.take(5.0, Vector2.DOWN)
	_start("fallen")
	return Vector2.ZERO


## count 명이 모두 깨어나 싸우는 중인지.
func _brawling(count: int) -> bool:
	return world.fighting and world.foes.size() == count and world.foes.all(func(f: Bandit) -> bool: return f.awake)


## 가까운 보초에게 다가가 이어서 베고, 칼이 오면 구릅니다.
func _fight(hero: Hero) -> Vector2:
	var near: Bandit = null
	for foe in world.foes:
		if foe.can_be_hit() and (near == null or hero.position.distance_to(foe.position) < hero.position.distance_to(near.position)):
			near = foe
	if near == null:
		return Vector2.ZERO
	var to := near.position - hero.position
	if world.foes.any(func(f: Bandit) -> bool: return f.warning() and f.ripe() > 0.7 and Rules.span(f.position - hero.position) < 130.0) and hero.roll_wait() <= 0.0:
		hero.press("roll")
	elif hero.can_release() and Rules.span(to) < 150.0:
		hero.press("skill_1")
	elif Rules.span(to) < 120.0:
		hero.press("attack")
	return to.normalized() if Rules.span(to) > 80.0 else Vector2.ZERO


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
