class_name Gale
extends Node2D
## 숨 쉬는 바람(world.gale. 다섯째 날 「눈보라의 고개」). 저절로 되풀이되는 눈보라의 날숨과 들숨(breathe), 한 번씩 부르는 바람(blow, inhale. 곰의 하품)이 모두 이 하나입니다. 값은 Rules.GALE 에만 적습니다.
## 그리는 것은 gale_view.gd 이고, 여기에는 규칙만 있습니다.
##
## 사람을 미는 것은 이 파일이 합니다: 주인공과 동행이 바람에 밀리고, 맞바람을 안고는 느리게, 업고는 빠르게 걷습니다. 부르는 쪽은 blow 와 inhale 만 부르면 됩니다.
## 싸움의 판정(바람에 맞아 다치는지)과 시험의 봇은 shelter 와 pull 을 읽습니다.
## 바람을 막는 것: props.json 에 lee: [너비, 길이] 가 적힌 물건(바위)의 바람을 등진 쪽과, 짐을 돌리고 버티는 토비(world.party.braced)의 뒤.
## 힘(force)은 트인 데 가만히 선 사람이 1초에 밀리는 거리(바닥의 px)입니다. 주인공은 1초에 300 을 달립니다(Rules.HERO.speed).
##
## 이야기의 눈보라에는 눈도 실려 있습니다: 트인 데서 날숨을 맞으면 몸에 눈이 쌓이고(coat), 바람 그늘에서는 조금씩 털립니다. 주인공에게 다 쌓이면 buried 를 알립니다. 아무도 다치지 않습니다.
## 어디에 얼마나 부는지는 맵 json 의 gale: {"from": 바람이 나오는 자리 [x, y], "over": 세기를 그린 회색 그림(assets/map. 없으면 어디나 같음), "climb": 오르막의 [가까운 끝, 먼 끝](from 에서 잰 바닥의 px. 없어도 됨)} 입니다.

## 이야기의 눈보라의 때가 바뀌는 순간: out 날숨, rest 잠잠, in 들숨, hold 잠잠(곧 내쉴 낌새).
signal turned(beat: String)
## 주인공에게 눈이 다 쌓였습니다(눈사람).
signal buried

const BEATS := ["hold", "out", "rest", "in"]
const SWELL := [0.35, 0.40]      # 바람이 붙는 시간과 잦아드는 시간(초)
const SNAP := [0.14, 0.30]       # 부르는 바람(blow, inhale)의 것. 곰의 입에서 한꺼번에 터져 나옵니다
const LEAP := 40.0               # 한 장에 이보다 멀리(바닥의 px) 옮겨 간 것은 걸음이 아니라 옮겨 놓은 것으로 봅니다
const EDGE := 14.0               # 바람 그늘의 가장자리가 흐려지는 너비의 절반(바닥의 px)
const GRACE := 20.0              # 눈발이 빈 자리보다 이만큼 넓게 막힌 것으로 칩니다. 아슬아슬하게 걸친 사람이 억울하지 않게
const TIP := 18.0                # 그늘의 끝에 남는 너비의 절반
const SPARED := 0.6              # 그늘(shelter)이 이보다 짙은 자리에서는 곰의 하품에 맞지 않습니다(Beast.covers)
const PACK := [95.0, 42.0, 190.0]      # 버티는 토비의 뒤: 너비의 절반, 끝의 너비의 절반, 길이
const FRONT := -40.0             # 곰이 하품하는 동안에는 등에 멘 짐의 앞면부터 막힌 것으로 칩니다. 곰과 벽의 사이가 좁아 토비보다 앞에 서게 된 주인공도 짐에 가려집니다
const TALL := [124.0, 100.0]     # 그늘이 눈발을 비우는 높이(화면의 px): 바위 곁과 끝. 숨은 사람의 머리 위로도 눈발이 지나가지 않습니다
const CLING := 460.0             # 주인공이 트인 데 있을 때, 동료가 이 안에 있는 바위(바닥의 px)로 달려가 붙습니다
const ROOM := 50.0               # 바위 뒤에서 서로 떨어져 설 거리와, 설 만한 자리들(바위의 바로 뒤에서 [뒤로, 옆으로])
const SLOTS: Array[Vector2] = [Vector2(0, 0), Vector2(6, 58), Vector2(6, -58), Vector2(60, 30), Vector2(60, -30), Vector2(112, 0), Vector2(104, 52), Vector2(104, -52)]
const NEARBY := 760.0            # 이보다 먼 바위(바닥의 px)는 그 사람을 가리지 못합니다
const STAY := 0.5                # 머무는 때(stay)는 여기(초)에서 멈춰 있습니다. 바람이 다 붙은 뒤입니다
const LOOK := [280.0, 90.0]      # 눈보라 속에서 카메라가 갈 쪽(바람이 오는 쪽)으로 비켜서는 거리와, 숨에 따라 밀리고 끌리는 거리(화면의 px)

var world: Fight
## 이야기의 눈보라의 지금 때. 꺼져 있으면 비어 있습니다.
var beat := ""
## 지금 부는 세기: 날숨이 양수, 들숨이 음수(-1~1). 부르는 바람도 여기에 담깁니다.
var power := 0.0
## 곧 내쉴 낌새 0~1. 떠 있는 눈가루가 떨립니다.
var warning := 0.0
## 바람이 나오는(들숨에는 빨려 드는) 자리.
var source := Vector2.INF
## 이 때(out, rest, in, hold)에 들어서면 저절로 넘어가지 않고 머뭅니다. 이야기가 첫 숨들을 말에 맞출 때 적고, let_go 로 풉니다.
var stay := ""
## 이 자리에서 눈사람이 되어 굴러 내려온 횟수. 그만큼 눈이 천천히 붙습니다(Rules.GALE.mercy).
var tumbled := 0
var _sec := 0.0            # 그 때에 들어선 지
var _on := false
var _gust := {}            # 부르던 바람 {"out": 내쉬는지, "way", "arc", "force", "sec", "t"}
var _lungs := 0.5
var _last := {}            # 사람 → 바람이 옮겨 놓은 뒤의 자리. 다음 장에 그만큼을 빼면 스스로 움직인 만큼입니다
var _pile := {}            # 사람 → 다음에 눈이 쌓이거나 털리기까지
var _slots := {}           # 동료 → 바위 뒤에 잡아 둔 자리
var _map := {}             # 맵 json 의 gale
var _over: Image
var _rocks: Array[Prop] = []
var _counted := -1
var _view: GaleView
var _sound: GaleSound


## 맵의 물건이 다 놓인 뒤에 한 번(fight.gd). 바람이 부는 맵에서만 그리는 것을 만듭니다.
func setup() -> void:
	_map = world._data.get("gale", {})
	if _map.has("from"):
		source = Vector2(_map.from[0], _map.from[1])
	if _map.has("over"):
		_over = (load("res://assets/map/%s" % _map.over) as Texture2D).get_image()
		if _over.is_compressed():
			_over.decompress()
	if not _map.is_empty() or world._data.has("bear"):
		_view = GaleView.new()
		add_child(_view)
		_view.setup(self)
	if not _map.is_empty():
		_sound = GaleSound.new()
		add_child(_sound)
		_sound.setup(self)


## 흰 안개의 위, 눈발의 밑에 그릴 것을 얹습니다. 눈보라 속에서도 희어지지 않습니다.
func carry(one: Node2D) -> void:
	_view.add_child(one)
	_view.move_child(one, 1)


# --- 부르는 것 ---

## 이야기의 눈보라를 켜고 끕니다. 켜져 있는 동안 날숨, 잠잠, 들숨, 잠잠이 저절로 되풀이됩니다(Rules.GALE 의 out, rest, in, hold). 켜면 낌새부터 시작합니다.
func breathe(on: bool) -> void:
	if on == _on:
		return
	_on = on
	if on:
		_turn("hold")
	else:
		beat = ""
		warning = 0.0


## 맵을 처음부터 다시 할 때. 이야기가 켤 때까지 잠잠합니다.
func reset() -> void:
	breathe(false)
	hush()
	power = 0.0
	_lungs = 0.5
	tumbled = 0
	stay = ""
	_last.clear()
	_pile.clear()


## 이야기의 눈보라가 켜져 있는지.
func breathing() -> bool:
	return _on


## 그 때가 몇 초 남았는지. 지금이 그 때가 아니면 0 입니다.
func left(now: String) -> float:
	return float(Rules.GALE[now]) - _sec if _on and beat == now else 0.0


## 이야기의 눈보라를 그 때의 처음으로 옮깁니다(연출과 시험).
func begin(now: String) -> void:
	_on = true
	_turn(now)


## 머물던 때를 풉니다. 많아야 sec 초 뒤에 다음 때로 넘어갑니다.
func let_go(sec := 9.0) -> void:
	stay = ""
	if _on:
		_sec = maxf(_sec, float(Rules.GALE[beat]) - sec)


## 한 번 내쉽니다. from 에서 way 쪽으로 퍼지는 spread 도의 부채꼴에 sec 초 동안 붑니다. 이야기의 눈보라가 켜져 있으면 그동안은 그것이 쉽니다.
func blow(from: Vector2, way: Vector2, spread: float, force: float, sec: float) -> void:
	source = from
	_gust = {"out": true, "way": Rules.ground(way).normalized(), "arc": spread, "force": force, "sec": sec, "t": 0.0}


## 한 번 들이쉽니다. 둘레의 사람이 모두 sec 초 동안 to 쪽으로 끌려갑니다.
func inhale(to: Vector2, force: float, sec: float) -> void:
	source = to
	_gust = {"out": false, "way": Vector2.ZERO, "arc": 360.0, "force": force, "sec": sec, "t": 0.0}


## 부르던 바람(blow, inhale)을 그 자리에서 그칩니다. 싸움이 끝나거나 다시 시작할 때 부릅니다. 이야기의 눈보라는 그대로입니다.
func hush() -> void:
	_gust = {}


# --- 읽는 것 ---

## at 에 선 사람이 지금 부는 바람에서 얼마나 가려져 있는지. 0 그대로 맞음 ~ 1 다 막힘. 바람이 없으면 마지막으로 불던 쪽(처음에는 북쪽에서 남쪽)으로 셈합니다.
func shelter(at: Vector2) -> float:
	var best := 0.0
	for lee: Dictionary in lees(at):
		best = maxf(best, _inside(lee, at) * float(lee.much))
	return best


## 바위 뒤에 숨어 있는지. 토비의 짐 뒤는 치지 않습니다(짐을 거두면 숨을 데가 아닙니다).
func hidden(at: Vector2) -> bool:
	return lees(at).any(func(lee: Dictionary) -> bool: return lee.prop != null and _inside(lee, at) > 0.6)


## at 에 가만히 선 사람이 지금 밀리는 빠르기(화면의 px/초). 가려져 있으면 그만큼 줄고, 바람이 없으면 0 입니다.
func pull(at: Vector2) -> Vector2:
	var wind := _wind(at)
	return Rules.screen(wind.way * wind.push) * (1.0 - (shelter(at) if wind.out else 0.0)) if not wind.is_empty() else Vector2.ZERO


## 언덕의 숨이 찬 정도. 0 다 내쉼 ~ 1 가득 들이쉼. 바람과 같은 박자이고, 눈보라가 꺼져 있으면 마지막 값에서 0.5 로 천천히 갑니다.
func lungs() -> float:
	return _lungs


## 이야기의 눈보라가 그 자리에 부는 세기 0~1.
func reach(at: Vector2) -> float:
	if _over == null:
		return 1.0
	var size := _over.get_size()
	var spot := at / world.map_size * Vector2(size) - Vector2(0.5, 0.5)
	var low := Vector2i(spot.floor())
	var part := spot - Vector2(low)
	var a := low.clamp(Vector2i.ZERO, size - Vector2i.ONE)
	var b := (low + Vector2i.ONE).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	return lerpf(lerpf(_over.get_pixel(a.x, a.y).r, _over.get_pixel(b.x, a.y).r, part.x), lerpf(_over.get_pixel(a.x, b.y).r, _over.get_pixel(b.x, b.y).r, part.x), part.y)


## 눈보라 속을 걷는 동안 카메라가 비켜 볼 만큼(옆으로, 아래로, 눈보라 속에 들어와 있는 정도 0~1). 갈 쪽이 더 보이게 비키고, 날숨에는 도로 밀리고 들숨에는 앞으로 끌립니다.
func gaze() -> Vector3:
	var at := world.hero.position
	var much := reach(at)
	var way := (source - at).normalized() * (float(LOOK[0]) - float(LOOK[1]) * power if world.hero.staged == "" else -float(LOOK[1])) * much      # 눈사람이 되어 구르는 동안에는 굴러가는 쪽을 봅니다
	return Vector3(way.x, way.y, much)


## at 에서 within(바닥의 px) 안에 있는 바람 그늘들: {"at" 바위의 한가운데, "way" 바람이 가는 쪽(바닥), "near" 그늘이 시작되는 거리, "far" 끝나는 거리, "wide" 너비의 절반, "tip" 끝의 너비의 절반, "tall" [곁, 끝], "much" 막는 몫, "prop"}
func lees(at: Vector2, within := NEARBY) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rock in rocks():
		if not rock.broken and Rules.span(rock.position - at) < within:
			out.append(lee_of(rock))
	var toby := world.party.braced() if world.party else Vector2.INF
	if toby != Vector2.INF:
		out.append({"at": toby, "way": _way(toby), "near": 0.0 if _gust.is_empty() else FRONT, "far": PACK[2], "wide": PACK[0], "tip": PACK[1], "tall": TALL, "much": 1.0 - float(Rules.BRACE.slip), "prop": null})
	return out


func lee_of(rock: Prop) -> Dictionary:
	var size: Array = rock.row().lee
	return {"at": rock.position, "way": _way(rock.position), "near": rock.radius * 0.7, "far": rock.radius + float(size[1]), "wide": float(size[0]) * 0.5, "tip": TIP, "tall": TALL, "much": 1.0, "prop": rock}


## 날숨과 그 낌새 동안 동료가 붙어 설 자리. 주인공이 숨은 바위의 뒤이고, 주인공이 트인 데 있으면 가까운 바위의 뒤입니다. 나머지 때에는 Vector2.INF(평소처럼 주인공을 따라 걸음).
func cover(mate: Node2D) -> Vector2:
	if not _on or beat == "rest" or beat == "in" or not _gust.is_empty():
		_slots.clear()
		return Vector2.INF
	var hero := world.hero.position
	var best := {}
	var least := CLING
	for lee: Dictionary in lees(hero, CLING + 260.0):
		if lee.prop:
			var far := 0.0 if _inside(lee, hero) > 0.5 else Rules.span((lee.at as Vector2) + Rules.screen(lee.way * lee.near) - hero)
			if far < least:
				least = far
				best = lee
	if best.is_empty():
		_slots.clear()
		return Vector2.INF
	var back: float = best.prop.radius + 26.0
	var side := Vector2(-best.way.y, best.way.x)
	var pick: Vector2 = _slots.get(mate, Vector2.INF)
	if pick == Vector2.INF or Rules.span(pick - hero) < ROOM or _inside(best, pick) < 0.5:
		pick = Vector2.INF
		var cost := INF
		for slot: Vector2 in SLOTS:
			var at := world.settle((best.at as Vector2) + Rules.screen(best.way * (back + slot.x) + side * slot.y), true)
			if Rules.span(at - hero) < ROOM + 8.0 or _slots.keys().any(func(other: Node2D) -> bool: return other != mate and Rules.span((_slots[other] as Vector2) - at) < ROOM):
				continue
			var price := slot.x * 1.4 + Rules.span(at - mate.position) * 0.5
			if price < cost:
				cost = price
				pick = at
		if pick == Vector2.INF:
			return Vector2.INF
		_slots[mate] = pick
	return pick


## 바람을 막는 바위들. 싸움이 새로 세운 것도 들어갑니다.
func rocks() -> Array[Prop]:
	if _counted != world.props.size():
		_counted = world.props.size()
		_rocks.assign(world.props.filter(func(one: Prop) -> bool: return one.row().has("lee")))
	return _rocks


# --- 안에서 하는 일 ---

func step(dt: float) -> void:
	_breathe(dt)
	_blow(dt)
	if not world.halted():
		for who in _walkers():
			_carry(who, dt)
			_snow_on(who, dt)
	if _view:
		_view.step(dt)
	if _sound:
		_sound.step(dt)


func _turn(now: String) -> void:
	beat = now
	_sec = 0.0
	turned.emit(now)


## 이야기의 눈보라를 한 걸음 흘립니다.
func _breathe(dt: float) -> void:
	if not _on:
		power = 0.0
		_lungs = lerpf(_lungs, 0.5, 1.0 - exp(-0.8 * dt))
		return
	if not _gust.is_empty():      # 부르던 바람이 그칠 때까지 쉽니다
		return
	_sec += dt
	if beat == stay:
		_sec = minf(_sec, STAY)
	var long: float = Rules.GALE[beat]
	if _sec >= long:
		_turn(BEATS[(BEATS.find(beat) + 1) % BEATS.size()])
		long = Rules.GALE[beat]
	var part := clampf(_sec / long, 0.0, 1.0)
	power = 0.0
	warning = 0.0
	match beat:
		"out":
			power = _rise(_sec, long, SWELL)
			_lungs = 1.0 - smoothstep(0.0, 1.0, part)
		"rest":
			_lungs = 0.0
		"in":
			power = -_rise(_sec, long, SWELL)
			_lungs = smoothstep(0.0, 1.0, part)
		"hold":
			warning = smoothstep(0.0, 0.8, part)
			_lungs = 1.0
	if _map.has("from"):
		source = Vector2(_map.from[0], _map.from[1])


## 부르는 바람을 한 걸음 흘립니다.
func _blow(dt: float) -> void:
	if _gust.is_empty():
		return
	_gust.t += dt
	if _gust.t >= _gust.sec:
		var out: bool = _gust.out
		_gust = {}
		power = 0.0
		if _on:
			_turn("rest" if out else "hold")
		return
	warning = 0.0
	power = _rise(_gust.t, _gust.sec, SNAP) * (1.0 if _gust.out else -1.0)


## 붙었다가 잦아드는 세기 0~1.
static func _rise(sec: float, long: float, ease_: Array) -> float:
	return minf(smoothstep(0.0, ease_[0], sec), 1.0 - smoothstep(long - ease_[1], long, sec))


## at 에 부는 바람: {"way" 사람이 밀리는 쪽(바닥), "push" 1초에 밀리는 거리, "drag" 거슬러 걷는 만큼에서 도로 밀리는 몫, "help" 따라 걷는 만큼에 더 얹는 몫, "out" 날숨인지}. 불지 않으면 비어 있습니다.
func _wind(at: Vector2) -> Dictionary:
	if is_zero_approx(power) or source == Vector2.INF:
		return {}
	var off := Rules.ground(at - source)
	var away := off.normalized() if off.length() > 1.0 else Vector2.DOWN
	var out := power > 0.0
	var much := absf(power)
	var rules: Dictionary = Rules.GALE
	if _gust.is_empty():
		much *= reach(at)
		if much <= 0.01:
			return {}
		if out:
			return {"way": away, "push": float(rules.push) * much, "drag": float(rules.drag) * much, "help": float(rules.help) * much, "out": true}
		return {"way": -away, "push": float(rules.draw) * much * minf(off.length() / 300.0, 1.0), "drag": 0.0, "help": float(rules.along) * much, "out": false}
	if out and _gust.arc < 360.0 and absf((_gust.way as Vector2).angle_to(away)) > deg_to_rad(_gust.arc) * 0.5:
		return {}
	var force: float = _gust.force * much * (1.0 if out else minf(off.length() / 160.0, 1.0))      # 들숨은 코앞에서 그칩니다
	return {"way": away if out else -away, "push": force, "drag": clampf(force / float(Rules.HERO.speed), 0.0, float(rules.drag)), "help": float(rules.help) * much, "out": out}


## 바람이 미는 사람들: 주인공과, 이야기가 데려가지 않은 동행.
func _walkers() -> Array[Node2D]:
	var out: Array[Node2D] = []
	if world.cinema.busy or world.over or world.passage.busy:
		_last.clear()
		return out
	if world.hero.alive() and world.hero.staged == "":
		out.append(world.hero)
	for mate in world.party.mates:
		if mate.visible and mate.staged == "" and mate.standing():
			out.append(mate)
	return out


## 그 사람을 바람에 맡깁니다. 스스로 걸은 만큼을 재어, 맞바람이면 그만큼을 덜고 등바람이면 더합니다. 걷기와 구르기에 똑같이 통합니다.
func _carry(who: Node2D, dt: float) -> void:
	var went := Rules.ground(who.position - (_last.get(who, who.position) as Vector2))
	_last[who] = who.position
	if went.length() > LEAP:
		went = Vector2.ZERO
	var moved := _slide_back(who.position, went)
	var wind := _wind(who.position)
	if not wind.is_empty():
		var along := went.dot(wind.way)
		var much: float = wind.push * dt + along * (wind.help if along > 0.0 else -wind.drag)
		if not _gust.is_empty() and _propped(who.position):      # 부르는 바람에서는 짐을 박은 토비와 그 뒤에 붙은 사람이 함께 버팁니다. 들숨에도 거의 끌려가지 않고, 밀릴 때는 토비와 같은 쪽으로 밀려 그늘 밖으로 새어 나가지 않습니다
			much *= 0.0 if world.romp.pinned else float(Rules.BRACE.slip)
			wind.way = _wind(world.party.braced()).get("way", wind.way)
		elif wind.out or not _gust.is_empty():
			var safe := shelter(who.position)
			if not _gust.is_empty():      # 부르는 바람에서는 들숨도 그늘에 닿지 않고, 숨에 맞지 않는 자리(SPARED)에서는 조금도 밀리지 않습니다. 숨은 사람이 바위의 옆으로 미끄러져 나오지 않게 합니다
				safe = smoothstep(0.0, SPARED, safe)
			much *= (1.0 - safe) * (1.0 if who == world.hero else float(Rules.GALE.mate))      # 동료는 덜 밀립니다. 스스로 바위 뒤까지 닿아야 합니다
		moved += (wind.way as Vector2) * much
	if moved == Vector2.ZERO:
		return
	who.position = world.settle(who.position + Rules.screen(moved), who != world.hero)
	_last[who] = who.position


## at 이 버티는 토비이거나 그 짐의 뒤인지.
func _propped(at: Vector2) -> bool:
	var toby := world.party.braced() if world.party else Vector2.INF
	if toby == Vector2.INF:
		return false
	return at == toby or lees(toby).any(func(lee: Dictionary) -> bool: return lee.prop == null and _inside(lee, at) > 0.5)


## 바위 없는 비탈(gale 의 climb)을 거슬러 오르면, 오른 만큼에서 얼마쯤이 도로 미끄러집니다(Rules.GALE.climb). 구르기도 마찬가지입니다.
func _slide_back(at: Vector2, went: Vector2) -> Vector2:
	if not _on or not _map.has("climb"):
		return Vector2.ZERO
	var off := Rules.ground(source - at)
	var far := off.length()
	var steep := smoothstep(_map.climb[0] - 80.0, _map.climb[0] + 80.0, far) * (1.0 - smoothstep(_map.climb[1] - 80.0, _map.climb[1] + 80.0, far))
	return -off / maxf(far, 1.0) * maxf(went.dot(off / maxf(far, 1.0)), 0.0) * steep * (1.0 - float(Rules.GALE.climb))


## 이야기의 눈보라에서만: 날숨을 그대로 맞으면 눈이 쌓이고, 바람 그늘에서는 털립니다. 대검이 불타는 동안에는 곁에 있는 사람까지 쌓이지 않고 바로 녹습니다.
func _snow_on(who: Node2D, dt: float) -> void:
	if not _on or not _gust.is_empty():
		return
	var rules: Dictionary = Rules.GALE
	var much := world.coat.of(who)
	if world.hero.ablaze > 0.0 and Rules.span(who.position - world.hero.position) < float(rules.warm):
		if much > 0.0:
			world.coat.shake(who)
		return
	var hit := maxf(power, 0.0) * reach(who.position) * (1.0 - shelter(who.position))
	var wait: float = _pile.get(who, 0.0)
	if hit > 0.5:
		wait += dt * hit / (float(rules.pile) * (1.0 + float(rules.mercy) * tumbled))
		if wait >= 1.0:
			wait = 0.0
			if who == world.hero or much < 0.8:      # 동료는 눈사람이 되기 바로 앞까지만 쌓입니다
				world.coat.lay(who, 1.0 / 6.0)
				if who == world.hero and world.coat.of(who) >= 0.99:
					buried.emit()
	elif much > 0.0 and shelter(who.position) > 0.5:
		wait = minf(wait, 0.0) - dt / float(rules.fall)
		if wait <= -1.0:
			wait = 0.0
			world.coat.shake(who, maxf(much - 1.0 / 6.0, 0.0))
	else:
		wait = 0.0
	_pile[who] = wait


## 그 자리에서 바람이 가는 쪽(바닥).
func _way(at: Vector2) -> Vector2:
	return Rules.ground(at - source).normalized() if source != Vector2.INF and at.distance_to(source) > 1.0 else Vector2.DOWN


## at 이 그 그늘 안에 얼마나 들어와 있는지 0~1. 바위 곁에서 넓고 끝으로 갈수록 좁아지는 세모입니다(바닥에서 잰 것).
func _inside(lee: Dictionary, at: Vector2) -> float:
	var off := Rules.ground(at - (lee.at as Vector2))
	var ahead := off.dot(lee.way)
	var aside := absf(off.cross(lee.way))
	if ahead < lee.near - EDGE or ahead > lee.far + EDGE:
		return 0.0
	var wide := lerpf(lee.wide, lee.tip, clampf((ahead - lee.near) / (lee.far - lee.near), 0.0, 1.0)) + GRACE
	return (1.0 - smoothstep(wide - EDGE, wide + EDGE, aside)) * smoothstep(lee.near - EDGE, lee.near + EDGE, ahead) * (1.0 - smoothstep(lee.far - EDGE, lee.far + EDGE, ahead))
