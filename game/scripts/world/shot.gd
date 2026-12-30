class_name Shot
extends Node2D
## 넷의 싸움에서 날아가는 것: arrow 에일라의 화살, bottle 토비가 던진 약병, rock 큰 괴물이 던진 바위.
## 자리(position)는 바닥의 자리이고, 그림만 높이(_high)만큼 올립니다. 다 날아가면 landed 를 부르고 사라집니다.
## 움직이는 것은 Party 입니다(send 로 맡김). 도적의 화살과 돌멩이(arrow.gd)는 이것과 상관없습니다.

const ARROW := preload("res://assets/characters/bow/arrow.png")
const BOTTLE := preload("res://assets/ui/icon_potion.png")
const ROCK := preload("res://assets/characters/brute/boulder.png")

## 다 날아갔을 때 부를 것.
var landed := Callable()
var kind := "arrow"
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _whom: Node2D            # 날아가는 동안에도 따라갈 사람이나 적. 없으면 null
var _low := 0.0
var _top := 0.0
var _arc := 0.0
var _bend := 0.0
var _sec := 0.5
var _t := 0.0
var _high := 0.0
var _way := Vector2.RIGHT    # 화면에서 날아가는 쪽(높이까지)
var _gone := 0.0             # 화면에서 지금까지 날아온 거리


## from 의 높이 low 에서, whom(없으면 to 의 자리)의 높이 top 까지 sec 초 동안 날아갑니다. arc 는 가운데가 더 솟는 높이이고, bend 는 가운데가 옆으로 휘는 폭(바닥에서 잰 것)입니다.
func fling(kind_: String, from: Vector2, low: float, whom: Node2D, to: Vector2, top: float, sec: float, arc: float, bend := 0.0) -> void:
	kind = kind_
	_from = from
	_low = low
	_whom = whom
	_to = to
	_top = top
	_sec = maxf(sec, 0.02)
	_arc = arc
	_bend = bend
	position = from
	_high = low
	var aim := to - from - Vector2(0, top - low)
	if aim.length() > 0.5:      # 떠나는 첫 장부터 날아갈 쪽을 봅니다
		_way = aim.normalized()


## 떨어지기까지 남은 시간.
func left() -> float:
	return maxf(0.0, _sec - _t)


## 날아가던 것을 없던 일로 합니다.
func cancel() -> void:
	landed = Callable()
	_t = _sec


## 다 날아갔으면 true.
func step(dt: float) -> bool:
	_t += dt
	if is_instance_valid(_whom):
		_to = _whom.position
	var x := clampf(_t / _sec, 0.0, 1.0)
	var was := position + Vector2(0, -_high)
	position = _from.lerp(_to, x) + Rules.screen(Rules.ground(_to - _from).normalized().orthogonal()) * _bend * 4.0 * x * (1.0 - x)
	_high = lerpf(_low, _top, x) + _arc * 4.0 * x * (1.0 - x)
	var now := position + Vector2(0, -_high)
	_gone += now.distance_to(was)
	if now.distance_to(was) > 0.5:
		_way = (now - was).normalized()
	queue_redraw()
	if _t < _sec:
		return false
	if landed.is_valid():
		landed.call()
	return true


func _draw() -> void:
	var size := clampf(1.0 - _high / 420.0, 0.45, 1.0)
	var wide: float = {"arrow": 14.0, "bottle": 9.0, "rock": 52.0}[kind]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, wide * size, Color(0.03, 0.02, 0.05, 0.34))
	match kind:
		"arrow":
			draw_set_transform(Vector2(0, -_high), _way.angle())
			if _gone > 26.0:      # 날아온 만큼만 꼬리가 남습니다. 떠나자마자 몸의 뒤로 뻗지 않습니다
				draw_line(Vector2(-minf(_gone, 110.0), 0), Vector2(-26, 0), Color(0.86, 0.97, 1.0, 0.40), 3.0)
			draw_texture(ARROW, -ARROW.get_size() * 0.5)
		"bottle":
			draw_set_transform((Vector2(0, -_high) / 2.0).round() * 2.0, TAU * int(_t * 14.0) / 8.0)
			draw_texture(BOTTLE, -BOTTLE.get_size() * 0.5)
		"rock":
			draw_set_transform((Vector2(0, -_high) / 2.0).round() * 2.0, TAU * int(_t * 7.0) / 8.0, Vector2(2.0, 2.0))      # 괴물과 함께 두 배로 키웁니다
			draw_texture(ROCK, -(ROCK.get_size() * 0.5).round())
