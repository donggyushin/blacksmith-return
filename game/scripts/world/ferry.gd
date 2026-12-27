class_name Ferry
extends CanvasLayer
## 하늘 나룻배의 퍼즐(기획서 4.7.3). 맵 json 의 ferry(tools/art/ferry.py 의 FERRY)를 읽습니다.
## 규칙은 둘뿐입니다: 배는 딱 seats 명이 타야 뜨고, 우리가 있는 데서 오크가 더 많아지면 밀립니다(danger). 시험도 같은 판정을 부릅니다.
## 마디(beat): arrive 선착장으로 걸어감 → meet 만남 → load 태우기 ⇄ sail 건너는 중(밀리면 danger 를 지나 되돌아옴) → over 저쪽에서의 이야기 → free 다 끝나 돌아다님.
## 셋째 배는 하나가 모자랍니다. 서쪽 문으로 되돌아가 이전 맵의 슬라임을 잡아 오면(herd.gd) 이어집니다. 건너던 자리는 passage.tale["ferry"] 에 적어 둡니다(_write_down).
## 싸움이 없는 맵이라 공격 키로 태우고, 내리고, 사슬을 풉니다(press). 화면에 띄우는 표와 이름표는 ferry_panel.gd 가 그립니다.

const REACH := 100.0         # 이만큼 가까운 사람과 말뚝에 손을 씁니다(바닥의 px)
const LEDGE := 58.0          # 배에 탄 사람을 부를 수 있는, 물가에서의 거리
const STONE := 66.0          # 비석은 이만큼 다가서야 읽습니다. 둘레에 선 사람을 태우는 일을 가로채지 않습니다
const DOCK := 170.0          # 말뚝에서 이만큼 서쪽부터를 선착장으로 봅니다
const RISE := 200.0          # 처음 들어설 때 카메라를 이만큼 위에 둡니다
const SHADE := Vector2(190, 84)      # 골짜기 바닥에 떨어진 배의 그림자. 배의 바로 아래에서 햇빛의 반대쪽으로 비껴난 만큼
const CHARGE := 470.0        # 수가 많아진 오크들이 달려드는 빠르기
const BRISK := 3.0           # 건너는 동안 공격 키를 누르고 있으면 이만큼 빨라집니다
const WHEN := {"near": 0.16, "boat": 0.45, "far": 0.86}      # 밀린 것을 알아채는 때(건너가는 시간의 몫). 이쪽이면 막 떠났을 때, 저쪽이면 다 와 갈 때입니다

var world: Fight
var panel := FerryPanel.new()
## 지금의 마디. 이 맵이 아니면 "". 시험이 읽습니다.
var beat := ""
## 건너간 배의 수.
var trip := 0
## 이 배를 잘못 태워 되돌아온 횟수.
var fails := 0
## 졸개 오크의 냄비에 든 슬라임의 빛깔. 아직 잡지 않았으면 "".
var slime := ""
var boat := SkyBoat.new()
var pet := Critter.new()          # 다 건너간 뒤 냄비에서 풀려난 슬라임
var folk := {}                    # 이름 → Traveler. 주인공은 없습니다
var sides := {}                   # 이름 → 어느 편인지(us, orc, 슬라임은 none)
var seats: Array[String] = ["", "", ""]      # 자리마다 탔거나 타러 가는 사람. 첫 자리가 뱃머리 쪽입니다
var far: Array[String] = []       # 저쪽에 있는 사람
## 지금 공격 키를 누르면 할 일 {"do", "who"}. 없으면 비어 있습니다.
var target := {}
## 밀린 자리와 그 수 {"at", "us", "orc"}. 화면에 띄우는 동안만 있습니다.
var clash := {}
## 해 본 손짓. 해 본 것에는 키를 적지 않습니다.
var used := {}
var age := 0.0

var _rules := {}
var _run := 0
var _fresh := false               # 막 열려, 적어 둔 자리로 아직 되돌리지 않았는지
var _docked := false              # 배가 이쪽에 묶여 있는지
var _brisk := false
var _skip := false                # 말을 다 읽어 다음으로 넘깁니다
var _told := {}                   # 한 번만 하는 말
var _asked: Array[int] = [0, 0, 0]      # 배마다 들은 힌트의 수
var _why := ""                    # 방금 밀린 까닭에 맞춘 힌트. 다음에 물으면 이것부터 말합니다
var _west := false                # 서쪽 문으로 되돌아가는 중인지
var _eager := false               # 이번에 선착장에 오른 뒤로 졸개 오크가 제가 먼저 올라탔는지
var _road: Array[Vector2] = []    # 연출에서 주인공이 걸어갈 길
var _shade := Node2D.new()        # 골짜기 바닥의 배 그림자
var _gaze := Vector2.INF          # 연출이 정한 카메라의 자리
var _pan: Tween                   # 카메라의 자리를 천천히 옮기는 중이면 그것
var _double := Traveler.new()     # 배에 탄 주인공. 진짜 주인공은 걸을 자리에 묶여 있어, 타는 동안 숨기고 대신 태웁니다
var _camp := Node2D.new()         # 저쪽에 건 가마솥과 모닥불
var _pot := Sprite2D.new()
var _steam := Node2D.new()
var _post := Sprite2D.new()
var _chain := Node2D.new()
var _stele := Node2D.new()        # 비석의 이름표가 뜨는 자리
var _heal := 0.0                  # 성직자의 치료가 빛나는 남은 시간
var _idle := 0.0                  # 처음 태우기까지 망설인 시간


func _ready() -> void:
	layer = 1
	panel.ferry = self
	add_child(panel)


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
	if id == rules.shy:        # 제 무리가 아직 이쪽에 있으면 주인공의 대검에서 떨어지지 않습니다
		return left.any(func(other: String) -> bool: return other != id and by[other] == by[id])
	return false


## 배에 탔거나 타러 가는 사람.
func crew() -> Array:
	return seats.filter(func(id: String) -> bool: return id != "")


## 배를 뺀, 이쪽 땅에 있는 사람.
func near() -> Array:
	return _left().filter(func(id: String) -> bool: return not seats.has(id))


## 이쪽에 남은 사람과 배에 탄 사람.
func _left() -> Array:
	return sides.keys().filter(func(id: String) -> bool: return not far.has(id) and (id != "slime" or seats.has(id)))


## 셋이 모두 앉아 등불이 다 켜졌는지.
func full() -> bool:
	return boat.lit.all(func(on_: bool) -> bool: return on_)


func _room() -> int:
	return seats.count("")


## 그 사람이 차지하는 자리. 졸개 오크는 냄비에 든 슬라임까지 둘입니다.
func _needs(id: String) -> int:
	return 2 if id == _rules.shy and slime != "" else 1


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
	world.guest.queue_free()      # 리드도 배에 타야 하므로, 따라다니는 동행을 탈 줄 아는 사람으로 바꿉니다
	world.guest = folk.reed
	people.add_child(_double)
	_double.setup(world, "hero")
	_double.outfit(rules.hero)
	people.add_child(boat)
	people.add_child(pet)
	pet.setup(world, "pink", Vector2.ZERO)
	pet.tame = true
	pet.visible = false
	for row: Array in [["deck", rules.deck[0]], ["deck", rules.deck[1]], ["chalk", rules.chalk]]:
		var laid := Sprite2D.new()
		laid.texture = load(SkyBoat.ART % row[0])
		laid.centered = false
		laid.position = Fight._point(row[1])
		world.floor_layer().add_child(laid)
	_post.texture = load(SkyBoat.ART % "post_chain")
	_post.offset = Vector2(0, -_post.texture.get_height() * 0.5 + 4.0)
	_post.position = Fight._point(rules.post)
	people.add_child(_post)
	if world.vista:
		_shade.draw.connect(_paint_shade)
		world.vista.add_child(_shade)
		world.vista.move_child(_shade, 1)      # 골짜기 바닥 위, 안개 아래
	_chain.draw.connect(_paint_chain)
	_post.add_child(_chain)
	_stele.position = Fight._point(rules.stele) - Vector2(0, 38)
	people.add_child(_stele)
	_camp.position = Fight._point(rules.pot) + Vector2(0, 1)
	people.add_child(_camp)
	var fire := Flame.column(Vector2(0, 6), 66.0, 74.0)
	fire.power = 1.0
	_camp.add_child(fire)
	_pot.texture = load(SkyBoat.ART % "cauldron")
	_pot.offset = Vector2(0, -_pot.texture.get_height() * 0.5 - 26.0)
	_camp.add_child(_pot)
	_steam.draw.connect(_paint_steam)
	_camp.add_child(_steam)
	world.way_to(folk.boss.home, _ledge(0))      # 길 찾기의 칸을 미리 만들어, 처음 태울 때 멈칫하지 않습니다


## 나루터에 처음 들어선 모습으로 되돌립니다. 건너던 판이면 다음 장에 _pick_up 이 적어 둔 자리로 옮깁니다.
func reset() -> void:
	if _rules.is_empty():
		return
	_run += 1
	_fresh = true
	beat = "arrive"
	trip = 0
	fails = 0
	slime = ""
	seats.assign(["", "", ""])
	far.clear()
	target = {}
	clash = {}
	used.clear()
	_told.clear()
	_asked.assign([0, 0, 0])
	_why = ""
	_west = false
	_eager = false
	_road.clear()
	_brisk = false
	if _pan:
		_pan.kill()
	_gaze = Vector2.INF
	_heal = 0.0
	_camp.visible = false
	_pot.texture = load(SkyBoat.ART % "cauldron")
	_double.visible = false
	pet.visible = false
	world.hero.visible = true
	for one: Traveler in folk.values():
		one.put(one.home)
	folk.boss.dress("orc_boss")
	folk.elf.motion = "sit"      # 엘프는 성직자가 그은 금 위에 앉아 볕을 쬐고 있습니다
	folk.elf.facing = Vector2(-0.7, 0.7)
	_moor()


## 건너던 자리를 적어 둡니다. 맵을 오가도 남고 저장에도 들어갑니다.
func _write_down() -> void:
	world.passage.tale["ferry"] = {"trip": trip, "far": far.duplicate(), "seats": seats.duplicate(), "fails": fails, "slime": slime,
		"told": _told.duplicate(), "asked": _asked.duplicate(), "used": used.duplicate(), "done": beat in ["over", "free"]}


## 배가 many 번 건너간 뒤의 적어 둔 것. 되는 차례(오크 셋, 그다음 우리 셋)로 건넌 것으로 봅니다. 도중부터 해 볼 때 씁니다.
static func after(many: int, rules: Dictionary) -> Dictionary:
	var gone: Array = []
	for side: String in ["orc", "us"].slice(0, many):
		gone.append_array(rules.folk.filter(func(one: Dictionary) -> bool: return one.side == side and one.id != rules.shy).map(func(one: Dictionary) -> String: return one.id))
	return {"trip": many, "far": gone, "seats": ["", "", ""], "fails": 0, "slime": "", "told": {}, "asked": [0, 0, 0], "used": {}, "done": false}


## 건너던 판이면 적어 둔 자리 그대로 놓습니다. 다 건넌 판이면 저쪽에서 이어집니다. `-- --trip=2` 는 둘째 배가 건너간 뒤부터 해 보는 인자입니다.
func _pick_up() -> void:
	var was: Dictionary = world.passage.tale.get("ferry", {})
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--trip=") and was.is_empty():
			was = after(int(arg.trim_prefix("--trip=")), _rules)
	if was.is_empty():
		world.cut_to(view())
		return
	trip = was.trip
	fails = was.fails
	slime = was.slime
	far.assign(was.far)
	seats.assign(was.seats)
	_told = was.told.duplicate()
	_asked.assign(was.asked)
	used = was.used.duplicate()
	beat = "free" if was.done else "load"
	for id: String in folk:
		var one: Traveler = folk[id]
		one.put(one.away if far.has(id) else one.home)
		if seats.has(id):
			one.seat = seats.find(id)
			one.aboard = true
	_moor()
	if trip > 0:
		_hang_pot()
	var runt: Traveler = folk[_rules.shy]
	if was.done:
		boat.moor(Fight._point(_rules.boat.far))      # 마지막 배는 저쪽에 남아 있습니다
		_docked = false
		_pot.texture = load(SkyBoat.ART % "cauldron_open")
		runt.put(runt.away)
		pet.dress(slime)
		pet.stay(Fight._point(_rules.feast.slime))
		world.hero.position = Fight._point(_rules.steer_far)
		world.cut_to(world.hero.position)
		folk.reed.put(world.hero.position + Vector2(-90, 10))
		folk.reed.tag_along()
		return
	for one: Traveler in [runt, folk.reed]:
		if not far.has(one.id) and not seats.has(one.id):
			one.put(world.settle(world.hero.position + Vector2(-86 if one == runt else 86, 34)))
			one.tag_along()
	_west = true
	runt.held = "lid" if slime == "" else "catch"


## 나루터인지. 싸움이 없는 곳이라 공격 키를 이 놀이가 받고, 대검의 불도 풀지 않습니다.
func on() -> bool:
	return beat != ""


## 문이 닫혀 있는지. 만나기 전과 배가 건너는 동안에는 맵을 떠나지 못합니다.
func shut() -> bool:
	return on() and (world.over or _fresh or beat == "arrive")


## 만나기 전에 들어온 문으로 되돌아가려 하면 막아서는 자리와 말. 없으면 비어 있습니다.
func hold() -> Dictionary:
	return {"edge": _rules.door, "ask": _rules.say.early[1]} if beat == "arrive" else {}


# --- 매 프레임 ---

func step(dt: float) -> void:
	if _rules.is_empty():
		return
	if _fresh:
		_fresh = false
		_pick_up()
	age += dt
	_brisk = world.over and beat in ["sail", "danger"] and Input.is_action_pressed("attack")
	var pace := dt * (BRISK if _brisk else 1.0)
	boat.step(pace)
	if world.vista:
		_shade.position = (world.vista.below(boat.position) + SHADE).round()
	if pet.visible:
		pet.step(dt)
	for one: Traveler in folk.values() + [_double]:
		if one != world.guest or _brisk:      # 동행은 Fight 가 움직입니다. 빨리 감는 동안에는 모자란 만큼 더 갑니다
			one.step(pace if one != world.guest else pace - dt)
		if one.aboard:
			one.position = boat.seat(one.seat)
	world.hero.heat = 0.0
	_heal = maxf(0.0, _heal - dt)
	_lead_hero()
	if beat == "arrive" and world.hero.position.x > _rules.meet.from:
		_meet()
	if beat == "load" and not world.over:
		_mind_west()
		_mind_dock()
	target = _find()
	_idle = _idle + dt if beat == "load" and not used.has("board") else 0.0
	_chain.queue_redraw()
	_steam.queue_redraw()
	panel.queue_redraw()


## 카메라가 볼 자리. 평소에는 주인공을 따라가다가, 선착장에 오면 배까지 한눈에 담고, 배가 떠나면 배를 따라갑니다.
func view() -> Vector2:
	if _gaze != Vector2.INF:
		return _gaze
	if beat in ["sail", "danger"] or _double.visible:
		return boat.position + Vector2(0, -90)
	var here := world.hero.position + Vector2(0, -50) + world.hero.facing * 26.0
	if beat == "arrive":      # 처음에는 눈을 들어 높은 돌문을 다 보이고, 걸어가는 동안 제 높이로 내려옵니다. 남쪽의 오크들은 그동안 화면 아래에 숨습니다
		return here + Vector2(0, -RISE) * smoothstep(_rules.meet.from, _rules.door[0] + 100.0, world.hero.position.x)
	if beat != "load":
		return here
	return here.lerp(Fight._point(_rules.dock), 0.7 * smoothstep(DOCK * 2.4, DOCK * 0.6, _post.position.x - world.hero.position.x))


func _lead_hero() -> void:
	while not _road.is_empty() and world.hero.position.distance_to(_road[0]) < 8.0:
		_road.pop_front()
	if world.over:
		world.ending.walk = (_road[0] - world.hero.position).normalized() * 0.8 if not _road.is_empty() else Vector2.ZERO


## 서쪽 문으로 되돌아가려 하면 졸개 오크가 냄비를 쳐들고 따라옵니다. 이쪽 땅에 남은 리드도 따라오고, 돌아오면 제자리로 갑니다.
func _mind_west() -> void:
	var gone: bool = world.hero.position.x < _rules.west
	if gone == _west:
		return
	_west = gone
	var runt: Traveler = folk[_rules.shy]
	var reed: Traveler = folk.reed
	if gone:
		if seats.has(runt.id):
			_leave_seat(runt, _ledge(runt.seat), "near_edge", runt.tag_along)
		if slime == "":
			runt.held = "lid"
			if not _told.has("wait"):
				_say("wait", 0.4)
		if near().has("reed"):
			reed.tag_along()
	else:
		if slime == "":
			runt.held = ""
		if near().has("reed"):
			reed.halt()
			reed.walk(reed.home)
	_write_down()


## 주인공이 선착장에 있으면 졸개 오크가 신이 나서 먼저 올라탑니다. 제 무리가 다 건너간 둘째 배에는 한 번만, 이쪽에 둘만 남은 셋째 배에는 선착장에 오를 때마다입니다.
func _mind_dock() -> void:
	var here: bool = world.hero.position.x > _post.position.x - DOCK
	if not here:
		_eager = false
	elif (trip == 2 or (trip == 1 and not _told.has("hop"))) and _docked and not _eager and not seats.has(_rules.shy):
		_eager = true
		_told["hop"] = true
		_hop_in(folk[_rules.shy], _run)
		if trip == 2 and slime != "" and not _told.has("back"):
			_say("back", 0.5)


# --- 손짓 ---

## 가장 가까운 할 일. do: board 태우기, off 내리기, ride 주인공이 타기, steer 아직 탈 차례가 아님, cast 사슬 풀기, early 아직 풀 때가 아님, sign 비석 읽기.
func _find() -> Dictionary:
	if world.over or not _docked or beat != "load" or world.hero.position.x < _rules.west:
		return {}
	var hero := world.hero
	var best := {}
	var least := REACH
	var left := _left()
	var mine := not refuses(_rules.steer, left, _rules, sides)
	for tagging: bool in [false, true]:      # 졸졸 따라다니는 사람이 다른 사람을 가로채지 않게, 곁에 아무도 없을 때만 봅니다
		for one: Traveler in folk.values():
			var gap := Rules.span(one.position - hero.position)
			if one.following != tagging or (tagging and not best.is_empty()) or gap >= least or not one.idle() or far.has(one.id) or seats.has(one.id):
				continue
			if _room() < _needs(one.id) or (_told.has("clingy") and refuses(one.id, left, _rules, sides)):
				continue
			least = gap
			best = {"do": "board", "who": one.id}
	var edge: Array = _rules.near_edge
	var bank := Geometry2D.get_closest_point_to_segment(hero.position, Fight._point(edge[0]), Fight._point(edge[1]))
	var gap := Rules.span(bank - hero.position)
	if gap < LEDGE and gap < least:
		if mine:
			best = {"do": "ride", "who": "hero"}
			least = gap
		elif not crew().is_empty():
			best = {"do": "off", "who": _seated_by(hero.position.x)}
			least = gap
		elif best.is_empty():
			best = {"do": "steer", "who": "hero"}
	var post := Rules.span(_post.position - hero.position)
	if post < REACH and post < least:
		best = {"do": "ride" if mine else ("cast" if full() else "early"), "who": "post"}
		least = post
	var stone := Rules.span(Fight._point(_rules.stele) - hero.position)
	if stone < STONE and stone < least:
		best = {"do": "sign", "who": "stele"}
	return best


## 물가의 x 에 섰을 때 가장 가까운 자리에 앉은 사람. 슬라임이 앉은 자리는 냄비를 안은 졸개 오크입니다.
func _seated_by(x: float) -> String:
	var best := -1
	for i in seats.size():
		if seats[i] != "" and (best < 0 or absf(boat.seat(i).x - x) < absf(boat.seat(best).x - x)):
			best = i
	return _rules.shy if seats[best] == "slime" else seats[best]


## 무엇을 해야 할지 몰라 한참 아무도 태우지 않았는지. 안내 창이 뜨면 배를 가리므로, 정말 필요할 때만 띄웁니다.
func puzzled() -> bool:
	return _idle > 9.0


## 공격 키를 눌렀습니다.
func press() -> void:
	if world.over:
		_skip = true
		return
	if target.is_empty():
		return
	world.hud.pressed("attack")
	used[target.do] = true
	match target.do:
		"board":
			var one: Traveler = folk[target.who]
			world.coach.did("ferry")
			if refuses(one.id, _left(), _rules, sides):
				_shy_away(one)
			else:
				_board(one)
		"off":
			_go_home(folk[target.who])
			Sound.play("roll", -8.0)
		"ride":
			if slime != "":
				_last_sail()
			else:
				_come_up_short()
		"steer":
			_say("steer")
		"cast":
			_sail()
		"sign":
			_say("sign")
		"early":
			if crew().is_empty():
				_say("empty")
			else:
				var line: String = _rules.say.few[1] % ["하나", "둘"][mini(crew().size(), 2) - 1]
				world.speech.clear()
				world.speech.say(world.hero, line, 0.01, 2.0)


## H 를 눌렀습니다. 리드가 지금 막힌 배에 맞춰 한 단계씩 더 말합니다. 방금 밀렸으면 그 까닭부터이고, 끝까지 들었으면 마지막 것을 되풀이합니다.
func hint() -> void:
	if beat != "load" or world.over:
		return
	var rows: Dictionary = _rules.hints[mini(trip, 2)]
	var said := ""
	if slime != "" and rows.has("done"):
		said = rows.done
	elif _why != "":
		said = _why
		_why = ""
	else:
		said = rows.steps[mini(_asked[mini(trip, 2)], rows.steps.size() - 1)]
		_asked[mini(trip, 2)] += 1
	used["hint"] = true
	world.speech.clear()
	world.speech.say(folk.reed, said, 0.01, Speech.reading(said) + 1.6, folk.reed.title)


# --- 타고 내리기 ---

## 자리 seat 앞의 물가.
func _ledge(seat: int, edge := "near_edge") -> Vector2:
	var row: Array = _rules[edge]
	return Vector2(clampf(boat.seat(seat).x, row[0][0], row[1][0]), row[0][1])


## 배로 달려가 뛰어올라 앉습니다. 가는 동안 다른 사람도 부를 수 있습니다.
func _board(one: Traveler, then := Callable()) -> void:
	var seat := seats.find("")
	seats[seat] = one.id
	if _needs(one.id) > 1:
		seats[seats.find("")] = "slime"
	one.seat = seat
	one.glee = 0.0
	one.walk(_ledge(seat), Traveler.RUN, func() -> void:
		Sound.play("roll", -8.0)
		one.leap(boat.seat(seat), func() -> void:
			one.aboard = true
			_light(seat)
			if _needs(one.id) > 1:
				_light_pet(one)
			if full() and trip == 0 and not _told.has("full"):
				_say("full")
			if then.is_valid():
				then.call()))


func _light(seat: int) -> void:
	boat.light(seat, true)
	Sound.play("lamp", -4.0, 0.0)
	if full():
		Sound.play("boat_rise", -6.0, 0.0)


## 냄비에 안긴 슬라임의 몫으로 등불이 하나 더 켜집니다.
func _light_pet(runt: Traveler) -> void:
	if await _wait(0.4, _run) and runt.aboard and seats.has("slime"):
		_light(seats.find("slime"))


## 배에서 내려 to 로 갑니다. 아직 타러 달려가던 중이면 그 자리에서 돌아섭니다.
func _leave_seat(one: Traveler, to: Vector2, edge: String, then := Callable()) -> void:
	var land := _ledge(one.seat, edge)
	for id: String in [one.id] + (["slime"] if one.id == _rules.shy else []):
		if seats.has(id):
			boat.light(seats.find(id), false)
			seats[seats.find(id)] = ""
	one.seat = -1
	if one.aboard or one.airborne():
		one.aboard = false
		one.leap(land, func() -> void: one.walk(to, Traveler.RUN, then))
	else:
		one.walk(to, Traveler.RUN, then)


## 배에서 내려 이쪽의 제자리로 돌아가 앞을 봅니다. 졸개 오크는 주인공의 대검 곁으로 옵니다.
func _go_home(one: Traveler) -> void:
	if one.id == _rules.shy:
		_leave_seat(one, _ledge(one.seat), "near_edge", one.tag_along)
	else:
		_leave_seat(one, one.home, "near_edge", func() -> void: one.facing = Vector2(0.4, 1.0).normalized())


## 첫 배에 태우려 한 졸개 오크는 배에 올랐다가 폴짝 뛰어내려 대검 곁으로 돌아옵니다.
func _shy_away(runt: Traveler) -> void:
	var seat := maxi(seats.find(""), 0)
	var run := _run
	runt.walk(_ledge(seat), Traveler.RUN, func() -> void: runt.leap(boat.seat(seat), func() -> void:
		if run != _run:
			return
		runt.leap(_ledge(seat), runt.tag_along)
		_say("clingy", 0.2)))


## 배를 이쪽에 묶습니다. 아직 앉아 있는 사람의 등불은 켜 둡니다.
func _moor() -> void:
	boat.moor(Fight._point(_rules.boat.near))
	for i in seats.size():
		if seats[i] != "":
			boat.light(i, true)
	_docked = true


## 제가 먼저 올라탑니다.
func _hop_in(runt: Traveler, run: int) -> void:
	runt.following = false
	if not runt.idle() and not await _until(runt.idle, 4.0, run):
		return
	if _room() >= _needs(runt.id) and not seats.has(runt.id):
		_board(runt)
		runt.glee = 1.0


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


## 말하고, 다 읽을 때까지 기다립니다.
func _tell(key: String, run: int) -> bool:
	_told[key] = true
	return await _speak(_rules.say[key][0], _rules.say[key][1], run)


func _speak(id: String, text: String, run: int) -> bool:
	var sec := Speech.reading(text) + 0.1
	world.speech.clear()
	world.speech.say(_who(id), text, 0.01, sec)
	_skip = false
	while sec > 0.0 and not _skip:
		if not await _wait(0.03, run):
			return false
		sec -= 0.03
	return true


# --- 장면 ---

func _meet() -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var stage := world.ending
	var runt: Traveler = folk[_rules.shy]
	beat = "meet"
	world.over = true
	hero.enter("idle")
	stage.open()
	_gaze = Fight._point(_rules.meet.look)
	_road = world.way_to(hero.position, Fight._point(_rules.meet.stand))
	folk.reed.walk(Fight._point(_rules.meet.side), 260.0)
	if not await _until(func() -> bool: return _road.is_empty() and folk.reed.idle(), 4.0, run):
		return
	for line: Array in _rules.meet.talk:
		if line.size() > 2 and line[2] == "grab":
			world.dialog.close()
			runt.walk(hero.position + Vector2(-40, 24), Traveler.RUN)
			if not await _until(runt.idle, 2.5, run):
				return
			runt.glee = 1.0
			hero.facing = Vector2(-0.8, 0.6)
			if not await _wait(0.5, run):
				return
		if line[0] != "hero":
			hero.facing = (folk[line[0]].position - hero.position).normalized()
		for one: Traveler in [folk.reed, folk.priest]:
			one.look_at_spot(_who(line[0]).position if one.id != line[0] else hero.position)
		world.speech.clear()
		world.dialog.say(line[0], line[1])
		while not world.dialog.passed:
			await get_tree().process_frame
			if run != _run:
				return
	world.dialog.close()
	runt.glee = 0.0
	runt.tag_along()
	folk.elf.motion = ""
	folk.reed.walk(folk.reed.home)
	_gaze = Vector2.INF
	stage.finish()
	world.over = false
	beat = "load"
	_write_down()


## 사슬을 풀어 배를 띄웁니다. 카메라는 배를 따라 협곡을 건너고, 수가 밀리면 도중에 놀라 되돌아옵니다.
func _sail() -> void:
	_run += 1
	var run := _run
	var home := Fight._point(_rules.boat.near)
	var where := danger(near(), crew(), far, sides)
	_cast_off()
	if not await _wait(0.45, run):
		return
	boat.sail(Fight._point(_rules.boat.far), _rules.boat.time)
	if where != "":
		if not await _until(func() -> bool: return boat.along() > WHEN[where], 9.0, run) or not await _scare(where, run):
			return
		var gone := boat.position.distance_to(home) / Fight._point(_rules.boat.far).distance_to(home)
		boat.sail(home, _rules.boat.back * maxf(gone, 0.35))
		_gaze = Vector2.INF
		if await _until(func() -> bool: return not boat.sailing(), 9.0, run):
			_fall_back(where)
		return
	if not await _until(func() -> bool: return not boat.sailing(), 9.0, run):
		return
	var landed := crew()
	for id: String in landed:
		_leave_seat(folk[id], folk[id].away, "far_edge")
		if not await _wait(0.16, run):
			return
	far.append_array(landed)
	trip += 1
	fails = 0
	_why = ""
	_write_down()
	if not await _show_far(landed, run):
		return
	boat.sail(home, _rules.boat.back)
	_gaze = Vector2.INF
	if not await _until(func() -> bool: return not boat.sailing(), 9.0, run):
		return
	_hand_back()
	_moor()


## 밀린 배가 되돌아왔습니다. 그 배에 탔던 사람만 제자리로 돌아갑니다.
func _fall_back(where: String) -> void:
	_calm()
	var us: int = clash.us
	for id: String in crew():
		if id != "slime" and not (trip == 1 and id == _rules.shy):      # 둘째 배의 졸개 오크는 신이 나서 내리지 않습니다
			_go_home(folk[id])
	fails += 1
	for row: Array in _rules.hints[mini(trip, 2)].why:
		if row[0] == where and int(row[1]) in [0, us]:
			_why = row[2]
	_hand_back()
	_moor()
	var number := count(_left(), sides)
	if number[0] == number[1]:      # 같은 수로 돌아왔으니 오크들도 물러납니다. 같은 수는 괜찮다는 것을 여기서 알려 줍니다
		var even: String = _rules.say.even[1]
		world.speech.say(folk.boss, even, 0.7, Speech.reading(even))


func _cast_off() -> void:
	beat = "sail"
	_docked = false
	world.over = true
	world.speech.clear()
	world.hud.visible = false
	world.hero.enter("idle")
	world.hero.facing = (boat.position - world.hero.position).normalized()
	Sound.play("jail_unlock", -8.0)
	Sound.play("chain_drag", -6.0)


## 조작을 돌려줍니다.
func _hand_back(next := "load") -> void:
	beat = next
	clash = {}
	world.over = false
	world.hud.visible = true
	world.speech.clear()
	if _pan:
		_pan.kill()
	_gaze = Vector2.INF


## 건너간 사람들이 저쪽에 자리를 잡는 것을 보여 줍니다. 오크들은 가마솥을 걸고, 우리는 그 앞에 얼어붙습니다. 엘프만 태연합니다.
func _show_far(landed: Array, run: int) -> bool:
	_gaze = Fight._point(_rules.land)
	var last: Traveler = folk[landed[-1]]
	if not await _until(last.idle, 4.0, run):
		return false
	if landed.has("boss"):
		if not await _until(folk.boss.idle, 4.0, run):
			return false
		_hang_pot()
		Sound.play("pot_clang", -8.0)
		return await _tell("soup", run)
	folk.priest.scared = true
	for id: String in ["reed", "priest"]:
		folk[id].look_at_spot(_camp.position)
	return await _tell("landed", run) and await _tell("calm", run)


## 대장 오크가 등에 진 가마솥을 모닥불 위에 겁니다.
func _hang_pot() -> void:
	folk.boss.dress("orc_boss_bare")
	folk.boss.motion = "stir"
	_camp.visible = true


## 밀린 자리에서 오크들이 무기를 치켜들며 달려들고, 밀린 사람들이 비명을 지릅니다. 몇 대 몇인지는 위의 표가 보입니다.
func _scare(where: String, run: int) -> bool:
	beat = "danger"
	var there: Array = {"boat": crew(), "near": near(), "far": far + crew()}[where]
	var number := count(there, sides)
	var orcs := folk.keys().filter(func(id: String) -> bool: return there.has(id) and sides[id] == "orc")      # 대장부터 졸개까지
	var ours := ["priest", "reed", "hero", "elf"].filter(func(id: String) -> bool: return there.has(id))      # 비명이 큰 차례
	clash = {"at": where, "us": number[0], "orc": number[1]}
	if where != "boat":
		_gaze = Fight._point(_rules.scare[where])
	boat.halt()
	for id: String in orcs:
		var one: Traveler = folk[id]
		one.rage = 1.0
		one.motion = ""
		one.facing = Vector2.DOWN      # 치켜드는 동작은 앞모습뿐입니다
		if where == "boat":      # 비좁은 배 위에서는 달려들 데가 없습니다
			_brandish(one)
	Sound.play("boat_fright", -4.0)
	world.shake(5.0)
	if not _told.has("more"):
		_told["more"] = true
		if not await _speak(orcs[0], _rules.more, run):
			return false
	if where != "boat" and not await _charge(_rules.charge[where], orcs, ours, run):
		return false
	var mean: String = orcs[mini(fails, orcs.size() - 1)]      # 밀릴 때마다 다른 오크가 으르렁거립니다
	if not await _speak(mean, _rules.threat[mean], run):
		return false
	if ours[0] != "elf":
		for id: String in ours:
			if folk.has(id) and id != "elf":
				folk[id].scared = true
		if not await _speak(ours[0], _rules.scream[ours[0]], run):
			return false
	if ours.has("elf") and not _told.has("calm"):
		return await _tell("calm", run)
	return true


## 오크들이 우르르 달려들고, 몰린 사람은 달아납니다. spots 의 mob 은 오크들이 앞에서부터 서는 자리이고, 나머지는 사람마다 달아날 자리입니다.
func _charge(spots: Dictionary, orcs: Array, ours: Array, run: int) -> bool:
	var going: Array[Traveler] = []
	for id: String in orcs:
		if seats.has(id) or id == _rules.shy or (id == "boss" and _camp.visible) or going.size() >= spots.mob.size():
			continue
		var orc: Traveler = folk[id]
		orc.rage = 0.0
		orc.walk(Fight._point(spots.mob[going.size()]), CHARGE, _brandish.bind(orc))
		going.append(orc)
	for id: String in ours:
		if spots.has(id) and folk.has(id) and not seats.has(id):
			var one: Traveler = folk[id]
			one.walk(Fight._point(spots[id]), Traveler.RUN, func() -> void: one.facing = Vector2.LEFT)
			going.append(one)
	if spots.has("hero"):
		_road = world.way_to(world.hero.position, Fight._point(spots.hero))
	var left := 3.0
	while left > 0.0 and (not _road.is_empty() or going.any(func(one: Traveler) -> bool: return not one.idle())):
		Sound.play("chief_land", -14.0, 0.12)      # 쿵쿵거리는 발소리
		world.shake(2.6)
		if not await _wait(0.21, run):
			return false
		left -= 0.21
	if spots.has("hero"):
		world.hero.facing = Vector2(-1.0, 0.15).normalized()
	return true


## 우리 앞에 버티고 서서 무기를 치켜듭니다. 가마솥을 진 대장은 그것을 앞에 쿵 내려놓습니다.
func _brandish(one: Traveler) -> void:
	one.rage = 1.0
	one.facing = Vector2.DOWN
	world.shake(5.0)
	if one.id == "boss" and not _camp.visible:
		one.held = "pot"
		Sound.play("pot_clang", -1.0)
	if not one.aboard:
		world.dust(one.position, 12)


## 무기를 내리고 제자리로 돌아갑니다. 건 적 없는 가마솥은 도로 집니다.
func _calm() -> void:
	for one: Traveler in folk.values():
		one.scared = false
		one.rage = 0.0
		if one.id == _rules.shy:
			continue
		one.held = ""
		var home := one.away if far.has(one.id) else one.home
		if not seats.has(one.id) and one.position.distance_to(home) > 4.0:
			one.walk(home, Traveler.RUN, func() -> void: one.look_at_spot(_camp.position if far.has(one.id) else one.position + Vector2(4.0, 10.0)))
	if _camp.visible:
		folk.boss.motion = "stir"


## 주인공과 졸개 오크, 둘뿐이라 배가 뜨지 않습니다. 까닭도 방법도 말하지 않고, 등불 하나가 꺼져 있는 것만 보여 줍니다.
func _come_up_short() -> void:
	_run += 1
	var run := _run
	var runt: Traveler = folk[_rules.shy]
	world.over = true
	world.hud.visible = false
	world.hero.enter("idle")
	if not seats.has(runt.id):
		runt.halt()
		_board(runt)
	var seat := seats.find("")
	seats[seat] = "hero"
	_mount(seat)
	if not await _until(func() -> bool: return runt.aboard and _double.aboard, 4.0, run) or not await _wait(1.2, run) or not await _tell("stuck", run):
		return
	_go_home(runt)
	seats[seat] = ""
	boat.light(seat, false)
	_double.aboard = false
	var land := _ledge(seat)
	_double.leap(land)
	if not await _until(_double.idle, 2.0, run):
		return
	_dismount(land)
	_eager = true      # 방금 내렸으니, 선착장을 떠났다가 돌아올 때까지는 제가 먼저 타지 않습니다
	_hand_back()
	_write_down()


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


## 마지막 배. 셋이 다 타면 저절로 떠납니다.
func _last_sail() -> void:
	_run += 1
	var run := _run
	var runt: Traveler = folk[_rules.shy]
	_cast_off()
	if not seats.has(runt.id):
		runt.halt()
		_board(runt)
	var seat := seats.find("")
	seats[seat] = "hero"
	_mount(seat)
	if not await _until(full, 5.0, run) or not await _tell("three", run):
		return
	boat.sail(Fight._point(_rules.boat.far), _rules.boat.time)
	if not await _until(func() -> bool: return not boat.sailing(), 9.0, run):
		return
	far.append_array(crew())
	trip += 1
	beat = "over"
	_leave_seat(runt, runt.away, "far_edge", _let_out)
	boat.light(seat, false)
	seats[seat] = ""
	_double.aboard = false
	_double.leap(_ledge(seat, "far_edge"), func() -> void: _double.walk(Fight._point(_rules.steer_far)))
	_gaze = Fight._point(_rules.feast.look)
	_write_down()
	if await _until(func() -> bool: return _double.idle() and runt.idle(), 5.0, run):
		_feast(run)


## 졸개 오크의 냄비에서 풀려난 슬라임이 풀밭에서 통통 튑니다.
func _let_out() -> void:
	folk[_rules.shy].held = ""
	pet.dress(slime)
	pet.let_out(folk[_rules.shy].position, Fight._point(_rules.feast.slime))


## 반전: 가마솥은 정말 저녁거리를 찾는 중이었습니다. 말풍선으로만 이어지고, 공격 키를 누르면 다음 말로 넘어갑니다.
func _feast(run: int) -> void:
	var elf: Traveler = folk.elf
	var priest: Traveler = folk.priest
	var runt: Traveler = folk[_rules.shy]
	for one: Traveler in [folk.reed, priest, elf, _double, folk.axe, folk.club]:
		one.look_at_spot(_camp.position)
	if not await _wait(0.8, run):
		return
	for line: Array in _rules.feast.talk:
		match line[2] if line.size() > 2 else "":
			"open":
				var plain: String = SkyBoat.ART % "cauldron_water"      # 뚜껑을 열면 아직 맹물입니다
				_pot.texture = load(plain if ResourceLoader.exists(plain) else SkyBoat.ART % "cauldron_open")
				Sound.play("pot_clang", -8.0)
				folk.axe.rage = 1.0
			"sway":
				priest.scared = true
				priest.sway = 1.0
			"give":
				folk.axe.rage = 0.0
				elf.walk(_camp.position + Vector2(64, 40), 220.0)
				if not await _until(elf.idle, 2.0, run):
					return
				elf.look_at_spot(_camp.position)
				Sound.play("lamp", -6.0)
			"bowls":
				priest.scared = false
				priest.sway = 0.0
				elf.walk(elf.away, 220.0)
				_pot.texture = load(SkyBoat.ART % "cauldron_open")
				Sound.play("slime_land", -10.0)
				folk.boss.motion = ""
				for one: Traveler in [priest, folk.reed, elf, _double, runt, folk.axe, folk.club]:
					one.held = "bowl"
					Sound.play("lamp", -12.0)
					if not await _wait(0.13, run):
						return
			"ouch":
				runt.held = ""
				runt.scared = true
			"heal":
				priest.held = ""
				priest.walk(Fight._point(_rules.feast.heal), 260.0)
				if not await _until(priest.idle, 3.0, run):
					return
				priest.look_at_spot(runt.position)
				_heal = 1.8
				Sound.play("lamp", -4.0)
			"again":
				priest.look_at_spot(_camp.position)
			"cheer":
				runt.scared = false
				for id: String in ["boss", "axe", "club", "runt"]:
					folk[id].glee = 1.0
		if not await _speak(line[0], line[1], run):
			return
	if not await _wait(0.6, run):
		return
	for one: Traveler in folk.values():
		one.glee = 0.0
	folk.boss.motion = "stir"
	# 리드가 앞서 달려가, 다음에 갈 길을 알려 줍니다
	var reed: Traveler = folk.reed
	reed.held = ""
	reed.walk(Fight._point(_rules.onward.stand))
	_pan = create_tween()
	_pan.tween_property(self, "_gaze", Fight._point(_rules.onward.look), 1.2).set_trans(Tween.TRANS_SINE)
	if not await _until(reed.idle, 4.0, run):
		return
	reed.facing = Vector2.DOWN
	if not await _tell("onward", run):
		return
	_dismount(_double.position)
	_hand_back("free")
	reed.wait_up()
	_write_down()


# --- 기다리기 ---

## sec 초를 기다립니다. 그 사이 처음으로 돌아갔으면 false. 빨리 감는 동안(_brisk)에는 그만큼 빨리 지나갑니다.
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

## 뚜껑을 연 가마솥에서 오르는 김과, 성직자가 이를 낫게 해 주는 빛.
func _paint_steam() -> void:
	if _heal > 0.0:
		var at: Vector2 = folk[_rules.shy].position - _camp.position + Vector2(0, -60)
		for i in 10:
			var x := fposmod(age * 0.9 + i / 10.0, 1.0)
			var spot := (at + Vector2(sin(i * 2.4 + age) * 34.0, 40.0 - 90.0 * x)).round()
			var color := Color(1.0, 0.93, 0.62, minf(_heal * 2.0, 1.0) * sin(PI * x))
			_steam.draw_rect(Rect2(spot - Vector2(1, 5), Vector2(2, 10)), color)
			_steam.draw_rect(Rect2(spot - Vector2(5, 1), Vector2(10, 2)), color)
	if _pot.texture == load(SkyBoat.ART % "cauldron"):
		return
	for i in 7:
		var x := fposmod(age * 0.42 + i / 7.0, 1.0)
		var at := Vector2(sin(i * 2.4) * 40.0 + 8.0 * sin(age * 1.7 + i), -158.0 - 84.0 * x)      # 솥의 아가리에서 피어오름
		_steam.draw_circle((at * 0.5).round() * 2.0, 7.0 + 12.0 * x, Color(1.0, 0.98, 0.94, 0.22 * sin(PI * x)))


## 까마득한 골짜기 바닥을 지나가는 배의 그림자. 뱃머리(오른쪽)가 뾰족합니다. 나무 한 그루가 16px 인 곳이라, 작고 옅어야 깊어 보입니다.
func _paint_shade() -> void:
	for row: Array in [[-6, -14, 14], [-4, -20, 22], [-2, -24, 28], [0, -24, 32], [2, -20, 24], [4, -14, 14]]:      # [y, 왼쪽 끝, 오른쪽 끝]
		_shade.draw_rect(Rect2(row[1], row[0], row[2] - row[1], 2), Color(0.0, 0.235, 0.275, 0.43))


## 말뚝에서 배의 고물까지 늘어진 쇠사슬. 묶여 있는 동안에만 보입니다.
func _paint_chain() -> void:
	if not _docked:
		return
	var from := Vector2(10, -66)
	var to := boat.position + SkyBoat.STERN - _post.position
	for i in 13:
		var x := i / 12.0
		var at := from.lerp(to, x) + Vector2(0, 18.0 * sin(PI * x))
		_chain.draw_circle(at.round(), 7.0, Color("2b2630"))
		_chain.draw_circle(at.round(), 4.4, Color("8c8795") if i % 2 == 0 else Color("5d5866"))


## 이름표를 달 사람이나 말뚝, 비석.
func mark() -> Node2D:
	if folk.has(target.who):
		return folk[target.who]
	return {"post": _post, "stele": _stele}.get(target.who, world.hero)


func post() -> Node2D:
	return _post
