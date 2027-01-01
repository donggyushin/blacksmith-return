class_name LongShade
extends Node2D
## 해가 낮을 때 사람들의 그림자가 눈밭에 길게 눕습니다. 사람마다 지금 그리고 있는 장을 그대로 눕혀 그려서, 걷거나 돌아서는 것이 그림자에서도 보입니다.
## 눕는 쪽과 빛깔은 땅의 그림에 구워 둔 나무와 바위의 그늘과 같습니다(tools/art/first_snow.py 의 CAST, DIM). 해가 기운 뒤라 그보다 조금 더 깁니다.

const LAID := Transform2D(Vector2(1.0, 0.0), Vector2(-1.25, -0.355), Vector2.ZERO)      # 그림의 오른쪽으로 1px 와 아래로 1px 가 땅에서 가는 거리
const DIM := Color(0.765, 0.800, 0.945)
const ON_GROUND := preload("res://assets/shaders/long_shade.gdshader")

var world: Fight
## 그림자의 진하기 0~1. 0 이면 그리지 않습니다.
var much := 0.0:
	set(to):
		if to > 0.0 or much > 0.0:
			queue_redraw()
		much = to


func setup(world_: Fight) -> void:
	world = world_
	material = ShaderMaterial.new()
	material.shader = ON_GROUND
	world.add_child(self)
	world.move_child(self, world.people_layer().get_index())


func _draw() -> void:
	if much <= 0.0:
		return
	var people: Array = [world.hero]
	people.append_array(world.party.mates)
	people.append_array(world.town.folk.values())
	for one: Node2D in people:
		var sprite: Sprite2D = one.figure._sprite
		if not one.visible or not one.figure.visible or not sprite.region_enabled:
			continue
		var cell := sprite.region_rect
		draw_set_transform_matrix(Transform2D(LAID.x, LAID.y, one.position + LAID.basis_xform(one.figure.position)))      # 뛰어오르면 발에서 떨어집니다
		draw_texture_rect_region(sprite.texture, Rect2(sprite.offset * sprite.scale, cell.size * sprite.scale * Vector2(-1.0 if sprite.flip_h else 1.0, 1.0)), cell, Color(DIM, much * one.modulate.a))
