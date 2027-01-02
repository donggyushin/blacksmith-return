class_name FirstLight
extends Node2D
## 북쪽 길의 마지막 아침, 얼어붙은 호수 너머로 해가 뜨는 순간의 빛(맵 blizzard_pass. 켜는 때는 pass_camp.gd 의 "sunrise" 가 정합니다). 차례는 이렇습니다:
##   1. 해가 먼 산등성이 위로 고개를 내밉니다(disc). 땅은 아직 해 뜨기 전의 푸른빛이고 먼 풍경만 아침이 됩니다(때 "brink")
##   2. 금빛이 지평선에서부터 얼음 위로 뻗어 옵니다(lake.gd 의 sunny)
##   3. 벼랑에 닿은 햇빛의 선이 눈밭을 오른쪽 위에서 왼쪽 아래로 쓸고 지나갑니다(swept). 지나간 자리에서는 사람과 나무의 그림자가 푸르게 길게 눕고, 몸의 윤곽 위쪽에 볕이 맺힙니다
##   4. 다 지나가면 온 하늘빛이 그 빛이 되고(때 "sunup"), 눈이 반짝입니다
##
## 햇빛의 선은 셋째 날의 해돋이(sunrise.gd)와 같은 방법입니다. 둘레를 비추는 다른 빛과 같은 셈으로 그려(Glows.also) 사람도 땅과 함께 밝아집니다.
## 누운 그림자는 넷째 날의 것(long_shade.gd)과 같은 셰이더이고, 쪽이 반대이며, 멀어질수록 옅습니다. 해가 거의 지평선에 있어 이쪽으로 길게 뻗습니다.

const ON_GROUND := preload("res://assets/shaders/long_shade.gdshader")
const RISE := 3.0                     # 해가 다 나오는 데 걸리는 시간
const LAG := 2.1                      # 해가 오르기 시작해서 빛이 벼랑에 닿기까지
const SWEEP := 860.0                  # 눈밭을 쓸고 가는 빠르기(1초에)
const WAY := Vector2(-0.78, 0.62)     # 햇빛의 선이 가는 쪽
const FRONT := 460.0                  # 그 앞이 흐린 폭
const GROUND := 960.0                 # 벼랑의 줄. 이보다 북쪽에는 땅이 없습니다
const LAID := Vector2(1.45, -1.05)    # 누운 그림자: 몸에서 1px 내려올 때 땅에서 가는 만큼
const DIM := Color(0.74, 0.845, 1.0)  # 그늘의 빛깔. 해가 뜨기 전의 하늘빛을 뜬 뒤의 것으로 나눈 것이라, 그늘진 눈은 아까의 빛깔 그대로입니다
const FAINT := 0.34                   # 가장 먼 끝의 진하기
const FAR_END := 210.0                # 그 끝까지의 높이(몸에서 잰 것)
const STRIP := 15.0                   # 그림자를 나누는 토막
const RIM := 0.30                     # 몸의 윤곽에 맺히는 볕의 세기
const RINGS := [[1700.0, 0.12, Color(1.0, 0.55, 0.34)], [620.0, 0.15, Color(1.0, 0.64, 0.36)], [230.0, 0.26, Color(1.0, 0.78, 0.48)], [92.0, 0.85, Color(1.0, 0.94, 0.80)]]      # 해의 둘레에 번지는 빛 [너비, 세기, 빛깔]

var world: Fight
var swept := -INF         # 햇빛의 선이 떠난 자리(_from)에서부터 나아간 거리
var disc := 0.0           # 해의 눈부심 0~1
var up := false           # 다 쓸고 지나가 온 땅이 환한지
var _from := Vector2.ZERO
var _shade := Node2D.new()
var _soft: Texture2D
var _trees: Array[Prop] = []      # 땅의 그림에 구워 둔 나무들(보이지 않음). 그림자만 눕힙니다
var _things: Array[Prop] = []
var _t := 0.0


## trees 는 땅의 그림에 구워져 있어 물건으로는 없는 나무들입니다.
func setup(world_: Fight, trees: Array[Prop]) -> void:
	world = world_
	_trees = trees
	_soft = Host._round()
	_shade.material = ShaderMaterial.new()
	_shade.material.shader = ON_GROUND
	_shade.draw.connect(_lie)
	world.add_child(_shade)
	world.move_child(_shade, world.people_layer().get_index())
	material = CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	world.add_child(self)
	world.move_child(self, world.glows.get_index() + 1)
	world.glows.also(_cast)
	clear()


func clear() -> void:
	swept = -INF
	disc = 0.0
	up = false
	visible = false
	_shade.visible = false
	for one in _people():
		one.figure.light(0.0)


## 해가 뜹니다. move 는 이야기가 그칠 수 있는 움직임을 돌려주는 함수(stage.gd 의 later)입니다.
func rise(move: Callable) -> void:
	clear()
	visible = true
	_shade.visible = true
	world.daylight.turn("brink", RISE)
	var room := world.shown().grow_individual(500, 0, 300, 400)      # 쓸고 지나가는 동안에도 카메라가 물러납니다
	_from = Vector2(room.end.x, GROUND)
	var far := reach(Vector2(room.position.x, room.end.y)) + FRONT
	room = room.grow_side(SIDE_RIGHT, 700)      # 빛이 먼저 닿아 있는 오른쪽의 물건도 그림자를 눕힙니다
	_things = _trees.duplicate()
	for prop in world.props:
		if prop.visible and not prop.broken and room.has_point(prop.position) and prop.position.y > GROUND:
			_things.append(prop)
	(move.call() as Tween).tween_property(self, "disc", 1.0, 1.9).set_delay(RISE * Lake.PEEK)
	var sweep: Tween = move.call()
	sweep.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)      # 그리기 전에 움직여야, 빛을 하늘빛으로 넘기는 순간에 한 장이 번쩍이지 않습니다
	sweep.tween_interval(LAG)
	sweep.tween_method(func(x: float) -> void: swept = x, 0.0, far, far / SWEEP)
	sweep.tween_callback(func() -> void:
		swept = -INF
		up = true
		world.daylight.turn("sunup"))
	(move.call() as Tween).tween_property(world.breeze, "glitter", 1.0, 2.4).set_delay(LAG + 1.2)


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	queue_redraw()
	_shade.queue_redraw()
	for one in _people():
		one.figure.light(RIM * lit(one.position))


func _people() -> Array:
	var out: Array = [world.hero]
	out.append_array(world.party.mates)
	out.append_array(world.town.folk.values())
	return out


## 햇빛의 선이 at 에 닿으려면 얼마나 나아가야 하는지.
func reach(at: Vector2) -> float:
	return (at - _from).dot(WAY.normalized())


## 그 자리에 햇빛이 든 정도 0~1.
func lit(at: Vector2) -> float:
	return 1.0 if up else 0.0 if swept <= -INF else smoothstep(swept, swept - FRONT, reach(at))


## 온 눈밭을 쓸고 지나가는 햇빛(glows.gd 가 부릅니다).
func _cast(on: Node2D) -> void:
	if swept <= -INF:
		return
	var sky := world.sky.color
	var after: Color = Daylight.HOURS.sunup[0]
	var light := Color(maxf(after.r - sky.r, 0.0), maxf(after.g - sky.g, 0.0), maxf(after.b - sky.b, 0.0))
	var way := WAY.normalized()
	var side := way.orthogonal() * 4000.0
	var head := _from + way * swept
	var edge := head - way * FRONT
	var back := head - way * 6000.0
	on.draw_polygon([back - side, back + side, edge + side, edge - side], [light, light, light, light])
	on.draw_polygon([edge - side, edge + side, head + side, head - side], [light, light, Color.BLACK, Color.BLACK])


## 해의 둘레에 번지는 빛. 지평선을 따라 가늘게 눕기도 합니다.
func _draw() -> void:
	if disc <= 0.0:
		return
	var sun := world.vista.sun()
	var beat := 0.97 + 0.03 * sin(_t * 1.3)
	for ring: Array in RINGS:
		var wide: float = ring[0] * lerpf(0.45, 1.0, disc) * beat
		draw_texture_rect(_soft, Rect2(sun - Vector2(wide, wide) * 0.5, Vector2(wide, wide)), false, Color(ring[2], ring[1] * disc))
	var long := 1500.0 * disc * beat
	draw_texture_rect(_soft, Rect2(sun - Vector2(long, 26) * 0.5, Vector2(long, 26)), false, Color(1.0, 0.80, 0.56, 0.24 * disc))


# --- 누운 그림자 ---

func _lie() -> void:
	for prop in _things:
		var sprite := prop._sprite
		var size := sprite.texture.get_size()
		_lay(sprite.texture, Rect2(Vector2.ZERO, size), Rect2(sprite.offset, size * Vector2(-1.0 if sprite.flip_h else 1.0, 1.0)), prop.position, lit(prop.position))
	for one in _people():
		var sprite: Sprite2D = one.figure._sprite
		if one.visible and one.figure.visible and sprite.region_enabled:
			var cell := sprite.region_rect
			_lay(sprite.texture, cell, Rect2(sprite.offset * sprite.scale, cell.size * sprite.scale * Vector2(-1.0 if sprite.flip_h else 1.0, 1.0)), one.position, lit(one.position) * one.modulate.a)


## 그림 texture 의 네모 cell 을 at 에 눕힙니다. to 는 발에서 잰 네모(너비가 음수면 뒤집음)입니다. 가로로 토막을 내어 머리 쪽으로 갈수록 옅게 합니다.
func _lay(texture: Texture2D, cell: Rect2, to: Rect2, at: Vector2, much: float) -> void:
	if much <= 0.0:
		return
	_shade.draw_set_transform_matrix(Transform2D(Vector2(1, 0), LAID, at))
	var many := ceili(to.size.y / STRIP)
	for i in many:
		var a := float(i) / many
		var high := -(to.position.y + to.size.y * (a + 0.5 / many))      # 발에서 이 토막까지의 높이
		if high < -STRIP:      # 발보다 아래에는 아무것도 그려져 있지 않습니다
			break
		var thick := much * lerpf(1.0, FAINT, clampf(high / FAR_END, 0.0, 1.0))
		_shade.draw_texture_rect_region(texture, Rect2(to.position + Vector2(0, to.size.y * a), Vector2(to.size.x, to.size.y / many)), Rect2(cell.position + Vector2(0, cell.size.y * a), Vector2(cell.size.x, cell.size.y / many)), Color(DIM, thick))
