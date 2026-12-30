extends "res://tests/allies.gd"
## 붉은 안개 숲의 표에 적힌 싸움(tools/art/red_fights.py 의 FIGHTS)을 그대로 여는 시험입니다.  ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=red_forest --both --forest
## 안개의 짙기와 적의 자리와 넷이 선 자리가 게임과 같습니다. `--foes` 로 부른 싸움은 맵의 옅은 안개에서 벌어져 늑대가 훨씬 멀리 도므로, 난이도는 꼭 이것으로 잽니다.
## 싸움마다 봇으로 잽니다.  --pick=0(몇 번째 싸움. 적지 않으면 모두) --tries=8 --slip=0.35 --arm=sword(great) --seed=1.  slip 0 은 한 대도 맞지 않아야 합니다
##   --alone 은 동료 없이 혼자, --without=elf 는 그 사람만 빠진 셋이서, --chase 는 맴도는 늑대까지 쫓아다니는 사람입니다.  --row='{"lull": [1.2, 2.2]}' 는 표를 고치지 않고 싸움의 줄을 바꿔 재는 것입니다
## 늑대굴에 끼어든 고블린의 규칙만 보기:  --part=guests.  쫓아 나가거나 혼자 남은 사람에게 몰아치는 떼의 규칙은 --part=press.  고치의 실로 거미를 잡는 규칙과 대검을 피하는 거미는 --part=threads
## 거미의 숲에서 고치를 구하는 방법:  --free=wise(거의 다 베어 두고, 거미가 매달리거나 곁에 왔을 때 마저 벰. 적지 않으면 이것), first(시작하자마자 셋 다), never(버려둠)
##   --film=pick --pick=0    그 싸움을 봇이 하는 것을 찍습니다(--shots, --every, --sec). 파일 이름의 끝은 그때 떼가 하는 일입니다

const NAMES_ := ["첫 빈터의 늑대", "늑대굴", "거미의 숲"]

var _picks: Array = []
var _pranks := {}      # 구경꾼 고블린이 한 일의 수: shot 쏨, pelt 늑대를 맞힘, topple 턱 위에서 나자빠짐, served 제 돌멩이에 도로 맞음, dash 덤빔, trip 단검이 엎어짐, scared 늑대에게 놀람
var _pranked := {}     # 고블린 → 방금까지의 상태
var _floods := {}      # 물결의 종류(Pack.wave)마다 나온 수와, 거기서 주인공이 물린 수
var _wave_at := 0
var _bitten := 0.0
var _free := "wise"
var _moments := {}     # 거미와의 싸움에서 나온 순간(_mark_moments)마다의 수. 모든 판을 더한 것과, 이 판의 것
var _now_ := {}
var _seen_ := {}       # 방금까지의 거미와 묶인 사람들
var _wait := 0.0       # 칠 수 없는 채로 지난 시간. 0.45초가 안 되는 틈은 잇달아 기다린 것으로 칩니다
var _wait_most := 0.0
var _open_for := 0.0
var _noticed := {}
var _bide := 0.0       # 다 베어 둔 고치의 곁에서 거미를 기다린 시간
var _reasons := {}     # 틈이 난 까닭마다의 길이. 길이가 저마다 달라서, 길이로 까닭을 압니다


func _ready() -> void:
	_parts = ["measure"]
	_tries = 2
	_arms = ["sword"]
	_read_args()
	_picks = range(world._data.fights.size())
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pick="):
			_picks = Array(arg.trim_prefix("--pick=").split(",")).map(func(one: String) -> int: return int(one))
		elif arg.begins_with("--row="):
			var own: Dictionary = JSON.parse_string(arg.trim_prefix("--row="))
			for row: Dictionary in world._data.fights:
				row.merge(own, true)
		elif arg == "--chase":
			_chase = true
		elif arg == "--alone":
			_alone = true
		elif arg.begins_with("--free="):
			_free = arg.trim_prefix("--free=")
		elif arg.begins_with("--without="):
			_lost = Array(arg.trim_prefix("--without=").split(","))
	for card: String in Coach.CARDS:      # 처음 보는 예고에서 시간이 느려지는 안내를 끕니다
		world.coach.done[card] = true
	if DisplayServer.get_name() == "headless":      # 창이 없으면 화면이 정사각형으로 잡힙니다
		get_window().size = Vector2i(1280, 720)
	await _frames(3)
	if _film != "":
		await _roll()
	else:
		for part in _parts:
			await call("_part_" + part)
	print("FOREST %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


## 장면은 이미 본 것으로 치고, index 번째 싸움을 다시 하는 자리에서 엽니다. 쓰러졌다가 다시 할 때와 같습니다.
func _face_fight(index: int, arm: String) -> bool:
	world.restart()
	await _frames(2)
	for i in index + 1:
		world._seen[i] = true
	world.begin(index, true)
	world._calm = 0.0
	world.hero.position = world.settle(Fight._point(world._data.fights[index].retry))
	world.hero.bag.earn(50 - world.hero.bag.gold)      # 고블린이 훔칠 것이 있어야 합니다
	for id: String in ["sword", "great"]:
		world.hero.own(id)
	world.hero.cool()
	world.hero.wield(arm)
	world.party.gather()
	_spot = world.hero.position
	world.cut_to(world._hero_view())
	if world.mist:
		world.mist.reset()
	_mind = Callable()
	_move = Vector2.ZERO
	_fate.clear()
	var toward := Fight._point(world._data.fights[index].enemies[0].slice(1))
	var got := await _until(func() -> bool:
		_move = _way(toward)
		return world.fighting, 20.0)
	_move = Vector2.ZERO
	if _alone or not _lost.is_empty():      # 싸움이 시작되기 전에 눕히면 시작할 때 도로 일어납니다
		_only([] if _alone else world.party.mates.map(func(mate: Fellow) -> String: return mate.id).filter(func(id: String) -> bool: return id not in _lost))
	_last_hp = world.hero.hp
	return got


## 봇이 이 싸움을 끝까지 합니다. 이겼으면 true.
func _finish(index: int, sec := 240.0) -> bool:
	var deaths := world.deaths
	var from := world.clock
	_hits = 0
	_now_ = {}
	_seen_ = {}
	_wait = 0.0
	_wait_most = 0.0
	_mind = _fight
	while world.fight == index and world.clock - from < sec and world.deaths == deaths and world.hero.alive():
		await _frames(1)
		_tally()
	_mind = Callable()
	_move = Vector2.ZERO
	return world.fight > index or (world.hero.alive() and world.foes.is_empty())


func _moment(id: String, much := 1.0) -> void:
	_now_[id] = float(_now_.get(id, 0.0)) + much


## 거미와의 싸움에서 저마다의 몫이 나온 순간을 셉니다. 큰 틈은 매달린 것을 떨어뜨림(flip), 부른 리드(call), 불에 날뜀(panic), 새총(stone), 박힌 다리(stuck), 헛디딤(tangle), 찌르기(probe)입니다.
func _mark_moments() -> void:
	if _reasons.is_empty():
		_reasons = {"call": float(Rules.REED.open) * float(Rules.SPIDER.sober), "tangle": Rules.SPIDER_MOVES.pounce.tangle, "lash": Rules.SPIDER.snare, "panic": Rules.SPIDER.panic, "stone": Rules.POD.open}
	var spider := _spider()
	if spider == null:
		return
	var dt := get_process_delta_time()
	var was: Dictionary = _seen_
	var now := {"state": spider.state, "gap": spider.gap, "angry": spider.angry, "bound": world.party.people().filter(world.party.bound), "stage": world.hero.stage if world.hero.state == "attack" else -1, "hps": {}}
	for mate in world.party.mates:
		now.hps[mate] = mate.hp
	var hero := world.hero
	if was.is_empty():
		_seen_ = now
		return
	if now.state != was.state:
		match now.state:
			"tumble":
				_moment("flip")
			"reel":
				_moment(_why(spider.gap_full))
			"rest" when spider.gap > 0.0:
				_moment("stuck" if spider.move == "stab" else "tangle")
	elif now.gap > float(was.gap) + 0.2 and now.state != "flip":
		_moment("probe")
	for who: Node2D in now.bound:
		if who not in was.bound:
			_moment("bind_hero" if who == hero else "bind_mate")
	for who: Node2D in was.bound:
		if who not in now.bound and who != hero and (who as Fellow).hp >= float(was.hps[who]):      # 맞지 않고 풀려났습니다
			_moment("rescue")
	if now.stage == 3 and was.stage != 3 and spider.gap > 0.0:
		_moment("combo")
	var closed := spider.alive() and not spider.can_be_hit()
	if closed:
		_wait += dt
		_open_for = 0.0
		_wait_most = maxf(_wait_most, _wait)
	else:
		_open_for += dt
		if _open_for > 0.45:
			_wait = 0.0
	if now.gap > 0.0:
		_moment("open_sec", dt)
	_now_.freed = 3.0 - _closed_pods().size()
	if hero.hp < float(was.get("hp", hero.hp)) and _pod_near(150.0):
		_moment("hit_at_pod")
	now.hp = hero.hp
	_seen_ = now


func _pod_near(far: float) -> bool:
	return _closed_pods().any(func(pod: Pod) -> bool: return Rules.span(pod.position - world.hero.position) < far)


## 아직 고블린이 들어 있는 고치들.
func _closed_pods() -> Array:
	return world.drama._pods.values().filter(func(pod: Pod) -> bool: return not pod.empty and not pod.broken and pod != world.drama._pods.load) if world.drama is Grove else []


## 봇이 지금 구하러 갈 고치. 없으면 null.
func _pod_to_free() -> Pod:
	var spider := _spider()
	if _free == "never" or spider == null or world.party.mates.any(func(mate: Fellow) -> bool: return mate.mode == "down" and mate.id not in _lost):
		return null
	var hero := world.hero
	var best: Pod
	var least := INF
	for pod: Pod in _closed_pods():
		var far := Rules.span(pod.position - hero.position)
		if far < least:
			least = far
			best = pod
	if best == null or _free == "first":
		return best
	return best if least < 520.0 and spider.gap <= 0.3 else null


## 지금 pod 를 열면 거미가 떨어지거나 다리가 감기는지. 때를 보는 봇은 한 번만 더 베면 열릴 만큼 베어 두고, 거미가 달려올 때까지 곁에서 기다립니다.
func _ripe(pod: Pod) -> bool:
	if _free != "wise" or pod.left > (10.0 if world.hero.held == "sword" else 34.0):
		_bide = 0.0
		return true
	_bide += get_process_delta_time()
	var spider := _spider()
	return _bide > 5.0 or spider.aloft() or (spider._high <= 0.0 and Rules.span(pod.position - spider.position) < float(Rules.SPIDER.lash) - 20.0)


## 틈의 길이로 본 까닭.
func _why(long: float) -> String:
	for id: String in _reasons:
		if absf(long - float(_reasons[id])) < 0.03:
			return id
	return "other"


## 봇이 구하러 갈, 거미줄에 묶인 동료. 묶일 때마다 한 번, 알아차렸는지 정합니다. 없으면 null.
func _bound_mate() -> Fellow:
	var best: Fellow
	for mate in world.party.mates:
		if not world.party.bound(mate):
			_noticed.erase(mate)
			continue
		if not _noticed.has(mate):
			_noticed[mate] = randf() >= _slip
		if _noticed[mate] and Rules.span(mate.position - world.hero.position) < 460.0:
			best = mate
	return best


func _fight(dt: float) -> Vector2:
	var hero := world.hero
	var goal: Node2D
	if world.fight == 2 and world.fighting and hero.alive() and hero.state != "bound":
		goal = _bound_mate()
		if goal == null:
			goal = _pod_to_free()
	if goal == null:
		return super(dt)
	_call_in -= dt
	_heed()
	if _in_danger(hero.position, 0.0):
		return _flee()
	var to := goal.position - hero.position
	if Rules.span(to) < (104.0 if hero.held == "sword" else 150.0):
		if _tap <= 0.0 and not _coming(hero.position) and (goal is not Pod or _ripe(goal)):
			_tap = 0.1 if _slip == 0.0 else 0.22
			hero.press("attack")
		return to.normalized() * 0.01
	var way := _way(goal.position)
	return Vector2.ZERO if _in_danger(hero.position + way * 20.0, 14.0) else way


## 물결의 종류마다 나온 수와 거기서 물린 수, 그리고 구경꾼 고블린이 하는 일을 셉니다.
func _tally() -> void:
	_mark_moments()
	var pack: Pack = world.party.pack
	if pack._waves != _wave_at:
		_wave_at = pack._waves
		if _wave_at > 0:
			world.party.note(_floods, pack.wave)
	var bitten := float(world.party.struck.get("leap", 0.0))
	if bitten > _bitten:
		world.party.note(_floods, pack.wave + " 물림")
	_bitten = bitten
	for foe in world.foes:
		if not foe is Goblin:
			continue
		var goblin := foe as Goblin
		var was: Array = _pranked.get(goblin, ["", 0.0, -1.0, -1.0])
		var now := [goblin.state, goblin._spook_in, goblin._said.get("oops", -1.0), goblin._said.get("served", -1.0)]
		if now[0] != was[0] and now[0] in ["strike", "topple", "trip"]:
			world.party.note(_pranks, now[0] if now[0] != "strike" else ("dash" if goblin.knife() else "shot"))
		if now[1] > was[1]:
			world.party.note(_pranks, "scared")
		if now[2] > was[2]:
			world.party.note(_pranks, "pelt")
		if now[3] > was[3]:
			world.party.note(_pranks, "served")
		_pranked[goblin] = now


# --- 늑대굴의 고블린 ---

func _guests(kind: String) -> Array:
	return world.foes.filter(func(foe: Bandit) -> bool: return foe.kind == kind)


## 늑대굴의 싸움을 열고, 늑대는 맴돌기만 하고 단검은 턱 위에 있게 합니다.
func _face_goblins(arm: String) -> void:
	await _face_fight(1, arm)
	for wolf in _wolves():
		_hold(wolf)
	_guests("goblin_knife")[0]._wait = 999.0


## 날아오는 돌멩이를 때맞춰 칩니다. 쏜 고블린이 그것에 맞아 나자빠지면 true.
func _bat() -> bool:
	var hero := world.hero
	var pace: float = Rules.GOBLIN_GUEST.stone
	var thrown := {}
	var swung := await _until(func() -> bool:
		for arrow in world._arrows:
			if Rules.span(arrow.position - hero.position) < float(hero.blows[0].hit) * pace + 90.0:
				thrown.by = arrow.by
				_move = (arrow.position - hero.position).normalized() * 0.01
				hero.press("attack")
				return true
		return false, 12.0)
	if not swung:
		return false
	var turned := await _until(func() -> bool: return world._arrows.any(func(arrow: Arrow) -> bool: return arrow.by == thrown.by and arrow.spent(world)), 0.8)
	_move = Vector2.ZERO
	await _frames(2)
	await _shoot("guests_bat_" + hero.held)
	return turned and await _until(func() -> bool: return thrown.by.state == "topple", 2.0)


func _part_guests() -> void:
	var hero := world.hero
	var below := Vector2(1960, 3290)      # 바위턱의 아래
	await _face_goblins("sword")
	_only([])
	var slings := _guests("goblin_sling")
	_check("바위턱 위에 새총 둘이 앉아 있다", slings.size() == 2 and slings.all(func(foe: Goblin) -> bool: return foe.ledge and foe.alive()))
	hero.position = below
	hero.safe = 0.0
	await _until(func() -> bool: return slings.any(func(foe: Goblin) -> bool: return foe.locked), 8.0)
	await _shoot("guests_aim")
	_check("돌멩이가 바위벽을 넘어와 맞힌다", await _until(func() -> bool: return hero.hp < Rules.HERO.hp, 8.0))
	_check("새총은 턱을 떠나지 않는다", slings.all(func(foe: Goblin) -> bool: return Rules.span(foe.position - foe._home) < 8.0))
	for arm: String in ["sword", "great"]:
		await _face_goblins(arm)
		_only([])
		slings = _guests("goblin_sling")
		hero.position = below
		hero.safe = 0.0
		_check("때맞춰 치면 돌멩이가 되돌아가 쏜 고블린이 나자빠진다(%s)" % arm, await _bat() and hero.hp == Rules.HERO.hp)
		var down: Goblin = slings.filter(func(foe: Goblin) -> bool: return foe.state == "topple")[0]
		await _frames(20)
		await _shoot("guests_topple_" + arm)
		_check("나자빠져 있는 동안에는 쏘지도 맞지도 않는다", not down.can_be_hit() and down.due(hero.position) == INF and down.alive())
		var from := world.clock
		var up := await _until(func() -> bool: return down.state == "idle", 12.0)
		_check("한참 별을 보다가 벌떡 일어난다 %.1f초" % (world.clock - from), up and world.clock - from > 4.0)
	# 길에 선 늑대가 돌멩이에 맞습니다
	var shooter: Goblin = slings[0]
	var wolf := _wolves()[0]
	hero.position = below + Vector2(-20, 90)
	var stood := world.settle(shooter.position.lerp(hero.position, 0.82))      # 새총과 주인공 사이의 한 줄. 더 위에 서면 바위벽을 넘어오는 돌멩이가 머리 위로 지나갑니다
	wolf.position = stood
	wolf._bolt_in = 999.0
	wolf._snap_in = 999.0
	wolf.enter("idle")
	var hp := wolf.hp
	shooter.facing = (wolf.position - shooter.position).normalized()
	shooter._strike()
	var pelted := await _until(func() -> bool:
		if wolf.state == "idle":      # 돌멩이가 닿기 전에 맴돌러 가지 않습니다
			wolf.position = stood
		return wolf.state == "stagger", 1.5)
	_check("길에 선 늑대는 돌멩이에 맞고 움찔한다. 다치지는 않는다", pelted and wolf.hp == hp)
	await _shoot("guests_pelt")
	# 에일라가 턱 위를 맡습니다
	await _face_goblins("sword")
	_only(["elf"])
	slings = _guests("goblin_sling")
	hero.safe = 999.0
	hero.position = below
	_check("에일라의 화살에 턱 위의 새총이 나자빠진다", await _until(func() -> bool: return slings.any(func(foe: Goblin) -> bool: return foe.state == "topple"), 14.0))
	# 턱 위로 올라가면 움츠러듭니다
	_quiet(_mate("elf"))
	hero.position = world.settle(Vector2(2420, 2840))
	await _until(func() -> bool:
		_move = _way(Vector2(2190, 2985))
		return Rules.span(hero.position - Vector2(2190, 2985)) < 60.0, 8.0)
	_move = Vector2.ZERO
	var shy := await _until(func() -> bool: return slings.all(func(foe: Goblin) -> bool: return foe.state == "cower"), 12.0)
	await _shoot("guests_cower")
	_check("턱 위에서 마주치면 둘 다 움츠러들어 쏘지 못한다", shy and slings.all(func(foe: Goblin) -> bool: return foe.due(hero.position) == INF))
	await _cut(slings[0])
	_check("베이면 나자빠질 뿐 쓰러지지 않는다", slings[0].state == "topple" and slings[0].alive())
	# 단검: 뛰어내려 훔치고, 맞으면 쏟고, 늑대에게 놀랍니다
	await _face_goblins("sword")
	_only([])
	var knife: Goblin = _guests("goblin_knife")[0]
	hero.position = below
	hero.safe = 999.0
	knife._wait = 0.0
	await _until(func() -> bool: return knife.state == "vault" and knife.t > 0.3, 2.0)
	await _shoot("guests_vault")
	_check("단검이 턱에서 뛰어내려 바닥에 선다 %s" % knife.position.round(), await _until(func() -> bool: return knife.state == "idle" and knife.air == 0.0, 2.0) and world.open_line(knife.position, below))
	var gold := hero.bag.gold
	hero.safe = 0.0
	for foe: Goblin in _guests("goblin_sling"):
		foe._wait = 999.0
	var robbed := await _until(func() -> bool:
		knife._wait = 0.0
		return not knife.stolen.is_empty(), 25.0)
	await _frames(6)
	await _shoot("guests_steal")
	_check("때를 보다가 늑대 사이로 뛰어들어 훔쳐 달아난다 금화 %d → %d" % [gold, hero.bag.gold], robbed and knife.loose())
	hero.safe = 999.0
	await _until(func() -> bool: return knife.can_be_hit(), 3.0)
	knife.take(10.0, Vector2.RIGHT, 10.0, false)
	await _until(func() -> bool: return knife.state == "sprawl", 2.0)
	await _shoot("guests_sprawl")
	_check("맞으면 엎어지며 훔친 것을 쏟는다. 쓰러지지는 않는다", knife.stolen.is_empty() and world.loot.lying() > 0 and knife.alive() and knife.hp == Rules.GOBLIN_KNIFE.hp)
	await _until(func() -> bool: return knife.state == "idle", 12.0)
	wolf = _wolves()[0]
	knife._spook_in = 0.0
	knife.position = world.settle(wolf.position + Vector2(60, 0))
	var scared := await _until(func() -> bool: return knife.state == "hop" and knife._spook_in > 0.0, 1.0)
	await _frames(8)
	await _shoot("guests_scared")
	_check("늑대 곁을 지나면 으르렁 소리에 놀라 물러난다", scared and wolf._snarl > 0.0)
	# 늑대가 넷으로 줄면 굴에서 셋이 더 나오고, 모두 달아나면 끝납니다
	knife.stolen = world.loot.snatch(Rules.GOBLIN_KNIFE)
	for one: Wolf in _wolves().slice(0, 3):
		one.take(9999.0, Vector2.RIGHT, 0.0, false)
	var more := await _until(func() -> bool: return _wolves().size() == 7, 3.0)
	await _frames(12)
	await _shoot("guests_more")
	_check("늑대가 넷으로 줄면 굴에서 셋이 더 뛰어나온다 %d마리" % _wolves().size(), more)
	for one: Wolf in _wolves():
		one.take(9999.0, Vector2.RIGHT, 0.0, false)
	var still := {"count": 0}      # 끝나는 순간까지 살아 있던 고블린의 수. 끝나면 바로 이야기 속의 고블린으로 바뀝니다(sack.gd)
	var ended := await _until(func() -> bool:
		if world.fight == 1:
			still.count = world.foes.filter(func(foe: Bandit) -> bool: return foe is Goblin and foe.alive()).size()
		return world.fight > 1, 8.0)
	_check("늑대가 모두 쓰러지면, 고블린 %d이 살아 있어도 싸움이 끝난다" % still.count, ended and still.count == 3)
	_check("훔쳐 간 것은 모두 돌아온다 금화 %d" % hero.bag.gold, hero.bag.gold == gold)


## 1초 동안 떼의 쉼이 줄어드는 만큼. near 면 맴도는 늑대에게 붙어 서 있고, 아니면 한가운데에 있습니다.
func _wear(near: bool) -> float:
	var pack: Pack = world.party.pack
	pack._lull = 999.0
	var from := world.clock
	for i in 12:
		world.hero.position = world.settle(_wolves()[0].position + Vector2(90, 0)) if near else _spot
		await _frames(1)
	return (999.0 - pack._lull) / (world.clock - from)


## 늑대굴의 떼는 맴도는 늑대를 쫓아 나간 사람과, 혼자 남은 사람에게 쉬지 않고 덤빕니다. 첫 빈터의 떼는 쫓아 나가도 그대로입니다.
func _part_press() -> void:
	for index in 2:
		await _face_fight(index, "sword")
		world.hero.safe = 999.0
		for foe in world.foes:
			if foe is Wolf:
				_hold(foe)
				foe._snap_in = 999.0
				foe._bolt_in = 999.0
			else:
				(foe as Goblin)._wait = 999.0
		var calm := await _wear(false)
		var chased := await _wear(true)
		_only([])
		var lone := await _wear(false)
		var own: Dictionary = world._data.fights[index]
		var want: float = own.chased[1] if own.has("chased") else 1.0
		_check("%s: 맴도는 늑대를 쫓아 나가면 쉼이 %.1f배로 줄어든다(표의 값 %.1f)" % [NAMES_[index], chased / calm, want], absf(calm - 1.0) < 0.1 and absf(chased / calm - want) < 0.1 * want)
		want = own.lone.haste if own.has("lone") else Rules.WOLF.old.haste
		_check("%s: 혼자 남으면 쉼이 %.1f배로 줄어든다(표의 값 %.1f)" % [NAMES_[index], lone / calm, want], absf(lone / calm - want) < 0.1 * want)


# --- 재기 ---

func _part_measure() -> void:
	for arm in _arms:
		for index: int in _picks:
			var lost := 0
			var times := []
			var hits := []
			var left := []
			var tables := {}
			var waits := []
			var freed := []
			_moments.clear()
			_pranks.clear()
			_pranked.clear()
			_floods.clear()
			for i in _tries:
				if not await _face_fight(index, arm):
					_check("%s: 싸움이 시작된다" % NAMES_[index], false)
					return
				var from := world.clock
				var won := await _finish(index)
				lost += 0 if won else 1
				times.append(snappedf(world.clock - from, 0.1))
				hits.append(_hits)
				waits.append(snappedf(_wait_most, 0.1))
				if index == 2:
					freed.append(int(_now_.get("freed", 0)))
				for id: String in _now_:
					var row: Array = _moments.get_or_add(id, [0.0, 0])
					row[0] += _now_[id]
					row[1] += 1
				left.append(0 if won else roundi(world.foes.reduce(func(sum: float, foe: Bandit) -> float: return sum + maxf(foe.hp, 0.0), 0.0)))
				for what: String in ["dealt", "downs", "raised", "dragged", "struck"]:
					var row: Dictionary = world.party.get(what)
					var sum: Dictionary = tables.get_or_add(what, {})
					for id: String in row:
						sum[id] = float(sum.get(id, 0.0)) + float(row[id])
			print("%s  %s  함께 %s  slip %.2f" % [NAMES_[index], arm, "혼자" if _alone else " ".join(world.party.mates.map(func(m: Fellow) -> String: return m.id).filter(func(id: String) -> bool: return id not in _lost)), _slip])
			print("  진 판 %d/%d  걸린 시간 %s  맞은 횟수 %s  졌을 때 남은 체력 %s" % [lost, _tries, times, hits, left])
			print("  준 피해 %s  주저앉음 %s  일으킴 %s  끌려감 %s  모루가 맞은 것 %s" % [_shares(tables.dealt), _counts(tables.downs), _counts(tables.raised), _counts(tables.dragged), tables.struck])
			if not _floods.is_empty():
				print("  물결 %s" % [_floods])
			if not _pranks.is_empty():
				print("  고블린이 한 일 %s" % [_pranks])
			if not _moments.is_empty():
				print("  순간(한 판에 몇 번, 나온 판의 수) %s" % " ".join(_moments.keys().map(func(id: String) -> String: return "%s %.1f(%d)" % [id, _moments[id][0] / _tries, _moments[id][1]])))
				print("  고치를 구하는 방법 %s  구한 수 %s  가장 오래 기다린 시간 %s" % [_free, freed, waits])
			if _slip == 0.0 and not _alone:
				_check("%s: 다 읽고 피하는 봇은 한 대도 맞지 않고 이긴다" % NAMES_[index], hits.max() == 0 and lost == 0)


## 고치의 실과 거미의 실은 이어져 있다: 고치를 베면 거미가 알아채고, 매달려 있을 때 열면 떨어지고, 곁에 있을 때 열면 다리가 감기고, 거미가 그 위로 떨어지면 열립니다. 대검을 피하는 것과 칼의 넷째 단, 첫 거미줄도 봅니다.
func _part_threads() -> void:
	var hero := world.hero
	for arm: String in ["sword", "great"]:
		if not await _face_fight(2, arm):
			return
		await _until(func() -> bool: return world.fighting, 4.0)
		var spider := _spider()
		var grove := world.drama
		var pods := _closed_pods()
		var hold := func(at: Vector2) -> void:      # 거미를 at 에 세워 두고 아무것도 시키지 않습니다
			spider._settle_down()
			spider.position = world.settle(at)
			spider.gap = 0.0
			spider._pause = 9.0
			spider._high = 0.0
			spider.shaken = 0.0
		var cut := func(pod: Pod) -> void:
			hero.enter("idle")
			hero.position = world.settle(pod.position + Vector2(-24, 46))
			hero.facing = (pod.position - hero.position).normalized()
			hero.safe = 9.0
			hero.press("attack")
		# 땅에 있을 때 베면 알아챕니다
		hold.call(pods[0].position + Vector2(420, 330))
		await _frames(2)
		cut.call(pods[0])
		var felt := await _until(func() -> bool: return pods[0].left < float(Rules.POD.tough), 2.0)
		await _frames(2)
		_check("%s: 고치를 베면 거미가 알아채고 주인공에게 온다 (%s)" % [arm, spider.next if spider.state == "idle" else spider.move], felt and spider.prey == hero and (spider.next if spider.state == "idle" else spider.move) in ["pounce", "drop"])
		# 곁에 있을 때 열면 다리가 감깁니다
		hold.call(pods[0].position + Vector2(120, 90))
		pods[0].left = 1.0
		await _frames(2)
		cut.call(pods[0])
		_check("%s: 고치가 열릴 때 곁에 있으면 다리가 감긴다" % arm, await _until(func() -> bool: return pods[0].empty and spider.state == "reel", 2.0) and spider.gap > 1.2)
		await _frames(30)
		await _shoot("threads_%s_lash" % arm)
		# 매달려 있을 때 열면 떨어집니다. 멀리 있어도 됩니다
		await _until(func() -> bool: return spider.gap <= 0.0, 4.0)
		hold.call(pods[1].position + Vector2(-520, 420))
		spider.prey = hero
		spider._begin("drop")
		pods[1].left = 1.0
		await _until(func() -> bool: return spider.state == "hang", 3.0)
		cut.call(pods[1])
		_check("%s: 매달려 있을 때 고치가 열리면 떨어져 뒤집힌다" % arm, await _until(func() -> bool: return spider.state == "flip", 3.0) and pods[1].empty)
		await _frames(30)
		await _shoot("threads_%s_flip" % arm)
		# 거미가 고치 위로 떨어지면 제 무게로 엽니다
		await _until(func() -> bool: return spider.gap <= 0.0, 5.0)
		hold.call(pods[2].position + Vector2(0, 30))
		hero.position = world.settle(pods[2].position + Vector2(0, 40))
		hero.safe = 9.0
		spider.prey = hero
		spider._begin("drop")
		_check("%s: 고치 위로 떨어지면 고치가 열리고 거미가 감긴다" % arm, await _until(func() -> bool: return pods[2].empty and spider.state == "reel", 6.0))
		_check("%s: 셋이 모두 나왔다" % arm, grove._out.size() == 3)
		# 대검은 보고 피하고, 칼은 못 피합니다
		var dodged := 0
		for i in 12:
			hold.call(Fight._point(world._data.fights[2].enemies[0].slice(1, 3)))
			spider._wary_in = 0.0
			hero.position = world.settle(spider.position + Vector2(-110, 30))
			hero.facing = (spider.position - hero.position).normalized()
			hero.safe = 2.0
			await _until(func() -> bool: return hero.state != "attack", 2.0)
			await _frames(45)      # 앞의 공격에 이어지지 않게 기다립니다
			hero.position = world.settle(spider.position + Vector2(-110, 30))
			hero.press("attack")
			await _frames(6)
			dodged += int(spider.state == "scuttle")
			await _until(func() -> bool: return hero.state != "attack", 3.0)
		_check("%s: 코앞에서 치켜든 것을 %d/12번 피한다" % [arm, dodged], dodged == 0 if arm == "sword" else dodged >= 6 and dodged < 12)
	# 동료 하나를 묶을 때까지는 거미줄을 아무도 못 피합니다
	var bound := 0
	for i in 6:
		await _face_fight(2, "sword")
		await _until(func() -> bool: return world.fighting, 4.0)
		var spider := _spider()
		hero.safe = 60.0
		spider._shown_first = 1
		var caught := await _until(func() -> bool:
			hero.safe = 2.0
			return world.party.mates.any(world.party.bound), 14.0)
		bound += int(caught and not world.party.bound(hero))
	_check("싸움을 시작해 14초 안에 동료 하나가 묶인다 (%d/6번)" % bound, bound >= 5)


func _roll() -> void:
	var index: int = _picks[0]
	if not await _face_fight(index, _arms[0]):
		return
	_mind = _fight
	var from := world.clock
	var next := 0.0
	while world.clock - from < _sec and world.fight == index and world.hero.alive():
		if world.clock - from >= next:
			next += _every
			_shoot("%06.2f%s" % [world.clock - from, _doing()])
		await _frames(1)
	_mind = Callable()
