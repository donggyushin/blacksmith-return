class_name Loot
extends RefCounted
## 고블린이 낚아챈 것과, 맞아서 바닥에 쏟은 것. 무엇도 영영 잃지 않습니다:
## 싸움이 끝나면(collect) 바닥에 남은 것이 모두 주인공에게 날아오고, 쓰러져 다시 하거나 맵을 처음부터 하면(refund) 그 자리에서 가방으로 돌아옵니다.
## 훔친 것은 {"gold": 금화} 또는 {"berry": 산딸기의 수} 로 들고 다닙니다(Goblin.stolen).

const NEAR := 78.0           # 이만큼 다가가면 빨려 옵니다
const WAIT := 0.38           # 쏟아진 뒤 이만큼 지나야 주울 수 있습니다. 쏟아지는 모습이 보여야 신이 납니다
const COINS := [4, 12]       # 금화가 아무리 적거나 많아도 이만큼의 동전으로 흩어집니다
const BERRY := "berry"

var world: Fight
var _pieces: Array[Piece] = []
var _gold := 0               # 방금 주워 아직 알리지 않은 금화와 산딸기
var _berries := 0
var _quiet := 0.0


## 주인공에게서 낚아챌 것을 가방에서 덜어 냅니다. 금화가 있으면 금화, 없으면 산딸기입니다. 아무것도 없으면 {}.
func snatch(rules: Dictionary) -> Dictionary:
	var bag := world.hero.bag
	if bag.gold > 0:
		var gold := mini(bag.gold, maxi(rules.gold_least, ceili(bag.gold * float(rules.gold))))
		bag.earn(-gold)
		world.hud.notice("icon_gold", "금화 -%d" % gold)
		return {"gold": gold}
	var berries := mini(bag.count(BERRY), rules.berries)
	for i in berries:
		bag.take(BERRY)
	if berries == 0:
		return {}
	world.hud.toast(BERRY, -berries)
	return {BERRY: berries}


## 맞은 고블린이 쏟습니다. 동전이 way 쪽으로 튀어 흩어집니다.
func spill(what: Dictionary, at: Vector2, way: Vector2) -> void:
	var gold: int = what.get("gold", 0)
	var count := clampi(ceili(gold / 6.0), mini(gold, COINS[0]), COINS[1])
	for i in count:
		_throw("coin", {"gold": gold * (i + 1) / count - gold * i / count}, at, way)
	for i in int(what.get(BERRY, 0)):
		_throw(BERRY, {BERRY: 1}, at, way)
	Sound.play("coins" if gold > 0 else "goblin_hop", -1.0)


## 놓친 고블린이 자루째 흘립니다.
func drop_sack(what: Dictionary, at: Vector2) -> void:
	if not what.is_empty():
		_throw("sack", what, at, Vector2.ZERO)


## 바닥에 남은 것과 고블린이 아직 들고 있는 것을 모두 그 자리에서 돌려받습니다. 이미 받아 날아오는 중인 것은 그대로 날아옵니다.
func refund() -> void:
	take_back(world.foes)
	for piece: Piece in _pieces.duplicate():
		if not piece.paid:
			_earn(piece.what)
			_drop(piece)
	_gold = 0
	_berries = 0


## 그 고블린들이 들고 있는 것을 돌려받습니다.
func take_back(from: Array[Bandit]) -> void:
	for foe in from:
		if foe is Goblin:
			_earn((foe as Goblin).stolen)
			(foe as Goblin).stolen = {}


## 싸움을 이겼습니다. 바닥에 남은 것은 바로 가방에 들어가고(저장이 이때 되므로), 그림은 조금 뒤에 주인공에게 날아옵니다.
func collect() -> void:
	for piece in _pieces:
		if not piece.paid:
			piece.paid = true
			piece.come = piece.t + WAIT + 0.25
			_earn(piece.what)
			_count(piece.what)


## 바닥에 놓여 있거나 날아오는 것의 수. 시험이 씁니다.
func lying() -> int:
	return _pieces.size()


## 지금 고블린이 들고 있거나 바닥에 있어, 아직 돌려받지 못한 금화. 시험이 씁니다.
func owed() -> int:
	var gold := 0
	for foe in world.foes:
		if foe is Goblin:
			gold += (foe as Goblin).stolen.get("gold", 0)
	for piece in _pieces:
		if not piece.paid:
			gold += piece.what.get("gold", 0)
	return gold


func step(dt: float) -> void:
	for piece: Piece in _pieces.duplicate():
		piece.move(dt, world)
		if piece.t < WAIT:
			continue
		if piece.come < 0.0 and world.hero.alive() and Rules.span(world.hero.position - piece.position) < NEAR:
			piece.come = piece.t
		if piece.come >= 0.0 and piece.t >= piece.come and piece.fly(dt, world.hero.position):
			if not piece.paid:
				_earn(piece.what)
				_count(piece.what)
			Sound.play("coin", -7.0, 0.12)
			_drop(piece)
	_quiet -= dt
	if _quiet <= 0.0 and _gold > 0:
		world.hud.notice("icon_gold", "금화 +%d" % _gold)
		_gold = 0
	if _quiet <= 0.0 and _berries > 0:
		world.hud.toast(BERRY, _berries)
		_berries = 0


func _earn(what: Dictionary) -> void:
	if what.get("gold", 0) > 0:
		world.hero.bag.earn(what.gold)
	if what.get(BERRY, 0) > 0:
		world.hero.bag.add(BERRY, what[BERRY])


## 하나씩 주울 때마다 알리지 않고, 잠잠해지면 모아서 한 번 알립니다.
func _count(what: Dictionary) -> void:
	_gold += what.get("gold", 0)
	_berries += what.get(BERRY, 0)
	_quiet = 0.3


func _throw(kind: String, what: Dictionary, at: Vector2, way: Vector2) -> void:
	var piece := Piece.new()
	piece.kind = kind
	piece.what = what
	piece.position = at + Vector2(randf_range(-8, 8), randf_range(-4, 4))
	var out := Rules.screen(Vector2.from_angle(randf() * TAU)) * randf_range(40.0, 190.0) + way.normalized() * randf_range(30.0, 150.0)
	piece.v = out if kind != "sack" else Vector2.ZERO
	piece.air = 46.0
	piece.air_speed = randf_range(230.0, 430.0) if kind != "sack" else 210.0
	piece.t = randf_range(-0.06, 0.0)
	world.people_layer().add_child(piece)
	_pieces.append(piece)


func _drop(piece: Piece) -> void:
	_pieces.erase(piece)
	piece.queue_free()


## 바닥에 흩어지는 것 하나. position 은 바닥의 자리이고, 튀어 오른 높이는 그림에만 씁니다.
class Piece extends Node2D:
	const GRAVITY := 1500.0
	const SPIN := 14.0           # 동전이 1초에 넘기는 장
	static var _pictures := {}

	var kind := "coin"
	var what := {}
	var v := Vector2.ZERO
	var air := 0.0
	var air_speed := 0.0
	var t := 0.0
	var come := -1.0             # 주인공에게 날아오기 시작하는 때. 음수면 바닥에 있습니다
	var paid := false            # 이미 가방에 들어갔고 그림만 날아오는지
	var _fast := 0.0
	var _bounced := 0
	var _turn := randf() * 4.0

	static func picture(name_: String) -> Texture2D:
		if not _pictures.has(name_):
			_pictures[name_] = load("res://assets/props/loot_%s.png" % name_)
		return _pictures[name_]

	func move(dt: float, world: Fight) -> void:
		t += dt
		if come >= 0.0 and t >= come:
			return
		position = world.settle(position + v * dt)
		v *= exp(-3.2 * dt)
		if air > 0.0 or air_speed > 0.0:
			_turn += dt * SPIN
			air_speed -= GRAVITY * dt
			air += air_speed * dt
			if air <= 0.0:
				air = 0.0
				_bounced += 1
				if _bounced == 1 and kind != "berry":
					Sound.play("coin" if kind == "coin" else "sack_drop", -14.0 if kind == "coin" else -4.0, 0.2)
				air_speed = -air_speed * 0.42 if _bounced < 3 else 0.0
				v *= 0.55
				if air_speed < 40.0:
					air_speed = 0.0
		queue_redraw()

	## 주인공에게 빨려 갑니다. 닿았으면 true.
	func fly(dt: float, to: Vector2) -> bool:
		_fast = minf(_fast + 2600.0 * dt, 1500.0)
		_turn += dt * SPIN * 1.6
		position = position.move_toward(to, _fast * dt)
		air = move_toward(air, 56.0, 260.0 * dt)
		queue_redraw()
		return position.distance_to(to) < 12.0

	func _draw() -> void:
		var small := clampf(1.0 - air / 200.0, 0.4, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, (16.0 if kind == "sack" else 7.0) * small, Color(0.02, 0.01, 0.04, 0.38 * small))
		draw_set_transform(Vector2.ZERO)
		var art := picture(kind)
		var side := art.get_height()
		var count := int(art.get_width() / float(side))
		var frame := int(_turn) % count if (air > 0.0 or come >= 0.0) else 0
		if count > 1 and air <= 0.0 and come < 0.0:      # 바닥에 누운 동전은 이따금 반짝입니다
			frame = 0 if fposmod(t + _turn, 1.7) > 0.24 else int(fposmod(t + _turn, 1.7) / 0.06) % count
		draw_texture_rect_region(art, Rect2(Vector2(-side * 0.5, -side - air + 3.0).round(), Vector2(side, side)), Rect2(frame * side, 0, side, side))
