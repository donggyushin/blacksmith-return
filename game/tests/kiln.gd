extends Node
## 리드와 함께 싸우기와, 숯가마의 싸움의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=frontier --spot=2416,2792 --kiln --part=call [--shots=폴더]
## call: 부르면(E) 보는 쪽의 가까운 적에게 달려들어 손목을 침, 휘청이는 적을 베면 체력과 상관없이 무기를 놓고 항복함, 베지 않으면 정신을 차림, 다시 부르기까지 기다림,
##       절벽 너머의 적에게는 보내지 않음, 훔친 고블린을 쫓는 동안에는 받지 않음, mate_strike 가 없는 싸움에서는 아무 일도 없음, 쓰러져 다시 하면 처음으로 돌아감
## 모두 맞으면 KILN OK, 어긋나면 KILN FAIL.
## tour: 숯가마(--map=kiln)의 세 층을 처음부터 끝까지 걸어 봅니다. --at=x,y;x,y 는 걷지 않고 그 자리들의 풍경만 찍습니다.
##   --film=sword,sword,bow    그 적들과 봇이 싸우는 것을 찍습니다(--shots 와 함께). --every=0.1 은 찍는 간격, --sec=8 은 길이, --near 는 사람 둘레만 오려 찍음, --alone 은 부르지 않음, --calm 은 휘청이는 적만 벰
## 손으로 해 보기: godot --path game -- --map=frontier --foes=sword,sword,bow --spot=2416,2792 --mate --both

const Monsters := preload("res://tests/monsters.gd")
const TOUR := {"오르는 길": [1680, 2780], "아랫마당": [2400, 2800], "아랫마당의 가마 앞": [2360, 2480], "동쪽 비탈 밑": [3060, 2540], "동쪽 비탈 위": [3060, 1880], "가운데 마당": [2310, 1880], "가마 사이": [2320, 1620], "서쪽 비탈 밑": [1565, 1750],
	"서쪽 비탈 위": [1565, 960], "윗마당": [2340, 900], "숯 굽는 오두막 앞": [2700, 860], "다시 아래로": [1330, 2945]}
const EDGE: Array[Vector2] = [Vector2(4380, 948), Vector2(4044, 1116)]      # 여정의 길(frontier)의 절벽 위와 아래

var world: Fight
var _spot := Vector2.ZERO
var _move := Vector2.ZERO
var _mind := Callable()
var _shots := ""
var _failed := 0
var _parts: Array[String] = ["call"]
var _film := ""
var _every := 0.1
var _sec := 8.0
var _near := false
var _alone := false          # 봇이 동행을 부르지 않습니다
var _calm := false           # 봇이 서서 기다리다가 휘청이는 적만 벱니다
var _slip := 0.0             # 봇이 예고를 놓치는 비율
var _arm := "sword"
var _tap := 0.0
var _fate := {}
var _hits := 0
var _last_hp := 100.0
var _views: Array[Vector2] = []


func _ready() -> void:
	seed(11)
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--part="):
			_parts.assign(value.split(","))
		elif arg.begins_with("--film="):
			_film = value
		elif arg.begins_with("--at="):
			for pair in value.split(";"):
				_views.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))
		elif arg.begins_with("--every="):
			_every = float(value)
		elif arg.begins_with("--sec="):
			_sec = float(value)
		elif arg.begins_with("--slip="):
			_slip = float(value)
		elif arg.begins_with("--arm="):
			_arm = value
		elif arg.begins_with("--seed="):
			seed(int(value))
		elif arg.begins_with("--sky="):      # 하늘빛을 바꿔 봅니다
			world.sky.color = Color(value)
		elif arg == "--near":
			_near = true
		elif arg == "--alone":
			_alone = true
		elif arg == "--calm":
			_calm = true
	if _film != "" or _parts.has("call"):
		_spot = Monsters.spot_of(world._data)
		Monsters.muster(world._data, _film if _film != "" else "sword")
		world._data.fights[0].mate_strike = true
	if not "--guide" in OS.get_cmdline_user_args():
		for card: String in Coach.CARDS:      # 처음 보는 예고에서 시간이 느려지는 안내를 끕니다
			world.coach.done[card] = true
	await _frames(3)
	if _film != "":
		await _make_film()
	elif not _views.is_empty():
		await _look_around()
	else:
		for part in _parts:
			await call("_part_" + part)
	print("KILN %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


func think(dt: float) -> Vector2:
	_tap -= dt
	if world.hero.hp < _last_hp:
		_hits += 1
	_last_hp = world.hero.hp
	return _mind.call(dt) if _mind.is_valid() else _move


# --- 도구 ---

## 적을 새로 세우고 싸움을 바로 시작합니다. where 를 주면 적마다 그 자리에 섭니다(주인공에게서 잰 바닥의 거리). mate 는 동행이 설 자리입니다.
func _set_up(list: String, where: Array = [], mate := Vector2(-90, 60)) -> void:
	world._data.fights[0].enemies = Monsters.line_up(list, _spot)
	world._data.fights[0].wake_near = 2000.0
	for i in where.size():
		var at: Vector2 = _spot + Rules.screen(where[i])
		world._data.fights[0].enemies[i][1] = at.x
		world._data.fights[0].enemies[i][2] = at.y
	_mind = Callable()
	_move = Vector2.ZERO
	world.hero.bag = Bag.new()
	world._heard.clear()
	world.begin(0)
	world.guest.place(world.settle(_spot + Rules.screen(mate)), Vector2.RIGHT)
	world.guest.following = true
	for id: String in ["sword", "great"]:
		world.hero.own(id)
	world.hero.wield(_arm)
	world.hero.cool()
	world.hero.facing = Vector2.RIGHT
	_last_hp = world.hero.hp
	_hits = 0
	_fate.clear()
	await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _until(what: Callable, sec: float) -> bool:
	for i in int(sec * 60.0):
		if what.call():
			return true
		await _frames(1)
	return what.call()


func _check(what: String, good: bool) -> void:
	if not good:
		_failed += 1
	print("%s %s" % ["ok" if good else "어긋남", what])


func _shoot(id: String) -> void:
	if _shots == "":
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join(id + ".png"))


## 적의 바로 옆에 서서 한 번 벱니다.
func _cut(foe: Bandit) -> void:
	var hero := world.hero
	hero.safe = 3.0
	hero.enter("idle")
	hero.position = world.settle(foe.position - Vector2(76, 0))
	hero.facing = (foe.position - hero.position).normalized()
	hero.press("attack")
	await _until(func() -> bool: return hero.state == "attack" and hero._struck, 1.5)
	await _frames(2)


func _hold(foes: Array) -> void:
	for foe: Bandit in foes:
		foe._wait = 99.0
		foe.rules = foe.rules.duplicate()
		foe.rules.speed = 0.0
	world._turn_wait = 99.0


# --- 걸어 보기 ---

func _look_around() -> void:
	for at in _views:
		world.hero.position = at
		world.guest.place(world.settle(at + Vector2(-80, 30)), Vector2.RIGHT)
		world.cut_to(world._hero_view())
		await _frames(40)
		_shoot("%d_%d" % [int(at.x), int(at.y)])


func _part_tour() -> void:
	for where: String in TOUR:
		var to := Fight._point(TOUR[where])
		var way := world.way_to(world.hero.position, to)
		var from := world.clock
		while world.hero.position.distance_to(to) > 26.0 and world.clock - from < 30.0:
			while way.size() > 1 and world.hero.position.distance_to(way[0]) < 14.0:
				way.pop_front()
			_move = (way[0] - world.hero.position).normalized()
			await _frames(1)
		_move = Vector2.ZERO
		_check("%s 까지 걸어간다 %.1f초" % [where, world.clock - from], world.hero.position.distance_to(to) <= 26.0)
		_check("리드가 따라온다", world.guest.position.distance_to(to) < 420.0)
		_shoot("tour_" + where)


# --- 부르기 ---

func _part_call() -> void:
	var hero := world.hero
	var mate := world.guest
	var tandem := world.tandem

	# 보는 쪽의 적을 고름
	await _set_up("sword,sword", [Vector2(-170, 30), Vector2(330, 0)])
	_hold(world.foes)
	hero.safe = 99.0
	var behind := world.foes[0]
	var ahead := world.foes[1]
	_check("보는 쪽의 적을 고른다", tandem.prey() == ahead)
	hero.facing = Vector2.LEFT
	_check("돌아서면 그쪽의 적을 고른다", tandem.prey() == behind)
	hero.facing = Vector2.RIGHT
	tandem.press()
	await _frames(1)
	_check("부르면 달려든다", mate.striking() and tandem.wait > Rules.CALL.again - 0.1)
	var from := world.clock
	await _until(func() -> bool: return ahead.state == "reel", 3.0)
	_check("손목을 맞은 적이 휘청인다 %.2f초" % (world.clock - from), ahead.state == "reel" and ahead.hp == ahead.rules.hp and world.clock - from < 1.2)
	_check("적의 앞에 멈춰서 친다 %d" % Rules.span(mate.position - ahead.position), Rules.span(mate.position - ahead.position) < 100.0)
	await _shoot("reel")

	# 휘청일 때 베면
	await _cut(ahead)
	_check("휘청이는 적을 베면 한 번에 항복한다", ahead.state == "yield" and not ahead.alive() and tandem.blades.size() == 1)
	_check("잠깐 느려진다", tandem.pace() < 0.5)
	_check("날아가는 칼은 아직 세지 않는다", tandem.swords() == 0)
	await _until(func() -> bool: return tandem.blades[0].down, 6.0)
	_check("칼이 땅에 꽂히면 되찾은 것으로 센다", tandem.swords() == 1 and tandem.pace() == 1.0)
	_check("꽂힌 자리는 걸을 수 있는 땅이다", world.settle(tandem.blades[0].position).distance_to(tandem.blades[0].position) < 2.0)
	await _until(ahead.beaten, 3.0)
	_check("두 손을 들고 물러나 주저앉는다", ahead.beaten() and Rules.span(ahead.position - hero.position) > 120.0)
	await _shoot("yield")
	_check("아직 하나가 남아 싸움은 이어진다", world.fighting and world.fight == 0)

	# 다시 부르기까지
	tandem.press()
	await _frames(3)
	_check("바로 다시 부를 수는 없다 %.1f초 남음" % tandem.wait, not mate.striking() and tandem.wait > 0.0)
	await _until(func() -> bool: return tandem.wait <= 0.0, 9.0)
	hero.position = world.settle(behind.position + Vector2(200, 0))
	hero.facing = Vector2.LEFT
	tandem.press()
	await _until(func() -> bool: return behind.state == "reel", 3.0)
	_check("차오르면 다시 부를 수 있다", behind.state == "reel")
	# 베지 않으면
	await _until(func() -> bool: return behind.state != "reel", 4.0)
	_check("베지 않으면 정신을 차린다", behind.state == "idle" and behind.alive() and behind.hp == behind.rules.hp)
	# 그냥 베어 쓰러뜨려도
	behind.hp = 1.0
	await _cut(behind)
	_check("체력을 다 깎아도 죽지 않고 무기를 놓는다", behind.state == "yield" and tandem.blades.size() == 2)
	await _frames(3)
	_check("모두 항복하면 이긴다", not world.fighting and world.fight == 1)
	await _until(func() -> bool: return tandem.blades.all(func(b: LooseBlade) -> bool: return b.down), 5.0)
	await _frames(240)
	_check("항복한 적은 사라지지 않고 앉아 있다", world.foes.size() == 2 and world.foes.all(func(f: Bandit) -> bool: return f.beaten()))
	_check("되찾은 칼은 둘", tandem.swords() == 2)
	_check("싸움이 끝나면 부르는 칸이 없다", not tandem.on())
	await _shoot("after")

	# 불을 풀어도, 넘어뜨려도
	await _set_up("bow,sword", [Vector2(300, 0), Vector2(300, 260)])
	_hold(world.foes)
	hero.safe = 99.0
	hero.wield("great")
	hero.heat = 1.0
	var archer := world.foes[0]
	tandem.press()
	await _until(func() -> bool: return archer.state == "reel", 3.0)
	hero.position = world.settle(archer.position - Vector2(120, 0))
	hero.press("skill_1")
	await _until(func() -> bool: return archer.state != "reel", 3.0)
	_check("불을 풀어도 놓친다. 활은 칼로 세지 않는다", archer.state == "yield" and tandem.blades.any(func(b: LooseBlade) -> bool: return b.kind == "bow") and tandem.swords() <= 1)

	# 쓰러져 다시 할 때
	await _set_up("sword,sword", [Vector2(300, 0), Vector2(300, 260)])
	_hold(world.foes)
	world.foes[0].reel(Vector2.RIGHT, 0.0)
	await _cut(world.foes[0])
	hero.safe = 0.0
	hero.hp = 1.0
	world.hero_hit(50.0, Vector2.LEFT)
	await _until(func() -> bool: return hero.alive() and world.foes.all(func(f: Bandit) -> bool: return f.alive()), 6.0)
	_check("쓰러지면 처음부터 다시 한다", hero.alive() and world.foes.size() == 2 and tandem.blades.is_empty() and tandem.swords() == 0 and tandem.wait == 0.0)

	# 절벽 너머: 화면으로는 가까운데 돌아가는 길이 먼 두 자리입니다
	await _set_up("sword", [Vector2(300, 0)])
	_hold(world.foes)
	hero.safe = 99.0
	hero.position = EDGE[0]
	mate.place(EDGE[0], Vector2.LEFT)
	mate.following = true
	world.foes[0].position = EDGE[1]
	hero.facing = (EDGE[1] - EDGE[0]).normalized()
	_check("시험할 절벽 너머는 가깝고 돌아가는 길이 멀다", Rules.span(EDGE[1] - EDGE[0]) < Rules.CALL.reach and not world.free_line(EDGE[0], EDGE[1]))
	tandem.press()
	await _frames(3)
	_check("돌아갈 길이 먼 적에게는 보내지 않고, 부르기도 그대로 남는다", not mate.striking() and tandem.wait <= 0.0)

	# 훔친 고블린
	await _set_up("goblin_knife,sword", [Vector2(260, 0), Vector2(300, 200)])
	hero.safe = 99.0
	_check("고블린에게는 보내지 않는다", tandem.prey() == world.foes[1])
	(world.foes[0] as Goblin).stolen = {"gold": 5}
	world.foes[0].enter("flee")
	await _frames(1)
	tandem.press()
	await _frames(2)
	_check("훔친 고블린을 쫓는 동안에는 받지 않는다", mate._thief() != null and not mate.striking())

	# 부를 수 없는 싸움
	world._data.fights[0].mate_strike = false
	await _set_up("sword", [Vector2(200, 0)])
	_hold(world.foes)
	tandem.press()
	await _frames(30)
	_check("다른 싸움에서는 아무 일도 없다", not tandem.on() and not mate.striking() and world.foes[0].state != "reel")
	world.foes[0].hp = 1.0
	await _cut(world.foes[0])
	await _until(func() -> bool: return world.foes.is_empty(), 5.0)
	_check("다른 싸움의 적은 예전처럼 쓰러져 사라진다", world.foes.is_empty() and tandem.blades.is_empty())
	world._data.fights[0].mate_strike = true


# --- 봇 ---

## 예고를 읽어 피하고, 휘청이는 적을 먼저 노리고, 차오르는 대로 동행을 부릅니다.
func _battle(_dt: float) -> Vector2:
	var hero := world.hero
	if hero.hp < 45.0:
		hero.use_quick(0)
	var target: Bandit
	var best := INF
	for foe in world.foes:
		if not foe.can_be_hit():
			continue
		var d := Rules.span(foe.position - hero.position)
		if foe.warning() and _tap <= 0.0:
			var id := foe.get_instance_id()
			if not _fate.has(id) or _fate[id][0] != world.clock - foe.t:
				var known: bool = _fate.has(id) and absf(_fate[id][0] - (world.clock - foe.t)) < 0.05
				if not known:
					_fate[id] = [world.clock - foe.t, randf() >= _slip]
			var danger := d < 150.0 if foe.kind == "sword" else absf(foe.facing.cross(hero.position - foe.position)) < 46.0
			if _fate[id][1] and danger and foe.ripe() > (0.7 if foe.kind == "sword" else 0.88):
				_tap = 0.3
				hero.press("roll")
				var away := (hero.position - foe.position).normalized()
				return away.rotated(1.2) if foe.kind == "sword" else Vector2(-foe.facing.y, foe.facing.x)
		var cost := d - (400.0 if foe.dizzy() > 0.25 else 0.0)
		if cost < best:
			best = cost
			target = foe
	if target == null or not world.fighting:
		return Vector2.ZERO
	if not _alone and world.tandem.wait <= 0.0:
		world.tandem.press()
	var to := target.position - hero.position
	if _calm and target.dizzy() <= 0.0:
		return Vector2.ZERO
	if hero.can_release() and Rules.span(to) < Rules.HEAT.reach:
		hero.press("skill_1")
	if Rules.span(to) < (110.0 if hero.held == "sword" else 190.0):
		if _tap <= 0.0:
			_tap = 0.1 if _slip == 0.0 else 0.3
			hero.press("attack")
		return to.normalized() * 0.01
	return to.normalized()


func _make_film() -> void:
	await _set_up(_film)
	world._data.fights[0].wake_near = 420.0
	_mind = _battle
	var shot := 0
	var since := _every
	var began := world.clock
	while world.clock - began < _sec:
		await _frames(1)
		since += get_process_delta_time()
		if since >= _every - 0.001:
			since = 0.0
			RenderingServer.force_draw(false)
			var image := get_viewport().get_texture().get_image()
			if _near:
				var middle: Vector2 = world.hero.get_global_transform_with_canvas().origin
				var side := Vector2i(640, 460)
				var at := Vector2i(middle - Vector2(320, 290)).clamp(Vector2i.ZERO, image.get_size() - side)
				image = image.get_region(Rect2i(at, side))
			image.save_png(_shots.path_join("%04d.png" % shot))
			shot += 1
	print("%d장, 맞은 횟수 %d, 되찾은 칼 %d" % [shot, _hits, world.tandem.swords()])
