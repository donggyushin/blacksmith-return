class_name Party
extends RefCounted
## 넷이 함께 싸우기(북쪽 길). 함께 가는 사람이 맵 json 의 party 에 적힌 맵에서만 켜지고, 다른 맵은 예전 그대로입니다.
## `-- --party`(셋 모두)나 `-- --party=reed,priest` 를 더하면 어느 맵에서나 그 사람들과 함께 다닙니다. `--party=` 는 혼자입니다.
## 맡은 일: 넷이 흩어져 걷는 자리, 괴물이 누구를 노릴지(pick), 예고한 자리에 있는 사람을 모두 다치게 하기(bite), 독, 날아가는 화살과 약병과 바위, 주저앉은 동료를 일으켜 세우기.
## 동료 한 사람의 움직임은 actors/fellow*.gd, 괴물은 actors/beast.gd 이고, 값은 모두 rules.gd 의 PARTY 부터 적힌 표에 있습니다.

const ALL := ["reed", "elf", "priest"]
## 포효에 놀란 왕말벌이 날아들 때 하는 말의 초안. 서 있는 사람 가운데 앞에 적힌 사람이 합니다.
const ROUSED := {"elf": ["벌집을 깨웠어요!"], "priest": ["버, 벌집을 깨웠어요!"], "reed": ["벌집을 깨웠잖아!"]}
const MORE := {"priest": ["또, 또 나와요!"], "elf": ["벌집에 더 있어요!"], "reed": ["아직 더 있어!"]}      # 벌집에 남아 있던 것들이 나올 때. 초안
const ROUSE := [0.7, 1.3]      # 울부짖은 뒤 붕 소리가 들리기까지, 날아들기 시작하기까지
const PACKED := {"elf": ["굴에서 더 나와요!"], "priest": ["느, 늑대가 또 나옵니다!"], "reed": ["굴이 아직 안 비었어!"]}      # 굴에 남아 있던 늑대들이 나올 때. 초안
const DEN := [0.15, 0.45, 190.0, 2.6]      # 그 첫째가 나오기까지와 하나마다의 사이(초), 그때 굴의 둘레에서 걷히는 안개(px)와 도로 차기까지(초)
const BAT := {"reed": "돌멩이는 칼로 쳐 내!", "elf": "돌멩이를 칼로 쳐 내 보세요!"}      # 바위턱에서 쏜 돌멩이를 쳐 낼 줄 모르고 맞을 때. 말할 수 있는 사람 가운데 앞에 적힌 사람이 합니다. 초안
const BAT_AT := [1, 3]   # 그 말을 하기까지 맞는 횟수: 첫째 말, 그러고도 쳐 내지 못했을 때의 둘째 말. 한 싸움에 이만큼만 합니다
const BAT_IN := 1.0      # 맞은 뒤 그 말이 나오기까지(초)
const HUM := -12.0       # 맴도는 왕말벌의 낮은 소리의 크기(dB)
const CRUMB := 22.0      # 주인공의 발자취를 남기는 간격
const CRUMBS := 30

var world: Fight:
	set(value):
		world = value
		pack.world = value
		webs.world = value
var mates: Array[Fellow] = []
var _all: Array[Fellow] = []      # 이 맵에 들어설 때의 일행 모두. 도중에 떠난 사람도 여기에는 남습니다
## 늑대 떼의 규칙(둘째 날). 늑대가 없는 싸움에서는 아무 일도 하지 않습니다.
var pack := Pack.new()
## 거미줄: 날아가는 것, 바닥에 깔린 것, 묶인 사람. 거미가 없는 싸움에서는 아무 일도 하지 않습니다.
var webs := Webs.new()
## 몸에 든 탈. 사람 → {"id": Rules.ILLS 의 이름, "left": 남은 시간, "tick": 다음에 다치기까지, "at": 든 때(world.clock)}.
var ills := {}
## 이 싸움에서 저마다 준 피해, 받은 피해, 노려진 횟수, 주저앉은 횟수, 일으켜 준 횟수("hero", "reed", …). 시험이 봅니다.
var dealt := {}
var suffered := {}
var aimed := {}
var downs := {}
var raised := {}
var dragged := {}            # 늑대에게 끌려간 횟수
var struck := {}             # 주인공이 무엇에 몇 번 맞았는지
var _by: Fellow              # 지금 때리고 있는 동료. null 이면 주인공(과 그 불)입니다
var _hero_foe := 0           # 주인공이 방금 때린 적의 번호(instance id)와 그때
var _hero_foe_at := -9.0
var _shots: Array[Shot] = []
var _trail: Array[Vector2] = []
var _still := 0.0            # 주인공이 멈춰 서 있는 시간
var _hero_was := Vector2.INF
var _lifting: Fellow         # 주인공이 지금 일으켜 세우는 동료
var _bees := 0               # 곧 숲에서 날아들 왕말벌의 수와, 울부짖은 뒤의 시간
var _bees_t := 0.0
var _sent := false           # 벌집에 남아 있던 것들(맵 json 의 싸움의 more)이 이미 나섰는지
var _humming := false
var _pelted := 0             # 돌멩이를 쳐 내라는 말을 하고 나서 돌멩이에 맞은 횟수와, 이 싸움에서 그 말을 한 횟수, 다음 그 말이 나오기까지의 시간
var _taught := 0
var _teach_in := 0.0
var _said := {}
## 지금 E 가 토비의 짐을 부르는 키인지. 눈보라의 비탈이나 곰과의 싸움이 켜고 끕니다. 켜져 있는 동안 화면의 E 칸에 짐이 보입니다(hud.gd).
var calls_pack := false
var _pack_wait := 0.0        # 짐을 다시 부르기까지
var _cold := []              # 아직 읽지 않은 싸움의 그림 [사람, 동작](Fellow.motions)


## 이 맵에 함께 가는 사람들. 비어 있으면 예전처럼 동행(맵 json 의 guest) 하나입니다.
static func roster(data: Dictionary) -> Array:
	var out: Array = data.get("party", [])
	for arg in OS.get_cmdline_user_args():
		if arg == "--party":
			out = ALL
		elif arg.begins_with("--party="):
			out = Array(arg.trim_prefix("--party=").split(",", false))
	return out.filter(func(id: String) -> bool: return id in ALL)


func setup(ids: Array) -> void:
	for id: String in ids:
		var mate: Fellow
		match id:
			"reed":
				mate = FellowReed.new()
			"elf":
				mate = FellowElf.new()
			_:
				mate = FellowPriest.new()
		world.people_layer().add_child(mate)
		mate.setup(world, id)
		mates.append(mate)
	_all.assign(mates)
	world.guest = mate_of("reed") if mate_of("reed") else mates[0]
	if not world._data.get("fights", []).is_empty():
		for mate in mates:
			_cold.append([mate.id, "run"])      # 셋이 함께 걷기 시작하는 순간에 한꺼번에 읽으면 그 한 장이 50ms 를 넘습니다
		for mate in mates:
			for motion: String in mate.motions():
				_cold.append([mate.id, motion])
		if world._data.has("bear"):
			for pose in Bear.POSES:
				_cold.append(["bear", pose])


func on() -> bool:
	return not mates.is_empty()


## id 가 지금 일행인지를 정합니다. 떠난 사람(town 의 folk 의 gone)은 화면 왼쪽의 이름에서도, 주인공의 둘레에 서는 자리에서도 빠집니다.
func keep(id: String, here: bool) -> void:
	for mate in _all:
		if mate.id == id and mates.has(mate) != here:
			mate.visible = false
			mate.following = false
			mates.assign(_all.filter(func(one: Fellow) -> bool: return here if one == mate else mates.has(one)))      # 돌아오면 처음의 차례대로 섭니다


func mate_of(id: String) -> Fellow:
	for mate in mates:
		if mate.id == id:
			return mate
	return null


## 리드를 부를 수 있는 싸움인지(화면의 E 칸).
func calls() -> bool:
	return mate_of("reed") != null and world.fight < world._data.fights.size()


## 리드가 아직 칼을 뽑지 않고 칼집째로 치는 싸움인지(맵 json 의 싸움의 sheathed).
func sheathed() -> bool:
	var fights: Array = world._data.fights
	return world.fight < fights.size() and fights[world.fight].get("sheathed", false)


## 불려 온 리드의 칼이 foe 에게 닿았습니다. 크게 휘청이며 틈이 납니다. from 은 리드의 자리입니다.
func open_up(foe: Beast, from: Vector2) -> void:
	var reed := mate_of("reed")
	var way := (foe.position - from).normalized()
	foe.open_up(Rules.REED.open, true, way)
	world.sparks(foe.position + Vector2(0, -foe.core), way, 22, 1.6)
	world.freeze(0.08)
	world.shake(6.0)
	Sound.play("sheath_rap", 0.0)
	if foe is Brute:
		Sound.play("stone_crack", -5.0, 0.08)
	_said.erase("open")
	shout(reed, "open", FellowReed.CRIES.open, 0.0)


## 불렀지만 칠 수 있는 것이 없습니다(모두 하늘에 떠 있음).
func refuse() -> void:
	if world.foes.any(func(foe: Bandit) -> bool: return foe is Beast and (foe as Beast).aloft()):
		shout(mate_of("reed"), "high", FellowReed.CRIES.high, 2.5)


## 모두 주인공의 둘레에 모여 서고, 체력이 다 찹니다. 맵에 들어설 때와 싸움을 처음부터 다시 할 때입니다.
func gather() -> void:
	calm()
	for table: Dictionary in [dealt, suffered, aimed, downs, raised, dragged, struck]:
		table.clear()
	var hero := world.hero
	_trail.clear()
	for i in range(CRUMBS, 0, -1):      # 들어온 쪽에 발자취가 있던 것으로 칩니다
		var at := hero.position - hero.facing * CRUMB * i
		if world.land().has_point(at) and world.open_line(hero.position, at):
			_trail.append(at)
	for mate in mates:
		mate.place(spot(mate), hero.facing)
		mate.following = true


## 날아가던 것과 몸에 든 탈을 치웁니다.
func calm() -> void:
	for shot in _shots:
		shot.queue_free()
	_shots.clear()
	for who: Node2D in ills.keys():
		cure(who)
	_lifting = null
	_hero_foe = 0
	_bees = 0
	_sent = false
	_pelted = 0
	_taught = 0
	_teach_in = 0.0
	_pack_wait = 0.0
	pack.reset()
	webs.clear()


# --- 토비의 짐을 부르기 ---

## 토비가 주인공의 앞으로 달려와 against(화면의 방향. 바람이 오는 쪽)로 짐을 돌리고 버팁니다(Rules.BRACE). 부를 수 없으면 false: 주저앉았거나, 연출 중이거나, 이미 오는 중이거나, 다시 부르기에 이를 때.
## 키는 부르는 쪽이 듣습니다: 이야기 맵은 Stage.key("skill_2"), 싸움은 tandem.gd.
func brace(against: Vector2) -> bool:
	var toby := mate_of("priest") as FellowPriest
	if toby == null or _pack_wait > 0.0 or not toby.come_brace(against):
		return false
	_pack_wait = Rules.BRACE.again
	if calls_pack:
		world.hud.pressed("skill_2")
		world.coach.did("brace")
	return true


## 토비가 버티고 선 자리. 버티는 중이 아니면 Vector2.INF. 바람(gale.gd)이 이 자리의 뒤를 막힌 데로 치고, 토비와 그 뒤의 사람은 BRACE.slip 만큼만 밉니다.
func braced() -> Vector2:
	var toby := mate_of("priest") as FellowPriest
	return toby.position if toby != null and toby.bracing() else Vector2.INF


## 다시 부를 수 있을 때까지 찬 정도 0~1(화면의 E 칸).
func pack_full() -> float:
	return 1.0 - clampf(_pack_wait / float(Rules.BRACE.again), 0.0, 1.0)


## 짐 뒤에 바짝 붙어 설 자리. 주인공의 뒤에서 양옆으로 나눠 섭니다.
func _lee(mate: Fellow, toby: Fellow) -> Vector2:
	var back := Rules.ground(toby.facing).normalized()
	var side := 34.0 if mates.find(mate) % 2 == 0 else -34.0
	return world.settle(toby.position + Rules.screen(back * (float(Rules.BRACE.ahead) + 44.0) + Vector2(-back.y, back.x) * side))


# --- 숲에서 날아드는 왕말벌 ---

## 벌집에 남아 있던 것들이 날아오는 중인지. 그 사이에 먼저 나온 것을 다 쓰러뜨려도 싸움은 끝나지 않습니다.
func coming() -> bool:
	return _sent and _bees > 0


## 이미 이긴 싸움으로 되돌아왔을 때(core/save.gd). 벌집에서 다시 나오지 않습니다.
func empty_nest() -> void:
	_sent = true
	_bees = 0


## 남은 적이 적어지면 벌집이나 늑대굴에 있던 것들이 마저 나옵니다(맵 json 의 싸움의 more: [이만큼 남으면, 나올 수]). 싸움마다 한 번입니다.
func _send_more() -> void:
	if _sent or not world.fighting or world.fight >= world._data.fights.size():
		return
	var more: Array = world._data.fights[world.fight].get("more", [])
	if more.is_empty() or world.foes.filter(func(foe: Bandit) -> bool: return foe.alive() and foe.counts()).size() > more[0]:
		return
	_sent = true
	rouse(more[1])


## 큰 괴물의 포효에 count 마리가 놀랍니다. 붕 소리가 먼저 나고, 조금 뒤에 싸움터의 바깥에서 날아듭니다.
func rouse(count: int) -> void:
	_bees = count
	_bees_t = 0.0


func _bring_bees(dt: float) -> void:
	if not world.fighting:
		_bees = 0
		return
	var was := _bees_t
	_bees_t += dt
	var row: Dictionary = world._data.fights[world.fight] if world.fight < world._data.fights.size() else {}
	if row.has("den"):
		_empty_den(row.den, int(row.more[1]), was == 0.0)
		return
	if was < ROUSE[0] and _bees_t >= ROUSE[0]:
		Sound.play("hornet_buzz", -2.0, 0.0)
		_cry(MORE if _sent else ROUSED)
	if _bees_t < ROUSE[1]:
		return
	var nest := _nest()
	var from := Vector2(nest[0], nest[1])
	world.splash(from + Vector2(0, -float(nest[2])), Vector2.DOWN, 14, 0.6, [Color("7fb24a"), Color("4e7f35"), Color("c9d86a")])      # 흔들린 잎이 떨어집니다
	for i in _bees:
		var bee := world.join("hornet", from + Vector2(-26 + 52 * (i % 2), -8 * i)) as Hornet
		bee.come(world.settle(world.hero.position + Vector2(-130 + 260 * (i % 2), -70 - 90 * floori(i / 2.0))), nest[2])
	_bees = 0


## 서 있는 사람 가운데 앞에 적힌 사람이 외칩니다.
func _cry(cries: Dictionary) -> void:
	for id: String in cries:
		if up(mate_of(id)):
			shout(mate_of(id), "roused", cries[id], 0.0)
			return


## 굴에 남아 있던 늑대들이 하나씩 뛰어나옵니다. den 은 맵 json 의 싸움의 [굴의 어둠, 나와서 발을 딛는 자리]입니다.
func _empty_den(den: Array, count: int, first: bool) -> void:
	var out := Vector2(den[1][0], den[1][1])
	if first:
		_cry(PACKED)
		if world.mist != null:
			world.mist.open(out, DEN[2], DEN[3])
	if _bees_t < float(DEN[0]) + float(DEN[1]) * (count - _bees):
		return
	_bees -= 1
	(world.join("wolf", Vector2(den[0][0], den[0][1])) as Wolf).burst(out)


## 싸우는 동안 하늘에 떠 있는 왕말벌이 있으면 낮게 붕붕거립니다. 화면 밖에 있어도 아직 남았다는 것을 압니다.
func _hum() -> void:
	var flying := world.fighting and world.foes.any(func(foe: Bandit) -> bool: return foe is Hornet and (foe as Hornet).aloft())
	if flying == _humming:
		return
	_humming = flying
	if flying:
		Sound.loop("hornet_hum", HUM, "hornets")
		if not world.tree_exiting.is_connected(_hush):      # 되풀이하는 소리는 맵이 바뀌어도 흐르므로, 맵을 떠날 때 멈춥니다
			world.tree_exiting.connect(_hush)
	else:
		Sound.stop_loop(0.5, "hornets")


func _hush() -> void:
	Sound.stop_loop(0.0, "hornets")


## 왕말벌이 나올 자리 [땅의 x, y, 벌집의 높이]. 맵 json 의 싸움의 nest 이고, 적혀 있지 않으면 화면 바로 위의 바깥입니다.
func _nest() -> Array:
	var fights: Array = world._data.fights
	if world.fight < fights.size() and fights[world.fight].has("nest"):
		return fights[world.fight].nest
	var seen := world.shown()
	var side := 1.0 if world.hero.position.x < seen.get_center().x else -1.0
	return [world.hero.position.x + side * seen.size.x * 0.3, seen.position.y + 60.0, 170.0]


# --- 함께 걷기 ---

## 함께 걸을 때 mate 의 자리(Rules.PARTY.walk). 주인공의 발자취를 따라 뒤로 떨어져 옆으로 비켜섭니다. 옆이 막혀 있으면 길 가운데로 모입니다.
func spot(mate: Fellow) -> Vector2:
	var toby := mate_of("priest")
	if toby != null and toby != mate and toby.mode == "brace":
		return _lee(mate, toby)
	var behind := world.gale.cover(mate)
	if behind != Vector2.INF:
		return behind
	var walk: Array = Rules.PARTY.walk[mate.id]
	var left: float = walk[0]
	var at := world.hero.position
	var way := world.hero.facing
	for i in range(_trail.size() - 1, -1, -1):
		var far := Rules.span(_trail[i] - at)
		if far > 1.0:
			way = at - _trail[i]
		if far >= left:
			at = at.lerp(_trail[i], left / far)
			break
		at = _trail[i]
		left -= far
	var along := Rules.ground(way).normalized()
	for part: float in [1.0, 0.6, 0.3]:
		var to := at + Rules.screen(Vector2(-along.y, along.x)) * float(walk[1]) * part
		if world.settle(to).distance_to(to) < 2.0 and world.open_line(at, to):
			return to
	return at


# --- 노리고 맞기 ---

## 서 있는 사람들. 주인공이 먼저입니다.
func people() -> Array[Node2D]:
	var out: Array[Node2D] = []
	if world.hero.alive():
		out.append(world.hero)
	for mate in mates:
		if mate.standing():
			out.append(mate)
	return out


## who 가 아직 서 있는지.
func up(who: Node2D) -> bool:
	return who != null and ((who as Fellow).standing() if who is Fellow else (who as Hero).alive())


## foe 가 노릴 사람. 가깝고, 방금 나를 아프게 한 사람을 먼저 봅니다. 주인공에게 이미 둘이 덤비고 있으면 다른 사람을 봅니다. 주인공이 쓰러졌으면 아무도 노리지 않습니다.
func pick(foe: Beast) -> Node2D:
	if not world.hero.alive():
		return null
	var rules: Dictionary = Rules.PARTY
	var best: Node2D
	var least := INF
	for who in people():
		var others := foe.rivals(who)
		var cost: float = Rules.span(who.position - foe.position) - float(foe.grudge.get(who, 0.0)) * rules.sting + randf() * rules.luck + foe.taste(who)
		if who == foe.hunted:
			cost += foe.hunts * float(rules.repeat)
		if who == world.hero:
			cost += (float(rules.crowd) if others >= rules.most else 0.0) - rules.hero
		else:
			cost += others * float(rules.share)
		if cost < least:
			least = cost
			best = who
	return best


## at 에서 reach 안에 있는 사람 가운데 가장 먼 사람. 큰 괴물이 바위를 던질 때 고릅니다.
func farthest(at: Vector2, reach: float) -> Node2D:
	var best: Node2D
	var most := -1.0
	for who in people():
		var d := Rules.span(who.position - at)
		if d <= reach and d > most:
			most = d
			best = who
	return best if best != null else world.hero


## 왕말벌이 지금 내리꽂히기 시작해도 되는지. 한꺼번에 벼르는 수를 묶고, 다른 공격과 어중간하게 겹치지 않게 합니다.
func free_to_dive(foe: Beast) -> bool:
	return (world.foes.filter(func(f: Bandit) -> bool: return f != foe and f is Hornet and f.alive() and f.warning()).size() < Rules.HORNET.together
			and clear_of(foe, foe.prey, float(Rules.HORNET.warn) + float(Rules.HORNET.dive) * 0.7))


## foe 가 지금 벼르기 시작해 sec 뒤에 who 에게 닿아도 되는지. 이미 who 에게 가고 있는 다른 공격과 구르기 한 번으로도 두 번으로도 피할 수 없게 겹치면(PARTY.clash) false 입니다.
func clear_of(foe: Bandit, who: Node2D, sec: float) -> bool:
	if bound(who) and world.clock - float(ills[who].at) + sec < float(Rules.ILLS[ills[who].id]["grace" if who == world.hero else "spare"]):      # 막 묶인 사람에게는 빠져나오거나 구해 줄 시간을 줍니다
		return false
	for other in world.foes:
		var beast := other as Beast
		if beast == null or beast == foe or not beast.alive() or not beast.warning() or (beast.prey != who and not beast.reaches(who.position, 40.0)):
			continue
		if _clashes(sec - beast.lands(who)):
			return false
	if who == world.hero:      # 고블린과 돌멩이는 주인공만 노립니다
		for other in world.foes:
			if other != foe and other is Goblin and _clashes(sec - (other as Goblin).due(who.position)):
				return false
		for due in world.shots_due():
			if _clashes(sec - due):
				return false
	return true


func _clashes(off: float) -> bool:
	return absf(off) > Rules.PARTY.clash[0] and absf(off) < Rules.PARTY.clash[1]


## touch(자리, 몸의 반지름)가 참인 사람을 모두 다치게 합니다. from 에서 밀려나고, but 에 든 사람은 건너뜁니다. 정말 맞은 사람들을 돌려줍니다.
func bite(touch: Callable, damage: float, push: float, from: Vector2, facing: Vector2, but := {}) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for who in people():
		if but.has(who) or not touch.call(who.position, who.get("radius")):
			continue
		var way := who.position - from if who.position != from else facing
		if world.hero_hit(damage, way, push) if who == world.hero else (who as Fellow).take(damage, way, push):
			note(suffered, name_of(who), damage)
			out.append(who)
			if bound(who):      # 맞으면 거미줄이 끊어지고 얼음이 깨집니다. 묶인 채 잇달아 맞지 않습니다
				cure(who)
	return out


## 동료 mate 가 foe 를 때립니다. 주인공이 때릴 때와 달리 화면이 멈추지 않고 소리도 작아, 주인공의 손맛이 남습니다. 이어 친 마지막 단(last)만 조금 더 셉니다.
func hit(mate: Fellow, foe: Bandit, damage: float, way: Vector2, push: float, last := false) -> void:
	_by = mate
	foe.wound = "cut"
	foe.take(damage, way, push, false)
	foe.spatter(way, 14 if last else 6, 1.2 if last else 0.8)
	_by = null
	var tone := foe.thud(last)
	Sound.play(tone if tone != "" else "hit", -6.0 if last else -10.0, 0.1)


## foe 가 real 만큼 다쳤습니다. 누가 그랬는지 적고, 그 괴물은 그 사람을 기억합니다.
func blame(foe: Beast, real: float) -> void:
	var who: Node2D = _by if _by != null else world.hero
	foe.grudge[who] = float(foe.grudge.get(who, 0.0)) + real
	note(dealt, _by.id if _by != null else "hero", real)
	if _by == null:
		_hero_foe = foe.get_instance_id()
		_hero_foe_at = world.clock


## 지금 들어온 칼이나 화살이 동료의 것인지. 맞는 괴물이 물어봅니다.
func by_mate() -> bool:
	return _by != null


## 지금 들어온 칼이나 화살의 주인.
func striker() -> Node2D:
	return _by if _by != null else world.hero


## 주인공이 요즘 치고 있는 적인지. 리드는 다른 적을 맡습니다.
func hero_on(foe: Bandit) -> bool:
	return foe.get_instance_id() == _hero_foe and world.clock - _hero_foe_at < 2.5


## 셈에 적는 이름.
func name_of(who: Node2D) -> String:
	return (who as Fellow).id if who is Fellow else "hero"


func note(table: Dictionary, id: String, amount := 1.0) -> void:
	table[id] = float(table.get(id, 0.0)) + amount


# --- 독과 거미줄과 약 ---

## who 의 몸에 탈(Rules.ILLS)이 듭니다. 이미 들었으면 처음부터 다시 셉니다.
func sicken(who: Node2D, id: String) -> void:
	var rules: Dictionary = Rules.ILLS[id]
	ills[who] = {"id": id, "left": rules.time if who == world.hero else rules.get("mate", rules.time), "tick": rules.get("tick", INF), "at": world.clock}
	_tint(who, Color.WHITE.lerp(rules.get("color", Color.WHITE), 0.45))
	if bound(who):
		who.call("wrap", id)


func cure(who: Node2D) -> void:
	var free := bound(who)
	var ice: bool = free and ills[who].id == "chill"
	ills.erase(who)
	_tint(who, Color.WHITE)
	if ice:
		world.hearth.frost.freed(who)
	elif free:
		webs.snap(who.position + Vector2(0, -58))
	if free:
		who.call("unwrap")


## who 가 거미줄에 묶였거나 꽁꽁 얼어붙어 꼼짝 못 하는지.
func bound(who: Node2D) -> bool:
	return ills.has(who) and Rules.ILLS[ills[who].id].has("tug")


func _tint(who: Node2D, color: Color) -> void:
	var figure: Figure = who.get("figure")
	figure.modulate = Color(color, figure.modulate.a)


## 체력이 얼마나 남았는지 0~1.
func health(who: Node2D) -> float:
	return (who as Fellow).hp / (who as Fellow).rules.hp if who is Fellow else (who as Hero).hp / float(Rules.HERO.hp)


## 약이 who 에게 닿았습니다. 체력이 차고 탈이 낫습니다.
func mend(who: Node2D, amount: float) -> void:
	if who is Fellow:
		(who as Fellow).hp = minf((who as Fellow).rules.hp, (who as Fellow).hp + amount)
	else:
		(who as Hero).hp = minf(Rules.HERO.hp, (who as Hero).hp + amount)
	cure(who)
	if world.hearth:
		world.hearth.frost.thaw(who)
	world.glow(who.position)
	Sound.play("bottle", -4.0)
	Sound.play("potion", -6.0)


func _ail(dt: float) -> void:
	for who: Node2D in ills.keys():
		var ill: Dictionary = ills[who]
		var rules: Dictionary = Rules.ILLS[ill.id]
		ill.left -= dt
		ill.tick -= dt
		if ill.left <= 0.0 or not up(who) or not world.fighting:
			cure(who)
		elif ill.tick <= 0.0:      # 이것만으로 쓰러지지는 않습니다
			ill.tick += rules.tick
			who.set("hp", maxf(1.0, float(who.get("hp")) - rules.damage))
			world.splash(who.position + Vector2(randf_range(-14, 14), -96), Vector2.UP, 5, 0.35, [rules.color, rules.color.darkened(0.3), rules.color.lightened(0.3)])


# --- 날아가는 것 ---

func send(shot: Shot) -> void:
	world.people_layer().add_child(shot)
	_shots.append(shot)


# --- 일으켜 세우기 ---

## 주인공이 주저앉은 동료의 곁에 멈춰 서 있으면 일어섭니다. 그동안 맞으면 처음부터 다시 합니다. 싸움이 끝나면 저절로 일어섭니다.
func _help(dt: float) -> void:
	var hero := world.hero
	var moved := hero.position.distance_to(_hero_was) if _hero_was != Vector2.INF else 0.0
	_hero_was = hero.position
	_still = _still + dt if hero.state == "idle" and moved < 0.4 else 0.0
	_lifting = null
	hero.tending = minf(0.0, hero.tending + dt)
	var least: float = Rules.PARTY.near
	for mate in mates:
		if mate.mode == "down":
			if not world.fighting and hero.alive():
				mate.rise()
			elif Rules.span(mate.position - hero.position) < least and hero.alive():      # 둘이 나란히 주저앉았으면 가까운 쪽부터
				least = Rules.span(mate.position - hero.position)
				_lifting = mate
	for mate in mates:
		if mate.mode != "down":
			continue
		if mate == _lifting and _still >= Rules.PARTY.still:
			mate.lift += dt / Rules.PARTY.help
			hero.tending = _still - Rules.PARTY.still + 0.001
			hero.facing = (mate.position - hero.position).normalized() if mate.position != hero.position else hero.facing
			if mate.lift >= 1.0:
				note(raised, "hero")
				hero.tending = -0.25
				mate.rise(true)
				world.glow(mate.position)
				Sound.play("potion", -9.0)
		elif mate == _lifting and hero.state == "hurt":
			mate.lift = 0.0
		elif not mate.blessed:
			mate.lift = maxf(0.0, mate.lift - dt * 0.8)
		mate.blessed = false


## 주인공이 지금 누구를 일으켜 세우는 중인지. 아니면 null.
func lifting() -> Fellow:
	return _lifting if _still >= Rules.PARTY.still else null


# --- 말 ---

## 바위턱에서 쏜 돌멩이에 주인공이 맞았습니다(pebble.gd). 돌멩이를 쳐 낸 적이 한 번도 없으면 조금 뒤에 동료가 일러 줍니다. 쳐 낸 것은 안내 창(coach.gd)이 기억하므로, 껐다 켜도 다시 말하지 않습니다.
func pelted() -> void:
	_pelted += 1
	if _teach_in <= 0.0 and _taught < BAT_AT.size() and _pelted >= BAT_AT[_taught]:
		_teach_in = BAT_IN


func _teach(dt: float) -> void:
	if _teach_in <= 0.0:
		return
	_teach_in -= dt
	if _teach_in > 0.0 or world.coach.done.has("bat") or not world.fighting or not world.hero.alive():
		return
	for id: String in BAT:
		var mate := mate_of(id)
		if up(mate) and mate.mode not in ["webbed", "dragged"]:
			shout(mate, "bat", [BAT[id]], 0.0, Speech.reading(BAT[id]))
			_pelted = 0
			_taught += 1
			return


## 싸우며 하는 짧은 외침. 같은 갈래(key)의 말은 every 초에 한 번만 하고, 말풍선은 stay 초 동안 머뭅니다. 했으면 true.
func shout(mate: Fellow, key: String, lines: Array, every: float, stay := 1.3) -> bool:
	if world.clock - float(_said.get(key, -99.0)) < every:
		return false
	_said[key] = world.clock
	var turn := int(_said.get(key + "#", 0))
	_said[key + "#"] = turn + 1
	world.speech.say(mate, lines[turn % lines.size()], 0.0, stay)
	return true


func step(dt: float) -> void:
	for shot: Shot in _shots.duplicate():
		if shot.step(dt):
			_shots.erase(shot)
			shot.queue_free()
	if not ills.is_empty():
		_ail(dt)
	pack.step(dt)
	webs.step(dt)
	_send_more()
	if _bees > 0:
		_bring_bees(dt)
	_hum()
	if mates.is_empty():
		return
	_pack_wait = maxf(0.0, _pack_wait - dt)
	if not _cold.is_empty() and Figure.warm(_cold[0][0], _cold[0][1]):
		_cold.pop_front()
	if _trail.is_empty() or _trail[-1].distance_to(world.hero.position) > CRUMB:
		_trail.append(world.hero.position)
		if _trail.size() > CRUMBS:
			_trail.remove_at(0)
	_teach(dt)
	_help(dt)
