extends "res://tests/drama.gd"
## 붉은 안개 숲의 첫 빈터에서 고블린에게 감자 자루를 빼앗기고 늑대 떼를 만나는 장면(scripts/world/sack.gd)의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=red_forest --sack [--shots=폴더]
## whole: 빈터의 앞에서 시작해 자루를 빼앗기고, 사방의 늑대와 싸우고, 이긴 뒤 감자가 없는 것을 알기까지. 장면마다 걸린 시간을 적습니다
## again: 늑대에게 쓰러지면 둘러싸인 한가운데에서 장면 없이 다시 싸우는지, 도중에 처음부터 하면 처음의 모습인지
## skip:  말을 모두 바로 넘겨도 넷과 고블린과 늑대가 제자리에 서고 싸움이 시작되는지
## edge:  빈터의 위쪽이나 아래쪽에 붙어 지나가도 장면을 지나치지 않는지
##   --from, --until 에 적는 장면은 snatch, gone 입니다. 그 밖의 인자는 drama.gd 에 있습니다

const DOOR := Vector2(4800, 4840)      # 빈터의 앞
const BEATS := ["snatch", "gone"]
const LONG := {"snatch": [26.0, 42.0], "gone": [11.0, 24.0]}
const SNAP := {"supper": 1.7, "snatch": 0.42, "chase": 1.0, "laugh": 0.8, "hush": 0.5, "eyes": 2.7, "hide": 1.6, "draw": 0.7, "howl": 1.1, "still": 0.5, "turn": 0.7, "trail": 1.5}


func _ready() -> void:
	_parts = ["whole", "again", "skip", "edge"]
	_arms = ["sword"]
	_beats = BEATS
	_long = LONG
	_snaps = SNAP
	await _play("SACK")


func _litter() -> Array[String]:
	var out: Array[String] = []
	if world.fight > 0 or world.drama._slipping < 0.0:
		for one: Node2D in world.drama._gang.values():
			if one.visible:
				out.append("고블린 %s" % one.get("id"))
		if world.drama._sack.visible:
			out.append("감자 자루")
	return out


func _stand_before(beat: String) -> void:
	world.restart()
	await _frames(3)
	for id: String in ["sword", "great"]:
		world.hero.own(id)
	world.hero.cool()
	if beat == "gone":
		world._seen[0] = true
		world.begin(1, true)
		world._calm = 0.0
	world.hero.position = world.settle(DOOR if beat == "snatch" else Vector2(3760, 4700))
	world.hero.facing = Vector2.LEFT
	world.party.gather()
	world.cut_to(world._hero_view())
	world.hero.wield(_arms[0])


func _wolves_ready() -> bool:
	return world.fighting and world.fight == 0 and world.foes.all(func(foe: Bandit) -> bool: return foe.awake and not (foe as Wolf).shut and foe.can_be_hit())


## 넷이 등을 맞대고, 고블린 셋은 그 사이에 숨어 있는지.
func _in_place() -> bool:
	var back: Dictionary = world.drama._rules.snatch.back
	var hide: Dictionary = world.drama._rules.snatch.hide
	for id: String in back:
		var who: Node2D = world.hero if id == "hero" else _mate(id)
		if who.position.distance_to(Fight._point(back[id])) > 24.0:
			print("  %s 의 자리 %s" % [id, who.position.round()])
			return false
	return hide.keys().all(func(id: String) -> bool: return world.drama._gang[id].visible and world.drama._gang[id].position.distance_to(Fight._point(hide[id])) < 6.0)


# --- 처음부터 끝까지 ---

func _part_whole() -> void:
	var stage := world.drama
	var hero := world.hero
	var first := maxi(BEATS.find(_start), 0)
	await _stand_before(BEATS[first])
	if first == 0:
		await _frames(30)
		_check("다가가기 전에는 늑대의 눈도 고블린도 보이지 않는다", world.foes.all(func(foe: Bandit) -> bool: return (foe as Wolf).shut and not foe.visible) and stage._gang.values().all(func(one: Node2D) -> bool: return not one.visible))
		for table: String in ["enter", "stop", "back", "gang", "hide"]:
			for id: String in stage._rules.snatch[table]:
				var at := Fight._point(stage._rules.snatch[table][id])
				if world.settle(at).distance_to(at) > 3.0:
					_check("%s.%s 의 자리에 설 수 있다 %s → %s" % [table, id, at, world.settle(at).round()], false)
		await _until_near(Vector2(4300, 4560))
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
	_check("이기고 나면 토비가 뒤를 돌아본다", await _until(func() -> bool: return stage.beat == "gone", 4.0))
	var sec := await _watch("gone")
	_check("감자가 없는 것을 아는 장면 %.1f초, 말 %d마디" % [sec, _said.size()], _said.size() == 6 and stage.did("gone") and _fits("gone", sec))
	_check_clean("이긴 뒤의 장면")
	_check("흘리고 간 감자는 그 뒤에도 남아 있다", stage._trail.visible)
	await _frames(150)
	_check("한 번만 나온다", stage.beat == "")


# --- 다시 하기 ---

func _part_again() -> void:
	var stage := world.drama
	_read = 0.0
	await _stand_before("snatch")
	await _until_near(Vector2(4300, 4560))
	await _watch("snatch")
	await _frames(30)
	await _fall()
	var retry := Fight._point(world._data.fights[0].retry)
	_check("늑대에게 쓰러지면 둘러싸인 한가운데에서 다시 한다 %s" % world.hero.position.round(), world.hero.position.distance_to(retry) < 90.0)
	await _until(func() -> bool: return world.fighting, 3.0)
	_check("장면 없이 바로 싸우고, 고블린은 없다", stage.beat == "" and _wolves_ready() and _litter().is_empty())
	_shoot("again")
	for beat: String in BEATS:      # 장면의 도중에 처음부터
		for wait: int in ([100, 260, 520, 900] if beat == "snatch" else [140]):
			_read = -1.0
			await _stand_before(beat)
			if beat == "snatch":
				await _until_near(Vector2(4300, 4560))
			await _until(func() -> bool: return stage.beat == beat, 4.0)
			var began := stage.beat == beat
			await _frames(wait)
			var where := stage.moment
			world.restart()
			await _frames(4)
			_check("%s 의 %s 에서 처음부터 하면 처음의 모습이다" % [beat, where], began and stage.beat == "" and world.fight == 0 and world.foes.all(func(foe: Bandit) -> bool: return (foe as Wolf).shut) and not stage._trail.visible)
			_check_clean("%s 의 %s" % [beat, where])


# --- 모두 넘기기 ---

func _part_skip() -> void:
	_read = 0.0
	await _stand_before("snatch")
	await _until_near(Vector2(4300, 4560))
	var sec := await _watch("snatch")
	_check("늑대를 만나는 장면을 넘기면 %.1f초이고 모두 제자리에 있다" % sec, _in_place())
	await _frames(2)
	_check("바로 싸움이 시작된다", _wolves_ready())
	_check_clean("넘긴 장면")
	await _stand_before("gone")
	await _until(func() -> bool: return world.drama.beat == "gone", 4.0)
	sec = await _watch("gone")
	_check("이긴 뒤의 장면을 넘기면 %.1f초이다" % sec, world.drama.did("gone"))
	_check_clean("넘긴 이긴 뒤의 장면")
	_read = -1.0


# --- 가장자리로 지나가기 ---

func _part_edge() -> void:
	for side: float in [-1.0, 1.0]:
		await _stand_before("snatch")
		var from := world.clock
		var turned := 0      # 벽의 모서리에 걸리면 잠깐 벽에서 떨어져 갑니다
		while world.drama.beat == "" and world.clock - from < 16.0 and not world.fighting:
			var was := world.hero.position
			_move = Vector2(-1.0, side if turned <= 0 else -side).normalized()
			await _frames(1)
			turned = 12 if world.hero.position.distance_to(was) < 0.5 else turned - 1
		_move = Vector2.ZERO
		_check("%s 가장자리로 지나가도 장면이 시작된다 %s" % ["위쪽" if side < 0.0 else "아래쪽", world.hero.position.round()], world.drama.beat == "snatch")
