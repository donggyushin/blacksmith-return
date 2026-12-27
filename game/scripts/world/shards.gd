class_name Shards
extends RefCounted
## 부서진 물건의 조각. 그 물건의 그림을 비스듬한 금으로 쪼개어 날립니다. 새 그림은 없습니다.
## 도트가 뭉개지지 않게 90도씩만 돌리고, 바닥에 떨어지면 낮은 널조각만 남깁니다.
## 나는 동안은 사람과 앞뒤로 정렬되고, 떨어진 뒤에는 바닥의 붉은 예고 표시보다 아래에 깔립니다.

const FEW := 14           # 조각의 수. 큰 물건일수록 잘게 나눕니다
const MANY := 20
const PIECE := 1500.0     # 조각 하나의 넓이(px)
const FALL := 1150.0      # 떨어지는 빠르기
const REST := 2.6         # 바닥에 남아 있는 시간
const FADE := 0.7         # 그 끝에서 옅어지는 시간
const FLAT := Vector2i(26, 10)      # 바닥에 남는 조각의 가장 큰 크기

static var _cuts := {}

## 조각 하나: sprite, flat 바닥에 남을 그림, at 땅 위의 자리, v 그 빠르기(화면), high 땅에서의 높이, up 오르는 빠르기, turn 다음에 돌 때까지, spin 도는 간격, hops 더 튀어 오를 횟수, rest 떨어진 뒤의 시간(음수면 나는 중).
var _bits: Array[Dictionary] = []


## prop 의 그림을 조각내어 날립니다. way(화면의 방향) 쪽으로 더 날아갑니다. tint 는 조각에 입힐 빛깔입니다.
func burst(prop: Prop, way: Vector2, world: Fight, tint := Color.WHITE) -> void:
	var ahead := way.normalized()
	for cut: Dictionary in pieces(prop.kind, prop.picture()):
		var off: Vector2 = cut.middle - prop.foot()
		if prop.flip:
			off.x = prop.picture().get_width() - cut.middle.x - prop.foot().x
		var sprite := Sprite2D.new()
		sprite.texture = cut.whole
		sprite.flip_h = prop.flip
		sprite.modulate = tint
		var out := Vector2(off.x / maxf(prop.radius, 1.0), randf_range(-0.8, 0.8))
		var bit := {"sprite": sprite, "flat": cut.flat, "at": prop.position + Vector2(off.x, out.y * prop.radius * 0.35), "high": maxf(-off.y, 4.0),
			"v": Rules.screen(out * randf_range(90.0, 250.0)) + ahead * randf_range(90.0, 430.0), "up": randf_range(170.0, 500.0),
			"turn": 0.0, "spin": randf_range(0.05, 0.11), "hops": 1, "rest": -1.0}
		world.people_layer().add_child(sprite)
		_bits.append(bit)
		_place(bit)


func step(dt: float, world: Fight) -> void:
	for i in range(_bits.size() - 1, -1, -1):
		var bit := _bits[i]
		if bit.rest >= 0.0:
			bit.rest += dt
			bit.sprite.modulate.a = clampf((REST + FADE - bit.rest) / FADE, 0.0, 1.0)
			if bit.rest > REST + FADE:
				bit.sprite.queue_free()
				_bits.remove_at(i)
			continue
		var to: Vector2 = bit.at + bit.v * dt
		if world.open_line(to, to):
			bit.at = to
		else:
			bit.v = Vector2.ZERO      # 벽에 부딪히면 그 밑에 떨어집니다
		bit.up -= FALL * dt
		bit.high += bit.up * dt
		bit.turn += dt
		if bit.turn > bit.spin:
			bit.turn = 0.0
			bit.sprite.rotation_degrees = fmod(bit.sprite.rotation_degrees + 90.0, 360.0)
		if bit.high <= 0.0:
			bit.high = 0.0
			if bit.hops > 0:
				bit.hops -= 1
				bit.up = absf(bit.up) * 0.28
				bit.v *= 0.45
				_lie(bit)
			else:
				bit.rest = randf_range(0.0, 0.5)
				bit.sprite.reparent(world._ground)
		_place(bit)


## 처음 바닥에 닿으면 납작한 널조각이 됩니다.
func _lie(bit: Dictionary) -> void:
	bit.sprite.texture = bit.flat
	bit.sprite.rotation = 0.0
	bit.spin = INF


func _place(bit: Dictionary) -> void:
	# 그림의 가운데가 땅 위의 높이만큼 떠 있습니다. position 은 땅의 자리라 사람과의 앞뒤가 맞습니다
	bit.sprite.position = bit.at.round()
	bit.sprite.offset = Vector2(0, -roundf(bit.high)).rotated(-bit.sprite.rotation).round()


func clear() -> void:
	for bit in _bits:
		bit.sprite.queue_free()
	_bits.clear()


func count() -> int:
	return _bits.size()


## 그림을 조각낸 것. 종류마다 한 번만 만듭니다: whole 조각의 그림, flat 바닥에 남을 납작한 그림, middle 그림 안에서의 가운데.
## 큰 그림은 쪼개는 데 오래 걸리니(나무 더미는 0.07초) 맵을 열 때 미리 불러 둡니다. most 는 조각의 가장 많은 수입니다.
static func pieces(kind: String, image: Image, most := MANY) -> Array:
	if not _cuts.has(kind):
		_cuts[kind] = _split(kind, image, most)
	return _cuts[kind]


static func _split(kind: String, image: Image, most: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var box := Rect2(image.get_used_rect())
	var parts: Array[PackedVector2Array] = [PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])]
	var want := clampi(int(box.get_area() / PIECE), FEW, most)
	while parts.size() < want:
		var big := 0
		for i in parts.size():
			if _area(parts[i]) > _area(parts[big]):
				big = i
		var part := parts[big]
		parts.remove_at(big)
		var size := _bounds(part).size
		var across := Vector2.RIGHT if size.x > size.y else Vector2.DOWN      # 긴 쪽을 비스듬히 가릅니다
		var side := across.rotated(rng.randf_range(-0.55, 0.55)).orthogonal() * 999.0
		var middle := _bounds(part).get_center() + across * maxf(size.x, size.y) * rng.randf_range(-0.12, 0.12)
		var half := PackedVector2Array([middle - side, middle + side, middle + side + across * 999.0, middle - side + across * 999.0])
		parts.append_array(Geometry2D.intersect_polygons(part, half))
		parts.append_array(Geometry2D.clip_polygons(part, half))
	var out := []
	for part in parts:
		var piece := _cut_out(image, part)
		if not piece.is_empty():
			out.append(piece)
	return out


static func _bounds(part: PackedVector2Array) -> Rect2:
	var box := Rect2(part[0], Vector2.ZERO)
	for point in part:
		box = box.expand(point)
	return box


static func _area(part: PackedVector2Array) -> float:
	var sum := 0.0
	for i in part.size():
		sum += part[i].cross(part[(i + 1) % part.size()])
	return absf(sum) * 0.5


## 볼록한 조각을 한 줄씩 옮겨 담고, 갈라진 가장자리를 다른 도트처럼 어두운 선으로 두릅니다.
static func _cut_out(image: Image, part: PackedVector2Array) -> Dictionary:
	var box := Rect2i(_bounds(part))
	var piece := Image.create_empty(box.size.x + 1, box.size.y + 1, false, Image.FORMAT_RGBA8)
	var from := image
	if from.get_format() != Image.FORMAT_RGBA8:
		from = image.duplicate()
		from.convert(Image.FORMAT_RGBA8)
	for y in range(box.position.y, box.end.y):
		var left := INF
		var right := -INF
		for i in part.size():
			var a := part[i]
			var b := part[(i + 1) % part.size()]
			if (a.y <= y + 0.5) != (b.y <= y + 0.5):
				var x := a.x + (b.x - a.x) * (y + 0.5 - a.y) / (b.y - a.y)
				left = minf(left, x)
				right = maxf(right, x)
		if right - left >= 1.0:
			var x0 := int(roundf(left))
			piece.blit_rect(from, Rect2i(x0, y, int(roundf(right)) - x0, 1), Vector2i(x0 - box.position.x, y - box.position.y))
	var used := piece.get_used_rect()
	if used.size.x < 7 or used.size.y < 7:
		return {}
	var middle := Vector2(box.position + used.position) + Vector2(used.size) * 0.5
	piece = piece.get_region(used)
	var small := Vector2i(mini(FLAT.x, used.size.x), mini(FLAT.y, used.size.y))
	var flat := piece.get_region(Rect2i((used.size - small) / 2, small))
	# 납작한 조각의 모서리를 깎아 네모난 딱지처럼 보이지 않게 합니다
	for i in 4:
		for x in 4 - i:
			flat.set_pixel(x, i, Color.TRANSPARENT)
			flat.set_pixel(small.x - 1 - x, small.y - 1 - i, Color.TRANSPARENT)
	return {"whole": ImageTexture.create_from_image(_rim(piece)), "flat": ImageTexture.create_from_image(_rim(flat)), "middle": middle}


## 투명한 곳과 맞닿은 점을 어둡게 합니다.
static func _rim(image: Image) -> Image:
	var out: Image = image.duplicate()
	var w := image.get_width()
	var h := image.get_height()
	var data := image.get_data()
	for y in h:
		for x in w:
			var at := (y * w + x) * 4
			if data[at + 3] < 128:
				continue
			if x == 0 or y == 0 or x == w - 1 or y == h - 1 or data[at - 1] < 128 or data[at + 7] < 128 or data[at - w * 4 + 3] < 128 or data[at + w * 4 + 3] < 128:
				out.set_pixel(x, y, Color8(int(data[at] * 0.4), int(data[at + 1] * 0.4), int(data[at + 2] * 0.45)))
	return out
