class_name Pickup
extends Node2D
## 땅에 놓인 아이템. 가까이 가면 줍습니다. position 은 땅에 닿는 점입니다.

const NEAR := 44.0

var id := ""
var _clock := 0.0
var _icon := Sprite2D.new()


func setup(id_: String, at: Vector2) -> void:
	id = id_
	position = at
	_clock = at.x
	_icon.texture = Items.icon(id)
	add_child(_icon)


func _process(delta: float) -> void:
	_clock += delta
	_icon.position = Vector2(0, roundf(-24.0 + 3.0 * sin(_clock * 2.6)))
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 15.0, Color(0.02, 0.01, 0.04, 0.42))
	# 멀리서도 보이게 붉은 빛이 번집니다
	draw_set_transform(Vector2(0, -22))
	var beat := 0.5 + 0.5 * sin(_clock * 2.6)
	for i in 5:
		draw_circle(Vector2.ZERO, 14.0 + i * 6.0 + 3.0 * beat, Color(1.0, 0.42, 0.30, 0.055))
	for i in 3:
		var rise := fposmod(_clock * 0.55 + i / 3.0, 1.0)
		var at := Vector2(10.0 * sin(_clock * 1.7 + i * 2.1), 14.0 - 44.0 * rise)
		draw_rect(Rect2(at.round(), Vector2(2, 2)), Color(1.0, 0.82, 0.6, 0.9 * (1.0 - rise)))
