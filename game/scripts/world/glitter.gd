class_name Glitter
extends MultiMeshInstance2D
## 눈밭이 낮은 햇살에 반짝이는 빛(breeze.gd 의 glitter). 눈 위의 여기저기에서 작은 빛이 번쩍였다 사라지고, 떠 있는 눈가루가 볕을 받아 깜박입니다.
## 늘 켜 두는 것이 아닙니다. 마지막 판의 눈이 쏟아지고 난 뒤, 구름이 갈라지며 햇살이 드는 그 순간에 이야기가 켭니다.
## 자리는 셰이더(assets/shaders/glitter.gdshader)가 셈하고 한 번에 그립니다.

const MANY := 1700
const TILE := Vector2(2100, 1300)        # 카메라가 가장 멀 때의 화면(1920x1080)보다 넓어야 합니다
const SHADER := preload("res://assets/shaders/glitter.gdshader")

var _t := 0.0


## map 은 맵의 크기, ground 는 땅의 그림입니다.
func _init(map: Vector2, ground: Texture2D) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_custom_data = true
	multimesh.mesh = Flurry.square()
	multimesh.instance_count = MANY
	var dice := RandomNumberGenerator.new()
	dice.seed = 43
	for i in MANY:
		multimesh.set_instance_transform_2d(i, Transform2D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("tile", TILE)
	material.set_shader_parameter("size", map)
	material.set_shader_parameter("ground", ground)
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-1e5, -1e5, 2e5, 2e5))
	visible = false


func step(dt: float, much: float, seen: Rect2) -> void:
	_t += dt
	visible = much > 0.0
	if visible:
		material.set_shader_parameter("t", _t)
		material.set_shader_parameter("much", much)
		material.set_shader_parameter("from", seen.position)
