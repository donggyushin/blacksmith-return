class_name Snowcoat
extends RefCounted
## 사람의 몸에 쌓이는 눈(world.coat). 하늘에서 내려 쌓인 눈과 눈뭉치에 맞아 쌓인 눈을 사람마다 하나씩 쥐고, Figure.snow 로 그리게 합니다.
##
## 하늘의 눈: 눈이 내리는 맵(breeze.gd 의 snowfall 이 0 보다 큰 동안)에서 가만히 서 있으면 머리와 어깨에 천천히 쌓이고, 걸으면 조금씩, 구르면 한꺼번에 떨어집니다. 장식이라 놀이에는 닿지 않습니다.
## 눈뭉치: lay 로 더하고 shake 로 텁니다. 저절로 떨어지지 않고, of 가 1 이면 눈사람입니다. 눈싸움의 셈이 이것을 읽습니다.
## 이야기 장면에서는 동행이 감춰지고 다른 노드(Traveler)가 대신 서므로, 노드가 아니라 사람(key)마다 적어 둡니다. 그래서 눈을 맞은 채로 장면이 시작되어도 그대로입니다.

const SKY := 0.30         # 하늘의 눈이 가장 많이 쌓인 모습과
const LAND := 16.0        # 가만히 서서 거기까지 걸리는 시간(초. 눈이 한창 내릴 때)
const SHED := 9.0         # 걷는 동안 다 떨어지기까지의 시간과
const TUMBLE := 0.5       # 구르는 동안의 것
const CRUMB := 0.22       # 걸을 때 부스러기가 떨어지는 간격
const STEP := 1.0 / 48.0  # 이만큼 달라질 때마다 다시 그립니다
const WHITE := [Color("ffffff"), Color("dfe9fa"), Color("f4f8ff")]
## 눈뭉치가 붙는 자리 [발에서 오른쪽으로, 위로]. 가슴과 어깨부터 차례로 붙고 다리는 나중입니다. 사람에 따라 왼쪽과 오른쪽을 바꿉니다.
## 얼굴(발에서 100~140)에는 붙이지 않습니다. 허리띠 아래의 가운데도 비웁니다(바지를 적신 것처럼 보임).
const SPOTS: Array[Vector2] = [Vector2(-10, 91), Vector2(11, 77), Vector2(-15, 64), Vector2(3, 95), Vector2(14, 42), Vector2(-12, 27)]
const SMALL := 12.0       # 작은 눈뭉치와 큰 눈뭉치가 붙은 자국의 반지름
const BIG := 18.0

const FLAT := 0.2         # 누운 몸에 그리는 가장 많은 눈. 누우면 온몸이 위를 보아, 그대로 그리면 하얀 덩어리가 됩니다

var world: Fight
## 눈이 들이치지 않는 지붕 밑(야영지의 바위). 그 안에서는 쌓이지 않고, 쌓여 있던 것도 떨어집니다.
var shelter := Rect2()
var _people := {}         # 사람 → {"sky", "ball", "marks": [Vector4], "last": 앞의 자리, "crumb", "seen": 지금 그려진 것, "flat": 누워 있는지}


## 그 사람의 이름. 주인공은 든 무기에 따라 시트의 이름이 달라집니다.
static func key(who: Node2D) -> String:
	var name_: String = (who.get("figure") as Figure).who
	return "hero" if name_.begins_with("hero") else name_


## 눈뭉치에 맞아 쌓인 양 0~1. 1 이면 눈사람입니다.
func of(who: Node2D) -> float:
	return _people[key(who)].ball if _people.has(key(who)) else 0.0


## 눈뭉치에 맞았습니다. amount 는 늘어난 양(작은 것 1/6, 큰 것 2/6)입니다.
func lay(who: Node2D, amount: float) -> void:
	var one := _of(key(who))
	one.ball = clampf(one.ball + amount, 0.0, 1.0)
	if one.marks.size() < SPOTS.size():
		var spot: Vector2 = SPOTS[one.marks.size()] * Vector2(-1 if key(who).hash() % 2 else 1, 1)
		one.marks.append(Vector4(spot.x, spot.y, (BIG if amount > 0.25 else SMALL) + randf_range(-1.0, 1.5), one.marks.size() + randi() % 7))
	_paint(key(who))


## 눈을 털었습니다. left 만큼만 남습니다. 하늘의 눈도 함께 떨어집니다.
func shake(who: Node2D, left := 0.0) -> void:
	var one := _of(key(who))
	var fell: float = one.sky + maxf(one.ball - left, 0.0)
	one.ball = minf(one.ball, left)
	one.sky = 0.0
	while one.marks.size() > ceili(one.ball * SPOTS.size() - 0.01):
		one.marks.pop_front()
	if fell > 0.05 and who.is_visible_in_tree():
		world.splash(who.position + Vector2(0, -96), Vector2.DOWN, int(6 + 22 * fell), 0.45, WHITE)
	_paint(key(who))


## 벌러덩 누웠는지(눈싸움). 셈은 그대로이고 그리는 것만 얇아집니다.
func flatten(who: Node2D, flat: bool) -> void:
	var one := _of(key(who))
	if one.flat != flat:
		one.flat = flat
		_paint(key(who))


## 모두의 눈을 치웁니다.
func clear() -> void:
	for id: String in _people:
		_people[id].merge({"sky": 0.0, "ball": 0.0, "marks": []}, true)
		_paint(id)


## 장면의 처음 모습을 정합니다: 하늘의 눈이 가장 많이 쌓인 모습이 1 입니다.
func dust(id: String, much: float) -> void:
	_of(id).sky = SKY * much
	_paint(id)


func step(dt: float) -> void:
	var fall := world.breeze.snowfall if world.breeze else 0.0
	if fall <= 0.0 and _people.is_empty():
		return
	for who: Node2D in crowd():
		var id := key(who)
		var one := _of(id)
		var gone: float = who.position.distance_to(one.last.get(who, who.position))
		one.last[who] = who.position
		var moving := gone > 30.0 * dt
		if who.get("state") == "roll":
			one.sky = move_toward(one.sky, 0.0, SKY / TUMBLE * dt)
		elif moving or shelter.has_point(who.position):
			one.sky = move_toward(one.sky, 0.0, SKY / SHED * dt)
		else:
			one.sky = move_toward(one.sky, SKY, SKY / LAND * fall * dt)
		one.crumb -= dt
		if moving and one.crumb <= 0.0 and one.sky + one.ball > 0.06:      # 걸을 때마다 조금씩 부스러집니다
			one.crumb = CRUMB * randf_range(0.7, 1.6)
			world.splash(who.position + Vector2(randf_range(-14, 14), randf_range(-118, -84)), Vector2.DOWN, 1, 0.2, WHITE)
		if absf(one.sky + one.ball - one.seen) >= STEP or not one.worn.has(who):
			_paint(id)


func _of(id: String) -> Dictionary:
	if not _people.has(id):
		_people[id] = {"sky": 0.0, "ball": 0.0, "marks": [], "last": {}, "crumb": 0.0, "seen": 0.0, "worn": {}, "flat": false}
	return _people[id]


## 눈을 맞는 사람들: 주인공, 함께 싸우는 동행, 이야기 속의 사람. 발자국(tracks.gd)도 이들을 살핍니다.
func crowd() -> Array:
	var out: Array = [world.hero]
	out.append_array(world.party.mates)
	if world.guest:
		out.append(world.guest)
	out.append_array(world.town.folk.values())
	return out.filter(func(who: Variant) -> bool: return is_instance_valid(who) and who.visible and who.get("figure") is Figure)


func _paint(id: String) -> void:
	var one: Dictionary = _people[id]
	one.seen = one.sky + one.ball
	one.worn.clear()
	for who: Node2D in crowd():
		if key(who) == id:
			one.worn[who] = true
			(who.get("figure") as Figure).snow(minf(one.seen, FLAT) if one.flat else one.seen, PackedVector4Array([] if one.flat else one.marks))
