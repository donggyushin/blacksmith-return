class_name Effects
extends Node2D
## 칼자국, 불티, 먼지. 모두 코드로 그립니다.

var _trails: Array[Dictionary] = []
var _bits: Array[Dictionary] = []


func trail(at: Vector2, facing: Vector2, stage: int, rules: Dictionary) -> void:
	_trails.append({"at": at, "angle": Rules.ground(facing).angle(), "stage": stage, "reach": rules.reach,
		"arc": deg_to_rad(minf(rules.arc + 20.0, 340.0)), "t": 0.0, "life": 0.26 if rules.get("heavy", false) else 0.17})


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


func glow(at: Vector2) -> void:
	for i in 18:
		_bits.append({"at": at + Vector2(randf_range(-26, 26), randf_range(-90, 0)), "v": Vector2(0, randf_range(-120, -40)),
			"t": 0.0, "life": randf_range(0.3, 0.7), "size": randf_range(2.0, 4.0), "color": Color(0.6, 1.0, 0.65), "spark": false})


## slow 는 화면이 멈춘 동안 불티를 늦추는 정도. 칼자국은 늦추지 않아 멈춘 순간에 다 보입니다.
func step(dt: float, slow: float) -> void:
	_age(_trails, dt)
	_age(_bits, dt * slow)
	for bit in _bits:
		bit.at += bit.v * dt * slow
		bit.v *= exp(-5.0 * dt * slow)
	queue_redraw()


func _age(list: Array[Dictionary], dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].t += dt
		if list[i].t >= list[i].life:
			list.remove_at(i)


func _draw() -> void:
	for trail_ in _trails:
		_draw_trail(trail_)
	for bit in _bits:
		var left: float = 1.0 - bit.t / bit.life
		var color: Color = bit.color
		if bit.spark:
			color.a = left
			draw_line(bit.at, bit.at - bit.v * 0.035, color, bit.size * left + 1.0)
		else:
			color.a *= left
			draw_circle(bit.at, bit.size * (1.3 - 0.5 * left), color)


## 초승달 모양. 끝으로 갈수록 가늘고, 베는 방향을 따라 앞쪽이 밝습니다.
func _draw_trail(now: Dictionary) -> void:
	var x: float = now.t / now.life
	var heavy: bool = now.stage == Rules.SWORD.size() - 1
	var turn := -1.0 if now.stage == 1 else 1.0
	var head := clampf(0.45 + x * 2.0, 0.0, 1.0)
	var count := 22
	var points := PackedVector2Array()
	var inner := PackedVector2Array()
	var colors := PackedColorArray()
	for i in count + 1:
		var k := i / float(count)
		var angle: float = now.angle + turn * now.arc * (k * head - 0.5)
		var way := Vector2(cos(angle), sin(angle) * Rules.SQUASH)
		var thick := sin(k * PI) * (58.0 if heavy else 36.0) * (1.0 - x * 0.7)
		var center: Vector2 = now.at + Vector2(0, -52.0)
		points.append(center + way * now.reach)
		inner.append(center + way * (now.reach - thick))
		colors.append(Color(1.0, 1.0, 0.97, minf(1.0, (1.0 - x) * (0.5 + 1.0 * k))))
	for i in count:
		var fade := Color(1.0, 0.8, 0.45, 0.25 * (1.0 - x)) if heavy else Color(0.7, 0.86, 1.0, 0.2 * (1.0 - x))
		var quad := PackedVector2Array([points[i], points[i + 1], inner[i + 1], inner[i]])
		if quad[0].distance_to(quad[3]) < 0.6 or quad[1].distance_to(quad[2]) < 0.6:
			continue
		draw_polygon(quad, PackedColorArray([colors[i], colors[i + 1], fade, fade]))
