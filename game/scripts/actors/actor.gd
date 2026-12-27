class_name Actor
extends Node2D
## 싸우는 인물의 공통. position 이 맵 위의 발 자리이고, 판정은 모두 이 평면 좌표로 합니다. 뜬 높이(air)는 그림에만 씁니다.

var world: Fight
var figure := Figure.new()
var hp := 1.0
var radius := 20.0
var head := 172.0        # 발에서 말풍선 꼬리 끝까지
var state := "idle"
var t := 0.0
var facing := Vector2.DOWN
## 밀려나는 속도. 빠르게 줄어듭니다.
var slide := Vector2.ZERO
var air := 0.0
var air_speed := 0.0
var _flash := 0.0
var _blink := 1.0          # 맞은 순간에 하얗게 번쩍이는 세기
var _step := 0.0

const SLIDE_DRAG := 9.0
const GRAVITY := 1500.0


func enter(next: String) -> void:
	state = next
	t = 0.0


## distance 만큼 밀려나게 합니다.
func shove(way: Vector2, distance: float) -> void:
	slide = way.normalized() * distance * SLIDE_DRAG


func alive() -> bool:
	return hp > 0.0


func flash() -> void:
	_flash = 1.0


func step_body(dt: float) -> void:
	t += dt
	if slide.length_squared() > 16.0:
		position += slide * dt
		slide *= exp(-SLIDE_DRAG * dt)
	else:
		slide = Vector2.ZERO
	if air > 0.0 or air_speed > 0.0:
		air_speed -= GRAVITY * dt
		air = maxf(0.0, air + air_speed * dt)
		if air == 0.0:
			air_speed = 0.0
			landed()
	position = world.settle(position)
	_flash = maxf(0.0, _flash - dt * 9.0)
	figure.flash(_flash * _blink)
	figure.position.y = -air


func landed() -> void:
	pass


## 걷는 그림의 장. 실제로 움직인 거리로 넘겨 발이 미끄러져 보이지 않게 합니다.
func stride(distance: float, per_frame: float, count: int) -> int:
	_step += distance
	return int(_step / per_frame) % maxi(count, 1)


func _draw() -> void:
	var size := clampf(1.0 - air / 260.0, 0.45, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 30.0 * size, Color(0.03, 0.02, 0.05, 0.38 * size))
