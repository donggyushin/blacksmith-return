extends "res://tests/drama.gd"
## 붉은 안개 숲의 감자 자루 이야기(scripts/world/sack.gd, grove.gd)의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=red_forest --sack [--shots=폴더]
## whole: 첫 빈터에서 자루를 빼앗기고 늑대와 싸우고, 감자를 주우며 골짜기로 가서 미끼에 걸리고, 다시 싸워 이긴 뒤 웃음이 뚝 끊기고, 거울 못을 지나, 거미의 숲에서 고치를 베며 싸우고, 자루를 돌려받기까지. 장면마다 걸린 시간을 적습니다
## again: 늑대에게 쓰러지면 둘러싸인 한가운데에서 장면 없이 다시 싸우는지, 도중에 처음부터 하면 처음의 모습인지
## skip:  말을 모두 바로 넘겨도 넷과 고블린과 늑대가 제자리에 서고 싸움이 시작되는지
## edge:  빈터나 골짜기, 거미의 숲의 가장자리에 붙어 지나가도 장면을 지나치지 않는지
## pods:  고치를 베면 고블린이 나와 거드는지: 몇 번 베어야 열리는지, 돌멩이가 거미를 휘청이게 하는지, 단검 고블린이 자루를 안고 토비의 뒤에 숨는지
## stones: 늑대굴의 바위턱에서 날아온 돌멩이를 쳐 내지 못하고 맞으면, 쳐 내라고 동료가 일러 주는지. 한 싸움에 두 번까지이고, 쳐 낸 뒤에는 말하지 않습니다
## stray: 싸우다가 장면의 자리에서 아주 멀리 벗어나 이겨도, 이긴 뒤의 장면이 빠지지 않는지
##   --from, --until 에 적는 장면은 snatch, gone, bait, hushed, pond, cocoon, fair 입니다. 그 밖의 인자는 drama.gd 에 있습니다

const DOORS := {"snatch": Vector2(4800, 4840), "gone": Vector2(3760, 4700), "bait": Vector2(1830, 4080), "hushed": Vector2(1700, 3400), "pond": Vector2(3060, 2950), "cocoon": Vector2(5830, 2080), "fair": Vector2(5120, 1500)}      # 장면마다 시작하는 자리
const GOALS := {"snatch": Vector2(4300, 4560), "bait": Vector2(1700, 3440), "pond": Vector2(3700, 3330), "cocoon": Vector2(5430, 1590)}      # 장면을 만나러 걸어가는 쪽
const LANE: Array[Vector2] = [Vector2(3480, 4560), Vector2(2990, 4510), Vector2(2690, 4406), Vector2(2420, 4280), Vector2(2230, 4260), Vector2(1840, 4180), Vector2(1790, 3906), Vector2(1700, 3440)]      # 빈터에서 골짜기로 가는 길
const GANG := ["thief", "sling_a", "sling_b"]
const BEATS := ["snatch", "gone", "bait", "hushed", "pond", "cocoon", "fair"]
const LONG := {"snatch": [26.0, 42.0], "gone": [11.0, 24.0], "bait": [22.0, 36.0], "hushed": [15.0, 32.0], "pond": [3.6, 5.4], "cocoon": [14.0, 24.0], "fair": [28.0, 48.0]}
const SNAP := {"supper": 1.7, "snatch": 0.42, "chase": 1.0, "laugh": 0.8, "hush": 0.5, "eyes": 2.7, "hide": 1.6, "draw": 0.7, "howl": 1.1, "still": 0.5, "turn": 0.7, "trail": 1.5,
	"enter": 0.5, "wave": 1.7, "spot": 1.2, "stop": 1.2, "shot": 1.02, "knock": 0.5, "lair": 2.4, "said": 0.9, "pour": 1.5, "share": 1.5, "fair": 0.8, "unfair": 0.7, "run": 1.5, "after": 1.1, "cut": 0.5, "sweep": 3.4,
	"sack": 1.3, "hung": 2.2, "squirm": 1.2, "shade": 1.2, "down": 2.0, "land": 0.3, "rear": 0.6, "light": 1.9, "free": 1.6, "huddle": 1.8, "off": 0.6, "stare": 1.2, "back": 1.3, "row": 0.4, "offer": 1.2, "take": 0.7, "bye": 1.9, "never": 0.7}


func _ready() -> void:
	_parts = ["whole", "again", "skip", "edge", "stones", "pods", "stray"]
	_arms = ["sword"]
	_beats = BEATS
	_long = LONG
	_snaps = SNAP
	await _play("SACK")


func _litter() -> Array[String]:
	var out: Array[String] = []
	var there: bool = world.drama._slipping >= 0.0 if world.fight == 0 else world._seen.has(1) and world.fight == 1 or not world.drama._out.is_empty()      # 싸우는 동안 토비의 뒤에 숨어 있거나, 턱 위에서 구경하거나, 고치에서 나와 거드는 중입니다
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
	if not world.drama._thread.is_empty() or world.drama._offering or world.drama._piled or world.drama._pack_t >= 0.0:
		out.append("거미의 실이나 내밀던 자루")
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
		for foe in world.foes.duplicate():      # 끼어들었던 고블린은 죽지 않습니다. 본디 이 장면이 데려갑니다
			if foe is Goblin:
				world.remove(foe)
		Sound.stop_music(0.0)
		world.drama._hush = true
	if past.has("pond"):
		(world.passage.tale[world.place].done[world.place] as Array).append("pond")
		world.drama._unhush()
	if past.has("cocoon"):      # 거미를 막 쓰러뜨린 뒤입니다. 고치는 아직 닫혀 있습니다
		world._seen[2] = true
		world.begin(2, true)
		await _frames(2)
		for foe in world.foes:
			foe.take(9999.0, Vector2.RIGHT, 0.0, true)
	world._calm = 0.0
	world.hero.position = world.settle(DOORS[beat])
	world.hero.facing = {"snatch": Vector2.LEFT, "gone": Vector2.LEFT, "pond": Vector2.RIGHT, "fair": Vector2.LEFT}.get(beat, Vector2.UP)
	world.party.gather()
	world.cut_to(world._hero_view())
	world.hero.wield(_arms[0])


## 이 싸움의 적이 모두 깨어나 싸우는 중인지. 앞의 싸움에서 쓰러져 사라지는 중인 것은 세지 않습니다.
func _foes_ready(index := 0) -> bool:
	var here := world.foes.filter(func(foe: Bandit) -> bool: return foe.alive())
	return world.fighting and world.fight == index and not here.is_empty() and here.all(func(foe: Bandit) -> bool: return foe.awake and foe.can_be_hit() and not (foe is Wolf and (foe as Wolf).shut))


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
	_check("장면이 끝나면 바로 사방의 늑대 %d마리와 싸움이 시작된다" % world.foes.size(), _foes_ready())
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
	_check("장면이 끝나면 바로 늑대 %d마리와 싸움이 시작된다" % world.foes.size(), _foes_ready(1))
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
	var hints: Array = world._data.town.nudges.map(func(rule: Dictionary) -> String: return rule.say[0][1])
	from = world.clock
	await _until(func() -> bool: return world.speech.showing().any(hints.has), 40.0)
	_check("다음 싸움이 남은 길에서도, 가만히 서 있으면 %.0f초 뒤에 갈 쪽을 일러 준다 %s" % [world.clock - from, world.speech.showing()], world.speech.showing().any(func(text: String) -> bool: return text.contains("못의 오른쪽")))


func _whole_cocoon(fresh: bool) -> void:
	var stage := world.drama
	var hero := world.hero
	if not fresh:      # 못에서 거미의 숲까지의 길은 건너뜁니다
		hero.position = world.settle(DOORS.cocoon)
		world.party.gather()
		world.cut_to(world._hero_view())
		await _frames(10)
	_stands_free("cocoon", ["enter"])
	var spider := _spider()
	_check("다가가기 전에는 거미가 보이지 않고, 고치 셋과 자루가 매달려 있다", spider.away and not spider.visible and stage._pods.values().all(func(pod: Pod) -> bool: return pod.visible and not pod.broken and not pod.empty))
	await _until_near(GOALS.cocoon)
	_check("거미의 숲에 들어서면 토비가 감자 자루를 찾아낸다", stage.beat == "cocoon" and world.over)
	var sec := await _watch("cocoon")
	_check("매달린 고블린과 거미를 만나는 장면 %.1f초, 말 %d마디" % [sec, _said.size()], _said.size() == 4 and _fits("cocoon", sec))
	_check("넷은 제자리에 있고 거미는 땅에 내려와 있다", _in_grove())
	await _frames(2)
	_check("장면이 끝나면 바로 거미와 싸움이 시작된다", world.fighting and world.fight == 2 and spider.awake and spider.can_be_hit() and world.big_foe() == spider)
	_check("리드는 칼을 들고 있다", (_mate("reed") as FellowReed)._bare)
	_check_clean("거미를 만나는 장면")
	await _until(func() -> bool: return world.mist._gone >= world.mist._sec, 4.0)
	_check("싸우는 동안에는 안개가 짙고 해가 들지 않는다 (안개 %.2f)" % world.mist.level, is_equal_approx(world.mist.level, float(world._data.fights[2].mist)) and _dark())
	if _until_beat == "cocoon":
		return
	await _cut_down("thief")
	_check("거미를 이긴다", await _win(2))


## 넷이 표의 자리에 서 있고, 거미가 숲의 한가운데 땅에 내려와 있는지.
func _in_grove() -> bool:
	var enter: Dictionary = world.drama._rules.cocoon.enter
	for id: String in enter:
		var who: Node2D = world.hero if id == "hero" else _mate(id)
		if who.position.distance_to(Fight._point(enter[id])) > 24.0:
			print("  %s 의 자리 %s" % [id, who.position.round()])
			return false
	var spider := _spider()
	print("  거미의 자리 %s, 높이 %.0f, 빛 %.1f" % [spider.position.round(), spider._high, spider.modulate.a])
	return spider.visible and spider._high == 0.0 and spider.modulate.a == 1.0 and spider.position.distance_to(Fight._point(world.drama._rules.grove)) < 30.0


func _spider() -> Spider:
	for foe in world.foes:
		if foe is Spider:
			return foe
	return null


## 싸우다가 고치 하나를 베어 엽니다. 몇 번 휘둘렀는지 돌려줍니다.
func _cut_down(id: String) -> int:
	var stage := world.drama
	var hero := world.hero
	var pod: Pod = stage._pods[id]
	var many := 0
	hero.safe = 9.0
	hero.position = world.settle(pod.position + Vector2(-30, 40))
	hero.facing = (pod.position - hero.position).normalized()
	world.cut_to(world._hero_view())
	while not pod.empty and many < 6:
		many += 1
		hero.press("attack")
		await _until(func() -> bool: return hero.state == "attack", 0.5)
		await _until(func() -> bool: return hero.state != "attack" or pod.empty, 1.5)
	return many


func _whole_fair(_fresh: bool) -> void:
	var stage := world.drama
	_stands_free("fair", ["stand", "huddle", "row", "turn"])
	_check("이기고 나면 고블린들이 다가온다", await _until(func() -> bool: return stage.beat == "fair", 4.0))
	_check("거미가 쓰러지는 동안에는 아직 어두운 숲이다", _dark())
	var sec := await _watch("fair")
	_check("자루를 돌려받는 장면 %.1f초, 말 %d마디" % [sec, _said.size()], _said.size() == 12 and stage.did("fair") and _fits("fair", sec))
	_check("고블린들은 떠나고 빈 고치만 남았다", stage._gang.values().all(func(one: Node2D) -> bool: return not one.visible) and GANG.all(func(id: String) -> bool: return stage._pods[id].empty and stage._pods[id].visible) and not stage._pods.load.visible)
	_check_clean("자루를 돌려받은 장면")
	_check("그사이 숲에 빛이 다 들었다 (안개 %.2f)" % world.mist.level, _sunlit())
	await _frames(150)
	_check("한 번만 나온다", stage.beat == "")


## 거미의 숲이 아직 어두운지: 잎은 거미줄에 걸려 멈춰 있고, 햇살은 한 줄기도 없습니다.
func _dark() -> bool:
	var breeze := world.breeze
	return breeze.brightness() == 0.0 and breeze._snags.all(func(leaf: Dictionary) -> bool: return breeze._loose(leaf.seat) < 0.0) and breeze._pools.all(func(pool: PointLight2D) -> bool: return not pool.enabled)


## 거미의 숲에 빛이 다 들었는지: 멈춰 있던 잎은 모두 땅에 눕고, 햇살이 모두 바닥에 닿고, 안개는 옅어졌습니다.
func _sunlit() -> bool:
	var breeze := world.breeze
	return breeze.brightness() == 1.0 and breeze._snags.all(func(leaf: Dictionary) -> bool: return breeze._loose(leaf.seat) * Breeze.SINK >= leaf.tall) and range(breeze._suns.size()).all(func(i: int) -> bool: return breeze._reach(i) == 1.0) and is_equal_approx(world.mist.level, float(world._data.fights[2].mist_after))


# --- 다시 하기 ---

func _part_again() -> void:
	var stage := world.drama
	for index in 3:
		var beat: String = ["snatch", "bait", "cocoon"][index]
		_read = 0.0
		await _stand_before(beat)
		await _until_near(GOALS[beat])
		await _watch(beat)
		await _frames(30)
		if beat == "cocoon":      # 하나를 베어 내린 뒤에 쓰러집니다
			await _cut_down("thief")
			await _frames(20)
		await _fall()
		var retry := Fight._point(world._data.fights[index].retry)
		_check("%s 뒤에 쓰러지면 %s에서 다시 한다 %s" % [beat, ["둘러싸인 한가운데", "둘러싸인 한가운데", "숲의 어귀"][index], world.hero.position.round()], world.hero.position.distance_to(retry) < 90.0)
		await _until(func() -> bool: return world.fighting, 3.0)
		_check("장면 없이 바로 싸운다", stage.beat == "" and _foes_ready(index) and _litter().is_empty())
		var real := world.foes.any(func(foe: Bandit) -> bool: return foe is Goblin)      # 표에 고블린이 있으면 구경하는 셋 대신 진짜 적이 있습니다
		if index == 2:
			_check("고치 셋과 자루가 도로 매달려 있다", _all_hung())
		_check("고블린은 %s" % ["없다", "턱 위에 있다", "모두 고치 속에 있다"][index], stage._gang.values().all(func(one: Node2D) -> bool: return one.visible == (index == 1 and not real)) and (not real or stage._holder is Goblin and stage._sack.visible))
		_shoot("again_" + beat)
	for beat: String in BEATS:      # 장면의 도중에 처음부터
		for wait: int in {"snatch": [100, 260, 520, 900], "gone": [140], "bait": [90, 300, 520, 640, 800, 1000], "hushed": [120, 300, 520, 700], "pond": [60, 240], "cocoon": [90, 300, 520, 640, 760, 880, 960], "fair": [60, 200, 330, 480, 600, 760, 900, 1300]}[beat]:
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
			_check("%s 의 %s 에서 처음부터 하면 처음의 모습이다" % [beat, where], began and stage.beat == "" and world.fight == 0 and world.foes.all(func(foe: Bandit) -> bool: return (foe as Wolf).shut) and not stage._trail.visible and world.breeze.pace == 1.0 and _dark() and Sound.music_id == world._data.music[0])
			_check_clean("%s 의 %s" % [beat, where])


# --- 모두 넘기기 ---

func _part_skip() -> void:
	_read = 0.0
	for index in 3:
		var beat: String = ["snatch", "bait", "cocoon"][index]
		await _stand_before(beat)
		await _until_near(GOALS[beat])
		var sec := await _watch(beat)
		_check("%s 장면을 넘기면 %.1f초이고 모두 제자리에 있다" % [beat, sec], _in_grove() if beat == "cocoon" else _in_place(beat))
		await _frames(2)
		_check("바로 싸움이 시작된다", _foes_ready(index))
		_check_clean("넘긴 %s" % beat)
		beat = ["gone", "hushed", "fair"][index]
		await _stand_before(beat)
		await _until(func() -> bool: return world.drama.beat == beat, 4.0)
		sec = await _watch(beat)
		_check("%s 장면을 넘기면 %.1f초이다" % [beat, sec], world.drama.did(beat))
		_check_clean("넘긴 %s" % beat)
		if beat == "fair":
			_check("넘겨도 빛은 저 혼자 끝까지 든다", await _until(_sunlit, 8.0))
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
	for beat: String in ["snatch", "bait", "cocoon"]:
		var on := Vector2(-1.0, 0.0) if beat == "snatch" else Vector2(0.0, -1.0)      # 빈터는 서쪽으로, 골짜기와 거미의 숲은 북쪽으로 지나갑니다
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


# --- 멀리서 이기기 ---

func _part_stray() -> void:
	var stage := world.drama
	for index in 3:
		var beat: String = ["gone", "hushed", "fair"][index]
		await _stand_before(beat)
		world.hero.position = world.settle([Vector2(5300, 5200), Vector2(3480, 4560), Vector2(6400, 3300)][index])
		world.party.gather()
		world.cut_to(world._hero_view())
		if beat == "fair":      # 단검 고블린은 싸우다가 내려 주어, 자루를 안고 멀리까지 토비를 따라와 있습니다
			var thief: Node2D = stage._gang.thief
			stage._let_go("thief")
			stage._free(thief)
			stage._out.thief.do = "hide"
			stage._carry(thief)
			thief.get("figure").position = Vector2.ZERO
			thief.position = world.settle(_mate("priest").position + Vector2(-50, 0))
		_check("%s: 멀리서 이겨도 장면이 나온다" % beat, await _until(func() -> bool: return stage.beat == beat, 4.0))
		var dark := false
		var popped := 0.0
		var was := world.hero.position
		while stage.beat == beat and world.clock >= 0.0 and not (dark and not world.ending.covered()):
			dark = dark or world.ending.covered()
			if not world.ending.covered():
				popped = maxf(popped, world.hero.position.distance_to(was))
			was = world.hero.position
			await _frames(1)
		_check("%s: 어두워진 사이에만 자리를 옮긴다 (%.0fpx)" % [beat, popped], dark and popped < 30.0)
		if beat == "fair":
			_check("거미의 숲에 와서야 빛이 들기 시작한다", world.breeze.brightness() < 0.2)
		_shoot("stray_" + beat)
		var sec := await _watch(beat)
		_check("%s: 그 뒤로 %.1f초, 끝까지 흐른다" % [beat, sec], stage.did(beat) and sec > 8.0)
		_check_clean("멀리서 이긴 %s" % beat)
		_check("%s: 장면이 끝난 뒤에는 어둡지 않다" % beat, world.ending._black.modulate.a == 0.0)


# --- 돌멩이를 쳐 내라는 귀띔 ---

const UNDER := Vector2(1960, 3290)      # 바위턱의 아래


## 늑대굴의 싸움을 열고 바위턱의 아래에 섭니다. 새총 고블린 둘을 돌려줍니다.
func _under_ledge(ids: Array, calm := true) -> Array:
	await _stand_before("bait")
	world._seen[1] = true
	world.begin(1, true)
	world.hero.position = world.settle(Fight._point(world._data.fights[1].retry))
	world.party.gather()
	await _until(func() -> bool: return world.fighting, 3.0)
	return await _stand_under(ids, calm)


## 늑대는 맴돌기만 하고 쓰러지지 않으며, 동료는 ids 만 서 있습니다. calm 이면 고블린이 저절로 쏘지 않습니다.
func _stand_under(ids: Array, calm := true) -> Array:
	for foe in world.foes:
		if foe is Wolf:
			_hold(foe)
			(foe as Wolf)._snap_in = 999.0
			foe.hp = 99999.0
		elif calm or (foe as Goblin).knife():
			foe._wait = 999.0
	_spot = world.hero.position
	_only(ids)
	world.hero.position = UNDER
	world.cut_to(world._hero_view())
	await _frames(3)
	return world.foes.filter(func(foe: Bandit) -> bool: return foe.kind == "goblin_sling")


## 지금 떠 있는 귀띔 [말하는 사람, 말]. 없으면 빈 것.
func _tip() -> Array:
	for line: Dictionary in world.speech._said:
		if line.t >= 0.0 and line.text in Party.BAT.values():
			return [(line.who as Fellow).id, line.text]
	return []


func _pelts() -> int:
	return int(world.party.struck.get("stone", 0.0))


## from 이 쏜 돌멩이가 코앞까지 날아온 것으로 합니다.
func _throw(from: Goblin, near := 90.0) -> void:
	var way := (world.hero.position - from.position).normalized()
	world.launch(Pebble.new(), from, way)
	world._arrows[-1].over = INF
	world._arrows[-1].position = world.hero.position - way * near


## 돌멩이에 many 번 맞고, sec 초 동안 나온 귀띔을 모읍니다. 앞의 귀띔이 사라진 뒤에 부릅니다.
func _pelt(from: Goblin, many: int, sec := 1.6) -> Array:
	var out := []
	for i in many:
		var was := _pelts()
		world.hero.hp = Rules.HERO.hp
		world.hero.safe = 0.0
		_throw(from)
		await _until(func() -> bool: return _pelts() > was, 1.0)
		var till := world.clock + (sec if i == many - 1 else 0.45)
		while world.clock < till:
			await _frames(1)
			if not _tip().is_empty() and not out.has(_tip()):
				out.append(_tip())
	await _until(func() -> bool: return _tip().is_empty(), 4.0)
	return out


func _part_stones() -> void:
	var hero := world.hero
	var reed := ["reed", Party.BAT.reed]
	var elf := ["elf", Party.BAT.elf]
	# 고블린 둘이 저절로 쏘는 대로 맞고 서 있습니다
	world.coach.done.erase("bat")
	await _under_ledge(["reed"], false)
	var hits := []
	var tips := []
	var on := false
	var from := world.clock
	while hits.size() < 9 and world.clock - from < 90.0:
		hero.hp = Rules.HERO.hp
		var was := _pelts()
		await _frames(1)
		if _pelts() > was:
			hits.append(world.clock)
		if not _tip().is_empty() and not on:
			tips.append([world.clock, hits.size()] + _tip())
			_shoot("stones_tip%d" % tips.size())
		on = not _tip().is_empty()
	print("  맞은 때 %s, 귀띔 %s" % [hits.map(func(at: float) -> String: return "%.1f" % (at - from)), tips.map(func(tip: Array) -> String: return "%.1f %s" % [tip[0] - from, tip[3]])])
	_check("돌멩이에 처음 맞고 1초쯤 뒤에 리드가 쳐 내라고 외친다", tips.size() > 0 and tips[0].slice(2) == reed and tips[0][0] - hits[0] > 0.95 and tips[0][0] - hits[0] < 1.3)      # 맞을 때마다 화면이 잠깐 멎는 만큼 늦어집니다
	var more: int = hits.filter(func(at: float) -> bool: return tips.size() > 1 and at > tips[0][0] and at < tips[1][0] - 0.9).size()
	_check("그 뒤로 세 번 더 맞으면 한 번 더 말한다 (%d번)" % more, tips.size() > 1 and more == 3 and tips[1].slice(2) == reed)
	_check("아홉 번을 맞아도 두 번까지만 말한다", hits.size() == 9 and tips.size() == 2)
	# 쓰러져 다시 하면 새 싸움입니다
	await _fall()
	await _until(func() -> bool: return world.fighting, 4.0)
	var sling: Goblin = (await _stand_under(["reed"]))[0]
	_check("쓰러져 다시 할 때도 아직 쳐 낼 줄 모르면 일러 준다", await _pelt(sling, 1) == [reed])
	# 말하는 사람
	sling = (await _under_ledge(["elf"]))[0]
	_quiet(_mate("elf"))
	_check("리드가 주저앉아 있으면 에일라가 존댓말로 한다", await _pelt(sling, 1) == [elf])
	sling = (await _under_ledge(["elf"]))[0]
	var wolf := world.foes.filter(func(foe: Bandit) -> bool: return foe is Wolf)[0] as Wolf
	wolf._grab(_mate("elf"))
	_check("늑대에게 끌려가는 동안에는 하지 못한다", await _pelt(sling, 1, 1.3) == [] and _mate("elf").mode == "dragged")
	wolf.take(1.0, Vector2.RIGHT, 0.0, false)
	await _until(func() -> bool: return _mate("elf").mode == "", 2.0)
	_quiet(_mate("elf"))
	_check("놓여난 뒤에 또 맞으면 그때 한다", await _pelt(sling, 1) == [elf])
	sling = (await _under_ledge(["reed", "elf"]))[0]
	_quiet(_mate("elf"))
	world.party.sicken(_mate("reed"), "web")
	_check("리드가 묶여 있어도 에일라가 한다", await _pelt(sling, 1) == [elf] and world.party.bound(_mate("reed")))
	sling = (await _under_ledge([]))[0]
	_check("둘 다 쓰러져 있으면 아무도 말하지 않는다", await _pelt(sling, 4) == [])
	_mate("reed").rise()
	await _until(func() -> bool: return _mate("reed").mode == "", 3.0)
	_quiet(_mate("reed"))
	_check("일어난 뒤에 또 맞으면 그때 말한다", await _pelt(sling, 1) == [reed])
	# 여정의 길에서 만나는 고블린의 돌멩이는 쳐 낼 수 없습니다
	sling = (await _under_ledge(["reed"]))[0]
	var other := world.join("goblin_sling", sling.position) as Goblin
	other._wait = 999.0
	_check("늑대굴의 구경꾼이 아닌 고블린의 돌멩이에는 말하지 않는다", await _pelt(other, 5) == [])
	# 쳐 내기
	for arm: String in ["sword", "great"]:
		world.coach.done.erase("bat")
		sling = (await _under_ledge(["reed"]))[0]
		hero.wield(arm)
		hero.hp = Rules.HERO.hp
		hero.safe = 0.0
		_throw(sling)
		await _until(func() -> bool: return _pelts() == 1, 1.0)
		await _until(func() -> bool: return hero.state == "idle", 1.0)      # 휘청임이 끝나자마자, 말이 나오기 전에 쳐 냅니다
		hero.safe = 0.0
		hero.facing = (sling.position - hero.position).normalized()
		hero.press("attack")
		await _until(func() -> bool: return hero.state == "attack" and hero.t >= float(hero.blows[0].hit) - 0.06, 1.0)
		_throw(sling, 60.0)
		var batted := await _until(func() -> bool: return sling.state == "topple", 2.0)
		_check("%s: 쳐 낸 돌멩이에 고블린이 나자빠지고, 하려던 귀띔은 하지 않는다" % arm, batted and world.coach.done.has("bat") and await _pelt((await _under_ledge(["reed"]))[0], 5) == [])
	world.coach.done.erase("bat")


# --- 싸우며 고치를 베기 ---

func _all_hung() -> bool:
	return world.drama._pods.values().all(func(pod: Pod) -> bool: return pod.visible and not pod.broken and not pod.empty) and world.drama._out.is_empty() and not world.drama._sack.visible


## 거미와 싸우는 중으로 만듭니다. 장면은 이미 본 것이고, 거미는 쓰러지지 않습니다.
func _spar(arm: String) -> void:
	_arms = [arm]
	await _stand_before("cocoon")
	world._seen[2] = true
	world.begin(2, true)
	world.hero.wield(arm)
	world.hero.position = world.settle(Fight._point(world._data.fights[2].retry))
	world.party.gather()
	await _until(func() -> bool: return world.fighting, 3.0)
	_spider().hp = 99999.0


func _part_pods() -> void:
	var stage := world.drama
	var hero := world.hero
	for arm: String in ["sword", "great"]:
		await _spar(arm)
		var spider := _spider()
		_check("%s: 싸움이 시작될 때 고치 셋과 자루가 매달려 있다" % arm, _all_hung())
		var many := await _cut_down("thief")
		_check("%s: 고치는 %d번 베면 열린다" % [arm, many], many == (4 if arm == "sword" else 2) and stage._pods.thief.empty)
		_check("곁에 매달린 자루도 함께 떨어진다", not stage._pods.load.visible and stage._sack.visible)
		await _frames(1)
		_check("고치 속에서 하던 말은 끊긴다", not world.speech.showing().has(stage._rules.cocoon.lines.mmph[1]))
		_shoot("pods_%s_1_open" % arm)
		await _frames(40)
		_shoot("pods_%s_2_daze" % arm)
		for id: String in ["sling_a", "sling_b"]:
			await _cut_down(id)
		hero.position = world.settle(Fight._point(stage._rules.grove) + Vector2(150, 150))
		await _lend_a_hand(arm, spider)
		_check("빈 고치는 베어도 아무 일이 없다", await _cut_nothing())
		if arm == "sword":
			await _drift_away(spider)
		else:
			await _win_with_all(spider)
	# 불을 풀면 둘레의 고치가 한꺼번에 열립니다
	await _spar("great")
	hero.position = world.settle((stage._pods.thief as Pod).position + Vector2(-20, 60))
	world.cut_to(world._hero_view())
	hero.heat = 1.0
	hero.safe = 9.0
	hero.press("skill_1")
	await _until(func() -> bool: return stage._pods.thief.empty, 2.0)
	_check("불을 풀면 바로 열린다", stage._pods.thief.empty)
	_shoot("pods_fire")


## 고치에서 나온 셋이 거드는지 34초 동안 봅니다.
func _lend_a_hand(arm: String, spider: Spider) -> void:
	var stage := world.drama
	var from := world.clock
	var heard := {}
	var shots: Array[float] = []
	var opened := 0.0
	var flying := 0
	var hid := 0.0
	var near := INF
	var reel := false
	while world.clock - from < 34.0:
		world.hero.safe = 1.0
		spider.hp = 99999.0
		await _frames(1)
		for text: String in world.speech.showing():
			heard[text] = int(heard.get(text, 0)) + (0 if heard.has(text) else 1)
		var now: int = stage._stones.size()
		if now > flying:
			_shoot("pods_%s_3_stone%d" % [arm, shots.size()])
		if now < flying:
			shots.append(world.clock - from)
			if spider.state in ["reel", "tumble"] or spider.shaken > 0.0:      # 매달려 있었으면 실이 흔들립니다
				opened += 1.0
				_shoot("pods_%s_4_eye%d" % [arm, shots.size()])
		flying = now
		reel = spider.state == "reel"
		for id: String in ["sling_a", "sling_b"]:
			if stage._out[id].do in ["wait", "aim", "loose"]:
				near = minf(near, Rules.span(stage._gang[id].position - spider.position))
		if hid == 0.0 and stage._out.thief.do == "hide" and stage._gang.thief.position.distance_to(_mate("priest").position) < 96.0:
			hid = world.clock - from
			_shoot("pods_%s_5_hide" % arm)
	print("  돌멩이 %s초, 휘청인 것 %d번, 거미와 가장 가까웠던 거리 %.0f, 말 %s" % [", ".join(shots.map(func(sec: float) -> String: return "%.1f" % sec)), opened, near, heard.keys()])
	_check("%s: 새총 고블린 둘이 %d번 쏘아 거미가 %d번 휘청이거나 실에서 흔들린다" % [arm, shots.size(), opened], shots.size() >= 3 and opened >= shots.size() * 0.6)
	_check("%s: 단검 고블린은 자루를 안고 %.1f초 만에 토비의 뒤에 숨는다" % [arm, hid], hid > 0.0 and hid < 9.0 and stage._holder == stage._gang.thief)
	_check("고블린이 살았다고 외치고, 눈이라고 외친다", stage._said.has("saved") and heard.has(stage._rules.cocoon.lines.eye[1]))
	_check("고블린은 물건이나 벽에 걸쳐 서지 않는다", ["sling_a", "sling_b", "thief"].all(func(id: String) -> bool: return world.settle(stage._gang[id].position).distance_to(stage._gang[id].position) < 12.0))


## 셋을 모두 풀어 준 채 이기면, 에일라가 활을 쏠 것 없이 바로 모여 쑥덕거립니다.
func _win_with_all(spider: Spider) -> void:
	spider.take(9999999.0, Vector2.RIGHT, 0.0, true)
	_check("셋을 모두 풀어 준 채 이겨도 장면이 나온다", await _until(func() -> bool: return world.drama.beat == "fair", 6.0))
	var sec := await _watch("fair")
	_check("자루를 돌려받기까지 %.1f초" % sec, world.drama.did("fair") and sec > 20.0 and sec < 48.0)
	_check_clean("셋을 모두 풀어 준 뒤의 fair")


## 싸움이 숲 밖의 남동쪽 길로 흘러 나가면 거미는 실을 타고 제 숲으로 돌아가고, 그리로 따라 들어가면 셋이 다시 거듭니다.
func _drift_away(spider: Spider) -> void:
	var stage := world.drama
	var out := world.settle(Vector2(6040, 2545))
	world.hero.position = out
	world.party.gather()
	spider.position = world.settle(out + Vector2(-190, -90))
	world.cut_to(world._hero_view())
	stage._stones.clear()
	for id: String in ["sling_a", "sling_b"]:      # 겨누던 것은 그칩니다. 다음 돌멩이는 따라온 뒤에 쏩니다
		stage._free(stage._gang[id])
		stage._do(stage._out[id], "wait")
		stage._out[id].next = minf(stage._out[id].next, 6.0)
	var from := world.clock
	var grove := _at_grove()
	var gone := await _until(func() -> bool:
		world.hero.safe = 1.0
		spider.hp = 99999.0
		return spider._high <= 0.0 and Rules.span(spider.position - grove) < float(Rules.SPIDER.roam) + 30.0, 12.0)
	_shoot("pods_drift_home")
	_check("숲 밖으로 나가면 거미는 %.1f초 만에 제 숲으로 돌아간다 (한가운데에서 %.0fpx)" % [world.clock - from, Rules.span(spider.position - grove)], gone)
	world.hero.position = world.settle(grove + Vector2(60, 120))
	world.party.gather()
	world.cut_to(world._hero_view())
	from = world.clock
	var shots := []
	var least := INF
	while world.clock - from < 26.0:
		world.hero.safe = 1.0
		spider.hp = 99999.0
		var flying: int = stage._stones.size()
		await _frames(1)
		if stage._stones.size() > flying:
			shots.append(roundi(Rules.span(stage._stones[-1].from - spider.position)))
			least = minf(least, world.clock - from)
			_shoot("pods_drift_%d" % shots.size())
	var apart: float = stage._gang.thief.position.distance_to(_mate("priest").position)
	_check("숲으로 따라 들어가면 새총 고블린이 다시 쏜다 (%.0f초 뒤, 거미에게서 %s px)" % [least, shots], shots.size() >= 2 and shots.max() < 860)
	_check("단검 고블린도 토비를 따라온다 (%.0fpx)" % apart, apart < 170.0)


func _at_grove() -> Vector2:
	return Fight._point(world.drama._rules.grove)


func _cut_nothing() -> bool:
	var pod: Pod = world.drama._pods.sling_a
	var was: Vector2 = world.drama._gang.sling_a.position
	world.hero.position = world.settle(pod.position + Vector2(-30, 40))
	world.hero.facing = (pod.position - world.hero.position).normalized()
	world.hero.press("attack")
	await _frames(40)
	return pod.empty and world.drama._gang.sling_a.position.distance_to(was) < 400.0 and world.drama._out.size() == 3
