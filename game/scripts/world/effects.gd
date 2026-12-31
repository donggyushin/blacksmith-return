class_name Effects
extends Node2D
## 불티, 먼지, 땅의 울림. 모두 코드로, 도트에 맞게 네모난 점으로 그립니다.

## 바닥에서 튀는 돌 조각의 빛깔(굴 바닥의 그림에서 고름).
const STONES := [Color("5b5468"), Color("453f52"), Color("7a7286"), Color("342f3f")]

const LEAF := [["..##", "###o", "oo.."], [".##.", "####", ".oo#"], ["#...", "###.", ".oo#"], ["....", "####", "...o"]]      # 바람에 뒤집히는 잎 한 장(o 는 그늘진 쪽)

var _bits: Array[Dictionary] = []
var _puddles: Array[Dictionary] = []
var _waves: Array[Dictionary] = []
var _shards := Shards.new()
var _world: Fight         # 조각을 놓을 맵. 처음 부서질 때 받습니다


## 무거운 한 방이 땅을 때린 자리. 칼자국은 인물의 그림 안에 있어 여기서 그리지 않습니다.
func slam(at: Vector2) -> void:
	for i in 34:
		var out := Vector2.from_angle(TAU * i / 34.0 + randf_range(-0.08, 0.08))
		_bits.append({"at": at + Vector2(out.x * 14.0, out.y * 7.0), "v": Vector2(out.x, out.y * Rules.SQUASH * 0.72) * randf_range(420, 620),
			"t": 0.0, "life": randf_range(0.28, 0.46), "size": randf_range(3.0, 8.0), "color": Color(0.88, 0.76, 0.62, 0.8), "spark": false})
	for i in 16:
		var way := Vector2.from_angle(randf() * TAU)
		_bits.append({"at": at + Vector2(way.x * 18.0, way.y * 9.0), "v": Vector2(way.x * randf_range(60, 230), -randf_range(60, 260)),
			"t": 0.0, "life": randf_range(0.25, 0.5), "size": randf_range(2.0, 6.0), "color": Color(0.36, 0.24, 0.20), "spark": false, "falls": true})


func sparks(at: Vector2, way: Vector2, count: int, power: float) -> void:
	for i in count:
		var v := way.normalized().rotated(randf_range(-0.9, 0.9)) * randf_range(120.0, 520.0) * power
		_bits.append({"at": at, "v": v, "t": 0.0, "life": randf_range(0.12, 0.32), "size": randf_range(2.0, 4.5),
			"color": Color(1.0, randf_range(0.75, 1.0), 0.55), "spark": true})


## 쇠공이 박히거나 바닥을 긁어 튀는 돌 조각. way 쪽으로 더 날아갑니다.
func chips(at: Vector2, count: int, power: float, way: Vector2) -> void:
	for i in count:
		var out := Vector2.from_angle(randf() * TAU)
		_bits.append({"at": at + Vector2(out.x * 18.0, out.y * 9.0), "v": (Vector2(out.x * randf_range(30, 220), -randf_range(140, 460)) + way * randf_range(60, 280)) * power,
			"t": 0.0, "life": randf_range(0.35, 0.65), "size": randf_range(2.0, 7.0), "color": STONES.pick_random(), "spark": false, "falls": true})


## 베인 나무에서 튀는 길쭉한 조각. 날아가는 쪽으로 누워 돌고 떨어집니다. way 쪽으로 더 날아갑니다.
func splinters(at: Vector2, count: int, power: float, way: Vector2, colors: Array) -> void:
	for i in count:
		var v := Vector2(randf_range(-300, 300), -randf_range(120, 470)) * power + way * randf_range(0, 160)
		_bits.append({"at": at + Vector2(randf_range(-30, 30), randf_range(-10, 10)), "v": v, "t": 0.0, "life": randf_range(0.40, 0.75),
			"size": randf_range(3.0, 7.0), "color": colors.pick_random(), "spark": true, "falls": true})


## 젤리 방울이 튑니다. colors 는 [몸의 빛깔, 어두운 빛깔, 밝은 빛깔]입니다. way 쪽으로 더 날아가고, 떨어지며 작아집니다.
func splash(at: Vector2, way: Vector2, count: int, power: float, colors: Array) -> void:
	for i in count:
		var out := Vector2.from_angle(randf() * TAU)
		_bits.append({"at": at + Vector2(out.x * 14.0, out.y * 10.0), "v": (Vector2(out.x * randf_range(40, 300), -randf_range(60, 420)) + way.normalized() * randf_range(40, 260)) * power,
			"t": 0.0, "life": randf_range(0.34, 0.62), "size": randf_range(4.0, 11.0), "color": colors[0] if i % 4 < 2 else colors[1 + i % 2], "spark": false, "falls": true})


## 세찬 바람에 휩쓸려 way 쪽으로 뒤집히며 날아가는 잎이나 꽃잎과, 바람의 줄기 하나(큰 괴물의 포효).
func blow(at: Vector2, way: Vector2, count: int, colors: Array) -> void:
	for i in count:
		_bits.append({"at": at + Vector2(randf_range(-26, 26), randf_range(-18, 18)), "v": way.normalized() * randf_range(700, 1700) + Vector2(0, randf_range(-260, 130)),
			"t": 0.0, "life": randf_range(0.6, 1.1), "size": 3.0 if randf() < 0.6 else 4.0, "color": colors.pick_random(), "spark": false, "leaf": randf() * LEAF.size()})
	_bits.append({"at": at + Vector2(randf_range(-60, 60), randf_range(-60, 60)), "v": way.normalized() * randf_range(1700, 2300), "t": 0.0, "life": randf_range(0.18, 0.34),
		"size": randf_range(70.0, 170.0), "color": Color(1.0, 1.0, 0.95), "spark": false, "wind": true})


## 울부짖는 소리가 퍼지는 물결 하나. at 은 입, way 는 울부짖는 쪽입니다.
func howl(at: Vector2, way: Vector2) -> void:
	_waves.append({"at": at, "way": way.angle(), "t": 0.0, "life": 0.55})


## 펑 하고 부푸는 둥근 연기. 둘레로 동그랗게 퍼집니다.
func puff(at: Vector2, power: float, color: Color) -> void:
	for i in 26:
		var out := Vector2.from_angle(TAU * i / 26.0 + randf_range(-0.1, 0.1))
		_bits.append({"at": at + out * 12.0, "v": Vector2(out.x, out.y * 0.8) * randf_range(230, 430) * power, "t": 0.0, "life": randf_range(0.24, 0.42),
			"size": randf_range(7.0, 14.0) * power, "color": color.lerp(Color.WHITE, 0.55 if i % 2 == 0 else 0.15), "spark": false})
	for i in 9:
		var out := Vector2.from_angle(randf() * TAU)
		_bits.append({"at": at + out * 6.0, "v": out * randf_range(20, 90) * power, "t": 0.0, "life": randf_range(0.2, 0.34),
			"size": randf_range(12.0, 20.0) * power, "color": Color(1.0, 1.0, 1.0, 0.85), "spark": false})


## 바닥에 남아 천천히 스미는 젤리 자국. 사람과 불빛 아래에 그립니다(puddles).
func puddle(at: Vector2, radius: float, color: Color) -> void:
	_puddles.append({"at": at, "t": 0.0, "life": 1.6, "size": radius, "color": color})


func puddles() -> Array[Dictionary]:
	return _puddles


func dust(at: Vector2, count: int) -> void:
	for i in count:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(20.0, 110.0)
		_bits.append({"at": at + v * 0.08, "v": Vector2(v.x, v.y * 0.5 - 14.0), "t": 0.0, "life": randf_range(0.25, 0.55),
			"size": randf_range(5.0, 12.0), "color": Color(0.78, 0.68, 0.55, 0.45), "spark": false})


## 달아오른 쇠에서 날리는 불티 하나. 위로 떠오르며 노랗다가 붉게 식습니다.
func ember(at: Vector2, push := Vector2.ZERO) -> void:
	_bits.append({"at": at, "v": push + Vector2(randf_range(-36, 36), randf_range(-130, -50)), "t": 0.0, "life": randf_range(0.45, 1.0),
		"size": 4.0 if randf() < 0.45 else 2.0, "color": Color(1.0, 0.9, 0.5), "spark": false, "ember": true})


## 얼음이 녹으며 오르는 김. 떠오르며 흩어집니다.
func steam(at: Vector2, count: int) -> void:
	for i in count:
		_bits.append({"at": at + Vector2(randf_range(-30, 30), randf_range(-18, 10)), "v": Vector2(randf_range(-70, 70), randf_range(-330, -110)),
			"t": 0.0, "life": randf_range(0.5, 1.15), "size": randf_range(6.0, 14.0), "color": Color(0.90, 0.95, 1.0, 0.50), "spark": false})


func glow(at: Vector2) -> void:
	for i in 18:
		_bits.append({"at": at + Vector2(randf_range(-26, 26), randf_range(-90, 0)), "v": Vector2(0, randf_range(-120, -40)),
			"t": 0.0, "life": randf_range(0.3, 0.7), "size": randf_range(2.0, 4.0), "color": Color(0.6, 1.0, 0.65), "spark": false})


## 물건이 부서져 way 쪽으로 흩어집니다. tint 는 조각에 입힐 빛깔입니다.
func shatter(prop: Prop, way: Vector2, world: Fight, tint := Color.WHITE) -> void:
	_world = world
	_shards.burst(prop, way, world, tint)


## 남은 조각을 모두 치웁니다(싸움을 다시 시작할 때).
func sweep() -> void:
	_shards.clear()


func shards() -> int:
	return _shards.count()


## slow 는 화면이 멈춘 동안 불티를 늦추는 정도.
func step(dt: float, slow: float) -> void:
	_age(_bits, dt * slow)
	_age(_puddles, dt * slow)
	_age(_waves, dt * slow)
	if _world:
		_shards.step(dt * slow, _world)
	for bit in _bits:
		bit.at += bit.v * dt * slow
		if bit.get("falls", false):
			bit.v.y += 1100.0 * dt * slow
		elif bit.get("ember", false):
			bit.v = Vector2(bit.v.x * exp(-2.5 * dt * slow) + randf_range(-140, 140) * dt * slow, bit.v.y * exp(-0.9 * dt * slow))
		elif bit.has("leaf"):
			bit.v = Vector2(bit.v.x * exp(-2.2 * dt * slow), bit.v.y * exp(-2.0 * dt * slow) + 260.0 * dt * slow)
		else:
			bit.v *= exp(-5.0 * dt * slow)
	queue_redraw()


func _age(list: Array[Dictionary], dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].t += dt
		if list[i].t >= list[i].life:
			list.remove_at(i)


func _draw() -> void:
	for wave in _waves:
		var x: float = wave.t / wave.life
		var far := lerpf(26.0, 640.0, 1.0 - pow(1.0 - x, 1.7))
		var thick := 2.0 * roundf(lerpf(3.0, 1.0, x))
		var many := int(far * 0.31) + 2
		for i in many:      # 네모를 이어 붙인 활. 가운데가 가장 짙고 두 끝은 스러집니다
			var side := lerpf(-1.0, 1.0, i / float(many - 1))
			var spot: Vector2 = wave.at + Vector2.from_angle(wave.way + side * 0.62) * far
			draw_rect(Rect2((spot / 2.0).floor() * 2.0, Vector2(thick, thick + 2.0)), Color(1.0, 1.0, 0.94, 0.85 * (1.0 - x) * (1.0 - side * side)))
	for bit in _bits:
		var left: float = 1.0 - bit.t / bit.life
		var color: Color = bit.color
		if bit.get("ember", false):
			# 도트에 맞춘 네모. 식을수록 붉고 작아집니다
			var cool := Color(1.0, 0.9, 0.5).lerp(Color(0.85, 0.22, 0.08), clampf(1.4 - left * 1.6, 0.0, 1.0))
			cool.a = minf(1.0, left * 3.0)
			var small: float = bit.size if left > 0.4 else 2.0
			draw_rect(Rect2((bit.at / 2.0).floor() * 2.0, Vector2(small, small)), cool)
		elif bit.has("leaf"):
			color.a = minf(1.0, left * 4.0)
			var shade := Color(color.darkened(0.3), color.a)
			var spot: Vector2 = (bit.at / 2.0).floor() * 2.0
			var rows: Array = LEAF[int(bit.leaf + bit.t * 15.0) % LEAF.size()]
			for y in rows.size():
				for x in rows[y].length():
					if rows[y][x] != ".":
						draw_rect(Rect2(spot + Vector2(x, y) * bit.size, Vector2(bit.size, bit.size)), color if rows[y][x] == "#" else shade)
		elif bit.has("wind"):
			color.a = 0.5 * left
			draw_rect(Rect2((bit.at / 2.0).floor() * 2.0, Vector2(bit.size, 2.0)), color)
			draw_rect(Rect2(((bit.at + Vector2(bit.size * 0.45, 2.0)) / 2.0).floor() * 2.0, Vector2(bit.size * 0.8, 2.0)), Color(color, color.a * 0.6))
		elif bit.spark:
			color.a = left
			draw_line(bit.at, bit.at - bit.v * 0.035, color, bit.size * left + 1.0)
		else:
			color.a *= left
			_puff(bit.at, 2.0 * maxf(1.0, roundf(bit.size * (1.3 - 0.5 * left) * 0.6)), color)


## 모서리를 깎은 네모. 작은 것은 점 하나입니다.
func _puff(at: Vector2, size: float, color: Color) -> void:
	var corner := (at - Vector2.ONE * size * 0.5).round()
	if size < 6.0:
		draw_rect(Rect2(corner, Vector2.ONE * size), color)
		return
	var cut := 2.0 * roundf(size * 0.14)
	draw_rect(Rect2(corner + Vector2(cut, 0), Vector2(size - cut * 2.0, cut)), color)
	draw_rect(Rect2(corner + Vector2(0, cut), Vector2(size, size - cut * 2.0)), color)
	draw_rect(Rect2(corner + Vector2(cut, size - cut), Vector2(size - cut * 2.0, cut)), color)
