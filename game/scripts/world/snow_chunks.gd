class_name SnowChunks
extends Node2D
## 눈사람이 터지거나 둘이 맞부딪칠 때 사방으로 튀는 눈덩이들. 땅에 떨어지면 가루가 되어 흩어집니다. 장식이라 놀이에는 닿지 않습니다.

const ART := preload("res://assets/props/snow_shards.png")      # 큰 것부터 여덟
const CELL := Vector2(36, 28)
const FALL := 1300.0

var world: Fight
var _bits: Array[Dictionary] = []


## 발이 at 인 눈덩이가 many 조각으로 튑니다. way(화면) 쪽으로 더 멀리 날아갑니다.
func burst(at: Vector2, many: int, power: float, way := Vector2.ZERO) -> void:
	position.y = at.y + 34.0      # 곁에 선 사람들보다 앞에 그립니다
	for i in many:
		var out := Rules.screen(Vector2.from_angle(TAU * (i + randf()) / many))
		_bits.append({"at": at + out * randf_range(20.0, 54.0), "high": randf_range(12.0, 96.0), "go": (out * randf_range(90.0, 330.0) + way * randf_range(0.0, 260.0)) * power,
			"up": randf_range(170.0, 500.0) * power, "kind": int(randf() * randf() * 8.0), "lean": randf() * TAU})
	queue_redraw()


func step(dt: float) -> void:
	if _bits.is_empty():
		return
	for bit: Dictionary in _bits.duplicate():
		bit.up -= FALL * dt
		bit.high += bit.up * dt
		bit.at += bit.go * dt
		bit.lean += bit.go.x * 0.02 * dt
		if bit.high <= 0.0:
			_bits.erase(bit)
			world.splash(bit.at, Vector2.ZERO, 3, 0.3, SnowArt.BURST)
	queue_redraw()


func _draw() -> void:
	for bit: Dictionary in _bits:
		var at: Vector2 = bit.at - position
		var size := clampf(1.0 - bit.high / 260.0, 0.4, 1.0) * lerpf(15.0, 5.0, bit.kind / 7.0)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, size, Color(0.10, 0.13, 0.30, 0.26))
		draw_set_transform((at - Vector2(0.0, bit.high)).round(), roundf(bit.lean / (PI / 8.0)) * (PI / 8.0))
		draw_texture_rect_region(ART, Rect2(-CELL * 0.5, CELL), Rect2(Vector2(bit.kind, 0) * CELL, CELL))
	draw_set_transform(Vector2.ZERO)
