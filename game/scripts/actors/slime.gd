class_name Slime
extends Node2D
## 숲 어귀에서 통통 튀며 나루터를 구경하는 슬라임(assets/ferry/slime.png). 한 번에 한 뼘씩 폴짝폴짝 뜁니다.
## 구경하다가(watch) 주인공이 다가오면 숲으로 숨고(hide), 때가 되면(flee) 빈터 안에서 주인공의 반대쪽으로 달아납니다.

const ART := "res://assets/ferry/slime.png"
const FEAR := 330.0       # 달아날 때 주인공이 이만큼 가까우면 뜁니다
const SHY := 190.0        # 구경할 때 이만큼 가까우면 숨습니다
const JUMP := 112.0       # 한 번에 뛰는 거리
const AIR := 0.34         # 떠 있는 시간
const REST := 0.13        # 다음에 뛰기까지
const TIGHT := 96.0       # 구석에 몰려 주인공이 이만큼 다가오면 머리 위로 뛰어넘습니다

var world: Fight
## watch 구경, hide 숨음, flee 달아남, caught 잡힘, play 풀려나 마음 놓고 놂.
var state := "watch"
var head := 104.0
var pen := PackedVector2Array()
var home := Vector2.ZERO
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _t := 0.0
var _up := false          # 떠 있는지
var _tall := 34.0
var _wait := 0.0
var _card := Sprite2D.new()


func setup(world_: Fight, rules: Dictionary) -> void:
	world = world_
	home = Fight._point(rules.watch)
	for pair: Array in rules.pen:
		pen.append(Fight._point(pair))
	_card.texture = load(ART)
	_card.centered = false
	_card.offset = -Vector2(_card.texture.get_width() * 0.5, _card.texture.get_height())
	add_child(_card)


func reset() -> void:
	state = "watch"
	position = home
	visible = true
	modulate.a = 1.0
	_up = false
	_wait = 0.4


## 냄비에서 뛰어나와 to 에서 놉니다.
func play(from: Vector2, to: Vector2) -> void:
	state = "play"
	position = from
	visible = true
	modulate.a = 1.0
	_jump(to, 70.0)


## 땅에 닿아 있는지.
func grounded() -> bool:
	return not _up


func step(dt: float) -> void:
	if state == "caught":
		return
	var gap := Rules.span(world.hero.position - position)
	if _up:
		_t += dt
		var x := minf(_t / AIR, 1.0)
		position = _from.lerp(_to, x)
		_card.position.y = -roundf(_tall * 4.0 * x * (1.0 - x))
		_card.scale = Vector2(0.88, 1.16).lerp(Vector2.ONE, absf(x - 0.5) * 1.2)
		if x >= 1.0:
			_up = false
			_card.position.y = 0.0
			_wait = REST if state == "flee" else randf_range(0.5, 1.1)
			Sound.play("boing", -16.0 if state != "flee" else -9.0, 0.12)
	else:
		_wait -= dt
		var squeeze := clampf(_wait / REST, 0.0, 1.0) if state == "flee" else 0.5 + 0.5 * sin(world.clock * 5.0)
		_card.scale = Vector2(1.0 + 0.10 * squeeze, 1.0 - 0.13 * squeeze)
		_card.flip_h = world.hero.position.x < position.x
		match state:
			"watch":
				if gap < SHY:
					state = "hide"
					_wait = 0.0
				elif _wait <= 0.0:
					_jump(position, 22.0)
			"play":
				if _wait <= 0.0:
					_jump(position, 26.0)
			"hide":
				modulate.a = move_toward(modulate.a, 0.0, dt * 5.0)
				if modulate.a <= 0.0 and Rules.span(world.hero.position - home) > SHY + 110.0:
					position = home
					modulate.a = 1.0
					state = "watch"
					_jump(home, 40.0)
			"flee":
				if _wait <= 0.0:
					if gap < FEAR:
						_escape(gap)
					elif _wait < -0.5:
						_jump(position, 18.0)
	queue_redraw()


func _jump(to: Vector2, tall: float) -> void:
	_from = position
	_to = to
	_tall = tall
	_t = 0.0
	_up = true


## 열여섯 쪽 가운데, 빈터 안이면서 주인공에게서 가장 멀어지는 쪽으로 뜁니다. 구석에 몰렸으면 주인공을 뛰어넘습니다.
func _escape(gap: float) -> void:
	var hero := world.hero.position
	var best := position
	var most := -INF
	for i in 16:
		var way := Rules.screen(Vector2.from_angle(TAU * i / 16.0))
		var to := position + way * JUMP
		if not Geometry2D.is_point_in_polygon(to, pen):
			to = position + way * JUMP * 0.5
			if not Geometry2D.is_point_in_polygon(to, pen):
				continue
		var worth := Rules.span(to - hero) + randf_range(0.0, 26.0)
		if worth > most:
			most = worth
			best = to
	if gap < TIGHT and most < gap + 30.0:
		var over := hero + (hero - position).normalized() * 120.0
		if Geometry2D.is_point_in_polygon(over, pen):
			_jump(over, 120.0)
			return
	_jump(best, 34.0)


func alive() -> bool:
	return state != "caught" and visible


func _draw() -> void:
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 38.0 * (1.0 + _card.position.y / 260.0), Color(0.03, 0.02, 0.05, 0.30))
