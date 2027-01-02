class_name Closeup
extends Control
## 살펴보는 물건의 한 군데를 크게 보이는 둥근 그림(쇠붙이에 찍힌 작은 망치 표시). 맵 위의 물건에서는 너무 작아 보이지 않는 것에만 씁니다.
## 마을의 표(town.gd)에서는 {"mark": "well"} 로 띄우고 {"mark": ""} 로 거둡니다. 그림은 assets/ui/mark_<이름>.png(200px)이고, 아직 없으면 아무것도 뜨지 않습니다.

const ART := "res://assets/ui/mark_%s.png"
const AT := Vector2(1062, 214)      # 화면에서 그림의 가운데
const POP := 0.24
const RING := Color("c9995a")
const DARK := Color("2a1a12")

var _art: Texture2D
var _on := false
var _open := 0.0
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func look(id: String) -> void:
	_on = id != "" and ResourceLoader.exists(ART % id)
	if _on:
		_art = load(ART % id)
		_open = 0.0
		_t = 0.0


## 떠 있는 채로 그림만 바꿉니다(기우는 꿀물, 감기는 눈). 새로 튀어나오거나 반짝이지 않습니다.
func turn(id: String) -> void:
	_art = load(ART % id)
	queue_redraw()


## 바로 사라집니다.
func clear() -> void:
	_on = false
	_open = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if not _on and _open <= 0.0:
		return
	_t += delta
	_open = move_toward(_open, 1.0 if _on else 0.0, delta / POP)
	queue_redraw()


func _draw() -> void:
	if _open <= 0.0:
		return
	var grow := 1.0 - pow(1.0 - _open, 3.0) + (0.12 * sin(_open * PI) if _on else 0.0)
	draw_set_transform(AT, 0.0, Vector2.ONE * grow)
	var half := _art.get_size() * 0.5
	draw_circle(Vector2(4, 7), half.x + 8.0, Color(0, 0, 0, 0.35))
	draw_circle(Vector2.ZERO, half.x + 8.0, DARK)
	draw_circle(Vector2.ZERO, half.x + 5.0, RING)
	draw_circle(Vector2.ZERO, half.x + 1.0, DARK)
	draw_texture(_art, -half)
	var x := _t / 0.7      # 처음 한 번 반짝입니다
	if x > 0.3 and x < 1.3:
		var big := roundf(24.0 * sin((x - 0.3) * PI))
		draw_rect(Rect2(-big, -2, big * 2.0, 4), Color(1.0, 0.95, 0.8, 0.9))
		draw_rect(Rect2(-2, -big, 4, big * 2.0), Color(1.0, 0.95, 0.8, 0.9))
	draw_set_transform(Vector2.ZERO)
