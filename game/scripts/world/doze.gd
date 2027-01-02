class_name Doze
extends Node2D
## 꾸벅 조는 곰(actors/bear.gd 의 nod)의 머리 옆: 피어오르는 Z 셋과, 깨우지 않고 토닥일 수 있는 횟수만큼의 금빛 점.
## 토닥일 때마다 점이 하나씩 꺼지고, 다 꺼지면 붉은 테가 깜빡입니다. 한 번 더 건드리면 깹니다.
## 도트에 맞춰 2px 칸으로 그립니다.

const RISE := 74.0       # Z 가 떠오르는 높이와
const LAP := 1.5         # 거기까지 걸리는 시간
const GAP := 42.0        # 점과 점 사이
const DOT := 12.0
const INK := Color(0.12, 0.10, 0.22, 0.9)
const PALE := Color("eaf1ff")
const GOLD := Color("ffd65a")
const RED := Color("ff6a4d")

var _t := 0.0
var _left := 0           # 남은 점
var _all := 2


func _init() -> void:
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	visible = false


## at 은 표시를 둘 자리(발에서 잰 것), left 는 더 토닥여도 되는 횟수입니다. on 을 끄면 사라집니다.
func follow(on: bool, at: Vector2, left: int, all: int, dt: float) -> void:
	_t = _t + dt if on and visible else 0.0
	visible = on
	position = at
	_left = left
	_all = all
	if on:
		queue_redraw()


func _draw() -> void:
	for i in 3:
		var x := fposmod(_t / LAP + i / 3.0, 1.0)
		if _t / LAP + i / 3.0 < 1.0 and i > 0:      # 처음에는 하나씩 피어오릅니다
			continue
		var big := roundf(lerpf(4.0, 10.0, x)) * 2.0
		var spot := (Vector2(34.0 + 30.0 * x + 8.0 * sin(x * 7.0), -34.0 - RISE * x) / 2.0).round() * 2.0
		_zed(spot, big, 1.0 - smoothstep(0.65, 1.0, x))
	var beat := _left == 0 and fmod(_t, 0.24) < 0.12
	for i in _all:
		var spot := (Vector2((i - (_all - 1) * 0.5) * GAP, 0.0) / 2.0).round() * 2.0
		draw_circle(spot, DOT + 4.0, INK)
		if i < _left:
			draw_circle(spot, DOT, GOLD)
			draw_rect(Rect2(spot - Vector2(4, 6), Vector2(4, 4)), Color("fff6cf"))
		elif _left == 0:
			draw_arc(spot, DOT, 0.0, TAU, 20, RED if beat else Color(RED, 0.45), 4.0)
		else:
			draw_arc(spot, DOT - 1.0, 0.0, TAU, 20, Color(GOLD, 0.35), 2.0)


## 한 변이 big 인 Z.
func _zed(at: Vector2, big: float, fade: float) -> void:
	for layer: Array in [[INK, 2.0], [PALE, 0.0]]:
		var more: float = layer[1]
		var color := Color(layer[0], layer[0].a * fade)
		draw_rect(Rect2(at - Vector2(big, big) - Vector2.ONE * more, Vector2(big * 2.0, 4.0) + Vector2.ONE * more * 2.0), color)
		draw_rect(Rect2(at + Vector2(-big, big - 4.0) - Vector2.ONE * more, Vector2(big * 2.0, 4.0) + Vector2.ONE * more * 2.0), color)
		var steps := int((big * 2.0 - 8.0) / 2.0) + 1
		for k in steps:
			var x := float(k) / maxf(steps - 1, 1)
			draw_rect(Rect2(at + Vector2(lerpf(big - 4.0, -big, x), -big + 4.0 + k * 2.0).snapped(Vector2.ONE * 2.0) - Vector2.ONE * more, Vector2(4, 2) + Vector2.ONE * more * 2.0), color)
