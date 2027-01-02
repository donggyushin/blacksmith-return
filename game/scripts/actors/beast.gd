class_name Beast
extends Bandit
## 북쪽 길에서 만나는 괴물들의 공통(큰 괴물 brute.gd, 왕말벌 hornet.gd). 도적이나 슬라임과 다른 점은 셋입니다.
## 1. 주인공만 보지 않고, 함께 싸우는 사람들 가운데 하나(prey)를 노립니다. 고르는 것은 Party.pick 입니다.
## 2. 예고한 자리에 있는 사람은 누구든 맞습니다(bite).
## 3. 단단한 괴물은 틈(gap)이 났을 때에만 칼이 크게 들어갑니다. 틈은 리드가 냅니다(open_up).
## 혼자 다니는 맵에 세우면 노릴 사람이 주인공뿐입니다. 새 괴물은 _live(하는 일), marks(예고), left(맞기까지), soak(얼마나 다치는지), flinch, fall 을 적습니다.

## 지금 노리는 사람(주인공이나 동료). 아직 고르지 않았으면 null.
var prey: Node2D
## 틈이 나 있는 남은 시간과, 그 틈이 처음 났을 때의 길이(바닥의 고리가 줄어드는 정도).
var gap := 0.0
var gap_full := 1.0
## 나를 때린 사람 → 얼마나 아팠는지. 천천히 잊습니다.
var grudge := {}
## 마지막으로 노려서 친 사람과, 그 사람을 잇달아 노린 횟수.
var hunted: Node2D
var hunts := 0
## 하늘에 떠 있는 동안 화살에 다친 만큼(왕말벌, 매달린 거미). 표의 sturdy 만큼이 되면 떨어집니다.
var shaken := 0.0
## 연출이 정해 주는 동작과 장(world/unsheathe.gd). "" 이면 스스로 합니다. 그동안에는 덤비지도 맞지도 않습니다.
var staged := ""
var staged_frame := 0
## 연출이 걸려 보내는 길. 다 걸으면 비고, 그 자리에 섭니다. 벽을 가리지 않으므로 숲 속에서 걸어 나올 수도 있습니다.
var march: Array[Vector2] = []
var march_pace := 150.0


func ambushable() -> bool:
	return false


## 도적의 차례(Fight.my_turn)에 들지 않습니다. 몇이 함께 덤빌지는 괴물마다 정합니다.
func queues() -> bool:
	return false


func roams() -> bool:
	return true


func can_be_hit() -> bool:
	return super() and staged == "" and march.is_empty()


## 휘청이는 동안 베어도 졸개처럼 무기를 놓고 항복하지 않습니다(tandem.gd). 대신 틈이 나 있어 칼이 크게 들어갑니다.
func dizzy() -> float:
	return 0.0


## 칼이 잘 들어가지 않는 단단한 가죽인지. 틈이 나 있거나 불이 붙어 있으면 무릅니다.
func tough() -> bool:
	return false


## 리드가 지금 틈을 낼 수 있는지. 하늘에 떠 있거나 이미 크게 휘청이는 괴물에게는 내지 못합니다.
func opens() -> bool:
	return alive() and awake and not away and can_be_hit() and state != "reel"


## 칼이 닿지 않는 하늘에 떠 있는지. 에일라가 먼저 노립니다.
func aloft() -> bool:
	return false


## 하늘에서 화살에 damage 만큼 다쳤습니다. 그래서 떨어졌으면 true.
func shoot_down(_damage: float, _way: Vector2) -> bool:
	return false


## 지금 벼르는 것이 한 사람(prey)을 노린 것인지. 둘레를 모두 치거나 다른 것을 향한 것이면 false 이고, 그 사람의 발밑에 노린다는 표시를 하지 않습니다.
func singles() -> bool:
	return true


## 하늘에 떠 있는 동안 화살에 얼마나 다치면 떨어지는지.
func sturdy() -> float:
	return rules.get("sturdy", INF)


## 동료가 지금의 예고를 읽는 비율에 곱하는 값. 1 보다 작으면 동료가 잘 속아, 주인공이 구해 줄 일이 생깁니다.
func sly() -> float:
	return 1.0


## 노릴 사람을 고를 때(Party.pick) who 를 더 멀거나 가까운 것으로 치는 몫(px). 떼로 다니는 늑대와 거미만 적습니다.
func taste(_who: Node2D) -> float:
	return 0.0


## 나 말고 who 를 노리고 있는 괴물의 수.
func rivals(who: Node2D) -> int:
	return world.foes.filter(func(foe: Bandit) -> bool: return foe != self and foe is Beast and foe.alive() and foe.awake and (foe as Beast).prey == who).size()


## 예고한 공격이 닿기까지 남은 시간. 봇과 동료가 봅니다.
func left() -> float:
	return 0.0


## 벼르고 있는 공격이 who 에게 닿기까지 남은 시간. 먼 데서 달려오는 공격은 오는 시간까지 셉니다.
func lands(_who: Node2D) -> float:
	return left()


## 그 공격이 who 의 몸에 처음 닿기까지 남은 시간. 동료가 몸을 던져 피할 때를 이것으로 잽니다. 이미 스쳐 지나갔으면 INF 입니다.
func nears(who: Node2D) -> float:
	return lands(who)


## 예고한 자리에 at 에 선 몸(반지름 body)이 닿는지.
func reaches(at: Vector2, body: float) -> bool:
	return marks().any(func(mark: Dictionary) -> bool: return covers(mark, at, body))


## 바닥의 표시 하나(marks)의 안에 at 에 선 몸이 닿는지. 판정도 이것으로 합니다.
static func covers(mark: Dictionary, at: Vector2, body: float) -> bool:
	if mark.has("spared") and float(mark.spared.call(at)) > Gale.SPARED:      # 바위나 짐이 막아 주는 자리(곰의 하품)
		return false
	if mark.shape == "lane":
		return Rules.in_lane(mark.from, mark.facing, at, body, mark.near, mark.far, mark.wide)
	if mark.shape == "wave":      # 퍼져 나가는 고리. 안쪽은 이미 지나간 자리입니다
		var d := Rules.span(at - mark.from)
		return d + body >= float(mark.inner) and d - body <= float(mark.outer)
	return Rules.in_arc(mark.from, mark.facing, at, body, mark.reach, mark.arc)


func step(dt: float) -> void:
	if away:
		return
	if staged != "" or not march.is_empty():
		_perform(dt)
		return
	step_body(dt)
	rested += dt
	_breath += dt
	gap = maxf(0.0, gap - dt)
	for who: Node2D in grudge.keys():
		grudge[who] *= pow(0.5, dt / Rules.PARTY.forget)
	if awake and alive() and not world.party.up(prey):
		prey = world.party.pick(self)
	var before := position
	_live(dt)
	if is_queued_for_deletion():
		return
	_show(before.distance_to(position))


## 연출이 시키는 대로 걷거나(march) 그 모습으로 있습니다(staged).
func _perform(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt * 9.0)
	figure.flash(_flash * _blink)
	_breath += dt
	if march.is_empty():
		figure.show_frame(staged, staged_frame, facing)
		queue_redraw()
		return
	var before := position
	_turn_to(march[0] - position, 4.0 * dt)
	position = position.move_toward(march[0], march_pace * dt)
	if position.distance_to(march[0]) < 2.0:
		march.remove_at(0)
	_show(before.distance_to(position))


## 괴물마다의 할 일. 상태(state)와 시간(t)은 Actor 의 것입니다.
func _live(_dt: float) -> void:
	pass


## 노리는 사람을 겨누고 벼르기 시작합니다.
func aim() -> void:
	locked = false
	enter("warn")
	hunts = hunts + 1 if prey == hunted else 1
	hunted = prey
	world.party.note(world.party.aimed, world.party.name_of(prey))


## 예고한 자리(mark)에 있는 사람을 모두 다치게 합니다. from 에서 밀려나고, but 에 든 사람은 건너뜁니다. 맞은 사람들을 돌려줍니다.
func bite(mark: Dictionary, damage: float, push: float, from: Vector2, but := {}) -> Array[Node2D]:
	var out := world.party.bite(func(at: Vector2, body: float) -> bool: return covers(mark, at, body * 0.5), damage, push, from, facing, but)
	if out.has(world.hero):
		world.party.note(world.party.struck, deed())
	return out


## 지금 하는 공격의 이름. 시험이 주인공이 무엇에 맞았는지 셀 때 씁니다.
func deed() -> String:
	return kind


## 실제로 다치는 만큼. 단단한 가죽과 틈을 여기서 셈합니다.
func soak(damage: float) -> float:
	return damage


func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	var real := minf(hp, soak(damage))
	hp -= real
	rested = 0.0
	awake = true
	flash()
	world.party.blame(self, real)
	if alive():
		flinch(way, push, heavy)
	else:
		fall(way, push)


## 불에 덴 만큼은 가죽과 상관없이 다칩니다.
func sear(damage: float) -> void:
	var real := minf(hp, damage)
	hp -= real
	_seared = 1.0
	world.party.blame(self, real)
	if not alive():
		fall(-facing, 0.0)


## 맞고 나서의 몸짓.
func flinch(_way: Vector2, _push: float, _heavy: bool) -> void:
	pass


func fall(_way: Vector2, _push: float) -> void:
	afire = 0.0
	gap = 0.0
	locked = false
	enter("dead")


## 틈이 납니다. sec 초 동안 칼이 크게 들어갑니다. stun 이면 그동안 휘청이며 아무것도 하지 못합니다. way 는 찔린 쪽입니다.
func open_up(sec: float, stun: bool, way: Vector2) -> void:
	awake = true
	rested = 0.0
	flash()
	gap = maxf(gap, sec)
	gap_full = gap
	if stun:
		locked = false
		if way != Vector2.ZERO:
			shove(way, 20.0)
		enter("reel")
		if _dizzy == null:
			_dizzy = Dizzy.new()
			add_child(_dizzy)


## 바닥에서 잰 각도로 way 쪽을 향해 조금씩 돌아섭니다. most 는 이번에 돌 수 있는 각도(라디안)입니다.
func _turn_to(way: Vector2, most: float) -> void:
	if way == Vector2.ZERO:
		return
	var next := rotate_toward(Rules.ground(facing).angle(), Rules.ground(way).angle(), most)
	facing = Rules.screen(Vector2.from_angle(next)).normalized()
