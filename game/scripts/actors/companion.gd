class_name Companion
extends Node2D
## 주인공과 함께 다니는 동행(리드). 아직 서 있는 그림 한 장뿐이고, 연출이 자리를 옮깁니다.
## 그림은 인물 시트와 같은 규칙입니다(assets/characters/<이름>/idle.png, 칸 256, 발 (128,200)). tools/art/reed_sheet.py 가 만듭니다.

var figure := Figure.new()


func setup(who: String) -> void:
	add_child(figure)
	figure.setup(who, false)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 28.0, Color(0.03, 0.02, 0.05, 0.38))
