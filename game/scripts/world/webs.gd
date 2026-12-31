class_name Webs
extends RefCounted
## 거미줄(Party 에 딸림). 거미가 없는 싸움에서는 아무 일도 하지 않습니다. 값은 rules.gd 의 WEB 과 ILLS.web 입니다.
## 날아가는 거미줄(Ball)은 처음 만난 사람을 묶습니다. 묶인 것은 몸에 든 탈의 하나(Party.ills)이고, 여기서는 그 모습과 끊어지는 것만 맡습니다.
## 바닥에 깔린 거미줄은 밟으면 느려집니다. 칼이 닿거나 주인공의 불이 붙으면 없어지고, 묶인 동료도 주인공이 곁에서 한 번 베면 풀려납니다.
## 그림은 assets/characters/spider/web_*.png(tools/art/web_props.py)입니다.

const FLOOR := preload("res://assets/characters/spider/web_floor.png")      # 바닥에 깔린 모양 셋이 나란히 있습니다
const BALL := preload("res://assets/characters/spider/web_ball.png")        # 날아가며 펴지는 네 장
const LOOKS := 3
const FLY := 4
const CATCH := 0.16      # 깔릴 때 펴지는 시간
const FADE := 0.9        # 저절로 사라지는 시간
const BURN := 0.34       # 불이 붙어 타 없어지는 시간
const SNIP := 0.18       # 베여 없어지는 시간
const WRITHE := 8.0      # 묶인 사람이 버둥거리는 그림의 1초에 넘기는 장
const WHITE := [Color("eef3f5"), Color("cfd8de"), Color("ffffff")]
const EMBER := [Color("ff9a3a"), Color("ffd76a"), Color("d85a2a")]

var world: Fight
## 바닥의 거미줄: at 자리, t 깔린 뒤의 시간, look 모양, flip 뒤집는지, gone 없어지기 시작한 뒤의 시간(음수면 아직), fire 타서 없어지는지.
var _floor: Array[Dictionary] = []
var _balls: Array[Ball] = []
var _tugged := -9.0      # 주인공이 마지막으로 몸부림친 때와, 이번에 몸부림친 횟수
var _tugs := 0


## 날아가는 거미줄 하나. 자리(position)는 바닥의 자리이고 그림만 high 만큼 올립니다.
class Ball extends Node2D:
	var spider: Spider
	var way := Vector2.RIGHT      # 바닥에서 잰 한 걸음(화면의 벡터)
	var left := 0.0               # 더 갈 거리와, 지금까지 온 거리
	var gone := 0.0
	var pace := 900.0
	var wide := 70.0
	var damage := 6.0
	var push := 16.0
	var high := 64.0

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, wide * 0.32, Color(0.03, 0.02, 0.05, 0.30))
		draw_set_transform((Vector2(0, -high) / 2.0).round() * 2.0, way.angle())
		var tail := minf(gone, 84.0)
		for row: Array in [[-9.0, 0.45], [0.0, 0.65], [9.0, 0.45]]:      # 뒤로 끌리는 실 세 가닥
			draw_line(Vector2(-tail, row[0] * 0.35), Vector2(-8.0, row[0]), Color(0.93, 0.96, 0.98, row[1]), 2.0)
		var side := BALL.get_height()
		draw_texture_rect_region(BALL, Rect2(-side * 0.5, -side * 0.5, side, side), Rect2(mini(int(gone / 46.0), FLY - 1) * side, 0, side, side))


func clear() -> void:
	for ball in _balls:
		ball.queue_free()
	_balls.clear()
	_floor.clear()


# --- 날아가는 거미줄 ---

## spider 가 뿜어 아직 날아가고 있는 거미줄들.
func of(spider: Spider) -> Array[Ball]:
	return _balls.filter(func(ball: Ball) -> bool: return ball.spider == spider)


## spider 가 뿜은 것을 모두 없던 일로 합니다(거미가 쓰러졌을 때).
func hush(spider: Spider) -> void:
	for ball in of(spider):
		_balls.erase(ball)
		ball.queue_free()


## spider 가 from 에서 way 쪽으로 far 만큼 거미줄을 뿜습니다. now 는 SPIDER_MOVES.spit 입니다.
func spit(spider: Spider, from: Vector2, way: Vector2, far: float, now: Dictionary) -> void:
	var ball := Ball.new()
	ball.spider = spider
	ball.position = from
	ball.way = Rules.screen(Rules.ground(way).normalized())
	ball.left = far
	ball.pace = now.pace
	ball.wide = now.wide
	ball.damage = now.damage
	ball.push = now.push
	world.people_layer().add_child(ball)
	_balls.append(ball)


## 다 날아갔으면 true. 처음 만난 사람을 묶습니다. 구르며 지나친 사람은 묶이지 않습니다.
func _fly(ball: Ball, dt: float) -> bool:
	var go := minf(ball.pace * dt, ball.left)
	ball.position += ball.way * go
	ball.left -= go
	ball.gone += go
	ball.high = lerpf(64.0, 40.0, clampf(ball.gone / 260.0, 0.0, 1.0))
	ball.queue_redraw()
	var caught := false
	for who in ball.spider.bite({"shape": "fan", "from": ball.position, "facing": ball.way, "reach": ball.wide * 0.5, "arc": 360.0}, ball.damage, ball.push, ball.position - ball.way * 40.0):
		if world.party.up(who):
			world.party.sicken(who, "web")
			world.splash(who.position + Vector2(0, -60), ball.way, 12, 0.5, WHITE)
			_sound("web_catch", "slime_land", -3.0)
			ball.spider.caught(who)
		caught = true
	if caught:
		return true
	if ball.left <= 0.0:
		lay(ball.position)
		return true
	return false


# --- 바닥에 깔린 거미줄 ---

## at 에 거미줄을 깝니다. 이미 가까이 깔려 있거나 걸을 수 없는 자리면 깔지 않고, 너무 많으면 오래된 것부터 걷습니다.
func lay(at: Vector2) -> void:
	if world.settle(at).distance_squared_to(at) > 4.0 or _floor.any(func(web: Dictionary) -> bool: return web.gone < 0.0 and Rules.span(web.at - at) < float(Rules.WEB.apart)):
		return
	var whole := _floor.filter(func(web: Dictionary) -> bool: return web.gone < 0.0)
	if whole.size() >= Rules.WEB.most:
		whole[0].gone = 0.0
	_floor.append({"at": at, "t": 0.0, "look": randi() % LOOKS, "flip": randf() < 0.5, "gone": -1.0, "fire": false})


## at 에 선 사람의 걸음에 곱할 값. 거미줄을 밟고 있지 않으면 1 입니다.
func drag(at: Vector2) -> float:
	for web in _floor:
		if web.gone < 0.0 and Rules.span(at - web.at) < float(Rules.WEB.radius):
			return Rules.WEB.slow
	return 1.0


## 아직 깔려 있는 거미줄의 수. 시험이 봅니다.
func count() -> int:
	return _floor.filter(func(web: Dictionary) -> bool: return web.gone < 0.0).size()


## 주인공이 휘두른 자리의 거미줄이 끊어집니다. 그 안에 묶여 있던 동료도 풀려납니다.
func cut(from: Vector2, facing: Vector2, reach: float, arc: float) -> void:
	var hit := false
	for web in _floor:
		if web.gone < 0.0 and Rules.in_arc(from, facing, web.at, float(Rules.WEB.radius) * 0.7, reach, arc):
			web.gone = 0.0
			hit = true
			world.splash(web.at, facing, 7, 0.4, WHITE)
	for who: Node2D in world.party.ills.keys():
		if who != world.hero and world.party.bound(who) and Rules.in_arc(from, facing, who.position, 24.0, reach, arc):
			world.party.cure(who)
			hit = true
	if hit:
		_sound("web_cut", "snatch", -6.0)


## at 둘레 radius 안의 거미줄이 타 없어집니다. 묶여 있던 사람도 풀려납니다.
func burn(at: Vector2, radius: float) -> void:
	for web in _floor:
		if web.gone < 0.0 and Rules.span(web.at - at) < radius + float(Rules.WEB.radius) * 0.6:
			_ignite(web)
	for who: Node2D in world.party.ills.keys():
		if world.party.bound(who) and Rules.span(who.position - at) < radius:
			world.party.cure(who)


func _ignite(web: Dictionary) -> void:
	web.gone = 0.0
	web.fire = true
	Sound.play("singe", -9.0, 0.1)
	for i in 7:
		world.ember(web.at + Vector2(randf_range(-44, 44), randf_range(-26, 26)))


# --- 묶인 사람 ---

## 묶였거나 얼어붙은 주인공이 몸부림칩니다(공격이나 회피를 누름). 그때마다 조금씩 끊어지고 깨집니다.
func tug() -> void:
	var ill: Dictionary = world.party.ills[world.hero]
	ill.left -= Rules.ILLS[ill.id].tug
	_tugs = _tugs + 1 if _tugged >= float(ill.at) else 1
	_tugged = world.clock
	var ice: bool = ill.id == "chill"
	world.splash(world.hero.position + Vector2(randf_range(-20, 20), randf_range(-90, -30)), Vector2(randf_range(-1, 1), -0.6), 6 if ice else 3, 0.35, Frost.ICE if ice else WHITE)
	_sound("ice_tug" if ice else "web_tug", "pebble_hit" if ice else "roll", -9.0)
	if ill.left <= 0.0:
		world.coach.did(ill.id)
		world.party.cure(world.hero)


## 묶인 몸이 흔들리는 만큼(px). 몸부림친 순간에 크게 흔들립니다. 동료는 저 혼자 버둥거립니다.
func shiver(who: Node2D) -> float:
	var hard := 3.0 * clampf(1.0 - (world.clock - _tugged) / 0.14, 0.0, 1.0) if who == world.hero else 1.2
	return roundf(sin(world.clock * 58.0) * hard)


## 묶인 지 t 초 된 주인공이 버둥거리는 그림의 시간. 몸부림칠 때마다 한 장씩 더 넘어갑니다.
func writhing(t: float) -> float:
	return t + (_tugs / WRITHE if _tugged > float(world.party.ills[world.hero].at) else 0.0)


## 거미줄(묶고 있던 것이나 매달린 실)이 at 에서 끊어져 흩어집니다.
func snap(at: Vector2) -> void:
	for i in 2:
		world.splash(at + Vector2(-16 + 32 * i, 0), Vector2(-1 + 2 * i, -0.4), 9, 0.55, WHITE)
	_sound("web_snap", "snatch", -3.0)


func step(dt: float) -> void:
	for ball: Ball in _balls.duplicate():
		if _fly(ball, dt):
			_balls.erase(ball)
			ball.queue_free()
	for i in range(_floor.size() - 1, -1, -1):
		var web := _floor[i]
		web.t += dt
		if web.gone >= 0.0:
			web.gone += dt
			if web.gone > (BURN if web.fire else SNIP):
				_floor.remove_at(i)
		elif web.t > Rules.WEB.life:
			web.gone = SNIP * 0.5
		elif world.flames.hot(web.at, float(Rules.WEB.radius) * 0.4):
			_ignite(web)
	for who: Node2D in world.party.ills.keys():      # 주인공의 불은 묶은 것도 태웁니다
		if world.party.bound(who) and world.flames.hot(who.position):
			world.party.cure(who)


## 바닥에 깔린 것을 그립니다. 예고와 사람보다 아래입니다(floor_marks.gd).
func paint(on: CanvasItem) -> void:
	var size := Vector2(FLOOR.get_width() / float(LOOKS), FLOOR.get_height())
	for web in _floor:
		var open := minf(web.t / CATCH, 1.0)
		var alpha := clampf((float(Rules.WEB.life) - web.t) / FADE, 0.35, 1.0)
		var tint := Color(1, 1, 1, alpha)
		if web.gone >= 0.0:
			var x: float = web.gone / (BURN if web.fire else SNIP)
			tint = Color(1.0, lerpf(0.8, 0.35, x), lerpf(0.5, 0.1, x), alpha * (1.0 - x)) if web.fire else Color(1, 1, 1, alpha * (1.0 - x))
		on.draw_set_transform((web.at / 2.0).round() * 2.0, 0.0, Vector2(-1.0 if web.flip else 1.0, 1.0) * lerpf(0.5, 1.0, open))
		on.draw_texture_rect_region(FLOOR, Rect2(-size * 0.5, size), Rect2(Vector2(size.x * web.look, 0), size), tint)
	on.draw_set_transform(Vector2.ZERO)


func _sound(id: String, spare: String, db: float) -> void:
	Sound.play(id if Sound.has(id) else spare, db, 0.1)
