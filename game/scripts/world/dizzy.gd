class_name Dizzy
extends Node2D
## 손목을 맞아 휘청이는 적의 머리 위를 도는 별 세 개. 지금 베면 무기를 놓친다는 표시입니다. 남은 시간이 적으면 깜빡입니다.
## 도트에 맞춰 2px 칸으로 그립니다.

const STARS := 3
const WIDE := 27.0
const LOW := 7.0
const LAST := 0.6        # 남은 시간이 이보다 적으면 깜빡입니다

var _left := 0.0
var _t := 0.0


func _init() -> void:
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED      # 어두운 곳에서도 보입니다
	visible = false


## 머리 끝의 높이 head 위에서 left 초 더 돕니다. 0 이하면 사라집니다.
func follow(head: float, left: float, dt: float) -> void:
	visible = left > 0.0
	_left = left
	_t += dt
	position = Vector2(0, -head + 14.0)
	if visible:
		queue_redraw()


func _draw() -> void:
	if _left < LAST and fmod(_left, 0.16) < 0.06:
		return
	for i in STARS:
		var angle := _t * 5.2 + TAU * i / STARS
		var at := (Vector2(cos(angle) * WIDE, sin(angle) * LOW) / 2.0).round() * 2.0
		var near := sin(angle) > -0.2      # 머리 뒤로 돌아간 별은 작고 어둡습니다
		var arm := 6.0 if near else 4.0
		var gold := Color("ffd65a") if near else Color("c98f34")
		for line: Rect2 in [Rect2(-arm, -2, arm * 2.0, 4), Rect2(-2, -arm, 4, arm * 2.0)]:
			draw_rect(Rect2(line.position + at - Vector2(2, 2), line.size + Vector2(4, 4)), Color(0.16, 0.09, 0.04, 0.9))
		for line: Rect2 in [Rect2(-arm, -2, arm * 2.0, 4), Rect2(-2, -arm, 4, arm * 2.0)]:
			draw_rect(Rect2(line.position + at, line.size), gold)
		if near:
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color("fff6cf"))
