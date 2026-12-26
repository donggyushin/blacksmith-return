class_name Flail
extends Node2D
## 줄 달린 철퇴의 쇠공과 사슬. 고리를 하나씩 놓아 쇠공에서 손잡이의 끝까지 잇습니다. 고리마다 놓인 바닥의 자리로 사람과 앞뒤가 가려집니다.
## 그림은 assets/characters/chief_flail/ 의 ball, ball_sunk, links 이고(tools/art/chief_flail_sheets.py), 몸처럼 절반 크기라 두 배로 키웁니다.
## 어디에 놓을지와 판정은 flail_chief.gd 에 있고, 여기는 그리기만 합니다.

const ROUND := preload("res://assets/characters/chief_flail/ball.png")
const SUNK := preload("res://assets/characters/chief_flail/ball_sunk.png")
const LINKS := preload("res://assets/characters/chief_flail/links.png")
const ZOOM := 2.0
const BALL := 40           # 쇠공 시트의 칸
const FACES := 8           # 쇠공이 구르는 장 수
const LINK := 16           # 고리 시트의 칸
const WAYS := 16           # 고리를 그린 각도의 수(반 바퀴를 고르게 나눔)
const GAP := 16.0          # 고리 사이의 간격(화면 px)
const MIDDLE := 26.0       # 땅에 놓인 쇠공의 가운데 높이(화면 px)
const ROLL := 20.0         # 쇠공이 이만큼 가면 다음 장으로 구릅니다
const KEEP := 0.15         # 지나간 자국이 남는 시간
const WIDE := 38.0         # 지나간 자국의 폭
const FINE := 3            # 한 장 사이의 자국을 이만큼 나눠 둥글게 잇습니다
const TINT := Color(0.86, 0.85, 0.94)

## 쇠공이 지나간 자국을 그리는 바닥의 층. 우두머리가 바닥 층에 넣습니다.
var streak := Node2D.new()

var _over := Node2D.new()  # 머리 위에서 돌릴 때 몸의 앞을 지나는 자국
var _ball := Node2D.new()
var _face := Sprite2D.new()
var _blur: Array[Sprite2D] = []      # 빠르게 갈 때 쇠공의 뒤를 따르는 흐린 쇠공
var _links: Array[Sprite2D] = []
var _size := 1.0           # 쇠공 그림자의 크기
var _rolled := 0.0
var _was := Vector2.INF
var _past: Array = []      # 지나간 자국 [화면의 자리, 지난 시간, 진하기, 몸의 앞인지]
var _last := Vector2.INF   # 바로 앞 장의 쇠공(화면의 자리)


func _init() -> void:
	y_sort_enabled = true
	_face.scale = Vector2.ONE * ZOOM
	_face.region_enabled = true
	_ball.draw.connect(_paint_shadow)
	for i in 2:
		var ghost := Sprite2D.new()
		ghost.scale = Vector2.ONE * ZOOM
		ghost.region_enabled = true
		ghost.texture = ROUND
		ghost.modulate.a = 0.2 + 0.2 * i
		_ball.add_child(ghost)
		_blur.append(ghost)
	_ball.add_child(_face)
	add_child(_ball)
	var clear := CanvasItemMaterial.new()
	clear.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	streak.material = clear
	streak.draw.connect(_paint_streak.bind(streak, false))
	_over.material = clear
	_over.draw.connect(_paint_streak.bind(_over, true))
	add_child(_over)


## 손잡이의 끝(바닥의 자리 hand, 높이 hand_up)에서 쇠공(바닥의 자리 at, 바닥에서 뜬 높이 lift)까지 사슬을 놓습니다.
## sag 는 사슬의 가운데가 처지는 높이, stuck 은 쇠공이 땅에 박혔는지, fast 는 지나간 자국의 진하기(0 이면 남기지 않음)입니다.
## body 는 우두머리가 선 바닥의 줄(y)입니다. 이보다 앞을 지나는 자국은 몸을 가립니다.
func lay(hand: Vector2, hand_up: float, at: Vector2, lift: float, sag: float, stuck: bool, fast: float, body: float, dt: float) -> void:
	if _was != Vector2.INF and not stuck:
		_rolled += Rules.span(at - _was)
	_was = at
	var seen := (at - Vector2(0, lift + MIDDLE)).snapped(Vector2.ONE * ZOOM)
	_ball.position = Vector2(seen.x, at.y)
	if stuck:
		_face.texture = SUNK
		_face.region_rect = Rect2(Vector2.ZERO, SUNK.get_size())
		_face.offset = Vector2(0, 2) + Vector2(0, (seen.y + 12.0 - at.y) / ZOOM)      # 그림 안에서 쇠공의 가운데가 칸의 가운데보다 2px 위에 있고, 박힌 만큼 낮습니다
	else:
		_face.texture = ROUND
		_face.region_rect = Rect2(int(_rolled / ROLL) % FACES * BALL, 0, BALL, BALL)
		_face.offset = Vector2(0, (seen.y - at.y) / ZOOM)
	_size = 0.0 if stuck else clampf(1.0 - lift / 420.0, 0.4, 1.0)
	_ball.queue_redraw()
	_chain(hand, hand_up, at, lift + MIDDLE - (12.0 if stuck else 0.0), sag)
	for spot: Array in _past:
		spot[1] += dt
	while not _past.is_empty() and _past[0][1] > KEEP:
		_past.pop_front()
	var now := at - Vector2(0, lift + MIDDLE)
	var gone := now - _last if _last != Vector2.INF else Vector2.ZERO
	if fast > 0.0:
		_trace(now, fast, lift > 60.0 and at.y > body, dt)
	elif not _past.is_empty() and _past[-1][1] > 0.05:
		_past.clear()
	_last = now
	for i in 2:      # 한 장에 멀리 갔으면 그 사이에 흐린 쇠공을 놓습니다
		var ghost := _blur[i]
		ghost.visible = fast > 0.5 and not stuck and gone.length() > 24.0
		ghost.region_rect = _face.region_rect
		ghost.offset = _face.offset - (gone * (2 - i) / 3.0 / ZOOM).round()
	_over.position.y = body + 2.0
	_over.queue_redraw()
	streak.queue_redraw()


## 바로 앞 장의 자리에서 지금 자리까지 자국을 둥글게 잇습니다.
func _trace(now: Vector2, power: float, front: bool, dt: float) -> void:
	if _past.is_empty():
		_past.append([now, 0.0, power, front])
		return
	var from: Vector2 = _past[-1][0]
	var before: Vector2 = _past[-1 - FINE][0] if _past.size() > FINE else from * 2.0 - now
	var leave := (now - before) * 0.5
	var reach := (now - from) * 2.0 - leave
	for i in range(1, FINE + 1):
		var x := float(i) / FINE
		_past.append([from.cubic_interpolate(now, from - leave, now + reach, x) if FINE > 1 else now, dt * (1.0 - x), power, front])


## 사슬이 지나는 길을 잘게 나눠 길이를 재고, 쇠공 쪽부터 같은 간격으로 고리를 놓습니다. 던질 때 고리가 쇠공을 따라 나갑니다.
func _chain(hand: Vector2, hand_up: float, at: Vector2, up: float, sag: float) -> void:
	const CUT := 24
	var spots: Array[Vector3] = []      # 바닥의 자리 x, y 와 높이
	for i in CUT + 1:
		var x := float(i) / CUT
		var ground := at.lerp(hand, x)
		spots.append(Vector3(ground.x, ground.y, maxf(lerpf(up, hand_up, x) - sag * 4.0 * x * (1.0 - x), minf(5.0, lerpf(up, hand_up, x)))))
	var used := 0
	var gone := 0.0
	var next := GAP * 1.5      # 쇠공의 겉에서 시작합니다
	for i in CUT:
		var from := Vector2(spots[i].x, spots[i].y - spots[i].z)
		var to := Vector2(spots[i + 1].x, spots[i + 1].y - spots[i + 1].z)
		var length := from.distance_to(to)
		while length > 0.0 and next <= gone + length:
			var x := (next - gone) / length
			_place(used, from.lerp(to, x), lerpf(spots[i].y, spots[i + 1].y, x), (to - from).angle())
			used += 1
			next += GAP
		gone += length
	for i in range(used, _links.size()):
		_links[i].visible = false


func _place(i: int, seen: Vector2, ground: float, angle: float) -> void:
	if i == _links.size():
		var link := Sprite2D.new()
		link.texture = LINKS
		link.region_enabled = true
		link.scale = Vector2.ONE * ZOOM
		add_child(link)
		move_child(_ball, -1)      # 같은 자리에서는 쇠공이 고리를 가립니다
		_links.append(link)
	seen = seen.snapped(Vector2.ONE * ZOOM)
	_links[i].visible = true
	_links[i].position = Vector2(seen.x, ground)
	_links[i].offset = Vector2(0, (seen.y - ground) / ZOOM)
	_links[i].region_rect = Rect2(roundi(fposmod(angle, PI) / (PI / WAYS)) % WAYS * LINK, i % 2 * LINK, LINK, LINK)


func _paint_shadow() -> void:
	if _size <= 0.0:
		return
	_ball.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	_ball.draw_circle(Vector2.ZERO, 27.0 * _size, Color(0.03, 0.02, 0.05, 0.42 * _size))


## 빠르게 지나간 자리에 남는 옅은 자국. 꼬리로 갈수록 가늘고 흐립니다. 도트에 맞춰 2px 칸으로 채웁니다.
func _paint_streak(on: Node2D, front: bool) -> void:
	var sides: Array[Vector2] = []
	for i in _past.size():
		var way: Vector2 = _past[mini(i + 1, _past.size() - 1)][0] - _past[maxi(i - 1, 0)][0]
		sides.append(way.orthogonal().normalized() * WIDE * 0.5 * (1.0 - _past[i][1] / KEEP))
	for i in range(1, _past.size()):
		if _past[i][3] != front:
			continue
		var from: Vector2 = _past[i - 1][0] - on.position
		var to: Vector2 = _past[i][0] - on.position
		var fresh: float = 1.0 - _past[i][1] / KEEP
		var power: float = _past[i][2]
		_fill(on, [from + sides[i - 1], to + sides[i], to - sides[i], from - sides[i - 1]], Color(TINT, 0.46 * power * ceilf(fresh * 4.0) / 4.0))
		if fresh > 0.35:      # 가운데의 밝은 심
			var thin := 0.3
			_fill(on, [from + sides[i - 1] * thin, to + sides[i] * thin, to - sides[i] * thin, from - sides[i - 1] * thin], Color(1, 1, 1, 0.34 * power * ceilf(fresh * 3.0) / 3.0))


## 네 점으로 된 볼록한 모양을 2px 칸으로 채웁니다. 이웃한 모양과 겹치거나 벌어지지 않습니다.
func _fill(on: Node2D, points: Array[Vector2], color: Color) -> void:
	var top := minf(minf(points[0].y, points[1].y), minf(points[2].y, points[3].y))
	var bottom := maxf(maxf(points[0].y, points[1].y), maxf(points[2].y, points[3].y))
	var y := ceilf(top / 2.0 - 0.5) * 2.0 + 1.0
	while y < bottom:
		var left := INF
		var right := -INF
		for i in 4:
			var a := points[i]
			var b := points[(i + 1) % 4]
			if (a.y <= y) != (b.y <= y):
				var x := a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y)
				left = minf(left, x)
				right = maxf(right, x)
		if right > left:
			var x0 := ceilf(left / 2.0 - 0.5) * 2.0
			var x1 := ceilf(right / 2.0 - 0.5) * 2.0
			if x1 > x0:
				on.draw_rect(Rect2(x0, y - 1.0, x1 - x0, 2.0), color)
		y += 2.0
