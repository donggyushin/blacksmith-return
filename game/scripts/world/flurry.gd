class_name Flurry
extends MultiMeshInstance2D
## 하늘에서 내리는 눈(breeze.gd 의 kind "snow"). 크기가 다른 눈송이 세 겹이 비스듬히 내려와, 저마다 정해진 땅에 닿으면 잠깐 누웠다가 스러집니다. 그 앞으로 크고 흐린 눈송이 몇이 화면을 스치고, 이따금 바람이 불어 눈발이 함께 쏠립니다.
## 눈송이의 자리는 모두 셰이더(assets/shaders/flurry.gdshader)가 셈하고 한 번에 그리므로, 눈발이 굵어져도 느려지지 않습니다.

const MANY := 3000                       # 무늬 하나(TILE)에 든 눈송이. 걷는 동안의 화면에는 한창 내릴 때 천 개쯤 보입니다
const TILE := Vector2(2600, 1900)        # 카메라가 가장 멀 때의 화면(1920x1080)에, 높은 데서 내려오는 만큼을 더한 것보다 넓어야 합니다
const SHADER := preload("res://assets/shaders/flurry.gdshader")
const NIGHT := Color("8f9cd6")

var _t := 0.0


## 왼쪽 위가 (0, 0) 이고 한 변이 1 인 네모. 크기와 자리는 쓰는 쪽(셰이더나 조각마다의 Transform2D)이 정합니다.
static func square() -> ArrayMesh:
	var out := ArrayMesh.new()
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)])
	parts[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)])
	parts[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return out


## map 은 맵의 크기, ground 는 땅의 그림입니다.
func _init(map: Vector2, ground: Texture2D) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_custom_data = true
	multimesh.mesh = square()
	multimesh.instance_count = MANY
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	for i in MANY:
		multimesh.set_instance_transform_2d(i, Transform2D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("tile", TILE)
	material.set_shader_parameter("size", map)
	material.set_shader_parameter("ground", ground)
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-1e5, -1e5, 2e5, 2e5))      # 자리를 셰이더가 정해, 엔진은 어디에 보이는지 모릅니다


## much 는 내리는 정도 0~1, seen 은 지금 화면에 보이는 맵의 자리, night 는 밤이 된 정도입니다.
func step(dt: float, much: float, seen: Rect2, night := 0.0) -> void:
	_t += dt
	visible = much > 0.0
	if visible:
		material.set_shader_parameter("t", _t)
		material.set_shader_parameter("much", much)
		material.set_shader_parameter("from", seen.position)
		material.set_shader_parameter("tint", Color.WHITE.lerp(NIGHT, night))
