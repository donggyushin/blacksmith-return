class_name Sunrise
extends Node2D
## 셋째 날의 해돋이(맵 frost_field. 켜고 끄는 때는 world/frost_field.gd 가 정합니다). 동쪽 벽의 색유리가 위에서부터 환해지고(pane), 유리를 지난 햇빛이 창 밑에서부터 바닥에 색색으로 길게 눕습니다(spill).
## 그리고 산등성이로 해가 솟아(disc), 햇빛의 선이 온 들판을 오른쪽 위에서 왼쪽 아래로 쓸고 지나갑니다(sweep).
##
## 바닥의 빛과 햇빛의 선은 둘레를 비추는 다른 빛과 같은 셈으로 그려(Glows.also), 그 자리에 앉은 사람도 같은 빛깔로 물듭니다. 창의 유리와 공기의 빛줄기는 그 위에 얹습니다.
## 그림은 tools/art/frost_glass.py 가 굽습니다. 창의 조각마다 켜진 그림은 props/wall_glass_<k>_lit.png 이고, 다 환해진 뒤에는 물건이 스스로 켜고 있습니다(Prop.shine).

const BEAM := preload("res://assets/map/glass_beam.png")      # 유리를 지난 햇빛. 앞에서 본 유리의 모양이고 둘레의 PAD 만큼은 비어 있습니다
const SHAFT := preload("res://assets/map/glass_shaft.png")
const BLOOM := preload("res://assets/map/glass_bloom.png")
const PAD := 24.0
## 앞에서 본 유리의 점 (u, v) 가 바닥의 어디에 비치는지: 시작하는 자리, 오른쪽으로 1px, 아래로 1px. frost_glass.py 의 FLOOR 와 같습니다.
const FLOOR := [Vector2(3017, 2182), Vector2(1.0, 0.5), Vector2(2.67, -1.23)]
const AIR := Rect2(2980, 1080, 1600, 1300)      # 빛줄기의 그림이 덮는 네모(frost_glass.py 의 AIR)
const HALO := 80.0                              # 번지는 빛의 그림이 벽의 그림보다 넓은 만큼
const SOFT := 110.0                             # 바닥에 눕는 빛의 앞이 흐린 폭(유리의 px)
const EDGE := 150.0                             # 유리에 드는 빛의 앞이 흐린 폭
const POWER := 0.92                             # 바닥에 눕는 빛의 세기
const WAY := Vector2(-0.91, 0.415)              # 햇빛의 선이 가는 쪽
const FRONT := 420.0                            # 그 앞이 흐린 폭
const WARM := Color(1.0, 0.86, 0.62)
const BACKLIT := Color(0.62, 0.66, 0.92)        # 해를 등진 예배당의 벽은 그늘로 남습니다. 그래야 색유리가 빛납니다
const BREATH := 2.2                             # 무너진 갑옷에서 이는 서리 먼지가 스러지기까지

var world: Fight
## 색유리가 위에서부터 환해진 만큼과, 바닥의 빛이 창 밑에서부터 누운 만큼, 공기에 보이는 빛줄기의 세기(모두 0~1).
var pane := 0.0
var spill := 0.0
var haze := 0.0
## 산등성이에 뜬 해의 눈부심(0~1).
var disc := 0.0
## 햇빛의 선이 떠난 자리(origin)에서부터 나아간 거리(맵의 px)와, 지나간 뒤의 하늘빛. 음의 무한이면 아직 뜨지 않았습니다.
var swept := -INF
var origin := Vector2.ZERO
var after := Color.WHITE
## 예배당의 벽이 해를 등지고 있는지. 온 들판을 보여 주는 동안에만 켭니다.
var backlit := false
var _slices: Array = []      # 벽의 조각마다 [물건, 유리를 켠 그림]
var _glass := Node2D.new()
var _air := Node2D.new()
var _soft: Texture2D
var _motes: Array = []
var _walls: Array[Prop] = []
var _frost: Array = []       # 서리 먼지 [자리, 지난 시간, 크기]
var _wall := Vector2.ZERO    # 벽의 그림의 왼쪽 위
var _t := 0.0


func setup(world_: Fight) -> void:
	world = world_
	world.add_child(self)
	world.move_child(self, world.glows.get_index() + 1)
	world.glows.also(_cast)
	for prop in world.props:
		if prop.house:
			_walls.append(prop)
		if prop.kind.begins_with("wall_glass_"):
			_slices.append([prop, load(Prop.DIR % (prop.kind + "_lit.png"))])
	_wall = _slices[0][0].frame().position
	_soft = Host._round()
	for row: Array in [[_glass, CanvasItemMaterial.BLEND_MODE_MIX, _draw_glass], [_air, CanvasItemMaterial.BLEND_MODE_ADD, _draw_air]]:
		var layer: Node2D = row[0]
		layer.material = CanvasItemMaterial.new()
		layer.material.blend_mode = row[1]
		layer.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		layer.draw.connect(row[2])
		add_child(layer)
	_air.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for i in 70:      # 빛줄기 속에 떠다니는 먼지 [유리의 어디를 지난 빛인지, 창에서 바닥까지의 어디쯤인지, 느린 정도, 때]
		_motes.append([Vector2(dice.randf_range(10, 250), dice.randf_range(40, 390)), dice.randf_range(0.25, 0.97), dice.randf_range(0.6, 1.4), dice.randf() * TAU])


## 모두 끕니다.
func clear() -> void:
	pane = 0.0
	spill = 0.0
	haze = 0.0
	disc = 0.0
	swept = -INF
	backlit = false
	_frost.clear()
	step(0.0)


## 해가 다 떠서 창과 바닥이 환한 모습.
func full() -> void:
	pane = 1.0
	spill = 1.0
	haze = 0.8
	disc = 0.0
	swept = -INF
	backlit = false
	_frost.clear()
	step(0.0)


## at 에서 서리 먼지가 햇빛을 받으며 피어오릅니다.
func breathe(at: Vector2, big := 1.0) -> void:
	_frost.append([at, 0.0, big * randf_range(0.8, 1.25)])


func step(dt: float) -> void:
	_t += dt
	for prop in _walls:
		var much := 0.0 if not backlit else 1.0 if swept <= -INF else 1.0 - smoothstep(swept - FRONT, swept, reach(prop.position))
		prop.modulate = Color.WHITE.lerp(BACKLIT, much)
	for puff: Array in _frost:
		puff[1] += dt
	_frost = _frost.filter(func(puff: Array) -> bool: return puff[1] < BREATH)
	for slice: Array in _slices:
		slice[0].shine(1.0 if pane >= 1.0 else 0.0)
	_glass.visible = pane > 0.0 and pane < 1.0
	_air.visible = pane > 0.0 or haze > 0.0 or disc > 0.0 or not _frost.is_empty()
	if _glass.visible:
		_glass.queue_redraw()
	if _air.visible:
		_air.queue_redraw()


## 햇빛의 선이 at 에 닿으려면 origin 에서 얼마나 나아가야 하는지.
func reach(at: Vector2) -> float:
	return (at - origin).dot(WAY.normalized())


## 유리의 점 (u, v) 를 지난 빛이 바닥에 닿는 자리.
static func landing(u: float, v: float) -> Vector2:
	return FLOOR[0] + FLOOR[1] * u + FLOOR[2] * v


# --- 바닥에 눕는 빛과 햇빛의 선(Glows 가 부릅니다) ---

func _cast(on: Node2D) -> void:
	if spill > 0.0:
		var size := BEAM.get_size()
		var low := size.y - PAD
		var front := lerpf(low, -PAD - SOFT, spill)      # 빛의 앞. 창 밑(아래쪽)에서 시작해 유리의 꼭대기가 비치는 데까지 갑니다
		const ROWS := 14
		for i in ROWS:
			var a := lerpf(-PAD, low, float(i) / ROWS)
			var b := lerpf(-PAD, low, float(i + 1) / ROWS)
			var tints: Array[Color] = []
			for v: float in [a, b]:
				var much := smoothstep(front, front + SOFT, v) * POWER
				tints.append(Color(much, much, much))
			if tints[1].r <= 0.0:
				continue
			on.draw_polygon([landing(-PAD, a), landing(size.x - PAD, a), landing(size.x - PAD, b), landing(-PAD, b)], [tints[0], tints[0], tints[1], tints[1]],
				[Vector2(0, (a + PAD) / size.y), Vector2(1, (a + PAD) / size.y), Vector2(1, (b + PAD) / size.y), Vector2(0, (b + PAD) / size.y)], BEAM)
	if swept > -INF:
		var sky := world.sky.color
		var light := Color(maxf(after.r - sky.r, 0.0), maxf(after.g - sky.g, 0.0), maxf(after.b - sky.b, 0.0))
		var way := WAY.normalized()
		var side := way.orthogonal() * 4000.0
		var head := origin + way * swept
		var edge := head - way * FRONT
		var back := head - way * 6000.0
		on.draw_polygon([back - side, back + side, edge + side, edge - side], [light, light, light, light])
		on.draw_polygon([edge - side, edge + side, head + side, head - side], [light, light, Color.BLACK, Color.BLACK])


# --- 유리와 공기 ---

## 유리가 위에서부터 환해지는 동안. 다 환해지면 물건마다 스스로 켭니다.
func _draw_glass() -> void:
	for slice: Array in _slices:
		var art: Texture2D = slice[1]
		var size := art.get_size()
		var home: Vector2 = slice[0].frame().position
		var slant := (home.x - _wall.x) * 0.5      # 벽을 따라 비스듬히 내려옵니다
		var front := lerpf(40.0, size.y + EDGE, pane)
		var rows := [0.0, clampf(front - EDGE + slant, 0.0, size.y), clampf(front + slant, 0.0, size.y)]
		for i in 2:
			var a: float = rows[i]
			var b: float = rows[i + 1]
			if b - a < 0.5:
				continue
			var tints: Array[Color] = []
			for y: float in [a, b]:
				tints.append(Color(1, 1, 1, 1.0 - clampf((y - rows[1]) / EDGE, 0.0, 1.0)))
			_glass.draw_polygon([home + Vector2(0, a), home + Vector2(size.x, a), home + Vector2(size.x, b), home + Vector2(0, b)], [tints[0], tints[0], tints[1], tints[1]],
				[Vector2(0, a / size.y), Vector2(1, a / size.y), Vector2(1, b / size.y), Vector2(0, b / size.y)], art)


func _draw_air() -> void:
	if pane > 0.0:
		_air.draw_texture_rect(BLOOM, Rect2(_wall - Vector2(HALO, HALO), BLOOM.get_size() * 4.0), false, Color(1, 1, 1, 0.42 * pane * (0.95 + 0.05 * sin(_t * 0.7))))
	if haze > 0.0:
		_air.draw_texture_rect(SHAFT, AIR, false, Color(1, 1, 1, 0.40 * haze * (0.93 + 0.07 * sin(_t * 0.43))))
		for mote: Array in _motes:
			var t := _t * 0.11 * float(mote[2]) + float(mote[3])
			var glass: Vector2 = mote[0] + Vector2(18.0 * sin(t * 2.1), 14.0 * cos(t * 1.7))
			var at := _wall + Vector2(81.0 + glass.x, 89.0 + 0.5 * glass.x + 0.835 * glass.y)      # 유리 위의 자리
			at = at.lerp(landing(glass.x, glass.y), clampf(mote[1] + 0.02 * sin(t * 3.0), 0.0, 1.0))
			var much := haze * (0.25 + 0.75 * pow(0.5 + 0.5 * sin(t * 9.0), 3.0))
			_air.draw_rect(Rect2((at * 0.5).round() * 2.0, Vector2(2, 2) if mote[2] < 1.1 else Vector2(3, 3)), Color(WARM, 0.85 * much))
	for puff: Array in _frost:
		var x: float = puff[1] / BREATH
		var wide: float = float(puff[2]) * lerpf(70.0, 250.0, 1.0 - (1.0 - x) * (1.0 - x))
		var at: Vector2 = puff[0] + Vector2(-34.0 * x, -26.0 - 70.0 * x)
		_air.draw_texture_rect(_soft, Rect2(at - Vector2(wide, wide * 0.7) * 0.5, Vector2(wide, wide * 0.7)), false, Color(1.0, 0.93, 0.84, 0.24 * minf(x * 9.0, 1.0) * (1.0 - x)))
	if disc > 0.0:
		var sun := world.vista.sun()
		var beat := 0.96 + 0.04 * sin(_t * 1.3)
		for ring: Array in [[2300.0, 0.17, Color(1.0, 0.62, 0.34)], [980.0, 0.30, Color(1.0, 0.70, 0.40)], [380.0, 0.55, Color(1.0, 0.82, 0.55)], [150.0, 1.0, Color(1.0, 0.96, 0.84)]]:
			var wide: float = ring[0] * lerpf(0.5, 1.0, disc) * beat
			_air.draw_texture_rect(_soft, Rect2(sun - Vector2(wide, wide) * 0.5, Vector2(wide, wide)), false, Color(ring[2], ring[1] * disc))
