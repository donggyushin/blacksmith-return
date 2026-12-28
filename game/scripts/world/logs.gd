class_name Logs
extends Node
## 비탈 위에 끈으로 묶어 둔 통나무 더미(숯가마의 셋째 싸움). 끈을 베면 통나무 여섯이 튀며 굴러 내려가, 비탈을 오르던 적을 넘어뜨리고 절벽 너머로 떨어집니다.
## 넘어진 적은 칼을 놓고 앉습니다(그 싸움은 아무도 죽지 않음). 주인공은 다치지 않고 옆으로 밀리기만 합니다. 싸움을 다시 시작하면 더미가 되돌아옵니다.
## 맵 json 의 kiln 의 logs: pile 더미의 소품, down [x, y] 구르기 시작해서 떨어지는 절벽의 끝. 구르는 그림은 tools/art/kiln_props.py 가 만듭니다.

const SHEET := "res://assets/props/log_roll.png"
const SHOTS := 12           # 한 바퀴의 장
const CELL := Vector2(200, 60)
const LAP := 157.0          # 한 바퀴에 구르는 거리
const BLOCK := 112.0        # 묶여 있는 더미가 몸을 막는 반지름
const REACH := 96.0         # 칼이 닿는지 볼 때의 더미의 반지름
const CREAK := 0.38         # 끈이 끊긴 뒤 무너지기까지
const WIDE := 118.0         # 통나무의 반너비(부딪히는 몸까지)
const START := 130.0        # 구르기 시작하는 빠르기와, 빨라지는 만큼, 가장 빠를 때
const HURRY := 560.0
const FAST := 660.0
const WEIGHT := 1150.0
const EVERY := 1.5          # 끊을 수 있는 동안 매듭이 반짝이는 간격
const KNOT := Vector2(6, -138)      # 더미의 발에서 매듭까지
## 통나무마다 굴러 나오는 때, 가로로 비켜난 만큼, 쌓여 있던 높이. 맨 위의 것부터 나옵니다.
const PILE := [[0.0, -14.0, 96.0], [0.11, 26.0, 58.0], [0.24, -30.0, 56.0], [0.40, 18.0, 10.0], [0.56, -20.0, 10.0], [0.74, 8.0, 10.0]]

## 구르는 통나무 하나.
class Roller extends Node2D:
	var wait := 0.0
	var speed := START
	var high := 0.0
	var up := 0.0
	var gone := 0.0           # 굴러온 거리
	var over := -1.0          # 절벽을 넘은 뒤 지난 시간. 음수면 아직 땅 위입니다
	var art: Texture2D

	func _draw() -> void:
		if wait > 0.0:
			return
		var fade := clampf(1.0 - (over - 0.25) * 3.0, 0.0, 1.0)
		if over < 0.0:
			draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.24))
			draw_circle(Vector2.ZERO, 98.0 * clampf(1.0 - high / 300.0, 0.6, 1.0), Color(0.03, 0.02, 0.05, 0.42))
			draw_set_transform(Vector2.ZERO)
		var shot := posmod(int(gone / LAP * SHOTS), SHOTS)
		draw_texture_rect_region(art, Rect2(Vector2(-CELL.x * 0.5, -CELL.y + 6.0 - high).round(), CELL), Rect2(shot * CELL.x, 0, CELL.x, CELL.y), Color(1, 1, 1, fade))


var world: Fight
## 끈이 끊겼는지.
var cut := false
## 통나무에 맞아 칼을 놓은 적의 수.
var struck_down := 0
## 매듭을 반짝여, 끊을 수 있는 것임을 알릴지.
var hint := false
var pile: Prop
var _down := Vector2.ZERO
var _t := 0.0
var _logs: Array[Roller] = []
var _loud := 0              # 떨어지는 소리를 낸 횟수
var _twinkle := Node2D.new()


func setup(rules: Dictionary) -> void:
	_down = Fight._point(rules.down)
	for prop in world.props:
		if prop.kind == rules.pile:
			pile = prop
			pile.radius = BLOCK
			world._patched = false
	_twinkle.position = pile.position + Vector2(0, 2)
	_twinkle.draw.connect(_draw_twinkle)
	world.people_layer().add_child(_twinkle)


func reset() -> void:
	cut = false
	hint = false
	struck_down = 0
	_t = 0.0
	_loud = 0
	for one in _logs:
		one.queue_free()
	_logs.clear()
	if pile:
		pile.set_broken(false)
		pile.nudge(Vector2.ZERO)


## 이미 굴러 내려간 뒤의 모습으로.
func clear() -> void:
	reset()
	cut = true
	_t = 99.0
	pile.set_broken(true)


## 아직 구르고 있는지.
func rolling() -> bool:
	return cut and (_t < CREAK or not _logs.is_empty())


## 맨 앞에서 구르는 통나무의 y. 구르지 않으면 더미의 자리입니다.
func front() -> float:
	var out := pile.position.y
	for one in _logs:
		if one.wait <= 0.0 and one.over < 0.0:
			out = maxf(out, one.position.y)
	return out


## 주인공의 칼이 끈에 닿았는지.
func struck(blow: Dictionary) -> bool:
	var hero := world.hero
	if pile == null or cut or not Rules.in_arc(hero.position, hero.facing, pile.position + Vector2(0, -20), REACH, blow.reach, blow.arc):
		return false
	snap()
	return true


## 끈이 끊깁니다. 주인공이 구를 길에 서 있으면 저절로 굴러 비켜섭니다.
func snap() -> void:
	cut = true
	_t = 0.0
	var hero := world.hero
	world.freeze(0.09)
	world.shake(6.0)
	world.sparks(pile.position + KNOT, Vector2(0.4, -1.0), 16, 1.2)
	Sound.play("tent_peg", -2.0, 0.02)
	Sound.play("log_roll", 2.0, 0.02)
	if absf(hero.position.x - pile.position.x) < WIDE + 40.0 and hero.position.y > pile.position.y - 30.0:
		hero._start_roll(Vector2(1.0, 0.05))


func step(dt: float) -> void:
	if pile == null:
		return
	_twinkle.queue_redraw()
	if not cut:
		_t += dt
		return
	var was := _t
	_t += dt
	if _t < CREAK:      # 받치던 것이 없어진 더미가 삐걱거립니다
		pile.nudge(Vector2(sin(_t * 70.0) * 3.0, _t / CREAK * 5.0))
		return
	if was < CREAK:
		_fall_apart()
	for one: Roller in _logs.duplicate():
		_roll(one, dt)


func _fall_apart() -> void:
	pile.set_broken(true)
	world.shake(9.0)
	world.dust(pile.position + Vector2(-60, 0), 14)
	world.dust(pile.position + Vector2(60, 6), 14)
	world.chips(pile.position + Vector2(0, -70), 26, 1.1, Vector2.DOWN)
	Sound.play("crate_smash", -3.0)
	for row: Array in PILE:
		var one := Roller.new()
		one.art = load(SHEET)
		one.wait = row[0]
		one.high = row[2]
		one.position = Vector2(_down.x + row[1], pile.position.y + 6.0)
		world.people_layer().add_child(one)
		_logs.append(one)


func _roll(one: Roller, dt: float) -> void:
	one.wait -= dt
	one.queue_redraw()
	if one.wait > 0.0:
		return
	one.speed = minf(one.speed + HURRY * dt, FAST)
	var on := one.speed * dt
	one.position.y += on
	one.gone += on
	one.up -= WEIGHT * dt
	one.high += one.up * dt
	if one.over >= 0.0:
		one.over += dt
		if one.over > 0.6:
			_logs.erase(one)
			one.queue_free()
		return
	if one.position.y > _down.y:      # 절벽 너머로 떨어집니다
		one.over = 0.0
		if _loud < 3:
			_loud += 1
			Sound.play("chief_land", -9.0 - _loud * 3.0)
		return
	if one.high <= 0.0:
		one.high = 0.0
		one.up = randf_range(170.0, 300.0) * clampf(one.speed / 420.0, 0.5, 1.0)
		world.dust(one.position + Vector2(randf_range(-80, 80), 0), 3)
		world.shake(3.0)
		if one.speed > 200.0:
			Sound.play("sack_drop", -9.0, 0.12)
	_hop(one)
	_hit(one)


## 이미 앉은 적과 그루터기 앞에서는 훌쩍 튀어 넘어갑니다.
func _hop(one: Roller) -> void:
	if one.high > 26.0 or one.up > 200.0:
		return
	var ahead := func(at: Vector2, wide: float) -> bool: return absf(at.x - one.position.x) < wide and at.y > one.position.y - 10.0 and at.y - one.position.y < 40.0 + one.speed * 0.14
	if world.foes.any(func(f: Bandit) -> bool: return f.state == "yield" and ahead.call(f.position, WIDE)) or world.props.any(func(p: Prop) -> bool: return p.radius > 0.0 and not p.broken and ahead.call(p.position, 100.0 + p.radius)):
		one.up = 430.0
		one.high = maxf(one.high, 2.0)


func _hit(one: Roller) -> void:
	if one.high > 74.0:
		return
	for foe: Bandit in world.foes.duplicate():
		if foe.can_be_hit() and absf(foe.position.x - one.position.x) < WIDE and absf(foe.position.y - one.position.y) < 34.0:
			var side := signf(foe.position.x - _down.x) if absf(foe.position.x - _down.x) > 20.0 else (1.0 if struck_down % 2 == 0 else -1.0)
			struck_down += 1
			foe.take(9999.0, Vector2(side, 0.55), 210.0, true)
			one.up = 330.0
			world.dust(foe.position, 10)
			world.sparks(foe.position + Vector2(0, -60), Vector2(side, -0.6), 14, 1.2)
			world.freeze(0.05)
			world.shake(8.0)
			Sound.play("hit_heavy", -2.0, 0.1)
	var hero := world.hero
	if absf(hero.position.x - one.position.x) < WIDE and absf(hero.position.y - one.position.y) < 34.0 and hero.state != "roll" and hero.slide.length() < 60.0:
		hero.safe = maxf(hero.safe, 0.4)
		hero.shove(Vector2(1.0 if hero.position.x > one.position.x else -1.0, 0.2), 110.0)


## 끊을 수 있는 동안 매듭에서 별빛이 되풀이해 번쩍입니다.
func _draw_twinkle() -> void:
	if cut or not hint:
		return
	var power := sin(clampf(fmod(_t, EVERY) / 0.5, 0.0, 1.0) * PI)
	if power <= 0.0:
		return
	var far := roundf(11.0 * power) * 2.0
	for ray: Array in [[far, 2.0, 1.0], [roundf(far * 0.4), 6.0, 0.55]]:      # 뻗은 길이, 굵기, 진하기
		_twinkle.draw_rect(Rect2(KNOT - Vector2(ray[0], ray[1] * 0.5), Vector2(ray[0] * 2.0, ray[1])), Color(1.0, 0.98, 0.84, power * ray[2]))
		_twinkle.draw_rect(Rect2(KNOT - Vector2(ray[1] * 0.5, ray[0]), Vector2(ray[1], ray[0] * 2.0)), Color(1.0, 0.98, 0.84, power * ray[2]))
