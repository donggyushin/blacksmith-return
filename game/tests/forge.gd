extends "res://tests/town.gd"
## 그날 밤의 대장간(scripts/world/village_night.gd, 표는 tools/art/village_night.py)의 시험. 다 맞으면 FORGE OK, 어긋나면 FORGE FAIL.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=village_night --forge [--shots=폴더]
## 그대로 돌리면 꾸러미를 안고 걸어가 칼을 걸고, 불을 붙이고, 박자를 맞게 치고, 여관의 새벽(inn_morning)에 닿기까지입니다. 장면이 끝날 때마다 벽과 화덕과 마을의 창을, 닿은 뒤에는 짐을 봅니다.
##   --off     일부러 어긋나게 칩니다(OFFS). --from=hammer 와 함께 쓰면 망치질부터입니다.
##   --broke   금화 없이 숟가락을 받습니다. --from=home 과 함께 쓰면 끝 장면만입니다.
##   --mash    걷는 동안에도 장면 도중에도 아무 키나 마구 누릅니다. --seed=3 은 누르는 차례를 바꿉니다.
##   --again   장면의 곳곳(MOMENTS)에서 멈춤 화면의 "이 맵 처음부터"를 골라, 막 들어섰을 때와 같은지 봅니다. 새 장면이나 새 물건을 더하면 그 순간을 MOMENTS 에, 볼 것을 _looks 에 더합니다.
## --read, --every, --beat, --until 은 town.gd 와 같습니다. 껐다 켜는 시험은 save.gd 의 --part=forge 입니다.

const PURSE := 19
const BROKE := "숟가락 값은 제가 낼게요. 얘 빈털터리예요."
## 박자마다, 차례로 이렇게 칩니다.
##   exact 맞게   edge 봐주는 폭의 끝에 맞춰   early 둘째를 너무 일찍   late 하나만 치고 말기   never 한 번도 치지 않기
##   anyhow 수만 맞게 아무렇게나(두 번 어긋난 뒤)   half 두 번 어긋난 뒤에 하나만 치고 말기   pause 하나 치고, 또 다시 짚어 주는 도중에, 멈춤 화면에 다녀오기
const OFFS := [["pause", "early", "exact"], ["late", "edge"], ["early", "late", "half", "anyhow"], ["never", "pause", "exact"], ["pause", "edge"]]
const SAYS := {"early": "급하다.", "late": "늦다.", "never": "늦다.", "half": "늦다."}      # 나머지는 아무 말도 듣지 않아야 합니다
const RAGGED := [0.12, 2.4, 0.3, 0.9, 0.2, 1.7]
## 이름, 어느 장면인지, 그 순간인지. 말이면 그 말이 나온 때입니다.
const MOMENTS := [
	["꾸러미를 내려놓은 뒤", "twelfth", "되찾아 왔어요."],
	["마지막 칼을 걸고 손을 내리는 동안", "twelfth", "ease"],
	["열두 자루가 다 걸린 뒤", "twelfth", "……만든 날 그대로구먼. 한 번도 안 뽑았어."],
	["불을 붙이러 어두워진 동안", "fire", "black"],
	["불을 풀기를 기다리는 동안", "fire", "light"],
	["불을 쏟아부은 순간", "fire", "roar"],
	["망치를 받고 휘청한 뒤", "fire", "이름이 뭐냐."],
	["풀무를 막 밟은 순간", "hammer", "pedal"],
	["셋째 박자를 따라 칠 때", "hammer", "third"],
	["온 마을이 듣는 동안", "hammer", "far"],
	["리드의 칼을 내미는 동안", "home", "이건 지키라고 만든 칼이다. 그렇게 쓴 놈은 너뿐이야."],
	["장부를 편 동안", "home", "page"],
	["값을 치른 뒤", "home", "우아, 이제 빵도 썰리겠다!"],
	["망치 소리만 남은 어둠", "home", "duet"],
]
const ARROWS: Array[Key] = [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
const KEYS: Array[Key] = [KEY_Q, KEY_Q, KEY_Q, KEY_W, KEY_E, KEY_R, KEY_A, KEY_H, KEY_1, KEY_2, KEY_SPACE, KEY_SHIFT, KEY_ENTER, KEY_I, KEY_TAB, KEY_M, KEY_ESCAPE]

# 맵이 바뀐 뒤에 보려고 적어 둔 것
static var _marks := {}      # 장면 → 그 장면이 끝난 때의 대장간. home 은 맵을 떠나기 직전
static var _purse := 0
static var _slips := 0
static var _lights := 0
static var _said := {}
static var _mashed := 0

var _off := false
var _again := false
var _tries: Array = OFFS.duplicate(true)
var _stuck := 0
var _dress := ""
var _frame := 0


func _init() -> void:
	_title = "FORGE"


func run() -> void:
	var args := OS.get_cmdline_user_args()
	_off = args.has("--off")
	if world.place != "village_night":
		_dawn()
		return
	if args.has("--again"):
		_again = true
		await _start_over()
		return
	world.hero.bag.gold = 0 if args.has("--broke") else PURSE
	_purse = world.hero.bag.gold
	if args.has("--mash"):
		for arg in args:
			if arg.begins_with("--seed="):
				seed(int(arg.trim_prefix("--seed=")))
		_mash()
	if await stands():
		await finish()


func _process(delta: float) -> void:
	super._process(delta)
	if gone() or world.place != "village_night" or town == null or town.stage == null or _again:
		return
	_frame += 1
	for id: String in ["twelfth", "fire", "hammer"]:
		if town.did(id) and not _marks.has(id):
			_marks[id] = _forge()
	if town.playing == "home":
		_marks.home = _forge()
	for line in _heard:
		_said[line] = true
	_slips = town.stage.slips
	var body: Array = world.hero.figure.shown
	if town.playing == "fire" and town.stage._armed and body[0] == "hammer" and body[2] < 9:
		end("FAIL 큰 망치를 들고 서 있어야 하는데 휘두름, %d번째 장(%s)" % [body[2], where()])
	if _dress not in ["", town.folk.smith.figure.who] and not world.ending.covered():
		end("FAIL 대장장이가 옷을 갈아입는 것이 다 보임(%s)" % where())
	_dress = town.folk.smith.figure.who
	if _frame % 20 == 0:
		_lights = maxi(_lights, _lamps())
	_mind_windows()


## 지금 대장간과 마을의 모습.
func _forge() -> Dictionary:
	var stage := town.stage
	return {"wall": stage.hooks.things(), "heat": stage.forge.heat(), "smoke": world.smoke.burning("smithy"), "dark": world.homes.names().filter(func(id: String) -> bool: return world.homes.looks()[id][0] <= 0.0), "covered": world.ending.covered()}


## 지금 화면에 켜져 있는 빛의 수. 땅은 한 장의 그림이라, 엔진의 한도(16)를 넘으면 일부가 땅을 비추지 않습니다.
func _lamps() -> int:
	var half := get_viewport().get_visible_rect().size * 0.5 / world.get_viewport_transform().get_scale()
	var view := Rect2(world.eye() - half, half * 2.0)
	return world.find_children("*", "PointLight2D", true, false).filter(func(lamp: PointLight2D) -> bool:
		var size := lamp.texture.get_size() * lamp.texture_scale
		return lamp.enabled and lamp.energy > 0.0 and lamp.is_visible_in_tree() and view.intersects(Rect2(lamp.global_position - size * 0.5, size))).size()


## 새벽에 닿았습니다. 밤에 적어 둔 것과 들고 온 짐을 봅니다.
func _dawn() -> void:
	if not _marks.has("home"):
		end("FAIL 끝 장면을 보지 않고 넘어감 %s" % [_maps])
		return
	var args := OS.get_cmdline_user_args()
	var bag := world.hero.bag
	var wrong := []
	var whole := Array(args).all(func(arg: String) -> bool: return not arg.begins_with("--from="))
	var swords := []
	swords.resize(11)
	swords.fill("sword")
	if world.place != "inn_morning":
		wrong.append("닿은 곳이 %s" % world.place)
	if whole and _marks.twelfth.wall != swords + ["reed"]:
		wrong.append("칼을 건 뒤의 벽 %s" % [_marks.twelfth.wall])
	if _marks.has("hammer") and not Array(args).has("--from=home") and _marks.hammer.wall != Hooks.household() + ["reed"]:
		wrong.append("망치질 뒤의 벽 %s" % [_marks.hammer.wall])
	if _marks.home.wall != Hooks.household() + [""]:
		wrong.append("떠날 때의 벽 %s" % [_marks.home.wall])
	if not _marks.home.dark.is_empty():
		wrong.append("불이 켜지지 않은 집 %s" % [_marks.home.dark])
	if not _marks.home.covered:
		wrong.append("끝에서 화면이 어두워지지 않음")
	if _marks.home.heat < 0.5 or not _marks.home.smoke:
		wrong.append("화덕 %.1f, 굴뚝의 연기 %s" % [_marks.home.heat, _marks.home.smoke])
	if bag.count("spoon") != 1 or bag.gold != maxi(_purse - 1, 0) or _said.has(BROKE) != (_purse == 0):
		wrong.append("숟가락 %d개, 금화 %d → %d, 리드가 냄 %s" % [bag.count("spoon"), _purse, bag.gold, _said.has(BROKE)])
	if whole and not (_said.has("……다들 자나 봐.") and _said.has("대장간에 불이 켜져 있어.")):
		wrong.append("걸으며 하는 말이 빠짐")
	if _slips != (6 if _off else 0) and not args.has("--mash"):
		wrong.append("어긋난 수 %d" % _slips)
	if _lights > 16:
		wrong.append("한꺼번에 켜진 빛 %d개" % _lights)
	await frames(30)
	shoot("dawn")
	end("OK 새벽에 닿음, %.0f초, 어긋난 것 %d번, 빛은 많아야 %d개%s" % [_clock, _slips, _lights, ", 아무 키나 %d번" % _mashed if _mashed > 0 else ""] if wrong.is_empty() else "FAIL %s" % ", ".join(wrong))


# --- 어긋나게 치기 ---

func _work() -> void:
	var stage := town.stage
	if stage.mode == "light" or not _off:
		await super._work()
		return
	var turn: int = world._data.night.beats.find(stage.beat)
	if _tries[turn].is_empty():
		end("FAIL %d번째 박자가 끝나지 않음(%s)" % [turn, where()])
		return
	var way: String = _tries[turn].pop_front()
	var beat: Array = stage.beat
	var from: float = stage._t
	_heard.erase("급하다.")
	_heard.erase("늦다.")
	if turn == 0 and stage.slips == 0 and world.coach._asked != "beat":
		end("FAIL 첫 박자에 누를 키를 알려 주지 않음")
		return
	await frames(20)
	shoot(way)
	match way:
		"exact", "edge", "anyhow":
			for i in beat.size():
				var gap: float = beat[i] - beat[i - 1] if i > 0 else 0.0
				await _strike(RAGGED[i] if way == "anyhow" and i > 0 else gap + stage._slack(gap) * (0.85 if i % 2 == 1 else -0.85) if way == "edge" and i > 0 else gap)
		"early":
			await _strike(0.0)
			await _strike(beat[1] - stage._slack(beat[1]) - 0.06)
		"late", "half":
			await _strike(0.0)
		"pause":
			await _strike(0.0)
			await frames(5)
			await _rest()
			if not await wait_for("다시 짚는 소리", func() -> bool: return stage.mode == "listen" and stage.bar._taps[0] >= 0.0, 4.0):
				return
			await _rest()
			await frames(3)
			if stage.mode != "listen" or stage.bar._taps[0] >= 0.0:
				end("FAIL 짚어 주는 도중에 멈춤 화면에 다녀왔는데 처음부터 다시 짚지 않음")
				return
	if not await wait_for("박자 뒤의 말", func() -> bool: return stage.mode != "answer", 12.0):
		return
	var word: String = _word()
	shoot(way + "_word")
	if word != SAYS.get(way, "") or (way in ["never", "half"] and stage._t - from < stage.LONG):
		end("FAIL %d번째 박자를 %s 로 치고 '%s' 를 들음, %.1f초 뒤" % [turn, way, word, stage._t - from])
		return
	if way in ["exact", "edge", "anyhow"] and not await wait_for("박자가 끝나 이어지는 망치질", func() -> bool: return stage.mode == "duet", 2.0):
		return


## 멈춤 화면을 열어 두었다가 돌아옵니다.
func _rest() -> void:
	await tap(KEY_ESCAPE)
	if not world.menu.visible:
		end("FAIL 박자를 주고받다가 멈춤 화면이 열리지 않음")
	await frames(200)
	shoot("paused")
	await tap(KEY_ESCAPE)


## 앞에 친 때에서 gap 초 뒤에 칩니다. 게임의 시계로 재므로 멈춤 화면에 있던 동안은 세지 않습니다.
func _strike(gap: float) -> void:
	var stage := town.stage
	while stage.mode == "answer" and stage._t - stage._hit_at < gap - 0.02:      # 누른 것은 다음 장에 닿습니다
		await frames(1)
	_send(KEY_Q, true)
	await frames(2)
	_send(KEY_Q, false)


## 방금 대장장이가 한 말. 없으면 "" 입니다.
func _word() -> String:
	for line: String in SAYS.values():
		if world.speech.showing().has(line) or town.stage._word == line:
			return line
	return ""


# --- 마구 누르기 ---

func _mash() -> void:
	while not gone():
		var talking := world.dialog.open and randf() < 0.7      # 말을 읽지 않고 빨리 넘기는 사람
		await frames(randi_range(1, 4 if talking else 16))
		if gone():
			return
		var keys := KEYS + ARROWS if world.over else KEYS      # 방향키는 장면 도중에만 누릅니다. 걷는 동안에는 시험이 걷게 하고 있습니다
		var key := KEY_Q if talking else keys[randi() % keys.size()]
		if get_tree().paused and key in ARROWS + [KEY_ENTER, KEY_ESCAPE, KEY_I, KEY_TAB, KEY_M]:      # 창은 아래에서 닫습니다
			continue
		_mashed += 1
		_send(key, true)
		await frames(randi_range(1, 4))
		_send(key, false)
		if gone() or not get_tree().paused:
			continue
		await frames(randi_range(6, 60))
		await _close_all()


## 열린 창을 저마다의 키로 닫습니다.
func _close_all() -> void:
	for row: Array in [[world.menu, KEY_ESCAPE], [world.bag_window, KEY_I], [world.map_window, KEY_M]]:
		if row[0].visible:
			_send(row[1], true)
			await frames(2)
			_send(row[1], false)
			await frames(4)


## 장면 도중에 가방이나 지도가 열리거나, 창이 겹치거나, 아무 창도 없이 멈춰 있으면 잘못입니다.
func _mind_windows() -> void:
	var open := [world.menu, world.bag_window, world.map_window].filter(func(window: CanvasLayer) -> bool: return window.visible)
	if open.size() > 1:
		end("FAIL 창이 겹쳐 열림(%s)" % where())
	elif world.over and (world.bag_window.visible or world.map_window.visible):
		end("FAIL 장면 도중에 가방이나 지도가 열림(%s)" % where())
	_stuck = _stuck + 1 if get_tree().paused and open.is_empty() else 0
	if _stuck == 20:
		end("FAIL 창이 없는데 멈춰 있음(%s)" % where())


# --- 처음부터 다시 ---

func _start_over() -> void:
	await frames(40)
	world.hero.bag.gold = PURSE
	Passage.brought = world.passage.belongings()      # 처음부터를 고르면 돌아갈 짐
	Passage.brought.map = world.place
	var fresh := _looks()
	var bad := 0
	for row: Array in MOMENTS:
		_jump(row[1])
		if not await _reach(row[2]):
			end("FAIL %s 까지 가지 못함(%s)" % [row[0], where()])
			return
		shoot("moment")
		world.menu.restart.emit()
		await frames(40)
		shoot("again")
		var now := _looks()
		var off := fresh.keys().filter(func(id: String) -> bool: return fresh[id] != now[id])
		print("FORGE %s 처음부터: %s" % [row[0], "같음" if off.is_empty() else ", ".join(off.map(func(id: String) -> String: return "%s %s → %s" % [id, fresh[id], now[id]]))])
		bad += int(not off.is_empty())
	end("%s %d곳에서 처음부터, %.0f초" % ["OK" if bad == 0 else "FAIL %d곳이 다름," % bad, MOMENTS.size(), _clock])


## 이어 하기처럼 장면 id 의 바로 앞에서 다시 엽니다.
func _jump(id: String) -> void:
	var order := ["asleep", "lamp", "twelfth", "fire", "hammer", "home"]
	town.story().get_or_add("done", {})[world.place] = order.slice(0, order.find(id))
	world.begin(world.fight)
	if id == "twelfth":
		world.hero.position = Vector2(2300, 2700)


func _reach(when: String) -> bool:
	var stage := town.stage
	_heard.clear()
	var sec := 150.0
	while sec > 0.0:
		await frames(1)
		sec -= 1.0 / 60.0
		match when:
			"black":
				if world.ending.covered() and town.playing == "fire":
					return true
			"light":
				if stage.mode == "light":
					return true
			"ease":
				if town.folk.smith.motion == "hang" and town.folk.smith.hold == 14:
					return true
			"roar":
				if stage.forge.heat() > 2.0:
					return true
			"pedal":
				if stage._pressed:
					return true
			"third":
				if stage.mode == "answer" and stage.beat == world._data.night.beats[2]:      # 하나만 치고, 다음 것을 기다리는 동안입니다
					await _strike(0.0)
					await frames(6)
					return true
			"far":
				if stage.mode == "duet" and world.ending.zoom < 0.4:
					return true
			"page":
				if town.ledger.full():
					return true
			"duet":
				if stage.mode == "duet" and town.playing == "home":
					return true
			_:
				if world.dialog.showing() == when:
					return true
		if world.dialog.open and world.dialog.full() and not world.dialog.passed or town.ledger.full() and not town.ledger.passed:
			await tap(KEY_Q)
		elif stage.mode in ["light", "answer"]:
			await super._work()
	return false


func _looks() -> Dictionary:
	var stage := town.stage
	var hero := world.hero
	var folk := {}
	for id: String in town.folk:
		var one: Traveler = town.folk[id]
		if one.visible:
			folk[id] = [one.figure.who, one.motion, one.hold, one.get_child_count(), one.modulate.a] + ([] if one.following else [one.position.round()])
	return {
		"벽": stage.hooks.things(), "화덕": stage.forge.heat(), "달군 쇠": stage.forge._iron.visible, "연기": world.smoke.burning("smithy"), "등잔": stage._oil.enabled, "걸상": stage._stool.visible, "꾸러미": [hero.burden, stage._bundle == null],
		"어둠": world.ending.visible, "카메라": [world.ending.zoom, town.gaze], "하는 것": stage.mode, "막대": stage.bar.up, "안내": world.coach._asked, "장부": town.ledger.up, "대화": world.dialog.open,
		"주인공": [hero.figure.who, hero.held, hero.sheathed, hero.staged, hero.position.round(), hero.modulate.a], "사람": folk,
		"집": world.homes.looks(), "하늘": world.daylight.hour, "곡": Sound.music_id, "이어지는 소리": Sound._loops.keys(), "낮춘 소리": Sound._soft_want, "짐": [hero.bag.gold, hero.bag.count("spoon")],
	}
