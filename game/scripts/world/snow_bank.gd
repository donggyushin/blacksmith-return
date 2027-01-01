class_name SnowBank
extends Node2D
## 눈싸움의 눈 둔덕 하나. 맵이 열릴 때부터 놓여 길을 막고, 눈싸움에서는 낮게 날아온 눈뭉치를 막다가 몇 대 맞으면 깎이고 부서집니다.
## 판이 열릴 때마다 성한 모습으로 서고, 끝나면 부서진 채로 남습니다(snowfight.gd).
## 그림은 assets/props/<이름>.png(성한 것), <이름>_1(깎인 것), <이름>_2(부서져 낮게 남은 눈)이고, 세 장은 너비와 밑변이 같습니다.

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


## 성한 모습으로 다시 세웁니다.
func mend() -> void:
	hp = HP
	_shake = 0.0
	_look()


func standing() -> bool:
	return hp > 0


## 지금 막는 높이. 깎일수록 낮아집니다.
func tall() -> float:
	return TALL * (0.72 + 0.28 * hp / HP)


## 사람이 둔덕 속으로 들어오지 않게 밀어냅니다. 타원의 가장자리에서 바깥쪽으로 밀어서, 넓은 앞뒤에서는 거의 멈추고 양 끝에서는 옆으로 미끄러져 돌아갑니다.
func push_out(at: Vector2, body: float) -> Vector2:
	if not standing():
		return at
	var gap := Rules.ground(at - position)
	var need := Vector2(half + body, DEEP + body)
	var near := gap / need
	if near.length() >= 1.0:
		return at
	var out := (near / need).normalized()
	if out == Vector2.ZERO:
		out = Vector2.DOWN
	# |(gap + out * far) / need| = 1 이 되는 far
	var way := out / need
	var far := (-near.dot(way) + sqrt(pow(near.dot(way), 2.0) + way.length_squared() * (1.0 - near.length_squared()))) / way.length_squared()
	return position + Rules.screen(gap + out * far)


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
	_sprite.texture = load(PROP % name_)
	_sprite.offset = -KINDS[kind][0]
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(6, 2), 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, half * 1.05, Color(0.10, 0.13, 0.30, 0.22 if standing() else 0.10))
