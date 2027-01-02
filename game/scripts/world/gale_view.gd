class_name GaleView
extends Node2D
## 숨 쉬는 바람의 모습(gale.gd 에 하나 딸림). 사람과 물건의 위, 화면 틀의 아래에 그립니다.
## 바람을 따라 달리는 눈발(gale.gdshader)과, 멀리부터 하얗게 지워지는 풍경(whiteout.gdshader)입니다. 날숨에는 줄이 되어 달리고, 들숨에는 거꾸로 빨려 가고, 잠잠할 때는 허공에 떠 있습니다.
## 바위의 몸과 바람 그늘 안에는 눈발을 그리지 않아, 숨을 자리가 글자나 표시 없이 눈발이 빈 모양으로 보입니다. 모양은 gale.gd 의 lees 가 준 것 그대로입니다.

const MANY := 3400                       # 무늬 하나(TILE)에 든 눈송이
const TILE := Vector2(2800, 2000)        # 가장 멀리서 본 화면(1920x1200)에 둘레(RIM)를 더한 것보다 넓어야 합니다
const RIM := Vector2(420, 320)
const NET := Vector2i(72, 44)            # 흰 안개를 셈하는 그물의 칸 수
const MOST := 12                         # 한꺼번에 비우는 모양의 수와, 하나의 변의 수(gale.gdshaderinc 와 같게)
const SIDES := 8
const FLEET := [1550.0, 760.0]           # 눈발의 빠르기(px/초): 날숨, 들숨
const DRIFT := 14.0                      # 잠잠할 때 떠가는 빠르기
## 때마다의 모습: 눈발의 짙기, 가장 흰 데의 짙기, 앞이 보이는 거리와 다 희어지는 거리, 발치를 기는 눈
const LOOKS := {
	"out": [1.0, 0.90, 330.0, 640.0, 0.62], "rest": [0.60, 0.42, 560.0, 1250.0, 0.10], "in": [0.85, 0.40, 620.0, 1300.0, 0.34], "hold": [0.60, 0.34, 640.0, 1350.0, 0.06],
}
const GUST := [1.0, 0.0, 600.0, 1400.0, 0.5]      # 부르는 바람(곰의 하품)
const STILL := [0.0, 0.0, 640.0, 1350.0, 0.0]
const WALL := [0.94, 130.0, 250.0]       # 바람이 닿지 않는 데(아래 길, 언덕 밑)에서 본 눈보라: 코앞까지 꽉 찬 하얀 벽입니다. 가장 흰 데의 짙기와 앞이 보이는 거리 둘
const PALE := Color("f3f7ff")
const DEEP := Color("bccbee")

var gale: Gale
var _fog := Node2D.new()
var _snow := MultiMeshInstance2D.new()
var _net: ArrayMesh
var _paints: Array[ShaderMaterial] = []
var _now: Array = STILL.duplicate()
var _run := 0.0
var _speed := 0.0
var _t := 0.0
var _seen := Rect2()
var _arc := Vector4(0, 1, -2, 0)
var _any := 0.0
var _inside := 0.0                       # 주인공이 눈보라 속에 들어와 있는 정도


func setup(gale_: Gale) -> void:
	gale = gale_
	var over: Texture2D
	if gale._map.has("over"):
		over = load("res://assets/map/%s" % gale._map.over)
	else:
		var white := Image.create(1, 1, false, Image.FORMAT_L8)
		white.fill(Color.WHITE)
		over = ImageTexture.create_from_image(white)
	_net = Mist.weave(NET)
	_fog.material = _paint(preload("res://assets/shaders/whiteout.gdshader"), over)
	_fog.material.set_shader_parameter("grain", preload("res://assets/map/mist_grain.png"))
	_fog.material.set_shader_parameter("pale", PALE)
	_fog.material.set_shader_parameter("deep", DEEP)
	_fog.draw.connect(_draw_fog)
	add_child(_fog)
	_snow.multimesh = MultiMesh.new()
	_snow.multimesh.transform_format = MultiMesh.TRANSFORM_2D
	_snow.multimesh.use_custom_data = true
	_snow.multimesh.mesh = Flurry.square()
	_snow.multimesh.instance_count = MANY
	var dice := RandomNumberGenerator.new()
	dice.seed = 57
	for i in MANY:
		_snow.multimesh.set_instance_transform_2d(i, Transform2D.IDENTITY)
		_snow.multimesh.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	_snow.material = _paint(preload("res://assets/shaders/gale.gdshader"), over)
	_snow.material.set_shader_parameter("tile", TILE)
	_snow.material.set_shader_parameter("rim", RIM)
	RenderingServer.canvas_item_set_custom_rect(_snow.get_canvas_item(), true, Rect2(-1e5, -1e5, 2e5, 2e5))      # 자리를 셰이더가 정해, 엔진은 어디에 보이는지 모릅니다
	add_child(_snow)


func _paint(shader: Shader, over: Texture2D) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader
	out.set_shader_parameter("gale_over", over)
	out.set_shader_parameter("gale_size", gale.world.map_size)
	_paints.append(out)
	return out


func step(dt: float) -> void:
	_t += dt
	_seen = gale.world.shown().grow(48.0)
	var gusting := not gale._gust.is_empty()
	var want: Array = GUST if gusting else LOOKS[gale.beat] if gale.breathing() else STILL
	var quick := 1.0 - exp(-(5.0 if want != STILL else 2.2) * dt)
	for i in want.size():
		_now[i] = lerpf(_now[i], want[i], quick)
	var fast: float = FLEET[0] * gale.power if gale.power > 0.0 else FLEET[1] * gale.power
	_speed = lerpf(_speed, fast + DRIFT * (1.0 - absf(gale.power)), 1.0 - exp(-12.0 * dt))
	_run += _speed * dt
	if gusting:
		_arc = Vector4(gale._gust.way.x, gale._gust.way.y, cos(deg_to_rad(gale._gust.arc) * 0.5) if gale._gust.arc < 360.0 else -2.0, 0.0)
		_any = 1.0
	elif gale.breathing() or _now[0] < 0.02:      # 부르던 바람이 그친 뒤에도, 다 스러질 때까지는 그 부채꼴 안에만 남습니다
		_arc = Vector4(0, 1, -2, 0)
		_any = 0.0
	_inside = lerpf(_inside, smoothstep(0.0, 0.6, gale.reach(gale.world.hero.position)), 1.0 - exp(-6.0 * dt))
	visible = _now[0] > 0.01
	if not visible:
		return
	_send_shapes()
	for paint in _paints:
		paint.set_shader_parameter("gale_from", gale.source)
		paint.set_shader_parameter("gale_arc", _arc)
		paint.set_shader_parameter("gale_any", _any)
		paint.set_shader_parameter("run", _run)
	_snow.material.set_shader_parameter("from", _seen.position)
	_snow.material.set_shader_parameter("speed", _speed)
	_snow.material.set_shader_parameter("much", _now[0])
	_snow.material.set_shader_parameter("shiver", gale.warning)
	_snow.material.set_shader_parameter("t", _t)
	_fog.material.set_shader_parameter("hero", gale.world.hero.position + Vector2(0, -50))
	var inside := maxf(_inside, _any)
	_fog.material.set_shader_parameter("veil", lerpf(WALL[0], _now[1], inside) if not gusting and gale.breathing() else _now[1])
	_fog.material.set_shader_parameter("view", Vector2(WALL[1], WALL[2]).lerp(Vector2(_now[2], _now[3]), inside))
	_fog.material.set_shader_parameter("low", _now[4])
	_fog.material.set_shader_parameter("within", _inside * (1.0 - _any))
	_fog.queue_redraw()


func _draw_fog() -> void:
	var one := _seen.size / Vector2(NET)
	var from := (_seen.position / one).floor() * one
	RenderingServer.canvas_item_set_custom_rect(_fog.get_canvas_item(), true, _seen)      # 그물만 그리는 마디는 엔진이 넓이를 새로 재지 않습니다(mist.gd)
	_fog.draw_mesh(_net, null, Transform2D(0.0, _seen.size + one, 0.0, from))


## 눈발을 비울 모양들을 셰이더에 보냅니다: 버티는 토비의 뒤, 그리고 가까운 바위의 몸과 그 뒤.
func _send_shapes() -> void:
	var rounds := PackedVector4Array()
	var sides := PackedVector3Array()
	var middle := gale.world.hero.position
	var list := gale.lees(middle, 1700.0)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.at as Vector2).distance_squared_to(middle) < (b.at as Vector2).distance_squared_to(middle))
	for lee: Dictionary in list:
		if rounds.size() >= MOST - 1:
			break
		_add(rounds, sides, _behind(lee), lee.much)
		if lee.prop:
			_add(rounds, sides, _body(lee.prop), 1.0)
	var count := rounds.size()
	rounds.resize(MOST)
	sides.resize(MOST * SIDES)
	for paint in _paints:
		paint.set_shader_parameter("gale_count", count)
		paint.set_shader_parameter("gale_round", rounds)
		paint.set_shader_parameter("gale_side", sides)


## 바람 그늘이 화면에서 비우는 점들: 바닥의 세모와, 그것을 사람의 키만큼 들어 올린 것. 끝으로 갈수록 낮아져 뾰족하게 스러집니다.
static func _behind(lee: Dictionary) -> PackedVector2Array:
	var way: Vector2 = lee.way
	var side := Vector2(-way.y, way.x)
	var out := PackedVector2Array()
	for row: Array in [[0.0, 1.0, lee.tall[0]], [0.62, 0.55, lee.tall[1]], [1.0, 0.0, 16.0]]:
		for turn: float in [-1.0, 1.0]:
			var at: Vector2 = lee.at + Rules.screen(way * lerpf(lee.near, lee.far, row[0]) + side * lerpf(lee.tip, lee.wide, row[1]) * turn)
			out.append(at)
			out.append(at - Vector2(0, row[2]))
	return out


## 바위의 몸.
static func _body(rock: Prop) -> PackedVector2Array:
	var box := rock.frame()      # 그림은 발의 자리보다 아래로도 조금 내려옵니다
	var out := PackedVector2Array()
	for spot: Array in [[0.03, 0.96], [0.08, 0.28], [0.26, 0.02], [0.74, 0.02], [0.92, 0.28], [0.97, 0.96], [0.80, 1.0], [0.20, 1.0]]:
		out.append(box.position + box.size * Vector2(spot[0], spot[1]))
	return out


func _add(rounds: PackedVector4Array, sides: PackedVector3Array, points: PackedVector2Array, much: float) -> void:
	var hull := Geometry2D.convex_hull(points)      # 첫 점과 끝 점이 같습니다
	var box := Rect2(hull[0], Vector2.ZERO)
	for point in hull:
		box = box.expand(point)
	rounds.append(Vector4(box.get_center().x, box.get_center().y, box.size.length() * 0.5, much))
	var middle := box.get_center()
	for i in SIDES:
		var k := mini(i, hull.size() - 2)
		var a := hull[k]
		var b := hull[k + 1]
		var out := (b - a).orthogonal().normalized()
		if out.dot(middle - a) > 0.0:
			out = -out
		sides.append(Vector3(out.x, out.y, out.dot(a)))
