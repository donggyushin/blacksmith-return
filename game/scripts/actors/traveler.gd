class_name Traveler
extends Companion
## 나룻배를 함께 타는 사람(scripts/world/ferry.gd). 제자리에 서 있다가 부르면 달려가 배에 뛰어올라 앉습니다.
## 인물 시트(assets/characters/<이름>/idle.png, run.png)가 있으면 그것으로 그리고, 아직 없으면 서 있는 그림 한 장(assets/ferry/<이름>.png)이
## 종이 인형처럼 통통 튀며 걷습니다(임시). 시트가 들어오면 코드를 고치지 않아도 바뀝니다.

const ART := "res://assets/ferry/%s.png"
const RUN := 380.0
const SKIP := 44.0        # 한 장짜리 그림이 한 번 튀며 가는 거리
const BOUNCE := 9.0
const LEAP := 0.42        # 한 번 뛰는 시간
const REED := 166.0       # 리드의 키. 보폭은 키에 맞춰 늘고 줍니다

var id := ""
var side := "us"
var title := ""
var home := Vector2.ZERO      # 이쪽에서 설 자리
var away := Vector2.ZERO      # 저쪽에서 설 자리
## 앉은(또는 앉으러 가는) 자리. -1 이면 땅에 있습니다.
var seat := -1
## 배에 앉아 있는지. 그동안의 자리는 ferry.gd 가 배에 맞춰 옮깁니다.
var aboard := false
## 겁에 질려 떠는지.
var scared := false
## 손에 든 것: "" 없음, ladle 국자, bowl 그릇, pot 큰 냄비, lid 작은 냄비를 머리 위로, catch 슬라임이 든 작은 냄비.
var held := ""
## 신이 나서 제자리에서 튀는 정도(0 이면 가만히).
var glee := 0.0
## 휘청거리는 정도(0 이면 똑바로 섬).
var sway := 0.0
## 냄비로 덮을 수 있는 거리. 0 보다 크면 발치에 금빛 고리로 보입니다.
var net := 0.0
var tall := 160.0
var wide := 70.0
var _legs := 60.0         # 앉으면 뱃전에 가려지는 다리의 길이
var _sizes := {}          # 그림마다의 [키, 너비]. ferry.py 가 그림에서 재어 적습니다
var _art := ""            # 서 있는 그림의 이름. "" 이면 인물 시트
var _card := Sprite2D.new()
var _pack := Sprite2D.new()      # 등에 진 작은 냄비
var _hand := Sprite2D.new()
var _peek := Sprite2D.new()      # 냄비에서 고개를 내민 슬라임
var _road: Array[Vector2] = []
var _run_speed := RUN
var _after := Callable()
var _went := 0.0
var _age := 0.0
var _leap := -1.0         # 뛰기 시작한 뒤의 시간. 음수면 땅에 있습니다
var _leap_sec := LEAP
var _leap_tall := 60.0
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _air := 0.0
var _squash := 0.0
var _flip := false


func outfit(row: Dictionary) -> void:
	id = row.id
	side = row.side
	title = row.name
	home = Vector2(row.near[0], row.near[1])
	away = Vector2(row.far[0], row.far[1])
	_legs = row.legs
	_sizes = row.size
	_age = home.x * 0.013
	for part: Sprite2D in [_pack, _card, _hand, _peek]:
		part.centered = false
		add_child(part)
	_pack.visible = false
	wear(row.who)


## who 의 모습으로 그립니다(냄비를 진 아빠와 내려놓은 아빠처럼 모습마다 이름이 다릅니다).
func wear(who: String) -> void:
	tall = _sizes[who][0]
	wide = _sizes[who][1]
	stride = tall / REED
	_card.region_enabled = true
	if Figure.sheet(who, "idle") != null:
		_art = ""
		figure.who = who
	else:
		_art = who
		_card.texture = load(ART % who)


## 등에 작은 냄비를 집니다.
func carry_pot() -> void:
	_pack.texture = load(ART % "pot_small")
	_pack.visible = true


## 제자리로 돌려놓습니다.
func put(at: Vector2) -> void:
	place(at, Vector2.DOWN)
	seat = -1
	aboard = false
	scared = false
	held = ""
	glee = 0.0
	sway = 0.0
	net = 0.0
	visible = true
	halt()
	_show()


func halt() -> void:
	_road.clear()
	_after = Callable()
	_leap = -1.0
	_air = 0.0


## 서 있는지(걷거나 뛰거나 앉아 있지 않은지).
func idle() -> bool:
	return _road.is_empty() and _leap < 0.0 and not aboard


## 뛰어올라 공중에 있는지.
func airborne() -> bool:
	return _leap >= 0.0


## to 까지 speed 로 달려간 뒤 then 을 부릅니다.
func walk(to: Vector2, speed := RUN, then := Callable()) -> void:
	following = false
	_leap = -1.0
	_air = 0.0
	_run_speed = speed
	_after = then
	if world.open_line(position, to):
		_road.assign([to])
	else:
		_road = world.way_to(position, to)


## to 로 폴짝 뛴 뒤 then 을 부릅니다.
func leap(to: Vector2, then := Callable(), height := 62.0, sec := LEAP) -> void:
	following = false
	_road.clear()
	_after = then
	_leap = 0.0
	_leap_sec = sec
	_leap_tall = height
	_leap_from = position
	_leap_to = to
	if absf(to.x - position.x) > 4.0:
		facing = Vector2(signf(to.x - position.x), 0.3).normalized()


## 주인공을 졸졸 따라다닙니다.
func tag_along() -> void:
	halt()
	following = true
	_met = true
	_trail.clear()


func look_at_spot(at: Vector2) -> void:
	if at.distance_to(position) > 4.0:
		facing = (at - position).normalized()


func step(dt: float) -> void:
	_age += dt
	_squash = maxf(0.0, _squash - dt * 5.0)
	if _leap >= 0.0:
		_leap += dt
		var x := minf(_leap / _leap_sec, 1.0)
		position = _leap_from.lerp(_leap_to, x)
		_air = _leap_tall * 4.0 * x * (1.0 - x)
		if x >= 1.0:
			_leap = -1.0
			_air = 0.0
			_squash = 1.0
			_done()
	elif not _road.is_empty():
		var left := _run_speed * dt
		_speed = _run_speed
		while left > 0.0 and not _road.is_empty():
			var gap := _road[0] - position
			if gap.length() > 1.0:
				facing = gap.normalized()
			var go := minf(left, gap.length())
			position += gap.normalized() * go
			_went += go
			_lap = fposmod(_lap + go / (figure.gait(facing, LAP, WALK_LAP)[1] * stride), 1.0)
			left -= go
			if position.distance_to(_road[0]) < 0.5:
				position = _road.pop_front()
			elif go <= 0.0:
				break
		if _road.is_empty():
			_speed = 0.0
			_done()
	elif following:
		var before := position
		super.step(dt)
		_went += position.distance_to(before)
		return
	else:
		_speed = 0.0
	_show()


## 다 갔습니다. 부르는 동안 새로 걷거나 뛰게 할 수 있어, 먼저 비우고 부릅니다.
func _done() -> void:
	var then := _after
	_after = Callable()
	if then.is_valid():
		then.call()


func _show() -> void:
	var sheet := _art == "" and not aboard
	figure.visible = sheet
	_card.visible = not sheet
	head = _seen() + _air + 26.0
	if sheet:
		super._show()
		figure.position = Vector2(_shiver(), -_air)
	else:
		_show_card()
	_show_things()
	queue_redraw()


## 보이는 키.
func _seen() -> float:
	return tall - _legs if aboard else tall


func _show_card() -> void:
	var seen := _seen()
	if _art == "":      # 앉은 모습도 시트의 서 있는 장을 허리에서 자릅니다
		var row := 0 if scared else 1      # 뱃머리 쪽(남동)을 보다가, 비명을 지를 때는 앞을 봅니다
		_card.texture = Figure.sheet(figure.who, "idle")
		var side_ := Figure.cell(figure.who)
		var middle := Figure.FOOT + Vector2.ONE * (side_ - Figure.CELL) * 0.5
		var cut := middle.y - tall + seen
		_card.region_rect = Rect2(int(_age * BREATH) % Figure.frames(figure.who, "idle") * side_, row * side_, side_, cut)
		_card.offset = Vector2(-middle.x, -cut)
	else:
		_card.region_rect = Rect2(0, 0, wide, seen)
		_card.offset = Vector2(-roundf(wide * 0.5), -seen)
	if absf(facing.x) > 0.25 and not aboard:
		_flip = facing.x < 0.0
	_card.flip_h = _flip and _art != ""
	var hop := absf(sin(PI * _went / SKIP)) if not _road.is_empty() or _speed > 12.0 else 0.0
	if glee > 0.0 and hop <= 0.0:
		hop = absf(sin(_age * 7.0)) * glee
	_card.position = Vector2(_shiver(), -_air - roundf(BOUNCE * hop))
	_card.rotation = 0.05 * sin(PI * _went / SKIP) if not _road.is_empty() or _speed > 12.0 else 0.16 * sway * sin(_age * 2.6)
	var puff := 1.0 + 0.010 * sin(_age * 2.3) - 0.16 * _squash * sin(_squash * PI)
	_card.scale = Vector2(2.0 - puff, puff)


func _shiver() -> float:
	return roundf(2.0 * sin(_age * 62.0)) if scared else 0.0


func _show_things() -> void:
	var seen := _seen()
	var up := _card.position.y if _card.visible else -_air
	_hand.visible = held in ["ladle", "bowl", "pot"]
	_peek.visible = held == "catch"
	var wave := sin(_age * 9.0)
	match held:
		"ladle", "bowl":
			_hand.texture = load(ART % held)
			var size := _hand.texture.get_size()
			_hand.offset = -Vector2(size.x * 0.5, size.y)
			var raised := held == "ladle" or glee > 0.0      # 신이 나면 높이 흔들고, 먹을 때는 가슴 앞에 듭니다
			_hand.position = Vector2(wide * 0.40, up - seen * 0.62 + 8.0 * absf(wave)) if raised else Vector2(0, up - seen * 0.36 + 2.0 * wave)
			_hand.rotation = 0.35 * wave if raised else 0.0
			_hand.visible = raised or facing.y > -0.35 or _art != ""      # 등을 보이고 서면 몸에 가립니다
			_hand.scale = Vector2.ONE
		"pot":
			_hand.texture = load(ART % "pot")
			var pot := _hand.texture.get_size()
			_hand.offset = -Vector2(pot.x * 0.5, pot.y)
			_hand.position = Vector2(0, up + (30.0 if aboard else -4.0) - 5.0 * absf(wave))      # 배에서는 뱃전 뒤에 낮게 안아 옆 사람의 얼굴을 가리지 않습니다
			_hand.rotation = 0.0
			_hand.scale = Vector2.ONE * (0.8 if aboard else 1.0)
	if not _pack.visible:
		return
	var small := _pack.texture.get_size()
	_pack.flip_v = false
	_pack.scale = Vector2.ONE * (0.84 if held == "catch" else 1.0)
	match held:
		"lid":      # 거꾸로 들고 덮칠 채비를 합니다
			_pack.flip_v = true
			_pack.z_index = 0
			_pack.offset = -small * 0.5
			_pack.position = Vector2(0, up - seen - 14.0 - 4.0 * absf(wave))
		"catch":
			_pack.offset = -Vector2(small.x * 0.5, small.y)
			_pack.position = Vector2(0, up + (20.0 if aboard else -6.0))
			_peek.texture = load(ART % "slime")
			_peek.scale = Vector2.ONE * 0.44
			_peek.offset = -Vector2(47, 70)
			_peek.position = _pack.position + Vector2(0, -36.0 - 4.0 * absf(sin(_age * 4.0)))
		_:
			_pack.offset = -small * 0.5
			_pack.position = Vector2(-22.0 if not _flip else 22.0, up - seen * 0.46)
	move_child(_pack, get_child_count() - 1 if held in ["lid", "catch"] else 1)      # 등에 지면 몸 뒤에, 들면 앞에 그립니다


func _draw() -> void:
	if aboard:
		return
	var size := clampf(1.0 - _air / 200.0, 0.4, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, clampf(wide * 0.40, 22.0, 62.0) * size, Color(0.03, 0.02, 0.05, 0.36 * size))
	if net > 0.0:
		draw_set_transform(Vector2.ZERO)
		for i in 28:
			var at := Rules.screen(Vector2.from_angle(TAU * i / 28.0 + _age * 0.5) * net).round()
			draw_rect(Rect2(at - Vector2(5, 3), Vector2(10, 5)), Color("4a3214"))
			draw_rect(Rect2(at - Vector2(4, 2), Vector2(8, 3)), Color("ffd27a"))
