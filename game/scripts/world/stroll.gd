class_name Stroll
extends RefCounted
## 주인공과 동행이 나란히 걸으며 말을 나누는 연출. 처음부터 끝까지 저절로 흘러갑니다. 맵 json 의 stroll 을 읽습니다(T자 굴은 tools/art/fork.py 의 STROLL).
## 주인공이 from 의 둘레(near)에 들어서면 한 번 시작합니다. 검은 띠를 덮고 조작을 거둔 뒤, 길(path)의 끝까지 쉬지 않고 걸으며 talk 를 차례로 말합니다.
## 줄마다 글자 수에 맞춘 시간만큼 보이고 넘어갑니다. 공격이나 회피를 누르면 그 줄만 먼저 넘어가고 걸음은 그대로입니다.
## 빨리 넘겨서 말이 다 끝났는데 길이 많이 남았으면(PATIENCE), 남은 길은 달려갑니다.
## 길의 끝에 서면 서로를 보고 arrive 를 말한 다음, 그 자리에서 띠를 걷고 조작을 돌려줍니다.

const BRAKE := 90.0       # 서고 걸을 때 속도가 바뀌는 빠르기
const PATIENCE := 4.0     # 말이 끝난 뒤 말없이 걷는 시간이 이보다 길어질 것 같으면 달립니다
const RUN := 240.0        # 남은 길을 달리는 빠르기
const RUN_BRAKE := 300.0  # 달리기로 바꾸고 설 때 속도가 바뀌는 빠르기
const JOIN := 300.0       # 처음에 서로의 옆자리로 모이는 빠르기의 끝
const AHEAD := 60.0       # 시작할 때 주인공보다 이만큼 앞에서 나란히 섭니다
const LETTERS := 14.0     # 1초에 나오는 글자 수. 사람이 말하는 빠르기에 가깝게, 읽는 사람보다 앞서지 않습니다
const REST := 1.1         # 글자가 다 나온 뒤 읽을 여유
const TURN := 0.6         # 길의 끝에 서서 서로를 돌아본 뒤 말하기까지
const CLOSE_UP := 1.2     # 카메라가 다가가는 크기
const EYE := 3.0          # 카메라가 따라가는 빠르기
const LEAVE := 0.45       # 말이 끝난 뒤 카메라가 돌아가는 시간

var world: Fight
## 연출 중인지.
var on := false
## 이 맵에서 이미 보았는지. 처음부터 다시 하면 풀립니다.
var done := false
## 이번 프레임에 주인공이 걸을 만큼. Hero.step 의 move 로 들어갑니다.
var move := Vector2.ZERO
## 지금(또는 방금) 한 말의 번호(talk 뒤에 arrive 가 이어짐)와, 두 사람의 가운데가 걷는 빠르기. 시험이 봅니다.
var line := -1
var pace := 0.0

var _rules := {}
var _lines: Array = []
var _path := PackedVector2Array()
var _along := 0.0          # 길을 따라 온 거리
var _time := 0.0           # 지금 말이 보일 남은 시간
var _joined := false
var _hurry := false        # 남은 길을 달려가는 중인지
var _still := 0.0          # 길의 끝에 선 지 지난 시간
var _left := -1.0          # 0 이상이면 말이 끝나고 띠를 걷는 중
var _from := Vector2.ZERO
var _near := 1.0


func setup(world_: Fight, rules: Dictionary) -> void:
	world = world_
	_rules = rules
	_lines = rules.talk + rules.arrive
	for pair: Array in rules.path:
		_path.append(Vector2(pair[0], pair[1]))


## 도중이라도 그만두고 처음으로 돌립니다.
func stop() -> void:
	if on:
		world.dialog.close()
		_release()
	done = false


## 길의 끝에 다 와서 섰는지.
func arrived() -> bool:
	return _joined and pace == 0.0 and _length() - _along < 1.0


func step(dt: float) -> void:
	move = Vector2.ZERO
	if _path.is_empty():
		return
	if not on:
		var hero := world.hero
		if not done and not world.over and not world.cinema.busy and not world.passage.busy and hero.alive() and hero.state == "idle" \
				and Rules.span(hero.position - Vector2(_rules.from[0], _rules.from[1])) < _rules.near:
			_begin()
		return
	if _left >= 0.0:
		_leave(dt)
		return
	# 남은 거리에서 설 수 있는 빠르기를 넘지 않아, 길의 끝에서 미끄러지지 않고 천천히 섭니다
	var brake := RUN_BRAKE if _hurry else BRAKE
	var most := minf(RUN if _hurry else float(_rules.pace), sqrt(2.0 * brake * maxf(_length() - _along, 0.0))) if _joined else 0.0
	pace = most if most < pace else move_toward(pace, most, brake * dt)
	if pace < 6.0 and most < 6.0:
		pace = 0.0
	_along += pace * dt
	_still = _still + dt if arrived() else 0.0
	_walk(dt)
	_look(dt)
	_speak(dt)


## 때가 되었거나 플레이어가 넘겼으면 다음 말을 합니다. arrive 는 길의 끝에 서서 돌아본 뒤에 합니다.
func _speak(dt: float) -> void:
	_time -= dt
	if world.dialog.open and not world.dialog.passed and _time > 0.0:
		return
	if line + 1 >= _lines.size():
		world.dialog.close()
		_left = 0.0
		_from = world.cinema.eye
		_near = world.cinema.zoom
		world.cinema.close(LEAVE)
		return
	if line + 1 >= _rules.talk.size() and _still < TURN:
		world.dialog.close()
		_hurry = _hurry or _length() - _along > _rules.pace * PATIENCE
		return
	line += 1
	world.dialog.say(_lines[line][0], _lines[line][1], LETTERS)
	_time = (_lines[line][1] as String).length() / LETTERS + REST


func _begin() -> void:
	on = true
	done = true
	line = -1
	pace = 0.0
	_joined = false
	_hurry = false
	_still = 0.0
	_left = -1.0
	var hero := world.hero
	hero.enter("idle")
	hero._want = ""
	hero.slide = Vector2.ZERO
	# 동행이 조금 앞에 있으면 그 자리에서 기다리게 합니다
	_along = maxf(_near_on(hero.position) + AHEAD, minf(_near_on(world.guest.position), _near_on(hero.position) + 200.0))
	world.speech.clear()
	world.cinema.stop()
	world.cinema.busy = true
	world.cinema.eye = world.view()
	world.cinema.open()
	world.dialog.close()


## 두 사람을 가운데 줄의 양옆(주인공은 왼쪽, 동행은 오른쪽)으로 걷게 하고, 길의 끝에 서면 서로를 보게 합니다.
func _walk(dt: float) -> void:
	var hero := world.hero
	var guest := world.guest
	var way := _way(_along)
	var side := Vector2(_rules.apart, 0)
	var middle := _spot(_along)
	var hero_go := _toward(hero.position, middle - side, way * pace)
	var guest_go := _toward(guest.position, middle + side, way * pace)
	if not _joined:
		_joined = hero_go.length() < JOIN * 0.4 and guest_go.length() < JOIN * 0.4
	move = hero_go / Rules.HERO.speed
	guest.pull = guest_go
	hero.figure.calm = hero_go.length() < Figure.CALM
	guest.figure.calm = guest_go.length() < Figure.CALM
	if hero_go == Vector2.ZERO:
		hero.facing = _turn(hero.facing, Vector2(1, 0.77) if _still > 0.0 else way, dt)
	if guest_go == Vector2.ZERO:
		guest.facing = _turn(guest.facing, Vector2(-1, 0.77) if _still > 0.0 else way, dt)


## at 에서 slot 으로 가는 속도. slot 이 going 으로 움직이는 만큼에 벌어진 만큼을 더합니다.
func _toward(at: Vector2, slot: Vector2, going: Vector2) -> Vector2:
	var go := (going + (slot - at) * 4.0).limit_length(JOIN)
	return go if go.length() > 8.0 else Vector2.ZERO


## 한 번에 돌아서지 않고 사이의 방향을 거쳐 돕니다.
func _turn(from: Vector2, to: Vector2, dt: float) -> Vector2:
	return from.rotated(clampf(from.angle_to(to), -7.0 * dt, 7.0 * dt)).normalized()


## 두 사람의 몸이 위의 띠와 대화 창 사이의 가운데에 오게 봅니다.
func _look(dt: float) -> void:
	var cinema := world.cinema
	var near := 1.0 - exp(-EYE * dt)
	cinema.zoom = lerpf(cinema.zoom, CLOSE_UP, near)
	var clear := (Cinema.BAR + world.dialog.place().position.y) * 0.5
	var low := world.get_viewport_rect().size.y * 0.5 - clear
	var to := (world.hero.position + world.guest.position) * 0.5 + Vector2(0, -80.0 + low / world.scale_at(cinema.zoom)) + _way(_along) * pace / EYE
	cinema.eye = cinema.eye.lerp(to, near)


## 말이 모두 끝났습니다. 카메라가 주인공에게 돌아가면 조작을 돌려줍니다.
func _leave(dt: float) -> void:
	_left += dt
	_walk(dt)
	var x := smoothstep(0.0, 1.0, minf(_left / LEAVE, 1.0))
	world.cinema.eye = _from.lerp(world._hero_view(), x)
	world.cinema.zoom = lerpf(_near, 1.0, x)
	if _left >= LEAVE:
		world.cut_to(world.cinema.eye)
		world.cinema.busy = false
		_release()


func _release() -> void:
	on = false
	pace = 0.0
	move = Vector2.ZERO
	world.hero.figure.calm = false
	world.guest.figure.calm = false
	world.guest.rejoin()


# --- 길 ---

func _length() -> float:
	var sum := 0.0
	for i in _path.size() - 1:
		sum += _path[i].distance_to(_path[i + 1])
	return sum


## 길을 at 만큼 따라온 자리.
func _spot(at: float) -> Vector2:
	for i in _path.size() - 1:
		var one := _path[i].distance_to(_path[i + 1])
		if at <= one or i == _path.size() - 2:
			return _path[i].lerp(_path[i + 1], clampf(at / one, 0.0, 1.0))
		at -= one
	return _path[0]


func _way(at: float) -> Vector2:
	return (_spot(at + 30.0) - _spot(maxf(minf(at, _length() - 30.0), 0.0))).normalized()


## 길에서 at 에 가장 가까운 자리까지 따라온 거리.
func _near_on(at: Vector2) -> float:
	var best := 0.0
	var least := INF
	var sum := 0.0
	for i in _path.size() - 1:
		var spot := Geometry2D.get_closest_point_to_segment(at, _path[i], _path[i + 1])
		if spot.distance_to(at) < least:
			least = spot.distance_to(at)
			best = sum + _path[i].distance_to(spot)
		sum += _path[i].distance_to(_path[i + 1])
	return best
