class_name Glows
extends Node2D
## 둘레를 비추는 빛을, 빛마다 그 네모만큼만 그립니다(assets/shaders/glow.gdshader). 이미 그려진 화면을 읽어 엔진의 빛과 같은 셈으로 밝히므로 보이는 것은 거의 같습니다.
##
## 엔진의 빛(PointLight2D)은 작아도, 닿는 물건이 저마다 통째로 그 빛을 셈합니다. 땅과 안개와 햇살처럼 온 화면을 덮는 겹은 빛 하나에 한 장에 1.5ms 쯤을 더 씁니다. 그래서 2880x1800 창에서는 대검의 빛 하나로도 3~5ms, 햇살 여섯이 드는 거미의 숲은 9ms 가 느렸습니다(2026-12-31, tests/pace.gd).
##
## 쓰는 방법: world.glows.lamp(너비, 세기, 빛깔) 이 Flame.light 와 같은 엔진의 빛을 돌려줍니다. 제자리에 붙이고 세기와 빛깔과 자리를 예전처럼 바꾸면 됩니다. 다만 아무 물건에도 닿지 않게 해 두었고, 비추는 것은 이 노드가 합니다.
## 맵을 닫을 때까지 남는 빛에만 씁니다(만들어 둔 빛을 세어 두므로).
## 둥근 등이 아닌 빛(해돋이에 바닥에 눕는 색유리의 빛, 온 들판을 쓸고 가는 햇빛. sunrise.gd)은 world.glows.also(그리는 함수) 로 더합니다. 그 함수는 받은 노드에 맵의 자리 그대로 빛의 빛깔로 그리면 됩니다.
##
## 엔진의 빛 그대로 두는 것:
##   굴(맵 json 의 lit)과, 늘 켜 둔 등(lamps)이 있는 여관. lamp() 로 만들어도 엔진의 빛입니다. 어둡게 물든 화면을 여러 빛이 겹쳐 크게 밝히는 곳이라, 이미 그린 화면을 밝히면 빛깔의 결이 거칠어집니다. 덮는 겹이 적어 지금도 느리지 않습니다.
##   모닥불(Flame.light 로 만듭니다). 불꽃의 둘레에 번지는 빛(_halo)이 사람의 층에 그려져 있어, 조각으로 비추면 그것까지 다시 밝아집니다.
## 밤에 엔진의 빛과 조각을 가까이 겹쳐 두지 않습니다. 엔진의 빛이 밝힌 자리를 스스로 빛나는 것으로 잘못 보아, 그 자리의 조각이 사라집니다.
##
## 화면을 읽는 다른 셰이더(아지랑이 heat_haze)를 이 빛이 켜지는 맵의 같은 층에 두지 않습니다. Godot 은 한 층에서 화면을 한 번만 떠서 함께 쓰므로, 먼저 읽은 쪽의 화면을 받게 됩니다. 굴과 옛 마당에서만 쓰는 지금은 겹치지 않습니다. CanvasLayer 가 다르면 괜찮습니다.
## 스스로 빛나고 빛을 받지 않는 것은 이 노드보다 위에 그립니다(반딧불이 breeze.over, 불티 effects). 절벽 너머의 풍경(vista)은 바로 위에 붙인 far() 가 비칠 만큼 미리 어둡게 해 두어 밝아지지 않습니다.

const PATCHES := true      # false 로 고치면 모두 예전처럼 엔진의 빛입니다

var world: Fight
var _lamps: Array[PointLight2D] = []
var _far: Node2D
var _more: Array[Callable] = []


func _init() -> void:
	_coat(self, preload("res://assets/shaders/glow.gdshader"))


static func _coat(on: Node2D, shader: Shader) -> void:
	on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	on.material = ShaderMaterial.new()
	on.material.shader = shader


## 먼 풍경의 바로 위에 붙이는 층(fight.gd).
func far() -> Node2D:
	_far = Node2D.new()
	_coat(_far, preload("res://assets/shaders/glow_far.gdshader"))
	_far.draw.connect(_paint.bind(_far))
	return _far


func lamp(wide: float, power: float, color: Color) -> PointLight2D:
	var out := Flame.light(wide, power, color)
	if PATCHES and not world._data.get("lit", false) and world._data.get("lamps", []).is_empty():
		out.range_item_cull_mask = 0
		_lamps.append(out)
	return out


## 둥근 등이 아닌 빛을 더합니다. paint(노드) 는 장마다 불리고, 비출 것이 없으면 아무것도 그리지 않으면 됩니다.
func also(paint: Callable) -> void:
	_more.append(paint)


## 여기서 비추는 빛 가운데 지금 켜져 있는 것.
func burning() -> Array:
	return _lamps.filter(func(one: PointLight2D) -> bool: return one.enabled and one.energy > 0.0 and one.is_visible_in_tree())


func _process(_dt: float) -> void:
	if _lamps.is_empty() and _more.is_empty():
		return
	queue_redraw()
	if _far:
		_far.queue_redraw()


func _draw() -> void:
	_paint(self)


func _paint(on: Node2D) -> void:
	var seen := world.shown()
	var sky := world.sky.color
	(on.material as ShaderMaterial).set_shader_parameter("sky", Vector3(maxf(sky.r, 0.05), maxf(sky.g, 0.05), maxf(sky.b, 0.05)))
	var home := on.get_global_transform().affine_inverse()
	for one: PointLight2D in burning():
		var size := one.texture.get_size()
		var at := home * one.global_transform
		if not (at * Rect2(-size * 0.5, size)).intersects(seen):
			continue
		on.draw_set_transform_matrix(at)
		on.draw_texture(one.texture, -size * 0.5, Color(one.color.r * one.energy, one.color.g * one.energy, one.color.b * one.energy))
	on.draw_set_transform_matrix(home)
	for paint in _more:
		paint.call(on)
