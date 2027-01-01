class_name Breath
extends Node2D
## 추운 땅에서 입에서 나오는 하얀 김. 맵 json 에 "breath": true 를 적으면 주인공과 동행이 숨을 쉴 때마다 피어오릅니다.
## 멈춰 있으면 천천히, 걸으면 자주 쉽니다. 뒤를 보고 있으면 얼굴에 가려 조금만 보입니다.
## 갑옷들(host.gd)에게서는 나지 않습니다. 숨을 쉬지 않기 때문입니다.

const REST := 3.3         # 멈춰 있을 때 숨 한 번의 길이(초)와
const WALK := 1.5         # 걷거나 싸울 때의 것
const LIFE := 1.1         # 김 한 덩이가 사라지기까지
const PUFFS := 4          # 한 번 쉴 때 나오는 덩이의 수와, 그 사이
const GAP := 0.07
const MOUTH := 0.78       # 발에서 입까지가 키의 얼마인지. 네 사람 모두 머리가 큰 4등신입니다
const SEATED := {"reed": 0.50, "elf": 0.42, "priest": 0.55}      # 앉은 그림에서의 그 높이. 적지 않은 사람(모루)은 0.48 입니다
const PRONE := 0.12       # 엎드린 그림에서의 그 높이
## 키로 셈할 수 없는 자세(무릎 꿇기, 눕기)의 입의 자리. 발에서 잰 값이고, 뒤의 것은 여섯째 장부터의 자리입니다(누웠다가 일어나 앉는 그림)
const LIPS := {"knelt": [Vector2(0, -60)], "set_l": [Vector2(-6, -46)], "set_r": [Vector2(8, -50)], "chop": [Vector2(2, -57)], "bed": [Vector2(-42, -21)],
	"cover": [Vector2(-36, -64), Vector2(-24, -73)], "ears": [Vector2(0, -86), Vector2(0, -70)], "reed/peek": [Vector2(48, -25), Vector2(-8, -62)], "priest/peek": [Vector2(-34, -31), Vector2(0, -60)]}
const FROST := Color(0.95, 0.98, 1.0)

var _world: Fight
var _lungs := {}          # 사람 → {"at": 다음에 내쉴 때까지, "last": 앞의 자리, "tall": 키}
var _puffs: Array[Dictionary] = []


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
	var top: float = Traveler.TOP.get(one.figure.shown[0], 1.0)
	return tall * (MOUTH if top >= 1.0 else PRONE if top < 0.5 else float(SEATED.get(one.figure.who, 0.48)))


## seen 은 지금 화면에 보이는 자리(Fight.shown)입니다.
func step(dt: float, seen: Rect2) -> void:
	for one: Node2D in _people():
		if not is_instance_valid(one) or not one.visible:
			continue
		if not _lungs.has(one):
			_lungs[one] = {"wait": randf() * REST, "last": one.position, "tall": (one as Traveler).tall if one is Traveler else Figure.body(one.figure.who)[0]}
		var lung: Dictionary = _lungs[one]
		var moving: bool = one.position.distance_to(lung.last) > 40.0 * dt
		lung.last = one.position
		lung.wait -= dt * (REST / WALK if moving else 1.0)
		if lung.wait <= 0.0:
			lung.wait = REST * randf_range(0.85, 1.15)
			if seen.has_point(one.position):
				_exhale(one, lung.tall)
	for puff in _puffs:
		puff.age += dt
	_puffs = _puffs.filter(func(puff: Dictionary) -> bool: return puff.age < LIFE)
	queue_redraw()


func _exhale(one: Node2D, tall: float) -> void:
	var way: Vector2 = one.facing.normalized() if one.facing != Vector2.ZERO else Vector2.DOWN
	var from := one.position + Vector2(way.x * 15.0, -_mouth(one, tall) + maxf(way.y, 0.0) * 4.0)
	var motion: String = one.figure.shown[0]
	var lips: Array = LIPS.get(motion, LIPS.get(one.figure.who + "/" + motion, []))
	if not lips.is_empty():
		from = one.position + lips[0 if one.figure.shown[2] < 5 else -1]
	for k in PUFFS:
		_puffs.append({"at": from, "way": Vector2(way.x * 24.0, -9.0 + way.y * 5.0) * randf_range(0.75, 1.2), "age": -GAP * k, "big": randf_range(3.0, 5.0), "much": 0.34 if way.y < -0.35 else 0.62})


func _draw() -> void:
	for puff in _puffs:
		if puff.age < 0.0:
			continue
		var x: float = puff.age / LIFE
		var at: Vector2 = puff.at + puff.way * puff.age * (1.0 - 0.35 * x) + Vector2(0, -10.0 * x * x)
		var r := roundf((puff.big + 7.0 * sqrt(x)) * 0.5) * 2.0
		var tint := Color(FROST, puff.much * (1.0 - x) * (1.0 - x) * minf(x * 9.0, 1.0))
		at = (at * 0.5).round() * 2.0
		for row in int(r):      # 2px 줄을 쌓은 동그라미. 다가간 장면에서도 네모로 보이지 않습니다
			var high := row * 2.0 - r + 1.0
			var half := roundf(sqrt(r * r - high * high) * 0.5) * 2.0
			draw_rect(Rect2(at + Vector2(-half, high - 1.0), Vector2(half * 2.0, 2.0)), tint)
