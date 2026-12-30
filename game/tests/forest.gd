extends "res://tests/allies.gd"
## 붉은 안개 숲의 표에 적힌 싸움(tools/art/red_fights.py 의 FIGHTS)을 그대로 여는 시험입니다.  ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=red_forest --both --forest
## 안개의 짙기와 적의 자리와 넷이 선 자리가 게임과 같습니다. `--foes` 로 부른 싸움은 맵의 옅은 안개에서 벌어져 늑대가 훨씬 멀리 도므로, 난이도는 꼭 이것으로 잽니다.
## 싸움마다 봇으로 잽니다.  --pick=0(몇 번째 싸움. 적지 않으면 모두) --tries=8 --slip=0.35 --arm=sword(great) --seed=1.  slip 0 은 한 대도 맞지 않아야 합니다
##   --alone 은 동료 없이 혼자, --without=elf 는 그 사람만 빠진 셋이서, --chase 는 맴도는 늑대까지 쫓아다니는 사람입니다.  --row='{"lull": [1.2, 2.2]}' 는 표를 고치지 않고 싸움의 줄을 바꿔 재는 것입니다
## 늑대굴에 끼어든 고블린의 규칙만 보기:  --part=guests.  쫓아 나가거나 혼자 남은 사람에게 몰아치는 떼의 규칙은 --part=press
##   --film=pick --pick=0    그 싸움을 봇이 하는 것을 찍습니다(--shots, --every, --sec). 파일 이름의 끝은 그때 떼가 하는 일입니다

const NAMES_ := ["첫 빈터의 늑대", "늑대굴", "거미의 숲"]

var _picks: Array = []
var _pranks := {}      # 구경꾼 고블린이 한 일의 수: shot 쏨, pelt 늑대를 맞힘, topple 턱 위에서 나자빠짐, served 제 돌멩이에 도로 맞음, dash 덤빔, trip 단검이 엎어짐, scared 늑대에게 놀람
var _pranked := {}     # 고블린 → 방금까지의 상태
var _floods := {}      # 물결의 종류(Pack.wave)마다 나온 수와, 거기서 주인공이 물린 수
var _wave_at := 0
var _bitten := 0.0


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
	_mind = _fight
	while world.fight == index and world.clock - from < sec and world.deaths == deaths and world.hero.alive():
		await _frames(1)
		_tally()
	_mind = Callable()
	_move = Vector2.ZERO
	return world.fight > index or (world.hero.alive() and world.foes.is_empty())


## 물결의 종류마다 나온 수와 거기서 물린 수, 그리고 구경꾼 고블린이 하는 일을 셉니다.
func _tally() -> void:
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
			if _slip == 0.0 and not _alone:
				_check("%s: 다 읽고 피하는 봇은 한 대도 맞지 않고 이긴다" % NAMES_[index], hits.max() == 0 and lost == 0)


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
