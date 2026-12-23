class_name Effects
extends Node2D
## 불티, 먼지, 땅의 울림. 모두 코드로, 도트에 맞게 네모난 점으로 그립니다.

var _bits: Array[Dictionary] = []
## 맞은 자리의 칼자국: at 자리, way 길게 나는 방향, size 길이, color 색, t 지난 시간, life 남는 시간.
var _cuts: Array[Dictionary] = []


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


## 맞은 자리에 번쩍이는 칼자국 하나. way 는 칼이 지나간 방향이고, 자국은 그쪽으로 길게 납니다.
func cut(at: Vector2, way: Vector2, size: float, color: Color) -> void:
	_cuts.append({"at": at.round(), "way": way.normalized().rotated(randf_range(-0.3, 0.3)), "size": size, "color": color, "t": 0.0, "life": 0.17})


func sparks(at: Vector2, way: Vector2, count: int, power: float) -> void:
	for i in count:
		var v := way.normalized().rotated(randf_range(-0.9, 0.9)) * randf_range(120.0, 520.0) * power
		_bits.append({"at": at, "v": v, "t": 0.0, "life": randf_range(0.12, 0.32), "size": randf_range(2.0, 4.5),
			"color": Color(1.0, randf_range(0.75, 1.0), 0.55), "spark": true})


func dust(at: Vector2, count: int) -> void:
	for i in count:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(20.0, 110.0)
		_bits.append({"at": at + v * 0.08, "v": Vector2(v.x, v.y * 0.5 - 14.0), "t": 0.0, "life": randf_range(0.25, 0.55),
			"size": randf_range(5.0, 12.0), "color": Color(0.78, 0.68, 0.55, 0.45), "spark": false})


## 달아오른 쇠에서 날리는 불티 하나. 위로 떠오르며 노랗다가 붉게 식습니다.
func ember(at: Vector2, push := Vector2.ZERO) -> void:
	_bits.append({"at": at, "v": push + Vector2(randf_range(-36, 36), randf_range(-130, -50)), "t": 0.0, "life": randf_range(0.45, 1.0),
		"size": 4.0 if randf() < 0.45 else 2.0, "color": Color(1.0, 0.9, 0.5), "spark": false, "ember": true})


func glow(at: Vector2) -> void:
	for i in 18:
		_bits.append({"at": at + Vector2(randf_range(-26, 26), randf_range(-90, 0)), "v": Vector2(0, randf_range(-120, -40)),
			"t": 0.0, "life": randf_range(0.3, 0.7), "size": randf_range(2.0, 4.0), "color": Color(0.6, 1.0, 0.65), "spark": false})


## slow 는 화면이 멈춘 동안 불티를 늦추는 정도.
func step(dt: float, slow: float) -> void:
	_age(_bits, dt * slow)
	_age(_cuts, dt * slow)
	for bit in _bits:
		bit.at += bit.v * dt * slow
		if bit.get("falls", false):
			bit.v.y += 1100.0 * dt * slow
		elif bit.get("ember", false):
			bit.v = Vector2(bit.v.x * exp(-2.5 * dt * slow) + randf_range(-140, 140) * dt * slow, bit.v.y * exp(-0.9 * dt * slow))
		else:
			bit.v *= exp(-5.0 * dt * slow)
	queue_redraw()


func _age(list: Array[Dictionary], dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].t += dt
		if list[i].t >= list[i].life:
			list.remove_at(i)


func _draw() -> void:
	for mark in _cuts:
		# 빠르게 길어지면서 가늘어지는 마름모. 가운데는 희고 가장자리에 색이 돕니다
		var k: float = mark.t / mark.life
		var along: Vector2 = mark.way * mark.size * (0.35 + 0.65 * sqrt(k))
		var across: Vector2 = mark.way.orthogonal() * mark.size * 0.11 * (1.0 - k)
		var center: Vector2 = mark.at
		draw_colored_polygon(PackedVector2Array([center - along, center - across, center + along, center + across]), mark.color)
		draw_colored_polygon(PackedVector2Array([center - along * 0.8, center - across * 0.45, center + along * 0.8, center + across * 0.45]), Color(1.0, 1.0, 0.96))
	for bit in _bits:
		var left: float = 1.0 - bit.t / bit.life
		var color: Color = bit.color
		if bit.get("ember", false):
			# 도트에 맞춘 네모. 식을수록 붉고 작아집니다
			var cool := Color(1.0, 0.9, 0.5).lerp(Color(0.85, 0.22, 0.08), clampf(1.4 - left * 1.6, 0.0, 1.0))
			cool.a = minf(1.0, left * 3.0)
			var small: float = bit.size if left > 0.4 else 2.0
			draw_rect(Rect2((bit.at / 2.0).floor() * 2.0, Vector2(small, small)), cool)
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
