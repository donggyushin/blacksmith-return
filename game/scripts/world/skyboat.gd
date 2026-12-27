class_name SkyBoat
extends Node2D
## 공중에 떠 있는 나룻배. 빈 배(assets/ferry/boat.png)와 그 앞쪽 뱃전(boat_front.png)의 두 장이고, 그 사이에 사람이 앉습니다.
## position 은 가까운 쪽 뱃전의 가운데입니다. 자리마다 앞쪽 뱃전에 등불이 하나씩 달려 있고, 사람이 앉으면 켜집니다.

const ART := "res://assets/ferry/%s.png"
const FLOAT := 30.0                    # 떠난 배가 떠오르는 높이

# 그림(640x300)에 맞춘 값입니다. 배의 그림을 바꾸면 여기만 고칩니다. 자리는 모두 position 에서 잽니다.
const ORIGIN := Vector2(315, 197)      # 그림 안에서 position 이 되는 점
const BENCH := Vector2(123, -14)       # 뱃머리 쪽 걸상
const GAP := 153.0                     # 걸상 사이
const LAMP_Y := 14.0                   # 앞쪽 뱃전에 건 등불 그림의 가운데
const GLASS := Vector2(-6, 14)         # 그 그림의 가운데에서 잰 유리알의 자리
const STERN := Vector2(-300, -114)     # 쇠사슬을 맨 고물
const KEEL := Vector2(-26, 78)         # 배 밑의 빛과 가루
const SEATS: Array[Vector2] = [BENCH, BENCH - Vector2(GAP, 0), BENCH - Vector2(GAP * 2.0, 0)]      # 첫 사람이 뱃머리 쪽입니다

## 자리마다 등불이 켜져 있는지.
var lit: Array[bool] = [false, false, false]
## 셋이 다 켜져 떠오르려는 정도 0~1.
var power := 0.0
var _pop: Array[float] = [0.0, 0.0, 0.0]      # 막 켜진 등불이 커졌다 돌아오는 정도
var _back := Sprite2D.new()
var _front := Sprite2D.new()
var _lamps: Array[Sprite2D] = []
var _glow := Node2D.new()
var _dust := CPUParticles2D.new()
var _clock := 0.0
var _rest := Vector2.ZERO      # 흔들림을 뺀 자리
var _lift := 0.0               # 지금 떠오른 높이
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _t := 0.0
var _sec := 0.0                # 0 이면 서 있습니다
var _jolt := 0.0


func _ready() -> void:
	y_sort_enabled = true      # 앞뒤의 두 장이 사람들과 함께 앞뒤로 정렬됩니다
	for row: Array in [[_back, "boat", -76.0], [_front, "boat_front", 1.0]]:
		var part: Sprite2D = row[0]
		part.texture = load(ART % row[1])
		part.centered = false
		part.position.y = row[2]
		part.offset = -ORIGIN - Vector2(0, row[2])
		add_child(part)
	_glow.draw.connect(_paint_glow)
	_front.add_child(_glow)
	for seat in SEATS:
		var lamp := Sprite2D.new()
		lamp.position = Vector2(seat.x, LAMP_Y - 1.0)
		_front.add_child(lamp)
		_lamps.append(lamp)
	_dust.amount = 60
	_dust.lifetime = 1.1
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(200, 12)
	_dust.position = KEEL
	_dust.direction = Vector2(0, 1)
	_dust.spread = 25.0
	_dust.gravity = Vector2(0, 60)
	_dust.initial_velocity_min = 10.0
	_dust.initial_velocity_max = 50.0
	_dust.scale_amount_min = 2.0
	_dust.scale_amount_max = 4.0
	_dust.color = Color("bfe6ff")
	_dust.emitting = false
	_front.add_child(_dust)


## at 에 묶어 둡니다.
func moor(at: Vector2) -> void:
	_rest = at
	_sec = 0.0
	_lift = 0.0
	power = 0.0
	_jolt = 0.0
	position = at
	for i in lit.size():
		lit[i] = false


## 자리 i 의 등불을 켜거나 끕니다.
func light(i: int, on: bool) -> void:
	lit[i] = on
	_pop[i] = 1.0 if on else 0.0


## sec 초에 걸쳐 to 로 건너갑니다.
func sail(to: Vector2, sec: float) -> void:
	_from = _rest
	_to = to
	_t = 0.0
	_sec = sec


func sailing() -> bool:
	return _sec > 0.0


## 건너온 만큼 0~1.
func along() -> float:
	return _t / _sec if _sec > 0.0 else 1.0


## 그 자리에 우뚝 섭니다(놀람).
func halt() -> void:
	_sec = 0.0
	_jolt = 1.0


func seat(i: int) -> Vector2:
	return position + SEATS[i]


func step(dt: float) -> void:
	_clock += dt
	if _sec > 0.0:
		_t = minf(_t + dt, _sec)
		var x := _t / _sec
		_rest = _from.lerp(_to, x * x * (3.0 - 2.0 * x))
		if _t >= _sec:
			_sec = 0.0
	var home := _sec <= 0.0 and _jolt <= 0.0 and not _aloft()
	_lift = move_toward(_lift, 0.0 if home else FLOAT, 46.0 * dt)
	_jolt = maxf(0.0, _jolt - dt * 0.8)
	power = move_toward(power, 1.0 if lit.all(func(on: bool) -> bool: return on) else 0.0, dt * 2.5)
	var sway := 2.0 + 3.0 * _lift / FLOAT
	position = (_rest + Vector2(6.0 * _jolt * sin(_clock * 46.0), -_lift - 5.0 * power + sway * sin(_clock * 2.1))).round()
	_dust.emitting = _lift > 6.0
	for i in _lamps.size():
		_pop[i] = maxf(0.0, _pop[i] - dt * 3.0)
		_lamps[i].texture = load(ART % ("lamp_on" if lit[i] else "lamp_off"))
		_lamps[i].scale = Vector2.ONE * (1.0 + 0.5 * _pop[i])
	_glow.queue_redraw()


## 절벽을 떠나 협곡 위에 있는지.
func _aloft() -> bool:
	return _to != Vector2.ZERO and _rest.distance_to(_to) > 1.0 and _rest.distance_to(_from) > 1.0


func _paint_glow() -> void:
	for i in lit.size():
		if lit[i]:
			var at := Vector2(SEATS[i].x, LAMP_Y) + GLASS
			var beat := 1.0 + 0.06 * sin(_clock * 5.0 + i) + 0.6 * _pop[i]
			for k in 4:
				_glow.draw_circle(at, (24.0 + k * 10.0) * beat, Color(1.0, 0.86, 0.36, 0.26 - k * 0.045))
	if power > 0.0:
		for k in 3:
			_glow.draw_set_transform(KEEL, 0.0, Vector2(1.0, 0.24))
			_glow.draw_circle(Vector2.ZERO, 166.0 + k * 40.0, Color(0.62, 0.86, 1.0, power * (0.24 - k * 0.06)))
		_glow.draw_set_transform(Vector2.ZERO)
