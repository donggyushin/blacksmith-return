extends Node
## 넷째 날의 눈싸움(world/snowfight.gd)의 시험입니다.
##   해 보기: godot --path game -- --map=<눈싸움이 있는 맵> --both --snow=one
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=<맵> --both --snow=one --snowfight
##   --part=rules    진짜 키를 눌러 규칙을 하나씩 봅니다(톡 던지기, 크게 뭉치기, 구르기, 눈 푸기, 눈사람, 털어 주기, 이기고 지기, 장면에서 이어 하기, 맨손으로 열고 닫기).
##   --part=woods    둘째 판에만 있는 것을 봅니다(돌담, 눈을 쏟는 나무, E 로 부르는 토비의 벽, 리드의 속임수, W 의 "반칙!").
##   --part=last     마지막 판에만 있는 것을 봅니다(부서지지 않는 높은 눈더미, 어떻게 싸워도 모루와 에일라만 남는 끝. --case=brow 는 그 끝만).
##   --part=looks    네 사람을 나란히 세워 파묻힌 모습과 넘어진 모습을 찍습니다.
##                   넷 다 --shots=<폴더> --every=0.07 을 더하면 줄곧 찍고, 본 것마다 그때의 사진 번호를 적습니다.
##   --part=measure --tries=20 --slip=0.35    봇으로 여러 판을 해서 이긴 몫, 걸린 시간, 맞힌 것 가운데 멈춰 있던 사람의 몫, 공중에서 부딪힌 수를 잽니다. slip 은 피하지 못하는 몫(0 은 다 읽고 피하는 사람)입니다. 마지막 판은 어떤 일로 끝났는지도 셉니다.
##   --bout=two 는 그 판으로 합니다(재기와 찍기. 적지 않으면 one). --alone 은 E 로 토비를 부르지 않습니다.
##   --scene 은 이야기에서 이어지는 자리(team-leader 의 대본 3의 끝)에서 시작합니다.
##   --set=reed.wind=0.32,elf.rest=0.1:0.4     파일을 고치지 않고 SNOW_FOLK 의 값을 바꿔 잽니다(여러 수는 : 로 나눕니다). --brief 는 한 줄로만 적습니다.
##   --pace=1.2:1.1:0.9     SNOW_BOUTS 의 rest, scoop, quick 에 더 곱해 봅니다.
##   --film=all --every=0.1 --sec=12 --shots=폴더    봇이 싸우는 것을 찍습니다. --skip=8 은 8초 뒤부터, --tell 은 맞힌 때를 모두 적습니다.
##                                             --on=fall(frozen, flinch, brush, done, heap, wall, gasp, foul, tease)은 그 일이 일어날 때마다 앞뒤만 찍습니다(--who=elf 는 그 사람만). --foul=6 은 6초에 W 를 누릅니다.

var world: Fight
var _parts: Array[String] = ["measure"]
var _tries := 4
var _slip := 0.35
var _film := ""
var _every := 0.1
var _sec := 10.0
var _skip := 0.0
var _on := ""
var _who := ""
var _cards := false            # 눈싸움의 안내를 처음 하는 사람처럼 보이며 합니다
var _scene := false
var _which := "one"
var _alone := false
var _case := ""
var _foul := INF
var _tell := false
var _shots := ""
var _seed := 1
var _failed := 0
var _trace := false
var _brief := false
var _set := {}                 # 사람 → {값의 이름: 값}
var _pace := [1.0, 1.0, 1.0]
var _move := Vector2.ZERO
var _mind := Callable()
var _fight: Snowfight


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--part="):
			_parts.assign(Array(value.split(",")))
		elif arg.begins_with("--tries="):
			_tries = int(value)
		elif arg.begins_with("--slip="):
			_slip = float(value)
		elif arg.begins_with("--film="):
			_film = value
		elif arg.begins_with("--every="):
			_every = float(value)
		elif arg.begins_with("--sec="):
			_sec = float(value)
		elif arg.begins_with("--skip="):
			_skip = float(value)
		elif arg.begins_with("--on="):
			_on = value
		elif arg.begins_with("--who="):
			_who = value
		elif arg == "--cards":
			_cards = true
		elif arg == "--scene":
			_scene = true
		elif arg.begins_with("--bout="):
			_which = value
		elif arg == "--alone":
			_alone = true
		elif arg.begins_with("--case="):
			_case = value
		elif arg.begins_with("--foul="):
			_foul = float(value)
		elif arg == "--tell":
			_tell = true
		elif arg.begins_with("--shots="):
			_shots = value
		elif arg.begins_with("--seed="):
			_seed = int(value)
		elif arg == "--trace":
			_trace = true
		elif arg == "--brief":
			_brief = true
		elif arg.begins_with("--pace="):
			_pace = Array(value.split(":")).map(func(word: String) -> float: return float(word))
		elif arg.begins_with("--set="):
			for part in arg.trim_prefix("--set=").split(","):
				var words := part.get_slice("=", 0).split(".")
				var many := Array(part.get_slice("=", 1).split(":")).map(func(word: String) -> float: return float(word))
				(_set.get_or_add(words[0], {}) as Dictionary)[words[1]] = many if many.size() > 1 or words[1] in ["fan", "rest"] else many[0]
	for card: String in Coach.CARDS:
		world.coach.done[card] = not (_cards and card.begins_with("snow"))
		if not world.coach.done[card]:
			world.coach.done.erase(card)
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(1280, 720)
	await _frames(4)
	_fight = world.snowfight
	_fight._again = false
	if _film != "":
		await _roll()
	else:
		_reeling = _shots != ""
		for part in _parts:
			await call("_part_" + part)
	print("SNOWFIGHT %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


func think(dt: float) -> Vector2:
	if _mind.is_valid() and _fight and _fight.on() and not _fight.over():
		_move = _mind.call(dt)
	return _move


# --- 봇 ---

var _plan := Vector2.ZERO      # 걷는 쪽. 가만히 서 있을 때는 ZERO
var _plan_t := 0.0
var _fate := {}                # 눈뭉치 → 보고 비킬지
var _roll_t := 0.0
var _act_t := 0.0
var _hold := 0.0               # 누르고 있을 남은 시간
var _seen := 0.0               # 겨눈 상대가 멈춰 있는 것을 본 시간
var _react := 0.3
var _itch := 1.5               # 이만큼 못 던졌으면 움직이는 사람에게라도 던집니다
var _dry_t := 0.0              # 빈손으로 지낸 시간
var _bold := false             # 이번에는 숨지 않고 그 자리에서 눈을 풀지
var _road: Array[Vector2] = []      # 돌담을 돌아가는 길과, 그 길로 가려던 자리
var _road_to := Vector2.INF


## 사람처럼 하는 봇. 옆으로 걷다가 가끔 멈춰 서고, 상대가 멈춘 것을 보면 조금 뒤에 던지며, 못 참고 아무 때나 던지기도 합니다. 날아오는 것은 slip 의 몫만큼 놓칩니다.
## slip 이 0 이면 멈춰 서지 않고, 움직이는 사람에게 헛되이 던지지 않습니다(다 읽고 피하는 사람).
func _play(dt: float) -> Vector2:
	var me := _fight.hero
	_plan_t -= dt
	_roll_t -= dt
	_act_t -= dt
	_itch -= dt
	if me.state == "frozen":
		if _act_t <= 0.0:
			_act_t = 0.16
			me.press()
			me.let_go()
		return Vector2.ZERO
	if _hold > 0.0:
		_hold -= dt
		if _hold <= 0.0:
			me.let_go()
	if _fight.clock > _foul:
		_foul = INF
		_fight.foul()
	if not _alone and me.hands < 3 and me.state == "free" and _fight.wall_ready() and _watched(me.who.position) and randf() < dt * (2.5 if me.hands == 0 else 0.4):      # 눈을 풀 틈을 얻으려고 토비를 부릅니다
		_fight.call_wall()
	var foe := me.mark
	var dodge := _dodge(me)
	if dodge != Vector2.ZERO:
		return dodge
	if foe == null:
		return Vector2.ZERO
	var pal := me.mate()
	if pal.state == "wall" and me.hands < 3 and me.state in ["free", "scoop"]:      # 토비의 등 뒤에서 눈을 풉니다
		if me.state == "free" and _act_t <= 0.0:
			_act_t = 0.1
			if me.hands == 0:
				me.press()
				me.let_go()
		return Vector2.ZERO
	if pal.state == "frozen" and me.state in ["free", "brush"]:      # 토비를 구하러 갑니다
		_hold = 0.0
		return Vector2.ZERO if Rules.span(pal.who.position - me.who.position) < float(Rules.SNOW.brush_near[1]) - 10.0 else _toward(pal.who.position)
	if me.hands > 0:
		_dry_t = 0.0
		_bold = randf() < _slip
	elif me.state == "free":
		_dry_t += dt
		if not _bold and _act_t <= 0.0 and _watched(me.who.position):
			var den := _hide(me)
			if den != Vector2.INF:
				return _toward(den)
	var far := Rules.span(foe.who.position - me.who.position)
	_seen = _seen + dt if foe.still() and foe.state != "toss" else 0.0
	if _seen == 0.0:
		_react = randf_range(0.2, 0.26) if _slip <= 0.0 else randf_range(0.22, 0.42)
	if _act_t <= 0.0 and me.state == "free" and _hold <= 0.0:
		if me.hands == 0:
			_act_t = 0.1
			if _bold or not _watched(me.who.position) or _dry_t > 3.0:      # 급하면 아무 데서나 눈을 풀고, 아니면 둔덕 뒤로 숨거나 틈을 봅니다
				me.press()
				me.let_go()
		elif far < 640.0 and (_seen > _react or _slip > 0.0 and _itch <= 0.0 or _act_t < -0.3 and _fight.trees.any(func(tree: SnowTree) -> bool: return tree.full() and tree.under(foe.who.position, 0.7))):
			_act_t = randf_range(0.24, 0.34)
			_itch = randf_range(0.8, 1.9)
			me.press()
			_hold = 0.76 if foe.state in ["scoop", "brush"] and foe.t < 0.3 or _slip > 0.0 and randf() < 0.10 else 0.07      # 오래 멈춰 있을 사람에게는 크게 뭉쳐 던집니다
	if _plan_t <= 0.0:
		_plan_t = randf_range(0.5, 1.1)
		if _slip > 0.0 and randf() < 0.22:
			_plan_t = randf_range(0.3, 0.7)
			_plan = Vector2.ZERO
			return _plan
		var toward := Rules.ground(foe.who.position - me.who.position).normalized()
		var side := toward.orthogonal() * (1.0 if randf() < 0.5 else -1.0)
		var pull := 0.9 if far > 420.0 else -0.9 if far < 240.0 else 0.0
		var way := (side + toward * pull).normalized()
		if not _fight.inside(me.who.position + Rules.screen(way * 170.0), 40.0):
			way = (-side + toward * 0.6).normalized()
		_plan = Rules.screen(way).normalized()
	return _plan


## to 로 가려면 어느 쪽으로 걸어야 하는지. 돌담과 줄기는 돌아갑니다.
func _toward(to: Vector2) -> Vector2:
	var here := _fight.hero.who.position
	if _fight.clear(here, to):
		_road.clear()
		return (to - here).normalized()
	if _road.is_empty() or _road_to.distance_to(to) > 50.0:
		_road_to = to
		_road = world.way_to(here, to)
	while _road.size() > 1 and (here.distance_to(_road[0]) < 18.0 or _fight.clear(here, _road[1])):
		_road.pop_front()
	return ((_road[0] if not _road.is_empty() else to) - here).normalized()


## 지금 여기서 눈을 풀면 맞을 것 같은지: 눈뭉치를 든 상대가 가까이서 나를 볼 수 있는지.
func _watched(at: Vector2) -> bool:
	return _fight.kids.any(func(kid: SnowKid) -> bool:
		return kid.team == 1 and kid.hands > 0 and not kid.state in ["frozen", "fall", "scoop"] and Rules.span(kid.who.position - at) < 600.0 and not _fight.blocked(kid.who.position, at))


## 상대에게 보이지 않고 눈을 풀 만한 가까운 자리(둔덕의 뒤). 없으면 INF.
func _hide(me: SnowHero) -> Vector2:
	var best := Vector2.INF
	var least := 460.0
	for bank in _fight.banks:
		for way in 8:
			var at := bank.position + Rules.screen(Vector2.from_angle(TAU * way / 8.0) * 74.0)
			var far := Rules.span(at - me.who.position)
			if bank.standing() and far < least and _fight.inside(at, 6.0) and not _fight.in_bank(at, 18.0) and not _watched(at):
				least = far
				best = at
	return best


## 날아오는 것을 보고 비킬 쪽. 늦었으면 구릅니다. 머리 위의 나무가 떨면 밖으로 구릅니다.
func _dodge(me: SnowHero) -> Vector2:
	for tree in _fight.trees:
		if tree.near() <= 0.0 or not tree.under(me.who.position, 1.05) or me.state in SnowKid.GROUNDED:
			continue
		if not _fate.has([tree, tree.judged]):
			_fate[[tree, tree.judged]] = randf() >= _slip
		if not _fate[[tree, tree.judged]] or tree.near() < 0.30:
			continue
		var out := Rules.ground(me.who.position - tree.prop.position)
		out = Rules.screen(out.normalized() if out.length() > 3.0 else Vector2.DOWN).normalized()
		if _roll_t <= 0.0:
			_roll_t = 0.7
			_move = out
			me.move = out
			me.roll()
		return out
	for ball in _fight.balls:
		if ball.thrower == null or ball.thrower.team == 0:
			continue
		if not _fate.has(ball):
			_fate[ball] = randf() >= _slip
		if not _fate[ball] or ball.t < 0.20:      # 던지는 것을 보고 움직이기까지
			continue
		var off := Rules.ground(me.who.position - ball.position)
		var speed := ball.velocity()
		var when := off.dot(speed) / maxf(speed.length_squared(), 1.0)
		if when < 0.0 or when > 0.7 or (off - speed * when).length() > 64.0:
			continue
		var side := speed.normalized().orthogonal()
		if side.dot(off) < 0.0:
			side = -side
		if when < 0.16 and _roll_t <= 0.0:
			_roll_t = 0.7
			_move = Rules.screen(side).normalized()
			me.roll()
		return Rules.screen(side).normalized()
	return Vector2.ZERO


# --- 규칙 ---

func _part_rules() -> void:
	_mind = Callable()
	_move = Vector2.ZERO
	var bot: Variant = world._bot
	world._bot = null      # 봇이 아니라 진짜 키로 합니다
	world.hero.wield("great")
	_still_open()
	var me := _fight.hero
	var reed := _kid("reed")
	var elf := _kid("elf")
	var toby := _kid("priest")
	_check("판이 열리면 무기를 넣는다", world.hero.held == "")

	# 던지기
	_spot(me, Vector2(-240, 0))
	_spot(reed, Vector2(200, 0))
	_spot(elf, Vector2(560, -330))
	_spot(toby, Vector2(-700, 330))
	await _press(KEY_Q, 0.05)
	await _until(func() -> bool: return reed.snow > 0, 1.5)
	_check("Q 를 톡 누르면 작은 눈뭉치가 날아가 한 칸 쌓인다(%d)" % reed.snow, reed.snow == 1 and me.hands == 2 and not me.big)
	_check("맞은 사람은 움찔한다(%s)" % reed.state, reed.state == "flinch")
	await _seconds(1.2)
	_check("가만히 서 있으면 저절로 눈을 마저 뭉친다(%d)" % me.hands, me.hands == 3)
	await _press(KEY_Q, 0.9)
	await _until(func() -> bool: return reed.snow > 1, 1.5)
	_check("누르고 있으면 크게 뭉쳐 두 칸 쌓이고 벌러덩 넘어진다(%d, %s)" % [reed.snow, reed.state], reed.snow == 3 and reed.state == "fall")
	await _seconds(1.2)
	_check("넘어졌던 사람이 일어난다(%s)" % reed.state, reed.state == "free")
	await _seconds(0.3)
	for i in 3:
		await _press(KEY_Q, 0.05)
		await _seconds(0.18)
	_check("세 번 던지면 빈손이다(%d)" % me.hands, me.hands == 0)
	await _press(KEY_Q, 0.05)
	_check("빈손에 누르면 눈을 푼다(%s)" % me.state, me.state == "scoop")
	await _seconds(0.6)
	_check("눈을 다 푸면 다시 셋이다", me.hands == 3 and me.state == "free")

	# 구르기: 몸을 굽힌 동안 머리 위로 지나간다
	_throw(reed, me)
	await _until(func() -> bool: return _near_ball(me) < 190.0, 1.5)
	_key(KEY_UP, true)
	await _press(KEY_SPACE, 0.05)
	await _seconds(0.5)
	_key(KEY_UP, false)
	_check("구르면 피한다", me.snow == 0 and me.hero().state != "hurt")

	# 공중에서 부딪혀 터지기
	_spot(me, Vector2(-240, 0))
	_throw(reed, me)
	_throw(me, reed)
	await _seconds(0.6)
	_check("마주 던진 눈뭉치는 공중에서 터진다(%d)" % _fight.tally.clash, _fight.tally.clash >= 1 and me.snow == 0)

	# 눈싸움 동안에는 가방도 지도도 무기도 만지지 못한다
	for key: int in [KEY_A, KEY_I, KEY_TAB, KEY_M, KEY_1]:
		await _press(key, 0.05)
	_check("가방, 지도, 무기 바꾸기는 듣지 않는다", world.hero.held == "" and not get_tree().paused)

	# 눈사람
	for i in 6:
		toby.safe = 0.0
		_hit(toby, false)
	_check("여섯이면 눈사람이 된다", toby.state == "frozen")
	_spot(me, toby.who.position + Vector2(90, 0) - _fight.middle())
	await _seconds(1.5)
	_check("곁에 가만히 서 있으면 털어 준다(%s, 쌓인 눈 %d)" % [toby.state, toby.snow], toby.state != "frozen" and toby.snow == Rules.SNOW.left)
	_still(toby)
	for i in 6:
		me.safe = 0.0
		_hit(me, false)
	_check("모루도 여섯이면 눈사람이 된다", me.state == "frozen")
	_spot(toby, Vector2(700, -330))
	var taps := 0
	while me.state == "frozen" and taps < 60:
		await _press(KEY_Q, 0.05)
		taps += 1
	_check("눈사람이 되어 Q 를 여러 번 누르면 스스로 턴다(%d번)" % taps, me.state != "frozen" and taps > 8)

	# 끝
	var end := [""]
	_fight.ended.connect(func(how: String) -> void: end[0] = how, CONNECT_ONE_SHOT)
	for kid: SnowKid in [reed, elf]:
		while kid.state != "frozen" and not _fight.over():
			kid.safe = 0.0
			_hit(kid, true)
	_check("상대 둘이 함께 눈사람이면 이긴다", _fight.result() == "won")
	await _until(func() -> bool: return end[0] != "", 6.0)
	_check("끝나면 이긴 것을 알린다(%s)" % end[0], end[0] == "won")
	_check("끝나면 넣었던 무기를 도로 든다(%s)" % world.hero.held, world.hero.held == "great")

	# 둔덕은 판이 없을 때에도 길을 막고, 다음 판에서는 성한 모습으로 돌아온다
	var bank: SnowBank = _fight.all_banks()[0]
	_check("둔덕은 판이 없을 때에도 길을 막는다", world.settle(bank.position).distance_to(bank.position) > 10.0)
	bank.struck(9)
	_check("부서진 둔덕은 지나갈 수 있고 판이 끝나도 부서진 채로 남는다", world.settle(bank.position).distance_to(bank.position) < 1.0 and bank.hp == 0)

	# 장면에서 부르기
	world.hero.position = _fight_middle() + Vector2(-60, 30)
	world.party.mate_of("reed").position = _fight_middle() + Vector2(120, -20)
	var got := [""]
	_play_scene(got)
	await _frames(2)
	_check("장면에서 부르면 서 있던 자리에서 시작한다", world.hero.position.distance_to(_fight.middle() + Vector2(-60, 30)) < 12.0)
	_check("판이 열리면 부서졌던 둔덕이 다시 선다", bank.hp == SnowBank.HP)
	_still_all()
	for kid: SnowKid in [_fight.hero, _kid("priest")]:
		while kid.state != "frozen" and not _fight.over():
			kid.safe = 0.0
			_hit(kid, true)
	await _until(func() -> bool: return got[0] != "", 6.0)
	_check("우리 둘이 함께 눈사람이면 진다(%s)" % got[0], got[0] == "lost")

	# 이 맵은 맨손으로 다니므로, 무기를 넣은 채로 열리고 닫혀도 그대로여야 한다
	world.hero.sheathe()
	got[0] = ""
	_play_scene(got)
	await _frames(2)
	_still_all()
	await _press(KEY_Q, 0.05)
	var threw: int = _fight.hero.tally.thrown
	for kid: SnowKid in [_kid("reed"), _kid("elf")]:
		while kid.state != "frozen" and not _fight.over():
			kid.safe = 0.0
			_hit(kid, true)
	await _until(func() -> bool: return got[0] != "", 6.0)
	await _frames(3)
	_check("맨손으로 시작해도 던지고, 끝나도 맨손이다(%s, %d번 던짐, 든 것 '%s', 넣어 둔 것 %s, 그림 %s)" % [got[0], threw, world.hero.held, world.hero.sheathed, world.hero.figure.who],
		got[0] == "won" and threw == 1 and world.hero.held == "" and world.hero.sheathed == "great" and world.hero.figure.who == "hero_bare" and world.hero.state == "idle")
	world.hero.wield("great")
	world._bot = bot


# --- 둘째 판에만 있는 것 ---

func _part_woods() -> void:
	_mind = Callable()
	_move = Vector2.ZERO
	var bot: Variant = world._bot
	world._bot = null
	_fight.close()
	world.hero.wield("sword")
	_still_open("two")
	var me := _fight.hero
	var reed := _kid("reed") as SnowMind
	var elf := _kid("elf")
	var toby := _kid("priest") as SnowMind
	_check("돌담 넷과 표의 나무를 모두 찾는다(%d, %d)" % [_fight.stones.size(), _fight.trees.size()], _fight.stones.size() == 4 and _fight.trees.size() == _fight._row.trees.size())
	_check("우리 편이 오른쪽에서 왼쪽을 본다(%s)" % me.who.facing, me.who.position.x > reed.who.position.x and me.who.facing.x < 0.0 and reed.who.facing.x > 0.0)

	# 돌담: 바로 뒤에 숨은 사람은 맞지 않고, 높이 띄우면 맞는다
	var wide := _fight.stones[0]
	for stone in _fight.stones:
		if stone.size.x > wide.size.x:
			wide = stone
	_at(toby, Vector2(3300, 3560))
	_at(elf, Vector2(1700, 3560))
	_at(reed, Vector2(wide.get_center().x - 70.0, wide.position.y - 34.0))
	_at(me, Vector2(wide.get_center().x - 70.0, wide.end.y + 190.0))
	_check("돌담 뒤에 숨은 것을 안다", _fight.blocked(me.who.position, reed.who.position))
	_throw(me, reed)
	await _seconds(1.0)
	_check("낮게 던진 것은 돌담에 막힌다(%d)" % reed.snow, reed.snow == 0 and _fight.tally.blocked >= 1)
	me.hands = 3
	me.throw_at(reed.who.position, false, true)
	await _seconds(1.6)
	_check("높이 띄운 것은 돌담을 넘는다(%d)" % reed.snow, reed.snow == 1)
	_check("돌담은 길도 막는다", _fight.in_bank(wide.get_center(), 10.0) and not wide.has_point(world.settle(wide.get_center())))

	# 나무: 밑에서 맞으면 쏟아지고, 한 판에 한 번이다
	var tree := _tree(Vector2(20, 76), Vector2(20, 340))
	_at(toby, Vector2(3360, 3600))
	_at(reed, Vector2(1660, 3600))
	_at(elf, tree.prop.position + Vector2(20, 76))
	_at(me, tree.prop.position + Vector2(20, 340))
	_throw(me, elf)
	await _until(func() -> bool: return tree.near() > 0.0, 1.5)
	_check("나무 밑의 사람을 맞히면 나무가 떤다(%s)" % tree.state, tree.state == "shake" and elf.snow == 1)
	await _until(func() -> bool: return tree.state == "bare", 2.0)
	_check("눈이 쏟아져 밑의 사람이 파묻힌다(%s, %d)" % [elf.state, elf.snow], elf.state == "heap" and elf.snow == 1 + int(Rules.SNOW.tree))
	_check("밖에 선 사람은 맞지 않는다(%d)" % me.snow, me.snow == 0)
	await _seconds(1.2)
	_check("파묻혔던 사람이 빠져나온다(%s)" % elf.state, elf.state == "free")
	tree.rattle()
	_check("한 판에 한 번만 쏟아진다(%s)" % tree.state, tree.state == "bare")
	tree = _tree(Vector2(0, 70), Vector2(0, 260))
	_at(me, tree.prop.position + Vector2(0, 70))
	tree.rattle()
	await _seconds(0.25)
	_key(KEY_DOWN, true)
	await _press(KEY_SPACE, 0.05)
	await _seconds(0.3)
	_key(KEY_DOWN, false)
	await _until(func() -> bool: return tree.state == "bare", 1.0)
	_check("떠는 것을 보고 구르면 빠져나간다(%d)" % me.snow, me.snow == 0)
	tree = _tree(Vector2(0, 64), Vector2(0, 150))
	_at(me, tree.prop.position + Vector2(0, 150))
	_key(KEY_UP, true)
	await _press(KEY_SPACE, 0.05)
	await _seconds(0.3)
	_key(KEY_UP, false)
	_check("굴러서 줄기에 부딪혀도 떤다(%s)" % tree.state, tree.state != "full")
	_at(me, Vector2(2960, 3120))
	await _seconds(1.0)

	# E: 토비가 달려와 짐으로 막는다
	_at(toby, Vector2(3250, 3300))
	_at(reed, Vector2(2620, 3120))
	_at(elf, Vector2(1700, 3560))
	await _press(KEY_E, 0.05)
	_check("E 를 누르면 토비가 달려온다(%s)" % toby.state, toby.state == "rush" and not _fight.wall_ready())
	await _until(func() -> bool: return toby.state == "wall", 2.5)
	_check("모루의 앞에 서서 등의 짐을 상대에게 돌린다(%s)" % toby.who.facing.round(), toby.state == "wall" and toby.who.position.x < me.who.position.x and toby.who.facing.x > 0.0)
	_check("벽 뒤에 있는 것을 안다", _fight.blocked(reed.who.position, me.who.position))
	var was: int = me.snow
	for i in 3:
		_throw(reed, me)
		await _seconds(0.3)
	await _seconds(0.5)
	_check("벽이 셋을 모두 막는다(%d)" % _fight.tally.walled, _fight.tally.walled == 3 and me.snow == was and toby.snow == 0)
	_throw(me, reed)
	await _until(func() -> bool: return reed.state == "flinch", 1.0)
	_check("모루가 던지는 것은 벽을 지나간다(%s)" % reed.state, reed.state == "flinch")
	await _seconds(float(Rules.SNOW.wall))
	_check("때가 지나면 벽을 거둔다(%s)" % toby.state, toby.state == "free" and not _fight.wall_ready())
	await _press(KEY_E, 0.05)
	_check("바로 다시 부르지는 못한다(%s)" % toby.state, toby.state == "free")
	await _until(_fight.wall_ready, 9.0)
	_check("기다리면 다시 부를 수 있다(%.1f초)" % _fight.wall_wait, _fight.wall_ready())

	# 리드의 속임수
	_at(toby, Vector2(3000, 3200))
	_at(reed, Vector2(2640, 3200))
	_at(me, Vector2(3300, 3560))
	toby.safe = 0.0
	was = toby.snow
	reed.hands = 3
	reed.cry_bear(toby)
	await _seconds(0.6)
	_check("곰이라고 하면 토비가 뒤를 돌아본다(%s, %s)" % [toby.state, toby.who.facing.round()], toby.state == "gasp" and toby.who.facing.x > 0.0)
	await _until(func() -> bool: return toby.snow > was, 2.5)
	_check("그사이에 큰 것을 맞는다(%d)" % (toby.snow - was), toby.snow - was == int(Rules.SNOW.big) and toby.state == "fall")

	# W: 대검에 손을 대면 셋이 함께 던진다
	await _seconds(1.5)
	_at(me, Vector2(2960, 3200))
	_at(toby, Vector2(3200, 3260))
	_at(elf, Vector2(2700, 3060))
	me.safe = 0.0
	was = me.snow
	var thrown: int = _fight.kids.reduce(func(sum: int, kid: SnowKid) -> int: return sum + int(kid.tally.thrown), 0)
	await _press(KEY_W, 0.05)
	_check("W 를 누르면 불의 대검을 꺼낸다(%s, %s)" % [me.state, world.hero.held], me.state == "foul" and world.hero.held == "great")
	await _seconds(1.6)
	var now: int = _fight.kids.reduce(func(sum: int, kid: SnowKid) -> int: return sum + int(kid.tally.thrown), 0)
	_check("셋이 모두 모루에게 던져 맞힌다(던짐 %d, 쌓인 눈 %d)" % [now - thrown, me.snow - was], now - thrown == 3 and me.snow > was)
	_check("맞고 나면 대검을 도로 넣는다('%s', %s)" % [world.hero.held, world.hero.figure.who], world.hero.held == "" and world.hero.figure.who == "hero_bare")
	await _press(KEY_W, 0.05)
	_check("우스개는 한 번뿐이다(%s)" % me.state, me.state != "foul")
	_fight.close()
	_check("판을 닫으면 들고 있던 것을 도로 든다(%s)" % world.hero.held, world.hero.held == "sword")

	# 판이 아닌 장면에서 쓰는 나무: 밑을 보지 않고 떨다가 쏟고, 이미 쏟은 모습으로도 놓는다
	tree = (_fight._woods["two"] as Array)[0]
	tree.load_up()
	tree.shed()
	var went: Array[String] = []
	for i in 90:
		tree.step(1.0 / 60.0)
		if not went.has(tree.state):
			went.append(tree.state)
		await get_tree().process_frame
	_check("판이 없어도 떨다가 쏟는다(%s, 판 %s)" % [" ".join(went), _fight.on()], went == ["shake", "drop", "bare"] and not _fight.on() and tree._heap.visible)
	tree.load_up()
	_check("다시 눈을 인다(%s)" % tree.state, tree.full() and not tree._heap.visible)
	tree.spend()
	tree.step(1.0 / 60.0)
	_check("이미 쏟은 나무로 놓는다(%s)" % tree.state, tree.state == "bare" and tree._heap.visible)
	tree.load_up()
	world._bot = bot


## 네 사람을 나란히 세워 파묻힌 모습과 벌러덩 넘어진 모습을 봅니다(--shots 와 함께).
func _part_looks() -> void:
	_mind = Callable()
	var bot: Variant = world._bot
	world._bot = null
	_still_open("two")
	for i in _fight.kids.size():
		_at(_fight.kids[i], _fight.middle() + Vector2(-60.0 + 170.0 * i, 300.0 if i % 2 == 0 else 330.0))
	await _seconds(0.3)
	for kid in _fight.kids:
		kid.bury()
	_check("파묻힘", true)
	await _seconds(1.4)
	for kid in _fight.kids:
		kid.snow = 0
		kid.safe = 0.0
		_hit(kid, true)
	_check("벌러덩", true)
	await _seconds(1.4)
	_fight.close()
	world._bot = bot


# --- 마지막 판 ---

func _part_last() -> void:
	_mind = Callable()
	_move = Vector2.ZERO
	var bot: Variant = world._bot
	world._bot = null
	_fight.close()
	if _case in ["", "drift"]:
		await _last_drift()
	await _last_ends()
	_fight.close()
	world._bot = bot


## 마지막 판의 끝들. 어떻게 끝나든 리드와 토비만 눈사람이어야 합니다.
func _last_ends() -> void:
	var bury := func(id: String) -> void:      # 이미 눈사람이 된 것으로 합니다
		for i in 6:
			_kid(id).safe = 0.0
			_hit(_kid(id), false)
	var near_full := func(id: String) -> void: _kid(id).snow = Rules.SNOW.full - 1
	var mash := func(t: float) -> void:      # 1초에 여섯 번 누르는 사람
		if _fight.on():
			_key(KEY_Q, _fight.hero.state == "frozen" and fmod(t, 0.166) < 0.08)
	await _last_end("saved", "토비가 모루 대신 맞는다", ["save priest"], func() -> void:
		bury.call("reed")
		near_full.call("hero")
		_throw(_kid("elf"), _fight.hero))
	await _last_end("close", "코앞에서 던져도 토비가 먼저 닿는다", ["save priest"], func() -> void:
		bury.call("reed")
		near_full.call("hero")
		_at(_kid("elf"), _fight.hero.who.position + Vector2(120, 10))
		_throw(_kid("elf"), _fight.hero))
	await _last_end("lob", "높이 띄운 것도 토비가 대신 맞는다", ["save priest"], func() -> void:
		bury.call("reed")
		near_full.call("hero")
		_kid("elf").throw_at(_fight.hero.who.position, false, true))
	var spot := [Vector2.ZERO]      # 막아서려던 자리
	var mate: Node2D = world.party.mate_of("priest")
	await _last_end("crossed", "뛰어드는 토비는 다른 눈뭉치에 맞지 않고, 막아선 자리에서 눈사람이 된다", ["save priest"], func() -> void:
		bury.call("reed")
		near_full.call("hero")
		_throw(_kid("elf"), _fight.hero), func(_t: float) -> void:
			if _fight.on() and _fight.last.flies(_kid("priest")):
				spot[0] = _fight.last._to
				if _fight.balls.size() < 3:
					_fight.launch(_kid("elf"), mate.position + Vector2(20, 0), mate.position - Vector2(300, 0), false, false, mate.position))
	if _case in ["", "crossed"]:
		_check("  공중에서 굳지 않았다(막아선 자리에서 %.0fpx)" % mate.position.distance_to(spot[0]), mate.position.distance_to(spot[0]) < 12.0)
	await _last_end("reed", "리드가 에일라 대신 맞는다", ["save reed"], func() -> void:
		bury.call("priest")
		near_full.call("elf")
		_throw(_fight.hero, _kid("elf")))
	await _last_end("brow", "눈썹을 그리러 온 리드가 모루가 터뜨린 눈을 뒤집어쓴다", ["brow reed"], func() -> void:
		bury.call("priest")
		bury.call("hero"), mash)
	await _last_end("idle", "누르지 않아도 모루의 눈은 터진다", ["brow reed"], func() -> void:
		bury.call("priest")
		bury.call("hero"))
	await _last_end("cheer", "만세를 부르던 토비가 에일라가 터뜨린 눈을 뒤집어쓴다", ["cheer priest"], func() -> void:
		bury.call("reed")
		bury.call("elf"))
	await _last_end("charge", "시간이 다 되면 둘이 서로 달려들어 부딪힌다", ["charge"], func() -> void:
		_fight.clock = _fight.rule("last"))
	await _last_end("lone", "토비가 눈사람이면 리드는 모루에게 달려들다 제 것에 깔린다", ["charge"], func() -> void:
		bury.call("priest")
		_fight.clock = _fight.rule("last"))
	await _last_end("shot", "달려드는 리드를 모루가 맞힌다", ["charge"], func() -> void:
		bury.call("priest")
		_fight.clock = _fight.rule("last"), func(t: float) -> void:
			if t > 1.6 and _fight.on() and _fight.balls.is_empty() and not _fight.over():
				_throw(_fight.hero, _kid("reed")))
	await _last_end("elf", "리드가 눈사람이면 토비는 에일라에게 달려들다 맞는다", ["charge"], func() -> void:
		bury.call("reed")
		_fight.clock = _fight.rule("last"))


## 끝 하나를 봅니다. lay 가 판을 차리고, each 는 한 장마다 불립니다. 벌어진 일의 차례가 wanted 와 같고, 모루와 에일라는 멀쩡하고,
## 리드와 토비의 눈덩이는 끝난 순간부터 melt() 를 부를 때까지 한 장도 비지 않아야 합니다. 에일라는 모루의 곁으로 한순간에 옮겨 가지 않아야 합니다.
func _last_end(id: String, what: String, wanted: Array, lay: Callable, each := Callable()) -> void:
	if _case not in ["", id]:
		return
	_still_open("three")
	await _frames(2)
	lay.call()
	var men: Array = [_kid("reed"), _kid("priest")]
	var rest: Array = [_fight.hero, _kid("elf")]
	var got := [""]
	_fight.ended.connect(func(end: String) -> void: got[0] = end, CONNECT_ONE_SHOT)
	var buried := func() -> bool: return men.all(func(kid: SnowKid) -> bool: return is_instance_valid(kid._lump) and kid._lump.visible and kid.who.get("staged") == "idle" and world.coat.of(kid.who) > 0.99)
	var bare := 0
	var t := 0.0
	var sec := 0.0
	while got[0] == "" and t < 30.0:
		if each.is_valid():
			each.call(t)
		await get_tree().process_frame
		t += 1.0 / 60.0
		if _fight.on() and _fight.over():
			bare += int(not buried.call())
		else:
			sec = t
	_key(KEY_Q, false)
	var standing: bool = rest.all(func(kid: SnowKid) -> bool: return kid.snow < Rules.SNOW.full)
	var story: Array = _fight.tally.story
	_check("%s: %s, %.1f초, 비긴다" % [what, story, sec], got[0] == "draw" and story == wanted and standing)
	var elf: Vector2 = world.party.mate_of("elf").position
	for i in 30:
		bare += int(not buried.call())
		if i == 10:
			_check("  에일라는 다음 장면이 이어받을 때까지 그 자리에 있다(%.0fpx)" % world.party.mate_of("elf").position.distance_to(elf), world.party.mate_of("elf").position.distance_to(elf) < 2.0)
		await get_tree().process_frame
	_fight.melt()
	await _frames(2)
	var clean: bool = men.all(func(kid: SnowKid) -> bool: return not is_instance_valid(kid._lump) and kid.who.get("staged") == "")
	_check("  눈덩이는 melt() 를 부를 때까지 그대로다(비어 보인 장 %d)" % bare, bare == 0 and clean)


## 높은 눈더미: 아무리 맞아도 부서지지 않고, 높이 띄운 것도 막고, 뒤에 선 사람이 비칩니다.
func _last_drift() -> void:
	_still_open("three")
	var me := _fight.hero
	var drift: SnowBank = null
	for bank in _fight.banks:
		if bank.hard():
			drift = bank
	_check("이 판에는 높은 눈더미가 하나 있다", drift != null)
	if drift == null:
		return
	_at(_kid("priest"), Vector2(3900, 2050))
	_at(_kid("elf"), Vector2(5450, 2050))
	_at(_kid("reed"), drift.position + Vector2(150, 0))
	_at(me, drift.position + Vector2(-260, 0))
	_check("눈더미 뒤에 숨은 것을 안다", _fight.blocked(me.who.position, _kid("reed").who.position))
	for i in 14:
		me.hands = 3
		me.throw_at(_kid("reed").who.position, i % 5 == 4, i % 5 == 3)
		await _seconds(0.25)
	await _seconds(0.8)
	_check("열네 번을 맞아도 그대로 서 있고, 뒤의 사람은 맞지 않는다(%d, 쌓인 눈 %d)" % [drift.hp, _kid("reed").snow], drift.standing() and drift.hp == SnowBank.HP and _kid("reed").snow == 0)
	_at(me, drift.position + Vector2(10, -60))
	await _seconds(0.6)
	_check("뒤에 서면 비친다(%.2f)" % drift._sprite.modulate.a, drift._sprite.modulate.a < 0.5)
	_at(me, drift.position + Vector2(10, 90))
	await _seconds(0.6)
	_check("나오면 도로 진해진다(%.2f)" % drift._sprite.modulate.a, drift._sprite.modulate.a > 0.95)
	var at := world.settle(drift.position + Vector2(-20, 10), true)
	_check("속으로 걸어 들어가지 못한다(%s)" % (at - drift.position).round(), Rules.span(at - drift.position) > 40.0)


## 아직 눈을 인 나무 가운데, 발에서 잰 두 자리(near, far)에 사람이 설 수 있고 사이가 트인 것.
func _tree(near: Vector2, far: Vector2) -> SnowTree:
	for tree in _fight.trees:
		var a := tree.prop.position + near
		var b := tree.prop.position + far
		if tree.full() and _fight.inside(a, 20.0) and _fight.inside(b, 20.0) and not _fight.in_bank(a, 24.0) and not _fight.in_bank(b, 24.0) and _fight.clear(a, b) and not _fight.blocked(b, a):
			return tree
	return null


## 맵의 그 자리에 세웁니다.
func _at(kid: SnowKid, at: Vector2) -> void:
	_spot(kid, at - _fight.middle())


func _play_scene(got: Array) -> void:
	got[0] = await _fight.play("one")


func _fight_middle() -> Vector2:
	var field: Array = _fight._rows[0].field
	return Vector2(field[0] + field[2] * 0.5, field[1] + field[3] * 0.5)


func _still_open(which := "one") -> void:
	seed(_seed)
	_fight.open(which)
	_fight._bear_in = INF
	_still_all()


func _still_all() -> void:
	for kid in _fight.kids:
		if kid is SnowMind:
			_still(kid)


## 스스로 움직이지 않고 그 자리에 서 있게 합니다.
func _still(kid: SnowMind) -> void:
	kid.rules = kid.rules.merged({"quick": [0.0, 0.0, 9.0, 0.2, 0.0], "dodge": 0.0, "tree": 0.0, "speed": 0.0, "rest": [999.0, 999.0]}, true)
	kid._rest = 999.0
	kid._goal = Vector2.INF


func _kid(id: String) -> SnowKid:
	for kid in _fight.kids:
		if kid.id == id:
			return kid
	return null


## 판의 한가운데에서 off 만큼 떨어진 자리에 세웁니다.
func _spot(kid: SnowKid, off: Vector2) -> void:
	kid.who.position = _fight.middle() + off
	kid._was = kid.who.position
	kid.drift = Vector2.ZERO


func _throw(from: SnowKid, to: SnowKid) -> void:
	from.hands = 3
	from.throw_at(to.who.position, false)


## 눈뭉치에 맞은 것으로 합니다.
func _hit(kid: SnowKid, big: bool) -> void:
	var ball := Snowball.new()
	var by := _kid("reed" if kid.team == 0 else "hero")
	world.people_layer().add_child(ball)
	ball.fling(by, by.who.position, kid.who.position, big, false, by.who.position + Vector2(0, -80))
	kid.take(ball)
	ball.queue_free()


func _near_ball(kid: SnowKid) -> float:
	var least := INF
	for ball in _fight.balls:
		least = minf(least, Rules.span(ball.position - kid.who.position))
	return least


func _press(key: int, sec: float) -> void:
	_key(key, true)
	await _seconds(sec)
	_key(key, false)
	await _seconds(0.05)


func _key(key: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key as Key
	event.keycode = key as Key
	event.pressed = down
	Input.parse_input_event(event)


func _seconds(sec: float) -> void:
	await _frames(maxi(1, roundi(sec * 60.0)))


func _until(good: Callable, sec: float) -> void:
	for i in roundi(sec * 60.0):
		if good.call():
			return
		await get_tree().process_frame


# --- 재기 ---

func _tune() -> void:
	for kid in _fight.kids:
		if kid.team == 1:
			var rules := (kid as SnowMind).rules
			rules.scoop *= _pace[1]
			for i in 2:
				rules.rest[i] *= _pace[0]
				rules.quick[i] *= _pace[2]
		if _set.has(kid.id):
			(kid as SnowMind).rules = (kid as SnowMind).rules.merged(_set[kid.id], true)


func _begin() -> void:
	if _scene:      # 「바람이 세네」가 끝날 때 네 사람이 선 자리
		_fight.close()
		for row: Array in [["hero", 4540, 4340], ["elf", 4600, 4430], ["reed", 4960, 4350], ["priest", 5290, 4350]]:
			var who: Node2D = world.hero if row[0] == "hero" else world.party.mate_of(row[0])
			who.position = Vector2(row[1], row[2])
	_fight.open(_which, _scene)


func _bout(number: int) -> String:
	seed(number)
	_fate.clear()
	_hold = 0.0
	_act_t = 0.0
	_plan_t = 0.0
	_begin()
	_tune()
	_mind = _play
	var last := [""]
	_fight.ended.connect(func(end: String) -> void: last[0] = end, CONNECT_ONE_SHOT)
	var t := 0.0
	while last[0] == "" and t < 240.0:
		await get_tree().process_frame
		t += 1.0 / 60.0
	return last[0]


func _part_measure() -> void:
	var wins := 0
	var losses := 0
	var total := {"sec": 0.0, "clash": 0, "blocked": 0, "walled": 0, "dumped": 0, "buried": 0}
	var fates := {"at": 0, "hit": 0, "clash": 0, "bank": 0, "miss": 0, "still": 0}
	var folk := {}
	var ends := {}                     # 마지막 판: 마지막에 벌어진 일 → 판 수
	var secs: Array[float] = []
	var saves := 0
	for i in _tries:
		var end: String = ""
		end = await _bout(_seed + i)
		secs.append(_fight.tally.sec)
		if _fight.tally.has("story"):
			var story: Array = _fight.tally.story
			saves += story.slice(0, -1).filter(func(one: String) -> bool: return one.begins_with("save")).size()
			var last_one: String = "틀린 끝 " + end if end != "draw" else story.back() if not story.is_empty() else "그냥 싸우다가"
			ends[last_one] = ends.get(last_one, 0) + 1
		var kids := _last_kids
		wins += int(end == "won")
		losses += int(end == "lost")
		for key: String in total:
			total[key] += _fight.tally[key]
		for key: String in fates:
			fates[key] += _fight.fates[key]
		for kid: SnowKid in kids:
			var row: Dictionary = folk.get_or_add(kid.id, {"thrown": 0, "hit": 0, "moving": 0, "taken": 0, "frozen": 0, "freed": 0})
			for key: String in row:
				row[key] += kid.tally[key]
		if _trace:
			print("  판 %d: %s %.0f초, 공중 %d, 둔덕 %d, 모루가 맞은 눈 %d %s" % [_seed + i, end, _fight.tally.sec, _fight.tally.clash, _fight.tally.blocked, (kids[0] as SnowKid).tally.taken, _fight.tally.get("story", "")])
	if not ends.is_empty():
		secs.sort()
		var rows := ends.keys().map(func(key: String) -> String: return "%s %d%%" % [key, roundi(100.0 * ends[key] / _tries)])
		rows.sort()
		_failed += int(rows.any(func(row: String) -> bool: return row.begins_with("틀린 끝")))      # 마지막 판은 늘 비깁니다
		print("줄임 slip %.2f: %.0f초(%.0f~%.0f, 가운데 %.0f), 끝 {%s}, 끝내기 앞에 대신 맞음 %.1f" % [_slip, total.sec / _tries, secs[0], secs[-1], secs[secs.size() / 2], ", ".join(rows), float(saves) / _tries])
	if _brief:
		var me: Dictionary = folk.hero
		print("줄임 slip %.2f: 이김 %3d%%(짐 %d%%), %2.0f초, 모루가 맞은 눈 %.1f(눈사람 %.1f), 토비 %.1f(%.1f), 리드 %.1f(%.1f), 에일라 %.1f(%.1f), 공중 %.1f, 모루가 맞힘 %d%%, 모루를 겨눈 것 %.0f, 벽에 막힘 %.1f, 쏟아진 나무 %.1f(파묻힌 사람 %.1f)" % [_slip, 100 * wins / _tries, 100 * losses / _tries, total.sec / _tries, float(me.taken) / _tries, float(me.frozen) / _tries, float(folk.priest.taken) / _tries, float(folk.priest.frozen) / _tries, float(folk.reed.taken) / _tries, float(folk.reed.frozen) / _tries, float(folk.elf.taken) / _tries, float(folk.elf.frozen) / _tries, float(total.clash) / _tries, 100 * me.hit / maxi(me.thrown, 1), float(fates.at) / _tries, float(total.walled) / _tries, float(total.dumped) / _tries, float(total.buried) / _tries])
		return
	print("눈싸움 slip %.2f: %d판에 %d 이김, 평균 %.0f초, 공중에서 %.1f번, 둔덕에 %.1f번" % [_slip, _tries, wins, total.sec / _tries, float(total.clash) / _tries, float(total.blocked) / _tries])
	print("  모루를 겨눈 것 %.1f: 맞음 %.1f(멈춰 있다가 %.1f), 공중 %.1f, 둔덕 %.1f, 빗나감 %.1f" % [float(fates.at) / _tries, float(fates.hit) / _tries, float(fates.still) / _tries, float(fates.clash) / _tries, float(fates.bank) / _tries, float(fates.miss) / _tries])
	for id: String in folk:
		var row: Dictionary = folk[id]
		print("  %s: 던짐 %.1f, 맞힘 %.1f (%d%%), 그 가운데 움직이던 사람 %d%%, 맞은 눈 %.1f, 눈사람 %.1f, 풀려남 %.1f" % [id, float(row.thrown) / _tries, float(row.hit) / _tries, 100 * row.hit / maxi(row.thrown, 1), 100 * row.moving / maxi(row.hit, 1), float(row.taken) / _tries, float(row.frozen) / _tries, float(row.freed) / _tries])


var _last_kids: Array = []
var _reeling := false         # 규칙을 보는 동안 줄곧 찍습니다(--shots 를 더하면)
var _reel_in := 0.0
var _reels := 0


func _process(dt: float) -> void:
	if _fight and not _fight.kids.is_empty():
		_last_kids = _fight.kids.duplicate()
	if _reeling:
		_reel_in -= dt
		if _reel_in <= 0.0:
			_reel_in += _every
			_snap("r_%04d" % _reels)
			_reels += 1


# --- 찍기 ---

func _roll() -> void:
	seed(_seed)
	_begin()
	_tune()
	world._camera.position = _fight.middle()
	_mind = _play
	var t := 0.0
	var next := 0.0
	var count := 0
	next = _skip
	var was := {}
	var did := {}
	var held: Array[Image] = []      # 일이 일어나기 앞의 몇 장
	var left := 0
	var scene := 0
	while t < _skip + _sec:
		await get_tree().process_frame
		t += 1.0 / 60.0
		for kid in _fight.kids if _tell else []:
			if kid.tally.taken > was.get(kid, 0):
				print("  %.2f초 %s 맞음(%s, 쌓인 눈 %d)" % [t, kid.id, kid.state, kid.snow])
			was[kid] = kid.tally.taken
		if _on != "":
			for kid in _fight.kids:
				var doing := "tease" if kid is SnowMind and (kid as SnowMind)._tease > 0.0 else kid.state
				if doing == _on and did.get(kid, "") != _on and (_who == "" or kid.id == _who) and left <= 0:
					left = roundi(1.5 / _every)
					scene += 1
					count = 0
					print("  찍음 %d: %.2f초 %s %s, 화면 %s" % [scene, t, kid.id, _on, (world.get_global_transform_with_canvas() * kid.who.position).round()])
					for image in held:
						image.save_png(_shots.path_join("%02d_%03d.png" % [scene, count]))
						count += 1
					held.clear()
				did[kid] = doing
			if t >= next and t >= _skip:
				next = t + _every - 0.001
				RenderingServer.force_draw(false)
				var image := get_viewport().get_texture().get_image()
				if left > 0:
					left -= 1
					image.save_png(_shots.path_join("%02d_%03d.png" % [scene, count]))
					count += 1
				else:
					held.append(image)
					if held.size() > 5:
						held.pop_front()
			continue
		if t >= next:
			next += _every
			_snap("f_%04d" % count)
			count += 1


func _snap(label: String) -> void:
	if _shots != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(_shots.path_join(label + ".png"))


func _check(what: String, good: bool) -> void:
	print(("  맞음 " if good else "  틀림 ") + what + ("  [사진 %d]" % _reels if _reeling else ""))
	_failed += 0 if good else 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
