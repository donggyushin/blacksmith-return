extends Node
## 길에서 만나는 몬스터(슬라임, 고블린 둘)의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=mountain_back --monsters [--shots=폴더]
## 산속 맵의 나무 계단 위 빈터에 적을 불러 세우고 봅니다(muster). 맵의 이야기는 빼고 합니다.
## 1. 슬라임: 칼로 베면 같은 색의 작은 둘로 갈라지고 작은 것은 갈라지지 않음, 대검에 닿으면 갈라지지 않고 터짐, 불타는 대검이면 옆의 것까지 잇달아 터짐, 바닥의 불을 밟아도 터짐,
##    떨어질 자리가 미리 보이고 비켜서면 맞지 않음, 갈라진 것까지 모두 없애야 이김
## 2. 단검 고블린: 금화를 낚아채고 달아남, 때리면 쏟고 주우면 그대로 돌아옴, 금화가 없으면 산딸기, 빈털터리면 그냥 물러남, 끝내 놓치면 자루를 흘림, 쓰러져 다시 하면 돌려받음
## 3. 새총 고블린: 돌멩이에 맞으면 킥킥 웃음, 옆으로 비켜서면 맞지 않음, 다가가면 두 번까지 물러남
## 4. 봇: frontier 의 네 싸움(FIGHTS)을 칼과 대검으로 합니다. 다 읽고 피하는 봇은 한 대도 맞지 않아야 합니다.
## 모두 맞으면 MONSTERS OK, 어긋나면 MONSTERS FAIL.
##   --part=slime,knife,sling,bot    그것만 봅니다.   --tries=5  싸움마다 하는 횟수.   --slip=0.35  봇이 예고를 놓치는 비율(난이도를 어림할 때)   --seed=11  운을 바꿈   --arm=sword  봇이 드는 무기   --foes=slime:green,slime  봇이 싸울 짝
##   --film=slime:green,goblin_knife    그 적들과 봇이 싸우는 것을 찍습니다(--shots 와 함께). --every=0.1 은 찍는 간격, --sec=8 은 길이, --stand 는 주인공이 가만히 서 있음, --near 는 사람 둘레만 오려 찍음
##   --spot=2380,2720    그 자리에서 합니다(주인공이 서는 곳). 봇으로 맵의 싸움 자리를 하나씩 살펴볼 때 씁니다.
##   --around=slime:hop    한 몬스터의 한 동작을 여덟 방향으로 늘어놓고 찍습니다.
## 손으로 해 보기: godot --path game -- --map=mountain_back --foes=slime:green,slime:pink:small,goblin_knife,goblin_sling --both

const SPOT := Vector2(940, 1480)      # 산속의 나무 계단 위 빈터
## 몬스터를 만나는 길(frontier)의 네 싸움(초안). 끝의 봇이 이 짜임으로 난이도를 봅니다.
const FIGHTS := [
	"slime:green,slime:yellow",
	"goblin_knife,slime",
	"goblin_sling,slime:pink,slime:mint",
	"goblin_knife,goblin_sling,slime:purple,slime:red",
]

var world: Fight
var _spot := SPOT            # 시험하는 자리
var _move := Vector2.ZERO
var _mind := Callable()      # 봇이 싸우는 동안 움직임을 정하는 함수
var _shots := ""
var _failed := 0
var _parts: Array[String] = ["slime", "knife", "sling", "bot"]
var _tries := 3
var _slip := 0.0
var _arms: Array[String] = ["sword", "great"]
var _fights: Array[String] = []
var _film := ""
var _every := 0.1
var _sec := 8.0
var _stand := false
var _near := false
var _around := ""
var _fate := {}              # 적마다 지금의 예고를 읽었는지
var _tap := 0.0
var _hits := 0
var _last_hp := 100.0


## 맵의 이야기를 빼고, 적어 준 적들과의 싸움 하나로 바꿉니다. 적은 "이름:색:크기" 이고, 주인공의 앞에 반원으로 섭니다.
static func muster(data: Dictionary, list: String) -> void:
	data.erase("plan")
	var spot := spot_of(data)
	data.start = [spot.x, spot.y]
	if data.has("guest"):
		data.guest = [data.guest[0], data.start[0] - 70.0, data.start[1] + 24.0]
	data.fights = [{"enemies": line_up(list, Vector2(data.start[0], data.start[1])), "retry": data.start, "wake_near": 420.0}]


## 싸울 자리(주인공이 서는 곳). --spot=x,y 로 정하고, 적지 않으면 산속은 나무 계단 위의 빈터, 다른 맵은 그 맵의 처음 자리입니다.
static func spot_of(data: Dictionary) -> Vector2:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--spot="):
			var at := arg.trim_prefix("--spot=").split_floats(",")
			return Vector2(at[0], at[1])
	return SPOT if data.picture == "mountain.png" else Vector2(data.start[0], data.start[1])


static func line_up(list: String, from: Vector2) -> Array:
	var names := list.split(",", false)
	var out := []
	for i in names.size():
		var word := names[i].split(":")
		var angle := lerpf(-0.42, 0.42, i / float(names.size() - 1)) if names.size() > 1 else 0.0
		var at := from + Rules.screen(Vector2.from_angle(angle) * (395.0 if word[0] != "goblin_sling" else 470.0))
		var look := {}
		if word.size() > 1 and word[1] != "":
			look.color = word[1]
		if word.size() > 2:
			look.size = word[2]
		out.append([word[0], at.x, at.y, look] if not look.is_empty() else [word[0], at.x, at.y])
	return out


func _ready() -> void:
	seed(11)
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--part="):
			_parts.assign(value.split(","))
		elif arg.begins_with("--tries="):
			_tries = int(value)
		elif arg.begins_with("--slip="):
			_slip = float(value)
		elif arg.begins_with("--foes="):
			_fights = [value]
		elif arg.begins_with("--arm="):
			_arms.assign(value.split(","))
		elif arg.begins_with("--seed="):
			seed(int(value))
		elif arg.begins_with("--film="):
			_film = value
		elif arg.begins_with("--every="):
			_every = float(value)
		elif arg.begins_with("--sec="):
			_sec = float(value)
		elif arg.begins_with("--around="):
			_around = value
		elif arg == "--stand":
			_stand = true
		elif arg == "--near":
			_near = true
	if _fights.is_empty():
		_fights.assign(FIGHTS)
	_spot = spot_of(world._data)
	muster(world._data, _film if _film != "" else "slime")
	for card: String in Coach.CARDS:      # 처음 보는 예고에서 시간이 느려지는 안내를 끕니다
		world.coach.done[card] = true
	await _frames(3)
	if _film != "":
		await _make_film()
	elif _around != "":
		await _pose_around()
	else:
		for part in _parts:
			await call("_part_" + part)
	print("MONSTERS %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


func think(dt: float) -> Vector2:
	_tap -= dt
	if world.hero.hp < _last_hp:
		_hits += 1
	_last_hp = world.hero.hp
	return _mind.call(dt) if _mind.is_valid() else _move


# --- 도구 ---

## 적을 새로 세우고 싸움을 바로 시작합니다. where 를 주면 적마다 그 자리에 섭니다(주인공에게서 잰 바닥의 거리).
func _set_up(list: String, arm := "sword", where: Array = []) -> void:
	world._data.fights[0].enemies = line_up(list, _spot)
	world._data.fights[0].wake_near = 2000.0
	for i in where.size():
		var at: Vector2 = _spot + Rules.screen(where[i])
		world._data.fights[0].enemies[i][1] = at.x
		world._data.fights[0].enemies[i][2] = at.y
	_mind = Callable()
	_move = Vector2.ZERO
	world.hero.bag = Bag.new()
	world.begin(0)
	for id: String in ["sword", "great"]:
		world.hero.own(id)
	world.hero.wield(arm)
	world.hero.cool()
	world.hero.facing = Vector2.RIGHT
	_last_hp = world.hero.hp
	_hits = 0
	_fate.clear()
	await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## 조건이 맞을 때까지 기다립니다. 맞았으면 true, sec 초 안에 맞지 않으면 false.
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


func _slimes() -> Array[WildSlime]:
	var out: Array[WildSlime] = []
	for foe in world.foes:
		if foe is WildSlime and foe.alive():
			out.append(foe)
	return out


func _goblin() -> Goblin:
	for foe in world.foes:
		if foe is Goblin:
			return foe
	return null


## 적의 바로 옆에 서서 한 번 벱니다. 맞은 뒤의 몇 프레임까지 기다립니다.
func _cut(foe: Bandit) -> void:
	var hero := world.hero
	hero.safe = 3.0
	hero.enter("idle")
	hero.position = world.settle(foe.position - Vector2(70, 0))
	hero.facing = (foe.position - hero.position).normalized()
	hero.press("attack")
	await _until(func() -> bool: return hero.state == "attack" and hero._struck, 1.5)
	await _frames(2)


func _shoot(id: String) -> void:
	if _shots == "":
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join(id + ".png"))


# --- 1. 슬라임 ---

func _part_slime() -> void:
	var hero := world.hero
	# 칼: 갈라짐
	await _set_up("slime:green", "sword", [Vector2(90, 0)])
	var big := _slimes()[0]
	big._wait = 9.0
	_check("큰 슬라임은 칼 두 번에 쓰러진다", big.hp == 20 and Rules.SWORD[0].damage == 10)
	await _cut(big)
	_check("한 번 베면 맞고 버틴다", big.alive() and _slimes().size() == 1)
	await _cut(big)
	await _frames(1)
	var halves := _slimes()
	_check("칼로 쓰러뜨리면 같은 색의 작은 둘로 갈라진다", halves.size() == 2 and halves.all(func(s: WildSlime) -> bool: return s.size == "small" and s.color == "green"))
	_check("갈라지는 동안은 베이지 않고, 싸움도 끝나지 않는다", halves.all(func(s: WildSlime) -> bool: return not s.can_be_hit()) and world.fighting)
	await _shoot("split")
	await _until(func() -> bool: return halves.all(func(s: WildSlime) -> bool: return s.can_be_hit()), 2.0)
	var spread := Rules.span(halves[0].position - halves[1].position)
	_check("갈라진 둘은 양옆으로 떨어진다 %d" % spread, spread > 110.0)
	for half in halves:
		half._wait = 9.0
	await _cut(halves[0])
	_check("작은 것은 갈라지지 않고 사라진다", _slimes().size() == 1 and world.fighting)
	await _until(func() -> bool: return halves[1].can_be_hit(), 2.0)
	await _cut(halves[1])
	await _frames(4)
	_check("작은 것까지 모두 없애면 이긴다", _slimes().is_empty() and not world.fighting and world.fight == 1)

	# 식은 대검: 하나만 터짐
	await _set_up("slime:pink,slime:yellow", "great", [Vector2(200, 0), Vector2(330, 0)])
	for one in _slimes():
		one._wait = 9.0
	var target := _slimes()[0]
	var other := _slimes()[1]
	other.position = target.position + Vector2(130, 0)      # 내딛은 대검의 끝(264)은 닿지 않고, 잇달아 터지는 거리(135) 안입니다
	hero.safe = 9.0
	hero.position = target.position - Vector2(200, 0)
	hero.facing = Vector2.RIGHT
	hero.press("attack")
	await _until(func() -> bool: return target.state == "swell", 2.0)
	_check("대검에 닿으면 부푼다", target.state == "swell" and other.state != "swell")
	await _shoot("swell")
	await _frames(30)
	_check("갈라지지 않고 터지며, 식은 대검이면 옆의 것은 멀쩡하다 %d" % _slimes().size(), _slimes().size() == 1 and _slimes()[0] == other)

	# 불타는 대검: 잇달아 터짐
	await _set_up("slime:pink,slime:yellow,slime:purple", "great", [Vector2(200, 0), Vector2(325, 10), Vector2(440, -20)])
	var row := _slimes()
	for one in row:
		one._wait = 9.0
	hero.safe = 9.0
	hero.ablaze = 6.0
	hero.position = row[0].position - Vector2(200, 0)
	hero.facing = Vector2.RIGHT
	hero.press("attack")
	await _until(func() -> bool: return row[0].state == "swell", 2.0)
	_check("처음에는 벤 것만 부푼다", row[0].state == "swell" and row[2].state != "swell")
	await _until(func() -> bool: return _slimes().is_empty(), 3.0)
	_check("불타는 대검이면 옆의 슬라임까지 잇달아 터진다", _slimes().is_empty())

	# 바닥의 불
	await _set_up("slime:blue", "great", [Vector2(300, 0)])
	var walker := _slimes()[0]
	hero.ablaze = 3.0
	world.flames.ring(walker.position, 10.0)
	await _until(func() -> bool: return _slimes().is_empty(), 3.0)
	_check("바닥의 불을 밟아도 터진다", _slimes().is_empty())

	# 덮치기: 서 있으면 맞고, 비켜서면 맞지 않음
	for dodge: bool in [false, true]:
		await _set_up("slime:blue", "sword", [Vector2(200, 0)])
		var jumper := _slimes()[0]
		hero.safe = 0.0
		await _until(func() -> bool: return jumper.state == "warn", 6.0)
		var from := world.clock
		_check("덮치기 전에 떨어질 자리가 보인다", jumper.warning() and jumper.marks()[0].from.distance_to(hero.position) < 6.0)
		await _until(func() -> bool: return jumper.locked, 2.0)
		if dodge:
			_move = Vector2.UP if hero.position.y > _spot.y else Vector2.DOWN
			await _frames(16)
			_move = Vector2.ZERO
		else:
			await _shoot("pounce")
		await _until(func() -> bool: return jumper.state in ["rest", "hop"], 3.0)
		var took := Rules.HERO.hp - hero.hp
		if dodge:
			_check("자리가 굳은 뒤에 걸어서 비켜나면 맞지 않는다", took == 0)
			_check("떨어진 뒤에는 납작해져 틈이 난다 (%s, 거리 %d)" % [jumper.state, Rules.span(hero.position - jumper.position)], jumper.state == "rest")
		else:
			_check("서 있으면 맞는다 %d, 예고 %.2f초" % [took, world.clock - from], took == Rules.SLIME.big.damage and world.clock - from > 1.1)

	# 놀고 있는 동안
	await _set_up("slime:mint", "sword", [Vector2(560, 0)])
	world._data.fights[0].wake_near = 420.0
	world.begin(0)
	var player := _slimes()[0]
	var home := player.position
	var far := 0.0
	var moved := 0
	for i in 420:
		await _frames(1)
		far = maxf(far, Rules.span(player.position - home))
		moved += 1 if player.state == "hop" and player.t == 0.0 else 0
	_check("모르는 동안에는 제자리 둘레에서 통통 튄다 %d" % far, far > 15.0 and far < WildSlime.ROAM + 12.0 and not player.awake and not world.fighting)
	player.catch_fire(1.0)      # 싸움이 시작되기 전에 태워 버림
	await _until(func() -> bool: return world.fight == 1, 3.0)
	_check("싸움이 시작되기 전에 모두 터뜨려도 이긴 것으로 넘어간다", world.fight == 1 and world.foes.is_empty())


# --- 2. 단검 고블린 ---

func _part_knife() -> void:
	var hero := world.hero
	await _set_up("goblin_knife", "sword", [Vector2(240, 0)])
	hero.bag.gold = 50
	var thief := _goblin()
	hero.safe = 0.0
	await _until(func() -> bool: return not thief.stolen.is_empty(), 8.0)
	_check("금화를 낚아챈다 %s" % [thief.stolen], thief.stolen == {"gold": 15} and hero.bag.gold == 35 and hero.hp == Rules.HERO.hp - Rules.GOBLIN_KNIFE.damage)
	await _shoot("snatch")
	await _until(func() -> bool: return Rules.span(thief.position - hero.position) > 300.0, 4.0)
	_check("들고 멀리 달아난다", Rules.span(thief.position - hero.position) > 300.0)
	await _until(func() -> bool: return thief.state == "tease", 6.0)
	_check("멀어지면 돌아서서 놀린다", thief.state == "tease")
	await _frames(20)
	await _shoot("tease")
	hero.position = world.settle(thief.position - Vector2(110, 0))
	await _until(func() -> bool: return thief.state == "start", 1.0)
	_check("놀리다 다가오면 화들짝 놀란다", thief.state == "start")
	await _cut(thief)
	_check("때리면 훔친 것을 쏟는다", thief.stolen.is_empty() and world.loot.lying() >= 4 and world.loot.owed() == 15 and hero.bag.gold == 35)
	await _frames(12)
	await _shoot("spill")
	await _until(func() -> bool: return world.loot.lying() == 0, 1.0)
	for i in 240:      # 쏟아진 것을 찾아다니며 줍습니다
		if world.loot.lying() == 0:
			break
		hero.safe = 1.0
		var piece: Loot.Piece = world.loot._pieces[0]
		_move = (piece.position - hero.position).normalized()
		await _frames(1)
	_move = Vector2.ZERO
	_check("주우면 그대로 돌아온다 %d" % hero.bag.gold, hero.bag.gold == 50 and world.loot.lying() == 0)

	# 산딸기, 빈털터리
	await _set_up("goblin_knife", "sword", [Vector2(200, 0)])
	hero.bag.gold = 0
	hero.bag.add("berry", 5)
	thief = _goblin()
	hero.safe = 0.0
	await _until(func() -> bool: return not thief.stolen.is_empty(), 8.0)
	_check("금화가 없으면 산딸기를 낚아챈다 %s" % [thief.stolen], thief.stolen == {"berry": 3} and hero.bag.count("berry") == 2)
	thief._since_grab = 99.0
	await _until(func() -> bool: return world.foes.is_empty(), 4.0)
	await _until(func() -> bool: return world.loot.lying() == 0, 4.0)
	_check("끝내 놓치면 자루를 흘리고 가고, 싸움이 끝나 모두 돌아온다 %d" % hero.bag.count("berry"), hero.bag.count("berry") == 5 and world.fight == 1)
	await _set_up("goblin_knife", "sword", [Vector2(200, 0)])
	hero.bag.gold = 0
	thief = _goblin()
	hero.safe = 0.0
	await _until(func() -> bool: return hero.hp < Rules.HERO.hp, 8.0)
	await _frames(2)
	_check("빈털터리면 아무것도 들지 않고 물러난다 (%s)" % thief.state, thief.stolen.is_empty() and thief.state == "hop")

	# 쓰러져 다시 하기
	await _set_up("goblin_knife", "sword", [Vector2(200, 0)])
	hero.bag.gold = 40
	thief = _goblin()
	hero.safe = 0.0
	await _until(func() -> bool: return not thief.stolen.is_empty(), 8.0)
	var deaths := world.deaths
	hero.safe = 0.0
	hero.take(999.0, Vector2.DOWN)
	await _until(func() -> bool: return world.deaths > deaths and hero.alive(), 8.0)
	await _frames(3)
	_check("쓰러져 다시 하면 빼앗긴 금화가 돌아와 있다 %d" % hero.bag.gold, hero.bag.gold == 40 and _goblin() != null and _goblin().stolen.is_empty())


# --- 3. 새총 고블린 ---

func _part_sling() -> void:
	var hero := world.hero
	await _set_up("goblin_sling", "sword", [Vector2(380, 0)])
	var shooter := _goblin()
	hero.safe = 0.0
	await _until(func() -> bool: return shooter.state == "warn" and shooter.locked, 8.0)
	_check("겨누는 동안 예고가 보인다", shooter.warning())
	await _shoot("aim")
	await _until(func() -> bool: return hero.hp < Rules.HERO.hp, 4.0)
	await _frames(2)
	_check("서 있으면 돌멩이에 맞고, 고블린은 킥킥 웃는다 (%s)" % shooter.state, hero.hp == Rules.HERO.hp - Rules.GOBLIN_SLING.damage and shooter.state == "giggle")
	await _frames(14)
	await _shoot("giggle")
	await _set_up("goblin_sling", "sword", [Vector2(380, 0)])
	shooter = _goblin()
	hero.safe = 0.0
	await _until(func() -> bool: return shooter.state == "warn" and shooter.locked, 8.0)
	_move = Vector2.UP if hero.position.y > _spot.y else Vector2.DOWN
	await _frames(24)
	_move = Vector2.ZERO
	await _until(func() -> bool: return shooter.state == "idle" and world._arrows.is_empty(), 4.0)
	_check("방향이 굳은 뒤에 걸어서 비켜나면 맞지 않는다", hero.hp == Rules.HERO.hp)
	# 다가가면 물러남
	await _set_up("goblin_sling", "sword", [Vector2(260, 0)])
	shooter = _goblin()
	hero.safe = 9.0
	var hops := 0
	var was := ""
	var caught := -1.0
	for i in 600:
		_move = (shooter.position - hero.position).normalized()
		if shooter.state == "hop" and was != "hop":
			hops += 1
			if hops == 1:
				await _frames(9)
				await _shoot("hop")
		was = shooter.state
		if Rules.span(shooter.position - hero.position) < 80.0 and shooter.can_be_hit():
			caught = i / 60.0
			break
		await _frames(1)
	_move = Vector2.ZERO
	_check("다가가면 깡충 물러나지만 쫓으면 잡힌다 (%d번, %.1f초)" % [hops, caught], hops >= 1 and hops <= 4 and caught > 0.0 and caught < 6.0)
	await _cut(shooter)
	await _cut(shooter)
	await _until(func() -> bool: return world.foes.is_empty(), 4.0)
	_check("두 번 베면 쓰러져 사라지고 이긴다", world.foes.is_empty() and world.fight == 1)


# --- 4. 봇 ---

func _part_bot() -> void:
	for arm in _arms:
		for list in _fights:
			var hits := []
			var times := []
			var lost := 0
			for i in _tries:
				await _set_up(list, arm)
				world.hero.bag.gold = 60
				world.hero.safe = 0.0
				var from := world.clock
				var deaths := world.deaths
				_mind = _fight
				var won: bool = await _until(func() -> bool: return world.fight == 1 or world.deaths > deaths, 90.0)
				if not won or world.deaths > deaths:
					lost += 1
					print("  지거나 끝나지 않음: 주인공 %s, 적 %s" % [world.hero.position, world.foes.map(func(f: Bandit) -> String: return "%s %s %s 체력 %d" % [f.kind, f.state, f.position, f.hp])])
				hits.append(_hits)
				times.append(snappedf(world.clock - from, 0.1))
				_mind = Callable()
				await _until(func() -> bool: return world.loot.lying() == 0, 4.0)
				if world.hero.bag.gold != 60:
					_check("싸움이 끝나면 금화가 그대로다 %d" % world.hero.bag.gold, false)
			var line := "%s  %s  맞은 횟수 %s  걸린 시간 %s  진 판 %d" % [arm, list, hits, times, lost]
			if _slip == 0.0:
				_check("다 읽고 피하는 봇은 한 대도 맞지 않는다: " + line, hits.max() == 0 and lost == 0)
			else:
				print(line)


## 한 프레임의 움직임. 예고 안에 있으면 빠져나가고, 아니면 가까운 적에게 다가가 칩니다.
func _fight(_dt: float) -> Vector2:
	var hero := world.hero
	if not world.fighting or not hero.alive():
		return Vector2.ZERO
	for foe in world.foes:      # 예고마다 한 번만 읽을지 놓칠지 정합니다
		if not foe.warning() and foe.state != "strike":
			_fate.erase(foe)
		elif not _fate.has(foe):
			_fate[foe] = randf() >= _slip
	if _in_danger(hero.position, 0.0):
		var best := Vector2.ZERO
		var most := -INF
		for i in 16:
			var way := Vector2.from_angle(TAU * i / 16.0)
			var score := 0.0
			for far: float in [34.0, 68.0, 102.0]:
				var at := hero.position + way * far
				if world.settle(at).distance_to(at) > 4.0:
					score -= 3.0
				score -= 1.0 if _in_danger(at, 6.0) else 0.0
			if score > most:
				most = score
				best = way
		if _tap <= 0.0 and _soon(hero.position) < 0.16:      # 걸어서는 늦었으면 구릅니다
			_tap = 0.3
			hero.press("roll")
		return best
	var target: Bandit
	var least := INF
	for foe in world.foes:
		if not foe.can_be_hit():
			continue
		var worth := Rules.span(foe.position - hero.position) + (260.0 if foe.kind == "goblin_sling" else 0.0)
		if foe is Goblin and not (foe as Goblin).stolen.is_empty():
			worth -= 400.0
		if worth < least:
			least = worth
			target = foe
	if target == null:
		return Vector2.ZERO
	var to := target.position - hero.position
	var reach := 104.0 if hero.held == "sword" else 170.0
	if hero.can_release() and Rules.span(to) < Rules.HEAT.reach:
		hero.press("skill_1")
	if Rules.span(to) < reach:
		if _tap <= 0.0 and not _coming(hero.position):
			_tap = 0.1 if _slip == 0.0 else 0.22
			hero.press("attack")
		return to.normalized() * 0.01
	if target is Goblin and not (target as Goblin).stolen.is_empty() and Rules.span(to) < 330.0 and _tap <= 0.0:
		_tap = 0.75
		hero.press("roll")
	if not world.open_line(hero.position, target.position):      # 턱 너머면 사람처럼 돌아갑니다
		for spot: Vector2 in world.way_to(hero.position, target.position):
			if spot.distance_to(hero.position) > 24.0:
				to = spot - hero.position
				break
	if _in_danger(hero.position + to.normalized() * 20.0, 14.0):      # 예고 안으로 걸어 들어가지 않습니다
		return Vector2.ZERO
	return to.normalized()


## 그 자리가 지금 읽은 예고의 안인지. more 는 넉넉히 두는 여유입니다.
func _in_danger(at: Vector2, more: float) -> bool:
	return _soon(at, more) < INF


## 그 자리에 다음 공격이 닿기까지의 시간. 닿지 않으면 INF.
func _soon(at: Vector2, more := 0.0) -> float:
	var hero := world.hero
	var out := INF
	for foe in world.foes:
		if not _fate.get(foe, false):
			continue
		if foe is WildSlime:
			if Rules.span(at - (foe as WildSlime)._to) < float(foe.rules.land) + hero.radius * 0.5 + 8.0 + more:
				out = minf(out, foe.rules.warn + foe.rules.fly - foe.t if foe.state == "warn" else foe.rules.fly - foe.t)
		elif foe.kind == "goblin_knife":
			if Rules.in_lane(foe.position, foe.facing, at, hero.radius + 10.0 + more, 0.0, foe.rules.dash + 30.0, foe.rules.wide):
				out = minf(out, foe.rules.warn - foe.t + 0.05 if foe.state == "warn" else 0.0)
		elif foe.locked and Rules.in_lane(foe.position, foe.facing, at, hero.radius + 8.0 + more, 0.0, 900.0, 16.0):
			out = minf(out, foe.rules.warn - foe.t + Rules.span(at - foe.position) / foe.rules.stone_speed)
	for arrow in world._arrows:
		if _slip == 0.0 and Rules.in_lane(arrow.position, arrow.way, at, hero.radius + 8.0 + more, 0.0, 900.0, 16.0):
			out = minf(out, Rules.span(at - arrow.position) / arrow.speed)
	return out


## 지금 휘두르기 시작하면 끝나기 전에 맞을 공격이 있는지.
func _coming(at: Vector2) -> bool:
	return _soon(at, 10.0) < 0.5


# --- 찍기 ---

func _make_film() -> void:
	world.hero.bag.gold = 60
	for id: String in ["sword", "great"]:
		world.hero.own(id)
	world.hero.wield("great" if "--great" in OS.get_cmdline_user_args() else "sword")
	if "--ablaze" in OS.get_cmdline_user_args():
		world.hero.wield("great")
		world.hero.ablaze = 30.0
	world._data.fights[0].wake_near = 2000.0
	if not _stand:
		_mind = _fight
	var next := 0.0
	var shot := 0
	var from := world.clock
	while world.clock - from < _sec:
		if world.clock - from >= next:
			next += _every
			shot += 1
			if _shots != "":
				RenderingServer.force_draw(false)
				var image := get_viewport().get_texture().get_image()
				if _near:
					image = _crop(image)
				image.save_png(_shots.path_join("%04d.png" % shot))
		await _frames(1)


## 주인공과 적을 모두 담는 네모만 오립니다.
func _crop(image: Image) -> Image:
	var middle := world.hero.position
	for foe in world.foes:
		middle += foe.position
	middle /= world.foes.size() + 1.0
	var at := world.get_viewport().get_canvas_transform() * middle
	var size := Vector2i(900, 520)
	var corner := (Vector2i(at) - size / 2 - Vector2i(0, 60)).clamp(Vector2i.ZERO, image.get_size() - size)
	return image.get_region(Rect2i(corner, size))


## 한 동작의 모든 장을 방향마다 한 줄로 늘어놓고 찍습니다. --around=goblin_knife:down
func _pose_around() -> void:
	var word := _around.split(":")
	world.hud.visible = false
	world.hero.visible = false
	if world.guest:
		world.guest.visible = false
	for foe: Bandit in world.foes.duplicate():
		world.remove(foe)
	var board := Node2D.new()
	board.z_index = 50
	world.add_child(board)
	var ways := [Vector2.DOWN, Vector2(1, 1), Vector2.RIGHT, Vector2(1, -1), Vector2.UP, Vector2(-1, -1), Vector2.LEFT, Vector2(-1, 1)]
	var count := Figure.frames(word[0], word[1])
	for j in ways.size():
		for i in count:
			var figure := Figure.new()
			board.add_child(figure)
			figure.setup(word[0], true)
			figure.position = world._camera.get_screen_center_position() + Vector2((i - count * 0.5 + 0.5) * 124.0, (j - 3.0) * 128.0)
			figure.show_frame(word[1], i, Rules.screen(ways[j].normalized()).normalized())
	await _frames(2)
	await _shoot("around_%s_%s" % [word[0], word[1]])
