class_name Spiderling
extends Beast
## 새끼 거미(Rules.SPIDERLING). 어미가 울면 넷이 실을 타고 내려와, 싸우지 못하는 토비와 에일라부터 뭅니다. 한두 대면 쓰러지고, 어미가 쓰러지면 흩어져 달아납니다.
## 상태: come 실을 타고 내려옴, idle 맴돎, warn 겨눔, strike 뛰어 묾, low 내려앉음, stagger 맞아 움찔함, scatter 달아남, dead 쓰러짐.
## 그림은 어미의 것(assets/characters/spider)을 두 배로 키우지 않고 그대로 씁니다.

const FOOT := Vector2(128, 148)
const LAP := 74.0        # 걷는 그림의 한 바퀴에 가는 거리
const COME := 0.85       # 내려오는 시간과, 내려오기 시작하는 높이
const FROM := 460.0
const HOP := 26.0
const SEAT := 60.0
const FALL := 0.055
const GONE := 0.95       # 쓰러진 뒤 사라지기까지
const RUN := 1.3         # 흩어져 달아나는 시간

var _high := 0.0
var _late := 0.0         # 내려오기 시작하기까지
var _again := 1.0
var _spin := 1.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _far := 0.0
var _stung := {}
var _lap := 0.0
var _out := Vector2.RIGHT


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = Rules.SPIDERLING
	hp = rules.hp
	radius = rules.radius
	head = 72.0
	core = 26.0
	add_child(figure)
	figure.foot = FOOT
	figure.setup("spider", true)
	figure.outline()
	var luck := fmod(position.x * 0.37 + position.y * 0.61, 1.0)
	_spin = 1.0 if luck < 0.5 else -1.0
	_breath = luck * 3.0
	_again = randf_range(0.6, 1.8)


## 지금 자리로 실을 타고 내려옵니다. 다 내려오기까지는 덤비지도 맞지도 않습니다.
func come(late := 0.0) -> void:
	awake = false
	_late = late
	_high = FROM
	enter("come")


func overhead() -> bool:
	return _high > 30.0 or state == "strike"


func can_be_hit() -> bool:
	return super() and state != "come"


## 약한 사람을 먼저 봅니다.
func taste(who: Node2D) -> float:
	return -float(rules.weak) if who is FellowPriest or who is FellowElf else 0.0


func warning() -> bool:
	return state == "warn" or state == "strike"


func ripe() -> float:
	return clampf(t / float(rules.warn), 0.0, 1.0) if state == "warn" else 1.0


func left() -> float:
	return maxf(0.0, float(rules.warn) - t) if state == "warn" else 0.0


func lands(who: Node2D) -> float:
	return left() + float(rules.dive) * clampf(Rules.span(who.position - position) / maxf(_far, 1.0), 0.0, 1.0) if state == "warn" else 0.0


func nears(who: Node2D) -> float:
	var pace := float(rules.dive) / maxf(_far, 1.0)
	return maxf(0.0, lands(who) - (float(rules.wide) * 0.5 + 8.0) * pace)


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if warning():
		out.append({"facing": facing, "shape": "lane", "from": _from if state == "strike" else position, "near": 0.0, "far": _far + float(rules.wide) * 0.5, "wide": rules.wide})
	return out


func open_up(_sec: float, _stun: bool, way: Vector2) -> void:      # 불려 온 리드에게 맞으면 그대로 나가떨어집니다
	take(hp, way, 120.0, true)


func flinch(way: Vector2, push: float, _heavy: bool) -> void:
	locked = false
	shove(way, minf(push + 20.0, 90.0))
	enter("stagger")


func fall(way: Vector2, push: float) -> void:
	super(way, push)
	_high = 0.0
	shove(way, clampf(push, 50.0, 150.0))
	Sound.play("spiderling_die" if Sound.has("spiderling_die") else "slime_pop", -8.0, 0.2)


## 어미를 잃고 흩어져 달아납니다. 더는 싸우지 않습니다.
func scatter() -> void:
	if not alive():
		return
	hp = 0.0
	locked = false
	gap = 0.0
	_high = 0.0
	_out = Rules.ground(position - world.party.pack.hub()).normalized().rotated(randf_range(-0.5, 0.5))
	enter("scatter")


func _live(dt: float) -> void:
	match state:
		"come":
			var x := clampf((t - _late) / COME, 0.0, 1.0)
			_high = FROM * (1.0 - x) * (1.0 - x * 0.3)
			if x >= 1.0:
				_high = 0.0
				awake = true
				world.dust(position, 5)
				Sound.play("slime_land", -14.0, 0.2)
				enter("idle")
		"idle":
			if awake and prey != null:
				_prowl(dt)
		"warn":
			_crouch()
		"strike":
			var x := clampf(t / float(rules.dive), 0.0, 1.0)
			position = _from.lerp(_to, x)
			_high = HOP * 4.0 * x * (1.0 - x)
			for who in bite({"shape": "lane", "from": position, "facing": facing, "near": 0.0, "far": float(rules.wide) * 0.5, "wide": rules.wide}, rules.damage, rules.push, position - facing * 30.0, _stung):
				_stung[who] = true
			if x >= 1.0:
				_high = 0.0
				locked = false
				enter("low")
		"low":
			if t >= rules.low:
				_again = randf_range(rules.every[0], rules.every[1])
				prey = world.party.pick(self)
				enter("idle")
		"stagger":
			if t >= rules.stagger:
				enter("idle")
		"scatter":
			facing = Rules.screen(_out).normalized()
			position = world.settle(position + Rules.screen(_out) * 330.0 * dt)
			figure.modulate.a = clampf((RUN - t) / 0.4, 0.0, 1.0)
			if t > RUN:
				world.remove(self)
		"dead":
			figure.modulate.a = clampf((GONE - t) / 0.3, 0.0, 1.0)
			if t > GONE:
				world.remove(self)
	air = _high
	air_speed = 0.0
	figure.position.y = -air


func _prowl(dt: float) -> void:
	_again -= dt
	var to := prey.position - position
	var d := Rules.span(to)
	_turn_to(to, 9.0 * dt)
	seat += dt * _spin * 1.1
	var spot := prey.position + Rules.screen(Vector2.from_angle(seat)) * float(rules.ring)
	if not world.open_line(prey.position, spot):
		_spin *= -1.0
	_walk(dt, spot if d < 220.0 else prey.position, 1.0 if d > 150.0 else 0.6)
	if _again <= 0.0 and d < float(rules.far) - 20.0 and _free_to_bite():
		aim()
		Sound.play("spiderling_hiss" if Sound.has("spiderling_hiss") else "warn", -11.0, 0.2)


## 한꺼번에 벼르는 수를 묶고, 다른 공격과 어중간하게 겹치지 않게 합니다.
func _free_to_bite() -> bool:
	return (world.foes.filter(func(foe: Bandit) -> bool: return foe != self and foe is Spiderling and foe.alive() and foe.warning()).size() < int(rules.together)
			and world.party.clear_of(self, prey, float(rules.warn) + float(rules.dive) * 0.7))


func _crouch() -> void:
	var to := prey.position - position if world.party.up(prey) else facing
	if t < float(rules.warn) - float(rules.lock):
		if to != Vector2.ZERO:
			facing = to.normalized()
		_far = clampf(Rules.span(to) + float(rules.over), 90.0, rules.far)
	else:
		locked = true
	if t < rules.warn:
		return
	_from = position
	_far = world.walk_way(position, Rules.screen(Rules.ground(facing).normalized()), _far)
	_to = world.settle(_from + Rules.screen(Rules.ground(facing).normalized()) * _far)
	_stung.clear()
	enter("strike")
	Sound.play("spiderling_leap" if Sound.has("spiderling_leap") else "goblin_hop", -9.0, 0.15)


# --- 보이기 ---

func _show(moved: float) -> void:
	figure.position.x = 0.0
	match state:
		"come":
			figure.show_frame("hang", int(_breath * 8.0) % maxi(figure.columns("hang"), 1), facing)
		"warn":
			figure.position.x = roundf(sin(t * 70.0)) if locked else 0.0
			figure.show_frame("rear", mini(int(t / 0.2 * 3.0), 2) if t < 0.2 else 3 + int(t * 10.0) % 4, facing)
		"strike":
			figure.show_frame("land", 0 if t < float(rules.dive) * 0.7 else 1, facing)
		"low":
			figure.show_frame("land", 2 + mini(int(t / 0.4 * 4.0), 3), facing) if t < 0.4 else _crawl(moved)
		"stagger":
			figure.position.x = roundf(sin(t * 50.0) * 2.0 * (1.0 - t / float(rules.stagger)))
			figure.show_frame("reel", int(t * 12.0) % maxi(figure.columns("reel"), 1), facing)
		"dead":
			figure.show_frame("fall", int(t / FALL), facing)
		_:
			_crawl(moved)
	queue_redraw()


func _crawl(moved: float) -> void:
	if moved > 0.2:
		_lap = fposmod(_lap + moved / LAP, 1.0)
		figure.show_frame("walk", int(_lap * maxi(figure.row_frames("walk", facing), 1)), facing)
	else:
		figure.show_frame("idle", int(_breath * BREATH_FPS) % maxi(figure.row_frames("idle", facing), 1), facing)


func _draw() -> void:
	var size := clampf(1.0 - _high / 520.0, 0.3, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.46))
	draw_circle(Vector2.ZERO, 36.0 * size, Color(0.03, 0.02, 0.05, 0.36))
	draw_set_transform(Vector2.ZERO)
	if state == "come":
		draw_line(Vector2(0, -_high - SEAT), Vector2(0, minf(world.shown().position.y - position.y - 30.0, -_high - SEAT - 40.0)), Color(0.93, 0.96, 0.98, 0.8), 2.0)
