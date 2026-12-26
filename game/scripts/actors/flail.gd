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
const KEEP := 0.13         # 지나간 자국이 남는 시간
const WIDE := 34.0         # 지나간 자국의 폭

## 쇠공이 지나간 자국을 그리는 바닥의 층. 우두머리가 바닥 층에 넣습니다.
var streak := Node2D.new()

var _ball := Node2D.new()
var _face := Sprite2D.new()
var _links: Array[Sprite2D] = []
var _size := 1.0           # 쇠공 그림자의 크기
var _rolled := 0.0
var _was := Vector2.INF
var _past: Array = []      # 지나간 자국 [화면의 자리, 지난 시간]


func _init() -> void:
	y_sort_enabled = true
	_face.scale = Vector2.ONE * ZOOM
	_face.region_enabled = true
	_ball.draw.connect(_paint_shadow)
	_ball.add_child(_face)
	add_child(_ball)
	var clear := CanvasItemMaterial.new()
	clear.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	streak.material = clear
	streak.draw.connect(_paint_streak)


## 손잡이의 끝(바닥의 자리 hand, 높이 hand_up)에서 쇠공(바닥의 자리 at, 바닥에서 뜬 높이 lift)까지 사슬을 놓습니다.
## sag 는 사슬의 가운데가 처지는 높이, stuck 은 쇠공이 땅에 박혔는지, fast 는 지나간 자국을 남기는지입니다.
func lay(hand: Vector2, hand_up: float, at: Vector2, lift: float, sag: float, stuck: bool, fast: bool, dt: float) -> void:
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
	if fast:
		_past.append([at - Vector2(0, lift + MIDDLE), 0.0])
	elif not _past.is_empty() and _past[-1][1] > 0.05:
		_past.clear()
	streak.queue_redraw()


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


## 빠르게 지나간 자리에 남는 옅은 자국. 꼬리로 갈수록 가늘고 흐립니다.
func _paint_streak() -> void:
	for i in range(1, _past.size()):
		var from: Vector2 = _past[i - 1][0]
		var to: Vector2 = _past[i][0]
		if from.distance_to(to) < 1.0:
			continue
		var side := (to - from).orthogonal().normalized() * WIDE * 0.5
		var old: float = 1.0 - _past[i - 1][1] / KEEP
		var new: float = 1.0 - _past[i][1] / KEEP
		var tint := Color(0.90, 0.88, 0.94)
		streak.draw_polygon([from + side * old, to + side * new, to - side * new, from - side * old],
			[Color(tint, 0.42 * old), Color(tint, 0.42 * new), Color(tint, 0.42 * new), Color(tint, 0.42 * old)])
