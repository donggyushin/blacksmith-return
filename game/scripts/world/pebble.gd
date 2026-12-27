class_name Pebble
extends Arrow
## 고블린이 새총으로 쏜 돌멩이. 값은 Rules.GOBLIN_SLING 에 있습니다. 도트에 맞춰 네모로 그립니다.

const TALL := 54.0
var _spin := 0.0


func _ready() -> void:
	speed = Rules.GOBLIN_SLING.stone_speed
	damage = Rules.GOBLIN_SLING.damage


func _process(delta: float) -> void:
	_spin += delta
	queue_redraw()


func hit(world: Fight, hurt: bool) -> void:
	world.chips(position + Vector2(0, -TALL), 5, 0.6, way)
	Sound.play("pebble_hit", -3.0 if hurt else -9.0, 0.1)
	if hurt and is_instance_valid(by) and by is Goblin:
		(by as Goblin).scored()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 8.0, Color(0.02, 0.01, 0.04, 0.32))
	draw_set_transform(Vector2(0, -TALL))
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
