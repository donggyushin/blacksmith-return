class_name Snowfight
extends Node
## 넷째 날의 눈싸움 한 판: 모루와 토비가 한편, 리드와 에일라가 한편입니다. 맞을수록 눈이 쌓이다가 눈사람이 되고, 한 편의 둘이 함께 눈사람이면 그 편이 집니다.
## 사람마다의 몸짓과 머리는 actors/snow_kid.gd(공통), snow_hero.gd(모루), snow_mind.gd(나머지 셋), 눈뭉치는 snowball.gd, 둔덕은 snow_bank.gd, 눈을 인 나무는 snow_tree.gd 이고 값은 rules.gd 의 SNOW, SNOW_FOLK, SNOW_BOUTS 입니다.
##
## 맵 json: "snowfight": [{"id": "one", "field": [x, y, 너비, 높이], "ours": [[모루], [토비]], "theirs": [[리드], [에일라]], "banks": [[x, y, 그림], ...], "trees": [[x, y, 그림], ...]}, ...]
## trees 는 맵의 props 에도 있는 나무이고, 판 안에 선 돌담(STONES)은 저절로 찾습니다.
## 장면에서 쓰기: var end: String = await world.snowfight.play("one")      → "won", "lost", "draw"
## 마지막 판(three)은 어떻게 싸워도 모루와 에일라만 남고 "draw" 로 끝납니다(snow_last.gd). 눈사람이 된 리드와 토비의 눈덩이는 장면이 melt() 를 부를 때까지 남아 있습니다.
## 해 보기: godot --path game -- --map=<맵> --both --snow=one      끝나면 Q 로 한 판 더 합니다.

signal ended(end: String)

const EDGE := 14.0        # 판의 끝에서 이만큼 안쪽까지 걷습니다
const SLOW := [0.28, 0.9]      # 끝나는 순간의 빠르기와, 그렇게 흐르는 시간(실제 초)
const SHOW := 2.2         # 끝난 모습을 보이는 시간과,
const SHOW_LAST := 1.3    # 장면이 그대로 이어받는 마지막 판의 것
const SETTLE := 0.25      # 판이 끝나고 동료들이 그 자리에 서서 다음 장면을 기다리는 시간
const FLOAT := 0.34       # 카메라가 판의 한가운데에서 모루 쪽으로 따라가는 몫과
const ROOM := Vector2(70, 60)      # 판이 화면에 다 들어올 때 따라가는 가장 먼 거리
## 판 안의 돌담: 그림 → 밑자리(그림의 발에서 잰 것). tools/art/snow_props.py 의 block 과 같습니다.
const STONES := {"snow_fold_a": Rect2(-172, -28, 344, 36), "snow_fold_b": Rect2(-104, -28, 208, 36), "snow_fold_c": Rect2(-40, -288, 80, 294)}
## 사람마다 그때 하는 말(대본은 그림 폴더의 round-2026-12-29-north/SCRIPT_day4.md 의 끝). 여럿이면 돌아가며 나옵니다. 끝난 뒤의 말은 판을 부른 장면이 합니다.
const LINES := {
	"reed": {"quick": ["빈틈!"], "hit": ["어이쿠, 손이 미끄러졌네.", "바람이야, 바람!"], "hurt": ["이 녀석이!"], "bear": ["뒤에 곰이다!"], "foul": ["반칙!"]},
	"elf": {"hit": ["죄송해요!", "맞았다!"], "hurt": ["앗, 차가워!"], "foul": ["반칙!"]},
	"priest": {"hit": ["맞았습니다! 맞았어요!"], "hurt": ["으앗!"], "rescue": ["모루 님! 지금 갑니다!"], "oops": ["죄송합니다!"], "wall": ["저는 벽입니다!"], "bear": ["고, 곰이요?!"], "foul": ["반칙!"]},
	"hero": {"big": ["받아라!"], "hurt": ["치사해!"], "frozen": ["토비 님!"]},
}
const OOPS := 9.0         # 토비가 모루의 등을 맞히고 나서 다시 그러기까지
const BEAR := [13.0, 24.0]      # 리드가 "뒤에 곰이다!" 하고 속이는 때와,
const BEAR_AGAIN := [6.0, 10.0]      # 토비가 그 앞에 다른 것에 맞아 돌아보지 못했을 때 다시 속이기까지
const QUIET := 2.6        # 한 사람이 말한 뒤 다시 말하기까지
const GRACE := [1.1, 2.4]      # 판이 열리고 상대가 던지기까지. 이야기에서 이어진 판은 저마다 제 자리로 흩어질 틈을 더 줍니다
const CALM := 8.0         # 던지는 법을 읽을 틈

var world: Fight
var kids: Array[SnowKid] = []
var hero: SnowHero
var balls: Array[Snowball] = []
var banks: Array[SnowBank] = []      # 이 판의 둔덕
var trees: Array[SnowTree] = []      # 이 판의 눈을 인 나무
var stones: Array[Rect2] = []        # 이 판의 돌담
## 편마다 제 편 쪽(x 의 부호). 둘째 판은 우리 편이 오른쪽입니다.
var home := [-1.0, 1.0]
var clock := 0.0
## 이 판의 셈(시험이 읽음): 공중에서 부딪힌 수, 둔덕에 막힌 수, 걸린 시간.
var tally := {"clash": 0, "blocked": 0, "sec": 0.0, "walled": 0, "dumped": 0, "buried": 0}
## 모루를 겨눈 눈뭉치가 어떻게 됐는지(시험이 읽음).
var fates := {"at": 0, "hit": 0, "clash": 0, "bank": 0, "miss": 0, "still": 0}
var _rows: Array = []
var _row := {}
var _yards := {}          # 판의 id → 그 판의 둔덕들. 맵이 열릴 때부터 놓여 있습니다
var _woods := {}          # 판의 id → 그 판의 나무들
var _grace := 0.0
var _area := Rect2()
var _end := ""
var _end_t := 0.0
var _said := {}
var _turn := {}
var _marks := Node2D.new()
var _chunks := SnowChunks.new()
var _armed := ""          # 판이 끝나면 도로 들 무기
var _again := false       # 해 보기: 끝나면 한 판 더
var _settle := 0.0        # 판이 막 끝나, 동료들이 제자리에 서 있을 남은 시간
var _slow := 0.0          # 끝나는 순간이 느리게 흐르는 남은 시간
var _oops := 0.0
var _bear_in := INF       # 리드가 속이기까지
var _fouled := false      # 대검에 손을 댄 우스개는 한 번뿐입니다
## 토비를 다시 부를 수 있을 때까지.
var wall_wait := 0.0
## 마지막 판에만 있는 일(snow_last.gd). 다른 판에서는 null 입니다.
var last: SnowLast
var _left: Array[SnowKid] = []      # 판이 끝나고도 눈사람인 채로 남아 있는 사람들
var _next := ""           # 미리 읽어 두는 판과, 거기서 쓸 시트 가운데 아직 읽지 않은 것
var _unread: Array = []


func setup(rows: Array) -> void:
	_rows = rows
	_marks.draw.connect(_paint_floor)
	world.floor_layer().add_child(_marks)
	_chunks.world = world
	world.people_layer().add_child(_chunks)
	for row: Dictionary in rows:
		_yards[row.id] = []
		for spot: Array in row.get("banks", []):
			var bank := SnowBank.new()
			bank.setup(spot[2], Vector2(spot[0], spot[1]))
			world.people_layer().add_child(bank)
			_yards[row.id].append(bank)
		_woods[row.id] = []
		for spot: Array in row.get("trees", []):
			for prop: Prop in world.props:
				if prop.kind == spot[2] and prop.position == Vector2(spot[0], spot[1]):
					var tree := SnowTree.new()
					tree.setup(self, prop)
					_woods[row.id].append(tree)


## 이 맵의 둔덕 모두.
func all_banks() -> Array[SnowBank]:
	var out: Array[SnowBank] = []
	for id: String in _yards:
		out.append_array(_yards[id])
	return out


## 판이 없을 때에도 둔덕을 비켜 걷게 합니다(fight.gd 의 settle).
func skirt(at: Vector2, body: float) -> Vector2:
	for id: String in _yards:
		for bank: SnowBank in _yards[id]:
			at = bank.push_out(at, body)
	return at


## 손으로 해 보거나 시험하려고 맵을 열자마자 시작할 판(`--snow=one`). 적지 않았으면 "".
static func asked() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--snow="):
			return arg.trim_prefix("--snow=")
	return ""


## 이 맵의 판들. 해 보기로 연 맵에서는 이야기와 싸움을 걷어 내고 눈싸움만 남깁니다.
static func rows_of(data: Dictionary) -> Array:
	if asked() != "":
		for key: String in ["town", "unsheathe", "sack", "remarks", "barricade", "chapel", "guest", "camps"]:
			data.erase(key)
		data.fights = []
		data.exits = []
	return data.get("snowfight", [])


func on() -> bool:
	return not _row.is_empty()


## 지금 하는 판의 id.
func bout() -> String:
	return _row.get("id", "")


func over() -> bool:
	return _end != ""


## 끝난 판의 결과("won", "lost", "draw")와, 끝나고 지난 시간. 화면 칸(ui/snow_board.gd)이 읽습니다.
func result() -> String:
	return _end


func since_end() -> float:
	return _end_t


## 이 판에서 Q 를 눌러 한 판 더 할 수 있는지(해 보기).
func asks_again() -> bool:
	return _again and _end_t > SHOW


## 판이 막 끝나, 다음 장면이 이어받을 때까지 동료들과 카메라가 그 자리에 있는지(fight.gd). 눈싸움은 넓게 벌어지므로, 여기서 따라 걷게 두면 멀리 있던 사람이 모루의 곁으로 한순간에 옮겨 가 버립니다(companion.gd 의 JUMP).
func settling() -> bool:
	return _settle > 0.0


## 세상이 흐르는 빠르기(fight.gd). 마지막 한 방은 천천히 보입니다.
func pace() -> float:
	return SLOW[0] if _slow > 0.0 else last.pace() if last else 1.0


func middle() -> Vector2:
	return _area.get_center()


## id 의 판을 열고, 끝나면 "won", "lost", "draw" 를 돌려줍니다.
## 판 안에 서 있던 사람은 그 자리에서 시작해 제 자리로 달려가고, 밖에 있던 사람은 제 자리에 섭니다. 끝나면 모두 그 자리에 그대로 남고, 눈은 반 넘게 쌓인 사람만 반으로 줄입니다(world.coat).
func play(id: String) -> String:
	open(id, true)
	return await ended


## here 이면 지금 서 있는 자리에서 시작합니다.
func open(id: String, here := false) -> void:
	close()
	for row: Dictionary in _rows:
		if row.id == id:
			_row = row
	_area = Rect2(_row.field[0], _row.field[1], _row.field[2], _row.field[3])
	_next = ""
	_end = ""
	_end_t = 0.0
	clock = 0.0
	tally = {"clash": 0, "blocked": 0, "sec": 0.0, "walled": 0, "dumped": 0, "buried": 0}
	fates = {"at": 0, "hit": 0, "clash": 0, "bank": 0, "miss": 0, "still": 0}
	_said.clear()
	_slow = 0.0
	_oops = OOPS * 0.5
	_bear_in = randf_range(BEAR[0], BEAR[1]) if rule("bear") else INF
	_fouled = false
	wall_wait = 0.0
	home[0] = signf(float(_row.ours[0][0]) - float(_row.theirs[0][0]))
	home[1] = -home[0]
	var moru := world.hero
	_armed = moru.held
	moru.sheathe()
	moru.enter("idle")
	banks.assign(_yards[id])
	for bank in banks:
		bank.mend()
	trees.assign(_woods[id])
	for tree in trees:
		tree.load_up()
	stones.clear()
	for prop: Prop in world.props:
		if STONES.has(prop.kind) and _area.has_point(prop.position):
			var foot: Rect2 = STONES[prop.kind]
			stones.append(Rect2(prop.position + Vector2(-foot.end.x if prop.flip else foot.position.x, foot.position.y), foot.size))
	_grace = GRACE[int(here)]
	hero = SnowHero.new()
	for seat: Array in [["hero", 0, _row.ours[0]], ["priest", 0, _row.ours[1]], ["reed", 1, _row.theirs[0]], ["elf", 1, _row.theirs[1]]]:
		var who: Node2D = moru if seat[0] == "hero" else world.party.mate_of(seat[0])
		var kid: SnowKid = hero if seat[0] == "hero" else SnowMind.new()
		var place := _point(seat[2])
		kid.setup(self, who, seat[0], seat[1], keep(who.position) if here and inside(who.position, 0.0) else place)
		kids.append(kid)
		if kid is SnowMind:
			(kid as SnowMind).begin(place)
	world.coat.clear()
	if float(rule("last")) > 0.0:
		last = SnowLast.new()
		last.setup(self)


## 판 id 에서 쓸 시트를 뒤에서 한 장씩 읽어 둡니다. 그 앞의 장면이 나오는 동안 매 프레임 부르고(first_snow.gd), 판이 열린 뒤에는 빠진 것이 있으면 스스로 마저 읽습니다.
## 판이 열리는 순간에 서른 장을 한꺼번에 읽으면, 그림이 한 프레임에 몰려 올라가며 멈칫합니다.
func prepare(id: String) -> void:
	if _next != id:
		_next = id
		_unread = SnowKid.needs(not _woods[id].is_empty())
		if Rules.SNOW_BOUTS[id].last > 0.0:
			_unread.append_array(SnowLast.NEEDS)
		if world.hero.owned.has("great"):      # 장난으로 꺼내 드는 대검(W)
			_unread.append(["hero_great", "idle"])
	while not _unread.is_empty() and Figure.warm(_unread[0][0], _unread[0][1]):
		_unread.pop_front()


## 해 보기: 판을 열고, 끝나면 몇 번이고 다시 합니다.
func rehearse(id: String) -> void:
	_again = true
	open(id)
	world._camera.position = middle()


## stay 이면 눈사람이 된 사람들을 그대로 남겨 둡니다. melt() 로 걷습니다.
func close(stay := false) -> void:
	melt()
	for kid in kids:
		if stay and kid.snow >= Rules.SNOW.full:
			_left.append(kid)
		else:
			kid.leave()
	if last:
		last.leave()
	last = null
	if hero and _armed != "":      # 넣어 두었던 무기를 도로 듭니다
		world.hero.wield(_armed)
	_armed = ""
	kids.clear()
	hero = null
	for ball in balls:
		ball.queue_free()
	balls.clear()
	banks.clear()
	trees.clear()
	stones.clear()
	_row = {}
	_marks.queue_redraw()


## 마지막 판이 끝나고도 남아 있던 눈덩이를 걷습니다. 장면이 제 눈덩이를 씌우는 그 순간에 부릅니다(그래서 맨몸은 한 장도 보이지 않습니다). 부르지 않으면 다음 판이 열리거나 맵을 처음부터 할 때 걷힙니다.
func melt() -> void:
	for kid in _left:
		kid.leave()
	_left.clear()


## 맵을 처음부터 다시 할 때.
func stop() -> void:
	close()
	for bank in all_banks():
		bank.mend()
	for id: String in _woods:
		for tree: SnowTree in _woods[id]:
			tree.load_up()


# --- 안내 ---

## 지금 알려 줄 것(ui/coach.gd 의 CARDS). 저마다 한 번씩만 나옵니다.
func advice() -> String:
	for card: String in ["snowball", "snow_wall", "snow_stuck", "snow_friend", "snow_scoop"]:
		if not world.coach.done.has(card) and still_needs(card):
			return card
	return ""


func still_needs(card: String) -> bool:
	if over():
		return false
	match card:
		"snowball":
			return hero.tally.thrown == 0
		"snow_wall":
			return wall_ready() and hero.state not in SnowKid.GROUNDED
		"snow_stuck":
			return hero.state == "frozen" and hero.t > 0.5
		"snow_friend":
			return hero.mate().state == "frozen" and hero.state not in ["frozen", "brush"]
		"snow_scoop":
			return hero.hands == 0 and hero.state == "free"
	return false


## 상대가 던지지 않고 서성이기만 하는 동안: 판이 막 열렸을 때와, 처음 하는 사람이 던지는 법을 읽는 동안.
func calm() -> bool:
	return clock < _grace or world.coach.now in ["snowball", "snow_wall"] and hero.tally.thrown == 0 and clock < CALM


## 지금 하는 판의 규칙(rules.gd 의 SNOW_BOUTS).
func rule(what: String) -> Variant:
	return Rules.SNOW_BOUTS[bout()][what]


# --- 누르기 ---

## 플레이어의 누름을 받습니다(fight.gd 의 _process).
func listen(move: Vector2, aim: Vector2) -> void:
	hero.move = move
	hero.aim = aim
	if over():
		if asks_again() and Input.is_action_just_pressed("attack"):
			open(_row.id)
		return
	if Input.is_action_just_pressed("roll"):
		hero.roll()
	if Input.is_action_just_pressed("attack"):
		world.hud.pressed("attack")
		hero.press()
	if not Input.is_action_pressed("attack"):
		hero.let_go()
	if Input.is_action_just_pressed("skill_2"):
		world.hud.pressed("skill_2")
		call_wall()
	if Input.is_action_just_pressed("skill_1"):
		foul()


## 플레이어가 누른 걸음을 지금 걸을 수 있는 만큼으로 줄입니다.
func steer(move: Vector2) -> Vector2:
	hero.move = move
	return Vector2.ZERO if over() else hero.steer(move)


## 토비가 달려와 짐으로 막아 줄 수 있는지.
func wall_ready() -> bool:
	var toby := hero.mate() as SnowMind
	return not over() and rule("wall") and wall_wait <= 0.0 and toby.state not in SnowKid.GROUNDED and toby.state != "act" and not toby.walling()


## 화면의 E 칸이 찬 만큼(0~1).
func wall_full() -> float:
	return 1.0 - clampf(wall_wait / float(Rules.SNOW.wall_again), 0.0, 1.0)


func call_wall() -> void:
	if wall_ready():
		(hero.mate() as SnowMind).come_wall()


## 대검에 손을 댔습니다. 셋이 한꺼번에 "반칙!" 하며 던집니다. 한 판에 한 번뿐입니다.
func foul() -> void:
	if _fouled or over() or calm() or hero.state in SnowKid.GROUNDED or hero.rolling() or not world.hero.owned.has("great") or last and last.act != "":
		return
	_fouled = true
	hero.enter("foul")
	for kid in kids:
		if kid is SnowMind:
			(kid as SnowMind).protest()


## 리드가 "뒤에 곰이다!" 하고 외치고, 토비가 돌아보는 사이에 큰 것을 던집니다.
func _trick(dt: float) -> void:
	_bear_in -= dt
	if _bear_in > 0.0:
		return
	_bear_in = 0.4
	var reed := _mind("reed")
	var toby := _mind("priest")
	var far := Rules.span(reed.who.position - toby.who.position)
	var busy := balls.any(func(ball: Snowball) -> bool: return ball.target == toby)      # 이미 날아가는 것이 있으면 돌아보기도 앞에 맞습니다
	if reed.state == "free" and toby.state == "free" and reed.hands > 0 and far > 170.0 and far < 600.0 and not busy and not blocked(reed.who.position, toby.who.position):
		_bear_in = randf_range(BEAR_AGAIN[0], BEAR_AGAIN[1])
		reed.cry_bear(toby)


## 토비가 속아 돌아봤습니다. 이 판에서는 다시 하지 않습니다.
func fooled() -> void:
	_bear_in = INF


func _mind(id: String) -> SnowMind:
	for kid in kids:
		if kid.id == id:
			return kid
	return null


# --- 한 장마다 ---

func step(dt: float) -> void:
	_settle = maxf(0.0, _settle - dt)
	_chunks.step(dt)
	if not on():
		return
	prepare(bout())
	clock += dt
	_oops -= dt
	if over():
		_slow -= dt / pace()
		_end_t += dt
		if _end_t > (SHOW_LAST if last else SHOW) and not _again:
			var end := _end
			close(last != null)
			_settle = SETTLE
			ended.emit(end)
			return
	else:
		tally.sec = clock
		wall_wait = maxf(0.0, wall_wait - dt)
		_trick(dt)
	for bank in banks:
		bank.step(dt)
	for tree in trees:
		tree.step(dt)
	if last:
		last.step(dt)
	for kid in kids:
		kid.step(dt)
		if not (last and last.flies(kid)):
			kid.who.position = keep(kid.who.position)
	_part()
	_bump()
	_fly(dt)
	for kid in kids:
		kid.pose()
	if last:
		last.follow()
	_marks.queue_redraw()


## 그 사람에게 쌓일 수 있는 가장 많은 눈. 이만큼 쌓여 SNOW.full 이면 눈사람입니다.
func most(kid: SnowKid) -> int:
	return last.most(kid) if last else Rules.SNOW.full


## 누군가를 가려 비치게 할 나무(fight.gd 의 _see_through). 돌담은 몸의 반만 가리므로 모루가 뒤에 있을 때만 비칩니다.
func veils() -> Array[Prop]:
	var out: Array[Prop] = []
	for tree in trees:
		if kids.any(func(kid: SnowKid) -> bool: return tree.prop.hides(kid.who.position)):
			out.append(tree.prop)
	return out


## 높은 눈더미 뒤에 누가 서 있으면 비치게 합니다. 판에서는 넷을, 그 밖에서는 bodies 를 봅니다(fight.gd 의 _see_through).
func show_through(bodies: Array[Vector2], dt: float) -> void:
	for bank in all_banks():
		if bank.hard():
			bank.fade(bodies.any(bank.hides) or kids.any(func(kid: SnowKid) -> bool: return bank.hides(kid.who.position)), dt)


## 판의 끝과 둔덕 밖에 머물게 합니다.
func keep(at: Vector2) -> Vector2:
	for bank in banks:
		at = bank.push_out(at, 18.0)
	return at.clamp(_area.position + Vector2(EDGE, EDGE + 40.0), _area.end - Vector2(EDGE, EDGE))


func inside(at: Vector2, room: float) -> bool:
	return Rect2(_area.position + Vector2(EDGE, EDGE + 40.0), _area.size - Vector2(EDGE * 2.0, EDGE * 2.0 + 40.0)).grow(-room).has_point(at)


## 둔덕이나 돌담, 나무줄기에 막힌 자리인지.
func in_bank(at: Vector2, body: float) -> bool:
	return banks.any(func(bank: SnowBank) -> bool: return bank.push_out(at, body) != at) \
		or stones.any(func(stone: Rect2) -> bool: return stone.grow(body).has_point(at)) \
		or trees.any(func(tree: SnowTree) -> bool: return tree.prop.push_out(at, body) != at)


## 곧장 걸어갈 수 있는지. 돌담과 나무줄기만 봅니다(둔덕은 미끄러져 돌아갑니다).
func clear(from: Vector2, to: Vector2) -> bool:
	for stone in stones:
		if _cut(stone.grow(18.0), from, to) != Vector2.INF:
			return false
	for tree in trees:
		if Geometry2D.get_closest_point_to_segment(tree.prop.position, from, to).distance_to(tree.prop.position) < tree.prop.radius + 14.0:
			return false
	return true


## from 에서 to 로 그은 금이 area 안에 드는 몫 [들어가는 때, 나오는 때](0~1). 들지 않으면 INF.
static func _cut(area: Rect2, from: Vector2, to: Vector2) -> Vector2:
	var way := to - from
	var t := Vector2(0.0, 1.0)
	for axis in 2:
		if absf(way[axis]) < 0.001:
			if from[axis] < area.position[axis] or from[axis] > area.end[axis]:
				return Vector2.INF
			continue
		var a := (area.position[axis] - from[axis]) / way[axis]
		var b := (area.end[axis] - from[axis]) / way[axis]
		t = Vector2(maxf(t.x, minf(a, b)), minf(t.y, maxf(a, b)))
	return t if t.x <= t.y else Vector2.INF


## 그 자리에 다른 사람이 서 있는지.
func taken(at: Vector2, by: SnowKid) -> bool:
	return kids.any(func(kid: SnowKid) -> bool: return kid != by and Rules.span(kid.who.position - at) < 52.0)


## from 에서 to 로 낮게 던지면 둔덕이나 돌담, 벽이 된 토비에게 막히는지.
func blocked(from: Vector2, to: Vector2) -> bool:
	var far := Rules.span(to - from)
	var arc := float(Rules.SNOW.arc[0]) + far * float(Rules.SNOW.arc[1])
	for bank in banks:
		if not bank.standing():
			continue
		var x := clampf(Geometry2D.get_closest_point_to_segment(Rules.ground(bank.position - from), Vector2.ZERO, Rules.ground(to - from)).length() / maxf(far, 1.0), 0.0, 1.0)
		if bank.stops(from, to, Snowball.height(x, arc)):
			return true
	for stone in stones:
		var cut := _cut(stone, from, to)
		if cut != Vector2.INF and Snowball.height(cut.y, arc) < float(Rules.SNOW.stone):      # 날아갈수록 낮아지므로, 돌담을 벗어나는 데에서 가장 낮습니다
			return true
	for kid in kids:
		if kid.state == "wall" and Rules.span(kid.who.position - from) > 90.0 and _brushes(kid.who.position, from, to, Rules.SNOW.wall_wide):
			return true
	return false


## at 이 from 에서 to 로 가는 길에서 near(바닥의 px) 안에 있는지.
static func _brushes(at: Vector2, from: Vector2, to: Vector2, near: float) -> bool:
	var spot := Rules.ground(at)
	return Geometry2D.get_closest_point_to_segment(spot, Rules.ground(from), Rules.ground(to)).distance_to(spot) < near


## 몸을 날려 공중에 떠 있는 사람인지. 눈밭에 쓸린 자국을 남기지 않습니다(tracks.gd).
func aloft(who: Node2D) -> bool:
	return last != null and kids.any(func(kid: SnowKid) -> bool: return kid.who == who and last.flies(kid))


## 사람끼리 겹치지 않게 밀어냅니다.
func _part() -> void:
	for i in kids.size():
		for j in range(i + 1, kids.size()):
			var a := kids[i]
			var b := kids[j]
			var off := Rules.ground(b.who.position - a.who.position)
			var need := 46.0
			if off.length() >= need or off == Vector2.ZERO or last and (last.flies(a) or last.flies(b)):
				continue
			var push := Rules.screen(off.normalized() * (need - off.length()))
			if a.still() and not b.still():
				b.who.position += push
			elif b.still() and not a.still():
				a.who.position -= push
			else:
				a.who.position -= push * 0.5
				b.who.position += push * 0.5
	if not stones.is_empty() or not trees.is_empty():      # 밀려서 돌담이나 줄기 속으로 들어가지 않게
		for kid in kids:
			kid.who.position = world.settle(kid.who.position, true)


## 구르거나 몸을 던져 비키다가 줄기에 부딪히면 나무가 떱니다.
func _bump() -> void:
	for tree in trees:
		for kid in kids:
			if tree.full() and kid.darting() and Rules.span(kid.who.position - tree.prop.position) < tree.trunk() + 34.0:
				tree.rattle()


## 나무의 눈이 쏟아졌습니다. 밑에 있던 사람은 누구든 파묻힙니다.
func avalanche(tree: SnowTree) -> void:
	tally.dumped += 1
	world.shake(5.0)
	for kid in kids:
		if not over() and tree.under(kid.who.position, 0.94):
			tally.buried += int(kid.bury() > 0)


## at 에 선 사람을 겨눈 눈뭉치가 burst_at 에서 부서졌습니다. 둘 다 눈을 인 같은 나무의 밑이면 나무가 떱니다.
func _jar(at: Vector2, burst_at: Vector2) -> void:
	for tree in trees:
		if tree.full() and tree.under(at, 0.9) and tree.under(burst_at, 1.1):
			tree.rattle()


## hand 는 공이 손을 떠나는 자리(맵)입니다.
func launch(by: SnowKid, at: Vector2, aim: Vector2, big: bool, lob: bool, hand: Vector2) -> void:
	var ball := Snowball.new()
	world.people_layer().add_child(ball)
	ball.fling(by, at, aim, big, lob, hand)
	ball.target = (by as SnowMind).foe if by is SnowMind else (by as SnowHero).mark
	ball.foul = by is SnowMind and (by as SnowMind).foul
	balls.append(ball)
	fates.at += int(ball.target == hero)


func _fly(dt: float) -> void:
	for ball in balls:
		ball.step(dt)
	for i in balls.size():
		for j in range(i + 1, balls.size()):
			_clash(balls[i], balls[j])
	for ball: Snowball in balls.duplicate():
		if ball.thrower == null:
			_drop(ball)
		elif _hits_bank(ball) or _hits_stone(ball) or _hits_wall(ball) or _hits_someone(ball):
			_drop(ball)
		elif ball.high <= 0.0 or ball.t > 4.0:
			fates.miss += int(ball.target == hero)
			if ball.target:
				_jar(ball.target.who.position, ball.position)
			burst(ball.position, 0.0, Rules.screen(ball.velocity()).normalized(), 12 if ball.big else 5, 0.42)
			if ball.big:
				Sound.play("snow_hit_small", -14.0, 0.15)
			_drop(ball)


func _drop(ball: Snowball) -> void:
	balls.erase(ball)
	ball.queue_free()


## 마주 오는 두 눈뭉치가 공중에서 부딪히면 둘 다 터집니다.
func _clash(a: Snowball, b: Snowball) -> void:
	if a.thrower == null or b.thrower == null or a.thrower.team == b.thrower.team:
		return
	var off := Rules.ground(b.was - a.was)
	var go := Rules.ground((b.position - b.was) - (a.position - a.was))
	var when := clampf(-off.dot(go) / maxf(go.length_squared(), 0.001), 0.0, 1.0)
	if (off + go * when).length() > float(Rules.SNOW.clash) + (14.0 if a.big or b.big else 0.0) or absf(a.high - b.high) > 70.0:
		return
	var at := a.was.lerp(a.position, when).lerp(b.was.lerp(b.position, when), 0.5)
	var high := (a.high + b.high) * 0.5
	tally.clash += 1
	fates.clash += int(a.target == hero) + int(b.target == hero)
	burst(at, high, Vector2.ZERO, 30, 0.95)
	world.puff(at + Vector2(0, -high), 0.8, SnowArt.LOW)
	Sound.play("snow_hit_small", -4.0, 0.05)
	Sound.play("snow_hit_big", -13.0, 0.05)
	if a.thrower == hero or b.thrower == hero:
		world.freeze(0.045)
		world.shake(3.0)
	a.thrower = null
	b.thrower = null


func _hits_bank(ball: Snowball) -> bool:
	for bank in banks:
		if bank.stops(ball.was, ball.position, ball.high, 12.0 if ball.big else 6.0):
			tally.blocked += 1
			fates.bank += int(ball.target == hero)
			var fell := bank.struck(3 if ball.big else 1)
			burst(ball.position, maxf(ball.high, 20.0), -Rules.screen(ball.velocity()).normalized(), 34 if fell else 16, 0.9 if fell else 0.6)
			Sound.play("snow_hit_big" if fell or ball.big else "snow_hit_small", -8.0, 0.12)
			if fell:
				world.puff(bank.position + Vector2(0, -30), 1.0, SnowArt.LOW)
			return true
	return false


## 돌담과 나무줄기에 맞아 부서집니다.
func _hits_stone(ball: Snowball) -> bool:
	for stone in stones:
		if ball.high < float(Rules.SNOW.stone) and stone.grow(10.0 if ball.big else 4.0).has_point(ball.position):
			tally.blocked += 1
			fates.bank += int(ball.target == hero)
			burst(ball.position, ball.high, -Rules.screen(ball.velocity()).normalized(), 24 if ball.big else 14, 0.7)
			Sound.play("snow_hit_big" if ball.big else "snow_hit_small", -8.0, 0.12)
			return true
	for tree in trees:
		if tree.catches(ball.position, ball.high):      # 높이 띄운 것이 가지에 걸립니다
			burst(ball.position, ball.high, Vector2.DOWN, 14, 0.6)
			Sound.play("snow_hit_small", -8.0, 0.12)
			tree.rattle()
			return true
		if ball.high < 260.0 and _brushes(tree.prop.position, ball.was, ball.position, tree.trunk() + (16.0 if ball.big else 4.0)):
			fates.bank += int(ball.target == hero)
			burst(ball.position, ball.high, -Rules.screen(ball.velocity()).normalized(), 16, 0.6)
			Sound.play("snow_hit_small", -6.0, 0.12)
			tree.rattle()
			return true
	return false


## 벽이 된 토비의 짐에 맞습니다.
func _hits_wall(ball: Snowball) -> bool:
	for kid in kids:
		if kid.state == "wall" and kid.team != ball.thrower.team and ball.high < float(Rules.SNOW.wall_tall) and _brushes(kid.who.position, ball.was, ball.position, Rules.SNOW.wall_wide):
			tally.walled += 1
			fates.bank += int(ball.target == hero)
			burst(ball.position, ball.high, -Rules.screen(ball.velocity()).normalized(), 26 if ball.big else 14, 0.8)
			Sound.play("snow_hit_big" if ball.big else "snow_hit_small", -5.0, 0.1)
			(kid as SnowMind).thud(ball)
			return true
	return false


func _hits_someone(ball: Snowball) -> bool:
	if ball.high > float(Rules.SNOW.tall):
		return false
	var reach: float = Rules.SNOW.big_reach if ball.big else Rules.SNOW.reach
	for kid in kids:
		var slip := kid == hero and ball.thrower.id == "priest" and _oops <= 0.0 and ball.t > 0.05 and not hero.still()
		if (kid.team == ball.thrower.team and not slip and not (ball.foul and kid == hero)) or kid.ducking() or kid.state == "wall" or last and last.flies(kid):
			continue
		var at := Rules.ground(kid.who.position)
		if Geometry2D.get_closest_point_to_segment(at, Rules.ground(ball.was), Rules.ground(ball.position)).distance_to(at) > reach:
			continue
		if slip and not ball.foul:      # 토비가 모루의 등을 맞혔습니다. 쌓이지 않습니다
			_oops = OOPS
			burst(kid.who.position, ball.high + 20.0, Rules.screen(ball.velocity()).normalized(), 18, 0.7)
			Sound.play("snow_hit_small", -5.0, 0.1)
			say(ball.thrower, "oops", 1.0)
			return true
		_land(ball, kid)
		return true
	return false


func _land(ball: Snowball, kid: SnowKid) -> void:
	if last and not over() and last.takes(ball, kid):
		return
	var still := kid.still()
	fates.hit += int(ball.target == hero and kid == hero)
	fates.still += int(ball.target == hero and kid == hero and still)
	var much := 0 if over() else kid.take(ball)
	var way := Rules.screen(ball.velocity()).normalized()
	var mine := ball.thrower == hero or kid == hero
	burst(kid.who.position, ball.high + 20.0, way, 34 if ball.big else 18, 1.0 if ball.big else 0.7)
	_jar(kid.who.position, kid.who.position)
	Sound.play("snow_hit_big" if ball.big else "snow_hit_small", (-3.0 if mine else -9.0) - (0.0 if much > 0 else 5.0), 0.1)
	if much == 0:
		return
	kid.who.set("_flash", 0.8)
	ball.thrower.tally.hit += 1
	if not still:
		ball.thrower.tally.moving += 1
	if mine:
		world.freeze(0.075 if ball.big else 0.035)
		world.shake(6.5 if ball.big else 2.6)
	if ball.big:
		world.puff(kid.who.position + Vector2(0, -60), 0.9, SnowArt.LOW)
	if over():
		return
	say(ball.thrower, "hit", 0.34 if kid == hero else 0.2)
	say(kid, "hurt", 0.25)


## 눈이 부서져 흩어집니다.
func burst(at: Vector2, high: float, way: Vector2, count: int, power: float) -> void:
	world.splash(at + Vector2(0, -high), way, count, power, SnowArt.BURST)


## 발이 at 인 사람을 덮은 눈이 통째로 터집니다. way 는 눈이 더 튀는 쪽입니다.
func shatter(at: Vector2, power: float, way := Vector2.ZERO) -> void:
	for i in 7:
		world.splash(at + Vector2(randf_range(-54.0, 54.0), randf_range(-100.0, -12.0)), way, 7, power, SnowArt.BURST)
	_chunks.burst(at, roundi(15.0 * power), power, way)


## 눈사람이 됐습니다. 한 편의 둘이 모두 눈사람이면 끝입니다.
func froze(kid: SnowKid) -> void:
	Sound.play("snow_hit_big", -2.0, 0.02)
	Sound.play("boing", -12.0)
	burst(kid.who.position, 60.0, Vector2.ZERO, 34, 0.9)
	world.shake(5.0)
	if last:
		last.froze(kid)
		return
	var other := kid.mate()
	if other and other.state == "frozen":
		_finish("lost" if kid.team == 0 else "won")
	elif kid == hero:
		say(kid, "frozen", 1.0)


func _finish(end: String) -> void:
	_end = end
	_end_t = 0.0
	_slow = SLOW[1]
	world.freeze(0.16)
	world.shake(9.0)
	for kid in kids:
		kid.won = (kid.team == 0) == (end == "won") and end != "draw"
		kid.enter("done")


## 하던 말이 있어도 꼭 하는 말.
func shout(kid: SnowKid, what: String) -> void:
	_said.erase(kid)
	say(kid, what, 1.0)


## 그때의 말을 chance 의 확률로 합니다.
func say(kid: SnowKid, what: String, chance: float) -> void:
	if clock < _said.get(kid, -9.0) or randf() > chance or not LINES[kid.id].has(what):
		return
	var lines: Array = LINES[kid.id][what]
	var key := kid.id + what
	_turn[key] = _turn.get(key, randi() % lines.size()) + 1
	_said[kid] = clock + QUIET
	world.speech.say(kid.who, lines[_turn[key] % lines.size()], 0.0, 1.1)


# --- 보기 ---

## 카메라가 볼 자리. 넷이 늘 함께 보이게 한가운데에 두고, 모루 쪽으로 조금만 따라갑니다(물러나는 것은 fight.gd 의 _look_around).
func view(look: Vector2) -> Vector2:
	var room := ((_area.size - world.shown().size) * 0.5).max(Vector2.ZERO) + ROOM
	var at := middle() + ((look - middle()) * FLOAT).clamp(-room, room)
	return at.lerp(last.focus, smoothstep(0.0, 1.0, last.lean)) if last else at


## 카메라가 평소보다 다가간 정도(1 은 넷이 다 보이는 만큼).
func closer() -> float:
	return 1.0 + 0.45 * smoothstep(0.0, 1.0, last.lean) if last else 1.0


func _paint_floor() -> void:
	if not on():
		return
	# 발로 그어 놓은 금. 이 너머로는 나가지 않습니다
	var line := Color(0.35, 0.45, 0.72, 0.40)
	for row: Array in [[_area.position, Vector2(_area.size.x, 0)], [_area.position + Vector2(0, _area.size.y), Vector2(_area.size.x, 0)], [_area.position, Vector2(0, _area.size.y)], [_area.position + Vector2(_area.size.x, 0), Vector2(0, _area.size.y)]]:
		var length: float = row[1].length()
		var way: Vector2 = row[1].normalized()
		var at := 0.0
		while at < length:
			_marks.draw_rect(Rect2(((row[0] + way * at) / 2.0).round() * 2.0, (way * 26.0).abs() + Vector2(4, 4)), line)
			at += 44.0
	for tree in trees:
		if tree.near() > 0.0:      # 나무에서 눈이 쏟아질 자리
			var x := tree.near()
			_marks.draw_set_transform(tree.prop.position, 0.0, Vector2(1.0, Rules.SQUASH))
			_marks.draw_circle(Vector2.ZERO, tree.reach() * lerpf(0.55, 1.0, minf(x * 2.0, 1.0)), Color(0.12, 0.16, 0.42, 0.16 + 0.30 * x))
			_marks.draw_arc(Vector2.ZERO, tree.reach(), 0.0, TAU, 56, Color(0.16, 0.24, 0.58, 0.35 + 0.45 * x), 4.0)
			_marks.draw_set_transform(Vector2.ZERO)
	for kid in kids:
		if kid is SnowMind and kid.id == "elf" and kid.state == "wind":      # 에일라가 겨눈 자리
			var mind := kid as SnowMind
			var x := clampf(kid.t / mind._windup(), 0.0, 1.0)
			_ring(mind.aim, lerpf(58.0, 26.0, x), Color(0.25, 0.62, 0.95, 0.30 + 0.45 * x))
	for ball in balls:
		if ball.lobbed:      # 높이 뜬 것이 떨어질 자리
			var x := clampf(ball.t / ball.sec, 0.0, 1.0)
			_marks.draw_set_transform(ball.to, 0.0, Vector2(1.0, 0.5))
			_marks.draw_circle(Vector2.ZERO, lerpf(12.0, 30.0, x), Color(0.12, 0.18, 0.42, 0.20 + 0.25 * x))
			_marks.draw_set_transform(Vector2.ZERO)
	if hero and hero.mark and not over():
		_ring(hero.mark.who.position, 38.0, Color(1.0, 0.78, 0.30, 0.85 if hero.state == "hold" else 0.45))


func _ring(at: Vector2, half: float, color: Color) -> void:
	var count := 20
	for i in count:
		if i % 2 == 0:
			var spot := at + Vector2.from_angle(TAU * i / count + clock * 0.6) * Vector2(half, half * 0.5)
			_marks.draw_rect(Rect2((spot / 2.0).round() * 2.0 - Vector2(2, 2), Vector2(6, 4)), color)


static func _point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])
