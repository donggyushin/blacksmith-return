extends Stage
## 들꽃 고개(맵 flower_pass)에만 있는 일입니다: 어귀부터 들리다가 괴물의 발자국 앞에서 뚝 그치는 새소리, 언덕까지 들려오는 마을의 망치 소리,
## 그리고 첫날 밤의 모닥불. 숫돌이 오가는 박자, 불에 던져 넣는 장작, 건네고 받는 칼, 훌쩍이는 천막, 별이 가득한 하늘입니다.
## 대사와 사람의 자리와 차례는 tools/art/pass_story.py 의 표에, 불과 천막은 campsite.gd 에 있고, 여기에는 표로 적을 수 없는 것만 둡니다.

const BIRDS := -6.0              # 옅게 흐르는 새소리
const HAMMER := [0.5, 1.12, 1.74]       # 언덕에서 들리는 망치질의 때
const STROKE := 1.4              # 숫돌이 칼끝까지 갔다가 돌아오는 시간
const HONE := 12                 # 그 그림(hone)의 장 수. BACK 장부터 돌아옵니다
const BACK := 5
const LOW_EYE := Vector2(1, 1)   # 칼을 만지는 동안 모루가 보는 쪽. 그 그림들이 남동쪽만 있습니다
const LOG := Rect2(70, 180, 25, 18)      # 장작을 손에서 놓기 바로 앞의 장(reed/sit_feed 의 LET, 남서쪽 줄)에서 장작이 있는 자리
const LET := 6
const ROW := 7
const TOSS := 0.36               # 장작이 불까지 날아가는 시간
const PERCH := 60.0              # 돌담 위에 올라앉은 에일라의 높이
const EDGE := Vector2(26, -86)   # 비춰 보는 칼(hone_look)의 발에서 잰 칼날의 끝
const SKY := Vector2(4700, 900)  # 밤의 끝에 카메라가 올려다보는 자리
const LIFT := 250.0              # 그때 하늘을 더 올려다보는 만큼(vista.gd 의 tilt)
const NIGH := 1500.0             # 싸움을 다 마치고 이 줄보다 북쪽에 있으면 고갯마루에 올라선 것이라, 곧 야영지입니다
## 고갯마루를 걷는 동안 뒤에서 미리 읽어 둘 시트(쓰는 차례). 처음 쓰는 순간에 읽으면 큰 창에서 45~75ms 씩 멈칫합니다. 로딩 화면이 읽은 것은 맵이 열리면 놓아 버립니다.
const COLD := ["priest/walk", "priest/down", "priest/rise", "hero_bare/idle", "hero_bare/run", "reed/inspect", "priest/stir", "priest/hug", "priest/gulp", "priest/empty",
	"reed/walk", "elf/walk", "reed/sit", "elf/sit", "priest/sit", "hero_bare/sit", "hero_bare/eat", "reed/eat", "elf/eat",
	"hero_bare/hone", "hero_bare/hone_rest", "reed/sit_feed", "hero_bare/hone_look", "hero_bare/hone_give", "reed/sit_take"]

var _act := ""                   # 칼을 만지는 모루의 동작과 장. "" 이면 틀(town.gd)이 정합니다
var _frame := 0
var _honing := false
var _ending := false             # 이번에 돌아오면 손을 멈춥니다
var _stroke := 0.0
var _perched := false
var _stir := ""                  # 천막이 들썩이는 까닭("sob" 훌쩍임, "jolt" 흠칫함)과 그 뒤로 흐른 시간
var _stirred := 0.0
var _singing := false
var _log: Sprite2D
var _glint := Node2D.new()
var _glint_t := -1.0
var _cold := COLD.duplicate()
var _moves: Array[Tween] = []    # 기다리지 않고 저절로 이어지는 움직임들


func setup() -> void:
	world.remarks.told.connect(_on_told)
	_glint.z_index = 6
	_glint.material = CanvasItemMaterial.new()
	_glint.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glint.draw.connect(_paint_glint)
	world.people_layer().add_child(_glint)


func enter() -> void:
	for tween in _moves:
		tween.kill()
	_moves.clear()
	if _log:
		_log.queue_free()
		_log = null
	_honing = false
	_stir = ""
	_glint_t = -1.0
	_glint.queue_redraw()
	_let_go()
	_perch(false)
	world.vista.tilt = 0.0


func _exit_tree() -> void:
	Sound.stop_loop(0.6, "birds")


func act(what: String, run: int) -> bool:
	world.dialog.close()
	match what:
		"pitch": return await _pitch(run)
		"bed": _bed()
		"hone": _start_honing()
		"feed": return await _feed(run)
		"rest": return await _rest(run)
		"look": return await _look(run)
		"give": return await _give(run)
		"take": return await _take(run)
		"sob": return await _sob(run)
		"jolt": return await _jolt(run)
		"pop": return await _pop(run)
		"stars": return await _stars(run)
		"wake": _wake()
	return true


func step(dt: float) -> void:
	_mind_birds()
	if not _cold.is_empty() and (town.did("arrive") or town.on() and world.hero.position.y < NIGH) and Figure.warm(_cold[0].get_slice("/", 0), _cold[0].get_slice("/", 1)):
		_cold.pop_front()
	if _honing:
		_hone_on(dt)
	if _act != "":
		world.hero.facing = LOW_EYE.normalized()
		world.hero.staged = _act
		world.hero.staged_frame = _frame
	if _perched:
		town.folk.elf._air = PERCH
	if _stir != "":
		_stirred += dt
		var tent := town.camp.prop("tent_c")
		if tent:
			tent.swell(_heave())
		if _stirred > 1.4:
			_stir = ""
	if _glint_t >= 0.0:
		_glint_t += dt
		if _glint_t > 0.7:
			_glint_t = -1.0
		_glint.queue_redraw()


# --- 걷는 동안 ---

## 새는 낮에 울고, 괴물의 발자국 앞에서 뚝 그쳤다가, 괴물을 물리치면(town.on) 돌아옵니다.
func _mind_birds() -> void:
	var sing := world.breeze.night < 0.3 and (town.on() or not world.remarks.past("hush"))
	if sing == _singing:
		return
	_singing = sing
	if sing:
		Sound.loop("morning_birds", BIRDS, "birds")
	else:
		Sound.stop_loop(2.0 if town.on() else 0.12, "birds")


func _on_told(what: String) -> void:
	if what != "hammer":
		return
	var hits := create_tween()
	for i in HAMMER.size():
		hits.tween_interval(HAMMER[i] - (HAMMER[i - 1] if i > 0 else 0.0))
		hits.tween_callback(Sound.play.bind("anvil_far", -9.0, 0.02))


# --- 밤 ---

## 어두운 동안 천막을 칩니다.
func _pitch(run: int) -> bool:
	Sound.play("tent_peg", -7.0)
	return await town.wait(1.5, run, true)


## 토비는 천막에 들어가 보이지 않고, 에일라는 돌담 위에 올라앉습니다.
func _bed() -> void:
	town.folk.priest.visible = false
	_perch(true)


func _perch(up: bool) -> void:
	_perched = up
	var elf: Traveler = town.folk.elf
	elf._air = PERCH if up else 0.0
	elf.self_modulate.a = 0.0 if up else 1.0      # 발밑의 그림자가 돌담의 앞에 떨어지지 않게 합니다


## 칼을 갈기 시작합니다. 말하는 동안에도 이 박자가 이어집니다.
func _start_honing() -> void:
	_honing = true
	_ending = false
	_stroke = 1.0


func _hone_on(dt: float) -> void:
	var was := _stroke * HONE
	_stroke += dt / STROKE
	if _stroke >= 1.0:
		if _ending:
			_honing = false
			_pose("hero", "hone", 0)
			return
		_stroke = fposmod(_stroke, 1.0)
		was = 0.0
		Sound.play("hone", -7.0, 0.05)
	if was < BACK and _stroke * HONE >= BACK:
		Sound.play("hone_back", -5.0, 0.05)
	_pose("hero", "hone", int(_stroke * HONE))


## 장작을 하나 집어 불에 던져 넣습니다.
func _feed(run: int) -> bool:
	if not await _play("reed", "sit_feed", range(0, LET + 1), 0.13, run):
		return false
	_toss()
	if not await _play("reed", "sit_feed", [7, 8], 0.17, run):
		return false
	town.act_out("reed", "sit")
	return true


func _toss() -> void:
	var reed: Traveler = town.folk.reed
	var hand := LOG.get_center() - Figure.FOOT
	_log = Sprite2D.new()
	_log.texture = Figure.sheet("reed", "sit_feed")
	_log.region_enabled = true
	_log.region_rect = Rect2(LOG.position + Vector2(LET, ROW) * Figure.CELL, LOG.size)
	world.people_layer().add_child(_log)
	var from := Vector2(reed.position.x + hand.x, reed.position.y)
	var to := town.camp.position + Vector2(0, -6)
	var fly := create_tween()
	_moves.append(fly)
	fly.tween_method(func(x: float) -> void:
		_log.position = from.lerp(to, x)
		_log.offset.y = lerpf(hand.y, -10.0, x) - 22.0 * 4.0 * x * (1.0 - x), 0.0, 1.0, TOSS)
	fly.tween_callback(func() -> void:
		_log.queue_free()
		_log = null
		town.camp.feed())


## 숫돌이 돌아오면 손을 멈추고, 고개를 들어 리드를 봅니다.
func _rest(run: int) -> bool:
	_ending = true
	return await town.until(func() -> bool: return not _honing, 2.0, run) and await _play("hero", "hone_rest", range(0, 10), 0.1, run)


## 다 간 칼을 세워 불빛에 비춰 봅니다.
func _look(run: int) -> bool:
	if not await _play("hero", "hone_rest", [6, 4, 2, 0], 0.08, run) or not await _play("hero", "hone_look", range(0, 5), 0.13, run):
		return false
	_glint.position = world.hero.position + EDGE
	_glint_t = 0.0
	Sound.play("sword_hang", -16.0, 0.0)
	return await _play("hero", "hone_look", [5, 6], 0.2, run) and await town.wait(0.9, run, true)


## 손잡이를 리드 쪽으로 돌려 내밉니다.
func _give(run: int) -> bool:
	return await _play("hero", "hone_give", range(0, 7), 0.12, run)


## 리드가 손을 뻗어 잠깐 멈췄다가, 받아서 무릎에 놓습니다.
func _take(run: int) -> bool:
	if not await _play("reed", "sit_take", range(0, 4), 0.14, run) or not await town.wait(0.55, run, true):
		return false
	_let_go()
	town.act_out("hero", "sit")
	Sound.play("sword_hang", -13.0, 0.0)
	return await _play("reed", "sit_take", range(4, 9), 0.16, run)


## 천막에서 훌쩍이는 소리가 납니다. 그 소리에 카메라가 넓어지는 동안 한 번, 다 넓어진 뒤에 한 번입니다.
func _sob(run: int) -> bool:
	for sec: float in [1.9, 1.4]:
		Sound.play("sniffle", -1.0, 0.0)
		_shake_tent("sob")
		if not await town.wait(sec, run, true):
			return false
	return true


## 부르는 소리에 천막이 흠칫합니다.
func _jolt(run: int) -> bool:
	Sound.play("cloth_wipe", -4.0)
	_shake_tent("jolt")
	return await town.wait(0.6, run, true)


func _shake_tent(why: String) -> void:
	_stir = why
	_stirred = 0.0


## 천막이 부푸는 정도. 훌쩍임은 소리(sniffle)에 맞춰 두 번 들썩입니다.
func _heave() -> float:
	if _stir == "jolt":
		return 0.16 * exp(-7.0 * _stirred) * sin(26.0 * _stirred)
	return 0.08 * (sin(PI * clampf(_stirred / 0.5, 0.0, 1.0)) + sin(PI * clampf((_stirred - 0.8) / 0.4, 0.0, 1.0)))


## 모닥불이 톡 튑니다.
func _pop(run: int) -> bool:
	if not await town.wait(0.9, run, true):
		return false
	Sound.play("fire_pop", -4.0, 0.0)
	for i in 9:
		world.ember(town.camp.position + Vector2(randf_range(-8, 8), -26), Vector2(randf_range(-70, 70), randf_range(-190, -70)))
	return await town.wait(1.1, run, true)


## 카메라가 돌담 위의 에일라를 지나 별이 가득한 하늘로 올라갑니다.
func _stars(run: int) -> bool:
	town.look(SKY, 7.0, 0.9)
	var rise := create_tween()
	_moves.append(rise)
	rise.tween_property(world.vista, "tilt", LIFT, 7.0).set_trans(Tween.TRANS_SINE)
	if not await town.wait(9.5, run, true):
		return false
	world.ending.dark(1.0, 1.8)
	if not await town.wait(2.2, run, true):
		return false
	world.vista.tilt = 0.0
	return true


## 아침입니다.
func _wake() -> void:
	_perch(false)
	_let_go()


# --- 도구 ---

## id 에게 act 의 장들을 하나에 sec 초씩 차례로 보입니다. 마지막 장에 멈춰 둡니다.
func _play(id: String, what: String, frames: Array, sec: float, run: int) -> bool:
	for frame: int in frames:
		_pose(id, what, frame)
		if not await town.wait(sec, run, true):
			return false
	return true


func _pose(id: String, what: String, frame: int) -> void:
	if id == "hero":
		_act = what
		_frame = frame
	else:
		town.folk[id].motion = what
		town.folk[id].hold = frame


## 모루의 몸짓을 틀에 돌려줍니다.
func _let_go() -> void:
	if _act != "":
		world.hero.staged = ""
	_act = ""
	_honing = false


## 불빛에 비춘 칼날을 따라 반짝이는 빛.
func _paint_glint() -> void:
	if _glint_t < 0.0:
		return
	var much := sin(_glint_t / 0.7 * PI)
	var arm := int(much * 8.0)
	_glint.draw_rect(Rect2(-3, -3, 6, 6), Color(1.0, 0.98, 0.9, much))
	for k in range(1, arm + 1):
		var fade := Color(1.0, 0.90, 0.68, much * (1.0 - float(k) / (arm + 1)))
		for way: Vector2 in [Vector2(k, 0), Vector2(-k - 1, 0), Vector2(0, k), Vector2(0, -k - 1)]:
			_glint.draw_rect(Rect2(way * 2.0 + (Vector2(0, -1) if way.y == 0.0 else Vector2(-1, 0)), Vector2(2, 2)), fade)
