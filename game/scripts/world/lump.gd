class_name Lump
extends Node2D
## 잠투정하는 곰(actors/bear.gd 의 flail)이 걷어찬 눈덩이 하나. 자리(position)는 바닥의 자리이고 그림만 높이(_high)만큼 올립니다.
## 떨어질 자리(to)와 때(left)는 걷어차는 순간에 정해져 바뀌지 않습니다. 바닥의 붉은 동그라미는 곰의 marks 가 주고, 맞았는지도 곰이 봅니다.

const ART := preload("res://assets/props/snowball_big.png")      # 구르는 여덟 장. 넷째 날의 큰 눈뭉치와 같은 그림입니다
const ROLLS := 8
const SPIN := 13.0       # 1초에 넘어가는 장
const ZOOM := 2.0        # 곰의 그림과 같은 굵기의 점으로 그립니다
const HALF := 74.0       # 그렇게 그린 눈덩이의 반지름
const ARC := 210.0       # 가운데가 더 솟는 높이

var to := Vector2.ZERO
var _from := Vector2.ZERO
var _low := 0.0
var _sec := 1.0
var _t := 0.0
var _high := 0.0


## from 의 높이 low 에서 to_ 까지 sec 초 동안 날아갑니다.
func kick(from: Vector2, low: float, to_: Vector2, sec: float) -> void:
	_from = from
	_low = low
	to = to_
	_sec = maxf(sec, 0.05)
	step(0.0)


func left() -> float:
	return maxf(0.0, _sec - _t)


func ripe() -> float:
	return clampf(_t / _sec, 0.0, 1.0)


## 떨어졌으면 true.
func step(dt: float) -> bool:
	_t += dt
	var x := ripe()
	position = _from.lerp(to, x)
	_high = lerpf(_low, 0.0, x) + ARC * 4.0 * x * (1.0 - x)
	queue_redraw()
	return _t >= _sec


func _draw() -> void:
	var cell := ART.get_height()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, HALF * clampf(1.0 - _high / 520.0, 0.45, 1.0), Color(0.10, 0.13, 0.30, 0.34))
	draw_set_transform(Vector2.ZERO)
	var at := (Vector2(0, -_high - HALF * 0.7) / 2.0).round() * 2.0 - Vector2.ONE * cell * 0.5 * ZOOM
	draw_texture_rect_region(ART, Rect2(at, Vector2.ONE * cell * ZOOM), Rect2(int(_t * SPIN) % ROLLS * cell, 0, cell, cell))
