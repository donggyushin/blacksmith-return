class_name Pack
extends RefCounted
## 늑대 떼가 함께 지키는 규칙(Party 에 딸림). 늑대가 없는 싸움에서는 아무 일도 하지 않습니다.
## 떼는 일행을 둘러싸고, 안개의 가장자리에 고르게 벌려 서서 함께 돕니다(post, room). 벽을 등지고 있으면 트인 쪽에만 벌려 섭니다.
## 떼의 박자: 맴돌며 노려보다가(lull 초) 몇 마리가 한꺼번에 몰려나옵니다(한 물결). 나선 늑대가 모두 물러나면 다시 맴돕니다.
## 한 물결의 늑대들은 저마다 다른 쪽에서, 서로 넉넉히 벌어져 옵니다. 물결은 넷입니다:
##   ring    셋이 한 사람을 에워싸고 돌다가 하나씩 뜁니다. 앞의 것을 피해 비켜난 쪽에 선 늑대가 다음에 뜁니다
##   feint   ring 과 같되, 처음 것은 뛸 듯이 속이고 옆으로 돕니다
##   pair    둘(사나워지면 셋)이 마주 보고 한꺼번에 뜁니다. 구르기 한 번으로 모두 피하고, 다 피하면 저희끼리 부딪힙니다
##   snatch  가장자리에 선 토비나 에일라를 바깥쪽에서 물고 끌고 가고, 그사이 다른 하나가 주인공의 앞을 막습니다
## 늙은 우두머리가 끝까지 울면 떼가 사나워지고(rage), 우두머리를 잃으면 주춤합니다(cowed). 서 있는 사람이 하나뿐이어도 사나워집니다(bold). 마지막 하나는 싸우지 않고 달아납니다.
## 늑대 한 마리의 움직임은 actors/wolf.gd, 값은 rules.gd 의 WOLF 입니다.

const FIRST := ["ring", "snatch", "pair", "feint"]      # 처음 네 물결은 늘 하나씩 보여 줍니다. 싸움에 따로 적은 몫(odds)이 있으면 처음부터 그 몫대로 고릅니다
const TURNS := [0.0, 0.35, -0.35, 0.7, -0.7]  # 에워쌀 자리가 막혀 있으면 이만큼 돌려 봅니다(라디안)
const WAYS := 24         # 둘레를 살피는 방향의 수
const CLOSE := 240.0     # 벽 때문에 이보다 가까이밖에 설 수 없는 쪽은 막힌 것으로 칩니다. 짙은 안개에서 모두 모여 있으면 본디 설 자리가 이만큼 가까우므로, 그때는 거기만 봅니다
const WALL := 3          # 막힌 방향이 이보다 잇달아 많으면, 벽을 등진 것으로 보고 트인 쪽에만 벌려 섭니다
const PATIENCE := 0.7    # 차례가 된 늑대가 이만큼 뛰지 못하면 다른 늑대에게 넘깁니다

var world: Fight
## 싸우는 늑대가 있는지. 있으면 동료들이 흩어지지 않고 가까이 모여 섭니다.
var about := false
## 떼가 함께 도는 쪽(1 이나 -1). 벽을 등지고 있으면 0 입니다.
var spin := 1.0
## 우두머리의 울음에 사나워진 남은 시간과, 우두머리를 잃고 주춤하는 남은 시간.
var rage := 0.0
var cowed := 0.0
var _lull := 1.0                       # 다음 물결까지
var _waves := 0
var wave := ""                         # 방금 나선 물결의 종류(시험이 셉니다)
var _queue: Array[Dictionary] = []     # 이 물결에서 아직 나서지 않은 늑대들: in 나서기까지, who 노릴 사람(null 이면 나설 때 고름), cover 끌려가는 사람 쪽에서 나와 앞을 막는지
var _gangs: Array[Dictionary] = []     # 하나씩 뛰는 무리들(_surround 의 표)
var _many := 0                         # 이 싸움에 나온 늑대의 수
var _rooms := PackedFloat32Array()     # 둘레의 방향마다 늑대가 설 거리. 막힌 쪽은 0 입니다
var _look := 0                         # 다음에 살필 방향
var _posts := {}                       # 맴도는 늑대 → 설 각도
var _posts_in := 0.0
var _spin_in := 6.0


func reset() -> void:
	about = false
	rage = 0.0
	cowed = 0.0
	_lull = 1.0
	_waves = 0
	_queue.clear()
	_gangs.clear()
	_many = 0
	_rooms.clear()
	_posts.clear()
	_posts_in = 0.0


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
	_spread(dt)
	for one: Dictionary in _gangs.duplicate():
		_conduct(one, dt)
	for one: Dictionary in _queue.duplicate():
		one.in -= dt
		if one.in <= 0.0:
			_queue.erase(one)
			var from := INF
			if one.has("cover"):      # 끌려가는 사람 쪽에서 주인공의 앞을 막습니다
				for wolf in all:
					if wolf.dragging() != null:
						from = side(hub(), wolf.position)
			_send(one.who, from)
	var press := _press()
	var left := int(press.get("linger", rules.linger)) if all.size() > 2 else 0
	if _queue.is_empty() and all.filter(func(wolf: Wolf) -> bool: return wolf.charging()).size() <= left:
		_lull -= dt * float(press.get("haste", rules.old.haste if bold() else 1.0)) * _chased()
		if _lull <= 0.0 and cowed <= 0.0:
			_launch(all)


## 떼가 겁 없이 덤비는지: 우두머리의 울음에 사나워졌거나, 서 있는 사람이 하나뿐일 때입니다.
func bold() -> bool:
	return rage > 0.0 or world.party.people().size() < 2


## 서 있는 사람이 하나뿐일 때 떼가 쉬지 않고 몰아치는 값(haste 쉼이 줄어드는 배수, linger 이만큼 남아 있어도 다음 물결이 옴, most 한 물결에 나서는 수).
## 싸움의 줄에 lone 을 적은 곳에서만이고, 아니면 비어 있습니다.
func _press() -> Dictionary:
	return _own().get("lone", {}) if world.party.people().size() < 2 else {}


## 맴돌거나 상처를 핥는 늑대를 주인공이 쫓아가 붙어 있으면, 남은 떼가 기다리지 않고 덤빕니다. 그동안 쉼이 줄어드는 배수이고, 싸움의 줄에 chased [이 거리 안, 배수] 를 적은 곳에서만입니다.
func _chased() -> float:
	var own: Array = _own().get("chased", [])
	if own.is_empty() or not wolves().any(func(wolf: Wolf) -> bool: return wolf.lurking() and Rules.span(wolf.position - world.hero.position) < own[0]):
		return 1.0
	return own[1]


## 지금 싸움의 줄(맵 json). 쉼(lull), 물결의 몫(odds), 혼자 남았을 때(lone), 쫓길 때(chased)는 싸움마다 달리 적을 수 있습니다.
func _own() -> Dictionary:
	var rows: Array = world._data.fights
	return rows[world.fight] if world.fight < rows.size() else {}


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
	if foe is Goblin and (foe as Goblin).guest and not (foe as Goblin).ledge:      # 훔치러 다니는 것을 쫓다가 흩어지면 늑대에게 당합니다. 코앞까지 온 것만 칩니다
		return 120.0 if Rules.span(foe.position - foe.world.party.pack.hub()) < Rules.GOBLIN_GUEST.reach else INF
	if foe is ArmourChief:      # 화로에 입김을 뿜는 대장. 부르면 무엇보다 먼저 그 입부터 막습니다
		return -900.0 if called and (foe as ArmourChief).inhaling() else 0.0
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


## 바닥에서 잰, from 에서 at 이 있는 쪽의 각도.
static func side(from: Vector2, at: Vector2) -> float:
	return Rules.ground(at - from).angle()


# --- 둘러싸기 ---

## wolf 가 고르게 벌려 설 각도(바닥. 일행의 한가운데에서 잼).
func post(wolf: Wolf) -> float:
	return _posts.get(wolf, wolf.seat)


## 일행의 한가운데에서 그쪽(바닥의 각도)으로, 맴도는 늑대가 설 거리.
func room(angle: float) -> float:
	if _rooms.is_empty():
		return Rules.WOLF.ring
	var x := fposmod(angle, TAU) / TAU * WAYS
	var one := _rooms[int(x) % WAYS]
	var two := _rooms[(int(x) + 1) % WAYS]
	if one <= 0.0 or two <= 0.0:
		return maxf(one, two) if maxf(one, two) > 0.0 else float(Rules.WOLF.ring)
	return lerpf(one, two, x - floorf(x))


## 둘레를 조금씩 살피며, 맴도는 늑대들이 고르게 벌려 설 자리를 나눕니다. 떼가 함께 도는 쪽은 이따금 바뀝니다.
func _spread(dt: float) -> void:
	var whole := _rooms.is_empty()
	if whole:
		_rooms.resize(WAYS)
	var at := hub()
	for i in WAYS if whole else 2:
		_look = (_look + 1) % WAYS
		_rooms[_look] = _room_at(at, Vector2.from_angle(TAU * _look / WAYS))
	_spin_in -= dt
	if _spin_in <= 0.0:
		_spin_in = randf_range(5.0, 10.0)
		spin = -1.0 if randf() < 0.5 else 1.0
	var turn := spin * float(Rules.WOLF.speed) * float(Rules.WOLF.prowl) * 0.8 / maxf(Array(_rooms).max(), CLOSE) * dt
	for wolf: Wolf in _posts:
		_posts[wolf] += turn
	_posts_in -= dt
	if _posts_in <= 0.0 or whole:
		_posts_in = 0.15
		_deal()


## at 에서 바닥의 way 쪽으로 늑대가 설 거리. 벽에 막혀 너무 가까우면 0 입니다.
func _room_at(at: Vector2, way: Vector2) -> float:
	var far := ring(at, way)
	var least := minf(CLOSE, far - 40.0)
	while far > least:
		var spot := at + Rules.screen(way) * far
		if world.open_line(at, spot) and world.settle(spot).distance_to(spot) < 36.0:
			return far
		far -= 45.0
	return 0.0


## 맴도는 늑대마다 설 각도를 나눕니다. 둘레가 다 트였으면 지금 선 자리에서 가장 조금씩만 옮겨 고르게 벌리고, 맴도는 늑대가 그대로인 동안에는 나눈 자리째로 함께 돕니다.
## 벽을 등졌으면 트인 쪽을 고르게 나눕니다.
func _deal() -> void:
	var free := wolves().filter(func(wolf: Wolf) -> bool: return wolf.state == "idle")
	if free.is_empty():
		_posts.clear()
		return
	var count := free.size()
	var open: Array[int] = []
	for i in WAYS:
		if _rooms[i] > 0.0:
			open.append(i)
	var gap := 0      # 가장 길게 막힌 데와, 그 바로 뒤의 트인 방향
	var from := 0
	for i in open.size():
		var shut := posmod(open[i] - open[i - 1] - 1, WAYS)
		if shut > gap:
			gap = shut
			from = i
	if open.is_empty() or gap <= WALL:
		if spin != 0.0 and _posts.size() == count and free.all(func(wolf: Wolf) -> bool: return _posts.has(wolf)):
			return
		_posts.clear()
		free.sort_custom(func(a: Wolf, b: Wolf) -> bool: return fposmod(a.seat, TAU) < fposmod(b.seat, TAU))
		var sum := Vector2.ZERO
		for i in count:
			sum += Vector2.from_angle(free[i].seat - TAU * i / count)
		for i in count:
			_posts[free[i]] = sum.angle() + TAU * i / count
		if spin == 0.0:
			spin = 1.0
		return
	spin = 0.0
	_posts.clear()
	var line := open.slice(from) + open.slice(0, from)
	var place := func(wolf: Wolf) -> int:
		var best := 0
		for i in line.size():
			if absf(angle_difference(TAU * line[i] / WAYS, wolf.seat)) < absf(angle_difference(TAU * line[best] / WAYS, wolf.seat)):
				best = i
		return best
	free.sort_custom(func(a: Wolf, b: Wolf) -> bool: return place.call(a) < place.call(b))
	for i in count:
		_posts[free[i]] = TAU * line[int((i + 0.5) / count * line.size())] / WAYS + 0.16 * sin(world.clock * 0.7)


## 한가운데(from)에서 바닥의 way 쪽으로, 모든 사람에게서 넉넉히 떨어지는 거리. 흩어져 있을수록 넓게 돕니다. 안개가 있으면 거기서 더 나아가 막 묻히는 자리입니다.
func ring(from: Vector2, way: Vector2) -> float:
	var clear: float = 190.0 if world.mist != null else float(Rules.WOLF.ring)
	var far := clear
	for who in world.party.people():
		var off := Rules.ground(who.position - from)
		var need := clear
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
	var free: Array = all.filter(func(wolf: Wolf) -> bool: return wolf.state == "idle" and (not wolf.old or all.size() < 3 or randf() < 0.4))
	var own := _own()
	var press := _press()
	var lull: Array = own.get("lull", rules.lull)
	_lull = randf_range(lull[0], lull[1]) * (1.0 if all.size() > 2 else 0.6)
	var most := int(press.get("most", int(rules.most) + int(bold())))
	if free.is_empty() or out() >= mini(most, int(rules.most)):
		return
	free.shuffle()
	var plan := "ring"
	if _waves < FIRST.size() and not own.has("odds"):
		plan = FIRST[_waves]
	else:
		var odds: Dictionary = own.get("odds", rules.odds)
		var luck := randf()
		for id: String in odds:
			luck -= float(odds[id])
			if luck < 0.0:
				plan = id
				break
		if bold() and press.is_empty() and plan != "snatch":
			plan = "pair"
	_waves += 1
	wave = plan
	var count := mini(free.size(), most - out())
	if plan == "snatch":
		if _snatch(free):
			if count > 1:
				_queue.append({"in": rules.cover, "who": world.hero, "cover": true})
			return
		plan = "ring"
	var first: Wolf = free.pop_front()
	var who := world.party.pick(first)
	if who == null:
		return
	var sizes: Array = [int(rules.on_one), 2]
	if plan == "pair":
		sizes = [3, 2] if bold() else [2]
	for many: int in sizes:
		if many > count:
			continue
		var gone := _surround(first, who, many, free, plan != "pair")
		if gone.is_empty():
			continue
		if plan == "feint":
			(gone[0] as Wolf)._feints = true
		count -= many
		first = null
		break
	if first != null:      # 둘러설 자리가 없습니다
		first.prey = who
		first.hunt(null, plan == "feint")
		count -= 1
	var late := 0.0
	for i in count:
		late += randf_range(rules.gap[0], rules.gap[1])
		_queue.append({"in": late, "who": null})


## 차례가 된 늑대 하나가 나섭니다. 이미 나선 늑대들에게서 가장 멀리 벌어진 쪽의 늑대입니다. who 가 null 이면 그 늑대가 고릅니다.
func _send(who: Node2D, from: float) -> void:
	var at := hub()
	var free := wolves().filter(func(wolf: Wolf) -> bool: return wolf.state == "idle" and not wolf.old)
	if free.is_empty() or cowed > 0.0:
		return
	var wide := func(wolf: Wolf) -> float:
		if from != INF:
			return -absf(angle_difference(side(at, wolf.position), from))
		var least := PI
		for other in wolves():
			if other.charging():
				least = minf(least, absf(angle_difference(side(at, wolf.position), side(at, other.position))))
		return least
	var wolf: Wolf = free.reduce(func(a: Wolf, b: Wolf) -> Wolf: return a if wide.call(a) >= wide.call(b) else b)
	if not world.party.up(who):
		who = world.party.pick(wolf)
	if who == null or out(who) >= int(Rules.WOLF.on_one):
		return
	wolf.prey = who
	wolf.hunt(null, false)


## wolf 와 놀고 있는 늑대(free)들로 who 를 count 마리가 고르게 에워쌉니다. 설 자리가 트여 있을 때만이고, 나선 늑대들을 돌려줍니다. 나선 늑대는 free 에서 빠집니다.
## 무리는 표 하나를 나눠 가집니다: who 노리는 사람, base 첫째의 각도(바닥), wolves 늑대들, ready 제자리에 선 늑대들, t 모이기 시작한 뒤의 시간, go 뛸 때가 되었는지,
##   turns 하나씩 뛰는지(아니면 한꺼번에), next 지금 뛸 차례인 늑대, wait 그 차례가 된 뒤의 시간, from 앞의 늑대가 벼르기 시작할 때 그 사람이 서 있던 자리.
func _surround(wolf: Wolf, who: Node2D, count: int, free: Array, turns := false) -> Array:
	if free.size() < count - 1:
		return []
	var base := side(who.position, wolf.position)
	for turn: float in TURNS:
		var spots: Array[Vector2] = []
		for i in count:
			spots.append(world.settle(stand(who, base + turn + TAU * i / count, turns)))
		if not spots.all(func(at: Vector2) -> bool: return Rules.span(at - who.position) > float(Rules.WOLF.near) + 20.0 and world.open_line(who.position, at)):
			continue
		var gang := {"who": who, "base": base + turn, "wolves": [wolf], "ready": {}, "t": 0.0, "go": false, "turns": turns, "next": null, "wait": 0.0, "from": who.position}
		for i in range(1, count):
			free.sort_custom(func(a: Wolf, b: Wolf) -> bool: return a.position.distance_to(spots[i]) < b.position.distance_to(spots[i]))
			gang.wolves.append(free.pop_front())
		for one: Wolf in gang.wolves:
			one.prey = who
			one.hunt(gang, false)
		if turns:
			_gangs.append(gang)
		return gang.wolves
	return []


## who 의 둘레, 바닥의 각도 angle 쪽에서 뛰기 좋은 자리. 차례를 기다리는 무리(turns)는 조금 더 떨어져 돕니다.
static func stand(who: Node2D, angle: float, turns := false) -> Vector2:
	return who.position + Rules.screen(Vector2.from_angle(angle)) * float(Rules.WOLF.vigil if turns else Rules.WOLF.from)


## 하나씩 뛰는 무리에서 다음에 뛸 늑대를 정합니다. 앞의 늑대가 뛰어오르고 나면, 그것을 피해 비켜난 쪽에 선 늑대의 차례입니다.
func _conduct(gang: Dictionary, dt: float) -> void:
	gang.t += dt
	gang.base += spin * 0.3 * dt      # 차례를 기다리는 동안 함께 돕니다
	var left: Array = gang.wolves.filter(func(wolf: Variant) -> bool: return is_instance_valid(wolf) and wolf.state in ["stalk", "hop"] and is_same(wolf.gang, gang))
	var now: Variant = gang.next if is_instance_valid(gang.next) else null
	if now != null and now.state == "warn" and is_same(now.gang, gang):
		return
	if left.is_empty() or gang.t > float(Rules.WOLF.siege) or not world.party.up(gang.who):
		_gangs.erase(gang)
		for wolf: Wolf in left:
			if wolf.state == "stalk":
				wolf._leave()
		return
	gang.wait += dt
	if now == null:
		if gang.ready.size() < left.size() and gang.t < 1.0:      # 다 둘러서기를 기다립니다
			return
	elif now.state == "strike" and now.t < 0.12:      # 어느 쪽으로 비키는지 봅니다
		return
	elif now.state == "stalk" and gang.wait < PATIENCE:
		return
	var who: Node2D = gang.who
	var moved := Rules.ground(who.position - (gang.from as Vector2))
	var toward := moved if moved.length() > 36.0 and now != null else -Rules.ground(world.hero.facing if who == world.hero else hub() - who.position)      # 처음에는 등 뒤나 바깥쪽
	var next: Wolf
	var most := -INF
	for wolf: Wolf in left:
		var worth := Rules.ground(wolf.position - who.position).normalized().dot(toward.normalized()) - (3.0 if wolf == now else 0.0) + randf() * 0.3
		if worth > most:
			most = worth
			next = wolf
	gang.next = next
	gang.wait = 0.0
	if left.size() == 1:      # 마지막 늑대는 내려앉자마자 한 번 더 뛰기도 합니다
		next._twice = randf() < float(Rules.WOLF.twice)


## 아직 하나씩 뛰는 중인 무리인지.
func holds(gang: Dictionary) -> bool:
	return _gangs.any(func(one: Dictionary) -> bool: return is_same(one, gang))


## 가장자리에 선 토비나 에일라를 바깥쪽의 늑대가 노립니다. 노릴 만한 사람이 있었으면 true.
func _snatch(free: Array) -> bool:
	var who: Fellow
	var most: float = Rules.WOLF.pluck
	for mate in world.party.mates:
		if mate.id != "reed" and mate.standing() and mate.mode not in ["dragged", "webbed"] and alone(mate) > most:
			most = alone(mate)
			who = mate
	if who == null or wolves().any(func(wolf: Wolf) -> bool: return wolf.dragging() != null):
		return false
	var out_ := side(hub(), who.position)
	var wolf: Wolf = free.reduce(func(a: Wolf, b: Wolf) -> Wolf:
		return a if absf(angle_difference(side(who.position, a.position), out_)) <= absf(angle_difference(side(who.position, b.position), out_)) else b)
	wolf.prey = who
	wolf.hunt(null, false)
	wolf.greedy = true
	wolf._twice = false
	return true


# --- 우두머리 ---

## 늙은 우두머리가 끝까지 울었습니다. 떼가 사나워집니다.
func rouse() -> void:
	rage = Rules.WOLF.old.rage
	_lull = 0.0


## 늙은 우두머리가 쓰러졌습니다. 남은 늑대들이 잠깐 주춤합니다.
func lose_elder() -> void:
	rage = 0.0
	cowed = Rules.WOLF.old.cowed
