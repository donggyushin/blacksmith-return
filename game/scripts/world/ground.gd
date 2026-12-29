class_name Ground
extends Node2D
## 바닥. 맵 json 의 picture 가 있으면 그것을, 없으면 걸을 수 있는 자리를 칠한 임시 바닥을 그립니다.
## json 에 turf(풀이 난 자리를 희게 칠한 그림)가 있으면 풀밭에 바람의 결이 지나가고(assets/shaders/meadow.gdshader), 그 위에 선 풀과 꽃도 같은 결에 눕습니다(sway.gdshader).

const SWAY := {"tall": 11.0, "flower": 4.0, "fern": 3.0, "herb": 5.0, "frost": 4.0}      # 바람에 눕는 물건(이름의 앞부분)과, 맨 위가 눕는 만큼(px)

var world: Fight
var picture := ""
## 한낮에 그린 그림이면 셰이더로 저녁처럼 바꿉니다.
var midday := false
var _picture: Texture2D


func _ready() -> void:
	if ResourceLoader.exists(picture):
		_picture = load(picture)
	if midday:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/dusk_ground.gdshader")
		material = mat
	elif world._data.has("turf"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/meadow.gdshader")
		mat.set_shader_parameter("turf", load("res://assets/map/%s" % world._data.turf))
		mat.set_shader_parameter("grain", _grain())
		material = mat
		_lean.call_deferred()


## 바람에 눕는 물건에 셰이더를 입힙니다. 같은 만큼 눕는 것끼리 하나를 함께 써서 한꺼번에 그려집니다.
func _lean() -> void:
	var made := {}
	for prop: Prop in world.props:
		var kin := prop.kind.get_slice("_", 0)
		if not SWAY.has(kin):
			continue
		if not made.has(kin):
			made[kin] = ShaderMaterial.new()
			made[kin].shader = preload("res://assets/shaders/sway.gdshader")
			made[kin].set_shader_parameter("bend", SWAY[kin])
			made[kin].set_shader_parameter("grain", (material as ShaderMaterial).get_shader_parameter("grain"))
		prop.wear(made[kin])


## 바람의 결을 이루는 무늬(wind.gdshaderinc). 점마다 밝기가 제멋대로인 256x256 의 그림입니다.
func _grain() -> Texture2D:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var dots := PackedInt32Array()
	dots.resize(64 * 256)      # 수 하나가 네 점
	for i in dots.size():
		dots[i] = dice.randi()
	return ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_L8, dots.to_byte_array()))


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
