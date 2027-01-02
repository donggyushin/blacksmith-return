class_name Romp
extends RefCounted
## 다섯째 날의 곰을 모는 놀이(world.romp. 맵 json 의 bear). 곰(actors/bear.gd)은 꿀단지를 든 토비만 쫓으므로, 토비를 부르면(E) 곰을 어디로 달리게 할지를 주인공이 정합니다. 값은 rules.gd 의 ROMP 입니다.
## 1. 부름: 토비가 주인공의 등 뒤로 달려오고, 곰은 그 모습을 눈으로 좇습니다. 곰이 달려들 길이 금빛 점선으로 보이고, 그 끝에 들이받을 바위나 마른 나무가 있으면 밑동에 금빛 고리가 뜹니다. 아직 위험하지 않으니 걸어 다니며 줄을 맞춥니다.
## 2. 토비가 닿으면 곰이 엉덩이를 씰룩입니다(Bear 의 lured). 이제부터 붉은 줄이고, 달리기 lock 초 전에 굳습니다. 그 순간 토비가 옆으로 몸을 던집니다.
## 3. 주인공이 비키면 곰은 지나쳐 달려가 들이받고, 한동안 머리를 흔듭니다. 그동안은 두드리는 것이 다 들어갑니다. 바위는 두 번 들이받히면 무너지고, 마른 나무는 한 번에 쓰러집니다.
## 4. 곰이 하품하는 동안(Bear.yawning)의 E 는 꿀단지가 아니라 짐을 부릅니다(Party.brace). 짐이나 바위의 뒤, 곰의 옆구리 너머에서는 숨에 맞지 않습니다. 부르는 데 드는 시간은 꿀단지와 따로 셉니다.
## 5. 잠투정으로 구르는 곰의 길(tumble)도 여기서 셈합니다. 벽과 바위에 튕기므로 바위가 상하고, 멈출 자리에는 금빛 점선의 고리가 뜹니다. 거기서 꾸벅 좁니다.
##
## 맵 json 의 bear: home 곰의 자리, field 싸움터 [x, y, 너비, 높이], rocks 와 trees 들이받을 것 [[x, y, 물건의 이름], ...], retry 쓰러졌을 때 다시 하는 자리, reed 와 priest 그때 두 사람의 자리.
## 물건의 모습은 props.json 의 <이름>, <이름>_1, <이름>_2 를 차례로 씁니다(tools/art/bear_props.py). 마지막 모습이 되면 더 들이받지 못합니다.
## 싸움만 해 보기: godot --path game -- --map=blizzard_pass --romp --both. 잠들면 Q 로 한 판 더. --drowsy=0.34 를 더하면 하품을 시작하는 데부터입니다.

const SHOULDER := 70.0   # 들이받는 몸의 반지름
const STEP := 12.0       # 달려갈 길을 이만큼씩 살핍니다
const HOLD := 0.3        # 조금 일찍 누른 것도 이만큼은 받아 둡니다
const TIMBER := 0.45     # 마른 나무가 넘어가는 시간
const TUCK := [48.0, 430.0]      # 짐에 바짝 붙은 주인공을 짐의 뒤로 밀어 넣는 거리와 빠르기
const CLEAR := 34.0      # 곰의 몸에서 짐까지. fellow_priest.gd 의 _guard 와 같은 값입니다
const WHITE := 3.2       # 숨에 맞은 사람이 눈을 뒤집어쓰고 있는 시간. 구르면 바로 털립니다
const RUN_TO := 420.0    # 하품을 보고 걸어가 숨을 수 있는 거리
const UPWIND := [2.0, 0.6]      # 입에서 멀어지는 길은 들숨에 끌리는 만큼 더 먼 것으로 칩니다: 주인공, 동료
const GOLD := Color("ffd65a")
## 싸우는 동안의 말(대본의 7장). 글자를 바꾸지 않습니다.
const SAY := {
	"call": [["hero", "토비 님, 이쪽이요!"], ["hero", "이쪽이야! 여기!"]],
	"come": [["priest", "모루 님! 지금 갑니다!"], ["priest", "저는 맛이 없습니다!"], ["priest", "빈 단지입니다! 비었다고요!"]],
	"chased": ["빈 단지입니다! 비었다고요!", "저는 맛이 없습니다!"],
	"dazed": [["reed", "안마다, 안마!"], ["hero", "착하지, 자자!"]],
	"yawn": [["reed", "하품했다! 졸린 거야!"], ["priest", "저를 삼키려던 게 아니고요?!"]],
	"fit": [["hero", "왜 저래?!"], ["reed", "잠투정이야. 다 왔어!"], ["priest", "이게 투정입니까?!"]],
	"half": ["reed", "눈꺼풀 내려온다!"],
	"more": ["reed", "조금만 더 뛰게 해!"],
}
## 꾸벅 졸 때의 말. 대본에 없어 지은 것입니다.
const HUSH := {"nod": ["reed", "곧 존다! 두 번만 토닥여!"], "woke": ["hero", "앗, 깼다!"]}
## 곰이 처음 불을 쬐러 갈 때의 말. 이것도 지은 것입니다.
const COZY := ["priest", "불을 쬐십니다! 저 말고 불이요!"]
const VEER := [0.5, 0.85]       # 트인 데에서 제풀에 꺾을 때, 온 길에서 벌어지는 각도(라디안)
const SPLAY := [0.45, 1.9]      # 튕길 때 온 길에서 벌어지는 각도의 범위. 너무 좁으면 온 길을 그대로 되짚고, 너무 넓으면 튕긴 것으로 보이지 않습니다

var world: Fight
## 들이받을 것들: at 자리, looks 차례로 바뀌는 모습, now 지금의 모습, radius 지금 막는 반지름, tree 마른 나무인지, lean 넘어가는 쪽과 지난 시간.
var blocks: Array[Dictionary] = []
## 다시 부르기까지 남은 시간.
var wait := 0.0
var _den := {}
var _middle := Vector2.ZERO      # 들이받을 것들의 한가운데. 구르는 곰이 여기서 멀어지지 않게 꺾습니다
var _want := 0.0
var _since := -1.0       # 부른 뒤의 시간. 부르지 않았으면 음수
var _came := false       # 토비가 등 뒤에 닿았는지
var _calls := 0
var _rams := 0           # 이번 싸움에서 들이받게 한 횟수
var _idle := 0.0         # 마지막으로 들이받은 뒤의 시간
var _told := {}          # 이미 한 말
var _slept := -1.0       # 곰이 잠든 뒤의 시간
var _padded := false     # 하품하는 동안 토비의 짐을 불러 보았는지
var pinned := false      # 짐 뒤의 주인공이 벽에 막혀 더 물러날 데가 없는지. 그동안에는 토비도 바람에 밀리지 않습니다(gale.gd). 밀리면 주인공을 지나쳐 가서, 짐 뒤에 있던 사람이 숨에 맞습니다
var _snowy := {}         # 숨에 맞아 눈을 뒤집어쓴 사람 → 털기까지 남은 시간
var _lees := {}          # 하품하는 동안 바위의 뒤에 자리를 맡은 동료 → [바위, 자리의 번호, 맵의 자리]. 바위 하나에 셋이 나눠 섭니다


# --- 준비 ---

static func asked() -> bool:
	return "--romp" in OS.get_cmdline_user_args()


## 이 맵의 곰의 표. 없으면 {} 입니다. 해 보기로 연 맵에서는 이야기와 누운 곰(언덕)을 걷어 내고 곰과의 싸움 하나만 남깁니다.
static func table(data: Dictionary) -> Dictionary:
	if asked() and data.has("bear"):
		for key: String in ["town", "camps"]:
			data.erase(key)
		var den: Dictionary = data.bear
		data.props = data.props.filter(func(row: Array) -> bool: return row[0] != "hill")
		data.exits = []
		data.fights = [{"enemies": [["bear", den.home[0], den.home[1]]], "retry": den.retry, "sheathed": true, "music": data.fights[-1].music}]      # tools/art/blizzard_pass_fight.py 와 같고, 기다릴 장면만 없습니다
		data.start = den.retry
		data.face = [0, -1]
	return data.get("bear", {})


func setup(den: Dictionary) -> void:
	_den = den
	if den.is_empty():
		return
	if asked():      # 여기까지 온 사람이 이미 아는 안내는 빼고, 토비를 부르는 안내만 보입니다
		for card: String in Coach.CARDS:
			world.coach.done[card] = true
		for card: String in ["lure", "yawn"]:
			world.coach.done.erase(card)
	for row: Array in den.rocks + den.trees:
		var looks: Array[Prop] = []
		for tail: String in ["", "_1", "_2"]:
			if not ResourceLoader.exists(Prop.DIR % (row[2] + tail + ".png")):
				break
			var prop := Prop.new()
			prop.setup(row[2] + tail, Vector2(row[0], row[1]), false)
			world.people_layer().add_child(prop)
			prop.set_broken(true)
			looks.append(prop)
		blocks.append({"at": Vector2(row[0], row[1]), "looks": looks, "now": -1, "radius": 0.0, "tree": row in den.trees, "lean": Vector2.ZERO})
		if not blocks[-1].tree:      # 무너지며 흩어질 조각은 쪼개는 데 오래 걸려 미리 만들어 둡니다
			var last := looks[looks.size() - 2]
			Shards.pieces(last.kind, last.picture())
		_middle += Vector2(row[0], row[1]) / (den.rocks.size() + den.trees.size())
	reset()


## 싸움을 처음부터 다시 합니다. 무너진 바위와 쓰러진 나무도 도로 섭니다.
func reset() -> void:
	for block in blocks:
		_wear(block, 0)
	wait = 0.0
	_want = 0.0
	_since = -1.0
	_came = false
	_calls = 0
	_rams = 0
	_idle = 0.0
	_told.clear()
	_lees.clear()
	_slept = -1.0
	world.gale.hush()
	for who: Node2D in _snowy:
		world.coat.shake(who)
	_snowy.clear()


## 쓰러져 다시 할 때 두 사람이 설 자리.
func line_up() -> void:
	for id: String in ["reed", "priest"]:
		var mate := world.party.mate_of(id)
		if _den.has(id) and mate != null:
			mate.place(world.settle(Vector2(_den[id][0], _den[id][1])), Vector2.UP)
			mate.following = true


## block 을 n 째 모습으로 바꿉니다. 지금의 모습 하나만 맵의 물건이 되어 길을 막습니다.
func _wear(block: Dictionary, n: int) -> void:
	if block.now == n and block.lean == Vector2.ZERO:
		return
	if block.now >= 0:
		world.props.erase(block.looks[block.now])
	for prop: Prop in block.looks:
		prop.set_broken(true)
		prop.tilt(0.0)
	block.now = n
	block.lean = Vector2.ZERO
	var prop: Prop = block.looks[n]
	prop.set_broken(false)
	block.radius = prop.radius
	world.props.append(prop)
	world._patched = false
	world.refit()


# --- 구르는 길 ---

## 곰이 from 에서 way(화면의 방향, 길이는 바닥의 1)로 wish 만큼 데굴데굴 굴러갈 길. 벽이나 바위에 부딪히면 튕기고, 트인 데에서는 제풀에 꺾어 한 번 더 구릅니다.
## 토막마다 from 시작하는 자리, way, far 갈 거리, block 그 끝에서 부딪힐 바위나 나무({} 이면 없음), wall 벽에 부딪히는지.
func tumble(from: Vector2, way: Vector2, wish: float) -> Array[Dictionary]:
	var now: Dictionary = Rules.BEAR_MOVES.roll
	var one := _trundle(from, way, clampf(wish, now.far[0], now.far[1]))
	var spring := clampf(float(one.far) * float(now.spring), now.back[0], now.back[1])
	var at: Vector2 = one.from + way * float(one.far)
	var back := -Rules.ground(way).normalized()
	var turn := _rebound(one)
	if one.block.is_empty() and not one.wall:
		var off := func(x: float) -> float: return Rules.span(at + Rules.screen(back.rotated(x)) * spring - _middle)
		turn = -turn if off.call(-turn) < off.call(turn) else turn
	var best := {}
	for x: float in [turn, -turn, turn * 1.5, turn * 0.6, -turn * 1.5]:      # 꺾자마자 막히는 쪽이면 다른 쪽으로 꺾습니다
		var two := _trundle(at, Rules.screen(back.rotated(x)), spring)
		if best.is_empty() or two.far > best.far:
			best = two
		if best.far > 420.0:
			break
	return [one, best]


## 한 토막. 벽은 걸을 수 없는 데(벼랑)입니다.
func _trundle(from: Vector2, way: Vector2, wish: float) -> Dictionary:
	var body: float = Rules.BEAR_MOVES.roll.body
	var leg := {"from": from, "way": way, "far": wish, "block": {}, "wall": false}
	var ahead := Rules.ground(way)
	var d := 0.0
	while d < wish:
		var at := from + way * d
		for block in blocks:
			if stands(block) and (block.at - at).dot(way) > 0.0 and block.looks[block.now].push_out(at, body) != at:
				leg.far = d
				leg.block = block
				return leg
		if d > 40.0:
			for side: float in [0.0, 0.8, -0.8]:
				if not world.open_line(at, at + Rules.screen(ahead.rotated(side)) * body):
					leg.far = d
					leg.wall = true
					return leg
		d += STEP
	return leg


## 토막의 끝에서 튕겨 나갈 쪽이 온 길에서 벌어지는 각도. 벽과 바위에서는 거울처럼 튕깁니다.
func _rebound(leg: Dictionary) -> float:
	var go := Rules.ground(leg.way).normalized()
	var at: Vector2 = leg.from + leg.way * float(leg.far)
	var off := Vector2.ZERO      # 부딪힌 것에서 멀어지는 쪽
	if not leg.block.is_empty():
		off = Rules.ground(at - leg.block.at)
	elif leg.wall:
		for i in 24:
			var out := Vector2.from_angle(TAU * i / 24.0)
			if not world.open_line(at, at + Rules.screen(out) * (float(Rules.BEAR_MOVES.roll.body) + 40.0)):
				off -= out
	var side := 1.0 if randf() < 0.5 else -1.0
	if off.length() < 0.01:
		return randf_range(VEER[0], VEER[1]) * side
	off = off.normalized()
	var turn := (-go).angle_to(go - 2.0 * go.dot(off) * off)
	return clampf(absf(turn), SPLAY[0], SPLAY[1]) * (signf(turn) if absf(turn) > 0.05 else side)


# --- 묻기 ---

## 깨어 있는 곰. 없으면 null.
func bear() -> Bear:
	for foe in world.foes:
		if foe is Bear and foe.alive() and foe.awake and not foe.away:
			return foe
	return null


func toby() -> FellowPriest:
	return world.party.mate_of("priest") as FellowPriest


## 지금 곰과 싸우는 중이라 E 로 토비를 부르는지(화면의 E 칸, 카메라, 안내).
func on() -> bool:
	return not blocks.is_empty() and world.fighting and bear() != null and toby() != null


## 지금 부르면 오는지. 주저앉았거나, 곰이 머리를 흔들거나 잠투정하는 동안에는 부르지 않습니다. 하품하는 동안에는 짐을 돌리고 막아 줄 수 있는지입니다.
func ready() -> bool:
	if not on():
		return false
	if gusty():
		return world.party.pack_full() >= 1.0 and toby().can_brace()
	return wait <= 0.0 and toby().standing() and bear().state != "reel" and not bear().fussing()


## 다시 부를 수 있을 때까지 찬 정도 0~1.
func full() -> float:
	return world.party.pack_full() if gusty() else 1.0 - clampf(wait / float(Rules.ROMP.again), 0.0, 1.0)


## 곰이 하품하는 중인지.
func gusty() -> bool:
	if blocks.is_empty():
		return false
	var it := bear()
	return it != null and it.yawning()


## 곰이 꾸벅 조는 중인지. 그동안 동료는 손을 멈추고 숨을 죽입니다. 토닥이는 것은 모루의 몫입니다.
func hushed() -> bool:
	if blocks.is_empty():
		return false
	var it := bear()
	return it != null and it.state == "nod"


## from 에 선 곰이 쬐러 갈 만한 불. 바닥에 남아 타고 있고, 사이에 바위나 벼랑이 없는 것입니다. 없으면 Vector2.INF 입니다.
func campfire(from: Vector2) -> Vector2:
	var at := world.flames.lasting(from, float(Rules.BEAR_MOVES.warm.scent), 1.2)
	return at if at != Vector2.INF and between(from, at, 20.0).is_empty() and world.open_line(from, at) else Vector2.INF


## 곰이 불려 가는 토비를 보고 있어야 하는지.
func calling() -> bool:
	return _since >= 0.0


## 토비가 주인공의 등 뒤에 닿았는지.
func there() -> bool:
	return _came


## 들이받을 수 있는 것인지(아직 마지막 모습이 아님).
func stands(block: Dictionary) -> bool:
	return block.now < block.looks.size() - 1 and block.lean == Vector2.ZERO


## from 에서 way(화면의 방향, 길이는 바닥의 1)로 wish 만큼 달려들면 실제로 갈 거리와, 그 끝에서 들이받을 것. 들이받지 않으면 {} 입니다.
func forecast(from: Vector2, way: Vector2, wish: float) -> Array:
	var d := 0.0
	while d < wish:
		var at := from + way * d
		for block in blocks:
			if stands(block) and (block.at - at).dot(way) > 0.0 and block.looks[block.now].push_out(at, SHOULDER) != at:
				return [d, block]
		if d > 40.0 and not world.open_line(at, at + way * 30.0):
			return [d, {}]
		d += STEP
	return [wish, {}]


## from 에서 to 로 곧장 가는 길을 막는 것 가운데 가까운 것. more 는 바위에서 그만큼 더 떨어져야 한다는 뜻입니다. 없으면 {}.
func between(from: Vector2, to: Vector2, more: float) -> Dictionary:
	var best := {}
	var least := INF
	for block in blocks:
		if block.radius < 45.0:      # 무너진 바위와 쓰러진 나무는 밟고 넘어갑니다
			continue
		var a := Vector2(from.x - block.at.x, (from.y - block.at.y) / Prop.FLAT)
		var b := Vector2(to.x - block.at.x, (to.y - block.at.y) / Prop.FLAT)
		var near := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b)
		if near.length() < float(block.radius) + more and near.distance_to(a) < least:
			least = near.distance_to(a)
			best = block
	return best


## 곰(from)과 주인공 사이에 바위가 있어 달려들 수 없는지. 바위를 바짝 등지고 선 것은 막힌 것으로 치지 않습니다.
func screened(from: Vector2) -> bool:
	var at := world.hero.position
	var d := from.distance_to(at)
	return d > 90.0 and not between(from, at.lerp(from, 70.0 / d), 20.0).is_empty()


# --- 부르기 ---

## 부르는 키를 눌렀습니다.
func press() -> void:
	_want = HOLD


## 부름을 거둡니다. 토비가 오다가 맞았거나, 너무 오래 걸렸거나, 싸움이 끝났습니다.
func hush() -> void:
	_since = -1.0
	_came = false


func step(dt: float) -> void:
	if blocks.is_empty():
		return
	pinned = false
	for block in blocks:
		if block.lean != Vector2.ZERO:
			_topple(block, dt)
	_melt(dt)
	if _slept >= 0.0:
		_slept += dt
		if asked() and _slept > 2.0 and Input.is_action_just_pressed("attack"):
			world.restart()
		return
	var it := bear()
	if it == null or not world.fighting:
		hush()
		return
	wait = maxf(0.0, wait - dt)
	_idle += dt
	_chatter(it)
	_want -= dt
	if it.yawning():
		_mind_gust(it, dt)
		return
	_lees.clear()
	if _want > 0.0 and ready() and world.hero.alive() and toby().come_lure():
		_call()
	if not calling():
		return
	_since += dt
	_came = _came or toby().beside()
	if toby().mode != "lure" or not world.hero.alive() or (_since > float(Rules.ROMP.call) and not _came):
		hush()


func _call() -> void:
	_want = 0.0
	wait = Rules.ROMP.again
	_since = 0.0
	_came = false
	world.hud.pressed("skill_2")
	world.coach.did("lure")
	_speak(SAY.call[mini(_calls, 1) if _calls < 2 else _calls % 2])
	_speak(SAY.come[_calls % SAY.come.size()], 0.75)
	_calls += 1


## 곰이 달려들 줄이 굳었습니다. 토비가 way 의 옆으로 몸을 던집니다. 주인공이 비키는 쪽의 반대이고, 그쪽이 막혀 있으면 트인 쪽입니다.
func spring_aside(way: Vector2) -> void:
	var mate := toby()
	hush()
	if mate == null or mate.mode != "lure":
		return
	var across := Rules.ground(way).normalized().orthogonal()
	var going := across.dot(Rules.ground(world.hero.facing)) + across.dot(Rules.ground(world.hero.position - mate.position)) * 0.01
	var side := Rules.screen(across) * (-1.0 if going > 0.0 else 1.0)
	var far: float = Rules.ROMP.dive
	if world.walk_way(mate.position, side, far) < far and world.walk_way(mate.position, -side, far) > world.walk_way(mate.position, side, far):
		side = -side
	mate.spring(side)


# --- 하품 ---

## 하품하는 동안의 E 와 짐. 토비는 숨이 오는 쪽을 보고 달려와, 곰과 주인공 사이로 비집고 들어갑니다.
func _mind_gust(it: Bear, dt: float) -> void:
	hush()
	var hero := world.hero
	var mate := toby()
	var against := _upwind(it)
	if _want > 0.0 and ready() and hero.alive() and world.party.brace(against):
		_want = 0.0
		_padded = true
		world.hud.pressed("skill_2")
		world.coach.did("yawn")
	if mate == null:
		return
	if mate.mode == "rush":
		mate.turn_pack(against)
	elif mate.bracing() and hero.alive() and hero.state != "roll":      # 곰에 바짝 붙어 있던 주인공은 짐의 앞에 서 있게 됩니다. 뒤로 밀어 넣습니다
		var way := Rules.ground(mate.position - it.mouth()).normalized()
		var off := Rules.ground(hero.position - mate.position)
		var ahead := off.dot(way)
		if ahead < float(TUCK[0]) and absf(off.cross(way)) < 76.0 and off.length() < 110.0:
			var push := minf(float(TUCK[0]) - ahead, float(TUCK[1]) * dt)
			var was := hero.position
			hero.position = world.settle(was + Rules.screen(way * push))
			pinned = Rules.ground(hero.position - was).dot(way) < push * 0.5


## 짐을 댈 쪽(화면의 방향. 바람이 오는 쪽). 여느 때는 입이 있는 쪽입니다.
## 곰에 바짝 붙어 있으면 짐은 곰의 몸 둘레에 섭니다(FellowPriest._guard). 그때도 입에서 재면, 곰이 아직 돌아앉는 동안에는 주인공이 없는 쪽에 섭니다. 바위와 곰의 틈 건너편이면 걸어 들어갈 수도 없어서, 곰의 한가운데에서 잽니다.
func _upwind(it: Bear) -> Vector2:
	var hugs := Rules.span(world.hero.position - it.position) < it.radius + CLEAR + float(Rules.BRACE.ahead)
	return (it.position if hugs else it.mouth()) - world.hero.position


## 곰이 숨을 다 내쉬었습니다(Bear). 토비는 짐을 거둡니다.
func breathed() -> void:
	var mate := toby()
	if mate != null:
		mate.drop_pack()
	if not _padded and _snowy.has(world.hero):      # 안내를 읽는 사이에 맞았으면 다음 하품에 한 번 더 알려 줍니다
		_padded = true
		world.coach.done.erase("yawn")
	var reed := world.party.mate_of("reed")
	if not _told.has("yawn") and reed != null and reed.standing() and mate != null and mate.standing():
		_told.yawn = true
		_speak(SAY.yawn[0])
		_speak(SAY.yawn[1], 1.5)


## who 가 숨에 맞아 눈을 뒤집어썼습니다.
func snowed(who: Node2D) -> void:
	_snowy[who] = WHITE
	for i in 4:
		world.coat.lay(who, 1.0 / 6.0)


func _melt(dt: float) -> void:
	for who: Node2D in _snowy.keys():
		_snowy[who] -= dt
		if _snowy[who] <= 0.0 or who.get("state") == "roll":
			_snowy.erase(who)
			world.coat.shake(who)


## 지금 하품해도 주인공에게 피할 길이 있는지: 토비가 막아 주러 올 수 있거나, 걸어가 숨을 데가 있습니다.
func can_hide() -> bool:
	var it := bear()
	world.gale.source = it.mouth(world.hero.position - it.position)      # 바위의 그늘은 입이 있을 자리에서 셈합니다
	var mate := toby()
	if mate != null and world.party.pack_full() >= 1.0 and mate.can_brace() and Rules.span(mate.position - world.hero.position) < 760.0:
		return true
	return haven(world.hero)[1] < RUN_TO


## who 가 at 까지 가는 품(바닥의 px).
func _trip(who: Node2D, at: Vector2) -> float:
	var off := Rules.ground(at - who.position)
	var away := Rules.ground(who.position - world.gale.source).normalized()
	return (off.length() + maxf(off.dot(away), 0.0) * float(UPWIND[0 if who == world.hero else 1])) * (1.0 if world.free_line(who.position, at) else 1.5)


## who 가 하품을 피해 갈 자리와 거기까지의 품: 짐의 뒤, 바위의 뒤, 곰의 옆구리 너머 가운데 가장 쉬운 곳. 없으면 [INF, INF] 입니다. 동료와 시험의 봇이 씁니다.
func haven(who: Node2D) -> Array:
	var it := bear()
	if it == null:
		return [Vector2.INF, INF]
	var hero := world.hero
	var mate := toby()
	var best := [Vector2.INF, INF]
	if mate != null and who != mate and mate.mode in ["rush", "brace"]:      # 달려오는 중이면 주인공의 앞에 설 것이라 그 뒤로 갑니다
		var back := Rules.ground((mate.position if mate.bracing() else hero.position) - world.gale.source).normalized()      # 짐의 그늘은 입에서 토비 쪽으로 뻗습니다
		var side := 0.0 if who == hero else 44.0 * (1.0 if Rules.ground(who.position - hero.position).cross(back) < 0.0 else -1.0)
		var pack := mate.position if mate.bracing() else hero.position - Rules.screen(back) * float(Rules.BRACE.ahead)
		var at := world.settle(pack + Rules.screen(back * (float(Rules.BRACE.ahead) + absf(side) * 0.6) + Vector2(-back.y, back.x) * side))
		best = [at, _trip(who, at) - 60.0]
		if who == hero:
			return best
	var mine: Array = _lees.get(who, [])
	_lees.erase(who)
	var took := []
	for rock in world.gale.rocks():
		if rock.broken or Rules.span(rock.position - who.position) - 2.0 * rock.radius > float(best[1]):
			continue
		var lee := world.gale.lee_of(rock)
		var across := Vector2(-lee.way.y, lee.way.x)
		for i in Gale.SLOTS.size():
			var slot := Gale.SLOTS[i]
			var at := world.settle(rock.position + Rules.screen(lee.way * (rock.radius + 26.0 + slot.x) + across * slot.y), true)
			var same: bool = not mine.is_empty() and mine[0] == rock and mine[1] == i      # 이미 맡은 자리에서는 좀처럼 옮기지 않습니다
			if Rules.span(at - who.position) - 60.0 > float(best[1]) or _taken(who, at) or world.gale.shelter(at) < 0.95:
				continue
			var far := _trip(who, at) - (60.0 if same else 0.0)
			if far < float(best[1]):
				best = [at, far]
				took = [rock, i, at]
	if who != hero or (best[1] > RUN_TO and (it.locked or it.state == "strike")):      # 곰은 모루를 보고 돌므로, 모루는 줄이 굳은 뒤에야 옆으로 빠져나갈 수 있습니다
		var off := Rules.ground(who.position - it.position)
		var face := Rules.ground(it.aimed()).angle()
		var turn := wrapf(off.angle() - face, -PI, PI)
		var left := deg_to_rad(float(Rules.BEAR_MOVES.yawn.arc)) * 0.5 + 0.28 - absf(turn)
		var r := clampf(off.length(), it.radius + 52.0, 420.0)
		if r * left + absf(off.length() - r) < best[1]:      # 곰의 둘레를 따라 조금씩 돌아갑니다
			best = [world.settle(it.position + Rules.screen(Vector2.from_angle(face + turn + (1.0 if turn >= 0.0 else -1.0) * minf(left, 0.45)) * r)), r * left + absf(off.length() - r)]
			took = []
	if who != hero and not took.is_empty():
		_lees[who] = took
	return best


## 바위 뒤의 at 에 이미 다른 사람이 있는지. 주인공은 어디에나 설 수 있고, 동료가 비켜섭니다.
func _taken(who: Node2D, at: Vector2) -> bool:
	if who == world.hero:
		return false
	return Rules.span(world.hero.position - at) < 50.0 or _lees.keys().any(func(other: Node2D) -> bool: return other != who and Rules.span((_lees[other][2] as Vector2) - at) < 46.0)


# --- 들이받기 ---

## 곰이 다 달렸습니다. led 는 토비를 불러 몬 것인지, block 은 들이받은 것({} 이면 없음)입니다.
func ran(led: bool, block: Dictionary) -> void:
	if block.is_empty():
		return
	_rams += 1
	_idle = 0.0
	var it := bear()
	var way := it.facing
	var prop: Prop = block.looks[block.now]
	var top := prop.foot().y
	world.quake(it.position + way * 90.0, 17.0)
	world.freeze(0.11)
	for i in 5:      # 얹혀 있던 눈이 쏟아집니다
		world.splash(block.at + Vector2(randf_range(-0.6, 0.6) * minf(block.radius, 90.0), -top * randf_range(0.7, 1.0)), Vector2.DOWN, 9, 0.55, SnowArt.BURST)
	Sound.play("bear_bonk", 3.0, 0.04)
	Sound.play("snow_hit_big", -6.0, 0.06)
	if block.tree:
		block.lean = Vector2(signf(way.x) if absf(way.x) > 0.1 else (1.0 if randf() < 0.5 else -1.0), 0.001)
		Sound.play("tree_fall", -5.0, 0.0, 1.4 - TIMBER)
	else:
		world.chips(block.at + Vector2(0, -top * 0.4), 20, 1.25, way)
		Sound.play("stone_crack", 0.0 if block.now == block.looks.size() - 2 else -4.0, 0.05)
		if block.now == block.looks.size() - 2:
			world._effects.shatter(prop, way, world)
			world.dust(block.at, 24)
		_wear(block, block.now + 1)
	if led:
		_speak(SAY.dazed[(_rams - 1) % SAY.dazed.size()], 0.5)


## 마른 나무가 넘어가다가, 다 넘어가면 누운 모습으로 바뀝니다. lean 은 [쪽, 지난 시간] 입니다.
func _topple(block: Dictionary, dt: float) -> void:
	block.lean.y += dt
	var x := clampf(block.lean.y / TIMBER, 0.0, 1.0)
	block.looks[block.now].tilt(float(block.lean.x) * x * x * PI * 0.47)
	if x < 1.0:
		return
	_wear(block, block.now + 1)
	world.quake(block.at + Vector2(float(block.lean.x) * 120.0, 0), 10.0)
	for i in 8:
		world.splash(block.at + Vector2(randf_range(-170.0, 170.0), randf_range(-10.0, 20.0)), Vector2.UP, 5, 0.7, SnowArt.BURST)


## 잠투정이 처음 시작됐습니다(Bear).
func fussed() -> void:
	if _told.has("fit"):
		return
	_told.fit = true
	for i in SAY.fit.size():
		_speak(SAY.fit[i], 0.25 + 1.5 * i)


## 잠투정이 잦아들어 곧 꾸벅 졸 참입니다(Bear). 조는 시간이 짧아, 졸기 전에 리드가 미리 일러 줍니다. 한 번 토닥여 본 사람에게는 더 말하지 않습니다.
func drowsing() -> void:
	if not _told.has("pat") and int(_told.get("nod", 0)) < 3:
		_told.nod = int(_told.get("nod", 0)) + 1
		_speak(HUSH.nod)


## 꾸벅 졸기 시작했습니다. 말풍선이 조는 얼굴과 그 옆의 표시를 가리지 않게 거둡니다.
func nodded() -> void:
	world.speech.cut(HUSH.nod[1])


## 조는 곰을 모루가 토닥였습니다.
func patted() -> void:
	_told.pat = true


## 곰이 불 앞에 앉았습니다(Bear).
func basked() -> void:
	if not _told.has("warm"):
		_told.warm = true
		_speak(COZY, 0.1)


## 너무 토닥여 깨웠습니다.
func woke() -> void:
	if not _told.has("woke"):
		_told.woke = true
		_speak(HUSH.woke, 0.1)


## 곰이 잠들었습니다(Bear.fall).
func lulled() -> void:
	hush()
	_slept = 0.0


# --- 말 ---

## line 은 [누가, 말] 입니다.
func _speak(line: Array, after := 0.0) -> void:
	var who: Node2D = world.hero if line[0] == "hero" else world.party.mate_of(line[0])
	if who != null and (line[0] == "hero" or (who as Fellow).standing()):
		world.speech.say(who, line[1], after, 1.4)


func _chatter(it: Bear) -> void:
	if not _told.has("half") and it.hp < float(it.rules.hp) * 0.45 and it.state == "reel":
		_told.half = true
		_speak(SAY.half, 1.6)
	elif not _told.has("more") and _idle > 24.0 and world.coach.done.has("lure"):
		_told.more = true
		_speak(SAY.more)


# --- 바닥 ---

## 부른 동안 곰이 달려들 길: 곰에서 주인공을 지나 그 너머까지 흐르는 금빛 점선. 붉은 예고와 달리 아직 위험하지 않습니다.
## 땅을 치려고 벼르는 동안에는, 눈의 고리가 어디까지 퍼질지를 붉은 점선으로 미리 보입니다.
func paint(floor_: Node2D) -> void:
	if blocks.is_empty():
		return
	var it := bear()
	if it == null:
		return
	if it.move == "slam" and (it.state == "warn" or it.ringing()):
		var far: float = Rules.BEAR_MOVES.slam.wave
		for layer: Array in [[Color(0.20, 0.02, 0.03, 0.5), 7.0], [Color(1.0, 0.45, 0.3, 0.75), 3.0]]:
			for i in 28:
				var from := Rules.screen(Vector2.from_angle(TAU * i / 28.0)) * far
				var to := Rules.screen(Vector2.from_angle(TAU * (i + 0.55) / 28.0)) * far
				floor_.draw_line(it.ring_from() + from, it.ring_from() + to, layer[0], layer[1])
	if it.move == "roll" and it.state in ["warn", "strike"]:      # 멈출 자리. 거기서 좁니다
		_landing(floor_, it.stop_at(), it.radius + 26.0)
	if calling() and it.state == "heed" and not screened(it.position):
		var to := Rules.ground(world.hero.position - it.position)
		var way := Rules.screen(to.normalized())
		var found := forecast(it.position, way, clampf(to.length() + float(Rules.BEAR_MOVES.charge.lure), 300.0, Rules.BEAR_MOVES.charge.far))
		var from := it.radius + 10.0 + fmod(world.clock * 190.0, 52.0)
		var far: float = found[0] + SHOULDER
		while from < far - 8.0:
			var a := it.position + way * from
			var b := it.position + way * minf(from + 30.0, far)
			floor_.draw_line(a, b, Color(0.16, 0.09, 0.03, 0.55), 11.0)
			floor_.draw_line(a, b, Color(GOLD, 0.9), 5.0)
			from += 52.0
		if not found[1].is_empty():
			_ring(floor_, found[1])
	elif (it.lured or it.again) and not it.hits.is_empty() and it.state in ["warn", "strike"]:
		_ring(floor_, it.hits)


## 구르던 곰이 멈출 자리에 뜨는, 도는 금빛 점선의 고리.
func _landing(floor_: Node2D, at: Vector2, wide: float) -> void:
	for layer: Array in [[Color(0.16, 0.09, 0.03, 0.6), 10.0], [Color(GOLD, 0.9), 5.0]]:
		for i in 12:
			var points := PackedVector2Array()
			for k in 5:
				points.append(at + Rules.screen(Vector2.from_angle(TAU * (i + k * 0.14) / 12.0 + world.clock * 0.7)) * wide)
			floor_.draw_polyline(points, layer[0], layer[1])


## 들이받을 것의 밑동에 뜨는 금빛 고리.
func _ring(floor_: Node2D, block: Dictionary) -> void:
	var beat := 0.5 + 0.5 * sin(world.clock * 12.0)
	var points := PackedVector2Array()
	for i in 41:
		var out := Vector2.from_angle(TAU * i / 40.0)
		points.append(block.at + Vector2(out.x, out.y * Prop.FLAT) * (float(block.radius) + 20.0 + 5.0 * beat))
	floor_.draw_colored_polygon(points.slice(0, 40), Color(GOLD, 0.14 + 0.08 * beat))
	floor_.draw_polyline(points, Color(0.16, 0.09, 0.03, 0.7), 10.0)
	floor_.draw_polyline(points, Color(GOLD, 0.75 + 0.25 * beat), 5.0)
