class_name ArmourChief
extends Armour
## 깃발을 멘 대장(Rules.ARMOUR.armour_chief, ARMOUR_MOVES 의 chop·sweep·plant·breath. 북쪽 길의 셋째 날 밤의 마지막 싸움). 그림은 절반 크기로 그려 두 배로 키웁니다.
## 다른 갑옷과 달리 불을 쬐지 않고 사람을 노리며, 멈추지 않고 걸어옵니다. 따뜻한 둘레 밖에서는 몸의 얼음이 단단해 칼이 반만 들어가고, 안에서는 다 들어갑니다. 대신 안에 서 있는 것만으로도 불이 줄어듭니다(sap).
## 그래서 불가로 끌어들여야 이길 수 있고, 오래 두면 불이 꺼집니다.
##   chop    내려찍기. 도끼가 찍힌 앞으로 얼음 가시가 한 줄로 솟아 나갑니다(world/spikes.gd). 도끼가 땅에 박혀 있는 동안이 벨 틈입니다
##   sweep   크게 쓸기. 느리고 넓게 두 번이고, 그 사이가 고르지 않습니다
##   plant   깃발 꽂기. 얼음 깃발이 솟고(actors/ice_banner.gd), 그 둘레는 불가라도 얼어붙습니다. 그 소리에 문밖의 갑옷이 하나 들어옵니다
##   breath  입김. 화로를 보고 서서 길게 냉기를 뿜습니다. 그동안은 어디서나 무르고, 리드를 부르거나(E) 잇달아 때리면 끊겨서 무릎을 꿇으며, 빼앗긴 온기가 모두 돌아옵니다
## 상태: idle 걸으며 고름, warn 벼름, strike 침, breathe 입김을 뿜음, rest 친 뒤의 틈, reel 휘청임(입김이 끊겼으면 무릎), kneel 져서 도끼에 기대어 무릎을 꿇고 있음(치우지 않습니다. Hearth.warlord).

const FEET := Vector2(128, 200)      # 칸 안에서 발이 놓인 자리
const BIG := 2.0
const LAP := 184.0        # 걷는 그림의 한 바퀴에 가는 거리
## 치는 그림에서 쓸 장 [처음, 장 수]. 뜻은 Armour.ACTS 와 같고, hold 는 도끼가 땅에 박혀 있는 장입니다.
const SHOTS := {
	"chop": {"raise": [0, 5], "hit": [5, 2], "hold": [7, 5], "back": [0, 2]},
	"sweep": {"raise": [0, 5], "again": [2, 3], "hit": [5, 2], "back": [7, 4]},
	"plant": {"raise": [0, 2], "hit": [2, 1], "back": [3, 5]},
	"breath": {"raise": [0, 4], "hit": [4, 4], "back": [3, 1]},
}
const LATE := [3, 7]      # 내려찍는 도끼가 한 장 늦게 땅에 닿는 줄(북동, 남서)
## 그림에서 잰 자리(발에서 잰 화면의 px). 줄은 S SE E NE N NW W SW: 도끼가 찍힌 데, 입, 땅에 꽂은 자루의 끝.
const AXE: Array[Vector2] = [Vector2(20, 45), Vector2(175, 35), Vector2(210, -8), Vector2(225, -55), Vector2(0, -50), Vector2(-180, -30), Vector2(-185, 0), Vector2(-170, 35)]
const MOUTH: Array[Vector2] = [Vector2(36, -125), Vector2(80, -125), Vector2(92, -145), Vector2(60, -190), Vector2(-70, -150), Vector2(-92, -160), Vector2(-92, -145), Vector2(-65, -130)]
const POLE: Array[Vector2] = [Vector2(-83, -5), Vector2(-50, 5), Vector2(87, -5), Vector2(100, -15), Vector2(85, -10), Vector2(55, -12), Vector2(-72, -7), Vector2(-90, 0)]
const RIME := 0.62        # 단단할 때 몸에 앉은 서리의 높이

## 다음에 할 공격. 비어 있으면 고릅니다. only 에 적으면 그 공격만 합니다(시험의 --only=chop).
var next := ""
var only := ""
var angry := false        # 체력이 절반 아래로 내려갔는지
var _first := 0           # 처음에 하나씩 보여 준 공격의 수. 벼르다가 끊긴 것은 세지 않아 다시 합니다
var _blow_in := 0.0       # 다음 입김과 다음 깃발까지
var _plant_in := 0.0
var _plan := Vector2.INF      # 입김이나 깃발을 하러 가는 자리
var _walked := 0.0
var _again := 0           # 이어 칠 횟수
var _hurt := 0.0          # 이번 입김 동안 맞은 만큼
var _weak := 0.0          # 번진 온기에 얼음이 물러진 남은 시간
var _summons := 0         # 다음 깃발에 문으로 들어올 갑옷의 수
var _rime := RIME
var _down := false        # 휘청이는 것이 무릎을 꿇은 것인지
var _bitten := {}         # 지금 하는 공격에 이미 맞은 사람
var _mist: FrostBreath
var _seen := 1.0          # 주인공이 등 뒤에 가려지면 비쳐 보이는 정도


func setup(world_: Fight, kind_: String) -> void:
	super(world_, kind_)
	head = 236.0
	core = 112.0
	bright = 0.6
	figure.foot = FEET
	figure.zoom = BIG
	figure.show_frame("still", 0, facing)
	figure.frost(_rime)
	_blow_in = randf_range(rules.blow[0], rules.blow[1])
	_plant_in = randf_range(rules.plant[0], rules.plant[1])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only=") and arg.trim_prefix("--only=") in rules.first:
			only = arg.trim_prefix("--only=")


func _exit_tree() -> void:
	Sound.stop_loop(0.2, "breath")


# --- 단단함과 틈 ---

## 지금 얼음이 물러 칼이 다 들어가는지: 따뜻한 둘레의 안, 번진 온기를 맞은 뒤, 입김을 뿜는 동안. 화로가 없는 곳에서는 늘 무릅니다.
func soft() -> bool:
	var fire := _fire()
	return fire == null or _weak > 0.0 or state == "breathe" or fire.warm(position)


func _guards() -> bool:
	return alive() and gap <= 0.0 and not soft()


## 방패가 아니라 몸의 얼음이라 어느 쪽에서나 막힙니다.
func wards(_way: Vector2) -> bool:
	return _guards()


## 큰 몸이라, 이어 치기의 마지막 단에는 휘청이지 않습니다. 틈은 리드가 내고, 입김을 끊어서 냅니다.
func _breaks() -> bool:
	return false


func singles() -> bool:
	return move in ["chop", "sweep"]


## 입김을 벼르거나 뿜고 있어, 지금 끊을 수 있는지.
func inhaling() -> bool:
	return alive() and (state == "breathe" or (state == "warn" and move == "breath"))


func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	var was := hp
	var hard := _guards()
	super(damage, way, push, heavy)
	if not alive():
		return
	if hard and world.party.striker() == world.hero and _fire() != null:
		_fire().explain("hard", ["elf", "밖에서는 얼음이 안 깨져요!"], ["reed", "불가로 끌어들여!"])      # 지음
	if inhaling():
		_hurt += was - hp
		if _hurt >= float(Rules.ARMOUR_MOVES.breath.tough):
			_choke(way)


## 밀리지 않습니다. 체력이 절반이 되면 다음에 깃발을 꽂고, 그 소리에 갑옷 둘이 문으로 들어옵니다.
func flinch(_way: Vector2, _push: float, _heavy: bool) -> void:
	if not angry and hp < float(rules.hp) * float(rules.half):
		angry = true
		_summons = 2
		next = ""


func open_up(sec: float, stun: bool, way: Vector2) -> void:
	if not alive():
		return
	if stun and inhaling():
		_choke(way)
		return
	_quiet()
	super(minf(sec, rules.broken) if stun else sec, stun, way)


## 입김이 끊겨 무릎을 꿇습니다. 이 싸움에서 가장 크게 벨 때입니다.
func _choke(way: Vector2) -> void:
	_quiet()
	_down = true
	_blow_in = randf_range(rules.blow[0], rules.blow[1])
	super.open_up(Rules.ARMOUR_MOVES.breath.kneel, true, way)
	world.freeze(0.06)
	world.shake(9.0)
	world.splash(mouth(), facing, 22, 0.9, Frost.ICE)
	Sound.play("chief_kneel", -2.0, 0.0)
	Sound.play("stone_crack", -5.0, 0.0)
	var fire := _fire()
	if fire == null:
		return
	fire.tally.choked += 1
	if heat > 0.0:      # 빼앗은 온기가 한꺼번에 불로 돌아갑니다
		fire.feed(heat, "spill")
		_return_embers(fire, 14 + int(heat * 220.0))
		heat = 0.0
	fire.hush()      # 입김을 끊으라던 말은 이제 지난 일입니다
	fire.explain("choke", ["reed", "지금이야, 베어!"], ["priest", "불이, 불이 돌아옵니다!"])      # 지음


## 화로에서 번져 나온 온기가 닿았습니다. 잠깐 휘청이고, 한동안 얼음이 무릅니다. 입김을 뿜고 있었으면 끊깁니다.
func scald() -> void:
	if not alive() or staged != "":
		return
	_seared = 1.0
	_weak = rules.weak
	if inhaling():
		_choke(Vector2.ZERO)
	elif _steady <= 0.0:
		open_up(rules.scorched, true, Vector2.ZERO)


## 졌습니다. 무너지지 않고 도끼에 기대어 무릎을 꿇은 채 멈춥니다.
func fall(_way: Vector2, _push: float) -> void:
	_quiet()
	gap = 0.0
	afire = 0.0
	slide = Vector2.ZERO
	locked = false
	enter("kneel")
	Sound.play("chief_kneel", 0.0, 0.0)
	world.freeze(0.35)
	world.shake(14.0)
	if world.hearth != null:
		world.hearth.finish()


## 싸우지 않고 바로 진 모습으로 둡니다(이긴 자리에서 이어 할 때와 시험).
func kneel_now() -> void:
	hp = 0.0
	gap = 0.0
	_quiet()
	enter("kneel")
	t = 9.0
	_rime = 0.0
	figure.frost(0.0)
	_show(0.0)


## 싸움이 끝나도 무릎을 꿇은 모습 그대로 둡니다.
func stop() -> void:
	if alive():
		_quiet()
		super()


# --- 하는 일 ---

func _live(dt: float) -> void:
	_steady = maxf(0.0, _steady - dt)
	_weak = maxf(0.0, _weak - dt)
	_numb = maxf(0.0, _numb - dt)
	_blow_in -= dt
	_plant_in -= dt
	var fire := _fire()
	if fire != null and alive() and _numb <= 0.0 and state != "breathe" and fire.warm(position):
		fire.chill(float(rules.sap) * dt, "sap")
	match state:
		"idle":
			_think(dt)
		"warn":
			_wind_up(dt)
		"strike":
			if t >= float(_now().strike):
				_follow_on()
		"breathe":
			_blow(dt)
		"rest":
			if t >= float(_now().rest):
				var span: Array = rules.hot_rest if angry else rules.rest
				_settle_in(randf_range(span[0], span[1]))
		"reel":
			if gap <= 0.0:
				_down = false
				_settle_in(0.3)
	if alive():      # 몸이 커서, 사람보다 멀찍이에서 물건에 막힙니다
		for prop: Prop in world._near(position):
			if prop.radius > 0.0:
				position = prop.push_out(position, 40.0)
		position = world.settle(position)


func _settle_in(wait: float) -> void:
	_wait = wait
	next = ""
	prey = world.party.pick(self)
	enter("idle")


## 다음에 할 공격: 처음에는 넷을 하나씩, 그 뒤로는 때가 된 깃발과 입김이 먼저이고, 아니면 거리를 보고 쓸거나 내려찍습니다.
func _pick(fire: Hearth) -> String:
	if only != "":
		return only
	if _first < rules.first.size():
		return rules.first[_first]
	if _summons > 0:
		return "plant"
	if _blow_in <= 0.0:
		return "breath"
	if _plant_in <= 0.0 and fire != null and fire.banners().size() < int(Rules.ICE_BANNER.most):
		return "plant"
	prey = world.party.pick(self)
	var near := prey != null and Rules.span(prey.position - position) < float(rules.close)
	return "sweep" if randf() < (0.65 if near else 0.40) else "chop"


func _think(dt: float) -> void:
	var fire := _fire()
	_wait = maxf(0.0, _wait - dt)
	if next == "":
		next = _pick(fire)
		_plan = Vector2.INF
		_walked = 0.0
	if next in ["plant", "breath"]:
		if fire != null:
			_stand_by_fire(dt, fire)
			return
		next = "chop"
	if prey == null:
		return
	var to := prey.position - position
	var far := Rules.span(to)
	var now: Dictionary = Rules.ARMOUR_MOVES[next]
	_turn_to(to, float(rules.turn) * dt)
	var comes := float(now.warn) + (maxf(0.0, far - float(now.axe)) / float(now.pace) if next == "chop" else 0.0)
	if _wait <= 0.0 and far < float(now.fits) and _faces(to, 24.0) and world.party.clear_of(self, prey, comes):
		_start(next)
		return
	if far > float(rules.hold):      # 기다리는 동안에도 멈추지 않고 걸어옵니다
		_go(dt, prey.position, 1.0)
	_walked += dt
	if _walked > float(rules.patience):
		next = ""


## 화로에서 알맞게 떨어진 자리로 걸어가, 불을 보고 서서 시작합니다(깃발과 입김).
func _stand_by_fire(dt: float, fire: Hearth) -> void:
	var now: Dictionary = Rules.ARMOUR_MOVES[next]
	var to := fire.at - position
	if _plan == Vector2.INF:
		_plan = _spot_by(fire, float(now.stand))
	_walked += dt
	if position.distance_to(_plan) < 20.0 or (_walked > float(rules.patience) and Rules.span(to) < float(now.fits)):
		_turn_to(to, float(rules.turn) * 1.4 * dt)
		if _wait <= 0.0 and _faces(to, 8.0):
			_start(next)
		return
	_turn_to(_plan - position, float(rules.turn) * dt)
	_go(dt, _plan, 1.15)
	if _walked > float(rules.patience) + 1.5:
		next = ""


## 화로에서 far 만큼 떨어진 자리 가운데, 지금 있는 쪽에서 가까운 빈 데입니다.
func _spot_by(fire: Hearth, far: float) -> Vector2:
	var out := Rules.ground(position - fire.at).normalized()
	if out == Vector2.ZERO:
		out = Vector2.DOWN
	for off: float in [0.0, 20.0, -20.0, 40.0, -40.0, 65.0, -65.0, 95.0, -95.0]:
		var spot := fire.at + Rules.screen(out.rotated(deg_to_rad(off))) * far
		if world.settle(spot).distance_to(spot) < 3.0:
			return spot
	return world.settle(fire.at + Rules.screen(out) * far)


# --- 공격 ---

func _start(id: String) -> void:
	_again = 0
	if id == "sweep":
		_again = 2 if angry and randf() < 0.4 else 1
	elif id == "chop" and angry and randf() < 0.45:
		_again = 1
	_begin(id)


func _begin(id: String, hurry := 0.0) -> void:
	move = id
	_hurry = hurry
	_bitten = {}
	if singles() and world.party.up(prey):
		aim()
	else:
		locked = false
		enter("warn")
	Sound.play("warn", -4.0, 0.1)
	Sound.play("armour_creak", -7.0, 0.1)
	if id == "chop":
		_measure()
	elif id == "breath":
		_hurt = 0.0
		Sound.play("wind_hush", -8.0, 0.0)


## 보는 쪽으로 바닥의 1px 을 갈 때 화면에서 가는 만큼.
func _along() -> Vector2:
	return Rules.screen(Rules.ground(facing).normalized())


## 지금 보는 쪽으로 얼음 가시가 솟아 나갈 거리를 다시 잽니다. 벽과 큰 물건, 화로에서 멈춥니다.
func _measure() -> void:
	var most := float(Rules.ARMOUR_MOVES.chop.far)
	_far = world.hearth.frost.flight(position, _along(), most) if world.hearth != null else world.clear_way(position, _along(), most)


## 그림에서 잰 자리(table)를 지금 보는 쪽으로 읽습니다.
func _spot(table: Array[Vector2], motion: String) -> Vector2:
	return position + table[maxi(figure.row(motion, facing), 0)]


func mouth() -> Vector2:
	return _spot(MOUTH, "breath")


func _wind_up(dt: float) -> void:
	var now := _now()
	if t < _warn() - float(now.lock):
		var to := Vector2.ZERO
		if not singles():
			to = _fire().at - position if _fire() != null else Vector2.ZERO
		elif world.party.up(prey):
			to = prey.position - position
		_turn_to(to, float(rules.turn) * 1.6 * dt)
		if move == "chop":
			_measure()
		return
	locked = true
	if t < _warn():
		return
	locked = false
	enter("strike")
	if _first < rules.first.size() and move == rules.first[_first]:
		_first += 1
	match move:
		"chop":
			_cleave(now)
		"sweep":
			_swipe(now)
		"plant":
			_plant_flag(now)
		"breath":
			_exhale()


## mark 안의 사람을 치고, 맞은 사람은 그만큼 업니다. 같은 공격에 두 번 맞지는 않습니다.
func _smite(mark: Dictionary, now: Dictionary) -> void:
	for who in bite(mark, now.damage, now.push, position, _bitten):
		_bitten[who] = true
		if world.hearth != null:
			world.hearth.frost.bite(who, now.chill)


func _cleave(now: Dictionary) -> void:
	var near := minf(float(now.axe), _far)
	_smite({"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": near, "wide": now.wide}, now)
	var spot := _spot(AXE, "chop")
	world.quake(spot, 13.0)
	world.scars.crack(spot, facing, 70.0, false)
	world.chips(spot, 14, 1.2, Vector2.UP)
	world.splash(spot, facing, 16, 0.9, Frost.ICE)
	Sound.play("great_land", 0.0, 0.05)
	Sound.play("stone_crack", -4.0, 0.08)
	if world.hearth != null:
		world.hearth.spikes.shoot(self, near, _far, now, _bitten)


func _swipe(now: Dictionary) -> void:
	_smite({"facing": facing, "shape": "fan", "from": position, "reach": now.reach, "arc": now.arc}, now)
	shove(facing, now.step)
	world.dust(position + facing * 130.0, 14)
	world.shake(5.0)
	Sound.play("chief_sweep", 1.0, 0.06)


## 도끼 자루를 땅에 찍습니다. 꽂는 순간의 소리와 눈빛은 장면에서 문밖의 갑옷을 부를 때와 같습니다(frost_field.gd 의 _summon).
func _plant_flag(now: Dictionary) -> void:
	_smite({"facing": facing, "shape": "fan", "from": position, "reach": now.reach, "arc": now.arc}, now)
	var spot := _spot(POLE, "plant")
	Sound.play("great_land", 0.0, 0.0)
	Sound.play("armour_settle", -4.0, 0.0)
	Sound.play("eyes_light", -3.0, 0.0)
	world.shake(15.0)
	world.splash(spot, Vector2.UP, 26, 0.8, [Color("d8ecff"), Color.WHITE, Color("a9c4e6")])
	world.dust(spot, 12)
	_plant_in = randf_range(rules.plant[0], rules.plant[1])
	var fire := _fire()
	if fire == null:
		return
	fire.hoist(world.settle(spot + (spot - position).normalized() * float(now.aside)))      # 큰 몸에 가리지 않게, 자루가 닿은 옆에서 솟습니다
	for foe in fire.armours():
		foe.glint = 0.5
	for i in maxi(_summons, 1):      # 부서진 문으로 문밖의 갑옷이 들어옵니다
		fire.bring(["armour_shield", "armour_spear"][(int(fire.tally.planted) + i) % 2], fire._door_gap)
	_summons = 0


func _exhale() -> void:
	enter("breathe")
	_mist = FrostBreath.new()
	_mist.who = self
	world.people_layer().add_child(_mist)
	Sound.loop("wind_hush", 0.0, "breath")


func _blow(dt: float) -> void:
	var now := _now()
	var fire := _fire()
	if fire == null or t >= float(now.strike):
		_quiet()
		_blow_in = randf_range(rules.blow[0], rules.blow[1])
		enter("rest")
		return
	var much := minf(float(now.cool) * dt, fire.warmth)
	heat += much
	fire.chill(much, "breath")
	var gust := _gust()
	for who in world.party.people():
		if covers(gust, who.position, 10.0):
			fire.frost.gust(who, float(now.chill) * dt)
	_mote -= dt
	if _mote <= 0.0:      # 화로의 불티가 바람에 날려 갑니다
		_mote = 0.05
		world.ember(fire.at + Vector2(randf_range(-18, 18), randf_range(-52, -14)), _along() * randf_range(240.0, 520.0))
	fire.explain("breath", ["priest", "불이, 불이 꺼집니다!"], ["reed", "모루, 나 불러! 저 입부터 막게!"])      # 지음


## 입김이 지나는 자리. 화로 바로 너머까지입니다.
func _gust() -> Dictionary:
	var now: Dictionary = Rules.ARMOUR_MOVES.breath
	var far: float = now.far
	if world.hearth != null:
		far = minf(far, Rules.span(world.hearth.at - position) + 30.0)
	return {"facing": facing, "shape": "lane", "from": position, "near": 40.0, "far": far, "wide": now.wide, "cold": true}


## 뿜던 입김을 거둡니다. 이미 나온 김은 흘러가며 사라집니다.
func _quiet() -> void:
	if is_instance_valid(_mist):
		_mist.blowing = false
	_mist = null
	Sound.stop_loop(0.4, "breath")


## 이어 칠 것이 있으면 잇습니다. 내려찍기는 다른 사람을 노려 또 찍기도 합니다.
func _follow_on() -> void:
	if _again > 0 and alive():
		_again -= 1
		if move == "chop":
			prey = world.party.pick(self)
		if world.party.up(prey):
			var quick: Array = _now().again
			_begin(move, randf_range(quick[0], quick[1]))
			return
	enter("rest")
	if move == "chop":      # 도끼가 땅에 박혀 있는 동안이 벨 틈입니다
		gap = maxf(gap, float(_now().stuck))
		gap_full = gap


# --- 봇과 동료와 바닥의 표시가 읽는 것 ---

## 아직 뻗어 나가고 있는 가시의 줄. 없으면 {} 입니다.
func _teeth() -> Dictionary:
	return world.hearth.spikes.of(self) if world.hearth != null else {}


func warning() -> bool:
	return alive() and (state in ["warn", "breathe"] or not _teeth().is_empty())


## 입김은 다치지 않으므로 몸을 던져 피할 것이 아닙니다.
func left() -> float:
	return INF if move == "breath" else super()


func lands(who: Node2D) -> float:
	return flies_to(who.position)


func nears(who: Node2D) -> float:
	return flies_to(who.position, 1.0)


## 내려찍은 뒤의 가시가 at 에 닿기까지 남은 시간. 이미 지나간 자리면 INF 입니다.
func flies_to(at: Vector2, early := 0.0) -> float:
	if move != "chop":
		return left()
	var now: Dictionary = Rules.ARMOUR_MOVES.chop
	var edge := 26.0 * early
	if state == "warn":
		return left() + maxf(0.0, Rules.ground(at - position).dot(Rules.ground(facing).normalized()) - float(now.axe) - edge) / float(now.pace)
	var run := _teeth()
	if run.is_empty():
		return INF
	var ahead := Rules.ground(at - run.from).dot(Rules.ground(run.facing).normalized()) - float(run.front)
	return maxf(0.0, ahead - edge) / float(now.pace) if ahead > -40.0 else INF


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var run := _teeth()
	if not run.is_empty():
		out.append({"facing": run.facing, "shape": "lane", "from": run.from, "near": run.front, "far": run.far, "wide": run.now.wide})
	if inhaling():
		out.append(_gust())
	elif state == "warn":
		var now := _now()
		if move == "chop":
			out.append({"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": _far, "wide": now.wide})
		else:
			out.append({"facing": facing, "shape": "fan", "from": position, "reach": now.reach, "arc": now.arc})
	return out


# --- 그림 ---

func _show(moved: float) -> void:
	var dt := get_process_delta_time()
	figure.rotation = 0.0
	figure.scale = Vector2.ONE
	figure.position = Vector2.ZERO
	match state:
		"warn", "strike", "breathe", "rest":
			_pose()
		"reel" when _down:      # 무릎을 꿇었다가, 끝날 즈음 다시 일어섭니다
			figure.show_frame("kneel", int((minf(t / 0.35, 1.0) if gap > 0.4 else gap / 0.4) * 4.0), facing)
		"reel":
			figure.show_frame("still", 0, facing)
			figure.position = Vector2(3.0 * sin(t * 31.0), 0)
		"kneel":
			figure.show_frame("kneel", mini(int(t / 0.16), 7), facing)
		_:
			if moved > 0.05:
				_step_on(moved)
			else:
				figure.show_frame("still", 0, facing)
	if _dizzy:
		_dizzy.follow(head * 0.94, gap if state == "reel" else 0.0, dt)
	_frost_over(dt)
	var off := world.hero.position - position      # 주인공이 큰 몸 뒤에 가려지면 비쳐 보입니다
	var hides := (1.0 - smoothstep(45.0, 105.0, absf(off.x))) * smoothstep(4.0, 30.0, -off.y) * smoothstep(-260.0, -190.0, off.y)
	_seen = move_toward(_seen, 1.0 - 0.34 * hides, dt * 4.0)
	figure.modulate.a = _seen
	_shine(dt)
	queue_redraw()


## 단단하면 몸에 서리가 앉고, 무르면 김을 내며 녹습니다. 칼이 다 들어가는지를 이것으로 압니다.
func _frost_over(dt: float) -> void:
	var want := 0.0 if not alive() or gap > 0.0 or soft() else RIME
	if _rime > want + 0.02 and alive() and randf() < dt * 14.0:
		world.steam(position + Vector2(randf_range(-40, 40), randf_range(-150, -20)), 1)
	_rime = move_toward(_rime, want, dt * RIME / (0.7 if want < _rime else 0.45))
	figure.frost(_rime)


func _pose() -> void:
	var now := _now()
	var late: bool = move == "chop" and figure.row("chop", facing) in LATE
	var parts: Dictionary = SHOTS[move]
	var part: Array = parts.raise
	var x := 0.0
	match state:
		"warn":
			if _hurry > 0.0:
				part = parts.get("again", part)
			x = t / _warn() * 1.5      # 일찍 쳐들고, 치기 전에 잠깐 멈춰 있습니다
			if late and t > _warn() - 0.06:
				part = [5, 1]
		"strike":
			part = [6, 1] if late else parts.hit
			x = t / float(now.strike)
		"breathe":
			figure.show_frame("breath", 4 + int(t * 7.0) % 4, facing)
			return
		"rest":
			var stuck := float(now.get("stuck", 0.0))
			x = t / stuck if t < stuck else (t - stuck) / maxf(float(now.rest) - stuck, 0.01)
			part = parts.hold if t < stuck else parts.back
			if move == "chop" and t >= stuck:      # 쳐드는 장을 거꾸로 넘겨 도끼를 뽑습니다
				x = 1.0 - x
	figure.show_frame(move, int(part[0]) + clampi(int(x * int(part[1])), 0, int(part[1]) - 1), facing)


func _step_on(moved: float) -> void:
	var before := _lap
	_lap = fposmod(_lap + moved / LAP, 1.0)
	if (before < 0.5) != (_lap < 0.5):      # 한 걸음마다 바닥이 울립니다
		Sound.play("brute_step", -8.0, 0.1)
		world.shake(1.8)
		world.dust(position, 3)
	figure.show_frame("walk", int(_lap * 8.0), facing)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 78.0, Color(0.03, 0.02, 0.05, 0.42 * modulate.a))
