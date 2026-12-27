class_name FlailChief
extends Chief
## 줄 달린 긴 철퇴를 들고 돌아온 우두머리(기획서 4.7 의 5번, 14장 55번). 대검을 떨어뜨린 뒤에 다시 붙는 싸움입니다.
## 값은 Rules.FLAIL, FLAIL_MOVES 에 있습니다. 맴돌기, 비켜서기, 맞기는 대검을 든 우두머리(Chief)의 것을 함께 쓰고, 공격은 모두 다릅니다.
## 상태: idle → warn(예고) → strike(치기) → rest(틈). 내던지기는 strike 뒤에 hold(박혀 있음. 돌아올 길을 예고) → yank(되당김)를 거칩니다.
## slip 은 붙어서 베일 때 사슬을 타고 빠져나가는 것입니다.
## 판정은 모두 쇠공(ball)이 지금 있는 자리로 합니다. 보이는 것과 맞는 것이 같습니다.
## 몸의 그림은 _stance 가 고릅니다. 쇠공을 돌리는 동안에는 쇠공의 각도에 맞는 장을 골라, 손잡이가 늘 쇠공을 끌고 돕니다. 쇠공과 사슬은 Flail 이 그립니다.

## 장마다 손잡이의 끝이 놓인 자리(spots), 도는 그림의 각도(angles), 손잡이의 끝이 그리는 원(orbits). chief_flail_sheets.py 가 만듭니다.
const GRIP := "res://assets/characters/chief_flail/grip.json"
const LEASH := 78.0        # 쉬는 동안 끌고 다니는 사슬의 길이(바닥 px)
const TOW := 132.0         # 연출에서 걸어올 때 옆으로 길게 끄는 사슬의 길이(바닥 px). 쇠공이 몸 뒤에 가리지 않습니다
const REEL := 1500.0       # 멀리 있는 쇠공을 감아들이는 빠르기
const OVERHEAD := 176.0    # 머리 위에서 돌릴 때 쇠공의 높이(화면 px)
const HALO := 165.0        # 머리 위에서 돌리는 원의 크기(바닥 px)
const WIDEN := 215.0       # 휘돌리기 직전에 넓어진 원의 크기
const LAP := 11.0          # 휘돌리기를 예고하며 도는 빠르기(라디안/초). 휩쓰는 빠르기와 비슷해 그대로 이어집니다
const MILL := 15.0         # 몸 곁에서 돌리는 빠르기(라디안/초)
const LEAD := 0.42         # 돌릴 때 손잡이가 쇠공보다 앞서는 각도(라디안)
const JOIN := 0.18         # 바닥의 쇠공이 도는 길에 올라타는 시간
const GHOST := 0.24        # 날아간 자리에 잔상이 남는 시간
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
var _look := Vector2.DOWN  # 그림이 보는 쪽. 온몸을 돌리는 동안에는 facing 과 다릅니다
var _came := Vector3.ZERO  # 예고를 시작할 때 쇠공이 있던 자리(x, y)와 높이
var _landed := 9.0         # 빠져나가 내려선 뒤 지난 시간
var _ghosts: Array[Sprite2D] = []
var _ghost_wait := 0.0
var _hummed := 0.0         # 바람 소리를 낸 뒤 쇠공이 돈 각도
var _hurts := 0            # 요즘 베인 횟수
var _since := 9.0          # 마지막으로 베인 뒤 지난 시간
var _slip_wait := 0.0
var _path: Array[Vector2] = []      # 연출이 걸려 보낸 길(tread)
var _pace := 0.0
var _leash := LEASH        # 지금 끌고 있는 사슬의 길이
var _scraped := 0.0        # 끌려온 쇠공이 돌 부스러기를 낸 뒤 온 거리
static var _grips: Dictionary = {}


## 그림을 미리 읽어 둡니다. 나타나거나 싸우는 순간에 처음 읽으면 화면이 멈칫합니다(열다섯 장에 0.1초).
static func warm() -> void:
	if _grips.is_empty():
		_grips = JSON.parse_string(FileAccess.get_file_as_string(GRIP))
		for motion: String in _grips.spots:
			Figure.sheet("chief_flail", motion)


func setup(world_: Fight, kind_: String) -> void:
	moves = Rules.FLAIL_MOVES
	warm()
	ball = position + Vector2(60, 20)
	world_.people_layer().add_child(flail)
	world_.floor_layer().add_child(flail.streak)
	super(world_, kind_)
	_blade.visible = false
	_shine.visible = false


func _values() -> Dictionary:
	return Rules.FLAIL


## 연출(comeback.gd): points([[x, y], ...])의 첫 자리에 서서, 쇠공을 끌며 끝까지 pace 의 빠르기로 걸어갑니다.
func tread(points: Array, pace: float) -> void:
	_path.clear()
	for spot: Array in points:
		_path.append(Vector2(spot[0], spot[1]))
	position = _path.pop_front()
	_turn_to(_path[0] - position)
	_leash = TOW
	ball = _towed()
	lift = 0.0
	_pace = pace


## 아직 걸어가는 중인지.
func treading() -> bool:
	return not _path.is_empty()


## 어둠에서 드러난 정도 0~1. 몸과 쇠공이 함께 어두워집니다(연출).
func shade(bright: float) -> void:
	modulate = Color(bright, bright, bright, modulate.a)
	flail.modulate = modulate


func _exit_tree() -> void:
	for node: Node in [flail, flail.streak] + _ghosts:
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
	_landed += dt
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
			elif treading():
				_tread(dt)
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
			if left() < 0.16:      # 팽팽해진 사슬에 쇠공이 들썩입니다
				world.chips(ball, 1, 0.45)
			if t >= moves.throw.stay:
				_x = 0.0
				_struck = false
				_stuck = false
				enter("yank")
				Sound.play("flail_yank", 0.0)
				world.chips(ball, 14, 0.9, -Rules.screen(_along()))
				world.dust(ball, 6)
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
	var lap := _lap
	_show(before.distance_to(position))
	if treading() and ((lap < 0.25 and _lap >= 0.25) or (lap < 0.75 and _lap >= 0.75)):      # 걷는 그림에서 발이 땅에 닿는 장입니다
		_thump()
	_haunt(dt)
	flail.modulate.a = modulate.a


## 걸어가는 동안 쇠공이 끌려오는 자리. 철퇴를 든 오른손 쪽의 비스듬한 뒤이고, 걸음에 맞춰 조금씩 흔들립니다.
## 그 자리에 벽이나 짐이 있으면 부딪히지 않을 만큼 몸 뒤로 따라옵니다.
func _towed() -> Vector2:
	var way := Rules.ground(facing).normalized()
	var hand := Vector2(_hand_at().x, _hand_at().y)
	for side: float in [0.78, 0.62, 0.46, 0.3, 0.15]:
		var out := (-way * 0.62 - way.orthogonal() * (side + 0.06 * sin(_lap * TAU))).normalized()
		var spot := hand + Rules.screen(out) * TOW
		var edge := spot - Rules.screen(way.orthogonal()) * 8.0
		if world.settle(edge).distance_to(edge) < 1.0:
			return spot
	return hand - Rules.screen(way) * TOW


## 연출이 보낸 길을 한 걸음씩 걷습니다. 끌려오는 쇠공이 바닥을 긁어 부스러기가 튑니다.
func _tread(dt: float) -> void:
	var left_ := _pace * dt
	var from := position
	while left_ > 0.0 and treading():
		var to := _path[0] - position
		if to.length() > left_:
			_turn_to(to)
			position += to.normalized() * left_
			break
		position = _path.pop_front()
		left_ -= to.length()
	ball = ball.lerp(_towed(), 1.0 - exp(-7.0 * dt))
	_scraped += from.distance_to(position)
	if _scraped > 24.0:
		_scraped = 0.0
		world.chips(ball, 1, 0.3, (from - position).normalized())
		if randf() < 0.5:
			world.dust(ball, 1)


## 무거운 발이 땅에 닿고, 그 걸음에 사슬이 끌려옵니다.
func _thump() -> void:
	world.shake(3.6)
	world.dust(position, 3)
	Sound.play("chief_land", -14.0)
	if Sound.has("chain_drag"):
		Sound.play("chain_drag", -2.0)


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
	_came = Vector3(ball.x, ball.y, lift)
	_spin = Rules.ground(ball - position).angle()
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
				var speed := lerpf(9.0, 17.0, ripe())
				_spin += _round * speed * dt
				_hum(speed * dt)
				_join(position + Rules.screen(Vector2.from_angle(_spin)) * HALO, OVERHEAD)
			else:               # 등 뒤로 끌어당겨 내던집니다
				_ease_ball(position - Rules.screen(along) * 92.0, 64.0, dt)
		"whirl":
			# 등 뒤에서 휩쓸기 시작하도록 거꾸로 셉니다. 머리 위의 원이 점점 커집니다
			_from = position
			_start = along.angle() + PI
			_spin = _start - _round * LAP * (_warn - t)
			_hum(dt * LAP)
			_join(position + Rules.screen(Vector2.from_angle(_spin)) * lerpf(HALO, WIDEN, ripe()), lerpf(OVERHEAD, 112.0, ripe()))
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
		# 위에서 앞으로 넘어가는 쪽으로 돌고, 꼭대기에 막 올라선 순간에 던지도록 거꾸로 셉니다. 원은 그림에서 손잡이의 끝이 그리는 원보다 조금 큽니다
		_round = -1.0 if facing.x >= 0.0 else 1.0
		_spin = PI * 0.5 - _round * (0.35 + MILL * (_cast_at - t))
		_hum(dt * MILL)
		var row := figure.row("mill", facing)
		var orbit: Array = _grips.orbits.mill[row]
		var up := (FOOT.y - float(orbit[1])) * ZOOM - Flail.MIDDLE
		var wide := Vector2(float(orbit[2]) * ZOOM + 46.0, minf(float(orbit[3]) * ZOOM + 34.0, up))
		_join(position + Vector2((float(orbit[0]) - FOOT.x) * ZOOM + cos(_spin) * wide.x, _grips.spots.mill[row][0][2]), up + sin(_spin) * wide.y)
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
			world.chips(position, 24, 1.15)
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
			var out := lerpf(WIDEN, room, smoothstep(0.0, 0.14, _x)) if move == "whirl" else room
			_out = lerpf(_out, out, 1.0 - exp(-30.0 * dt)) if before > 0.0 else Rules.span(ball - _from)      # 기둥과 화로를 돌 때 쇠공이 튀지 않습니다
			ball = _from + Rules.screen(way) * _out
			lift = lerpf(112.0, 12.0, smoothstep(0.0, 0.14, _x)) if move == "whirl" else 8.0
			var across := Rules.screen(way.orthogonal() * _round)
			_break(across)
			if lift < 30.0:      # 쇠공이 바닥을 긁고 지나갑니다
				world.chips(ball, 2, 0.6, across)
				world.dust(ball, 1)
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
	world.chips(ball, 16, 1.0)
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
		_landed = 0.0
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


## 예고를 시작한 자리의 쇠공을 도는 길(at, up)에 부드럽게 올려 태웁니다.
func _join(at: Vector2, up: float) -> void:
	var x := _ease(t / JOIN)
	ball = Vector2(_came.x, _came.y).lerp(at, x)
	lift = lerpf(_came.z, up, x)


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
	if not treading():
		_leash = move_toward(_leash, LEASH, 80.0 * dt)
	if gap.length() > _leash:
		_stuck = false
		ball = spot + Rules.screen(gap.normalized()) * maxf(_leash, gap.length() - REEL * dt)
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
	_look = facing
	var pose := _stance(moved)
	figure.position.x = 0.0
	figure.scale = Vector2.ONE
	figure.show_frame(pose[0], pose[1], _look)
	_cell = [pose[0], figure.row(pose[0], _look), pose[1]]
	var hand := _hand_at()
	# 팽팽하지 않은 사슬은 처집니다. 되당기기 직전에 팽팽해집니다
	var taut := Rules.span(ball - Vector2(hand.x, hand.y)) / _leash
	var sag := 0.0
	match state:
		"hold":
			sag = 46.0 * smoothstep(0.0, 0.25, left())
		"idle", "hop", "rest", "kneel":
			sag = 34.0 if taut > 1.5 else 60.0 * clampf(1.15 - taut, 0.0, 1.0)
	flail.lay(Vector2(hand.x, hand.y), hand.z, ball, lift, sag, _stuck, _streak(), position.y, get_process_delta_time())


## 쇠공이 지나간 자국의 진하기 0~1. 던지고 휩쓸 때 가장 진하고, 노리며 돌리는 동안에는 때가 다가올수록 짙어집니다.
func _streak() -> float:
	if state in ["strike", "yank", "slip"]:
		return 0.0 if _stuck else 1.0
	if state != "warn" or _stuck or move == "fend":
		return 0.0
	if move == "ride" and t >= _cast_at:
		return 1.0
	return 0.0 if t < JOIN or (move == "throw" and locked) else 0.2 + 0.4 * ripe()


## 사슬에 매달려 나는 동안 지나온 자리에 잔상을 남깁니다.
func _haunt(dt: float) -> void:
	for i in range(_ghosts.size() - 1, -1, -1):
		_ghosts[i].modulate.a -= dt / GHOST * 0.5
		if _ghosts[i].modulate.a <= 0.0:
			_ghosts[i].queue_free()
			_ghosts.remove_at(i)
	_ghost_wait -= dt
	if not _flying or _ghost_wait > 0.0:
		return
	_ghost_wait = 0.045
	var ghost := figure.ghost()
	ghost.position = position - Vector2(0, 1)
	ghost.offset.y -= air / ZOOM
	ghost.modulate = Color(0.62, 0.55, 0.95, 0.5)
	world.people_layer().add_child(ghost)
	_ghosts.append(ghost)


## 지금 그릴 [동작, 장]. 온몸을 돌리는 동안에는 _look 도 바꿉니다.
func _stance(moved: float) -> Array:
	var now: Dictionary = moves.get(move, {})
	match state:
		"warn":
			match move:
				"throw":
					return _at("wind", 1.0 - left() / float(now.lock)) if locked else _nearest("spin", _spin + _round * LEAD)
				"whirl":      # 쇠공이 앞을 지나는 때에 맞춰, 팔만 돌리다가 온몸으로 돕니다
					return _turned(_spin + _round * LEAD) if left() < 0.3 else _nearest("spin", _spin + _round * LEAD)
				"fend":
					return _turned(_along().angle() - _round * _ease(t / 0.3) * (deg_to_rad(now.arc) * 0.5 + 0.2))
				"ride":
					if t < _cast_at:
						return _nearest("mill", _spin + _round * LEAD)
					if t >= _warn - float(now.fly):
						return _aloft(t - _warn + float(now.fly), now.fly)
					if _cast_at < 0.0:      # 박힌 쇠공에 매달려 당깁니다
						return ["yank", 0 if t < 0.2 else 1]
					return _at("lob", (t - _cast_at) / float(now.land))
		"strike":
			match move:
				"throw":
					return ["hurl", 0 if t < 0.035 else (1 if t < 0.08 else (2 if t < 0.16 else 3))]
				"ride":
					return _at("land", 1.0)
			return _turned(_swung(_x) + _round * LEAD)
		"hold":      # 되당기기 직전에 버티고 섭니다
			return ["yank", 0 if left() > 0.08 else 1] if left() < 0.16 else _at("hurl", 1.0)
		"yank":
			return ["yank", 2 + int(_x * (_frames("yank") - 2.01))]
		"rest":
			return _loosen(rules.link if _link != "" else float(now.rest))
		"hop":
			return _at("hop", t / float(rules.hop_time))
		"slip":
			return _at("lob", t / float(rules.slip.cast)) if t < rules.slip.cast else _aloft(t - float(rules.slip.cast), rules.slip.fly)
		"kneel":
			return _at("kneel", t / 1.1)
		"act":
			return [_pose[0], maxi(_pose[1], 0)]
	if _landed < 0.16:      # 빠져나가 내려선 자세에서 일어섭니다
		return _at("rise", 0.6 + 0.4 * _landed / 0.16)
	if moved > 0.2:      # 방향마다 장 수가 달라, 한 바퀴에서 온 만큼(0~1)으로 넘깁니다
		_lap = fposmod(_lap + moved / STRIDE, 1.0)
		return _at("walk", _lap)
	return _at("idle", fposmod(_breath / 2.1, 1.0))


## 공격한 뒤의 틈(whole 초) 동안 자세를 풉니다. 온몸을 돌린 공격은 쇠공이 멈춘 쪽에서 보던 쪽으로 돌아서며 풉니다.
func _loosen(whole: float) -> Array:
	var stay := 0.0 if _link != "" else 0.14
	match move:
		"ride":      # 내려꽂힌 자세로 한동안 있다가 일어섭니다
			stay *= 3.0
			return _at("rise", (t - stay) / (whole * 0.95 - stay))
		"whirl", "fend":
			if t < stay:
				return _turned(_swung(1.0) + _round * LEAD)
			var x := clampf((t - stay) / (whole * 0.75 - stay), 0.0, 1.0)
			var back := PI if move == "whirl" else -deg_to_rad(moves.fend.arc) * 0.5
			_look = Rules.screen(Vector2.from_angle(_swung(1.0) + _round * back * _ease(x * 1.5)))
			return _at("rest", x)
	return _at("rest", t / (whole * 0.8))


## 사슬에 매달려 나는 동안: 뛰어오르고, 닿기 직전에 내려앉습니다. gone 은 난 시간, whole 은 나는 시간입니다.
func _aloft(gone: float, whole: float) -> Array:
	return _at("land", 1.0 - (whole - gone) / 0.1) if whole - gone < 0.1 else _at("leap", gone / 0.15)


## 휘두르는 쇠공이 x(0~1)만큼 갔을 때의 바닥의 각도.
func _swung(x: float) -> float:
	return _start + _round * x * (TAU if move == "whirl" else deg_to_rad(moves.fend.arc))


## 그 동작에서 지금 보는 쪽에 그려진 장 수.
func _frames(motion: String) -> int:
	return _grips.spots[motion][figure.row(motion, _look)].size()


## 그 동작의 x(0~1)만큼 온 장.
func _at(motion: String, x: float) -> Array:
	var count := _frames(motion)
	return [motion, clampi(int(x * count), 0, count - 1)]


## 도는 동작에서 손잡이가 angle 에 가장 가까운 장.
func _nearest(motion: String, angle: float) -> Array:
	var angles: Array = _grips.angles[motion][figure.row(motion, _look)]
	var best := 0
	for i in angles.size():
		if absf(angle_difference(angles[i], angle)) < absf(angle_difference(angles[best], angle)):
			best = i
	return [motion, best]


## 온몸을 돌리는 동작에서 손잡이가 바닥의 각도 angle 을 가리키는 장. 그 장이 있는 방향으로 _look 을 돌립니다.
func _turned(angle: float) -> Array:
	var rows: Array = _grips.angles.turn
	var pick := [0, 0]
	for row in rows.size():
		for i in rows[row].size():
			if absf(angle_difference(rows[row][i], angle)) < absf(angle_difference(rows[pick[0]][pick[1]], angle)):
				pick = [row, i]
	_look = Rules.screen(Vector2.from_angle(PI * (0.5 - 0.25 * pick[0])))      # 줄은 S SE E NE N NW W SW 차례입니다
	return ["turn", pick[1]]


## 지금 그림에서 손잡이의 끝이 놓인 자리: 바닥의 자리 x, y 와 높이(화면 px).
func _hand_at() -> Vector3:
	var spots: Array = _grips.spots.get(_cell[0], _grips.spots.idle)
	var row: Array = spots[clampi(_cell[1], 0, spots.size() - 1)]
	var spot: Array = row[clampi(_cell[2], 0, row.size() - 1)]
	var seen := (Vector2(spot[0], spot[1]) - FOOT) * ZOOM * figure.scale + Vector2(figure.position.x, -air)
	return Vector3(position.x + seen.x, position.y + float(spot[2]), float(spot[2]) - seen.y)
