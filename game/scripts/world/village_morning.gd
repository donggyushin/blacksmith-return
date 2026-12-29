extends Stage
## 셋째 날 아침의 마을(맵 village_morning)에만 있는 일입니다: 멀리까지 들리는 망치 소리, 살림살이가 걸린 벽, 처마로 돌아온 저녁 종, 다시 흔들리는 그네, 나무 말의 새 귀, 대장장이가 건네는 숫돌.
## 사람의 자리와 대사, 장면의 차례는 tools/art/village_morning.py 의 표에 있습니다.

const HIT := 6                       # 망치질(smith_apron/work)에서 망치가 닿는 장
const FAR := 2600.0                  # 망치 소리가 여관 앞에서도 들립니다
const BELL := Vector2(756, 346)      # 여관의 그림(inn_house) 안에서, 처마의 빈 고리
const BELL_TALL := 38                # 종의 키. 고리와 간판 사이에 들어가게 줄입니다
const SWING := {"beat": 2.7, "reach": 34.0, "rise": 9.0, "link": 46}      # 그네가 한 번 갔다 오는 시간, 앞뒤로 움직이는 만큼, 끝에서 떠오르는 만큼, 사슬 그림이 되풀이되는 길이
const SEAT := 60.0                   # 앉은 그림(elf/swing)의 발 자리에서 엉덩이까지
const ICON := "res://assets/ui/%s.png"

var hooks := Hooks.new()
var forge := Forge.new()
var blows := 0                       # 지금까지의 망치질
var _swing: Prop
var _bell := Sprite2D.new()
var _wheel := Vector2.INF
var _t := 0.0
var _empty := 0.0                    # 그네가 빈 뒤의 시간
var _before := -1                    # 대장장이가 앞 프레임에 그린 장
var _creaked := false


func setup() -> void:
	hooks.setup(world)
	add_child(forge)
	forge.setup(world)
	for prop in world.props:
		if prop.kind == "swing":
			_swing = prop
			_lengthen(prop)
		elif prop.kind == "waterwheel_clean":
			_wheel = prop.position
		elif prop.kind == "inn_house":
			_hang_bell(prop)


func enter() -> void:
	hooks.fill(Hooks.household())
	forge.burn(1.0)
	forge.lay(true)
	_t = 0.0
	Sound.loop("water_wheel", -60.0, "wheel")
	Sound.loop("morning_birds", -18.0, "dawn")


func _exit_tree() -> void:
	for lane: String in ["wheel", "dawn"]:
		Sound.stop_loop(0.6, lane)


func act(what: String, run: int) -> bool:
	match what:
		"ear":
			return await _mend_ear(run)
		"stone":
			return await _give_stone(run)
	return true


func step(dt: float) -> void:
	_t += dt
	_work()
	_rock(dt)
	_bell.rotation = 0.16 * exp(-_t * 0.16) * sin(_t * 4.1)      # 아침에 울린 뒤라 아직 흔들립니다
	if _wheel != Vector2.INF:
		Sound.level("wheel", -14.0 - 40.0 * smoothstep(160.0, 1300.0, world.eye().distance_to(_wheel)))


## 대장장이의 망치가 닿는 장에서 불티가 튀고 소리가 납니다. 걸린 살림살이도 조금 떨립니다.
func _work() -> void:
	var smith: Traveler = town.folk.smith
	var frame: int = smith.figure.shown[2] if smith.figure.shown[0] == "work" else -1
	if frame == HIT and _before != HIT:
		blows += 1
		forge.strike()
		hooks.stir(1.6)
		Sound.play("anvil_hit", -7.0 - 15.0 * smoothstep(200.0, FAR, world.eye().distance_to(smith.position)), 0.02)
	_before = frame


# --- 그네 ---

## 그네의 사슬을 위로 더 이어, 앞으로 나올 때에도 끝이 나뭇잎 속에 있게 합니다.
func _lengthen(prop: Prop) -> void:
	var picture: Texture2D = prop._sprite.texture
	for i in 2:
		var more := Sprite2D.new()
		more.texture = picture
		more.centered = false
		more.region_enabled = true
		more.region_rect = Rect2(0, 0, picture.get_width(), SWING.link)
		more.position = Vector2(0, -SWING.link * (i + 1)) - prop.foot()
		prop.hang(more)


## 그네는 보는 쪽으로 다가왔다 멀어집니다. 비스듬히 내려다보므로 화면에서는 아래위로 움직이고, 두 끝에서 조금 떠오릅니다. 에일라가 내려서 떠나면 빈 채로 흔들리다가 멎습니다.
func _rock(dt: float) -> void:
	if _swing == null:
		return
	var elf: Traveler = town.folk.elf
	var x := sin(_t / SWING.beat * TAU) * exp(-_empty * 0.3)
	var down := roundf(SWING.reach * x - SWING.rise * x * x)
	_swing.nudge(Vector2(0, down))
	if elf.motion == "swing":
		elf._air = elf.position.y - _swing.position.y - SEAT + 20.0 - down
		elf._show()
	elif _empty == 0.0:      # 막 내려서 땅을 딛습니다
		elf._air = 0.0
	_empty = 0.0 if elf.motion == "swing" else _empty + dt
	if absf(x) > 0.985 and not _creaked:
		_creaked = true
		var far := world.eye().distance_to(_swing.position)
		if far < 900.0:
			Sound.play("swing_creak", -16.0 - 18.0 * smoothstep(120.0, 900.0, far), 0.04)
	elif absf(x) < 0.5:
		_creaked = false


# --- 여관의 종 ---

func _hang_bell(prop: Prop) -> void:
	var image: Image = (load("res://assets/props/bell.png") as Texture2D).get_image()
	_bell.texture = ImageTexture.create_from_image(image)
	_bell.centered = false
	_bell.offset = Vector2(-image.get_width() * 0.5, -3)
	_bell.position = BELL - prop.foot()
	prop.hang(_bell)


# --- 번개의 귀 ---

## 나무 말이 모루 위로 올라오고, 땅 하고 한 번 치면 작은 쇠 귀가 생깁니다.
func _mend_ear(run: int) -> bool:
	var smith: Traveler = town.folk.smith
	var kid: Traveler = town.folk.kid
	var horse := Sprite2D.new()
	horse.texture = load(ICON % "icon_horse")
	horse.z_index = 5
	var hand := kid.position + Vector2(0, -70)
	var top := Fight._point(world._data.forge.anvil) + Vector2(-14, -106)
	horse.position = hand
	world.people_layer().add_child(horse)
	town.look(top + Vector2(18, 10), 0.8, 2.0)
	Sound.play("cloth_wipe", -12.0)
	var fly := horse.create_tween()
	fly.tween_property(horse, "position", top, 0.45).set_trans(Tween.TRANS_SINE)
	if not await town.wait(0.75, run, true):
		return false
	smith.facing = Vector2.LEFT
	smith.motion = "work"
	smith.hold = -1
	if not await town.until(func() -> bool: return _before == HIT, 2.0, run):
		return false
	horse.texture = load(ICON % "icon_horse_ear")
	world.sparks(top + Vector2(10, -22), Vector2.UP, 9, 0.45)
	smith.motion = ""
	var hop := horse.create_tween()
	hop.tween_property(horse, "position:y", top.y - 16.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(horse, "position:y", top.y, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not await town.wait(1.7, run, true):
		return false
	town.look(Vector2(2730, 2610), 0.7, 1.2)
	var back := horse.create_tween()
	back.tween_property(horse, "position", hand, 0.4).set_trans(Tween.TRANS_SINE)
	back.tween_callback(horse.queue_free)
	return await town.wait(0.45, run, true)


# --- 숫돌 ---

## 대장장이가 쓰던 숫돌이 그 손에서 주인공의 손으로 건너가고, 가방에 들어갑니다.
func _give_stone(run: int) -> bool:
	var stone := Sprite2D.new()
	stone.texture = load(ICON % "icon_whetstone")
	stone.z_index = 5
	stone.position = town.folk.smith.position + Vector2(0, -66)
	world.people_layer().add_child(stone)
	Sound.play("cloth_wipe", -12.0)
	var way := stone.create_tween()
	way.tween_interval(0.5)
	way.tween_property(stone, "position", world.hero.position + Vector2(0, -60), 0.5).set_trans(Tween.TRANS_SINE)
	var still := await town.wait(1.2, run, true)
	stone.queue_free()
	if not still:
		return false
	if world.hero.bag.count("whetstone") == 0:
		world.hero.bag.add("whetstone")
	world.hud.toast("whetstone", 1)
	return await town.wait(0.4, run, true)
