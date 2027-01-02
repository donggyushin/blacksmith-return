class_name Prop
extends Node2D
## 맵 위에 서 있는 나무, 바위, 덤불. position 이 땅에 닿는 점이고 사람과 앞뒤로 정렬됩니다.
## 주인공이나 싸우는 적이 뒤에 가려지면 반투명해져 비쳐 보입니다. 그림과 값은 assets/props/ 에 있습니다.

const DIR := "res://assets/props/%s"
const CLEAR := 0.34       # 가릴 때의 진하기
const FLAT := 0.6         # 막는 자리의 세로/가로. 비스듬히 내려다보므로 납작합니다
## 사람의 몸에서 가려졌는지 볼 점들(발 기준).
const BODY: Array[Vector2] = [Vector2(0, -20), Vector2(0, -55), Vector2(0, -95), Vector2(0, -135), Vector2(-18, -75), Vector2(18, -75)]
const HIDDEN := 2         # 이만큼의 점이 가려지면 비칩니다

static var _table := {}
static var _images := {}

var kind := ""
var radius := 0.0
var flip := false
## 뒤에 숨을 수 있는 큰 물건. 적의 시야를 막습니다.
var cover := false
## 창살처럼 틈으로 뒤가 보이는 것이나 바닥에 누운 납작한 것. 사람이 뒤에 있어도 비치게 하지 않고, 둥근 그림자도 깔지 않습니다(props.json 의 see).
var see := false
## 허공에 걸린 얇은 것(거미줄, 고치). 둥근 그림자를 깔지 않고, 사람이 그림의 네모 뒤에 들어서기만 하면 비칩니다. 실에 가려진 점만 세면 걸음마다 깜박입니다(props.json 의 hung).
var hung := false
## 집처럼 밑자리가 네모난 것. 그늘은 땅의 그림에 구워 두었으므로 둥근 그림자를 깔지 않습니다(props.json 의 house).
var house := false
## 우두머리의 철퇴에 맞으면 부서지는 나무 짐(props.json 의 breaks). 부수는 것은 Fight.smash 입니다.
var breaks := false
## 부서졌는지. 부서진 동안은 보이지 않고, 몸도 시야도 막지 않습니다.
var broken := false
## 사람을 가려 비치고 있는지. 도로 진해지는 동안에도 켜져 있습니다.
var veiled := false

var _sprite := Sprite2D.new()
var _lit: Sprite2D        # 창과 등에 불이 켜진 자리만 그린 그림(props.json 의 lit). shine 이 켜고 끕니다
var _foot := Vector2.ZERO
var _image: Image
var _wide := 0.0
var _broad := false      # 그림자가 넓은 큰 바위인지. 비치는 동안 그림자도 함께 옅어집니다. 그러지 않으면 비친 바위 속에 검은 얼룩이 남습니다


## bright 는 그림의 밝기. 숲 안쪽의 나무일수록 어둡습니다.
func setup(kind_: String, at: Vector2, flip_: bool, bright := 1.0) -> void:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string(DIR % "props.json"))
	kind = kind_
	position = at
	flip = flip_
	var row: Dictionary = _table[kind]
	radius = row.radius
	cover = row.get("cover", false)
	see = row.get("see", false)
	hung = row.get("hung", false)
	house = row.get("house", false)
	breaks = row.get("breaks", false)
	_foot = Vector2(row.foot[0], row.foot[1])
	if row.get("flat", false):      # 바닥에 깔려 밟고 다니는 것(부서진 문). 그 위에 선 사람보다 먼저 그려지게, 앞뒤를 가리는 점을 그림의 맨 위로 올립니다
		position.y -= _foot.y
		_foot.y = 0.0
	_sprite.texture = load(DIR % (kind + ".png"))
	if not _images.has(kind):
		_images[kind] = _sprite.texture.get_image()
	_image = _images[kind]
	if flip:
		_foot.x = _image.get_width() - _foot.x
	_sprite.centered = false
	_sprite.flip_h = flip
	_sprite.offset = -_foot
	_sprite.modulate = Color(bright, bright, bright * 1.03)
	_broad = row.has("shadow")
	_wide = row.get("shadow", maxf(radius * 1.5, _image.get_width() * 0.26))      # 밑동이 막는 자리보다 그리 넓지 않은 큰 바위는 props.json 에 그림자의 너비를 적습니다
	add_child(_sprite)
	if row.get("lit", false):
		_lit = Sprite2D.new()
		_lit.texture = load(DIR % (kind + "_lit.png"))
		_lit.centered = false
		_lit.flip_h = flip
		_lit.offset = -_foot
		_lit.modulate.a = 0.0
		_lit.visible = false
		_lit.material = CanvasItemMaterial.new()
		_lit.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_sprite.add_child(_lit)


## 이 물건이 그 자리에 선 사람을 가리는지.
func hides(at: Vector2) -> bool:
	if broken or see or at.y >= position.y or at.y < position.y - _foot.y or absf(at.x - position.x) > _image.get_width():
		return false
	var covered := 0
	for point in BODY:
		var p := Vector2i(at + point - position + _foot)
		if flip:
			p.x = _image.get_width() - 1 - p.x
		if Rect2i(Vector2i.ZERO, _image.get_size()).has_point(p) and (hung or _image.get_pixelv(p).a > 0.5):
			covered += 1
	return covered >= HIDDEN


## area 안의 누군가를 가릴 수도 있는 자리에 있는지. hides 를 묻기 전에 먼 물건을 빨리 거릅니다.
func beside(area: Rect2) -> bool:
	return not see and position.y > area.position.y and position.y - _foot.y <= area.end.y and absf(position.x - area.get_center().x) <= area.size.x * 0.5 + _image.get_width()


## 그림이 맵에서 차지하는 자리.
func frame() -> Rect2:
	return Rect2(position - _foot, _image.get_size())


## 발이 floor_y 에 닿은 사람을 볼 때, 그 점이 이 물건의 그림에 덮이는지.
func covers(point: Vector2, floor_y: float) -> bool:
	if broken or floor_y >= position.y:
		return false
	var p := Vector2i(point - position + _foot)
	if flip:
		p.x = _image.get_width() - 1 - p.x
	return Rect2i(Vector2i.ZERO, _image.get_size()).has_point(p) and _image.get_pixelv(p).a > 0.5


## 맞아서 흔들리는 동안 그림만 옮깁니다. 막는 자리는 그대로입니다.
func nudge(by: Vector2) -> void:
	_sprite.position = by


## 땅에 닿은 자리를 축으로 그림만 기울입니다(쓰러지는 나무: unsheathe.gd). 막는 자리는 그대로입니다.
func tilt(angle: float) -> void:
	_sprite.rotation = angle


## 숨 쉬듯 부풀거나(양수) 가라앉습니다(음수). 땅에 닿은 자리는 그대로입니다(코 고는 사람의 천막: camp.gd).
func swell(much: float) -> void:
	_sprite.scale = Vector2(1.0 + much * 0.45, 1.0 + much)


## 창과 등의 불을 much(0 꺼짐 ~ 1 환함)만큼 켭니다. 밤에도 하늘빛에 물들지 않고 제 빛깔로 보입니다.
func shine(much: float) -> void:
	if _lit:
		_lit.modulate = Color(1.0 / modulate.r, 1.0 / modulate.g, 1.0 / modulate.b, much)      # 물건을 그늘로 물들여도(sunrise.gd) 켜진 데는 그대로입니다
		_lit.visible = much > 0.0


func fade(clear: bool, dt: float) -> void:
	_sprite.modulate.a = move_toward(_sprite.modulate.a, CLEAR if clear else 1.0, dt * 4.0)
	veiled = _sprite.modulate.a < 1.0
	if _broad:
		self_modulate.a = _sprite.modulate.a


## 줄기나 바위 속으로 들어온 자리를 밖으로 밀어냅니다. body 는 사람의 반지름.
func push_out(at: Vector2, body: float) -> Vector2:
	if broken or radius <= 0.0 or absf(at.y - position.y) > radius + body:
		return at
	var gap := at - position
	gap.y /= FLAT
	var need := radius + body
	if gap.length_squared() >= need * need:
		return at
	var way := gap.normalized() if gap != Vector2.ZERO else Vector2.DOWN
	return position + Vector2(way.x, way.y * FLAT) * need


## props.json 의 이 물건의 줄.
func row() -> Dictionary:
	return _table[kind]


## 그림 안의 점 at 이 맵에서 어디인지.
func spot(at: Vector2) -> Vector2:
	return position - _foot + Vector2(_image.get_width() - at.x if flip else at.x, at.y)


## 그림의 rect 자리에 texture 의 같은 자리를 덧댑니다. 덧문이나 열린 문처럼 한 군데만 바뀌는 것에 씁니다(homes.gd).
func patch(texture: Texture2D, rect: Rect2) -> Sprite2D:
	var out := Sprite2D.new()
	out.texture = texture
	out.centered = false
	out.region_enabled = true
	out.region_rect = rect
	out.flip_h = flip
	out.position = Vector2(_image.get_width() - rect.end.x if flip else rect.position.x, rect.position.y) - _foot
	_sprite.add_child(out)
	return out


## 그림에 다른 것을 매답니다(풍차의 날개). 자리는 땅에 닿은 점에서부터입니다.
func hang(what: Node2D) -> void:
	_sprite.add_child(what)


## 그림만 갈아입힙니다(도는 물레방아). 막는 자리와 가리는 자리는 처음 그림의 것입니다.
func wear_picture(texture: Texture2D) -> void:
	_sprite.texture = texture


## 부수거나(on) 되돌립니다. 조각은 Shards 가 날립니다.
func set_broken(on: bool) -> void:
	broken = on
	visible = not on
	_sprite.modulate.a = 1.0
	self_modulate.a = 1.0


## 그림을 mat 으로 그립니다(타는 나무: barricade.gd).
func wear(mat: Material) -> void:
	_sprite.material = mat


## 안개 속에 세웁니다(world/mist.gd). 그림과 발밑의 그림자를 같은 재질로 그려, 발이 놓인 자리의 안개에 묻히게 합니다.
func sink(mat: Material) -> void:
	material = mat
	_sprite.material = mat


## 뒤집기 전의 그림과, 놓인 그대로의(뒤집혔으면 뒤집힌) 그림에서 땅에 닿는 점.
func picture() -> Image:
	return _image


func foot() -> Vector2:
	return _foot


func _draw() -> void:
	if see or house or hung:
		return
	var wide := _wide
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2(wide * 0.15, 0), wide, Color(0.03, 0.02, 0.06, 0.30))
	draw_circle(Vector2(wide * 0.08, 0), wide * 0.6, Color(0.03, 0.02, 0.06, 0.28))
