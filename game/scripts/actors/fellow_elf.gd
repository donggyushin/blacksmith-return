class_name FellowElf
extends Fellow
## 함께 싸우는 에일라(Rules.ELF). 멀찍이 떨어져 활을 쏩니다. 날고 있는 적을 먼저 노려 떨어뜨리고, 다음은 주인공이 치는 적입니다. 떨어뜨린 벌은 주인공에게 남기고 하늘의 다음 벌을 봅니다. 적이 붙으면 깡충 물러납니다.
## 내딛으며 쏘고(shoot), 무릎을 꿇으며 쏘고(shoot2), 뛰어올라 화살 셋을 한꺼번에 쏩니다(volley). 재주를 넘어 피하면(flip) 내려앉은 자세에서 바로 둘째 단을 쏩니다.

const CRIES := {      # 모두 초안
	"drop": ["떨어뜨렸어요!", "지금이에요!", "하나 내려가요!"],
	"above": ["위예요! 그림자를 보세요!", "또 매달렸어요!"],      # 거미가 실을 타고 오를 때와, 화살에 떨어져 뒤집혔을 때
	"flip": ["뒤집혔어요! 지금이에요!", "배가 드러났어요!"],
	"ring": ["실이 울려요! 거미가 와요!"],                   # 고치를 베어 거미가 알아챘을 때
	"down": ["아야……. 저, 못 일어나겠어요."],
	"thanks": ["고마워요!"],
	"seized": ["꺅! 놔, 놔요!"],
	"webbed": ["거미줄이……! 안 풀려요!"],
	"iced": ["소, 손이…… 안 움직여요!"],
	"window": ["창가의 활은 제가 맡을게요!", "창에 또 왔어요!"],      # 깨진 창에 선 활 갑옷을 겨눌 때
	"perched": ["바위 위는 제가 맡을게요!", "저 위의 새총부터요!"],      # 바위턱 위의 새총 고블린을 겨눌 때
}
const FAN := [Vector2(0, 5), Vector2(46, 26), Vector2(-46, 26)]      # 한꺼번에 쏜 화살마다: 옆으로 휘는 폭, 솟는 높이
## 화살을 놓는 장에서 활을 쥔 자리: 발에서 [옆, 위] px. 시트의 줄(남, 남동, 동, 북동, 북, 북서, 서, 남서)의 차례입니다. 북쪽은 활이 몸에 가려 있어 머리 위로 내보냅니다. 그림을 바꾸면 함께 고칩니다.
const GRIP := {
	"shoot": [Vector2(2, 65), Vector2(50, 77), Vector2(41, 92), Vector2(68, 102), Vector2(0, 118), Vector2(-68, 102), Vector2(-38, 86), Vector2(-32, 70)],
	"shoot2": [Vector2(0, 48), Vector2(44, 57), Vector2(26, 79), Vector2(49, 80), Vector2(0, 98), Vector2(-49, 80), Vector2(-33, 68), Vector2(-24, 62)],
	"volley": [Vector2(0, 95), Vector2(37, 99), Vector2(39, 110), Vector2(38, 121), Vector2(0, 158), Vector2(-38, 121), Vector2(-38, 107), Vector2(-30, 107)],
}
const AHEAD := 26.0      # 화살이 떠나는 바닥의 자리는 몸보다 이만큼 앞입니다. 북쪽으로 쏘면 몸의 뒤에, 남쪽으로 쏘면 앞에 그려집니다

var _hop_in := 0.0
var _flying := {}        # 화살이 날아가고 있는 적의 번호(instance id) → 그 화살들의 피해
var _perch_in := 0.0     # 바위턱 위의 새총 고블린을 다시 쏠 때까지


func place(at: Vector2, face: Vector2) -> void:
	super(at, face)
	_again = 1.0
	_hop_in = 0.0
	_flying.clear()
	_perch_in = Rules.GOBLIN_GUEST.notice


func step(dt: float) -> void:
	_perch_in -= dt
	super(dt)


func _lines(key: String) -> Array:
	return CRIES[key]


func motions() -> Array:
	return super() + ["hop"]


func take(damage: float, way: Vector2, push: float) -> bool:
	return false if mode == "hop" else super(damage, way, push)


func _plan(dt: float) -> Array:
	_again -= dt
	_hop_in -= dt
	if _again > 0.0 and world.foes.any(func(foe: Bandit) -> bool: return foe is Spider and (foe as Spider).aloft()):      # 거미가 매달려 있는 동안이 에일라의 몫입니다. 쉬던 것을 줄이고 바로 겨눕니다
		_again = minf(_again, 0.3)
		world.party.shout(self, "above", CRIES.above, 14.0)
	if _hop_in <= 0.0 and _crowded():
		return STILL
	if _again <= 0.0:
		_mark = _choose()
		if _mark != null:
			facing = (_mark.position - position).normalized()
			if _perched(_mark):
				world.party.shout(self, "perched", CRIES.perched, 16.0)
			elif _windowed(_mark):
				world.party.shout(self, "window", CRIES.window, 18.0)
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


## 쏠 적: 날고 있는 것(한 대 맞은 것이 먼저) > 주인공이나 동료를 치려고 벼르는 것 > 주인공이 치는 것 > 가까운 것.
func _choose() -> Bandit:
	var best: Bandit
	var least := INF
	for foe in world.foes:
		var cost := Rules.span(foe.position - position)
		if _perched(foe):
			if _perch_in > 0.0 or cost > float(Rules.GOBLIN_GUEST.shot) or not _good(foe):
				continue
			cost = Rules.GOBLIN_GUEST.cost
		elif _windowed(foe):      # 창에 선 활 갑옷에게는 칼이 닿기 어려워, 멀어도 에일라가 먼저 맡습니다
			if cost > float(foe.rules.seen) or not _good(foe):
				continue
			cost -= 420.0
		elif cost > rules.reach or not _mine(foe):
			continue
		if _still_up(foe):
			cost -= 570.0 if (foe as Beast).shaken + _sent(foe) > 0.0 else 420.0
		if foe.warning():
			cost -= 240.0
		cost += Pack.urgency(foe)
		if world.party.hero_on(foe):
			cost -= 90.0
		if foe is IceBanner:      # 얼음 깃발에는 화살이 잘 들어, 보이면 그것부터 쏩니다
			cost -= 300.0
		if cost < least:
			least = cost
			best = foe
	return best


## 바위턱 위에 올라앉은 새총 고블린인지. 칼이 닿지 않아 에일라가 맡지만, 늑대가 먼저라 이따금만 쏩니다(Rules.GOBLIN_GUEST).
func _perched(foe) -> bool:
	return is_instance_valid(foe) and foe is Goblin and (foe as Goblin).ledge


## 깨진 창 너머에 선 활 갑옷인지.
func _windowed(foe) -> bool:
	return is_instance_valid(foe) and foe is Armour and (foe as Armour).post >= 0


## 지금 쏠 적인지. 이미 보낸 화살로 떨어질 벌은 더 쏘지 않고, 떨어졌거나 낮게 뜬 벌은 하늘에 다른 벌이 있거나 주인공이 곁에 있으면 주인공에게 남깁니다.
func _mine(foe) -> bool:
	if not _good(foe):
		return false
	if not foe is Hornet or _still_up(foe):
		return not world.party.pack.veiled(foe)
	return not foe.aloft() and not world.foes.any(_still_up) and (foe == _menace or not world.hero.alive() or Rules.span(foe.position - world.hero.position) > rules.leave)


## 화살이 더 닿아야 떨어질, 하늘의 벌이나 매달린 거미인지.
func _still_up(foe: Bandit) -> bool:
	var beast := foe as Beast
	return beast != null and beast.aloft() and _counts(beast) and beast.shaken + _sent(beast) < beast.sturdy()


## foe 에게 날아가고 있는 화살들의 피해.
func _sent(foe: Bandit) -> float:
	return _flying.get(foe.get_instance_id(), 0.0)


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


## 당기는 동안 적을 겨눕니다. 그 사이에 쓰러졌거나 내려와 주인공의 몫이 되었으면 다른 적을 겨누고, 없으면 그칩니다.
func _drive(dt: float, row: Dictionary) -> void:
	if row.motion == "volley":      # 그림이 뛰어올라 있는 동안 그림자가 줄어듭니다
		var x := clampf(t / (float(row.raise) + row.land + row.hold), 0.0, 1.0)
		air = 46.0 * 4.0 * x * (1.0 - x)
	if _hits > 0:
		return
	if not _mine(_mark):
		_mark = _choose()
		if _mark == null:
			_rest_up()
			return
	if _mark.position != position:
		facing = facing.slerp((_mark.position - position).normalized(), 1.0 - exp(-16.0 * dt)).normalized()


## 한꺼번에 쏘는 화살들은 한 적에게 모입니다. 앞의 화살만으로 떨어질 벌이면, 남는 화살은 하늘의 가장 가까운 다른 벌로 갑니다.
func _land(row: Dictionary) -> void:
	if not _good(_mark):
		return
	if _perched(_mark):
		_perch_in = randf_range(Rules.GOBLIN_GUEST.elf[0], Rules.GOBLIN_GUEST.elf[1])
	var count: int = row.get("arrows", 1)
	var mark := _mark
	for i in count:
		if i > 0 and mark is Hornet and not _still_up(mark):
			var others := world.foes.filter(func(foe: Bandit) -> bool: return _still_up(foe) and Rules.span(foe.position - position) < rules.reach)
			others.sort_custom(func(a: Bandit, b: Bandit) -> bool: return Rules.span(a.position - _mark.position) < Rules.span(b.position - _mark.position))
			mark = others[0] if not others.is_empty() else mark
		_loose(mark, row, FAN[i], i * 0.035)
	Sound.play("bow_shot", -7.0 if count == 1 else -5.0, 0.08)


## 지금 보는 쪽으로 놓을 때 화살이 떠나는 [바닥의 자리, 높이]. 칼을 뽑는 장면(world/unsheathe.gd)도 씁니다.
func grip(motion: String) -> Array:
	var at: Vector2 = GRIP[motion][figure.row(motion, facing)]
	var ahead := facing.y * AHEAD
	return [position + Vector2(at.x, ahead), at.y + ahead]


## 화살 하나를 보냅니다. bow 는 옆으로 휘는 폭과 솟는 높이이고, late 는 함께 떠난 화살보다 늦게 닿는 시간입니다(한 소리로 뭉치지 않게).
func _loose(foe: Bandit, row: Dictionary, bow: Vector2, late := 0.0) -> void:
	var shot := Shot.new()
	world.party.send(shot)
	var sec := Rules.span(foe.position - position) / float(rules.speed_arrow) + late
	var out := grip(row.motion)
	shot.fling("arrow", out[0], out[1], foe, foe.position, foe.air + foe.core, sec, bow.y, bow.x)
	var from := position
	var key := foe.get_instance_id()      # 날아가는 사이에 쓰러져 사라질 수 있어 번호로 찾습니다
	_flying[key] = _sent(foe) + float(row.damage)
	shot.landed = func() -> void:
		_flying[key] = maxf(0.0, float(_flying.get(key, 0.0)) - float(row.damage))
		var there := instance_from_id(key) as Bandit
		if there == null or not there.alive():
			return
		var way := (there.position - from).normalized()
		world.party.hit(self, there, row.damage, way, 20.0)
		if there is Beast and there.alive() and (there as Beast).shoot_down(row.damage, way):
			world.party.shout(self, "drop", CRIES.flip if there is Spider else CRIES.drop, 7.0)


func _follow_up() -> int:
	var next := _stage + 1
	if next >= _rows().size() or _pressed(_rows()[next]) or _close_one(float(rules.tight) * 0.7) != null:
		return -1
	_mark = _choose()
	return next if _mark != null else -1


func _rest_up() -> void:
	_again = randf_range(rules.every[0], rules.every[1]) * lerpf(0.35, 1.0, float(_stage + 1) / _rows().size())
	_menace = null
	_free()


## 재주를 넘어 내려앉은 자세에서 바로 쏩니다. 하늘에 다른 벌이 없으면 방금 저를 노린 벌(_menace)에게 되쏩니다.
func _answer() -> void:
	_mark = _choose()
	if _mark != null:
		facing = (_mark.position - position).normalized() if _mark.position != position else facing
		_chain(1, float(rules.bow[1].raise) * 0.5)


func _show_act() -> void:
	var x := clampf(t / rules.hop_time, 0.0, 1.0)
	_shot("hop", "raise" if x < 0.12 else ("loop" if x < 0.8 else "back"), (x - 0.12) / 0.68 if x < 0.8 else (x - 0.8) / 0.2)
