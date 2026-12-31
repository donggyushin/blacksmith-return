extends Node
## 길에서 만나는 몬스터(슬라임, 고블린 둘)의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=mountain_back --monsters [--shots=폴더]
## 산속 맵의 나무 계단 위 빈터에 적을 불러 세우고 봅니다(muster). 맵의 이야기는 빼고 합니다.
## 1. 슬라임: 칼로 베면 같은 색의 작은 둘로 갈라지고 작은 것은 갈라지지 않음, 대검에 닿으면 갈라지지 않고 터짐, 불타는 대검이면 옆의 것까지 잇달아 터짐, 바닥의 불을 밟아도 터짐,
##    떨어질 자리가 미리 보이고 비켜서면 맞지 않음, 갈라진 것까지 모두 없애야 이김
## 2. 단검 고블린: 금화를 낚아채고 달아남, 때리면 쏟고 주우면 그대로 돌아옴, 금화가 없으면 산딸기, 빈털터리면 그냥 물러남, 끝내 놓치면 자루를 흘림, 쓰러져 다시 하면 돌려받음
## 3. 새총 고블린: 돌멩이에 맞으면 킥킥 웃음, 옆으로 비켜서면 맞지 않음, 다가가면 두 번까지 물러남
## 4. 봇: frontier 의 네 싸움(FIGHTS)을 칼과 대검으로 합니다. 다 읽고 피하는 봇은 한 대도 맞지 않아야 합니다.
## 5. 동행(mate, 동행이 있는 맵에서만): 주인공과 적 사이에 끼지 않고 비켜서 있음, 낚아챈 직후에는 막아 주지 않음, 몰아오면 발을 걸어 넘어뜨리고 훔친 것이 쏟아짐, 엎어진 채로도 베임,
##    한 싸움에 두 번까지, 싸움이 끝나면 다시 따라옴
## 모두 맞으면 MONSTERS OK, 어긋나면 MONSTERS FAIL.
## 6. 놓인 자리(packs, 넓은 길의 맵에서만): 맵에 적힌 무리마다 길을 따라 다가가 봇이 싸웁니다. 다 읽고 피하는 봇은 한 대도 맞지 않아야 합니다.
##   --part=slime,knife,sling,bot,mate,packs    그것만 봅니다. herd 는 훔친 고블린을 동행 쪽으로 모는 사람과 그냥 쫓기만 하는 사람이 얼마나 자주 걸리게 하는지 견줍니다.   --tries=5  싸움마다 하는 횟수.   --slip=0.35  봇이 예고를 놓치는 비율(난이도를 어림할 때)   --seed=11  운을 바꿈   --arm=sword  봇이 드는 무기   --foes=slime:green,slime  봇이 싸울 짝
##   --film=slime:green,goblin_knife    그 적들과 봇이 싸우는 것을 찍습니다(--shots 와 함께). --herd 는 훔친 고블린을 동행 쪽으로 몰아 봅니다. --every=0.1 은 찍는 간격, --sec=8 은 길이, --stand 는 주인공이 가만히 서 있음, --near 는 사람 둘레만 오려 찍음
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
var _late := 1.2             # 빼앗긴 뒤 쫓기 시작할 때까지
var _robbed := false
var _waited := 0.0
var _fate := {}              # 적마다 지금의 예고를 읽었는지
var _real: Array = []         # 맵에 본디 적혀 있던 싸움
var _tap := 0.0
var _hits := 0
var _last_hp := 100.0


## 맵의 이야기를 빼고, 적어 준 적들과의 싸움 하나로 바꿉니다. 적은 "이름:색:크기" 이고, 주인공의 앞에 반원으로 섭니다. 늑대가 넷이 넘으면 둘레에 고르게 섭니다.
static func muster(data: Dictionary, list: String) -> void:
	data.erase("plan")
	var spot := spot_of(data)
	data.start = [spot.x, spot.y]
	if data.has("guest"):
		data.guest = [data.guest[0], data.start[0] - 70.0, data.start[1] + 24.0]
	data.fights = [{"enemies": line_up(list, Vector2(data.start[0], data.start[1])), "retry": data.start, "wake_near": 420.0, "mate_strike": "--mate" in OS.get_cmdline_user_args()}]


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
	var pack := Array(names).filter(func(one: String) -> bool: return one.get_slice(":", 0) == "wolf").size()
	for i in names.size():
		var word := names[i].split(":")
		var angle := lerpf(-0.42, 0.42, i / float(names.size() - 1)) if names.size() > 1 else 0.0
		var far := 395.0 if word[0] != "goblin_sling" else 470.0
		if word[0] == "wolf" and pack > 3:      # 늑대 떼는 둘레에 고르게 섭니다
			angle = TAU * i / names.size()
			far = 450.0
		var at := from + Rules.screen(Vector2.from_angle(angle) * far)
		var look := {}
		if word.size() > 1 and word[1] == "pot":      # 냄비를 쓴 졸개: sword:pot
			look.pot = true
		elif word.size() > 1 and word[1] != "":
			look.color = word[1]
		if word.size() > 2:
			look.size = word[2]
		out.append([word[0], at.x, at.y, look] if not look.is_empty() else [word[0], at.x, at.y])
	return out


func _ready() -> void:
	_read_args()
	if _fights.is_empty():
		_fights.assign(FIGHTS)
	await _open("slime")
	if _film != "":
		await _make_film()
	elif _around != "":
		await _pose_around()
	else:
		for part in _parts:
			await call("_part_" + part)
	print("MONSTERS %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


func _read_args() -> void:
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
		elif arg.begins_with("--late="):
			_late = float(value)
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


## 맵의 이야기를 빼고 빈터를 엽니다. 처음에는 foes 가 서 있습니다.
func _open(foes: String) -> void:
	_spot = spot_of(world._data)
	_real = world._data.fights.duplicate(true)
	muster(world._data, _film if _film != "" else foes)
	for card: String in Coach.CARDS:      # 처음 보는 예고에서 시간이 느려지는 안내를 끕니다
		world.coach.done[card] = true
	await _frames(3)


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
	var open := world.settle(_spot + Vector2(560, 0)).distance_to(_spot + Vector2(560, 0)) < 2.0
	await _set_up("slime:mint", "sword", [Vector2(560 if open else -560, 0)])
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
	# 넓은 길에서는 돌멩이가 멀리 날아가는 동안 다음 것을 쏘므로, 첫 돌멩이가 지나갈 때까지만 봅니다
	await _until(func() -> bool: return shooter.state != "warn" and (world._arrows.is_empty() or world._arrows[0].position.x < hero.position.x - 60.0), 4.0)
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


# --- 6. 놓인 자리 ---

func _part_packs() -> void:
	if not _real[0].get("wild", false):
		_check("무리마다 따로 사는 맵에서 합니다", false)
		return
	var packs := {}      # 무리마다 [가운데, 짜임]
	for row: Array in _real[0].enemies:
		var pack: Array = packs.get_or_add(int(row[3].pack), [[], []])
		pack[0].append(Vector2(row[1], row[2]))
		pack[1].append(row[0])
	var road := []      # 길을 따라 40px 마다 한 점
	for line: Array in [world._data.route, world._data.side]:
		for i in range(1, line.size()):
			var from := Fight._point(line[i - 1])
			var to := Fight._point(line[i])
			for k in int(from.distance_to(to) / 40.0):
				road.append(world.settle(from.move_toward(to, k * 40.0)))
	for arm in _arms:
		for index: int in packs:
			var middle: Vector2 = packs[index][0].reduce(func(a: Vector2, b: Vector2) -> Vector2: return a + b) / packs[index][0].size()
			var hits := []
			var times := []
			var trips := 0
			var lost := 0
			for i in _tries:
				await _set_up("slime", arm)
				world._data.fights = _real.duplicate(true)
				world.begin(0)
				world.hero.wield(arm)
				world.hero.bag.gold = 60
				# 길에서 걸어 들어옵니다. 판마다 다른 쪽에서 옵니다
				var gates := road.filter(func(at: Vector2) -> bool: return Rules.span(at - middle) < 760.0 and world.foes.all(func(foe: Bandit) -> bool: return Rules.span(at - foe.position) > Rules.WILD.near + 20.0))
				if gates.is_empty():
					_check("무리 %d 로 걸어 들어갈 길이 있다" % index, false)
					return
				world.hero.position = gates[i * gates.size() / _tries]
				if world.guest:
					world.guest.position = world.settle(world.hero.position + Vector2(-60, 30))
				world.hero.safe = 0.0
				_last_hp = world.hero.hp
				_hits = 0
				_mind = func(dt: float) -> Vector2: return _fight(dt) if world.fighting else _way(middle)
				var from := 0.0
				var deaths := world.deaths
				await _until(func() -> bool: return world.fighting, 12.0)
				from = world.clock
				var won: bool = await _until(func() -> bool:
					trips = maxi(trips, world.guest.trips if world.guest else 0)
					return world.won(index) or world.deaths > deaths, 90.0)
				if not won or world.deaths > deaths:
					lost += 1
					print("  지거나 끝나지 않음: 주인공 %s, 적 %s" % [world.hero.position, world.foes.filter(func(f: Bandit) -> bool: return f.awake).map(func(f: Bandit) -> String: return "%s %s %s 체력 %d" % [f.kind, f.state, f.position, f.hp])])
				hits.append(_hits)
				times.append(snappedf(world.clock - from, 0.1))
				_mind = Callable()
				await _until(func() -> bool: return world.loot.lying() == 0, 4.0)
				if won and world.hero.bag.gold != 60:
					_check("싸움이 끝나면 금화가 그대로다 %d" % world.hero.bag.gold, false)
			var line := "%s  무리 %d %s  맞은 횟수 %s  걸린 시간 %s  진 판 %d  한 판에 발을 건 횟수 많아야 %d" % [arm, index, packs[index][1], hits, times, lost, trips]
			if _slip == 0.0:
				_check("다 읽고 피하는 봇은 한 대도 맞지 않는다: " + line, hits.max() == 0 and lost == 0)
			else:
				print(line)


## 한 프레임의 움직임. 예고 안에 있으면 빠져나가고, 아니면 가까운 적에게 다가가 칩니다.
func _fight(_dt: float) -> Vector2:
	var hero := world.hero
	if not world.fighting or not hero.alive():
		return Vector2.ZERO
	_heed()
	if _in_danger(hero.position, 0.0):
		return _flee()
	var target: Bandit
	var least := INF
	for foe in world.foes:
		if not foe.can_be_hit() or not foe.awake or not _wants(foe):
			continue
		var worth := Rules.span(foe.position - hero.position) + (260.0 if foe.kind == "goblin_sling" else 0.0)
		if foe is Goblin and not (foe as Goblin).stolen.is_empty():
			worth -= 400.0
		if foe is Beast and (foe as Beast).gap > 0.0:      # 틈이 난 괴물부터 벱니다
			worth -= 260.0
		worth += _taste(foe)
		if worth < least:
			least = worth
			target = foe
	if target == null:
		return _wait_way()
	var to := target.position - hero.position
	var reach := 104.0 if hero.held == "sword" else 170.0
	if hero.can_release() and _may_burn() and Rules.span(to) < Rules.HEAT.reach:
		hero.press("skill_1")
	if Rules.span(to) < reach:
		if _tap <= 0.0 and not _coming(hero.position):
			_tap = 0.1 if _slip == 0.0 else 0.22
			hero.press("attack")
		return to.normalized() * 0.01
	if target is Goblin and not (target as Goblin).stolen.is_empty() and Rules.span(to) < 330.0 and _tap <= 0.0:
		_tap = 0.75
		hero.press("roll")
	var way := _way(target.position)
	return Vector2.ZERO if _in_danger(hero.position + way * 20.0, 14.0) else way      # 예고 안으로 걸어 들어가지 않습니다


## 봇이 지금 치러 갈 적인지. 넷이 함께 싸우는 시험(allies.gd)이 멀리서 맴도는 늑대를 뺍니다.
func _wants(_foe: Bandit) -> bool:
	return true


## 봇이 칠 적을 고를 때 foe 를 이만큼 더 먼 것으로 칩니다. 불을 지키는 시험(vigil.gd)이 불가의 갑옷부터 치게 합니다.
func _taste(_foe: Bandit) -> float:
	return 0.0


## 대검의 불을 지금 풀어도 되는지. 불을 지키는 시험은 화로 곁에서만 풉니다.
func _may_burn() -> bool:
	return true


## 치러 갈 적이 없을 때 갈 쪽.
func _wait_way() -> Vector2:
	return Vector2.ZERO


## 읽은 예고의 안에 서 있을 때 빠져나갈 쪽.
func _flee() -> Vector2:
	var hero := world.hero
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


## 예고마다 한 번만 읽을지 놓칠지 정합니다.
func _heed() -> void:
	for foe in world.foes:
		if not foe.warning() and foe.state != "strike":
			_fate.erase(foe)
		elif not _fate.has(foe):
			_fate[foe] = randf() >= _slip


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
		if foe is Beast:
			if (foe as Beast).reaches(at, hero.radius + more):
				out = minf(out, (foe as Beast).left())
		elif foe is WildSlime:
			if Rules.span(at - (foe as WildSlime)._to) < float(foe.rules.land) + hero.radius * 0.5 + 8.0 + more:
				out = minf(out, foe.rules.warn + foe.rules.fly - foe.t if foe.state == "warn" else foe.rules.fly - foe.t)
		elif foe.kind == "goblin_knife":
			if Rules.in_lane(foe.position, foe.facing, at, hero.radius + 10.0 + more, 0.0, foe.rules.dash + 30.0, foe.rules.wide):
				out = minf(out, foe.rules.warn - foe.t + 0.05 if foe.state == "warn" else 0.0)
		elif foe.locked and Rules.in_lane(foe.position, foe.facing, at, hero.radius + 8.0 + more, 0.0, 900.0, 16.0):
			out = minf(out, foe.rules.warn - foe.t + Rules.span(at - foe.position) / ((foe as Goblin).pace() if foe is Goblin else float(foe.rules.stone_speed)))
	for arrow in world._arrows:
		if _slip == 0.0 and Rules.in_lane(arrow.position, arrow.way, at, hero.radius + 8.0 + more, 0.0, 900.0, 16.0):
			out = minf(out, Rules.span(at - arrow.position) / arrow.speed)
	return out


## 지금 휘두르기 시작하면 끝나기 전에 맞을 공격이 있는지.
func _coming(at: Vector2) -> bool:
	return _soon(at, 10.0) < 0.5


# --- 5. 동행 ---

func _part_mate() -> void:
	var hero := world.hero
	var mate := world.guest
	if mate == null:
		_check("동행이 있는 맵에서 합니다", false)
		return
	for list: String in ["slime:green,slime:yellow", "goblin_sling,slime:pink,slime:mint", "goblin_knife,goblin_sling,slime:purple,slime:red"]:
		await _set_up(list)
		_mind = _fight
		var seen := 0
		var out := 0
		var between := 0
		var across := 0
		var turned := 0
		for i in 60 * 14:
			hero.safe = 1.0
			await _frames(1)
			if i < 100 or not mate.fights() or mate.ready_to_trip > 0.0:
				continue
			seen += 1
			var here := Rules.ground(mate.position - hero.position)
			if here.length() < 105.0 or here.length() > 420.0:
				out += 1
			var near: Bandit = mate._nearest_foe()
			if mate._still > 0.4 and mate.facing.dot((near.position - mate.position).normalized()) < 0.6:
				turned += 1
			for foe in world.foes:
				var to := Rules.ground(foe.position - hero.position)
				if foe.awake and foe.alive() and Geometry2D.get_closest_point_to_segment(here, to * 0.15, to * 0.9).distance_to(here) < 40.0:
					between += int(mate._speed < 40.0)
					across += int(mate._speed >= 40.0)
					break
		_mind = Callable()
		_check("%s: 떨어진 거리가 벗어난 때 %d%%, 사이에 서 있는 때 %d%%, 사이를 지나가는 때 %d%%, 서서 다른 데를 본 때 %d%% (%d프레임)" % [
				list, out * 100 / maxi(seen, 1), between * 100 / maxi(seen, 1), across * 100 / maxi(seen, 1), turned * 100 / maxi(seen, 1), seen],
			seen > 60 and out * 100 <= seen * 15 and between * 100 <= seen * 3 and across * 100 <= seen * 20 and turned * 100 <= seen * 4)
	# 낚아챈 직후에는 곁을 스쳐도 걸지 않습니다
	var thief := await _chase_by(0.1)
	await _frames(24)
	_check("낚아챈 직후에는 곁을 지나가도 발을 걸지 않는다 (%s)" % thief.state, thief.state == "flee" and mate.trips == 0 and mate.ready_to_trip == 0.0)
	# 채비한 뒤에 곁을 지나면 넘어집니다
	thief = await _chase_by(Rules.MATE.ready)
	_check("채비를 하면 몰아오라고 부른다 %s" % [world.speech.showing()], world.speech.showing().has(Companion.LINES.call[0]))
	await _until(func() -> bool: return thief.state == "trip", 1.0)
	_check("채비한 뒤에 곁을 지나면 발에 걸린다", thief.state == "trip" and mate.trips == 1 and mate._leg > 0.0)
	await _frames(8)
	await _shoot("trip")
	await _until(func() -> bool: return thief.state == "sprawl", 1.0)
	_check("엎어지며 훔친 것을 모두 쏟는다", thief.stolen.is_empty() and world.loot.owed() == 15 and hero.bag.gold == 35)
	await _frames(6)
	await _shoot("sprawl")
	var hp := thief.hp
	thief.take(5.0, Vector2.RIGHT, 20.0, false)
	await _frames(2)
	_check("엎어진 채로도 베이고, 가볍게 베이면 그대로 엎어져 있다 (%s)" % thief.state, thief.can_be_hit() and thief.hp == hp - 5.0 and thief.state == "sprawl")
	await _until(func() -> bool: return thief.state == "idle", 3.0)
	_check("때리지 않으면 도로 일어난다", thief.state == "idle" and thief.hp == hp - 5.0)
	# 두 번까지
	for i in 2:
		thief.stolen = {"gold": 5}
		await _run_by(thief, Rules.MATE.ready)
		await _frames(40)
		_check("%d번째는 %s" % [i + 2, "또 걸린다" if i == 0 else "걸지 않는다"], mate.trips == 2 and (thief.stolen.is_empty() == (i == 0)))
		await _until(func() -> bool: return thief.state == "idle", 3.0)
	# 부르는 대로 몰면 걸리고, 가만히 있으면 저 혼자 막아 주지 않습니다
	var tale := await _promise(true, 6)
	_check("고리가 찬 뒤에 몰면 발에 걸린다 (부름 %d번, 걸림 %d번, 그 전에 직접 벰 %d번)" % tale, tale[0] >= 4 and tale[1] >= 2 and tale[1] + tale[2] >= tale[0] - 1)
	tale = await _promise(false, 2)
	_check("가만히 서 있으면 저 혼자 막아 주지 않는다 (부름 %d번, 걸림 %d번)" % tale.slice(0, 2), tale[0] >= 1 and tale[1] == 0)
	# 끝나면 다시 따라옵니다
	thief = await _chase_by(0.1)
	thief.stolen = {}
	thief.take(99.0, Vector2.RIGHT, 40.0, true)
	await _until(func() -> bool: return world.fight == 1, 4.0)
	await _until(func() -> bool: return world.foes.is_empty(), 4.0)
	hero.position = _spot
	await _frames(150)
	_check("싸움이 끝나면 다시 곁으로 온다 %d" % Rules.span(mate.position - hero.position), mate.following and not mate.fights() and Rules.span(mate.position - hero.position) < 150.0)


## 빼앗긴 뒤 멀찍이 따라가다가, 동행이 자리를 잡고 부르면 몹니다(push). push 가 아니면 그때부터 서 있습니다. [부른 횟수, 걸린 횟수, 걸리기 전에 직접 벤 횟수]
func _promise(push: bool, tries: int) -> Array:
	var mate := world.guest
	var called := 0
	var caught := 0
	var cut := 0
	var turn := randf()      # 씨(--seed)를 바꾸면 다른 각도에서 만납니다
	for i in tries:
		await _set_up("goblin_knife", "sword", [Vector2.from_angle(TAU * (i + turn) / tries) * 330.0])
		world.hero.bag.gold = 60
		_mind = _keep_off
		if not await _until(func() -> bool: return mate._thief() != null and mate._thief().state == "tease" and mate.ready_to_trip >= 1.0, 18.0):
			continue
		_mind = func(_dt: float) -> Vector2: return Vector2.ZERO
		called += 1
		if push:
			_mind = _fight
			await _until(func() -> bool: return mate.trips > 0 or mate._thief() == null, 3.0)
		else:
			await _until(func() -> bool: return mate.trips > 0 or mate._thief() == null, 15.0)
		caught += mini(mate.trips, 1)
		cut += int(mate.trips == 0 and (_goblin() == null or _goblin().hp < Rules.GOBLIN_KNIFE.hp))
	_mind = Callable()
	return [called, caught, cut]


## 훔친 고블린을 놓치지 않을 만큼만 따라갑니다. 고블린이 멈춰 서서 놀릴 만큼은 떨어져 있습니다.
func _keep_off(_dt: float) -> Vector2:
	var thief := world.guest._thief()
	if thief == null or Rules.span(thief.position - world.hero.position) < Rules.GOBLIN_KNIFE.safe + 20.0:
		return Vector2.ZERO
	return _way(thief.position)


## 금화 15닢을 훔친 고블린이 동행의 곁을 지나 달아나게 합니다. since 는 낚아챈 뒤 지난 시간입니다.
func _chase_by(since: float) -> Goblin:
	await _set_up("goblin_knife", "sword", [Vector2(200, 0)])
	var thief := _goblin()
	world.hero.bag.gold = 35
	thief.stolen = {"gold": 15}
	await _frames(20)
	await _run_by(thief, since)
	return thief


func _run_by(thief: Goblin, since: float) -> void:
	var hero := world.hero
	var mate := world.guest
	hero.safe = 9.0
	mate._speed = 0.0
	mate.ready_to_trip = 1.0 if since >= Rules.MATE.ready else 0.0
	mate.position = world.settle(_spot + Vector2(60, 0))
	mate._post = mate.position
	mate._way.clear()
	thief.position = mate.position - Vector2(120, 0)
	hero.position = mate.position - Vector2(320, 0)
	thief._hero_was = Vector2.INF
	thief._chased = 1.0
	thief._since_grab = since
	thief._tease_in = 9.0
	thief._pick_in = 0.0
	thief._way = Vector2.RIGHT
	thief.enter("flee")
	await _frames(3)


## 훔친 고블린을 동행 쪽으로 모는 사람과 그냥 쫓기만 하는 사람. 몰면 자주 걸리고, 쫓기만 하면 어쩌다 걸려야 합니다.
func _part_herd() -> void:
	var minds := {"가만히 선 사람": func(_dt: float) -> Vector2: return Vector2.ZERO, "걸어서 쫓는 사람": _follow_thief, "굴러서 쫓는 사람": _fight, "자리를 보고 모는 사람": _herd}
	for who: String in minds:
		var ends := {"발에 걸림": 0, "직접 잡음": 0, "놓침": 0}
		var took := []
		var along := 0      # 동행이 자리도 잡지 않은 채 고블린의 바로 옆을 달리는 때. 길면 왜 잡지 않는지 어색해 보입니다
		var all := 0
		var turn := randf()
		for i in _tries:
			await _set_up("goblin_knife", "sword", [Vector2.from_angle(TAU * (i + turn) / _tries) * 330.0])
			world.hero.bag.gold = 60
			var mate := world.guest
			_mind = Callable()      # 가만히 서서 먼저 빼앗깁니다
			await _until(func() -> bool: return mate._thief() != null, 12.0)
			_mind = func(_dt: float) -> Vector2: return Vector2.ZERO      # 다른 적과 싸우느라 조금 늦게 쫓습니다
			await _until(func() -> bool: return mate._thief() != null and mate._thief().at_large() > _late, 6.0)
			_mind = minds[who]
			var from := world.clock
			while mate._thief() != null and world.fight == 0:
				world.hero.safe = 1.0
				await _frames(1)
				if mate._thief() != null:
					all += 1
					along += int(mate._speed > 120.0 and Rules.span(mate._thief().position - mate.position) < 90.0)
			took.append(snappedf(world.clock - from, 0.1))
			var goblin := _goblin()
			ends["발에 걸림" if mate.trips > 0 else ("놓침" if goblin == null or goblin.state == "away" else "직접 잡음")] += 1
			_mind = Callable()
		print("%s: %s  나란히 달린 때 %d%%  걸린 시간 %s" % [who, ends, along * 100 / maxi(all, 1), took])


## 구르지 않고 훔친 고블린의 뒤만 따라갑니다.
func _follow_thief(dt: float) -> Vector2:
	var thief := world.guest._thief()
	if thief == null:
		return _fight(dt)
	var to := thief.position - world.hero.position
	if Rules.span(to) < 100.0 and _tap <= 0.0:
		_tap = 0.2
		world.hero.press("attack")
	return to.normalized()


## 가만히 서서 한 번 빼앗기고, _late 초 뒤부터 몹니다(찍을 때).
func _robbed_herd(dt: float) -> Vector2:
	var thief := world.guest._thief()
	_robbed = _robbed or (thief != null and thief.at_large() > _late)
	return _herd(dt) if _robbed else Vector2.ZERO


## 고블린이 멈춰 서서 놀리는 동안 동행이 자리를 잡기를 기다렸다가, 고블린을 사이에 두고 그쪽으로 몹니다. 비켜나 있으면 그새 맞은편으로 돌아갑니다. 달아나는 동안에는 그냥 쫓습니다.
func _herd(dt: float) -> Vector2:
	var hero := world.hero
	var mate := world.guest
	var thief := mate._thief()
	if thief == null:
		return _fight(dt)
	var to := thief.position - hero.position
	if Rules.span(to) < 104.0:
		return _fight(dt)
	if thief.state != "tease":
		_waited = 0.0
		return _fight(dt)
	_waited += dt
	var on := Rules.ground((mate._post if mate._post != Vector2.INF else mate.position) - thief.position).normalized()
	var good := Rules.ground(to).normalized().dot(on) > 0.8
	if (mate.ready_to_trip >= 1.0 and good) or _waited > 2.0:
		return _fight(dt)
	return Vector2.ZERO if good else _way(world.settle(thief.position - Rules.screen(on) * maxf(260.0, minf(Rules.span(to), 330.0))))


## at 으로 가는 쪽. 막혀 있으면 사람처럼 돌아갑니다.
func _way(at: Vector2) -> Vector2:
	var from := world.hero.position
	if not world.free_line(from, at):
		for spot: Vector2 in world.way_to(from, at):
			if spot.distance_to(from) > 24.0:
				return (spot - from).normalized()
	return (at - from).normalized() if at.distance_to(from) > 12.0 else Vector2.ZERO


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
		_mind = _robbed_herd if "--herd" in OS.get_cmdline_user_args() else _fight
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
				image.save_png(_shots.path_join("%04d%s.png" % [shot, _doing()]))
		await _frames(1)


## 찍은 파일의 이름 끝에 적을 것. 넷이 함께 싸우는 시험(allies.gd)이 씁니다.
func _doing() -> String:
	return ""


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
