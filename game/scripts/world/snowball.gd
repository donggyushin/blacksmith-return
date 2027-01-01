class_name Snowball
extends Node2D
## 눈싸움의 눈뭉치 하나. 자리(position)는 바닥의 자리이고, 그림만 높이(high)만큼 올립니다. 맞았는지는 snowfight.gd 가 봅니다.
## 높이를 진짜로 셈하므로, 제 앞의 둔덕은 넘어가고 상대 앞의 둔덕에는 막힙니다. 빗나간 것은 상대의 조금 뒤에 떨어집니다.
## 그림(props/snowball, snowball_big)은 구르는 여덟 장이고, 손에 쥔 것과 같은 그림입니다(tools/art/snow_sheets.py). 처음 잠깐은 손을 떠난 자리에서 셈한 길로 옮겨 가게 그립니다.

const ART := {false: preload("res://assets/props/snowball.png"), true: preload("res://assets/props/snowball_big.png")}
const ROLLS := 8
const SPIN := 20.0        # 1초에 넘어가는 장
const LEAVE := 0.10       # 손의 자리에서 셈한 길로 옮겨 가는 시간
const THEIRS := Color(1.0, 0.80, 0.86)      # 상대의 것에 도는 붉은 기. 날아오는 것 가운데 피할 것을 바로 알아봅니다
const TRAIL := 8          # 뒤에 흩날리는 가루의 수

var thrower: SnowKid
var target: SnowKid       # 겨눈 사람(시험이 셉니다)
var big := false
var lobbed := false
var foul := false         # "반칙!" 하며 던진 것. 토비의 것도 모루를 맞힙니다
var high := 0.0
## 던진 자리와 겨눈 자리, 바로 앞 장의 자리와 높이.
var from := Vector2.ZERO
var to := Vector2.ZERO
var was := Vector2.ZERO
var was_high := 0.0
## 이것을 보고 비킬지를 이미 정한 사람들(snow_mind.gd).
var judged := {}
var sec := 0.5
var t := 0.0
var _arc := 0.0
var _hand := Vector2.ZERO      # 손을 떠난 자리가 셈한 길에서 벗어난 만큼
var _trail: Array[Vector2] = []


func fling(by: SnowKid, at: Vector2, aim: Vector2, big_: bool, lob: bool, hand: Vector2) -> void:
	thrower = by
	big = big_
	lobbed = lob
	from = at
	to = aim
	var far := Rules.span(aim - at)
	sec = maxf(far / (float(Rules.SNOW.lob[2]) if lob else float(Rules.SNOW.big_speed if big else Rules.SNOW.speed)), 0.05)
	_arc = float(Rules.SNOW.lob[0]) + far * float(Rules.SNOW.lob[1]) if lob else float(Rules.SNOW.arc[0]) + far * float(Rules.SNOW.arc[1]) * (1.35 if big else 1.0)
	position = at
	was = at
	high = Rules.SNOW.low
	was_high = high
	_hand = hand - (at + Vector2(0, -high))


## x(0 던진 자리 ~ 1 겨눈 자리)에서의 높이.
static func height(x: float, arc: float) -> float:
	return lerpf(Rules.SNOW.low, Rules.SNOW.top, x) + arc * 4.0 * x * (1.0 - x)


## when 초 뒤의 높이.
func height_in(when: float) -> float:
	return height((t + when) / sec, _arc)


## 바닥에서 잰 속도.
func velocity() -> Vector2:
	return Rules.ground(to - from) / sec


## 눈뭉치가 지금 보이는 자리.
func shown_at() -> Vector2:
	return position + Vector2(0, -high) + _hand * (1.0 - smoothstep(0.0, LEAVE, t))


func step(dt: float) -> void:
	was = position
	was_high = high
	_trail.push_front(shown_at())
	if _trail.size() > TRAIL:
		_trail.pop_back()
	t += dt
	var x := t / sec
	position = from + (to - from) * x
	high = height(x, _arc)
	queue_redraw()


func _draw() -> void:
	var half := 37.0 if big else 12.0
	var size := clampf(1.0 - high / 520.0, 0.55, 1.0) * half
	draw_set_transform(Vector2(shown_at().x - position.x, 0.0), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, size, Color(0.10, 0.13, 0.30, 0.40))
	draw_set_transform(Vector2.ZERO)
	for i in range(1, _trail.size()):
		var left := 1.0 - i / float(TRAIL)
		var wide := 2.0 * maxf(1.0, roundf(half * 0.34 * left))
		var spot := _trail[i] - position + Vector2(sin(i * 2.4 + t * 9.0), cos(i * 1.7)) * half * 0.35 * (1.0 - left)
		draw_rect(Rect2(((spot - Vector2.ONE * wide * 0.5) / 2.0).round() * 2.0, Vector2.ONE * wide), Color(SnowArt.DEEP if i % 2 else SnowArt.LOW, 0.85 * left))
	var art: Texture2D = ART[big]
	var cell := art.get_height()
	var at := ((shown_at() - position - Vector2.ONE * cell * 0.5) / 2.0).round() * 2.0
	draw_texture_rect_region(art, Rect2(at, Vector2.ONE * cell), Rect2(int(t * SPIN) % ROLLS * cell, 0, cell, cell), THEIRS if thrower != null and thrower.team == 1 else Color.WHITE)
