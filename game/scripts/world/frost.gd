class_name Frost
extends RefCounted
## 불을 지키는 밤의 추위(Hearth 에 딸림). 싸움의 줄의 hearth 에 frost 를 적은 싸움에서만 켜집니다. 값은 Rules.CHILL 과 ILLS.chill 입니다.
## 따뜻한 둘레 밖에 오래 있으면 발끝부터 하얗게 얼어 올라옵니다. 얼음 화살이나 서리 묻은 창에 맞으면 한꺼번에 찹니다. 다 차면 꽁꽁 얼어붙어 잠깐 꼼짝 못 합니다(Party.sicken 의 chill).
## 둘레 안에 들거나 대검이 불타고 있으면 녹습니다. 동료는 저 혼자 추위를 견디고, 서리에 맞을 때만 업니다.
## 활 든 갑옷이 놓은 얼음 화살(Bolt)도 여기서 날아갑니다. 처음 만난 사람에게 박히고, 화로의 불 위를 지나면 녹습니다.

const ICE := [Color("dff1ff"), Color("9fd0f5"), Color("ffffff")]
const BLUE := Color("a6dcff")
const ARROW := preload("res://assets/characters/bow/arrow.png")
const MELTS := 56.0      # 화로에서 이만큼 안을 지나는 화살은 녹습니다
const BOW := 104.0       # 화살이 떠나는 높이
const RING := 40.0       # 발밑의 고리
const NECK := 0.55       # 다 얼기 바로 앞에서 서리가 올라와 있는 높이(온몸의 몫). 꽁꽁 얼면 머리끝까지 덮입니다

var world: Fight
var hearth: Hearth
var _cold := {}          # 사람 → 얼마나 얼었는지 0~1
var _spared := {}        # 사람 → 다시 얼지 않는 남은 시간
var _bolts: Array[Bolt] = []
var _creak := 0.0
var _gusts := {}          # 이번 장에 대장의 입김을 맞은 사람. 그동안에는 불가에 있어도 녹지 않습니다


## 날아가는 얼음 화살 하나. 자리(position)는 바닥의 자리이고 그림만 high 만큼 올립니다.
class Bolt extends Node2D:
	var foe: Armour
	var way := Vector2.DOWN      # 바닥에서 잰 한 걸음(화면의 벡터)
	var left := 0.0              # 더 갈 거리와, 지금까지 온 거리
	var gone := 0.0
	var now := {}
	var high := BOW

	func _init() -> void:
		material = CanvasItemMaterial.new()
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 13.0, Color(0.03, 0.02, 0.05, 0.40))
		draw_set_transform((Vector2(0, -high) / 2.0).round() * 2.0, way.angle())
		var tail := minf(gone, 130.0)
		for row: Array in [[9.0, 0.16], [5.0, 0.32], [2.0, 0.65]]:      # 뒤로 끌리는 서리
			draw_line(Vector2(-tail, 0), Vector2(-18, 0), Color(0.66, 0.88, 1.0, row[1]), row[0])
		for i in 5:
			var back := fposmod(gone * 0.37 + i * 29.0, 120.0)
			if back < tail:
				draw_rect(Rect2(Vector2(-22.0 - back, roundf(sin(i * 2.4 + gone * 0.05) * 5.0) * 2.0), Vector2(3, 3)), Color(0.9, 0.97, 1.0, 1.0 - back / 120.0))
		draw_texture(ARROW, -ARROW.get_size() * 0.5, Color(0.74, 0.92, 1.0))


## 이 싸움에서 추위가 켜져 있는지.
func on() -> bool:
	return hearth.on() and hearth.has("frost")


## who 가 얼마나 얼었는지 0~1. 꽁꽁 얼어붙어 있으면 1 입니다.
func much(who: Node2D) -> float:
	return 1.0 if frozen(who) else _cold.get(who, 0.0)


func frozen(who: Node2D) -> bool:
	return world.party.ills.has(who) and world.party.ills[who].id == "chill"


## 싸움을 시작하거나 다시 합니다.
func clear() -> void:
	for bolt in _bolts:
		bolt.queue_free()
	_bolts.clear()
	_spared.clear()
	for who: Node2D in _cold:
		if is_instance_valid(who):
			(who.get("figure") as Figure).frost(0.0)
	_cold.clear()


## 서리가 who 에게 닿았습니다. 그만큼 한꺼번에 업니다.
func bite(who: Node2D, amount: float) -> void:
	if amount <= 0.0 or not on() or not world.party.up(who) or world.party.bound(who) or _spared.get(who, 0.0) > 0.0:
		return
	hearth.tally.nipped += 1
	_cold[who] = _cold.get(who, 0.0) + amount
	world.splash(who.position + Vector2(0, -50), Vector2.UP, 10, 0.5, ICE)
	if _cold[who] >= 1.0:
		_seize(who)


## 대장의 입김을 맞는 동안 조금씩 업니다. 불가에 있어도 녹지 않습니다. 대검이 불타고 있는 주인공은 얼지 않습니다.
func gust(who: Node2D, amount: float) -> void:
	if not on() or not world.party.up(who) or world.party.bound(who) or _spared.get(who, 0.0) > 0.0 or (who == world.hero and world.hero.ablaze > 0.0):
		return
	_gusts[who] = true
	_cold[who] = _cold.get(who, 0.0) + amount
	if _cold[who] >= 1.0:
		_seize(who)


## 토비의 약이나 불로 몸이 바로 녹습니다.
func thaw(who: Node2D) -> void:
	if _cold.has(who):
		_cold[who] = 0.0


## 얼음이 깨지거나 녹아 풀려났습니다(Party.cure).
func freed(who: Node2D) -> void:
	_cold[who] = 0.0
	_spared[who] = Rules.CHILL.rest
	for i in 2:
		world.splash(who.position + Vector2(-16 + 32 * i, -58), Vector2(-1 + 2 * i, -0.6), 14, 0.8, ICE)
	world.chips(who.position + Vector2(0, -40), 8, 0.8, Vector2.UP)
	Sound.play("ice_break" if Sound.has("ice_break") else "pebble_hit", -4.0, 0.08)


func _seize(who: Node2D) -> void:
	_cold[who] = 1.0
	hearth.tally.seized += 1
	world.splash(who.position + Vector2(0, -60), Vector2.UP, 24, 0.7, ICE)
	Sound.play("ice_seize" if Sound.has("ice_seize") else "stone_crack", -3.0, 0.05)
	world.party.sicken(who, "chill")


func step(dt: float) -> void:
	for bolt: Bolt in _bolts.duplicate():
		if _fly(bolt, dt):
			_bolts.erase(bolt)
			bolt.queue_free()
	for who: Node2D in _spared.keys():
		_spared[who] -= dt
		if _spared[who] <= 0.0:
			_spared.erase(who)
	var hero := world.hero
	if on() and hero.alive() and not hearth.warm(hero.position) and hero.ablaze <= 0.0 and not world.party.bound(hero) and not _spared.has(hero):
		var was: float = _cold.get(hero, 0.0)
		_cold[hero] = was + dt / float(Rules.CHILL.fill) * (1.0 if hearth.within(hero.position) else float(Rules.CHILL.outdoors))
		if _cold[hero] > 0.55:
			hearth.explain("chill", ["hero", "발이…… 발이 안 움직여……!"], ["elf", "불가로 와요! 얼어붙어요!"])      # 지음
		if _cold[hero] >= 1.0:
			_seize(hero)
	for who: Node2D in _cold.keys():
		if not is_instance_valid(who):
			_cold.erase(who)
			continue
		if not _gusts.erase(who) and not frozen(who) and (who != hero or hearth.warm(hero.position) or hero.ablaze > 0.0 or not on()):
			_cold[who] = maxf(0.0, _cold[who] - dt / float(Rules.CHILL.thaw if who == hero or not on() else Rules.CHILL.mate))
		(who.get("figure") as Figure).frost(1.0 if frozen(who) else clampf((_cold[who] - float(Rules.CHILL.show)) / (1.0 - float(Rules.CHILL.show)), 0.0, 1.0) * NECK)
		if _cold[who] <= 0.0 and not frozen(who):
			_cold.erase(who)
	_creak -= dt
	if _cold.get(hero, 0.0) > 0.6 and _creak <= 0.0 and not frozen(hero):      # 얼어 갈수록 잦게 바작거립니다
		_creak = lerpf(1.1, 0.4, (_cold[hero] - 0.6) / 0.4)
		Sound.play("ice_creak" if Sound.has("ice_creak") else "pebble_hit", -14.0, 0.15)


# --- 얼음 화살 ---

## foe 가 from 에서 way 쪽으로 얼음 화살을 놓습니다. far 는 날아갈 수 있는 거리(바닥의 px), now 는 ARMOUR_MOVES.loose 입니다.
func loose(foe: Armour, from: Vector2, way: Vector2, far: float, now: Dictionary) -> void:
	var bolt := Bolt.new()
	bolt.foe = foe
	bolt.position = from
	bolt.way = way
	bolt.left = far
	bolt.now = now
	world.people_layer().add_child(bolt)
	_bolts.append(bolt)


## foe 가 놓아 아직 날아가고 있는 화살들.
func of(foe: Armour) -> Array[Bolt]:
	return _bolts.filter(func(bolt: Bolt) -> bool: return bolt.foe == foe)


## foe 의 화살을 모두 없던 일로 합니다(그 갑옷이 무너졌을 때).
func hush(foe: Armour) -> void:
	for bolt in of(foe):
		world.splash(bolt.position + Vector2(0, -bolt.high), bolt.way, 8, 0.4, ICE)
		_bolts.erase(bolt)
		bolt.queue_free()


## 화로에서 far 안에 있는 화살을 녹입니다(대검의 불로 번져 나가는 온기).
func scorch(far: float) -> void:
	for bolt: Bolt in _bolts.duplicate():
		if Rules.span(bolt.position - hearth.at) < far:
			_boil(bolt)


func _boil(bolt: Bolt) -> void:
	world.steam(bolt.position + Vector2(0, -bolt.high), 6)
	Sound.play("quench", -16.0, 0.15)
	_bolts.erase(bolt)
	bolt.queue_free()


## from 에서 way(바닥에서 잰 한 걸음)로 놓은 화살이 날아갈 수 있는 거리. 벽과 큰 물건에 막히고, 불 위에서 녹습니다.
func flight(from: Vector2, way: Vector2, most: float) -> float:
	var far := world.clear_way(from, way, most)
	var to := Rules.ground(hearth.at - from)
	var along := Rules.ground(way)
	var near := to.dot(along)
	if hearth.lit and near > 0.0 and absf(to.cross(along)) < MELTS:
		far = minf(far, near)
	return far


## 다 날아갔으면 true.
func _fly(bolt: Bolt, dt: float) -> bool:
	if not is_instance_valid(bolt.foe):
		return true
	var go := minf(float(bolt.now.pace) * dt, bolt.left)
	bolt.position += bolt.way * go
	bolt.left -= go
	bolt.gone += go
	bolt.high = lerpf(BOW, 60.0, clampf(bolt.gone / 420.0, 0.0, 1.0))
	bolt.queue_redraw()
	var hit := bolt.foe.bite({"shape": "fan", "from": bolt.position, "facing": bolt.way, "reach": float(bolt.now.wide) * 0.5, "arc": 360.0}, bolt.now.damage, bolt.now.push, bolt.position - bolt.way * 40.0)
	for who in hit:
		bite(who, bolt.now.chill)
	if hit.is_empty() and bolt.left > 0.0:
		return false
	if hit.is_empty() and hearth.lit and Rules.span(bolt.position - hearth.at) < MELTS + 8.0:
		world.steam(bolt.position + Vector2(0, -bolt.high), 6)
		Sound.play("quench", -14.0, 0.15)
	else:
		world.splash(bolt.position + Vector2(0, -bolt.high * 0.6), -bolt.way, 9, 0.5, ICE)
		Sound.play("ice_hit" if Sound.has("ice_hit") else "pebble_hit", -8.0, 0.1)
	return true


# --- 보이는 것 ---

## 바닥에 그리는 것: 얼어 가는 주인공의 발밑에 차오르는 푸른 고리.
func paint(on_: CanvasItem) -> void:
	var cold: float = _cold.get(world.hero, 0.0)
	if cold < float(Rules.CHILL.show) or frozen(world.hero) or not world.hero.alive():
		return
	var beat := 0.5 + 0.5 * sin(world.clock * 13.0) if cold > 0.7 else 0.4
	for layer: Array in [[Color(0.03, 0.08, 0.18, 0.60), 8.0, 1.0], [Color(0.55, 0.72, 0.92, 0.30), 4.0, 1.0], [Color(BLUE.lightened(0.5 * beat), 0.95), 4.0, cold]]:
		var points := PackedVector2Array()
		for i in 33:
			points.append(world.hero.position + Rules.screen(Vector2.from_angle(-PI * 0.5 + TAU * float(layer[2]) * i / 32.0)) * RING)
		on_.draw_polyline(points, layer[0], layer[1])
