class_name Pickup
extends Node2D
## 땅에 놓인 아이템. 가까이 가면 줍습니다. position 은 땅에 닿는 점입니다.
## 이름이 "" 이면 그림 없이 반짝임만 보입니다(뒤져서 찾을 것이 있는 자리. finds.gd).

const NEAR := 44.0

var id := ""
var _clock := 0.0
var _icon := Sprite2D.new()


func setup(id_: String, at: Vector2) -> void:
	id = id_
	position = at
	_clock = at.x
	if id == "pack":      # 주인공의 가방. 아이템이 아니라 땅에 놓인 물건이라 떠 있지 않습니다
		_icon.texture = load("res://assets/props/pack.png")
		_icon.offset = Vector2(0, -_icon.texture.get_height() * 0.5 + 5.0)
	elif id != "":
		_icon.texture = Items.icon(id)
	add_child(_icon)


func _process(delta: float) -> void:
	_clock += delta
	if id not in ["pack", ""]:
		_icon.position = Vector2(0, roundf(-24.0 + 3.0 * sin(_clock * 2.6)))
	queue_redraw()


func _draw() -> void:
	if id in ["pack", ""]:
		_twinkle()
		return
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


## 주울 수 있다는 것을 알리는 옅은 빛과 반짝임. 그림 위에 겹쳐 그립니다.
func _twinkle() -> void:
	if id != "":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 26.0, Color(0.02, 0.01, 0.04, 0.4))
	draw_set_transform(Vector2(0, -20))
	var beat := 0.5 + 0.5 * sin(_clock * 2.6)
	for i in 4:
		draw_circle(Vector2.ZERO, 20.0 + i * 7.0 + 3.0 * beat, Color(1.0, 0.8, 0.5, 0.035))
	for i in 4:
		var rise := fposmod(_clock * 0.5 + i / 4.0, 1.0)
		var at := Vector2(20.0 * sin(_clock * 1.3 + i * 1.9), 12.0 - 50.0 * rise)
		draw_rect(Rect2(at.round(), Vector2(2, 2)), Color(1.0, 0.9, 0.66, 0.9 * sin(rise * PI)))
