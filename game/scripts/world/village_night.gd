extends Stage
## 밤의 대장간(맵 village_night)에만 있는 일입니다: 벽에 한 자루씩 걸리는 되찾은 칼, 리드가 끌러 놓는 열두 번째 칼, 불의 대검으로 붙이는 화덕,
## 대장장이가 짚은 박자를 공격 키로 따라 치는 놀이, 그 망치 소리에 하나씩 깨어나는 마을.
## 대사와 사람의 자리, 박자와 깨어나는 차례는 tools/art/village_night.py 의 표에 있고, 여기에는 표로 적을 수 없는 것만 둡니다. 화덕과 모루는 forge.gd, 벽걸이는 hooks.gd, 박자의 막대는 ui/beat_bar.gd 입니다.
##
## 놀이의 규칙: 첫 망치질은 아무 때나 쳐도 됩니다. 그 뒤의 사이사이를 대장장이가 짚은 사이와 견줍니다. 어긋나면 "급하다." "늦다." 하고 다시 짚어 줄 뿐이고, 두 번 어긋난 박자는 수만 맞으면 됩니다(실패는 없습니다).

const WALL := 2512.0             # 벽 앞에 서는 자리(y). 손이 걸이에 닿습니다
const LATCH := 8                 # 거는 동작(smith/hang)에서 칼이 걸이에 걸리는 장
const HANGS := [1.7, 1.45, 1.2, 0.95, 0.78, 0.66, 0.6, 0.6, 0.66, 0.85, 1.25]      # 한 자루씩 거는 시간. 차츰 빨라지다가 끝에서 다시 느려집니다
const SMITH := Vector2(2762, 2608)      # 모루의 동쪽. 여기서 서쪽을 보고 짚습니다
const HERO := Vector2(2646, 2590)       # 모루의 서쪽. 큰 망치의 머리가 모루에 닿습니다
const PEDAL := Vector2(3044, 2630)      # 풀무의 발판 앞
const BELLOWS := Vector2(2922, 2606)    # 이 밤에는 물레바퀴에 가리지 않게 풀무를 조금 당겨 놓습니다
const YARD := [2700.0, 2546.0, 1.14]    # 망치질하는 셋과 벽이 함께 보이는 화면
const MOUTH := Vector2(2830, 2478)      # 화덕의 아가리
const BLADE := Vector2(26, -78)         # 칼을 든 대장장이(smith/look, 남쪽)의 발에서 잰 칼날

const HIGH := 10                 # 대검을 머리 위로 치켜든 장(hero_great/overhead, 북쪽)
const DOWN := [1, 5, 10]         # 내려치는 장(hero_great/slam, 북쪽): 처음, 화덕에 닿는 장, 끝
const LIFT := 0.62               # 작은 망치를 들었다 내리는 시간. 사이가 이보다 짧으면 그만큼만 듭니다
const TOUCH := 0.07              # 큰 망치가 모루에 닿아 있는 장의 시간
const LEAD_IN := 0.75            # 막대가 놓이고 첫 박자를 짚기까지
const SLACK := [0.42, 0.13, 0.30]       # 봐주는 폭: 사이의 이만큼, 아무리 짧아도 이만큼, 아무리 길어도 이만큼(초)
const LONG := 7.0                # 이만큼 치지 않으면 다시 짚어 줍니다
const DUET := [0.0, 0.46, 1.16]  # 이어지는 망치질의 한 바퀴: 짚는 때, 치는 때, 한 바퀴의 시간
const FAR := 3000.0              # 망치 소리가 온 마을에 들립니다
## 여기서 직접 시키는 몸짓. 일마다 그때 처음 쓰는 것을 적어 두면, 틀이 쓰기 조금 전에 뒤에서 읽어 둡니다(rehearsal.gd).
const SHEETS := {
	"caught": ["smith/run", "smith/walk"], "set_down": ["hero_bare/run"], "hang": ["smith/look", "smith/hang"],
	"empty": ["reed/run", "reed/walk", "reed/unbelt", "reed_bare/idle"], "draw": ["reed_bare/run", "reed_bare/walk"], "hands": ["smith/hands"],
	"apron": ["smith_apron/idle", "smith_apron/forge"], "great": ["hero_great/idle"],
	"light": ["smith_apron/run", "smith_apron/walk", "hero_great/run", "hero_great/overhead", "hero_great/slam"],
	"offer": ["smith_apron/big"], "sledge": ["hero_bare/stagger"], "anvil": ["smith_apron/tap", "hero_bare/hammer"], "beat": ["reed_bare/pedal"],
	"belt": ["reed/unbelt", "reed/write"], "honed": ["smith_apron/give"], "pay": ["hero_bare/offer"],
}

var hooks := Hooks.new()
var forge := Forge.new()
var bar := BeatBar.new()
## 지금 하는 것: "light" 불을 풀기를 기다림, "listen" 대장장이가 짚는 중, "answer" 플레이어의 차례, "duet" 둘이 번갈아 치는 소리가 이어짐. 없으면 "" 입니다.
var mode := ""
## 지금 박자의 치는 때들과, 그 가운데 다음에 칠 번호(시험의 봇이 봅니다).
var beat: Array = []
var next := 0
## 지금까지 친 수와 어긋난 수.
var blows := 0
var slips := 0

var _rules := {}
var _t := 0.0
var _tap_at := -9.0              # 작은 망치가 마지막으로 짚은 때와 다음에 짚을 때
var _tap_next := INF
var _hit_at := -9.0
var _raise := false              # 큰 망치를 다시 치켜드는 중인지
var _armed := false              # 두 사람이 망치를 들고 모루 앞에 서 있는지
var _round := 0.0                # 이어지는 망치질의 시계
var _word := ""                  # 방금 친 것을 두고 대장장이가 할 말
var _lit := false
var _stool: Prop
var _bellows: Prop
var _puffs: Array[Texture2D] = []
var _pressed := false
var _bundle: Prop
var _oil: PointLight2D           # 대장장이가 앉은 자리의 작은 등불
var _spark := Node2D.new()
var _spark_t := -1.0
var _held := Sprite2D.new()      # 손에 든 리드의 칼
var _chimney := CPUParticles2D.new()      # 굴뚝으로 솟는 불티
var _ghosts: Array[Node2D] = []
var _moves: Array[Tween] = []    # 기다리지 않고 저절로 이어지는 움직임들
var _parted := false             # 박자를 주고받다가 멈춤 화면에 다녀왔는지


func setup() -> void:
	_rules = world._data.night
	hooks.setup(world)
	add_child(forge)
	forge.setup(world)
	add_child(bar)
	for prop in world.props:
		if prop.kind == "stool":
			_stool = prop
		elif prop.kind == "bellows":
			_bellows = prop
			prop.position = BELLOWS
			world._patched = false
	for name: String in ["bellows", "bellows_down"]:
		_puffs.append(load("res://assets/props/%s.png" % name))
	_oil = Flame.light(940.0, 0.0, Color("ffb866"))
	_oil.position = Vector2(2436, 2536)
	world.people_layer().add_child(_oil)
	_spark.z_index = 6
	_spark.material = CanvasItemMaterial.new()
	_spark.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_spark.draw.connect(_paint_spark)
	world.people_layer().add_child(_spark)
	_chimney.position = Fight._point(world._data.forge.chimney) + Vector2(0, 6)
	_chimney.z_index = 6
	_chimney.material = _spark.material
	_chimney.emitting = false
	_chimney.one_shot = true
	_chimney.amount = 170
	_chimney.lifetime = 2.6
	_chimney.explosiveness = 0.3
	_chimney.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_chimney.emission_rect_extents = Vector2(24, 4)
	_chimney.direction = Vector2(0.1, -1)
	_chimney.spread = 16.0
	_chimney.initial_velocity_min = 110.0
	_chimney.initial_velocity_max = 430.0
	_chimney.gravity = Vector2(26, -30)
	_chimney.damping_min = 30.0
	_chimney.damping_max = 70.0
	_chimney.scale_amount_min = 3.0
	_chimney.scale_amount_max = 7.0
	_chimney.color_ramp = Gradient.new()
	_chimney.color_ramp.offsets = [0.0, 0.35, 1.0]
	_chimney.color_ramp.colors = [Color("ffe9a0"), Color("ff9a3a"), Color(0.8, 0.2, 0.05, 0.0)]
	world.people_layer().add_child(_chimney)


func enter() -> void:
	var hung := town.did("twelfth")
	var lit := town.did("fire")
	mode = ""
	_armed = false
	_lit = false
	_t = 0.0
	_halt()
	_carry(null, Vector2.ZERO)
	hooks.fill(Hooks.household() + ["reed"] if town.did("hammer") else _swords(11) + ["reed"] if hung else [])
	forge.burn(1.0 if lit else 0.0)
	forge.lay(false)
	bar.clear()
	world.homes.smoke("smithy", 1.0 if lit else 0.0, true)
	world.homes.light("smithy", 1.0)
	_puff(false)
	_stool.visible = hung
	_oil.enabled = not hung
	_oil.energy = 0.58
	_bundle = _drop(_bundle)
	world.hero.burden = not hung
	Sound.loop("brook", -27.0, "brook")
	Sound.loop("night_crickets", -20.0, "crickets")
	if town.did("hammer"):      # 망치 소리에 깨어난 마을
		world.homes.light("*", 1.0)
		for wake: Dictionary in _rules.wake:
			for id: String in wake.get("doors", []):
				world.homes.door(id, true)
	if hung:      # 이어지는 장면이 사람들을 제자리에 놓을 때까지 어둡게 둡니다
		world.ending.dark(1.0)
	if town.did("home"):      # 다 보고 새벽으로 넘어가는 도중에 껐습니다
		_to_dawn()


## 멈춤 화면에 다녀오면 가락을 놓치므로, 어긋난 것으로 치지 않고 처음부터 다시 짚어 줍니다.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_parted = true


func _exit_tree() -> void:
	for lane: String in ["brook", "crickets"]:
		Sound.stop_loop(0.8, lane)


func key(action: String) -> bool:
	match mode:
		"light":
			_lit = _lit or action == "skill_1"
			return true
		"answer":
			if action == "attack":
				_answer()
			return true
		"listen", "duet":
			return true
	return false


func act(what: String, run: int) -> bool:
	match what:
		"caught": return await _caught(run)
		"set_down": return await _set_down(run)
		"hang": return await _hang_all(run)
		"empty": return await _give_up_sword(run)
		"draw": return await _draw_sword(run)
		"wall": return await _look_along(run)
		"hands": return await _own_hands(run)
		"dim": return await _dim(run)
		"apron": return await _apron(run)
		"great": return await _bring_fire(run)
		"light": return await _light(run)
		"offer": return await _offer(run)
		"sledge": return await _sledge(run)
		"anvil": return await _to_anvil(run)
		"melt": return await _melt_down(run)
		"beat": return await _play(run)
		"back": return await _back(run)
		"return": return await _return_sword(run)
		"belt": return await _belt(run)
		"strike": return await _strike_out(run)
		"honed": return await _honed(run)
		"pay": return await _pay(run)
		"leave": return await _leave(run)
	return true


func step(dt: float) -> void:
	_t += dt
	if mode == "duet":
		_round += dt
		if _round >= DUET[2]:
			_round -= DUET[2]
			_tap()
			_tap_next = _t + DUET[2]
		if _hit_at < _t - DUET[2] * 0.7 and _round >= DUET[1] and _round < DUET[1] + 0.2:
			_strike(false)
	if _armed:
		_pose_smith()
		_pose_hero()
	_mind_pedal()
	if _spark_t >= 0.0:
		_spark_t += dt
		if _spark_t > 0.6:
			_spark_t = -1.0
		_spark.queue_redraw()


# --- 열두 번째 칼 ---

## 망치를 닦다가 인기척에 멈추고, 천을 치우며 일어나 등을 돌립니다.
func _caught(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	smith.hold = smith.figure.shown[2]
	if not await town.wait(0.7, run, true):
		return false
	Sound.play("cloth_wipe", -6.0)
	_fade(smith, 0.24)
	_stool.visible = true
	_stand(smith, Vector2(2462, 2652), Vector2.RIGHT)
	if not await town.wait(0.3, run, true):
		return false
	town.send("smith", Vector2(2540, 2618), Vector2.UP, 130.0)
	return await town.until(town.arrived, 2.0, run)


## 쨍그랑.
func _set_down(run: int) -> bool:
	var hero := world.hero
	town.send("hero", Vector2(2470, 2716), Vector2.RIGHT, 150.0)
	if not await town.until(town.arrived, 3.0, run) or not await town.wait(0.25, run, true):
		return false
	hero.burden = false
	_bundle = _drop(_bundle)
	_bundle = Prop.new()
	_bundle.setup("swords_bundle", Vector2(2566, 2708), false)
	world.people_layer().add_child(_bundle)
	world.dust(_bundle.position + Vector2(20, 0), 8)
	world.shake(5.0)
	Sound.play("swords_down", 1.0, 0.0)
	if not await town.wait(0.9, run, true):
		return false
	hero.facing = Vector2(0.4, -1).normalized()
	return true


## 한 자루를 들어 손잡이의 표시를 엄지로 문지르고, 벽에 겁니다. 또 한 자루, 또 한 자루. 열한 자루가 걸리는 밤을 사이사이 겹쳐 넘깁니다.
func _hang_all(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	var reed: Traveler = town.folk.reed
	town.send("smith", Vector2(2600, 2676), Vector2.DOWN, 110.0)
	town.look(Vector2(2600, 2596), 1.4, 1.75)
	if not await town.until(town.arrived, 2.5, run) or not await town.wait(0.5, run, true):
		return false
	world.play_tune(_rules.tunes.hang, 2.5)
	Sound.play("sword_hang", -13.0)
	smith.motion = "look"
	if not await town.wait(1.0, run, true):
		return false
	_glint(smith.position + BLADE)
	if not await town.wait(1.5, run, true):
		return false
	town.look(Vector2(2505, 2434), 1.5, 1.42)
	for i in HANGS.size():
		_fade(smith, 0.4)
		_stand(smith, Vector2(hooks.spot(i).x, WALL), Vector2.UP)
		_appear(smith, 0.3)
		smith.motion = "hang"
		if i == 0:      # 카메라가 벽에 닿을 때까지 기다립니다
			_bundle = _drop(_bundle)
			_fade(reed, 0.4)
			_stand(reed, Vector2(2812, 2700), Vector2(-1, -0.8))
			_appear(reed, 0.3)
			smith.hold = 1
			if not await town.wait(1.1, run, true):
				return false
		if not await _latch(smith, i, "sword", HANGS[i], run):
			return false
	return true      # 마지막 것이 걸리는 순간 대사가 이어집니다


## 칼을 거는 동작. 손이 걸이에 닿는 장에서 걸리고, 다 내리기 전에 돌아옵니다.
func _latch(who: Traveler, i: int, what: String, sec: float, run: int) -> bool:
	var t := 0.0
	var hung := false
	while t < sec:
		who.hold = mini(1 + int(t / (sec * 0.62) * LATCH), 13)
		if who.hold >= LATCH and not hung:
			hung = true
			hooks.hang(i, what)
		if not await town._frame(run):
			return false
		t += town._tick()
	return true


## 빈 걸이 하나. 리드가 제 허리를 내려다보고, 한참 뒤에 칼을 끌러 마지막 걸이에 겁니다.
func _give_up_sword(run: int) -> bool:
	var reed: Traveler = town.folk.reed
	var smith: Traveler = town.folk.smith
	world.dialog.close()
	smith.motion = "hang"
	_ease_down(smith)
	town.look(hooks.spot(11) + Vector2(-16, 8), 1.5, 2.1)      # 앞에 선 두 사람의 머리끝이 화면 아래에 걸리지 않는 높이
	if not await town.wait(2.6, run, true):
		return false
	_stand(smith, Vector2(2574, 2606), Vector2(1, -0.5))
	_stand(reed, Vector2(2806, 2652), Vector2.LEFT)
	town.look(reed.position + Vector2(-20, -90), 1.3, 1.95)
	if not await town.wait(1.7, run, true):
		return false
	reed.facing = Vector2(-1, 1).normalized()      # 제 허리의 칼 쪽
	if not await town.wait(1.5, run, true):
		return false
	town.send("reed", Vector2(hooks.spot(11).x + 30.0, 2508), Vector2.UP, 92.0)
	town.look(Vector2(2694, 2430), 1.9, 1.95)
	if not await town.until(town.arrived, 4.0, run) or not await town.wait(0.5, run, true):
		return false
	reed.motion = "unbelt"
	Sound.play("cloth_wipe", -10.0)
	if not await _frames(reed, 0, 16, 2.1, run):
		return false
	_fade(reed, 0.3)
	reed.dress("reed_bare")
	reed.motion = ""
	reed.hold = -1
	hooks.hang(11, "reed")
	if not await town.wait(1.1, run, true):
		return false
	town.look(Vector2(2640, 2500), 1.2, 1.45)
	return await town.wait(0.6, run, true)


## 대장장이가 그 칼을 내려 뽑아 봅니다. 날이 등불에 반짝입니다.
func _draw_sword(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	var at := Vector2(hooks.spot(11).x, WALL)
	town.send("reed", Vector2(2812, 2588), Vector2(-1, -0.3), 110.0)
	town.send("smith", Vector2(2660, 2530), Vector2.UP, 110.0)
	if not await town.until(town.arrived, 4.0, run):
		return false
	_stand(smith, at, Vector2.UP)
	smith.motion = "hang"
	smith.hold = 12
	if not await _frames(smith, 12, LATCH, 0.4, run):
		return false
	hooks.take(11)
	Sound.play("sword_hang", -8.0)
	town.look(at + Vector2(-4, -92), 1.2, 2.1)
	_fade(smith, 0.35)
	_stand(smith, at + Vector2(0, 8), Vector2.DOWN)
	smith.motion = "look"
	if not await town.wait(1.1, run, true):
		return false
	Sound.play("sword_hang", -16.0, 0.0)
	_glint(smith.position + BLADE)
	return await town.wait(1.5, run, true)


## 도로 걸고, 벽의 열한 자루를 봅니다.
func _look_along(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	world.dialog.close()
	_fade(smith, 0.35)
	_stand(smith, Vector2(hooks.spot(11).x, WALL), Vector2.UP)
	smith.motion = "hang"
	if not await _latch(smith, 11, "reed", 1.1, run):
		return false
	_ease_down(smith)
	town.look(Vector2(2560, 2440), 1.1, 1.5)
	if not await town.wait(1.0, run, true):
		return false
	town.send("smith", Vector2(2634, 2520), Vector2.UP, 90.0)
	for i in range(10, -1, -1):
		hooks.glint(i)
		if not await town.wait(0.13, run, true):
			return false
	town.send("hero", Vector2(2616, 2690), Vector2(0.2, -1), 130.0)
	town.look(Vector2(2624, 2505), 1.6, 1.42)
	return await town.wait(1.3, run, true)


## 그렇게 말하고는, 제 손을 한참 내려다봅니다. 개울 소리만 납니다.
func _own_hands(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	world.dialog.close()
	Sound.stop_music(1.6)
	Sound.stop_loop(1.4, "crickets")
	Sound.level("brook", -21.0)
	smith.facing = Vector2(-1, 1).normalized()
	smith.motion = "hands"
	smith.hold = -1
	town.look(smith.position + Vector2(-8, -78), 3.6, 2.3)
	return await town.wait(4.4, run, true)


# --- 불 ---

## 어두워집니다. 대장장이의 옷과 자리가 바뀌는 것(다음 장면)은 보이지 않습니다.
func _dim(run: int) -> bool:
	world.dialog.close()
	world.ending.dark(1.0, 0.6)
	return await town.wait(0.75, run, true)


## 밝아지면, 앞치마를 두른 대장장이가 식은 화덕 앞에 서 있습니다. 이어 할 때도 여기서 시작합니다.
func _apron(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	var reed: Traveler = town.folk.reed
	world.ending.dark(1.0)
	Sound.play("cloth_wipe", -3.0)
	town._pose = ""
	world.hero.staged = ""
	world.hero.burden = false
	_stool.visible = true
	_oil.enabled = false
	reed.dress("reed_bare")
	smith.dress("smith_apron")
	_stand(smith, Vector2(2830, 2556), Vector2.UP)
	_stand(reed, Vector2(2606, 2704), Vector2(1, -0.7))
	world.hero.position = Vector2(2716, 2676)
	world.hero.facing = Vector2(1, -0.8).normalized()
	world.daylight.turn("deep")
	Sound.loop("brook", -27.0, "brook")
	Sound.loop("night_crickets", -22.0, "crickets")
	town.look(Vector2(2816, 2500), 0.0, 1.62)
	if not await town.wait(0.75, run, true):
		return false
	Sound.play("cloth_wipe", -8.0)
	world.ending.dark(0.0, 0.8)
	if not await town.wait(1.2, run, true):
		return false
	smith.motion = "forge"      # 집게로 재를 헤쳐 봅니다
	Sound.play("carve", -14.0)
	return await _frames(smith, 0, 8, 1.3, run)


## 주인공이 불의 대검을 듭니다. 아직 벌겋게 달아 있습니다.
func _bring_fire(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	var hero := world.hero
	world.dialog.close()
	hero.wield("great")
	hero.warm(1.0)
	town.look(Vector2(2790, 2560), 1.2, 1.4)
	if not await town.wait(0.9, run, true):
		return false
	smith.motion = ""
	smith.hold = -1
	town._turned["smith"] = true
	smith.facing = Vector2(-1, 1).normalized()
	return await town.wait(0.6, run, true)


## 화덕 앞에 서서, 플레이어가 직접 불을 풉니다. 치켜든 대검을 화덕에 내려치면 불이 쏟아져 들어가 화악 타오릅니다.
func _light(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	var hero := world.hero
	world.dialog.close()
	smith.motion = ""
	var aside: Array[Vector2] = [Vector2(2816, 2618), Vector2(2940, 2658)]      # 풀무를 돌아 그 앞으로 비켜섭니다
	smith.tread(aside, 130.0, func() -> void: smith.facing = Vector2(-1, -0.4).normalized())
	town.send("hero", Vector2(2770, 2676), Vector2.UP, 110.0)
	town.look(Vector2(2822, 2520), 1.4, 1.5)
	if not await town.until(func() -> bool: return town.arrived() and smith.idle(), 3.0, run):
		return false
	_lit = false
	mode = "light"
	world.coach.ask("release")
	while not _lit:
		if not await town._frame(run):
			world.coach.ask("")
			return false
	mode = ""
	world.coach.ask("")
	world.coach.did("release")
	world.hud.pressed("skill_1")
	# 머리 위로 치켜들면 대검이 활활 타오르고
	hero.facing = Vector2.UP
	hero.staged = "overhead"
	hero.staged_frame = HIGH
	hero.pose_fire(1)
	Sound.play("swing_heavy", -4.0)
	Sound.play("fire_rush", -2.0)
	for i in 18:
		world.ember(hero.position + Vector2(randf_range(-40, 40), -170.0), Vector2(randf_range(-60, 60), randf_range(-160, -40)))
	if not await town.wait(0.75, run, true):
		return false
	# 내려치는 순간 불이 화덕으로 쏟아집니다
	hero.staged = "slam"
	Sound.play("great_slam", 0.0, 0.0)
	for frame in range(DOWN[0], DOWN[2]):
		hero.staged_frame = frame
		if frame == DOWN[1]:
			_roar()
		if not await town.wait(0.055, run, true):
			return false
	hero.pose_fire(-1)
	hero.heat = 0.0
	if not await town.wait(1.1, run, true):
		return false
	# 굴뚝으로 불티와 연기가 오릅니다
	world.play_tune(_rules.tunes.fire, 1.2)
	town.look(Vector2(2880, 1900), 1.5, 1.1)
	_chimney.emitting = true
	if not await town.wait(2.9, run, true):
		return false
	hero.staged = ""
	hero.pose_fire(0)
	town.look(Vector2(2852, 2560), 1.5, 1.42)
	return await town.wait(1.5, run, true)


## 화악.
func _roar() -> void:
	Sound.play("fire_burst", 0.0, 0.0)
	Sound.play("forge_roar", 2.0, 0.0)
	world.shake(13.0)
	_chimney.emitting = false
	forge.burn(2.6, 0.12)
	_later(self).tween_callback(forge.burn.bind(1.0, 2.6)).set_delay(0.5)
	world.homes.smoke("smithy", 1.0)
	for i in 44:
		world.ember(MOUTH + Vector2(randf_range(-46, 46), randf_range(-26, 20)), Vector2(randf_range(-260, 260), randf_range(-420, -60)))
	world.sparks(MOUTH + Vector2(0, 30), Vector2.DOWN, 26, 1.3)


# --- 망치 ---

## 대검을 넣은 주인공에게 대장장이가 큰 망치를 내밉니다.
func _offer(run: int) -> bool:
	var hero := world.hero
	var smith: Traveler = town.folk.smith
	world.dialog.close()
	_fade(hero, 0.3)
	hero.go_bare()
	hero.facing = Vector2.RIGHT
	_appear(hero, 0.3)
	Sound.play("cloth_wipe", -9.0)
	town.send("smith", Vector2(2912, 2666), Vector2.LEFT, 90.0)
	if not await town.until(town.arrived, 2.0, run):
		return false
	smith.motion = "big"
	return await town.wait(0.9, run, true)


## 큰 망치를 두 손으로 받다가 휘청합니다. 말은 그동안 나옵니다.
func _sledge(run: int) -> bool:
	var hero := world.hero
	town.folk.smith.motion = ""
	hero.staged = "stagger"
	hero.staged_frame = 0
	var bend := _later(hero)
	bend.tween_method(func(frame: float) -> void: hero.staged_frame = int(frame), 0.0, 7.0, 0.7)
	bend.tween_callback(func() -> void:
		Sound.play("hit_heavy", -9.0)
		world.shake(5.0)
		world.dust(hero.position + Vector2(40, 0), 6))
	bend.tween_method(func(frame: float) -> void: hero.staged_frame = int(frame), 7.0, 16.0, 1.3)
	return await town.wait(0.25, run, true)


## 두 사람이 망치를 들고 모루의 양쪽에 섭니다.
func _to_anvil(run: int) -> bool:
	world.dialog.close()
	town.send("reed", Vector2(2934, 2680), Vector2(-1, -0.4), 130.0)
	town.look(Vector2(2716, 2546), 1.3, 1.32)
	_line_up()
	return await town.wait(1.4, run, true)


## 첫 칼들을 벽에서 내려 불에 넣습니다. 그동안 리드는 풀무로 갑니다.
func _melt_down(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	world.dialog.close()
	_armed = false
	town.send("reed", PEDAL, Vector2.LEFT, 150.0)
	town.look(Vector2(2740, 2500), 1.6, 1.3)
	_take_down(0)
	_fade(smith, 0.35)
	_stand(smith, Vector2(2830, 2556), Vector2.UP)
	_appear(smith, 0.35)
	smith.motion = "forge"
	if not await _frames(smith, 0, 8, 1.0, run):
		return false
	forge.burn(1.5, 0.3)
	Sound.play("forge_roar", -8.0)
	for i in 14:
		world.ember(MOUTH + Vector2(randf_range(-40, 40), 0), Vector2(randf_range(-120, 120), randf_range(-240, -60)))
	if not await town.wait(0.9, run, true):
		return false
	forge.burn(1.0, 1.2)
	return true


## 이번 박자에 녹일 칼들을 벽에서 내립니다.
func _take_down(turn: int) -> void:
	for i in _part(turn):
		if hooks.things()[i] == "sword":
			hooks.take(i)
			Sound.play("sword_hang", -14.0, 0.08)


## turn 번째 박자가 차지하는 걸이들.
static func _part(turn: int) -> Array:
	var from := 0
	for i in turn:
		from += Hooks.ROUNDS[i].size()
	return range(from, from + Hooks.ROUNDS[turn].size())


static func _swords(many: int) -> Array:
	var out: Array = []
	out.resize(many)
	out.fill("sword")
	return out


# --- 박자 ---

## 다섯 번 주고받습니다. 한 번 끝날 때마다 마을이 조금씩 깨어나고, 벽의 칼이 살림살이로 바뀝니다.
func _play(run: int) -> bool:
	_line_up()
	_to_bellows()
	town.look(Vector2(YARD[0], YARD[1]), 0.0 if world.ending.covered() else 1.0, YARD[2])      # 이어 할 때는 어두운 동안에 옮겨 놓습니다
	world.ending.dark(0.0, 0.6)
	if not await town.wait(1.0, run, true):
		return false
	for turn in _rules.beats.size():
		_take_down(turn)
		forge.lay(true)
		forge.burn(1.35, 0.4)
		beat = _rules.beats[turn]
		bar.lay(beat)
		var missed := 0
		while true:
			_parted = false
			if not await _listen(run):
				return false
			var word := await _wait_answer(turn == 0 and missed == 0, missed, run)
			if word == "gone":
				return false
			if word == "":
				break
			if word != "again":
				missed += 1
				slips += 1
				town.say("smith", word)
				if not await town.wait(0.85, run, true):
					return false
			bar.wipe()
		if not await _finish_turn(turn, run):
			return false
	return true


## 두 사람을 모루의 양쪽에 세우고 망치를 들립니다. 이어 할 때도 여기서 시작합니다.
func _line_up() -> void:
	var smith: Traveler = town.folk.smith
	var hero := world.hero
	_halt()
	smith.dress("smith_apron")
	if smith.position.distance_to(SMITH) > 4.0 or smith.motion != "tap":
		_fade(smith, 0.35)
		_stand(smith, SMITH, Vector2.LEFT)
		_appear(smith, 0.35)
	if hero.position.distance_to(HERO) > 4.0:
		_fade(hero, 0.35)
		hero.go_bare()
		hero.position = HERO
		_appear(hero, 0.35)
	hero.facing = Vector2.RIGHT
	town._pose = ""
	_armed = true
	_raise = false
	_tap_next = INF
	_pose_smith()
	_pose_hero()


## 리드를 풀무에 세웁니다.
func _to_bellows() -> void:
	var reed: Traveler = town.folk.reed
	reed.dress("reed_bare")
	if reed.position.distance_to(PEDAL) > 4.0:
		_stand(reed, PEDAL, Vector2.LEFT)
	reed.facing = Vector2.LEFT
	reed.motion = "pedal"


## 대장장이가 작은 망치로 짚습니다.
func _listen(run: int) -> bool:
	mode = "listen"
	next = 0
	_raise = false
	var from := _t + LEAD_IN
	_tap_next = from
	for i in beat.size():
		while _t < from + beat[i]:
			if not await town._frame(run):
				return false
			if _parted:
				return true
		_tap()
		bar.tap(i)
		_tap_next = from + beat[i + 1] if i + 1 < beat.size() else INF
	return await town.wait(0.3, run, true)


## 플레이어가 따라 치기를 기다립니다. 맞았으면 "", 어긋났으면 대장장이가 할 말, 멈춤 화면에 다녀와 다시 짚어 줄 것이면 "again" 입니다.
func _wait_answer(first: bool, missed: int, run: int) -> String:
	if _parted:
		return "again"
	mode = "answer"
	next = 0
	_word = ""
	_raise = true
	_loose = missed >= 2
	bar.turn()
	if first:
		world.coach.ask("beat")
		bar.lift = true
	var from := _t
	while next < beat.size() and _word == "" and not _parted:
		if not await town._frame(run):
			world.coach.ask("")
			return "gone"
		if next > 0 and first:
			world.coach.ask("")
			bar.lift = false
		if next < beat.size() and _t - maxf(_hit_at, from) > (LONG if next == 0 or _loose else _gap() + _slack(_gap()) + 0.06):      # 오지 않는 망치를 끝없이 기다리지 않습니다
			_word = _rules.words.late
	world.coach.ask("")
	bar.lift = false
	mode = "listen"
	_raise = false
	return "again" if _parted and next < beat.size() else _word


var _loose := false              # 이 박자는 수만 맞으면 됩니다


## 플레이어가 한 번 내리쳤습니다.
func _answer() -> void:
	if next >= beat.size() or _word != "":
		return
	if next > 0 and not _loose and _t - _hit_at < _gap() - _slack(_gap()):
		_word = _rules.words.early
	_strike(next == beat.size() - 1)
	if _word == "":
		bar.hit(next)
		next += 1


## 바로 앞에 친 것과 다음에 칠 것의 사이.
func _gap() -> float:
	return beat[next] - beat[next - 1]


static func _slack(gap: float) -> float:
	return clampf(gap * SLACK[0], SLACK[1], SLACK[2])


## 한 박자가 끝났습니다. 망치 소리는 그대로 이어지고, 카메라가 마을에 다녀온 뒤, 벽에 살림살이가 걸립니다.
func _finish_turn(turn: int, run: int) -> bool:
	var wake: Dictionary = _rules.wake[turn]
	if wake.has("nod"):
		town.say("smith", wake.nod)
	if not await town.wait(0.55, run, true):
		return false
	bar.clear()
	mode = "duet"
	_round = 0.0
	_raise = true
	_tap()
	_tap_next = _t + DUET[2]
	if not await town.wait(0.9, run, true) or not await _wake(wake, run):
		return false
	mode = "listen"
	_raise = false
	_tap_next = INF
	town.look(Vector2(YARD[0], YARD[1]), 1.3, YARD[2])
	if not await town.wait(1.15, run, true):
		return false
	# 식힌 것을 벽에 겁니다
	forge.lay(false)
	Sound.play("quench", -5.0)
	_steam()
	if not await town.wait(0.55, run, true):
		return false
	var part := _part(turn)
	for k in part.size():
		hooks.hang(part[k], Hooks.ROUNDS[turn][k])
		if not await town.wait(0.3, run, true):
			return false
	if wake.has("talk"):
		if not await town.tell(wake.talk, run):
			return false
	return await town.wait(0.45, run, true)


## 망치 소리에 깨어나는 마을. 그 집의 창에 불이 켜지고, 안에서 말소리가 납니다.
func _wake(wake: Dictionary, run: int) -> bool:
	for id: String in wake.get("doors", []):
		world.homes.door(id, true)
	for view: Array in wake.get("views", []):
		town.look(Fight._point(view), view[3], view[2])
		if not await town.wait(view[3] * 0.8, run, true):
			return false
		if view.size() > 4 and not await _light_up(view[4], run):
			return false
	for id: String in wake.get("out", {}):      # 문밖에 나와 어둠 속에 서서 말없이 듣습니다
		var one: Traveler = town.folk[id]
		var at: Array = wake.out[id]
		_stand(one, Fight._point(at), Vector2(at[2], at[3]))
		one.visible = true
		_appear(one, 0.6)
	for view: Array in wake.get("walk", []):
		town.look(Fight._point(view), view[3], view[2])
		if not await town.wait(view[3], run, true):
			return false
	if wake.has("quiet"):      # 곡도 잦아들고, 망치 소리만 온 마을에 울립니다
		Sound.soften(-40.0)
		if not await town.wait(wake.quiet, run, true):
			return false
		Sound.soften(0.0)
	for line: Array in wake.get("say", []):
		var one: Traveler = town.folk[line[0]]
		one.put(Vector2(line[2], line[3] + one.head))
		town.say(line[0], line[1])
		if not await town.wait(line[4], run, true):
			return false
	return true


## 창에 불이 하나씩 켜집니다. 이름이 "*" 이면 대장간에서 가까운 집부터 온 마을입니다.
func _light_up(names: Array, run: int) -> bool:
	if names == ["*"]:
		names = _rules.homes
	for id: String in names:
		world.homes.light(id, 1.0, 0.35)
		if not await town.wait(0.16 if names.size() > 2 else 0.5, run, true):
			return false
	return true


func _steam() -> void:
	for i in 10:
		world.dust(Vector2(2560 + randf_range(-20, 20), 2520 + randf_range(-10, 10)), 2)


## 작은 망치가 닿았습니다. 딱.
func _tap() -> void:
	_tap_at = _t
	forge.strike(0.35)
	Sound.play("anvil_tap", _loud(-2.0), 0.0)


## 큰 망치가 닿았습니다. 쾅.
func _strike(big: bool) -> void:
	_hit_at = _t
	blows += 1
	forge.strike(2.0 if big else 1.3)
	hooks.stir(3.0 if big else 2.0)
	Sound.play("anvil_hit_big" if big else "anvil_hit", _loud(1.0 if big else 0.0), 0.02)
	if world.eye().distance_to(HERO) < 700.0:
		world.shake(10.0 if big else 6.0)
		if big:
			world._stop = maxf(world._stop, 0.07)


func _loud(db: float) -> float:
	return db - 17.0 * smoothstep(300.0, FAR, world.eye().distance_to(HERO))


## 짚기 전에 들었다가, 짚는 순간에 가장 낮습니다. 사이가 짧으면 조금만 듭니다.
func _pose_smith() -> void:
	var smith: Traveler = town.folk.smith
	var high := 0.0
	var falling := false
	var left := _tap_next - _t
	var span := minf(_tap_next - _tap_at, LIFT)
	if left < span and span > 0.0:
		var part := 1.0 - left / span
		high = sin(PI * part) * clampf(span / 0.5, 0.4, 1.0)
		falling = part > 0.5
	smith.motion = "tap"
	smith.hold = 8 - roundi(high * 4.0) if falling else roundi(high * 4.0)


## 치는 순간 바로 모루에 닿고(누른 때가 곧 소리), 다시 머리 위로 치켜듭니다.
func _pose_hero() -> void:
	var hero := world.hero
	var since := _t - _hit_at
	hero.staged = "hammer"
	if since < TOUCH * 2.6:
		hero.staged_frame = 6 + mini(int(since / TOUCH), 2)
	elif _raise:
		hero.staged_frame = mini(1 + int((since - TOUCH * 2.6) / 0.05), 4)
	else:
		hero.staged_frame = mini(9 + int((since - TOUCH * 2.6) / 0.12), 10)


## 리드가 발판을 밟는 장에 맞춰 풀무가 눌리고, 화덕이 숨을 쉽니다.
func _mind_pedal() -> void:
	var reed: Traveler = town.folk.reed
	var down: bool = reed.motion == "pedal" and reed.figure.shown[0] == "pedal" and reed.figure.shown[2] >= 5
	if down == _pressed:
		return
	_puff(down)
	if down:
		forge.burn(1.5, 0.12)
		_later(self).tween_callback(forge.burn.bind(1.1, 0.6)).set_delay(0.14)
		if world.eye().distance_to(BELLOWS) < 800.0:
			Sound.play("bellows", -15.0)


func _puff(down: bool) -> void:
	_pressed = down
	_bellows.wear_picture(_puffs[int(down)])


# --- 끝 ---

## 망치를 내려놓습니다. 벽에는 살림살이 열하나와 리드의 칼이 걸려 있습니다.
func _back(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	var reed: Traveler = town.folk.reed
	var hero := world.hero
	_line_up()
	_to_bellows()
	_armed = false
	mode = ""
	reed.motion = ""
	reed.hold = -1
	smith.motion = ""
	smith.hold = -1
	hero.staged = ""
	forge.lay(false)
	forge.burn(0.9, 1.5)
	Sound.soften(-5.0)
	town.look(Vector2(2660, 2520), 0.0 if world.ending.covered() else 1.2, 1.24)
	world.ending.dark(0.0, 0.8)
	for i in range(0, 11):
		hooks.glint(i)
		if not await town.wait(0.07, run, true):
			return false
	town.send("reed", Vector2(2824, 2668), Vector2(-1, -0.6), 130.0)
	return await town.until(town.arrived, 4.0, run)


## 마지막 걸이의 칼을 내려 리드에게 내밉니다.
func _return_sword(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	var reed: Traveler = town.folk.reed
	world.dialog.close()
	town.send("smith", Vector2(hooks.spot(11).x + 6.0, 2526), Vector2.UP, 110.0)
	if not await town.until(town.arrived, 3.0, run) or not await town.wait(0.35, run, true):
		return false
	hooks.take(11)
	Sound.play("sword_hang", -5.0)
	smith.facing = Vector2(1, 0.6).normalized()
	_carry(smith, Vector2(34, -96))
	if not await town.wait(0.4, run, true):
		return false
	town.send("smith", Vector2(2752, 2566), Vector2(1, 0.8), 90.0)
	reed.facing = Vector2(-1, -0.8).normalized()
	town.look(Vector2(2790, 2540), 1.2, 1.6)
	return await town.until(town.arrived, 3.0, run)


## 손에 든 리드의 칼. "" 이면 놓습니다.
func _carry(who: Traveler, at: Vector2) -> void:
	if _held.get_parent():
		_held.get_parent().remove_child(_held)
	if who == null:
		return
	_held.texture = hooks.picture("reed")
	_held.position = at
	who.add_child(_held)


## 리드가 칼을 받아 허리에 차고, 장부를 꺼냅니다.
func _belt(run: int) -> bool:
	var reed: Traveler = town.folk.reed
	world.dialog.close()
	_carry(null, Vector2.ZERO)
	Sound.play("sword_hang", -10.0)
	reed.dress("reed")
	reed.facing = Vector2.UP
	reed.motion = "unbelt"
	if not await _frames(reed, 16, 0, 1.5, run):
		return false
	Sound.play("cloth_wipe", -12.0)
	reed.hold = -1
	reed.motion = ""
	if not await town.wait(0.5, run, true):
		return false
	reed.facing = Vector2(-1, 1).normalized()
	reed.motion = "write"
	return await town.wait(1.1, run, true)


func _strike_out(run: int) -> bool:
	if not await town.wait(0.35, run, true):
		return false
	await town.ledger.strike()
	return await town.wait(1.0, run, true)


## 갈아 놓은 주인공의 칼을 건넵니다.
func _honed(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	world.dialog.close()
	town.folk.reed.motion = ""
	town.look(Vector2(2690, 2546), 1.1, 1.5)
	town.send("hero", Vector2(2610, 2640), Vector2.RIGHT, 130.0)
	town.send("smith", Vector2(2740, 2590), Vector2.LEFT, 110.0)
	if not await town.until(town.arrived, 3.0, run):
		return false
	smith.motion = "give"
	Sound.play("sword_hang", -4.0)
	if not await town.wait(0.6, run, true):
		return false
	_glint(smith.position + Vector2(-62, -84))
	return await town.wait(0.6, run, true)


## 금화 하나를 내고 나무 숟가락을 받습니다. 빈손이면 리드가 냅니다.
func _pay(run: int) -> bool:
	var bag := world.hero.bag
	world.dialog.close()
	town.folk.smith.motion = ""
	town._pose = "offer"      # 돌려받은 칼을 두 손으로 들어 봅니다
	town._posed = 0.0
	if bag.gold == 0:
		if not await town.tell([_rules.words.broke], run):
			return false
	else:
		bag.earn(-1)
		world.hud.notice("icon_gold", "금화 -1")
	Sound.play("coins", -5.0)
	if bag.count("spoon") == 0:
		bag.add("spoon")
	world.hud.toast("spoon", 1)
	return await town.wait(0.9, run, true)


## 어두워집니다. 망치 소리는 새벽까지 이어집니다.
func _leave(run: int) -> bool:
	world.dialog.close()
	Sound.stop_music(3.0)
	world.ending.dark(1.0, 2.0)
	mode = "duet"
	_round = 0.0
	if not await town.wait(4.4, run, true):
		return false
	town.mark("home")
	_to_dawn()
	return false


func _to_dawn() -> void:
	world.passage.carry("inn_morning", Rules.HERO.hp)


# --- 도구 ---

## 기다리지 않고 저절로 이어질 움직임을 만듭니다. 맵을 처음부터 다시 하거나 망치를 들고 서면 거기서 그칩니다.
func _later(one: Node) -> Tween:
	_moves = _moves.filter(func(move: Tween) -> bool: return move.is_valid())
	_moves.append(one.create_tween())
	return _moves[-1]


func _halt() -> void:
	for move in _moves:
		move.kill()
	_moves.clear()


## 그 자리에 바로 세웁니다.
func _stand(one: Traveler, at: Vector2, way: Vector2) -> void:
	one.halt()
	one.put(at)
	one.facing = way.normalized()
	one.motion = ""
	one.hold = -1
	town._turned[one.id] = true


## 지금 모습을 그 자리에 남겨 sec 초에 걸쳐 흐려지게 합니다. 자리나 옷이 바뀌는 순간이 툭 끊기지 않습니다. 어두운 동안에 바꾸는 것은 보이지 않으므로 그냥 바꿉니다.
func _fade(one: Node2D, sec: float) -> void:
	if world.ending.covered():
		return
	var ghost := Node2D.new()
	var figure := Figure.new()
	ghost.position = one.position
	ghost.add_child(figure)
	world.people_layer().add_child(ghost)
	figure.setup(one.figure.who, true)
	figure.show_frame(one.figure.shown[0], one.figure.shown[2], one.facing)
	_ghosts.append(ghost)
	var out := ghost.create_tween()
	out.tween_property(ghost, "modulate:a", 0.0, sec)
	out.tween_callback(func() -> void:
		_ghosts.erase(ghost)
		ghost.queue_free())


func _appear(one: Node2D, sec: float) -> void:
	if world.ending.covered():
		return
	one.modulate.a = 0.0
	one.create_tween().tween_property(one, "modulate:a", 1.0, sec)


## 거는 동작의 남은 장을 마저 넘기고 섭니다. 기다리지 않습니다.
func _ease_down(one: Traveler) -> void:
	var down := _later(one)
	down.tween_property(one, "hold", 16, 0.7)
	down.tween_callback(func() -> void:
		if one.motion == "hang":
			one.motion = ""
			one.hold = -1)


## 지금 동작의 from 장에서 to 장까지 sec 초에 걸쳐 넘깁니다.
func _frames(one: Traveler, from: int, to: int, sec: float, run: int) -> bool:
	var t := 0.0
	while t < sec:
		one.hold = roundi(lerpf(from, to, t / sec))
		if not await town._frame(run):
			return false
		t += town._tick()
	one.hold = to
	return true


func _drop(prop: Prop) -> Prop:
	if prop:
		prop.queue_free()
	return null


func _glint(at: Vector2) -> void:
	_spark.position = at.round()
	_spark_t = 0.0


## 칼날의 반짝임. 2px 칸으로 그립니다.
func _paint_spark() -> void:
	if _spark_t < 0.0:
		return
	var much := sin(_spark_t / 0.6 * PI)
	var arm := int(much * 9.0)
	_spark.draw_rect(Rect2(-3, -3, 6, 6), Color(1.0, 1.0, 0.94, much))
	for k in range(1, arm + 1):
		var fade := Color(1.0, 0.96, 0.8, much * (1.0 - float(k) / (arm + 1)))
		for way: Vector2 in [Vector2(k, 0), Vector2(-k - 1, 0), Vector2(0, k), Vector2(0, -k - 1)]:
			_spark.draw_rect(Rect2(way * 2.0 + (Vector2(0, -1) if way.y == 0.0 else Vector2(-1, 0)), Vector2(2, 2)), fade)
