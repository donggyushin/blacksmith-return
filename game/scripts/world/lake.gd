class_name Lake
extends Node2D
## 눈보라의 고개의 마루에서 내려다보이는 얼어붙은 호수의 빛(horizon.gd 의 SETS 의 "lake"). 먼 풍경의 그림 바로 위에 붙고, 자리는 모두 그 그림(lake_far)의 점입니다.
## 얼음 한가운데의 마을에서 불빛이 하나씩 켜집니다. 켜진 수는 이야기가 정하고(vista.gd 의 lamps), 차례는 json 에 적힌 차례입니다. 켜지는 순간 한 번 환하게 피었다가 잦아들고, 얼음에 비친 빛은 마을 쪽에서부터 이쪽으로 뻗어 옵니다.
## 얼음이라 물처럼 출렁이지 않습니다: 비친 빛의 자리는 그대로이고 밝기만 조금씩 흔들립니다.
## 불이 켜진 집은 조금 뒤에 굴뚝에서 연기가 오릅니다. 해가 솟으면(gold) 금빛이 지평선에서부터 얼음 위로 길게 뻗어 옵니다.
## 북쪽 길의 마지막 그림에서는 셋이 얼음 위의 눈길을 따라 마을로 걸어갑니다(trek). 멀어서 조그맣지만 누구인지 알아볼 수 있습니다.
## 그림과 json 은 tools/art/lake_views.py 가 만듭니다.

const LIT := "res://assets/map/lake_lit.png"
const GLOW := "res://assets/map/lake_glow.png"
const SUNNY := "res://assets/map/lake_sun.webp"
const HOMES := "res://assets/props/lake_lights.json"
const WALKERS := "res://assets/map/lake_walkers.png"      # 토비, 리드, 모루의 뒷모습이 한 줄씩, 여덟 칸
const LIT_AT := Vector2(1100, 300)       # lake_lit.png 과 lake_sun.webp 이 놓이는 자리(그 도구의 VILLAGE 와 GLOW 에 SIDE 를 더한 것)
const SUNNY_AT := Vector2(1610, 120)
const CATCH := 0.55        # 불이 살아나는 데 걸리는 시간
const SPREAD := 95.0       # 얼음에 비친 빛이 뻗어 오는 빠르기(1초에)
const SLICE := 5.0         # 비친 빛이 저마다 흔들리는 토막의 높이
const PUFFS := 12          # 굴뚝 하나에서 한꺼번에 오르는 연기의 덩이 수
const PATH := Rect2(2214, 166, 118, 250)      # 금빛이 누운 자리. 해가 솟으면 여기서 얼음이 반짝입니다
const PEEK := 0.35         # 해가 산등성이 위로 나오기 시작하는 때(gold). 금빛은 그때부터 뻗어 옵니다
## 얼음 위의 눈길. 벼랑 밑에서 마을까지
const ROAD: Array[Vector2] = [Vector2(2035, 636), Vector2(1977, 627), Vector2(1937, 620), Vector2(1913, 612), Vector2(1897, 603), Vector2(1900, 595), Vector2(1920, 587), Vector2(1940, 580), Vector2(1937, 572), Vector2(1910, 565),
	Vector2(1882, 557), Vector2(1870, 547), Vector2(1877, 540), Vector2(1860, 533), Vector2(1813, 525), Vector2(1773, 518), Vector2(1733, 507), Vector2(1707, 495), Vector2(1677, 496), Vector2(1653, 493), Vector2(1610, 483),
	Vector2(1597, 475), Vector2(1607, 468), Vector2(1593, 462), Vector2(1560, 457), Vector2(1502, 447), Vector2(1472, 438), Vector2(1463, 424)]
const FAR := 154.0         # 지평선의 줄. 사람은 여기서 멀어질수록 커집니다
const TALL := 0.068        # 그 줄에서 1px 내려올 때마다 커지는 키
const PACE := 0.92         # 1초에 제 키의 몇 배를 걷는지
const LINE := [0.0, 2.3, 4.7]      # 앞선 토비에게서 리드와 모루가 떨어진 시간(초)
const LAID := Vector2(1.5, -0.62)      # 얼음에 눕는 그림자: 몸에서 1px 내려올 때 가는 만큼(long_shade.gd 의 LAID.y)
const MEET := 1.8          # 셋이 드러나는 데 걸리는 시간

## 켜진 불빛의 수. 늘리면 그 차례의 집이 켜집니다.
var lamps := 0
## 해가 솟은 정도 0~1.
var gold := 0.0
## 셋이 얼음 위의 길을 걸어간 시간(초. 앞선 토비의 것). 음수면 아무도 없습니다.
var trek := -1.0
## 셋의 몸에 드는 볕의 빛깔(먼 풍경의 볕과 같음).
var tone := Color.WHITE
## 연기의 빛깔(그때의 구름의 볕과 같음).
var reek := Color.WHITE
var sunny := Sprite2D.new()
var _homes: Array = []
var _age: Array[float] = []      # 켜진 뒤로 흐른 시간. 음수면 꺼져 있습니다
var _lit: Texture2D
var _glow: Texture2D
var _lights := Node2D.new()
var _folk := Node2D.new()
var _miles: Array[float] = [0.0]      # 길의 점마다, 거기까지 걷는 데 걸리는 시간
var _t := 0.0


static func files() -> PackedStringArray:
	return [LIT, GLOW, SUNNY, WALKERS]


func setup(paint: ShaderMaterial) -> void:
	_homes = JSON.parse_string(FileAccess.get_file_as_string(HOMES))
	_age.resize(_homes.size())
	_age.fill(-1.0)
	_lit = load(LIT)
	_glow = load(GLOW)
	sunny.texture = load(SUNNY)
	sunny.centered = false
	sunny.position = SUNNY_AT
	sunny.material = paint
	sunny.modulate.a = 0.0
	add_child(sunny)
	_lights.material = CanvasItemMaterial.new()
	_lights.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_lights.draw.connect(_shine)
	for i in range(1, ROAD.size()):      # 멀리 있는 길이라 세로로 눌려 보입니다
		_miles.append(_miles[-1] + ((ROAD[i] - ROAD[i - 1]) * Vector2(1, 2)).length() / (_tall((ROAD[i].y + ROAD[i - 1].y) * 0.5) * PACE))
	_folk.material = _lights.material
	_folk.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_folk.modulate.a = 0.0
	_folk.draw.connect(_wander.bind(load(WALKERS)))
	add_child(_folk)
	add_child(_lights)


func step(dt: float) -> void:
	_t += dt
	for i in _age.size():
		if i < lamps:
			_age[i] = maxf(_age[i], 0.0) + dt
		else:
			_age[i] = -1.0
	sunny.visible = gold > PEEK
	sunny.modulate.a = smoothstep(PEEK, PEEK + 0.2, gold)
	(sunny.material as ShaderMaterial).set_shader_parameter("spread", pow(clampf((gold - PEEK) / (1.0 - PEEK), 0.0, 1.0), 1.5))      # 멀수록 눌려 보여, 이쪽으로 올수록 빨라집니다
	_lights.queue_redraw()
	_folk.modulate.a = move_toward(_folk.modulate.a, 1.0, dt / MEET) if trek >= 0.0 else 0.0
	_folk.visible = trek >= 0.0
	_folk.queue_redraw()


## i 번째 집의 불빛이 있는 점.
func spot(i: int) -> Vector2:
	var box: Array = _homes[i].lit
	return Vector2(box[0] + box[2] * 0.5, box[1] + box[3] * 0.5)


func _shine() -> void:
	for i in _homes.size():
		if _age[i] >= 0.0:
			_spill(_homes[i], _age[i], i)
	for i in _homes.size():
		if _age[i] >= 0.0:
			_window(_homes[i], _age[i], i)
	for i in _homes.size():
		if _age[i] > 1.6 and _homes[i].has("flue"):
			_smoke(_homes[i], _age[i] - 1.6, i)
	if gold > 0.05:
		_glitter()


## 지금 그 집의 밝기. 켜질 때 한 번 환하게 피었다가 잦아듭니다.
func _power(age: float, i: int) -> float:
	return smoothstep(0.0, CATCH, age) * (1.0 + 0.55 * exp(-age * 1.5)) * (0.95 + 0.05 * sin(_t * (1.0 + 0.17 * (i % 5)) + i * 2.1))


## 둘레에 번진 빛과 얼음에 비친 빛.
func _spill(home: Dictionary, age: float, i: int) -> void:
	var box := Rect2(home.glow[0], home.glow[1], home.glow[2], home.glow[3])
	var cell := Vector2(home.cell[0], home.cell[1])
	var power := _power(age, i)
	var top: float = home.shore - box.position.y      # 여기까지는 집 둘레의 빛
	_lights.draw_texture_rect_region(_glow, Rect2(box.position, Vector2(box.size.x, top)), Rect2(cell, Vector2(box.size.x, top)), Color(1, 1, 1, minf(power, 1.5)))
	var y := top
	var k := 0
	while y < box.size.y:
		var tall := minf(SLICE, box.size.y - y)
		var come := clampf((age * SPREAD - (y - top)) / 16.0, 0.0, 1.0)      # 마을 쪽에서부터 이쪽으로 뻗어 옵니다
		if come <= 0.0:
			break
		var sway := 0.86 + 0.14 * sin(_t * (0.7 + 0.11 * (k % 4)) + k * 1.9 + i * 1.3)
		_lights.draw_texture_rect_region(_glow, Rect2(box.position + Vector2(0, y), Vector2(box.size.x, tall)), Rect2(cell + Vector2(0, y), Vector2(box.size.x, tall)), Color(1, 1, 1, minf(power, 1.2) * come * sway))
		y += tall
		k += 1


## 창문의 불. 켜지는 순간에는 네 갈래로 반짝입니다.
func _window(home: Dictionary, age: float, i: int) -> void:
	var box := Rect2(home.lit[0], home.lit[1], home.lit[2], home.lit[3])
	_lights.draw_texture_rect_region(_lit, box, Rect2(box.position - LIT_AT, box.size), Color(1, 1, 1, minf(_power(age, i), 1.0)))
	var flash := smoothstep(0.0, 0.18, age) * smoothstep(1.3, 0.35, age)
	if flash <= 0.0:
		return
	var at := spot(i).round()
	var arm := roundf((5.0 + 9.0 * home.big) * flash)
	for part: Array in [[arm, 0.34], [roundf(arm * 0.55), 0.6]]:
		_lights.draw_rect(Rect2(at - Vector2(part[0], 1), Vector2(part[0] * 2.0, 2)), Color(1.0, 0.90, 0.66, part[1] * flash))
		_lights.draw_rect(Rect2(at - Vector2(1, part[0]), Vector2(2, part[0] * 2.0)), Color(1.0, 0.90, 0.66, part[1] * flash))
	_lights.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.97, 0.86, flash))


## 아침을 짓는 연기. 바람이 없어 가늘고 곧게 오르다가 동쪽으로 조금 눕습니다.
func _smoke(home: Dictionary, age: float, i: int) -> void:
	var from := Vector2(home.flue[0], home.flue[1])
	var big: float = 0.55 + 0.5 * home.big
	for k in PUFFS:
		var beat := _t * 0.085 + float(k) / PUFFS + i * 0.37
		var part := fposmod(beat, 1.0)
		if part * 12.0 > age:      # 처음 피어오르는 동안에는 위쪽이 비어 있습니다
			continue
		var seed_ := floorf(beat) * 7.0 + k * 2.4
		var at := from + Vector2(part * part * 20.0 + sin(seed_) * 2.2 * part, -part * 50.0) * big
		var size := maxf(1.0, roundf(lerpf(2.0, 6.0, part) * big))
		var thick := (1.0 - part) * smoothstep(0.0, 0.1, part) * 0.50
		_lights.draw_rect(Rect2((at - Vector2(size, size) * 0.5).round(), Vector2(size, size)), Color(reek, thick))


# --- 걸어가는 셋 ---

func _tall(y: float) -> float:
	return (y - FAR) * TALL


## 셋이 지금 있는 점 [발의 자리, 오른쪽으로 가고 있는지].
func _stand(time: float) -> Array:
	var k := clampi(_miles.bsearch(time) - 1, 0, ROAD.size() - 2)
	return [ROAD[k].lerp(ROAD[k + 1], clampf((time - _miles[k]) / (_miles[k + 1] - _miles[k]), 0.0, 1.0)), ROAD[k + 1].x > ROAD[k].x]


func _wander(sheet: Texture2D) -> void:
	var cell := sheet.get_height() / 3.0
	for shade: bool in [true, false]:
		if shade and gold <= PEEK:
			continue
		for k in LINE.size():
			var time: float = trek - LINE[k]
			if time < 0.0:
				continue
			var now := _stand(time)
			var at: Vector2 = now[0]
			var size := _tall(at.y) / (cell * 0.785)
			var from := Rect2(int(_t * 7.0 + k * 2.7) % 8 * cell, k * cell, cell, cell)
			var feet := Rect2(Vector2(-cell * 0.5, 2.0 - cell), Vector2(-cell if now[1] else cell, cell))      # 오른쪽으로 꺾인 길에서는 뒤집습니다
			_folk.draw_set_transform_matrix(Transform2D(Vector2(size, 0), (LAID if shade else Vector2(0, 1)) * size, at.round()))
			_folk.draw_texture_rect_region(sheet, feet, from, Color(0.16, 0.22, 0.62, 0.46 * smoothstep(PEEK, 1.0, gold)) if shade else tone)
	_folk.draw_set_transform_matrix(Transform2D.IDENTITY)


## 해가 비친 얼음의 반짝임.
func _glitter() -> void:
	for k in 22:
		var beat := _t * (0.38 + 0.07 * (k % 4)) + k * 0.31
		var turn := floorf(beat)
		var much := pow(sin((beat - turn) * PI), 4.0) * gold
		if much < 0.05:
			continue
		var seat := Vector2(fposmod(turn * 0.618 + k * 0.381, 1.0), fposmod(turn * 0.367 + k * 0.731, 1.0))
		var wide := lerpf(0.35, 1.0, seat.y)      # 이쪽으로 올수록 넓게 퍼집니다
		var at := (PATH.position + Vector2((seat.x - 0.5) * wide + 0.5, seat.y * seat.y) * PATH.size).round()
		_lights.draw_rect(Rect2(at - Vector2(3, 0), Vector2(7, 1)), Color(1.0, 0.95, 0.76, much * 0.5))
		_lights.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Color(1.0, 0.98, 0.88, much * 0.85))
