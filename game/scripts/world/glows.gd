class_name Glows
extends Node2D
## 둘레를 비추는 빛을, 빛마다 그 네모만큼만 그립니다(assets/shaders/glow.gdshader). 이미 그려진 화면을 읽어 엔진의 빛과 같은 셈으로 밝히므로 보이는 것은 거의 같습니다.
##
## 엔진의 빛(PointLight2D)은 작아도, 닿는 물건이 저마다 통째로 그 빛을 셈합니다. 땅과 안개와 햇살처럼 온 화면을 덮는 겹은 빛 하나에 한 장에 1.5ms 쯤을 더 씁니다. 그래서 2880x1800 창에서는 대검의 빛 하나로도 3~5ms, 햇살 여섯이 드는 거미의 숲은 9ms 가 느렸습니다(2026-12-31, tests/pace.gd).
##
## 쓰는 방법: world.glows.lamp(너비, 세기, 빛깔) 이 Flame.light 와 같은 엔진의 빛을 돌려줍니다. 제자리에 붙이고 세기와 빛깔과 자리를 예전처럼 바꾸면 됩니다. 다만 아무 물건에도 닿지 않게 해 두었고, 비추는 것은 이 노드가 합니다.
## 맵을 닫을 때까지 남는 빛에만 씁니다(만들어 둔 빛을 세어 두므로).
##
## 엔진의 빛 그대로 두는 것(Flame.light 로 만듭니다):
##   굴(맵 json 의 lit). lamp() 로 만들어도 굴에서는 엔진의 빛입니다. 어둡게 물든 화면을 여러 빛이 크게 밝히는 곳이라, 이미 그린 화면을 밝히면 빛깔의 결이 거칠어집니다. 덮는 겹이 적어 지금도 13~14ms 입니다.
##   모닥불과 화덕과 벽난로. 불꽃과 둘레에 번지는 빛이 사람의 층에 그려져 있어, 조각으로 비추면 그것까지 다시 밝아집니다.

const PATCHES := true      # false 로 고치면 모두 예전처럼 엔진의 빛입니다

var world: Fight
var _lamps: Array[PointLight2D] = []


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material = ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/glow.gdshader")


func lamp(wide: float, power: float, color: Color) -> PointLight2D:
	var out := Flame.light(wide, power, color)
	if PATCHES and not world._data.get("lit", false):
		out.range_item_cull_mask = 0
		_lamps.append(out)
	return out


## 여기서 비추는 빛 가운데 지금 켜져 있는 것.
func burning() -> Array:
	return _lamps.filter(func(one: PointLight2D) -> bool: return one.enabled and one.energy > 0.0 and one.is_visible_in_tree())


func _process(_dt: float) -> void:
	if not _lamps.is_empty():
		queue_redraw()


func _draw() -> void:
	var seen := world.shown()
	var sky := world.sky.color
	(material as ShaderMaterial).set_shader_parameter("sky", Vector3(maxf(sky.r, 0.05), maxf(sky.g, 0.05), maxf(sky.b, 0.05)))
	var home := get_global_transform().affine_inverse()
	for one: PointLight2D in burning():
		var size := one.texture.get_size()
		var at := home * one.global_transform
		if not (at * Rect2(-size * 0.5, size)).intersects(seen):
			continue
		draw_set_transform_matrix(at)
		draw_texture(one.texture, -size * 0.5, Color(one.color.r * one.energy, one.color.g * one.energy, one.color.b * one.energy))
