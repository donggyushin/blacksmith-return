extends "res://tests/allies.gd"
## 들꽃 고개의 두 싸움과 그 앞뒤의 장면(scripts/world/unsheathe.gd)의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=flower_pass --unsheathe [--shots=폴더]
## whole: 초원의 앞에서 시작해 꽃 → 왕말벌과의 싸움 → 꿀 → 빈터까지 걷기 → 칼을 뽑는 장면 → 큰 괴물과의 싸움 → 이긴 뒤까지. 장면마다 걸린 시간을 적습니다
## again: 두 싸움에서 저마다 쓰러져 봅니다. 그 싸움의 앞에서 다시 하는지, 장면이 또 나오지 않는지, 처음부터 다시 하면 처음의 모습인지
## skip:  말을 모두 바로 넘겨도 사람과 괴물이 제자리에 서고 싸움이 시작되는지
## edge:  벽에 붙어 지나가도 두 장면을 지나치지 않는지
## measure: 이 땅에서 두 싸움의 난이도를 봇으로 잽니다(--part=measure --tries=10 --slip=0.35 --arm=sword. --pick=1 은 큰 괴물만). 장면 없이 싸움만 하므로, 쓰러진 뒤에 다시 하는 싸움과 같습니다
##   잰 값(2026-12-30, 넷): 왕말벌은 slip 0.35 로 칼과 대검 40판씩을 모두 이기고 10~16초(가운데 13초), 큰 괴물은 칼로 24판에 21(55~64초), 대검으로 24판에 20(39~50초). slip 0 은 어느 싸움에서도 한 대도 맞지 않습니다
##   --part=whole,again,skip,edge    그것만 봅니다.   --from=draw    그 장면의 앞에서 시작합니다(flower, honey, draw, won).   --until=draw    그 장면까지만 합니다.
##   --read=1.2    말마다 읽는 시간(적지 않으면 글자 수만큼. 0 이면 바로 넘김)
##   --shots 와 --every=0.1 을 함께 적으면 장면을 촘촘히 찍습니다. --only=draw 는 그 장면만(fight 는 싸움). 적지 않으면 마디(moment)마다 한 장씩 찍습니다
##   --arm=great    대검으로 합니다.   --set=draw.stab:3170,2210    표의 자리를 바꿔 봅니다

const FIELD := Vector2(2700, 4120)      # 두 장면의 앞
const CLEARING := Vector2(4260, 2322)
const BEATS := ["flower", "honey", "draw", "won"]
const LONG := {"flower": [8.0, 16.0], "honey": [14.0, 30.0], "draw": [35.0, 55.0], "won": [11.0, 24.0]}      # 글자 수만큼 읽을 때 장면마다 알맞은 길이(초)
## 마디가 시작되고 이만큼 뒤에 찍습니다. 적지 않은 것은 0.4초
const SNAP := {"flower": 1.3, "fly": 1.0, "nest": 1.95, "honey": 0.8, "stare": 0.9, "print": 4.4, "step": 1.0, "trees": 1.2, "out": 1.3, "roar": 0.5, "charge": 1.35, "walks": 1.2, "face": 2.6, "swept": 0.95, "kneel": 1.3, "shadow": 1.5, "loom": 1.2, "shield": 1.6, "sigh": 1.4,
	"hand": 0.9, "drawn": 0.32, "dash": 0.2, "stab": 0.28, "rise": 1.3, "now": 1.0, "alive": 1.0, "flop": 0.9, "blade": 1.2}

var _start := ""
var _until_beat := ""
var _read := -1.0
var _only_beats: PackedStringArray = []
var _picks: Array = [0, 1]
var _rolling := false
var _since := 0.0
var _shot := 0
var _said: Array[String] = []


func _ready() -> void:
	_parts = ["whole", "again", "skip", "edge"]
	_arms = ["sword"]
	_read_args()
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--from="):
			_start = value
		elif arg.begins_with("--until="):
			_until_beat = value
		elif arg.begins_with("--read="):
			_read = float(value)
		elif arg.begins_with("--only="):
			_only_beats = value.split(",")
		elif arg.begins_with("--every="):
			_rolling = _shots != ""
		elif arg.begins_with("--pick="):
			_picks = [int(value)]
		elif arg.begins_with("--set="):
			for pair in value.split(";"):
				var spot := pair.get_slice(":", 0)
				var at := pair.get_slice(":", 1).split_floats(",")
				world.unsheathe._rules[spot.get_slice(".", 0)][spot.get_slice(".", 1)] = [at[0], at[1]]
	for card: String in Coach.CARDS:      # 처음 보는 예고에서 시간이 느려지는 안내를 끕니다
		world.coach.done[card] = true
	if DisplayServer.get_name() == "headless":      # 창이 없으면 화면이 정사각형으로 잡힙니다
		get_window().size = Vector2i(1280, 720)
	await _frames(3)
	for part in _parts:
		await call("_part_" + part)
	print("UNSHEATHE %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


## 촘촘히 찍습니다(--every).
func _process(delta: float) -> void:
	if not _rolling:
		return
	_since += delta
	var beat := world.unsheathe.beat if world.unsheathe.beat != "" else ("fight" if world.fighting else "walk")
	if _since < _every - 0.001 or not (_only_beats.is_empty() or _only_beats.has(beat)):
		return
	_since = 0.0
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join("%04d_%s_%s.png" % [_shot, beat, world.unsheathe.moment]))
	_shot += 1


# --- 도구 ---

## 이 장면의 앞에 세웁니다. 그 앞의 일은 다 한 것으로 합니다.
func _stand_before(beat: String) -> void:
	var hero := world.hero
	var index := BEATS.find(beat)
	world.restart()
	await _frames(3)
	for id: String in ["sword", "great"]:
		hero.own(id)
	hero.cool()
	if index >= 1:
		world._seen[0] = true
	if index >= 2:
		world.unsheathe._mark("honey")
	if index >= 3:
		world._seen[1] = true
	if index >= 1:
		world.begin(1 if index < 3 else 2, true)
		world._calm = 0.0
	_place_all({"flower": FIELD, "honey": Vector2(3420, 4120), "draw": CLEARING, "won": Vector2(3300, 2290)}[beat])
	hero.wield(_arms[0])


func _place_all(at: Vector2) -> void:
	world.hero.position = world.settle(at)
	world.hero.facing = Vector2.LEFT if at == CLEARING else Vector2.RIGHT
	world.party.gather()
	world.cut_to(world._hero_view())


func _until_near(to: Vector2, sec := 40.0) -> bool:
	var from := world.clock
	while world.hero.position.distance_to(to) > 20.0 and world.clock - from < sec and world.unsheathe.beat == "" and not world.fighting and not world.passage.busy:
		_move = _way(to)
		await _frames(1)
	_move = Vector2.ZERO
	return world.hero.position.distance_to(to) <= 20.0


## 장면이 끝날 때까지, 말마다 읽고 넘깁니다. 걸린 시간을 돌려주고, 나온 말은 _said 에 모읍니다.
func _watch(beat: String, sec := 150.0) -> float:
	var gone := 0.0
	var since := 0.0
	var moment := ""
	var snap := 0.0
	_said.clear()
	while world.unsheathe.beat == beat and gone < sec:
		await _frames(1)
		if world.unsheathe.beat != beat:      # 바로 이어지는 싸움에서 하는 말은 세지 않습니다
			break
		var dt := get_process_delta_time()
		gone += dt
		since += dt
		snap -= dt
		if world.unsheathe.moment != moment:
			moment = world.unsheathe.moment
			snap = SNAP.get(moment, 0.4)
			print("  %5.1f초 %s" % [gone, moment])
		if snap <= 0.0 and snap > -dt and not _rolling and moment != "":
			_shoot("%s_%02d_%s" % [beat, SNAP.keys().find(moment), moment])
		var now: String = world.dialog.showing() if world.dialog.open else ""
		for text: String in world.speech.showing():
			now = text
		if now != "" and (_said.is_empty() or _said[-1] != now):
			_said.append(now)
			since = 0.0
			print("        %5.1f초 「%s」" % [gone, now])
		if world.dialog.open and world.dialog.full() and since > (_read if _read >= 0.0 else Speech.reading(now)):
			world.dialog.press()
			since = 0.0
		elif _read == 0.0 and not world.dialog.open:
			world.unsheathe.press()
	return gone


## 장면의 길이가 알맞은지. 읽는 시간을 따로 적었으면 재지 않습니다.
func _fits(beat: String, sec: float) -> bool:
	return _read >= 0.0 or (sec >= LONG[beat][0] and sec <= LONG[beat][1])


func _part_measure() -> void:
	for arm in _arms:
		for index: int in _picks:
			var lost := 0
			var times := []
			var hits := []
			var left := []
			var shares := {}
			var tables := {"노려짐": {}, "받은 피해": {}, "주저앉음": {}, "일으킴": {}}
			for i in _tries:
				await _stand_before("draw" if index == 1 else "flower")
				for scene: String in ["honey", "won"]:
					if not world.unsheathe.did(scene):
						world.unsheathe._mark(scene)
				world._seen[index] = true
				world.begin(index, true)
				_place_all(Fight._point(world._data.fights[index].retry))
				world.hero.wield(arm)
				var toward := Fight._point(world._data.fights[index].enemies[0].slice(1))
				_move = _way(toward)
				await _until(func() -> bool:
					_move = _way(toward)
					return world.fighting, 20.0)
				_move = Vector2.ZERO
				_hits = 0
				var from := world.clock
				var won := await _win(index)
				lost += 0 if won else 1
				times.append(snappedf(world.clock - from, 0.1))
				hits.append(_hits)
				left.append(int(world.hero.hp) if won else 0)
				for id: String in world.party.dealt:
					shares[id] = float(shares.get(id, 0.0)) + float(world.party.dealt[id])
				var now := {"노려짐": world.party.aimed, "받은 피해": world.party.suffered, "주저앉음": world.party.downs, "일으킴": world.party.raised}
				for what: String in now:
					for id: String in now[what]:
						tables[what][id] = float(tables[what].get(id, 0.0)) + float(now[what][id])
			print("  준 피해 %s" % _shares(shares))
			print("  %s" % "  ".join(tables.keys().map(func(what: String) -> String: return "%s %s" % [what, _counts(tables[what])])))
			print("%s  %s  slip %.2f  진 판 %d/%d  걸린 시간 %s  맞은 횟수 %s  남은 체력 %s" % [arm, world._data.fights[index].name, _slip, lost, _tries, times, hits, left])


## 봇이 이 싸움을 끝까지 합니다. 이겼으면 true.
func _win(index: int, sec := 200.0) -> bool:
	var deaths := world.deaths
	var from := world.clock
	_mind = _fight
	while world.fight == index and world.clock - from < sec and world.deaths == deaths:
		await _frames(1)
	_mind = Callable()
	_move = Vector2.ZERO
	print("  싸움 %.1f초, 남은 체력 %d" % [world.clock - from, world.hero.hp])
	return world.fight > index


func _brute() -> Brute:
	for foe in world.foes:
		if foe is Brute:
			return foe
	return null


## 장면이 끝난 뒤에 남아 있으면 안 되는 것들.
func _check_clean(what: String, posing := false) -> void:
	var left: Array[String] = []
	for who: Node2D in [world.hero, _mate("reed"), _mate("elf"), _mate("priest")]:
		if who.get("staged") != "":
			left.append("%s 의 몸짓 %s" % [who.name, who.get("staged")])
		if not (who.get("figure") as Figure).modulate.is_equal_approx(Color.WHITE):
			left.append("%s 의 그늘" % who.name)
	for mate in world.party.mates:
		if mate.figure.position != Vector2.ZERO:
			left.append("%s 의 뜬 발" % mate.id)
	for foe in world.foes:
		if foe is Beast and (foe as Beast).staged != "" and not posing:
			left.append("%s 의 몸짓" % foe.kind)
	for mate in world.party.mates:
		if not mate.following:
			left.append("%s 가 따라오지 않음" % mate.id)
	if world.over or world.unsheathe.beat != "":
		left.append("장면이 닫히지 않음")
	if world.unsheathe._held.visible or world.unsheathe._toted:
		left.append("손에 든 물건")
	_check("%s 뒤에 남은 것이 없다 %s" % [what, ", ".join(left)], left.is_empty())


# --- 처음부터 끝까지 ---

func _part_whole() -> void:
	var stage := world.unsheathe
	var hero := world.hero
	var first := maxi(BEATS.find(_start), 0)
	var last := BEATS.find(_until_beat) if _until_beat != "" else BEATS.size() - 1
	await _stand_before(BEATS[first])
	if first == 0:
		_check("다가가기 전에는 하나만 꽃인 척하고 있고 나머지는 보이지 않는다", world.foes.size() == 4 and world.foes[0].visible and world.foes.slice(1).all(func(foe: Bandit) -> bool: return foe.away))
		await _until_near(Vector2(3300, 4120))
		_check("초원에 들어서면 꽃의 장면이 시작된다", stage.beat == "flower" and world.over)
		var sec := await _watch("flower")
		_check("꽃의 장면 %.1f초, 말 %d마디" % [sec, _said.size()], _said.size() == 4 and _fits("flower", sec))
		await _frames(2)
		_check("장면이 끝나면 바로 넷과의 싸움이 시작된다", world.fighting and world.fight == 0 and world.foes.all(func(foe: Bandit) -> bool: return foe.awake and not foe.away))
		_check_clean("꽃의 장면")
		if last == 0:
			return
		var drawn := false
		var bees := {}
		_mind = _fight
		var from := world.clock
		var deaths := world.deaths
		while world.fight == 0 and world.clock - from < 200.0 and world.deaths == deaths:
			await _frames(1)
			drawn = drawn or (_mate("reed") as FellowReed)._bare
			for foe in world.foes:
				if foe is Hornet:
					bees[foe.get_instance_id()] = true
		_mind = Callable()
		_check("왕말벌 넷과 벌집에서 마저 나온 셋을 이긴다 %.1f초, 남은 체력 %d" % [world.clock - from, hero.hp], world.fight == 1 and bees.size() == 7)
		_check("그동안 리드는 칼을 뽑지 않는다", not drawn)
	if first <= 1:
		_check("이기고 나면 벌집이 떨어지는 장면이 나온다", await _until(func() -> bool: return stage.beat == "honey", 4.0))
		var sec := await _watch("honey")
		_check("꿀의 장면 %.1f초, 말 %d마디" % [sec, _said.size()], _said.size() == 7 and _fits("honey", sec))
		_check("꿀단지를 하나 얻었다", hero.bag.count("honey") == 1 and stage.did("honey"))
		_check("벌집은 떨어진 모습이다", stage._dropped.visible and not stage._hung.visible)
		_check_clean("꿀의 장면")
		await _frames(150)
		_check("한 번만 나온다", stage.beat == "" and hero.bag.count("honey") == 1)
		if last <= 1:
			return
		if first > 0 or "--jump" in OS.get_cmdline_user_args():
			_place_all(CLEARING)
	if first <= 2:
		for spot in _road_to_clearing():
			if not await _until_near(spot):
				break
		await _until_near(Vector2(3900, 2310))
		_check("빈터에 들어서면 칼을 뽑는 장면이 시작된다", stage.beat == "draw" and world.over)
		var sec := await _watch("draw")
		_check("칼을 뽑는 장면 %.1f초, 말 %d마디" % [sec, _said.size()], _said.size() == 9 and _fits("draw", sec))
		var foe := _brute()
		await _frames(1)
		_check("바로 싸움이 이어지고 큰 틈이 열려 있다 %.1f초" % foe.gap, world.fighting and world.fight == 1 and foe.gap > 2.5 and foe.can_be_hit())
		_check("체력은 가득하고 리드는 칼을 들고 있다", hero.hp == float(Rules.HERO.hp) and (_mate("reed") as FellowReed)._bare)
		_check("나무 셋이 쓰러져 있다", stage._trees.all(func(tree: Dictionary) -> bool: return tree.down.visible and not tree.stand.visible))
		_check_clean("칼을 뽑는 장면")
		var had := foe.hp
		hero.facing = (foe.position - hero.position).normalized()
		_move = _way(foe.position)
		await _until(func() -> bool: return Rules.span(foe.position - hero.position) < 150.0, 1.0)
		_move = Vector2.ZERO
		hero.press("attack")
		_check("돌아온 첫 칼이 크게 들어간다", await _until(func() -> bool: return foe.hp < had - 20.0, 0.8))
		print("  첫 칼 %d" % (had - foe.hp))
		_shoot("draw_99_first")
		if last <= 2:
			return
		_check("큰 괴물을 이긴다", await _win(1))
	_check("이기고 나면 넷이 숨을 고르는 장면이 나온다", await _until(func() -> bool: return stage.beat == "won", 4.0))
	var time := await _watch("won")
	_check("이긴 뒤의 장면 %.1f초, 말 %d마디" % [time, _said.size()], _said.size() == 4 and stage.did("won") and _fits("won", time))
	_check("리드는 칼을 넣었다", not (_mate("reed") as FellowReed)._bare)
	_check_clean("이긴 뒤의 장면")
	await _frames(150)
	_check("한 번만 나온다", stage.beat == "")


## 초원에서 빈터까지 걷는 길(맵 json 의 route 에서 빈터의 바로 앞까지).
func _road_to_clearing() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var on := false
	for pair: Array in world._data.route:
		var at := Fight._point(pair)
		on = on or (at.x > 3700.0 and at.y > 3500.0)
		if on:
			if at.y < 2500.0:
				break
			out.append(at)
	return out if world.hero.position.y > 3000.0 else ([] as Array[Vector2])


# --- 다시 하기 ---

func _part_again() -> void:
	var stage := world.unsheathe
	var hero := world.hero
	await _stand_before("flower")
	await _until_near(Vector2(3300, 4120))
	_read = 0.0
	await _watch("flower")
	await _frames(20)
	await _fall()
	_check("말벌에게 쓰러지면 초원의 앞에서 다시 한다 %s" % hero.position.round(), hero.position.distance_to(Fight._point(world._data.fights[0].retry)) < 90.0)
	_check("다시 하는 말벌 넷은 꽃인 척하지 않고 떠 있다", world.foes.size() == 4 and world.foes.all(func(foe: Bandit) -> bool: return not foe.away and (foe as Hornet).staged == ""))
	await _until_near(Vector2(3000, 4120))
	_check("장면 없이 싸움만 한다", stage.beat == "" and world.fighting)
	_shoot("again_hornets")

	await _stand_before("draw")
	await _until_near(Vector2(3900, 2310))
	await _watch("draw")
	await _frames(20)
	await _fall()
	_check("큰 괴물에게 쓰러지면 빈터의 앞에서 다시 한다 %s" % hero.position.round(), hero.position.distance_to(Fight._point(world._data.fights[1].retry)) < 90.0)
	_check("괴물은 빈터에 서 있고 나무는 이미 쓰러져 있다", not _brute().away and _brute().position.distance_to(Vector2(2960, 2180)) < 40.0 and stage._trees.all(func(tree: Dictionary) -> bool: return tree.down.visible))
	_shoot("again_brute")
	await _until_near(Vector2(3500, 2300))
	_check("장면 없이 싸움만 한다", stage.beat == "" and world.fighting)
	await _frames(40)
	_check("이 뒤로 리드는 싸움이 시작되면 칼을 뽑는다", (_mate("reed") as FellowReed)._bare)

	# 장면의 도중에 처음부터
	for beat: String in BEATS:
		await _stand_before(beat)
		if beat == "flower":
			await _until_near(Vector2(3300, 4120))
		elif beat == "draw":
			await _until_near(Vector2(3900, 2310))
		_check("%s 이 시작된다" % beat, await _until(func() -> bool: return stage.beat == beat, 4.0))
		await _frames(100 if beat != "draw" else 420)
		world.restart()
		await _frames(4)
		_check("%s 도중에 처음부터 하면 처음의 모습이다" % beat, stage.beat == "" and world.fight == 0 and world.foes[0].staged == "fly" and world.foes[1].away and stage._hung.visible and not stage._dropped.visible and stage._trees.all(func(tree: Dictionary) -> bool: return tree.stand.visible) and not world.cinema.busy)
		_check_clean(beat, true)      # 첫 말벌은 다시 꽃인 척합니다
	_read = -1.0


## 체력을 다 잃고, 다시 일어설 때까지 기다립니다.
func _fall() -> void:
	var deaths := world.deaths
	world.hero.safe = 0.0
	world.hero.hp = 1.0
	world.hero.take(50.0, Vector2.RIGHT, 0.0)
	await _until(func() -> bool: return world.deaths > deaths, 1.0)
	await _until(func() -> bool: return world.hero.alive() and not world.over and world.foes.all(func(foe: Bandit) -> bool: return foe.alive()), 8.0)
	await _frames(6)


# --- 모두 넘기기 ---

func _part_skip() -> void:
	var stage := world.unsheathe
	var hero := world.hero
	_read = 0.0
	await _stand_before("flower")
	await _until_near(Vector2(3300, 4120))
	var sec := await _watch("flower")
	await _frames(2)
	_check("꽃의 장면을 넘기면 %.1f초이고 싸움이 시작된다" % sec, world.fighting and world.foes.all(func(foe: Bandit) -> bool: return foe.awake and foe.position.x > 3000.0))
	_check_clean("넘긴 꽃의 장면")
	await _stand_before("honey")
	await _until(func() -> bool: return stage.beat == "honey", 4.0)
	sec = await _watch("honey")
	_check("꿀의 장면을 넘기면 %.1f초이고 꿀을 얻는다" % sec, hero.bag.count("honey") == 1 and stage._dropped.visible)
	_check_clean("넘긴 꿀의 장면")
	await _stand_before("draw")
	await _until_near(Vector2(3900, 2310))
	sec = await _watch("draw")
	await _frames(2)
	var foe := _brute()
	_check("칼을 뽑는 장면을 넘기면 %.1f초이고, 괴물이 틈을 보인 채 싸움이 시작된다" % sec, world.fighting and foe.gap > 2.5 and foe.position.distance_to(hero.position) < 420.0 and hero.hp == float(Rules.HERO.hp))
	_check_clean("넘긴 칼 뽑는 장면")
	await _stand_before("won")
	await _until(func() -> bool: return stage.beat == "won", 4.0)
	sec = await _watch("won")
	_check("이긴 뒤의 장면을 넘기면 %.1f초이다" % sec, stage.did("won"))
	_check_clean("넘긴 이긴 뒤의 장면")
	_read = -1.0


# --- 가장자리로 지나가기 ---

func _part_edge() -> void:
	var stage := world.unsheathe
	for beat: String in ["flower", "draw"]:
		for side: float in [-1.0, 1.0]:      # 위쪽 가장자리와 아래쪽 가장자리에 붙어 걷습니다
			await _stand_before(beat)
			var ahead := 1.0 if beat == "flower" else -1.0
			var from := world.clock
			while stage.beat == "" and world.clock - from < 16.0 and not world.fighting:
				_move = Vector2(ahead, side).normalized()
				await _frames(1)
			_move = Vector2.ZERO
			_check("%s 가장자리로 지나가도 %s 이 시작된다 %s" % ["위쪽" if side < 0.0 else "아래쪽", beat, world.hero.position.round()], stage.beat == beat)
