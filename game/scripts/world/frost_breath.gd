class_name FrostBreath
extends Node2D
## 대장이 화로에 뿜는 입김(armour_chief.gd 의 breath). 투구의 입에서 나온 김 덩이들이 굵어지며 불까지 흘러갑니다. 판정은 바닥의 푸른 줄이고 여기서는 그리기만 합니다.
## blowing 을 끄면 더 나오지 않고, 나온 덩이가 다 흘러간 뒤에 스스로 없어집니다.

const PACE := 760.0       # 덩이의 빠르기(1초의 px)
const EVERY := 0.018      # 덩이가 나오는 간격
const SIZES := [5, 8, 11, 15, 19]      # 덩이의 반지름(그림의 점). 두 배로 키워 그립니다
const EDGE := Color("6f95c4")
const BODY := Color("b4d6f2")
const SHINE := Color("f2faff")

static var _puffs: Array[ImageTexture] = []

var who: ArmourChief
var blowing := true
var _bits: Array[Dictionary] = []      # at 맵의 자리, v, t, life
var _next := 0.0


func _init() -> void:
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _puffs.is_empty():
		for size: int in SIZES:
			_puffs.append(_bake(size))


## 도트로 그린 둥근 김 덩이 하나. 왼쪽 위가 밝고 아래의 테두리가 짙습니다.
static func _bake(size: int) -> ImageTexture:
	var side := size * 2 + 3
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var at := Vector2(x - size - 1, y - size - 1)
			var far := at.length() + 1.1 * sin(at.angle() * 5.0 + size)      # 가장자리가 울퉁불퉁합니다
			if far > size:
				continue
			var light := at.dot(Vector2(-0.6, -0.8)) / size
			image.set_pixel(x, y, SHINE if light > 0.30 else (EDGE if far > size - 1.6 and light < -0.25 else BODY))
	return ImageTexture.create_from_image(image)


func _process(delta: float) -> void:
	var lives := is_instance_valid(who) and who.is_inside_tree()
	if lives and who.world.halted():
		return
	delta = minf(delta, 1.0 / 30.0)
	blowing = blowing and lives and who.world.hearth != null and not who.world.hearth.frozen()
	if lives:      # 등을 보이면 몸의 뒤에, 아니면 앞에 그립니다
		position = who.position + Vector2(0, -1 if who.facing.y < -0.2 else 1)
	for bit in _bits:
		bit.t += delta
		bit.at += bit.v * delta
		bit.v *= exp(-0.5 * delta)
	_bits = _bits.filter(func(bit: Dictionary) -> bool: return bit.t < bit.life)
	if blowing:
		_next -= delta
		while _next <= 0.0:
			_next += EVERY
			var from := who.mouth()
			var to := who.world.hearth.at + Vector2(0, -34) - from
			var pace := PACE * randf_range(0.82, 1.15)
			_bits.append({"at": from + Vector2(randf_range(-5, 5), randf_range(-5, 5)), "v": to.normalized().rotated(randf_range(-0.07, 0.07)) * pace, "t": 0.0, "life": to.length() / pace + randf_range(0.08, 0.26)})
	elif _bits.is_empty():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for bit in _bits:
		var x: float = bit.t / bit.life
		var art := _puffs[clampi(int(x * SIZES.size()), 0, SIZES.size() - 1)]
		var size := art.get_size() * 2.0
		draw_texture_rect(art, Rect2(((bit.at - position - size * 0.5) / 2.0).round() * 2.0, size), false, Color(1, 1, 1, 0.92 * (1.0 - x * x * x)))
