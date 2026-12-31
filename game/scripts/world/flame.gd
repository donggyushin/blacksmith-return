class_name Flame
extends Sprite2D
## 셰이더로 그리는 불 한 겹. 불벽(wall)과 불기둥(column)을 만듭니다. 자리는 불의 밑동이고, 사람과 앞뒤로 정렬됩니다.
## 함께 쓰는 잡음 그림과 셰이더 사각형(sheet)도 여기서 만듭니다.

const WALL := preload("res://assets/shaders/fire_wall.gdshader")
const BASE := 40.0

static var _noise: Texture2D
static var _white: Texture2D

## 셰이더에 넘기는 값. 끝 장면이 tween 으로 움직입니다.
var power := 0.0:
	set(value):
		power = value
		_put("power", value)
var reach := 0.0:
	set(value):
		reach = value
		_put("reach", value)
var part := 0.0:
	set(value):
		part = value
		_put("part", value)
var k := 0.0:
	set(value):
		k = value
		_put("k", value)
var cool := 0.0:
	set(value):
		cool = value
		_put("cool", value)
var run := 0.0:
	set(value):
		run = value
		_put("run", value)
var glow := 1.0:
	set(value):
		glow = value
		_put("glow", value)

## 0 보다 크면 빛의 세기(strength)를 이만큼 일렁이게 합니다.
var flicker := 0.0

## 불과 같은 시계로 일렁이는 빛. 바닥, 벽, 사람을 함께 비춥니다.
var lamp: PointLight2D
var lamp_power := 1.0

var _clock := randf() * 20.0

static var _pool: GradientTexture2D


## 끊김 없이 이어지는 잡음. 처음 한 번만 만듭니다.
static func noise() -> Texture2D:
	if _noise == null:
		var source := FastNoiseLite.new()
		source.seed = 11
		source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		source.frequency = 0.016
		source.fractal_octaves = 3
		_noise = ImageTexture.create_from_image(source.get_seamless_image(256, 256))
	return _noise


## 셰이더로 칠하는 사각형 하나. 왼쪽 위가 corner 입니다.
static func sheet(shader: Shader, area: Vector2, corner: Vector2) -> Flame:
	if _white == null:
		var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(image)
	var out := Flame.new()
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("noise", noise())
	mat.set_shader_parameter("size", area)
	out.texture = _white
	out.centered = false
	out.scale = area
	out.offset = corner / area
	out.material = mat
	return out


static func wall(at: Vector2, wide: float, tall: float, deep: float) -> Flame:
	var area := Vector2(wide, tall * 2.6 + BASE)
	var out := sheet(WALL, area, Vector2(-area.x * 0.5, BASE - area.y))
	out.position = at
	out._put("tall", tall)
	out._put("deep", deep)
	out._put("seed", deep * 3.7)
	return out


static func column(at: Vector2, half_width: float, tall: float) -> Flame:
	var area := Vector2(half_width * 6.0, tall * 2.4 + BASE)
	var out := sheet(WALL, area, Vector2(-area.x * 0.5, BASE - area.y))
	out.position = at
	out._put("tall", tall)
	out._put("half_width", half_width)
	out._put("seed", randf() * 9.0)
	return out


## 비스듬한 바닥에 맞게 납작한 빛. wide 는 화면에서의 폭입니다.
## 굴이 아닌 맵에서 둘레를 비추는 빛은 이것 말고 world.glows.lamp 로 만듭니다(까닭은 glows.gd).
static func light(wide: float, power_: float, color: Color) -> PointLight2D:
	if _pool == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.18, 0.42, 0.70, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color(0.80, 0.80, 0.80), Color(0.36, 0.36, 0.36), Color(0.09, 0.09, 0.09), Color.BLACK])
		_pool = GradientTexture2D.new()
		_pool.gradient = fade
		_pool.width = 256
		_pool.height = 256
		_pool.fill = GradientTexture2D.FILL_RADIAL
		_pool.fill_from = Vector2(0.5, 0.5)
		_pool.fill_to = Vector2(1.0, 0.5)
	var out := PointLight2D.new()
	out.texture = _pool
	out.scale = Vector2(wide, wide * Rules.SQUASH) / 256.0
	out.energy = power_
	out.color = color
	return out


func _put(id: String, value: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(id, value)


func _process(delta: float) -> void:
	_clock += delta
	_put("clock", _clock)
	if lamp:
		lamp.energy = lamp_power * (1.0 + 0.055 * sin(_clock * 5.3) + 0.03 * sin(_clock * 13.0) + 0.02 * sin(_clock * 29.0))
	if flicker > 0.0:
		_put("strength", 1.0 + flicker * (sin(_clock * 9.0) + 0.6 * sin(_clock * 23.0)))
