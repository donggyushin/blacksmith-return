class_name Camp
extends Node
## 나루터에서 보내는 하룻밤(기획서 4.7.3 「나루터의 새 구성」). 맵 json 의 ferry.camp(tools/art/ferry_camp.py)를 읽습니다.
## 대목(part): farewell 해가 지고 오크들이 떠남 → fire 넷이 더운물을 나눠 마신 뒤, 모닥불 둘레에서 셋과 따로 이야기함 → watch 깊은 밤, 잠들지 않는 엘프 → morning 아침 → gone 셋이 앞서 간 뒤의 낮.
## 대목이 시작될 때마다 저장하므로(_enter), 도중에 꺼도 그 대목부터 다시 봅니다(resume). 사람과 말풍선과 카메라는 나룻배의 놀이(ferry.gd)의 것을 함께 씁니다.
## 밤은 하늘빛과 모닥불의 빛, 골짜기의 불빛(vista.gd), 반딧불이(breeze.gd)로 이루어지고, 모두 _shine 이 정합니다.

const REACH := 120.0         # 이만큼 가까운 사람에게 말을 겁니다(바닥의 px)
const DOOR := 84.0           # 천막의 문에 이만큼 다가서면 들어가 잘 수 있습니다
const SUNSET := 8.0          # 해가 지는 시간
const EVENING := [[0.0, "ffffff"], [0.2, "ffe2ad"], [0.48, "ffb482"], [0.74, "c48fb8"], [1.0, "7f79c4"]]      # 해가 지는 동안의 하늘빛
const NIGHT := Color(0.36, 0.43, 0.80)
const DEEP := Color(0.29, 0.37, 0.76)
const DAWN := Color(1.0, 0.93, 0.80)
const CLEAR := 26.0          # 아침 안개가 걷히고 하늘빛이 낮으로 돌아오는 시간
const ASIDE := -825.0        # 밤에 골짜기의 그림을 옮기는 만큼. valley 자리에서 강이 굽이치는 곳의 마을들이 내려다보입니다
const NIGHT_TUNE := ["night_lullaby", -9.0, 9.0]
const FIRE := -12.0          # 모닥불, 풀벌레, 아침의 새소리의 크기. 셋 다 곡보다 12~15dB 작게 들립니다
const CRICKETS := 0.0
const BIRDS := -2.0
const SNORE := 6.4           # 코를 고는 간격
const SWELL := [0.95, 2.75]      # 코 고는 소리에서 숨을 다 들이쉰 때와 다 내쉰 때(snore.ogg 에서 잰 값)
const SEEN_OFF := 330.0      # 앞서 간 둘은 주인공이 이만큼 다가오면 먼저 길을 나섭니다
const START := 14.0          # 놀란 모루가 앉은 채로 튀어 오르는 높이

var ferry: Ferry
var world: Fight
## 지금의 대목. 아직 해가 지지 않았으면 "". 시험이 읽습니다.
var part := ""
## 모닥불 둘레에서 이미 이야기한 사람.
var met: Array = []
## 넷이 더운물을 나눠 마시며 에일라의 나이를 알게 되었는지.
var tea := false
## "들어가 자기"가 뜨는 자리.
var door := Node2D.new()

var _rules := {}
var _arms := ""               # 아침에 다시 들 무기. 밤에는 내려놓고 쉽니다
var _evening := Gradient.new()
var _sun := -1.0              # 해가 진 정도 0~1. 음수면 아직 지기 시작하지 않았습니다
var _sun_to := 0.0            # 이야기가 여기까지 온 동안 해가 지는 데. 말을 느리게 읽으면 거기서 기다립니다
var _haze := 0.0              # 남은 아침 안개 0~1
var _leaving := false         # 오크들이 어둠 속으로 걸어가는 중
var _bed := -1.0              # 셋과 다 이야기한 뒤 지난 시간. 음수면 아직입니다
var _snore := -1.0            # 코 고는 소리가 시작된 뒤 지난 시간. 음수면 아무도 골지 않습니다
var _glance := {}             # 말을 건 주인공을 돌아본 사람 → 남은 시간
var _far := false             # 이야기하며 골짜기를 내려다보는 중
var _asked := 0.0
var _t := 0.0
var _gear := {}               # 밤에만 놓이는 물건의 이름 → Prop
var _cups := {}               # 불가에 놓인 컵: 누구의 것 → Prop. 엎지른 모루의 컵은 "spilt" 입니다
var _steam := Node2D.new()    # 컵에서 오르는 김
var _lamp: PointLight2D
var _halo := Sprite2D.new()   # 밤의 모닥불 둘레에 번지는 빛
var _ledge: PointLight2D      # 해가 진 뒤에도 절벽 위에만 남은 마지막 햇빛
var _ledge_dim: Tween
var _moon: PointLight2D       # 절벽 끝에 앉은 엘프에게 드는 달빛
var _black := ColorRect.new()
var _smoke := Node2D.new()
var _smoking := false
var _veil: Tween
var _close: Tween             # 카메라의 크기


func setup() -> void:
	world = ferry.world
	_rules = ferry._rules.camp
	_evening.offsets = PackedFloat32Array(EVENING.map(func(row: Array) -> float: return row[0]))
	_evening.colors = PackedColorArray(EVENING.map(func(row: Array) -> Color: return Color(row[1])))
	_black.color = Color(0.008, 0.008, 0.024, 0.0)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ferry.add_child(_black)      # 말풍선은 이 어둠 위에 보입니다
	_lamp = Flame.light(1200.0, 0.0, Color(1.0, 0.60, 0.30))
	_lamp.position = Vector2(0, -14)
	ferry._camp.add_child(_lamp)
	ferry._fire.lamp = _lamp
	_halo.texture = _lamp.texture
	_halo.scale = Vector2(3.0, 2.3)
	_halo.position = Vector2(0, -26)
	_halo.modulate = Color(1.0, 0.50, 0.18, 0.0)
	_halo.material = CanvasItemMaterial.new()
	_halo.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	ferry._camp.add_child(_halo)
	_ledge = Flame.light(1500.0, 0.0, Color(1.0, 0.64, 0.44))
	_ledge.position = Fight._point(_rules.farewell.ledge)
	_ledge.visible = false
	world.people_layer().add_child(_ledge)
	_moon = Flame.light(520.0, 0.40, Color(0.66, 0.80, 1.0))
	_moon.position = Fight._point(_rules.sits.elf.at) + Vector2(-20, -40)
	_moon.visible = false
	world.people_layer().add_child(_moon)
	_smoke.draw.connect(_paint_smoke)
	ferry._camp.add_child(_smoke)
	_steam.draw.connect(_paint_steam)
	_steam.z_index = 1
	world.people_layer().add_child(_steam)
	door.position = Fight._point(_rules.beds.hero) + Vector2(0, -44)
	world.people_layer().add_child(door)


## 낮으로 되돌립니다(맵을 처음부터 다시 할 때).
func reset() -> void:
	var was := part
	part = ""
	met.clear()
	tea = false
	_arms = ""
	_sun = -1.0
	_haze = 0.0
	_leaving = false
	_bed = -1.0
	_snore = -1.0
	_far = false
	world.plan.map.visible = false
	_glance.clear()
	_asked = 0.0
	for tween: Tween in [_veil, _close, _ledge_dim]:
		if tween:
			tween.kill()
	_black.color.a = 0.0
	_ledge.visible = false
	world.ending.zoom = 1.0
	_hearth(false)
	_strike()
	_shine(world.dusk, 0.0, 0.0)
	world.vista.aside = 0.0
	_burn(1.0)
	_smoking = false
	ferry._pot.visible = true
	if was != "":
		_hush(0.0)
		world.play_map_music()


func _exit_tree() -> void:
	if part != "":
		_hush(0.0)


# --- 저장 ---

## 어느 대목이었는지. ferry.gd 의 _write_down 이 함께 적습니다. camp 의 값은 로딩 화면도 봅니다(story/places.gd).
func note() -> Dictionary:
	return {"camp": part, "met": met.duplicate(), "tea": tea, "arms": _arms}


## 대목 where 부터 해 보는 기록. `-- --map=ferry --camp=fire` 처럼 엽니다(stew, fire, talk, watch, morning). talk 는 더운물을 다 마시고 셋에게 말을 걸 수 있는 밤입니다.
static func from(where: String, rules: Dictionary) -> Dictionary:
	var was := Ferry.after(2, rules)
	was.trip = 3
	was.far.append_array(["runt", "hero", "slime"])
	was.slime = "yellow"
	was.done = true
	was.camp = {"stew": "farewell", "talk": "fire"}.get(where, where)
	was.tea = where in ["talk", "watch", "morning", "gone"]
	was.met = ["reed", "priest", "elf"] if was.tea and where != "talk" else []
	was.arms = "great"
	return was


## 다 건넌 판을 이어 합니다. 이 밤이 생기기 전의 기록에는 대목이 적혀 있지 않아, 오크들과 작별하는 데서부터 봅니다.
func resume(was: Dictionary) -> void:
	met.assign(was.get("met", []))
	tea = was.get("tea", not met.is_empty())      # 더운물을 마시는 장면이 생기기 전에, 벌써 누군가와 이야기한 기록
	_arms = was.get("arms", "")
	if was.get("camp", "") in Names.NIGHT:      # `-- --camp=fire` 처럼 이름을 나눈 뒤의 대목부터 열었을 때
		Names.heard.merge({"elf": true, "priest": true})
	ferry._run += 1
	var run := ferry._run
	var folk := ferry.folk
	for one: Traveler in folk.values():
		one.put(one.away)
	world.hero.position = Fight._point(ferry._rules.steer_far)
	match was.get("camp", ""):
		"fire":
			_send_off()
			_fireside(run)
		"watch":
			_send_off()
			_wake(run)
		"morning":
			_send_off()
			_rise(run)
		"gone":
			_send_off()
			_set_out()
		_:
			ferry._pot.texture = load(SkyBoat.ART % "cauldron_open")
			ferry.pet.dress(ferry.slime)
			ferry.pet.stay(Fight._point(ferry._rules.feast.slime))
			world.over = true
			world.hud.visible = false
			ferry._gaze = Fight._point(ferry._rules.feast.look)
			world.cut_to(ferry._gaze)
			_sun = 0.4
			_sun_to = 0.48
			farewell(run)


func _enter(where: String) -> void:
	part = where
	ferry._write_down()
	world.save.mark()


# --- 매 프레임 ---

func step(dt: float) -> void:
	_t += dt
	if _sun >= 0.0 and _sun < _sun_to:
		_sun = minf(_sun + dt / SUNSET, _sun_to)
		_shine(_evening.sample(_sun), 1.0 * smoothstep(0.3, 1.0, _sun), smoothstep(0.45, 1.0, _sun))
	_halo.modulate.a = 0.30 * minf(ferry._fire.lamp_power, 1.2) * (0.93 + 0.07 * sin(_t * 7.3) * sin(_t * 3.1)) if _lamp.visible else 0.0
	if part == "gone" and _haze > 0.0:
		_haze = maxf(_haze - dt / CLEAR, 0.0)
		_shine(world.dusk.lerp(DAWN, _haze), 0.0, 0.0, _haze)
	if _leaving:
		_fade_orcs()
	if world.hero.staged == "sit":
		world.hero.staged_frame = int(ferry.age * Traveler.RATE.sit) % world.hero.figure.columns("sit")
	for one: Traveler in _glance.keys():
		_glance[one] -= dt
		if _glance[one] <= 0.0:
			_glance.erase(one)
			_face_back(one)
	if on():
		_mind_yard(dt)
	if _bed >= 0.0:
		_turn_in(dt)
	if _snore >= 0.0:
		_breathe(dt)
	if part == "gone":
		_mind_road()
	if _smoking:
		_smoke.queue_redraw()
	if not _cups.is_empty():
		_steam.queue_redraw()


## 넷이 야영하는 밤인지. 무기를 내려놓고 쉬므로 공격 키는 말을 거는 데 씁니다.
func on() -> bool:
	return part in ["fire", "watch"]


## 모닥불 둘레에 앉아 있는 사람. 화면에 이름이 보입니다.
func awake() -> Array:
	return ["reed", "priest", "elf"].filter(func(id: String) -> bool: return ferry.folk[id].visible and ferry.folk[id].motion == "sit")


## 그 사람과 아직 나누지 않은 이야기가 있는지.
func waits(id: String) -> bool:
	return not met.has(id) if part == "fire" else part == "watch"


## 지금 공격 키를 누르면 할 일. do: talk 말 걸기, sleep 천막에 들어가 자기.
func find() -> Dictionary:
	if world.over:
		return {}
	var best := {}
	var least := REACH
	for id: String in awake():
		var gap := Rules.span(ferry.folk[id].position - world.hero.position)
		if gap < least:
			least = gap
			best = {"do": "talk", "who": id}
	var gap := Rules.span(Fight._point(_rules.beds.hero) - world.hero.position)
	if part == "fire" and _bed >= 0.0 and gap < minf(DOOR, least):
		best = {"do": "sleep", "who": "tent"}
	return best


func press(target: Dictionary) -> void:
	if target.do == "sleep":
		_sleep()
	elif part == "watch":
		_confide()
	elif met.has(target.who):
		var one: Traveler = ferry.folk[target.who]
		var line: String = _rules.sits[target.who].again
		one.look_at_spot(world.hero.position)
		_glance[one] = Speech.reading(line) + 0.4
		world.speech.clear()
		world.speech.say(one, line, 0.01, Speech.reading(line))
	else:
		_chat(target.who)


## 밤에는 모닥불의 빛이 닿는 데를 떠나지 않습니다. 넘어가려 하면 말하고 멈춥니다.
func _mind_yard(dt: float) -> void:
	_asked = maxf(0.0, _asked - dt)
	var yard: Array = _rules.yard
	var at := world.hero.position
	var inside := at.clamp(Vector2(yard[0], yard[1]), Vector2(yard[2], yard[3]))
	if inside == at:
		return
	world.hero.position = world.settle(inside)
	if _asked > 0.0 or world.over:
		return
	_asked = 3.4
	var line: Array = _rules.leash["fire" if awake().has("reed") else "watch"]
	world.speech.clear()
	world.speech.say(ferry._who(line[0]), line[1], 0.01, Speech.reading(line[1]), "" if line[0] == "hero" else ferry.folk[line[0]].title)


# --- 해가 지고, 오크들이 떠남 ---

## 해가 to 까지 집니다(0 한낮, 1 다 진 저녁). 스튜를 먹는 동안 주황빛이 되고, 나머지는 작별하는 말에 맞춰 집니다.
func sunset(to := 0.48) -> void:
	_sun = maxf(_sun, 0.0)
	_sun_to = maxf(_sun_to, to)


## 다 먹은 자리에서 오크들을 보내고(farewell), 넷이 남아 자고 가기로 합니다(stay). 말풍선으로 이어지고, 공격 키를 누르면 다음 말로 넘어갑니다.
func farewell(run: int) -> void:
	sunset()
	_hearth(true)
	_enter("farewell")
	for one: Traveler in ferry.folk.values():
		one.glee = 0.0
		one.rage = 0.0
		one.scared = false
	for line: Array in _rules.farewell.talk + _rules.stay.talk:
		var what: String = line[2] if line.size() > 2 else ""
		if not await _happen(what, run):
			return
		if what == "salute":
			if not await _call_out([line[0]], line[1], 40, 3.0, run):
				return
		elif what == "chorus":
			if not await _call_out(["axe", "club", "runt"], line[1], 26, 1.9, run):
				return
		elif not await ferry._speak(line[0], line[1], run):
			return
	if await ferry._wait(0.5, run):
		_send_off()
		_fireside(run)


## 말하기 전에 일어나는 일. 그 사이 처음으로 돌아갔으면 false.
func _happen(what: String, run: int) -> bool:
	var hero := world.hero
	var folk := ferry.folk
	var boss: Traveler = folk.boss
	var runt: Traveler = folk.runt
	match what:
		"pack":      # 대장은 솥을 다시 지고, 졸개는 슬라임을 냄비에 담습니다
			sunset(0.6)
			for one: Traveler in folk.values():
				one.held = ""
			_become_hero()
			boss.motion = ""
			boss.look_at_spot(hero.position)
			ferry._pot.visible = false
			boss.dress("orc_boss")
			Sound.play("pot_clang", -7.0)
			world.shake(3.0)
			_burn(0.8)
			runt.walk(ferry.pet.position + Vector2(-40, -6), 300.0, _scoop)
			_all_look(boss.position)
			return await ferry._wait(0.5, run)
		"hug":      # 졸개가 대검을 꼭 끌어안는 동안, 다른 오크들은 먼저 돌계단으로 갑니다
			if not await ferry._until(func() -> bool: return not ferry.pet.visible and runt.idle(), 3.0, run):
				return false
			for id: String in ["axe", "club", "boss"]:
				_send(folk[id], _rules.farewell.cliff[id], 330.0, _turn_down.bind(folk[id]))
			for step: Array in [[Vector2(24, 34), 0.9], [Vector2(34, 98), 0.0]]:      # 바싹 붙어 폴짝거린 뒤 물러서서 말합니다. 앞에 서야 말풍선이 주인공의 얼굴을 가리지 않습니다
				runt.glee = 0.0
				runt.walk(hero.position + step[0])
				if not await ferry._until(runt.idle, 2.0, run):
					return false
				runt.look_at_spot(hero.position)
				hero.facing = (runt.position - hero.position).normalized()
				runt.glee = 1.0
				if not await ferry._wait(step[1], run):
					return false
		"salute":      # 절벽 끝에 나란히 돌아선 오크들과, 그 아래에서 올려다보는 우리. 인사의 앞뒤는 조용합니다
			runt.glee = 0.0
			_send(runt, _rules.farewell.cliff.runt, 420.0, _turn_down.bind(runt))
			for id: String in ["reed", "elf", "priest"]:
				_send(folk[id], _rules.farewell.below[id], 300.0, _turn_up.bind(folk[id]))
			ferry._road = world.way_to(hero.position, Fight._point(_rules.farewell.below.hero))
			Sound.stop_music(2.4)
			Sound.loop("night_crickets", CRICKETS - 3.0, "night")
			sunset(0.8)
			_last_light(1.25, 2.6)
			_view(_rules.farewell.look, 2.8)
			if not await ferry._until(func() -> bool: return ferry._road.is_empty() and folk.values().all(func(one: Traveler) -> bool: return one.idle()), 6.0, run):
				return false
			hero.facing = Vector2.UP
			if not await ferry._wait(0.75, run):
				return false
			for id: String in ["boss", "axe", "club", "runt"]:
				folk[id].motion = "salute"
				Sound.play("chief_land", -15.0, 0.1)
				if not await ferry._wait(0.11, run):
					return false
			_view(_rules.farewell.close, 3.8)      # 외치는 동안 카메라가 천천히 다가갑니다
			return await ferry._wait(0.5, run)
		"chorus":
			return await ferry._wait(0.25, run)
		"lower":      # 올린 주먹을 거꾸로 내립니다
			_view(_rules.farewell.look, 1.6)
			for frame in [4, 3, 2, 1, 0]:
				for id: String in _rules.farewell.cliff:
					folk[id].hold = frame
				if not await ferry._wait(0.08, run):
					return false
			for id: String in _rules.farewell.cliff:
				folk[id].hold = -1
				folk[id].motion = ""
			return await ferry._wait(0.5, run)
		"leave":      # 등을 보이고 북쪽의 어둠으로 걸어갑니다. 졸개만 남아 폴짝거립니다. 여기서부터 밤의 곡이 흐릅니다
			_leaving = true
			sunset(0.9)
			_last_light(0.7, 5.0)
			for id: String in ["axe", "boss", "club"]:
				_walk_away(id, run)
			runt.glee = 1.0
			Sound.music(NIGHT_TUNE[0], NIGHT_TUNE[1], NIGHT_TUNE[2], 5.0)
			return await ferry._wait(0.7, run)
		"bless":      # 묻는 동안 벌써 손을 흔들고 있습니다
			folk.priest.facing = Vector2.UP
			folk.priest.motion = "wave"
			hero.facing = (folk.priest.position - hero.position).normalized()
			_view(_rules.farewell.wave, 2.6)
		"wave":
			folk.priest.glee = 0.7
			folk.elf.look_at_spot(folk.priest.position)
			_walk_away("runt", run)
		"gather":
			sunset(1.0)
			_last_light(0.0, 2.4)
			folk.priest.glee = 0.0
			folk.priest.motion = ""
			for id: String in ["reed", "elf", "priest"]:
				_send(folk[id], _rules.stay.at[id], 300.0, _face_fire.bind(folk[id]))
			ferry._road = world.way_to(hero.position, Fight._point(_rules.stay.at.hero))
			_look(Fight._point(_rules.stay.look), 2.6)
			_burn(1.0)
			return await ferry._wait(0.9, run)
		"pegs":      # 어둠 속에서 천막을 치는 소리만 들립니다
			_shade(1.0, 0.9)
			if not await ferry._wait(1.2, run):
				return false
			Sound.play("tent_peg", -2.0, 0.0)
			return await ferry._wait(1.7, run)
	return true


## 배에 탔던 주인공의 대역(Ferry._double)이 서 있으면 진짜 주인공으로 바꿉니다. 졸개 오크가 끌어안도록 대검을 듭니다.
func _become_hero() -> void:
	if ferry._double.visible:
		ferry._dismount(ferry._double.position)
	if world.hero.owned.has("great"):
		world.hero.wield("great")


## 아래는 어둑해져도, 높은 절벽 위에는 잠깐 더 햇빛이 남아 있습니다.
func _last_light(power: float, sec: float) -> void:
	_ledge.visible = true
	if _ledge_dim:
		_ledge_dim.kill()
	_ledge_dim = create_tween()
	_ledge_dim.tween_property(_ledge, "energy", power, sec).set_trans(Tween.TRANS_SINE)
	if power == 0.0:
		_ledge_dim.tween_callback(_ledge.hide)


func _scoop() -> void:
	ferry.pet.visible = false
	ferry.folk.runt.held = "catch"
	Sound.play("slime_land", -6.0)


func _all_look(at: Vector2) -> void:
	for id: String in ["reed", "elf", "priest"]:
		ferry.folk[id].look_at_spot(at)
	world.hero.facing = (at - world.hero.position).normalized()


func _turn_down(one: Traveler) -> void:
	one.facing = Vector2.DOWN


func _turn_up(one: Traveler) -> void:
	one.facing = Vector2.UP


func _face_fire(one: Traveler) -> void:
	one.look_at_spot(ferry._camp.position)


## 크게(size 는 글자의 크기) 외치는 말. 여럿이면 한목소리로 말합니다.
func _call_out(who: Array, text: String, size: int, sec: float, run: int) -> bool:
	world.speech.clear()
	for id: String in who:
		world.speech.call_out(ferry._who(id), text, sec, size)
	world.shake(2.0)
	ferry._skip = false
	while sec > 0.0 and not ferry._skip:
		if not await ferry._wait(0.03, run):
			return false
		sec -= 0.03
	return true


## 제 차례를 기다렸다가 등을 보이고 떠납니다. 셋은 느긋하게 걷고, 늦게 남은 졸개는 대장을 쫓아 달립니다.
func _walk_away(id: String, run: int) -> void:
	var one: Traveler = ferry.folk[id]
	var road: Array = _rules.farewell.away[id]
	if not await ferry._wait(road[0], run) or not _leaving:
		return
	var points: Array[Vector2] = []
	points.assign(road.slice(1).map(Fight._point))
	one.glee = 0.0
	one.gentle = id != "runt"
	one.tread(points, 330.0 if id == "runt" else 138.0, one.hide)


## 북쪽으로 멀어질수록 어두워지다가 사라집니다.
func _fade_orcs() -> void:
	for id: String in _rules.farewell.cliff:
		var one: Traveler = ferry.folk[id]
		var dark := lerpf(0.5, 1.0, smoothstep(430.0, 700.0, one.position.y))
		one.modulate = Color(dark, dark, dark * 1.15, smoothstep(335.0, 380.0, one.position.y))


## 오크들과 슬라임이 떠난 뒤입니다. 높은 땅에 올라가 보아도 아무도 없습니다.
func _send_off() -> void:
	_leaving = false
	_ledge.visible = false
	for id: String in _rules.farewell.cliff:
		var one: Traveler = ferry.folk[id]
		one.put(one.away)
		one.visible = false
	ferry.pet.visible = false
	ferry._pot.visible = false
	ferry._pot.texture = load(SkyBoat.ART % "cauldron")      # 뚜껑을 닫은 솥에서는 김이 오르지 않습니다


# --- 모닥불 둘레 ---

## 어둠 속에서 천막을 다 치고, 넷이 불가에 앉은 밤이 열립니다. 처음에는 더운물을 나눠 마시고(_drink), 그 뒤에는 셋에게 어떤 차례로든 말을 걸 수 있습니다.
func _fireside(run: int) -> void:
	_lay_down_arms()
	_sun = 1.0
	_pitch()
	WorldMap.picture()      # 엘프가 펴 볼 지도. 화면이 어두울 때 읽어 둡니다
	_burn(0.9)
	_make_night(NIGHT, 1.05)
	for id: String in _rules.sits:
		_sit(id)
	world.hero.position = Fight._point(_rules.night.hero)
	world.hero.facing = Vector2.UP
	if met.size() == _rules.sits.size():      # 다 이야기하고 끈 판입니다. 둘은 벌써 잠자리에 들었습니다
		_bed = 60.0
		_abed("reed")
		_abed("priest")
	var first := not tea and _bed < 0.0
	if first:
		for id: String in _rules.tea.at:
			_sit_round(id)
	_enter("fire")
	world.over = true
	world.hud.visible = false
	var look: Array = _rules.tea.look if first else _rules.night.look
	ferry._gaze = Fight._point(look)
	world.ending.zoom = look[2] if first else 1.0
	world.cut_to(ferry._gaze)
	if first:
		world.cinema.open(0.0)
	_shade(0.0, 1.8)
	if await ferry._wait(1.5, run) and (not first or await _drink(run)):
		ferry._hand_back("free")


## 더운물을 나눠 마시는 동안의 자리에 둘러앉힙니다.
func _sit_round(id: String) -> void:
	var at := Fight._point(_rules.tea.at[id])
	var way := Fight._point(_rules.tea.face[id]).normalized()
	if id == "hero":
		world.hero.position = at
		world.hero.facing = way
		world.hero.staged = "sit"
		world.hero.staged_frame = 0
	else:
		ferry.folk[id].position = at
		ferry.folk[id].facing = way


## 막 이름을 나눈 넷이 더운물을 나눠 마십니다. 에일라를 또래로 알던 모루가, 용이 날아다니던 때부터 활을 쏘았다는 말에 놀라 컵을 엎지릅니다. 다 들으면 셋은 제가 보던 쪽으로 돌아앉고 조작이 돌아옵니다.
func _drink(run: int) -> bool:
	for line: Array in _rules.tea.talk:
		if line.size() > 2 and not await _at_tea(line[2], run):
			return false
		if not await _say(line, run):
			return false
	world.dialog.close()
	tea = true
	for id: String in _rules.sits:
		_go_sit(id)
	_right_cup(true)
	_get_up(ferry.folk.reed)
	ferry._write_down()
	world.save.mark()
	return true


## 모닥불 둘레의 제자리에 앉습니다. 다른 데 앉아 있었으면 일어나 걸어갑니다.
func _go_sit(id: String) -> void:
	var one: Traveler = ferry.folk[id]
	var at := Fight._point(_rules.sits[id].at)
	if one.position.distance_to(at) < 2.0:
		_face_back(one)
		return
	one.motion = ""
	one.gentle = true
	one.walk(at, 130.0, _sit.bind(id))


## 더운물을 마시며 말하기 전에 일어나는 일. 뜻은 표(ferry_camp.py 의 TEA)에 있습니다.
func _at_tea(what: String, run: int) -> bool:
	var hero := world.hero
	var folk := ferry.folk
	match what:
		"ask":
			folk.reed.look_at_spot(hero.position)
		"hush":      # 셋이 말없이 엘프를 봅니다. 장작이 튀는 소리만 들립니다
			world.dialog.close()
			for id: String in ["reed", "priest"]:
				folk[id].look_at_spot(folk.elf.position)
			_view(_rules.tea.close, 1.5)
			if not await ferry._wait(0.75, run):
				return false
			Sound.play("fire_pop", -7.0)
			return await ferry._wait(0.95, run)
		"spill":
			world.dialog.close()
			_right_cup(false)
			Sound.play("bowl_down", -4.0)
			world.shake(2.5)
			hero.hop(START)
			return await ferry._wait(0.34, run)
		"mess":
			_view(_rules.tea.look, 1.2)
			hero.facing = Vector2(-1, 1).normalized()
		"me":
			folk.priest.look_at_spot(folk.elf.position)
			hero.facing = Fight._point(_rules.tea.face.hero).normalized()
		"calm":
			folk.elf.facing = Vector2.DOWN
	return true


## 무기를 내려놓습니다. 무엇을 들고 있었는지는 아침까지 적어 둡니다.
func _lay_down_arms() -> void:
	if world.hero.held != "":
		_arms = world.hero.held if _arms == "" or part == "farewell" else _arms
	world.hero.go_bare()
	world.hero.staged = ""
	world.hero.visible = true


func _make_night(sky: Color, lamp: float) -> void:
	_shine(sky, lamp, 1.0)
	world.vista.aside = ASIDE
	Sound.music(NIGHT_TUNE[0], NIGHT_TUNE[1], NIGHT_TUNE[2], 3.0)
	Sound.loop("fire_loop", FIRE, "fire")
	Sound.loop("night_crickets", CRICKETS, "night")


func _sit(id: String) -> void:
	var one: Traveler = ferry.folk[id]
	one.put(Fight._point(_rules.sits[id].at))
	one.motion = "sit"
	_face_back(one)


## 앉아서 보던 쪽을 다시 봅니다.
func _face_back(one: Traveler) -> void:
	if one.motion == "sit":
		one.facing = Fight._point(_rules.sits[one.id].face).normalized()


## 한 사람의 곁에 나란히 앉아 이야기합니다.
func _chat(id: String) -> void:
	ferry._run += 1
	var run := ferry._run
	var sit: Dictionary = _rules.sits[id]
	if not await _sit_beside(sit, run) or not await _talk(sit.talk, ferry.folk[id], run):
		return
	met.append(id)
	_get_up(ferry.folk[id])
	ferry._write_down()
	if met.size() == _rules.sits.size():
		_bed = 0.0


## 주인공이 곁의 자리로 걸어가 앉습니다. 화면에는 두 사람과 그들이 보는 것이 담깁니다.
func _sit_beside(sit: Dictionary, run: int) -> bool:
	var hero := world.hero
	world.over = true
	world.speech.clear()
	world.cinema.open(0.45)
	hero.enter("idle")
	ferry._road = world.way_to(hero.position, Fight._point(sit.beside))
	_look(_beside(sit), 1.3)
	if not await ferry._until(func() -> bool: return ferry._road.is_empty(), 4.0, run) or not await ferry._wait(0.12, run):
		return false
	hero.facing = Fight._point(sit.turn).normalized()
	hero.staged = "sit"
	hero.staged_frame = 0
	return await ferry._wait(0.35, run)


## 곁에 앉은 두 사람이 대화 창 위에 보이는 카메라의 자리.
func _beside(sit: Dictionary) -> Vector2:
	return Fight._point(sit.look) + Vector2(0, 40)


## 대화 창으로 이야기를 나눕니다. 줄의 셋째 칸이 그 말을 하는 동안 두 사람이 보는 쪽(you 서로, out 골짜기, fire 불, valley 카메라도 골짜기를 내려다봄)이나 지도에서 일어나는 일(capital, road)입니다.
func _talk(lines: Array, one: Traveler, run: int) -> bool:
	world.speech.clear()
	for line: Array in lines:
		_turn(line[2] if line.size() > 2 else "", one)
		if not await _say(line, run):
			return false
	world.dialog.close()
	return true


## 대화 창의 말 한 줄. 플레이어가 넘길 때까지 기다립니다.
func _say(line: Array, run: int) -> bool:
	world.dialog.say(line[0], line[1])
	while not world.dialog.passed:
		await get_tree().process_frame
		if run != ferry._run:
			return false
	return true


func _turn(what: String, one: Traveler) -> void:
	var hero := world.hero
	match what:
		"you":
			one.look_at_spot(hero.position)
			hero.facing = (one.position - hero.position).normalized()
			if world.plan.map.visible:
				world.plan.map.roll_up(0.4)
			elif _far:
				_look(_beside(_rules.sits[one.id]), 1.7)
			_far = false
		"fire":
			_face_fire(one)
			hero.facing = (ferry._camp.position - hero.position).normalized()
		"capital":
			_open_map(one)
		"road":      # 나루터에서 마을까지는 같은 길입니다
			world.plan.map.focus(Vector2(0.48, 0.58), 1.0, 1.9)
			world.plan.map.mark("village", false, 0.3)
			world.plan.map.trace("village", 1.0, 0.5)
		"out", "valley":
			_face_valley(one)
			if what == "valley":
				_far = true
				_look(Fight._point(_rules.valley), 2.3)


## 양피지 지도를 펴고, 엘프가 가는 수도에 동그라미를 칩니다. 그동안 카메라는 지도 뒤에서 두 사람에게 돌아와 있습니다.
func _open_map(one: Traveler) -> void:
	var map := world.plan.map
	map.clear()
	map.sunny = false
	map.visible = true
	map.unroll(0.6)
	map.lift(world.plan.covered(), 0.5)
	map.mark("ferry", true, 0.1)
	map.focus(Vector2(0.55, 0.52), 1.4, 1.3)
	map.ring("capital", 1.1)
	_look(_beside(_rules.sits[one.id]), 1.0)


## 둘이 나란히 골짜기를 내려다봅니다.
func _face_valley(one: Traveler) -> void:
	one.facing = Fight._point(_rules.sits.elf.turn).normalized()
	world.hero.facing = one.facing


func _get_up(one: Traveler) -> void:
	world.hero.staged = ""
	_far = false
	_face_back(one)
	_zoom(1.0, 0.5)
	ferry._pan.kill()
	ferry._gaze = Vector2.INF
	world.over = false
	world.cinema.close(0.35)


## 셋과 다 이야기했습니다. 리드가 한마디 하고, 리드와 성직자가 차례로 제 천막에 들어갑니다. 그동안에도 주인공은 움직일 수 있습니다.
func _turn_in(dt: float) -> void:
	var was := _bed
	_bed += dt
	var line: Array = _rules.bedtime
	for beat: Array in [[0.7, "say"], [2.7, "reed"], [3.3, "priest"]]:
		if was >= beat[0] or _bed < beat[0]:
			continue
		if beat[1] == "say":
			world.speech.say(ferry.folk[line[0]], line[1], 0.01, Speech.reading(line[1]))
			ferry.folk[line[0]].look_at_spot(world.hero.position)
			continue
		var one: Traveler = ferry.folk[beat[1]]
		one.motion = ""
		one.gentle = true
		one.walk(Fight._point(_rules.beds[beat[1]]), 170.0, _go_in.bind(beat[1]))


## 문을 젖히고 어두운 천막 안으로 들어갑니다.
func _go_in(id: String) -> void:
	var one: Traveler = ferry.folk[id]
	one.facing = Vector2.UP
	var fade := create_tween()
	fade.tween_property(one, "modulate", Color(0.2, 0.2, 0.3, 0.0), 0.45)
	fade.tween_callback(func() -> void:
		if part == "fire" and one.idle():
			_abed(id))


## 천막 안에 누웠습니다. 보이지 않지만, 코 고는 소리의 말풍선은 여기서 나옵니다.
func _abed(id: String) -> void:
	var one: Traveler = ferry.folk[id]
	one.put(_gear[_rules.tents[id]].position + Vector2(0, 34))
	one.visible = false


func _sleep() -> void:
	ferry._run += 1
	var run := ferry._run
	world.over = true
	world.hud.visible = false
	world.speech.clear()
	ferry._road = world.way_to(world.hero.position, Fight._point(_rules.beds.hero))
	if not await ferry._until(func() -> bool: return ferry._road.is_empty(), 2.0, run):
		return
	world.hero.facing = Vector2.UP
	_shade(1.0, 1.1)
	if not await ferry._wait(0.3, run):
		return
	world.hero.visible = false
	Sound.play("roll", -14.0)
	if await ferry._wait(1.6, run):
		_wake(run)


# --- 깊은 밤 ---

## 코 고는 소리에 깬 주인공이 천막 앞에 나와 있습니다. 불가에는 엘프만 앉아 있습니다.
func _wake(run: int) -> void:
	_lay_down_arms()
	_sun = 1.0
	_bed = -1.0
	_pitch()
	_burn(0.5)
	_make_night(DEEP, 0.8)
	Sound.loop("fire_loop", FIRE - 5.0, "fire")
	_abed("reed")
	_abed("priest")
	_sit("elf")
	_enter("watch")
	var hero := world.hero
	hero.position = Fight._point(_rules.beds.hero)
	hero.facing = (ferry.folk.reed.position - hero.position).normalized()
	world.over = true
	world.hud.visible = false
	ferry._gaze = hero.position.lerp(ferry.folk.reed.position, 0.5) + Vector2(0, -30)
	world.ending.zoom = 1.15
	world.cut_to(ferry._gaze)
	_shade(0.0, 1.7)
	if not await ferry._wait(1.0, run):
		return
	_snore = 0.0
	if not await ferry._wait(SWELL[1] + 0.5, run) or not await ferry._speak(_rules.watch.wake[0], _rules.watch.wake[1], run):
		return
	_zoom(1.0, 0.8)
	ferry._hand_back("free")


## 숨을 들이쉬면 천막이 부풀고, 드르렁 내쉬면 떨리며 가라앉습니다.
func _breathe(dt: float) -> void:
	var was := _snore
	_snore = fposmod(_snore + dt, SNORE)
	var tent: Prop = _gear[_rules.tents.reed]
	var aside_talk := world.hero.staged != ""      # 엘프의 곁에 앉아 있는 동안에는 멀리서 나직이 들리기만 합니다
	if was == 0.0 or _snore < was:
		Sound.play("snore", -20.0 if aside_talk else -9.0, 0.03)
	if was < SWELL[0] and _snore >= SWELL[0] and not aside_talk:
		world.speech.say(ferry.folk.reed, _rules.watch.snore, 0.0, SWELL[1] - SWELL[0])
	var much := 0.0
	if _snore < SWELL[0]:
		much = 0.055 * sin(_snore / SWELL[0] * PI * 0.5)
	elif _snore < SWELL[1]:
		var x := inverse_lerp(SWELL[0], SWELL[1], _snore)
		much = lerpf(0.055, -0.02, x) + 0.012 * sin(_snore * 38.0) * (1.0 - x)
	else:
		much = -0.02 * (1.0 - smoothstep(SWELL[1], SWELL[1] + 0.6, _snore))
	tent.swell(much)


## 잠들지 않은 엘프의 곁에 앉아 이야기합니다. 끝나면 나란히 앉아 골짜기의 불빛을 보다가 날이 샙니다.
func _confide() -> void:
	ferry._run += 1
	var run := ferry._run
	var elf: Traveler = ferry.folk.elf
	if not await _sit_beside(_rules.sits.elf, run) or not await _talk(_rules.watch.talk, elf, run):
		return
	_face_valley(elf)
	_look(Fight._point(_rules.valley), 5.6, 0.92)
	if not await ferry._wait(6.2, run):
		return
	_shade(1.0, 2.2)
	if await ferry._wait(2.6, run):
		_rise(run)


# --- 아침 ---

## 새소리에 아침이 옵니다. 천막은 벌써 걷혔고, 모닥불 자리에서 가는 연기가 오릅니다.
func _rise(run: int) -> void:
	var hero := world.hero
	var folk := ferry.folk
	_become_day()
	_enter("morning")
	hero.position = Fight._point(_rules.morning.at.hero)
	for id: String in ["reed", "elf", "priest"]:
		folk[id].put(Fight._point(_rules.morning.at[id]))
	_all_look(Vector2(5320, 1490))
	folk.reed.facing = Vector2.DOWN
	hero.facing = (folk.reed.position - hero.position).normalized()
	world.over = true
	world.cinema.stop()
	world.hud.visible = false
	ferry._gaze = Fight._point(_rules.morning.look)
	world.ending.zoom = 1.0
	world.cut_to(ferry._gaze)
	_shade(0.0, 2.4)
	if not await ferry._wait(1.9, run):
		return
	for line: Array in _rules.morning.talk:
		match line[2] if line.size() > 2 else "":
			"stretch":
				folk.reed.motion = "stop"      # 두 팔을 활짝 벌립니다
			"teased":
				folk.reed.motion = ""
				folk.reed.look_at_spot(hero.position)
				for id: String in ["elf", "priest"]:
					folk[id].look_at_spot(folk.reed.position)
			"go":
				_set_out(line)
				return
		if not await ferry._speak(line[0], line[1], run):
			return


## 밤에 놓았던 것을 모두 거두고, 푹 잔 주인공이 다시 무기를 듭니다.
func _become_day() -> void:
	_sun = -1.0
	_bed = -1.0
	_snore = -1.0
	_haze = 1.0
	_strike()
	_hearth(true)
	_shine(DAWN, 0.0, 0.0, 1.0)
	world.vista.aside = 0.0
	_burn(0.0)
	_smoking = true
	_hush(1.0)
	world.play_map_music()
	Sound.loop("morning_birds", BIRDS, "night")
	world.hero.staged = ""
	world.hero.visible = true
	world.hero.hp = Rules.HERO.hp
	if world.hero.held == "":
		world.hero.wield(_arms if world.hero.owned.has(_arms) else world.hero.owned[0])


## 셋이 앞장서 동쪽으로 가고 조작이 돌아옵니다. 리드는 길목에서 기다렸다가 함께 가고, 엘프와 성직자는 동쪽 끝에서 돌아보며 기다립니다.
func _set_out(line := []) -> void:
	var fresh := not line.is_empty()
	if not fresh:      # 셋이 떠난 뒤에 껐다 켰습니다
		_become_day()
		_haze = 0.4
		world.hero.position = Fight._point(_rules.morning.at.hero)
		world.cut_to(world.hero.position)
	for id: String in ["reed", "elf", "priest"]:
		var one: Traveler = ferry.folk[id]
		var at := Fight._point(_rules.morning.road[id])
		var then: Callable = one.wait_up if id == "reed" else _look_back.bind(one)
		if fresh:
			one.motion = ""
			one.walk(at, 262.0, then)
		else:
			one.put(at)
			then.call()
	world.hero.facing = Vector2.RIGHT
	ferry._hand_back("free")
	_enter("gone")
	if fresh:
		world.speech.say(ferry._who(line[0]), line[1], 0.01, Speech.reading(line[1]))


func _look_back(one: Traveler) -> void:
	one.facing = Vector2.LEFT


## 동쪽 끝에서 기다리던 둘은, 주인공이 다가오면 먼저 길을 나섭니다.
func _mind_road() -> void:
	for id: String in ["elf", "priest"]:
		var one: Traveler = ferry.folk[id]
		if one.visible and one.idle() and one.position.x - world.hero.position.x < SEEN_OFF:
			one.tread([Vector2(world.map_size.x + 60.0, one.position.y)], 250.0, one.hide)


# --- 빛과 소리와 물건 ---

## 하늘빛과 모닥불의 빛(0 이면 비추지 않음), 밤이 된 정도, 아침 안개의 정도.
func _shine(sky: Color, lamp: float, night: float, dawn := 0.0) -> void:
	world.sky.color = sky
	_lamp.visible = lamp > 0.0
	_moon.visible = night >= 1.0 and not _gear.is_empty()
	ferry._fire.lamp_power = lamp
	world.vista.night = night
	world.breeze.night = night
	world.breeze.dawn = dawn


## 모닥불의 크기(1 은 솥을 끓일 때, 0 은 꺼짐).
func _burn(size: float) -> void:
	ferry._fire.power = minf(size * 1.4, 1.0)
	ferry._fire.scale = Vector2(ferry._fire_size.x * lerpf(0.42, 1.0, size), ferry._fire_size.y * lerpf(0.5, 1.0, size))


## 화면을 sec 초에 걸쳐 검게 덮거나(1) 걷습니다(0).
func _shade(to: float, sec: float) -> void:
	if _veil:
		_veil.kill()
	if to == 0.0:
		_black.color.a = 1.0
	_veil = create_tween()
	_veil.tween_property(_black, "color:a", to, sec).set_trans(Tween.TRANS_SINE)


## 카메라를 sec 초에 걸쳐 그 자리와 크기로 옮깁니다.
func _look(at: Vector2, sec: float, size := 1.0) -> void:
	if ferry._pan:
		ferry._pan.kill()
	if ferry._gaze == Vector2.INF:
		ferry._gaze = world.view()
	ferry._pan = create_tween()
	ferry._pan.tween_property(ferry, "_gaze", at, sec).set_trans(Tween.TRANS_SINE)
	_zoom(size, sec)


## 표에 적힌 카메라 [x, 화면 y, 크기]로 옮깁니다.
func _view(row: Array, sec: float) -> void:
	_look(Fight._point(row), sec, row[2])


func _zoom(size: float, sec: float) -> void:
	if _close:
		_close.kill()
	_close = create_tween()
	_close.tween_property(world.ending, "zoom", size, sec).set_trans(Tween.TRANS_SINE)


func _hush(sec: float) -> void:
	for lane: String in ["fire", "night"]:
		Sound.stop_loop(sec, lane)


## 천막과 통나무, 주전자를 놓습니다.
func _pitch() -> void:
	if not _gear.is_empty():
		return
	for row: Array in _rules.gear:
		var prop := Prop.new()
		prop.setup(row[0], Vector2(row[1], row[2]), false)
		world.people_layer().add_child(prop)
		world.props.append(prop)
		_gear[row[0]] = prop
	for who: String in _rules.tea.cups:
		_put_cup(who, "cup", _rules.tea.cups[who])
	_put_cup("spilt", "cup_down", _rules.tea.cups.hero)
	_right_cup(true)
	_uncover(false)
	_replan()


func _strike() -> void:
	if _gear.is_empty():
		return
	for prop: Prop in _gear.values():
		world.props.erase(prop)
		prop.queue_free()
	for cup: Prop in _cups.values():
		cup.queue_free()
	_gear.clear()
	_cups.clear()
	_steam.queue_redraw()
	_uncover(true)
	_replan()


## 컵은 작아서 몸을 막지 않고, 길 찾기도 모릅니다.
func _put_cup(who: String, kind: String, at: Array) -> void:
	var cup := Prop.new()
	cup.setup(kind, Fight._point(at), false)
	world.people_layer().add_child(cup)
	_cups[who] = cup


## 모루의 컵을 세우거나(true) 엎지릅니다.
func _right_cup(up: bool) -> void:
	_cups.hero.visible = up
	_cups.spilt.visible = not up


## 천막에 가려지는 맵의 물건을 감추거나 다시 보입니다.
func _uncover(shown: bool) -> void:
	var tent := Fight._point(_rules.gear[0].slice(1))
	for prop: Prop in world.props:
		if _rules.behind.has(prop.kind) and prop.position.distance_to(tent) < 100.0:
			prop.visible = shown


## 모닥불을 몸이 지나가지 못하는 자리로 삼거나 되돌립니다. 낮의 퍼즐에서는 막지 않습니다.
func _hearth(solid: bool) -> void:
	var at := ferry._camp.position
	if solid == world._stands.has(at):
		return
	if solid:
		world._stands.append(at)
	else:
		world._stands.erase(at)
	_replan()


## one 이 모닥불을 돌아 그 자리까지 걷습니다.
func _send(one: Traveler, spot: Array, speed: float, then := Callable()) -> void:
	var to := Fight._point(spot)
	var fire := ferry._camp.position
	var road: Array[Vector2] = [to]
	if not world.open_line(one.position, to) or Geometry2D.get_closest_point_to_segment(fire, one.position, to).distance_to(fire) < 70.0:
		road = world.way_to(one.position, to)
	one.tread(road, speed, then)


## 물건이 바뀌었으니, 몸이 부딪히는 자리와 길 찾기의 칸을 다시 만듭니다.
func _replan() -> void:
	world._patched = false
	world._grid = null


## 꺼진 모닥불에서 오르는 가는 연기.
func _paint_smoke() -> void:
	for i in 26:
		var x := fposmod(_t * 0.12 + i / 26.0, 1.0)
		var at := Vector2(9.0 * sin(_t * 0.8 + x * 8.0) * x + 46.0 * x * x, -10.0 - 230.0 * x)
		_smoke.draw_circle((at * 0.5).round() * 2.0, 3.5 + 12.0 * x, Color(1.0, 0.99, 0.97, 0.34 * sin(PI * minf(x * 1.1 + 0.08, 1.0))))


## 컵마다 오르는 가는 김.
func _paint_steam() -> void:
	for who: String in _cups:
		if who == "spilt" or not _cups[who].visible:
			continue
		for i in 6:
			var x := fposmod(_t * 0.34 + i / 6.0 + _cups[who].position.x * 0.013, 1.0)
			var at: Vector2 = _cups[who].position + Vector2(-2.0 + 3.0 * sin(_t * 1.3 + x * 5.0 + _cups[who].position.y), -14.0 - 26.0 * x)
			_steam.draw_rect(Rect2((at * 0.5).round() * 2.0, Vector2(2, 2)), Color(0.94, 0.97, 1.0, 0.42 * sin(PI * x)))
