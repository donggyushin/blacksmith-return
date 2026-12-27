class_name Ferry
extends CanvasLayer
## 하늘 나룻배의 퍼즐(기획서 4.7.3). 맵 json 의 ferry(tools/art/ferry.py 의 FERRY)를 읽습니다.
## 규칙은 둘뿐입니다: 배는 딱 seats 명이 타야 뜨고, 어디서든 오크가 우리보다 많아지면 밀립니다(danger). 시험도 같은 판정을 부릅니다.
## 마디(beat): arrive 선착장으로 걸어감 → meet 만남 → load 태우기 ⇄ sail 건너는 중(밀리면 danger 를 지나 되돌아옴)
##   → short 하나가 모자람 → chase 슬라임 몰기 → last 마지막 배 → over 저쪽에서의 이야기 → free 다 끝나 돌아다님.
## 싸움이 없는 맵이라 공격 키로 태우고, 내리고, 사슬을 풉니다(press). 배가 되돌아오면 그 배에 탔던 사람만 제자리로 돌아갑니다.

const REACH := 100.0         # 이만큼 가까운 사람과 말뚝에 손을 씁니다(바닥의 px)
const LEDGE := 58.0          # 배에 탄 사람을 부를 수 있는, 물가에서의 거리
const BRISK := 3.0           # 건너는 동안과 밀린 장면에서 공격 키를 누르면 이만큼 빨라집니다
const NET := [84.0, 175.0]   # 냄비로 덮을 수 있는 거리. 오래 쫓을수록 처음 값에서 끝 값으로 늘어납니다
const NET_SEC := 20.0
const US := Color("9fd0ff")
const ORC := Color("b4e06a")
const PAPER := Color(0.07, 0.05, 0.08, 0.82)
const INK := Color("f7efdf")
const GOLD := Color("ffd27a")
const COUNT := ["", "하나", "둘"]

var world: Fight
## 지금의 마디. 이 맵이 아니면 "". 시험이 읽습니다.
var beat := ""
## 건너간 배의 수.
var trip := 0
## 이 배를 잘못 태워 되돌아온 횟수.
var fails := 0
var boat := SkyBoat.new()
var slime := Slime.new()
var folk := {}                    # 이름 → Traveler. 주인공은 없습니다
var sides := {}                   # 이름 → 어느 편인지(us, orc, 슬라임은 none)
var crew: Array[String] = []      # 배에 탔거나 타러 가는 차례. 자리의 차례와 같습니다
var far: Array[String] = []       # 저쪽에 있는 사람
## 지금 공격 키를 누르면 할 일 {"do", "who"}. 없으면 비어 있습니다.
var target := {}
## 밀린 자리와 그 수 {"at", "us", "orc"}. 화면에 띄우는 동안만 있습니다.
var clash := {}
var hunt := 0.0                   # 슬라임을 쫓은 시간

var _rules := {}
var _run := 0
var _docked := false              # 배가 이쪽에 묶여 있는지
var _brisk := false
var _skip := false                # 말을 다 읽어 다음으로 넘깁니다
var _shied := false               # 막내가 첫 배를 한 번 마다했는지
var _told := {}                   # 한 번만 하는 말
var _used := {}                   # 해 본 손짓. 해 본 것에는 키를 적지 않습니다
var _road: Array[Vector2] = []    # 연출에서 주인공이 걸어갈 길
var _gaze := Vector2.INF          # 연출이 정한 카메라의 자리
var _double := Traveler.new()     # 배에 탄 주인공. 진짜 주인공은 걸을 자리에 묶여 있어, 타는 동안 숨기고 대신 태웁니다
var _camp := Node2D.new()         # 저쪽에 건 냄비와 모닥불
var _pot := Sprite2D.new()
var _steam := Node2D.new()
var _post := Sprite2D.new()
var _chain := Node2D.new()
var _face := Control.new()
var _strong: FontVariation
var _cap: StyleBoxTexture
var _age := 0.0
var _idle := 0.0                  # 처음 태우기까지 망설인 시간


func _ready() -> void:
	layer = 1
	_strong = Coach.font(700)
	_cap = Hud.key_box("key_small", 8, 7, 11)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	add_child(_face)


# --- 규칙 ---

## ids 를 편마다 센 [우리, 오크]. 어느 편도 아닌 슬라임은 세지 않습니다.
static func count(ids: Array, by: Dictionary) -> Array:
	return ["us", "orc"].map(func(side: String) -> int: return ids.filter(func(id: String) -> bool: return by[id] == side).size())


## 우리가 밀리는지. 우리가 한 명도 없는 곳과 같은 수는 괜찮습니다.
static func outnumbered(ids: Array, by: Dictionary) -> bool:
	var number := count(ids, by)
	return number[0] > 0 and number[1] > number[0]


## 이쪽에 stay 를 남기고 crew 를 태워, 먼저 간 gone 에게 보내면 밀리는 자리(boat, near, far). 괜찮으면 "".
static func danger(stay: Array, crew_: Array, gone: Array, by: Dictionary) -> String:
	if outnumbered(crew_, by):
		return "boat"
	if outnumbered(stay, by):
		return "near"
	return "far" if outnumbered(gone + crew_, by) else ""


## left(이쪽에 남은 사람과 배에 탄 사람)일 때 id 가 타지 않으려 하는지.
static func refuses(id: String, left: Array, rules: Dictionary, by: Dictionary) -> bool:
	if id == rules.steer:      # 사슬을 푸는 사람은 모두 태워 보낸 뒤 마지막 배에 탑니다
		return left.size() > int(rules.seats)
	if id == rules.shy:        # 제 식구가 아직 이쪽에 있으면 주인공의 대검에서 떨어지지 않습니다
		return left.any(func(other: String) -> bool: return other != id and by[other] == by[id])
	return false


# --- 준비 ---

func setup(rules: Dictionary) -> void:
	_rules = rules
	var people := world.people_layer()
	for row: Dictionary in rules.folk:
		var one := Traveler.new()
		people.add_child(one)
		one.setup(world, "reed")
		one.outfit(row)
		folk[row.id] = one
		sides[row.id] = row.side
	sides["hero"] = "us"
	sides["slime"] = "none"
	folk[rules.shy].carry_pot()
	world.guest.queue_free()      # 리드도 배에 타야 하므로, 따라다니는 동행을 탈 줄 아는 사람으로 바꿉니다
	world.guest = folk.reed
	people.add_child(_double)
	_double.setup(world, "hero")
	_double.outfit({"id": "hero", "side": "us", "name": "", "who": "hero_great", "size": {"hero_great": [157, 74]}, "near": [0, 0], "far": [0, 0], "legs": 58})
	people.add_child(boat)
	people.add_child(slime)
	slime.setup(world, rules.slime)
	_post.texture = load(SkyBoat.ART % "post")
	_post.offset = Vector2(0, -_post.texture.get_height() * 0.5 + 4.0)
	_post.position = Fight._point(rules.post)
	people.add_child(_post)
	_chain.draw.connect(_paint_chain)
	_post.add_child(_chain)
	_camp.position = Fight._point(rules.pot)
	people.add_child(_camp)
	var fire := Flame.column(Vector2(0, 2), 24.0, 58.0)
	fire.power = 1.0
	_camp.add_child(fire)
	_pot.texture = load(SkyBoat.ART % "pot")
	_pot.offset = Vector2(0, -_pot.texture.get_height() * 0.5 - 26.0)
	_camp.add_child(_pot)
	_steam.draw.connect(_paint_steam)
	_camp.add_child(_steam)
	world.way_to(Fight._point(rules.post), Fight._point(rules.slime.trap))      # 길 찾기의 칸을 미리 만들어, 막내가 뛰기 시작할 때 멈칫하지 않습니다


## 나루터에 처음 들어선 모습으로 되돌립니다.
func reset() -> void:
	if _rules.is_empty():
		return
	_run += 1
	beat = "arrive"
	trip = 0
	fails = 0
	hunt = 0.0
	crew.clear()
	far.clear()
	target = {}
	clash = {}
	_told.clear()
	_road.clear()
	_shied = false
	_brisk = false
	_gaze = Vector2.INF
	_camp.visible = false
	_pot.texture = load(SkyBoat.ART % "pot")
	_double.visible = false
	world.hero.visible = true
	for one: Traveler in folk.values():
		one.put(one.home)
	folk.dad.wear("orc_dad")
	slime.reset()
	_moor()


## 나루터인지. 싸움이 없는 곳이라 공격 키를 이 놀이가 받고, 대검의 불도 풀지 않습니다.
func on() -> bool:
	return beat != ""


# --- 매 프레임 ---

func step(dt: float) -> void:
	if _rules.is_empty():
		return
	_age += dt
	boat.step(dt * (BRISK if _brisk else 1.0))
	slime.step(dt)
	for one: Traveler in folk.values() + [_double]:
		if one != world.guest:      # 동행은 Fight 가 움직입니다
			one.step(dt)
		if one.aboard:
			one.position = boat.seat(one.seat)
	world.hero.heat = 0.0
	_lead_hero()
	match beat:
		"arrive":
			if world.hero.position.x > _rules.meet.from:
				_meet()
		"chase":
			_hunt(dt)
	if not _told.has("bored") and beat != "chase" and slime.state == "hide" and not world.over:
		_say("bored")
	target = _find()
	_idle = _idle + dt if beat == "load" and not _used.has("board") else 0.0
	_chain.queue_redraw()
	_steam.queue_redraw()
	_face.queue_redraw()


## 카메라가 볼 자리. 선착장에 있으면 두 절벽이 다 보이게 멈춰 있고, 숲 어귀로 가면 그쪽으로 옮겨 갑니다.
func view() -> Vector2:
	var row: Array = _rules.view
	if _gaze != Vector2.INF:
		return _gaze
	if beat == "free":
		return Vector2(world.hero.position.x + world.hero.facing.x * 26.0, row[4])
	if beat == "chase":      # 몰아야 할 슬라임과 막내의 자리가 처음부터 함께 보입니다
		return Vector2(row[1], row[4])
	return Vector2(clampf(remap(world.hero.position.x, row[2], row[3], row[0], row[1]), row[1], row[0]), row[4])


func _lead_hero() -> void:
	while not _road.is_empty() and world.hero.position.distance_to(_road[0]) < 8.0:
		_road.pop_front()
	if world.over:
		world.ending.walk = (_road[0] - world.hero.position).normalized() * 0.8 if not _road.is_empty() else Vector2.ZERO


# --- 손짓 ---

## 가장 가까운 할 일. do: board 태우기, off 내리기, ride 주인공이 타기, cast 사슬 풀기, sign 말뚝의 글 읽기.
func _find() -> Dictionary:
	if world.over or not _docked or beat not in ["load", "last"] or (beat == "last" and crew.size() < 2):      # 마지막 배는 막내와 슬라임이 먼저 탑니다
		return {}
	var hero := world.hero
	var best := {}
	var least := REACH
	var mine := not refuses(_rules.steer, _left(), _rules, sides)
	for one: Traveler in folk.values():
		var gap := Rules.span(one.position - hero.position)
		if not one.idle() or crew.has(one.id) or far.has(one.id) or gap >= least or crew.size() >= int(_rules.seats) or mine:
			continue
		if one.following and (_shied or not best.is_empty()):      # 졸졸 따라다니는 막내가 다른 사람을 가로채지 않습니다
			continue
		if best.get("who", "") == _rules.shy and one.id != _rules.shy:
			least = REACH
		least = gap
		best = {"do": "board", "who": one.id}
	var edge: Array = _rules.near_edge
	var bank := Geometry2D.get_closest_point_to_segment(hero.position, Fight._point(edge[0]), Fight._point(edge[1]))
	var gap := Rules.span(bank - hero.position)
	if gap < LEDGE and gap < least:
		if mine:
			best = {"do": "ride", "who": "hero"}
			least = gap
		elif not crew.is_empty():
			best = {"do": "off", "who": crew[-1]}
			least = gap
		elif best.is_empty():
			best = {"do": "steer", "who": "hero"}
	var post := Rules.span(_post.position - hero.position)
	if post < REACH and post < least:
		best = {"do": "ride" if mine else ("cast" if _full() else "sign"), "who": "post"}
	return best


## 무엇을 해야 할지 몰라 한참 아무도 태우지 않았는지. 안내 창이 뜨면 배를 가리므로, 정말 필요할 때만 띄웁니다.
func puzzled() -> bool:
	return _idle > 6.0


## 이쪽에 남은 사람과 배에 탄 사람.
func _left() -> Array:
	return sides.keys().filter(func(id: String) -> bool: return not far.has(id) and (id != "slime" or crew.has(id)))


## 배를 뺀, 이쪽 절벽에 있는 사람.
func _near() -> Array:
	return _left().filter(func(id: String) -> bool: return not crew.has(id))


## 셋이 모두 앉아 등불이 다 켜졌는지.
func _full() -> bool:
	return boat.lit.all(func(on_: bool) -> bool: return on_)


## 공격 키를 눌렀습니다.
func press() -> void:
	if beat in ["sail", "danger"]:
		_brisk = _brisk or _told.has("seen")      # 처음 밀린 장면은 제 빠르기로 봅니다
		return
	if world.over:
		_skip = true
		return
	if target.is_empty():
		return
	world.hud.pressed("attack")
	_used[target.do] = true
	match target.do:
		"board":
			var one: Traveler = folk[target.who]
			world.coach.did("ferry")
			if refuses(one.id, _left(), _rules, sides):
				_shy_away(one)
			else:
				_board(one)
		"off":
			_go_home(folk[crew.pop_back()])
			Sound.play("roll", -8.0)
		"ride":
			if beat == "last":
				_last_sail()
			else:
				_come_up_short()
		"steer":
			_say("steer")
		"cast":
			_sail()
		"sign":
			if crew.is_empty():
				_say("sign")
			else:
				world.speech.clear()
				world.speech.say(world.hero, _rules.say.few[1] % COUNT[mini(crew.size(), 2)], 0.01, 2.0)


# --- 타고 내리기 ---

## 자리 seat 앞의 물가.
func _ledge(seat: int, edge := "near_edge") -> Vector2:
	var row: Array = _rules[edge]
	return Vector2(clampf(boat.seat(seat).x, row[0][0], row[1][0]), row[0][1])


## 배로 달려가 뛰어올라 앉습니다. 가는 동안 다른 사람도 부를 수 있습니다.
func _board(one: Traveler, then := Callable()) -> void:
	var seat := crew.size()
	crew.append(one.id)
	one.seat = seat
	one.glee = 0.0
	one.walk(_ledge(seat), Traveler.RUN, func() -> void:
		Sound.play("roll", -8.0)
		one.leap(boat.seat(seat), func() -> void:
			one.aboard = true
			_light(seat)
			if _full() and trip == 0 and not _told.has("full"):
				_say("full")
			if then.is_valid():
				then.call()))


func _light(seat: int) -> void:
	boat.light(seat, true)
	Sound.play("lamp", -4.0, 0.0)
	if _full():
		Sound.play("boat_rise", -6.0, 0.0)


## 배에서 내려 to 로 갑니다. 아직 타러 달려가던 중이면 그 자리에서 돌아섭니다.
func _get_off(one: Traveler, to: Vector2, edge: String, then := Callable()) -> void:
	var land := _ledge(one.seat, edge)
	if one.seat < boat.lit.size():
		boat.light(one.seat, false)
	one.seat = -1
	if one.aboard or one.airborne():
		one.aboard = false
		one.leap(land, func() -> void: one.walk(to, Traveler.RUN, then))
	else:
		one.walk(to, Traveler.RUN, then)


## 배에서 내려 이쪽의 제자리로 돌아가 앞을 봅니다.
func _go_home(one: Traveler) -> void:
	_get_off(one, one.home, "near_edge", func() -> void: one.facing = Vector2(0.4, 1.0).normalized())


## 첫 배에 태우려 한 막내는 배에 올랐다가 폴짝 뛰어내려 대검 곁으로 돌아옵니다.
func _shy_away(kid: Traveler) -> void:
	_shied = true
	var seat := mini(crew.size(), int(_rules.seats) - 1)
	var run := _run
	kid.walk(_ledge(seat), Traveler.RUN, func() -> void: kid.leap(boat.seat(seat), func() -> void:
		if run != _run:
			return
		_roar(kid, 3)
		kid.leap(_ledge(seat), kid.tag_along)
		_say("clingy", 0.9)))


## 배를 이쪽에 묶습니다. 둘째 배에는 신이 난 막내가 제가 먼저 올라탑니다.
func _moor() -> void:
	boat.moor(Fight._point(_rules.boat.near))
	_docked = true
	if beat == "load" and trip == 1 and crew.is_empty():
		_hop_in(folk[_rules.shy], _run)


func _hop_in(kid: Traveler, run: int) -> void:
	kid.following = false
	if not kid.idle():
		if not await _until(kid.idle, 4.0, run) or crew.size() >= int(_rules.seats):
			return
	_board(kid, func() -> void: _roar(kid, 3))
	kid.glee = 1.0


# --- 말 ---

func _say(key: String, after := 0.01) -> void:
	_told[key] = true
	var line: Array = _rules.say[key]
	world.speech.say(_who(line[0]), line[1], after, Speech.reading(line[1]))


## 말할 사람. 배에 탄 주인공은 대신 탄 그림이 말합니다.
func _who(id: String) -> Node2D:
	if id == "hero":
		return _double if _double.visible else world.hero
	return folk[id]


func _roar(one: Traveler, index: int, after := 0.01) -> void:
	world.speech.say(one, _rules.roar[index], after, 1.3)


## 말하고, 다 읽을 때까지 기다립니다.
func _tell(key: String, run: int) -> bool:
	_told[key] = true
	return await _speak(_rules.say[key][0], _rules.say[key][1], run)


func _speak(id: String, text: String, run: int) -> bool:
	world.speech.clear()
	world.speech.say(_who(id), text, 0.01, Speech.reading(text) + 0.1)
	_skip = false
	return await _until(func() -> bool: return _skip, Speech.reading(text) + 0.1, run)


# --- 장면 ---

func _meet() -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var stage := world.ending
	beat = "meet"
	world.over = true
	hero.enter("idle")
	stage.open()
	_gaze = Fight._point(_rules.meet.look)
	_road = world.way_to(hero.position, Fight._point(_rules.meet.stand))
	folk.reed.walk(Fight._point(_rules.meet.side), 260.0)
	if not await _until(func() -> bool: return _road.is_empty() and folk.reed.idle(), 3.0, run):
		return
	for line: Array in _rules.meet.talk:
		if line.size() > 2 and line[2] == "grab":
			world.dialog.close()
			folk.kid.walk(hero.position + Vector2(-40, 24), Traveler.RUN)
			if not await _until(folk.kid.idle, 2.5, run):
				return
			folk.kid.glee = 1.0
			_roar(folk.kid, 3)
			hero.facing = Vector2(-0.8, 0.6)
			if not await _wait(0.7, run):
				return
		if line[0] != "hero":
			hero.facing = (folk[line[0]].position - hero.position).normalized()
		for one: Traveler in [folk.reed, folk.elf, folk.priest]:
			one.look_at_spot(_who(line[0]).position if one.id != line[0] else hero.position)
		world.speech.clear()
		world.dialog.say(line[0], line[1])
		while not world.dialog.passed:
			await get_tree().process_frame
			if run != _run:
				return
	world.dialog.close()
	folk.kid.glee = 0.0
	folk.kid.tag_along()
	_gaze = Vector2.INF
	stage.finish()
	world.over = false
	beat = "load"


## 사슬을 풀어 배를 띄웁니다. 수가 밀리면 도중에 놀라 되돌아옵니다.
func _sail() -> void:
	_run += 1
	var run := _run
	var where := danger(_near(), crew, far, sides)
	_cast_off()
	if not await _wait(0.45, run):
		return
	boat.sail(Fight._point(_rules.boat.far), _rules.boat.time)
	if where != "":
		if not await _until(func() -> bool: return boat.along() > 0.42, 9.0, run) or not await _scare(where, run):
			return
		boat.sail(Fight._point(_rules.boat.near), _rules.boat.back)
		if not await _until(func() -> bool: return not boat.sailing(), 9.0, run):
			return
		_calm()
		var alone: int = clash.us
		var stays: bool = trip == 1 and crew[0] == _rules.shy      # 맨 앞에 앉은 막내는 신이 나서 내리지 않습니다
		for id in crew.slice(1 if stays else 0):
			_go_home(folk[id])
		crew.resize(1 if stays else 0)
		fails += 1
		_hand_back("load")
		_moor()
		_nudge(where, alone)
		return
	if not await _until(func() -> bool: return not boat.sailing(), 9.0, run):
		return
	var landed := crew.duplicate()
	for id: String in landed:
		_get_off(folk[id], folk[id].away, "far_edge")
		if not await _wait(0.16, run):
			return
	far.append_array(crew)
	crew.clear()
	if not await _wait(0.5, run):
		return
	trip += 1
	fails = 0
	_hand_back("load")
	_settle_in(landed, run)
	boat.sail(Fight._point(_rules.boat.near), _rules.boat.back)
	if not await _until(func() -> bool: return not boat.sailing(), 9.0, run):
		return
	if trip == 2:
		folk[_rules.shy].tag_along()
	_moor()


func _cast_off() -> void:
	beat = "sail"
	_docked = false
	_brisk = false
	world.over = true
	world.speech.clear()
	world.hud.visible = false
	world.hero.enter("idle")
	world.hero.facing = (boat.position - world.hero.position).normalized()
	Sound.play("jail_unlock", -8.0)
	Sound.play("chain_drag", -6.0)


## 조작을 돌려줍니다.
func _hand_back(next: String) -> void:
	beat = next
	_brisk = false
	clash = {}
	world.over = false
	world.hud.visible = true
	world.speech.clear()


## 건너간 사람들이 저쪽에 자리를 잡습니다. 오크 식구는 냄비를 걸고, 우리는 그 앞에 얼어붙습니다. 엘프만 태연합니다.
func _settle_in(landed: Array, run: int) -> void:
	if landed.has("dad"):
		if not await _until(folk.dad.idle, 4.0, run):
			return
		folk.dad.wear("orc_dad_bare")
		_camp.visible = true
		Sound.play("pot_clang", -12.0)
	elif not count(landed, sides)[1] and _camp.visible:
		if not await _until(folk.priest.idle, 4.0, run):
			return
		folk.priest.scared = true
		folk.reed.look_at_spot(_camp.position)
		for id: String in ["dad", "mom", "bro"]:
			folk[id].held = "ladle"
		_say("landed")
		_say("calm", 2.2)


## 밀린 자리에서 오크들이 냄비와 국자를 꺼내고, 밀린 사람들이 비명을 지릅니다. 몇 대 몇인지 함께 보입니다.
func _scare(where: String, run: int) -> bool:
	beat = "danger"
	var there: Array = {"boat": crew, "near": _near(), "far": far + crew}[where]
	var number := count(there, sides)
	var orcs := there.filter(func(id: String) -> bool: return sides[id] == "orc")
	var ours := there.filter(func(id: String) -> bool: return sides[id] == "us")
	orcs.sort_custom(func(a: String, b: String) -> bool: return folk.keys().find(a) < folk.keys().find(b))      # 아빠부터 막내까지
	clash = {"at": where, "us": number[0], "orc": number[1]}
	for i in orcs.size():
		var one: Traveler = folk[orcs[i]]
		one.held = "ladle" if _camp.visible and where == "far" else ["pot", "ladle", "bowl", "ladle"][i]
		if one.held == "pot" and one.id == "dad":
			one.wear("orc_dad_bare")
		one.glee = 1.0
		one.look_at_spot(_who(ours[0]).position)
		_roar(one, i, 0.01 if i == 0 else 9.0)
	Sound.play("pot_clang", -1.0)
	Sound.play("boat_fright", -4.0)
	boat.halt()
	world.shake(5.0)
	if not await _wait(1.0, run):
		return false
	world.speech.clear()
	var loud := ""
	for id: String in ["priest", "reed", "hero"]:
		if ours.has(id):
			if id != "hero":
				folk[id].scared = true
			loud = id if loud == "" else loud
	if loud != "":
		var cry: String = _rules.scream[loud]
		world.speech.say(_who(loud), cry, 0.01, Speech.reading(cry))
		if not await _wait(Speech.reading(cry) * 0.8, run):
			return false
	if ours.has("elf"):
		if not await _tell("calm", run):
			return false
	_told.seen = true
	return true


## 국자와 냄비를 도로 넣습니다.
func _calm() -> void:
	for one: Traveler in folk.values():
		one.scared = false
		one.glee = 0.0
		one.held = ""
	if not _camp.visible:
		folk.dad.wear("orc_dad")


## 같은 배를 자꾸 잘못 태우면 리드가 귀띔합니다. where 와 us 는 방금 밀린 자리와 거기 있던 우리 편의 수입니다.
func _nudge(where: String, us: int) -> void:
	var said := ""
	for row: Array in _rules.hints[mini(trip, _rules.hints.size() - 1)]:
		if fails >= int(row[0]) and row[1] in ["", where] and int(row[2]) in [0, us]:
			said = row[3]
	if said != "":
		world.speech.say(folk.reed, said, 0.9, Speech.reading(said) + 0.6)


## 후치와 막내, 둘뿐이라 배가 뜨지 않습니다. 말뚝의 글을 다시 읽고 슬라임을 떠올립니다.
func _come_up_short() -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var kid: Traveler = folk[_rules.shy]
	beat = "short"
	world.over = true
	world.hud.visible = false
	hero.enter("idle")
	kid.halt()
	_board(kid)
	_mount(1)
	if not await _until(func() -> bool: return kid.aboard and _double.aboard, 4.0, run) or not await _wait(0.9, run):
		return
	if not await _tell("stuck", run) or not await _tell("short", run):
		return
	crew.clear()
	_get_off(kid, kid.home, "near_edge")
	var land := _ledge(1)
	_get_off(_double, land, "near_edge")
	if not await _until(_double.idle, 2.0, run):
		return
	_dismount(land)
	_road = world.way_to(hero.position, _post.position + Vector2(-46, 12))
	if not await _until(func() -> bool: return _road.is_empty(), 4.0, run):
		return
	hero.facing = Vector2(1, -0.3).normalized()
	if not await _wait(0.3, run) or not await _tell("read", run):
		return
	# 카메라가 숲 어귀에서 구경하던 슬라임을 비춥니다
	hero.facing = Vector2(-1, -0.4).normalized()
	world.ending.look = Vector2(_rules.view[1], _rules.view[4])
	if not await _wait(1.1, run):
		return
	world.speech.say(slime, "?", 0.01, 1.2)
	if not await _wait(1.2, run):
		return
	kid.held = "lid"
	kid.walk(Fight._point(_rules.slime.trap), Traveler.RUN)
	if not await _tell("idea", run) or not await _until(kid.idle, 3.0, run):
		return
	_roar(kid, 3)
	slime.state = "flee"
	world.ending.look = Vector2.ZERO
	_hand_back("chase")


## 주인공이 자리 seat 로 뛰어오릅니다.
func _mount(seat: int) -> void:
	_double.figure.who = world.hero.figure.who
	_double.put(world.hero.position)
	world.hero.visible = false
	_double.seat = seat
	_double.walk(_ledge(seat), Traveler.RUN, func() -> void:
		_double.leap(boat.seat(seat), func() -> void:
			_double.aboard = true
			_light(seat)))


func _dismount(at: Vector2) -> void:
	_double.visible = false
	world.hero.position = at
	world.hero.visible = true


## 슬라임은 대검을 멘 주인공의 반대쪽으로 달아납니다. 막내가 냄비를 들고 기다리는 자리로 몰면 덮어 잡습니다.
func _hunt(dt: float) -> void:
	hunt += dt
	var kid: Traveler = folk[_rules.shy]
	kid.net = lerpf(NET[0], NET[1], clampf(hunt / NET_SEC, 0.0, 1.0))
	if hunt > 9.0 and not _told.has("afraid"):
		_say("afraid")
	if slime.grounded() and Rules.span(slime.position - kid.position) < kid.net:
		_catch(kid)


func _catch(kid: Traveler) -> void:
	_run += 1
	var run := _run
	beat = "short"
	slime.state = "caught"
	kid.net = 0.0
	world.speech.clear()
	world.over = true
	world.hero.enter("idle")
	kid.leap(slime.position + Vector2(0, 3), Callable(), 90.0, 0.34)
	if not await _until(kid.idle, 1.0, run):
		return
	slime.visible = false
	kid.held = "catch"
	kid.glee = 1.0
	Sound.play("pot_clang")
	world.shake(6.0)
	world.dust(kid.position, 12)
	if not await _wait(0.8, run):
		return
	_hand_back("last")
	_say("got")
	kid.glee = 0.0
	_board(kid, func() -> void:      # 품에 안긴 슬라임의 몫으로 등불이 하나 더 켜집니다
		if await _wait(0.45, run):
			crew.append("slime")
			_light(1))


## 마지막 배. 셋이 다 타면 저절로 떠납니다.
func _last_sail() -> void:
	_run += 1
	var run := _run
	_cast_off()
	crew.append("hero")
	_mount(2)
	if not await _until(func() -> bool: return _double.aboard, 5.0, run) or not await _wait(1.1, run):
		return
	boat.sail(Fight._point(_rules.boat.far), _rules.boat.time)
	if not await _until(func() -> bool: return not boat.sailing(), 9.0, run):
		return
	far.append_array(crew)
	crew.clear()
	trip += 1
	beat = "over"
	for seat in boat.lit.size():
		boat.light(seat, false)
	var kid: Traveler = folk[_rules.shy]
	_get_off(kid, kid.away, "far_edge", _let_out)
	_get_off(_double, Fight._point(_rules.steer_far), "far_edge")
	if await _until(func() -> bool: return _double.idle() and kid.idle(), 4.0, run):
		_feast(run)


## 막내의 냄비에서 풀려난 슬라임이 풀밭에서 통통 튑니다.
func _let_out() -> void:
	folk[_rules.shy].held = ""
	slime.play(folk[_rules.shy].position, Fight._point(_rules.feast.slime))


## 반전: 냄비는 저녁이었습니다. 말풍선으로만 이어지고, 공격 키를 누르면 다음 말로 넘어갑니다.
func _feast(run: int) -> void:
	_gaze = Vector2(_rules.feast.look, _rules.view[4])
	for one: Traveler in [folk.reed, folk.priest, folk.elf, _double]:
		one.look_at_spot(_camp.position)
	if not await _wait(0.8, run):
		return
	for line: Array in _rules.feast.talk:
		match line[2] if line.size() > 2 else "":
			"open":
				_pot.texture = load(SkyBoat.ART % "pot_open")
				Sound.play("pot_clang", -8.0)
				folk.dad.glee = 1.0
			"sway":
				folk.priest.sway = 1.0
			"bowls":
				for one: Traveler in [folk.priest, folk.reed, folk.elf, _double, folk.kid, folk.mom, folk.bro]:
					one.held = "bowl"
					Sound.play("lamp", -12.0)
					if not await _wait(0.13, run):
						return
			"steady":
				folk.priest.sway = 0.0
				folk.priest.scared = false
			"cheer":
				for id: String in ["dad", "mom", "bro", "kid"]:
					folk[id].glee = 1.0
		if not await _speak(line[0], line[1], run):
			return
	if not await _wait(0.6, run):
		return
	for one: Traveler in folk.values():
		one.glee = 0.0
	_dismount(_double.position)
	_gaze = Vector2.INF
	_hand_back("free")
	folk.reed.held = ""
	folk.reed.fetch()


# --- 기다리기 ---

## sec 초를 기다립니다. 그 사이 처음으로 돌아갔으면 false. 서두르는 동안(_brisk)에는 그만큼 빨리 지나갑니다.
func _wait(sec: float, run: int) -> bool:
	while sec > 0.0:
		await get_tree().process_frame
		if run != _run:
			return false
		if not get_tree().paused:
			sec -= minf(get_process_delta_time(), 1.0 / 30.0) * (BRISK if _brisk else 1.0)
	return true


## done 이 될 때까지, 길어도 sec 초를 기다립니다.
func _until(done: Callable, sec: float, run: int) -> bool:
	while sec > 0.0 and not done.call():
		await get_tree().process_frame
		if run != _run:
			return false
		if not get_tree().paused:
			sec -= minf(get_process_delta_time(), 1.0 / 30.0)
	return true


# --- 그리기 ---

## 뚜껑을 연 냄비에서 오르는 김.
func _paint_steam() -> void:
	if _pot.texture != load(SkyBoat.ART % "pot_open"):
		return
	for i in 7:
		var x := fposmod(_age * 0.42 + i / 7.0, 1.0)
		var at := Vector2(sin(i * 2.4) * 40.0 + 8.0 * sin(_age * 1.7 + i), -112.0 - 74.0 * x)
		_steam.draw_circle((at * 0.5).round() * 2.0, 8.0 + 10.0 * x, Color(1.0, 0.98, 0.94, 0.42 * sin(PI * x)))


## 말뚝에서 배의 고물까지 늘어진 쇠사슬. 묶여 있는 동안에만 보입니다.
func _paint_chain() -> void:
	if not _docked:
		return
	var from := Vector2(8, -46)
	var to := boat.position + Vector2(-160, -34) - _post.position
	for i in 13:
		var x := i / 12.0
		var at := from.lerp(to, x) + Vector2(0, 18.0 * sin(PI * x))
		_chain.draw_circle(at.round(), 4.0, Color("2b2630"))
		_chain.draw_circle(at.round(), 2.4, Color("8c8795") if i % 2 == 0 else Color("5d5866"))


func _paint() -> void:
	if _rules.is_empty() or world.cinema.busy:
		return
	var said := world.speech._said.filter(func(line: Dictionary) -> bool: return line.t >= 0.0).map(func(line: Dictionary) -> Node2D: return line.who)
	if beat not in ["arrive", "meet", "over", "free"]:
		for one: Traveler in folk.values():
			if not said.has(one) and target.get("who", "") != one.id:
				_name(one)
	if not target.is_empty() and not said.has(_mark()):
		_call()
	if not clash.is_empty():
		_score()


## 머리 위의 작은 이름표.
func _name(one: Traveler) -> void:
	var at := _above(one)
	var wide := _strong.get_string_size(one.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_pill(Rect2(at + Vector2(-wide * 0.5 - 8.0, -20), Vector2(wide + 16.0, 21)), PAPER)
	_face.draw_string(_strong, (at + Vector2(-wide * 0.5, -5)).round(), one.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, US if one.side == "us" else ORC)


## 이름표를 달 사람이나 말뚝.
func _mark() -> Node2D:
	if folk.has(target.who):
		return folk[target.who]
	return _post if target.who == "post" else world.hero


func _above(who: Node2D) -> Vector2:
	var tall: float = who.get("head") if who.get("head") != null else 88.0
	return who.get_global_transform_with_canvas() * Vector2(0, -tall)


## 지금 할 수 있는 일. 아직 해 보지 않은 손짓에는 누를 키를 함께 적습니다.
func _call() -> void:
	var text: String = {"board": "태우기", "off": "내리기", "ride": "타기", "steer": "타기", "cast": "사슬 풀기", "sign": "읽기"}[target.do]
	if folk.has(target.who):
		text = "%s %s" % [folk[target.who].title, text]
	var key := "" if _used.has(target.do) else Controls.label("attack")
	var wide := _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var more := 34.0 if key != "" else 0.0
	var at := _above(_mark()) + Vector2(0, roundf(2.0 * sin(_age * 5.0)))
	var box := Rect2(at + Vector2(-(wide + more) * 0.5 - 12.0, -30), Vector2(wide + more + 24.0, 32))
	box.position.x = clampf(box.position.x, 10.0, _face.size.x - box.size.x - 10.0)
	_pill(box.grow(2.0), GOLD)
	_pill(box, Color(PAPER, 0.96))
	if key != "":
		_face.draw_style_box(_cap, Rect2((box.position + Vector2(8, 2)).round(), Vector2(28, 28)))
		_face.draw_string(_strong, (box.position + Vector2(16, 20)).round(), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("33261c"))
	_face.draw_string(_strong, (box.position + Vector2(12.0 + more, 22)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)


## 밀린 자리에 몇 대 몇인지 크게 띄웁니다. 아직 닿지 않은 저쪽은 "내리면"을 붙입니다.
func _score() -> void:
	var at := boat.position + Vector2(-20, -300)
	if clash.at != "boat":
		at = Fight._point(_rules.score[clash.at])
	at = world.get_viewport().get_canvas_transform() * at
	var parts := [["우리 ", INK, 22], [str(clash.us), US, 34], [" : ", INK, 28], [str(clash.orc), ORC, 34], [" 오크", INK, 22]]
	if clash.at == "far":
		parts.push_front(["내리면  ", GOLD, 20])
	var wide := 0.0
	for part: Array in parts:
		wide += _strong.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2]).x
	var box := Rect2((at + Vector2(-wide * 0.5 - 20.0, -26)).round(), Vector2(wide + 40.0, 52))
	box.position.x = clampf(box.position.x, 12.0, _face.size.x - box.size.x - 12.0)
	var beat_ := 0.5 + 0.5 * sin(_age * 11.0)
	_pill(box.grow(4.0 + 2.0 * beat_), Color("ff5a3c").lerp(Color("ffb03c"), beat_))
	_pill(box, Color(PAPER, 0.97))
	var x := box.position.x + 20.0
	for part: Array in parts:
		_face.draw_string(_strong, Vector2(roundf(x), box.position.y + 38.0), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2], part[1])
		x += _strong.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2]).x


func _pill(box: Rect2, color: Color) -> void:
	box = Rect2(box.position.round(), box.size.round())
	_face.draw_rect(Rect2(box.position + Vector2(3, 0), Vector2(box.size.x - 6.0, 3)), color)
	_face.draw_rect(Rect2(box.position + Vector2(0, 3), box.size - Vector2(0, 6)), color)
	_face.draw_rect(Rect2(box.position + Vector2(3, box.size.y - 3.0), Vector2(box.size.x - 6.0, 3)), color)
