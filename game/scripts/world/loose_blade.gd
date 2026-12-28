class_name LooseBlade
extends Node2D
## 적의 손에서 튕겨 나간 무기. 빙글빙글 돌며 포물선으로 날아가, 칼은 땅에 꽂히고 활은 떨어져 눕습니다. 그 자리에 남아 이따금 반짝입니다.
## 그림은 assets/characters/<적의 이름>/loose.png(칸 CELL, 한 바퀴 SHOTS 장, 첫 장은 끝이 바로 아래)이고 tools/art/bandit_yield_sheets.py 가 만듭니다.

const CELL := 96
const SHOTS := 16
const TIME := 1.1        # 날아가는 시간
const RISE := 235.0      # 손에서 이만큼 더 높이 오릅니다. 사람들의 머리 위로 훌쩍 넘어갑니다
const TURNS := 4         # 날아가며 도는 바퀴
const DEPTH := 11.0      # 땅에 박혀 보이지 않는 칼끝의 길이
const SHAKE := 0.4       # 꽂힌 뒤 떨리는 시간
const LEAN := [-1, 0, 1, 1]      # 꽂힌 기울기(장). 자리마다 다릅니다
const FLAT := 4          # 활이 누운 장
const GLINT := 3.4       # 이만큼마다 한 번 반짝입니다
const TAIL := 0.15       # 도는 날 끝이 이만큼 지나온 자리(날아가는 시간의 몫)에 빛줄기가 남습니다

var kind := "sword"
## 땅에 닿았는지.
var down := false
var t := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _hand := 70.0
var _air := 0.0
var _shot := 0
var _rest := 0           # 멈출 때의 장
var _side := 1.0
var _tall := 26.0        # 그림의 가운데에서 끝까지
var _art: Texture2D
static var _sizes := {}


func setup(kind_: String) -> void:
	kind = kind_
	_art = load("res://assets/characters/%s/loose.png" % kind)
	if not _sizes.has(kind):
		var used := _art.get_image().get_region(Rect2i(0, 0, CELL, CELL)).get_used_rect()
		_sizes[kind] = used.end.y - CELL / 2.0
	_tall = _sizes[kind]


## from(발의 자리)의 높이 hand 에서 to 로 날아갑니다.
func fly(from: Vector2, hand: float, to: Vector2) -> void:
	_from = from
	_to = to
	_hand = hand
	_side = 1.0 if to.x >= from.x else -1.0
	_settle_pose()
	down = false
	t = 0.0
	position = from
	z_index = 1      # 날아가는 동안에는 사람과 물건의 앞에 보입니다


## 처음부터 at 에 떨어져 있습니다.
func lie(at: Vector2) -> void:
	_to = at
	position = at
	_settle_pose()
	down = true
	t = 9.0
	_shot = _rest
	queue_redraw()


func _settle_pose() -> void:
	_rest = LEAN[absi(int(_to.x * 0.13 + _to.y * 0.29)) % LEAN.size()] if kind == "sword" else FLAT


## 이번에 막 땅에 닿았으면 true.
func step(dt: float) -> bool:
	t += dt
	queue_redraw()
	if down:
		_shot = _rest + (int(round(sin(t * 46.0) * 1.4 * (1.0 - t / SHAKE))) if kind == "sword" and t < SHAKE else 0)
		return false
	var x := minf(t / TIME, 1.0)
	position = _from.lerp(_to, x)
	_air = _height(x)
	_shot = _turned(x)
	if x < 1.0:
		return false
	down = true
	t = 0.0
	z_index = 0
	return true


func _height(x: float) -> float:
	return _hand * (1.0 - x) + RISE * 4.0 * x * (1.0 - x)


func _turned(x: float) -> int:
	return _rest - int(_side * TURNS * SHOTS * (1.0 - x))


## 도는 날 끝이 그리는 빛줄기. 도트에 맞춰 2px 칸으로 찍습니다.
func _streak() -> void:
	var x := t / TIME
	var last := Vector2.INF
	var steps := 26
	for i in steps + 1:
		var past := x - TAIL * i / steps
		if past < 0.0:
			break
		var angle := PI * 0.5 + TAU * (float(_rest) / SHOTS - _side * TURNS * (1.0 - past))
		var at := _from.lerp(_to, past) - position + Vector2(0, -_height(past) - 14.0) + Vector2.from_angle(angle) * _tall
		if last != Vector2.INF:
			var part := 1.0 - float(i) / steps
			var wide := 2.0 + 2.0 * roundf(part * 2.0)
			for k in maxi(1, int(last.distance_to(at) / 2.0)):
				var spot := (last.lerp(at, k / maxf(1.0, last.distance_to(at) / 2.0)) / 2.0).round() * 2.0
				draw_rect(Rect2(spot - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), Color(1.0, 0.98, 0.86, 0.5 * part * part))
		last = at


func _draw() -> void:
	var shot := posmod(_shot, SHOTS)
	if not down:
		_streak()
		var size := clampf(1.0 - _air / 420.0, 0.4, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 17.0 * size, Color(0.03, 0.02, 0.05, 0.34 * size))
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect_region(_art, Rect2(Vector2(-CELL / 2.0, -CELL / 2.0 - _air - 14.0).round(), Vector2(CELL, CELL)), Rect2(shot * CELL, 0, CELL, CELL))
		return
	if kind != "sword":      # 바닥에 누운 활
		draw_set_transform(Vector2(0, -4), 0.0, Vector2(1.0, 0.6))
		draw_texture_rect_region(_art, Rect2(-CELL / 2.0, -CELL / 2.0, CELL, CELL), Rect2(shot * CELL, 0, CELL, CELL))
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2(0, 2), 11.0, Color(0.03, 0.02, 0.05, 0.42))
	draw_set_transform(Vector2.ZERO)
	var seen := roundf(CELL / 2.0 + _tall - DEPTH)
	draw_texture_rect_region(_art, Rect2(-CELL / 2.0, -seen, CELL, seen), Rect2(shot * CELL, 0, CELL, seen))
	for i in 3:      # 칼끝이 헤집은 흙
		draw_rect(Rect2(Vector2(-6 + i * 5, -2 + (i % 2) * 2), Vector2(4, 2)), Color(0.10, 0.07, 0.05, 0.75))
	var beam := fmod(t + _to.x * 0.013, GLINT)
	if t > 1.0 and beam < 0.34:
		var power := sin(beam / 0.34 * PI)
		var at := Vector2(-2, -seen + 26.0)
		var far := roundf(4.0 * power) * 2.0
		draw_rect(Rect2(at + Vector2(-far, 0), Vector2(far * 2.0 + 2.0, 2)), Color(1, 1, 0.92, power))
		draw_rect(Rect2(at + Vector2(0, -far), Vector2(2, far * 2.0 + 2.0)), Color(1, 1, 0.92, power))
