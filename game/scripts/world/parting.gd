class_name Parting
extends Node2D
## 갈림길의 작별(북쪽 길의 넷째 날). 대사와 차례는 tools/art/first_snow_part.py 의 표에 있고, 표의 일 "part <이름>" 을 first_snow.gd 가 act 로 넘깁니다:
##   gift, accept             토비가 어깨 너머로 짐을 뒤져 우산을 꺼내 내밀고, 에일라가 받아 곁의 눈에 꽂아 둡니다
##   press, give, take, let   에일라가 눈을 꼭꼭 눌러 내밀고, 둘이 함께 쥐고 있다가, 놓습니다. 가방에 「마지막 눈뭉치」가 들어옵니다
##   snow, parasol, leave     햇살 속에 눈이 내리고, 우산을 펴고, 걸어 나갑니다. 조작이 돌아온 뒤에도 표의 off 를 따라 계속 걸어갑니다(town.gd 의 gone)
##   far, raise, lower, watch 벼랑 너머의 비탈을 내려가는 노란 우산(horizon.gd 의 walk), 플레이어가 들었다가 내리는 눈뭉치, 콩알만 해진 점
##   whistle                  그 까마득한 데서 날아와 리드의 뒤통수에서 터지는 눈뭉치
##   night, back              그 밤의 비탈에 혼자 켜진 불, 그것을 보고 선 셋에게로 물러나기
##   beacon, answer           플레이어가 W 로 하늘에 쏘아 올리는 불길, 두 번 깜빡이는 먼 대답
##   asleep                   어두운 동안 대검과 먼 불을 거둡니다
## 건네고 받는 그림들은 두 사람이 선 사이(first_snow_part.py 의 자리)에 맞춰 그린 것입니다.

const UMBRELLA := Vector2(43, -1)      # 눈에 꽂아 둔 우산의 자리(에일라의 발에서). 에일라가 손을 뻗어 집는 그림(parasol)의 손이 닿습니다
const RUMMAGE := [[1, 0.15], [2, 0.15], [1, 0.13], [2, 0.15], [1, 0.13], [2, 0.16], [3, 0.42], [4, 0.14], [5, 0.12], [6, 0.12], [7, 0.45]]      # 짐을 뒤져 내미는 [장, 초]
const OPEN := [[0, 0.14], [1, 0.16], [2, 0.34], [3, 0.26], [4, 0.36], [5, 0.20], [6, 0.16], [7, 0.55]]      # 꽂아 둔 우산을 집어 펴는 [장, 초]
const PULLED := 3                      # 이 장부터 우산이 손에 있습니다
const SPREAD := 5                      # 이 장에서 우산이 펴집니다
const POP := 0.17                      # umbrella_open 에서 천이 퍽 펴지기까지
const SNOWFALL := 0.42                 # 헤어지는 동안 햇살 속에 내리는 눈

const START := 0.085                   # 벼랑 끝에 처음 섰을 때 그 사람이 비탈 길의 얼마나 내려가 있는지(0~1)
const WAITING := 0.33                  # Q 를 누를 때까지는 여기까지만 갑니다
const SMALL := 0.63                    # 콩알만 해진 때의 것
const STRIDE := 0.011                  # 1초에 가는 몫
const CREEP := 0.014                   # 셋이 벼랑을 떠난 뒤의 것. 야영지에 닿을 무렵에는 보이지 않습니다
const FLY := 1.5                       # 까마득히 먼 데서 날아오는 시간(ball_fall 의 길이와 같음)
const NAPE := Vector2(0, -130)         # 돌아선 리드의 뒤통수(발에서)
const DEEP := 6.5                      # 그 눈뭉치가 처음에 몇 배나 멀어 보이는지. 참말의 거리(25배)대로 그리면 내내 한 점이다가 맞기 직전에만 보입니다
const PEAK := 1500.0                   # 솟는 높이(가까이에서 잰 것). 지평선 위의 하늘까지 솟았다가 떨어집니다
const TRAIL := 20
const GLINTS := [[0.0, 0.2, 11.0], [0.56, 0.74, 17.0]]      # 던지는 순간과, 하늘 높이에서 햇빛을 받는 순간에 반짝 [부터, 까지, 팔의 길이]. 내리는 눈 사이에서 눈에 띄게 합니다

const TILT := [-50.0, -78.0]           # 밤의 벼랑에서는 먼 풍경을 이만큼 들어 올립니다. 혼자 켜진 불이 벼랑의 끝과 셋의 머리보다 위에 보입니다. 뒤의 것은 그 불의 대답을 가까이에서 볼 때
const HAIL := [[0, 0.13], [1, 0.13], [2, 0.10], [3, 0.42]]      # 대검을 하늘로 치켜드는 [장, 초]
const BLADE := Vector2(-8, -215)       # 곧게 선 칼날의 가운데(모루의 발에서). 여기서 불길이 솟습니다
const PILLAR := [46.0, 560.0]          # 그 불길의 [너비의 절반, 높이]
const FLASH := Vector2(1500, 1300)
const ANSWER := [[0.0, 0.2, 1.5], [2.0, 0.12, 0.0], [1.0, 0.6, 0.6], [0.0, 0.2, 0.8], [2.0, 0.12, 0.0], [1.0, 0.6, 0.9]]      # 먼 불의 대답 [밝기, 바뀌는 시간, 그대로 있는 시간]. 꺼졌다가, 확 켜지고, 한 번 더

const BALL := preload("res://assets/props/snowball.png")
const RIM := Color(0.30, 0.38, 0.62)

var stage: Stage
var _umbrella: Prop                    # 눈에 꽂아 둔 우산
var _trip := -1.0                      # 비탈을 내려가는 사람이 길의 어디쯤인지. 음수면 아무도 없습니다
var _pace := 0.0
var _bound := 1.0                      # 거기까지만 갑니다
var _fly := -1.0                       # 눈뭉치가 날아오는 중이면 그 길의 얼마인지(0~1)
var _from := Vector2.ZERO
var _tail: Array[Array] = []           # 지나온 자리들 [자리, 크기의 배율]
var _lit := false                      # W 를 눌렀는지
var _was := ""                         # 불길을 쏘아 올리기 전에 넣어 두었던 무기
var _pillar: Flame
var _flash: Flame
var _lamp: PointLight2D


func setup(of: Stage) -> void:
	stage = of
	z_index = 1
	of.world.people_layer().add_child(self)
	_umbrella = stage._hidden("umbrella_gold", Vector2.ZERO)
	_pillar = Flame.column(Vector2.ZERO, PILLAR[0], PILLAR[1])      # 재질을 입힌 것은 쓰기 전에 만들어 두어야 그 순간에 멈칫하지 않습니다
	_flash = Flame.sheet(Ending.GLOW, FLASH, -FLASH * 0.5)
	for one: Flame in [_pillar, _flash]:
		one.visible = false
		of.world.people_layer().add_child(one)
	_lamp = of.world.glows.lamp(1500.0, 0.0, Color("ff8a34"))
	_lamp.enabled = false
	of.world.people_layer().add_child(_lamp)


## 맵에 들어섰을 때와, 처음부터 다시 하거나 이어 할 때. 끝난 장면(stage.town.did)만 보고 그때의 모습으로 놓습니다.
func enter() -> void:
	var town := stage.town
	_umbrella.visible = false
	_fly = -1.0
	_tail.clear()
	queue_redraw()
	town.folk.elf.dress("elf")
	_lit = false
	_pillar.power = 0.0
	_shine(0.0)
	stage.world.vista.fire = 0.0
	stage.world.vista.tilt = 0.0
	_trip = -1.0
	if town.did("fork") and not town.did("camp"):
		if town.did("edge"):
			_go_down(SMALL, 1.0, CREEP)
		stage.world.breeze.let_snow(SNOWFALL, 0.0)
	stage.world.vista.walk = _trip
	if town.did("fork") and (not town.did("bowls") or town.did("leave")) and stage.world.hero.bag.count("last_snowball") == 0:
		stage.world.hero.bag.add("last_snowball")      # 작별을 건너뛰고 그 뒤부터 해 볼 때(--from=)에도 지니고 있습니다


func act(what: String, run: int) -> bool:
	var town := stage.town
	var world := stage.world
	var elf: Traveler = town.folk.elf
	if what != "snow":
		world.dialog.close()
	match what:
		"gift":
			return await _play("priest", "gift", RUMMAGE, run, {1: ["cloth_wipe", -13.0], 3: ["cloth_wipe", -9.0], 5: ["snow_throw", -12.0]})
		"accept":
			return await _accept(run)
		"press":
			for beat in 2:
				Sound.play("snow_pack", -7.0 - 2.0 * beat, 0.05)
				if not await stage.play_frames("elf", "pack", [0, 1, 2] if beat == 0 else [3, 4, 5, 6], 0.16, run):
					return false
			for k in 3:      # 꼭, 꼭, 꼭
				Sound.play("snow_step_%d" % (k + 2), -11.0, 0.04)
				if not await stage.play_frames("elf", "pack", [5, 7], 0.15, run):
					return false
		"give":
			return await stage.play_frames("elf", "give", [3, 4, 5, 6, 7, 8], 0.12, run) and await town.wait(0.35, run, true)
		"take":
			world.hero.facing = Vector2.DOWN      # take 와 keep 은 한 줄뿐입니다. 그림 속의 모루는 오른쪽을 봅니다
			return await stage.play_frames("hero", "take", [0, 1, 2, 3, 4], 0.13, run) and await town.wait(0.75, run, true)
		"let":
			return await _let(run)
		"snow":
			world.breeze.let_snow(SNOWFALL, 5.0)
		"parasol":
			return await _parasol(run)
		"leave":
			stage.fade_out(elf)
			town._dress("elf", "elf_umbrella")
			town.act_out("elf", "")
			elf.facing = Vector2.RIGHT
			stage.fade_in(elf)
			var row: Dictionary = town._rows("elf").filter(func(one: Dictionary) -> bool: return one.has("off"))[0]
			town.send("elf", Fight._point(row.off[0]), Vector2.RIGHT, row.pace)
		"far":      # 카메라가 벼랑 너머를 보는 동안, 맵의 길을 걷던 에일라를 거둡니다
			town.lose("elf")
			_go_down(START, WAITING, STRIDE)
		"raise":
			return await _raise(run)
		"lower":
			return await stage.play_frames("hero", "lower", [0, 1, 2, 3, 4, 5, 6], 0.2, run) and await town.wait(0.5, run, true)
		"watch":      # 셋의 등을 가까이 보는 사이에 한참이 흐릅니다
			stage.fade_out(world.hero)
			town.act_out("hero", "")
			world.hero.facing = Vector2.UP
			stage.fade_in(world.hero)
			_go_down(_trip, SMALL, (SMALL - _trip) / 4.0)
		"whistle":
			return await _whistle(run)
		"night":
			world.breeze.let_snow(-1.0, 0.0)
			_trip = -1.0
			world.vista.walk = -1.0
			world.vista.fire = 1.0
			world.vista.tilt = 0.0
		"back":
			_tip(TILT[0], 3.2)
		"beacon":
			return await _beacon(run)
		"answer":
			return await _answer(run)
		"asleep":
			world.hero.sheathe()
			world.hero.sheathed = _was
			world.vista.fire = 0.0
			world.vista.tilt = 0.0
	return true


func key(action: String) -> bool:
	if stage.mode == "light":
		_lit = _lit or action == "skill_1"
		return true
	return false


func step(dt: float) -> void:
	if _trip >= 0.0:
		_trip = minf(_trip + dt * _pace, _bound)
		if stage.town.did("camp"):
			_trip = -1.0
		stage.world.vista.walk = _trip
	if _fly >= 0.0:
		_fly += dt / FLY
		_tail.push_front(_seen(_fly))
		if _tail.size() > TRAIL:
			_tail.pop_back()
		if _fly >= 1.0:
			_bonk()
		queue_redraw()


## id 에게 what 의 [장, 초] 들을 차례로 보입니다. sounds 는 장의 차례(rows 안의 번호) → [소리, dB] 입니다.
func _play(id: String, what: String, rows: Array, run: int, sounds := {}) -> bool:
	for k in rows.size():
		stage.hold_frame(id, what, rows[k][0])
		if sounds.has(k):
			Sound.play(sounds[k][0], sounds[k][1], 0.08)
		if not await stage.town.wait(rows[k][1], run, true):
			return false
	return true


# --- 돌 이정표 앞 ---

## 두 손으로 우산을 받습니다. 손에 들어오는 그 장에 토비는 빈손으로 바로 섭니다. 잠깐 내려다보다가 곁의 눈에 꽂습니다.
func _accept(run: int) -> bool:
	var town := stage.town
	var elf: Traveler = town.folk.elf
	var toby: Traveler = town.folk.priest
	elf.facing = Vector2.RIGHT
	if not await stage.play_frames("elf", "accept", [0, 1, 2], 0.14, run) or not await town.wait(0.4, run, true):
		return false
	stage.fade_out(toby)
	stage.hold_frame("priest", "gift", 0)
	stage.fade_in(toby)
	Sound.play("cloth_wipe", -12.0)
	if not await stage.play_frames("elf", "accept", [3, 4, 5, 6, 7], 0.15, run) or not await town.wait(1.1, run, true):
		return false
	town.act_out("priest", "")
	stage.fade_out(elf)
	town.act_out("elf", "")
	elf.facing = Vector2.RIGHT
	stage.fade_in(elf)
	_umbrella.position = elf.position + UMBRELLA
	_umbrella.visible = true
	_umbrella.modulate.a = 0.0
	_umbrella.create_tween().tween_property(_umbrella, "modulate:a", 1.0, Stage.DISSOLVE)
	stage.world.splash(_umbrella.position, Vector2.ZERO, 7, 0.35, SnowArt.BURST)
	Sound.play("snow_step_3", -5.0)
	return await town.wait(0.6, run, true)


## 에일라가 손을 놓고, 모루가 눈뭉치를 가슴께로 가져와 내려다봅니다.
func _let(run: int) -> bool:
	var town := stage.town
	stage._flow("elf", "let", [0, 0, 1, 2, 3, 4, 5, 6, 7, 8], 0.13)
	stage._flow("hero", "keep", [0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8], 0.14)
	if not await town.wait(2.1, run, true):
		return false
	if stage.world.hero.bag.count("last_snowball") == 0:
		stage.world.hero.bag.add("last_snowball")
	stage.world.hud.toast("last_snowball", 1)
	return await town.wait(1.0, run, true)


## 꽂아 둔 우산을 집어 폅니다. 모루는 그 사이에 눈뭉치를 가방에 넣습니다.
func _parasol(run: int) -> bool:
	var town := stage.town
	var hero := stage.world.hero
	stage.fade_out(hero)
	town.act_out("hero", "")
	hero.facing = Vector2.RIGHT
	stage.fade_in(hero)
	for k in OPEN.size():
		stage.hold_frame("elf", "parasol", OPEN[k][0])
		if OPEN[k][0] == PULLED:
			_umbrella.visible = false
			stage.world.splash(_umbrella.position, Vector2.ZERO, 5, 0.3, SnowArt.BURST)
			Sound.play("snow_step_1", -8.0)
		var sec: float = OPEN[k][1]
		if OPEN[k][0] == SPREAD - 1:
			if not await town.wait(sec - POP, run, true):
				return false
			Sound.play("umbrella_open", -4.0, 0.0)
			sec = POP
		if not await town.wait(sec, run, true):
			return false
	town.act_out("elf", "sway")
	return true


# --- 벼랑 끝 ---

## 눈뭉치를 던지려고 팔을 듭니다.
func _raise(run: int) -> bool:
	var town := stage.town
	var world := stage.world
	stage.mode = "toss"
	stage.asking = true
	stage._pressed = false
	world.coach.ask("farewell")
	while not stage._pressed:
		if not await town._frame(run):
			return stage._put_down()
	stage._put_down()
	world.coach.did("farewell")
	world.hero.facing = Vector2.UP
	Sound.play("cloth_wipe", -12.0)
	return await stage.play_frames("hero", "throw", [0, 1, 2], 0.11, run) and await town.wait(1.4, run, true)


## 비탈 길의 from 에서 to 까지 1초에 pace 씩 걸어 내려갑니다.
func _go_down(from: float, to: float, pace: float) -> void:
	_trip = from
	_bound = to
	_pace = pace


func _whistle(run: int) -> bool:
	var world := stage.world
	_from = world.vista.walker() + Vector2(0, -4)
	_tail.clear()
	_fly = 0.0
	Sound.play("ball_fall", -3.0, 0.0)
	Sound.soften(-12.0)
	if not await stage.town.until(func() -> bool: return _fly < 0.0, 3.0, run):
		return false
	return await stage.town.wait(0.9, run, true)


## 날아오는 눈뭉치가 u(0~1)에 보이는 [자리, 크기의 배율]. 저 멀리서 곧장 오는 것이라, 하늘로 솟을 때는 점이다가 떨어지며 훅 커집니다.
func _seen(u: float) -> Array:
	u = clampf(u, 0.0, 1.0)
	var deep := lerpf(DEEP, 1.0, u)
	var to: Vector2 = stage.town.folk.reed.position + NAPE
	return [_from.lerp(to, u / deep) + Vector2(0, -PEAK * 4.0 * u * (1.0 - u) / deep), 1.0 / deep]


## 퍽. 곡이 뚝 그치고, 리드의 고개가 앞으로 꺾입니다.
func _bonk() -> void:
	_fly = -1.0
	_tail.clear()
	var reed: Traveler = stage.town.folk.reed
	reed.facing = Vector2.DOWN
	Sound.stop_music(0.05)
	stage._hit("reed", reed.position + NAPE, Vector2(0, 1), false, false)
	stage.world.shake(6.0)
	stage._flow("reed", "bonk", [1, 2, 3, 4, 5, 6, 7, 8], 0.09)


# --- 혼자 켜진 불빛 ---

## 모루가 불의 대검을 꺼냅니다. W 를 누르면 하늘로 곧게 치켜들고, 불길이 밤하늘로 솟습니다. 셋의 얼굴이 환해졌다가 어두워집니다.
func _beacon(run: int) -> bool:
	var town := stage.town
	var world := stage.world
	var hero := world.hero
	var toby: Traveler = town.folk.priest
	var reed: Traveler = town.folk.reed
	_was = hero.held if hero.held != "" else hero.sheathed
	stage.fade_out(hero)
	hero.wield("great")
	hero.facing = Vector2.UP
	stage.fade_in(hero)
	Sound.play("cloth_wipe", -9.0)
	town.look(hero.position + Vector2(36, -84), 1.5, 1.15)      # 안내 창이 모루를 가리지 않는 자리
	if not await town.wait(1.4, run, true):
		return false
	hero.warm(1.0)
	_lit = false
	stage.mode = "light"
	world.coach.ask("release")
	while not _lit:
		if not await town._frame(run):
			stage.mode = ""
			world.coach.ask("")
			return false
	stage.mode = ""
	world.coach.ask("")
	world.coach.did("release")
	Sound.soften(-24.0, true)
	Sound.play("swing_heavy", -5.0)
	for row: Array in HAIL:
		stage.hold_frame("hero", "hail", row[0])
		if row[0] == 2:
			hero.pose_fire(1)
			Sound.play("fire_rush", -3.0)
		if not await town.wait(row[1], run, true):
			return false
	_blaze()
	toby.facing = Vector2(1, -0.2)
	reed.facing = Vector2(-1, -0.2)
	town.look(hero.position + Vector2(20, -330), 0.45, 0.8)      # 불길을 따라 하늘로
	if not await _sparkle(1.7, run):
		return false
	town.look(hero.position + Vector2(20, -120), 1.2, 1.5)      # 환해진 셋
	if not await _sparkle(2.1, run):
		return false
	# 불길이 사그라들고, 도로 캄캄해집니다
	var fade := stage.later().set_parallel()
	world.daylight.turn("starry", 1.5)
	fade.tween_property(_pillar, "power", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
	fade.tween_method(_shine, 1.0, 0.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not await town.wait(0.8, run, true):
		return false
	hero.pose_fire(0)
	hero.cool()
	if not await stage.play_frames("hero", "hail", [2, 1, 0], 0.12, run):
		return false
	stage.fade_out(hero)
	town.act_out("hero", "")
	stage.fade_in(hero)
	toby.facing = Vector2.UP
	reed.facing = Vector2.UP
	return true


## 먼 풍경을 sec 초에 걸쳐 much 만큼 들어 올립니다.
func _tip(much: float, sec: float) -> void:
	stage.later().tween_property(stage.world.vista, "tilt", much, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _blaze() -> void:
	var world := stage.world
	world.daylight.turn("flare", 0.15)
	var at: Vector2 = world.hero.position + BLADE
	_pillar.position = at
	_flash.position = at + Vector2(0, -60)
	_lamp.position = world.hero.position + Vector2(0, -20)
	Sound.play("fire_burst", 0.0, 0.0)
	world.shake(11.0)
	var rise := stage.later()
	rise.tween_property(_pillar, "power", 1.7, 0.12).set_ease(Tween.EASE_OUT)
	rise.tween_property(_pillar, "power", 1.15, 0.7).set_trans(Tween.TRANS_SINE)
	var light := stage.later()
	light.tween_method(_shine, 0.0, 1.35, 0.1)
	light.tween_method(_shine, 1.35, 1.0, 0.8)
	for i in 46:
		world.ember(at + Vector2(randf_range(-26, 26), randf_range(-90, 70)), Vector2(randf_range(-210, 210), randf_range(-460, -120)))


## 불길이 타는 동안 불티가 줄곧 하늘로 오릅니다.
func _sparkle(sec: float, run: int) -> bool:
	while sec > 0.0:
		if not await stage.town.wait(0.06, run, true):
			return false
		sec -= 0.06
		var at: Vector2 = _pillar.position
		stage.world.ember(at + Vector2(randf_range(-20, 20), randf_range(-160, 40)), Vector2(randf_range(-90, 90), randf_range(-380, -160)))
	return true


## 불길이 셋과 눈밭과 하늘을 비추는 세기. 0 이면 껐습니다.
func _shine(much: float) -> void:
	_pillar.visible = _pillar.power > 0.0 or much > 0.0
	_flash.visible = much > 0.0
	_flash._put("gain", 0.9)
	_flash._put("strength", 0.42 * much)
	_lamp.enabled = much > 0.0
	_lamp.energy = 0.95 * much
	stage.world.hero.figure.light(0.45 * much)
	for id: String in ["reed", "priest"]:
		stage.town.folk[id].figure.light(0.45 * much)


## 멀리서 작은 불이 꺼집니다. 다시 켜집니다. 한 번 더. 곡은 처음으로 도로 켜질 때 돌아옵니다.
func _answer(run: int) -> bool:
	var vista: Node = stage.world.vista
	_tip(TILT[1], 3.0)
	if not await stage.town.wait(3.0, run, true):
		return false
	for k in ANSWER.size():
		stage.later().tween_property(vista, "fire", ANSWER[k][0], ANSWER[k][1])
		if k == 1:
			Sound.soften(0.0)
		if not await stage.town.wait(ANSWER[k][1] + ANSWER[k][2], run, true):
			return false
	return true


func _draw() -> void:
	if _fly < 0.0:
		return
	for i in range(1, _tail.size()):
		var left := 1.0 - i / float(TRAIL)
		var wide: float = (3.0 + 13.0 * _tail[i][1]) * left
		draw_line(_tail[i - 1][0], _tail[i][0], Color(RIM, 0.4 * left), wide + 3.0)
		draw_line(_tail[i - 1][0], _tail[i][0], Color(1, 1, 1, 0.85 * left), wide)
	var now := _seen(_fly)
	var at: Vector2 = (now[0] as Vector2).round()
	var size: float = maxf(32.0 * now[1], 7.0)
	if size < 11.0:
		draw_rect(Rect2(at - Vector2.ONE * (roundf(size * 0.5) + 1.0), Vector2.ONE * (roundf(size) + 2.0)), RIM)
		draw_rect(Rect2(at - Vector2.ONE * roundf(size * 0.5), Vector2.ONE * roundf(size)), Color.WHITE)
	else:
		draw_texture_rect_region(BALL, Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), Rect2(Vector2(int(_fly * 40.0) % 8 * 28.0, 0.0), Vector2(28, 28)))
	for glint: Array in GLINTS:
		var part: float = (_fly - glint[0]) / (glint[1] - glint[0])
		if part > 0.0 and part < 1.0:
			var arm := roundf(glint[2] * sin(PI * part))
			for one: Vector2 in [Vector2(arm, 1), Vector2(1, arm)]:
				draw_rect(Rect2(at - one, one * 2.0), Color(1, 1, 1, 0.95))
