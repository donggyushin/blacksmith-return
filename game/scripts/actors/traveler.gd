class_name Traveler
extends Companion
## 나룻배를 함께 타는 사람(scripts/world/ferry.gd). 제자리에 서 있다가 부르면 달려가 배에 뛰어올라 앉습니다.
## 그림은 여덟 방향의 인물 시트(assets/characters/<이름>/)입니다. 달리는 그림(run.png)이 없으면 걷는 그림(walk.png)으로 갑니다.
## 으르렁거리기처럼 따로 뽑은 동작(_act)은 그 시트가 있을 때만 쓰고, 없으면 숨쉬는 그림입니다. 시트를 더 넣으면 코드를 고치지 않아도 바뀝니다.

const ART := "res://assets/ferry/%s.png"
const RUN := 380.0
const HEAVY := 0.76       # 걷는 그림뿐인 거구는 이만큼 느리게 갑니다
const TRUDGE := 150.0     # 걷는 그림 한 바퀴에 가는 거리(리드의 키일 때)
const LAPS := {"orc_axe": 163.0, "orc_club": 132.0}      # 달리는 그림 한 바퀴에 가는 거리(리드의 키일 때). 디딘 발이 미끄러지지 않게 그림에서 잰 값이고, 적지 않으면 LAP 입니다
const PACES := {"orc_axe": 106.0, "orc_club": 95.0, "orc_boss": 106.0, "priest": 108.0, "elf": 100.0, "porter": 96.0, "porter_pot": 96.0, "elf_umbrella": 100.0}      # 걷는 그림도 같은 방법으로 잰 값입니다. 적지 않으면 TRUDGE 입니다
const SLOW := 200.0       # 이보다 느리게 가라고 하면, 달리는 그림이 있어도 걷는 그림으로 갑니다
const BOUNCE := 9.0
const LEAP := 0.42        # 한 번 뛰는 시간
const REED := 166.0       # 리드의 키. 보폭은 키에 맞춰 늘고 줍니다
const RATE := {"roar": 10.0, "thump": 10.0, "panic": 10.0, "slam": 9.0, "salute": 9.0, "wave": 11.0, "sit": 5.5, "bang": 10.0, "bow": 9.0, "give": 9.0, "clasp": 9.0, "stop": 7.0, "carve": 8.0, "brush": 9.0, "work": 10.0, "swing": 6.0, "offer": 9.0, "play": 9.0, "stretch": 9.0, "stir": 9.0, "gulp": 9.0, "eat": 6.5, "down": 11.0, "rise": 10.0,
	"flint": 9.0, "chop": 15.0, "stew": 7.0, "loud": 8.0, "grace": 9.0, "spring": 10.0, "cart": 7.0, "high": 9.0, "slurp": 8.0, "settle": 7.0, "sink": 7.0, "paper": 9.0, "prone": 13.0, "cheer": 10.0, "letter": 8.0, "pray": 9.0, "wipe": 9.0, "whistle": 7.0, "pack": 12.0, "cheek": 8.0, "laugh": 9.0,
	"gift": 8.0, "accept": 8.0, "take": 8.0, "keep": 8.0, "let": 8.0, "parasol": 8.0, "sway": 6.0, "bonk": 12.0, "sob": 8.0, "note": 6.0, "cover": 8.0, "ears": 7.0, "peek": 6.0}      # 1초에 넘기는 장. 적지 않은 동작은 숨쉬기와 같습니다
const TOP := {"sit": 0.6, "wave": 1.2, "stir": 0.6, "hug": 0.6, "gulp": 0.6, "empty": 0.6, "eat": 0.6, "sit_feed": 0.6, "sit_take": 0.6, "down": 0.55, "prone": 0.4, "letter": 0.6, "pray": 0.6, "wipe": 0.6, "cheek": 0.6, "flop": 0.35, "note": 0.6, "cover": 0.6, "ears": 0.6, "peek": 0.45, "bed": 0.3}      # 선 키의 이만큼까지 차지하는 동작. 말풍선과 이름표가 그 위에 뜹니다
const LOOP := {"panic": 3, "slam": 8, "salute": 5, "wave": 2, "bow": 8, "give": 12, "clasp": 8, "stop": 8, "brush": 16, "offer": 7, "stretch": 16, "gulp": 99, "down": 99, "rise": 99,
	"grace": 99, "spring": 99, "cart": 99, "high": 99, "slurp": 99, "settle": 99, "sink": 99, "paper": 99, "prone": 99, "cheer": 2, "letter": 99, "pray": 99, "wipe": 99, "whistle": 2, "pack": 4, "cheek": 99, "laugh": 2,
	"gift": 99, "accept": 99, "take": 99, "keep": 99, "let": 99, "parasol": 99, "bonk": 99, "sob": 3, "cover": 99, "ears": 99, "peek": 99}      # 한 번 다 보인 뒤 되풀이할 첫 장. 적지 않으면 처음부터이고, 99 는 마지막 장에 멈춥니다
const CALM_ACTS := ["idle", "sit"]      # 숨만 쉬는 동작. 여럿이 한 박자로 숨 쉬지 않게, 시작한 때가 아니라 저마다의 나이로 셉니다

static var _faces := {}

var id := ""
var side := "us"
## 이름표에 적을 말. 이름을 들은 뒤에는 이름입니다(names.gd).
var title: String:
	get:
		return Names.tag(id)
var home := Vector2.ZERO      # 이쪽에서 설 자리
var away := Vector2.ZERO      # 저쪽에서 설 자리
## 앉은(또는 앉으러 가는) 자리. -1 이면 땅에 있습니다.
var seat := -1
## 배에 앉아 있는지. 그동안의 자리는 ferry.gd 가 배에 맞춰 옮깁니다.
var aboard := false
## 겁에 질려 떠는지.
var scared := false
## 손에 든 것: "" 없음, bowl 그릇, pot 앞에 내놓은 가마솥, lid 작은 냄비를 머리 위로, catch 슬라임을 담은 작은 냄비, open 뚜껑을 떨어뜨린 작은 냄비.
## 그것을 든 모습의 시트가 따로 있으면(ferry.py 의 looks) 그 시트로 갈아입습니다.
var held := "":
	set(value):
		held = value
		wear(_looks.get(value, _looks.get("", "")))
## 신이 나서 제자리에서 튀는 정도(0 이면 가만히).
var glee := 0.0
## 덤벼들려고 으르렁거리는 정도(0 이면 얌전함). 무기를 치켜들고 침을 흘립니다.
var rage := 0.0
## 서 있는 동안 되풀이할 동작(stir 솥 젓기, sit 앉아 있기, slam 냄비로 내리덮기).
var motion := ""
## 연출이 붙잡아 둔 [동작, 장]. 비어 있지 않으면 걷던 것도 멈추고 그 장만 그립니다(모두 딱 멈춘 순간).
var held_still: Array = []
## 연출이 고른 장. 0 이상이면 동작을 흘리지 않고 그 장에 멈춰 둡니다(올린 주먹을 거꾸로 내릴 때).
var hold := -1
## 서두르지 않고 걷는 중인지. 그쪽으로 걷는 그림(walk.png)이 있으면 달리는 그림 대신 씁니다.
var gentle := false
## 휘청거리는 정도(0 이면 똑바로 섬).
var sway := 0.0
## 냄비로 덮을 수 있는 거리. 0 보다 크면 발치에 금빛 고리로 보입니다.
var net := 0.0
var tall := 160.0
var wide := 70.0
var _legs := 60.0         # 앉으면 뱃전에 가려지는 다리의 길이
var _sizes := {}          # 시트마다의 [키, 너비]. ferry.py 가 그림에서 재어 적습니다
var _looks := {}          # 손에 든 것마다 갈아입을 시트의 이름
var _brow: Array = []     # 얼굴의 자리 [발에서 잰 x, y, 한 변]
var _bowl: Array = []     # 그릇의 자리 [발에서 잰 x, y]. 빈손이 있으면 그 손이고, 두 손이 무기를 쥐었으면 발치입니다. 비어 있으면 등에 가려 보이지 않습니다
var _seated := Sprite2D.new()      # 배에 앉아 허리 위만 보이는 모습
var _hand := Sprite2D.new()
var _spit := Node2D.new()
var _road: Array[Vector2] = []
var _run_speed := RUN
var _after := Callable()
var _age := 0.0
var _acting := ""         # 지금 그리는 동작과, 그것을 시작한 때
var _since := 0.0
## 뛰는 동안에도 시킨 동작의 장을 그대로 보입니다(끌어안은 우산, 벗어 놓은 짐). 끄면 달리는 장으로 뜁니다.
var poised := false
var _leap := -1.0         # 뛰기 시작한 뒤의 시간. 음수면 땅에 있습니다
var _leap_sec := LEAP
var _leap_tall := 60.0
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _air := 0.0
var _squash := 0.0


func outfit(row: Dictionary) -> void:
	id = row.id
	side = row.side
	home = Vector2(row.near[0], row.near[1])
	away = Vector2(row.far[0], row.far[1])
	_legs = row.legs
	_sizes = row.size
	_brow = row.face
	_bowl = row.get("bowl", [])
	_looks = row.get("looks", {}).merged({"": row.who})
	_age = home.x * 0.013
	for part: Sprite2D in [_seated, _hand]:
		part.centered = false
		add_child(part)
	_seated.region_enabled = true
	_seated.material = Figure.plain()
	_spit.draw.connect(_drool)
	add_child(_spit)
	wear(row.who)


## who 의 시트로 그립니다(가마솥을 멘 대장과 내려놓은 대장처럼 모습마다 이름이 다릅니다). 아직 없는 모습이면 그대로 둡니다.
func wear(who: String) -> void:
	if not _sizes.has(who):
		return
	tall = _sizes[who][0]
	wide = _sizes[who][1]
	stride = tall / REED
	figure.who = who


## 맨손일 때의 모습을 바꿉니다.
func dress(who: String) -> void:
	_looks[""] = who
	wear(_looks.get(held, who))


## 얼굴만 오린 네모난 그림. 화면 위의 표에 씁니다. 큰 얼굴은 반으로 줄입니다.
func face(side_: int) -> Texture2D:
	var who: String = _looks[""]
	if not _faces.has(who):
		var image := Figure.cut(Figure.sheet(who, "idle"), Rect2i(Vector2i(_middle(who)) + Vector2i(_brow[0], _brow[1]), Vector2i.ONE * int(_brow[2])))
		image.resize(side_, side_, Image.INTERPOLATE_BILINEAR)
		_faces[who] = ImageTexture.create_from_image(image)
	return _faces[who]


## 시트의 한 칸 안에서 발이 놓인 자리.
static func _middle(who: String) -> Vector2:
	return Figure.FOOT + Vector2.ONE * (Figure.cell(who) - Figure.CELL) * 0.5


## 제자리로 돌려놓습니다.
func put(at: Vector2) -> void:
	place(at, Vector2.DOWN)
	seat = -1
	aboard = false
	scared = false
	held = ""
	glee = 0.0
	rage = 0.0
	motion = ""
	held_still = []
	hold = -1
	gentle = false
	sway = 0.0
	net = 0.0
	visible = true
	modulate = Color.WHITE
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
	var road: Array[Vector2] = [to]
	if not world.open_line(position, to):
		road = world.way_to(position, to)
	tread(road, speed, then)


## 정해 준 점들을 차례로 밟고 갑니다. 물건을 돌아가야 하는 길에 씁니다.
func tread(points: Array[Vector2], speed := RUN, then := Callable()) -> void:
	following = false
	_leap = -1.0
	_air = 0.0
	_run_speed = speed * (HEAVY if tall > 180.0 and figure.columns("run") == 0 else 1.0)
	_after = then
	_road.assign(points)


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


## 이 자리에 서서 기다리다가, 주인공이 다가오면 그때부터 따라다닙니다.
func wait_up() -> void:
	tag_along()
	_met = false


func look_at_spot(at: Vector2) -> void:
	if at.distance_to(position) > 4.0:
		facing = (at - position).normalized()


func step(dt: float) -> void:
	if not held_still.is_empty():
		figure.show_frame(held_still[0], held_still[1], facing)
		return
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
			_lap = fposmod(_lap + go / (_gait()[1] * stride), 1.0)
			left -= go
			if position.distance_to(_road[0]) < 0.5:
				position = _road.pop_front()
			elif go <= 0.0:
				break
		if _road.is_empty():
			_speed = 0.0
			_done()
	elif following:
		super.step(dt)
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


func _gait() -> Array:
	var calm := gentle or not (following or airborne() or _run_speed >= SLOW)
	if figure.columns("run") > 0 and not (calm and figure.row_frames("walk", facing) > 0):
		return [figure.easy, Figure.AMBLES[figure.who], facing] if calm and figure.ambling(facing, _run_speed) else ["run", LAPS.get(figure.who, LAP), facing]
	return ["walk", PACES.get(figure.who, TRUDGE), facing]


## 동작을 시작한 지 sec 초일 때 그릴 장. many 는 그 동작의 장 수이고, 한 번 다 보인 뒤에는 LOOP 부터 되풀이합니다.
static func beat(act: String, sec: float, many: int) -> int:
	var count := int(sec * RATE.get(act, BREATH))
	var from := mini(LOOP.get(act, 0), many - 1)
	return count if count < many else from + (count - many) % (many - from)


## 멈춰 있는 동안 그릴 동작.
func _act() -> String:
	for act: String in ["roar", "thump"] if rage > 0.0 else ["panic"] if scared else [motion]:
		if act != "" and figure.columns(act) > 0:
			return act
	return "idle"


func _show() -> void:
	var act := _act()
	if act != _acting:
		_acting = act
		_since = _age
	if _speed > 12.0 and not aboard:
		var gait := _gait()
		figure.show_frame(gait[0], int(_lap * figure.row_frames(gait[0], facing)), facing)
	elif _leap >= 0.0 and act != "slam" and not poised:      # 다리를 벌린 장으로 뜁니다
		figure.show_frame(_gait()[0], 2, facing)
	else:
		_lap = 0.0
		var way := facing
		if aboard:      # 뱃머리 쪽을 보다가, 비명을 지르거나 으르렁거릴 때는 앞을 봅니다
			way = Vector2.DOWN if scared or rage > 0.0 else Vector2.ONE.normalized()
		if figure.row_frames(act, way) == 0:      # 남쪽 한 방향만 있는 동작
			way = Vector2.DOWN
		var many := maxi(figure.row_frames(act, way), 1)
		figure.show_frame(act, mini(hold, many - 1) if hold >= 0 else beat(act, _age if act in CALM_ACTS else _age - _since, many), way)
	var hop := absf(sin(_age * 7.0)) * glee + (absf(sin(_age * 10.0)) * 0.8 * rage if act == "idle" else 0.0)
	var puff := 1.0 - 0.16 * _squash * sin(_squash * PI)
	var body: Node2D = _seated if aboard else figure
	figure.visible = not aboard
	_seated.visible = aboard
	if aboard:      # 허리에서 자릅니다
		var cell := Figure.cell(figure.who)
		var foot := _middle(figure.who)
		_seated.texture = Figure.sheet(figure.who, figure.shown[0])
		_seated.region_rect = Rect2(figure.shown[2] * cell, figure.shown[1] * cell, cell, foot.y - _legs)
		_seated.offset = -Vector2(foot.x, foot.y - _legs)
	body.position = Vector2(roundf(2.0 * sin(_age * 62.0)) if scared and act == "idle" else 0.0, -_air - roundf(BOUNCE * hop))
	body.scale = Vector2(2.0 - puff, puff)
	body.rotation = 0.12 * sway * sin(_age * 2.6)
	head = _seen() + _air + 26.0
	_show_hand(body.position.y)
	_spit.queue_redraw()
	queue_redraw()


## 보이는 키.
func _seen() -> float:
	return tall - _legs if aboard else tall * TOP.get(_acting, 1.0)


## 손에 들거나 발치에 내려놓은 그릇과, 앞에 내놓은 가마솥.
func _show_hand(up: float) -> void:
	_hand.visible = held == "pot" or (held == "bowl" and not _bowl.is_empty())
	if not _hand.visible:
		return
	_hand.texture = load(ART % ("cauldron" if held == "pot" else held))
	var size := _hand.texture.get_size()
	_hand.offset = -Vector2(size.x * 0.5, size.y)
	_hand.scale = Vector2.ONE
	if held == "pot":      # 배에서는 뱃전 뒤에 낮게 안아 옆 사람의 얼굴을 가리지 않습니다
		_hand.position = Vector2(0, up + (44.0 if aboard else 14.0) - 5.0 * absf(sin(_age * 9.0)))
		_hand.scale = Vector2.ONE * (0.8 if aboard else 1.0)
	else:
		_hand.position = Vector2(_bowl[0], _bowl[1] + (up if _bowl[1] < 0.0 else 0.0))      # 발치의 그릇은 몸이 뛰어도 가만히 있습니다


## 으르렁거리며 흘리는 침.
func _drool() -> void:
	if rage <= 0.0:
		return
	var mouth := Vector2(_brow[0] + _brow[2] * 0.5, _brow[1] + _brow[2] * 0.72 - _air + (_legs if aboard else 0.0))
	for i in 3:
		var x := fposmod(_age * 1.1 + i / 3.0, 1.0)
		var at := (mouth + Vector2(9.0 * (i - 1), 50.0 * x * x)).round()
		_spit.draw_rect(Rect2(at - Vector2(1, 3), Vector2(3, 8 - i)), Color(0.80, 0.94, 1.0, 0.9 * (1.0 - x)))


func _draw() -> void:
	if aboard:
		return
	var size := clampf(1.0 - _air / 200.0, 0.4, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, clampf(wide * 0.36, 26.0, 72.0) * size, Color(0.03, 0.02, 0.05, 0.36 * size))
	if net > 0.0:
		draw_set_transform(Vector2.ZERO)
		for i in 28:
			var at := Rules.screen(Vector2.from_angle(TAU * i / 28.0 + _age * 0.5) * net).round()
			draw_rect(Rect2(at - Vector2(5, 3), Vector2(10, 5)), Color("4a3214"))
			draw_rect(Rect2(at - Vector2(4, 2), Vector2(8, 3)), Color("ffd27a"))
