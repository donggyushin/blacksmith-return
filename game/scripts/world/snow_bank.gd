class_name SnowBank
extends Node2D
## 눈싸움의 눈 둔덕 하나. 낮게 날아온 눈뭉치를 막다가, 몇 대 맞으면 깎이고 부서집니다. 새 판을 시작할 때마다 다시 섭니다(snowfight.gd).
## 그림은 assets/props/<이름>.png(성한 것), <이름>_1(깎인 것), <이름>_2(부서져 낮게 남은 눈)이고, 없으면 임시 그림입니다. 세 장은 너비와 밑변이 같습니다.

const PROP := "res://assets/props/%s.png"
## 그림마다 [발의 자리, 막는 자리의 가로 반지름]. 발의 자리는 props.json 과 같습니다.
const KINDS := {"snow_bank_a": [Vector2(135, 104), 112.0], "snow_bank_b": [Vector2(85, 90), 72.0]}
const DEEP := 24.0        # 막는 자리의 깊이(바닥에서 잰 반지름)
const TALL := 74.0        # 성한 둔덕이 막는 높이
const HP := 5

var hp := HP
## 막는 자리의 가로 반지름.
var half := 90.0
var kind := ""
var _sprite := Sprite2D.new()
var _shake := 0.0


func setup(kind_: String, at: Vector2) -> void:
	kind = kind_
	position = at
	half = KINDS[kind][1]
	_sprite.centered = false
	add_child(_sprite)
	_look()


func standing() -> bool:
	return hp > 0


## 지금 막는 높이. 깎일수록 낮아집니다.
func tall() -> float:
	return TALL * (0.72 + 0.28 * hp / HP)


## 사람이 둔덕 속으로 들어오지 않게 밀어냅니다.
func push_out(at: Vector2, body: float) -> Vector2:
	if not standing():
		return at
	var gap := Rules.ground(at - position)
	var need := Vector2(half + body, DEEP + body)
	if (gap / need).length() >= 1.0:
		return at
	# 가로로 넓은 타원이라, 앞뒤로 밀어내는 쪽이 대개 가깝습니다
	var edge := need.y * sqrt(maxf(0.0, 1.0 - pow(clampf(gap.x / need.x, -1.0, 1.0), 2.0)))
	gap.y = edge * (1.0 if gap.y >= 0.0 else -1.0)
	return position + Rules.screen(gap)


## 눈뭉치가 from 에서 to 로(화면의 자리) 높이 high 로 지나가다 이 둔덕에 부딪히는지.
func stops(from: Vector2, to: Vector2, high: float, size := 8.0) -> bool:
	if not standing() or high > tall():
		return false
	var a := Rules.ground(from - position) / Vector2(half + size, DEEP)
	var b := Rules.ground(to - position) / Vector2(half + size, DEEP)
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length() < 1.0


## 맞아서 깎입니다. 이번에 무너졌으면 true.
func struck(much: int) -> bool:
	if not standing():
		return false
	hp = maxi(0, hp - much)
	_shake = 1.0
	_look()
	return hp == 0


func step(dt: float) -> void:
	_shake = maxf(0.0, _shake - dt * 5.0)
	_sprite.position.x = roundf(sin(_shake * 26.0) * 5.0 * _shake)


func _look() -> void:
	var name_ := kind if hp > HP * 0.5 else kind + "_1" if standing() else kind + "_2"
	if ResourceLoader.exists(PROP % name_):
		_sprite.texture = load(PROP % name_)
		_sprite.offset = -KINDS[kind][0]
	else:
		_sprite.texture = SnowArt.bank(Vector2i(int(half * 2.2), 104))
		_sprite.offset = Vector2(-_sprite.texture.get_width() * 0.5, -_sprite.texture.get_height() + 14.0)
		_sprite.scale = Vector2(1.0, 0.6 + 0.4 * hp / HP) if standing() else Vector2(1.08, 0.22)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(6, 2), 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, half * 1.05, Color(0.10, 0.13, 0.30, 0.22 if standing() else 0.10))
