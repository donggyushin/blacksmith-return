class_name Spider
extends Beast
## 붉은 숲의 거미(Rules.SPIDER, SPIDER_MOVES). 문짝만 한 몸으로 빠르게 기어 다닙니다. 둘째 날의 마지막 싸움입니다.
## 공격은 넷입니다: stab 앞다리로 잇달아 찍기(사이가 고르지 않음), spit 거미줄 뿜기(맞으면 묶임. world/webs.gd), pounce 한 줄로 기어 덮치기(묶였거나 떨어져 있는 사람), drop 실에 매달렸다가 떨어지기.
## scuttle 은 다치게 하지 않고 뒤로 돌아가는 것이고, 지나간 자리에 거미줄이 깔립니다.
## 크게 벨 틈(gap)은 넷이고 한 사람의 몫이 하나씩입니다: 마지막 찍기를 피하면 다리가 땅에 박히고, 등의 마른 잎에 불이 붙으면 날뛰고(주인공), 불려 온 리드가 앞다리를 치면 주저앉고(reel),
## 매달려 있는 동안 에일라의 화살에 sturdy 만큼 다치면 떨어져 뒤집힙니다(flip. 칼이 가장 깊이 들어감). 묶은 사람을 덮치러 갔는데 누가 그새 풀어 주었으면, 제 거미줄에 엉켜 고꾸라집니다(tangle).
## 고치의 실은 거미의 실과 이어져 있습니다(grove.gd 가 알려 줌). 땅에 있는 동안 고치를 베면 실이 울려 그 사람에게 바로 달려오고(feel), 고치가 열릴 때 가까이 있으면 튕긴 실에 다리가 감기고, 매달려 있으면 떨어집니다(lash).
## 체력이 절반이 되면 몸을 세우고 울어(roar) 새끼들(spiderling.gd)을 부르고, 안개가 짙어지고 눈과 몸이 붉어집니다. 그 뒤로는 더 여러 번 찍고, 세 갈래로 뿜고, 세 번 잇달아 떨어집니다.
## 눈이 좋아서, 틈이 아닐 때 대검을 크게 치켜들면 옆으로 돌아 피합니다(wary). 대검은 틈에 넣고, 빠른 칼은 아무 때나 들어갑니다.
## 제 숲을 멀리 떠나지 않습니다(rules 의 roam). 밖으로 달아난 사람에게는 위에서 떨어지고, 실을 타고 숲으로 돌아갑니다.
## 상태: idle 걸으며 고름, warn 벼름, strike 침, hold 찍는 묶음의 사이, rest 친 뒤, scuttle 옆으로 돎, climb 실을 타고 오름, hang 매달려 따라감, tumble 화살에 떨어짐, flip 뒤집힘, right 도로 일어섬, reel 휘청임, roar 욺, dead 쓰러짐.
## 그림은 assets/characters/spider/<동작>.png(절반 크기로 그려 두 배로 키움)이고, 발의 자리(FOOT. 256 칸으로 넓혔을 때의 자리)는 여덟 발의 한가운데입니다.

const ZOOM := 2.0
const FOOT := Vector2(128, 148)
## 동작마다 쓸 장 [처음, 장 수].
const ACTS := {
	"stab": {"raise": [0, 3], "hit": [3, 1], "hold": [4, 2], "back": [6, 2]},
	"spit": {"raise": [0, 4], "hit": [4, 1], "back": [5, 3]},
	"rear": {"raise": [0, 3], "loop": [3, 4], "back": [7, 1]},
	"land": {"air": [0, 2], "hit": [2, 2], "back": [4, 2]},
	"flip": {"roll": [0, 2], "loop": [2, 6]},
}
const WALK_LAP := 168.0      # 걷는 그림의 한 바퀴에 가는 거리
const HANG_FPS := 6.0
const FLAIL_FPS := 9.0
const STUN_FPS := 9.0
const HOLD := 0.09           # 한 묶음을 찍고 다음 묶음을 벼르기까지. 이 사이에 다리를 뽑습니다
const TUMBLE := 0.36         # 화살에 맞아 떨어지는 시간
const RIGHT := 0.32          # 뒤집혔다가 도로 일어서는 시간
const ROAR := 1.35
const FALL := 0.11           # 쓰러지는 한 장의 시간
const FADE := [2.6, 0.8]     # 쓰러지기 시작해 사라지기 시작하기까지와 사라지는 시간
const REACHED := 64.0        # 이보다 낮게 있으면 칼이 닿습니다
const SEAT := 122.0          # 실이 붙은 꽁무니의 높이(발에서)
const BROOD := 250.0         # 새끼들이 내려오는 자리까지의 거리
const SHEER := 0.45          # 매달린 몸이 사람을 가릴 때 비치는 정도
const NAMES := {"stab": "warn", "spit": "warn", "pounce": "warn"}
const EYES := [[[93, 108], [100, 108]], [[109, 106], [115, 103]], [[117, 101]], [], [], [], [[75, 101]], [[77, 103], [83, 106]]]      # 줄(남, 남동, 동, 북동, 북, 북서, 서, 남서)마다 눈의 자리(192 칸의 px). 뒤에서는 보이지 않습니다
const RED := Color("ff4a34")
const RAGE := Color(1.34, 0.80, 0.74)      # 거세진 뒤의 몸빛
## 등의 이끼와 마른 잎에 불이 붙습니다(BodyFire 의 표와 같음). 끝의 값은 옆을 볼 때의 가로 자리입니다.
const LEAVES := [
	[[-0.20, 0.52, 0.10, 0.46, -0.20, -0.52], [0.20, 0.56, 0.11, 0.52, 0.20, -0.10], [0.0, 0.72, 0.09, 0.40, 0.0, -0.32]],
	[[-0.12, 0.40, 0.07, 0.26, -0.12, -0.42], [0.14, 0.38, 0.07, 0.28, 0.14, -0.22]],
]

var move := ""               # 지금 하는(또는 방금 한) 공격
## 다음에 할 공격. 비어 있으면 거리를 보고 고릅니다. 시험은 여기에 적어 한 공격만 시킵니다.
var next := ""
var only := ""
var angry := false           # 체력이 절반 아래로 내려가 거세졌는지
var _shown_first := 0
var _pause := 0.9
var _walked := 0.0
var _high := 0.0
var _lap := 0.0
var _spin := 1.0             # 옆으로 도는 쪽
var _warn := 0.6             # 이번에 벼르는 시간
var _rest_for := 0.6
var _beats: Array = []       # 남은 찍기의 묶음들. 하나나 둘씩입니다
var _spots: Array[Vector2] = []      # 이번 묶음에서 찍을 자리
var _n := 0                  # 그 가운데 이미 찍은 수
var _leg := 0                # 양쪽 앞다리를 번갈아 씁니다
var _lean := 1.0             # 붙은 둘째 찍기가 벌어지는 쪽
var _missed := true          # 이번 묶음이 아무도 맞히지 못했는지
var _lanes: Array[Vector2] = []      # 거미줄을 뿜을 쪽들과, 저마다 갈 수 있는 거리
var _fars: Array[float] = []
var _far := 0.0
var _ran := 0.0
var _bitten := {}
var _swept := 0.0
var _falls := 0              # 이번에 더 떨어질 횟수
var _under: Array[Node2D] = []       # 이번에 이미 그 위로 떨어진 사람들
var _again := false          # 이어서 떨어지는 중인지(둘째부터는 짧게 오르고 짧게 따라감)
var _fell := 0.0
var _flips := 0              # 지금까지 화살에 떨어진 횟수
var _panic_in := 0.0
var _wary_in := 0.0
var _eyed := false           # 지금 치켜든 대검을 이미 보았는지
var _tied: Node2D            # 방금 거미줄로 묶은 사람. 쉬지 않고 바로 덮치러 갑니다
var _trail := 0.0            # 걸으며 거미줄을 흘리기까지
var _dust := 0.0
var _home := Vector2.ZERO    # 처음 내려온 자리. 여기서 roam 넘게 떨어지면 돌아갑니다
var _homing := false         # 실에 매달려 돌아가는 중인지
var _rung: Node2D            # 고치를 베어 실을 울린 사람
var _prize: Node2D           # 묶여 있어서 덮치러 가는 사람
var _snag := Snag.new()      # 제 실에 감겼을 때 다리에 엉킨 거미줄
var _taught := false         # 이 싸움에서 동료를 묶은 적이 있는지
var _sure := false           # 이번에 뿜는 거미줄이 동료를 노리고, 아무도 못 피하는 것인지. 동료 하나를 묶을 때까지 그래서, 구하는 순간이 싸움마다 한 번은 나옵니다


## 다리에 엉킨 거미줄. 감겨 있는 동안만 보이고, 버둥거릴 때마다 흔들립니다. 그림은 바닥에 깔리는 것과 같습니다.
class Snag extends Node2D:
	const AT := [[-54.0, -16.0, 0], [50.0, -22.0, 1], [-8.0, 14.0, 2]]      # 다리의 자리(발에서)와 모양
	var t := 0.0

	func _process(dt: float) -> void:
		if visible:
			t += dt
			queue_redraw()

	func _draw() -> void:
		var side := Vector2(Webs.FLOOR.get_width() / float(Webs.LOOKS), Webs.FLOOR.get_height())
		var grown := minf(0.55 + t * 4.0, 1.0)      # 튕긴 실이 감기며 펴집니다
		for i in AT.size():
			var at := Vector2(AT[i][0], AT[i][1]) + Vector2(roundf(sin(t * 17.0 + i * 2.1)), roundf(cos(t * 21.0 + i))) * 2.0
			draw_texture_rect_region(Webs.FLOOR, Rect2(at - side * grown * 0.5, side * grown), Rect2(Vector2(side.x * float(AT[i][2]), 0), side), Color(1, 1, 1, 0.92))


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = Rules.SPIDER
	hp = rules.hp
	radius = rules.radius
	head = 142.0
	core = 58.0
	solid = true
	add_child(figure)
	figure.zoom = ZOOM
	figure.foot = FOOT
	figure.setup("spider", true)
	_snag.visible = false
	add_child(_snag)
	_home = position
	_breath = fmod(position.x * 0.011, 1.6)
	_spin = 1.0 if fmod(position.x * 0.37, 1.0) < 0.5 else -1.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only=") and Rules.SPIDER_MOVES.has(arg.trim_prefix("--only=")):
			only = arg.trim_prefix("--only=")


# --- 밖에서 묻는 것 ---

func overhead() -> bool:
	return _high > 40.0


func can_be_hit() -> bool:
	return super() and _high < REACHED and state != "tumble"


## 실에 매달려 있는지. 에일라가 먼저 노립니다.
func aloft() -> bool:
	return alive() and _high >= REACHED and state in ["climb", "hang", "warn"]


func sturdy() -> float:
	return float(rules.sturdy) + float(rules.sturdier) * _flips


func opens() -> bool:
	return super() and state not in ["flip", "tumble", "right"]


func burns() -> Array:
	return LEAVES


func soak(damage: float) -> float:
	return damage * float(rules.belly if state == "flip" else (rules.gap if gap > 0.0 else 1.0))


## 묶인 사람을 먼저 봅니다.
func taste(who: Node2D) -> float:
	return -float(rules.bound) if world.party.bound(who) else 0.0


func deed() -> String:
	return move


## 거미줄은 옆에서 날아와, 동료들이 잘 피하지 못합니다. 하나를 묶을 때까지는 아무도 못 봅니다.
func sly() -> float:
	if _sure and move == "spit":
		return 0.0
	return _now().get("sly", 1.0) if move != "" else 1.0


## 묶인 사람을 덮치려고 웅크리고 있는지. 고블린들이 이때를 노려 돌멩이를 쏩니다.
func lurks() -> bool:
	return state == "warn" and move == "pounce" and _prize != null


## 뿜은 거미줄이 who 를 묶었습니다.
func caught(who: Node2D) -> void:
	_taught = _taught or who != world.hero
	if only != "" or _tied != null and world.party.bound(_tied):
		return
	_tied = who
	if state == "rest":
		_rest_for = minf(_rest_for, t + 0.1)
	elif state == "idle":
		_settle_down()


## who 가 고치를 베어 실이 울렸습니다. 땅에 있으면 하던 것을 마치는 대로 그리로 갑니다. 제 실에 매달려 있거나 틈이 난 동안에는 모릅니다.
func feel(who: Node2D) -> void:
	if only != "" or not awake or gap > 0.0 or _falls > 0 or state not in ["idle", "warn", "strike", "hold", "rest", "scuttle"]:
		return
	_rung = who
	_call("elf", "ring", FellowElf.CRIES.ring, 60.0)
	if state == "rest":
		_rest_for = minf(_rest_for, t + 0.12)
	elif state in ["idle", "scuttle"]:
		_settle_down()


## at 의 고치가 열려 팽팽하던 실이 튕겼습니다. 매달려 있었으면 떨어져 뒤집히고, 가까이 있었으면 다리가 감겨 고꾸라집니다. 그렇게 되었으면 true.
func lash(at: Vector2) -> bool:
	if aloft():
		return shoot_down(INF, (position - at).normalized())
	if not alive() or not awake or _high > 0.0 or state in ["flip", "tumble", "right", "roar"] or Rules.span(at - position) > float(rules.lash):
		return false
	_snarl_up(rules.snare)
	return true


## 제 실에 다리가 감겨 고꾸라집니다. sec 초 동안 틈입니다.
func _snarl_up(sec: float) -> void:
	_prize = null
	_rung = null
	_beats.clear()
	_spots.clear()
	_falls = 0
	super.open_up(sec, true, Vector2.ZERO)
	_snag.t = 0.0
	_snag.visible = true
	world.quake(position, 7.0)
	world.dust(position, 10)
	world.party.webs.snap(position + Vector2(0, -40))
	_sound("spider_hurt", "brute_grunt", -3.0)
	_call("reed", "snarl", FellowReed.CRIES.snarl, 5.0)


## 동료가 한마디로 알려 줍니다. 주저앉았거나 묶여 있으면 말하지 않습니다.
func _call(id: String, key: String, lines: Array, every: float) -> void:
	var mate := world.party.mate_of(id)
	if mate != null and world.party.up(mate) and not world.party.bound(mate):
		world.party.shout(mate, key, lines, every)


func _now() -> Dictionary:
	return Rules.SPIDER_MOVES[move]


func warning() -> bool:
	return alive() and (state == "warn" or (state == "strike" and move != "spit" and (move != "stab" or _n < _spots.size())) or not _flying().is_empty())


## 뿜어서 아직 날아가고 있는 거미줄들. 그동안에도 다음 공격을 벼를 수 있습니다.
func _flying() -> Array[Webs.Ball]:
	return world.party.webs.of(self)


func ripe() -> float:
	return clampf(t / _warn, 0.0, 1.0) if state == "warn" else 1.0


func left() -> float:
	if state == "warn":
		return maxf(0.0, _warn - t) + (float(_now().fall) if move == "drop" else 0.0)
	if state == "strike" and move == "drop":
		return maxf(0.0, float(_now().fall) - t)
	if state == "strike" and move == "stab":
		return maxf(0.0, float(_now().quick) * _n - t)
	return 0.0


## 찍기는 who 를 덮는 자리의 차례까지, 거미줄과 덮치기는 날아오고 달려오는 시간까지 셉니다.
func lands(who: Node2D) -> float:
	return _comes_to(who, 0.0)


## 날아오고 달려오는 것은 앞이 먼저 닿습니다.
func nears(who: Node2D) -> float:
	return _comes_to(who, 1.0)


## who 에게 닿기까지 남은 시간. early 가 1 이면 날아오거나 달려오는 것의 앞이 닿는 때입니다. who 에게 가지 않으면 INF 입니다.
func _comes_to(who: Node2D, early: float) -> float:
	var least := INF
	for ball in _flying():
		var to := Rules.ground(who.position - ball.position)
		var along := Rules.ground(ball.way).normalized()
		if to.dot(along) > -20.0 and absf(to.cross(along)) < ball.wide * 0.5 + 24.0:
			least = minf(least, maxf(0.0, to.dot(along) - (ball.wide * 0.5 + 10.0) * early) / ball.pace)
	if state != "warn" and state != "strike":
		return least
	var now := _now()
	var d := Rules.span(who.position - position) - (float(now.wide) * 0.5 + 10.0) * early if now.has("wide") else 0.0
	match move:
		"stab":
			for i in range(_n, _spots.size()):
				if Rules.span(who.position - _spots[i]) < float(now.radius) + 14.0:
					return minf(least, left() + float(now.quick) * (i - _n))
			return minf(least, left())
		"spit":
			return minf(least, left() + maxf(0.0, d - float(now.near)) / float(now.pace)) if state == "warn" else least
		"pounce":
			return minf(least, left() + maxf(0.0, d) / float(now.pace))
	return minf(least, left())


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ball in _flying():
		out.append({"facing": ball.way, "shape": "lane", "from": ball.position, "near": 0.0, "far": ball.left + float(ball.wide) * 0.5, "wide": ball.wide})
	if state != "warn" and state != "strike":
		return out
	match move:
		"stab":
			for i in range(_n, _spots.size()):
				out.append({"facing": facing, "shape": "fan", "from": _spots[i], "reach": _now().radius, "arc": 360.0})
		"spit" when state == "warn":
			for i in _lanes.size():
				out.append({"facing": _lanes[i], "shape": "lane", "from": position, "near": _now().near, "far": _fars[i] + float(_now().wide) * 0.5, "wide": _now().wide})
		"pounce":
			out.append({"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": _far - _ran + float(_now().wide) * 0.5, "wide": _now().wide})
		"drop":
			out.append({"facing": facing, "shape": "fan", "from": position, "reach": _now().radius, "arc": 360.0})
	return out


# --- 맞기 ---

func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	_blink = 0.8 if gap > 0.0 else 0.4
	if heavy and gap > 0.0 and world.hero.held == "sword":      # 네 단을 다 이은 칼이 벌어진 마디에 깊이 박힙니다
		damage *= float(rules.finish)
		world.splash(position + Vector2(0, -core), way, 22, 1.4, Webs.WHITE)
		world.freeze(0.09)
		_call("reed", "finish", FellowReed.CRIES.finish, 60.0)
	super(damage, way, push, heavy)


func flinch(_way: Vector2, _push: float, _heavy: bool) -> void:
	pass


func fall(way: Vector2, push: float) -> void:
	super(way, push)
	_fell = _high      # 매달린 채 쓰러졌으면 떨어지고 나서 눕습니다
	world.party.webs.hush(self)
	_sound("spider_die", "brute_groan", -2.0)
	world.shake(5.0)
	if world.mist:      # 짙던 안개가 걷힙니다
		world.mist.eyes(self, [])
		world.mist.turn(-1.0, 3.0)
	for foe in world.foes.duplicate():      # 어미를 잃은 새끼들은 흩어집니다
		if foe is Spiderling:
			(foe as Spiderling).scatter()


func open_up(sec: float, stun: bool, way: Vector2) -> void:
	super(sec * float(rules.sober) if stun and sec > float(rules.panic) else sec, stun, way)
	if stun:
		_beats.clear()
		_spots.clear()
		_falls = 0
		_rung = null
		_sound("spider_hurt", "brute_grunt", -3.0)


## 등의 마른 잎에 불이 붙으면 놀라 날뜁니다. 자주 되지는 않습니다.
func catch_fire(sec: float) -> void:
	super(sec)
	if _panic_in <= 0.0 and alive() and awake and _high <= 0.0 and state not in ["flip", "tumble", "right", "reel", "roar"]:
		_panic_in = rules.panic_every
		open_up(rules.panic, true, Vector2.ZERO)


## 매달린 채 화살에 damage 만큼 다쳤습니다. 모두 sturdy 만큼 다치면 실이 끊어져 떨어집니다. 떨어뜨렸으면 true.
func shoot_down(damage: float, way: Vector2) -> bool:
	if not aloft():
		return false
	shaken += damage
	if shaken < sturdy():
		world.splash(position + Vector2(0, -core - _high), way, 8, 0.5, Webs.WHITE)
		return false
	shaken = 0.0
	_flips += 1
	locked = false
	_homing = false
	_falls = 0
	_fell = _high
	position = world.settle(position)
	enter("tumble")
	world.party.webs.snap(position + Vector2(0, -_high - SEAT))
	_sound("spider_hurt", "hornet_down", -2.0)
	return true


## 떠 있는 동안에는 벽 위도 지나갑니다. 걸을 수 있는 땅으로 되돌리지 않습니다.
func step_body(dt: float) -> void:
	var was := position
	super(dt)
	if _high > 0.0:
		position = was


## 울부짖습니다. 새끼들이 실을 타고 내려오고, 이때부터 거세집니다.
func _rage() -> void:
	angry = true
	locked = false
	_pause = 0.2
	next = ""
	_falls = 0
	enter("roar")
	_sound("spider_cry", "brute_roar", -1.0)
	world.shake(7.0)
	if world.mist:
		world.mist.turn(rules.murk, 1.4)
	for i: int in rules.burst:
		world.party.webs.lay(position + Rules.screen(Vector2.from_angle(TAU * (i + 0.5) / int(rules.burst))) * 200.0)


## 새끼들이 둘레에 내려옵니다. 걸을 수 있는 자리만 고릅니다.
func _call_litter() -> void:
	var count: int = rules.litter
	for i in count:
		for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2]:
			var way := Rules.screen(Vector2.from_angle(TAU * (i + 0.5) / count + turn))
			var at := position + way * BROOD
			if world.settle(at).distance_to(at) < 4.0 and world.open_line(position, at) or turn == 1.2:
				(world.join("spiderling", world.settle(at)) as Spiderling).come(0.12 * i)
				break


# --- 하는 일 ---

## 매달린 채 쓰러졌을 때, 떨어지느라 늦어지는 시간.
func _drop_late() -> float:
	return TUMBLE if _fell > 0.0 else 0.0


func _live(dt: float) -> void:
	_panic_in = maxf(0.0, _panic_in - dt)
	_wary_in = maxf(0.0, _wary_in - dt)
	_mind_blade()
	match state:
		"idle":
			if awake and prey != null:
				_think(dt)
		"warn":
			_wind_up(dt)
		"strike":
			_strike(dt)
		"hold":
			if world.party.up(prey):
				_turn_to(prey.position - position, rules.turn * 1.6 * dt)
			if t >= HOLD and (t > 0.6 or not world.party.up(prey) or world.party.clear_of(self, prey, _now().pause[0])):
				_raise_leg()
		"rest":
			if t >= _rest_for:
				if move == "drop" and _falls > 0:      # 잇달아 떨어지는 사이입니다
					enter("climb")
				else:
					_settle_down()
		"scuttle":
			_circle(dt)
		"climb":
			_climb()
		"hang":
			_hang(dt)
		"tumble":
			var x := clampf(t / TUMBLE, 0.0, 1.0)
			_high = _fell * (1.0 - x * x)
			if x >= 1.0:
				_high = 0.0
				gap = rules.flip
				gap_full = gap
				world.quake(position, 9.0)
				Sound.play("brute_fall", -4.0, 0.0)
				enter("flip")
		"flip":
			if gap <= 0.0:
				enter("right")
		"right":
			if t >= RIGHT:
				_strike_back()
		"reel":
			if gap <= 0.0:
				_strike_back()
		"roar":
			if t < ROAR - 0.2 and int(t / 0.16) != int((t - dt) / 0.16):
				world.howl(position + Vector2(facing.x * 50.0, -70.0), facing)
			if t >= 0.5 and t - dt < 0.5:
				_call_litter()
			if t >= ROAR:
				enter("idle")
		"dead":
			_high = _fell * (1.0 - pow(clampf(t / TUMBLE, 0.0, 1.0), 2.0))
			if t >= _drop_late() + FALL * 4 and t - dt < _drop_late() + FALL * 4:
				world.quake(position, 8.0)
				Sound.play("brute_fall", -2.0, 0.0)
			figure.modulate.a = clampf((FADE[0] + FADE[1] - t) / FADE[1], 0.0, 1.0)
			if t > FADE[0] + FADE[1]:
				world.remove(self)
	air = _high
	air_speed = 0.0
	figure.position.y = -air
	if state != "dead" and _high <= 0.0:
		for prop: Prop in world._near(position):      # 몸이 커서, 사람보다 멀찍이에서 물건에 막힙니다
			if prop.radius > 0.0:
				position = prop.push_out(position, 34.0)
		position = world.settle(position)


## 코앞에서 대검을 새로 치켜드는 것을 보면, 닿기 전에 옆으로 돌아 등 뒤로 갑니다.
func _mind_blade() -> void:
	var hero := world.hero
	if hero.state != "attack" or hero.held != "great" or hero.stage > 0:
		_eyed = false
		return
	if _eyed:
		return
	_eyed = true
	if only != "" or not awake or gap > 0.0 or _wary_in > 0.0 or _falls > 0 or state not in ["idle", "rest"]:
		return
	if Rules.span(hero.position - position) > 260.0 or Rules.ground(hero.facing).dot(Rules.ground(position - hero.position)) <= 0.0 or randf() > float(rules.wary[0]):
		return
	_wary_in = rules.wary[1]
	_call("reed", "wary", FellowReed.CRIES.wary, 45.0)
	prey = hero
	_begin("scuttle")


## 하던 것을 마치고 다음을 고르러 갑니다. 방금 묶은 사람이 있으면 바로 덮칩니다.
func _settle_down() -> void:
	var span: Array = rules.hot_rest if angry else rules.rest
	_pause = randf_range(span[0], span[1])
	_walked = 0.0
	next = ""
	_sure = false
	_prize = null
	prey = world.party.pick(self)
	if _tied != null and world.party.bound(_tied) and world.party.up(_tied):
		_pause = 0.0
		next = "pounce"
		prey = _tied
		_prize = _tied
	elif _rung != null and world.party.up(_rung):
		_pause = 0.05
		prey = _rung
		next = "pounce" if _fits("pounce", Rules.span(prey.position - position)) else "drop"
	_tied = null
	_rung = null
	enter("idle")


## 틈에서 막 벗어났습니다. 숨 돌리지 않고, 실을 타고 올라가 버리거나 뒤로 돌아갑니다.
func _strike_back() -> void:
	_settle_down()
	if only == "" and next == "":
		_pause = 0.05
		next = _draw_from(rules.back)
		if next != "scuttle":
			prey = _whom(next)


func _think(dt: float) -> void:
	if not angry and hp < float(rules.hp) * float(rules.half):
		_rage()
		return
	_pause -= dt
	_trail -= dt
	if _trail <= 0.0:
		_trail = rules.hot_trail if angry else rules.trail
		world.party.webs.lay(position)
	if next == "" and only == "" and _strayed(position):
		_go_home()
		return
	if next == "":
		next = _pick()
		_sure = next == "spit" and not _taught and only == ""
		if next in ["pounce", "drop", "spit"]:
			prey = _whom(next)
	var to := prey.position - position
	var d := Rules.span(to)
	_turn_to(to, rules.turn * dt)
	if _pause <= 0.0 and _fits(next, d) and absf(Rules.ground(facing).angle_to(Rules.ground(to))) < 0.7 and world.party.clear_of(self, prey, _comes(next, d)):
		_begin(next)
		return
	_walked += dt
	var out := only == "" and _strayed(prey.position)      # 숲 밖에 있는 사람은 숲의 끝까지만 쫓습니다
	if d > radius + 74.0:
		_walk(dt, _within(prey.position, 0.94) if out else prey.position, 1.0 if _pause <= 0.0 else 0.55)
	elif _pause > 0.0:      # 가까이 있으면 옆으로 슬슬 돕니다
		_walk(dt, prey.position + Rules.screen(Rules.ground(-to).normalized().rotated(0.7 * _spin)) * (radius + 66.0), 0.5)
	if _walked > rules.patience and _pause <= 0.0:
		_walked = 0.0
		if out and not _fits("pounce", d):
			next = "drop"
		elif only == "":
			next = "pounce" if d > float(rules.close) else ["spit", "drop"].pick_random()


## at 이 거미의 숲 바깥인지.
func _strayed(at: Vector2) -> bool:
	return Rules.span(at - _home) > float(rules.roam)


## 숲의 한가운데에서 at 쪽으로, 숲의 끝까지의 part 만큼만 간 자리.
func _within(at: Vector2, part: float) -> Vector2:
	return _home + Rules.screen(Rules.ground(at - _home).limit_length(float(rules.roam) * part))


## 실을 타고 올라 숲으로 돌아갑니다. 내려올 자리에도 붉은 동그라미가 보입니다.
func _go_home() -> void:
	move = "drop"
	_homing = true
	_again = false
	_falls = 1
	_under.clear()
	shaken = 0.0
	locked = false
	enter("climb")
	_sound("spider_hiss", "warn", -4.0)


## 다음에 할 것. 묶인 사람이 있으면 덮치고, 아니면 거리를 보고 고릅니다. 방금 한 것은 잘 고르지 않습니다.
func _pick() -> String:
	if only != "":
		return only
	if _shown_first < rules.first.size():
		_shown_first += 1
		return rules.first[_shown_first - 1]
	if world.party.people().any(world.party.bound) and randf() < 0.75:
		return "pounce"
	var side := 0 if Rules.span(prey.position - position) < float(rules.close) else 1
	var odds := {}
	for id: String in rules.odds:
		odds[id] = float(rules.odds[id][side]) * (float(rules.stale) if id == move else 1.0)
	return _draw_from(odds)


## 몫대로 하나를 뽑습니다.
func _draw_from(odds: Dictionary) -> String:
	var luck: float = randf() * odds.values().reduce(func(a: float, b: float) -> float: return a + b)
	for id: String in odds:
		luck -= odds[id]
		if luck <= 0.0:
			return id
	return odds.keys()[0]


## 덮치거나 그 위로 떨어질 사람. 묶인 사람, 그다음은 일행에게서 떨어져 있는 사람입니다. 이번에 이미 그 위로 떨어진 사람은 다른 사람이 있으면 고르지 않습니다.
func _whom(id: String) -> Node2D:
	var best: Node2D
	var most := -INF
	for who in world.party.people():
		var worth := randf() * 120.0 + (float(rules.bound) if world.party.bound(who) else 0.0) + minf(world.party.pack.alone(who), 420.0) * float(rules.stray)
		if _under.has(who):
			worth -= 900.0
		if who == hunted:
			worth -= hunts * 110.0
		if _sure and id == "spit" and who == world.hero:
			worth -= 5000.0
		if id == "pounce" and Rules.span(who.position - position) > float(Rules.SPIDER_MOVES.pounce.far) - 40.0:
			worth -= 300.0
		if worth > most:
			most = worth
			best = who
	return best if best != null else prey


func _fits(id: String, d: float) -> bool:
	match id:
		"stab":
			return d < float(Rules.SPIDER_MOVES.stab.at[1]) + 60.0
		"spit":
			return d < float(Rules.SPIDER_MOVES.spit.far) - 60.0
		"pounce":
			return d < float(Rules.SPIDER_MOVES.pounce.far) - 50.0
		"scuttle":
			return d < 330.0
	return true


## d 만큼 떨어진 사람을 덮치려고 벼르는 시간. 묶인 사람에게는 빠져나오거나 구해 줄 시간이 지난 바로 뒤에 닿도록, 그만큼 오래 웅크립니다. 그동안 붉은 줄이 보입니다.
func _crouch_for(d: float) -> float:
	var now: Dictionary = Rules.SPIDER_MOVES.pounce
	if prey == null or not world.party.bound(prey):
		return now.warn
	var spare: float = Rules.ILLS.web.grace if prey == world.hero else Rules.ILLS.web.spare
	return maxf(now.warn, spare + 0.05 - (world.clock - float(world.party.ills[prey].at)) - d / float(now.pace))


## 지금 id 를 시작하면 d 만큼 떨어진 사람에게 닿기까지 걸리는 시간.
func _comes(id: String, d: float) -> float:
	var one: Dictionary = Rules.SPIDER_MOVES[id]
	match id:
		"drop":
			return one.crouch + one.climb + one.follow + one.freeze + one.fall
		"scuttle":
			return float(one.time) + float(Rules.SPIDER_MOVES.stab.warn)
	return (_crouch_for(d) if id == "pounce" else float(one.warn)) + (d / float(one.pace) if one.has("pace") else 0.0)


func _begin(id: String) -> void:
	move = id
	_walked = 0.0
	_bitten.clear()
	_under.clear()
	_again = false
	if id != "pounce":
		_prize = null
	elif world.party.bound(prey):
		_prize = prey
	match id:
		"stab":
			_beats = (_now().hot_beats if angry else _now().beats).pick_random().duplicate()
			aim()
			_raise_leg(_now().warn)
		"scuttle":
			_swept = 0.0
			if not world.open_line(position, prey.position + Rules.screen(Rules.ground(position - prey.position).rotated(1.2 * _spin))):
				_spin *= -1.0
			enter("scuttle")
			world.party.webs.lay(position)
			_sound("spider_skitter", "goblin_dash", -6.0)
		"drop":
			_falls = _now().hot_falls if angry else 1
			shaken = 0.0
			aim()
			enter("climb")
			_sound("spider_hiss", "warn", -4.0)
		_:
			aim()
			_warn = _crouch_for(Rules.span(prey.position - position)) if id == "pounce" else float(_now().warn)
			_aim_lanes()
			_measure()
			Sound.play("warn", -4.0, 0.1)
			_sound("spider_hiss", "warn", -7.0)


# --- 벼르고 치기 ---

func _wind_up(dt: float) -> void:
	var now := _now()
	if move != "drop":
		if world.party.up(prey) and t < _warn - float(now.lock):
			_turn_to(prey.position - position, rules.turn * 1.5 * dt)
			match move:
				"stab":
					var d := Rules.span(prey.position - position)
					if d > float(now.at[1]) - 20.0:
						_walk(dt, prey.position, float(now.creep) / float(rules.speed))
					_aim_legs()
				"spit":
					_aim_lanes()
				"pounce":
					_measure()
		elif not locked:
			locked = true
	if t < _warn:
		return
	enter("strike")
	match move:
		"stab":
			_missed = true
			_stab()
		"spit":
			locked = false
			for i in _lanes.size():
				var way := Rules.screen(Rules.ground(_lanes[i]).normalized())
				world.party.webs.spit(self, position + way * float(now.near), way, maxf(_fars[i] - float(now.near), 10.0), now)
			_sound("web_spit", "sling_shot", -1.0)
		"pounce":
			_ran = 0.0
			_sound("spider_skitter", "goblin_dash", -2.0)
		"drop":
			_sound("spider_plunge", "flail_throw", -3.0)


func _strike(dt: float) -> void:
	var now := _now()
	match move:
		"stab":
			if _n < _spots.size():
				if t >= float(now.quick) * _n:
					_stab()
			elif t >= float(now.quick) * (_n - 1) + float(now.strike):
				_beats.pop_front()
				if not _beats.is_empty():
					enter("hold")
				else:
					_rest(now.stuck if _missed else now.rest, _missed)
		"spit":
			if t >= now.strike:
				_rest(now.rest)
		"pounce":
			_run(dt)
		"drop":
			_plunge()


## 친 뒤에 sec 초 쉽니다. open 이면 그동안 칼이 더 들어갑니다.
func _rest(sec: float, open := false) -> void:
	locked = false
	_rest_for = sec
	if open:
		gap = maxf(gap, sec)
		gap_full = gap
	enter("rest")


## 다음 묶음을 벼릅니다. 묶음 사이는 그때마다 다릅니다.
func _raise_leg(warn := 0.0) -> void:
	_warn = warn if warn > 0.0 else randf_range(_now().pause[0], _now().pause[1])
	_n = 0
	_spots.clear()
	_leg += 1
	_lean = 1.0 if randf() < 0.5 else -1.0
	if not world.party.up(prey):
		prey = world.party.pick(self)
		if prey == null:
			_settle_down()
			return
	locked = false
	enter("warn")
	_aim_legs()
	Sound.play("warn", -7.0, 0.12)


## 이번 묶음에서 찍을 자리를 정합니다. 붙은 둘째는 옆으로 벌어져, 그쪽으로 비킨 사람을 찍습니다.
func _aim_legs() -> void:
	if prey == null:
		return
	var now := _now()
	var way := Rules.ground(facing).normalized()
	var far := clampf(Rules.span(prey.position - position), now.at[0], now.at[1])
	_spots.assign([position + Rules.screen(way * far)])
	if _beats[0] > 1:
		_spots.append(position + Rules.screen(way.rotated(float(now.apart) * _lean) * far))


## 앞다리 하나를 내리찍습니다.
func _stab() -> void:
	var now := _now()
	var at := _spots[_n]
	if _n > 0:
		_leg += 1
	_n += 1
	if not bite({"shape": "fan", "from": at, "facing": facing, "reach": now.radius, "arc": 360.0}, now.damage, now.push, position).is_empty():
		_missed = false
	world.dust(at, 7)
	world.chips(at, 6, 0.7)
	world.shake(4.0)
	world.smash(at, float(now.radius) * 0.7, facing)
	_sound("spider_stab", "chief_thrust", -2.0)


func _aim_lanes() -> void:
	if move != "spit":
		return
	var now := _now()
	var way := Rules.ground(facing).normalized()
	_lanes.clear()
	_fars.clear()
	for turn: float in ([0.0, 1.0, -1.0] if angry else [0.0]):
		var out := Rules.screen(way.rotated(turn * float(now.spread)))
		_lanes.append(out)
		_fars.append(maxf(world.walk_way(position, out, now.far), 90.0))


## 덮치며 갈 거리. 벽이나 벼랑 앞에서 섭니다.
func _measure() -> void:
	if move != "pounce":
		return
	var now := _now()
	var way := Rules.screen(Rules.ground(facing).normalized())
	_ran = 0.0
	_far = world.walk_way(position, way, clampf(Rules.span(prey.position - position) + float(now.over), 200.0, now.far)) if world.party.up(prey) else _far


func _run(dt: float) -> void:
	var now := _now()
	var way := Rules.screen(Rules.ground(facing).normalized())
	var rest_far := _far - _ran
	var go := minf(float(now.pace) * clampf(rest_far / 120.0, 0.3, 1.0) * dt, rest_far)
	_ran += go
	position += way * go
	for who in bite({"shape": "lane", "from": position, "facing": facing, "near": 0.0, "far": float(now.wide) * 0.5, "wide": now.wide}, now.damage, now.push, position - way * 50.0, _bitten):
		_bitten[who] = true
	_dust -= dt
	if _dust <= 0.0:
		_dust = 0.06
		world.dust(position - facing * 30.0, 4)
	if _ran >= _far - 1.0:
		if _prize != null and not _bitten.has(_prize):      # 묶어 둔 사람을 덮치려다 헛물켰습니다. 풀어 준 사람의 몫입니다
			_snarl_up(now.tangle)
		else:
			_rest(now.rest)


# --- 옆으로 돌기 ---

## 노리는 사람의 둘레를 돌아 뒤로 갑니다. 다 돌면 바로 찍습니다.
func _circle(dt: float) -> void:
	var now := _now()
	if not world.party.up(prey):
		_settle_down()
		return
	var off := Rules.ground(position - prey.position)
	var ring := move_toward(off.length(), now.ring, 420.0 * dt)
	var turn: float = float(now.pace) / maxf(ring, 110.0) * dt
	var at := prey.position + Rules.screen(Vector2.from_angle(off.angle() + _spin * turn) * ring)
	var was := position
	position = world.settle(position.move_toward(at, float(now.pace) * 1.3 * dt))
	_turn_to(prey.position - position, 9.0 * dt)
	var half: bool = _swept < float(now.sweep) * 0.5
	_swept += turn
	if half and _swept >= float(now.sweep) * 0.5:
		world.party.webs.lay(position)
	var stuck := was.distance_to(position) < 0.3 * float(now.pace) * dt and t > 0.1
	if _swept >= now.sweep or t >= now.time or stuck:
		_spin *= -1.0
		next = "stab"
		_pause = 0.0
		_walked = 0.0
		enter("idle")


# --- 매달렸다가 떨어지기 ---

## 이번 오르내림의 시간. 잇달아 떨어질 때는 짧습니다.
func _time(id: String) -> float:
	return _now().again[id] if _again else _now()[id]


func _climb() -> void:
	var x := clampf((t - _time("crouch")) / _time("climb"), 0.0, 1.0)
	_high = float(_now().high) * x * (2.0 - x)
	if t >= _time("crouch") and t - get_process_delta_time() < _time("crouch"):
		world.dust(position, 10)
		_sound("spider_thread", "bow_draw", -5.0)
	if x >= 1.0:
		enter("hang")


## 실에 매달린 채 한 사람의 위를 따라갑니다. 바닥의 그림자가 그 사람을 쫓습니다.
func _hang(dt: float) -> void:
	var now := _now()
	_high = float(now.high) + 5.0 * sin(t * 3.4)
	if _homing:      # 일행이 있는 쪽으로 조금 치우쳐 내려앉습니다
		var way := Rules.ground(_within(prey.position if prey != null else _home, 0.45) - position)
		position += Rules.screen(way.limit_length(float(now.chase) * 1.7 * dt))
		if way.length() < 26.0 and t > 0.3:
			_homing = false
			_fix_fall()
		return
	if not world.party.up(prey):
		prey = _whom("drop")
		if prey == null:
			return
	var to := Rules.ground(prey.position - position)
	position += Rules.screen(to.limit_length(float(now.chase) * dt))
	if t < _time("follow") or (to.length() > 26.0 and t < _time("follow") + float(now.late[0])):
		return
	if t < _time("follow") + float(now.late[1]) and not world.party.clear_of(self, prey, float(now.freeze) + float(now.fall)):
		return
	_under.append(prey)
	_fix_fall()


## 떨어질 자리를 굳힙니다.
func _fix_fall() -> void:
	position = world.settle(position)
	_warn = _now().freeze
	enter("warn")
	locked = true
	Sound.play("warn", -3.0, 0.05)


func _plunge() -> void:
	var now := _now()
	var x := clampf(t / float(now.fall), 0.0, 1.0)
	_high = float(now.high) * (1.0 - x * x)
	if x < 1.0:
		return
	_high = 0.0
	_falls -= 1
	bite({"shape": "fan", "from": position, "facing": facing, "reach": now.radius, "arc": 360.0}, now.damage, now.push, position)
	world.quake(position, 11.0)
	world.chips(position, 14, 1.0)
	world.smash(position, now.radius, facing)
	_sound("spider_land", "flail_land", -1.0)
	world.drama.crushed(position, now.radius)
	if state != "strike":      # 제 무게로 고치를 터뜨려, 튕긴 실에 감겼습니다
		return
	if _falls > 0:
		_again = true
		prey = _whom("drop")
		hunted = prey
		world.party.note(world.party.aimed, world.party.name_of(prey))
		_rest(now.again.stay)
		return
	_rest(now.rest)


# --- 보이기 ---

func _shot(id: String, part: String, x: float) -> int:
	var span: Array = ACTS[id][part]
	return span[0] + clampi(int(x * span[1]), 0, span[1] - 1)


func _stabs() -> String:
	return "stab" if _leg % 2 == 0 else "stab2"


func _show(moved: float) -> void:
	if _dizzy:
		_dizzy.follow(head * 0.86, gap if state == "reel" else 0.0, get_process_delta_time())
	if _snag.visible and (state != "reel" or gap <= 0.12):      # 실을 끊고 일어섭니다
		_snag.visible = false
		world.party.webs.snap(position + Vector2(0, -24))
	figure.position.x = 0.0
	match state:
		"warn":
			match move:
				"stab":
					figure.show_frame(_stabs(), _shot("stab", "raise", t / minf(_warn, 0.36)), facing)
				"spit":
					figure.show_frame("spit", _shot("spit", "raise", t / minf(_warn, 0.5)), facing)
				"pounce":      # 납작 엎드려 몸을 떱니다
					figure.position.x = roundf(sin(t * 70.0)) * (2.0 if locked else 1.0)
					figure.show_frame("land", 4 if t < 0.1 else 3, facing)
				"drop":
					_swing()
		"strike":
			match move:
				"stab":
					figure.show_frame(_stabs(), 3, facing)
				"spit":
					figure.show_frame("spit", 4, facing)
				"pounce":
					_crawl(moved, 0.8)
				"drop":
					figure.show_frame("land", _shot("land", "air", t / float(_now().fall)), facing)
		"hold":
			figure.show_frame(_stabs(), 4, facing)
		"rest":
			_show_rest(moved)
		"climb":
			if t < _time("crouch"):
				figure.show_frame("land", 3, facing)
			else:
				_swing()
		"hang":
			_swing()
		"tumble":
			figure.show_frame("flip", _shot("flip", "roll", t / TUMBLE), facing)
		"flip":
			figure.show_frame("flip", ACTS.flip.loop[0] + int(t * FLAIL_FPS) % int(ACTS.flip.loop[1]), facing)
		"right":
			figure.show_frame("flip", 1 if t < RIGHT * 0.5 else 0, facing)
		"reel":
			figure.position.x = roundf(sin(t * 11.0) * 4.0)
			figure.show_frame("reel", int(t * STUN_FPS) % maxi(figure.columns("reel"), 1), facing)
		"roar":
			figure.show_frame("rear", _shot("rear", "raise", t / 0.24) if t < 0.24 else (7 if t > ROAR - 0.1 else ACTS.rear.loop[0] + int(t * 9.0) % int(ACTS.rear.loop[1])), facing)
		"dead" when t < _drop_late():
			figure.show_frame("flip", _shot("flip", "roll", t / TUMBLE), facing)
		"dead":
			figure.show_frame("fall", int((t - _drop_late()) / FALL), facing)
		_:
			_crawl(moved, 1.0)
	if state != "dead":
		figure.modulate.a = move_toward(figure.modulate.a, SHEER if _covers() else 1.0, 5.0 * get_process_delta_time())
		if angry:
			_burn_red()
	queue_redraw()


## 거세진 뒤의 붉은 몸과, 안개 너머에서도 보이는 붉은 눈.
func _burn_red() -> void:
	var glow := RAGE.lerp(Color.WHITE, 0.24 + 0.24 * sin(world.clock * 5.0))
	figure.modulate = Color(glow, figure.modulate.a)
	if world.mist:
		var spots := []
		if state in ["idle", "warn", "hold", "rest", "scuttle"] and _high <= 0.0:
			for at: Array in EYES[figure.shown[1]]:
				spots.append(Vector2(float(at[0]) - 96.0, float(at[1]) - 116.0) * ZOOM + figure.position)
		world.mist.eyes(self, spots, RED)


## 매달린 몸이 뒤에 선 사람을 가리는지. 그동안에는 비쳐 보입니다.
func _covers() -> bool:
	return _high > 60.0 and world.party.people().any(func(who: Node2D) -> bool:
		var off := who.position - position
		return off.y < 0.0 and off.y > -_high - 150.0 and off.y < 140.0 - _high and absf(off.x) < 110.0)


func _show_rest(moved: float) -> void:
	match move:
		"stab" when gap > 0.0 and t < _rest_for - 0.2:      # 박힌 다리를 뽑으려고 버둥거립니다
			figure.position.x = roundf(sin(t * 34.0) * 2.0) if fmod(t, 0.5) < 0.26 else 0.0
			figure.show_frame(_stabs(), 4 + int(t * 7.0) % 2, facing)
		"stab":
			figure.show_frame(_stabs(), _shot("stab", "back", (t - _rest_for + 0.2) / 0.2), facing)
		"spit":
			figure.show_frame("spit", _shot("spit", "back", t / 0.3), facing)
		"drop", "pounce":
			if t < 0.42:
				figure.show_frame("land", 2 + int(t / 0.42 * 4.0), facing)
			else:
				_crawl(moved, 1.0)
		_:
			_crawl(moved, 1.0)


## 실에 매달려 다리를 오므리고 있습니다.
func _swing() -> void:
	figure.position.x = roundf(3.0 * sin(world.clock * 2.6))
	figure.show_frame("hang", int(world.clock * HANG_FPS) % maxi(figure.columns("hang"), 1), facing)


func _crawl(moved: float, lap: float) -> void:
	if moved > 0.2:
		_lap = fposmod(_lap + moved / (WALK_LAP * lap), 1.0)
		figure.show_frame("walk", int(_lap * maxi(figure.row_frames("walk", facing), 1)), facing)
	else:
		figure.show_frame("idle", int(_breath * BREATH_FPS) % maxi(figure.row_frames("idle", facing), 1), facing)


## 그림자와 실. 매달려 따라가는 동안 바닥의 그림자가 차츰 커지고 짙어집니다.
func _draw() -> void:
	var size := 78.0
	var dark := 0.40
	if _high > 0.0:
		var near := 1.0 - clampf(_high / maxf(float(Rules.SPIDER_MOVES.drop.high), 1.0), 0.0, 1.0)
		var grown := clampf(t / _time("follow"), 0.0, 1.0) if state == "hang" else (1.0 if state in ["warn", "strike"] else 0.0)
		size = lerpf(lerpf(34.0, 66.0, grown), 78.0, near)
		dark = lerpf(0.24, 0.46, maxf(grown, near))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.46))
	draw_circle(Vector2.ZERO, size, Color(0.03, 0.02, 0.05, dark))
	draw_set_transform(Vector2.ZERO)
	if _high > 0.0 and state in ["climb", "hang", "warn", "strike"]:
		var x := figure.position.x
		var top := world.shown().position.y - position.y - 30.0
		draw_line(Vector2(x, -_high - SEAT), Vector2(x, minf(top, -_high - SEAT - 40.0)), Color(0.93, 0.96, 0.98, 0.85), 2.0)


func _sound(id: String, spare: String, db: float) -> void:
	Sound.play(id if Sound.has(id) else spare, db, 0.08)
