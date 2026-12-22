class_name Ground
extends Node2D
## 바닥. assets/map/map.png 가 있으면 그것을, 없으면 걸을 수 있는 자리를 칠한 임시 바닥을 그립니다.

const PICTURE := "res://assets/map/map.png"

var world: Fight
var _picture: Texture2D


func _ready() -> void:
	if ResourceLoader.exists(PICTURE):
		_picture = load(PICTURE)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/dusk_ground.gdshader")
	material = mat


func _draw() -> void:
	if _picture:
		draw_texture_rect(_picture, Rect2(Vector2.ZERO, world.map_size), false)
		return
	draw_rect(Rect2(Vector2.ZERO, world.map_size), Color("2c3a2c"))
	for id: String in world.zones:
		var color := Color("8a7a58") if id == "yard" else Color("6f7d4e")
		draw_colored_polygon(world.zones[id], color)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 500:
		var at := Vector2(rng.randf() * world.map_size.x, rng.randf() * world.map_size.y)
		draw_circle(at, rng.randf_range(2, 7), Color(0, 0, 0, 0.07))
