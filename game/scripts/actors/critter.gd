class_name Critter
extends Node2D
## 통통 튀는 순한 슬라임. 싸움의 적이 아닙니다(싸우는 슬라임은 wild_slime.gd). 제자리 둘레에서 놀다가, 주인공이 다가오거나 무기를 휘두르면
## 반대쪽으로 폴짝폴짝 달아날 뿐 다치지 않습니다. 무기에 맞으면 베이지 않고 공처럼 튕겨 납니다(bounce). 꽃밭에서는 herd.gd 가, 나룻배에 태운 뒤에는 ferry.gd 가 다룹니다.
## 그림은 싸우는 작은 슬라임의 시트(slime_small)를 빛깔만 바꿔 씁니다. 시트가 아직 없으면 한 장짜리 임시 그림(assets/ferry/slime.png)이 눌렸다 늘어납니다.

const SHEET := "slime_small"
const ART := "res://assets/ferry/slime.png"
## 빛깔마다의 [색상(도), 채도의 배수, 밝기의 배수]. 푸른 밑그림(203도)을 돌립니다.
const DYES := {"pink": [335.0, 0.62, 1.05], "mint": [165.0, 0.70, 1.02], "yellow": [46.0, 0.86, 1.06]}
const FLY := [3, 4, 5, 6, 7, 8]      # 떠 있는 동안 쓸 장(hop.png)
const WIDE := 26.0        # 무기에 맞는 몸의 반지름
const FEAR := 270.0       # 주인공이 이만큼 가까우면 달아납니다
const STARTLE := 420.0    # 무기를 휘두르면 이만큼 멀리서도 놀랍니다
const JUMP := 112.0       # 달아날 때 한 번에 뛰는 거리
const HOP := 46.0         # 놀 때 한 번에 뛰는 거리
const AIR := 0.34         # 떠 있는 시간
const KNOCK := [230.0, 150.0, 80.0, 0.0]      # 무기에 맞았을 때 튕겨 나는 거리. 막혀 있으면 다음 값으로 줄입니다
const REST := 0.13        # 달아날 때 다음에 뛰기까지
const TIGHT := 96.0       # 구석에 몰려 주인공이 이만큼 다가오면 머리 위로 뛰어넘습니다

static var _portraits := {}

var world: Fight
## 빛깔: pink, mint, yellow. 맵 json 의 critters 에 적은 이름입니다.
var kind := ""
var head := 76.0
var home := Vector2.ZERO
## from 에서 to 로 뛰어도 되는지. 비어 있으면 어디든 됩니다.
var open := Callable()
## 겁이 없으면 주인공이 다가오거나 무기를 휘둘러도 달아나지 않고, 제자리 둘레에서 놉니다.
var tame := false
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _t := 0.0
var _up := false          # 떠 있는지
var _tall := 34.0
var _sec := AIR           # 이번에 떠 있을 시간
var _wait := 0.0
var _scared := 0.0        # 달아나는 중이면 0 보다 큽니다
var _facing := Vector2.DOWN
var _figure: Figure       # 시트가 없으면 null
var _card := Sprite2D.new()


func setup(world_: Fight, kind_: String, at: Vector2) -> void:
	world = world_
	if Figure.sheet(SHEET, "hop") != null:
		_figure = Figure.new()
		add_child(_figure)
		_figure.setup(SHEET, true)
	else:
		_card.centered = false
		add_child(_card)
	dress(kind_)
	stay(at)


func dress(kind_: String) -> void:
	kind = kind_
	if _figure:
		_figure.dye(DYES[kind][0], DYES[kind][1], DYES[kind][2])
		return
	_card.texture = portrait(kind)
	_card.offset = -Vector2(_card.texture.get_width() * 0.5, _card.texture.get_height())


## 빛깔을 바꾼 앞모습 한 장. 냄비에서 내민 머리와 화면 위의 표에도 씁니다.
static func portrait(kind_: String) -> Texture2D:
	if not _portraits.has(kind_):
		var sheet := Figure.sheet(SHEET, "idle")
		var image: Image = (sheet if sheet else load(ART)).get_image()
		if sheet:
			image = image.get_region(Rect2i(Vector2i.ZERO, Vector2i.ONE * Figure.cell(SHEET)))
			image = image.get_region(image.get_used_rect())
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		var dye: Array = DYES[kind_]
		for y in image.get_height():
			for x in image.get_width():
				var c := image.get_pixel(x, y)
				if c.a > 0.0 and c.h > 0.472 and c.h < 0.695:
					image.set_pixel(x, y, Color.from_hsv(fposmod(c.h + (dye[0] - 203.0) / 360.0, 1.0), minf(c.s * dye[1], 1.0), minf(c.v * dye[2], 1.0), c.a))
		_portraits[kind_] = ImageTexture.create_from_image(image)
	return _portraits[kind_]


## at 에서 놉니다.
func stay(at: Vector2) -> void:
	home = at
	position = at
	visible = true
	_up = false
	_scared = 0.0
	_wait = randf_range(0.2, 0.9)


## 냄비에서 뛰어나와 to 에서 놉니다.
func let_out(from: Vector2, to: Vector2) -> void:
	stay(to)
	position = from
	_jump(to, 70.0)


## 땅에 닿아 있는지.
func grounded() -> bool:
	return visible and not _up


func step(dt: float) -> void:
	if not visible:
		return
	if _up:
		_t += dt
		var x := minf(_t / _sec, 1.0)
		position = _from.lerp(_to, x)
		_pose(x, roundf(_tall * 4.0 * x * (1.0 - x)))
		if x >= 1.0:
			_up = false
			_wait = REST if _scared > 0.0 else randf_range(0.5, 1.3)
			if world.shown().grow(260.0).has_point(position):
				Sound.play("boing", -11.0 if _scared > 0.0 else -19.0, 0.12)
	else:
		_wait -= dt
		_scared = maxf(0.0, _scared - dt)
		var gap := Rules.span(world.hero.position - position)
		if not tame and gap < (STARTLE if world.hero.state == "attack" else FEAR):
			_wait = minf(_wait, REST) if _scared <= 0.0 else _wait
			_scared = 0.5
		_pose(-1.0, 0.0)
		if _wait <= 0.0:
			if _scared > 0.0:
				_escape(gap)
			else:
				_play()
	queue_redraw()


## x 는 뛰는 동안의 0~1 이고, 땅에 있으면 음수입니다.
func _pose(x: float, up: float) -> void:
	var squeeze := clampf(_wait / REST, 0.0, 1.0) if _scared > 0.0 else 0.0      # 막 내려앉아 납작한 정도
	head = 76.0 + up
	if _figure:
		_figure.position.y = -up
		if x >= 0.0:
			_figure.show_frame("hop", FLY[clampi(int(x * FLY.size()), 0, FLY.size() - 1)], _facing)
		elif squeeze > 0.0:
			_figure.show_frame("hop", 9 + int((1.0 - squeeze) * 3.0), _facing)
		else:
			_figure.show_frame("idle", int((world.clock + home.x) * 6.0) % _figure.columns("idle"), _facing)
		return
	_card.position.y = -up
	_card.flip_h = _facing.x < 0.0
	var breath := 0.5 + 0.5 * sin(world.clock * 5.0 + home.x)
	var flat := maxf(squeeze, 0.5 * breath)
	_card.scale = Vector2(0.88, 1.16).lerp(Vector2.ONE, absf(x - 0.5) * 1.2) if x >= 0.0 else Vector2(1.0 + 0.10 * flat, 1.0 - 0.13 * flat)


## 제자리 둘레를 한 뼘씩 뛰어다닙니다. 멀리 달아나 있었으면 돌아옵니다.
func _play() -> void:
	var to := home + Rules.screen(Vector2.from_angle(randf() * TAU) * randf() * 90.0)
	var gap := position.distance_to(to)
	if gap > HOP:
		to = position + (to - position).normalized() * HOP * (2.0 if gap > 160.0 else 1.0)
	_jump(to if _may(to) else position, 24.0)


func _may(to: Vector2) -> bool:
	return not open.is_valid() or open.call(position, to)


## 무기에 맞았습니다. 베이지 않고, 맞은 쪽(way)으로 공처럼 높이 튕겨 납니다.
func bounce(way: Vector2) -> void:
	if _up and _tall > 60.0:      # 이미 튕겨 나는 중입니다
		return
	for far: float in KNOCK:
		var to := position + Rules.screen(Rules.ground(way).normalized()) * far
		if far == 0.0 or _may(to):
			_jump(to, 104.0, 0.55)
			_facing = -way
			break
	_scared = 1.2
	Sound.play("boing", -3.0, 0.1)


func _jump(to: Vector2, tall: float, sec := AIR) -> void:
	_sec = sec
	if to.distance_to(position) > 4.0:
		_facing = (to - position).normalized()
	_from = position
	_to = to
	_tall = tall
	_t = 0.0
	_up = true


## 열여섯 쪽 가운데, 갈 수 있으면서 주인공에게서 가장 멀어지는 쪽으로 뜁니다. 구석에 몰렸으면 주인공을 뛰어넘습니다.
func _escape(gap: float) -> void:
	var hero := world.hero.position
	var best := position
	var most := -INF
	for i in 16:
		var way := Rules.screen(Vector2.from_angle(TAU * i / 16.0))
		var to := position + way * JUMP
		if not _may(to):
			to = position + way * JUMP * 0.5
			if not _may(to):
				continue
		var worth := Rules.span(to - hero) + randf_range(0.0, 26.0)
		if worth > most:
			most = worth
			best = to
	if gap < TIGHT and most < gap + 30.0:
		var over := hero + (hero - position).normalized() * 120.0
		if _may(over):
			_jump(over, 120.0)
			return
	_jump(best, 34.0)


## 말풍선이 말하는 이가 서 있는지 물을 때 씁니다(Actor 와 같은 이름).
func alive() -> bool:
	return visible


func _draw() -> void:
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.34))
	draw_circle(Vector2.ZERO, 30.0 * (1.0 - (head - 76.0) / 260.0), Color(0.03, 0.02, 0.05, 0.30))
