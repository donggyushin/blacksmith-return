class_name Pack
extends RefCounted
## 늑대 떼가 함께 지키는 규칙(Party 에 딸림). 늑대가 없는 싸움에서는 아무 일도 하지 않습니다.
## 떼의 박자: 안개의 가장자리를 맴돌며 노려보다가(lull 초) 몇 마리가 한꺼번에 몰려나옵니다(한 물결). 나선 늑대가 모두 물러나면 다시 맴돕니다.
## 물결은 셋입니다: leap 저마다 잇달아 뜀, pair 둘(사나워지면 셋)이 한 사람을 에워싸고 함께 뜀, feint 하나가 뛸 듯이 속이는 사이에 다른 하나가 다른 쪽에서 뜀.
## 늙은 우두머리가 끝까지 울면 떼가 사나워지고(rage), 우두머리를 잃으면 주춤합니다(cowed). 마지막 하나는 싸우지 않고 달아납니다.
## 늑대 한 마리의 움직임은 actors/wolf.gd, 값은 rules.gd 의 WOLF 입니다.

const FIRST := ["leap", "pair", "feint"]      # 처음 세 물결은 늘 하나씩 보여 줍니다
const TURNS := [0.0, 0.35, -0.35, 0.7, -0.7]  # 에워쌀 자리가 막혀 있으면 이만큼 돌려 봅니다(라디안)

var world: Fight
## 싸우는 늑대가 있는지. 있으면 동료들이 흩어지지 않고 가까이 모여 섭니다.
var about := false
## 우두머리의 울음에 사나워진 남은 시간과, 우두머리를 잃고 주춤하는 남은 시간.
var rage := 0.0
var cowed := 0.0
var _lull := 1.0                       # 다음 물결까지
var _waves := 0
var _queue: Array[Dictionary] = []     # 이 물결에서 아직 나서지 않은 늑대들: in 나서기까지, wolf, who 노릴 사람(null 이면 나설 때 고름)
var _many := 0                         # 이 싸움에 나온 늑대의 수


func reset() -> void:
	about = false
	rage = 0.0
	cowed = 0.0
	_lull = 1.0
	_waves = 0
	_queue.clear()
	_many = 0


func step(dt: float) -> void:
	var all := wolves()
	var rules: Dictionary = Rules.WOLF
	about = world.fighting and not all.is_empty()
	if not about or not world.hero.alive():
		return
	rage = maxf(0.0, rage - dt)
	cowed = maxf(0.0, cowed - dt)
	_many = maxi(_many, all.size())
	if all.size() == 1 and _many > 2 and not all[0].old and all[0].lurking():
		all[0].lose_heart()
		return
	for one: Dictionary in _queue.duplicate():
		one.in -= dt
		if one.in <= 0.0:
			_queue.erase(one)
			_send(one.wolf, one.who)
	if _queue.is_empty() and all.filter(func(wolf: Wolf) -> bool: return wolf.charging()).size() <= (int(rules.linger) if all.size() > 2 else 0):
		_lull -= dt * (float(rules.old.haste) if rage > 0.0 else 1.0)
		if _lull <= 0.0 and cowed <= 0.0:
			_launch(all)


## 아직 싸우는 늑대들.
func wolves() -> Array[Wolf]:
	var out: Array[Wolf] = []
	for foe in world.foes:
		if foe is Wolf and foe.alive() and foe.awake and not foe.away:
			out.append(foe)
	return out


## 지금 나서 있는 늑대의 수. who 를 주면 그 사람에게 나선 늑대만 셉니다.
func out(who: Node2D = null, but: Wolf = null) -> int:
	return wolves().filter(func(wolf: Wolf) -> bool: return wolf != but and wolf.hunting() and (who == null or wolf.prey == who)).size()


## who 가 다른 사람들에게서 떨어진 거리. 혼자뿐이면 INF 입니다.
func alone(who: Node2D) -> float:
	var least := INF
	for other in world.party.people():
		if other != who:
			least = minf(least, Rules.span(other.position - who.position))
	return least


## 멀리서 맴돌기만 하는 늑대인지. 동료들은 이런 늑대를 쫓아가지 않습니다.
static func lurks(foe: Bandit) -> bool:
	return foe is Wolf and (foe as Wolf).lurking()


## 동료가 얼마나 서둘러 치러 갈 늑대인지(px 로 치는 몫). 동료를 끌고 가는 것과 우는 것이 먼저이고, 맴도는 것은 나중입니다. 늑대가 아니면 0 입니다.
## 끌려간 사람은 주인공이 먼저 구할 수 있게 조금 두었다가 갑니다(WOLF 의 rescue 초). 불러서(called) 보내는 것이면 바로 갑니다.
static func urgency(foe: Bandit, called := false) -> float:
	var wolf := foe as Wolf
	if wolf == null:
		return 0.0
	if wolf.howling():
		return -600.0
	if wolf.dragging() != null:
		return -600.0 if called or wolf.t > float(Rules.WOLF.rescue) else 200.0
	return 260.0 if wolf.lurking() else 0.0


## 안개에 묻혀 눈만 보이는 늑대인지. 에일라는 이런 늑대를 쏘지 못합니다.
func veiled(foe: Bandit) -> bool:
	return foe is Wolf and world.mist != null and world.mist.seen(foe.position) < 0.45


## 맴도는 늑대 wolf 를 막아설 자리: 그쪽을 보고 일행의 앞입니다.
func front(wolf: Bandit) -> Vector2:
	var at := hub()
	var way := Rules.ground(wolf.position - at)
	return world.settle(at + Rules.screen(way.normalized()) * 92.0)


## 서 있는 사람들의 한가운데.
func hub() -> Vector2:
	var all := world.party.people()
	var sum := Vector2.ZERO
	for who in all:
		sum += who.position
	return sum / all.size() if not all.is_empty() else world.hero.position


## 한가운데(from)에서 바닥의 way 쪽으로, 모든 사람에게서 넉넉히 떨어지는 거리. 흩어져 있을수록 넓게 돕니다. 안개가 있으면 거기서 더 나아가 막 묻히는 자리입니다.
func ring(from: Vector2, way: Vector2) -> float:
	var room: float = 190.0 if world.mist != null else float(Rules.WOLF.ring)
	var far := room
	for who in world.party.people():
		var off := Rules.ground(who.position - from)
		var need := room
		if who == world.hero and world.hero.ablaze > 0.0 and world.hero.has_fire():
			need += float(Rules.WOLF.scent)
		var along := off.dot(way)
		var aside := absf(off.cross(way))
		if aside < need:
			far = maxf(far, along + sqrt(need * need - aside * aside))
	if world.mist != null:
		far += world.mist.edge(from + Rules.screen(way) * far, Rules.screen(way), 0.2, 320.0)
	return far


# --- 물결 ---

## 한 물결을 내보냅니다. 한꺼번에 나서는 것은 most 마리까지이고, 사나워져 있으면 하나 더입니다.
func _launch(all: Array[Wolf]) -> void:
	var rules: Dictionary = Rules.WOLF
	var free := all.filter(func(wolf: Wolf) -> bool: return wolf.state == "idle" and (not wolf.old or all.size() < 3 or randf() < 0.4))
	_lull = randf_range(rules.lull[0], rules.lull[1]) * (1.0 if all.size() > 2 else 0.6)
	if free.is_empty():
		return
	free.shuffle()
	var count := mini(free.size(), int(rules.most) + int(rage > 0.0))
	var plan := "leap"
	if _waves < FIRST.size():
		plan = FIRST[_waves]
	elif rage > 0.0 or randf() < rules.pair:
		plan = "pair"
	elif randf() < 0.5:
		plan = "feint"
	_waves += 1
	var first: Wolf = free.pop_front()
	var who := world.party.pick(first)
	if who == null:
		return
	var late := 0.0
	if plan == "pair" and count > 1:
		for many: int in ([3, 2] if rage > 0.0 and count > 2 else [2]):
			var gone := _surround(first, who, many, free)
			if gone.is_empty():
				continue
			free = free.filter(func(wolf: Wolf) -> bool: return wolf not in gone)
			count -= many
			late = 0.7
			first = null
			break
	if first != null:
		first.prey = who
		first.hunt(null, plan == "feint")
		count -= 1
		late = rules.feint_at if plan == "feint" else 0.0      # 속는 사이에 다른 하나가 뜁니다
	for i in mini(count, free.size()):      # 첫째를 피하고 베러 들어갈 때쯤, 둘째가 같은 사람에게 뜁니다. 나머지는 저마다 노립니다
		late += randf_range(rules.gap[0], rules.gap[1])
		_queue.append({"in": late, "wolf": free[i], "who": who if i == 0 and first != null else null})


## 차례가 된 늑대가 나섭니다. 이미 on_one 마리가 노리는 사람에게는 더 가지 않습니다.
func _send(wolf: Variant, who: Node2D) -> void:
	if not is_instance_valid(wolf) or not wolf.alive() or wolf.state != "idle" or cowed > 0.0:
		return
	if not world.party.up(who):
		who = world.party.pick(wolf)
	if who == null or out(who) >= int(Rules.WOLF.on_one):
		return
	wolf.prey = who
	wolf.hunt(null, false)


## wolf 와 놀고 있는 늑대(free)들로 who 를 count 마리가 고르게 에워쌉니다. 설 자리가 트여 있을 때만이고, 나선 늑대들을 돌려줍니다.
## 함께 뛰는 무리는 표 하나를 나눠 가집니다: who 노리는 사람, base 첫째의 각도(바닥), wolves 늑대들, ready 제자리에 선 늑대들, t 모이기 시작한 뒤의 시간, go 뛸 때가 되었는지.
func _surround(wolf: Wolf, who: Node2D, count: int, free: Array) -> Array:
	if free.size() < count - 1:
		return []
	var base := Rules.ground(wolf.position - who.position).angle()
	for turn: float in TURNS:
		var spots: Array[Vector2] = []
		for i in count:
			spots.append(world.settle(stand(who, base + turn + TAU * i / count)))
		if not spots.all(func(at: Vector2) -> bool: return Rules.span(at - who.position) > float(Rules.WOLF.near) + 20.0 and world.open_line(who.position, at)):
			continue
		var gang := {"who": who, "base": base + turn, "wolves": [wolf], "ready": {}, "t": 0.0, "go": false}
		var rest := free.duplicate()
		for i in range(1, count):
			rest.sort_custom(func(a: Wolf, b: Wolf) -> bool: return a.position.distance_to(spots[i]) < b.position.distance_to(spots[i]))
			gang.wolves.append(rest.pop_front())
		for one: Wolf in gang.wolves:
			one.prey = who
			one.hunt(gang, false)
		return gang.wolves
	return []


## who 의 둘레, 바닥의 각도 angle 쪽에서 뛰기 좋은 자리.
static func stand(who: Node2D, angle: float) -> Vector2:
	return who.position + Rules.screen(Vector2.from_angle(angle)) * float(Rules.WOLF.from)


# --- 우두머리 ---

## 늙은 우두머리가 끝까지 울었습니다. 떼가 사나워집니다.
func rouse() -> void:
	rage = Rules.WOLF.old.rage
	_lull = 0.0


## 늙은 우두머리가 쓰러졌습니다. 남은 늑대들이 잠깐 주춤합니다.
func lose_elder() -> void:
	rage = 0.0
	cowed = Rules.WOLF.old.cowed
