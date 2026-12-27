class_name Companion
extends Node2D
## 주인공과 함께 다니는 동행(리드). 주인공이 지나간 발자취를 밟아 따라오고, 가까워지면 서서 주인공 쪽을 봅니다.
## 그림은 인물 시트와 같은 규칙입니다(assets/characters/<이름>/idle.png, run.png. 칸 256, 발 (128,200)). tools/art/reed_sheets.py 가 만듭니다.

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
const JUMP := 900.0     # 이보다 멀어지면 걸어서 따라잡지 않고 곁으로 옮깁니다
const BESIDE := 88.0    # 연출에서 주인공의 곁에 서는 거리
const OUTSIDE := 90.0   # 연출에 불려 올 때 멀리 있었으면 화면 밖 이만큼에서 달려 들어옵니다

var world: Fight
var figure := Figure.new()
var facing := Vector2.DOWN
var head := 176.0       # 발에서 말풍선 꼬리 끝까지
var stride := 1.0       # 보폭. 리드를 1 로 보고, 키가 작을수록 종종걸음이 됩니다
## 따라다니는 중인지. 연출이 끝나면 켭니다.
var following := false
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
	var seen := Rect2(world.view(), Vector2.ZERO).grow_individual(640.0, 360.0, 640.0, 360.0).grow(OUTSIDE)
	if not seen.has_point(position):
		var road := world.way_to(position, side)
		for i in range(road.size() - 1, -1, -1):
			if not seen.has_point(road[i]):
				place(road[i], Vector2.UP)
				break
	dash(side, hurry)


## at 의 곁에서 설 만한 자리. 가까운 쪽부터 봅니다.
func _beside(at: Vector2) -> Vector2:
	var near := signf(position.x - at.x)
	for way: Vector2 in [Vector2(near if near != 0.0 else -1.0, 0.15), Vector2(-near if near != 0.0 else 1.0, 0.15), Vector2(0, 0.8), Vector2(0, -0.8)]:
		var spot := at + way * BESIDE
		if world.settle(spot).distance_to(spot) < 2.0 and world.open_line(at, spot):
			return spot
	return at


## at 까지 걸어갑니다(연출). 다 가면 face 쪽을 봅니다.
func go(at: Vector2, face := Vector2.ZERO) -> void:
	goal = at
	_then = face


func step(dt: float) -> void:
	var hero := world.hero
	var way := Vector2.ZERO
	var wish := 0.0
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
	elif following and hero.alive():
		var gap := Rules.span(hero.position - position)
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
	_speed = move_toward(_speed, wish, PUSH * dt)
	if way != Vector2.ZERO and _speed > 1.0:
		var before := position
		position = world.settle(position + way * _speed * dt)
		var went := position - before
		if went.length() > 0.2 * _speed * dt:
			facing = facing.slerp(went.normalized(), 1.0 - exp(-14.0 * dt)).normalized() if facing.dot(went) > -0.9 else went.normalized()
		_lap = fposmod(_lap + went.length() / (_gait()[1] * stride), 1.0)
		_still = 0.0
	else:
		_speed = 0.0
		_still += dt
		if _still > 0.35 and (following or not route.is_empty()) and not world.cinema.busy:      # 멈춰 서면 잠깐 뒤에 주인공 쪽을 봅니다
			var to := hero.position - position
			if to.length() > 20.0:
				facing = facing.slerp(to.normalized(), 1.0 - exp(-9.0 * dt)).normalized() if facing.dot(to) > -0.9 * to.length() else to.normalized()
	_show()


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
	if open < 0:
		return Vector2.ZERO       # 길이 막혀 있으면(잠긴 문) 기다립니다
	_trail = _trail.slice(open)
	while _trail.size() > 1 and position.distance_to(_trail[0]) < 14.0:
		_trail.remove_at(0)
	var to := _trail[0] - position
	return to.normalized() if to.length() > 2.0 else Vector2.ZERO


func _drop_crumb(hero: Hero) -> void:
	if _trail.is_empty() or _trail[-1].distance_to(hero.position) > CRUMB:
		_trail.append(hero.position)


## 지금 걸음을 그릴 [동작, 한 바퀴에 가는 거리, 그릴 방향].
func _gait() -> Array:
	return figure.gait(facing, LAP, WALK_LAP)


func _show() -> void:
	if _speed > 12.0 and figure.columns("run") > 0:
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
