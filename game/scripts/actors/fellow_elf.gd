class_name FellowElf
extends Fellow
## 함께 싸우는 에일라(Rules.ELF). 멀찍이 떨어져 활을 쏩니다. 날고 있는 적을 먼저 노려 떨어뜨리고, 다음은 주인공이 치는 적입니다. 적이 붙으면 깡충 물러납니다.
## 내딛으며 쏘고(shoot), 무릎을 꿇으며 쏘고(shoot2), 뛰어올라 화살 셋을 한꺼번에 쏩니다(volley). 재주를 넘어 피하면(flip) 내려앉은 자세에서 바로 둘째 단을 쏩니다.

const CRIES := {      # 모두 초안
	"drop": ["떨어뜨렸어요!", "지금이에요!", "하나 내려가요!"],
	"down": ["아야……. 저, 못 일어나겠어요."],
	"thanks": ["고마워요!"],
}
const FAN := [Vector2(0, 5), Vector2(46, 26), Vector2(-46, 26)]      # 한꺼번에 쏜 화살마다: 옆으로 휘는 폭, 솟는 높이

var _hop_in := 0.0
var _flying := {}        # 화살이 날아가고 있는 적의 번호(instance id) → 닿을 때(world.clock)


func place(at: Vector2, face: Vector2) -> void:
	super(at, face)
	_again = 1.0
	_hop_in = 0.0
	_flying.clear()


func _lines(key: String) -> Array:
	return CRIES[key]


func motions() -> Array:
	return super() + ["hop"]


func take(damage: float, way: Vector2, push: float) -> bool:
	return false if mode == "hop" else super(damage, way, push)


func _plan(dt: float) -> Array:
	_again -= dt
	_hop_in -= dt
	if _hop_in <= 0.0 and _crowded():
		return STILL
	if _again <= 0.0:
		_mark = _choose()
		if _mark != null:
			facing = (_mark.position - position).normalized()
			_chain(0)
			return STILL
	return _roam(dt, float(rules.speed) * 0.8)


## room 보다 가까이 붙은 적. 없으면 null.
func _close_one(room: float) -> Bandit:
	var near: Bandit
	for foe in world.foes:
		var d := Rules.span(foe.position - position) - foe.radius
		if _counts(foe) and foe.can_be_hit() and d < room and not (foe is Beast and (foe as Beast).gap > 0.0 and not foe.solid):      # 땅에서 버둥거리는 것은 무섭지 않습니다
			room = d
			near = foe
	return near


## 적이 붙었으면 그 반대쪽의 트인 곳으로 깡충 물러납니다. 물러났으면 true.
func _crowded() -> bool:
	var near := _close_one(rules.tight)
	if near == null:
		return false
	var off := Rules.ground(position - near.position)
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var at := position + Rules.screen(off.normalized().rotated(turn)) * float(rules.hop)
		if world.free_line(position, at) and not _touched(_heeded(), at, 10.0):
			_from = position
			_to = at
			_post = Vector2.INF
			_hop_in = rules.hop_every
			facing = (near.position - position).normalized()
			_begin("hop")
			world.dust(position, 5)
			Sound.play("roll", -10.0, 0.1)
			return true
	return false


## 쏠 적: 날고 있는 것 > 주인공이나 동료를 치려고 벼르는 것 > 주인공이 치는 것 > 가까운 것. 이미 화살이 날아가고 있어 곧 떨어질 것은 나중에 봅니다.
func _choose() -> Bandit:
	var best: Bandit
	var least := INF
	for foe in world.foes:
		if not _counts(foe):
			continue
		var d := Rules.span(foe.position - position)
		if d > rules.reach:
			continue
		var cost := d
		if foe is Hornet:
			cost -= 420.0 if (foe as Hornet).aloft() and not _spoken_for(foe) else 60.0
		if foe.warning():
			cost -= 240.0
		if world.party.hero_on(foe):
			cost -= 90.0
		if cost < least:
			least = cost
			best = foe
	return best


func _spoken_for(foe: Bandit) -> bool:
	return float(_flying.get(foe.get_instance_id(), -1.0)) > world.clock


func _act(dt: float) -> void:
	if mode != "hop":
		super(dt)
		return
	var x := clampf(t / rules.hop_time, 0.0, 1.0)
	position = world.settle(_from.lerp(_to, x * (2.0 - x)))
	air = 34.0 * 4.0 * x * (1.0 - x)
	if x >= 1.0:
		_again = minf(_again, 0.2)      # 물러난 다음에는 바로 쏩니다
		_free()


# --- 이어 쏘기 ---

func _rows() -> Array:
	return rules.bow


func _slip() -> String:
	return "flip"


func _chain(stage: int, gone := 0.0) -> void:
	super(stage, gone)
	air = 0.0
	Sound.play("bow_draw", -14.0, 0.1)


## 당기는 동안 적을 겨눕니다. 그 사이에 쓰러졌으면 다른 적을 겨누고, 없으면 그칩니다.
func _drive(dt: float, row: Dictionary) -> void:
	if row.motion == "volley":      # 그림이 뛰어올라 있는 동안 그림자가 줄어듭니다
		var x := clampf(t / (float(row.raise) + row.land + row.hold), 0.0, 1.0)
		air = 46.0 * 4.0 * x * (1.0 - x)
	if _hits > 0:
		return
	if not _good(_mark):
		_mark = _choose()
		if _mark == null:
			_rest_up()
			return
	if _mark.position != position:
		facing = facing.slerp((_mark.position - position).normalized(), 1.0 - exp(-16.0 * dt)).normalized()


func _land(row: Dictionary) -> void:
	if not _good(_mark):
		return
	var count: int = row.get("arrows", 1)
	var marks := _spread(count)
	for i in count:
		_loose(marks[i], row, FAN[i])
	Sound.play("bow_shot", -7.0 if count == 1 else -5.0, 0.08)


## 한꺼번에 쏘는 화살들이 저마다 향할 적. 하늘에 떠 있는 것을 가까운 것부터 하나씩 나눠 맡고, 남는 화살은 겨누던 적에게 갑니다.
func _spread(count: int) -> Array[Bandit]:
	var out: Array[Bandit] = [_mark]
	var high := world.foes.filter(func(foe: Bandit) -> bool: return foe != _mark and foe is Hornet and _counts(foe) and (foe as Hornet).aloft() and not _spoken_for(foe) and Rules.span(foe.position - position) < rules.reach)
	high.sort_custom(func(a: Bandit, b: Bandit) -> bool: return Rules.span(a.position - _mark.position) < Rules.span(b.position - _mark.position))
	for i in count - 1:
		out.append(high[i] if i < high.size() else _mark)
	return out


## 화살 하나를 보냅니다. bow 는 옆으로 휘는 폭과 솟는 높이입니다.
func _loose(foe: Bandit, row: Dictionary, bow: Vector2) -> void:
	var shot := Shot.new()
	world.party.send(shot)
	var sec := Rules.span(foe.position - position) / float(rules.speed_arrow)
	shot.fling("arrow", position + facing * float(row.fore), row.high, foe, foe.position, foe.air + foe.core, sec, bow.y, bow.x)
	var from := position
	var key := foe.get_instance_id()      # 날아가는 사이에 쓰러져 사라질 수 있어 번호로 찾습니다
	_flying[key] = world.clock + sec
	shot.landed = func() -> void:
		var there := instance_from_id(key) as Bandit
		if there == null or not there.alive():
			return
		world.party.hit(self, there, row.damage, (there.position - from).normalized(), 20.0)
		if there is Hornet and there.alive() and (there as Hornet).shoot_down():
			world.party.shout(self, "drop", CRIES.drop, 7.0)


func _follow_up() -> int:
	var next := _stage + 1
	if next >= _rows().size() or _pressed(_rows()[next]) or _close_one(float(rules.tight) * 0.7) != null:
		return -1
	_mark = _choose()
	return next if _mark != null else -1


func _rest_up() -> void:
	_again = randf_range(rules.every[0], rules.every[1]) * lerpf(0.35, 1.0, float(_stage + 1) / _rows().size())
	_free()


## 재주를 넘어 내려앉은 자세에서 바로 쏩니다.
func _answer() -> void:
	_mark = _choose()
	if _mark != null:
		facing = (_mark.position - position).normalized() if _mark.position != position else facing
		_chain(1, float(rules.bow[1].raise) * 0.5)


func _show_act() -> void:
	var x := clampf(t / rules.hop_time, 0.0, 1.0)
	_shot("hop", "raise" if x < 0.12 else ("loop" if x < 0.8 else "back"), (x - 0.12) / 0.68 if x < 0.8 else (x - 0.8) / 0.2)
