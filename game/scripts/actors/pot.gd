class_name Pot
extends Node2D
## 두목 노릇을 하는 졸개가 뒤집어쓴 냄비. 머리에 얹혀 함께 움직이고, 맞으면 땡 하고 울리며 들썩이고, 벗으면 땅에 떨어져 달그락거립니다.
## 그림과, 동작마다 머리가 놓인 자리는 tools/art/pot_sheets.py 가 만듭니다(assets/characters/pot/).

const DIR := "res://assets/characters/pot/"
const SIZE := Vector2(160, 80)
const MIDDLE := Vector2(80, 46)      # 그림에서 머리의 가운데
const HOP := 170.0        # 맞으면 이 빠르기로 들썩입니다
const WEIGHT := 1100.0
const SWING := 0.55       # 기우뚱거리는 시간
const DROP := 0.62        # 벗은 냄비가 땅에 떨어지기까지
const BOUNCES := 3        # 떨어진 뒤 달그락거리는 횟수
const LAP := 0.24         # 첫 달그락의 시간. 뒤로 갈수록 짧고 작습니다

static var _heads := {}
static var _art: Texture2D

var foe: Bandit
## 벗어 놓았는지.
var off := false
var _up := 0.0            # 머리에서 뜬 높이
var _speed := 0.0
var _t := 9.0             # 마지막으로 울린(벗은 뒤에는 벗은) 뒤 지난 시간
var _power := 0.0
var _head := [Vector2(0, -136), 0.0, false, 0]      # 머리의 자리, 기울기, 뒤집혔는지, 그림의 줄
var _to := Vector2.ZERO
var _clanks := 0


func wear(foe_: Bandit) -> void:
	foe = foe_
	if _art == null:
		_art = load(DIR + "pot.png")
		_heads = JSON.parse_string(FileAccess.get_file_as_string(DIR + "heads.json"))
	foe.figure.add_child(self)
	follow(0.0)


## 냄비가 울립니다. power 는 1 이 칼에 맞은 만큼입니다.
func ring(power := 1.0) -> void:
	if off:
		return
	_t = 0.0
	_power = power
	_speed = maxf(_speed, HOP * power)
	Sound.play("lid_bang", lerpf(-13.0, -4.0, minf(power, 1.0)), 0.09)


## 소리 없이 살짝 들썩입니다. 큰 소리로 말할 때입니다.
func nod(power := 0.6) -> void:
	_t = 0.0
	_power = power
	_speed = maxf(_speed, HOP * power)


## 냄비를 벗어 발에서 to 만큼 떨어진 땅에 내던집니다.
func doff(to: Vector2) -> void:
	off = true
	_t = 0.0
	_to = to
	_clanks = 0


## 벗은 지 오래된 모습으로 to 에 놓아둡니다.
func lay(to: Vector2) -> void:
	off = true
	_to = to
	_t = 9.0
	_clanks = BOUNCES + 1


## 사람의 그림을 그린 뒤에 부릅니다.
func follow(dt: float) -> void:
	_t += dt
	if off:
		while _clanks <= BOUNCES and _t >= _hit(_clanks):
			Sound.play("lid_bang", -7.0 - 5.0 * _clanks, 0.12)
			_clanks += 1
	else:
		_speed -= WEIGHT * dt
		_up = maxf(0.0, _up + _speed * dt)
		if _up == 0.0:
			_speed = 0.0
	var shown: Array = foe.figure.shown
	if not off and _heads.has(shown[0]):
		var spot: Array = _heads[shown[0]][shown[1]][shown[2]]
		var flip: bool = shown[1] == 1 and foe.facing.x < 0.0
		_head = [(Vector2(spot[0], spot[1]) - Figure.FOOT) * Vector2(-1.0 if flip else 1.0, 1.0), deg_to_rad(spot[2]) * (-1.0 if flip else 1.0), flip, shown[1]]
	queue_redraw()


## 벗은 냄비가 i 번째로 땅에 부딪히는 때.
static func _hit(i: int) -> float:
	var at := DROP
	for k in i:
		at += LAP * pow(0.72, k)
	return at


func _draw() -> void:
	var side := -1.0 if _head[2] else 1.0
	var turn: float = _head[1]
	var at: Vector2 = _head[0]
	if not off:
		at.y -= _up
		if _t < SWING:
			turn += 0.26 * _power * (1.0 - _t / SWING) * sin(_t * 27.0) * side
	else:
		var x := minf(_t / DROP, 1.0)
		var way := signf(_to.x) if _to.x != 0.0 else 1.0
		at = at.lerp(_to + Vector2(0, -13), x) + Vector2(0, -90.0 * 4.0 * x * (1.0 - x) * 0.5)
		turn = lerpf(turn, way * PI, x)      # 엎어진 채 벗겨져, 바닥에서는 입이 위로 갑니다
		for i in BOUNCES:
			var from := _hit(i)
			var lap := _hit(i + 1) - from
			if _t >= from and _t < from + lap:
				var part := (_t - from) / lap
				at.y -= 15.0 * pow(0.5, i) * 4.0 * part * (1.0 - part)
				turn += (0.34 * pow(0.55, i)) * sin(part * TAU) * way
		draw_set_transform(_to + Vector2(0, 1), 0.0, Vector2(1.0, 0.36))
		draw_circle(Vector2.ZERO, 27.0 * x, Color(0.03, 0.02, 0.05, 0.40 * x))
	draw_set_transform(at.round(), turn, Vector2(side, 1.0))
	draw_texture_rect_region(_art, Rect2(-MIDDLE, SIZE), Rect2(int(_head[3]) * SIZE.x, 0, SIZE.x, SIZE.y))
