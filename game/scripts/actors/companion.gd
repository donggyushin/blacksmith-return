class_name Companion
extends Node2D
## 주인공과 함께 다니는 동행(리드). 주인공이 지나간 발자취를 밟아 따라오고, 가까워지면 서서 주인공 쪽을 봅니다.
## 그림은 인물 시트와 같은 규칙입니다(assets/characters/<이름>/idle.png, run.png. 칸 256, 발 (128,200)). tools/art/reed_sheets.py 가 만듭니다.

const NEAR := 84.0      # 이만큼 가까워지면 멈춥니다
const FAR := 132.0      # 이만큼 멀어지면 다시 따라옵니다
const MEET := 124.0     # 주인공이 처음 이만큼 다가오면 그때부터 따라다닙니다(감방 안을 돌아다니는 동안에는 문밖에서 기다림)
const CRUMB := 22.0     # 발자취를 남기는 간격
const LAP := 205.0      # 달리기 한 바퀴(두 걸음)에 가는 거리
const BREATH := 6.0     # 서 있을 때 1초에 넘기는 장
const PUSH := 1100.0    # 속도가 붙고 줄어드는 빠르기
const JUMP := 900.0     # 이보다 멀어지면 걸어서 따라잡지 않고 곁으로 옮깁니다

var world: Fight
var figure := Figure.new()
var facing := Vector2.DOWN
var head := 176.0       # 발에서 말풍선 꼬리 끝까지
## 따라다니는 중인지. 연출이 끝나면 켭니다.
var following := false
## 연출이 보낸 자리. INF 가 아니면 그리로 걸어갑니다.
var goal := Vector2.INF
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
	_met = false
	_moving = false
	_speed = 0.0
	_still = 0.0
	_trail.clear()
	_show()


## at 까지 걸어갑니다(연출). 다 가면 face 쪽을 봅니다.
func go(at: Vector2, face := Vector2.ZERO) -> void:
	goal = at
	_then = face


func step(dt: float) -> void:
	var hero := world.hero
	var way := Vector2.ZERO
	var wish := 0.0
	if goal != Vector2.INF:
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
	_speed = move_toward(_speed, wish, PUSH * dt)
	if way != Vector2.ZERO and _speed > 1.0:
		var before := position
		position = world.settle(position + way * _speed * dt)
		var went := position - before
		if went.length() > 0.2 * _speed * dt:
			facing = facing.slerp(went.normalized(), 1.0 - exp(-14.0 * dt)).normalized() if facing.dot(went) > -0.9 else went.normalized()
		_lap = fposmod(_lap + went.length() / LAP, 1.0)
		_still = 0.0
	else:
		_speed = 0.0
		_still += dt
		if _still > 0.35 and following:      # 멈춰 서면 잠깐 뒤에 주인공 쪽을 봅니다
			var to := hero.position - position
			if to.length() > 20.0:
				facing = facing.slerp(to.normalized(), 1.0 - exp(-9.0 * dt)).normalized() if facing.dot(to) > -0.9 * to.length() else to.normalized()
	_show()


## 발자취를 따라 다음에 갈 쪽. 서 있을 때는 ZERO.
func _chase(hero: Hero, gap: float) -> Vector2:
	if _trail.is_empty() or _trail[-1].distance_to(hero.position) > CRUMB:
		_trail.append(hero.position)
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


func _show() -> void:
	if _speed > 12.0 and figure.columns("run") > 0:
		figure.show_frame("run", int(_lap * maxi(figure.row_frames("run", facing), 1)), facing)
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
