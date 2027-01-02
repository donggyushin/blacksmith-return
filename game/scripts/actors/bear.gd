class_name Bear
extends Beast
## 다섯째 날의 곰(Rules.BEAR, BEAR_MOVES). 봄이 온 줄 알고 깬, 집채만 한 곰입니다. 싸워 이기는 것이 아니라 지치게 해서 재웁니다: hp 는 남은 기운이고, 화면에는 거꾸로 차오르는 졸음으로 보입니다(hud.gd).
## 꿀단지를 든 토비만 쫓고, 토비가 주저앉아 있는 동안에만 가까운 사람을 봅니다. 토비를 불러 이 곰을 바위로 모는 일은 world/romp.gd 가 합니다.
## 여느 때의 장난은 넷입니다: charge 엉덩이를 씰룩이다가 한 줄로 달려들기(바위나 나무를 들이받으면 머리를 흔듦. 졸음이 셋에 하나 찬 뒤로는, 헛디디면 미끄러지며 돌아앉아 모루에게 한 번 더 옴), slam 두 앞발로 땅을 철썩 치기(눈의 고리가 퍼짐), swipe 앞발로 두 번 휘젓기(사이가 그때마다 다름),
## yawn 하품(졸음이 셋에 하나 찬 뒤부터. 들이쉬며 모두를 입 쪽으로 끌어당기고, 부채꼴로 눈보라를 내쉰 뒤 잠깐 눈을 비빔. 바람은 world/gale.gd).
## 졸음이 셋에 둘 찬 뒤로는 사이사이 잠투정을 합니다: flail 벌러덩 누워 버둥거리기(걷어차인 눈덩이가 여기저기 떨어짐. world/lump.gd)와 roll 데굴데굴 구르기(한 번 꺾임. 길은 Romp.tumble)를 번갈아 하고, 그 뒤에는 늘 nod 꾸벅 좁니다.
## 조는 동안 주인공이 두 번까지 토닥이는 것은 모르고, 세 번째에 화들짝 깨며 땅을 칩니다.
## 바닥에 불이 남아 있으면 장난 사이에 그 앞으로 가서 앉아 앞발을 쬡니다(warm). 그동안은 틈입니다.
## 상태: idle 걸으며 고름, warm 불 앞으로 가서 쬠, heed 불려 가는 토비를 눈으로 좇음, warn 벼름, strike 침(charge 와 roll 은 달리고 구르는 동안, flail 은 버둥거리는 동안), spin 헛디뎌 미끄러지며 돌아앉음, rest 친 뒤의 틈, reel 들이받고 머리를 흔듦, nod 꾸벅 좀, dead 선 채로 꾸벅 잠듦.
## 베이지 않습니다. 맞은 자리에는 눈가루가 날리고, 불은 뜨거워하지 않고 신이 납니다(merry).
## 앞의 장면(맵 json 의 싸움의 after)을 기다리는 동안에는 보이지도 막지도 않고(away), 잠든 뒤에는 모습만 남습니다. 장면의 곰과 자리를 바꾸는 약속은 docs/north_road_day5_fight.md 에 있습니다.
## 그림은 assets/characters/bear/<자세>.png(tools/art/bear_sheets.py)입니다. 판정과 예고는 모두 시간으로 정하고 장은 시트의 장 수에 맞춰 고르므로(_loop, _phase), 그림은 시트만 바꾸면 됩니다. 아직 없는 자세는 서 있는 그림으로 때웁니다.
## 한두 장뿐인 자세는 몸을 튀게 하고 흔들어 움직임을 대신합니다. 세 장부터는 그림 안에 움직임이 있는 것으로 보고(_drawn), 그 흔들림을 거둡니다.

const POSES := ["stand", "crouch", "run", "skid", "daze", "slam", "swipe", "yawn", "nod", "flail", "roll", "warm", "walk", "drape"]      # 이 싸움에 쓰는 시트. walk 가 없으면 걸을 때 run 을 느리게 돌립니다
const ZOOM := 2.0
const FOOT := Vector2(128, 214)      # 칸 안에서 네 발이 딛은 네모의 한가운데
const WALK_LAP := 160.0  # 걷거나 달리는 그림이 한 바퀴 도는 동안 가는 거리. 그림에서 땅을 디딘 발이 밀리는 만큼을 잰 값이라, 달라지면 발이 미끄러집니다
const RUN_LAP := 490.0   # 둘 다 첫 장에서 앞발이, 한가운데 장에서 뒷발이 땅에 닿습니다
## 자세마다 장을 보일 차례: {자세: [[벼르기], [치기], [친 뒤]]}. 목록이 하나면 되풀이합니다. 같은 장을 거듭 적으면 그만큼 머뭅니다. nod 는 [[졸기], [잠든 모습]] 입니다.
const BEATS := "res://assets/characters/bear/beats.json"
const SPEED := 0.1       # 되풀이하는 자세의 한 장(초)
const EARLY := 0.06      # 치는 동작의 첫 장은 판정보다 이만큼 먼저 나옵니다
const FUSSY := 1.6       # 버둥거리는 그림은 다른 되풀이보다 이만큼 빨리 넘깁니다. 네 발을 한 번씩 번갈아 차는 데 0.5초입니다
const BACK := [0.22, 0.04]      # 앞발을 젓고 나서 이만큼 뒤부터, 저은 장을 거꾸로 이만큼씩 보여 팔을 되돌립니다
const GOING := 0.12      # 둘레를 돌다 멈춰도 이만큼은 걷는 그림을 둡니다. 가다 서다 하는 동안 선 그림이 한 장씩 끼어 떨리지 않습니다
const WIGGLE := [5.0, 15.0]      # 달려들기 앞에 엉덩이를 씰룩이는 폭과 빠르기
const SWAY := [0.05, 4.2]        # 머리를 흔드는 동안 온몸이 기우뚱거리는 각도와 빠르기
const SNORE := 3.6       # 잠든 숨 한 번
const SWAT := 0.15       # 앞발의 바람 소리(bear_swat)가 가장 커지기까지. 젓기보다 이만큼 먼저 틉니다
const NUDGE := [0.4, 520.0]      # 달려와 멈춘 자리에 들어와 있던 사람을 밀어내는 시간과 빠르기
const SLIDE := 170.0      # 들이받을 것이 없으면 이만큼 앞에서부터 미끄러져 섭니다
const SPIN_ON := 0.5      # 한 번 더 올 때는 다 서지 않고 이 몫의 빠르기로 미끄러지며 돌아앉습니다
const SWELL := [0.05, 0.08]      # 들이쉰 숨에 몸이 부푸는 만큼: 옆으로, 위로
const BREATH := [Color("ffffff"), Color("e6f0ff"), Color("cfdcf6")]      # 입에서 나오는 김과 눈
const BALL_LAP := 760.0  # 몸을 만 그림이 한 바퀴 도는 동안 굴러가는 거리
const BALL := Vector2(0, -144)      # 그 그림의 한가운데(발에서 잰 것)
const RIME := 0.3        # 다 구르고 났을 때 온몸에 묻은 눈. 더 적으면 발치에 차오르는 눈(snow.gdshaderinc 의 sunk)까지 그려져, 구르는 몸의 옆구리에 덩어리로 붙습니다
const FUSS := 0.34       # 잠투정 앞에 눈을 비비며 칭얼대는 시간
const DOZE := Vector2(206, -186)      # 조는 표시의 자리(발에서 잰 것). 보는 쪽의 머리 옆입니다. 머리 위에 두면 졸음 막대에 가립니다
const PAWS := 170.0      # 불에서 이만큼 떨어져 앉습니다. 뻗은 앞발 밑에 불이 옵니다
const FETCH := 1.4       # 그 자리까지 가는 데 쓰는 시간의 한도
const WIDE := 190.0      # 그림의 너비의 절반. 이 안에서 뒤에 가려진 사람이 있으면 비쳐 보입니다

var move := ""           # 지금 하는(또는 방금 한) 장난
## 불려 온 토비를 따라 주인공 쪽으로 달려드는 중인지(romp.gd). 이때만 바위 쪽으로도 달립니다.
var lured := false
## 헛디딘 뒤에 돌아앉아 한 번 더 달려드는 중인지. 이때는 앞을 가리지 않고 모루에게 오므로, 바위를 사이에 두면 제 발로 들이받습니다.
var again := false
## 불을 보고 신이 나 있는 남은 시간.
var merry := 0.0
var _hasty := false      # 신이 난 채로 벼르기 시작했는지. 벼르는 도중에 가라앉아도 차오르던 예고가 도로 줄지 않습니다
## 달려들 거리와 그 끝에서 들이받을 것(Romp 의 줄. {} 이면 없음).
var hits := {}
## 한 가지만 시킵니다(시험의 --only).
var only := ""
var _held := false       # 앞의 장면이 끝나기를 기다리는 중인지
var _far := 0.0
var _wish := 0.0         # 막는 것이 없으면 갈 거리
var _ran := 0.0
var _drift := Vector2.ZERO      # 돌아앉는 동안 미끄러지는 빠르기
var _bitten := {}        # 이번에 이미 맞은 사람들
var _nudge := 0.0        # 달려와 멈춘 뒤, 몸 안에 든 사람을 밀어내는 남은 시간
var _blows := 0          # 앞발을 저은 횟수
var _gone := 0.0         # 마지막으로 저은 뒤의 시간
var _between := 0.0      # 둘째로 젓기까지의 사이
var _whiffed := false    # 다음에 저을 앞발의 바람 소리를 이미 틀었는지
var _ring := -1.0        # 철썩 친 자리에서 퍼지는 고리의 반지름. 없으면 음수
var _ring_at := Vector2.ZERO
var _rung := {}          # 그 고리에 맞은 사람들
var _shown := 0          # 처음에 하나씩 보여 준 장난의 수
var _pause := 1.6        # 다음 장난까지. 싸움이 열리고 처음 달려들기 앞에는 둘러볼 틈을 줍니다
var _rush_in := 0.0      # 스스로 달려들기까지
var _yawn_in := 0.0      # 다음 하품까지
var _yawns := 0          # 지금까지 한 하품
var _inhaled := false    # 이번 하품에서 들이쉬기 시작했는지
var _puff := 0.0
var _fit_in := 0.0       # 다음 잠투정까지
var _tantrums := 0       # 지금까지 한 잠투정
var _lumps: Array[Lump] = []      # 걷어차여 날아가는 눈덩이들
var _kick_in := 0.0
var _kicks := 0
var _calmed := false     # 더 걷어차지 않고, 걷어찬 것이 떨어지기만 기다리는지
var _path: Array[Dictionary] = []      # 굴러갈 길의 토막들(Romp.tumble)
var _leg := 0            # 지금 구르는 토막
var _veer := 0.0         # 꺾으며 멈칫한 남은 시간
var _rolled := 0.0       # 이번에 굴러간 거리 모두
var _rime := 0.0         # 구르며 몸에 묻은 눈
var _pats := 0           # 조는 동안 주인공이 토닥인 횟수
var _startled := false   # 토닥임에 깨어 땅을 치려는 중인지
static var _beats := {}      # BEATS 의 차례 가운데 지금의 시트로 볼 수 있는 것 {자세: 목록들}(_written)
var _going := 0.0        # 걷는 그림을 더 둘 시간
var _doze_mark: Doze
var _cheer: Cheer
var _fire := Vector2.INF      # 쬐러 가는 불
var _basked := -1.0         # 그 앞에 앉은 때(t). 아직 가는 중이면 음수
var _cozy_in := 0.0      # 다음에 또 쬐러 가기까지
var _stuck := 0.0        # 보여 줄 장난을 시작하지 못하고 기다린 시간
var _side := 0           # 바위를 돌아가는 쪽
var _lap := 0.0
var _hop := 0.0
var _dirt := 0.0
var _veil := 1.0
var _drape := BearDrape.new()      # 등에 걸친 토비의 담요
var _peeks := {}         # 사람 → 몸 뒤에 가려진 동안 비쳐 보이는 모습. 어디 있는지 알아야 하는 주인공과 토비만입니다


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = Rules.BEAR
	hp = rules.hp
	radius = rules.radius
	head = 330.0
	core = 130.0
	add_child(figure)
	figure.zoom = ZOOM
	figure.foot = FOOT
	figure.sole = 20.0
	figure.setup("bear", true)
	_drape.wear(figure)
	add_child(_drape)
	facing = Vector2.DOWN
	_held = _waits()
	away = _held
	solid = not _held
	_rush_in = randf_range(rules.rush[0], rules.rush[1])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only=") and Rules.BEAR_MOVES.has(arg.trim_prefix("--only=")):
			only = arg.trim_prefix("--only=")
		elif arg.begins_with("--drowsy="):      # 해 보기와 시험: 졸음이 이만큼(0~1) 찬 채로 시작합니다
			hp *= 1.0 - clampf(float(arg.trim_prefix("--drowsy=")), 0.0, 0.99)


## 이 싸움이 앞의 장면이 끝나기를 아직 기다리는지.
func _waits() -> bool:
	return world.town.waits(world._data.fights[world.fight]) if world.fight < world._data.fights.size() else false


func step(dt: float) -> void:
	if _held and not _waits():      # 장면이 끝났습니다. 그쪽의 곰이 서 있던 자리에서 이어집니다
		_held = false
		away = false
		solid = true
		awake = world.fighting
	super(dt)


# --- 몸 ---

## 비스듬히 내려다보므로, 앞뒤로는 그만큼 가까이 다가갈 수 있습니다.
func girth(way: Vector2) -> float:
	return radius / Rules.span(way.normalized())


## 달려드는 동안에는 사람을 밀지 않고 치고 지나갑니다. 밀면 바로 앞에 선 사람이 맞지도 않고 앞으로 끌려가기만 합니다.
func overhead() -> bool:
	return _rushes() or _tumbles() or _nudge > 0.0


func opens() -> bool:
	return false      # 리드는 칼집으로 안마하듯 두드리기만 합니다. 틈은 바위가 냅니다


func singles() -> bool:
	return move == "charge"


func soak(damage: float) -> float:
	var mine := not world.party.by_mate()
	if state == "nod" and mine:      # 꾸벅 조는 동안의 토닥임은 무기와 상관없이 달콤합니다
		return rules.lull
	var out := damage * float(rules.gap if gap > 0.0 else rules.hide) + (float(rules.pat) if mine else 0.0)
	return minf(out, hp - 1.0) if _thrashes() or _tumbles() else out      # 떼를 쓰는 동안에는 잠들지 않습니다. 다 쓰고 나서 잠듭니다


func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	_blink = 0.35 if state == "nod" else 0.7 if gap > 0.0 else 0.25
	if state == "nod" and not world.party.by_mate():
		_pats += 1
		world.romp.patted()
		if _pats > int(rules.deaf):
			_startle()
	super(damage, way, push, heavy)


## 베인 자리에서는 불티가 아니라 털에 앉은 눈이 날립니다.
func spatter(way: Vector2, count: int, power: float) -> void:
	world.splash(position + Vector2(0, -core) - way * radius * 0.5, way, count / 2 + (10 if gap > 0.0 else 3), 0.75 * power, SnowArt.BURST)


func thud(heavy: bool) -> String:
	return "bear_pat_big" if heavy or gap > 0.0 else "bear_pat"


## 불은 봄볕 같아서, 데지 않고 더 신이 납니다. 빨라지고 쉴 새 없이 장난을 거는 대신, 바닥에 남은 불 앞에 앉아 쬐는 동안(_bask)이 큰 틈입니다.
func catch_fire(_sec: float) -> void:
	if alive() and awake:
		merry = rules.merry


func tread_fire() -> bool:
	catch_fire(0.0)
	return false


func sear(_damage: float) -> void:
	pass


func smolder(_dt: float) -> void:
	pass


## 제 힘으로 지친 만큼. 달리는 도중에는 잠들지 않습니다(last 가 아니면 조금 남김).
func _tire(amount: float, last := false) -> void:
	hp = maxf(0.0 if last else 1.0, hp - amount)
	if not alive():
		fall(-facing, 0.0)


## 이미 이긴 싸움으로 돌아왔을 때(save.gd) 바로 재웁니다.
func nod_off() -> void:
	hp = 0.0
	fall(-facing, 0.0)


func fall(way: Vector2, push: float) -> void:
	super(way, push)
	lured = false
	merry = 0.0
	_ring = -1.0
	hits = {}
	_drop_lumps()
	world.gale.hush()
	Sound.stop_loop(0.3, "fuss")
	Sound.play("bear_yawn", -2.0, 0.0)
	world.romp.lulled()


func _exit_tree() -> void:
	_drop_lumps()
	Sound.stop_loop(0.0, "bear")
	Sound.stop_loop(0.0, "fuss")


# --- 예고 ---

func warning() -> bool:
	return alive() and (state == "warn" or _rushes() or _swings() or yawning() or _thrashes() or _tumbles() or _ring >= 0.0)


## 지금 달려드는 중인지. 남은 앞길이 바닥에 보입니다.
func _rushes() -> bool:
	return state == "strike" and move == "charge"


## 한 번 젓고, 두 번째를 벼르는 중인지.
func _swings() -> bool:
	return state == "strike" and move == "swipe" and _blows < 2


## 잠투정하는 중인지(벼르는 동안까지). 이때는 꿀단지를 거들떠보지 않습니다.
func fussing() -> bool:
	return move in ["flail", "roll"] and state in ["warn", "strike"]


## 누워서 버둥거리는 중인지. 눈덩이가 다 떨어질 때까지입니다.
func _thrashes() -> bool:
	return state == "strike" and move == "flail"


## 데굴데굴 구르는 중인지.
func _tumbles() -> bool:
	return state == "strike" and move == "roll"


## 구르다가 멈출 자리.
func stop_at() -> Vector2:
	return position if _path.is_empty() else _path[-1].from + _path[-1].way * float(_path[-1].far)


## 하품하는 중인지. 입을 벌린 때부터 숨을 다 내쉴 때까지입니다.
func yawning() -> bool:
	return move == "yawn" and state in ["warn", "strike"] and alive()


## 바람이 드나드는 입의 자리(바닥). face 는 그때 보고 있을 쪽입니다.
func mouth(face := facing) -> Vector2:
	return position + Rules.screen(Rules.ground(face).normalized()) * radius * 0.7


## 줄이 굳을 때 보고 있을 쪽의 어림. 노리는 사람이 그대로 서 있다고 보고 셈합니다. 숨을 자리의 표시와 동료가 이것을 보고 미리 움직입니다.
func aimed() -> Vector2:
	if locked or state != "warn" or prey == null:
		return facing
	var face := Rules.ground(facing).angle()
	var most := maxf(_warn() - t - _lock(), 0.0) * float(_now().turn)
	var off := wrapf(Rules.ground(prey.position - position).angle() - face, -PI, PI)
	return Rules.screen(Vector2.from_angle(face + clampf(off, -most, most))).normalized()


## 숨을 내쉴 때 at 에 서 있으면 맞는지의 어림. lee 를 끄면 바위나 짐이 막아 주는 것은 치지 않습니다.
func sweeps(at: Vector2, body := 16.0, lee := true) -> bool:
	if not yawning():
		return false
	var mark := _gust(_now().reach, aimed())
	if not lee:
		mark.erase("spared")
	return covers(mark, at, body)


## 땅을 친 자리에서 눈의 고리가 퍼지고 있는지와, 그 한가운데.
func ringing() -> bool:
	return _ring >= 0.0


func ring_from() -> Vector2:
	return _ring_at if ringing() else position


func _now() -> Dictionary:
	return Rules.BEAR_MOVES[move]


func _warn() -> float:
	if move == "yawn":
		return float(_now().warn) + (float(_now().first) if _yawns == 1 else 0.0)
	if again:
		return _now().again.warn
	if _startled:
		return Rules.BEAR_MOVES.nod.wake
	return Rules.ROMP.warn if lured else float(_now().warn) * (float(rules.hurry) if _hasty else 1.0)


func _lock() -> float:
	if again:
		return _now().again.lock
	if move == "roll":      # 구를 길은 처음부터 정해져 있습니다
		return INF
	return Rules.ROMP.lock if lured else _now().lock


## 졸음이 셋에 하나 찼는지(둘째 토막).
func sleepy() -> bool:
	return hp < float(rules.hp) * float(rules.sleepy)


## 졸음이 셋에 둘 찼는지(셋째 토막).
func cranky() -> bool:
	return hp < float(rules.hp) * float(rules.cranky)


func ripe() -> float:
	if _rushes() or _thrashes() or _tumbles() or _ring >= 0.0 or (yawning() and state == "strike"):
		return 1.0
	if _swings():
		return clampf(_gone / _between, 0.0, 1.0)
	return clampf(t / _warn(), 0.0, 1.0)


func left() -> float:
	if _swings():
		return maxf(0.0, _between - _gone)
	if _thrashes():
		return _lumps.reduce(func(least: float, lump: Lump) -> float: return minf(least, lump.left()), INF)
	return maxf(0.0, _warn() - t) if state == "warn" else 0.0


func lands(who: Node2D) -> float:
	if _ring >= 0.0:
		var far := Rules.span(who.position - _ring_at) - _ring
		return far / _spread_pace() if far > 0.0 else 0.0
	if move == "charge" and (state == "warn" or _rushes()):
		return left() + Rules.span(who.position - position) / _pace()
	if yawning():
		return left() + Rules.span(who.position - position) / float(_now().front)
	if move == "roll" and (state == "warn" or _tumbles()):
		return _comes_to(who.position)
	if _thrashes():
		var least := INF
		for lump in _lumps:
			if Rules.span(who.position - lump.to) < float(_now().lump.reach) + 14.0:
				least = minf(least, lump.left())
		return least
	return left()


## 구르는 몸이 at 에 닿기까지 남은 시간. 길 위가 아니거나 이미 지나갔으면 INF 입니다.
func _comes_to(at: Vector2) -> float:
	var now := _now()
	var sum := left() + _veer
	for i in range(_leg, _path.size()):
		var gone := _ran if i == _leg else 0.0
		var off := Rules.ground(at - _path[i].from)
		var along := Rules.ground(_path[i].way)
		var ahead := off.dot(along) - gone
		if absf(off.cross(along)) < float(now.wide) * 0.5 + 14.0 and ahead > -40.0 and ahead < float(_path[i].far) - gone + float(now.body) + 14.0:
			return sum + maxf(0.0, ahead - float(now.body)) / float(now.speed)
		sum += (float(_path[i].far) - gone) / float(now.speed) + float(now.turn)
	return INF


func nears(who: Node2D) -> float:
	return maxf(0.0, lands(who) - ((Romp.SHOULDER + 12.0) / _pace() if move == "charge" else 0.0))


func deed() -> String:
	return "ring" if _ring >= 0.0 and state != "warn" else move


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _rushes() or (state == "warn" and move == "charge"):
		out.append({"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": _far - (_ran if _rushes() else 0.0) + Romp.SHOULDER, "wide": _now().wide})
	elif state == "warn" and move in ["slam", "flail"]:
		out.append({"facing": facing, "shape": "fan", "from": position, "reach": _now().reach, "arc": 360.0})
	elif _thrashes():
		for lump in _lumps:
			out.append(_spot(lump))
	elif move == "roll" and (state == "warn" or _tumbles()):
		for i in range(_leg, _path.size()):
			var gone := _ran if i == _leg else 0.0
			out.append({"facing": _path[i].way, "shape": "lane", "from": _path[i].from, "near": gone, "far": float(_path[i].far) + float(_now().body), "wide": _now().wide, "later": i > _leg})
	elif (state == "warn" and move == "swipe") or _swings():
		out.append({"facing": facing, "shape": "fan", "from": position, "reach": _now().reach, "arc": _now().arc})
	elif yawning():
		out.append(_gust(_now().reach))
	if _ring >= 0.0:
		out.append(_wave())
	return out


## 내쉬는 숨이 far 까지 닿은 자리. 바람을 막아 주는 것의 뒤는 빠집니다(spared).
func _gust(far: float, face := facing) -> Dictionary:
	return {"facing": face, "shape": "fan", "from": position, "reach": far, "arc": _now().arc, "spared": world.gale.shelter, "pale": smoothstep(0.1, 0.7, t) if state == "strike" else 0.0}


## 눈덩이 하나가 떨어질 자리.
func _spot(lump: Lump) -> Dictionary:
	return {"facing": Vector2.DOWN, "shape": "fan", "from": lump.to, "reach": Rules.BEAR_MOVES.flail.lump.reach, "arc": 360.0, "ripe": lump.ripe()}


func _wave() -> Dictionary:
	return {"facing": facing, "shape": "wave", "from": _ring_at, "inner": _ring - float(Rules.BEAR_MOVES.slam.thick), "outer": _ring}


# --- 매 장 ---

func _live(dt: float) -> void:
	merry = maxf(0.0, merry - dt)
	_cozy_in -= dt
	if sleepy():
		_yawn_in -= dt
	if cranky():
		_fit_in -= dt
	if not _tumbles():
		_rime = move_toward(_rime, 0.0, dt * 1.2)
		if state != "nod":      # 구르거나 코를 고는 소리는 그동안만 납니다
			Sound.stop_loop(0.12, "bear")
	_spread(dt)
	_make_room(dt)
	match state:
		"idle":
			if awake:
				_think(dt)
		"heed":
			_heed(dt)
		"warm":
			_bask(dt)
		"warn":
			_wind_up(dt)
		"strike":
			if move == "charge":
				_run(dt)
			elif move == "swipe":
				_swing(dt)
			elif move == "yawn":
				_exhale(dt)
			elif move == "flail":
				_thrash(dt)
			elif move == "roll":
				_tumble(dt)
			elif t >= float(_now().strike):
				enter("rest")
		"spin":
			_spin(dt)
		"rest":
			if t >= (float(_now().again.rest) if again else float(_now().rest)) or (t > 0.3 and world.romp.calling()):
				_idle()
		"reel":
			if gap <= 0.0:
				_idle()
		"nod":
			if t >= float(Rules.BEAR_MOVES.nod.time):
				_idle()
		"dead":
			_doze(dt)
	if state == "dead" or _tumbles():
		return
	for prop: Prop in world._near(position):      # 몸이 커서, 사람보다 멀찍이에서 바위에 막힙니다
		if prop.radius > 45.0:
			position = prop.push_out(position, 44.0)
	position = world.settle(position)


func _idle() -> void:
	lured = false
	again = false
	_startled = false
	hits = {}
	_pause = randf_range(rules.rest[0], rules.rest[1]) * (float(rules.eager) if merry > 0.0 else 1.0)
	enter("idle")


## 쫓을 사람: 꿀단지를 든 토비. 토비가 주저앉아 있으면 가까운 사람입니다.
func _fancy() -> Node2D:
	var toby := world.romp.toby()
	return toby if world.party.up(toby) else _closest()


func _closest() -> Node2D:
	var best: Node2D
	var least := INF
	for who in world.party.people():
		var d := Rules.span(who.position - position)
		if d < least:
			least = d
			best = who
	return best


func _think(dt: float) -> void:
	if world.romp.calling():
		_notice()
		return
	prey = _fancy() if world.hero.alive() else null
	if prey == null:
		return
	if _cozy_in <= 0.0 and only in ["", "warm"]:
		_fire = world.romp.campfire(position)
		if _fire != Vector2.INF:
			move = "warm"
			_basked = -1.0
			_cozy_in = _now().again
			world.flames.stoke(_fire, FETCH + float(_now().time) + 0.5)
			enter("warm")
			Sound.play("bear_sniff", -4.0, 0.06)
			return
	_pause -= dt
	_rush_in -= dt
	if _pause <= 0.0:
		var fit := _tantrum()
		if fit == "nod":
			_nap()
			return
		if fit != "":
			prey = world.hero
			_begin(fit)
			return
		if _sleepy():
			prey = world.hero
			_begin("yawn")
			return
		var near := _closest()
		var id := _pick(near, dt)
		if id != "":
			if id != "charge":
				prey = near
			_begin(id)
			return
	var d := Rules.span(prey.position - position)
	_turn_to(prey.position - position, rules.turn * dt)
	if d > radius + 60.0:
		_walk(dt, _around(prey.position), float(rules.lively) if merry > 0.0 else 1.0)


## 바닥에 남은 불 앞으로 가서 앉아 앞발을 쬡니다. 불 위에 서 있었으면 뒷걸음질해 물러앉습니다. 꿀단지가 오면 그리로 눈을 돌립니다.
func _bask(dt: float) -> void:
	if world.romp.calling():
		gap = 0.0
		_notice()
		return
	_turn_to(_fire - position, float(rules.turn) * 2.0 * dt)
	if _basked >= 0.0:
		if t - _basked >= float(_now().time):
			gap = 0.0
			merry = rules.merry      # 몸이 녹아 신이 납니다
			_idle()
		return
	var off := Rules.ground(position - _fire)
	var seat := _fire + Rules.screen((off.normalized() if off.length() > 1.0 else Vector2.UP) * PAWS)
	if position.distance_to(seat) > 8.0 and t < FETCH:
		_walk(dt, seat, minf(1.5, position.distance_to(seat) / (float(rules.speed) * dt)))
		return
	if off.length() > PAWS + 90.0:      # 길이 막혀 다 가지 못했으면 그만둡니다
		_cozy_in = 3.0
		_idle()
		return
	_basked = t
	open_up(_now().time, false, Vector2.ZERO)
	world.romp.basked()
	Sound.play("bear_huff", -9.0, 0.08)


## 지금 부릴 잠투정. 버둥거리기와 구르기를 번갈아 합니다. 없으면 "" 입니다.
func _tantrum() -> String:
	if only != "":
		return only if only in ["flail", "roll", "nod"] else ""
	if not cranky() or _fit_in > 0.0:
		return ""
	return "flail" if _tantrums % 2 == 0 else "roll"


## 지금 하품이 나오는지. 숨을 데도, 부를 토비도 없는 사람에게는 하지 않습니다.
func _sleepy() -> bool:
	if only != "":
		return only == "yawn"
	return sleepy() and _yawn_in <= 0.0 and world.romp.can_hide()


## 지금 시작할 장난. 아직 알맞은 것이 없으면 "" 이고, 그동안 쫓아갑니다.
func _pick(near: Node2D, dt: float) -> String:
	var wants := []
	if only == "warm":
		return ""
	elif only != "":
		wants = [only]
	elif _shown < rules.first.size():
		wants = [rules.first[_shown]]
		_stuck += dt
		if _stuck > 2.5:      # 보여 줄 자리가 나지 않으면 다음 것으로 넘어갑니다
			_stuck = 0.0
			_shown += 1
	else:
		wants = ["swipe", "slam"]
		wants.shuffle()
		if _rush_in <= 0.0:
			wants.push_front("charge")
	for id: String in wants:
		if _fits(id, near):
			return id
	return ""


func _fits(id: String, near: Node2D) -> bool:
	if id == "charge":      # 스스로 달려들 때는 바위를 들이받을 길로 가지 않습니다. 몰아넣는 것은 부르는 사람의 몫입니다
		var to := prey.position - position
		var wish := clampf(Rules.span(to) + float(Rules.BEAR_MOVES.charge.over), 300.0, Rules.BEAR_MOVES.charge.far)
		return Rules.span(to) < Rules.BEAR_MOVES.charge.far - 100.0 and world.romp.forecast(position, Rules.screen(Rules.ground(to).normalized()), wish)[1].is_empty()
	return near != null and Rules.span(near.position - position) < float(Rules.BEAR_MOVES[id].reach) - 36.0


func _begin(id: String) -> void:
	move = id
	_hasty = merry > 0.0
	_blows = 0
	_whiffed = false
	_bitten.clear()
	if only == "" and not lured and _shown < rules.first.size() and rules.first[_shown] == id:
		_shown += 1
		_stuck = 0.0
	aim()
	if id == "charge":
		_rush_in = randf_range(rules.rush[0], rules.rush[1])
		_measure()
	Sound.play("warn", -5.0, 0.1)
	if id == "yawn":
		_yawns += 1
		_yawn_in = randf_range(rules.yawn[0], rules.yawn[1])
		_inhaled = false
		_puff = 0.0
		world.gale.source = mouth(aimed())
		Sound.play("bear_yawn", 3.0, 0.03)
		return
	if id in ["flail", "roll"]:
		_tantrums += 1
		_fit_in = randf_range(rules.fit[0], rules.fit[1])
		world.romp.fussed()
		Sound.play("bear_whine", 1.0, 0.06)
		if id == "roll":
			_plot()
		return
	Sound.play("bear_huff", -5.0, 0.12)


## 꿀 냄새를 맡고 불려 가는 토비를 봅니다.
func _notice() -> void:
	again = false
	enter("heed")
	Sound.play("bear_sniff", -3.0, 0.06)


## 불려 가는 토비를 눈으로 좇습니다. 아직 위험하지 않아, 그동안 주인공이 걸어 다니며 줄을 맞춥니다. 사이에 바위가 있거나 너무 멀면 돌아서 다가옵니다.
func _heed(dt: float) -> void:
	if not world.romp.calling():
		_idle()
		return
	var hero := world.hero
	var toby := world.romp.toby()
	if world.romp.there() and not world.romp.screened(position):
		prey = hero
		lured = true
		_begin("charge")
	elif world.romp.screened(position) or Rules.span(hero.position - position) > 1000.0:
		_walk(dt, _around(hero.position), 1.4)
		_turn_to(hero.position - position, rules.turn * dt)
	else:
		_turn_to((toby.position if toby else hero.position) - position, float(rules.turn) * 1.6 * dt)


func _wind_up(dt: float) -> void:
	if not lured and not locked and move not in ["yawn", "flail", "roll"] and world.romp.calling():      # 하던 장난을 잊고 꿀단지를 봅니다. 이미 굳은 것과 나오는 하품은 그대로 하고, 잠투정하는 동안에는 꿀단지도 소용없습니다
		_notice()
		return
	var warn := _warn()
	if t < warn - _lock():
		if world.party.up(prey) and move != "flail":
			_turn_to(prey.position - position, (float(_now().turn) if move == "yawn" else float(rules.turn) * (2.4 if lured or again else 1.5)) * dt)
	elif not locked:
		locked = true
		if lured:
			world.romp.spring_aside(facing)
	if move == "charge":
		_measure()
		_dirt -= dt
		if _dirt <= 0.0:
			_dirt = 0.13
			world.splash(position - facing * 90.0, -facing, 3, 0.35, SnowArt.BURST)
	if move == "swipe" and warn - t <= SWAT:
		_whiff()
	if move == "yawn":
		_draw_in(dt)
	if t < warn:
		return
	enter("strike")
	match move:
		"charge":
			_ran = 0.0
			_dirt = 0.0
			_lap = 0.5      # 뒷발로 박차는 장부터 달려 나갑니다
			Sound.play("bear_swat", -1.0, 0.1)
		"slam":
			_smack()
		"swipe":
			_paw()
		"yawn":
			_puff = 0.0
			world.gale.blow(mouth(), facing, _now().arc, _now().force, _now().breath)
			world.shake(8.0)
			Sound.play("gale_out", 3.0, 0.03)
		"flail":
			_flop()
		"roll":
			_ran = 0.0
			_dirt = 0.0
			Sound.loop("bear_roll", 0.0, "bear", 0.0, true)


## 달려들 길을 잽니다. 줄이 굳기 전에는 겨눈 사람을 지나 그 너머까지이고, 바위나 마른 나무가 있으면 거기까지입니다.
func _measure() -> void:
	var now := _now()
	if not locked and world.party.up(prey):
		_wish = clampf(Rules.span(prey.position - position) + float(now.lure if lured else now.over), 300.0, now.far)
	var found := world.romp.forecast(position, _way(), _wish)
	_far = found[0]
	hits = found[1]


func _way() -> Vector2:
	return Rules.screen(Rules.ground(facing).normalized())


func _pace() -> float:
	return float(_now().speed) * (float(rules.lively) if merry > 0.0 else 1.0)


func _run(dt: float) -> void:
	var now := _now()
	var way := _way()
	var go := minf(_pace() * (1.0 if not hits.is_empty() else clampf((_far - _ran) / SLIDE, SPIN_ON if _returns() else 0.2, 1.0)) * dt, _far - _ran)
	_ran += go
	position += way * go
	_tire(go * float(rules.run))
	for who in bite({"shape": "lane", "from": position, "facing": facing, "near": 0.0, "far": Romp.SHOULDER, "wide": now.wide}, now.damage, now.push, position - way * 60.0, _bitten):
		_bitten[who] = true
	_dirt -= dt
	if _dirt <= 0.0:
		_dirt = 0.05
		world.splash(position - facing * 70.0, -facing, 4, 0.5, SnowArt.BURST)
		world.shake(2.5)
	if _ran < _far - 1.0:
		return
	var block := hits
	locked = false
	_nudge = NUDGE[0]
	world.romp.ran(lured, block)
	lured = false
	if block.is_empty():      # 들이받을 것이 없으면 엉덩방아를 찧으며 미끄러져 섭니다
		Sound.play("snow_slide", -14.0, 0.06)
		if _returns():
			_drift = way * _pace() * SPIN_ON
			enter("spin")
		else:
			enter("rest")
		return
	again = false
	_ring = -1.0
	_tire(rules.bump, true)
	if alive():
		open_up(rules.daze, true, -way)
		Sound.play("bear_groan", -1.0, 0.08)


## 달려와 멈춘 자리에 들어와 있던 사람은 튕기지 않고 옆으로 밀려납니다.
func _make_room(dt: float) -> void:
	if _nudge <= 0.0:
		return
	_nudge -= dt
	for who in world.party.people():
		var off := who.position - position
		if off == Vector2.ZERO or (who == world.hero and world.hero.state == "roll"):
			continue
		var need := float(who.get("radius")) + girth(off)
		if off.length() < need:
			who.position = world.settle(who.position + off.normalized() * minf(need - off.length(), float(NUDGE[1]) * dt))


## 이번에 헛디디면 한 번 더 올지.
func _returns() -> bool:
	return sleepy() and not again and world.hero.alive()


## 헛디딘 곰이 엉덩이로 미끄러지며 모루 쪽으로 돌아앉습니다. 그동안에는 위험하지 않고, 다 돌면 곧바로 한 번 더 벼릅니다.
func _spin(dt: float) -> void:
	if world.romp.calling():
		_notice()
		return
	var now: Dictionary = _now().again
	position += _drift * (1.0 - clampf(t / float(now.spin), 0.0, 1.0)) * dt
	_turn_to(world.hero.position - position, PI / float(now.spin) * dt)
	_dirt -= dt
	if _dirt <= 0.0:
		_dirt = 0.05
		world.splash(position - facing * 80.0, -facing, 4, 0.6, SnowArt.BURST)
	if t < float(now.spin):
		return
	if not world.hero.alive():
		enter("rest")
		return
	prey = world.hero
	again = true
	_begin("charge")


## 두 앞발로 땅을 칩니다. 바로 곁에 있던 사람은 떠밀려 나가고, 눈의 고리가 둘레로 퍼집니다.
func _smack() -> void:
	var now := _now()
	bite({"shape": "fan", "from": position, "facing": facing, "reach": now.reach, "arc": 360.0}, now.damage, now.push, position)
	_ring = now.reach
	_ring_at = position
	_rung.clear()
	for who in world.party.people():      # 안쪽에 있던 사람은 고리에 또 맞지 않습니다
		if Rules.span(who.position - position) < float(now.reach):
			_rung[who] = true
	locked = false
	world.quake(position + facing * 70.0, 13.0)
	for i in 14:
		var out := Rules.screen(Vector2.from_angle(TAU * i / 14.0))
		world.splash(position + out * float(now.reach) * 0.7, out, 4, 0.8, SnowArt.BURST)
	Sound.play("bear_smack", 0.0, 0.05)


func _spread_pace() -> float:
	var now: Dictionary = Rules.BEAR_MOVES.slam
	return (float(now.wave) - float(now.reach)) / float(now.spread)


func _spread(dt: float) -> void:
	if _ring < 0.0:
		return
	_ring += _spread_pace() * dt
	for who in bite(_wave(), Rules.BEAR_MOVES.slam.ring, 70.0, _ring_at, _rung):
		_rung[who] = true
	if int(_ring / 24.0) != int((_ring - _spread_pace() * dt) / 24.0):
		for i in 20:
			var out := Rules.screen(Vector2.from_angle(TAU * (i + randf()) / 20.0))
			world.splash(_ring_at + out * _ring, out, 1, 0.5, SnowArt.BURST)
	if _ring >= float(Rules.BEAR_MOVES.slam.wave):
		_ring = -1.0


## 앞발로 한 번 젓습니다.
func _paw() -> void:
	var now := _now()
	_blows += 1
	_gone = 0.0
	_between = randf_range(now.again[0], now.again[1])
	bite({"shape": "fan", "from": position, "facing": facing, "reach": now.reach, "arc": now.arc}, now.damage, now.push, position)
	for i in 7:
		var out := Rules.screen(Vector2.from_angle(Rules.ground(facing).angle() + deg_to_rad(float(now.arc)) * (i / 6.0 - 0.5)))
		world.splash(position + out * 190.0, out, 2, 0.6, SnowArt.BURST)
	world.shake(5.0)
	_whiffed = false
	if _blows == 2:
		locked = false


func _swing(dt: float) -> void:
	_gone += dt
	if _blows < 2:
		if _between - _gone > float(_now().lock) and world.party.up(prey):
			_turn_to(prey.position - position, float(rules.turn) * 1.2 * dt)
		if _between - _gone <= SWAT:
			_whiff()
		if _gone >= _between:
			_paw()
	elif _gone >= float(_now().strike):
		enter("rest")


# --- 하품 ---

## 입을 벌린 뒤 숨을 들이쉽니다. 바람이 드나드는 자리는 고개를 따라갑니다.
func _draw_in(dt: float) -> void:
	world.gale.source = mouth(aimed())
	if t < float(_now().open):
		return
	if not _inhaled:
		_inhaled = true
		world.gale.inhale(mouth(aimed()), _now().pull, _warn() - float(_now().open))
		Sound.play("gale_in", 2.0, 0.03)
	_puff -= dt
	if _puff <= 0.0:      # 둘레의 눈이 입으로 빨려 듭니다
		_puff = 0.05
		var from := _jaws() + Rules.screen(Vector2.from_angle(Rules.ground(facing).angle() + randf_range(-0.9, 0.9))) * randf_range(90.0, 190.0) + Vector2(0, randf_range(-20.0, 90.0))
		world.splash(from, (_jaws() - from).normalized(), 2, 0.55, BREATH)


## 숨을 내쉽니다. 숨의 머리가 닿은 데에 그대로 서 있던 사람은 한 번 맞고 날려 갑니다. 짐을 돌리고 버티는 토비는 맞지 않습니다.
func _exhale(dt: float) -> void:
	var now := _now()
	if t >= float(now.breath):
		locked = false
		world.romp.breathed()
		open_up(now.rest, false, Vector2.ZERO)
		enter("rest")
		return
	var toby := world.romp.toby()
	var but := _bitten.duplicate()
	if toby != null and toby.bracing():
		but[toby] = true
	for who in bite(_gust(minf(now.reach, float(now.front) * t)), now.damage, now.push, mouth(), but):
		_bitten[who] = true
		world.romp.snowed(who)
	world.shake(2.6)
	_puff -= dt
	if _puff <= 0.0:
		_puff = 0.045
		var half := deg_to_rad(float(now.arc)) * 0.5
		for i in 3:
			var way := Rules.screen(Vector2.from_angle(Rules.ground(facing).angle() + randf_range(-half, half)))
			world.splash(_jaws() + way * randf_range(0.0, 60.0), way, 2, 1.0, BREATH)


# --- 잠투정 ---

## 벌러덩 드러눕습니다. 둘레에 있던 사람은 깔려 밀려나고, 배가 드러나 틈이 납니다.
func _flop() -> void:
	var now := _now()
	bite({"shape": "fan", "from": position, "facing": facing, "reach": now.reach, "arc": 360.0}, now.damage, now.push, position)
	_kicks = 0
	_kick_in = 0.1
	_calmed = false
	world.quake(position, 14.0)
	for i in 16:
		var out := Rules.screen(Vector2.from_angle(TAU * i / 16.0))
		world.splash(position + out * float(now.reach) * 0.8, out, 4, 0.8, SnowArt.BURST)
	Sound.play("bear_smack", 1.0, 0.05)
	Sound.loop("bear_fuss", 1.0, "fuss", 0.0, true, true)
	open_up(float(now.time) + float(now.lump.fly), false, Vector2.ZERO)


## 네 발을 버둥거리며 눈덩이를 걷어찹니다. 걷어찬 것이 다 떨어지면 지쳐서 좁니다.
func _thrash(dt: float) -> void:
	var now: Dictionary = _now().lump
	for lump: Lump in _lumps.duplicate():
		if lump.step(dt):
			_lumps.erase(lump)
			_land(lump)
	if t < float(_now().time) and hp > 1.0:
		_kick_in -= dt
		if _kick_in <= 0.0:
			_kick_in = randf_range(now.every[0], now.every[1])
			_kick_lump()
	elif _lumps.is_empty():
		gap = 0.0
		_nap()
	elif not _calmed:
		_calmed = true
		world.romp.drowsing()


func _kick_lump() -> void:
	var now: Dictionary = _now().lump
	var lump := Lump.new()
	var to := _lump_to()
	world.people_layer().add_child(lump)
	lump.kick(position + Vector2(clampf(to.x - position.x, -130.0, 130.0), 0.0), 110.0, to, now.fly)
	_lumps.append(lump)
	_kicks += 1
	_hop = 0.0
	world.shake(3.0)
	world.splash(lump.position + Vector2(0, -90), (to - position).normalized(), 7, 0.8, SnowArt.BURST)
	Sound.play("snow_throw", -5.0, 0.14)


## 눈덩이가 떨어질 자리. 몇 개마다 하나는 주인공, 하나는 토비가 선 자리이고, 나머지는 주인공이 있는 쪽 둘레의 아무 데나입니다.
func _lump_to() -> Vector2:
	var now: Dictionary = _now().lump
	var hero := world.hero.position
	if _kicks % int(now.hunt) == 0:
		return hero
	var toby := world.romp.toby()
	if _kicks % 5 == 4 and world.party.up(toby):
		return toby.position
	var at := hero
	for i in 8:
		var out := Vector2.from_angle(Rules.ground(hero - position).angle() + randf_range(-2.0, 2.0))
		at = position + Rules.screen(out) * randf_range(now.near, now.far)
		if world.settle(at).distance_to(at) < 8.0 and _lumps.all(func(lump: Lump) -> bool: return Rules.span(lump.to - at) > float(now.reach) * 1.4):
			break
	return at


func _land(lump: Lump) -> void:
	var now: Dictionary = Rules.BEAR_MOVES.flail.lump
	bite(_spot(lump), now.damage, now.push, lump.to)
	for i in 9:
		var out := Rules.screen(Vector2.from_angle(TAU * i / 9.0))
		world.splash(lump.to + out * 26.0, out + Vector2(0, -0.5), 3, 0.85, SnowArt.BURST)
	world.shake(4.0)
	Sound.play("snow_hit_big", -7.0, 0.12)
	lump.queue_free()


func _drop_lumps() -> void:
	for lump in _lumps:
		if is_instance_valid(lump):
			lump.queue_free()
	_lumps.clear()


## 구를 길을 정합니다. 주인공 쪽으로 구르고, 그쪽이 바로 막혀 있으면 비켜 구릅니다.
func _plot() -> void:
	var angle := Rules.ground(world.hero.position - position).angle() + randf_range(-0.12, 0.12)
	var wish := Rules.span(world.hero.position - position) + float(Rules.BEAR_MOVES.roll.over)
	_path.clear()
	for turn: float in [0.0, 0.45, -0.45, 0.9, -0.9, 1.5, -1.5, 2.2, -2.2, PI]:
		var path := world.romp.tumble(position, Rules.screen(Vector2.from_angle(angle + turn)), wish)
		if _path.is_empty() or path[0].far > _path[0].far:
			_path = path
		if _path[0].far > 420.0:
			break
	_leg = 0
	_ran = 0.0
	_veer = 0.0
	_rolled = 0.0
	facing = _path[0].way.normalized()
	locked = true


## 데굴데굴 구릅니다. 길의 끝에 부딪히면 잠깐 찌그러졌다가 다음 토막을 구르고, 다 구르면 좁니다.
func _tumble(dt: float) -> void:
	var now := _now()
	if _veer > 0.0:
		_veer -= dt
		return
	var leg := _path[_leg]
	var go := minf(float(now.speed) * (1.0 if _leg > 0 else clampf(0.35 + t * 2.6, 0.0, 1.0)) * dt, float(leg.far) - _ran)
	_ran += go
	_rolled += go
	_rime = minf(_rime + go / 1500.0, RIME)
	position = leg.from + leg.way * _ran
	_tire(go * float(now.run))
	for who in bite({"shape": "lane", "from": position, "facing": leg.way, "near": 0.0, "far": float(now.body), "wide": now.wide}, now.damage, now.push, position - leg.way * 90.0, _bitten):
		_bitten[who] = true
		world.romp.snowed(who)
	_dirt -= dt
	if _dirt <= 0.0:
		_dirt = 0.04
		var side := Rules.screen(Rules.ground(leg.way).orthogonal())
		for hand: float in [-1.0, 1.0]:
			world.splash(position + side * hand * 120.0, side * hand - leg.way * 0.6, 3, 0.7, SnowArt.BURST)
		world.shake(3.0)
	if _ran < float(leg.far) - 1.0:
		return
	_bounce(leg)
	_leg += 1
	_ran = 0.0
	if _leg < _path.size():
		_bitten.clear()
		_veer = now.turn
		facing = _path[_leg].way.normalized()
		if _leg == _path.size() - 1:
			world.romp.drowsing()
		return
	locked = false
	_nudge = NUDGE[0]
	world.splash(position + Vector2(0, -150), Vector2.ZERO, 30, 1.1, SnowArt.BURST)      # 몸에 묻은 눈을 텁니다
	_nap()


## 굴러간 길의 끝. 바위는 들이받힌 것과 같이 상하고, 벽에서는 쿵 울립니다.
func _bounce(leg: Dictionary) -> void:
	facing = leg.way.normalized()
	if not leg.block.is_empty():
		world.romp.ran(false, leg.block)
		_tire(rules.bump)
	elif leg.wall:
		world.quake(position + leg.way * 110.0, 13.0)
		Sound.play("bear_bonk", -2.0, 0.05)
		for i in 6:
			world.splash(position + leg.way * 130.0 + Vector2(randf_range(-90.0, 90.0), randf_range(-190.0, -60.0)), Vector2.DOWN, 6, 0.6, SnowArt.BURST)
	else:
		Sound.play("snow_slide", -11.0, 0.06)
		world.splash(position + leg.way * 90.0, leg.way, 16, 0.9, SnowArt.BURST)


## 떼를 쓰다 지쳐 꾸벅 좁니다. 그동안은 틈입니다.
func _nap() -> void:
	move = "nod"
	locked = false
	_pats = 0
	_path.clear()
	if hp <= 1.0:      # 더 버틸 기운이 없으면 그대로 잠듭니다
		hp = 0.0
		fall(-facing, 0.0)
		return
	enter("nod")
	open_up(_now().time, false, Vector2.ZERO)
	world.romp.nodded()
	Sound.stop_loop(0.3, "fuss")
	Sound.stop_loop(0.15, "bear")
	Sound.loop("snore", -6.0, "bear", 0.85, true)


## 화들짝 깨어 땅을 칩니다.
func _startle() -> void:
	gap = 0.0
	_startled = true
	prey = world.hero
	world.romp.woke()
	_begin("slam")
	Sound.play("bear_wake", 0.0, 0.03)


## 그림에서 입이 있는 자리(화면). 뒷모습에서는 머리 너머입니다.
func _jaws() -> Vector2:
	return position + Vector2(facing.x * 150.0, -205.0 + facing.y * 40.0)


func _whiff() -> void:
	if not _whiffed:
		_whiffed = true
		Sound.play("bear_swat", 1.0, 0.08)


## 선 채로 꾸벅꾸벅 좁니다. 모습이 보이는 동안에는 사람이 그 몸을 뚫고 지나가지 않습니다.
func _doze(dt: float) -> void:
	if not visible:      # 이긴 뒤의 장면이 이 곰을 감추고 제 곰을 세웠습니다
		return
	if t > 0.8 and int((t - 0.8) / SNORE) != int((t - 0.8 - dt) / SNORE):
		Sound.play("mountain_snore", -12.0, 0.04)
	for who in world.party.people():
		var off := who.position - position
		var need := girth(off) if off != Vector2.ZERO else 0.0
		if off.length() < need:
			who.position = world.settle(position + off.normalized() * need)


## to 로 걸어갈 다음 자리. 앞에 바위가 있으면 곁으로 돌아갑니다.
func _around(to: Vector2) -> Vector2:
	var block := world.romp.between(position, to, 64.0)
	if block.is_empty():
		_side = 0
		return to
	var way := Rules.ground(to - position).normalized()
	if _side == 0:
		_side = -1 if way.cross(Rules.ground(block.at - position)) > 0.0 else 1
	return block.at + Rules.screen(Vector2(-way.y, way.x) * _side * (float(block.radius) + 110.0))


# --- 보이기 ---

func _show(moved: float) -> void:
	if _dizzy:
		_dizzy.follow(head * 0.94, gap if state == "reel" else 0.0, get_process_delta_time())
	figure.position = Vector2.ZERO
	figure.rotation = 0.0
	figure.scale = Vector2.ONE
	_pose(moved)
	figure.snow(_rime)
	if state == "nod" and _doze_mark == null:
		_doze_mark = Doze.new()
		add_child(_doze_mark)
	var beside := Vector2((1.0 if facing.x > -0.38 else -1.0) * DOZE.x, DOZE.y)
	if _doze_mark:
		_doze_mark.follow(state == "nod", beside, maxi(int(rules.deaf) - _pats, 0), int(rules.deaf), get_process_delta_time())
	var happy := alive() and state != "nod" and (merry > 0.0 or (state == "warm" and _basked >= 0.0))
	if happy and _cheer == null:
		_cheer = Cheer.new()
		add_child(_cheer)
	if _cheer:
		_cheer.follow(happy, beside + Vector2(0, -44), get_process_delta_time())      # 옆을 볼 때 얼굴을 가리지 않게 조는 표시보다 높이 둡니다
	# 주인공이 등 뒤에 있으면 몸이 조금 비쳐 바닥의 예고가 보입니다. 머리를 흔드는 동안에는 위험하지 않아 그대로입니다
	_veil = move_toward(_veil, 1.0 if state in ["reel", "dead"] else 1.0 - 0.34 * _covers(world.hero.position), get_process_delta_time() * 4.0)
	figure.modulate.a = _veil
	_drape.visible = figure.shown[0] not in ["flail", "roll"]      # 등을 대고 눕거나 몸을 말면 담요는 밑에 깔리고 말려 들어갑니다
	if _drape.visible:
		_drape.lay(figure, moved > 1.0, world.clock)
	_drape.modulate.a = _veil
	_drape.flash(_flash * _blink)
	_peek()


## 그 자리에 선 사람이 몸에 가려지는 정도 0~1.
func _covers(at: Vector2) -> float:
	var off := at - position
	return (1.0 - smoothstep(WIDE * 0.7, WIDE, absf(off.x))) * smoothstep(0.0, 24.0, -off.y) * smoothstep(-300.0, -220.0, off.y)


## 몸 뒤에 가려진 사람이 비쳐 보입니다.
func _peek() -> void:
	for who: Node2D in [world.hero, world.romp.toby()]:
		if who == null:
			continue
		var hidden := who.position.y < position.y and absf(who.position.x - position.x) < WIDE + 60.0 and who.position.y > position.y - 320.0
		if not _peeks.has(who):
			if not hidden:
				continue
			_peeks[who] = Figure.peeker()
			add_child(_peeks[who])
		_peeks[who].visible = hidden
		if hidden:
			who.figure.peek(_peeks[who], figure)


## pose 의 shot 째 장. 아직 그려지지 않은 자세는 서 있는 그림입니다.
func _frame(pose: String, shot := 0) -> void:
	var count := figure.columns(pose)
	figure.show_frame(pose if count > 0 else "stand", shot % maxi(count, 1), facing)


## 그림 안에 움직임이 있는 자세인지. 한두 장뿐이면 아닙니다.
func _drawn(pose: String) -> bool:
	return figure.columns(pose) > 2


## 되풀이하는 자세. 한 장에 sec 초입니다. 차례가 적혀 있으면 늘 SPEED 초입니다.
func _loop(pose: String, clock: float, sec := SPEED) -> void:
	var rows := _written(pose)
	var order: Array = range(maxi(figure.columns(pose), 1)) if rows.is_empty() else rows[0]
	_frame(pose, int(order[int(clock / (sec if rows.is_empty() else SPEED)) % order.size()]))


## 한 번 하는 자세. part 는 0 벼르기, 1 치기, 2 친 뒤이고 x 는 그 토막의 0~1 입니다.
func _phase(pose: String, part: int, x: float) -> void:
	var order := _order(pose, part)
	_frame(pose, int(order[clampi(int(x * order.size()), 0, order.size() - 1)]))


## 벼르다가 left 초 뒤에 치는 모습. 치는 첫 장을 EARLY 초 먼저 보여, 앞발이 닿는 장이 다치는 바로 그 순간에 나오게 합니다.
func _cock(pose: String, x: float, left: float) -> void:
	if left < EARLY and _order(pose, 1).size() > 1:
		_frame(pose, int(_order(pose, 1)[0]))
	else:
		_phase(pose, 0, x)


## 치는 모습. 첫 장은 벼르기의 끝에 이미 보였습니다.
func _blow(pose: String, x: float) -> void:
	var order := _order(pose, 1).slice(mini(1, _order(pose, 1).size() - 1))
	_frame(pose, int(order[clampi(int(x * order.size()), 0, order.size() - 1)]))


## 한 번 하는 자세의 part 째 토막에 보일 장의 차례. 적혀 있지 않으면 첫 장이 벼르기, 마지막 장이 친 뒤입니다.
func _order(pose: String, part: int) -> Array:
	var rows := _written(pose)
	if part < rows.size() and not rows[part].is_empty():
		return rows[part]
	var last := maxi(figure.columns(pose) - 1, 0)
	return [[0], [last] if last < 2 else range(1, last), [last]][part]


## BEATS 에 적힌 차례. 적혀 있지 않거나 시트에 없는 장이 적혀 있으면(표가 그림보다 먼저 왔을 때) 빈 목록입니다.
func _written(pose: String) -> Array:
	if not _beats.has(pose):
		var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BEATS)) if FileAccess.file_exists(BEATS) else {}
		var rows: Array = table.get(pose, [])
		var many := figure.columns(pose)
		_beats[pose] = rows if rows.all(func(row: Array) -> bool: return row.all(func(shot: float) -> bool: return shot < many)) else []
	return _beats[pose]


## 한 번 하고 마지막 장에서 멈추는 자세.
func _once(pose: String, x: float) -> void:
	_frame(pose, clampi(int(x * figure.columns(pose)), 0, maxi(figure.columns(pose) - 1, 0)))


func _pose(moved: float) -> void:
	_going = GOING if moved > 0.2 else _going - get_process_delta_time()
	match state:
		"heed":      # 꿀단지가 오는 것이 좋아 들썩입니다
			if moved > 0.2:
				_trot(moved, WALK_LAP, 12.0)
			else:
				_loop("stand", t)
				figure.position.y = -9.0 * absf(sin(t * 8.0))
		"warm":      # 두 앞발을 내밀고 온몸을 살랑살랑 흔듭니다
			if _basked >= 0.0:
				_loop("warm", t - _basked)
				if not _drawn("warm"):
					figure.position.x = roundf(3.0 * sin((t - _basked) * 6.0))
					figure.position.y = roundf(-2.0 + 2.0 * cos((t - _basked) * 12.0))
			elif moved > 0.2:
				_trot(moved, WALK_LAP, 12.0)
			else:
				_loop("stand", world.clock)
		"warn":
			match move:
				"charge":
					_loop("crouch", t)
					if not _drawn("crouch"):
						figure.position.x = sin(t * float(WIGGLE[1])) * float(WIGGLE[0]) * (0.5 + clampf(t / _warn(), 0.0, 1.0))
				"slam":
					if t < 0.16 and not _startled and not _drawn("slam"):
						_frame("crouch")
					else:
						_cock("slam", t / _warn(), _warn() - t)
					if _startled:      # 화들짝 튀어 오릅니다
						figure.position.y = -46.0 * sin(clampf(t / 0.26, 0.0, 1.0) * PI)
				"swipe":
					_cock("swipe", t / _warn(), _warn() - t)
				"flail", "roll":
					_fuss()
				"yawn":      # 숨이 차는 만큼 몸이 부풉니다
					if t > 0.16 or _drawn("yawn"):
						_cock("yawn", t / _warn(), _warn() - t)
					else:
						_frame("stand")
					var full := smoothstep(float(_now().open), _warn(), t)
					figure.scale = Vector2(1.0 + float(SWELL[0]) * full, 1.0 + float(SWELL[1]) * full)
					if locked:
						figure.position.x = sin(t * 61.0) * 1.6
		"strike":
			match move:
				"charge":
					if hits.is_empty() and _far - _ran < SLIDE * 0.75:
						_once("skid", 1.0 - (_far - _ran) / (SLIDE * 0.75))
					else:
						_trot(moved, RUN_LAP, 26.0)
				"slam":
					_blow("slam", t / float(_now().strike))
				"swipe":      # 젓고 나면 팔을 되돌려, 발을 든 채 둘째를 벼릅니다
					var cuts := _order("swipe", 1)
					var undone := floori((_gone - float(BACK[0])) / float(BACK[1]))
					if undone < 0:
						_blow("swipe", _gone / float(BACK[0]))
					elif undone < cuts.size():
						_frame("swipe", int(cuts[-1 - undone]))
					else:
						_cock("swipe", 1.0, _between - _gone)
				"yawn":      # 입술을 오므리고 내쉬는 만큼 몸이 줄어듭니다
					_blow("yawn", t / float(_now().breath))
					var full := 1.0 - smoothstep(0.0, float(_now().breath), t)
					figure.scale = Vector2(1.0 + float(SWELL[0]) * full, 0.97 + (float(SWELL[1]) + 0.03) * full)
					figure.position.x = sin(t * 47.0) * 1.6
				"flail":
					_hop += get_process_delta_time()
					_loop("flail", t * FUSSY, 0.2)
					figure.rotation = sin(t * 23.0) * (0.018 if _drawn("flail") else 0.035)
					figure.position.y = -12.0 * sin(clampf(_hop / 0.14, 0.0, 1.0) * PI)
				"roll":
					_ball(_rolled / BALL_LAP * TAU)
					if _veer > 0.0:      # 부딪혀 찌그러졌다가 펴집니다
						var x := sin(clampf(1.0 - _veer / float(_now().turn), 0.0, 1.0) * PI)
						figure.scale = Vector2(1.0 - 0.16 * x, 1.0 + 0.08 * x)
		"spin":      # 엉덩이로 빙글 돕니다
			_once("skid", 1.0)
			figure.position.y = -10.0 * sin(clampf(t / float(_now().again.spin), 0.0, 1.0) * PI)
		"rest":
			match move:
				"charge":
					_once("skid", 1.0)
				"slam":
					_phase("slam", 2, t / float(_now().rest))
				"yawn":      # 앞발로 눈을 비빕니다
					_loop("daze", t)
					if not _drawn("daze"):
						figure.position.x = sin(t * 15.0) * 3.0
				_:
					if t < 0.2 or _drawn("swipe"):
						_phase("swipe", 2, t / float(_now().rest))
					else:
						_loop("stand", world.clock)
		"reel":
			_loop("daze", t)
			if not _drawn("daze"):
				figure.rotation = sin(t * float(SWAY[1])) * float(SWAY[0])
		"nod":      # 고개가 조금씩 떨어지다가 퍼뜩 들립니다
			_loop("nod", t)
			if not _drawn("nod"):
				figure.position.y = roundf(7.0 * fposmod(t / 0.62, 1.0))
		"dead":      # 고개를 푹 떨군 채 숨만 쉽니다
			_phase("nod", 1, 0.0)
			figure.position.y = roundf(2.0 - 2.0 * cos(TAU * t / SNORE))
		_:
			if _going > 0.0:
				_trot(moved, WALK_LAP, 20.0 if merry > 0.0 else 10.0)      # 신이 나면 깡충거립니다
			else:
				_loop("stand", world.clock)


## 걷거나 달립니다. lap 은 한 바퀴에 가는 거리, high 는 튀는 높이입니다. 튀는 것이 그림 안에 있으면 신이 났을 때만 조금 더 튑니다.
func _trot(moved: float, lap: float, high: float) -> void:
	var was := _lap
	_lap = fposmod(_lap + moved / lap, 1.0)
	if _lap < was:
		Sound.play("bear_pad", -3.0 if high > 20.0 else -12.0, 0.1)
	var pose := "walk" if lap == WALK_LAP and figure.columns("walk") > 0 else "run"
	_frame(pose, int(_lap * figure.columns(pose)))
	if _drawn(pose):
		high = 10.0 if merry > 0.0 and lap == WALK_LAP else 0.0
	figure.position.y = -high * sin(_lap * PI)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2(0, 30), 168.0, Color(0.03, 0.02, 0.05, 0.34))


## 잠투정을 시작하는 몸짓: 눈을 비비며 칭얼대다가, 버둥거리기는 뒤로 기우뚱 넘어가고 구르기는 몸을 말고 앞뒤로 흔듭니다.
func _fuss() -> void:
	if t < FUSS:
		_loop("daze", t)
		figure.position.x = sin(t * 34.0) * (2.0 if _drawn("daze") else 7.0)
		return
	var x := clampf((t - FUSS) / (_warn() - FUSS), 0.0, 1.0)
	if move == "roll":
		_ball(sin((t - FUSS) * 9.0) * lerpf(0.15, 0.5, x))
		return
	_phase("slam", 0, 1.0)
	figure.rotation = (-0.05 + sin(t * 15.0) * 0.03 * (1.0 - x) - 0.30 * x * x * x) * (1.0 if facing.x >= 0.0 else -1.0)
	figure.position.y = -18.0 * sin(x * PI)


## 몸을 만 그림을 angle 만큼 굴린 모습. 한 바퀴를 장 수로 나눠(네 장이면 90도마다) 그리고, 나머지 각도만 돌려 그립니다. 왼쪽으로 구르는 그림은 뒤집혀 있어 거꾸로 돕니다.
func _ball(angle: float) -> void:
	var step := TAU / maxi(figure.columns("roll"), 1)
	var turn := roundi(angle / step)
	_frame("roll", posmod(turn, maxi(figure.columns("roll"), 1)))
	var rest := snappedf(angle - turn * step, PI / 8.0) * (-1.0 if facing.x < -0.38 else 1.0)
	figure.rotation = rest
	figure.position = BALL - BALL.rotated(rest)
