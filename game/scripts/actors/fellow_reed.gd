class_name FellowReed
extends Fellow
## 함께 싸우는 리드(Rules.REED). 칼을 뽑아 싸웁니다(맵 json 의 싸움에 sheathed 가 있으면 뽑지 않고 칼집째로 칩니다). 주인공이 치는 적이 아닌 다른 적을 맡고, 에일라나 토비에게 붙은 적이 있으면 그리로 먼저 갑니다.
## 단단한 괴물은 이따금 찔러 작은 틈을 내고(probe), 주인공이 부르면(E, world/tandem.gd) 달려와 큰 틈을 냅니다. 그 틈에 베는 것은 주인공의 몫입니다.

const CRIES := {      # 모두 초안
	"open": ["지금이야, 베어!", "빈틈!", "여기!"],      # 불려 와 큰 틈을 내며
	"probe": ["물러졌어!", "한 대 먹였다."],            # 스스로 작은 틈을 내며
	"high": ["너무 높아! 에일라!", "저건 안 닿아!"],    # 불렀는데 칠 수 있는 것이 하늘에만 있을 때
	"down": ["윽……. 잠깐만."],
	"thanks": ["살았다. 고마워."],
}

const DRAW := 0.5             # 싸움이 시작되면 칼을 뽑고, 끝나면 거두는 데 걸리는 시간

var _bare := false            # 칼을 뽑아 들고 있는지
var _mark: Bandit             # 맡은 적
var _pick_in := 0.0
var _again := 0.8
var _probe_in := 4.0
var _side := Vector2.ZERO     # 설 자리(적에게서 잰 것)
var _side_in := 0.0


func place(at: Vector2, face: Vector2) -> void:
	super(at, face)
	_bare = false
	_mark = null
	_again = 0.8
	_probe_in = 4.0


func _lines(key: String) -> Array:
	return CRIES[key]


func _arms(on: bool) -> void:
	if on == _bare or (on and world.party.sheathed()):
		return
	_bare = on
	_begin("draw" if on else "sheathe")
	Sound.play("roll", -14.0, 0.1)


## 칼을 뽑아 든 모습으로 둡니다. 연출에서 이미 뽑았을 때입니다(world/unsheathe.gd).
func bare(on: bool) -> void:
	_bare = on
	_was_fighting = on


func _armed(motion: String, plain: String) -> String:
	return super(motion, plain) if _bare else plain


## 뽑지 않았으면 베고 찌르는 그림 대신 칼집째로 치는 그림입니다.
func _shot(motion: String, part: String, x: float) -> void:
	super("strike" if not _bare and motion in ["slash", "thrust"] else motion, part, x)


func _plan(dt: float) -> Array:
	if not _bare and not world.party.sheathed():      # 싸움이 시작되는 순간에 맞고 있어 미처 뽑지 못했습니다
		_arms(true)
		return STILL
	_again -= dt
	_probe_in -= dt
	_pick_in -= dt
	if _pick_in <= 0.0 or not _good(_mark):
		_pick_in = 0.4
		var next := _choose()
		if next != _mark:
			_side_in = 0.0
		_mark = next
	if _mark == null:
		return STILL
	if not _mark.can_be_hit():      # 하늘에 떠 있는 것은 그것이 노리는 사람의 앞을 막아서며 기다립니다
		return _guard(dt)
	_side_in -= dt
	if _side_in <= 0.0:
		_side_in = 0.3
		_side = _landing(_mark)
	var gap := Rules.span(_mark.position - position) - _mark.radius
	if _again <= 0.0 and gap < rules.reach and world.free_line(position, _mark.position + _side):
		facing = (_mark.position - position).normalized()
		_begin("thrust" if _probes(_mark) else "slash")
		return STILL
	var at := _mark.position + _side
	if position.distance_to(at) < 12.0:
		return STILL
	return [_toward(at, dt), float(rules.speed) * clampf(0.5 + position.distance_to(at) / 90.0, 0.6, 1.0)]


## 아직 칠 수 있는 적인지(하늘에 떠 있는 것도 곧 내려옵니다). 이미 사라진 적도 물어보므로 foe 의 갈래를 적지 않습니다.
func _good(foe) -> bool:
	return is_instance_valid(foe) and _counts(foe)


## 단단한 가죽을 찔러 볼 때인지.
func _probes(foe: Bandit) -> bool:
	return _probe_in <= 0.0 and foe is Beast and (foe as Beast).tough()


## 맡을 적. 거리로 치되, 동료에게 붙은 적은 먼저, 주인공이 치는 적은 나중에 봅니다. 한 번 맡은 적은 쉽게 바꾸지 않습니다.
func _choose() -> Bandit:
	var best: Bandit
	var least := INF
	for foe in world.foes:
		if not _good(foe):
			continue
		var cost := Rules.span(foe.position - position)
		if not foe.can_be_hit():
			cost += 260.0
		if foe is Beast and (foe as Beast).prey is Fellow and (foe as Beast).prey != self and Rules.span((foe as Beast).prey.position - foe.position) < 220.0:
			cost -= rules.guard
		if _probes(foe):      # 틈을 낼 때가 됐으면 누가 치고 있든 단단한 것부터 찌르고 옵니다
			cost -= rules.pry
		elif world.party.hero_on(foe):
			cost += rules.leave
		elif foe == _mark:
			cost -= 90.0
		if cost < least:
			least = cost
			best = foe
	return best


func _guard(dt: float) -> Array:
	var whom: Node2D = (_mark as Beast).prey if _mark is Beast and world.party.up((_mark as Beast).prey) else world.hero
	if whom == self:
		return STILL
	var way := Rules.ground(_mark.position - whom.position)
	var at := world.settle(whom.position + Rules.screen(way.normalized() if way != Vector2.ZERO else Vector2.RIGHT) * 84.0)
	if position.distance_to(at) < 34.0:
		return STILL
	return [_toward(at, dt), float(rules.speed) * 0.85]


func _act(dt: float) -> void:
	if mode in ["draw", "sheathe"]:
		if t >= DRAW:
			_free()
		return
	if mode not in ["slash", "thrust"]:
		super(dt)
		return
	if not _done and _good(_mark) and t < rules.windup:      # 젖히는 동안 한 걸음 내딛습니다
		facing = (_mark.position - position).normalized() if _mark.position != position else facing
		if Rules.span(_mark.position - position) - _mark.radius > 34.0:
			position = world.settle(position + facing * 150.0 * dt)
	if not _done and t >= rules.windup:
		_done = true
		Sound.play("swing1", -11.0, 0.12)
		_cut()
	if t >= float(rules.windup) + rules.land + rules.hold + rules.back:
		_again = randf_range(rules.every[0], rules.every[1])
		_free()


func _cut() -> void:
	if not _good(_mark) or not _mark.can_be_hit() or Rules.span(_mark.position - position) - _mark.radius > float(rules.reach) + 24.0:
		return
	var way := (_mark.position - position).normalized()
	if mode == "thrust" and _mark is Beast and (_mark as Beast).tough():
		_probe_in = rules.probe
		(_mark as Beast).open_up(rules.wound, false, way)
		world.sparks(_mark.position + Vector2(0, -_mark.core * 0.8), way, 12, 1.0)
		Sound.play("sheath_rap", -7.0)
		world.party.shout(self, "probe", CRIES.probe, 9.0)
	if not _bare:
		Sound.play("sheath_rap", -9.0, 0.12)
	world.party.hit(self, _mark, rules.thrust if mode == "thrust" else rules.slash, way, 34.0)


func _show_act() -> void:
	if mode in ["draw", "sheathe"]:      # 거두는 것은 뽑는 그림을 거꾸로 돌립니다
		var count := figure.columns("draw")
		var shot := mini(int(t / DRAW * count), count - 1)
		figure.show_frame("draw", shot if mode == "draw" else count - 1 - shot, facing)
		return
	_swing(mode, [rules.windup, rules.land, rules.hold, rules.back])
