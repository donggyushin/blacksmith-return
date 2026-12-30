class_name Hornet
extends Beast
## 왕말벌(Rules.HORNET). 머리 위를 맴돌다가 한 줄로 내리꽂히며 쏩니다. 맴도는 동안에는 칼이 닿지 않습니다.
## 벨 틈은 둘입니다: 내리꽂힌 뒤 낮게 떠 있는 동안, 그리고 화살에 떨어져 땅에서 버둥거리는 동안(이때 칼이 더 들어감). 쏘이면 독이 듭니다.
## 첫 화살에는 공중에서 휘청이고, 이어 쏜 둘째나 한꺼번에 쏜 셋(rules.sturdy)에 떨어집니다. 벼르던 벌은 휘청이면서도 그대로 내리꽂힙니다.
## 상태: come 숲에서 날아듦, idle 맴돎, warn 겨눔, strike 내리꽂힘, low 낮게 떠 있음, rise 다시 떠오름, drop 화살에 맞아 떨어짐, lie 땅에서 버둥거림, stagger 베여 휘청임, dead 사라짐.
## 그림은 assets/characters/hornet/<동작>.png 이고, 발의 자리(FOOT. 256 칸으로 넓혔을 때의 자리)는 몸의 한가운데에서 맨 아래입니다.

const FOOT := Vector2(128, 200)
## 동작마다 쓸 장 [처음, 장 수].
const ACTS := {"aim": {"raise": [0, 2], "loop": [2, 2]}, "drop": {"raise": [0, 2], "loop": [2, 6]}}
const FLY_FPS := 20.0
const FLAIL_FPS := 12.0
const GONE := 0.42       # 쓰러진 뒤 사라지기까지
const REACHED := 64.0    # 이보다 낮게 있으면 칼이 닿습니다
const COME := 430.0      # 숲에서 날아드는 빠르기
const JOLT := 0.42       # 화살에 맞고 공중에서 휘청이는 시간
const OVER := 100.0      # 노리는 사람의 바로 위에서는 겨누지 않습니다. 내리꽂힐 길이 보여야 피할 수 있습니다

var _high := 0.0
var _again := 1.0        # 다시 내리꽂히기까지
var _spin := 1.0         # 맴도는 쪽
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _far := 0.0
var _fell := 0.0         # 떨어지기 시작한 높이
var _stung := {}
var _low_left := 0.0
var shaken := 0.0        # 하늘에서 화살에 다친 만큼
var _jolt := 0.0         # 휘청이는 남은 시간과, 튕겨 나가는 쪽
var _jolt_way := Vector2.ZERO


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = Rules.HORNET
	hp = rules.hp
	radius = rules.radius
	head = 82.0
	core = 34.0
	_high = rules.high
	add_child(figure)
	figure.foot = FOOT
	figure.setup("hornet", true)
	figure.outline()      # 꽃밭에 묻히지 않게
	var luck := fmod(position.x * 0.37 + position.y * 0.61, 1.0)
	_spin = 1.0 if luck < 0.5 else -1.0
	_breath = luck * 3.0
	_again = randf_range(0.8, 0.8 + float(rules.every[1]))


## 둘레의 숲(지금 자리, 높이 high)에서 to 로 날아듭니다. 다 들어오기까지는 덤비지도 맞지도 않습니다.
func come(to: Vector2, high: float) -> void:
	awake = false
	_high = high
	_from = position
	_to = to
	_again = randf_range(0.7, 1.8)
	facing = (to - position).normalized() if to != position else facing
	enter("come")


func overhead() -> bool:
	return _high > 40.0


## 높이 떠 있는 동안에는 벽과 벼랑 위도 지나갑니다. 그동안에는 걸을 수 있는 땅으로 되돌리지 않습니다.
func step_body(dt: float) -> void:
	var was := position
	super(dt)
	if _high >= REACHED or state in ["come", "drop"]:
		position = was


func can_be_hit() -> bool:
	return alive() and _high < REACHED and staged == ""


## 하늘에 떠 있는지. 에일라가 먼저 노립니다.
func aloft() -> bool:
	return alive() and _high >= REACHED and state != "drop"


## 불려 온 리드에게 맞아도 땅에 떨어집니다. 하늘에 떠 있는 동안에는 리드가 닿지 못합니다(opens).
func open_up(_sec: float, stun: bool, way: Vector2) -> void:
	awake = true
	flash()
	if stun:
		_drop_down(way * 34.0)


func soak(damage: float) -> float:
	return damage * (rules.gap if gap > 0.0 else 1.0)


func warning() -> bool:
	return state == "warn" or state == "strike"


func ripe() -> float:
	return clampf(t / rules.warn, 0.0, 1.0) if state == "warn" else 1.0


func left() -> float:
	return maxf(0.0, rules.warn - t) if state == "warn" else 0.0


func lands(who: Node2D) -> float:
	return left() + float(rules.dive) * clampf(Rules.span(who.position - position) / maxf(_far, 1.0), 0.0, 1.0) if state == "warn" else 0.0


func nears(who: Node2D) -> float:
	var pace := float(rules.dive) / maxf(_far, 1.0)      # 1px 을 가는 데 걸리는 시간
	var ahead := float(rules.wide) * 0.5 + 8.0           # 몸의 앞이 먼저 닿습니다
	if state != "strike":
		return maxf(0.0, lands(who) - ahead * pace)
	var gone := Rules.span(position - _from)
	var far := Rules.span(who.position - _from)
	return INF if far < gone - ahead else maxf(0.0, far - gone - ahead) * pace


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if warning():
		out.append({"facing": facing, "shape": "lane", "from": _from if state == "strike" else position, "near": 0.0, "far": _far + float(rules.wide) * 0.5, "wide": rules.wide})
	return out


## 하늘에서 화살에 damage 만큼 다쳤습니다. 모두 sturdy 만큼 다치면 떨어지고, 그보다 덜하면 way 쪽으로 튕겨 휘청입니다. 떨어뜨렸으면 true.
func shoot_down(damage: float, way: Vector2) -> bool:
	if not aloft():
		return false
	awake = true
	shaken += damage
	if shaken >= rules.sturdy:
		_drop_down(Vector2.ZERO)
		return true
	_jolt = JOLT
	_jolt_way = Rules.screen(Rules.ground(way).normalized())
	world.splash(position + Vector2(0, -core - _high), way, 10, 0.55, [Color("f0a63c"), Color("e8eef0"), Color("5a3a26")])      # 부서진 껍질과 찢긴 날개
	Sound.play("pebble_hit", -3.0, 0.1)
	return false


## 떠 있으면 그 높이의 몸에서 튑니다.
func spatter(way: Vector2, count: int, power: float) -> void:
	world.sparks(position + Vector2(0, -core - _high), way, count, power)


## 떨어집니다. 벽 위에 떠 있었으면 가까운 땅으로 비스듬히 떨어집니다. off 는 밀려나는 만큼입니다.
func _drop_down(off: Vector2) -> void:
	_from = position
	_to = world.settle(position + off)
	_fell = _high
	shaken = 0.0
	_jolt = 0.0
	locked = false
	enter("drop")
	Sound.play("hornet_down", -4.0, 0.1)


func flinch(way: Vector2, push: float, _heavy: bool) -> void:
	if state in ["lie", "drop"]:      # 버둥거리는 동안에는 맞아도 일어나지 못합니다
		shove(way, minf(push, 30.0))
		return
	if state in ["low", "rise", "stagger", "strike"]:
		_low_left = maxf(_low_left - t if state == "low" else 0.0, 0.35)
		shove(way, minf(push, 60.0))
		facing = -way.normalized() if way != Vector2.ZERO else facing
		enter("stagger")


func fall(way: Vector2, push: float) -> void:
	super(way, push)
	shove(way, minf(push, 120.0))
	world.puff(position + Vector2(0, -core - _high * 0.5), 0.55, Color("f2c64a"))
	Sound.play("slime_pop", -7.0, 0.2)


func _live(dt: float) -> void:
	_jolt = maxf(0.0, _jolt - dt)
	match state:
		"come":
			var x := clampf(t * COME / maxf(_from.distance_to(_to), 1.0), 0.0, 1.0)
			position = _from.lerp(_to, x) + Vector2(0, 14.0 * sin(t * 9.0) * (1.0 - x))
			_high = lerpf(maxf(_high, rules.high), rules.high, x)
			if x >= 1.0:
				awake = true
				enter("idle")
		"idle" when _jolt > 0.0:      # 튕겨 나가며 가라앉았다가 다시 떠오릅니다. 그동안에는 겨누지 못합니다
			position += _jolt_way * 200.0 * _jolt / JOLT * dt
			_high = rules.high - 32.0 * sin(PI * _jolt / JOLT)
		"idle":
			_high = move_toward(_high, rules.high + 9.0 * sin(_breath * 2.6), 240.0 * dt)
			if awake and prey != null:
				_hover(dt)
			else:
				position = world.settle(position + Rules.screen(Vector2.from_angle(_breath * 1.3 * _spin)) * 40.0 * dt)
		"warn":
			var to := prey.position - position if world.party.up(prey) else facing
			_high = move_toward(_high, rules.high * 0.82, 60.0 * dt)
			if t < rules.warn - rules.lock:
				if to != Vector2.ZERO:
					facing = to.normalized()
				_far = clampf(Rules.span(to) + float(rules.over), 180.0, rules.far)
			else:
				locked = true
			if t >= rules.warn:
				_from = position
				_far = world.walk_way(position, Rules.screen(Rules.ground(facing).normalized()), _far)
				_to = world.settle(_from + Rules.screen(Rules.ground(facing).normalized()) * _far)
				_stung.clear()
				enter("strike")
				Sound.play("hornet_dive", -4.0, 0.1)
		"strike":
			var x := clampf(t / rules.dive, 0.0, 1.0)
			position = _from.lerp(_to, x)
			_high = lerpf(rules.high * 0.82, rules.skim, minf(x * 2.4, 1.0))
			for who in bite({"shape": "lane", "from": position, "facing": facing, "near": 0.0, "far": float(rules.wide) * 0.5, "wide": rules.wide}, rules.damage, rules.push, position - facing * 40.0, _stung):      # 바닥에 보이는 길의 안에서만 쏘입니다
				_stung[who] = true
				world.party.sicken(who, "poison")
			if x >= 1.0:
				locked = false
				_low_left = rules.low
				enter("low")
		"low":
			_high = rules.skim + 4.0 * sin(t * 9.0)
			if t >= _low_left:
				enter("rise")
		"stagger":
			_high = move_toward(_high, rules.skim, 200.0 * dt)
			if t >= rules.stagger:
				enter("low")
		"rise":
			_high = lerpf(rules.skim, rules.high, smoothstep(0.0, 1.0, t / rules.rise))
			if t >= rules.rise:
				_again = randf_range(rules.every[0], rules.every[1])
				prey = world.party.pick(self)
				enter("idle")
		"drop":
			var x := clampf(t / rules.drop, 0.0, 1.0)
			position = _from.lerp(_to, x)
			_high = _fell * (1.0 - x * x)
			if x >= 1.0:
				gap = rules.stun
				gap_full = gap
				world.dust(position, 7)
				Sound.play("fall", -8.0, 0.15)
				enter("lie")
		"lie":
			_high = 0.0
			if t >= rules.stun:
				enter("rise")
		"dead":
			_high = move_toward(_high, 0.0, 420.0 * dt)
			figure.modulate.a = clampf((GONE - t) / 0.2, 0.0, 1.0)
			if t > GONE:
				world.remove(self)
	air = _high      # 그림자의 크기와 그림의 높이. 떨어지는 셈(Actor.step_body)은 쓰지 않습니다
	air_speed = 0.0
	figure.position = Vector2(roundf(5.0 * sin(t * 60.0) * _jolt / JOLT), -air)


## 노리는 사람의 둘레를 맴돌다가, 틈이 나면 겨눕니다.
func _hover(dt: float) -> void:
	_again -= dt
	var to := prey.position - position
	facing = to.normalized() if to != Vector2.ZERO else facing
	seat += dt * _spin * float(rules.sway)
	var spot := prey.position + Rules.screen(Vector2.from_angle(seat)) * (float(rules.ring) + 26.0 * sin(_breath * 1.7))
	if not world.open_line(prey.position, spot):      # 벽이나 벼랑이 가까우면 트인 쪽으로 반대로 돕니다
		_spin *= -1.0
		seat += 2.0 * dt * _spin * float(rules.sway)
	_walk(dt, spot)
	var d := Rules.span(to)
	if _again <= 0.0 and d < 330.0 and (d > OVER or _again < -1.5) and world.open_line(position, prey.position) and world.party.free_to_dive(self):
		aim()
		Sound.play("warn", -9.0, 0.2)


## 가는 자리는 늘 걸어서 닿는 땅의 위입니다. 벽 너머에 머물면 벨 수 없어 싸움이 끝나지 않습니다.
func _walk(dt: float, spot: Vector2, pace := 1.0) -> void:
	var way := (world.settle(spot) - position).limit_length(1.0) + world.apart(self) * 0.9
	position += way.limit_length(1.0) * float(rules.speed) * pace * dt


# --- 보이기 ---

func _show(_moved: float) -> void:
	if _jolt > JOLT * 0.4 and state in ["idle", "warn", "rise"]:      # 맞는 순간의 장
		figure.show_frame("drop", 0, facing)
		return
	match state:
		"warn":
			var x: float = t / 0.2
			figure.show_frame("aim", ACTS.aim.raise[0] + int(x * 2.0) if x < 1.0 else ACTS.aim.loop[0] + int(_breath * FLY_FPS) % int(ACTS.aim.loop[1]), facing)
		"strike":
			figure.show_frame("dive", int(t / rules.dive * 2.0), facing)
		"drop":
			figure.show_frame("drop", mini(int(t / rules.drop * 2.0), 1), facing)
		"lie":
			figure.show_frame("drop", ACTS.drop.loop[0] + int(t * FLAIL_FPS) % int(ACTS.drop.loop[1]), facing)
		"dead":
			figure.show_frame("dead", int(t / 0.08), facing)
		_:
			figure.show_frame("fly", int(_breath * FLY_FPS) % 4, facing)


func _draw() -> void:
	var size := clampf(1.0 - air / 260.0, 0.45, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 26.0 * size, Color(0.03, 0.02, 0.05, 0.36))
