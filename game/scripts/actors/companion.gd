class_name Companion
extends Node2D
## 주인공과 함께 다니는 동행(리드). 주인공이 지나간 발자취를 밟아 따라오고, 가까워지면 서서 주인공 쪽을 봅니다.
## 그림은 인물 시트와 같은 규칙입니다(assets/characters/<이름>/idle.png, run.png. 칸 256, 발 (128,200)). tools/art/reed_sheets.py 가 만듭니다.
## 싸우는 동안(fights)에는 따라붙지 않고, 주인공과 적 사이에 끼지 않게 비켜서서 적 쪽을 봅니다.
## 고블린이 물건을 훔쳐 달아나면 그 앞쪽으로 돌아가 기다리다가, 주인공이 몰아온 고블린에게 발을 겁니다(trip.png).
## 주인공이 부르면(tandem.gd) 달려들어 칼을 뽑지 않고 칼집째로 적의 손목을 칩니다(strike.png).
## 값은 rules.gd 의 MATE 와 CALL 입니다.

const NEAR := 84.0      # 이만큼 가까워지면 멈춥니다
const FAR := 132.0      # 이만큼 멀어지면 다시 따라옵니다
const MEET := 124.0     # 주인공이 처음 이만큼 다가오면 그때부터 따라다닙니다(감방 안을 돌아다니는 동안에는 문밖에서 기다림)
const CRUMB := 22.0     # 발자취를 남기는 간격
const LAP := 205.0      # 달리기 한 바퀴(두 걸음)에 가는 거리
const WALK_LAP := 60.0  # 천천히 걷는 그림(walk.png)의 한 바퀴. 발이 디딘 만큼은 52 이고, 종종걸음이 되지 않게 조금 늘렸습니다
const BREATH := 6.0     # 서 있을 때 1초에 넘기는 장
const PUSH := 1100.0    # 속도가 붙고 줄어드는 빠르기
const LEAD := 205.0      # 앞장서 걷는 빠르기. 주인공(300)보다 느려, 숨어 가는 주인공이 뒤처지지 않습니다
const CALL := 250.0     # 앞장서다 멈춘 자리에서, 주인공이 이만큼 다가오면 다시 걷습니다
const LOST := 0.3        # 발자취로 곧장 갈 수 없게 된 뒤, 길을 새로 찾기까지의 시간
const JUMP := 900.0     # 이보다 멀어지면 걸어서 따라잡지 않고 곁으로 옮깁니다
const BESIDE := 88.0    # 연출에서 주인공의 곁에 서는 거리
const OUTSIDE := 90.0   # 연출에 불려 올 때 멀리 있었으면 화면 밖 이만큼에서 달려 들어옵니다
const TALL := 80.0      # 자리는 발이라, 화면의 아래쪽에서는 이만큼 더 내려가야 머리까지 화면 밖입니다
const LINES := {        # 초안. 뒤의 것은 그 싸움에서 두 번째로 할 때의 말입니다
	"call": ["이쪽으로 몰아!", "여기야, 여기!"],      # 발을 걸 채비를 하고
	"trip": ["어딜!", "또 걸렸네?"],                  # 발을 걸며
	"strike": ["손목 조심!", "여기!", "담 결린 거 다 나았네."],      # 불려 와 칼집으로 치며(tandem.gd)
}
const EAGER := 150.0    # 달아나는 고블린이 이만큼 다가오면 발을 내밀고 기다립니다
const EDGE := Vector2(80, 75)      # 화면의 끝에서 이만큼 안쪽이면 온몸이 보입니다
const SHOWN: Array[Vector2] = [Vector2(0, -8), Vector2(-44, -6), Vector2(44, -6), Vector2(0, -60), Vector2(0, -120)]      # 서 있을 때 가려지지 않아야 하는 점(발 기준): 발밑, 고리의 양쪽, 무릎, 가슴
const SHOWN_BOX := Rect2(-45, -121, 90, 116)      # SHOWN 의 점이 모두 드는 자리
const SOON := 0.4       # 주인공이 이만큼 뒤에 있을 자리를 보고 비켜섭니다
const LEG := [0.1, 0.34, 0.24]      # 발을 내미는 시간, 건 뒤에 그대로 뻗고 있는 시간, 거두는 시간
const GHOST := 0.2      # 치러 달려드는 자리마다 잔상이 남는 시간
const GIANT := 200.0    # 키가 이보다 큰 적(큰 괴물)의 뒤에 서면 온몸이 가려집니다
## 칼집으로 치는 그림(strike.png)의 장: 치켜들기, 치기, 버티기, 거두기. [처음, 장 수]
const STRIKE := {"raise": [0, 3], "hit": [3, 1], "hold": [4, 2], "back": [6, 2]}

var world: Fight
var figure := Figure.new()
var facing := Vector2.DOWN
var head := 176.0       # 발에서 말풍선 꼬리 끝까지
var stride := 1.0       # 보폭. 리드를 1 로 보고, 키가 작을수록 종종걸음이 됩니다
## 따라다니는 중인지. 연출이 끝나면 켭니다.
var following := false
## 여럿이 함께 따라다닐 때, 이만큼 더 뒤에서 걷습니다.
var behind := 0.0
## 연출이 보낸 자리. INF 가 아니면 그리로 걸어갑니다.
var goal := Vector2.INF
## 연출이 프레임마다 정하는 속도(stroll.gd). INF 가 아니면 다른 일은 모두 미루고 이대로 걷습니다.
var pull := Vector2.INF
## 앞장서 걷는 길 [[x, y, 멈춤], ...](맵 json 의 lead). 멈춤이 1 인 자리에서는 주인공을 기다립니다. 비어 있으면 앞장서지 않습니다.
var route: Array = []
var _pace := LEAD
var _next := 0
## 막힌 곳을 돌아가는 길(Fight.way_to). 다 걸으면 앞장서던 길로 돌아갑니다.
var _detour: Array[Vector2] = []
var _hurry := 0.0
var _then := Vector2.ZERO
var _met := false
var _moving := false
var _speed := 0.0
var _lap := 0.0
var _still := 0.0
var _trail: Array[Vector2] = []
var _lost := INF         # 발자취로 곧장 갈 수 없게 된 때
var _mired := 0.0        # 달리는데도 나아가지 못한 시간
## 발을 걸 채비를 한 정도 0~1. 바닥에 고리가 보입니다(floor_marks.gd).
var ready_to_trip := 0.0
## 이 싸움에서 발을 건 횟수.
var trips := 0
var _calls := 0
var _called: Goblin      # 이번에 부른 고블린. 한 번 훔칠 때마다 한 번만 부릅니다
var _post := Vector2.INF      # 싸우는 동안 서 있을 자리
var _post_in := 0.0
var _way: Array[Vector2] = []
var _aim := false           # 지금 몰면 훔친 고블린이 이쪽으로 달려올지(_leads). 0.1초마다 다시 봅니다
var _aim_in := 0.0
var _slack := 0.0           # 고리가 맞지 않게 된 뒤 지난 시간
var _near: Array[Prop] = []      # 화면 안을 가릴 만한 물건들(_props_near)
var _near_from := Vector2.INF    # 그것을 추린 때의 화면 가운데
var _leg := 0.0          # 내민 발. 0 거둠 ~ 1 다 뻗음
var _leg_hold := 0.0
var _leg_t := 0.0
var _blow := ""          # 칼집으로 치러 가는 중: rush 달려들기, raise 치켜들며 내딛기, hold 친 뒤 버티기, back 거두기. "" 이면 아닙니다
var _blow_t := 0.0
var _prey: Bandit        # 칠 적
var _path_in := 0.0
var _from := Vector2.ZERO      # 치켜들기 시작한 자리와, 치며 멈출 자리(적에게서 잰 거리)
var _to := Vector2.ZERO
var _ghosts: Array[Sprite2D] = []
var _ghost_in := 0.0
var _was_fighting := false
var _hero_was := Vector2.INF
var _drift := Vector2.ZERO      # 주인공이 움직이는 빠르기(고르게 다듬은 것). 주인공이 이쪽으로 오면 미리 비켜섭니다


func setup(world_: Fight, who: String) -> void:
	world = world_
	add_child(figure)
	figure.setup(who, true)


## 처음 자리에 세웁니다.
func place(at: Vector2, face: Vector2) -> void:
	position = at
	facing = face
	following = false
	goal = Vector2.INF
	pull = Vector2.INF
	_met = false
	_moving = false
	_speed = 0.0
	_still = 0.0
	_trail.clear()
	_detour.clear()
	_blow = ""
	_prey = null
	_fade_ghosts(GHOST)
	_stand_down()
	_show()


## 길을 pace 의 빠르기로 앞장서 걷습니다. 보초는 한패로 알아 본체만체합니다.
func lead(points: Array, pace := LEAD) -> void:
	route = points
	_pace = pace
	_next = 0


## 앞장선 길을 끝까지 걸었는지.
func arrived() -> bool:
	return _next >= route.size()


## 길을 찾아 at 까지 hurry 의 빠르기로 달려갑니다.
func dash(at: Vector2, hurry: float) -> void:
	_detour = world.way_to(position, at)
	_hurry = hurry


## 달려가는 중인지.
func dashing() -> bool:
	return not _detour.is_empty()


## 앞장서던 길로 돌아갑니다.
func resume() -> void:
	if arrived() and not route.is_empty():      # 다 온 뒤에 불려 왔으면 마지막 자리로 돌아갑니다
		_next = route.size() - 1
	if not arrived():
		dash(Vector2(route[_next][0], route[_next][1]), _pace)


## 연출(pull)이 데려간 자리에서 하던 일을 이어 합니다. 앞장서던 길은 지금 자리에서 가까운 곳부터 다시 걷습니다.
func rejoin() -> void:
	pull = Vector2.INF
	_trail.clear()
	_detour.clear()
	var least := INF
	for i in route.size() - 1:
		var from := Vector2(route[i][0], route[i][1])
		var to := Vector2(route[i + 1][0], route[i + 1][1])
		var gap := Geometry2D.get_closest_point_to_segment(position, from, to).distance_to(position)
		if gap < least:
			least = gap
			_next = i + 1


## 앞장서기를 그만두고 주인공에게 돌아와, 그때부터 따라다닙니다.
func fetch() -> void:
	if following:
		return
	following = true
	_met = true
	route = []
	_trail.assign([world.hero.position])
	dash(world.hero.position, Rules.HERO.speed)


## 싸움이 끝나 주인공이 설 자리(at)의 곁으로 달려옵니다(연출). 멀리 물러나 있었으면 화면 바로 밖에서부터 달려옵니다.
func join(at: Vector2, hurry: float) -> void:
	var side := _beside(at)
	var seen := world.shown().grow_individual(OUTSIDE, OUTSIDE, OUTSIDE, OUTSIDE + TALL)
	if not seen.has_point(position):
		var road := world.way_to(position, side)
		for i in range(road.size() - 1, -1, -1):
			if not seen.has_point(road[i]):
				place(road[i], Vector2.UP)
				break
	# 걸어 다닐 때의 카메라는 장면보다 물러나 있어 화면 밖도 그만큼 멉니다. 말이 시작되기 전에 닿도록 그만큼 서두릅니다
	var scale_now := get_viewport().get_visible_rect().size.x / world.shown().size.x
	dash(side, hurry * maxf(1.0, world.scale_at(1.0) / scale_now))


## at 의 곁에서 설 만한 자리. 가까운 쪽부터 봅니다.
func _beside(at: Vector2) -> Vector2:
	var near := signf(position.x - at.x) if position.x != at.x else -1.0
	for way: Vector2 in [Vector2(near, 0.15), Vector2(-near, 0.15), Vector2(0, 0.8), Vector2(0, -0.8)]:
		var spot := at + way * BESIDE
		if world.settle(spot).distance_to(spot) < 2.0 and world.open_line(at, spot):
			return spot
	var from := at      # 곁이 비어 있지 않은 좁은 구석입니다. 달려오는 길에서 조금 못 미쳐 섭니다
	var road := world.way_to(position, at)
	road.reverse()
	for stop: Vector2 in road + [position] as Array[Vector2]:
		while from.distance_to(stop) > 1.0:
			from = from.move_toward(stop, 6.0)
			if from.distance_to(at) >= BESIDE * 0.8:
				return from
	return from


## at 까지 걸어갑니다(연출). 다 가면 face 쪽을 봅니다.
func go(at: Vector2, face := Vector2.ZERO) -> void:
	goal = at
	_then = face


func step(dt: float) -> void:
	var hero := world.hero
	var way := Vector2.ZERO
	var wish := 0.0
	_mind_fight(dt, hero)
	_fade_ghosts(dt)
	if _blow != "":
		if not world.halted():      # 크게 맞부딪쳐 화면이 멈춘 동안에는 함께 멈춥니다
			_charge(dt)
		_show()
		return
	while not _detour.is_empty() and position.distance_to(_detour[0]) < 14.0:
		_detour.remove_at(0)
	if following and not _detour.is_empty():      # 되돌아가는 동안에도 발자취를 남겨, 주인공이 그새 옮겨 가도 이어서 따라갑니다
		_drop_crumb(hero)
		if Rules.span(hero.position - position) < NEAR:
			_detour.clear()
	if pull != Vector2.INF:
		way = pull.normalized()
		wish = pull.length()
		_speed = wish
	elif not _detour.is_empty():
		way = (_detour[0] - position).normalized()
		wish = _hurry
	elif goal != Vector2.INF:
		if position.distance_to(goal) < 5.0:
			goal = Vector2.INF
			if _then != Vector2.ZERO:
				facing = _then
		else:
			way = (goal - position).normalized()
			wish = minf(170.0, position.distance_to(goal) * 6.0 + 40.0)
	elif fights():
		way = _stand_by(dt, hero)
		if way != Vector2.ZERO:
			wish = Rules.MATE.hurry if _thief() != null else Rules.MATE.speed
	elif following and hero.alive():
		var gap := Rules.span(hero.position - position) - behind
		_met = _met or gap < MEET
		if gap > JUMP:
			position = world.settle(hero.position - hero.facing * NEAR)
			_trail.clear()
		if _met:
			way = _chase(hero, gap)
			if way != Vector2.ZERO:
				# 멀수록 서둘러 따라붙고, 다 오면 주인공의 걸음에 맞춥니다
				wish = Rules.HERO.speed * clampf(0.5 + (gap - NEAR) / 120.0, 0.5, 1.12)
	elif not route.is_empty() and not world.over and not world.cinema.busy and hero.alive():
		way = _ahead(hero)
		wish = _pace if way != Vector2.ZERO else 0.0
	if not _advance(dt, way, wish):
		_still += dt
		if _leg > 0.0:      # 발을 내민 동안에는 돌아서지 않습니다
			pass
		elif _was_fighting:
			_face(_nearest_foe(), dt)
		elif _still > 0.35 and (following or not route.is_empty()) and not world.cinema.busy:      # 멈춰 서면 잠깐 뒤에 주인공 쪽을 봅니다
			var to := hero.position - position
			if to.length() > 20.0:
				facing = facing.slerp(to.normalized(), 1.0 - exp(-9.0 * dt)).normalized() if facing.dot(to) > -0.9 * to.length() else to.normalized()
	_show()


## way 쪽으로 wish 의 빠르기가 되도록 한 장만큼 걷습니다. 서 있으면 false.
func _advance(dt: float, way: Vector2, wish: float) -> bool:
	_speed = move_toward(_speed, wish, PUSH * dt)
	if way == Vector2.ZERO or _speed <= 1.0:
		_speed = 0.0
		_mired = 0.0
		return false
	var before := position
	position = world.settle(position + way * _speed * dt, true)
	var went := position - before
	if went.length() > 0.2 * _speed * dt:
		facing = facing.slerp(went.normalized(), 1.0 - exp(-14.0 * dt)).normalized() if facing.dot(went) > -0.9 else went.normalized()
	_lap = fposmod(_lap + went.length() / (_gait()[1] * stride), 1.0)
	_still = 0.0
	# 낮은 물건은 너머가 보여 질러가다가 걸립니다. 제자리에서 달리고 있으면 돌아가는 길을 찾습니다
	_mired = maxf(0.0, _mired + (dt if went.length() < 0.3 * _speed * dt else -dt))
	if _mired > LOST and _moving and not _was_fighting and _detour.is_empty():
		_mired = 0.0
		_go_round(world.hero)
	return true


# --- 싸우는 동안 ---

## 따라다니는 중에 깨어난 적이 있어, 비켜서서 지켜보는 중인지.
func fights() -> bool:
	return following and world.hero.alive() and not world.over and not world.cinema.busy and not world.unarmed() and world.foes.any(_counts)


func _counts(foe: Bandit) -> bool:
	return foe.awake and foe.alive() and not foe.sneaky and not foe.away


## 싸움이 시작되고 끝나는 때와, 훔쳐 달아나는 고블린을 살핍니다.
func _mind_fight(dt: float, hero: Hero) -> void:
	var now := fights()
	if now and not _was_fighting:
		_detour.clear()
		_met = true
	elif _was_fighting and not now:      # 싸우는 동안 발자취를 벗어나 있었으므로, 막혀 있으면 길을 찾아 돌아갑니다
		_stand_down()
		_trail.assign([hero.position])
		if following and hero.alive() and not world.open_line(position, hero.position):
			dash(hero.position, Rules.HERO.speed)
	_was_fighting = now
	var moved := (hero.position - _hero_was) / maxf(dt, 0.001) if _hero_was != Vector2.INF else Vector2.ZERO
	_hero_was = hero.position
	_drift = _drift.lerp(moved.limit_length(Rules.HERO.speed), 1.0 - exp(-10.0 * dt))
	_mind_thief(dt, _thief() if now else null)


func _stand_down() -> void:
	trips = 0
	_calls = 0
	_called = null
	_post = Vector2.INF
	_post_in = 0.0
	_way.clear()
	_aim = false
	ready_to_trip = 0.0
	_leg = 0.0
	_leg_hold = 0.0
	_was_fighting = false


# --- 불려 와서 치기 ---

## 지금 불러도 되는지. 훔친 고블린을 막아서는 동안과, 이미 치고 있는 동안에는 받지 않습니다.
func can_strike() -> bool:
	return following and _blow == "" and _leg <= 0.0 and pull == Vector2.INF and goal == Vector2.INF and _thief() == null


## 불렀을 때 칠 수 있는 적인지. 무기를 든 도적입니다. 넷의 싸움에서는 틈을 낼 수 있는 괴물도 들어갑니다(fellow.gd).
func takes(foe: Bandit) -> bool:
	return foe.wristy()


## 칠 때 적에게서 떨어져 설 거리.
func _arm(_foe: Bandit) -> float:
	return Rules.CALL.near


## 달려들어 foe 의 손목을 칩니다.
func strike(foe: Bandit) -> void:
	_prey = foe
	_blow = "rush"
	_blow_t = 0.0
	_path_in = 0.0
	_detour.clear()
	_way.clear()
	world.dust(position, 5)
	Sound.play("roll", -9.0)


## 치고 있는지(달려드는 때부터 거두는 때까지).
func striking() -> bool:
	return _blow != ""


func _charge(dt: float) -> void:
	var rules: Dictionary = Rules.CALL
	_blow_t += dt
	match _blow:
		"rush":
			if not is_instance_valid(_prey) or not takes(_prey):      # 달려가는 사이에 쓰러졌으면 가까운 다른 적을 칩니다
				_prey = world.tandem.instead(position)
			if _prey == null or _blow_t > rules.give_up:
				_give_up()
				return
			_path_in -= dt
			if _path_in <= 0.0:
				_path_in = 0.1
				_to = _landing(_prey)
				if world.free_line(position, _prey.position + _to):
					_way = [_prey.position + _to]
				else:
					_way = world.way_to(position, _prey.position + _to)
			if position.distance_to(_prey.position + _to) < rules.lift and world.free_line(position, _prey.position + _to):
				_from = position
				_enter("raise")
				return
			while _way.size() > 1 and position.distance_to(_way[0]) < 16.0:
				_way.remove_at(0)
			var was := position
			position = world.settle(position.move_toward(_way[0], float(rules.speed) * dt))
			if position != was:
				facing = (position - was).normalized()
			_speed = rules.speed
			_lap = fposmod(_lap + was.distance_to(position) / (_gait()[1] * stride * 1.35), 1.0)      # 큰 걸음으로 달립니다
			_leave_ghost(dt)
		"raise":
			var x := minf(_blow_t / rules.windup, 1.0)
			if is_instance_valid(_prey):      # 적이 움직이는 만큼 함께 옮겨, 늘 손목에 닿습니다
				position = world.settle(_from.lerp(_prey.position + _to, x * (2.0 - x)))
				if _prey.position != position:
					facing = (_prey.position - position).normalized()
			_leave_ghost(dt)
			if x >= 1.0:
				_enter("hold")
				if is_instance_valid(_prey) and takes(_prey) and Rules.span(_prey.position - position) < _arm(_prey) + 60.0:
					world.tandem.wrist(_prey, position)
				else:
					world.tandem.refund()      # 닿기 직전에 쓰러져 헛쳤습니다
		"hold":
			if _blow_t >= rules.hold:
				_enter("back")
		"back":
			if _blow_t >= rules.back:
				_blow = ""
				_prey = null
				_speed = 0.0
				_post = Vector2.INF
				_post_in = 0.0
				_trail.assign([world.hero.position])


func _enter(what: String) -> void:
	_blow = what
	_blow_t = 0.0
	_speed = 0.0


## 닿지 못해 그만둡니다. 곧바로 다시 부를 수 있습니다.
func _give_up() -> void:
	_blow = ""
	_prey = null
	_way.clear()
	_trail.assign([world.hero.position])
	world.tandem.refund()


## 칠 때 멈출 자리(적에게서 잰 거리). 주인공이 베러 들어올 길을 비워 두고 적의 옆구리 쪽에 섭니다. 달려온 쪽에서 가까운 옆을 고릅니다.
func _landing(foe: Bandit) -> Vector2:
	var mine := Rules.ground(position - foe.position)
	var lane := Rules.ground(world.hero.position - foe.position)
	var best := Vector2.ZERO
	var most := -INF
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0)
		var off := Rules.screen(way) * _arm(foe)
		var at := foe.position + off
		var worth := -absf(mine.angle_to(way)) * 22.0 - _hides(foe, way)
		if lane.length() < 420.0:
			worth -= maxf(0.0, 1.2 - absf(lane.angle_to(way))) * 90.0
		worth -= maxf(0.0, 84.0 - Rules.span(at - world.hero.position)) * 2.0
		if world.settle(at).distance_to(at) > 2.0 or not world.free_line(foe.position, at):
			worth -= 200.0
		for other in world.foes:
			if other != foe:
				worth -= maxf(0.0, 64.0 - Rules.span(at - other.position))
		if worth > most:
			most = worth
			best = off
	return best


## 적의 그쪽에 서면 가려지는 정도. 여느 적은 이쪽의 몸이 가리지 않게 아래쪽을, 아주 큰 적(GIANT)은 그 몸 뒤로 숨지 않게 위쪽을 피합니다.
func _hides(foe: Bandit, way: Vector2) -> float:
	return maxf(0.0, 0.15 - way.y) * 110.0 if foe.head > GIANT else maxf(0.0, way.y - 0.3) * 40.0


## 달려드는 동안 지나온 자리에 잔상을 남깁니다.
func _leave_ghost(dt: float) -> void:
	_ghost_in -= dt
	if _ghost_in > 0.0:
		return
	_ghost_in = 0.035
	var one := figure.ghost()
	one.position = position
	one.modulate = Color(0.75, 0.92, 1.0, 0.4)
	get_parent().add_child(one)
	_ghosts.append(one)


func _fade_ghosts(dt: float) -> void:
	for i in range(_ghosts.size() - 1, -1, -1):
		_ghosts[i].modulate.a -= 0.4 * dt / GHOST
		if _ghosts[i].modulate.a <= 0.0:
			_ghosts[i].queue_free()
			_ghosts.remove_at(i)


## 물건을 훔쳐 달아나고 있는 고블린. 없으면 null.
func _thief() -> Goblin:
	for foe in world.foes:
		if foe is Goblin and _counts(foe) and (foe as Goblin).loose():
			return foe
	return null


## 자리를 잡으면 몰아오라고 부르고, 다가오면 발을 내밀고, 곁을 지나면 겁니다.
func _mind_thief(dt: float, thief: Goblin) -> void:
	var could: bool = thief != null and thief.at_large() > Rules.MATE.ready and trips < Rules.MATE.trips
	# 자리를 잡고 서면 바닥의 고리가 차오르고, 다 차야 걸 수 있습니다. 주인공이 지금 몰면 고블린이 이쪽으로 달려올 때만입니다
	_aim_in -= dt
	if _aim_in <= 0.0:
		_aim_in = 0.1
		_aim = could and _leads(thief, position)
	var stood := could and _speed < 40.0 and (_aim or _comes(thief))
	_slack = 0.0 if stood else _slack + dt
	if stood or _leg > 0.0:
		ready_to_trip = move_toward(ready_to_trip, 1.0, dt / float(Rules.MATE.settle))
	elif _slack > 0.2 or _speed >= 40.0:      # 잠깐 어긋나는 것으로는 꺼지지 않습니다
		ready_to_trip = move_toward(ready_to_trip, 0.0, dt * 6.0)
	if not is_instance_valid(_called) or _called.stolen.is_empty():
		_called = null
	if stood and _called != thief:
		_called = thief
		world.speech.say(self, LINES.call[mini(_calls, 1)], 0.0, 1.7, "", thief)
		_calls += 1
	var gap := Rules.span(thief.position - position) if thief else INF
	if could and ready_to_trip >= 1.0 and thief.state == "flee" and gap < Rules.MATE.reach:
		world.speech.say(self, LINES.trip[mini(trips, 1)], 0.01, 1.1)      # 고블린의 비명을 밀어내고 나옵니다
		trips += 1
		if _leg == 0.0:      # 미리 내밀 새 없이 발치로 들어왔습니다
			facing = (thief.position - position).normalized()
			_leg_t = LEG[0]
		_leg = 1.0
		_leg_hold = LEG[1]
		thief.trip()
	_leg_hold = maxf(0.0, _leg_hold - dt)
	var out := _leg_hold > 0.0 or (could and ready_to_trip >= 1.0 and thief.state == "flee" and gap < EAGER)
	if out and _leg == 0.0:
		facing = (thief.position - position).normalized()
		_leg_t = 0.0
	_leg_t += dt
	_leg = move_toward(_leg, 1.0 if out else 0.0, dt / (LEG[0] if out else LEG[2]))


## 싸우는 동안 다음에 갈 쪽. 서 있을 때는 ZERO.
func _stand_by(dt: float, hero: Hero) -> Vector2:
	if _leg > 0.0:
		return Vector2.ZERO
	_post_in -= dt
	if _post_in <= 0.0:
		_post_in = 0.15
		var thief := _thief()
		if thief != null and trips < Rules.MATE.trips:
			_wait_for(thief, hero)
		else:
			var hub := world.settle(hero.position + _drift * SOON)
			if _post == Vector2.INF or not _fine(hub):
				_go_post(_pick_post(hub), hub, 105.0)
	while not _way.is_empty() and position.distance_to(_way[0]) < 12.0:
		_way.remove_at(0)
	if _way.is_empty():
		return Vector2.ZERO
	return (_way[0] - position).normalized()


## 내가 at 에 서 있을 때, 주인공이 지금 몰면 고블린이 그리로 달려올지. 구석에서는 셋이 한 줄이 아니어도 그리로 빠져나옵니다.
func _leads(thief: Goblin, at: Vector2) -> bool:
	var me := Rules.ground(at - thief.position)
	return me.length() < 330.0 and thief.escape(world.hero.position - thief.position, true, at).dot(me.normalized()) > 0.7 and world.free_line(thief.position, at)


## at 까지 갈 길을 정합니다. around(주인공이나 훔친 고블린)의 둘레 room 은 스치지 않고 돌아서 갑니다.
## 고블린과 어깨를 나란히 하고 달리면, 바로 옆에 있는데 왜 잡지 않는지 어색해 보입니다.
func _go_post(at: Vector2, around: Vector2, room: float) -> void:
	_post = at
	_way = [at]
	if _straight(at, around, room):
		return
	_way = world.way_to(position, at, around, room)
	while _way.size() > 1 and _straight(_way[1], around, room):      # 곧게 갈 수 있는 데까지는 곧게 갑니다
		_way.remove_at(0)


func _straight(to: Vector2, around: Vector2, room: float) -> bool:
	var here := Rules.ground(position - around)
	var there := Rules.ground(to - around)
	if here.length() < room * 0.85 and (there - here).normalized().dot(here.normalized()) < 0.6:      # 이미 너무 가까우면 먼저 떨어집니다
		return false
	var near := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, here, there)
	return near.length() > minf(room, here.length()) - 4.0 and world.free_line(position, to)


## 훔친 고블린을 기다릴 자리로 갑니다. 고블린이 서서 놀리는 동안에는 한 번 잡은 자리를 지켜, 플레이어가 그쪽으로 몰 수 있게 합니다.
func _wait_for(thief: Goblin, hero: Hero) -> void:
	if _comes(thief) or (_aim and ready_to_trip > 0.0):      # 이쪽으로 달려오고 있거나, 지금 몰면 이쪽으로 옵니다. 그대로 서서 기다립니다
		_post = position
		_way.clear()
		return
	var at := _post
	var off := Rules.ground(_post - thief.position)
	if _post == Vector2.INF or thief.state == "flee" or off.length() < 110.0 or off.length() > 300.0 or not _leads(thief, _post):
		at = _cut_off(thief, hero)
		if _post != Vector2.INF and Rules.span(at - _post) < 70.0:
			at = _post
	if position.distance_to(at) > 12.0:      # 고블린이 움직이므로 갈 길은 그때그때 다시 찾습니다
		_go_post(at, thief.position, Rules.MATE.clear)


## 고블린이 이쪽으로 달려오고 있는지.
func _comes(thief: Goblin) -> bool:
	var me := Rules.ground(position - thief.position)
	return thief.state == "flee" and me.length() < 420.0 and me.normalized().dot(thief.heading()) > 0.75


## 주인공이 몰면 고블린이 달아날 쪽에 섭니다. 대개 주인공의 맞은편이고, 달아나는 중이면 멈춰 서서 놀릴 자리를 짐작해 그 너머로 갑니다.
func _cut_off(thief: Goblin, hero: Hero) -> Vector2:
	var away := thief.escape(hero.position - thief.position, true)
	var stop := thief.position
	var fleeing := thief.state == "flee"
	if fleeing:
		stop += Rules.screen(thief.heading()) * clampf(float(thief.rules.safe) - Rules.span(hero.position - thief.position), 0.0, 260.0)
	var best := Vector2.INF
	var most := -INF
	var near := _props_near()
	var seen := world.shown()
	for far: float in [1.0, 0.76]:
		if most > -1.0:      # 멀찍이 설 자리가 마땅찮을 때만 가까이 섭니다
			break
		var spots := []      # [나은 정도, 자리]
		for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.5, -1.5, 2.0, -2.0]:      # 막다른 데서는 옆으로 빠져나옵니다
			var at := stop + Rules.screen(away.rotated(turn)) * float(Rules.MATE.ahead) * far
			at = at.clamp(seen.position + EDGE, seen.end - EDGE)      # 화면 밖에서 기다리면 어디로 몰지 알 수 없습니다
			if Rules.span(at - stop) < 125.0 or Rules.span(at - thief.position) < 125.0 or not world.free_line(thief.position, at):
				continue
			var worth := absf(turn) * -0.5 - spots.size() * 0.0001
			var over := at - stop
			if absf(over.x) < 84.0 and over.y > 50.0 and over.y < 200.0:      # 바로 아래에 서면 내 몸과 말풍선이 고블린을 가립니다
				worth -= 0.9
			spots.append([worth, at])
		spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for spot: Array in spots:      # 몰면 올지와 가려지는지는 품이 들어, 좋은 자리부터 보다가 더 나을 수 없으면 그만둡니다
			var worth: float = spot[0]
			if worth <= most:
				break
			if not fleeing and not _leads(thief, spot[1]):
				worth -= 3.0
			if worth > most and _covered(spot[1], near):
				worth -= 1.0
			if worth > most:
				most = worth
				best = spot[1]
	if best != Vector2.INF:
		return best
	return _post if _post != Vector2.INF else position


## 거기 서면 버섯이나 나무에 가려지는지. 발 거는 다리와 바닥의 고리도 보여야 합니다. near 는 _props_near 로 추린 물건입니다.
func _covered(at: Vector2, near: Array[Prop]) -> bool:
	var body := Rect2(at + SHOWN_BOX.position, SHOWN_BOX.size)
	var over := near.filter(func(prop: Prop) -> bool: return prop.position.y > at.y and prop.frame().intersects(body))
	var hidden := 0
	for point: Vector2 in SHOWN:
		hidden += int(over.any(func(prop: Prop) -> bool: return prop.covers(at + point, at.y)))
	return hidden > 1


## 화면 안을 가릴 만한 물건들. 바깥의 맵에는 물건이 700개라, 자리마다 모두 살피지 않습니다. 화면이 조금 움직인 동안에는 추려 둔 것을 그대로 씁니다.
func _props_near() -> Array[Prop]:
	var middle := world.view()
	if _near_from == Vector2.INF or _near_from.distance_to(middle) > 100.0:
		_near_from = middle
		var room := world.shown().size * 0.5 + Vector2(360, 440)
		_near.assign(world.props.filter(func(prop: Prop) -> bool: return absf(prop.position.x - middle.x) < room.x and absf(prop.position.y - middle.y - 200.0) < room.y))
	return _near


## 서 있기로 한 자리가 아직 괜찮은지. hub 는 주인공이 곧 있을 자리입니다. 조금 벗어난 것은 그대로 두어, 자꾸 자리를 옮기지 않습니다.
func _fine(hub: Vector2) -> bool:
	var here := Rules.ground(_post - hub)
	if here.length() > Rules.MATE.far + 60.0 or here.length() < Rules.MATE.near - 24.0:
		return false
	for foe in world.foes:
		if not _counts(foe):
			continue
		var to := Rules.ground(foe.position - hub)
		if here.distance_to(to) < Rules.MATE.foe * 0.8 or Geometry2D.get_closest_point_to_segment(here, to * 0.2, to).distance_to(here) < Rules.MATE.aside * 0.75:
			return false
	return true


## 새로 설 자리. 주인공(hub)의 둘레에서 적과의 사이를 비켜난 곳을, 가까운 데부터 고릅니다. 주인공의 등 뒤에서 적과 한 줄로 서는 것도 되도록 피합니다.
func _pick_post(hub: Vector2) -> Vector2:
	var spots := []
	var from := Rules.ground(position - hub)
	for i in 24:
		var way := Vector2.from_angle(TAU * i / 24.0)
		for part: float in [0.3, 0.75]:
			var here := way * lerpf(Rules.MATE.near, Rules.MATE.far, part)
			var at := hub + Rules.screen(here)
			if not world.free_line(hub, at):
				continue
			var worth := absf(way.x) * 30.0 - Rules.span(at - position) * 0.5      # 위아래로 서면 두 사람이 겹쳐 보입니다
			var past := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, here)
			worth -= maxf(0.0, 110.0 - past.length()) * 1.5      # 주인공을 스치고 지나가지 않습니다
			for foe in world.foes:
				if foe.state == "yield":      # 주저앉은 적을 밟고 서지 않습니다
					worth -= maxf(0.0, 84.0 - Rules.span(foe.position - at)) * 3.0
				if not _counts(foe):
					continue
				var to := Rules.ground(foe.position - hub)
				var near := Geometry2D.get_closest_point_to_segment(here, -to.normalized() * 260.0, to)
				worth -= maxf(0.0, Rules.MATE.aside * 1.5 - near.distance_to(here)) * (4.0 if near.dot(to) > 0.0 else 1.4)
				worth -= maxf(0.0, Rules.MATE.foe * 1.7 - here.distance_to(to)) * 2.5
				if Geometry2D.segment_intersects_segment(from, here, Vector2.ZERO, to) != null:      # 싸우는 두 사람 사이를 가로질러 가지 않습니다
					worth -= 90.0
			spots.append([worth, at])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var near := _props_near()
	for spot: Array in spots.slice(0, 6):      # 가려지는지는 품이 들어 좋은 자리 몇 곳만 봅니다. 훨씬 못한 자리면 차라리 가려진 채 섭니다
		if spot[0] > spots[0][0] - 60.0 and not _covered(spot[1], near):
			return spot[1]
	return spots[0][1] if not spots.is_empty() else position


func _nearest_foe() -> Bandit:
	var best: Bandit = _thief()
	var least := INF
	if best == null:
		for foe in world.foes:
			if _counts(foe) and position.distance_to(foe.position) < least:
				least = position.distance_to(foe.position)
				best = foe
	return best


func _face(foe: Bandit, dt: float) -> void:
	if foe == null:
		return
	var to := foe.position - position
	if to.length() > 20.0:
		facing = facing.slerp(to.normalized(), 1.0 - exp(-9.0 * dt)).normalized() if facing.dot(to) > -0.9 * to.length() else to.normalized()


## 앞장선 길에서 다음에 갈 쪽. 멈추는 자리에서 주인공을 기다리거나 다 왔으면 ZERO.
func _ahead(hero: Hero) -> Vector2:
	while not arrived():
		var here := Vector2(route[_next][0], route[_next][1])
		if position.distance_to(here) > 9.0:
			return (here - position).normalized()
		if route[_next][2] == 1:
			var last := _next == route.size() - 1
			var after := here if last else Vector2(route[_next + 1][0], route[_next + 1][1])
			# 주인공이 다른 길로 앞질러 갔으면 기다리지 않습니다
			if Rules.span(hero.position - position) > CALL and (last or hero.position.distance_to(after) > position.distance_to(after)):
				return Vector2.ZERO
		_next += 1
	return Vector2.ZERO


## 발자취를 따라 다음에 갈 쪽. 서 있을 때는 ZERO.
func _chase(hero: Hero, gap: float) -> Vector2:
	_drop_crumb(hero)
	if _moving and gap < NEAR:
		_moving = false
	elif not _moving and gap > FAR:
		_moving = true
	if not _moving:
		return Vector2.ZERO
	# 곧장 갈 수 있는 가장 앞선 발자취까지는 질러갑니다
	var open := -1
	for i in range(_trail.size() - 1, -1, -1):
		if world.open_line(position, _trail[i]):
			open = i
			break
	if open < 0:       # 물건의 모서리에 걸렸으면 길을 찾아 돌아가고, 갈 길이 없으면(잠긴 문) 기다립니다
		if _lost == INF:
			_lost = world.clock
		elif world.clock - _lost > LOST:
			_lost = world.clock + 1.0
			_go_round(hero)
		return Vector2.ZERO
	_lost = INF
	_trail = _trail.slice(open)
	while _trail.size() > 1 and position.distance_to(_trail[0]) < 14.0:
		_trail.remove_at(0)
	var to := _trail[0] - position
	return to.normalized() if to.length() > 2.0 else Vector2.ZERO


## 길을 찾아 주인공에게 돌아갑니다. 갈 길이 없으면(잠긴 문) 그대로 기다립니다.
func _go_round(hero: Hero) -> void:
	var road := world.way_to(position, hero.position)
	if road.size() > 1 and road[-2].distance_to(hero.position) < 48.0:
		_detour = road
		_hurry = Rules.HERO.speed * 1.12


func _drop_crumb(hero: Hero) -> void:
	if _trail.is_empty() or _trail[-1].distance_to(hero.position) > CRUMB:
		_trail.append(hero.position)


## 지금 걸음을 그릴 [동작, 한 바퀴에 가는 거리, 그릴 방향].
func _gait() -> Array:
	return figure.gait(facing, LAP, WALK_LAP)


func _show() -> void:
	if _blow != "" and _blow != "rush" and figure.columns("strike") > 0:
		var part: Array = STRIKE[_blow]
		var x: float = _blow_t / float({"raise": Rules.CALL.windup, "hold": Rules.CALL.hold, "back": Rules.CALL.back}[_blow])
		if _blow == "hold" and _blow_t < 0.05:      # 치는 장. 옅은 잔상이 그림 안에 있습니다
			part = STRIKE.hit
			x = 0.0
		figure.show_frame("strike", part[0] + clampi(int(x * part[1]), 0, part[1] - 1), facing)
	elif _leg > 0.0 and figure.columns("trip") > 0:      # 내밀기 0, 뻗고 있기 1~3, 거두기 4~5
		var pull_back := _leg_hold <= 0.0 and _leg < 1.0 and _leg_t > LEG[0]
		var shot := 1 + int(_leg_t * 6.0) % 3
		if pull_back:
			shot = 4 if _leg > 0.5 else 5
		elif _leg < 0.6:
			shot = 0
		figure.show_frame("trip", shot, facing)
	elif _speed > 12.0 and figure.columns("run") > 0:
		var gait := _gait()
		figure.show_frame(gait[0], int(_lap * maxi(figure.row_frames(gait[0], gait[2]), 1)), gait[2])
	else:
		_lap = 0.0
		var breath := maxi(figure.row_frames("idle", facing), 1)
		figure.show_frame("idle", int(world.clock * BREATH) % breath, facing)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 28.0, Color(0.03, 0.02, 0.05, 0.38))


## 말풍선이 말하는 사람이 서 있는지 물을 때 씁니다(Actor 와 같은 이름).
func alive() -> bool:
	return true
