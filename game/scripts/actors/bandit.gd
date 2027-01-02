class_name Bandit
extends Actor
## 도적 졸개. 공격은 모두 "예고(warn) → 판정(strike)" 두 단계입니다.

var kind := "sword"
var rules: Dictionary
var seat := 0.0          # 둘러설 때의 자리(각도)
var awake := false
## 밀리지 않는 큰 몸. 부딪히면 주인공이 비켜납니다.
var solid := false
## 몰래 지나갈 수 있는 방의 적. 시야(Rules.SIGHT)로만 알아차립니다.
var sneaky := false
var noticed := 0.0       # 0 모름 ~ 1 들킴
var fooled := 0.0        # 동행의 변명에 넘어가 주인공을 보아도 모르는 남은 시간
var number := 0          # 맵 json 에 적힌 차례
var bout := 0            # 몇 번째 싸움의 적인지. 항복한 적은 다음 싸움으로 넘어가도 그 자리에 앉아 있습니다
var group := 0           # 한 명이 알아차리면 같은 무리가 함께 덤빕니다
## 두리번거리는 차례 [[볼 쪽(도. 0 오른쪽, 90 아래), 머무는 초], ...]. 되풀이합니다.
var watch: Array = []
var gaze := 0.0          # 지금 보는 쪽(바닥에서 잰 각도, 라디안)
var _watch_t := 0.0
var _turning := false    # 다른 차례로 바뀌어, 보던 쪽에서 새로 볼 쪽으로 돌아서는 중
var seated := false      # 앉아서 쉬는 중. 알아차리면 일어납니다
var _act := "rest"       # 앉아서 하는 몸짓(SIT)
var _act_t := 0.0
var _struck := false
var _wait := 0.0
## 예고하는 동안 방향이나 떨어질 자리를 굳혔는지. 바닥의 표시(floor_marks.gd)가 밝아집니다.
var locked := false
## 방금(또는 이제 막) 맞는 것: cut 칼날, hot 대검의 날, fire 불, bump 날아온 몸. 때리는 쪽(Fight)이 take 앞에 적습니다. 슬라임이 갈라질지 터질지를 이것으로 정합니다.
var wound := "cut"
## 맞았을 때 불티가 튀는 높이.
var core := 70.0
## 주인공과 겹쳤을 때 한 프레임에 비켜나는 거리. 하늘에서 떨어지는 슬라임은 조금씩 비켜나 순간이동처럼 보이지 않게 합니다.
var budge := INF
## 마지막으로 맞은 뒤 지난 시간. 맞고 있는 도적보다 옆의 도적이 먼저 덤빕니다.
var rested := 9.0
var _heavy_from := Vector2.ZERO
var _bumped := {}
## 주인공의 불(Rules.HERO_FIRE)이 몸에 붙어 있는 남은 시간. 다음에 다칠 때까지의 시간과, 몸에서 날리는 불티.
var afire := 0.0
var _sting := 0.0
var _cinder := 0.0
var _aglow := false
var _seared := 0.0        # 방금 덴 만큼의 붉은 번쩍임 1~0
var _off_fire := 9.0      # 주인공의 불을 마지막으로 밟은 뒤 지난 시간
var _blazing: BodyFire    # 몸에 붙은 불꽃. 처음 불이 붙을 때 만듭니다
## 숨 쉬는 때와 둘러보는 때. 여럿이 똑같이 움직이지 않게 선 자리로 어긋나게 합니다.
var _breath := 0.0
var _glance := -1.0       # 둘러보기 시작한 뒤의 시간. 음수면 둘러보지 않습니다
var _glance_in := 0.0     # 다음에 스스로 둘러보기까지
var _dizzy: Dizzy         # 휘청이는 동안 머리 위를 도는 별. 처음 휘청일 때 만듭니다
var pot: Pot              # 두목 노릇을 하는 졸개가 머리에 쓴 냄비. 다른 적은 없습니다
## 곧장 달려가야 할 길과 그 빠르기(rules.speed 의 배수). 다 갈 때까지 덤비지 않습니다(뒤에서 덮치러 비탈을 오름: world/kiln.gd). 맞으면 잊습니다.
var errand: Array[Vector2] = []
var haste := 1.0
## 아직 싸움터에 나오지 않은 적(가마 안에서 낮잠을 잠). 보이지 않고 맞지도 덤비지도 않지만, 싸움이 끝났는지 셀 때는 남은 적입니다.
var away := false:
	set(value):
		away = value
		visible = not value
var _mired := 0.0         # 물건에 걸려 제자리걸음을 한 시간
var hugs := false         # 걷다가 벽의 모서리에 닿으면 따라 미끄러지는지(Fight.settle 의 close). 끄면 느린 걸음은 모서리에 걸려 제자리걸음을 합니다
var _detour: Array[Vector2] = []      # 돌아가는 길
var _astray := 0.0        # 그 길로 들어선 뒤의 시간
var _tough := 0.0         # 이 적만의 체력(적의 줄의 {"hp": 86}). 0 이면 규칙의 값
## 활 든 적이 옮겨 다니며 쏘는 자리들(적의 줄의 {"cover": [[x, y], ...]}). 비어 있으면 거리만 지킵니다.
var cover: Array[Vector2] = []
var rushing := false      # 떨어진 자리에서 달려들며 베는 중입니다(rush)
var _rush_far := 0.0      # 달려가는 거리
var _kick := 0.0          # 다음 흙먼지까지
var _perch := -1          # 지금(또는 이제 갈) 자리의 차례
var _route: Array[Vector2] = []
var _shots := 0           # 그 자리에서 쏜 횟수
var _back := 0.0          # 항복하고 뒷걸음으로 더 물러날 거리
var _sat := -1.0          # 주저앉기 시작한 뒤의 시간. 음수면 아직 서 있습니다

const BREATH_FPS := 5.0
const GLANCE_FPS := 8.0
const SIT_FPS := 8.0
const CINDER := 0.035     # 불붙은 몸에서 불티 하나가 날리는 간격(큰 몸은 더 자주)
## 앉아서 하는 몸짓마다 쓸 장(assets/characters/<이름>/sit.png). 첫 장과 끝 장이 이어집니다. [처음, 끝]
const SIT := {
	"sword_E": {"rest": [6, 11], "talk": [0, 11], "laugh": [13, 22]},
	"sword_S": {"rest": [0, 13], "talk": [14, 21], "laugh": [14, 21]},
	"bow_E": {"rest": [0, 23]},
}
## 항복한 모습의 장(assets/characters/<이름>/yield.png. tools/art/bandit_yield_sheets.py 의 차례와 같습니다): 두 손을 들고 물러나기, 털썩 주저앉기, 앉아서 떨기. [처음, 장 수]
const YIELD := {"back": [0, 6], "flop": [6, 2], "sit": [8, 4]}
const YIELD_LAP := 21.0   # 뒷걸음치는 한 장에 가는 거리
const FLOP := 0.09        # 주저앉는 한 장의 시간
const TREMBLE_FPS := 6.0
const REEL_FPS := 9.0
const DETOUR := {"wait": 0.4, "time": 3.0}      # 물건에 걸려 제자리걸음을 이만큼 하면 돌아가는 길을 찾고, 그 길을 많아야 이만큼 따라갑니다(초)


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = Rules.SWORDSMAN if kind == "sword" else Rules.ARCHER
	hp = rules.hp
	radius = rules.radius
	add_child(figure)
	figure.setup(kind, false)
	if pot:
		rules = rules.merged(Rules.POT, true)
		hp = rules.hp
		pot.wear(self)
	if _tough > 0.0:
		rules = rules.merged({"hp": _tough}, true)
		hp = _tough
	_wait = randf_range(0.2, 0.7)
	_breath = fmod(position.x * 0.011, 1.6)
	_act_t = _breath
	_glance_in = 3.0 + fmod(position.x * 0.013, 3.0)


## 고개를 돌려 주위를 한 번 둘러봅니다. 그 그림이 없는 적은 그대로 서 있습니다.
func look_around() -> void:
	if Figure.frames(kind, "look") > 0 and pot == null:      # 고개를 돌리는 그림에는 냄비가 얹힐 자리를 재어 두지 않았습니다
		_glance = 0.0
	_glance_in = 6.0 + fmod(position.x * 0.013, 3.0)


## sec 초 동안은 스스로 둘러보지 않습니다.
func hold_still(sec: float) -> void:
	_glance = -1.0
	_glance_in = maxf(_glance_in, sec)


## way 를 보고 앉습니다. 앉은 그림(sit)이 있는 방향은 앞(S)과 옆(E)뿐입니다.
func sit(way: Vector2) -> void:
	seated = true
	facing = way
	head = 136.0


## 앉아서 할 몸짓을 바꿉니다: rest 쉼, talk 말함, laugh 웃음.
func act(what: String) -> void:
	if what != _act:
		_act = what
		_act_t = 0.0


## 벌떡 일어나 at 을 봅니다.
func rise(at: Vector2) -> void:
	if seated:
		seated = false
		head = 172.0
		air_speed = 190.0
	facing = (at - position).normalized()


func warning() -> bool:
	return state == "warn"


## 바닥에 그릴 예고. 판정과 같은 값을 줍니다. shape 는 fan(부채꼴이나 동그라미) 또는 lane(곧은 줄)입니다. 비어 있으면 종류마다 정해진 모양을 그립니다.
func marks() -> Array[Dictionary]:
	if rushing and state == "warn":
		return [{"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": _rush_far + float(Rules.RUSH.reach), "wide": Rules.RUSH.wide}]
	return []


func enter(next: String) -> void:
	super(next)
	if next not in ["warn", "strike", "rest"]:
		rushing = false


## 맵 json 에 적힌 꾸밈(적의 줄의 넷째 칸이 {} 일 때). 졸개는 {"pot": true} 로 냄비를 쓰고, {"nap": true} 로 아직 자고 있으며, {"cover": [...]} 의 자리를 옮겨 다니며 쏘고, {"hp": 86} 으로 체력을 따로 적습니다. 슬라임은 색과 크기를 정합니다.
func adorn(look: Dictionary) -> void:
	if look.get("pot", false):
		pot = Pot.new()
	away = look.get("nap", false)
	_tough = look.get("hp", 0.0)
	for pair: Array in look.get("cover", []):
		cover.append(Fight._point(pair))


## 쏘는 적의 겨눈 줄을 바닥에 그리는 길이.
func aims() -> float:
	return 640.0


## 싸움이 끝났는지 셀 때 세는 적인지. 남의 싸움에 끼어든 구경꾼(goblin.gd 의 guest)만 세지 않습니다.
func counts() -> bool:
	return true


## 한 번에 한 명씩 덤비는 차례(Fight.my_turn)를 기다리는 적인지.
func queues() -> bool:
	return kind == "sword"


## 넓게 돌아다니는 적인지. 길을 찾을 때(Fight.way_to) 막힌 자리로 치지 않습니다.
func roams() -> bool:
	return false


## 제 차례를 쥐고 있는지. 덤비고 난 뒤나 쓰러졌을 때는 다음 적에게 넘어갑니다.
func keeps_turn() -> bool:
	return state not in ["flung", "lie", "dead", "stagger", "rest", "reel", "yield"]


## 동행이 칼집으로 손목을 칠 수 있는 적인지. 손에 무기를 든 도적뿐이고, 이미 휘청이거나 넘어진 적은 치지 않습니다.
func wristy() -> bool:
	return kind in ["sword", "bow"] and (awake or not errand.is_empty()) and can_be_hit() and state not in ["reel", "flung"]


## 휘청이는 남은 시간. 휘청이지 않으면 0 입니다.
func dizzy() -> float:
	return maxf(0.0, Rules.CALL.reel - t) if state == "reel" else 0.0


## 머리 위를 지나가고 있어 주인공과 부딪히지 않는지.
func overhead() -> bool:
	return solid and air > 0.0


## 맞은 자리에서 튀는 것. count 와 power 는 세게 맞을수록 큽니다.
func spatter(way: Vector2, count: int, power: float) -> void:
	world.sparks(position + Vector2(0, -core), way, count, power)


## 맞을 때의 소리. "" 이면 때리는 무기의 소리 그대로입니다. 털이 두꺼운 곰만 둔한 소리가 납니다.
func thud(_heavy: bool) -> String:
	return ""


## way(화면의 방향) 쪽에서 다가오는 사람을 막는 몸의 반지름.
func girth(_way: Vector2) -> float:
	return radius


## 눈치채지 못한 채 베이면 한 번에 쓰러지는지.
func ambushable() -> bool:
	return not awake


## 예고가 얼마나 찼는지 0~1.
func ripe() -> float:
	return clampf(t / float(Rules.RUSH.warn if rushing else rules.warn), 0.0, 1.0)


func step(dt: float) -> void:
	if away:
		return
	step_body(dt)
	_wait = maxf(0.0, _wait - dt)
	rested += dt
	_breath += dt
	_act_t += dt
	if awake or sneaky or seated or state != "idle":
		_glance = -1.0       # 시야를 보여 주는 적은 고개를 돌리지 않습니다. 보이는 부채꼴과 눈길이 달라지기 때문입니다
	elif _glance >= 0.0:
		_glance += dt
		if _glance * GLANCE_FPS >= Figure.frames(kind, "look"):
			_glance = -1.0
	else:
		_glance_in -= dt
		if _glance_in <= 0.0:
			look_around()
	if sneaky and not awake:
		_watch(dt)
	var hero := world.hero
	var to := hero.position - position
	var before := position
	match state:
		"idle":
			if not errand.is_empty():
				_run_errand(dt)
			elif awake and hero.alive():
				if kind == "sword":
					_think_sword(dt, to)
				else:
					_think_bow(dt, to)
		"warn":
			if kind == "bow" and t < rules.warn - rules.lock:
				facing = to.normalized()
			if rushing:
				_take_aim(to)
			if ripe() >= 1.0:
				_struck = false
				enter("strike")
				if rushing:
					shove(facing, _rush_far)
					Sound.play("swing2", -1.0)
					return
				if kind == "sword":
					shove(facing, rules.lunge)
					Sound.play("swing2", -3.0)
				else:
					world.shoot(self, facing)
		"strike":
			if rushing:
				_charge(dt)
			elif kind == "sword" and not _struck and t >= 0.04:
				_struck = true
				if Rules.in_arc(position, facing, hero.position, hero.radius * 0.5, rules.reach, rules.arc):
					world.hero_hit(rules.damage, facing)
			if t >= (Rules.RUSH.time if rushing else (rules.strike if kind == "sword" else 0.15)):
				enter("rest")
		"rest":
			if t >= rules.rest:
				_wait = randf_range(0.1, 0.5)
				enter("idle")
		"stagger":
			if t >= rules.stagger:
				enter("idle")
		"reel":
			if t >= Rules.CALL.reel:      # 놓쳤습니다. 정신을 차리고 잠깐 뒤에 다시 덤빕니다
				_wait = 0.5
				enter("idle")
		"yield":
			_step_back(dt)
		"flung":
			world.domino(self, _bumped)
			if air == 0.0 and t > 0.1 and slide.length() < 60.0:
				enter("lie" if alive() else "dead")
		"lie":
			if t >= Rules.DOWN_TIME:
				_wait = 0.4
				enter("idle")
		"dead":
			figure.modulate.a = clampf(1.6 - t, 0.0, 1.0)
			if t > 1.6:
				world.remove(self)
				return
	_show(before.distance_to(position))
	if pot:
		pot.follow(dt)
	if _dizzy:
		_dizzy.follow(head, dizzy(), dt)


## 두리번거리기 시작한 지 time 초 뒤에 보는 쪽(도). tools/art/cave.py 의 gaze_at 과 같은 계산입니다.
static func gaze_at(list: Array, time: float) -> float:
	var whole := 0.0
	for i in list.size():
		whole += list[i][1] + absf(_gap(list[i][0], list[(i + 1) % list.size()][0])) / Rules.SIGHT.turn
	var left := fmod(time, whole)
	for i in list.size():
		if left < list[i][1]:
			return list[i][0]
		left -= list[i][1]
		var gap := _gap(list[i][0], list[(i + 1) % list.size()][0])
		if left < absf(gap) / Rules.SIGHT.turn:
			return list[i][0] + signf(gap) * left * Rules.SIGHT.turn
		left -= absf(gap) / Rules.SIGHT.turn
	return list[0][0]


## from 에서 to 로 도는 가까운 쪽의 각도(도). -180 이상 180 미만.
static func _gap(from: float, to: float) -> float:
	return fposmod(to - from + 180.0, 360.0) - 180.0


func set_watch(list: Array) -> void:
	watch = list
	gaze = deg_to_rad(gaze_at(watch, 0.0))
	facing = Vector2.from_angle(roundf(gaze / (PI / 2.0)) * PI / 2.0)


## 지금 보는 쪽에서 천천히 돌아서며 두리번거리는 차례를 바꿉니다. 때는 바로 0 부터 흘러, 여러 보초의 차례가 서로 맞습니다.
func turn_to(list: Array) -> void:
	watch = list
	_watch_t = 0.0
	_turning = true


## 보는 쪽에 맞춰 몸을 네 방향으로 돌립니다. 경계에서 몸이 떨리지 않게 조금 더 돌아야 넘어갑니다.
func _look_along() -> void:
	var off := absf(wrapf(gaze - facing.angle(), -PI, PI))
	if off > deg_to_rad(55.0):
		facing = Vector2.from_angle(roundf(gaze / (PI / 2.0)) * PI / 2.0)


## 몸과 다른 쪽을 볼 때 고개를 돌린 장. 앞을 보면 -1.
func _head() -> int:
	var off := rad_to_deg(wrapf(gaze - facing.angle(), -PI, PI))
	if absf(off) < 14.0 or Figure.frames(kind, "look") < 16:
		return -1
	var far := absf(off) > 26.0
	if absf(facing.y) > 0.5:
		return (4 if far else 2) if off < 0.0 else (10 if far else 8)
	# 옆모습은 화면 앞쪽(아래)을 보는 장만 있습니다
	return (6 if far else 3) if off * signf(facing.x) > 0.0 else -1


## 동행의 변명에 넘어갑니다. 하던 대로 다시 두리번거립니다.
func fool(sec: float) -> void:
	awake = false
	noticed = 0.0
	fooled = sec
	facing = Vector2.from_angle(roundf(gaze / (PI / 2.0)) * PI / 2.0)


func _watch(dt: float) -> void:
	if world.cinema.busy:       # 연출 동안에는 보초도 멈춥니다
		return
	fooled = maxf(0.0, fooled - dt)
	if not watch.is_empty() and state == "idle":
		if noticed <= 0.0:       # 무언가 보이면 고개를 멈추고 그쪽을 살핍니다
			_watch_t += dt
		var want := deg_to_rad(gaze_at(watch, _watch_t))
		if _turning:
			gaze = rotate_toward(gaze, want, deg_to_rad(Rules.SIGHT.turn * 2.0) * dt)
			_turning = absf(wrapf(want - gaze, -PI, PI)) > 0.01
		else:
			gaze = want
		_look_along()
	if alive() and world.sees_fallen(self):
		noticed = 1.0
	if alive() and fooled <= 0.0 and world.hero.alive() and world.sees(self, world.hero.position):
		noticed = minf(1.0, noticed + dt / Rules.SIGHT.notice)
	else:
		noticed = maxf(0.0, noticed - dt / Rules.SIGHT.forget)
	if noticed >= 1.0:
		awake = true
		world.spotted(self)


func _think_sword(dt: float, to: Vector2) -> void:
	facing = to.normalized()
	if world.my_turn(self):
		if Rules.span(to) <= rules.start:
			if not world.set_to(self):      # 맞은편의 짝이 다 올 때까지 겨누고 기다립니다
				return
			world.turn_used()
			enter("warn")
			Sound.play("warn", -8.0)
			return
		_walk(dt, world.hero.position)
		return
	# 차례가 아니면 둘러서서 천천히 돕니다.
	seat += dt * 0.25
	var spot := world.hero.position + Vector2(cos(seat), sin(seat) * Rules.SQUASH) * float(rules.stand)
	if position.distance_to(spot) > 14.0:
		_walk(dt, spot, 0.75)


## 떨어진 자리에서 달려들 채비를 합니다. 언제 누가 달려들지는 Fight._mind_rush 가 정합니다.
func rush() -> void:
	enter("warn")
	rushing = true
	_take_aim(world.hero.position - position)
	Sound.play("warn", -6.0)


## 달려들 쪽과 거리를 정합니다. 달려들기 조금 전에 굳습니다.
func _take_aim(to: Vector2) -> void:
	locked = state == "warn" and t >= Rules.RUSH.warn - Rules.RUSH.lock
	if not locked:
		facing = to.normalized()
		_rush_far = minf(to.length() + float(Rules.RUSH.past), Rules.RUSH.far + Rules.RUSH.past)


## 달려가는 동안. 스친 순간 한 번만 벱니다. 구르며 지나쳤으면 다시 맞지 않습니다.
func _charge(dt: float) -> void:
	locked = false
	var near := world.hero.position - position
	if not _struck and Rules.span(near) <= Rules.RUSH.reach + world.hero.radius:
		_struck = true
		world.hero_hit(rules.damage, facing)
	_kick -= dt
	if _kick <= 0.0 and t < Rules.RUSH.time * 0.7:      # 발밑에서 이는 흙먼지
		_kick = 0.045
		world.dust(position - facing * 14.0, 3)


## 길을 따라 곧장 달려갑니다. 사람이 막고 서 있으면 조금 못 미쳐서도 다 온 것으로 칩니다.
func _run_errand(dt: float) -> void:
	while not errand.is_empty() and position.distance_to(errand[0]) < (18.0 if errand.size() > 1 else 26.0):
		errand.remove_at(0)
	if not errand.is_empty():
		facing = (errand[0] - position).normalized()
		_walk(dt, errand[0], haste)


## 가려 주는 물건 곁의 자리들을 옮겨 다니며 쏩니다. 한 자리에서 몇 번 쏘거나 주인공이 다가오면 다른 자리로 달아납니다(값은 Rules.SNIPE).
func _snipe(dt: float, to: Vector2) -> void:
	var rule: Dictionary = Rules.SNIPE
	var d := Rules.span(to)
	if not _route.is_empty():      # 옮겨 가는 중
		while not _route.is_empty() and position.distance_to(_route[0]) < 12.0:
			_route.remove_at(0)
		if not _route.is_empty():
			facing = (_route[0] - position).normalized()
			_walk(dt, _route[0], rule.speed / float(rules.speed))
			return
		_wait = maxf(_wait, rule.settle)
	facing = to.normalized()
	if _wait > 0.0:
		return
	var clear := world.free_line(position, world.hero.position)
	if _perch < 0 or _shots >= rule.shots or not clear or d < rules.near or d > rules.far:
		var next := _pick_perch()
		if next != _perch:
			_perch = next
			_shots = 0
			_route = world.way_to(position, cover[next])
			return
		if not clear or d > rules.far:      # 어디서도 보이지 않습니다. 잠깐 뒤에 다시 봅니다
			_wait = 0.4
			return
	_shots += 1
	enter("warn")
	Sound.play("bow_draw", -6.0)


## 다음에 쏠 자리. 주인공이 보이고, 너무 가깝지도 멀지도 않고, 가는 길이 짧고, 다른 활 든 적이 없는 곳입니다.
func _pick_perch() -> int:
	var best := maxi(_perch, 0)
	var least := INF
	for i in cover.size():
		var gap := Rules.span(world.hero.position - cover[i])
		var cost := position.distance_to(cover[i]) * 0.4 + maxf(0.0, rules.near + 40.0 - gap) * 5.0 + maxf(0.0, gap - rules.far) * 3.0
		if i == _perch and _shots >= int(Rules.SNIPE.shots):
			cost += 260.0
		if not world.free_line(cover[i], world.hero.position):
			cost += 420.0
		var road := Geometry2D.get_closest_point_to_segment(world.hero.position, position, cover[i])      # 주인공의 곁을 스쳐 달아나지 않습니다
		cost += maxf(0.0, 150.0 - Rules.span(road - world.hero.position)) * 1.5
		for foe in world.foes:
			if foe != self and foe.kind == "bow" and foe.alive() and foe._perch >= 0 and foe._perch < foe.cover.size() and foe.cover[foe._perch].distance_to(cover[i]) < 120.0:
				cost += 500.0
		if cost < least:
			least = cost
			best = i
	return best


func _think_bow(dt: float, to: Vector2) -> void:
	if not cover.is_empty():
		_snipe(dt, to)
		return
	facing = to.normalized()
	var d := Rules.span(to)
	if d < rules.near and _wait > 0.0:
		_walk(dt, position - to.normalized().rotated(0.5) * 100.0)
	elif d > rules.far:
		_walk(dt, world.hero.position)
	elif _wait <= 0.0:
		enter("warn")
		Sound.play("bow_draw", -6.0)


func _walk(dt: float, spot: Vector2, pace := 1.0) -> void:
	var goal := spot if not (errand.is_empty() and _route.is_empty()) else world.hero.position
	if not _detour.is_empty():
		_astray += dt
		while not _detour.is_empty() and position.distance_to(_detour[0]) < 14.0:
			_detour.remove_at(0)
		if _astray > DETOUR.time or world.free_line(position, goal):
			_detour.clear()
		if not _detour.is_empty():
			spot = _detour[0]
	var way := (spot - position).normalized() + world.apart(self)
	var before := position
	var far := float(rules.speed) * pace * dt
	position = world.settle(position + way.limit_length(1.0) * far, hugs)
	if kind not in ["sword", "bow"]:
		return
	# 가마 같은 큰 물건 뒤로 밀려나면 곧장 걸어서는 나오지 못합니다. 제자리걸음을 하면 돌아가는 길을 찾습니다
	_mired = maxf(0.0, _mired + (dt if before.distance_to(position) < far * 0.4 and before.distance_to(spot) > 30.0 else -dt))
	if _mired > DETOUR.wait:
		_mired = 0.0
		_astray = 0.0
		_detour = world.way_to(position, goal)


## 그만 쫓고 다시 제 할 일을 합니다(Rules.WILD). 하던 동작은 끝까지 하고, 놀던 자리로 돌아갑니다.
func calm() -> void:
	awake = false


func can_be_hit() -> bool:
	return alive() and state != "lie" and not away


func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	if pot and not pot.off:
		damage *= rules.guard
		pot.ring(1.5 if heavy else 1.0)
	hp = maxf(0.0, hp - damage)
	rested = 0.0
	awake = true
	errand.clear()
	_route.clear()
	flash()
	if not alive() and world.gives_up(bout):      # 여기서는 아무도 죽지 않습니다. 무기를 놓치고 두 손을 듭니다
		world.tandem.knock(self, way, push, false, heavy)
	elif heavy or not alive():
		fling(way, maxf(push, 130.0))
	elif state == "strike" or (state == "warn" and ripe() >= rules.get("poise", 1.0)):
		pass  # 이미 휘두르기 시작했습니다
	elif state == "reel":
		pass  # 휘청이던 대로 휘청입니다
	else:
		shove(way, push)
		facing = -way.normalized()
		enter("stagger")


## 주인공의 불이 sec 초 동안 몸에 붙습니다. 이미 붙어 있으면 그만큼 다시 늘어납니다.
func catch_fire(sec: float) -> void:
	if alive():
		afire = maxf(afire, sec)


## 바닥에 깔린 주인공의 불을 밟고 있습니다. 막 밟기 시작했으면 true. 잠깐 벗어났다가 다시 밟은 것은 이어서 밟은 것으로 봅니다.
func tread_fire() -> bool:
	var fresh: bool = _off_fire > Rules.HERO_FIRE.again
	_off_fire = 0.0
	catch_fire(Rules.HERO_FIRE.cling)
	return fresh


## 몸의 어디에 불꽃이 붙는지 [몸의 뒤에 그릴 것, 앞에 그릴 것]. 몸이 사람과 다른 괴물은 바꿔 적습니다.
func burns() -> Array:
	return [BodyFire.BEHIND, BodyFire.FRONT]


## 몸에 붙은 불로 조금씩 다치고 불티가 날립니다. 화면이 멈춘 동안에는 부르지 않습니다.
func smolder(dt: float) -> void:
	_sting = maxf(0.0, _sting - dt)
	_seared = maxf(0.0, _seared - dt * 4.0)
	_off_fire += dt
	if _blazing:
		_blazing.follow(afire > 0.0 and alive(), _seared, state in ["flung", "lie", "dead"], dt)
	if afire <= 0.0:
		if _aglow:
			_aglow = false
			figure.light(0.0)
		return
	if _blazing == null:
		_blazing = BodyFire.new()
		_blazing.wear(self, burns())
	afire -= dt
	_aglow = true
	figure.light(0.42 + 0.06 * sin(world.clock * 23.0) + 0.4 * _seared)
	_cinder -= dt * radius / 20.0
	while _cinder < 0.0:
		_cinder += CINDER
		world.ember(position + Vector2(randf_range(-1.0, 1.0) * radius, -randf_range(0.15, 0.85) * head - air))
	if _sting <= 0.0 and alive():
		_sting = Rules.HERO_FIRE.tick
		sear(Rules.HERO_FIRE.floor if _off_fire < 0.1 else Rules.HERO_FIRE.burn)


## 불에 덴 만큼 다칩니다. 베인 것이 아니라서 움찔하거나 밀려나지 않습니다. 남은 체력이 다하면 쓰러집니다.
func sear(damage: float) -> void:
	if damage >= hp:
		take(hp, -facing, 130.0, false)
		return
	hp -= damage
	_seared = 1.0


func fling(way: Vector2, push: float) -> void:
	_bumped = {}
	facing = -way.normalized()
	shove(way, push)
	air_speed = clampf(push * 1.5, 220.0, 380.0)
	enter("flung")


func landed() -> void:
	if state == "flung" or _sat >= 0.0:
		Sound.play("fall", -4.0)
		world.dust(position, 10)


## 손목을 맞아 하던 공격을 놓치고 휘청입니다. way 는 밀려나는 쪽입니다.
func reel(way: Vector2, push: float) -> void:
	rested = 0.0
	awake = true
	errand.clear()
	_route.clear()
	locked = false
	flash()
	if pot:
		pot.ring(1.3)
	shove(way, push)
	facing = (world.hero.position - position).normalized() if world.hero.position != position else facing
	enter("reel")
	if _dizzy == null:
		_dizzy = Dizzy.new()
		add_child(_dizzy)


## 무기를 놓쳤습니다. 두 손을 들고 뒷걸음치다가 주저앉습니다. 세게 맞았으면(heavy) 맞은 쪽으로 미끄러지며 바로 주저앉습니다.
func give_up(way: Vector2, push: float, heavy: bool) -> void:
	hp = 0.0
	afire = 0.0
	locked = false
	seated = false
	head = 150.0
	facing = -way.normalized() if way != Vector2.ZERO else facing
	enter("yield")
	_sat = 0.0 if heavy else -1.0
	_back = 0.0 if heavy else Rules.CALL.shove
	_step = 0.0
	shove(way, clampf(push, 130.0, 210.0) if heavy else 26.0)
	if heavy:
		air_speed = 200.0


## 앞의 싸움에서 이미 진 적으로 세워 둡니다. 무기 없이 앉아서 떱니다.
func sit_beaten(way: Vector2) -> void:
	give_up(-way, 0.0, false)
	slide = Vector2.ZERO
	_back = 0.0
	_sat = 9.0


## 주저앉아 있는지. 두 손을 들고 뒷걸음치는 동안에는 아닙니다.
func beaten() -> bool:
	return state == "yield" and _sat > FLOP * YIELD.flop[1]


func _step_back(dt: float) -> void:
	if _sat >= 0.0:
		_sat += dt
		return
	if t < 0.16:      # 두 손을 번쩍 드는 짧은 틈
		return
	var was := position
	position = world.settle(position - facing * minf(150.0 * dt, _back))
	_back -= 150.0 * dt
	if _back <= 0.0 or was.distance_to(position) < 40.0 * dt:      # 다 물러났거나, 등이 무엇에 닿았습니다
		_sat = 0.0
		Sound.play("fall", -9.0)
		world.dust(position, 6)


func _show(moved: float) -> void:
	figure.lean = 0.0
	figure.squeeze = 1.0
	figure.blade = 0.8
	match state:
		"warn":
			figure.blade = lerpf(0.8, -2.3, minf(t * 6.0, 1.0))
			figure.lean = -0.12
			figure.position.x = sin(t * 70.0) * 1.2 * ripe()
			figure.show_frame("atk", 0 if t < 0.18 else 1, facing)
		"strike":
			figure.position.x = 0.0
			figure.blade = 0.9
			figure.lean = 0.2
			figure.show_frame("atk", 2, facing)
		"rest":
			figure.lean = 0.12
			figure.show_frame("atk", 2 if t < 0.25 else 3, facing)
		"stagger":
			figure.position.x = 0.0
			figure.lean = -0.25
			figure.show_frame("hurt", 0, facing)
		"reel":
			var shots := figure.columns("reel")
			figure.position.x = sin(t * 60.0) * 3.0 * maxf(0.0, 1.0 - t * 5.0)      # 맞은 순간에만 부르르 떱니다
			figure.lean = -0.25 + 0.1 * sin(t * 8.0)
			figure.show_frame("reel" if shots > 0 else "hurt", int(t * REEL_FPS) % maxi(shots, 1), facing)
		"yield":
			figure.position.x = 0.0
			figure.lean = -0.3
			var part: Array = YIELD.back if _sat < 0.0 else (YIELD.flop if _sat < FLOP * YIELD.flop[1] else YIELD.sit)
			var shot := stride(moved, YIELD_LAP, part[1]) if _sat < 0.0 else int(_sat / FLOP if _sat < FLOP * YIELD.flop[1] else (_sat + _breath) * TREMBLE_FPS) % int(part[1])
			figure.show_frame("yield" if figure.columns("yield") > 0 else "down", part[0] + shot, facing)
		"flung":
			figure.position.x = 0.0
			figure.lean = -minf(t * 7.0, 1.45)
			figure.show_frame("down", 0, facing)
		"lie", "dead":
			figure.lean = -1.45 if state == "dead" or t < Rules.DOWN_TIME - 0.2 else -0.5
			figure.show_frame("down", 1, facing)
		_:
			if moved > 0.2:
				figure.show_frame("walk", stride(moved, 24.0, 4), facing)
			elif seated:
				var moves: Dictionary = SIT[kind + ("_E" if absf(facing.x) > 0.5 else "_S")]
				var span: Array = moves.get(_act, moves.rest)
				figure.show_frame("sit", span[0] + int(_act_t * SIT_FPS) % (span[1] - span[0] + 1), facing)
			elif sneaky and not awake and _head() >= 0:
				figure.show_frame("look", _head(), facing)
			elif _glance >= 0.0:
				figure.show_frame("look", int(_glance * GLANCE_FPS), facing)
			else:
				figure.show_frame("idle", int(_breath * BREATH_FPS) % maxi(Figure.frames(kind, "idle"), 1), facing)
