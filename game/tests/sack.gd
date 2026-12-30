extends "res://tests/drama.gd"
## 붉은 안개 숲의 감자 자루 이야기(scripts/world/sack.gd)의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=red_forest --sack [--shots=폴더]
## whole: 첫 빈터에서 자루를 빼앗기고 늑대와 싸우고, 감자를 주우며 골짜기로 가서 미끼에 걸리고, 다시 싸워 이긴 뒤 웃음이 뚝 끊기고, 거울 못에 닿기까지. 장면마다 걸린 시간을 적습니다
## again: 늑대에게 쓰러지면 둘러싸인 한가운데에서 장면 없이 다시 싸우는지, 도중에 처음부터 하면 처음의 모습인지
## skip:  말을 모두 바로 넘겨도 넷과 고블린과 늑대가 제자리에 서고 싸움이 시작되는지
## edge:  빈터나 골짜기의 가장자리에 붙어 지나가도 장면을 지나치지 않는지
##   --from, --until 에 적는 장면은 snatch, gone, bait, hushed, pond 입니다. 그 밖의 인자는 drama.gd 에 있습니다

const DOORS := {"snatch": Vector2(4800, 4840), "gone": Vector2(3760, 4700), "bait": Vector2(1830, 4080), "hushed": Vector2(1700, 3400), "pond": Vector2(3060, 2950)}      # 장면마다 시작하는 자리
const GOALS := {"snatch": Vector2(4300, 4560), "bait": Vector2(1700, 3440), "pond": Vector2(3700, 3330)}      # 장면을 만나러 걸어가는 쪽
const LANE: Array[Vector2] = [Vector2(3480, 4560), Vector2(2990, 4510), Vector2(2690, 4406), Vector2(2420, 4280), Vector2(2230, 4260), Vector2(1840, 4180), Vector2(1790, 3906), Vector2(1700, 3440)]      # 빈터에서 골짜기로 가는 길
const BEATS := ["snatch", "gone", "bait", "hushed", "pond"]
const LONG := {"snatch": [26.0, 42.0], "gone": [11.0, 24.0], "bait": [22.0, 36.0], "hushed": [15.0, 32.0], "pond": [3.6, 5.4]}
const SNAP := {"supper": 1.7, "snatch": 0.42, "chase": 1.0, "laugh": 0.8, "hush": 0.5, "eyes": 2.7, "hide": 1.6, "draw": 0.7, "howl": 1.1, "still": 0.5, "turn": 0.7, "trail": 1.5,
	"enter": 0.5, "wave": 1.7, "spot": 1.2, "stop": 1.2, "shot": 1.02, "knock": 0.5, "lair": 2.4, "said": 0.9, "pour": 1.5, "share": 1.5, "fair": 0.8, "unfair": 0.7, "run": 1.5, "after": 1.1, "cut": 0.5, "sweep": 3.4}


func _ready() -> void:
	_parts = ["whole", "again", "skip", "edge"]
	_arms = ["sword"]
	_beats = BEATS
	_long = LONG
	_snaps = SNAP
	await _play("SACK")


func _litter() -> Array[String]:
	var out: Array[String] = []
	var there: bool = world.drama._slipping >= 0.0 if world.fight == 0 else world._seen.has(1) and world.fight == 1      # 싸우는 동안 토비의 뒤에 숨어 있거나, 턱 위에서 구경하는 중입니다
	if not there:
		for one: Node2D in world.drama._gang.values():
			if one.visible:
				out.append("고블린 %s" % one.get("id"))
		if world.drama._sack.visible:
			out.append("감자 자루")
	if world.fight != 1 or not world.fighting:
		for foe in world.foes:
			if not foe.modulate.is_equal_approx(Color.WHITE):
				out.append("늑대의 그늘")
	if world.drama._stares.size() > 0 or world.drama._shot_t >= 0.0 or world.drama._pour >= 0.0:
		out.append("늑대굴의 눈이나 돌멩이")
	if world.breeze.pace < 1.0 and world.drama._stir == null:
		out.append("멈춘 잎")
	return out


func _stand_before(beat: String) -> void:
	world.restart()
	await _frames(3)
	for id: String in ["sword", "great"]:
		world.hero.own(id)
	world.hero.cool()
	var past: Array = BEATS.slice(0, BEATS.find(beat))
	if past.has("snatch"):
		world._seen[0] = true
		world.begin(1, true)
		world._calm = 0.0
	if past.has("gone"):
		world.passage.tale[world.place] = {"done": {world.place: ["gone"]}}
	if past.has("bait"):      # 늑대를 모두 쓰러뜨린 바로 뒤입니다
		world._seen[1] = true
		for foe in world.foes:
			foe.take(9999.0, Vector2.RIGHT, 0.0, true)
	if past.has("hushed"):      # 웃음이 끊긴 뒤, 아직 조용한 숲입니다
		(world.passage.tale[world.place].done[world.place] as Array).append("hushed")
		await _until(func() -> bool: return world.fight == 2, 3.0)
		Sound.stop_music(0.0)
		world.drama._hush = true
	world.hero.position = world.settle(DOORS[beat])
	world.hero.facing = {"snatch": Vector2.LEFT, "gone": Vector2.LEFT, "pond": Vector2.RIGHT}.get(beat, Vector2.UP)
	world.party.gather()
	world.cut_to(world._hero_view())
	world.hero.wield(_arms[0])


func _wolves_ready(index := 0) -> bool:
	return world.fighting and world.fight == index and world.foes.all(func(foe: Bandit) -> bool: return foe.awake and foe.can_be_hit() and not (foe is Wolf and (foe as Wolf).shut))


## 넷이 등을 맞대고, 고블린 셋은 그 사이에 숨어 있는지.
func _in_place(act := "snatch") -> bool:
	var back: Dictionary = world.drama._rules[act].back
	var hide: Dictionary = world.drama._rules.snatch.hide
	for id: String in back:
		var who: Node2D = world.hero if id == "hero" else _mate(id)
		if who.position.distance_to(Fight._point(back[id])) > 24.0:
			print("  %s 의 자리 %s" % [id, who.position.round()])
			return false
	if act == "bait":      # 늑대는 표의 자리에 둘러서고, 고블린 셋은 턱 위에 있습니다(표에 있으면 진짜 적이, 없으면 구경하는 셋이)
		var rows: Array = world._data.fights[1].enemies
		for i in rows.size():
			if world.foes[i].position.distance_to(Vector2(rows[i][1], rows[i][2])) > 30.0 or not world.foes[i].visible:
				print("  적 %d 의 자리 %s" % [i, world.foes[i].position.round()])
				return false
		if not world.drama._sack.visible:
			return false
		if world.foes.any(func(foe: Bandit) -> bool: return foe is Goblin):
			return world.drama._holder is Goblin and world.drama._gang.values().all(func(one: Node2D) -> bool: return not one.visible)
		return world.drama._gang.values().all(func(one: Node2D) -> bool: return one.visible and one.position.distance_to(Fight._point(world.drama._rules.bait.ledge[one.get("id")])) < 6.0)
	return hide.keys().all(func(id: String) -> bool: return world.drama._gang[id].visible and world.drama._gang[id].position.distance_to(Fight._point(hide[id])) < 6.0)


# --- 처음부터 끝까지 ---

func _part_whole() -> void:
	var first := maxi(BEATS.find(_start), 0)
	var last := BEATS.find(_until_beat) if _until_beat != "" else BEATS.size() - 1
	await _stand_before(BEATS[first])
	for i in range(first, last + 1):
		await call("_whole_" + BEATS[i], i == first)


## 표의 자리들에 모두 설 수 있는지.
func _stands_free(act: String, tables: Array) -> void:
	for table: String in tables:
		for id: String in world.drama._rules[act][table]:
			var at := Fight._point(world.drama._rules[act][table][id])
			if world.settle(at).distance_to(at) > 3.0:
				_check("%s.%s.%s 의 자리에 설 수 있다 %s → %s" % [act, table, id, at, world.settle(at).round()], false)


func _whole_snatch(_fresh: bool) -> void:
	var stage := world.drama
	var hero := world.hero
	await _frames(30)
	_check("다가가기 전에는 늑대의 눈도 고블린도 보이지 않는다", world.foes.all(func(foe: Bandit) -> bool: return (foe as Wolf).shut and not foe.visible) and stage._gang.values().all(func(one: Node2D) -> bool: return not one.visible))
	_stands_free("snatch", ["enter", "stop", "back", "gang", "hide"])
	await _until_near(GOALS.snatch)
	_check("빈터에 들어서면 토비가 저녁거리를 자랑한다", stage.beat == "snatch" and world.over)
	var sec := await _watch("snatch")
	_check("자루를 빼앗기고 늑대를 만나는 장면 %.1f초, 말 %d마디" % [sec, _said.size()], _said.size() == 13 and _fits("snatch", sec))
	_check("넷은 등을 맞대고 고블린 셋은 그 사이에 숨어 있다", _in_place())
	await _frames(2)
	_check("장면이 끝나면 바로 사방의 늑대 %d마리와 싸움이 시작된다" % world.foes.size(), _wolves_ready())
	_check("리드는 칼을 들고 있고 체력은 모두 가득하다", (_mate("reed") as FellowReed)._bare and hero.hp == float(Rules.HERO.hp))
	_check_clean("늑대를 만나는 장면")
	if _until_beat == "snatch":
		return
	var from := world.clock
	var gone := 0.0
	var deaths := world.deaths
	_mind = _fight
	while world.fight == 0 and world.clock - from < 200.0 and world.deaths == deaths:
		await _frames(1)
		if gone == 0.0 and not stage._gang.values().any(func(one: Node2D) -> bool: return one.visible):
			gone = world.clock - from
	_mind = Callable()
	_move = Vector2.ZERO
	_check("늑대 떼를 이긴다 %.1f초, 남은 체력 %d" % [world.clock - from, hero.hp], world.fight == 1)
	_check("고블린들은 싸우는 틈에 빠져나간다 %.1f초" % gone, gone > 3.0 and gone < 12.0)


func _whole_gone(_fresh: bool) -> void:
	var stage := world.drama
	_check("이기고 나면 토비가 뒤를 돌아본다", await _until(func() -> bool: return stage.beat == "gone", 4.0))
	var sec := await _watch("gone")
	_check("감자가 없는 것을 아는 장면 %.1f초, 말 %d마디" % [sec, _said.size()], _said.size() == 6 and stage.did("gone") and _fits("gone", sec))
	_check_clean("이긴 뒤의 장면")
	_check("흘리고 간 감자가 골짜기까지 이어져 있다", stage._trail.visible and stage._picked.is_empty())
	if _until_beat == "gone":
		await _frames(150)
		_check("한 번만 나온다", stage.beat == "")


## 빈터에서 골짜기까지 쉬지 않고 걷습니다. 토비가 감자를 주우며 따라오고, 넷이 말을 나눕니다.
func _whole_bait(fresh: bool) -> void:
	var stage := world.drama
	var hero := world.hero
	_stands_free("bait", ["enter", "ledge", "after", "back"])
	if fresh:      # 여기서 시작하면 감자의 길은 이미 지나온 것입니다
		await _until_near(GOALS.bait)
	else:
		var heard := {}
		var far := 0.0
		var from := world.clock
		for to in LANE:
			while hero.position.distance_to(to) > 24.0 and stage.beat == "" and world.clock - from < 40.0:
				_move = _way(to)
				await _frames(1)
				far = maxf(far, Rules.span(_mate("priest").position - hero.position))
				for text: String in world.speech.showing():
					heard[text] = true
		_move = Vector2.ZERO
		_check("쉬지 않고 걸어도 토비가 감자 %d개를 줍고, %.0fpx 넘게 뒤처지지 않는다 (%.1f초, 말 %d마디를 들음)" % [stage._count, far, world.clock - from, heard.size()], stage._count >= 12 and far < 420.0 and heard.size() >= 2)
	_check("골짜기에 들어서면 바위턱의 고블린을 만난다", stage.beat == "bait" and world.over)
	_check("그때까지 늑대굴은 캄캄하다", world.foes.all(func(foe: Bandit) -> bool: return not foe is Wolf or (foe as Wolf).shut))
	var sec := await _watch("bait")
	var tail := _said.slice(-7)
	_check("미끼 장면 %.1f초, 말 %d마디" % [sec, _said.size()], tail.size() == 7 and tail[0] == stage._rules.bait.lines.here[1] and tail[6] == stage._rules.bait.lines.unfair[1] and _fits("bait", sec))
	_check("걸으며 나누던 네 마디를 모두 했다", fresh or world.remarks.heard().size() == 1)
	_check("넷은 등을 맞대고, 늑대는 둘러서고, 고블린은 턱 위에 있다", _in_place("bait"))
	await _frames(2)
	_check("장면이 끝나면 바로 늑대 %d마리와 싸움이 시작된다" % world.foes.size(), _wolves_ready(1))
	_check("리드는 칼을 들고 있다", (_mate("reed") as FellowReed)._bare)
	_check_clean("미끼 장면")
	if _until_beat == "bait":
		return
	_check("늑대굴의 떼를 이긴다", await _win(1))


func _whole_hushed(_fresh: bool) -> void:
	var stage := world.drama
	_stands_free("hushed", ["stand"])
	_check("이기고 나면 고블린들이 낄낄대며 달아난다", await _until(func() -> bool: return stage.beat == "hushed", 4.0))
	var sec := await _watch("hushed")
	_check("웃음이 뚝 끊기는 장면 %.1f초, 말 %d마디" % [sec, _said.size()], _said.size() == 4 and stage.did("hushed") and _fits("hushed", sec))
	_check_clean("웃음이 끊긴 장면")
	_check("숲은 아직 조용하다", stage._hush and not Sound.music_playing())
	await _until(func() -> bool: return is_equal_approx(world.breeze.pace, 1.0), 5.0)
	_check("잎은 다시 떨어진다", is_equal_approx(world.breeze.pace, 1.0))
	_check("한 번만 나온다", stage.beat == "")


func _whole_pond(fresh: bool) -> void:
	var stage := world.drama
	var hero := world.hero
	if not fresh:      # 골짜기에서 못까지의 길은 건너뜁니다
		hero.position = world.settle(DOORS.pond)
		world.party.gather()
		await _frames(10)
	_check("못에 닿기 전에는 숲이 조용하다", stage._hush and not Sound.music_playing() and not stage.did("pond"))
	await _until_near(GOALS.pond)
	_check("못에 닿으면 걸음을 멈추고 카메라가 못을 훑는다", stage.beat == "pond" and world.over)
	_check("맵의 곡이 돌아온다", not stage._hush and Sound.music_id == world._data.music[0])
	var least := INF
	var from := world.clock
	while stage.beat == "pond" and world.clock - from < 10.0:
		await _frames(1)
		var pool: Array = world._data.mirror["in"]
		if world.shown().grow(1.0).encloses(Rect2(pool[0], pool[1], pool[2], pool[3])):
			least = minf(least, world.clock - from)
	_check("%.1f초 만에 못이 한눈에 들어오고, %.1f초 만에 조작이 돌아온다" % [least, world.clock - from], least < 3.4 and stage.did("pond") and _fits("pond", world.clock - from))
	_check_clean("못을 본 장면")
	_check("돌아온 카메라는 주인공 곁에 있다 %.0fpx" % world.view().distance_to(world._hero_view()), world.view().distance_to(world._hero_view()) < 90.0)
	hero.position = world.settle(DOORS.pond)
	await _frames(4)
	await _until_near(GOALS.pond)
	_check("한 번만 나온다", stage.beat == "" and hero.position.distance_to(GOALS.pond) < 30.0)


# --- 다시 하기 ---

func _part_again() -> void:
	var stage := world.drama
	for index in 2:
		var beat: String = ["snatch", "bait"][index]
		_read = 0.0
		await _stand_before(beat)
		await _until_near(GOALS[beat])
		await _watch(beat)
		await _frames(30)
		await _fall()
		var retry := Fight._point(world._data.fights[index].retry)
		_check("%s 뒤에 늑대에게 쓰러지면 둘러싸인 한가운데에서 다시 한다 %s" % [beat, world.hero.position.round()], world.hero.position.distance_to(retry) < 90.0)
		await _until(func() -> bool: return world.fighting, 3.0)
		_check("장면 없이 바로 싸운다", stage.beat == "" and _wolves_ready(index) and _litter().is_empty())
		var real := world.foes.any(func(foe: Bandit) -> bool: return foe is Goblin)      # 표에 고블린이 있으면 구경하는 셋 대신 진짜 적이 있습니다
		_check("고블린은 %s" % ["없다", "턱 위에 있다"][index], stage._gang.values().all(func(one: Node2D) -> bool: return one.visible == (index == 1 and not real)) and (not real or stage._holder is Goblin and stage._sack.visible))
		_shoot("again_" + beat)
	for beat: String in BEATS:      # 장면의 도중에 처음부터
		for wait: int in {"snatch": [100, 260, 520, 900], "gone": [140], "bait": [90, 300, 520, 640, 800, 1000], "hushed": [120, 300, 520, 700], "pond": [60, 240]}[beat]:
			_read = -1.0
			await _stand_before(beat)
			if GOALS.has(beat):
				await _until_near(GOALS[beat])
			await _until(func() -> bool: return stage.beat == beat, 4.0)
			var began := stage.beat == beat
			await _frames(wait)
			var where := stage.moment
			world.restart()
			await _frames(4)
			_check("%s 의 %s 에서 처음부터 하면 처음의 모습이다" % [beat, where], began and stage.beat == "" and world.fight == 0 and world.foes.all(func(foe: Bandit) -> bool: return (foe as Wolf).shut) and not stage._trail.visible and world.breeze.pace == 1.0 and Sound.music_id == world._data.music[0])
			_check_clean("%s 의 %s" % [beat, where])


# --- 모두 넘기기 ---

func _part_skip() -> void:
	_read = 0.0
	for index in 2:
		var beat: String = ["snatch", "bait"][index]
		await _stand_before(beat)
		await _until_near(GOALS[beat])
		var sec := await _watch(beat)
		_check("%s 장면을 넘기면 %.1f초이고 모두 제자리에 있다" % [beat, sec], _in_place(beat))
		await _frames(2)
		_check("바로 싸움이 시작된다", _wolves_ready(index))
		_check_clean("넘긴 %s" % beat)
		beat = ["gone", "hushed"][index]
		await _stand_before(beat)
		await _until(func() -> bool: return world.drama.beat == beat, 4.0)
		sec = await _watch(beat)
		_check("%s 장면을 넘기면 %.1f초이다" % [beat, sec], world.drama.did(beat))
		_check_clean("넘긴 %s" % beat)
	_read = -1.0
	await _stand_before("pond")
	await _until_near(GOALS.pond)
	await _frames(30)
	_key(true)      # 걸어오며 누르고 있던 키
	await _frames(12)
	_check("누르고 있던 키로는 못을 보는 장면이 끝나지 않는다", world.drama.beat == "pond")
	_key(false)
	await _frames(3)
	_check("새로 누르면 바로 끝나고 걸을 수 있다", world.drama.beat == "" and not world.over and world.drama.did("pond"))


## 싸움과 상관없는 키 하나를 누릅니다. held 면 누르고 있어 되풀이되는 것입니다.
func _key(held: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_K
	event.physical_keycode = KEY_K
	event.pressed = true
	event.echo = held
	Input.parse_input_event(event)


# --- 가장자리로 지나가기 ---

func _part_edge() -> void:
	for beat: String in ["snatch", "bait"]:
		var on := Vector2(-1.0, 0.0) if beat == "snatch" else Vector2(0.0, -1.0)      # 빈터는 서쪽으로, 골짜기는 북쪽으로 지나갑니다
		for side: float in [-1.0, 1.0]:
			await _stand_before(beat)
			var from := world.clock
			var turned := 0      # 벽의 모서리에 걸리면 잠깐 벽에서 떨어져 갑니다
			while world.drama.beat == "" and world.clock - from < 16.0 and not world.fighting:
				var was := world.hero.position
				_move = (on + Vector2(absf(on.y), absf(on.x)) * (side if turned <= 0 else -side)).normalized()
				await _frames(1)
				turned = 12 if world.hero.position.distance_to(was) < 0.5 else turned - 1
			_move = Vector2.ZERO
			_check("%s: %s 가장자리로 지나가도 장면이 시작된다 %s" % [beat, ("위쪽" if side < 0.0 else "아래쪽") if beat == "snatch" else ("왼쪽" if side < 0.0 else "오른쪽"), world.hero.position.round()], world.drama.beat == beat)
