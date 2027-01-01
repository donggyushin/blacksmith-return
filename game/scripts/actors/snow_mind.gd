class_name SnowMind
extends SnowKid
## 눈싸움에서 스스로 움직이는 사람(리드, 에일라, 토비). 사람마다 다른 것은 rules.gd 의 SNOW_FOLK 에 적습니다.
## 하는 일의 차례: 옆으로 옮겨 다님 → 멈춰서 젖힘(맞힐 때) → 던짐 → 세 번 던지면 눈을 풂(가장 맞기 쉬운 때). 짝이 눈사람이 되면 달려가 털어 줍니다.
## 날아오는 것은 마음대로 움직이는 동안에만 보고 비킵니다. 젖히거나 눈을 푸는 동안에는 비키지 못합니다.

const PUSH := 1500.0      # 속도가 붙고 줄어드는 빠르기
const DASH := 440.0       # 몸을 던져 비키는 빠르기와 시간
const DASH_TIME := 0.32
const LAP := 205.0        # 달리기 한 바퀴에 가는 거리
const LATE := 0.42        # 이만큼 안에 맞을 것만 보고 비킵니다

var rules: Dictionary
var foe: SnowKid          # 노리는 상대
## 젖히는 동안 겨누고 있는 자리. 에일라의 것은 바닥에 보입니다(snowfight.gd).
var aim := Vector2.ZERO
var lob := false
var _nth := 0             # 연달아 던지는 것 가운데 몇째인지
var _goal := Vector2.INF
var _goal_t := 0.0
var _rest := 0.0
var _vel := Vector2.ZERO
var _lap := 0.0
var _look_in := 0.0
var _dodge_wait := 0.0
var _dash := Vector2.ZERO
var _dash_t := 0.0
var _rescue_in := 0.0
var _den_t := 0.0         # 눈을 풀 자리를 찾아가는 동안
var _quick := false       # 빈틈을 보고 급히 던지는 중인지
var _noticed := {}        # 사람 → 이미 본 빈틈이 시작된 때


## seat 은 판이 열릴 때 서는 자리입니다. 다른 데 있었으면 그리로 달려갑니다.
func begin(seat: Vector2) -> void:
	rules = (Rules.SNOW_FOLK[id] as Dictionary).duplicate(true)
	if team == 1:
		var pace: Dictionary = Rules.SNOW_BOUTS[field.bout()]
		rules.scoop *= pace.scoop
		for i in 2:
			rules.rest[i] *= pace.rest
			rules.quick[i] *= pace.quick
	_look_in = 0.0
	_goal = seat if who.position.distance_to(seat) > 40.0 else Vector2.INF
	_goal_t = who.position.distance_to(seat) / float(rules.speed) + 0.4
	_rest = maxf(randf_range(0.9, 1.9), minf(_goal_t, 5.0))      # 제 자리에 닿기 전에는 멈춰 서서 던지지 않습니다


func step(dt: float) -> void:
	super(dt)
	_dodge_wait -= dt
	_rest -= dt * (2.2 if foe and (foe.still() or foe.hands == 0) else 1.0)      # 멈춰 있거나 빈손인 사람을 보면 서두릅니다
	_look_in -= dt
	if _look_in <= 0.0 or foe == null or foe.state == "frozen":
		_look_in = randf_range(1.0, 1.9)
		_choose()
	match state:
		"free":
			_mind(dt)
			if state == "free":
				_walk(dt)
		"wind":
			if foe == null:
				enter("free")
			else:
				if t < _windup() - 0.08:      # 놓기 바로 앞에는 겨눈 데를 바꾸지 못합니다. 그때 쪽을 바꾸면 비켜 갑니다
					_track()
				who.facing = (aim - who.position).normalized()
				if t >= _windup():
					_loose()
		"toss":
			if _nth > 0:      # 연달아 던지는 중입니다
				if foe == null or foe.state == "frozen":
					_nth = 0
				elif t >= 0.06:
					enter("wind")
					_track()
			elif t >= float(rules.after) * (1.3 if big else 1.0):
				_rest = randf_range(rules.rest[0], rules.rest[1])
				_goal = Vector2.INF
				enter("free")
		"scoop":
			if t >= _scoop_time():
				hands = Rules.SNOW.hands
				_rest = randf_range(0.15, 0.5)
				_goal = Vector2.INF
				enter("free")
		"brush":
			_brush(dt)
		"frozen":
			if loosened >= 1.0:
				thaw()
	if state != "free":
		_vel = Vector2.ZERO


func _windup() -> float:
	return float(rules.quick[3]) if _quick else float(rules.again) - 0.06 if _nth > 0 else float(rules.wind) * (1.75 if big else 1.0)


func _scoop_time() -> float:
	return rules.scoop


## 다음에 노릴 상대. 가깝거나 멈춰 있는 사람이고, 짝이 이미 노리는 사람은 되도록 피합니다.
func _choose() -> void:
	var best: SnowKid = null
	var least := INF
	for kid in field.kids:
		if kid.team == team or kid.state == "frozen":
			continue
		var score := Rules.span(kid.who.position - who.position) * 0.5 + randf() * 240.0 - (float(rules.hero) if kid == field.hero else 0.0)
		if kid.still():
			score -= 160.0
		var other := mate() as SnowMind
		if other and other.foe == kid and other.state != "frozen":
			score += 170.0
		if score < least:
			least = score
			best = kid
	foe = best


func _mind(dt: float) -> void:
	_watch()
	if _dash_t > 0.0 or foe == null:
		return
	var other := mate()
	if other and other.state == "frozen" and not field.over():
		_rescue_in -= dt
		if _rescue_in <= 0.0:
			_goal = _beside(other)
			_goal_t = 0.5
			var far := Rules.span(other.who.position - who.position)
			if who.position.distance_to(_goal) < 16.0 or far < float(Rules.SNOW.brush_near[0]) + 12.0 or far < float(Rules.SNOW.brush_near[1]) - 6.0 and _vel.length() < 50.0:
				enter("brush")
				field.say(self, "rescue", 0.6)
			return
	else:
		_rescue_in = randf_range(0.35, 0.95)
	if hands == 0:
		if _den_t <= 0.0:
			_den_t = 0.95
			_goal = _den()
			_goal_t = 0.95
		_den_t -= dt
		if _den_t <= 0.0 or (_goal != Vector2.INF and who.position.distance_to(_goal) < 16.0):
			_den_t = 0.0
			who.facing = (foe.who.position - who.position).normalized()
			enter("scoop")
			Sound.play("snow_pack", -15.0, 0.1)
		return
	var open := _opening()
	if open:
		foe = open
		_quick = true
		lob = false
		big = false
		_nth = 0
		enter("wind")
		_track()
		field.say(self, "quick", 0.5)
		return
	if _rest <= 0.0 and not (team == 1 and field.calm()):
		var far := Rules.span(foe.who.position - who.position)
		if far > 880.0:
			_rest = 0.3
			_goal = Vector2.INF
			return
		lob = false
		if field.blocked(who.position, foe.who.position):
			if randf() < float(rules.lob):
				lob = true
			else:      # 둔덕 뒤에 숨은 사람은 옆으로 돌아가서 봅니다
				_rest = 0.3
				_goal = _flank()
				_goal_t = 1.2
				return
		big = not lob and far < 560.0 and randf() < float(rules.big)
		_nth = 0
		_quick = false
		enter("wind")
		_track()
		return


## 눈을 푸느라(짝을 터느라) 멈춰 선 상대. 한 번 본 빈틈은 다시 보지 않습니다. 둔덕에 가려 있으면 보이지 않습니다.
func _opening() -> SnowKid:
	for kid in field.kids:
		if kid.team == team or not kid.state in ["scoop", "brush"] or kid.t < float(rules.quick[2]) or kid.t > 0.30:
			continue
		var since := field.clock - kid.t
		if absf(_noticed.get(kid, -9.0) - since) < 0.3:
			continue
		_noticed[kid] = since
		if randf() < float(rules.quick[0 if kid == field.hero else 1]) and Rules.span(kid.who.position - who.position) < float(rules.quick[4]) and not field.blocked(who.position, kid.who.position):
			return kid
	return null


## 겨눌 자리를 고칩니다. 달리는 쪽을 미리 짚는 몫은 사람마다 다릅니다.
func _track() -> void:
	var at := foe.who.position
	var flight := Rules.span(at - who.position) / float(Rules.SNOW.lob[2] if lob else Rules.SNOW.big_speed if big else Rules.SNOW.speed)
	aim = at + foe.drift * (flight + 0.05) * (0.7 if big else float(rules.fan[_nth]))


func _loose() -> void:
	var off := Vector2.from_angle(randf() * TAU) * float(rules.miss) * sqrt(randf())
	throw_at(aim + Rules.screen(off), big, lob)
	_nth = _nth + 1 if not big and not lob and not _quick and hands > 0 and _nth + 1 < rules.fan.size() else 0
	_quick = false


## 짝의 곁에 서서 눈을 털어 줍니다. 맞으면 그쳤다가 다시 털고, 턴 만큼은 남습니다.
func _brush(dt: float) -> void:
	var other := mate()
	if other == null or other.state != "frozen" or Rules.span(other.who.position - who.position) > float(Rules.SNOW.brush_near[1]) + 20.0:
		enter("free")
		return
	brush(dt)
	if other.loosened >= 1.0:
		enter("free")


func _beside(other: SnowKid) -> Vector2:
	var away := Vector2.ZERO
	for kid in field.kids:
		if kid.team != team and kid.state != "frozen":
			away += Rules.ground(other.who.position - kid.who.position).normalized()
	var best := who.position
	var least := INF
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		var at := other.who.position + Rules.screen(way * float(Rules.SNOW.brush_near[0]))
		var cost := Rules.span(at - who.position) - way.dot(away) * 40.0 + absf(way.y) * 30.0
		if field.inside(at, 10.0) and not field.in_bank(at, 18.0) and cost < least:
			least = cost
			best = at
	return best


# --- 걷기 ---

func _walk(dt: float) -> void:
	_dash_t -= dt
	_goal_t -= dt
	if _dash_t > 0.0:
		_vel = Rules.screen(_dash) * DASH * (0.55 + 0.45 * _dash_t / DASH_TIME)
	else:
		if _goal == Vector2.INF or _goal_t <= 0.0 or who.position.distance_to(_goal) < 14.0:
			_wander()
		var way := Rules.ground(_goal - who.position)
		var want := Rules.screen(way.normalized()) * float(rules.speed) if way.length() > 8.0 else Vector2.ZERO
		_vel = _vel.move_toward(want, PUSH * dt)
	var before := who.position
	who.position = field.world.settle(who.position + _vel * dt, true)
	var went := who.position - before
	if went.length() > 0.3 * _vel.length() * dt and went.length() > 0.2:
		who.facing = who.facing.slerp(went.normalized(), 1.0 - exp(-16.0 * dt)).normalized() if who.facing.dot(went) > -0.9 * went.length() else went.normalized()
	elif _vel.length() > 60.0:      # 막혔습니다. 다른 데로 갑니다
		_goal_t -= dt * 4.0
	_lap = fposmod(_lap + went.length() / (LAP * who.get("stride")), 1.0)


## 다음에 옮겨 설 자리. 상대와 알맞게 떨어지고, 상대가 보기에 옆으로 움직이며, 짝과 겹치지 않는 데입니다.
func _wander() -> void:
	var here := who.position
	var enemy := foe.who.position if foe else field.middle()
	var toward := Rules.ground(enemy - here).normalized()
	var other := mate()
	var best := here
	var most := -INF
	for i in 16:
		var way := Vector2.from_angle(randf() * TAU)
		var at := here + Rules.screen(way * randf_range(140.0, 300.0))
		if not field.inside(at, 36.0) or field.in_bank(at, 18.0):
			continue
		var far := Rules.span(at - enemy)
		var worth := -absf(far - clampf(far, rules.near, rules.far)) * 1.3 - absf(way.dot(toward)) * 110.0 + randf() * 70.0
		if other:
			worth -= maxf(0.0, 200.0 - Rules.span(at - other.who.position)) * 0.9
		for kid in field.kids:
			if kid.team != team and kid != foe and kid.state != "frozen":
				worth -= maxf(0.0, float(rules.near) * 0.8 - Rules.span(at - kid.who.position)) * 0.8
		worth -= maxf(0.0, (at.x - field.middle().x) * (1.0 if team == 0 else -1.0)) * 0.22      # 제 편 쪽에서 놉니다
		if worth > most:
			most = worth
			best = at
	_goal = best
	_goal_t = randf_range(0.9, 1.5)


## 눈을 풀 자리. 가까운 둔덕의 뒤이고, 없으면 상대에게서 조금 물러난 데입니다.
func _den() -> Vector2:
	var enemy := foe.who.position
	var best := Vector2.INF
	var least := 420.0
	for bank in field.banks:
		if not bank.standing():
			continue
		var back := Rules.screen(Rules.ground(bank.position - enemy).normalized() * (SnowBank.DEEP + 34.0))
		var at := bank.position + back
		var far := Rules.span(at - who.position)
		if far < least and field.inside(at, 10.0) and not field.taken(at, self) and Rules.span(at - enemy) > 240.0:
			least = far
			best = at
	if best != Vector2.INF:
		return best
	var away := Rules.ground(who.position - enemy).normalized()
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.7, -1.7]:
		var at := who.position + Rules.screen(away.rotated(turn) * 110.0)
		if field.inside(at, 20.0) and not field.in_bank(at, 18.0):
			return at
	return who.position


## 둔덕에 가리지 않고 상대가 보이는 자리.
func _flank() -> Vector2:
	for i in 14:
		var at := who.position + Rules.screen(Vector2.from_angle(randf() * TAU) * randf_range(120.0, 320.0))
		if field.inside(at, 30.0) and not field.in_bank(at, 18.0) and Rules.span(at - foe.who.position) > float(rules.near) * 0.7 and not field.blocked(at, foe.who.position):
			return at
	return who.position


## 날아오는 것을 보고 비킵니다. 눈뭉치마다 한 번만 정합니다.
func _watch() -> void:
	for ball in field.balls:
		if ball.thrower.team == team or ball.judged.has(self):
			continue
		var off := Rules.ground(who.position - ball.position)
		var speed := ball.velocity() - Rules.ground(_vel)
		var when := off.dot(speed) / maxf(speed.length_squared(), 1.0)
		if when < 0.04 or when > LATE:
			continue
		if (off - speed * when).length() > (Rules.SNOW.big_reach if ball.big else Rules.SNOW.reach) + 14.0:
			continue
		ball.judged[self] = true
		if _dodge_wait > 0.0 or randf() > float(rules.dodge):
			continue
		var side := ball.velocity().normalized().orthogonal()
		if side.dot(off) < 0.0:
			side = -side
		if not field.inside(who.position + Rules.screen(side * 120.0), 8.0):
			side = -side
		_dash = side
		_dash_t = DASH_TIME
		_dodge_wait = rules.dodge_wait
		_goal = Vector2.INF
		return


func _drop() -> void:
	_dash_t = 0.0
	_nth = 0
	_quick = false
	if state == "wind":
		hands = maxi(0, hands - 1)
		_rest = maxf(_rest, 0.25)


# --- 몸짓 ---

func pose() -> void:
	super()
	if state != "free":
		return
	if _dash_t > 0.0:
		var x := 1.0 - _dash_t / DASH_TIME
		if id == "reed":
			_play("dodge_sheathed", 2 + int(x * 5.0))
		else:
			_play("run", int(_lap * maxi(figure().row_frames("run", who.facing), 1)))
		figure().position.y = -18.0 * sin(x * PI)
	elif _vel.length() > 20.0:
		_play("run", int(_lap * maxi(figure().row_frames("run", who.facing), 1)))
	else:
		_play("idle", int(field.clock * 6.0) % maxi(figure().row_frames("idle", who.facing), 1))


## 연달아 던지거나 급히 던질 때는 팔을 다 젖힐 틈이 없어 뒤의 두 장만 씁니다.
func _wind_up(x: float) -> void:
	if _nth > 0 or _quick:
		_play("throw", 1 if x < 0.5 else 2)
	else:
		super(x)


## 토비는 눈을 뜨는 그림이 없어, 두 손을 짚고 엎드렸다가 일어나는 그림으로 허둥지둥 긁어모읍니다.
func _dig(x: float) -> void:
	if id != "priest":
		super(x)
	elif x < 0.22:
		_play("down", 1 + int(x / 0.22 * 3.0))
	elif x < 0.74:
		_play("down", 4 + int(t * 9.0) % 4)
		figure().position.x = 2.0 * signf(sin(t * 30.0))
	else:
		_play("rise", mini(2 + int((x - 0.74) / 0.26 * 4.0), 5))


func _flinch(x: float) -> void:
	if id == "priest":
		_play("hurt", mini(int(x * 3.0), 3))
		figure().position.x = 5.0 * _out() * (1.0 - x)
	else:
		super(x)


## 토비는 짐 위에 뒤집혀 거북이처럼 버둥거립니다.
func _sprawl() -> int:
	return 5 + int(t * 9.0) % 3 if id == "priest" else super()
