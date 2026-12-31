class_name Hearth
extends Node2D
## 해가 뜰 때까지 지키는 화로(북쪽 길의 셋째 날, 예배당). 얼어붙은 갑옷들이 불을 쬐러 걸어 들어오고, 손을 내민 갑옷마다 온기를 빼앗습니다.
## 불꽃과 빛과 바닥의 따뜻한 둘레가 모두 온기(warmth) 하나를 따라 함께 커지고 작아집니다. 온기가 다하면 넷이 얼어붙고, 그 싸움을 처음부터 다시 합니다.
## 둘레 안에서 무너진 갑옷은 녹아 끝나고, 밖에서 무너진 갑옷은 쇳더미로 있다가 다시 일어납니다(actors/armour.gd). 그 더미를 베면 벤 쪽으로 미끄러져, 불가로 쳐 넣을 수 있습니다(struck).
## 자리는 맵 json 의 chapel(hearth 화로, gaps 벽의 틈 [x, y] 나 [x, y, 갑옷이 나타날 바깥의 x, y], wood 장작 더미), 나올 갑옷은 싸움의 줄의 hearth 에 적고, 값은 Rules.HEARTH 입니다. 싸움의 줄의 hearth 에 같은 이름을 적으면 그 싸움에서만 그 값을 씁니다(most, start, fade 등).
## chapel 이 없는 맵에는 만들지 않습니다(Fight.hearth 가 null). chapel 이 있어도 hearth 가 적히지 않은 싸움에서는 그저 타고 있습니다.

const SEAT := 112.0      # 갑옷이 불에서 떨어져 서는 거리(바닥의 px)
const SEATS := 8
const SEAT_FROM := -202.0      # 갑옷이 서는 자리의 각도(도. 0 오른쪽, 90 아래). 남쪽은 비워 둡니다. 불이 가리지 않고, 토비가 장작을 넣으러 올 길입니다
const SEAT_TO := 22.0
const STOKE := 96.0      # 토비가 장작을 넣는 자리
const OUTSIDE := 260.0   # 바깥 자리를 적지 않은 틈에서 갑옷이 나타나는 거리. chapel 의 outside 로 바꿉니다
const FILE := 96.0       # 같은 틈으로 잇달아 들어오는 갑옷들의 앞뒤 사이
const INSIDE := 70.0     # 틈에서 이만큼 들어선 뒤부터 싸울 수 있습니다
const FROZEN := 2.6      # 불이 꺼진 뒤 다시 시작하기까지
const FROST := Color("d8ecff")
const GOLD := Color(1.0, 0.78, 0.38)
const TALL := [[46.0, 196.0], [17.0, 50.0]]      # 불꽃의 높이와 반너비. 온기가 0 일 때와 1 일 때
const VIEW := Vector2(0, -30)      # 화로에서 카메라가 보는 데까지
const RIM := 56          # 바닥의 둘레를 그리는 점의 수

var world: Fight
var at := Vector2.ZERO
var warmth := 1.0
## 이 싸움에서 쓰는 값(Rules.HEARTH 에 싸움의 줄의 것을 얹은 것).
var rules: Dictionary = Rules.HEARTH
var gaps: Array[Vector2] = []
var _from: Array[Vector2] = []      # 틈마다 갑옷이 나타날 바깥 자리. 적지 않은 틈은 INF
var wood: Array[Vector2] = []
## 불이 꺼진 뒤의 시간. 음수면 타고 있습니다.
var out := -1.0
## 셈(시험이 읽습니다): 손 내민 갑옷과 둘레에 든 갑옷에게 빼앗긴 온기, 저절로 준 온기, 장작·대검의 불·맞은 갑옷(spill)·녹은 갑옷(back)이 돌려준 온기, 장작의 수, 더미를 친 수, 더미가 다른 갑옷을 친 수, 다시 일어난 수, 녹은 수.
var tally := {}
## 처음 보는 일마다 한 번씩 하는 말 가운데 이미 한 것. 싸움을 다시 해도 되풀이하지 않습니다.
var said := {}

var _row := {}           # 이 싸움의 줄의 hearth. 비어 있으면 불 지키기가 아닙니다
var _due: Array = []     # 아직 나오지 않은 갑옷 [초, 종류, 틈의 차례]
var _t := 0.0
var _wave := -1.0        # 대검의 불로 번져 나가는 온기가 나아간 시간. 음수면 없습니다
var _waved := {}         # 그 온기가 이미 닿은 갑옷
var _seats := {}         # 자리의 차례 → 갑옷
var _ahead := []         # 아직 읽지 않은 갑옷의 그림 [종류, 동작]. 처음 움직이는 순간에 읽으면 화면이 멈칫해, 한 장씩 미리 읽습니다
var _inside := 0         # 둘레 안에 서 있는 갑옷의 수
var _outside := OUTSIDE
var _flame: Flame
var _puff := 0.0         # 장작이나 불을 막 받아 확 솟는 정도
var _shown := 1.0        # 화면에 보이는 온기. 갑자기 바뀌지 않게 warmth 를 따라갑니다
var _low := 0.0          # 꺼질 듯할 때 다음 소리까지
var _telling := 0.0      # 처음 보는 일을 말하고 있는 남은 시간
var _clock := 0.0
var _after := 0.0        # 마지막 싸움까지 이긴 뒤의 시간


func setup(data: Dictionary) -> void:
	at = Fight._point(data.hearth)
	position = at + Vector2(0, 1)      # 장작 그림보다 앞에서 탑니다
	for pair: Array in data.get("gaps", []):
		gaps.append(Fight._point(pair))
		_from.append(Vector2(pair[2], pair[3]) if pair.size() > 3 else Vector2.INF)
	for pair: Array in data.get("wood", []):
		wood.append(Fight._point(pair))
	_outside = data.get("outside", OUTSIDE)
	_flame = Flame.column(Vector2(0, -12), TALL[1][1] * 1.3, TALL[0][1] * 1.4)
	_flame.lamp = Flame.light(1500.0, 1.2, Color("ff9a4a"))
	_flame.lamp.position = Vector2(0, -30)
	add_child(_flame)
	add_child(_flame.lamp)
	for fight: Dictionary in world._data.get("fights", []):
		for row: Array in fight.get("hearth", {}).get("come", []):
			for motion: String in Armour.MOTIONS[row[1]]:
				if not _ahead.has([row[1], motion]):
					_ahead.append([row[1], motion])
	_show()


func _exit_tree() -> void:
	Sound.stop_loop(0.3, "hearth")


## 지금이 불을 지키는 싸움인지.
func on() -> bool:
	return not _row.is_empty()


## 따뜻한 둘레의 반지름(바닥의 px).
func reach() -> float:
	return lerpf(rules.reach[0], rules.reach[1], warmth) if out < 0.0 else 0.0


## spot 이 따뜻한 둘레의 안인지.
func warm(spot: Vector2) -> bool:
	return on() and out < 0.0 and Rules.span(spot - at) <= reach()


## 아직 나오지 않은 갑옷이나, 다시 일어날 쇳더미, 녹고 있는 갑옷이 남아 있는지. 그동안은 싸움이 끝나지 않습니다.
func coming() -> bool:
	return on() and (not _due.is_empty() or world.foes.any(func(foe: Bandit) -> bool: return foe is Armour and foe.state in ["heap", "melt"]))


func armours() -> Array[Armour]:
	var list: Array[Armour] = []
	for foe in world.foes:
		if foe is Armour and foe.state != "melt":
			list.append(foe)
	return list


## 둘레 안에 든 갑옷 한 벌이 1초에 불을 식히는 만큼. 여럿이 모일수록 저마다 더 세게 식힙니다.
func cold() -> float:
	return float(rules.sap) * (1.0 + float(rules.throng) * maxf(0.0, _inside - 1.0))


## 지금 손을 내밀고 있는 갑옷의 수.
func guests() -> int:
	return armours().filter(func(foe: Armour) -> bool: return foe.state == "warm").size()


## 싸움을 시작하거나 다시 합니다(Fight.begin). going_on 이면 앞의 싸움에서 이어지는 것이라, 불은 타던 그대로입니다.
func reset(going_on: bool) -> void:
	var fights: Array = world._data.get("fights", [])
	_row = fights[world.fight].get("hearth", {}) if world.fight < fights.size() else {}
	rules = Rules.HEARTH.merged(_row, true)
	_due = (_row.get("come", []) as Array).duplicate()
	_t = 0.0
	_wave = -1.0
	_seats.clear()
	_low = 0.0
	tally = {"steal": 0.0, "sap": 0.0, "bowled": 0, "fade": 0.0, "log": 0.0, "flare": 0.0, "spill": 0.0, "back": 0.0, "logs": 0, "knocked": 0, "rose": 0, "melted": 0}
	var first: float = rules.start if on() else 1.0
	warmth = maxf(warmth, first) if going_on and out < 0.0 else first
	if out >= 0.0:
		_freeze(0.0)
	out = -1.0
	_shown = warmth
	_show()


## 온기가 much 만큼 오릅니다. why 는 셈에 적는 까닭입니다(log, flare, back).
func feed(much: float, why: String) -> void:
	if out >= 0.0:
		return
	tally[why] += minf(much, 1.0 - warmth)
	warmth = minf(1.0, warmth + much)
	_puff = maxf(_puff, clampf(much * 3.0, 0.04, 1.0))


## 온기가 much 만큼 줄어듭니다. 다하면 불이 꺼집니다.
func chill(much: float, why: String) -> void:
	if out >= 0.0:
		return
	tally[why] += minf(much, warmth)
	warmth = maxf(0.0, warmth - much)
	if warmth <= 0.0:
		_go_out()


## 불이 꺼져 넷이 하얗게 얼어붙습니다.
func _go_out() -> void:
	out = 0.0
	Sound.play("quench", -2.0, 0.0)
	Sound.play("fire_out", -3.0, 0.0)
	Sound.stop_loop(0.5, "hearth")
	world.deaths += 1


## 넷과 갑옷들의 몸이 하얗게 어는 정도 0~1.
func _freeze(much: float) -> void:
	world.hero.figure.veil(FROST, much, 0.0)
	for mate in world.party.mates:
		mate.figure.veil(FROST, much, 0.0)


## 세상이 멈춰 있는지(불이 꺼져 얼어붙었는지). Fight 가 묻습니다.
func frozen() -> bool:
	return out >= 0.0


## 얼어붙은 뒤의 시간이 흐릅니다. 다시 시작할 때가 되면 true.
func thaw(dt: float) -> bool:
	if out < 0.15 and out + dt >= 0.15:
		world.hud.title("불이 꺼졌습니다", 0.7)
	out += dt
	_freeze(clampf(out / 0.7, 0.0, 1.0) * 0.72)
	_show()
	return out > FROZEN


func step(dt: float) -> void:
	if not _ahead.is_empty() and Figure.warm(_ahead[0][0], _ahead[0][1]):
		_ahead.pop_front()
	_clock += dt
	_telling = maxf(0.0, _telling - dt)
	_puff = maxf(0.0, _puff - dt * 1.4)
	_shown = lerpf(_shown, warmth, 1.0 - exp(-6.0 * dt))
	if on() and world.fighting and world.hero.alive():
		_t += dt
		_send()
		_inside = armours().filter(func(foe: Armour) -> bool: return foe.alive() and warm(foe.position)).size()
		chill(float(rules.fade) * dt, "fade")
		_worry(dt)
	elif _row.has("done") and world.fight >= world._data.fights.size():
		_wrap_up(dt)
	_spread(dt)
	_show()


## 임시로 차린 자리(tests/vigil.gd)에서 마지막까지 막아 냈을 때의 한마디. 싸움의 줄의 done 에 적은 글을 화면 가운데에 잠깐 띄웁니다.
func _wrap_up(dt: float) -> void:
	var before := _after
	_after += dt
	if before < 1.4 and _after >= 1.4:
		explain("done", ["priest", "끄, 끝난 겁니까……?"], ["reed", "……지금은."])
	if before < 3.6 and _after >= 3.6:
		world.hud.title(_row.done)
	if before < 8.0 and _after >= 8.0:
		world.hud.title("")


## 카메라가 볼 자리. 주인공을 따라가되 화로 쪽으로 붙들려, 불이 늘 화면 안에 있습니다.
func view(look: Vector2) -> Vector2:
	return at + VIEW + (look - at) * Vector2(0.42, 0.40)


# --- 갑옷이 들어오는 차례 ---

## 때가 된 갑옷을 들여보냅니다. 방 안에 너무 많으면 기다리고, 방이 비면 다음 것을 앞당깁니다.
func _send() -> void:
	if _due.is_empty():
		return
	var inside := armours().size()
	if inside == 0:
		_t = maxf(_t, float(_due[0][0]) - float(rules.quick))
	if _t < float(_due[0][0]):
		return
	if inside >= int(rules.most):
		_t = _due[0][0]      # 늦게 나온 만큼 뒤의 차례도 함께 밀립니다. 한꺼번에 몰려나오지 않습니다
		return
	var row: Array = _due.pop_front()
	bring(row[1], int(row[2]))


## kind 를 which 째 틈의 바깥에서 걸려 들여보냅니다. 앞서 들어오는 갑옷이 있으면 그 뒤에 줄을 섭니다.
func bring(kind: String, which: int) -> Armour:
	which = which % gaps.size()
	var gap := gaps[which]
	var way := Rules.ground(gap - at).normalized()
	var from := gap + Rules.screen(way * _outside) if _from[which] == Vector2.INF else _from[which]
	var back := (from - gap).normalized()
	for other in armours():
		if not other.march.is_empty() and other.gap_of == which:
			from = gap + back * maxf(from.distance_to(gap), other.position.distance_to(gap) + FILE)
	var foe := world.join(kind, from) as Armour
	foe.awake = true
	foe.bout = world.fight
	foe.number = world.foes.size()
	foe.come_in(which, [gap, gap - Rules.screen(way * INSIDE)])
	return foe


# --- 불가의 자리 ---

## who 가 설 불가의 자리. 오던 쪽에서 가깝고 옆이 빈 자리를 고릅니다.
func seat(who: Armour) -> Vector2:
	for i: int in _seats.keys():
		if not is_instance_valid(_seats[i]) or not (_seats[i] as Armour).alive():
			_seats.erase(i)
		elif _seats[i] == who:
			return spot_of(i)
	var best := 0
	var least := INF
	for i in SEATS:
		if _seats.has(i):
			continue
		var cost := Rules.span(spot_of(i) - who.position) + (170.0 if _seats.has(i - 1) else 0.0) + (170.0 if _seats.has(i + 1) else 0.0)
		if cost < least:
			least = cost
			best = i
	_seats[best] = who
	return spot_of(best)


func spot_of(i: int) -> Vector2:
	return at + Rules.screen(Vector2.from_angle(deg_to_rad(lerpf(SEAT_FROM, SEAT_TO, i / (SEATS - 1.0))))) * SEAT


## who 가 불가를 떠났습니다.
func leave(who: Armour) -> void:
	for i: int in _seats.keys():
		if _seats[i] == who:
			_seats.erase(i)


# --- 토비의 장작 ---

## 지금 가지러 가기 좋은 장작 더미. 가깝고 곁에 갑옷이 없는 것입니다. 없으면 INF.
func pile(from: Vector2) -> Vector2:
	var best := Vector2.INF
	var least := INF
	for spot in wood:
		var cost := Rules.span(spot - from) * 0.5 + Rules.span(spot - at)
		for foe in armours():
			if foe.alive():
				cost += maxf(0.0, 330.0 - Rules.span(foe.position - spot)) * 3.0
		if cost < least:
			least = cost
			best = spot
	return best


## 장작을 넣을 자리. 불의 남쪽에서 from 에 가까운 데입니다.
func stoke_spot(from: Vector2) -> Vector2:
	var angle := clampf(rad_to_deg(Rules.ground(from - at).angle()), 40.0, 140.0) if from.y > at.y else (50.0 if from.x > at.x else 130.0)
	return at + Rules.screen(Vector2.from_angle(deg_to_rad(angle))) * STOKE


## 토비가 장작 하나를 넣었습니다.
func log_on() -> void:
	tally.logs += 1
	feed(rules.log, "log")
	Sound.play("fire_pop", -3.0, 0.1)
	for i in 14:
		world.ember(at + Vector2(randf_range(-22, 22), randf_range(-40, -10)), Vector2(randf_range(-60, 60), randf_range(-190, -60)))


# --- 주인공의 칼과 불 ---

## 주인공이 휘두른 칼에 밖의 쇳더미가 걸리면 벤 쪽으로 미끄러집니다. 둘레 안으로 들어가면 녹습니다.
func struck(cut: Dictionary) -> void:
	if not on() or out >= 0.0:
		return
	var hero := world.hero
	for heap in armours():
		if heap.state == "heap" and heap.t > 0.2 and Rules.in_arc(hero.position, hero.facing, heap.position, heap.radius, cut.reach, cut.arc):      # 방금 무너뜨린 그 칼에 또 밀리지는 않습니다
			var to := heap.position - hero.position
			heap.knock((hero.facing + to.normalized()).normalized() if to != Vector2.ZERO else hero.facing, cut.get("heavy", false) or cut.get("fling", false))


## 주인공이 at 에서 대검의 불을 풀었습니다. 화로의 곁이면 불이 확 살아나고, 온기가 방으로 번져 나갑니다.
func released(spot: Vector2) -> void:
	if not on() or out >= 0.0 or Rules.span(spot - at) > float(rules.near):
		return
	feed(rules.flare, "flare")
	_puff = 1.0
	_wave = 0.0
	_waved.clear()
	Sound.play("fire_rush", -1.0, 0.0)
	world.shake(8.0)
	for i in 40:
		var way := Rules.screen(Vector2.from_angle(TAU * i / 40.0))
		world.ember(at + way * 24.0 + Vector2(0, -16), way * randf_range(180.0, 460.0))


## 번져 나가는 온기의 반지름. 없으면 0.
func wave() -> float:
	if _wave < 0.0:
		return 0.0
	var x := clampf(_wave / float(rules.wave_time), 0.0, 1.0)
	return float(rules.wave) * (1.0 - (1.0 - x) * (1.0 - x))


func _spread(dt: float) -> void:
	if _wave < 0.0:
		return
	_wave += dt
	var far := wave()
	for foe in armours():
		if not _waved.has(foe) and Rules.span(foe.position - at) < far:
			_waved[foe] = true
			foe.scald()
	if _wave > float(rules.wave_time) + 0.25:
		_wave = -1.0


# --- 보이는 것 ---

func _show() -> void:
	var live := clampf(_shown, 0.0, 1.0) if out < 0.0 else maxf(0.0, _shown * (1.0 - out / 0.45))
	var low := out < 0.0 and on() and warmth < float(rules.low)
	var gutter := (0.80 + 0.20 * sin(_clock * 11.0) * sin(_clock * 3.7)) if low else 1.0      # 꺼질 듯 펄럭입니다
	_flame._put("tall", lerpf(TALL[0][0], TALL[0][1], live) * (1.0 + 0.4 * _puff))
	_flame._put("half_width", lerpf(TALL[1][0], TALL[1][1], live) * (1.0 + 0.2 * _puff))
	_flame.power = (lerpf(0.70, 1.12, live) * gutter + 0.35 * _puff) if out < 0.0 else live
	var wide := lerpf(620.0, 1720.0, live) * (1.0 + 0.12 * _puff)
	_flame.lamp.scale = Vector2(wide, wide * Rules.SQUASH) / 256.0
	_flame.lamp_power = (lerpf(0.55, 1.35, live) * gutter + 0.5 * _puff) if out < 0.0 else live
	_flame.lamp.energy = _flame.lamp_power
	if on() and out < 0.0:
		if not _burning:
			Sound.loop("fire_loop", -12.0, "hearth")
		Sound.level("hearth", lerpf(-26.0, -9.0, live) + 5.0 * _puff)
	_burning = on() and out < 0.0


var _burning := false


## 불이 작아지면 푸시시 하는 소리와 넷의 말로 알립니다.
func _worry(dt: float) -> void:
	_low -= dt
	if warmth >= float(rules.low):
		return
	if _low <= 0.0:
		_low = lerpf(0.9, 1.9, warmth / float(rules.low))
		Sound.play("quench", -17.0, 0.12)
	if world.hero.can_release():
		say("reed", "fire", ["화덕 뒀다 뭐 해! 화로에 부어!", "모루, 화로 옆에서 불을 풀어!"], 14.0)
	else:
		say("priest", "low", ["불이, 불이 꺼집니다!", "안 됩니다, 꺼지면 안 됩니다!"], 12.0)


## 동료 id 가 외칩니다. 같은 갈래(key)의 말은 every 초에 한 번입니다. 싸움이 벌어진 동안에만 합니다.
func say(id: String, key: String, lines: Array, every: float) -> bool:
	var mate := world.party.mate_of(id)
	return mate != null and world.party.up(mate) and world.party.shout(mate, "hearth_" + key, lines, every, Speech.reading(lines[0]))


## 처음 보는 일에 한 번만 하는 두 마디. 앞의 말이 끝날 때쯤 뒤의 사람이 받습니다.
func explain(key: String, first: Array, then: Array) -> void:
	if said.has(key) or _telling > 0.0:      # 말이 겹치면 다음에 그 일이 또 벌어질 때 합니다
		return
	said[key] = true
	_telling = Speech.reading(first[1]) + Speech.reading(then[1]) + 1.0
	var one := world.party.mate_of(first[0])
	var two := world.party.mate_of(then[0])
	if one != null and world.party.up(one):
		world.speech.say(one, first[1], 0.0, Speech.reading(first[1]))
	if two != null and world.party.up(two):
		world.speech.say(two, then[1], Speech.reading(first[1]) * 0.75, Speech.reading(then[1]) + 0.4)


## 바닥에 그리는 것(floor_marks.gd): 따뜻한 둘레, 번져 나가는 온기, 다시 일어날 쇳더미에 남은 시간.
func paint(on_: CanvasItem) -> void:
	if not on() or out >= 0.0:
		return
	var low := warmth < float(rules.low)
	var beat := 0.5 + 0.5 * sin(_clock * (9.0 if low else 1.7))
	var rim := _circle(at, reach())
	on_.draw_colored_polygon(rim, Color(GOLD, 0.13 + 0.06 * _puff))
	rim.append(rim[0])
	on_.draw_polyline(rim, Color(0.24, 0.10, 0.03, 0.30), 7.0)
	on_.draw_polyline(rim, Color(1.0, 0.84, 0.48, (0.45 + 0.45 * beat) if low else (0.55 + 0.10 * beat)), 3.0)
	var far := wave()
	if far > 0.0:
		var x := far / float(rules.wave)
		for band: Array in [[0.0, 0.75, 9.0], [34.0, 0.45, 18.0], [80.0, 0.22, 34.0]]:
			if far > band[0]:
				var ring := _circle(at, far - band[0])
				ring.append(ring[0])
				on_.draw_polyline(ring, Color(1.0, 0.80, 0.40, band[1] * (1.0 - x * x)), band[2])
	for heap in armours():
		if heap.state == "heap":
			heap.paint_rise(on_)


static func _circle(middle: Vector2, far: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in RIM:
		points.append(middle + Rules.screen(Vector2.from_angle(TAU * i / RIM)) * far)
	return points
