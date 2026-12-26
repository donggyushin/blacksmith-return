class_name FlailChief
extends Chief
## 줄 달린 긴 철퇴를 들고 돌아온 우두머리(기획서 4.7 의 5번, 14장 55번). 대검을 떨어뜨린 뒤에 다시 붙는 싸움입니다.
## 값은 Rules.FLAIL, FLAIL_MOVES 에 있습니다. 맴돌기, 비켜서기, 맞기는 대검을 든 우두머리(Chief)의 것을 함께 쓰고, 공격은 모두 다릅니다.
## 상태: idle → warn(예고) → strike(치기) → rest(틈). 내던지기는 strike 뒤에 hold(박혀 있음. 돌아올 길을 예고) → yank(되당김)를 거칩니다.
## slip 은 붙어서 베일 때 사슬을 타고 빠져나가는 것입니다.
## 판정은 모두 쇠공(ball)이 지금 있는 자리로 합니다. 보이는 것과 맞는 것이 같습니다.
## 몸의 그림은 자세마다 한 장입니다(raise 팔을 머리 위로, cast 앞으로 뻗음, coil 웅크려 뒤로 당김. 임시). 쇠공과 사슬은 Flail 이 그립니다.

const GRIP := "res://assets/characters/chief_flail/grip.json"      # 그림마다 손잡이의 끝이 놓인 칸 안의 자리(chief_flail_sheets.py 가 만듦)
## 손잡이의 끝이 보는 쪽으로 나간 거리(바닥 px). 사슬이 몸의 앞인지 뒤인지를 정합니다.
const REACH := {"idle": 26.0, "walk": 26.0, "raise": 6.0, "cast": 74.0, "coil": -22.0}
const LEASH := 78.0        # 쉬는 동안 끌고 다니는 사슬의 길이(바닥 px)
const REEL := 1500.0       # 멀리 있는 쇠공을 감아들이는 빠르기
const OVERHEAD := 176.0    # 머리 위에서 돌릴 때 쇠공의 높이(화면 px)
const LAP := 11.0          # 휘돌리기를 예고하며 도는 빠르기(라디안/초). 휩쓰는 빠르기와 비슷해 그대로 이어집니다
const ROOMS := 48          # 휘돌리기가 벽에 막히는 거리를 재는 방향의 수
const STRIDE := 210.0      # 걷는 그림 한 바퀴(두 걸음)에 가는 거리(px)

var flail := Flail.new()
var ball := Vector2.ZERO   # 쇠공이 놓인 바닥의 자리(맵 좌표)
var lift := 0.0            # 쇠공이 바닥에서 뜬 높이(화면 px)
var wild := false          # 체력이 절반 아래가 되어 거세졌는지
var _stuck := false        # 쇠공이 땅에 박혀 있는지
var _spin := 0.0           # 예고하는 동안 쇠공이 도는 각도
var _round := 1.0          # 도는 쪽
var _from := Vector2.ZERO  # 공격을 시작한 자리. 휩쓰는 원의 가운데입니다
var _start := 0.0          # 휩쓸기 시작하는 각도(바닥)
var _x := 0.0              # 지금까지 휩쓴 정도 0~1
var _rooms := PackedFloat32Array()
var _out := 0.0            # 휩쓰는 쇠공이 지금 가운데에서 떨어진 거리
var _far := 0.0            # 내던진 쇠공이 날아가는 거리. 벽에 막히면 짧습니다
var _cast_at := 0.0        # 사슬 타고 날아들기에서 쇠공을 던지는 때
var _throw_from := Vector2.ZERO
var _throw_up := 0.0
var _flying := false
var _lap := 0.0            # 걷는 그림의 한 바퀴에서 온 만큼 0~1
var _hummed := 0.0         # 바람 소리를 낸 뒤 쇠공이 돈 각도
var _hurts := 0            # 요즘 베인 횟수
var _since := 9.0          # 마지막으로 베인 뒤 지난 시간
var _slip_wait := 0.0
static var _grips: Dictionary = {}


func setup(world_: Fight, kind_: String) -> void:
	moves = Rules.FLAIL_MOVES
	if _grips.is_empty():
		_grips = JSON.parse_string(FileAccess.get_file_as_string(GRIP))
	ball = position + Vector2(60, 20)
	world_.people_layer().add_child(flail)
	world_.floor_layer().add_child(flail.streak)
	super(world_, kind_)
	_blade.visible = false
	_shine.visible = false


func _values() -> Dictionary:
	return Rules.FLAIL


func _exit_tree() -> void:
	for node: Node in [flail, flail.streak]:
		if is_instance_valid(node):
			node.queue_free()


func can_be_hit() -> bool:
	return alive() and not _flying


## 되돌아올 길을 예고하는 동안(hold)과 휩쓰는 동안에도 바닥의 표시가 남습니다.
func warning() -> bool:
	return state in ["warn", "hold"] or (state == "strike" and move == "whirl")


func ripe() -> float:
	match state:
		"warn":
			return clampf(t / _warn, 0.0, 1.0)
		"hold":
			return clampf(t / float(moves.throw.stay), 0.0, 1.0)
		"strike":
			return 1.0
	return 0.0


## 예고가 끝나 치기까지 남은 시간.
func left() -> float:
	match state:
		"warn":
			return maxf(0.0, _warn - t)
		"hold":
			return maxf(0.0, float(moves.throw.stay) - t)
	return 0.0


func step(dt: float) -> void:
	step_body(dt)
	rested += dt
	_breath += dt
	_since += dt
	_slip_wait -= dt
	if _since > 3.0:
		_hurts = 0
	_emerge(dt)
	var hero := world.hero
	var to := hero.position - position
	var before := position
	match state:
		"idle":
			_drag(dt)
			if awake and hero.alive():
				_think(dt, to)
		"hop":
			_turn_to(to)
			_drag(dt)
			if t >= rules.hop_time:
				_pause = 0.06
				enter("idle")
		"warn":
			_ready_up(dt, to)
			if t >= _warn:
				_strike(moves[move])
		"strike":
			_lash(dt)
			if state == "strike" and t >= moves[move].strike:
				_link = _chain()
				enter("rest")
		"hold":
			locked = left() < 0.2
			if t >= moves.throw.stay:
				_x = 0.0
				_struck = false
				_stuck = false
				enter("yank")
				Sound.play("flail_yank", 0.0)
		"yank":
			_pull()
			if t >= moves.throw.yank:
				_link = _chain()
				enter("rest")
		"rest":
			# 틈이 끝나기 조금 전에 쇠공을 감아들입니다. 물러날 때를 알립니다
			if _link != "" or t > moves[move].rest - 0.3:
				_drag(dt)
			if _link != "":
				if t >= rules.link:
					var id := _link
					_link = ""
					_chained += 1
					_begin(id, rules.quick)
			elif t >= moves[move].rest:
				_recover()
		"slip":
			_slide(dt)
		"kneel":      # 들고 있던 쇠공이 땅에 떨어집니다
			if lift > 0.0:
				lift = maxf(0.0, lift - 900.0 * dt)
				if lift <= 0.0:
					Sound.play("flail_land", -6.0)
	if air > 0.0 or _flying:
		queue_redraw()
	_show(before.distance_to(position))
	flail.modulate.a = modulate.a


# --- 무엇을 할지 고르기 ---

func _think(dt: float, to: Vector2) -> void:
	_turn_to(to)
	if _must_slip():
		_slip()
		return
	var d := Rules.span(to)
	_pause -= dt * (float(rules.pressed) if rested < 0.4 else 1.0)
	if _pause > 0.0:
		_prowl(dt, to, d)
		return
	if _next == "":
		_next = _pick(d)
		_chase = 0.0
	if _next == "side":
		_next = ""
		_hop(to, true)
		return
	if d <= moves[_next].start:
		_begin(_next)
		return
	_chase += dt
	if _chase > rules.chase:
		_begin("ride")       # 닿지 않으면 사슬을 타고 날아듭니다. 골라 둔 공격은 그다음에 씁니다
		return
	_walk(dt, world.hero.position)


## 멀찍이 떨어져 주인공의 둘레를 돕니다. 물러날 때는 느려서, 쫓아가면 따라잡힙니다.
func _prowl(dt: float, to: Vector2, d: float) -> void:
	var out := Rules.ground(to).normalized()
	var want := out.orthogonal() * _circle + out * clampf((d - float(rules.ring)) / 80.0, -float(rules.shy), 1.0)
	var from := position
	_walk(dt, position + Rules.screen(want.normalized()) * 100.0, rules.prowl)
	if position.distance_to(from) < float(rules.speed) * float(rules.prowl) * dt * 0.4:
		_circle = -_circle


func _pick(d: float) -> String:
	if only != "":
		return "throw" if only == "hook" else only
	if _drawn < rules.first.size():
		_drawn += 1
		return rules.first[_drawn - 1]
	if d > rules.far:
		return "ride"
	if d < rules.close and _last != "fend" and randf() < rules.fend:
		return "fend"
	# 공격하기 전에 옆으로 훌쩍 비켜설 때가 있습니다. 이어서 두 번 비켜서지는 않습니다
	if _last != "side" and randf() < (rules.hot_side if wild else rules.side):
		return "side"
	if _deck.is_empty():
		_deck = rules.deck.duplicate()
		_deck.shuffle()
	return _deck.pop_back()


func _begin(id: String, quick := 1.0) -> void:
	super(id, quick)
	_round = 1.0 if randf() < 0.5 else -1.0
	_from = position
	_stuck = false
	_cast_at = _warn - float(moves[id].lock)
	if id == "ride":
		_aim(world.hero.position, moves.ride)
	elif id == "whirl":      # 선 자리에서 움직이지 않으므로, 벽에 막히는 곳을 한 번만 잽니다
		_rooms.clear()
		for i in ROOMS:
			_rooms.append(_room(Vector2.from_angle(TAU * i / ROOMS), moves.whirl.reach))


## 박힌 쇠공을 되당기지 않고, 사슬을 타고 그 자리로 날아듭니다. 바닥에는 돌아올 길 대신 떨어질 자리가 보입니다.
func _hook() -> void:
	move = "ride"
	_last = "ride"
	_warn = 0.36 + float(moves.ride.fly)
	_cast_at = -9.0
	target = ball
	locked = true
	_struck = false
	moves_done += 1
	enter("warn")
	Sound.play("warn", -5.0, 0.02)


func _chain() -> String:
	if only != "" or moves_done <= rules.first.size() or _chained >= (rules.hot_chains if wild else rules.chains):
		return ""
	if move == "ride":      # 거세진 뒤에는 박힌 쇠공을 뽑아 곧바로 한 번 더 날아들 때가 있습니다
		return "ride" if wild and _chained == 0 and randf() < rules.twice else ""
	if not rules.next.has(move) or randf() >= (rules.hot_chain if wild else rules.chain):
		return ""
	return rules.next[move].pick_random()


func _recover() -> void:
	move = ""
	_chained = 0
	var span: Array = rules.hot_gap if wild else rules.gap
	_pause = randf_range(span[0], span[1])
	_circle = 1.0 if randf() < 0.5 else -1.0
	enter("idle")


# --- 예고와 치기 ---

## 쇠공을 돌리거나 당기며 노립니다. 공격마다 쇠공이 도는 모습이 다릅니다.
func _ready_up(dt: float, to: Vector2) -> void:
	var now: Dictionary = moves[move]
	if t < _warn - now.lock:
		_turn_to(to)
	elif not locked:
		locked = true
	var along := _along()
	match move:
		"throw":
			_far = _room(along, now.reach)
			if not locked:      # 머리 위에서 돌리다가
				_whirl(dt, lerpf(9.0, 17.0, ripe()), 74.0, OVERHEAD)
			else:               # 등 뒤로 끌어당겨 내던집니다
				_ease_ball(position - Rules.screen(along) * 92.0, 64.0, dt)
		"whirl":
			# 등 뒤에서 휩쓸기 시작하도록 거꾸로 셉니다. 머리 위의 원이 점점 커집니다
			_from = position
			_start = along.angle() + PI
			_spin = _start - _round * LAP * (_warn - t)
			_hum(dt * LAP)
			ball = position + Rules.screen(Vector2.from_angle(_spin)) * lerpf(58.0, 150.0, ripe())
			lift = lerpf(OVERHEAD, 120.0, ripe())
		"fend":
			# 쓸기 시작할 쪽의 바닥으로 끌어다 놓습니다
			_from = position
			_start = along.angle() - _round * deg_to_rad(now.arc) * 0.5
			_ease_ball(position + Rules.screen(Vector2.from_angle(_start - _round * 0.5)) * 104.0, 0.0, dt)
		"ride":
			_ride(dt, now, to)


func _ride(dt: float, now: Dictionary, to: Vector2) -> void:
	if t < _cast_at:
		# 몸 곁에서 세로로 돌립니다. 머리 위에서 돌리는 내던지기와 구별되는 신호입니다
		_turn_to(to)
		_aim(world.hero.position, now)
		_spin += dt * 15.0
		_hum(dt * 15.0)
		var hand := _hand_at()
		ball = Vector2(hand.x, hand.y) + Rules.screen(_along()) * cos(_spin) * 60.0
		lift = maxf(0.0, 46.0 + sin(_spin) * 60.0)
		_throw_from = ball
		_throw_up = lift
		return
	if t - dt < _cast_at:
		Sound.play("flail_throw", 0.0)
	if not _stuck:
		_lob((t - _cast_at) / float(now.land))
		if t >= _cast_at + now.land:
			_plant(9.0)
	if t >= _warn - now.fly:
		_glide(dt, _warn - t, now.fly)


func _strike(now: Dictionary) -> void:
	var hero := world.hero
	enter("strike")
	_x = 0.0
	match move:
		"throw":
			_from = position
			Sound.play("flail_throw", 0.0)
			world.dust(position, 8)
		"whirl":
			Sound.play("flail_sweep", 1.0)
			world.dust(position, 8)
		"fend":
			shove(-Rules.screen(_along()), now.away)
			air_speed = 200.0
			Sound.play("flail_sweep", -2.0)
			world.dust(position, 10)
		"ride":
			_land()
			if Rules.span(hero.position - target) <= now.radius + hero.radius * 0.5:
				world.hero_hit(now.damage, hero.position - target if hero.position != target else facing, now.push)
			world.quake(position, 13.0)
			world.scars.crack(position, facing, now.radius, false)
			Sound.play("chief_land", 0.0)


## 치는 동안 쇠공을 옮기고, 지나간 자리에 주인공이 있었는지 봅니다.
func _lash(dt: float) -> void:
	var now: Dictionary = moves[move]
	var hero := world.hero
	var before := _x
	_x = clampf(t / float(now.strike), 0.0, 1.0)
	match move:
		"throw":
			var way := Rules.screen(_along())
			ball = _from + way * _far * _x
			lift = lerpf(40.0, 0.0, _x * _x)
			_break(way)
			if not _struck and Rules.in_lane(_from, facing, hero.position, hero.radius * 0.5, _far * before, _far * _x + rules.ball, now.wide):
				_struck = true
				world.hero_hit(now.damage, way, now.push)
			if _x >= 1.0:
				target = ball
				_plant(7.0)
				if only == "hook" or (only == "" and moves_done > rules.first.size() and randf() < rules.hook):
					_hook()
				else:
					locked = false
					enter("hold")
		"whirl", "fend":
			var arc := TAU if move == "whirl" else deg_to_rad(now.arc)
			var from := _start + _round * arc * before
			var to := _start + _round * arc * _x
			var way := Vector2.from_angle(to)
			var room := _whirl_room(to) if move == "whirl" else _room(way, now.reach)
			# 휘돌리기는 머리 위의 원에서 처음 조금 동안 벌어지며 내려옵니다
			var out := lerpf(150.0, room, smoothstep(0.0, 0.14, _x)) if move == "whirl" else room
			_out = lerpf(_out, out, 1.0 - exp(-30.0 * dt)) if before > 0.0 else Rules.span(ball - _from)      # 기둥과 화로를 돌 때 쇠공이 튀지 않습니다
			ball = _from + Rules.screen(way) * _out
			lift = lerpf(120.0, 12.0, smoothstep(0.0, 0.14, _x)) if move == "whirl" else 8.0
			var across := Rules.screen(way.orthogonal() * _round)
			_break(across)
			if move == "whirl":      # 바깥쪽의 사슬도 짐을 부숩니다
				world.smash(_from + Rules.screen(way) * _out * 0.62, 20.0, across)
			if not _struck and _swept_over(from, to, now.get("inner", 0.0), room + float(rules.ball)):
				_struck = true
				world.hero_hit(now.damage, across + Rules.screen(way) * 0.6, now.push)
			if _x >= 1.0:
				_plant(5.0)


## 박혀 있던 쇠공을 되당깁니다. 돌아오는 길에 선 주인공은 우두머리 쪽으로 끌려옵니다.
func _pull() -> void:
	var now: Dictionary = moves.throw
	var hero := world.hero
	var before := _x
	_x = clampf(t / float(now.yank), 0.0, 1.0)
	var way := Rules.screen(_along())
	var far := _far * (1.0 - _x)
	ball = _from + way * maxf(far, 50.0)
	lift = 26.0 * sin(PI * _x)
	_break(-way)
	if not _struck and Rules.in_lane(_from, facing, hero.position, hero.radius * 0.5, maxf(0.0, far - float(rules.ball)), _far * (1.0 - before), now.wide):
		_struck = true
		world.hero_hit(now.back_damage, -way, now.push)


## 쇠공이 지금 자리(던진 것이면 target)에 박힙니다.
func _plant(amount: float) -> void:
	_stuck = true
	lift = 0.0
	world.quake(ball, amount)
	world.scars.crack(ball, facing, 46.0, false)
	_break(facing)
	Sound.play("flail_land", -2.0)


## 쇠공을 target 으로 높이 던집니다. x 는 0~1.
func _lob(x: float) -> void:
	x = clampf(x, 0.0, 1.0)
	ball = _throw_from.lerp(target, x)
	lift = lerpf(_throw_up, 0.0, x) + sin(PI * x) * 90.0


## 사슬을 당겨 박힌 쇠공의 자리로 낮게 날아갑니다. remain 은 닿기까지 남은 시간, whole 은 나는 시간입니다.
func _glide(dt: float, remain: float, whole: float) -> void:
	if not _flying:
		_flying = true
		air_speed = GRAVITY * whole * 0.5
		Sound.play("flail_yank", -2.0)
		world.dust(position, 10)
	var spot := target - Rules.screen(_along()) * 38.0      # 박힌 쇠공을 깔고 앉지 않게 조금 앞에 섭니다
	position += (spot - position) * minf(1.0, dt / maxf(remain, dt))
	world.smash(position, 46.0, facing)


func _land() -> void:
	_flying = false
	air = 0.0
	air_speed = 0.0
	position = world.settle(target - Rules.screen(_along()) * 38.0)


# --- 사슬을 타고 빠져나가기 ---

## 붙어서 여러 번 베였거나, 체력이 처음으로 절반 아래가 되었을 때입니다.
func _must_slip() -> bool:
	if only != "" and only != "slip":
		return false
	if not wild and hp <= rules.hp * rules.half:
		# 거세집니다. 발을 굴러 알리고, 자리를 옮겨 두 번째 판을 시작합니다
		wild = true
		_deck.clear()
		Sound.play("warn", -3.0, 0.02)
		world.quake(position, 12.0)
		world.dust(position, 14)
		return true
	return (_hurts >= rules.slip.hits and _slip_wait <= 0.0) or (only == "slip" and _slip_wait <= rules.slip.every - 2.0)


func _slip() -> void:
	_hurts = 0
	_slip_wait = rules.slip.every
	_next = ""
	_last = "slip"
	target = _refuge()
	_turn_to(target - position)
	_throw_from = ball
	_throw_up = lift
	_stuck = false
	enter("slip")
	Sound.play("flail_throw", -2.0)


## 빠져나갈 자리. 주인공에게서 멀고 벽에 몰리지 않는 쪽을 고릅니다.
func _refuge() -> Vector2:
	var best := position
	var most := -INF
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0)
		var room := _room(way, rules.slip.far)
		if room < rules.slip.near:
			continue
		var at := position + Rules.screen(way) * room
		var worth := minf(Rules.span(at - world.hero.position), 520.0) - Rules.span(at - world.map_size * 0.5) * 0.25 + randf() * 90.0
		if worth > most:
			most = worth
			best = at
	return world.settle(best)


func _slide(dt: float) -> void:
	var now: Dictionary = rules.slip
	if not _stuck:
		_lob(t / float(now.cast))
		if t >= now.cast:
			ball = target
			_plant(5.0)
	else:
		_glide(dt, now.cast + now.fly - t, now.fly)
	if t >= now.cast + now.fly:
		_land()
		world.dust(position, 12)
		_pause = 0.1
		_next = "throw" if randf() < 0.55 else "ride"      # 빠져나가자마자 멀리서 되받아칩니다
		enter("idle")


# --- 쇠공 ---

## 보는 쪽의 바닥 방향(길이 1).
func _along() -> Vector2:
	return Rules.ground(facing).normalized()


## 바닥의 방향 way 로 쇠공이 갈 수 있는 거리. 쇠공의 크기만큼 벽에서 떨어집니다.
func _room(way: Vector2, reach: float) -> float:
	return clampf(world.throw_way(position, Rules.screen(way), reach) - float(rules.ball), 60.0, reach)


## 휘돌리는 쇠공이 바닥의 각도 angle 에서 닿는 거리. 시작할 때 잰 것(_rooms)을 이어 씁니다.
func _whirl_room(angle: float) -> float:
	var at := fposmod(angle, TAU) / TAU * ROOMS
	return lerpf(_rooms[int(at) % ROOMS], _rooms[(int(at) + 1) % ROOMS], at - floorf(at))


## 휩쓰는 각도 from~to 사이, 거리 inner~reach 안에 주인공이 있는지.
func _swept_over(from: float, to: float, inner: float, reach: float) -> bool:
	var off := Rules.ground(world.hero.position - _from)
	var body := world.hero.radius * 0.5
	var d := off.length()
	if d > reach + body or d < inner - body:
		return false
	var slack := asin(clampf(body / maxf(d, body), 0.0, 1.0))
	var gone := wrapf((off.angle() - from) * _round, -PI, PI)
	return gone >= -slack and gone <= absf(to - from) + slack


func _break(way: Vector2) -> void:
	if world.smash(ball, rules.ball, way):
		world.shake(8.0)


## 머리 위에서 도는 쇠공.
func _whirl(dt: float, speed: float, radius_: float, up: float) -> void:
	_spin += _round * speed * dt
	_hum(speed * dt)
	_ease_ball(position + Rules.screen(Vector2.from_angle(_spin)) * radius_, up, dt, 22.0)


## 쇠공을 at, up 쪽으로 부드럽게 옮깁니다.
func _ease_ball(at: Vector2, up: float, dt: float, quick := 15.0) -> void:
	ball = ball.lerp(at, 1.0 - exp(-quick * dt))
	lift = lerpf(lift, up, 1.0 - exp(-quick * dt))


## 한 바퀴 돌 때마다 바람 소리를 냅니다.
func _hum(turned: float) -> void:
	_hummed += turned
	if _hummed >= TAU:
		_hummed = fmod(_hummed, TAU)
		Sound.play("flail_spin", 0.0)


## 쇠공을 바닥에 끌고 다닙니다. 멀리 있으면 감아들입니다.
func _drag(dt: float) -> void:
	var hand := _hand_at()
	var spot := Vector2(hand.x, hand.y)
	var gap := Rules.ground(ball - spot)
	lift = maxf(0.0, lift - 620.0 * dt)
	if gap.length() > LEASH:
		_stuck = false
		ball = spot + Rules.screen(gap.normalized()) * maxf(LEASH, gap.length() - REEL * dt)
	var body := Rules.ground(ball - position)
	if body.length() < 46.0 and body != Vector2.ZERO:      # 발밑에 깔리지 않습니다
		ball = position + Rules.screen(body.normalized()) * 46.0


# --- 맞기 ---

func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	super(damage, way, push, heavy)
	_hurts += 1
	_since = 0.0


# --- 보이는 것 ---

func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var now: Dictionary = moves.get(move, {})
	match state:
		"warn":
			match move:
				"throw":
					out.append({"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": _far + float(rules.ball), "wide": now.wide})
				"whirl":
					out.append(_ring(now, _start, TAU))
				"fend":
					out.append({"facing": facing, "shape": "fan", "from": position, "reach": now.reach, "arc": now.arc})
				"ride":
					out.append({"facing": facing, "shape": "fan", "from": target, "reach": now.radius, "arc": 360.0})
		"hold":
			# 돌아올 길은 쇠공이 있는 끝에서부터 차오릅니다
			out.append({"facing": -facing, "shape": "lane", "from": ball, "near": -float(rules.ball), "far": _far, "wide": now.wide})
		"strike":
			if move == "whirl":      # 쇠공이 지나간 자리부터 지워집니다
				out.append(_ring(now, _start + _round * TAU * _x, TAU * (1.0 - _x)))
	return out


## 안쪽이 빈 고리 모양의 표시. from 에서 _round 쪽으로 span 만큼입니다. outs 는 각도마다의 바깥 끝(벽에 막히면 짧음)입니다.
func _ring(now: Dictionary, from: float, span: float) -> Dictionary:
	var count := ceili(ROOMS * span / TAU)
	var outs := PackedFloat32Array()
	for i in count + 1:
		outs.append(_whirl_room(from + _round * span * i / maxi(count, 1)) + float(rules.ball))
	return {"shape": "ring", "from": _from, "start": from, "span": _round * span, "inner": now.inner, "outs": outs}


func _show(moved: float) -> void:
	var motion := "idle"
	var frame := 0
	var press := 1.0        # 세로로 눌리거나 늘어난 정도
	figure.position.x = 0.0
	match state:
		"warn":
			figure.position.x = sin(t * 70.0) * 1.5 * ripe()
			match move:
				"throw":
					motion = "coil" if locked else "raise"
				"whirl":
					motion = "raise"
				"fend":
					motion = "coil"
					press = 1.0 - 0.06 * _ease(t / 0.2)
				"ride":
					motion = "coil" if t < _cast_at else "cast"
					if _flying:
						figure.position.x = 0.0
		"strike":
			motion = "coil" if move == "ride" else ("raise" if move == "whirl" else "cast")
			press = 0.88 if move == "ride" else (1.0 if move == "fend" else 0.95 + 0.05 * _ease(t / 0.12))
		"hold":
			motion = "cast"
			if left() < 0.12:
				motion = "coil"      # 되당기기 직전에 몸을 뒤로 젖힙니다
		"yank":
			motion = "coil"
		"rest":
			match move:
				"ride":
					motion = "coil"
					press = lerpf(0.88, 1.0, _ease(t / 0.3))
				"whirl":      # 쇠공이 등 뒤에서 멈춥니다
					motion = "coil" if t < 0.35 else "idle"
				"fend":
					motion = "cast" if t < 0.2 else "idle"
		"hop":
			motion = "coil"
		"slip":
			motion = "cast"
		"kneel":
			motion = "coil"
			press = lerpf(1.0, 0.82, _ease(t / 0.5))
		"act":
			motion = _pose[0]
			frame = maxi(_pose[1], 0)
		_:
			if moved > 0.2 and Figure.sheet(kind, "walk") != null:
				# 방향마다 장 수가 달라, 한 바퀴에서 온 만큼(0~1)으로 넘깁니다
				motion = "walk"
				_lap = fposmod(_lap + moved / STRIDE, 1.0)
				frame = int(_lap * figure.row_frames("walk", facing))
			else:
				press = 1.0 + 0.008 * sin(_breath * 2.4)
	figure.scale = Vector2(2.0 - press, press)
	figure.show_frame(motion, frame, facing)
	_cell = [motion, figure.row(motion, facing), frame]
	var hand := _hand_at()
	# 팽팽하지 않은 사슬은 처집니다. 되당기기 직전에 팽팽해집니다
	var taut := Rules.span(ball - Vector2(hand.x, hand.y)) / LEASH
	var sag := 0.0
	match state:
		"hold":
			sag = 46.0 * smoothstep(0.0, 0.25, left())
		"idle", "hop", "rest", "kneel":
			sag = 34.0 if taut > 1.5 else 60.0 * clampf(1.15 - taut, 0.0, 1.0)
	var fast := state in ["strike", "yank"] or (state == "warn" and move == "ride" and t >= _cast_at and not _stuck) or (state == "slip" and not _stuck)
	flail.lay(Vector2(hand.x, hand.y), hand.z, ball, lift, sag, _stuck, fast, get_process_delta_time())


## 지금 그림에서 손잡이의 끝이 놓인 자리: 바닥의 자리 x, y 와 높이(화면 px).
func _hand_at() -> Vector3:
	var spots: Array = _grips.get(_cell[0], _grips.idle)
	var row: Array = spots[clampi(_cell[1], 0, spots.size() - 1)]
	var spot: Array = row[clampi(_cell[2], 0, row.size() - 1)]
	var seen := (Vector2(spot[0], spot[1]) - FOOT) * ZOOM * figure.scale + Vector2(figure.position.x, -air)
	var ground := Rules.screen(_along()).y * float(REACH.get(_cell[0], 0.0))
	return Vector3(position.x + seen.x, position.y + ground, ground - seen.y)
