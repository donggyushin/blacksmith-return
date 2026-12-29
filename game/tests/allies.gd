extends "res://tests/monsters.gd"
## 넷이 함께 싸우는 전투의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=den --allies --party --spot=1300,1150 [--shots=폴더]
## 넓게 트인 공터에서 합니다(좁은 길에서는 큰 공격을 걸어서 비킬 데가 없음). 다른 맵에서도 되고, 들이받게 하는 자리만 공터에서만 봅니다.
## 한 판 해 보기: godot --path game -- --map=frontier --party --foes=brute,hornet,hornet,hornet,hornet --spot=2960,1790 --both
## 1. walk: 넷이 겹치지 않고 흩어져 걸으며, 주인공이 멈추면 멈추고, 막힌 데를 돌아 따라온다
## 2. reed: 주인공이 치는 적이 아닌 다른 적을 맡고, 단단한 가죽을 찔러 작은 틈을 내고, 부르면(E) 달려와 큰 틈을 낸다. 하늘에만 떠 있으면 부르지 못하고 그렇다고 말한다
## 3. elf: 나는 것을 먼저 쏘아 떨어뜨리고, 떨어진 동안 칼이 더 들어간다. 적이 붙으면 깡충 물러난다
## 4. priest: 다친 사람에게 약병을 던지고, 독을 풀어 주고, 저를 노리는 적이 다가오면 달아난다
## 5. help: 체력이 다하면 주저앉고, 곁에 서 있으면 일어서고, 그동안 맞으면 끊기고, 오래 두면 토비가 일으키고, 싸움이 끝나면 모두 일어선다
## 6. hints: 부르는 방법은 단단한 괴물 앞에서, 일으키는 방법은 동료가 처음 주저앉았을 때, 저마다 한 번만 알려 준다. 해내면 바로 닫힌다
## 7. brute, hornet: 공격마다 예고가 넉넉하고, 서 있으면 맞고 비켜서면 맞지 않는다. 바위에 들이받으면 휘청인다. 쏘이면 독이 든다
## 8. bot: 다 읽고 피하는 봇은 한 대도 맞지 않는다
##   --party=reed,priest    데려갈 사람을 고릅니다. --party 를 빼면 혼자입니다.
##   --part=walk,reed,elf,priest,help,hints,brute,hornet,bot    그것만 봅니다.
##   --film=brute,hornet    그 괴물들과 봇이 싸우는 것을 찍습니다(--shots 와 함께). --every, --sec, --stand, --near 는 monsters.gd 와 같습니다.
##   --part=bot --tries=6 --slip=0.35 --arm=sword    난이도를 잽니다(measure_party.sh). --foes 로 짝을 바꿉니다. 판마다 동료들이 준 피해, 주저앉은 횟수, 일으킨 횟수도 적습니다.

const FOES := "brute,hornet,hornet,hornet,hornet"
const ROCK := [Vector2(1650, 1616), Vector2(1320, 1616)]      # 공터(den)의 큰 바위를 등진 자리와, 괴물이 달려올 자리
const EDGE := [Vector2(450, 1175), Vector2(780, 1175)]         # 벽 앞이지만 부딪힐 바위가 없는 자리

const NAMES := {"hero": "모루", "reed": "리드", "elf": "에일라", "priest": "토비"}

var _call_in := 0.0


func _ready() -> void:
	_parts = ["walk", "reed", "elf", "priest", "help", "hints", "brute", "hornet", "bot"]
	_tries = 2
	_read_args()
	if _fights.is_empty():
		_fights.assign([FOES])
	await _open("hornet")
	if _film != "":
		await _make_film()
	else:
		for part in _parts:
			await call("_part_" + part)
	print("ALLIES %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


# --- 도구 ---

func _mate(id: String) -> Fellow:
	return world.party.mate_of(id)


## ids 만 싸우게 합니다. 나머지는 멀찍이 주저앉아 있어 아무도 노리지 않고, 토비도 일으키러 가지 않습니다.
func _only(ids: Array) -> void:
	for mate in world.party.mates:
		if mate.id not in ids:
			mate._begin("down")
			mate.t = -999.0
			mate.position = world.settle(_spot + Vector2(-420, 60))


func _beasts(kind: String) -> Array[Beast]:
	var out: Array[Beast] = []
	for foe in world.foes:
		if foe.kind == kind and foe.alive():
			out.append(foe)
	return out


## 아무것도 하지 않게 붙들어 둡니다. 괴물이 가만히 있어야 볼 수 있는 것을 볼 때 씁니다.
func _hold(foe: Beast) -> void:
	if foe is Brute:
		(foe as Brute)._pause = 999.0
	else:
		(foe as Hornet)._again = 999.0


# --- 1. 함께 걷기 ---

func _part_walk() -> void:
	await _set_up("hornet", "sword", [Vector2(900, 0)])
	world._data.fights[0].wake_near = 10.0
	world.begin(0)
	await _frames(2)
	var hero := world.hero
	var mates := world.party.mates
	_check("맵에 들어서면 모두 체력이 가득하고 저마다 다른 자리에 선다", mates.all(func(m: Fellow) -> bool: return m.hp == float(m.rules.hp) and Rules.span(m.position - hero.position) > 60.0))
	var touched := 0       # 걷는 동안 동료끼리 겹쳐 보인 장의 수. 주인공이 뒤돌아 걸으면 잠깐 엇갈려 지나갑니다
	var far := 0.0         # 주인공에게서 가장 멀어진 거리
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2(1, 0.12)]:
		_move = way
		for i in 150:
			await _frames(1)
			for a in mates:
				far = maxf(far, Rules.span(a.position - hero.position))
				if mates.any(func(b: Fellow) -> bool: return b != a and Rules.span(a.position - b.position) < 26.0):
					touched += 1
		await _shoot("walk_%d" % (1 if way == Vector2.LEFT else (2 if way == Vector2.RIGHT else 3)))
	_move = Vector2.ZERO
	_check("걷는 동안 서로 겹치지 않는다. 엇갈린 장 %d" % touched, touched < 24)
	_check("뒤처지지 않는다 %d" % far, far < 420.0)
	var still: bool = await _until(func() -> bool: return mates.all(func(m: Fellow) -> bool: return m._speed == 0.0), 3.0)
	_check("주인공이 멈추면 곧 멈춘다", still)
	await _shoot("walk_stop")


# --- 2. 리드 ---

func _part_reed() -> void:
	var reed := _mate("reed")
	if reed == null:
		return
	var hero := world.hero
	await _set_up("brute,brute", "sword", [Vector2(210, -60), Vector2(330, 160)])
	_only(["reed"])
	var two := _beasts("brute")
	for one in two:
		_hold(one)
	hero.safe = 99.0
	world.party._hero_foe = two[0].get_instance_id()
	world.party._hero_foe_at = world.clock + 99.0
	await _until(func() -> bool: return float(two[1].hp) < Rules.BRUTE.hp, 6.0)
	_check("리드는 주인공이 치는 적이 아닌 다른 적을 친다", two[0].hp == float(Rules.BRUTE.hp) and two[1].hp < float(Rules.BRUTE.hp))

	await _set_up("brute", "sword", [Vector2(200, 0)])
	_only(["reed"])
	var brute := _beasts("brute")[0]
	_hold(brute)
	hero.safe = 99.0
	reed._probe_in = 0.0
	var opened: bool = await _until(func() -> bool: return brute.gap > 0.0, 5.0)
	_check("스스로 찔러 작은 틈을 낸다. 괴물은 멈추지 않는다", opened and brute.state != "reel" and brute.gap_full == float(Rules.REED.wound))
	await _until(func() -> bool: return brute.gap <= 0.0, 3.0)
	reed._probe_in = 99.0
	hero.facing = Vector2.RIGHT
	world.tandem.press()
	await _frames(2)
	_check("부르면 달려온다. 다시 부르기까지 %d초" % Rules.PARTY.again, reed.striking() and world.tandem.wait > Rules.PARTY.again - 0.2)
	var reeling: bool = await _until(func() -> bool: return brute.state == "reel", 3.0)
	_check("괴물이 크게 휘청인다", reeling and brute.gap > float(Rules.REED.open) - 0.2 and not brute.tough())
	var before := brute.hp
	reed._again = 99.0
	await _cut(brute)
	await _shoot("reed_open")
	_check("틈에 베면 크게 들어간다 %.1f" % (before - brute.hp), before - brute.hp >= Rules.SWORD[0].damage * float(Rules.BRUTE.gap) - 0.1)
	_check("휘청이는 동안 베어도 항복하지 않는다", brute.alive() and brute.state == "reel")
	await _until(func() -> bool: return brute.state != "reel", 4.0)
	before = brute.hp
	await _cut(brute)
	_check("틈이 없으면 절반만 들어간다 %.1f" % (before - brute.hp), is_equal_approx(before - brute.hp, Rules.SWORD[0].damage * float(Rules.BRUTE.hide)))
	brute.catch_fire(2.0)
	before = brute.hp
	brute.take(10.0, Vector2.RIGHT, 0.0, false)
	_check("불이 붙어 있으면 가죽이 무르다 %.1f" % (before - brute.hp), is_equal_approx(before - brute.hp, 10.0 * float(Rules.BRUTE.burnt)))

	await _set_up("hornet", "sword", [Vector2(160, 0)])
	_only(["reed"])
	_hold(_beasts("hornet")[0])
	world.tandem.press()
	await _frames(3)
	_check("하늘에만 떠 있으면 달려오지 않고, 기다리는 시간도 쓰지 않는다", not reed.striking() and world.tandem.wait <= 0.0)
	await _shoot("reed_high")


# --- 3. 에일라 ---

func _part_elf() -> void:
	var elf := _mate("elf")
	if elf == null:
		return
	var hero := world.hero
	await _set_up("brute,hornet", "sword", [Vector2(300, 80), Vector2(320, -120)])
	_only(["elf"])
	_hold(_beasts("brute")[0])
	var hornet: Hornet = _beasts("hornet")[0]
	_hold(hornet)
	hero.safe = 99.0
	await _until(func() -> bool: return elf.mode == "shoot", 4.0)
	_check("나는 것을 먼저 겨눈다", elf._mark == hornet)
	await _until(func() -> bool: return elf._done, 2.0)
	await _frames(6)
	await _shoot("elf_shoot")
	var down: bool = await _until(func() -> bool: return hornet.state == "lie", 3.0)
	_check("화살에 맞으면 땅에 떨어진다", down and hornet.can_be_hit())
	elf._again = 99.0
	var before := hornet.hp
	await _cut(hornet)
	await _shoot("elf_down")
	_check("떨어진 동안에는 칼이 더 들어간다 %.1f" % (before - hornet.hp), before - hornet.hp >= Rules.SWORD[0].damage * float(Rules.HORNET.gap) - 0.1)
	# 붙으면 물러남
	await _set_up("brute", "sword", [Vector2(320, 0)])
	_only(["elf"])
	var brute := _beasts("brute")[0]
	_hold(brute)
	hero.safe = 99.0
	elf.position = world.settle(brute.position + Vector2(-150, 10))
	elf._hop_in = 0.0
	var from := Rules.span(elf.position - brute.position)
	await _until(func() -> bool: return elf.mode == "hop", 1.0)
	await _until(func() -> bool: return elf.mode != "hop", 1.0)
	_check("적이 붙으면 깡충 물러난다 %d → %d" % [from, Rules.span(elf.position - brute.position)], Rules.span(elf.position - brute.position) > from + 90.0)


# --- 4. 토비 ---

func _part_priest() -> void:
	var priest := _mate("priest")
	if priest == null:
		return
	var hero := world.hero
	await _set_up("brute", "sword", [Vector2(420, 0)])
	_only(["priest"])
	_hold(_beasts("brute")[0])
	hero.safe = 99.0
	hero.hp = 40.0
	world.party.sicken(hero, "poison")
	await _until(func() -> bool: return hero.hp < 40.0, 2.0)
	_check("독이 들면 조금씩 닳는다 %.0f" % hero.hp, hero.hp < 40.0 and hero.hp > 30.0)
	var low := hero.hp
	priest._again = 0.0
	await _until(func() -> bool: return priest.mode == "toss", 2.0)
	await _until(func() -> bool: return priest._done, 2.0)
	await _frames(12)
	await _shoot("priest_toss")
	await _until(func() -> bool: return hero.hp > low + 5.0, 3.0)
	_check("약병이 닿으면 체력이 차고 독이 풀린다 %.0f" % hero.hp, hero.hp > low + float(Rules.PRIEST.heal) - 6.0 and not world.party.ills.has(hero))
	_check("약병은 이따금만 던진다", priest._again > float(Rules.PRIEST.every) - 3.0)
	# 겁먹기
	await _set_up("hornet", "sword", [Vector2(200, 0)])
	_only(["priest"])
	var hornet: Hornet = _beasts("hornet")[0]
	_hold(hornet)
	hero.safe = 99.0
	priest.position = world.settle(_spot + Vector2(170, 120))
	hornet.position = priest.position + Vector2(90, 0)
	hornet.prey = priest
	hornet.grudge[priest] = 999.0
	var scared: bool = await _until(func() -> bool: return priest._scared > 0.0 and priest._speed > 150.0, 2.0)
	await _frames(10)
	await _shoot("priest_panic")
	_check("저를 노리는 적이 다가오면 달아난다", scared)


# --- 5. 일으켜 세우기 ---

func _part_help() -> void:
	var hero := world.hero
	var mate: Fellow = world.party.mates[0]
	await _set_up("brute", "sword", [Vector2(520, 0)])
	_only([mate.id])
	var brute := _beasts("brute")[0]
	_hold(brute)
	brute.prey = hero
	hero.safe = 0.0
	mate.position = world.settle(hero.position + Vector2(-60, 0))
	mate.safe = 0.0
	mate.take(9999.0, Vector2.LEFT, 0.0)
	_check("체력이 다하면 주저앉고, 적은 더 노리지 않는다", mate.mode == "down" and not mate.standing() and not world.party.people().has(mate))
	await _until(func() -> bool: return mate.lift > 0.4, 3.0)
	await _shoot("help_ring")
	_check("곁에 서 있으면 차오른다 %.2f" % mate.lift, mate.lift > 0.4)
	world.hero_hit(1.0, Vector2.RIGHT, 0.0)
	await _until(func() -> bool: return hero.state == "hurt" and mate.lift == 0.0, 0.3)
	_check("그동안 맞으면 처음부터 다시 한다 %.2f" % mate.lift, mate.lift == 0.0)
	var from := world.clock
	var up: bool = await _until(func() -> bool: return mate.standing(), 5.0)
	_check("다시 곁에 서 있으면 일어선다 %.1f초. 체력은 절반" % (world.clock - from), up and mate.hp >= float(mate.rules.hp) * Rules.PARTY.back - 0.1)
	await _shoot("help_up")
	# 오래 두면 토비가
	var priest := _mate("priest")
	if priest != null and mate != priest:
		await _set_up("brute", "sword", [Vector2(620, 0)])
		_only([mate.id, "priest"])
		_hold(_beasts("brute")[0])
		hero.safe = 99.0
		mate.position = world.settle(_spot + Vector2(-200, 0))
		mate.safe = 0.0
		mate.take(9999.0, Vector2.LEFT, 0.0)
		from = world.clock
		await _until(func() -> bool: return priest.mode == "bless", 16.0)
		await _frames(50)
		await _shoot("help_priest")
		up = await _until(func() -> bool: return mate.standing(), 6.0)
		_check("오래 두면 토비가 일으킨다 %.1f초" % (world.clock - from), up and world.party.raised.get("priest", 0.0) == 1.0)
		mate.safe = 0.0
		mate.take(9999.0, Vector2.LEFT, 0.0)
	# 싸움이 끝나면 모두
	for foe: Bandit in world.foes.duplicate():
		foe.take(99999.0, Vector2.RIGHT, 0.0, true)
	await _until(func() -> bool: return not world.fighting, 4.0)
	up = await _until(func() -> bool: return world.party.mates.all(func(m: Fellow) -> bool: return m.standing()), 3.0)
	_check("싸움이 끝나면 모두 일어선다", up and world.fight == 1)


# --- 6. 한 번씩만 나오는 안내 ---

func _part_hints() -> void:
	var coach := world.coach
	var reed := _mate("reed")
	var hero := world.hero
	if reed != null:
		await _set_up("hornet", "sword", [Vector2(160, 0)])
		_only(["reed"])
		_hold(_beasts("hornet")[0])
		coach.done.erase("opening")
		await _frames(150)
		_check("왕말벌 앞에서는 리드를 부르라고 하지 않는다", coach.now == "" and not coach.done.has("opening"))
		await _set_up("brute", "sword", [Vector2(200, 0)])
		_only(["reed"])
		_hold(_beasts("brute")[0])
		reed._probe_in = 99.0
		hero.safe = 99.0
		var told: bool = await _until(func() -> bool: return coach.now == "opening", 3.0)
		_check("단단한 괴물 앞에서 리드를 부르는 방법이 나온다. 읽는 동안 시간이 느려진다", told and coach.pace() < 1.0)
		await _frames(24)
		await _shoot("hint_opening")
		world.tandem.press()
		await _frames(2)
		_check("부르면 바로 닫힌다", reed.striking() and coach.now == "" and coach.pace() == 1.0)
	var mate: Fellow = world.party.mates[0]
	await _set_up("brute", "sword", [Vector2(520, 0)])
	_only([mate.id])
	_hold(_beasts("brute")[0])
	coach.done.erase("raise")
	for one in world.party.mates:      # 멀찍이 주저앉혀 둔 나머지는 이 시험에서만 일으켜 세웁니다
		if one != mate:
			one.place(world.settle(_spot + Vector2(-420, 60)), Vector2.RIGHT)
	await _frames(30)
	_check("아무도 주저앉지 않았으면 일으키라고 하지 않는다", coach.now == "")
	hero.safe = 99.0
	_move = Vector2.RIGHT
	mate.position = world.settle(hero.position + Vector2(-160, 0))
	mate.safe = 0.0
	mate.take(9999.0, Vector2.LEFT, 0.0)
	await _frames(3)
	_check("동료가 처음 주저앉으면 일으키는 방법이 나온다", coach.now == "raise" and coach.pace() < 1.0)
	await _frames(24)
	await _shoot("hint_raise")
	_move = Vector2.ZERO
	hero.position = world.settle(mate.position + Vector2(50, 0))
	var up: bool = await _until(func() -> bool: return mate.standing(), 60.0)
	await _frames(2)
	_check("일으켜 세우면 바로 닫힌다", up and coach.now == "")
	mate.safe = 0.0
	mate.take(9999.0, Vector2.LEFT, 0.0)
	await _frames(20)
	_check("두 번째부터는 나오지 않는다", mate.mode == "down" and coach.now == "")


# --- 7. 괴물 ---

func _part_brute() -> void:
	var hero := world.hero
	for id: String in Rules.BRUTE_MOVES:
		for dodge: bool in [false, true]:
			await _set_up("brute", "sword", [Vector2(400 if id in ["heave", "charge"] else 210, 0)])
			_only([])
			var brute: Brute = _beasts("brute")[0]
			brute.only = id
			brute.next = id
			hero.safe = 0.0
			await _until(func() -> bool: return brute.state == "warn" and not brute.marks().is_empty(), 8.0)
			var from := world.clock
			var seen := brute.reaches(hero.position, hero.radius * 0.5)
			if dodge:
				_mind = _keep_away
			else:
				await _until(func() -> bool: return brute.locked, 3.0)
				await _shoot("brute_" + id)
			var hit: bool = await _until(func() -> bool: return hero.hp < Rules.HERO.hp, 2.6)
			var sec := world.clock - from
			_mind = Callable()
			if dodge:
				_check("%s: 붉은 자리에서 비켜나면 맞지 않는다" % id, not hit)
			else:
				await _shoot("brute_%s_hit" % id)
				_check("%s: 서 있으면 맞는다 %d. 붉은 자리가 보인 뒤 %.2f초" % [id, Rules.HERO.hp - hero.hp, sec], hit and seen and is_equal_approx(Rules.HERO.hp - hero.hp, Rules.BRUTE_MOVES[id].damage) and sec > 0.75)
	if world._data.picture.begins_with("den"):
		for hard: bool in [true, false]:
			await _set_up("brute", "sword", [Vector2(400, 0)])
			_only([])
			var brute: Brute = _beasts("brute")[0]
			brute.only = "charge"
			brute.next = "charge"
			hero.position = (ROCK if hard else EDGE)[0]
			brute.position = (ROCK if hard else EDGE)[1]
			brute.facing = (hero.position - brute.position).normalized()
			await _until(func() -> bool: return brute.state == "warn" and brute.locked, 4.0)      # 겨냥이 굳은 뒤에 비켜섭니다
			_mind = _keep_away
			await _until(func() -> bool: return brute.state in ["reel", "rest"], 7.0)
			_mind = Callable()
			await _frames(8)
			await _shoot("brute_crash" if hard else "brute_skid")
			if hard:
				_check("바위를 등지고 비켜서면 들이받고 휘청인다 틈 %.1f초" % brute.gap, brute.state == "reel" and brute.gap > float(Rules.BRUTE.crash) - 0.5 and hero.hp == float(Rules.HERO.hp))
			else:
				_check("부딪힐 것이 없으면 발을 끌며 선다", brute.state == "rest" and brute.gap == 0.0 and hero.hp == float(Rules.HERO.hp))


## 붉은 자리에서 걸어서만 비켜납니다. 구르지 않습니다.
func _keep_away(_dt: float) -> Vector2:
	_heed()
	return _way_out()[0] if _in_danger(world.hero.position, 4.0) else Vector2.ZERO


## 겹쳐 있는 붉은 자리 모두의 바깥 가운데 가장 가까운 곳. [그쪽, 거기까지의 거리(없으면 INF)]
func _way_out() -> Array:
	var hero := world.hero
	var best := Vector2.ZERO
	var least := INF
	for i in 24:
		var way := Vector2.from_angle(TAU * i / 24.0)
		for far: float in [12.0, 24.0, 40.0, 60.0, 90.0, 120.0, 160.0, 200.0, 250.0, 300.0]:
			var at := hero.position + way * far
			if world.settle(at).distance_to(at) > 4.0:
				break
			if not _in_danger(at, 10.0):
				if far < least:
					least = far
					best = way
				break
	return [best, least]


## 넓은 공격이 많아, 가장 가까운 바깥으로 걸어 나가다가 늦겠으면 그쪽으로 구릅니다. 괴물이 아직 따라 도는 동안에는 구르지 않습니다. 굴러간 자리까지 따라옵니다.
func _flee() -> Vector2:
	var hero := world.hero
	var out := _way_out()
	if out[1] == INF:
		return super()
	var left := _soon(hero.position)
	if _tap > 0.0 or left > float(out[1]) / float(Rules.HERO.speed) + 0.02 or (left > 0.16 and not _set_in(hero.position)):
		return out[0]
	var clear := _clear_roll(out[0])
	if clear == Vector2.ZERO and left > 0.16:      # 굴러도 나가지 못할 구석이면 닿는 순간까지 기다렸다가 구릅니다
		return out[0]
	_tap = 0.3
	hero.press("roll")
	return clear if clear != Vector2.ZERO else out[0]


## 굴러서 닿는 자리가 붉은 자리의 밖인 쪽 가운데 want 에 가장 가까운 쪽. 한 괴물을 피하다가 다른 괴물이 오는 길로 구르지 않습니다. 없으면 0 입니다.
func _clear_roll(want: Vector2) -> Vector2:
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.7, -1.7, 2.3, -2.3, PI]:
		var way := want.rotated(turn)
		if not _in_danger(_rolled(way), 4.0):
			return way
	return Vector2.ZERO


## at 에 닿을 공격들의 겨냥이 모두 굳었는지.
func _set_in(at: Vector2) -> bool:
	return world.foes.all(func(foe: Bandit) -> bool: return foe is not Beast or not foe.warning() or foe.locked or not (foe as Beast).reaches(at, world.hero.radius))


## 지금 way 쪽으로 구르면 닿을 자리.
func _rolled(way: Vector2) -> Vector2:
	var at := world.hero.position
	for i in 10:
		at = world.settle(at + way * float(Rules.ROLL.distance) / 10.0)
	return at


func _part_hornet() -> void:
	var hero := world.hero
	for dodge: bool in [false, true]:
		await _set_up("hornet", "sword", [Vector2(230, 0)])
		_only([])
		var hornet: Hornet = _beasts("hornet")[0]
		hornet._again = 0.0
		hero.safe = 0.0
		_check("맴도는 동안에는 칼이 닿지 않는다", not hornet.can_be_hit() and hornet.aloft())
		await _until(func() -> bool: return hornet.state == "warn", 4.0)
		var from := world.clock
		if dodge:
			_mind = _keep_away
		else:
			await _until(func() -> bool: return hornet.locked, 2.0)
			await _shoot("hornet_aim")
		var hit: bool = await _until(func() -> bool: return hero.hp < Rules.HERO.hp, 1.4)
		var sec := world.clock - from
		_mind = Callable()
		if dodge:
			_check("내리꽂힐 때 비켜나면 맞지 않는다", not hit)
		else:
			await _shoot("hornet_hit")
			_check("서 있으면 쏘인다 %d, 예고 %.2f초. 독이 든다" % [Rules.HERO.hp - hero.hp, sec], hit and sec > 0.7 and world.party.ills.has(hero))
		await _until(func() -> bool: return hornet.state == "low", 2.0)
		_check("내리꽂힌 뒤에는 낮게 떠 있어 벨 수 있다", hornet.can_be_hit())


# --- 7. 봇 ---

## 봇의 한 장. 동료가 주저앉았으면 가서 일으키고, 큰 괴물이 가까우면 리드를 부릅니다. 나머지는 몬스터의 시험과 같습니다.
func _fight(dt: float) -> Vector2:
	var hero := world.hero
	_call_in -= dt
	if world.party.on() and world.fighting and hero.alive():
		_heed()
		if world.tandem.on() and world.tandem.wait <= 0.0 and _call_in <= 0.0:
			for foe in world.foes:
				if foe is Beast and (foe as Beast).tough() and (foe as Beast).opens() and Rules.span(foe.position - hero.position) < 260.0:
					_call_in = 1.0
					world.tandem.press()
					break
		var fallen: Fellow
		for mate in world.party.mates:
			if mate.mode == "down" and (fallen == null or Rules.span(mate.position - hero.position) < Rules.span(fallen.position - hero.position)):
				fallen = mate
		if fallen != null and not _in_danger(hero.position, 4.0):
			if Rules.span(fallen.position - hero.position) < 50.0:
				return Vector2.ZERO
			var way := _way(fallen.position)
			return Vector2.ZERO if _in_danger(hero.position + way * 20.0, 14.0) else way
	return super(dt)


func _part_bot() -> void:
	for arm in _arms:
		for list in _fights:
			var hits := []
			var times := []
			var left := []
			var lost := 0
			var tables := {}      # 이름 → 사람마다의 합
			for i in _tries:
				await _set_up(list, arm)
				world.hero.safe = 0.0
				var from := world.clock
				var deaths := world.deaths
				_mind = _fight
				var won: bool = await _until(func() -> bool: return world.fight == 1 or world.deaths > deaths, 240.0)
				var good: bool = won and world.deaths == deaths
				if not good:
					lost += 1
				hits.append(_hits)
				times.append(snappedf(world.clock - from, 0.1))
				left.append(int(world.foes.reduce(func(so_far: float, f: Bandit) -> float: return so_far + maxf(f.hp, 0.0), 0.0)) if not good else 0)
				for name_: String in ["dealt", "aimed", "suffered", "downs", "raised", "struck"]:
					var from_: Dictionary = world.party.get(name_)
					var to_: Dictionary = tables.get_or_add(name_, {})
					for id: String in from_:
						to_[id] = float(to_.get(id, 0.0)) + float(from_[id])
				_mind = Callable()
				await _frames(2)
			print("%s  %s  함께 %s  slip %.2f" % [arm, list, world.party.mates.map(func(m: Fellow) -> String: return m.id), _slip])
			print("  진 판 %d/%d  걸린 시간 %s  맞은 횟수 %s  졌을 때 남은 체력 %s" % [lost, _tries, times, hits, left])
			print("  준 피해 %s  노려짐 %s  받은 피해 %s" % [_shares(tables.dealt), _shares(tables.aimed), _shares(tables.suffered)])
			print("  주저앉음 %s  일으킴 %s  모루가 맞은 것 %s" % [_counts(tables.downs), _counts(tables.raised), tables.struck])
			if _slip == 0.0:
				_check("다 읽고 피하는 봇은 한 대도 맞지 않는다", hits.max() == 0 and lost == 0)


## 사람마다의 몫(%).
func _shares(table: Dictionary) -> String:
	var whole: float = table.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	return " ".join(NAMES.keys().filter(func(id: String) -> bool: return table.has(id)).map(func(id: String) -> String: return "%s %d%%" % [NAMES[id], roundi(table[id] / maxf(whole, 1.0) * 100.0)]))


func _counts(table: Dictionary) -> String:
	return " ".join(NAMES.keys().filter(func(id: String) -> bool: return table.has(id)).map(func(id: String) -> String: return "%s %d" % [NAMES[id], table[id]])) if not table.is_empty() else "없음"
