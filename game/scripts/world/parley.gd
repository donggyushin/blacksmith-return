class_name Parley
extends Node
## 나루터에 닿아 오크들과 손을 잡기까지(기획서 4.7.3 의 「나루터의 새 구성」). 그 뒤의 퍼즐은 ferry.gd 이고, 여기는 그 앞의 세 마디(Ferry 의 beat)입니다.
## meet: 불 곁에 앉은 엘프와 안절부절못하는 성직자를 만나, 배는 셋이 타야 뜨고 넷이서는 하나가 남는다는 것을 듣습니다.
## wait: 조작이 돌아옵니다. 구운 버섯을 받아먹거나 그냥 기다리다 보면 쿵 쿵 발소리가 들립니다.
## orcs: 돌문에서 오크 넷이 나와 넷과 넷이 마주 섭니다. 서로 달려드는 순간 리드가 사이로 뛰어들어 막고, 손을 잡으면 퍼즐(load)이 시작됩니다.
## 대사와 설 자리는 맵 json 의 ferry 의 meet, wait, clash(tools/art/ferry.py)이고, 말하기 전에 일어나는 일은 _act 에 있습니다. 카메라와 검은 띠는 Ending 의 것을 빌려 씁니다.

const OURS := ["hero", "reed", "elf", "priest"]
const ORCS := ["axe", "boss", "club", "runt"]      # 돌문에서 나오는 차례
const PACE := 125.0          # 성직자가 안절부절 오가는 빠르기
const MARCH := 190.0         # 오크들이 걸어 나오는 빠르기
const APART := 0.68          # 앞 오크가 나온 뒤 다음 오크가 나오기까지
const HALF := 24.0           # 마주 서서 다가서는 반걸음과
const SIDLE := 62.0          # 그 빠르기
const RUSH := 430.0          # 서로 달려드는 빠르기
const DARE := 640.0          # 그 사이로 달려오는 리드의 빠르기
const DIRT := [Color("e9dabb"), Color("cdb48d"), Color("b49a76")]      # 멈추며 이는 흙먼지
const FROZEN := {"axe": 0, "boss": 3, "club": 5, "runt": 7}      # 달려들다 딱 멈춘 장(run.png). 보폭이 가장 큰 장입니다
const GUARD := ["sweep", 1]          # 주인공이 대검을 세워 든 자세와
const RAISED := ["overhead", 10]     # 머리 위로 치켜든 자세(hero_great)
const SHEETS := [["priest", "panic"], ["priest", "run"], ["orc_axe", "walk"], ["orc_boss", "walk"], ["orc_club", "walk"], ["orc_runt_hug", "idle"], ["orc_runt_hug", "walk"], ["orc_axe", "roar"], ["hero_great", "sweep"], ["hero_great", "overhead"],
	["elf", "walk"], ["elf", "run"], ["orc_axe", "run"], ["orc_boss", "run"], ["orc_club", "run"], ["orc_runt_pot", "idle"], ["orc_runt_pot", "run"], ["orc_runt_open", "idle"], ["reed", "stop"]]      # 이 장면에서 처음 쓰는 시트. 손을 잡기 전까지 뒤에서 하나씩 읽어 둡니다
const POT := Vector2(26, -57)        # 동쪽을 보는 졸개 오크가 안은 냄비의 뚜껑 자리(발에서 잰 것)
const DROP := 0.3            # 뚜껑이 땅에 떨어지기까지
const FED := 3.7             # 버섯을 받아먹고 말을 나누는 시간
const AGAIN := 1.5           # 발소리까지 들은 판을 이어하면 이만큼 뒤에 다시 들립니다
const SECOND := 0.95         # 첫 발소리에서 둘째 발소리까지
const WARM := Color(1.0, 0.975, 0.91)      # 기다리는 동안의 볕과
const TENSE := Color(0.84, 0.86, 0.95)     # 마주 선 동안의 빛. 맵의 빛에 곱합니다
const TALK := 43.0           # 대화 창이 뜨면 보이는 가운데가 화면에서 이만큼 올라갑니다
const COUNTED := [["하나", ["boss"]], ["둘", ["axe"]], ["많이", ["club", "runt"]], ["하나", ["hero"]], ["둘", ["reed"]], ["많이", ["elf", "priest"]]]      # 대장 오크가 세는 말과, 그때 세는 사람

var world: Fight
var ferry: Ferry
## 구운 버섯을 받아먹었는지와, 발소리가 들렸는지. 저장했다가 이어합니다.
var ate := false
var came := false
## 대장 오크가 센 사람(이름 → 센 말). 머리 위에 금빛 표가 뜹니다(ferry_panel.gd).
var counted := {}

var _rules := {}
var _folk := {}
var _t := 0.0                # 기다린 시간
var _fed := 0.0              # 버섯을 받아먹은 뒤의 시간
var _boom := -1.0            # 첫 발소리가 난 뒤의 시간. 음수면 아직입니다
var _chats := 0              # 기다리며 나눈 말의 수
var _end := 0                # 성직자가 간 쪽(meet 의 fret)
var _rest := 0.0
var _front := Vector2.ZERO   # 연출에서 주인공이 다 걷고 볼 쪽
var _last := ""              # 바로 앞에 말한 사람. 다음 사람은 이 사람을 보며 말합니다
var _eyes := ""              # 말하는 사람 대신 모두가 쳐다볼 사람
var _free := true            # 말하는 사람을 돌아보는지. 넷과 넷이 마주 선 동안에는 저마다 맞은편만 봅니다
var _jump := 0.0             # 불판의 꼬치가 튀는 정도
var _tuned := false          # 곡을 바꾸었는지
var _cold: Array = []        # 아직 읽지 않은 시트
var _sun: Tween
var _pan: Tween
var _grill := Prop.new()
var _smell := Node2D.new()
var _skewer := Sprite2D.new()
var _lid := Sprite2D.new()
var _chalk := Sprite2D.new()


## 불판과, 성직자가 나중에 그을 금을 놓습니다.
func setup(ferry_: Ferry, rules: Dictionary) -> void:
	ferry = ferry_
	world = ferry.world
	_rules = rules
	_folk = ferry.folk
	var people := world.people_layer()
	people.add_child(_grill)
	_grill.setup("grill", Fight._point(rules.grill), false)
	world.props.append(_grill)
	world._patched = false
	var fire := Flame.column(_grill.position + Vector2(0, 2), 25.0, 52.0)
	fire.power = 1.0
	people.add_child(fire)
	_smell.position = _grill.position + Vector2(0, 3)
	_smell.draw.connect(_paint_smell)
	people.add_child(_smell)
	for row: Array in [[_skewer, "skewer"], [_lid, "lid"]]:
		row[0].texture = load(SkyBoat.ART % row[1])
		row[0].visible = false
		people.add_child(row[0])
	_chalk.texture = load(SkyBoat.ART % "chalk")
	_chalk.centered = false
	_chalk.region_enabled = true
	world.floor_layer().add_child(_chalk)


## 아직 둘만 기다리고 있는 나루터로 되돌립니다. 오크들도 금도 없습니다.
func reset() -> void:
	ate = false
	came = false
	counted.clear()
	_t = 0.0
	_fed = 0.0
	_boom = -1.0
	_chats = 0
	_end = 0
	_rest = 0.0
	_front = Vector2.ZERO
	_last = ""
	_eyes = ""
	_free = true
	_jump = 0.0
	_cold = SHEETS.duplicate()
	for tween: Tween in [_sun, _pan]:
		if tween:
			tween.kill()
	world.sky.color = world.dusk
	if _tuned:
		_tuned = false
		world.play_map_music()
	_skewer.visible = false
	_lid.visible = false
	_draw_chalk(0.0)
	for id: String in ORCS:
		_folk[id].visible = false
		_folk[id].z_index = 0
		_folk[id].modulate.a = 1.0
	_folk.elf.put(Fight._point(_rules.meet.elf))
	_folk.elf.motion = "sit"
	_folk.elf.facing = Vector2(-0.7, 0.7)
	_folk.priest.put(Fight._point(_rules.meet.fret[0]))


## 이미 손을 잡은 판입니다. 금은 그어져 있습니다.
func settled() -> void:
	_cold.clear()
	_draw_chalk(1.0)


## 기다리던 판을 이어합니다. 만난 자리에서 다시 기다립니다.
func resume(was: Dictionary) -> void:
	ate = was.ate
	came = was.came
	var hero := world.hero
	hero.position = Fight._point(_rules.meet.stand)
	hero.facing = Vector2(1, -0.2).normalized()
	_folk.reed.put(Fight._point(_rules.meet.side))
	_wait_here()
	world.cut_to(ferry.view())


## 저장에 적을 것. 기다리는 동안에만 있습니다.
func notes() -> Dictionary:
	return {"wait": true, "ate": ate, "came": came} if ferry.beat == "wait" else {}


# --- 매 프레임 ---

func step(dt: float) -> void:
	if not _cold.is_empty() and Figure.warm(_cold[0][0], _cold[0][1]):
		_cold.pop_front()
	_jump = maxf(0.0, _jump - dt * 3.4)
	_grill.nudge(Vector2(0, -roundf(8.0 * sin(PI * _jump))))
	_smell.queue_redraw()
	for id: String in ORCS:
		if _folk[id].z_index > 0 and _folk[id].position.y > _rules.clash.gate.foot[1] - 20.0:      # 계단을 다 내려왔습니다
			_folk[id].z_index = 0
	if ferry.beat in ["arrive", "wait"] and _boom < 0.0:
		_fret(dt)
	if ferry.beat == "wait":
		_mind_wait(dt)
	elif _front != Vector2.ZERO and ferry._road.is_empty():
		world.hero.facing = _front


## 성직자가 비석과 선착장 사이를 안절부절 오가며, 끝에 닿을 때마다 서쪽 길을 내다봅니다.
func _fret(dt: float) -> void:
	var priest: Traveler = _folk.priest
	if not priest.idle():
		return
	_rest -= dt
	if _rest > 0.0:
		return
	_rest = 1.1
	_end = 1 - _end
	priest.walk(Fight._point(_rules.meet.fret[_end]), PACE, func() -> void: priest.facing = Vector2(-1.0, 0.3).normalized())


func _mind_wait(dt: float) -> void:
	if _boom >= 0.0:
		_boom += dt
		if _boom > SECOND:
			_storm()
		return
	_t += dt
	if ate:
		_fed += dt
	else:
		var chat: Array = _rules.wait.chat
		if _chats < chat.size() and _t > chat[_chats][0] and not came:
			_bubble(chat[_chats][1], chat[_chats][2])
			_chats += 1
	var due: bool = _t > AGAIN if came else (_fed > FED if ate else _t > _rules.wait.sec)
	var area: Array = _rules.wait["in"]
	if due and Rect2(area[0], area[1], area[2] - area[0], area[3] - area[1]).has_point(world.hero.position):
		_first_step()


## 어디선가 쿵. 아직 돌아다닐 수 있습니다.
func _first_step() -> void:
	came = true
	_boom = 0.0
	_stomp(0.35)
	world.speech.clear()
	var priest: Traveler = _folk.priest
	priest.halt()
	priest.facing = Vector2(-1.0, 0.2).normalized()
	priest.leap(priest.position, Callable(), 24.0, 0.26)
	ferry._write_down()


func _stomp(loud: float) -> void:
	Sound.play("chief_land", lerpf(-14.0, -3.0, loud), 0.05)
	world.shake(lerpf(1.5, 7.0, loud))
	_jump = 1.0


func _bubble(id: String, text: String) -> void:
	world.speech.say(ferry._who(id), text, 0.01, Speech.reading(text), "" if id == "hero" else _folk[id].title)


# --- 기다리는 동안의 손짓 ---

## 지금 공격 키로 할 수 있는 일. 버섯을 받아먹거나 비석을 읽습니다.
func offer() -> Dictionary:
	var hero := world.hero.position
	if not ate and _boom < 0.0 and minf(Rules.span(_folk.elf.position - hero), Rules.span(_grill.position - hero) - 30.0) < Ferry.REACH:
		return {"do": "eat", "who": "elf"}
	if Rules.span(Fight._point(_rules.stele) - hero) < Ferry.STONE:
		return {"do": "sign", "who": "stele"}
	return {}


## 엘프가 구운 버섯 꼬치를 건넵니다.
func treat() -> void:
	var run := ferry._run
	var hero := world.hero
	var elf: Traveler = _folk.elf
	ate = true
	world.speech.clear()
	elf.look_at_spot(hero.position)
	hero.facing = Vector2(signf(elf.position.x - hero.position.x + 0.1), 0.2).normalized()      # 먹는 얼굴이 보이게 옆으로 섭니다
	Sound.play("roll", -10.0)
	_skewer.visible = true
	_skewer.modulate.a = 1.0
	_skewer.scale = Vector2.ONE
	var hand := elf.position + Vector2(signf(hero.position.x - elf.position.x) * 26.0, -62.0)
	var fly := _skewer.create_tween()
	fly.tween_method(func(x: float) -> void:
		_skewer.position = Vector2(lerpf(hand.x, hero.position.x, x), maxf(hand.y, hero.position.y) + 1.0)
		_skewer.offset = Vector2(0, lerpf(hand.y, hero.position.y - 196.0, x) - _skewer.position.y - 46.0 * sin(PI * x)), 0.0, 1.0, 0.42)
	if not await ferry._wait(0.62, run):
		return
	hero.hp = minf(Rules.HERO.hp, hero.hp + _rules.wait.heal)
	world.glow(hero.position)
	Sound.play("potion", -4.0)
	ferry._write_down()
	fly = _skewer.create_tween()
	fly.tween_property(_skewer, "offset:y", 40.0, 0.18).as_relative().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)      # 얼굴로 쏙
	fly.parallel().tween_property(_skewer, "scale", Vector2(0.5, 0.5), 0.18)
	fly.tween_callback(func() -> void: _skewer.visible = false)
	var line: Array = _rules.wait.treat
	_bubble(line[0][0], line[0][1])
	if await ferry._wait(1.5, run):
		_bubble(line[1][0], line[1][1])


# --- 1. 만남 ---

func meet() -> void:
	ferry._run += 1
	var run := ferry._run
	var scene: Dictionary = _rules.meet
	ferry.beat = "meet"
	world.over = true
	world.hero.enter("idle")
	world.ending.open(0.45)
	ferry._gaze = Fight._point(scene.boat)
	_send(scene.stand, Vector2(1.0, -0.1))
	_folk.reed.walk(Fight._point(scene.side), 260.0)
	if not await ferry._wait(0.4, run) or not await _converse(scene.talk, run):
		return
	_front = Vector2.ZERO
	ferry._road.clear()
	_let_go()
	world.ending.finish()
	world.over = false
	_wait_here()
	ferry._write_down()


## 불 곁에서 기다립니다. 볕이 조금 따뜻해집니다.
func _wait_here() -> void:
	ferry.beat = "wait"
	_t = 0.0
	_folk.priest.motion = ""
	_folk.reed.tag_along()
	_rest = 1.2
	_sun_to(WARM, 5.0, 0.8)


# --- 2. 오크들 ---

## 쿵, 더 크게. 모두 서쪽 돌문을 봅니다.
func _storm() -> void:
	ferry._run += 1
	var run := ferry._run
	ferry.beat = "orcs"
	world.over = true
	world.hero.enter("idle")
	world.speech.clear()
	world.ending.open(0.4)
	_tuned = true
	world.play_tune(_rules.clash.music, 0.5)
	_sun_to(TENSE, 1.4)
	_stomp(1.0)
	_free = false
	_folk.reed.halt()
	_folk.reed.following = false
	if world.hero.owned.has("great") and world.hero.held != "great":      # 졸개 오크가 반하는 것도, 마주 설 때 드는 것도 대검입니다
		world.hero.wield("great")
	if not await _converse(_rules.clash.talk, run):
		return
	_join_hands()


## 손을 잡았습니다. 저마다 퍼즐의 자리에 서고, 졸개 오크는 대검 곁에 붙어 있습니다.
func _join_hands() -> void:
	var runt: Traveler = _folk.runt
	_front = Vector2.ZERO
	_draw_chalk(1.0)
	_lid.visible = false
	runt.held = ""
	runt.glee = 0.0
	runt.tag_along()
	_folk.elf.motion = ""
	for one: Traveler in _folk.values():
		if one != runt and (not one.idle() or one.position.distance_to(one.home) > 4.0):      # 말을 빨리 넘겨 아직 가는 중이어도, 하려던 일은 잊고 제자리로만 갑니다
			_go_home(one)
	_let_go()
	world.ending.finish()
	world.over = false
	ferry.beat = "load"
	ferry._write_down()


# --- 말 ---

## 대화 창으로 말을 나눕니다. 줄마다 말하기 전에 일어나는 일(_act)이 먼저입니다. 모든 말은 누르면 넘어갑니다.
func _converse(talk: Array, run: int) -> bool:
	for line: Array in talk:
		_eyes = ""
		if line.size() > 2 and not await _act(line[2], line, run):
			return false
		_attend(line[0])
		world.speech.clear()
		world.dialog.say(line[0], line[1])
		while not world.dialog.passed:
			await get_tree().process_frame
			if run != ferry._run:
				return false
		_last = line[0]
	world.dialog.close()
	return true


## 말하는 사람은 앞서 말한 사람을, 나머지는 말하는 사람을 봅니다. _eyes 를 적어 두면 모두가 그 사람을 봅니다.
func _attend(id: String) -> void:
	if not _free:
		return
	for other: String in OURS + ORCS:
		var to := id
		if other == id:
			to = _eyes if _eyes != "" else (_last if _last not in ["", id] else "hero")
		elif _eyes not in ["", other]:
			to = _eyes
		var who := ferry._who(other)
		var at := ferry._who(to).position
		if not who.visible or at.distance_to(who.position) < 4.0 or (ORCS.has(other) and who.position.distance_to(_folk[other].home) < 4.0):      # 퍼즐의 자리로 돌아간 오크는 앞을 봅니다
			continue
		if other == "hero":
			if world.hero.staged == "":      # 대검을 겨눈 동안에는 오크들 쪽만 봅니다
				_front = (at - who.position).normalized()
		elif (who as Traveler).idle() and who.get("motion") != "stop":
			(who as Traveler).look_at_spot(at)


## 말하기 전에 일어나는 일.
func _act(what: String, line: Array, run: int) -> bool:
	var scene: Dictionary = _rules.clash
	var hero := world.hero
	var priest: Traveler = _folk.priest
	var elf: Traveler = _folk.elf
	var reed: Traveler = _folk.reed
	var runt: Traveler = _folk.runt
	match what:
		# 만남
		"wave":      # 사람이 온 것을 본 성직자가 두 손을 내밀고 폴짝거리며 달려옵니다
			world.dialog.close()
			_see(_rules.meet.look, _rules.meet.size, 0.7)
			priest.motion = "panic"
			priest.glee = 1.0
			priest.walk(Fight._point(_rules.meet.priest))
			return await ferry._wait(0.3, run)
		"sigh":
			priest.motion = ""
			priest.glee = 0.0
		"count":
			_look_round(reed, ["elf", "priest", "hero"], run)
		"eyes":
			_eyes = "priest"
		"me":
			priest.leap(priest.position, Callable(), 30.0, 0.28)
		# 오크들
		"march":
			_push(scene.gate.look[0], scene.gate.look[1], scene.gate.size, 2.2)
			for id: String in ["reed", "priest"]:
				_folk[id].walk(Fight._point(scene.first[id]), Traveler.RUN, _turn_west.bind(_folk[id]))
			elf.facing = Vector2(-1.0, 0.1).normalized()
			_send(scene.first.hero, Vector2.LEFT)
			_tramp(run)
			for id: String in ORCS:
				_come_out(_folk[id])
				if not await ferry._wait(APART, run):
					return false
			if not await ferry._until(_folk.axe.idle, 1.5, run):
				return false
			_roar(_folk.axe)
			return await ferry._wait(0.25, run)
		"ours":
			_folk.axe.rage = 0.0
			_see(scene.ours, 1.1, 0.5)
			priest.scared = true
		"theirs":      # 쿵쿵 걸어와 우리 앞에 멈춰 섭니다
			_see(scene.theirs, 1.1, 0.5)
			for id: String in ORCS:
				_folk[id].walk(Fight._point(scene.first[id]), 260.0, func() -> void: _folk[id].facing = Vector2(1.0, 0.1).normalized())
		"face":      # 우리는 선착장 쪽으로 물러나 한 줄로, 오크들도 한 줄로 마주 섭니다
			world.dialog.close()
			_see([scene.look[0], scene.look[1] + TALK / world.scale_at(1.0)], 1.0, 0.5)
			elf.motion = ""
			priest.scared = false
			_line_up(scene.line, Traveler.RUN, 200.0)
			if not await ferry._wait(0.75, run):
				return false
			_tally(line[1], run)
		"burst":
			return await _burst(run)
		"ease":      # 치켜든 것들이 내려오고, 졸개 오크는 뚜껑을 주우러 갑니다
			_free = true
			Sound.stop_loop(1.4)
			_see([scene.look[0], scene.look[1] + TALK / world.scale_at(1.0)], 1.0, 0.7)
			for id: String in ORCS + ["priest"]:
				_folk[id].held_still = []
			hero.staged = GUARD[0]
			hero.staged_frame = GUARD[1]
			runt.walk(Fight._point(scene.lid) + Vector2(-26, 4), Traveler.RUN, func() -> void:
				_lid.visible = false
				runt.held = "catch"
				Sound.play("pot_clang", -16.0, 0.2))
		"lower":
			hero.staged = ""
			reed.motion = ""
		"agree":      # 볕과 나루터의 곡이 돌아옵니다
			_sun_to(Color.WHITE, 1.6)
			_tuned = false
			world.play_map_music()
		"part":      # 저마다 퍼즐의 자리로 갑니다
			_see(scene.after, 1.0, 0.9)
			_send(scene.start, Vector2(0.4, 1.0))
			reed.walk(Fight._point(scene.beside), 300.0)
			priest.walk(_chalk_at(0.0))
			for id: String in ORCS:
				_go_home(_folk[id])
		"chalk":
			_mark_line(run)
		"sit":      # 엘프는 막 그은 금 위에 가서 앉습니다
			elf.walk(elf.home, 220.0, func() -> void:
				elf.motion = "sit"
				elf.facing = Vector2(-0.7, 0.7))
		"grab":      # 졸개 오크가 대검에 달라붙습니다
			world.dialog.close()
			if not await ferry._until(ferry._road.is_empty, 2.5, run):
				return false
			_free = false
			runt.held = ""
			runt.walk(hero.position + Vector2(-40, 24))
			if not await ferry._until(runt.idle, 2.5, run):
				return false
			runt.glee = 1.0
			_front = Vector2(-0.8, 0.6)
			reed.look_at_spot(hero.position)
			return await ferry._wait(0.5, run)
	return true


# --- 일촉즉발 ---

## 바람 소리만 남은 정적 → 반걸음씩 → 졸개 오크의 냄비 뚜껑이 떨어져 쨍그랑 → 모두 놀라 달려들고 → 리드가 사이에 뛰어들어 딱 멈춥니다.
func _burst(run: int) -> bool:
	var scene: Dictionary = _rules.clash
	var hero := world.hero
	var reed: Traveler = _folk.reed
	var runt: Traveler = _folk.runt
	world.dialog.close()
	counted.clear()
	if not await ferry._until(func() -> bool: return ferry._road.is_empty() and _folk.values().all(func(one: Traveler) -> bool: return one.idle()), 2.0, run):      # 말을 빨리 넘겼으면 다 설 때까지
		return false
	Sound.stop_music(0.35)
	Sound.loop("wind_hush", -7.0)
	_push(scene.look, scene.close, scene.size, 1.9)
	if not await ferry._wait(0.7, run):
		return false
	for id: String in ORCS:
		_folk[id].walk(_folk[id].position + Vector2(HALF, 0), SIDLE)
	if not await ferry._wait(0.4, run):
		return false
	var tense := create_tween()
	tense.tween_property(hero, "position", hero.position + Vector2(-HALF, 0), 0.35).set_trans(Tween.TRANS_SINE)
	if not await ferry._wait(0.5, run):
		return false
	# 벌벌 떨던 졸개 오크의 냄비에서 뚜껑이 미끄러집니다. 그것만 바짝 보다가
	_snap(runt.position + Vector2(26, -46), 2.0)
	runt.scared = true
	Sound.play("pot_clang", -20.0, 0.3)
	if not await ferry._wait(0.4, run):
		return false
	runt.held = "open"
	_drop_lid(runt)
	if not await ferry._wait(DROP, run):
		return false
	runt.scared = false
	Sound.play("pot_clang", 5.0, 0.0)
	Sound.stop_loop(0.2)
	world.shake(4.0)
	if not await ferry._wait(0.13, run):
		return false
	# 모두 펄쩍 뜁니다
	_snap(Fight._point(scene.close), scene.size)
	runt.held = "lid"
	for id: String in ORCS + ["priest"]:
		var one: Traveler = _folk[id]
		one.leap(one.position, Callable(), 26.0, 0.24)
	hero.staged = RAISED[0]
	hero.staged_frame = RAISED[1]
	reed.walk(Fight._point(scene.dash), DARE, func() -> void: reed.leap(Fight._point(scene.stop), Callable(), 70.0, 0.27))
	if not await ferry._wait(0.25, run):
		return false
	# 우르르
	for id: String in ORCS:
		_folk[id].walk(Fight._point(scene.rush[id]), RUSH)
	Sound.play("chief_land", -4.0, 0.1)
	tense = create_tween()
	tense.tween_property(hero, "position", Fight._point(scene.rush.hero), 0.24)
	if not await ferry._until(func() -> bool: return reed.idle(), 1.0, run):
		return false
	# 딱
	reed.motion = "stop"
	reed.facing = Vector2.DOWN
	for id: String in ORCS:
		var one: Traveler = _folk[id]
		one.halt()
		one.facing = Vector2.RIGHT
		one.held_still = ["run", FROZEN[id]]
		world.splash(one.position + Vector2(36, -4), Vector2.RIGHT, 16, 0.8, DIRT)
	_folk.priest.held_still = ["panic", 3]
	_folk.priest.facing = Vector2.LEFT
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
		world.splash(reed.position + way * 16.0, way, 16, 0.8, DIRT)
	world.dust(reed.position, 24)
	world.splash(hero.position + Vector2(-36, -4), Vector2.LEFT, 14, 0.8, DIRT)
	Sound.play("great_land", -2.0)
	world.shake(9.0)
	_see([scene.close[0], scene.close[1] + TALK / world.scale_at(scene.size)], scene.size, 0.2)
	return await ferry._wait(0.3, run)


## 졸개 오크가 안은 냄비에서 뚜껑이 미끄러져 떨어지고, 튀며 굴러가 눕습니다.
func _drop_lid(runt: Traveler) -> void:
	var from := runt.position + Vector2(POT.x, 6)
	var land := from + Vector2(18, 0)
	var to := Fight._point(_rules.clash.lid)
	_lid.visible = true
	_lid.create_tween().tween_method(func(t: float) -> void:
		var fall := minf(t / DROP, 1.0)
		var roll := clampf((t - DROP) / 0.65, 0.0, 1.0)      # 땅에 닿은 뒤에 굴러간 만큼
		var up := (6.0 - POT.y) * (1.0 - fall * fall) + 30.0 * absf(sin(roll * PI * 2.0)) * (1.0 - roll)
		_lid.position = from.lerp(land, fall).lerp(to, roll)
		_lid.offset = Vector2(0, -6.0 - up)
		_lid.rotation = 0.9 * fall * cos(roll * 15.0) * (1.0 - roll), 0.0, DROP + 0.65, DROP + 0.65)


# --- 자리와 카메라 ---

## 카메라가 그 자리로 갑니다. size 는 크기, sec 는 그 크기가 되는 시간입니다.
func _see(at: Array, size: float, sec: float) -> void:
	_let_go()
	ferry._gaze = Fight._point(at)
	_pan = create_tween()
	_pan.tween_property(world.ending, "zoom", size, sec).set_trans(Tween.TRANS_SINE)


## 카메라가 from 에서 to 로 sec 초에 걸쳐 천천히 다가갑니다.
func _push(from: Array, to: Array, size: float, sec: float) -> void:
	_see(from, size, sec)
	_pan.parallel().tween_property(ferry, "_gaze", Fight._point(to), sec).set_trans(Tween.TRANS_SINE)


## 카메라가 한순간에 옮겨 갑니다.
func _snap(at: Vector2, size: float) -> void:
	_let_go()
	ferry._gaze = at
	world.cut_to(at)
	world.ending.zoom = size


## 카메라를 놓아줍니다.
func _let_go() -> void:
	if _pan:
		_pan.kill()
	ferry._gaze = Vector2.INF


func _sun_to(tint: Color, sec: float, after := 0.0) -> void:
	if _sun:
		_sun.kill()
	_sun = create_tween()
	if after > 0.0:      # 앞의 연출이 닫히며(Ending._reset) 빛을 되돌린 뒤에
		_sun.tween_interval(after)
	_sun.tween_property(world.sky, "color", world.dusk * tint, sec)


## 주인공이 걸어가 front 쪽을 봅니다.
func _send(at: Array, front: Vector2) -> void:
	ferry._road = world.way_to(world.hero.position, Fight._point(at))
	_front = front.normalized()


func _turn_west(one: Traveler) -> void:
	one.facing = Vector2.LEFT


## 제자리로 돌아가 앞을 봅니다.
func _go_home(one: Traveler) -> void:
	one.walk(one.home, Traveler.RUN, func() -> void: one.facing = Vector2.DOWN)


## 네 사람씩 마주 섭니다.
func _line_up(row: Dictionary, ours: float, orcs: float) -> void:
	for id: String in _folk:
		var one: Traveler = _folk[id]
		var mine: bool = OURS.has(id)
		one.walk(Fight._point(row[id]), ours if mine else orcs, func() -> void: one.facing = Vector2.LEFT if mine else Vector2.RIGHT)
	_send(row.hero, Vector2.LEFT)
	_raise_when_there()


## 주인공이 제자리에 서면 대검을 세워 듭니다.
func _raise_when_there() -> void:
	var run := ferry._run
	if await ferry._until(ferry._road.is_empty, 3.0, run):
		world.hero.facing = Vector2.LEFT
		world.hero.staged = GUARD[0]
		world.hero.staged_frame = GUARD[1]
		Sound.play("swing_heavy", -10.0)


## 돌문의 계단 위에서 걸어 내려옵니다. 문의 그림에 가려지지 않게 그동안만 앞에 그리고, 문 안의 어둠에서 서서히 드러납니다.
func _come_out(one: Traveler) -> void:
	var gate: Dictionary = _rules.clash.gate
	one.put(Fight._point(gate.from))
	if one.id == "runt":
		one.held = "catch"      # 뚜껑을 덮은 냄비를 안고 옵니다
	one.z_index = 1
	one.modulate.a = 0.0
	one.create_tween().tween_property(one, "modulate:a", 1.0, 0.35)
	one.tread([Fight._point(gate.foot), Fight._point(gate.file[one.id])], MARCH, func() -> void: one.facing = Vector2(1.0, 0.5).normalized())


## 오크들이 걷는 동안 쿵쿵 울립니다.
func _tramp(run: int) -> void:
	while ferry.beat == "orcs" and not _free and not counted.has("boss"):
		if ORCS.any(func(id: String) -> bool: return _folk[id].visible and not _folk[id].idle()):
			Sound.play("chief_land", -11.0, 0.12)
			world.shake(2.4)
		if not await ferry._wait(0.36, run):
			return


func _roar(one: Traveler) -> void:
	one.halt()
	one.facing = Vector2.DOWN
	one.rage = 1.0
	Sound.play("boat_fright", -8.0)
	world.shake(4.0)


## 대장 오크가 세는 말에 맞춰, 센 사람의 머리 위에 표가 하나씩 뜹니다. 셋째부터는 "많이"라 둘이 한꺼번에 뜹니다.
func _tally(text: String, run: int) -> void:
	var at := 0
	for row: Array in COUNTED:
		at = text.find(row[0], at) + row[0].length()
		while world.dialog.showing() != text or world.dialog.said() < at:
			await get_tree().process_frame
			if run != ferry._run or ferry.beat != "orcs" or _lid.visible:
				return
		for id: String in row[1]:
			counted[id] = row[0]
		if _folk.boss.idle():
			_folk.boss.look_at_spot(ferry._who(row[1][0]).position + Vector2(0, 60.0 if row[1][0] == "boss" else 0.0))
		Sound.play("map_dot", -4.0, 0.0)


## one 이 사람을 하나씩 세듯 돌아봅니다.
func _look_round(one: Traveler, at: Array, run: int) -> void:
	for id: String in at:
		if not await ferry._wait(0.34, run):
			return
		one.look_at_spot(ferry._who(id).position)


# --- 금 ---

## 금 위의 자리. 0 은 오른쪽(선착장 쪽) 끝, 1 은 왼쪽 끝입니다.
func _chalk_at(x: float) -> Vector2:
	var wide := _chalk.texture.get_width()
	return Fight._point(_rules.chalk) + Vector2(wide * (1.0 - x), 40.0 + 14.0 * sin(PI * x) - 26.0 * maxf(0.0, x - 0.6))


## 금을 오른쪽부터 x(0~1) 만큼 그립니다.
func _draw_chalk(x: float) -> void:
	var size := _chalk.texture.get_size()
	var skip := roundf(size.x * (1.0 - x))
	_chalk.region_rect = Rect2(skip, 0, size.x - skip, size.y)
	_chalk.position = Fight._point(_rules.chalk) + Vector2(skip, 0)
	_chalk.visible = x > 0.0


## 성직자가 선착장 쪽에서 서쪽으로 걸으며 땅에 금을 긋고 제자리로 돌아갑니다.
func _mark_line(run: int) -> void:
	var priest: Traveler = _folk.priest
	if not await ferry._until(priest.idle, 2.0, run):
		return
	var from := _chalk_at(0.0).x
	priest.walk(_chalk_at(0.78), 300.0)
	while not priest.idle():
		_draw_chalk(clampf((from - priest.position.x) / (from - _chalk_at(0.78).x), 0.0, 1.0))
		await get_tree().process_frame
		if run != ferry._run or ferry.beat != "orcs":
			return
	_draw_chalk(1.0)
	_go_home(priest)


# --- 그리기 ---

## 버섯이 익으며 오르는 김.
func _paint_smell() -> void:
	for i in 5:
		var x := fposmod(ferry.age * 0.34 + i / 5.0, 1.0)
		var at := Vector2(sin(i * 2.4) * 26.0 + 7.0 * sin(ferry.age * 1.5 + i), -52.0 - 70.0 * x)
		_smell.draw_circle((at * 0.5).round() * 2.0, 4.0 + 8.0 * x, Color(1.0, 0.98, 0.94, 0.20 * sin(PI * x)))
