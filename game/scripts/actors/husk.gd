class_name Husk
extends Node2D
## 이야기에 나오는 빈 갑옷 한 벌(북쪽 길의 셋째 날). 싸우는 갑옷은 actors/armour.gd, 들판에 줄지어 선 것은 world/host.gd 이고, 이것은 연출이 장을 골라 움직입니다.
## 그림은 싸우는 갑옷과 같은 시트(assets/characters/armour_*)입니다. 투구 속의 푸른빛은 그 시트의 glow.json(동작마다 [줄][장] 의 틈의 자리)을 따라 그 위에 얹습니다.
## 창 갑옷은 투구를 떨어뜨릴 수 있습니다(lose_helm). 바닥의 투구를 찾아 쓰는 동작(refit)의 첫 장을 몸과 투구로 갈라, 투구만 날려 굴립니다.

const FOOT := {"armour_chief": Vector2(128, 200)}      # 칸 안에서 발이 놓인 자리. 적지 않은 것은 (128, 212) 입니다
const ZOOM := {"armour_chief": 2.0}
const LAP := 92.0                       # 걷는 그림의 한 바퀴에 가는 거리(남쪽). 크게 그리는 것은 그만큼 더 갑니다
const COLD := Color("8fd0ff")
const HELM := Rect2(179, 182, 39, 39)   # refit 의 첫 장에서, 바닥에 떨어져 있는 투구
const WORN := Vector2(1, -152)          # 머리에 쓴 투구의 가운데(발에서)
const FELL := Vector2(70.5, -10.5)      # 바닥에 멎은 투구의 가운데
const ROUND := 17.0                     # 투구의 반지름. 구른 만큼 돕니다
## 투구가 날아가 구르는 길 [끝나는 초, 그때의 x, 그 사이에 뜨는 높이]. 소리 helm_roll 이 튀는 때에 맞췄습니다. 맨 끝에서는 구르다가 조금 되돌아와 멎습니다.
const TUMBLE := [[0.44, 36.0, 56.0], [0.87, 76.0, 32.0], [1.07, 86.0, 8.0], [1.45, 94.0, 0.0], [2.20, 70.5, 0.0]]

static var _eyes := {}                  # 종류 → glow.json
static var _disc: GradientTexture2D

var world: Fight
var kind := ""
var figure := Figure.new()
var facing := Vector2.DOWN
## 투구 속의 푸른빛의 세기 0~1.
var lit := 0.0
## 발밑의 그늘의 진하기 0~1. 땅의 그림에 그늘이 구워진 자리에 선 동안에는 0 입니다.
var shade := 1.0
var _acts := ["still", 0]
var _to := Vector2.INF
var _pace := 0.0
var _lap := 0.0
var _gait := "walk"
var _roll := -1.0                       # 투구가 날아간 뒤의 시간. 음수면 떨어뜨리지 않았습니다
var _jolt := 0.0
var _parts := Node2D.new()              # 투구가 구르는 동안의 몸과 투구
var _visor := Node2D.new()


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	figure.foot = FOOT.get(kind, Vector2(128, 212))
	figure.zoom = ZOOM.get(kind, 1.0)
	add_child(figure)
	figure.setup(kind, true)
	_parts.draw.connect(_draw_parts)
	_parts.material = Figure.plain()
	add_child(_parts)
	_visor.material = CanvasItemMaterial.new()
	_visor.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_visor.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_visor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_visor.draw.connect(_draw_visor)
	add_child(_visor)
	pose("still", 0)


## 그 장을 보이고 멈춥니다.
func pose(motion: String, frame := 0) -> void:
	_acts = [motion, frame]
	_show()


## to 까지 1초에 pace(px)로 걸어갑니다.
func walk(to: Vector2, pace: float, gait := "walk") -> void:
	_to = to
	_pace = pace
	_gait = gait
	facing = (to - position).normalized()


func arrived() -> bool:
	return _to == Vector2.INF


## 걷던 것을 그만둡니다.
func halt() -> void:
	_to = Vector2.INF


## 투구가 떨어져 날아가 구릅니다.
func lose_helm() -> void:
	_roll = 0.0
	pose("refit", 0)


## 투구가 다 굴러 멎었는지.
func settled() -> bool:
	return _roll < 0.0 or _roll >= TUMBLE[-1][0]


## sec 초 동안 잘게 떱니다.
func rattle(sec := 0.42) -> void:
	_jolt = sec


func step(dt: float) -> void:
	_jolt = maxf(0.0, _jolt - dt)
	if _roll >= 0.0:
		_roll += dt
	if _to != Vector2.INF:
		var gap := _to - position
		var go := minf(_pace * dt, gap.length())
		position += gap.normalized() * go
		var before := _lap
		_lap = fposmod(_lap + go / (LAP * figure.zoom), 1.0)
		if (before < 0.5) != (_lap < 0.5):      # 한 걸음마다 쇠 발소리
			Sound.play("brute_step", -11.0 if figure.zoom < 1.5 else -2.0, 0.08)
			if figure.zoom > 1.5:
				world.shake(4.0)
		_acts = [_gait, int(_lap * figure.row_frames(_gait, _way(_gait)))]
		if gap.length() <= go + 0.01:
			_to = Vector2.INF
			_acts = [_gait, 0]
	_show()


## 그 동작에 지금 보는 쪽의 그림이 없으면 남쪽의 것을 씁니다.
func _way(motion: String) -> Vector2:
	return facing if figure.row_frames(motion, facing) > 0 else Vector2.DOWN


func _show() -> void:
	figure.show_frame(_acts[0], _acts[1], _way(_acts[0]))
	figure.position.x = roundf(3.0 * sin(_jolt * 90.0) * minf(_jolt / 0.42, 1.0))
	var rolls := _roll >= 0.0 and not settled()
	figure.visible = not rolls
	_parts.visible = rolls
	_parts.queue_redraw()
	_visor.queue_redraw()
	queue_redraw()


# --- 떨어지는 투구 ---

## 날아간 지 sec 초일 때의 [투구의 가운데(발에서), 돈 각도, 바닥에서 뜬 높이].
static func tumble(sec: float) -> Array:
	var from := Vector2(0.0, WORN.x)      # [시작한 초, 그때의 x]
	for leg: Array in TUMBLE:
		if sec >= leg[0]:
			from = Vector2(leg[0], leg[1])
			continue
		var x: float = (sec - from.x) / (leg[0] - from.x)
		if leg[2] <= 0.0:      # 구르는 동안은 차츰 느려집니다
			x = 1.0 - (1.0 - x) * (1.0 - x) if leg != TUMBLE[-1] else smoothstep(0.0, 1.0, x)
		var at: float = lerpf(from.y, leg[1], x)
		var up: float = 4.0 * leg[2] * x * (1.0 - x) + (lerpf(FELL.y - WORN.y, 0.0, x) if leg == TUMBLE[0] else 0.0)
		var spin: float = (at - FELL.x) / ROUND if sec >= TUMBLE[2][0] else lerpf(PI * 0.25, (TUMBLE[2][1] - FELL.x) / ROUND + TAU, sec / TUMBLE[2][0])
		return [Vector2(at, FELL.y - up), spin, up]
	return [FELL, 0.0, 0.0]


func _draw_parts() -> void:
	if not _parts.visible:
		return
	var sheet := Figure.sheet(kind, "refit")
	var foot := figure.foot
	for part: Rect2 in [Rect2(0, 0, Figure.CELL, HELM.position.y), Rect2(0, HELM.position.y, HELM.position.x, Figure.CELL - HELM.position.y)]:
		_parts.draw_texture_rect_region(sheet, Rect2(part.position - foot + Vector2(figure.position.x, 0), part.size), part)
	var helm := tumble(_roll)
	_parts.draw_set_transform(helm[0].round(), helm[1])
	_parts.draw_texture_rect_region(sheet, Rect2(-HELM.size * 0.5, HELM.size), HELM)
	_parts.draw_set_transform(Vector2.ZERO)


# --- 투구 속의 빛과 그늘 ---

## 지금 그린 장에서 투구의 틈이 있는 자리(발에서 잰 px). 등을 보이거나 가려졌으면 INF 입니다.
func _eye() -> Vector2:
	if not _eyes.has(kind):
		var path := "res://assets/characters/%s/glow.json" % kind
		_eyes[kind] = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	var rows: Array = _eyes[kind].get(figure.shown[0], [])
	if figure.shown[1] >= rows.size() or figure.shown[2] >= rows[figure.shown[1]].size() or rows[figure.shown[1]][figure.shown[2]] == null:
		return Vector2.INF
	var at: Array = rows[figure.shown[1]][figure.shown[2]]
	return (Vector2(at[0], at[1]) - figure.foot - Vector2.ONE * (Figure.cell(kind, figure.shown[0]) - Figure.CELL) * 0.5) * figure.zoom + figure.position


func _draw_visor() -> void:
	var eye := _eye()
	if lit <= 0.01 or eye == Vector2.INF or not figure.visible:
		return
	if _disc == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
		_disc = GradientTexture2D.new()
		_disc.gradient = fade
		_disc.width = 64
		_disc.height = 64
		_disc.fill = GradientTexture2D.FILL_RADIAL
		_disc.fill_from = Vector2(0.5, 0.5)
		_disc.fill_to = Vector2(1.0, 0.5)
	for ring: Array in [[Vector2(30, 14), 0.9], [Vector2(74, 50), 0.42], [Vector2(150, 110), 0.16]]:
		var size: Vector2 = ring[0] * lerpf(0.75, 1.25, lit) * figure.zoom
		_visor.draw_texture_rect(_disc, Rect2(eye - size * 0.5, size), false, Color(COLD, float(ring[1]) * lit * modulate.a))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 38.0 * figure.zoom, Color(0.03, 0.02, 0.05, 0.40 * shade * modulate.a))
	if _parts.visible:
		var helm := tumble(_roll)
		var low := clampf(1.0 - helm[2] / 170.0, 0.2, 1.0)
		draw_circle(Vector2(helm[0].x, 4.0), 17.0 * low, Color(0.03, 0.02, 0.05, 0.34 * low))
	draw_set_transform(Vector2.ZERO)
