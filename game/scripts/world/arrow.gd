class_name Arrow
extends Node2D
## 날아가는 화살. 자리는 바닥의 자리이고 그림만 가슴 높이로 올립니다. 돌멩이(pebble.gd)도 이것을 이어받습니다.

const PICTURE := "res://assets/characters/bow/arrow.png"
const HIGH := 62.0

var way := Vector2.RIGHT
var speed: float = Rules.ARCHER.arrow_speed
var damage: float = Rules.ARCHER.damage
var by: Bandit           # 쏜 적
var _picture: Texture2D


func _ready() -> void:
	if ResourceLoader.exists(PICTURE):
		_picture = load(PICTURE)


## 무엇에 맞았습니다. hurt 는 주인공을 맞혔는지입니다(아니면 벽이나 물건).
func hit(_world: Fight, _hurt: bool) -> void:
	pass


func _draw() -> void:
	draw_line(-way * 24.0, way * 24.0, Color(0, 0, 0, 0.25), 4.0)
	draw_set_transform(Vector2(0, -HIGH), way.angle())
	if _picture:
		draw_texture(_picture, -_picture.get_size() * 0.5)
	else:
		draw_line(Vector2(-28, 0), Vector2(24, 0), Color("4a3020"), 4.0)
		draw_colored_polygon(PackedVector2Array([Vector2(32, 0), Vector2(20, -6), Vector2(20, 6)]), Color("e8edf2"))
	draw_line(Vector2(-90, 0), Vector2(-28, 0), Color(1, 1, 1, 0.25), 3.0)
