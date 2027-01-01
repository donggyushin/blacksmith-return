class_name SnowLast
extends RefCounted
## 눈싸움의 마지막 판에만 있는 일(rules.gd 의 SNOW_BOUTS 에 last 를 적은 판. snowfight.gd 가 부릅니다). 어떻게 싸워도 리드와 토비는 눈사람이 되고 모루와 에일라만 남아, 큰 나무 밑의 장면(last_throw.gd)으로 이어집니다.
## 플레이어에게는 제가 한 일로 그렇게 된 것처럼 보여야 합니다. 그래서 그때마다 한 가지 일이 벌어지고, 까닭은 늘 눈앞에서 보입니다:
##   save    모루가 다 덮이려는 순간, 성한 토비가 몸을 날려 대신 맞고 눈사람이 됩니다. 에일라에게는 리드가 그럽니다. 지켜 낸 사람의 눈은 절반이 떨어집니다
##   brow    토비가 이미 눈사람이라 모루까지 눈사람이 되면, 리드가 눈썹을 그려 주러 왔다가 모루가 터뜨린 눈을 뒤집어씁니다
##   cheer   리드가 이미 눈사람이라 에일라까지 눈사람이 되면, 토비가 만세를 부르며 왔다가 에일라가 터뜨린 눈을 뒤집어씁니다
##   charge  시간이 다 되면 아직 성한 리드와 토비가 머리만 한 눈뭉치를 치켜들고 서로 달려듭니다. 하나뿐이면 남은 상대에게 달려들다 맞습니다
## 그래서 모루가 눈사람이면 토비도 눈사람이고, 에일라가 눈사람이면 리드도 눈사람입니다(most).

const SPOT := 0.20        # 눈뭉치가 이만큼 뒤에 닿을 것을 알아챕니다
const HUSH := 0.10        # 몸을 날리는 동안 세상이 흐르는 빠르기. 뛰어드는 사람만 제 빠르기로 날아옵니다
const LEAP := [1150.0, 0.34, 0.60]      # 날아오는 빠르기(바닥의 px)와, 걸리는 시간의 처음과 끝
const HOP := 62.0         # 날아오는 길의 가운데가 솟는 높이
const BEFORE := 54.0      # 막아서는 자리: 지킬 사람의 이만큼 앞
const AHEAD := 0.7        # 눈뭉치가 거기까지 오는 시간의 이만큼이 지나기 전에 발이 닿습니다
const MISSED := 0.5       # 막아섰는데 눈뭉치가 오지 않으면(다른 것과 부딪혀 터짐) 이만큼 서 있다가 그만둡니다
const PAUSE := 0.75       # 누가 눈사람이 되고, 놀리러 떠나기까지
const SIDE := Vector2(56, 30)           # 눈사람의 곁에 서는 자리. 여기 서면 리드의 손끝이 모루의 눈썹에 닿습니다
const STROLL := [190.0, 410.0, 150.0]   # 놀리러 오는 빠르기의 처음과 끝(멀수록 서두름), 다 와서 어슬렁거리는 빠르기
const BROWS := [0.75, 1.30]             # 눈썹을 하나씩 그리는 때
const READY := 1.65       # 리드가 이만큼 그리고 있어야 모루가 눈을 터뜨릴 수 있습니다. 두 눈썹을 다 그렸고, 말도 다 읽었을 때입니다
const FED_UP := 3.0       # 누르지 않아도 이때부터는 저절로 들썩이다가 터집니다
const GLOAT := 0.95       # 토비가 곁에 와서, 에일라가 터뜨리기까지
const LIFT := 0.95        # 큰 눈뭉치를 안아 들어 머리 위로 치켜들기까지
const CHARGE := 320.0     # 치켜들고 달리는 빠르기
const CRASH := 96.0       # 이만큼 가까워지면 부딪힙니다
const SNAP := 360.0       # 에일라가 달려오는 토비에게 던지는 거리
const WEARY := 7.0        # 어디에 걸려 닿지 못하면 이만큼 뒤에 제 눈뭉치에 깔립니다
## 대본(SCRIPT_day4.md 의 9번)의 말. 두 번째 것은 같은 일이 또 벌어졌을 때의 초안입니다.
const LINES := {
	"save": {"priest": ["저는 벽입니다!", "또, 또 벽입니다!"], "reed": ["어이쿠, 바람이……", "바람이 또 부네."]},
	"thanks": {"hero": "토비 님!", "elf": "리드 님!"},
	"brow": "가만있어 봐. 눈썹 그려 줄게.",
	"cheer": ["이겼습니다!", "제가 이긴……"],
	"charge": {"priest": "이건 가르침입니다!", "reed": "너한테는 안 져!"},
}

const NEEDS := [["reed", "stop"], ["reed", "dodge_sheathed"], ["reed", "knock"], ["priest", "shield"]]      # 이 판에만 있는 일에서 쓰는 시트(snowfight.gd 의 prepare)

var field: Snowfight
## 지금 벌어지는 일. 없으면 "".
var act := ""
## 카메라가 다가가 보는 자리와, 다가간 정도 0~1(snowfight.gd 의 view 와 closer).
var focus := Vector2.ZERO
var lean := 0.0
## 이 판에서 벌어진 일의 차례. 마지막 것이 판을 끝냈습니다(시험이 읽습니다).
var story: Array[String] = []
var _t := 0.0
var _phase := 0
var _who: SnowMind        # 뛰어들거나 다가가는 사람
var _whom: SnowKid        # 지켜 주거나 놀리려는 사람
var _ball: Snowball
var _way := Vector2.ZERO  # 그 눈뭉치가 날아오는 쪽(화면)
var _hush := HUSH
var _head := 0.0          # 뛰어드는 사람의 말풍선이 본디 떠 있던 높이
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _sec := 0.0
var _saves := {}          # 사람 → 대신 맞아 준 수
var _run := {}            # 달려드는 사람 → 눈뭉치를 안아 든 뒤의 시간
var _brows := Node2D.new()
var _drawn := 0


func setup(field_: Snowfight) -> void:
	field = field_
	field.tally.story = story
	focus = field.middle()
	_brows.draw.connect(_paint_brows)
	field.hero.who.add_child(_brows)


## 판을 접을 때.
func leave() -> void:
	_brows.queue_free()
	_land_feet()


## 이 사람에게 쌓일 수 있는 가장 많은 눈. 짝이 성한 동안에는 마지막 하나가 모자랍니다. 그 하나는 짝이 대신 맞습니다.
func most(kid: SnowKid) -> int:
	return Rules.SNOW.full - int(kid.id in ["hero", "elf"] and kid.mate().state != "frozen")


## 세상이 흐르는 빠르기.
func pace() -> float:
	return _hush if _leaping() else 1.0


func _leaping() -> bool:
	return act == "save" and _t < _sec


## 공중에 떠 있어, 둔덕과 다른 사람에게 밀리지 않고 다른 눈뭉치에도 맞지 않는지.
func flies(kid: SnowKid) -> bool:
	return kid == _who and _leaping()


## 지금은 던지지 않고 구경만 하는지.
func hushes(kid: SnowKid) -> bool:
	return act in ["brow", "cheer", "charge"] and not _run.has(kid)


## 구경하는 사람이 보는 자리.
func sight() -> Vector2:
	return focus


## 판이 끝난 뒤, 남은 두 사람이 마주 보는 쪽.
func glance(kid: SnowKid) -> Vector2:
	if kid.id not in ["hero", "elf"]:
		return Vector2.DOWN
	return ((_mind("elf") if kid == field.hero else field.hero).who.position - kid.who.position).normalized()


func step(dt: float) -> void:
	var real := dt / pace()
	_t += real
	if field.over():
		return
	match act:
		"":
			if field.hero.state == "frozen":
				_begin("brow", _mind("reed"), field.hero)
			elif _mind("elf").state == "frozen":
				_begin("cheer", _mind("priest"), _mind("elf"))
			elif field.clock >= float(field.rule("last")):
				_begin("charge")
			else:
				_watch()
		"save":
			_save()
		"brow":
			_brow(dt)
		"cheer":
			_cheer(dt)
		"charge":
			_charge(dt)
	lean = move_toward(lean, {"brow": 1.0, "cheer": 1.0, "charge": 0.45}.get(act, 0.0), real * 1.1)


func _begin(what: String, who: SnowMind = null, whom: SnowKid = null) -> void:
	act = what
	_t = 0.0
	_phase = 0
	_who = who
	_whom = whom
	story.append(what if who == null else "%s %s" % [what, who.id])


func _mind(id: String) -> SnowMind:
	return field._mind(id)


func _say(kid: SnowKid, text: String, stay := 1.6, after := 0.0) -> void:
	field.world.speech.say(kid.who, text, after, stay)


# --- 누가 눈사람이 될 때 ---

## 누가 눈사람이 됐습니다.
func froze(kid: SnowKid) -> void:
	_run.erase(kid)
	if _mind("reed").state == "frozen" and _mind("priest").state == "frozen":
		for other: SnowKid in [field.hero, _mind("elf")]:      # 함께 눈사람이 되어 있었으면 이때 털고 나옵니다
			if other.state == "frozen":
				other.thaw()
		_drawn = 0
		_brows.queue_redraw()
		field._finish("draw")


## kid 를 머리까지 파묻습니다. 그 자리에서 눈사람이 됩니다.
func _bury(kid: SnowKid) -> void:
	kid.safe = 0.0
	kid.snow = Rules.SNOW.full
	kid.tally.taken += Rules.SNOW.big
	field.world.coat.lay(kid.who, 1.0)
	field.world.puff(kid.who.position + Vector2(0, -60), 1.0, SnowArt.LOW)
	kid.freeze()


## 눈뭉치가 kid 에게 닿았습니다. 여기서 맡았으면 true.
func takes(ball: Snowball, kid: SnowKid) -> bool:
	if act == "save" and kid == _who:      # 막아선 뒤에는 어느 것이 닿든 대신 맞은 것입니다
		_take_it()
		return true
	if act == "charge" and _run.has(kid):
		_topple(kid as SnowMind)
		return true
	return false


# --- 대신 맞기 ---

## 다음 것을 맞으면 다 덮일 사람에게 날아가는 눈뭉치가 있으면, 성한 짝이 몸을 날립니다.
func _watch() -> void:
	for ball in field.balls:
		for kid: SnowKid in [field.hero, _mind("elf")]:
			var pal := kid.mate() as SnowMind
			if ball.thrower == null or ball.thrower.team == kid.team or kid.snow + (int(Rules.SNOW.big) if ball.big else int(Rules.SNOW.small)) <= most(kid) or pal.state in SnowKid.GROUNDED:
				continue
			var when := _meets(ball, kid)
			if when > 0.0:
				_leap(pal, kid, ball, when)
				return


## ball 이 kid 에게 닿기까지 남은 시간. 곧(SPOT 안에) 닿을 것이 아니면 0.
func _meets(ball: Snowball, kid: SnowKid) -> float:
	var off := Rules.ground(kid.who.position - ball.position)
	var speed := ball.velocity() - Rules.ground(kid.drift)
	var when := off.dot(speed) / maxf(speed.length_squared(), 1.0)
	if when < 0.03 or when > SPOT or kid.safe > when or kid.ducking():
		return 0.0
	if (off - speed * when).length() > float(Rules.SNOW.big_reach if ball.big else Rules.SNOW.reach) - 3.0 or ball.height_in(when) > float(Rules.SNOW.tall):
		return 0.0
	var at := ball.position + Rules.screen(ball.velocity() * when)
	if field.banks.any(func(bank: SnowBank) -> bool: return bank.stops(ball.position, at, ball.height_in(when))):
		return 0.0
	return when


## pal 이 when 초 뒤에 kid 에게 닿을 ball 의 길로 몸을 날립니다. 가까이에서 던진 것이면 세상을 더 느리게 해서, 언제나 눈뭉치보다 먼저 닿습니다.
func _leap(pal: SnowMind, kid: SnowKid, ball: Snowball, when: float) -> void:
	_begin("save", pal, kid)
	_ball = ball
	_way = Rules.screen(ball.velocity()).normalized()
	_from = pal.who.position
	var speed := ball.velocity().length()
	var before := minf(BEFORE, speed * when * 0.6)
	while before > 12.0 and ball.height_in(when - before / speed) > float(Rules.SNOW.tall) - 20.0:      # 높이 띄운 것은 머리 위로 지나가지 않게 더 바짝 붙습니다
		before -= 6.0
	_to = field.keep(ball.position + Rules.screen(ball.velocity() * (when - before / speed)))
	_sec = clampf(Rules.span(_to - _from) / LEAP[0], LEAP[1], LEAP[2])
	_hush = clampf((when - before / speed) * AHEAD / _sec, 0.02, HUSH)
	pal.seize()
	_head = pal.who.get("head")
	_saves[pal] = _saves.get(pal, 0) + 1
	_say(pal, LINES.save[pal.id][mini(_saves[pal], 2) - 1], 1.7)
	Sound.play("snow_throw", -3.0, 0.05)


func _save() -> void:
	var x := clampf(_t / _sec, 0.0, 1.0)
	if x < 1.0:
		_who.who.position = _from.lerp(_to, 1.0 - pow(1.0 - x, 1.7))
		return
	if _phase == 0:      # 발이 눈밭에 닿습니다. 지키려던 눈뭉치는 늘 이 뒤에 옵니다(_hush)
		_phase = 1
		_who.who.position = _to
		_land_feet()
		field.burst(_to, 4.0, Vector2.ZERO, 16, 0.6)
		Sound.play("snow_hit_big", -14.0, 0.08)
	if not is_instance_valid(_ball) or not field.balls.has(_ball):
		if _t > _sec + MISSED:
			_who.let_loose()
			act = ""


## 말풍선을 본디 높이로 내립니다.
func _land_feet() -> void:
	if _head > 0.0:
		_who.who.set("head", _head)
	_head = 0.0


func _take_it() -> void:
	var saved := _whom
	var by := _who
	act = ""
	field.shatter(by.who.position, 0.8, _way)
	field.world.freeze(0.10)
	field.world.shake(7.0)
	saved.snow = int(saved.snow / 2.0)
	field.world.coat.shake(saved.who, float(saved.snow) / Rules.SNOW.full)
	saved.safe = maxf(saved.safe, 0.8)
	_say(saved, LINES.thanks[saved.id], 1.1, 1.15)
	_bury(by)


# --- 눈썹 그려 주기, 만세 ---

## 눈사람이 된 whom 의 곁에서 who 가 설 자리. 온 쪽의 옆이고, 둔덕에 막혀 있으면 맞은편입니다.
func _beside(whom: SnowKid, who: SnowKid) -> Vector2:
	var side := 1.0 if who.who.position.x > whom.who.position.x else -1.0
	for way: float in [side, -side]:
		var at := whom.who.position + Vector2(SIDE.x * way, SIDE.y)
		if field.inside(at, 4.0) and not field.in_bank(at, 18.0):
			return at
	return whom.who.position + Vector2(0, 46.0)


func _brow(dt: float) -> void:
	focus = (_who.who.position + _whom.who.position) * 0.5 + Vector2(0, -50)
	if _phase < 2 or _t < READY:      # 리드가 코앞에 오기 전에는 들썩이기만 합니다
		_whom.loosened = minf(_whom.loosened, 0.88)
	match _phase:
		0:
			if _t > PAUSE and _who.state not in SnowKid.GROUNDED:
				_who.seize()
				_phase = 1
				_t = 0.0
				_to = _beside(_whom, _who)
				_sec = clampf(Rules.span(_to - _who.who.position) / 2.0, STROLL[0], STROLL[1])
		1:
			var far := Rules.span(_to - _who.who.position)
			if _who.tread(_to, STROLL[2] if far < 170.0 else _sec, dt) < 9.0 or _t > 5.0:
				_phase = 2
				_t = 0.0
				_say(_who, LINES.brow, 2.3)
		2:
			for i in BROWS.size():
				if _drawn == i and _t >= BROWS[i]:
					_drawn += 1
					_brows.queue_redraw()
					Sound.play("pen_stroke", -4.0, 0.1)
			if _t > FED_UP:
				_whom.loosened += dt * 1.1
			if _whom.loosened >= 1.0 and _t >= READY:
				_erupt()


func _cheer(dt: float) -> void:
	focus = (_who.who.position + _whom.who.position) * 0.5 + Vector2(0, -50)
	match _phase:
		0:
			if _t > PAUSE and _who.state not in SnowKid.GROUNDED:
				_who.seize()
				_phase = 1
				_t = 0.0
				_say(_who, LINES.cheer[0], 1.9)
		1:      # 그 자리에서 깡충깡충 뛰다가
			_whom.loosened = 0.15
			if _t > 0.9:
				_phase = 2
				_t = 0.0
				_to = _beside(_whom, _who)
				_from = _who.who.position
				_sec = clampf(Rules.span(_to - _from) / 1.7, STROLL[0], STROLL[1])
		2:      # 에일라에게 자랑하러 옵니다
			_whom.loosened = lerpf(0.15, 0.5, clampf(_t / 1.7, 0.0, 1.0))
			if _who.tread(_to, _sec, dt) < 9.0 or _t > 5.0:
				_phase = 3
				_t = 0.0
				_say(_who, LINES.cheer[1], 1.6)
		3:
			_whom.loosened = lerpf(0.5, 0.99, clampf(_t / GLOAT, 0.0, 1.0))
			if _t >= GLOAT:
				_erupt()


## 눈사람이 제 눈을 터뜨립니다. 코앞에 선 사람이 통째로 뒤집어씁니다.
func _erupt() -> void:
	var out := _whom
	var near := _who
	act = ""
	_drawn = 0
	_brows.queue_redraw()
	out.thaw()
	var way := (near.who.position - out.who.position).normalized()
	field.shatter(out.who.position, 1.3, way)
	field.world.puff(out.who.position + Vector2(0, -70), 1.5, SnowArt.LOW)
	field.world.freeze(0.12)
	field.world.shake(9.0)
	Sound.play("snow_hit_big", 0.0, 0.03)
	_bury(near)


# --- 마지막 돌진 ---

func _charge(dt: float) -> void:
	for id: String in ["priest", "reed"]:
		var kid := _mind(id)
		if not _run.has(kid) and kid.state not in SnowKid.GROUNDED and (id == "priest" or _t > 0.55 or _mind("priest").state == "frozen"):
			kid.seize()
			_run[kid] = 0.0
			_say(kid, LINES.charge[id], 1.9)
			Sound.play("snow_pack", -7.0)
	var spots: Array[Vector2] = []
	for kid: SnowMind in _run.keys():
		if not _run.has(kid):
			continue
		_run[kid] += dt
		var prey := _prey(kid)
		spots.append_array([kid.who.position, prey.who.position])
		var far := Rules.span(prey.who.position - kid.who.position)
		if _run[kid] > WEARY:
			_topple(kid)
			return
		if _run[kid] < LIFT or _run.get(prey, LIFT) < LIFT:      # 둘 다 치켜든 뒤에 함께 달려듭니다
			kid.who.facing = (prey.who.position - kid.who.position).normalized()
			continue
		if prey is SnowMind and not _run.has(prey):
			if far < SNAP and prey.state == "free":
				(prey as SnowMind).snap(kid)
		if far < (CRASH if _run.has(prey) else 118.0):
			if _run.has(prey):
				_crash(kid, prey as SnowMind)
			else:      # 코앞에서 발이 미끄러져 제 것에 깔립니다
				_topple(kid)
			return
		kid.tread(prey.who.position, CHARGE, dt)
	if not spots.is_empty():
		focus = spots.reduce(func(sum: Vector2, at: Vector2) -> Vector2: return sum + at, Vector2.ZERO) / spots.size() + Vector2(0, -50)


## 누구에게 달려드는지: 리드와 토비가 서로에게, 하나뿐이면 남은 상대에게.
func _prey(kid: SnowMind) -> SnowKid:
	var other := _mind("reed" if kid.id == "priest" else "priest")
	if other.state != "frozen":
		return other
	return _mind("elf") if kid.id == "priest" else field.hero


## 치켜든 눈뭉치가 제 머리 위에서 부서집니다.
func _topple(kid: SnowMind) -> void:
	_run.erase(kid)
	field.shatter(kid.who.position, 1.0)
	field.world.freeze(0.08)
	field.world.shake(7.0)
	_bury(kid)


## 둘이 온몸으로 맞부딪칩니다.
func _crash(a: SnowMind, b: SnowMind) -> void:
	_run.clear()
	var at := (a.who.position + b.who.position) * 0.5
	field.shatter(at, 1.6)
	field.world.puff(at + Vector2(0, -90), 1.9, SnowArt.LOW)
	field.world.freeze(0.14)
	field.world.shake(11.0)
	Sound.play("snow_clash", -2.0, 0.03)
	_bury(a)
	_bury(b)


# --- 몸짓 ---

## state 가 "act" 인 사람의 몸짓(snow_mind.gd).
func pose(kid: SnowMind) -> void:
	var body := kid.figure()
	match act:
		"save":
			_pose_leap(kid, body)
		"brow":
			if _phase == 1:
				kid.stride_pose()
			else:      # 손을 들어 이마에 쓱쓱. 그림은 오른쪽을 보는 것뿐이라, 오른쪽에 섰으면 뒤집습니다
				kid._play("knock", 7 if _t < 0.25 else [6, 3][int(_t * 7.0) % 2], Vector2.RIGHT)
				body.scale.x = 1.0 if kid.who.position.x < _whom.who.position.x else -1.0
		"cheer":
			var hop := absf(sin(_t * 9.5))
			kid._play("shield", 5 + int(_t * 9.0) % 6, Vector2.DOWN if _phase == 1 else kid.who.facing)
			body.position.y = -24.0 * hop
			if _phase == 3:
				kid.who.facing = (_whom.who.position - kid.who.position).normalized()
		"charge":
			_pose_charge(kid, body)


func _pose_leap(kid: SnowMind, body: Figure) -> void:
	var x := clampf(_t / _sec, 0.0, 1.0)
	var go := (_to - _from).normalized() if _to.distance_to(_from) > 30.0 else -_way
	if kid.id == "priest":      # 두 팔을 활짝 벌리고 옆으로 날아듭니다
		kid._play("shield", 2 + int(x * 3.9), -_way)
		body.rotation = 0.42 * signf(go.x) * (1.0 - x) * minf(absf(go.x) * 1.6, 1.0)
	elif x < 0.86:              # 외투 자락을 날리며 미끄러져 들어와
		kid._play("dodge_sheathed", 1 if x < 0.18 else 2 if x < 0.42 else 3 if x < 0.66 else 4, go)
	else:                       # 두 팔을 벌립니다
		kid._play("stop", 0, -_way)
	body.position.y = -HOP * sin(x * PI)
	if _head > 0.0:      # 말풍선도 함께 솟습니다
		kid.who.set("head", _head - body.position.y)


## 머리만 한 눈뭉치를 안아 들었다가 치켜들고, 뒤뚱거리며 달립니다.
func _pose_charge(kid: SnowMind, body: Figure) -> void:
	var t: float = _run.get(kid, 0.0)
	if t < LIFT:
		kid._play("heave", 0 if t < 0.36 else 1 if t < 0.66 else 2 if t < 0.78 else 3 + int(t * 8.0) % 2, kid.who.facing)
		return
	var step_ := kid._lap * TAU * 2.0
	kid._play("heave", 3 + int(kid._lap * 4.0) % 2, kid.who.facing)
	body.rotation = sin(step_) * 0.09
	body.position.y = -absf(sin(step_)) * 11.0


## 리드가 그려 준 눈썹. 모루가 앞을 보고 선 그림의 눈썹 위에 송충이처럼 굵게 덧그립니다. 안쪽으로 갈수록 처집니다.
func _paint_brows() -> void:
	const LINE := [-129, -129, -128, -128, -127, -126]      # 바깥에서 안쪽으로 2px 마다의 높이
	for i in _drawn:
		for k in LINE.size():
			_brows.draw_rect(Rect2(-14 + 2 * k if i == 0 else 12 - 2 * k, LINE[k], 2, 4), Color("1c1416"))


## 눈사람이 들썩이면 눈썹도 함께 들썩입니다.
func follow() -> void:
	_brows.visible = _drawn > 0 and field.hero.state == "frozen"
	_brows.position = field.hero.figure().position
