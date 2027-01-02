class_name Breath
extends Node2D
## 추운 땅에서 입에서 나오는 하얀 김. 맵 json 에 "breath": true 를 적으면 주인공과 동행이 숨을 쉴 때마다 피어오릅니다.
## 멈춰 있으면 천천히, 걸으면 자주 쉽니다. 김은 늘 얼굴을 비켜 피어납니다: 앞을 보면 턱 밑에서, 옆을 보면 코앞에서, 뒤를 보면 머리 곁으로 조금만.
## 입에서 바로 피우면 네 덩이가 겹쳐 얼굴을 하얗게 지우고, 뒤를 볼 때는 뒤통수에 구멍이 난 것처럼 보입니다.
## 갑옷들(host.gd)에게서는 나지 않습니다. 숨을 쉬지 않기 때문입니다.

const REST := 3.3         # 멈춰 있을 때 숨 한 번의 길이(초)와
const WALK := 1.5         # 걷거나 싸울 때의 것
const LIFE := 1.1         # 김 한 덩이가 사라지기까지
const PUFFS := 4          # 한 번 쉴 때 나오는 덩이의 수와, 그 사이
const GAP := 0.07
const MOUTH := 0.78       # 발에서 입까지가 키의 얼마인지. 네 사람 모두 머리가 큰 4등신입니다
const SEATED := {"reed": 0.50, "elf": 0.42, "priest": 0.55}      # 앉은 그림에서의 그 높이. 적지 않은 사람(모루)은 0.48 입니다
const PRONE := 0.12       # 엎드린 그림에서의 그 높이
const LOW := {"letters": 0.50, "umbrella": 0.50, "hush": 0.52, "flint": 0.55, "palm": 0.48}      # 키의 표(Traveler.TOP)에 없는, 앉은 그림에서의 그 높이
const HELD := ["pack", "rise", "kneel", "sorry", "spring", "stretch", "throw", "heave", "hoist", "flop", "bonk", "laugh", "whistle", "snowface", "brace", "gust", "yawn"]      # 머리가 장마다 크게 움직이거나 얼굴이 덮인 몸짓. 김을 둘 자리가 없어 그동안은 숨을 참았다가 바로 뒤에 쉽니다
const DRAWN := {"hero_bare/take": Vector2.RIGHT, "hero_bare/keep": Vector2.RIGHT, "elf/accept": Vector2.RIGHT, "elf/give": Vector2.LEFT, "elf/let": Vector2.LEFT, "priest/gift": Vector2.LEFT, "priest/lay": Vector2.LEFT}      # 한 방향만 그린 몸짓 가운데 앞이 아니라 옆을 보고 있는 것
const NOSE := 20.0        # 옆을 볼 때 발에서 김까지, 앞을 볼 때 입에서 그 밑의 김까지, 뒤를 볼 때 머리의 가운데에서 그 곁의 김까지
const CHIN := 14.0
const EAR := 24.0
const STOOP := Vector2(9, 6)      # 달리는 그림에서는 몸을 숙여, 얼굴이 이만큼 앞으로 나가고 내려와 있습니다. 앞으로 달려올 때는 뒤처지는 김이 얼굴로 올라오므로 WAKE 만큼 더 내려서 피웁니다
const WAKE := 10.0
const HUG := Vector2(14, 12)      # 단지를 안은 토비(jar)의 얼굴이 몸에서 비켜난 만큼: 옆을 보며 끌어안을 때(둘째 장) 보는 쪽으로, 앞을 볼 때 오른쪽으로
const FLEET := 600.0      # 1초에 이보다 빨리 옮겨 갔으면 걸은 것이 아니라 다른 자리에 놓인 것입니다
## 키로 셈할 수 없는 자세(무릎 꿇기, 눕기)에서 김이 피어나는 자리와 흘러가는 쪽 [발에서 잰 x, y, 1초에 가는 x, y]. 뒤의 것은 여섯째 장부터의 것입니다(누웠다가 일어나 앉거나, 손을 뻗었다가 허리를 펴는 그림)
const LIPS := {"knelt": [Vector4(0, -47, 0, 5)], "set_l": [Vector4(-7, -33, 0, 5), Vector4(0, -47, 0, 5)], "set_r": [Vector4(9, -37, 0, 5), Vector4(0, -47, 0, 5)], "chop": [Vector4(2, -44, 0, 5)], "bed": [Vector4(-32, -44, 8, -16)],
	"cover": [Vector4(-44, -62, -22, -4), Vector4(-28, -70, -22, -4)], "ears": [Vector4(0, -73, 0, 5), Vector4(0, -47, 0, 5)],
	"hero_bare/cup": [Vector4(-7, -64, 0, 5)], "reed/cup": [Vector4(-7, -76, 0, 5)], "hero_bare/stroke": [Vector4(27, -80, 14, -6)], "hero_bare/hold": [Vector4(-15, -52, -9, 1)], "hero_bare/lean": [Vector4(-14, -64, 0, 5)], "reed/lean": [Vector4(5, -77, 0, 5)], "priest/lean": [Vector4(-12, -70, 0, 5)],
	"reed/peek": [Vector4(31, -50, -8, -16), Vector4(-30, -64, -20, -9)], "priest/peek": [Vector4(-17, -53, 6, -16), Vector4(25, -62, 20, -9)]}
const FROST := Color(0.95, 0.98, 1.0)

## 따뜻한 데에 있어서 지금은 김이 나지 않는 사람들(잠든 곰에게 기댄 셋. pass_camp.gd)
var warm: Array = []
var _world: Fight
var _lungs := {}          # 사람 → {"at": 다음에 내쉴 때까지, "last": 앞의 자리, "tall": 키}
var _puffs: Array[Dictionary] = []
var _side := 1.0          # 뒤를 보는 사람의 김이 머리의 어느 쪽으로 나올지. 번갈아 나옵니다
var _dice := RandomNumberGenerator.new()      # 싸움과 같은 난수를 쓰면, 숨 쉬는 때만 바뀌어도 같은 씨앗의 싸움이 다르게 흘러갑니다


func setup(world: Fight) -> void:
	_world = world


func _people() -> Array:
	var out: Array = [_world.hero]
	if _world.party:
		out.append_array(_world.party.mates)
	elif _world.guest:
		out.append(_world.guest)
	out.append_array(_world.town.folk.values())      # 이야기 장면에서는 동행이 감춰지고 이 사람들이 대신 서 있습니다
	return out


## 지금 자세에서 발에서 입까지의 높이.
func _mouth(one: Node2D, tall: float) -> float:
	var motion: String = one.figure.shown[0]
	if LOW.has(motion):
		return tall * LOW[motion]
	var top: float = Traveler.TOP.get(motion, 1.0)
	return tall * (MOUTH if top >= 1.0 else PRONE if top < 0.5 else float(SEATED.get(one.figure.who, 0.48)))


## seen 은 지금 화면에 보이는 자리(Fight.shown)입니다.
func step(dt: float, seen: Rect2) -> void:
	for one: Node2D in _people():
		if not is_instance_valid(one) or not one.visible or one in warm:
			continue
		if not _lungs.has(one):
			_lungs[one] = {"wait": _dice.randf() * REST, "last": one.position, "tall": (one as Traveler).tall if one is Traveler else Figure.body("hero" if one == _world.hero else one.figure.who)[0]}      # 대검을 든 그림은 어깨 위의 대검까지 키로 칩니다
		var lung: Dictionary = _lungs[one]
		var pace: Vector2 = (one.position - lung.last) / maxf(dt, 0.001)
		lung.last = one.position
		lung.wait -= dt * (REST / WALK if pace.length() > 40.0 else 1.0)
		if lung.wait <= 0.0 and not _held(one):
			lung.wait = REST * _dice.randf_range(0.85, 1.15)
			if seen.has_point(one.position):
				_exhale(one, lung.tall, pace if pace.length() < FLEET else Vector2.ZERO)
	for puff in _puffs:
		puff.age += dt
		if is_instance_valid(puff.by) and puff.by.figure.shown.slice(0, 2) != puff.pose:      # 돌아서거나 다른 몸짓을 하면 얼굴이 김 앞으로 옮겨 오므로 얼른 거둡니다
			puff.age = LIFE if puff.age <= 0.0 else puff.age + dt * 4.0
	_puffs = _puffs.filter(func(puff: Dictionary) -> bool: return puff.age < LIFE)
	queue_redraw()


func _held(one: Node2D) -> bool:
	var shown: Array = one.figure.shown
	return shown[0] in HELD or (shown[0] == "peek" and shown[2] in [1, 2, 3, 4, 5])      # 누웠다가 일어나 앉는 동안


## pace 는 걷는 빠르기입니다. 김도 처음에는 그만큼 함께 가다가 처집니다. 그 자리에 두면 걷는 사람의 얼굴이 제 김을 뚫고 지나갑니다.
func _exhale(one: Node2D, tall: float, pace: Vector2) -> void:
	var puff := _posed(one)
	if puff.is_empty():
		var way: Vector2 = DRAWN.get(one.figure.who + "/" + one.figure.shown[0], one.figure._facing)      # 그 방향의 그림이 없으면 facing 과 상관없이 앞을 본 그림이 나옵니다
		way = way.normalized() if way != Vector2.ZERO else Vector2.DOWN
		puff = _standing(way, _mouth(one, tall), tall)
		if one.figure.shown[0] in ["run", "jar_run"] and way.y > -0.35:
			puff.from += Vector2(way.x * STOOP.x, STOOP.y + maxf(way.y, 0.0) * WAKE)
		elif one.figure.shown[0] == "jar":
			puff.from.x += way.x * HUG.x * one.figure.shown[2] + maxf(way.y, 0.0) * HUG.y
	for k in PUFFS:
		_puffs.append({"by": one, "pose": one.figure.shown.slice(0, 2), "at": one.position + puff.from + pace * GAP * k, "way": puff.way * _dice.randf_range(0.75, 1.2) + pace, "age": -GAP * k, "big": _dice.randf_range(3.0, 5.0), "much": puff.much})


func _posed(one: Node2D) -> Dictionary:
	var motion: String = one.figure.shown[0]
	var rows: Array = LIPS.get(motion, LIPS.get(one.figure.who + "/" + motion, []))
	if rows.is_empty():
		return {}
	var row: Vector4 = rows[0 if one.figure.shown[2] < 5 else -1]
	return {"from": Vector2(row.x, row.y), "way": Vector2(row.z, row.w), "much": 0.62}


## way 를 보고 있고 입이 발에서 mouth 만큼 높을 때.
func _standing(way: Vector2, mouth: float, tall: float) -> Dictionary:
	if way.y < -0.9:
		_side = -_side
		return {"from": Vector2(_side * EAR, -mouth - 4.0), "way": Vector2(_side * 5.0, -16.0), "much": 0.34}
	if way.y < -0.35:
		return {"from": Vector2(signf(way.x) * EAR, -mouth), "way": Vector2(way.x * 24.0, -12.0), "much": 0.5}
	var low := maxf(way.y, 0.0)
	return {"from": Vector2(way.x * NOSE, -mouth + low * (CHIN if mouth > tall * 0.3 else 4.0)), "way": Vector2(way.x * 24.0, -9.0 + low * 14.0), "much": 0.62}


func _draw() -> void:
	for puff in _puffs:
		if puff.age < 0.0:
			continue
		var x: float = puff.age / LIFE
		var at: Vector2 = puff.at + puff.way * puff.age * (1.0 - 0.35 * x) + Vector2(0, -10.0 * x * x)
		var r := roundf((puff.big + 7.0 * sqrt(x)) * 0.5) * 2.0
		cloud(self, at, r, Color(FROST, puff.much * (1.0 - x) * (1.0 - x) * minf(x * 9.0, 1.0)))


## on 에 김 한 덩이를 그립니다. 2px 줄을 쌓은 동그라미라, 다가간 장면에서도 네모로 보이지 않습니다. r 은 짝수입니다.
static func cloud(on: CanvasItem, at: Vector2, r: float, tint: Color) -> void:
	at = (at * 0.5).round() * 2.0
	for row in int(r):
		var high := row * 2.0 - r + 1.0
		var half := roundf(sqrt(r * r - high * high) * 0.5) * 2.0
		on.draw_rect(Rect2(at + Vector2(-half, high - 1.0), Vector2(half * 2.0, 2.0)), tint)
