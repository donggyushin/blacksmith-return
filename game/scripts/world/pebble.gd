class_name Pebble
extends Arrow
## 고블린이 새총으로 쏜 돌멩이. 값은 Rules.GOBLIN_SLING 에 있습니다. 도트에 맞춰 네모로 그립니다.

const TALL := 54.0
## 끼어든 고블린의 돌멩이 한 장(한 칸이 2px). 구를 때마다 90도씩 돌립니다. o 는 테두리, + 는 밝은 면, - 는 그늘
const SHAPE := [
	"..oooooo..",
	".o##++##o.",
	"o##++++##o",
	"o#+++++##o",
	"o#++++###o",
	"o##++###-o",
	"o#######-o",
	"o-####---o",
	".o------o.",
	"..oooooo..",
]
const PAINT := {"o": Color("1f1826"), "#": Color("b3abba"), "+": Color("f6f2f8"), "-": Color("756c80")}
const TAIL := 12             # 그 자취의 토막 수
var _spin := 0.0
var _back := false           # 주인공이 쳐 내서, 쏜 고블린에게 되돌아가는 중인지


func _ready() -> void:
	speed = Rules.GOBLIN_GUEST.stone if _stray() else Rules.GOBLIN_SLING.stone_speed
	damage = Rules.GOBLIN_SLING.damage


func _process(delta: float) -> void:
	_spin += delta
	queue_redraw()


## 늑대와의 싸움에 끼어든 고블린의 돌멩이인지.
func _stray() -> bool:
	return is_instance_valid(by) and by is Goblin and (by as Goblin).guest


## 휘두르는 칼이 닿으면 튕겨서, 쏜 고블린에게 곧장 되돌아갑니다. 벤 순간의 앞뒤로 조금씩 봐줍니다(Rules.GOBLIN_GUEST.swat).
func turned(world: Fight) -> bool:
	var hero := world.hero
	if _back or hero.state != "attack" or not _stray():
		return false
	var blow: Dictionary = hero.blows[hero.stage]
	if hero.t < float(blow.hit) - float(Rules.GOBLIN_GUEST.swat[0]) or hero.t > float(blow.hit) + float(Rules.GOBLIN_GUEST.swat[1]) or not Rules.in_arc(hero.position, hero.facing, position, 12.0, blow.reach, blow.arc):
		return false
	_back = true
	world.coach.did("bat")
	way = (by.position - position).normalized()
	speed *= float(Rules.GOBLIN_GUEST.back)
	over = INF
	world.sparks(position + Vector2(0, -TALL), way, 20, 1.2)
	world.sparks(position + Vector2(0, -TALL), -way, 8, 0.7)
	world.freeze(0.07)
	world.shake(4.0)
	Sound.play("anvil_tap", -3.0, 0.08)
	Sound.play("stone_hit", -4.0, 0.1)
	return true


## 길에 선 늑대도 맞습니다. 늑대는 하던 것을 놓치고, 쏜 고블린은 놀랍니다. 뛰어오른 늑대의 밑으로는 지나갑니다. 되돌아간 것은 쏜 고블린이 맞습니다.
func bumps(world: Fight) -> bool:
	if _back:
		if is_instance_valid(by) and (by.position - position).dot(way) > 16.0:
			return false
		if is_instance_valid(by) and by.alive():
			(by as Goblin).served(way)
		return true
	if over > 0.0 or not _stray():
		return false
	for foe in world.foes:
		if foe is Wolf and foe.can_be_hit() and not foe.overhead() and Rules.span(foe.position - position) < foe.radius + 8.0:
			(foe as Wolf).pelt(way)
			(by as Goblin).missed()
			return true
	return false


func spent(world: Fight) -> bool:
	return _back or (_stray() and not world.fighting)


func hit(world: Fight, hurt: bool) -> void:
	if hurt and _stray():      # 휘청이는 틈에 늑대가 덮칠 수 있습니다
		world.hero.safe = minf(world.hero.safe, Rules.GOBLIN_GUEST.mercy)
		world.party.pelted()
	world.chips(position + Vector2(0, -TALL), 5, 0.6, way)
	Sound.play("pebble_hit", -3.0 if hurt else -9.0, 0.1)
	if hurt and is_instance_valid(by) and by is Goblin:
		(by as Goblin).scored()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 8.0, Color(0.02, 0.01, 0.04, 0.32))
	draw_set_transform(Vector2(0, -TALL))
	if _stray():
		_draw_clear()
		return
	for i in 5:      # 지나온 자취
		var at := (-way * (12.0 + 11.0 * i) / 2.0).round() * 2.0
		draw_rect(Rect2(at - Vector2.ONE * 2.0, Vector2.ONE * (6.0 if i < 2 else 4.0)), Color(1.0, 0.98, 0.9, 0.42 - 0.08 * i))
	# 구르는 돌: 네 장을 돌려 가며 밝은 면이 옮겨 갑니다
	draw_rect(Rect2(-8, -6, 16, 12), Color("2c2733"))
	draw_rect(Rect2(-6, -8, 12, 16), Color("2c2733"))
	draw_rect(Rect2(-6, -6, 12, 12), Color("8f8796"))
	var lit: Vector2 = [Vector2(-4, -4), Vector2(0, -4), Vector2(0, 0), Vector2(-4, 0)][int(_spin * 18.0) % 4]
	draw_rect(Rect2(lit, Vector2(4, 4)), Color("d8d2dc"))
	draw_rect(Rect2(-lit - Vector2(2, 2), Vector2(4, 4)), Color("6a6273"))


## 붉은 숲에서도 눈에 띄게, 크고 밝은 돌과 긴 자취로 그립니다. 되돌아가는 것은 자취가 금빛입니다.
func _draw_clear() -> void:
	var tint := Color(1.0, 0.82, 0.36) if _back else Color(1.0, 0.98, 0.92)
	for i in TAIL:
		var size := maxf(2.0, roundf(6.0 - i * 0.45) * 2.0)
		var at := (-way * (14.0 + 9.0 * i) / 2.0).round() * 2.0
		draw_rect(Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), Color(tint, 0.62 * (1.0 - float(i) / TAIL)))
	var turn := int(_spin * 16.0) % 4
	var last := SHAPE.size() - 1
	for y in SHAPE.size():
		for x in SHAPE.size():
			var from: Vector2i = [Vector2i(x, y), Vector2i(y, last - x), Vector2i(last - x, last - y), Vector2i(last - y, x)][turn]
			var dot: String = SHAPE[from.y][from.x]
			if dot != ".":
				draw_rect(Rect2(Vector2(x, y) * 2.0 - Vector2.ONE * SHAPE.size(), Vector2(2, 2)), PAINT[dot])
