class_name Flung
extends Node2D
## 던져 올리거나 튕겨 나가 땅에 떨어지는 물건 하나(뒤지는 짐에서 날아 나오는 살림, 내팽개친 우산).
## 자리(position)는 늘 땅의 점이라 사람과 앞뒤로 정렬되고, 뜬 만큼은 그림만 올립니다. 도는 각도를 칸으로 끊어, 도트 그림이 물에 풀린 듯 돌지 않게 합니다.

const NOTCH := PI / 8.0
const BOUNCES := [[0.20, 13.0], [0.12, 5.0]]      # 떨어진 뒤 튀는 [초, 높이]
const QUIVER := 0.5                               # 꽂힌 것이 떠는 시간

## 다 떨어져 멎었는지.
var still := true
var _sprite := Sprite2D.new()
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _up := 0.0            # 떠난 자리의 높이
var _tall := 0.0
var _sec := 1.0
var _turns := 0.0
var _rest := 0.0          # 멎었을 때의 각도
var _middle := Vector2.ZERO
var _sticks := false      # 튀지 않고 꽂힙니다
var _thud := ""
var _loud := 0.0
var _t := 0.0
var _high := 0.0


## picture 의 foot 이 땅에 닿는 점입니다. 돌 때는 그림의 가운데를 중심으로 돕니다.
func _init(picture: Texture2D, foot: Vector2) -> void:
	_sprite.texture = picture
	_middle = picture.get_size() / 2.0 - foot
	_sprite.position = _middle
	add_child(_sprite)


## 그 자리에 rest 만큼 기울여 놓아 둡니다. up 은 땅에서 뜬 높이(짐에 꽂혀 있는 우산).
func lay(at: Vector2, rest := 0.0, up := 0.0) -> void:
	still = true
	position = at
	_high = up
	_sprite.rotation = rest
	_sprite.position = _middle + Vector2(0, -up)
	queue_redraw()


## from 의 up 만큼 높은 데서 to 로 던집니다. turns 바퀴 돌며 떨어집니다. sticks 면 땅에 꽂혀 떱니다.
func fling(from: Vector2, up: float, to: Vector2, tall: float, sec: float, turns: float, thud := "", loud := -8.0, sticks := false) -> void:
	_from = from
	_to = to
	_up = up
	_tall = tall
	_sec = sec
	_turns = turns
	_thud = thud
	_loud = loud
	_sticks = sticks
	_t = 0.0
	still = false
	visible = true
	step(0.0)


## 날던 것을 바로 떨어진 자리에 놓습니다.
func settle() -> void:
	if not still:
		lay(_to)


func step(dt: float) -> void:
	if still:
		return
	var before := _t
	_t += dt
	if _t < _sec:
		var x := _t / _sec
		position = _from.lerp(_to, x)
		_high = _up * (1.0 - x) + _tall * 4.0 * x * (1.0 - x)
		_sprite.rotation = snappedf(TAU * _turns * (x - 1.0), NOTCH)
	else:
		if before < _sec and _thud != "":
			Sound.play(_thud, _loud, 0.06)
		position = _to
		_after(_t - _sec)
	_sprite.position = _middle + Vector2(0, -_high)
	queue_redraw()


## 떨어진 뒤: 두 번 튀거나, 꽂혀서 부르르 떱니다.
func _after(sec: float) -> void:
	_high = 0.0
	_sprite.rotation = 0.0
	if _sticks:
		_sprite.rotation = 0.16 * sin(sec * 58.0) * maxf(0.0, 1.0 - sec / QUIVER)
		still = sec > QUIVER
		return
	for hop: Array in BOUNCES:
		if sec < hop[0]:
			_high = hop[1] * 4.0 * (sec / hop[0]) * (1.0 - sec / hop[0])
			return
		sec -= hop[0]
	still = true


## 뜬 만큼 옅고 작아지는 발밑의 그늘.
func _draw() -> void:
	var faint := clampf(1.0 - _high / 180.0, 0.25, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, _sprite.texture.get_width() * 0.42 * lerpf(0.6, 1.0, faint), Color(0.03, 0.05, 0.12, 0.30 * faint))
