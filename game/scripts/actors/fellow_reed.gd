class_name FellowReed
extends Fellow
## 함께 싸우는 리드(Rules.REED). 칼을 뽑아 싸웁니다(맵 json 의 싸움에 sheathed 가 있으면 뽑지 않고 칼집째로 칩니다). 주인공이 치는 적이 아닌 다른 적을 맡고, 에일라나 토비에게 붙은 적이 있으면 그리로 먼저 갑니다.
## 베고(slash), 되돌려 베고(slash2), 세 번 이어 찌르고(flurry), 온몸을 던져 꿰뚫습니다(lunge). 칼집째로는 세 단입니다. 적이 틈을 보이거나 다른 사람을 노리면 끝까지 잇고, 나를 노리면 하나나 둘에서 그칩니다.
## 단단한 괴물은 이따금 마지막 단으로 꿰뚫어 작은 틈을 내고(probe), 주인공이 부르면(E, world/tandem.gd) 달려와 큰 틈을 냅니다. 그 틈에 베는 것은 주인공의 몫입니다.

const CRIES := {      # 모두 초안
	"open": ["지금이야, 베어!", "빈틈!", "여기!"],      # 불려 와 큰 틈을 내며
	"probe": ["물러졌어!", "한 대 먹였다."],            # 스스로 작은 틈을 내며
	"high": ["너무 높아! 에일라!", "저건 안 닿아!"],    # 불렀는데 칠 수 있는 것이 하늘에만 있을 때
	"snarl": ["제 실에 걸렸다! 지금!", "다리가 감겼어, 베어!"],      # 거미가 제 거미줄에 엉켰을 때
	"finish": ["그거야! 끝까지 이어!"],                    # 칼의 마지막 단이 거미의 틈에 깊이 박혔을 때
	"wary": ["큰 칼은 보고 피해! 틈을 노려!"],          # 거미가 치켜든 대검을 보고 옆으로 돌아 피했을 때
	"down": ["윽……. 잠깐만."],
	"thanks": ["살았다. 고마워."],
	"webbed": ["윽, 묶였어……!"],
	"iced": ["손이…… 얼었어……!"],
}

const DRAW := 0.5             # 싸움이 시작되면 칼을 뽑고, 끝나면 거두는 데 걸리는 시간
const CLOSE := 34.0           # 적의 몸에서 이만큼까지 다가서며 칩니다
const BURST := 0.05           # 온몸을 던지는 단은 맞기 이만큼 앞에서 튀어 나가, SKID 초 동안 미끄러집니다
const SKID := 0.22
const LEAP := 100.0           # 이보다 멀리 내딛는 단은 몸의 잔상을 남깁니다
const SOUNDS := {"slash": ["swing1", -11.0], "slash2": ["swing2", -11.0], "flurry": ["swing3", -13.0], "lunge": ["chief_thrust", -12.0], "strike": ["swing1", -11.0], "strike2": ["swing2", -11.0], "strike3": ["swing3", -9.0]}

var _bare := false            # 칼을 뽑아 들고 있는지
var _pick_in := 0.0
var _probe_in := 4.0
var _side := Vector2.ZERO     # 설 자리(적에게서 잰 것)
var _side_in := 0.0
var _short := 1               # 적이 나를 노리고 있으면 이 단에서 그칩니다
var _room := 0.0              # 이번 단에서 앞으로 나아갈 수 있는 거리
var _thrown := false          # 이미 튀어 나갔는지


func place(at: Vector2, face: Vector2) -> void:
	super(at, face)
	_bare = false
	_again = 0.8
	_probe_in = 4.0


func _lines(key: String) -> Array:
	return CRIES[key]


## 칼집째로 싸우는 싸움이 앞에 있으면 그 그림부터 읽습니다.
func motions() -> Array:
	var out := []
	for bare_: bool in ([false, true] if world.party.sheathed() else [true]):
		_bare = bare_
		out.append_array(super())
	_bare = false
	return out + ["draw"]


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


func _slip() -> String:
	return "dodge" if _bare else "dodge_sheathed"


func _summoned() -> String:
	return "lunge" if _bare else "strike3"


func _stroll(dt: float) -> Array:
	if _bare:      # 마지막 적을 베던 중이라, 싸움이 끝나는 순간에 미처 거두지 못했습니다
		_arms(false)
		return STILL
	return super(dt)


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
	if Pack.lurks(_mark) and _gap(_mark) > 110.0:      # 멀리서 맴도는 늑대는 쫓아 나가지 않고 일행의 앞을 막아섭니다
		return _hold_front(dt)
	_side_in -= dt
	if _side_in <= 0.0:
		_side_in = 0.3
		_side = _landing(_mark)
	if _again <= 0.0 and _gap(_mark) < rules.reach and not world.romp.hushed() and world.free_line(position, _mark.position + _side):
		facing = (_mark.position - position).normalized()
		_short = 0 if randf() < rules.wary else 1
		_chain(0)
		return STILL
	# 숨을 고르는 동안에는 한 걸음 떨어져 섭니다
	var at := _mark.position + _side * (1.0 + (float(rules.breath) / _arm(_mark) if _again > 0.3 else 0.0))
	if position.distance_to(at) < 14.0:
		return STILL
	return [_toward(at, dt), float(rules.speed) * clampf(0.5 + position.distance_to(at) / 90.0, 0.6, 1.0)]


## 적의 몸까지의 거리.
func _gap(foe: Bandit) -> float:
	return Rules.span(foe.position - position) - foe.radius


## 지금 벨 수 있는 적인지.
func _cuttable(foe) -> bool:
	return _good(foe) and foe.can_be_hit()


## 그 단으로 닿을 수 있는 적인지.
func _reaches(foe: Bandit, row: Dictionary) -> bool:
	return _cuttable(foe) and _gap(foe) < float(rules.reach) + float(row.get("rush", row.get("step", 0.0)))


## 단단한 가죽을 꿰뚫어 볼 때인지.
func _probes(foe: Bandit) -> bool:
	return _probe_in <= 0.0 and foe is Beast and (foe as Beast).tough()


## 맡을 적. 거리로 치되, 동료에게 붙은 적은 먼저, 주인공이 치는 적은 나중에 봅니다. 한 번 맡은 적은 쉽게 바꾸지 않습니다.
func _choose() -> Bandit:
	var best: Bandit
	var least := INF
	for foe in world.foes:
		if not _good(foe) or (foe is Goblin and (foe as Goblin).ledge) or (foe is Armour and (foe as Armour).post >= 0):      # 바위턱 위의 것과 창 너머의 것은 에일라에게 맡깁니다
			continue
		var cost := Rules.span(foe.position - position)
		if not foe.can_be_hit():
			cost += 260.0
		cost += Pack.urgency(foe)
		if foe is Beast and not Pack.lurks(foe) and (foe as Beast).prey is Fellow and (foe as Beast).prey != self and Rules.span((foe as Beast).prey.position - foe.position) < 220.0:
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


func _hold_front(dt: float) -> Array:
	var at := world.party.pack.front(_mark)
	if position.distance_to(at) < 40.0:
		return STILL
	return [_toward(at, dt), float(rules.speed) * clampf(position.distance_to(at) / 120.0, 0.55, 1.0)]


func _act(dt: float) -> void:
	if mode in ["draw", "sheathe"]:
		if t >= DRAW:
			_free()
		return
	super(dt)


# --- 이어 치기 ---

func _rows() -> Array:
	return rules.blade if _bare else rules.scabbard


func _chain(stage: int, gone := 0.0) -> void:
	super(stage, gone)
	_thrown = false
	_room = _row().get("rush", _row().get("step", 0.0))


## 치는 동안 곁에 있어, 맡은 적이 쓰러지거나 떠올랐을 때 이어서 칠 적. 없으면 null.
func _handy() -> Bandit:
	var best: Bandit
	var least: float = float(rules.reach) + 60.0
	for foe in world.foes:
		if _cuttable(foe) and _gap(foe) < least:
			least = _gap(foe)
			best = foe
	return best


## 젖히는 동안 적을 보며 내딛습니다. 칠 것이 없어졌으면 곁의 다른 적으로 바꾸고, 그것도 없으면 허공을 베지 않고 그칩니다.
func _drive(dt: float, row: Dictionary) -> void:
	var times: int = row.get("times", 1)
	if _hits < times and not _cuttable(_mark):
		_mark = _handy()
		if _mark == null:
			_fold()
			return
	if row.has("high"):      # 뛰어올라 덮치는 동안 그림자가 줄어듭니다
		var x := clampf(t / float(row.raise), 0.0, 1.0)
		air = float(row.high) * 4.0 * x * (1.0 - x)
	if row.has("rush"):
		_throw_in(dt, row)
	elif _hits < times:
		facing = (_mark.position - position).normalized() if _mark.position != position else facing
		if _gap(_mark) > CLOSE:
			position = world.settle(position + facing * minf(_room / float(row.raise) * dt, _gap(_mark) - CLOSE))
			if _room > LEAP:
				_leave_ghost(dt)


## 온몸을 던지는 단: 힘을 모으며 조금 물러났다가, 맞기 바로 앞에 튀어 나가 적의 코앞까지 미끄러집니다.
func _throw_in(dt: float, row: Dictionary) -> void:
	var out: float = t - (float(row.raise) - BURST)
	if out < 0.0:
		facing = (_mark.position - position).normalized() if _mark.position != position else facing
		var back := position - facing * float(row.pull) / (float(row.raise) - BURST) * dt
		if _gap(_mark) < 110.0 and not _touched(_heeded(), back, 10.0):
			position = world.settle(back)
		return
	if not _thrown:
		_thrown = true
		_from = position
		_to = position
		if _good(_mark):
			var way := Rules.ground(_mark.position - position)
			_to = position + Rules.screen(way.normalized() * clampf(_gap(_mark) - CLOSE, 0.0, _room))
		world.dust(position, 7)
	if out < SKID:
		position = world.settle(_from.lerp(_to, 1.0 - pow(1.0 - out / SKID, 3.0)))
		_leave_ghost(dt)


## 맞는 순간.
func _land(row: Dictionary) -> void:
	Sound.play(SOUNDS[row.motion][0], SOUNDS[row.motion][1], 0.1)
	if not _cuttable(_mark):
		return
	var from := _to if row.has("rush") else position      # 온몸을 던지는 단은 아직 미끄러지는 중입니다
	if Rules.span(_mark.position - from) - _mark.radius > float(rules.reach) + 24.0:
		return
	var way := (_mark.position - position).normalized() if _mark.position != position else facing
	if row.get("pierce", false) and _probes(_mark):
		_probe_in = rules.probe
		(_mark as Beast).open_up(rules.wound, false, way)
		world.sparks(_mark.position + Vector2(0, -_mark.core * 0.8), way, 12, 1.0)
		Sound.play("sheath_rap", -7.0)
		world.party.shout(self, "probe", CRIES.probe, 9.0)
	if not _bare:
		Sound.play("sheath_rap", -9.0, 0.12)
	world.party.hit(self, _mark, row.damage, way, row.push, row.get("last", false))


## 넉넉히 이어 쳐도 되는지: 적이 틈을 보이거나, 막 치고 쉬거나, 다른 사람을 노리는 동안입니다.
func _at_ease(foe: Bandit) -> bool:
	var beast := foe as Beast
	return beast == null or beast.gap > 0.0 or beast.prey != self or beast.state in ["rest", "reel", "roar", "low", "stagger", "lie"]


func _follow_up() -> int:
	var rows := _rows()
	var next := _stage + 1
	if next >= rows.size():
		return -1
	if not is_instance_valid(_mark) or not _reaches(_mark, rows[next]):      # 치던 적이 그사이에 치워졌을 수도 있습니다
		_mark = _handy()
		if _mark == null:
			return -1
	if _stage >= _short and not _at_ease(_mark):
		if not _probes(_mark):
			return -1
		next = rows.size() - 1      # 틈을 낼 때가 됐으면 바로 꿰뚫습니다
	return -1 if _pressed(rows[next]) else next


## 다 이었으면 한 걸음 물러나 숨을 고릅니다.
func _step_back() -> bool:
	var at := position - Rules.screen(Rules.ground(facing).normalized()) * float(rules.breath)
	if _stage < _rows().size() - 1 or not fights() or not world.free_line(position, at) or _risk() < INF or _touched(_heeded(), at, 14.0):
		return false
	_rest_up()
	_leap("back", at)
	return true


## 다시 칠 때를 정합니다. 도중에 그쳤으면 그만큼 일찍 다시 칩니다.
func _rest_up() -> void:
	_again = randf_range(rules.every[0], rules.every[1]) * lerpf(0.35, 1.0, float(_stage + 1) / _rows().size())
	_free()


## 피한 자리에서 바로 되돌아 들어가 꿰뚫습니다. 그 사이에 다른 붉은 자리가 있으면 들어가지 않습니다.
func _answer() -> void:
	_mark = _menace if _cuttable(_menace) else _handy()
	if _mark == null or _gap(_mark) > rules.evade.counter or not world.free_line(position, _mark.position + (position - _mark.position).normalized() * _mark.radius):
		return
	var marks := _heeded()
	if not marks.is_empty() and _touched(marks, _mark.position + (position - _mark.position).normalized() * (_mark.radius + CLOSE), 14.0):
		return
	facing = (_mark.position - position).normalized()
	_chain(_rows().size() - 1)
	_room = rules.evade.counter


func _show_act() -> void:
	if mode in ["draw", "sheathe"]:      # 거두는 것은 뽑는 그림을 거꾸로 돌립니다
		var count := figure.columns("draw")
		var shot := mini(int(t / DRAW * count), count - 1)
		figure.show_frame("draw", shot if mode == "draw" else count - 1 - shot, facing)
