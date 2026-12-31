extends "res://tests/monsters.gd"
## 넷이 함께 싸우는 전투의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=den --allies --party --spot=1300,1150 [--shots=폴더]
## 넓게 트인 공터에서 합니다(좁은 길에서는 큰 공격을 걸어서 비킬 데가 없음). 다른 맵에서도 되고, 들이받게 하는 자리만 공터에서만 봅니다.
## 한 판 해 보기: godot --path game -- --map=frontier --party --foes=brute,hornet,hornet,hornet,hornet --spot=2960,1790 --both
## 1. walk: 넷이 겹치지 않고 흩어져 걸으며, 주인공이 멈추면 멈추고, 막힌 데를 돌아 따라온다
## 2. reed: 주인공이 치는 적이 아닌 다른 적을 맡고, 단단한 가죽을 찔러 작은 틈을 내고, 부르면(E) 달려와 큰 틈을 낸다. 하늘에만 떠 있으면 부르지 못하고 그렇다고 말한다
## 3. elf: 나는 것을 먼저 쏘고, 첫 화살에 휘청인 것을 이어 쏜 화살로 떨어뜨린다. 떨어진 동안 칼이 더 들어간다. 적이 붙으면 깡충 물러난다
## 4. priest: 다친 사람에게 약병을 던지고, 독을 풀어 주고, 저를 노리는 적이 다가오면 달아난다
## 5. help: 체력이 다하면 주저앉고, 곁에 서 있으면 일어서고, 그동안 맞으면 끊기고, 오래 두면 토비가 일으키고, 싸움이 끝나면 모두 일어선다
## 6. hints: 부르는 방법은 단단한 괴물 앞에서, 일으키는 방법은 동료가 처음 주저앉았을 때, 저마다 한 번만 알려 준다. 해내면 바로 닫힌다
## 7. brute, hornet: 공격마다 예고가 넉넉하고, 서 있으면 맞고 비켜서면 맞지 않는다. 바위에 들이받으면 휘청인다. 쏘이면 독이 든다
## 8. chain: 리드(칼을 뽑고, 칼집째)와 에일라가 단을 차례로 이어 치고 단마다 닿는다. 적이 저를 노리면 하나나 둘에서 그치고, 치던 적이 쓰러지면 곁의 다른 적으로 잇거나 거둔다. 뛰어올라 쏜 화살 셋은 하늘의 하나를 떨어뜨리고, 남으면 다음 벌로 간다. 떨어진 벌은 주인공에게 남긴다
## 9. dodge: 하던 공격을 끊고 닿기 직전에 빠져나와 맞지 않고, 바로 되받아친다. 읽지 못한 것은 맞는다
## 10. wolf: 늑대 한 마리. 예고 없이 물지 않고, 서 있으면 물리고 비켜서면 물리지 않으며, 물고 난 뒤 내려앉은 동안 벨 수 있다. 속일 때는 다시 온전히 예고한다. 다치면 한 번은 달아났다가 돌아오고, 쓰러지면 일어나 숲으로 달아난다
## 11. pack: 늑대 떼. 몇 마리만 나서고, 둘이 함께 뛴 것을 피하면 저희끼리 부딪히며, 떨어진 토비를 물고 끌고 가다가 한 대 맞으면 놓는다. 우두머리의 울음은 끊을 수 있고, 마지막 하나는 달아난다
## 12. spider: 붉은 숲의 거미. 공격마다 예고가 있고, 서 있으면 맞고 피하면 맞지 않는다. 마지막 찍기를 피하면 다리가 박히고, 불러온 리드와 등에 붙은 불에 주저앉고, 매달린 것을 화살로 떨어뜨리면 뒤집힌다
## 13. web: 거미줄에 묶이면 걷지도 치지도 못하고, 빠르게 누를수록 일찍 풀린다. 묶인 동안 한동안은 다른 공격이 오지 않는다. 바닥의 것은 밟으면 느려지고 칼과 불에 없어진다. 묶인 동료는 한 번 베거나 토비의 약병으로 푼다
## 14. litter: 체력이 절반이면 울어 새끼 넷을 부른다. 새끼는 토비와 에일라부터 물고, 한두 대면 쓰러지고, 어미가 쓰러지면 흩어진다
## 15. bot: 다 읽고 피하는 봇은 한 대도 맞지 않는다
##   --party=reed,priest    데려갈 사람을 고릅니다. --party 를 빼면 혼자입니다.
##   --part=walk,reed,elf,priest,help,hints,brute,hornet,chain,dodge,wolf,pack,spider,web,litter,bot    그것만 봅니다.
##   --stages=reed    이어 치는 단과 회피를 하나씩 여덟 방향으로 찍습니다(--shots 와 함께). 단마다 그림 한 장이고, 줄은 방향, 칸은 때입니다. reed:sheathed 는 칼집째, elf 는 활. --cells=12 는 한 줄의 칸 수입니다.
##   --part=tally --sec=60 --foes=brute    아무도 막지 않을 때 동료들이 1초에 얼마나 치는지와, 단마다 친 횟수, 피하고 맞은 횟수를 셉니다. 값을 고칠 때 봅니다.
##   --film=brute,hornet    그 괴물들과 봇이 싸우는 것을 찍습니다(--shots 와 함께). --every, --sec, --stand, --near 는 monsters.gd 와 같고, --near=reed(elf, priest)는 그 사람의 둘레만 오려 찍습니다. 파일 이름의 끝이 그때 하던 동작입니다.
##   --part=bot --tries=6 --slip=0.35 --arm=sword    난이도를 잽니다(measure_party.sh). --foes 로 짝을 바꿉니다. 판마다 동료들이 준 피해, 주저앉은 횟수, 일으킨 횟수도 적습니다. --alone 은 동료 없이 혼자, --chase 는 맴도는 늑대까지 쫓아다니는 사람입니다.

const FOES := "brute,hornet,hornet,hornet,hornet"
const ROCK := [Vector2(1650, 1616), Vector2(1320, 1616)]      # 공터(den)의 큰 바위를 등진 자리와, 괴물이 달려올 자리
const EDGE := [Vector2(450, 1175), Vector2(780, 1175)]         # 벽 앞이지만 부딪힐 바위가 없는 자리

const NAMES := {"hero": "모루", "reed": "리드", "elf": "에일라", "priest": "토비"}

var _call_in := 0.0
var _stages := ""
var _cells := 10
var _chase := false      # 봇이 맴도는 늑대를 쫓아다님(--chase)
var _alone := false      # 동료 없이 혼자 싸움(--alone). 넷이 함께 가는 맵에서 혼자일 때를 잴 때 씁니다
var _lost: Array = []    # 이 싸움에 끼지 않는 동료들. 봇이 일으키러 가지 않습니다(forest.gd 의 --without)
var _beside := ""        # 그 사람의 둘레만 찍음(--near=reed)


func _ready() -> void:
	_parts = ["walk", "reed", "elf", "priest", "help", "hints", "talk", "brute", "hornet", "chain", "dodge", "wolf", "pack", "spider", "web", "litter", "bot"]
	_tries = 2
	_read_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stages="):
			_stages = arg.trim_prefix("--stages=")
		elif arg.begins_with("--cells="):
			_cells = int(arg.trim_prefix("--cells="))
		elif arg == "--chase":
			_chase = true
		elif arg == "--alone":
			_alone = true
		elif arg.begins_with("--near="):
			_beside = arg.trim_prefix("--near=")
			_near = true
	if _fights.is_empty():
		_fights.assign([FOES])
	await _open("hornet")
	if _film != "":
		await _make_film()
	elif _stages != "":
		await _film_stages()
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
	elif foe is Wolf:
		world.party.pack._lull = 999.0
		(foe as Wolf)._howl_in = 999.0
	elif foe is Spider:
		(foe as Spider)._pause = 999.0
	elif foe is Spiderling:
		(foe as Spiderling)._again = 999.0
	else:
		(foe as Hornet)._again = 999.0


## 하던 공격을 그치고 더 치지 않게 합니다. 주인공이 친 것만 셈할 때 씁니다.
func _quiet(mate: Fellow) -> void:
	mate._free()
	mate._again = 999.0


func _crop(image: Image) -> Image:
	var mate := _mate(_beside)
	if mate == null:
		return super(image)
	var at := world.get_viewport().get_canvas_transform() * mate.position
	var size := Vector2i(360, 300)
	return image.get_region(Rect2i((Vector2i(at) - Vector2i(180, 200)).clamp(Vector2i.ZERO, image.get_size() - size), size))


func _doing() -> String:
	var mate := _mate(_beside)
	if mate == null:
		var spider := _spider()
		return "_%s_%s" % [spider.move, spider.state] if spider != null else ""
	return "_" + (mate._row().motion if mate.mode == "chain" else (mate.mode if mate.mode != "" else ("run" if mate._speed > 12.0 else "stand")))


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
	_quiet(reed)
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
	await _until(func() -> bool: return elf.mode == "chain", 4.0)
	_check("나는 것을 먼저 겨눈다", elf._mark == hornet)
	await _until(func() -> bool: return elf._hits > 0, 2.0)
	await _frames(6)
	await _shoot("elf_shoot")
	await _until(func() -> bool: return hornet.shaken > 0.0, 1.0)
	var stood := hornet.position
	await _frames(5)
	await _shoot("elf_jolt")
	_check("첫 화살에는 공중에서 휘청이며 밀려난다", hornet.aloft() and hornet._jolt > 0.0 and hornet.position.distance_to(stood) > 8.0)
	await _until(func() -> bool: return elf._stage == 1 and elf._hits > 0, 1.0)
	_quiet(elf)
	var down: bool = await _until(func() -> bool: return hornet.state == "lie", 1.5)
	_check("이어 쏜 둘째 화살에 땅에 떨어진다", down and hornet.can_be_hit())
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
	var early := _slip == 0.0 and world.party.pack.about and not _set_in(hero.position)      # 다른 늑대가 아직 따라 겨누고 있어, 지금 구르면 일어서는 자리를 물립니다
	if (clear == Vector2.ZERO or early) and (left > 0.16 or (world.party.pack.about and _touch_in() > 0.1)):      # 굴러도 나가지 못할 구석이면 닿는 순간까지 기다렸다가 구릅니다
		return out[0]
	_tap = 0.3
	hero.press("roll")
	return clear if clear != Vector2.ZERO else out[0]


## 굴러서 닿는 자리가 붉은 자리의 밖인 쪽 가운데 want 에 가장 가까운 쪽. 한 괴물을 피하다가 다른 괴물이 오는 길로 구르지 않습니다. 없으면 0 입니다.
func _clear_roll(want: Vector2) -> Vector2:
	var turns := [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.7, -1.7, 2.3, -2.3, PI]
	if world.party.pack.about:      # 늑대는 잇달아 뛰므로, 벽에 막혀 제자리에 남지 않을 쪽을 먼저 고릅니다. 없으면 일어선 뒤에 피할 틈이 있는 자리도 됩니다
		for spare: float in [INF, Rules.ROLL.time + 0.3]:
			for turn: float in turns:
				var at := _rolled(want.rotated(turn))
				if at.distance_to(world.hero.position) > 150.0 and _soon(at, 4.0) >= spare:
					return want.rotated(turn)
	for turn: float in turns:
		var way := want.rotated(turn)
		if not _in_danger(_rolled(way), 4.0):
			return way
	return Vector2.ZERO


## 읽은 공격이 지금 선 자리에 정말로 닿기까지 남은 시간. _soon 과 달리 날아오는 동안까지 셉니다.
func _touch_in() -> float:
	var out := INF
	for foe in world.foes:
		if foe is Beast and _fate.get(foe, false) and (foe as Beast).reaches(world.hero.position, world.hero.radius):
			out = minf(out, (foe as Beast).nears(world.hero))
	if _slip == 0.0:      # 날아오는 돌멩이도 봅니다(_soon 과 같음)
		for arrow in world._arrows:
			if Rules.in_lane(arrow.position, arrow.way, world.hero.position, world.hero.radius + 8.0, 0.0, 900.0, 16.0):
				out = minf(out, Rules.span(world.hero.position - arrow.position) / arrow.speed)
	return out


## at 에 닿을 공격들의 겨냥이 모두 굳었는지.
func _set_in(at: Vector2) -> bool:
	return world.foes.all(func(foe: Bandit) -> bool: return foe is not Beast or not foe.warning() or foe.locked or not (foe as Beast).reaches(at, world.hero.radius))


## 지금 way 쪽으로 구르면 닿을 자리. 늑대와 싸울 때는 진짜 구르기와 같은 걸음으로 따라가, 물건에 걸려 제자리에 남는 것까지 압니다.
func _rolled(way: Vector2) -> Vector2:
	var at := world.hero.position
	if world.party.pack.about:
		for i in ceili(Rules.ROLL.time * 60.0):
			at = world.settle(at + way * Rules.ROLL.distance / Rules.ROLL.time * (0.6 + 0.8 * maxf(1.0 - (i + 1) / 60.0 / Rules.ROLL.time, 0.0)) / 60.0)
		return at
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


# --- 8. 이어 치기 ---

## who 가 가만히 있는 적들을 치게 하고, 친 단의 이름을 차례대로 적습니다. 첫 단부터 다 이었거나 그칠 때까지입니다.
func _watch_chain(mate: Fellow, sec: float) -> Array[String]:
	var out: Array[String] = []
	mate._again = 0.0
	await _until(func() -> bool: return mate.mode == "chain", sec)
	var stage := -1
	for i in int(sec * 60.0):
		if mate.mode != "chain":
			break
		if mate._stage != stage and mate._hits > 0:
			stage = mate._stage
			out.append(mate._row().motion)
			await _shoot("chain_%s_%s" % [mate.id, out[-1]])
		await _frames(1)
	return out


func _part_chain() -> void:
	var hero := world.hero
	var reed := _mate("reed") as FellowReed
	var elf := _mate("elf") as FellowElf
	if reed != null:
		for bare: bool in [true, false]:
			var rows: Array = Rules.REED.blade if bare else Rules.REED.scabbard
			var names := rows.map(func(row: Dictionary) -> String: return row.motion)
			var how := "칼을 뽑은 리드" if bare else "칼집째의 리드"
			world._data.fights[0].sheathed = not bare
			await _set_up("brute", "sword", [Vector2(200, 0)])
			_only(["reed"])
			var brute := _beasts("brute")[0]
			_hold(brute)
			brute.prey = hero      # 다른 사람을 노리고 있습니다
			hero.safe = 999.0
			reed._probe_in = 0.0 if bare else 99.0
			await _until(func() -> bool: return reed._bare == bare and reed.mode == "", 2.0)
			var before := brute.hp
			var seen: Array[String] = await _watch_chain(reed, 6.0)
			var most: float = rows.reduce(func(so_far: float, row: Dictionary) -> float: return so_far + float(row.damage) * int(row.get("times", 1)), 0.0)
			_check("%s는 틈이 넉넉하면 끝까지 잇는다 %s" % [how, seen], seen == names)
			_check("단마다 닿는다 %.1f" % (before - brute.hp), before - brute.hp > most * Rules.BRUTE.hide - 0.1)
			if bare:
				_check("마지막 단이 단단한 가죽에 작은 틈을 낸다", brute.gap > 0.0 and brute.gap_full == float(Rules.REED.wound) and brute.state != "reel")
			_check("다 이은 뒤에는 한 걸음 물러난다", reed.mode == "back")
			await _until(func() -> bool: return reed.mode == "", 1.0)
			_check("그리고 숨을 고른다 %.1f초" % reed._again, reed._again > Rules.REED.every[0] - 0.5)
			# 저를 노리면 일찍 그침
			brute.gap = 0.0
			brute.prey = reed
			reed._probe_in = 99.0
			var longest := 0
			for i in 6:
				await _until(func() -> bool: return reed.mode == "", 2.0)
				longest = maxi(longest, (await _watch_chain(reed, 4.0)).size())
			_check("적이 저를 노리면 하나나 둘에서 그친다 %d" % longest, longest in [1, 2])
			# 치던 적이 쓰러짐
			await _set_up("brute,brute", "sword", [Vector2(200, -46), Vector2(200, 74)])
			_only(["reed"])
			var two := _beasts("brute")
			for one in two:
				_hold(one)
				one.prey = hero
			hero.safe = 999.0
			await _until(func() -> bool: return reed._bare == bare and reed.mode == "", 2.0)
			reed._again = 0.0
			await _until(func() -> bool: return reed.mode == "chain" and reed._hits > 0, 6.0)
			var first := reed._mark
			first.take(99999.0, Vector2.RIGHT, 0.0, false)
			await _until(func() -> bool: return reed.mode != "chain" or reed._stage > 0 and reed._hits > 0, 2.0)
			_check("치던 적이 쓰러지면 곁의 다른 적으로 잇는다", reed.mode == "chain" and reed._mark != first and reed._good(reed._mark))
			reed._mark.take(99999.0, Vector2.RIGHT, 0.0, false)
			await _frames(30)
			_check("아무도 없으면 거둔다", reed.mode in ["", "sheathe"])
		world._data.fights[0].erase("sheathed")
	if elf != null:
		await _set_up("brute", "sword", [Vector2(420, 0)])
		_only(["elf"])
		var brute := _beasts("brute")[0]
		_hold(brute)
		hero.safe = 999.0
		var before := brute.hp
		var seen: Array[String] = await _watch_chain(elf, 5.0)
		_check("에일라는 셋을 이어 쏜다 %s" % [seen], seen == Rules.ELF.bow.map(func(row: Dictionary) -> String: return row.motion))
		_quiet(elf)
		await _frames(50)
		var most: float = Rules.ELF.bow.reduce(func(so_far: float, row: Dictionary) -> float: return so_far + float(row.damage) * int(row.get("arrows", 1)), 0.0)
		_check("쏜 화살이 모두 맞는다 %.1f" % (before - brute.hp), is_equal_approx(before - brute.hp, most * Rules.BRUTE.hide))
		await _set_up("hornet,hornet,hornet", "sword", [Vector2(330, -120), Vector2(360, 0), Vector2(330, 120)])
		_only(["elf"])
		for one in _beasts("hornet"):
			_hold(one)
		hero.safe = 999.0
		await _until(func() -> bool: return elf.mode == "", 2.0)
		elf._mark = elf._choose()
		elf._chain(2)
		await _until(func() -> bool: return elf._hits > 0, 1.0)
		await _frames(6)
		await _shoot("chain_elf_three")
		_quiet(elf)
		var bees := _beasts("hornet")
		var fallen := func() -> Array: return bees.filter(func(foe: Hornet) -> bool: return foe.state in ["drop", "lie"])
		await _until(func() -> bool: return not fallen.call().is_empty(), 1.0)
		await _frames(12)
		_check("한꺼번에 쏜 셋이 하늘의 하나를 떨어뜨린다", fallen.call().size() == 1 and bees.all(func(foe: Hornet) -> bool: return foe.shaken == 0.0))
		elf._mark = elf._choose()
		_check("떨어진 벌은 두고 하늘의 다른 벌을 본다", elf._mark is Hornet and (elf._mark as Hornet).aloft())
		(elf._mark as Hornet).shaken = Rules.HORNET.sturdy - 1.0
		elf._chain(2)
		await _until(func() -> bool: return elf._hits > 0, 1.0)
		_quiet(elf)
		await _frames(40)
		_check("이미 맞은 벌은 화살 하나에 떨어지고, 남는 화살은 하늘의 다음 벌로 간다", fallen.call().size() == 2 and bees.any(func(foe: Hornet) -> bool: return foe.aloft() and foe.shaken > 0.0))
		var last: Bandit = bees.filter(func(foe: Hornet) -> bool: return foe.aloft())[0]
		last.take(99999.0, Vector2.RIGHT, 0.0, false)
		for one: Hornet in fallen.call():
			one.position = hero.position + Vector2(90, 0)
		_check("주인공 곁에 떨어진 벌은 주인공에게 남긴다", elf._choose() == null)
		for one: Hornet in fallen.call():
			one.position = hero.position + Vector2(Rules.ELF.leave + 60.0, 0)
		_check("주인공이 먼 데 있으면 마저 쏜다", elf._choose() != null)


# --- 9. 몸을 던져 피하기 ---

func _part_dodge() -> void:
	var hero := world.hero
	for id: String in ["reed", "elf"]:
		var mate := _mate(id)
		if mate == null:
			continue
		for what: String in Rules.BRUTE_MOVES.keys() + ["dive"]:
			for reads: bool in [true, false]:
				if not reads and what != "pound":
					continue
				var brute := what != "dive"
				await _set_up("brute" if brute else "hornet", "sword", [Vector2(260 if what in ["pound", "sweep"] else 420, 0) if brute else Vector2(300, 0)])
				_only([id])
				hero.position = world.settle(_spot + Vector2(-300, 0))
				hero.safe = 999.0
				mate.position = _spot + Vector2(90 if what in ["pound", "sweep"] else 0, 0)
				await _until(func() -> bool: return mate.mode == "" and (id != "reed" or (mate as FellowReed)._bare), 2.0)
				var foe: Beast = _beasts("brute" if brute else "hornet")[0]
				if brute:
					(foe as Brute).only = what
					(foe as Brute).next = what
				else:
					(foe as Hornet)._again = 0.0
				foe.prey = mate
				foe.grudge[mate] = 9999.0
				mate.set("_hop_in", 999.0)
				_quiet(mate)
				mate._speed = 0.0
				# 겨냥이 굳을 때까지 제자리에 세워 두고, 치던 중에 예고가 닿게 합니다
				var stood := mate.position
				await _until(func() -> bool:
					if not foe.locked:
						mate.position = stood
						mate._post = stood
						mate._read.clear()
					return foe.locked, 9.0)
				for key: int in mate._read:
					mate._read[key].yes = reads
					mate._read[key].nerve = true
					mate._read[key]["in"] = 0.0
				if mate._read.is_empty():
					mate._read[foe.get_instance_id()] = {"foe": foe, "yes": reads, "in": 0.0, "late": 0.2, "nerve": true}
				mate._mark = foe
				if foe.can_be_hit() or id == "elf":
					mate._chain(0)
				var before := mate.hp
				var hit := 0.0
				var from := mate.position
				var busy := false
				var fled: bool = await _until(func() -> bool:
					busy = busy or mate.mode == "chain"
					return mate.mode == "evade" or mate.hp < before, 2.6)
				if not reads:
					_check("%s: 읽지 못한 공격은 맞는다" % NAMES[id], mate.hp < before)
					continue
				var left := foe.nears(mate) if is_instance_valid(foe) else 0.0
				await _frames(4)
				await _shoot("dodge_%s_%s" % [id, what])
				await _until(func() -> bool: return mate.mode != "evade", 1.0)
				var far := Rules.span(mate.position - from)
				hit = foe.hp
				await _until(func() -> bool: return mate.mode != "settle", 1.0)      # 일어서는 동안에도 때를 봅니다
				var back: bool = mate.mode == "chain"
				await _until(func() -> bool: return mate.mode != "chain" and mate.mode != "back", 1.6)
				await _shoot("answer_%s_%s" % [id, what])
				_check("%s: %s %s닿기 %.2f초 전에 %d 만큼 빠져나와 맞지 않는다" % [NAMES[id], what, "치던 것을 끊고 " if busy else "", left, far], fled and mate.hp == before and far > 60.0)
				hit -= foe.hp if is_instance_valid(foe) else 0.0
				_check("%s: %s 바로 되받아친다 %.1f" % [NAMES[id], what, hit], back and hit > 0.0)


# --- 단마다 찍기 ---

const WAYS := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1)]
const CELL := Vector2i(230, 210)

func _film_stages() -> void:
	var who := _stages.get_slice(":", 0)
	var sheathed := _stages.ends_with(":sheathed")
	var mate := _mate(who)
	world._data.fights[0].sheathed = sheathed
	world.hud.visible = false
	world.hero.visible = false
	for prop in world.props:
		prop.visible = false
	var sheets := {}
	var count := mate.rules.get("scabbard" if sheathed else ("blade" if who == "reed" else "bow")).size() as int
	for j in WAYS.size():
		var way := Rules.screen((WAYS[j] as Vector2).normalized())
		await _set_up("brute", "sword", [Vector2(300, 0)])
		_only([who])
		for one in world.party.mates:
			one.visible = one == mate
		var brute := _beasts("brute")[0]
		_hold(brute)
		brute.prey = world.hero
		world.hero.safe = 999.0
		mate.safe = 0.0
		await _until(func() -> bool: return mate.mode == "" and (who != "reed" or (mate as FellowReed)._bare != sheathed), 2.0)
		for stage in count + 1:
			mate._free()
			mate.position = _spot
			mate.facing = way.normalized()
			brute.position = _spot + way * (brute.radius + (46.0 if who == "reed" else 250.0))
			brute.hp = brute.rules.hp
			brute.gap = 0.0
			brute.visible = false
			world.hero.position = _spot + way.rotated(PI) * 400.0
			mate._mark = brute
			var sec := 0.0
			var name_ := "evade"
			if stage < count:
				mate._chain(stage)
				mate._closing = true      # 다음 단으로 이어 가지 않고 거두는 것까지 봅니다
				var row := mate._row()
				name_ = row.motion
				sec = float(row.raise) + float(row.land) * int(row.get("times", 1)) + float(row.hold) + float(row.back)
			else:
				mate._leap("evade", _spot + Rules.screen((WAYS[(j + 2) % 8] as Vector2).normalized()) * 150.0)      # 적을 보는 채로 옆으로
				sec = mate.rules.evade.time
			if not sheets.has(name_):
				sheets[name_] = Image.create(CELL.x * _cells, CELL.y * WAYS.size(), false, Image.FORMAT_RGBA8)
			var next := 0
			var past := 0.0
			await _frames(1)
			while next < _cells:
				if past >= sec * next / _cells:
					world.hud.visible = false
					RenderingServer.force_draw(false)
					var image := get_viewport().get_texture().get_image()
					image.convert(Image.FORMAT_RGBA8)
					var at := Vector2i(world.get_viewport().get_canvas_transform() * (mate.position + Vector2(0, -52)))
					sheets[name_].blit_rect(image, Rect2i((at - CELL / 2).clamp(Vector2i.ZERO, image.get_size() - CELL), CELL), Vector2i(next * CELL.x, j * CELL.y))
					next += 1
				await _frames(1)
				past += 1.0 / 60.0
	for name_: String in sheets:
		sheets[name_].save_png(_shots.path_join("stage_%s_%s.png" % [who, name_]))
	world._data.fights[0].erase("sheathed")


# --- 세기 재기 ---

## 주인공은 가만히 있고(맞지 않음) 동료들만 싸웁니다. 체력은 줄지 않게 채워 둡니다.
func _part_tally() -> void:
	for list in _fights:
		await _set_up(list)
		world.hero.safe = 9999.0
		var from := world.clock
		var acts := {}
		var was := {}
		var shut := {}       # 치는 동안 키 큰 적의 뒤에 가려져 있던 장 수와, 치던 장 수
		while world.clock - from < maxf(_sec, 20.0):
			for foe in world.foes:
				if foe.alive():
					foe.hp = foe.rules.hp
			world.hero.safe = 9999.0
			for mate in world.party.mates:
				if mate.mode == "down":
					mate.rise()
				var now: String = "%s:%d" % [mate.mode, mate._stage] if mate.mode == "chain" else mate.mode
				if was.get(mate.id, "") != now:
					was[mate.id] = now
					var name_: String = mate._row().motion if mate.mode == "chain" else mate.mode
					if name_ != "":
						acts.get_or_add(mate.id, {})[name_] = int(acts.get_or_add(mate.id, {}).get(name_, 0)) + 1
				if mate.mode == "chain":
					var seen: Array = shut.get_or_add(mate.id, [0, 0])
					seen[1] += 1
					if world.foes.any(func(foe: Bandit) -> bool: return foe.alive() and Fellow._behind(foe, mate.position)):
						seen[0] += 1
			await _frames(1)
		var sec := world.clock - from
		print("%s  %.0f초" % [list, sec])
		for mate in world.party.mates:
			var seen: Array = shut.get(mate.id, [0, 1])
			print("  %s  1초에 %.1f  받은 피해 %d  가려진 채 친 비율 %d%%  %s" % [NAMES[mate.id], float(world.party.dealt.get(mate.id, 0.0)) / sec, world.party.suffered.get(mate.id, 0.0), roundi(100.0 * seen[0] / seen[1]), acts.get(mate.id, {})])


# --- 10. 늑대 한 마리 ---

func _wolves() -> Array[Wolf]:
	return world.party.pack.wolves()


## 늑대들을 세우고, 떼의 물결은 멈춰 둡니다. 시험이 하나씩 내보냅니다.
func _set_wolves(list: String, where: Array, ids: Array = []) -> void:
	await _set_up(list, "sword", where)
	_only(ids)
	for wolf in _wolves():
		_hold(wolf)
		wolf._snap_in = 999.0
		wolf._bolt_in = 999.0


func _part_wolf() -> void:
	var hero := world.hero
	for dodge: bool in [false, true]:
		await _set_wolves("wolf", [Vector2(300, 0)])
		var wolf := _wolves()[0]
		hero.safe = 0.0
		await _frames(30)
		_check("떼가 벼르는 동안에는 덤비지 않는다 (%s)" % wolf.state, wolf.state == "idle")
		wolf.prey = hero
		wolf.hunt(null, false)
		wolf._twice = false
		await _until(func() -> bool: return wolf.state == "warn", 3.0)
		var from := world.clock
		if dodge:
			await _until(func() -> bool: return wolf.locked, 2.0)
			_mind = _keep_away
		else:
			await _until(func() -> bool: return wolf.locked, 2.0)
			await _shoot("wolf_aim")
		await _until(func() -> bool: return wolf.state == "strike", 2.0)
		var sec := world.clock - from
		await _frames(9)
		await _shoot("wolf_leap_%s" % dodge)
		await _until(func() -> bool: return wolf.state == "low", 1.0)
		_mind = Callable()
		if dodge:
			_check("겨냥이 굳은 뒤에 비켜서면 물리지 않는다 %d" % hero.hp, hero.hp == Rules.HERO.hp)
			var hp := wolf.hp
			await _cut(wolf)
			_check("내려앉은 동안 벨 수 있고, 맞으면 움찔한다 (%s)" % wolf.state, wolf.hp < hp and wolf.state == "stagger")
			await _shoot("wolf_low")
		else:
			_check("서 있으면 물린다 %d, 예고 %.2f초" % [Rules.HERO.hp - hero.hp, sec], hero.hp == Rules.HERO.hp - float(Rules.WOLF.damage) and sec > float(Rules.WOLF.warn) - 0.05)
	# 달리는 사람은 앞질러 겨눕니다
	await _set_wolves("wolf", [Vector2(0, 280)])
	var runner := _wolves()[0]
	hero.safe = 0.0
	_move = Vector2.RIGHT
	runner.prey = hero
	runner.hunt(null, false)
	runner._twice = false
	await _until(func() -> bool: return runner.locked, 4.0)
	var ahead := (runner.facing.x / maxf(absf(runner.facing.y), 0.01)) * absf(hero.position.y - runner.position.y) + runner.position.x - hero.position.x
	_check("달리는 사람은 가는 앞을 겨눈다 %d" % ahead, ahead > 30.0)
	_move = Vector2.ZERO
	await _until(func() -> bool: return runner.state == "low", 2.0)
	_check("그때 멈추면 빗나간다 %d" % hero.hp, hero.hp == Rules.HERO.hp)
	# 속이기: 뛸 듯이 웅크렸다가 옆으로 돌아 다시 웅크립니다. 진짜 예고는 줄지 않습니다
	await _set_wolves("wolf", [Vector2(300, 0)])
	var sly := _wolves()[0]
	hero.safe = 99.0
	sly.prey = hero
	sly.hunt(null, true)
	await _until(func() -> bool: return sly.state == "warn", 3.0)
	var veered: bool = await _until(func() -> bool: return sly.state == "veer", 1.0)
	await _frames(8)
	await _shoot("wolf_veer")
	await _until(func() -> bool: return sly.state == "warn", 2.0)
	var begun := world.clock
	await _until(func() -> bool: return sly.state == "strike", 2.0)
	_check("속인 뒤에도 다시 온전히 예고하고 뛴다 %.2f초" % (world.clock - begun), veered and world.clock - begun > float(Rules.WOLF.warn) - 0.05)
	# 웅크린 늑대는 가볍게 한 번 맞아서는 멈추지 않고, 두 번이면 멈춥니다
	await _set_wolves("wolf", [Vector2(200, 0)])
	var braced := _wolves()[0]
	braced.prey = hero
	braced.hunt(null, false)
	await _until(func() -> bool: return braced.state == "warn", 3.0)
	braced.take(10.0, Vector2.RIGHT, 10.0, false)
	var kept := braced.state == "warn"
	braced.take(10.0, Vector2.RIGHT, 10.0, false)
	_check("웅크린 늑대는 칼 한 번에는 버티고 두 번에 멈춘다", kept and braced.state == "stagger")
	# 쓰러지면 일어나 달아나고, 숲으로 사라집니다
	await _set_wolves("wolf,wolf,wolf", [Vector2(120, 0), Vector2(-420, 0), Vector2(-420, 120)])
	var beaten := _wolves()[0]
	beaten.take(float(Rules.WOLF.hp) * 0.6, Vector2.RIGHT, 40.0, false)
	_check("크게 다치면 달아나 상처를 핥는다 (%s)" % beaten.state, beaten.state == "nurse")
	await _until(func() -> bool: return beaten.state != "nurse", 6.0)
	_check("그러고는 돌아온다 (%s)" % beaten.state, beaten.state == "idle" and beaten.alive())
	beaten.take(999.0, Vector2.RIGHT, 40.0, false)
	await _frames(50)
	await _shoot("wolf_lie")
	_check("쓰러져 눕는다", not beaten.alive() and beaten.state == "dead" and world.foes.has(beaten))
	await _until(func() -> bool: return beaten.t > Wolf.BEATEN.fall + Wolf.BEATEN.lie + Wolf.BEATEN.rise + 0.4, 4.0)
	await _shoot("wolf_flee")
	var id := beaten.get_instance_id()
	beaten = null
	var gone := await _until(func() -> bool: return not is_instance_id_valid(id), 4.0)
	_check("비틀비틀 일어나 숲으로 달아난다", gone and _wolves().size() == 2)
	# 장면이 숨겨 둔 늑대는 없는 것과 같고, 풀면 그 자리에서 나타납니다
	await _set_wolves("wolf,wolf", [Vector2(200, 0), Vector2(-200, 0)])
	var hid := _wolves()[0]
	var other := _wolves()[1]
	for wolf: Wolf in [hid, other]:
		wolf.awake = false
		wolf.shut = true
	var lay := hid.position
	await _frames(40)
	_check("숨겨 둔 늑대는 보이지도 맞지도 움직이지도 않는다", not hid.visible and not hid.can_be_hit() and hid.overhead() and hid.position == lay)
	hid.shut = false
	await _frames(2)
	_check("풀면 그 자리에서 나타난다", hid.visible and hid.can_be_hit() and hid.position.distance_to(lay) < 4.0 and not other.visible)
	other.awake = true
	await _frames(2)
	_check("싸움이 시작되면 저절로 풀린다", other.visible and not other.shut)


# --- 말풍선 ---

## 셋이 붙어 서서 한꺼번에 외쳐도 말풍선이 서로를 덮지 않습니다. 같은 사람이 또 말하면 앞말은 지워집니다.
func _part_talk() -> void:
	await _set_up("hornet", "sword", [Vector2(900, 0)])
	world._data.fights[0].wake_near = 10.0
	world.begin(0)
	await _frames(2)
	var speech := world.speech
	var mates := world.party.mates
	for spot: Vector2 in [Vector2.ZERO, Vector2(0, -260)]:      # 위가 트인 자리와, 머리가 화면의 위쪽 끝에 가까운 자리
		speech.clear()
		for i in mates.size():
			mates[i].position = world.settle(world.hero.position + spot + Vector2(30 * (i - 1), -16 * i))
		speech.say(mates[0], "지금이야, 베어!", 0.0, 1.3)
		await _frames(6)
		speech.say(mates[1], "고마워요!", 0.0, 1.3)
		speech.say(mates[2], "오, 오지 마세요!", 0.0, 1.3)
		var run := 0
		var most := 0
		for i in 60:
			await _frames(1)
			run = 0 if speech.apart() else run + 1
			most = maxi(most, run)
			if i == 20:
				_check("셋이 함께 말하고 모두 화면 안이다 %s" % [speech.showing()], speech.showing().size() == 3 and speech.in_frame())
				await _shoot("talk")
		_check("말풍선이 서로 덮지 않는다. 가장 오래 겹친 것 %d장" % most, most <= 1)
		speech.say(mates[2], "살았습니다!", 0.0, 1.3)
		await _frames(1)
		_check("같은 사람이 또 말하면 앞말은 지워진다 %s" % [speech.showing()], not speech.showing().has("오, 오지 마세요!") and speech.showing().has("살았습니다!"))


# --- 11. 늑대 떼 ---

## 바닥에서 잰, 두 늑대가 who 를 사이에 두고 벌어진 각도.
func _between(who: Node2D, one: Vector2, two: Vector2) -> float:
	return absf(angle_difference(Pack.side(who.position, one), Pack.side(who.position, two)))


## 늑대들이 at 의 둘레에 벌려 선 사이 가운데 가장 넓은 것(라디안).
func _widest(at: Vector2, all: Array[Wolf]) -> float:
	var sides := all.map(func(wolf: Wolf) -> float: return fposmod(Pack.side(at, wolf.position), TAU))
	sides.sort()
	var most := 0.0
	for i in sides.size():
		most = maxf(most, fposmod(float(sides[(i + 1) % sides.size()]) - float(sides[i]), TAU))
	return most


func _part_pack() -> void:
	var hero := world.hero
	var around := [Vector2(330, 0), Vector2(-330, 0), Vector2(0, 330), Vector2(0, -330)]
	# 둘러싸기: 한쪽에 몰려 있던 떼가 둘레에 고르게 벌려 섭니다
	await _set_wolves("wolf,wolf,wolf,wolf,wolf,wolf", [Vector2(300, 0), Vector2(300, 60), Vector2(300, -60), Vector2(340, 110), Vector2(340, -110), Vector2(370, 0)])
	hero.safe = 999.0
	var before := _widest(hero.position, _wolves())
	await _frames(60 * 5)
	var spread := _widest(world.party.pack.hub(), _wolves())
	_check("한쪽에 몰려 있던 여섯이 5초 안에 고르게 둘러선다. 가장 넓은 사이 %d도 → %d도" % [rad_to_deg(before), rad_to_deg(spread)], before > 4.0 and spread < TAU / 6.0 * 1.6)
	var seats := _wolves().map(func(wolf: Wolf) -> float: return Pack.side(world.party.pack.hub(), wolf.position))
	world.party.pack.spin = 1.0
	world.party.pack._spin_in = 99.0
	await _frames(60 * 3)
	var turned := []
	for i in seats.size():
		turned.append(roundi(rad_to_deg(angle_difference(seats[i], Pack.side(world.party.pack.hub(), _wolves()[i].position)))))
	_check("떼가 한 방향으로 함께 돈다 %s도" % [turned], turned.min() > 15)
	await _shoot("pack_around")
	# 한 사람을 에워싸고 하나씩 뛰기: 앞의 것을 피해 비켜난 쪽의 늑대가 다음에 뜁니다
	for side: float in [1.0, -1.0]:
		await _set_wolves("wolf,wolf,wolf", [Vector2(330, 0), Vector2(-200, 260), Vector2(-200, -260)])
		hero.safe = 99.0
		var ring := _wolves()
		world.party.pack.spin = 0.0
		world.party.pack._spin_in = 99.0
		var gang_: Array = world.party.pack._surround(ring[0], hero, 3, [ring[1], ring[2]], true)
		_check("셋이 한 사람을 에워싼다 %d" % gang_.size(), gang_.size() == 3)
		await _until(func() -> bool: return ring.any(func(w: Wolf) -> bool: return w.state == "warn"), 3.0)
		var least := minf(minf(_between(hero, ring[0].position, ring[1].position), _between(hero, ring[1].position, ring[2].position)), _between(hero, ring[2].position, ring[0].position))
		_check("서로 90도 넘게 벌어져 선다 %d도" % rad_to_deg(least), least > PI * 0.5)
		var one: Wolf = ring.filter(func(w: Wolf) -> bool: return w.state == "warn")[0]
		await _shoot("pack_ring")
		_check("하나씩 웅크린다", ring.filter(func(w: Wolf) -> bool: return w.state == "warn").size() == 1)
		await _until(func() -> bool: return one.locked, 2.0)
		var way := Rules.screen(Rules.ground(hero.position - one.position).normalized().orthogonal() * side)
		await _until(func() -> bool: return one.state == "strike", 2.0)
		hero.position = world.settle(hero.position + way * 120.0)
		await _until(func() -> bool: return ring.any(func(w: Wolf) -> bool: return w != one and w.state == "warn"), 2.0)
		var two: Wolf = ring.filter(func(w: Wolf) -> bool: return w != one and w.state == "warn")[0]
		_check("비켜난 쪽에 선 늑대가 다음에 뛴다", Rules.ground(two.position - hero.position).dot(Rules.ground(way)) > 0.0)
		await _shoot("pack_ring_next")
		await _until(func() -> bool: return ring.all(func(w: Wolf) -> bool: return w.state == "idle"), 7.0)
		_check("모두 뛰고 나면 물러난다", world.party.pack._gangs.is_empty())
	# 한꺼번에 나서는 수와, 한 사람에게 잇달아 뛰는 늑대들이 벌어진 각도
	await _set_up("wolf,wolf,wolf,wolf,wolf,wolf", "sword", around + [Vector2(240, 240), Vector2(-240, -240)])
	hero.safe = 999.0
	var most := 0
	var on_hero := 0
	var last := {}       # 사람 → 그 사람에게 마지막으로 뛴 [늑대, 때, 올 쪽]
	var angles := []
	for i in 60 * 24:
		for mate in world.party.mates:
			mate.hp = mate.rules.hp
		for wolf in _wolves():
			wolf.hp = Rules.WOLF.hp
		await _frames(1)
		most = maxi(most, world.party.pack.out())
		on_hero = maxi(on_hero, world.party.pack.out(hero))
		for wolf in _wolves():
			if wolf.state == "strike" and not wolf._snapping and wolf.t < 0.02 and world.party.up(wolf.prey):
				var side := Pack.side(wolf.prey.position, wolf.position)
				var was: Array = last.get(wolf.prey, [])
				if not was.is_empty() and was[0] != wolf and world.clock - float(was[1]) < 2.0:
					angles.append(roundi(rad_to_deg(absf(angle_difference(was[2], side)))))
				last[wolf.prey] = [wolf, world.clock, side]
	_check("한꺼번에 나서는 것은 많아야 %d마리이고, 주인공에게는 %d마리다" % [most, on_hero], most >= 2 and most <= int(Rules.WOLF.most) + 1 and on_hero <= int(Rules.WOLF.on_one) + 1)
	var wide := angles.filter(func(one: int) -> bool: return one >= 75).size()
	_check("한 사람에게 잇달아 뛰는 늑대들은 거의 늘 다른 쪽에서 온다 %d/%d %s도" % [wide, angles.size(), angles], angles.size() >= 6 and wide >= angles.size() * 0.75)
	# 둘이 함께: 가운데에서 구르면 저희끼리 부딪힙니다
	await _set_wolves("wolf,wolf", [Vector2(300, 0), Vector2(-300, 0)])
	hero.safe = 99.0
	var two := _wolves()
	var gone: Array = world.party.pack._surround(two[0], hero, 2, [two[1]])
	_check("둘이 한 사람을 에워싼다 %d" % gone.size(), gone.size() == 2)
	await _until(func() -> bool: return two.all(func(w: Wolf) -> bool: return w.locked), 5.0)
	var across := absf(angle_difference(Rules.ground(two[0].position - hero.position).angle(), Rules.ground(two[1].position - hero.position).angle()))
	_check("마주 보고 함께 웅크린다. 벌어진 각도 %d도" % rad_to_deg(across), across > 2.4 and absf(two[0].t - two[1].t) < 0.05)
	await _shoot("pack_pair")
	hero.position = world.settle(hero.position + Vector2(0, 150))
	var crashed: bool = await _until(func() -> bool: return two.all(func(w: Wolf) -> bool: return w.state == "reel"), 2.0)
	await _frames(6)
	await _shoot("pack_crash")
	_check("아무도 물지 못하고 부딪히면 둘 다 비틀거린다", crashed)
	var hp := two[0].hp
	two[0].take(10.0, Vector2.RIGHT, 0.0, false)
	_check("비틀거리는 동안에는 칼이 더 들어간다 %.1f" % (hp - two[0].hp), is_equal_approx(hp - two[0].hp, 10.0 * float(Rules.WOLF.gap_cut)))
	# 끌고 가기
	var toby := _mate("priest")
	if toby != null:
		for save: bool in [true, false]:
			await _set_wolves("wolf,wolf", [Vector2(-330, 0), Vector2(420, 260)], ["priest"])
			var thief := _wolves()[0]
			hero.safe = 99.0
			toby.position = world.settle(_spot + Vector2(-190, 0))
			toby.safe = 0.0
			_quiet(toby)
			thief.position = world.settle(_spot + Vector2(-420, 0))
			thief.prey = toby
			thief.hunt(null, false)
			thief._twice = false
			var taken: bool = await _until(func() -> bool:
				toby.position = toby.position if toby.mode == "dragged" else world.settle(_spot + Vector2(-190, 0))
				return toby.mode == "dragged", 5.0)
			var far := Rules.span(toby.position - hero.position)
			_check("떨어져 있는 토비를 물고 끌고 간다", taken and thief.dragging() == toby)
			await _frames(120)
			await _shoot("pack_drag")
			_check("사람들에게서 멀어지는 쪽으로 끌려간다 %d → %d" % [far, Rules.span(toby.position - hero.position)], Rules.span(toby.position - hero.position) > far + 100.0)
			if save:
				thief.take(10.0, Vector2.LEFT, 10.0, false)
				await _frames(2)
				_check("한 대만 때리면 놓는다", toby.mode != "dragged" and toby.standing() and thief.state == "stagger")
			else:
				await _until(func() -> bool: return toby.mode == "down", Rules.WOLF.drag + 1.0)
				_check("그대로 두면 주저앉는다", toby.mode == "down" and thief.dragging() == null)
		await _set_wolves("wolf", [Vector2(-330, 0)], ["reed"])
		var reed := _mate("reed")
		if reed != null:
			reed.position = world.settle(_spot + Vector2(-190, 0))
			_check("리드는 끌고 가지 못한다", not _wolves()[0]._carries_off(reed) and not _wolves()[0]._carries_off(hero))
	# 우두머리의 울음
	for stop: bool in [true, false]:
		await _set_wolves("wolf:old,wolf,wolf", [Vector2(300, 0), Vector2(-420, 0), Vector2(-420, 160)])
		hero.safe = 99.0
		var elder := _wolves()[0]
		_check("늙은 우두머리는 체력이 많다 %d" % elder.hp, elder.old and elder.hp == float(Rules.WOLF.old.hp))
		elder._howl_in = 0.0
		var howled: bool = await _until(func() -> bool: return elder.state == "howl", 4.0)
		await _frames(50)
		await _shoot("pack_howl")
		if stop:
			elder.take(10.0, Vector2.RIGHT, 10.0, false)
			_check("우는 동안 때리면 끊긴다", howled and elder.state == "stagger" and world.party.pack.rage <= 0.0)
		else:
			await _until(func() -> bool: return elder.state != "howl", 3.0)
			_check("끝까지 울면 떼가 사나워진다 %.1f초" % world.party.pack.rage, world.party.pack.rage > 7.0)
			elder.take(9999.0, Vector2.RIGHT, 10.0, false)
			_check("우두머리가 쓰러지면 떼가 주춤한다", world.party.pack.rage == 0.0 and world.party.pack.cowed > 2.5)
	# 마지막 하나
	await _set_wolves("wolf,wolf,wolf", [Vector2(200, 0), Vector2(-420, 0), Vector2(-420, 160)])
	hero.safe = 99.0
	await _frames(4)
	var three := _wolves()
	three[0].take(9999.0, Vector2.RIGHT, 10.0, false)
	three[1].take(9999.0, Vector2.LEFT, 10.0, false)
	await _frames(20)
	await _shoot("pack_last")
	_check("혼자 남은 늑대는 싸우지 않고 달아난다", not three[2].alive())
	_check("모두 물러가면 싸움이 끝난다", await _until(func() -> bool: return not world.fighting, 6.0))


# --- 12. 거미 ---

func _spider() -> Spider:
	for foe in world.foes:
		if foe is Spider:
			return foe
	return null


## 거미 하나를 세우고 id 만 하게 합니다. "" 이면 아무것도 하지 않고 곁을 맴돕니다. 동료는 ids 만 남습니다.
func _set_spider(id: String, where: Vector2, ids: Array = []) -> Spider:
	await _set_up("spider", "sword", [where])
	_only(ids)
	var spider := _spider()
	spider.only = id
	spider.next = id
	spider.prey = world.hero
	if id == "":
		_hold(spider)
		spider._trail = 999.0
	return spider


## 읽은 예고에서 걷거나 굴러 빠져나갑니다. 치지는 않습니다.
func _shun(_dt: float) -> Vector2:
	_heed()
	return _flee() if _in_danger(world.hero.position, 0.0) else Vector2.ZERO


func _part_spider() -> void:
	var hero := world.hero
	for id: String in ["stab", "spit", "pounce", "drop"]:
		for dodge: bool in [false, true]:
			var spider: Spider = await _set_spider(id, Vector2(170 if id == "stab" else 380, 0))
			hero.safe = 0.0
			await _until(func() -> bool: return spider.warning(), 6.0)
			var from := world.clock
			if dodge:
				_mind = _shun
			else:
				await _until(func() -> bool: return spider.locked or spider.state != "warn", 2.0)
				await _shoot("spider_" + id)
			var hit: bool = await _until(func() -> bool: return hero.hp < Rules.HERO.hp, 1.6)
			var sec := world.clock - from
			if dodge:
				_check("%s: 읽고 피하면 맞지 않는다" % id, not hit and hero.state != "bound")
				if id == "stab":      # 남은 찍기까지 모두 피하면 다리가 박힙니다
					var stuck: bool = await _until(func() -> bool: return spider.state == "rest", 5.0)
					_mind = Callable()
					await _frames(6)
					await _shoot("spider_stuck")
					var hp := spider.hp
					await _cut(spider)
					_check("마지막 찍기까지 피하면 다리가 박혀 칼이 더 들어간다 %.0f" % (hp - spider.hp), stuck and spider.gap > 0.0 and is_equal_approx(hp - spider.hp, Rules.SWORD[0].damage * float(Rules.SPIDER.gap)))
				_mind = Callable()
			else:
				await _frames(4)
				await _shoot("spider_%s_hit" % id)
				_check("%s: 서 있으면 맞는다 %d. 붉은 자리가 보인 뒤 %.2f초" % [id, Rules.HERO.hp - hero.hp, sec], hit and is_equal_approx(Rules.HERO.hp - hero.hp, Rules.SPIDER_MOVES[id].damage) and sec > 0.6)
				if id == "spit":
					_check("거미줄에 맞으면 묶인다", world.party.bound(hero) and hero.state == "bound")
	# 뒤로 돌아가기: 다치게 하지 않고, 지나간 자리에 거미줄이 깔립니다
	var round_: Spider = await _set_spider("scuttle", Vector2(190, 0))
	hero.safe = 0.0
	await _until(func() -> bool: return round_.state == "scuttle", 3.0)
	round_.only = "stab"
	var began := Rules.ground(round_.position - hero.position).angle()
	await _until(func() -> bool: return round_.state != "scuttle", 2.0)
	var swept := absf(angle_difference(began, Rules.ground(round_.position - hero.position).angle()))
	_check("옆으로 돌아 뒤로 간다 %d도. 지나간 자리에 거미줄이 %d개 깔린다" % [rad_to_deg(swept), world.party.webs.count()], swept > 1.4 and world.party.webs.count() >= 1 and hero.hp == Rules.HERO.hp)
	# 등의 마른 잎에 불이 붙으면 날뜁니다
	var dry: Spider = await _set_spider("", Vector2(260, 0))
	hero.safe = 99.0
	dry.catch_fire(2.0)
	await _frames(20)
	await _shoot("spider_fire")
	var wild := dry.state == "reel" and dry.gap > 0.0
	await _until(func() -> bool: return dry.state != "reel", 3.0)
	dry.catch_fire(2.0)
	_check("등의 마른 잎에 불이 붙으면 날뛰고, 잇달아서는 되지 않는다", wild and dry.state != "reel")
	# 불러온 리드
	if _mate("reed") != null:
		var struck: Spider = await _set_spider("", Vector2(240, 0), ["reed"])
		hero.safe = 99.0
		await _frames(20)
		world.tandem.press()
		var open: bool = await _until(func() -> bool: return struck.state == "reel", 3.0)
		await _frames(10)
		await _shoot("spider_reed")
		_check("부르면 리드가 앞다리를 쳐 주저앉힌다 틈 %.1f초" % struck.gap, open and struck.gap > float(Rules.REED.open) * float(Rules.SPIDER.sober) - 0.4)
	# 매달린 것을 에일라가 떨어뜨립니다
	var elf := _mate("elf")
	if elf != null:
		var hung: Spider = await _set_spider("drop", Vector2(300, 0), ["elf"])
		hero.safe = 99.0
		elf._again = 9.0
		await _until(func() -> bool: return hung.state == "hang", 3.0)
		await _frames(24)
		await _shoot("spider_hang")
		_check("매달려 있는 동안에는 칼이 닿지 않고, 에일라가 그것을 겨눈다", not hung.can_be_hit() and hung.aloft() and elf._mark == hung)
		hung.shaken = float(Rules.SPIDER.sturdy) - 1.0      # 다음 화살에 떨어집니다
		var down: bool = await _until(func() -> bool: return hung.state == "flip", 4.0)
		await _frames(16)
		await _shoot("spider_flip")
		var hp := hung.hp
		_quiet(elf)
		await _cut(hung)
		_check("화살에 떨어지면 뒤집혀 배를 드러낸다 틈 %.1f초, 칼이 두 배 %.0f" % [hung.gap, hp - hung.hp], down and hung.gap > 2.0 and hp - hung.hp >= Rules.SWORD[0].damage * float(Rules.SPIDER.belly) - 0.1)
		await _until(func() -> bool: return hung.state == "idle", 5.0)
		_check("그러고는 도로 일어선다", hung.state == "idle" and hung.position.distance_to(world.settle(hung.position)) < 1.0)
	# 누구를 노리는지
	var toby := _mate("priest")
	if toby != null:
		var sly: Spider = await _set_spider("", Vector2(260, 0), ["reed", "priest"])
		hero.safe = 99.0
		toby.position = world.settle(_spot + Vector2(-300, 0))
		await _frames(2)
		var lone := 0
		for i in 20:
			lone += int(sly._whom("pounce") == toby)
		_check("일행에게서 떨어져 있는 사람을 노린다 %d/20" % lone, lone >= 15)
		world.party.sicken(hero, "web")
		var tied := 0
		toby.position = world.settle(hero.position + Vector2(-70, 0))
		for i in 20:
			tied += int(sly._whom("pounce") == hero)
		_check("묶인 사람이 있으면 그 사람부터 노린다 %d/20" % tied, tied >= 18)
	# 매달린 채 쓰러지기
	var last: Spider = await _set_spider("drop", Vector2(300, 0))
	hero.safe = 99.0
	await _until(func() -> bool: return last.state == "hang", 3.0)
	last.take(99999.0, Vector2.LEFT, 0.0, true)
	await _frames(8)
	await _shoot("spider_die_fall")
	var fell := last._high > 10.0
	await _frames(60)
	await _shoot("spider_die")
	_check("매달린 채 쓰러지면 떨어져서 눕고, 싸움이 끝난다", fell and last._high == 0.0 and await _until(func() -> bool: return not world.fighting, 5.0))


# --- 13. 거미줄 ---

func _part_web() -> void:
	var hero := world.hero
	var webs := world.party.webs
	var took := {}
	for how: String in ["still", "tap", "hold"]:
		await _set_spider("", Vector2(460, 0))
		hero.safe = 0.0
		await _frames(3)
		world.party.sicken(hero, "web")
		var from := world.clock
		var at := hero.position
		_move = Vector2.LEFT
		var next := world.clock + 0.2
		while world.party.bound(hero) and world.clock - from < 5.0:
			if how == "tap" and world.clock >= next:      # 1초에 여섯 번쯤
				next += 0.16
				hero.press("attack" if randf() < 0.5 else "roll")
			elif how == "hold":
				hero.hold_attack()
			if world.clock - from > 0.5 and world.clock - from < 0.52:
				_check("묶이면 걷지 못한다", hero.position.distance_to(at) < 1.0 and hero.state == "bound")
				await _shoot("web_bound_" + how)
			await _frames(1)
		took[how] = world.clock - from
		_move = Vector2.ZERO
		await _frames(2)
		await _shoot("web_free_" + how)
		_check("풀리면 든 무기가 돌아온다", hero.state in ["idle", "attack", "roll"] and hero.figure.who == Hero.WEAPONS.sword[1])
	_check("가만히 있으면 %.1f초, 빠르게 누르면 %.1f초, 누르고만 있으면 %.1f초에 풀린다" % [took.still, took.tap, took.hold], took.still > 2.3 and took.tap < 1.4 and took.tap > 0.8 and took.hold > 2.3)
	# 불로 태우기
	await _set_spider("", Vector2(460, 0))
	hero.wield("great")
	hero.heat = 1.0
	world.party.sicken(hero, "web")
	await _frames(6)
	hero.press("skill_1")
	await _frames(3)
	_check("달아올라 있으면 W 로 바로 태운다 (%s)" % hero.state, hero.state == "release" and not world.party.bound(hero) and hero.figure.who == Hero.WEAPONS.great[1])
	# 묶인 채 맞으면 끊어집니다
	var foe: Spider = await _set_spider("", Vector2(300, 0))
	hero.safe = 0.0
	world.party.sicken(hero, "web")
	await _frames(4)
	_check("막 묶인 사람에게는 곧바로 닿을 공격을 하지 않는다", not world.party.clear_of(foe, hero, 0.6) and world.party.clear_of(foe, hero, float(Rules.ILLS.web.grace) + 0.1))
	foe.bite({"shape": "fan", "from": hero.position, "facing": Vector2.RIGHT, "reach": 60.0, "arc": 360.0}, 10.0, 40.0, foe.position)
	await _frames(2)
	_check("맞으면 거미줄도 끊어진다 (%s)" % hero.state, not world.party.bound(hero) and hero.state == "hurt")
	# 바닥에 깔린 것
	await _set_spider("", Vector2(460, 0))
	hero.safe = 99.0
	var paces := []
	for on: bool in [false, true]:
		hero.position = world.settle(_spot)
		if on:
			webs.lay(_spot)
		await _frames(20)
		var was := hero.position
		_move = Vector2.DOWN
		await _frames(6)
		paces.append(hero.position.distance_to(was))
		_move = Vector2.ZERO
	await _shoot("web_floor")
	_check("거미줄을 밟으면 느려진다 %.0f → %.0f" % paces, paces[1] < paces[0] * 0.75 and webs.count() == 1)
	hero.position = world.settle(_spot + Vector2(-60, 0))
	hero.facing = Vector2.RIGHT
	hero.press("attack")
	await _until(func() -> bool: return webs.count() == 0, 1.0)
	_check("칼이 닿으면 없어진다", webs.count() == 0)
	webs.lay(_spot + Vector2(0, 40))
	webs.burn(hero.position, 150.0)
	await _frames(8)
	await _shoot("web_burn")
	_check("불에 타 없어진다", webs.count() == 0)
	# 묶고 나면 바로 덮치러 옵니다. 구해 줄 시간은 남기고, 그동안 붉은 줄이 보입니다
	var toby := _mate("priest")
	if toby != null:
		for save: bool in [false, true]:
			var hunter: Spider = await _set_spider("", Vector2(260, 0), ["priest"])
			hero.safe = 99.0
			toby._again = 99.0
			toby.position = world.settle(_spot + Vector2(-60, 170))
			toby.safe = 0.0
			await _frames(2)
			world.party.sicken(toby, "web")
			hunter._pause = 0.0
			hunter.only = ""
			hunter.caught(toby)
			var from := world.clock
			var seen: bool = await _until(func() -> bool: return hunter.move == "pounce" and hunter.state == "warn" and hunter.reaches(toby.position, 10.0), 1.5)
			var shown := world.clock - from
			await _frames(30)
			await _shoot("web_hunt_%s" % save)
			if save:
				hero.position = world.settle(toby.position + Vector2(-70, 0))
				hero.facing = Vector2.RIGHT
				hero.press("attack")
				await _until(func() -> bool: return not world.party.bound(toby), 0.6)
				_check("곁에서 한 번 베면 풀려난다", not world.party.bound(toby) and toby.mode != "webbed" and toby.hp == float(toby.rules.hp))
			else:
				var bitten: bool = await _until(func() -> bool: return toby.hp < float(toby.rules.hp), 3.0)
				var sec := world.clock - from
				_check("묶은 사람을 바로 덮친다. 붉은 줄은 %.1f초 만에 보이고, 닿기까지 %.1f초" % [shown, sec], seen and shown < 0.7 and bitten and sec >= float(Rules.ILLS.web.spare) - 0.05 and sec < float(Rules.ILLS.web.mate))
				_check("구하지 못하면 곱절로 다친다 %d" % (float(toby.rules.hp) - toby.hp), is_equal_approx(float(toby.rules.hp) - toby.hp, minf(Rules.SPIDER_MOVES.pounce.damage * float(Rules.ILLS.web.bare), toby.rules.hp)))
	# 묶인 동료
	var reed := _mate("reed")
	if reed != null:
		await _set_spider("", Vector2(460, 0), ["reed"])
		hero.safe = 99.0
		reed.position = world.settle(_spot + Vector2(80, 0))
		world.party.sicken(reed, "web")
		await _frames(30)
		await _shoot("web_reed")
		_check("묶인 동료는 치지도 피하지도 못한다", reed.mode == "webbed" and not reed.can_strike())
		hero.position = world.settle(reed.position + Vector2(-70, 0))
		hero.facing = Vector2.RIGHT
		hero.press("attack")
		await _until(func() -> bool: return not world.party.bound(reed), 0.6)
		_check("곁에서 한 번 베면 풀려난다", not world.party.bound(reed) and reed.mode != "webbed" and reed.hp == float(reed.rules.hp))
	var priest := _mate("priest")
	if priest != null:
		await _set_spider("", Vector2(460, 0), ["reed", "priest"])
		hero.safe = 99.0
		world.party.sicken(hero, "web")
		world.party.ills[hero].left = 9.0
		priest._again = 0.0
		var from := world.clock
		var freed: bool = await _until(func() -> bool: return not world.party.bound(hero), 6.0)
		_check("토비의 약병이 닿으면 풀린다 %.1f초" % (world.clock - from), freed and world.clock - from < 5.0)
	# 안내는 처음 묶였을 때 한 번만
	await _set_spider("", Vector2(460, 0))
	hero.safe = 99.0
	world.coach.done.erase("web")
	await _frames(4)
	world.party.sicken(hero, "web")
	await _until(func() -> bool: return world.coach.now == "web", 1.0)
	await _frames(20)
	await _shoot("hint_web")
	var told := world.coach.now == "web"
	for i in 30:
		if world.party.bound(hero):
			hero.press("roll")
			await _frames(10)
	_check("처음 묶이면 푸는 방법이 나오고, 풀리면 닫힌다", told and world.coach.now == "" and world.coach.done.has("web"))


# --- 14. 새끼 거미 ---

func _part_litter() -> void:
	var hero := world.hero
	var ids := world.party.mates.map(func(m: Fellow) -> String: return m.id)
	var mother: Spider = await _set_spider("", Vector2(330, 0), ids)
	hero.safe = 99.0
	for mate in world.party.mates:
		_quiet(mate)
	mother.take(float(Rules.SPIDER.hp) * 0.52, Vector2.RIGHT, 0.0, false)
	mother._pause = 0.4
	var cried: bool = await _until(func() -> bool: return mother.state == "roar", 3.0)
	await _frames(24)
	await _shoot("litter_roar")
	await _until(func() -> bool: return _beasts("spiderling").size() == int(Rules.SPIDER.litter), 2.0)
	await _frames(24)
	await _shoot("litter_come")
	var brood := _beasts("spiderling")
	_check("체력이 절반이면 울어 새끼 %d마리를 부른다. 내려오는 동안에는 덤비지 않는다" % brood.size(), cried and mother.angry and brood.size() == int(Rules.SPIDER.litter) and brood.all(func(one: Beast) -> bool: return not one.awake and not one.can_be_hit()))
	_hold(mother)
	await _until(func() -> bool: return brood.all(func(one: Beast) -> bool: return one.awake), 3.0)
	await _frames(40)
	await _shoot("litter_prowl")
	if "priest" in ids and "elf" in ids:
		var weak := brood.filter(func(one: Beast) -> bool: return one.prey is FellowPriest or one.prey is FellowElf).size()
		_check("새끼는 토비와 에일라부터 노린다 %d/4" % weak, weak >= 2)
	var bitten: bool = await _until(func() -> bool: return world.party.mates.any(func(m: Fellow) -> bool: return m.hp < float(m.rules.hp)) or brood.any(func(one: Beast) -> bool: return one.state == "strike"), 8.0)
	_check("새끼는 웅크렸다가 뛰어 문다", bitten)
	hero.wield("great")
	await _cut(brood[0])
	_check("대검 한 번이면 쓰러진다", not brood[0].alive())
	await _shoot("litter_cut")
	mother.take(99999.0, Vector2.RIGHT, 0.0, true)
	await _frames(10)
	await _shoot("litter_scatter")
	_check("어미가 쓰러지면 흩어지고, 싸움이 끝난다", _beasts("spiderling").is_empty() and await _until(func() -> bool: return not world.fighting, 5.0))


# --- 15. 봇 ---

## 봇의 한 장. 동료가 주저앉았으면 가서 일으키고, 큰 괴물이 가까우면 리드를 부릅니다. 나머지는 몬스터의 시험과 같습니다.
func _fight(dt: float) -> Vector2:
	var hero := world.hero
	_call_in -= dt
	if world.party.on() and world.fighting and hero.alive():
		_heed()
		if hero.state == "bound":      # 거미줄에 묶였으면 불을 풀거나, 사람의 빠르기로 눌러 댑니다
			if hero.can_release():
				hero.press("skill_1")
			elif _tap <= 0.0:
				_tap = 0.15
				hero.press("attack")
			return Vector2.ZERO
		_call()
		var fallen: Fellow
		for mate in world.party.mates:
			if mate.mode == "down" and mate.id not in _lost and (fallen == null or Rules.span(mate.position - hero.position) < Rules.span(fallen.position - hero.position)):
				fallen = mate
		if fallen != null and not _alone and not _in_danger(hero.position, 4.0):
			if Rules.span(fallen.position - hero.position) < 50.0:
				return Vector2.ZERO
			var way := _way(fallen.position)
			return Vector2.ZERO if _in_danger(hero.position + way * 20.0, 14.0) else way
	return super(dt)


## 틈을 낼 만한 괴물이 가까이 있으면 리드를 부릅니다(E).
func _call() -> void:
	if not world.tandem.on() or world.tandem.wait > 0.0 or _call_in > 0.0:
		return
	for foe in world.foes:
		var urgent := (foe is Wolf and ((foe as Wolf).dragging() != null or (foe as Wolf).howling())) or (foe is ArmourChief and (foe as ArmourChief).inhaling())
		var worth: bool = foe is Beast and ((foe as Beast).tough() or (foe is Spider and foe.gap <= 0.0))
		if foe is Beast and (worth or urgent) and _spends(foe) and (foe as Beast).opens() and Rules.span(foe.position - world.hero.position) < (520.0 if urgent else 260.0):
			_call_in = 1.0
			world.tandem.press()
			break


## 리드를 지금 불러 버려도 아깝지 않은 적인지. 불을 지키는 시험(vigil.gd)은 대장의 입김을 끊으려고 아껴 둡니다.
func _spends(_foe: Bandit) -> bool:
	return true


## 멀리서 맴도는 늑대는 쫓아 나가지 않습니다. 곁에 왔거나, 나섰거나, 내려앉아 있는 것만 벱니다. --chase 는 가리지 않고 쫓아다니는 사람입니다.
func _wants(foe: Bandit) -> bool:
	if foe is Goblin and world.party.pack.about and ((foe as Goblin).ledge or (foe as Goblin).loose() and Rules.span(foe.position - world.hero.position) > 170.0):      # 바위턱 위의 것과, 훔쳐 달아나는 것은 쫓지 않습니다
		return false
	if _chase or not Pack.lurks(foe):
		return true
	return Rules.span(foe.position - world.hero.position) < 150.0


## 칠 것이 없으면 일행의 한가운데로 돌아갑니다.
func _wait_way() -> Vector2:
	var hub := world.party.pack.hub()
	return _way(hub) if world.party.pack.about and Rules.span(hub - world.hero.position) > 90.0 else Vector2.ZERO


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
				if _alone:
					_only([])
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
				for name_: String in ["dealt", "aimed", "suffered", "downs", "raised", "dragged", "struck"]:
					var from_: Dictionary = world.party.get(name_)
					var to_: Dictionary = tables.get_or_add(name_, {})
					for id: String in from_:
						to_[id] = float(to_.get(id, 0.0)) + float(from_[id])
				_mind = Callable()
				await _frames(2)
			print("%s  %s  함께 %s  slip %.2f" % [arm, list, world.party.mates.map(func(m: Fellow) -> String: return m.id) if not _alone else [], _slip])
			print("  진 판 %d/%d  걸린 시간 %s  맞은 횟수 %s  졌을 때 남은 체력 %s" % [lost, _tries, times, hits, left])
			print("  준 피해 %s  노려짐 %s  받은 피해 %s" % [_shares(tables.dealt), _shares(tables.aimed), _shares(tables.suffered)])
			print("  주저앉음 %s  일으킴 %s  끌려감 %s  모루가 맞은 것 %s" % [_counts(tables.downs), _counts(tables.raised), _counts(tables.dragged), tables.struck])
			if _slip == 0.0:
				_check("다 읽고 피하는 봇은 한 대도 맞지 않는다", hits.max() == 0 and lost == 0)


## 사람마다의 몫(%).
func _shares(table: Dictionary) -> String:
	var whole: float = table.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	return " ".join(NAMES.keys().filter(func(id: String) -> bool: return table.has(id)).map(func(id: String) -> String: return "%s %d%%" % [NAMES[id], roundi(table[id] / maxf(whole, 1.0) * 100.0)]))


func _counts(table: Dictionary) -> String:
	return " ".join(NAMES.keys().filter(func(id: String) -> bool: return table.has(id)).map(func(id: String) -> String: return "%s %d" % [NAMES[id], table[id]])) if not table.is_empty() else "없음"
