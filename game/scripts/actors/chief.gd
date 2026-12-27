class_name Chief
extends Bandit
## 도적 우두머리. 불의 대검을 든 몰락한 기사입니다(기획서 4.7.1). 값은 Rules.CHIEF, CHIEF_MOVES, CHIEF_FIRE 에 있습니다.
## 공격은 모두 "예고(warn) → 판정(strike) → 틈(rest)"이고, 맞아도 움찔하지 않습니다.
## 다음에 무엇을 할지는 거리와 운으로 고릅니다(_pick). 가로 베기 뒤에는 틈 없이 이어 칠 때가 있습니다(_chain).
## 그림은 시트가 있는 동작만 진짜 그림(assets/characters/chief/<동작>.png, tools/art/chief_sheets.py)이고,
## 아직 시트가 없는 공격을 하는 동안은 임시 그림입니다: 몸은 주인공의 서 있는 그림에 색을 입혀 키운 것이고, 대검은 여기서 코드로 그립니다.

const NAME: String = Names.WHO.chief.title + " " + Names.WHO.chief.name
const BLADE := 130.0             # 대검의 길이(화면 px)
## 진짜 그림은 절반 크기로 그려 두 배로 키워 씁니다(큰 대검을 크게 휘두를 자리가 256 칸에 없어서, 2026-12-23).
const ZOOM := 2.0
const FOOT := Vector2(128, 194)  # 시트의 칸 안에서 발이 놓인 자리(chief_sheets.py 와 같은 값)
const CHEST := Vector2(0, -92)   # 진짜 그림에서 대검을 휘두르는 높이(화면 px)
const STEP := 15.0               # 걷는 그림 한 장에 걷는 거리(px)
const TRAIL := 185.0             # 진짜 그림에서 칼끝이 지나는 거리(px)
const TAIL := 2.6                # 벤 자국이 칼끝 뒤로 남는 각도(라디안)
const CRACK := 0.4        # 내려찍은 대검이 땅에 닿는 자리(판정 길이에 대한 비율)
const EMBER := 0.022      # 달아오른 대검에서 불티 하나가 날리는 간격
const BLADE_POINTS := "res://assets/characters/chief/blade.json"   # 시트의 칸마다 칼날 위의 점들(chief_sheets.py 가 만듦)
const KNEEL := 0.11       # 무릎 꿇는 그림 한 장의 시간
## 공격마다 쓰는 시트. 되돌려 베기는 가로 베기를 좌우로 뒤집은 것이고(chief_sheets.py), 회전 베기는 가로 베기의 벤 장을 방향을 돌려 가며 씁니다.
## 늦은 내려찍기와 뛰어 내려찍기는 내려찍기의 장을 씁니다.
const SHEET := {"sweep": "sweep", "back": "back", "spin": "sweep", "slam": "slam", "late": "slam", "leap": "slam", "thrust": "thrust"}

## 이 공격만 씁니다(시험과 그림 확인용: -- --only=sweep). 비어 있으면 평소대로 고릅니다.
var only := ""

var moves: Dictionary = Rules.CHIEF_MOVES      # 이 우두머리의 공격표
var move := ""             # 지금 하는 공격(moves 의 이름)
var burning := false       # 대검에 불이 붙었는지
static var _points: Dictionary = {}
var _cell := ["", 0, 0]   # 지금 그린 시트, 줄, 칸
var _ember := 0.0
var moves_done := 0        # 지금까지 시작한 공격의 수
var locked := false        # 예고 중에 방향을 굳혔는지
var target := Vector2.ZERO # 뛰어 내려찍을 자리
var _warn := 1.0           # 이번 공격의 예고 길이
var _next := ""            # 다음에 쓸 공격. 닿을 만큼 다가가면 시작합니다
var _last := ""
var _link := ""            # 틈 없이 이어 칠 공격
var _chained := 0
var _deck: Array = []
var _drawn := 0
var _pause := 0.6
var _circle := 1.0         # 숨을 고르며 맴도는 쪽
var _chase := 0.0
var _rush := false         # 물러난 뒤 바로 달려들지
var _dash_far := 0.0
var _fork := false         # 이번 내려찍기의 불길이 세 갈래인지
var _burst := false
var _glint := 0.0
var _heat := 0.0           # 대검이 달아오른 정도 0~1
var _lamp: PointLight2D
var _shown := 1.0
var _veiled := false
## 연출이 고른 동작과 장(act).
var _pose := ["idle", 0]

## 대검의 자세. _show 가 정하고 _paint_blade 가 그립니다.
var _hand := Vector2.ZERO
var _way := Vector2.RIGHT
var _sunk := 0.0
var _swept: Array = []     # 벤 자국 [처음 각도, 지금 각도, 진하기]
var _blade := Node2D.new()
var _shine := Node2D.new()


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = _values()
	hp = rules.hp
	radius = rules.radius
	head = 204.0
	solid = true
	add_child(figure)
	figure.size = 1.18
	figure.foot = FOOT
	figure.zoom = ZOOM
	figure.setup(kind, true)
	_blade.draw.connect(_paint_blade)
	add_child(_blade)
	var clear := CanvasItemMaterial.new()
	clear.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_shine.material = clear
	_shine.draw.connect(_paint_shine)
	add_child(_shine)
	_lamp = Flame.light(520.0, 0.0, Color("ff8a3a"))
	_lamp.position = Vector2(0, -70)
	_lamp.enabled = false
	add_child(_lamp)
	_show(0.0)


## 이 우두머리의 값. 철퇴를 든 우두머리(FlailChief)는 제 것을 줍니다.
func _values() -> Dictionary:
	return Rules.CHIEF


## 어둠 속에서 서서히 드러납니다. 등장 연출(4단계)을 만들기 전까지의 임시입니다.
func appear() -> void:
	_shown = 0.0
	modulate.a = 0.0


## 등장 연출이 드러낼 때까지 보이지 않게 둡니다.
func veil() -> void:
	appear()
	_veiled = true


func unveil() -> void:
	_veiled = false


## 연출(ending.gd)이 동작과 장을 직접 고릅니다. frame 이 -1 이면 그 동작을 되풀이합니다.
func act(motion: String, frame := -1) -> void:
	_pose = [motion, frame]
	if state != "act":
		enter("act")


func ambushable() -> bool:
	return false


func can_be_hit() -> bool:
	return alive() and state != "ignite" and air < 40.0


func warning() -> bool:
	return state == "warn"


func ripe() -> float:
	return clampf(t / _warn, 0.0, 1.0) if state == "warn" else 0.0


## 예고가 끝나 내려치기까지 남은 시간.
func left() -> float:
	return maxf(0.0, _warn - t) if state == "warn" else 0.0


func step(dt: float) -> void:
	step_body(dt)
	rested += dt
	_breath += dt
	_glint = maxf(0.0, _glint - dt * 4.0)
	_heat = move_toward(_heat, 1.0 if burning else 0.0, dt * 2.5)
	if burning:
		_shed(dt)
	_emerge(dt)
	var hero := world.hero
	var to := hero.position - position
	var before := position
	match state:
		"idle":
			if awake and hero.alive():
				_think(dt, to)
		"hop":
			_turn_to(to)
			if t >= rules.hop_time:
				if _rush:
					_begin("thrust" if randf() < 0.6 else "leap")
				else:
					_pause = 0.08
					enter("idle")
		"warn":
			var now: Dictionary = moves[move]
			if t < _warn - now.lock:
				_turn_to(to)
				if move == "thrust":
					_dash_far = clampf(Rules.span(to) + now.over, 200.0, now.reach)
				elif move == "leap":
					_aim(hero.position, now)
				elif now.has("step") and Rules.span(to) > radius + hero.radius + 30.0:
					_walk(dt, hero.position, now.step)
			elif not locked:
				locked = true
				_glint = 1.0
			if move == "leap":
				_fly(dt, now)
			if t >= _warn:
				_strike(now)
		"strike":
			var now: Dictionary = moves[move]
			if move in ["sweep", "back", "spin"] and not _struck and t >= (0.1 if move == "spin" else 0.05):
				_struck = true
				if Rules.in_arc(position, facing, hero.position, hero.radius * 0.5, now.reach, now.arc):
					world.hero_hit(now.damage, to if move == "spin" else facing, now.push)
				if burning and move != "spin":
					world.blaze.crescent(position, facing, now.arc, move == "back")
					Sound.play("fire_rush", -6.0)
			elif move == "thrust":
				_dash(dt, now)
			if t >= now.strike:
				_link = _chain()
				enter("rest")
		"rest":
			if _link != "":
				if t >= rules.link:
					var id := _link
					_link = ""
					_chained += 1
					_begin(id, rules.quick)
			elif t >= moves[move].rest:
				_recover()
		"ignite":
			if not _burst and t >= rules.ignite * 0.45:
				_burst = true
				burning = true
				_lamp.enabled = true
				Sound.play("fire_burst", -1.0)
				world.quake(position, 12.0)
				world.scars.crack(position, facing, 90.0, true)
				if hero.alive() and Rules.span(to) < rules.burst:
					hero.shove(to if to != Vector2.ZERO else Vector2.DOWN, 190.0)
			if t >= rules.ignite:
				_deck.clear()
				_next = ""
				_pause = 0.35
				enter("idle")
	_lamp.energy = _heat * (0.75 + 0.06 * sin(world.clock * 19.0))
	if air > 0.0 or state == "strike":
		queue_redraw()       # 뛰어오르면 그림자가 작아집니다
	_show(before.distance_to(position))


## 어둠 속에서 드러나는 중이면 조금 더 드러냅니다.
func _emerge(dt: float) -> void:
	if _shown < 1.0 and not _veiled:
		_shown = minf(1.0, _shown + dt / 1.2)
		modulate.a = _shown


func _turn_to(to: Vector2) -> void:
	if to != Vector2.ZERO:
		facing = to.normalized()


## 숨을 고르며 맴돌고, 다음 공격을 골라, 닿을 만큼 다가가서 시작합니다.
func _think(dt: float, to: Vector2) -> void:
	if not burning and hp <= rules.hp * rules.half:
		_ignite()
		return
	_turn_to(to)
	var d := Rules.span(to)
	_pause -= dt * (float(rules.pressed) if rested < 0.4 else 1.0)
	if _pause > 0.0:
		_prowl(dt, to, d)
		return
	if _next == "":
		_next = _pick(d)
		_chase = 0.0
	if _next in ["hop", "side"]:
		var id := _next
		_next = ""
		_hop(to, id == "side")
		return
	if d <= moves[_next].start:
		_begin(_next)
		return
	_chase += dt
	if _chase > rules.chase:
		_begin("thrust" if randf() < 0.5 else "leap")       # 닿지 않으면 달려듭니다. 골라 둔 공격은 그다음에 씁니다
		return
	_walk(dt, world.hero.position)


## 숨을 고르는 동안 주인공의 둘레를 돕니다. ring 보다 멀면 다가오고 가까우면 물러나며 돌고, 벽에 막히면 반대로 돕니다.
func _prowl(dt: float, to: Vector2, d: float) -> void:
	var out := Rules.ground(to).normalized()
	var want := out.orthogonal() * _circle + out * clampf((d - float(rules.ring)) / 80.0, -1.0, 1.0)
	var from := position
	_walk(dt, position + Rules.screen(want.normalized()) * 100.0, rules.prowl)
	if position.distance_to(from) < float(rules.speed) * float(rules.prowl) * dt * 0.4:
		_circle = -_circle


## 거리에 맞는 공격을 고릅니다. 같은 자리에 머무는 사람이 같은 공격만 보지 않게 운을 섞습니다.
func _pick(d: float) -> String:
	if only != "":
		return only
	if d > rules.far:
		return "thrust" if randf() < 0.55 else "leap"
	if not burning and _drawn < rules.first.size():
		_drawn += 1
		return rules.first[_drawn - 1]
	# 공격하기 전에 옆으로 비켜설 때가 있습니다. 이어서 두 번 비켜서지는 않습니다
	if not _last in ["side", "hop"] and randf() < (rules.hot_side if burning else rules.side):
		return "side"
	var luck := randf()
	if d < rules.close and not _last in ["spin", "hop"]:
		if luck < rules.spin:
			return "spin"
		if luck < rules.spin + rules.hop:
			return "hop"
	elif d > 220.0 and _last != "leap" and luck < rules.leap:
		return "leap"
	if _deck.is_empty():
		_deck = (rules.hot_deck if burning else rules.deck).duplicate()
		_deck.shuffle()
	return _deck.pop_back()


## quick 은 이어 칠 때 예고를 줄이는 배수입니다.
func _begin(id: String, quick := 1.0) -> void:
	var now: Dictionary = moves[id]
	if _next == id:
		_next = ""
	move = id
	_last = id
	_warn = (randf_range(now.warn[0], now.warn[1]) if now.warn is Array else float(now.warn)) * quick
	locked = false
	_struck = false
	_chase = 0.0
	moves_done += 1
	if id == "thrust":
		_dash_far = now.reach
	_fork = burning and id in ["slam", "late"] and randf() < rules.fork
	if id == "leap":
		_aim(world.hero.position, now)
	enter("warn")
	Sound.play("warn", -5.0, 0.02)


## 뒤로 훌쩍 물러났다가 달려들거나(side 가 아닐 때), 옆으로 비켜서 다른 쪽에서 덤빕니다(side).
func _hop(to: Vector2, side: bool) -> void:
	_last = "side" if side else "hop"
	_rush = not side
	var away := -Rules.ground(to if to != Vector2.ZERO else Vector2.DOWN).normalized()
	enter("hop")
	if side:
		_circle = 1.0 if randf() < 0.5 else -1.0
		# 벽 쪽으로는 비켜서지 않습니다
		var way := Rules.screen((away.orthogonal() * _circle + away * 0.25).normalized())
		if world.settle(position + way * float(rules.side_far)).distance_to(position + way * float(rules.side_far)) > 30.0:
			_circle = -_circle
			way = Rules.screen((away.orthogonal() * _circle + away * 0.25).normalized())
		shove(way, rules.side_far)
	else:
		shove(Rules.screen(away), rules.hop_far)
	air_speed = 170.0
	Sound.play("roll", -4.0)
	world.dust(position, 8)


## 뛰어 내려찍을 자리. 가장 멀리 reach 까지이고, 걸을 수 있는 곳이어야 합니다.
func _aim(at: Vector2, now: Dictionary) -> void:
	var to := at - position
	if Rules.span(to) > now.reach:
		to *= now.reach / Rules.span(to)
	target = world.settle(position + to)


## 웅크렸다가 뛰어올라 target 으로 날아갑니다. 예고가 끝나는 순간에 떨어집니다.
func _fly(dt: float, now: Dictionary) -> void:
	if t < now.crouch:
		return
	if t - dt < now.crouch:
		air_speed = GRAVITY * (_warn - now.crouch) * 0.5
		Sound.play("swing_heavy", -3.0)
		world.dust(position, 10)
	position += (target - position) * minf(1.0, dt / maxf(_warn - t, dt))


func _strike(now: Dictionary) -> void:
	var hero := world.hero
	enter("strike")
	match move:
		"sweep", "back", "spin":
			shove(facing, now.lunge)
			Sound.play("chief_sweep", 0.0)
			if burning:
				Sound.play("fire_rush", -9.0)
		"slam", "late":
			if Rules.in_lane(position, facing, hero.position, hero.radius * 0.5, 0.0, now.reach, now.wide):
				world.hero_hit(now.damage, facing, now.push)
			world.quake(_tip(now.reach * 0.85), 11.0)
			# 금은 대검이 박힌 자리에서 판정의 끝까지 갈라집니다
			world.scars.crack(_tip(now.reach * CRACK), facing, now.reach * (1.0 - CRACK), burning)
			Sound.play("chief_slam", 0.0)
			if burning:
				for way in _fire_ways():
					world.blaze.line(position, way)
				Sound.play("fire_rush", -2.0)
		"thrust":
			Sound.play("chief_thrust", 0.0)
			if burning:
				Sound.play("fire_rush", -9.0)
			world.dust(position, 10)
		"leap":
			air = 0.0
			air_speed = 0.0
			position = target
			if Rules.span(hero.position - target) <= now.radius + hero.radius * 0.5:
				world.hero_hit(now.damage, hero.position - target if hero.position != target else facing, now.push)
			world.quake(position, 13.0)
			world.scars.crack(position, facing, now.radius, burning)
			Sound.play("chief_land", 0.0)
			if burning:
				world.blaze.ring(target, now.radius)
				Sound.play("fire_rush", -2.0)


## 불붙은 내려찍기의 불길이 뻗는 방향들. 세 갈래일 때는 양옆으로 fork_angle 만큼 벌어집니다.
func _fire_ways() -> Array[Vector2]:
	var out: Array[Vector2] = [facing]
	if _fork:
		for turn: float in [-1.0, 1.0]:
			out.append(Rules.screen(Rules.ground(facing).normalized().rotated(deg_to_rad(rules.fork_angle) * turn)))
	return out


## 굳힌 방향으로 달려듭니다. 지나간 자리에 있던 주인공이 맞습니다.
func _dash(dt: float, now: Dictionary) -> void:
	var hero := world.hero
	var far: float = _dash_far / now.strike * dt
	var from := position
	position = world.settle(position + Rules.screen(Rules.ground(facing).normalized()) * far)
	if not _struck and Rules.in_lane(from, facing, hero.position, hero.radius * 0.5, -radius, far + radius + 20.0, now.wide):
		_struck = true
		world.hero_hit(now.damage, facing, now.push)


## 방금 한 공격에 틈 없이 이을 공격. 없으면 "". 처음 두 번의 공격에는 잇지 않습니다.
func _chain() -> String:
	if only != "":
		return ""
	if moves_done <= rules.first.size() or _chained >= (rules.hot_chains if burning else rules.chains):
		return ""
	if randf() >= (rules.hot_chain if burning else rules.chain):
		return ""
	match move:
		"sweep":
			return "back" if randf() < 0.6 else "slam"
		"back":
			return "slam" if burning else ""
		"thrust":
			return "sweep" if burning else ""
	return ""


func _recover() -> void:
	move = ""
	_chained = 0
	if not burning and hp <= rules.hp * rules.half:
		_ignite()
		return
	var span: Array = rules.hot_gap if burning else rules.gap
	_pause = randf_range(span[0], span[1])
	_circle = 1.0 if randf() < 0.5 else -1.0
	enter("idle")


## 체력이 절반 아래가 되어 대검에 불이 붙습니다. 그동안은 베이지 않고, 불이 붙는 순간 가까운 주인공을 밀어냅니다.
func _ignite() -> void:
	move = ""
	_link = ""
	_burst = false
	slide = Vector2.ZERO
	enter("ignite")
	Sound.play("warn", -3.0, 0.02)


func take(damage: float, _way: Vector2, _push: float, _heavy: bool) -> void:
	hp = maxf(0.0, hp - damage)
	rested = 0.0
	awake = true
	flash()
	if not alive():
		move = ""
		_link = ""
		slide = Vector2.ZERO
		air = 0.0
		air_speed = 0.0
		enter("kneel")
		Sound.play("chief_kneel", 0.0, 0.0)


## 대검의 끝이 닿는 바닥의 자리.
func _tip(far: float) -> Vector2:
	return position + Rules.screen(Rules.ground(facing).normalized()) * far


## 바닥에 그릴 예고. 판정과 같은 값을 줍니다. shape 는 fan(부채꼴이나 동그라미) 또는 lane(곧은 줄)입니다.
func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state != "warn":
		return out
	var now: Dictionary = moves[move]
	match move:
		"sweep", "back", "spin":
			out.append({"facing": facing, "shape": "fan", "from": position + facing * float(now.lunge) * 0.5, "reach": now.reach + 8.0, "arc": now.arc})
		"slam", "late":
			out.append({"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": now.reach, "wide": now.wide})
			if burning:
				var fire: Dictionary = Rules.CHIEF_FIRE
				for way in _fire_ways():
					out.append({"facing": way, "shape": "lane", "from": position, "near": now.reach if way == facing else fire.from - fire.radius,
						"far": fire.reach + fire.radius, "wide": fire.radius * 2.0, "hot": true})
		"thrust":
			out.append({"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": _dash_far + radius + 20.0, "wide": now.wide})
		"leap":
			out.append({"facing": facing, "shape": "fan", "from": target, "reach": now.radius, "arc": 360.0})
	return out


# --- 임시 그림 ---

static func _ease(x: float) -> float:
	return smoothstep(0.0, 1.0, clampf(x, 0.0, 1.0))


func _show(moved: float) -> void:
	_blade.visible = not _real()
	if _real():
		_show_art(moved)
		return
	figure.lean = 0.0
	figure.squeeze = 1.0
	figure.position.x = 0.0
	var angle := 0.6       # 쉬는 자세: 대검을 앞으로 비스듬히 내립니다
	var raise := 0.0       # 머리 위로 든 정도
	var pull := 0.0        # 손을 뒤로 당기거나(-) 앞으로 내민(+) 거리
	var plant := false     # 대검을 몸 앞에 세워 짚었는지
	_sunk = 0.0
	if not _swept.is_empty():
		_swept[2] -= get_process_delta_time() * 5.0
		if _swept[2] <= 0.0:
			_swept.clear()
	match state:
		"warn":
			var now: Dictionary = moves[move]
			figure.position.x = sin(t * 70.0) * 1.5 * ripe()
			match move:
				"sweep":
					angle = lerpf(0.6, -2.5, _ease(t / 0.3))
					figure.lean = -0.14
				"back":
					angle = lerpf(2.3, 2.6, _ease(t / 0.2))
					figure.lean = -0.14
				"spin":
					# 대검을 낮게 뒤로 돌리고 몸을 웅크립니다
					angle = lerpf(0.6, -2.9, _ease(t / 0.35))
					figure.squeeze = 1.0 - 0.1 * _ease(t / 0.35)
				"slam", "late":
					# 늦은 내려찍기는 대검을 천천히 올립니다. 처음부터 구별되는 신호입니다
					raise = _ease(t / float(now.get("raise", 0.28)))
					angle = 0.0
					figure.lean = -0.1 * raise
					figure.squeeze = 1.0 + 0.04 * raise
					if move == "late" and t > moves.slam.warn:
						# 한 박자 더 버티는 동안 몸을 더 젖히고 크게 떱니다
						figure.lean = -0.2
						figure.position.x = sin(t * 95.0) * 3.0
				"thrust":
					angle = 0.0
					pull = -44.0 * _ease(t / 0.3)
					figure.lean = -0.2
				"leap":
					angle = 0.0
					if t < now.crouch:
						figure.squeeze = 1.0 - 0.16 * _ease(t / 0.2)
						raise = 0.4 * _ease(t / float(now.crouch))
					else:
						raise = 1.0
						figure.position.x = 0.0
		"strike":
			var now: Dictionary = moves[move]
			var x := clampf(t / float(now.strike), 0.0, 1.0)
			match move:
				"sweep":
					angle = lerpf(-2.5, 2.3, x)
					_swept = [-2.5, angle, 1.0]
					figure.lean = 0.2
				"back":
					angle = lerpf(2.6, -2.3, x)
					_swept = [2.6, angle, 1.0]
					figure.lean = 0.2
				"spin":
					angle = lerpf(-2.9, -2.9 + TAU, x)
					_swept = [-2.9, angle, 1.0]
				"slam", "late", "leap":
					angle = 0.0
					_sunk = 1.0
					figure.lean = 0.25
					figure.squeeze = 0.93
				"thrust":
					angle = 0.0
					pull = 36.0
					figure.lean = 0.3
		"rest":
			# 이어 칠 때는 대검을 내리지 않습니다. 틈이 아니라는 신호입니다
			var rest: float = moves[move].rest - t if _link == "" else 9.0
			match move:
				"sweep":
					angle = lerpf(0.6, 2.3, _ease(rest / 0.25))
					figure.lean = 0.12 if _link == "" else -0.05
				"back":
					angle = lerpf(0.6, -2.3, _ease(rest / 0.25))
					figure.lean = 0.12
				"spin":
					angle = lerpf(0.6, 3.38, _ease(rest / 0.3))
					figure.lean = 0.1
				"slam", "late", "leap":
					# 틈이 끝나기 조금 전에 대검을 뽑습니다. 물러날 때를 알립니다
					angle = 0.0
					_sunk = _ease(rest / 0.3)
					figure.lean = 0.22 * _sunk
					figure.squeeze = 1.0 - 0.07 * _sunk
				"thrust":
					angle = 0.1
					pull = 36.0 * _ease(rest / 0.3)
					figure.lean = 0.14
		"hop":
			figure.lean = -0.22
			angle = 1.1
		"ignite":
			raise = _ease(t / 0.4)
			angle = 0.0
			figure.lean = -0.08
			figure.position.x = sin(t * 80.0) * 2.0 * (1.0 if not _burst else 0.3)
		"kneel":
			plant = true
			figure.squeeze = lerpf(1.0, 0.74, _ease(t / 0.5))
			figure.lean = 0.12
		_:
			if moved > 0.2:
				_step += moved
				figure.squeeze = 1.0 + 0.025 * sin(_step * 0.085)
			else:
				figure.squeeze = 1.0 + 0.01 * sin(_breath * 2.4)
	figure.light(0.22 * _heat)
	figure.show_frame("temp", 0, facing)
	var along := Rules.ground(facing).normalized()
	_hand = Vector2(facing.x * 22.0, -88.0 + facing.y * 10.0) + Rules.screen(along) * pull + Vector2(0, -34.0 * raise - air)
	_way = Rules.screen(Vector2.from_angle(along.angle() + angle)).lerp(Vector2.UP, raise)
	if plant:
		_hand = Vector2(facing.x * 26.0, -78.0 * figure.squeeze)
		_way = Vector2(0.06 * signf(facing.x + 0.01), 0.62)
	_blade.position.x = figure.position.x
	_shine.position.x = figure.position.x
	_blade.queue_redraw()
	_shine.queue_redraw()


## 지금 하는 동작의 진짜 그림이 있는지.
func _real() -> bool:
	return Figure.sheet(kind, "idle") != null and (move == "" or Figure.sheet(kind, SHEET[move]) != null)


## 진짜 그림. 공격의 시트는 [젖히기 1, 2, 3(버팀), 치는 장들, 친 뒤 1, 2] 입니다. 치는 장의 수는 시트마다 다릅니다(칸 수 - 5).
func _show_art(moved: float) -> void:
	figure.position.x = 0.0
	_sunk = 0.0
	_hand = CHEST
	_way = Rules.screen(Rules.ground(facing).normalized())
	if not _swept.is_empty():
		_swept[2] -= get_process_delta_time() * 5.0
		if _swept[2] <= 0.0:
			_swept.clear()
	var motion := "idle"
	var frame := 0
	var way := facing
	match state:
		"warn":
			var now: Dictionary = moves[move]
			motion = SHEET[move]
			# 젖히는 석 장. 늦은 내려찍기는 대검을 천천히 올립니다
			frame = mini(int(t / (float(now.get("raise", 0.3)) / 3.0)), 2)
			figure.position.x = sin(t * 70.0) * 1.5 * ripe()
			if move == "late" and t > moves.slam.warn:
				figure.position.x = sin(t * 95.0) * 3.0       # 한 박자 더 버티는 동안 크게 떱니다
			elif move == "leap":
				frame = 0 if t < now.crouch * 0.5 else (1 if t < now.crouch else 2)
				if t >= now.crouch:
					figure.position.x = 0.0
		"strike":
			var x := clampf(t / float(moves[move].strike), 0.0, 1.0)
			motion = SHEET[move]
			var hits := Figure.frames(kind, motion) - 5
			frame = 3 + mini(int(x * hits), hits - 1)
			match move:
				"spin":
					# 벤 장을 방향을 돌려 가며 보여 한 바퀴를 돕니다
					frame = 3 + hits - 1
					way = Rules.screen(Rules.ground(facing).normalized().rotated(TAU * x))
					_swept = [-2.9, -2.9 + TAU * x, 1.0]
		"rest":
			# 이어 칠 때는 벤 자세로 버팁니다. 틈이 끝나기 조금 전에 대검을 거둡니다
			var left: float = moves[move].rest - t if _link == "" else 9.0
			if left > 0.14:
				motion = SHEET[move]
				var last := Figure.frames(kind, motion) - 3       # 치는 장의 마지막
				frame = last if _link != "" or t < 0.06 else (last + 1 if t < 0.2 else last + 2)
		"ignite":
			# 대검을 머리 위로 들어 올립니다
			motion = "slam" if Figure.sheet(kind, "slam") != null else "idle"
			frame = mini(int(t / 0.13), 2)
			figure.position.x = sin(t * 80.0) * 2.0 * (1.0 if not _burst else 0.3)
		"kneel":
			# 비틀거리다 대검을 짚고 한쪽 무릎을 꿇습니다. 마지막 장에서 멈춥니다
			if Figure.sheet(kind, "kneel") != null:
				motion = "kneel"
				frame = mini(int(t / KNEEL), Figure.frames(kind, "kneel") - 1)
		"act":
			motion = _pose[0]
			frame = _pose[1] if _pose[1] >= 0 else int(t * 7.0) % maxi(Figure.frames(kind, motion), 1)
		"hop":
			pass
		_:
			if moved > 0.2:
				motion = "walk"
				frame = stride(moved, STEP, Figure.frames(kind, "walk"))
	figure.light(0.22 * _heat)
	figure.show_frame(_hot(motion), frame, way)
	_cell = [_hot(motion), figure.row(_hot(motion), way), frame]
	_shine.position.x = figure.position.x
	_shine.queue_redraw()


## 달아오른 대검에서 불티가 날립니다. 지금 그린 칸의 칼날 위에서 나오고, 휘두르는 동안에는 더 많이 튑니다.
func _shed(dt: float) -> void:
	if _points.is_empty() and FileAccess.file_exists(BLADE_POINTS):
		_points = JSON.parse_string(FileAccess.get_file_as_string(BLADE_POINTS))
	var rows: Array = _points.get(_cell[0], [])
	if _cell[1] < 0 or _cell[1] >= rows.size() or _cell[2] >= rows[_cell[1]].size():
		return
	var points: Array = rows[_cell[1]][_cell[2]]
	if points.is_empty():
		return
	_ember -= dt * (3.0 if state == "strike" else 1.0)
	while _ember < 0.0:
		_ember += EMBER
		var point: Array = points.pick_random()
		var at := position + figure.position + (Vector2(point[0], point[1]) - FOOT) * ZOOM
		world.ember(at)


## 불이 붙은 뒤에는 달아올라 불타는 대검의 시트(<이름>_hot)를 씁니다. 칸의 뜻은 보통 시트와 같습니다.
func _hot(motion: String) -> String:
	return motion + "_hot" if burning and Figure.sheet(kind, motion + "_hot") != null else motion


func _blade_tip() -> Vector2:
	return _hand + _way * BLADE * (1.0 - 0.14 * _sunk)


func _paint_blade() -> void:
	var tip := _blade_tip()
	var along := _way.normalized()
	var side := Vector2(-along.y, along.x)
	if _sunk > 0.5 and state != "kneel":
		for i in 6:          # 대검이 박힌 자리의 갈라진 금
			var crack := Vector2.from_angle(TAU * i / 6.0 + 0.4)
			_blade.draw_line(tip, tip + Vector2(crack.x * 34.0, crack.y * 18.0), Color(0.06, 0.04, 0.05, 0.7), 3.0)
	_blade.draw_line(_hand - along * 24.0, _hand, Color("2e211c"), 7.0)
	_blade.draw_line(_hand - side * 17.0, _hand + side * 17.0, Color("8c6a3a"), 6.0)
	_blade.draw_line(_hand, tip, Color("17131a"), 17.0)
	_blade.draw_line(_hand + along * 3.0, tip - along * 3.0, Color("8d96a2"), 11.0)
	_blade.draw_line(_hand + along * 6.0, tip - along * 8.0, Color("5a2a22"), 3.0)      # 식어 있는 불의 홈


## 진짜 그림 위에 얹는 벤 자국. 칼끝이 지나간 자리에 초승달 모양으로 남고, 꼬리로 갈수록 가늘고 흐립니다.
func _paint_trail(hot: Color) -> void:
	if _swept.is_empty() or absf(_swept[1] - _swept[0]) < 0.2:
		return
	var tint := hot.lerp(Color(1.0, 0.96, 0.86), 1.0 - _heat)
	var middle := Rules.ground(facing).angle()
	# 한 바퀴를 돌 때는 칼끝 뒤의 꼬리만 남깁니다
	var from: float = _swept[0] if absf(_swept[1] - _swept[0]) < TAIL else _swept[1] - signf(_swept[1] - _swept[0]) * TAIL
	for layer: Array in [[TRAIL, 46.0, 0.34], [TRAIL - 5.0, 20.0, 0.85]]:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		var shades := PackedColorArray()
		for i in 21:
			var x := i / 20.0
			var way := Rules.screen(Vector2.from_angle(middle + lerpf(from, _swept[1], x)))
			outer.append(_hand + way * float(layer[0]))
			inner.append(_hand + way * (float(layer[0]) - 2.0 - float(layer[1]) * x * x))
			shades.append(Color(tint, float(layer[2]) * x * _swept[2]))
		for i in 20:      # 한 덩어리로 그리면 가는 꼬리에서 삼각형으로 나누지 못할 때가 있어 네모로 나눠 그립니다
			_shine.draw_polygon([outer[i], outer[i + 1], inner[i + 1], inner[i]], [shades[i], shades[i + 1], shades[i + 1], shades[i]])


## 빛을 받지 않고 스스로 빛나는 것: 벤 자국, 달아오른 날, 방향을 굳히는 순간의 번쩍임.
func _paint_shine() -> void:
	var tip := _blade_tip()
	var along := _way.normalized()
	var hot := Color(1.0, 0.55, 0.16)
	if _real():
		_paint_trail(hot)
		return
	if not _swept.is_empty():
		var points := PackedVector2Array()
		var middle := Rules.ground(facing).angle()
		for i in 25:
			var angle: float = middle + lerpf(_swept[0], _swept[1], i / 24.0)
			points.append(_hand + Rules.screen(Vector2.from_angle(angle)) * BLADE)
		var tint := hot.lerp(Color(1.0, 0.96, 0.86), 1.0 - _heat)
		_shine.draw_polyline(points, Color(tint, 0.30 * _swept[2]), 30.0)
		_shine.draw_polyline(points, Color(tint, 0.75 * _swept[2]), 9.0)
	if _heat > 0.0:
		var flick := 0.85 + 0.15 * sin(world.clock * 31.0)
		_shine.draw_line(_hand, tip, Color(hot, 0.20 * _heat), 30.0)
		_shine.draw_line(_hand + along * 3.0, tip - along * 3.0, Color(1.0, 0.42, 0.10, 0.9 * _heat), 11.0)
		_shine.draw_line(_hand + along * 6.0, tip - along * 8.0, Color(1.0, 0.88, 0.5, _heat * flick), 4.0)
	if _glint > 0.0:
		for i in 4:
			var ray := Vector2.from_angle(PI * 0.25 + PI * 0.5 * i) * (10.0 + 26.0 * _glint) * (1.5 if i % 2 == 0 else 0.8)
			_shine.draw_line(tip - ray, tip + ray, Color(1.0, 0.97, 0.8, _glint), 3.0)
