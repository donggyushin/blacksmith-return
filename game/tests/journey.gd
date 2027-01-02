extends "res://tests/ferry.gd"
## 막힌 굴 입구에서 나루터와 첫 마을을 지나 북쪽 길의 다섯째 날까지를 사람처럼 한 판으로 이어 해 봅니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --journey [--shots=폴더]
## 시작 화면의 "이어하기" → cave_back(더미를 태움) → mountain_back(지도를 펴고 길을 고름) → frontier(싸우며 걸음) → ferry(한 번 밀리고, 두 번 건넌 뒤 막힘)
## → frontier_back(슬라임을 잡음) → ferry(끝까지 건너고, 오크들을 보내고, 하룻밤 자고, 아침에 동쪽 끝까지) → 첫 마을의 일곱 맵(할 이야기를 모두 하고, 숯가마에서 싸움)
## → flower_pass, red_forest(넷이 함께 싸우며 걷고, 하룻밤씩 야영함) → frost_field(다리의 얼음을 녹이고, 해가 뜰 때까지 예배당의 불을 지킴) → first_snow(눈싸움 세 판을 하고, 드러난 이정표를 지나 북쪽 끝까지. 눈싸움의 판은 바로 끝난 것으로 넘김) → blizzard_pass(숨 쉬는 눈보라를 건너 언덕에서 쉬고 하룻밤을 지내, 얼어붙은 호수가 보이는 데까지. 곰과의 싸움은 열린 것만 보고 재운 것으로 넘김). 방향키와 Q, W, E, A, M, H, I, 1, Space 만 누릅니다.
## 맵마다 따로 하는 시험은 보지 못하는, 맵을 넘어갈 때의 일을 봅니다(_arrive): 짐·무기·체력·본 안내가 그대로인지, 바로 저장됐는지, 로딩 화면에 그 맵의 그림이 나오는지,
## 카메라가 주인공에게 있고 튀지 않는지, 그 맵의 곡이 흐르는지, 동행이 곁의 걸을 수 있는 자리에 서 있는지.
## 맵마다 한 번씩 도중에 껐다 켜, 시작 화면의 "이어하기"로 이어 갑니다. 끝까지 가면 JOURNEY OK, 어긋나면 JOURNEY FAIL.
##   --part=frontier   그 맵부터 시작합니다. ferry_again 은 슬라임을 잡아 온 나루터입니다.
##   --to=village      그 맵에 들어서는 것까지만 봅니다. 자동 시험은 --to=village, --part=village --to=flower_pass, --part=flower_pass --to=red_forest, --part=red_forest --to=frost_field, --part=frost_field --to=first_snow, --part=frost_field/leave --to=blizzard_pass, --part=blizzard_pass 의 일곱으로 나눠 함께 돌립니다.
##   --part=frost_field/leave   그 맵을, 그 장면의 바로 앞까지 다 한 기록으로 이어 합니다. 밤의 싸움 다섯을 다시 하지 않고 넷째 날로 넘어가는 것만 볼 때 씁니다. 넷째 날에서 다섯째 날로 넘어가는 것만은 --part=first_snow/leave --to=blizzard_pass 입니다(이 두 장면에만 맞춰 두었습니다).
##   --every=0.15      맵이 바뀌는 앞뒤를 그 간격(초)으로 촘촘히 찍습니다.
##   --read=2.0        말마다 그만큼(초) 읽고 넘깁니다. --covers 와 함께 쓰면, 말하는 동안 옮겨 가는 카메라가 사람을 가리는 데까지 여러 맵을 이어서 찾습니다.
##   --again           마을에서 이야기 하나를 마칠 때마다 껐다 켭니다(적지 않으면 맵마다 한 번). 장면이 바꾼 모습을 이어 할 때의 표(town 의 states)에 빠뜨리면 여기서 걸립니다.

const Saves := preload("res://tests/save.gd")
const Nights := preload("res://tests/camp.gd")
const Walkers := preload("res://tests/frost.gd")      # 마을의 손(tests/town.gd)에, 다리의 얼음을 녹이는 것을 더한 것입니다
const Kilns := preload("res://tests/kiln.gd")
const TOWNS := ["village", "inn", "village_day", "kiln", "village_night", "inn_morning", "village_morning", "flower_pass", "red_forest", "frost_field", "first_snow", "blizzard_pass"]      # 이야기를 town 의 표로 적은 맵
## 싸우며 걷는 북쪽 길의 맵에서 차례로 나오는 장면(싸움 앞의 것과 이긴 뒤의 것)과, 곧장 달려도 끝까지 들려야 하는 걸으며 나누는 말(remarks 의 번호). 비켜선 자리의 말은 놓칠 수 있어 뺍니다.
const NORTH := {
	"flower_pass": {"beats": ["flower", "honey", "draw", "won"], "heard": [0, 2, 3, 4]},
	"red_forest": {"beats": ["snatch", "gone", "bait", "hushed", "pond", "cocoon", "fair"], "heard": [0], "sturdy": true},      # sturdy: 이 손은 곧장 다가가 베고 구를 뿐이라 여기서는 집니다. 끝까지 이어지는지만 보므로, 싸우는 동안 체력이 줄지 않습니다(난이도는 forest.gd)
	"frost_field": {"sturdy": true},      # 이야기와 싸움이 번갈아 나와 _on_frost_field 가 지나갑니다. 화로의 불도 그 싸움을 시작할 때보다 작아지지 않습니다(난이도는 vigil.gd)
}
const STEPS := ["cave_back", "mountain_back", "frontier", "ferry", "frontier_back", "ferry_again"] + TOWNS
const UNLIT := ["inn_morning"]      # 이야기가 어둠에서 이어져, 로딩 그림 없이 열리는 맵
const WATCH := 2.2         # 새 맵이 열린 뒤 이만큼(초) 지켜봅니다
const READ := 0.7          # 말이 다 나온 뒤 읽고 넘기기까지. --read 를 적으면 그보다 짧지 않게 기다립니다
const MISS := 0.3          # 적의 예고를 놓치는 비율. 사람처럼 가끔 맞습니다

var title: Title
var _saves := Saves.new()
var _nights: Nights      # 나루터의 하룻밤을 지나가는 손(tests/camp.gd)
var _walker: Walkers     # 마을과 북쪽 길의 이야기를 지나가는 손
var _failed := 0
var _over := false
var _hp := 97.0            # 맵을 넘을 때마다 다른 체력으로 넘어갑니다
var _film := false
var _often := false        # 이야기 하나마다 껐다 켭니다
var _scene := ""           # 시작하는 맵에서 이 장면의 앞까지는 이미 했습니다(--part=맵/장면)
var _entered := 0.0        # 이 맵에 들어선 때
var _times: Array[String] = []
var _fights := 0
var _falls := 0
var _fighting := false
var _calls := 0            # E 로 리드를 부른 횟수
var _seen := ""            # 마지막에 보인 로딩 화면의 그림
var _place := ""           # 지금 있는 맵


func _ready() -> void:
	seed(5)
	Loading.quick = false
	_only = "solve"
	var from := 0
	var to := STEPS.size() - 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		elif arg.begins_with("--part="):
			from = maxi(STEPS.find(arg.trim_prefix("--part=").get_slice("/", 0)), 0)
			_scene = arg.get_slice("/", 1) if "/" in arg else ""
		elif arg.begins_with("--to="):
			to = STEPS.find(arg.trim_prefix("--to=")) - 1
		elif arg.begins_with("--read="):
			_read = float(arg.trim_prefix("--read="))
		elif arg == "--again":
			_often = true
	_saves.lent = true
	add_child(_saves)
	await _frames(90)
	# 우두머리의 방에서 나온 판의 기록을 만들어 두고, 시작 화면에서 이어합니다
	var goods := _goods(from)
	var saved := {"version": Save.VERSION, "map": _map_of(from), "entry": goods, "goods": goods}
	if _scene != "":
		saved.merge(_just_before(_scene, _map_of(from), goods), true)
	_saves._put(_saves._signed(saved).to_utf8_buffer())
	await _saves._reopen()
	_take_over()
	_check("시작 화면의 이어하기로 %s 에서 시작한다" % STEPS[from], _saves._map() == _map_of(from))
	for i in range(from, to + 1):
		_entered = _clock
		if TOWNS.has(STEPS[i]):
			await _live_in(STEPS[i])
		else:
			await call("_on_" + STEPS[i])
		_times.append("%s %.0f초" % [STEPS[i], _clock - _entered])
		if _over or i + 1 == STEPS.size():
			break
		if not await _arrive(_map_of(i + 1)):
			break
	var wrong := _failed + _saves._failed
	_end("OK" if wrong == 0 and _times.size() == to + 1 - from else "FAIL %d가지" % wrong)


func _process(delta: float) -> void:
	_clock += delta
	if Loading.now and DisplayServer.get_name() == "headless":
		OS.delay_msec(3)      # 창이 없으면 게임의 시간이 훨씬 빨리 흘러, 파일을 읽을 틈을 줍니다
	if Loading.now and Loading.now._art.texture and Loading.now.heat > 0.5:
		var art: String = Loading.now._art.texture.resource_path.get_file().get_basename()
		if art != _seen:
			_seen = art
			_shoot("loading_" + art)
	if _here():
		for text: String in world.speech.showing():
			if _heard.is_empty() or _heard[-1] != text:
				_heard.append(text)
		if world.fighting != _fighting:
			_fighting = world.fighting
			_fights += int(_fighting)
	if _film and _every > 0.0 and _clock >= _next:
		_next = _clock + _every
		_shoot("film")


# --- 맵마다 ---

## 굴 어귀. 더미까지 걸어가 벨 만큼 베고, 안내를 보고 W 로 불을 풀어 태운 뒤 나갑니다.
func _on_cave_back() -> void:
	for spot: Array in world._data.route.slice(1):
		if not await _go_to(Fight._point(spot)):
			return
	_shoot("pile")
	var hero := world.hero
	var cuts := 0
	while not hero.can_release() and cuts < 40:
		_hold(KEY_DOWN, true)
		await _frames(2)
		await _tap(KEY_Q, false)
		await _frames(8)
		cuts += 1
	if not await _wait_for("불을 풀라는 안내가 나온다", func() -> bool: return world.coach.now == "release", 5.0):
		return
	await _frames(40)
	_shoot("release_card")
	await _tap(KEY_W, false)
	if not await _wait_for("더미가 타서 무너진다", func() -> bool: return world.barricade.open, 9.0):
		return
	await _frames(50)
	_shoot("open")
	await _resume("더미를 태운 뒤")
	_check("더미는 탄 채이고 무너진 뒤의 곡이 흐른다 %s" % Sound.music_id, world.barricade.open and Sound.music_id == world._data.barricade.music[0])
	await _out(30.0)


## 굴 밖의 아침. 말을 하나씩 읽고 넘깁니다. 지도를 보는 도중에 한 번 껐다 켭니다.
func _on_mountain_back() -> void:
	var again := false
	while not world.passage.busy:
		if _clock - _entered > 150.0:
			_end("FAIL 길을 고르는 장면이 끝나지 않음 %s" % world.plan.beat)
			return
		if world.plan.beat == "map" and not again and world.plan.map._marks.size() > 1:
			again = true
			await _saves._reopen()
			_take_over()
			_check("장면 도중에 껐다 켜면 그 장면의 처음부터 다시 나온다 %s" % world.plan.beat, world.plan.beat == "out" and world.over)
		elif world.dialog.open and world.dialog.full() and not world.dialog.passed:
			await _frames(int(maxf(READ, _read) * 60.0))
			_shoot("line")
			await _tap(KEY_Q, false)
		await _frames(1)


## 나루터 가는 길. 큰길을 걸으며 만나는 무리와 싸웁니다. 도중에 칼로 바꿔 들고, 한 번 껐다 켭니다.
func _on_frontier() -> void:
	var road: Array = world._data.route
	var half := road.size() / 2
	for i in road.size():
		if not await _walk(Fight._point(road[i])):
			return
		if i == 1:
			await _look_at_map()
		if i == 3:
			var other := world.hero.other()
			await _tap(KEY_A, false)
			if not await _wait_for("칼로 바꿔 든다", func() -> bool: return world.hero.held == other, 3.0):
				return
			_shoot("swap")
		if i == half:
			await _resume("큰길의 가운데")
	await _out(20.0)


## 나루터에 처음 왔습니다. 한 번 잘못 태워 밀려 보고, 오크 셋을 건네 보낸 뒤 껐다 켭니다. 우리 셋까지 건너면 둘뿐이라 막힙니다.
func _on_ferry() -> void:
	if not await _meet() or not await _fail_with(["reed", "elf", "priest"], "near", [1, 4]) or not await _cross(["boss", "axe", "club"]):
		return
	await _look_at_map()
	await _resume("첫 배가 건너간 뒤")
	_check("건너던 자리에서 이어진다", world.ferry.beat == "load" and world.ferry.trip == 1 and world.ferry.near().size() == 5)
	# 이어하면 문 앞이라, 선착장의 말뚝까지 다시 걸어갑니다
	if await _go_to(world.ferry._post.position, func() -> bool: return world.ferry.target.get("who", "") == "post") and await _second():
		await _leave()


func _on_frontier_back() -> void:
	await _fetch()


## 이전 맵에서 슬라임을 잡고 껐다 켠 뒤, 문으로 돌아갑니다.
func _go_back() -> void:
	await _resume("슬라임을 잡은 뒤")
	_check("졸개 오크가 슬라임을 안고 곁에 있다", world.herd.runt.held == "catch" and world.herd.runt.position.distance_to(world.hero.position) < 200.0)
	await super()


func _on_ferry_again() -> void:
	await _again()


## 다 건넌 뒤의 하룻밤. 작별하는 도중에 껐다 켜고, 모닥불 둘레와 깊은 밤과 아침에도 한 번씩 껐다 켭니다. 아침에 동쪽 끝까지 걸어가 맵을 떠납니다.
func _go_east() -> void:
	_nights = Nights.new()
	_nights.lent = true
	_nights._read = maxf(_nights._read, _read)
	_nights._shots = _shots
	add_child(_nights)
	await _frames(200)
	await _saves._reopen()
	_take_over()
	_check("작별하는 도중에 껐다 켜면 작별부터 다시 본다 '%s'" % world.ferry.camp.part, world.ferry.camp.part == "farewell" and world.over and world.ferry.folk.boss.visible)
	for part: String in ["farewell", "fire", "watch", "morning"]:
		_check("하룻밤의 대목이 차례대로 이어진다 %s" % part, world.ferry.camp.part == part)
		if not await _nights.pass_part():
			_over = true
			return
		if part == "watch":      # 아침이 밝는 동안은 이야기가 흐르고 있어, 같은 대목이 다시 열리는지만 봅니다
			await _saves._reopen()
			_take_over()
			_check("아침에 껐다 켜면 그 아침이 다시 열린다 '%s'" % world.ferry.camp.part, world.ferry.camp.part == "morning" and world.hero.hp == Rules.HERO.hp)
			continue
		if part == "farewell" and not await _nights._drink():      # 밤이 열리면 더운물부터 나눠 마십니다. 다 마신 것도 저장되어, 아래에서 껐다 켜도 다시 나오지 않습니다
			_over = true
			return
		if not await _nights._free("%s 다음에 움직일 수 있다" % part):
			_over = true
			return
		var now := world.ferry.camp.part
		await _resume("하룻밤의 %s" % now, 9.0)
		_check("%s 에 이어서 하면 로딩 그림은 %s" % [now, _seen], (_seen == "ferry_night") == (now in ["fire", "watch"]))
	_over = not await _nights.pass_part()


## 숯가마. 숲길을 올라 졸개들의 말을 엿듣고, 층마다 하나씩 세 번 싸웁니다. 싸우는 동안 E 로 리드를 부르고(_battle), 뒤에서 덮치는 셋에게는 끈을 베어 통나무를 굴립니다.
## 첫 싸움을 이긴 뒤와, 칼 꾸러미를 안은 채로 한 번씩 껐다 켭니다. 봇이 빠르게 여러 판을 하는 것은 tests/kiln.gd 입니다.
func _on_kiln() -> bool:
	var way := Kilns.WAY
	for spot: Vector2 in [way.woods, way.edge]:
		if not await _walk(spot):
			return false
	if not await _walk(way.camp, func() -> bool: return world.kiln.beat == "hear") or not await _story():
		return false
	if not await _walk(way.camp_out) or not await _wait_for("칼 셋을 되찾는다", func() -> bool: return world.fight == 1 and world.tandem.swords() == 3, 5.0):
		return false
	await _frames(40)
	await _resume("숯가마의 첫 싸움을 이긴 뒤")
	await _tap(KEY_A, false)      # 다음 싸움은 다른 무기로 합니다. 바꿔 든 것은 다음에 저장할 때 함께 적힙니다
	for spot: Vector2 in [way.up_a, way.up_b, way.yard_mid]:
		if not await _walk(spot):
			return false
	_check("리드를 부르면 달려든다 %d번" % _calls, world.fight == 2 and _calls > 0)
	if not await _walk(way.log_a) or not await _walk(way.log_b, func() -> bool: return world.kiln.beat == "trap") or not await _story():
		return false
	var pile := world.kiln.logs.pile.position
	if not await _go_to(pile + Vector2(20, 30), func() -> bool: return Rules.span(world.hero.position - pile) < 140.0, 4.0):
		return false
	while not world.kiln.logs.cut and world.fighting:
		_steer_to(pile)
		await _frames(2)
		await _tap(KEY_Q, false)
		await _frames(10)
	_shoot("logs")
	if not await _wait_for("통나무가 굴러 내려간다", func() -> bool: return world.kiln.logs.cut and world.kiln.beat == "", 6.0):
		return false
	if world.fighting:
		await _battle()
	if _over or not await _wait_for("이긴 뒤의 장면", func() -> bool: return world.kiln.beat == "after", 4.0) or not await _story():
		return false
	_check("칼 열한 자루를 안았다 %d" % world.kiln.tally.count, world.hero.burden and world.kiln.tally.count == 11 and world.kiln.done())
	await _resume("칼 꾸러미를 안은 뒤")
	_check("이어해도 꾸러미를 안고 있다", world.hero.burden and world.kiln.tally.count == 11)
	for spot: Vector2 in Kilns.DOWN.slice(0, -1):
		if not await _walk(spot):
			return false
	return await _walk(Kilns.DOWN[-1], func() -> bool: return world.passage.busy)


## 북쪽 길의 낮(NORTH). 넷이 함께 걸으며 싸웁니다. 싸움의 앞뒤에 나오는 장면을 차례로 읽고, 이긴 뒤의 장면마다 한 번씩 껐다 켭니다.
## 야영지에 들어서는 자리부터는 마을과 같은 틀이라 _live_in 이 이어 합니다. 싸움과 장면만 따로 하는 것은 tests/unsheathe.gd 와 tests/sack.gd 입니다.
func _go_north(map: String) -> bool:
	var camp: Array = world._data.town.scenes[0].in
	var seen: Array[String] = []
	for spot: Array in world._data.route:
		if Rect2(camp[0], camp[1], camp[2] - camp[0], camp[3] - camp[1]).has_point(Fight._point(spot)):      # 이야기의 표의 네모는 [왼쪽 위 x, y, 오른쪽 아래 x, y] 입니다
			break
		while Rules.span(world.hero.position - Fight._point(spot)) > STEP * 2.0:
			var there := func() -> bool: return world.drama.beat != "" or Rules.span(world.hero.position - Fight._point(spot)) <= STEP * 2.0
			if not await _walk(Fight._point(spot), there, 40.0):
				return false
			var beat: String = world.drama.beat
			if beat == "":
				continue
			seen.append(beat)
			if not await _story(150.0):
				return false
			if world.drama.did(beat):      # 이긴 뒤의 장면을 다 봤습니다
				await _frames(40)
				await _resume("%s 의 %d번째 싸움을 이긴 뒤" % [map, world.fight])
	_check("장면이 차례대로 나온다 %s" % [seen], seen == NORTH[map].beats)
	_check("싸움을 모두 이겼다 %d" % world.fight, world.fight == world._data.fights.size())
	_check("곧장 달려도 걸으며 나누는 말이 끝까지 들린다 %s" % [world.remarks.heard()], NORTH[map].heard.all(func(i: int) -> bool: return world.remarks.heard().has(i)))
	return true


## 북쪽 길의 셋째 날. 언덕마루를 넘고, 다리를 막은 얼음을 대검의 불로 녹이고, 예배당에서 밤새 불을 지키며 이야기와 싸움을 번갈아 지나갑니다.
## 낮의 두 자리에서 한 번씩 껐다 켭니다. 밤의 싸움과 장면마다 껐다 켜는 것은 tests/save.gd 의 vigil 이고, 싸움을 이긴 것으로 넘기며 장면만 보는 것은 tests/frost.gd 입니다.
func _on_frost_field() -> bool:
	await _walker.finish(func(_many: int) -> bool: return not world.town.did("anyone"))
	if _over or not world.town.did("anyone"):
		return false
	await _resume("언덕마루의 장면을 본 뒤")
	if not await _walker.melt():
		return false
	await _frames(60)
	await _resume("다리의 얼음을 녹인 뒤")
	_check("이어해도 녹인 얼음이 다시 막지 않는다", world.barricade.open)
	if not await _walker.finish():      # 마당의 저녁. 추운 손님의 장면이 끝나면 첫 싸움입니다
		return false
	var bouts: Array = world._data.fights
	for i in bouts.size():
		if not await _read_on(func() -> bool: return world.fighting and world.fight == i, "%s 싸움" % bouts[i].name):
			return false
		if bouts[i].hearth.get("yard", false):      # 싸우다가, 리드가 부르면 문 안으로 뛰어듭니다
			await _battle(func() -> bool: return world.hearth._call >= 0.0)
			if _over or not await _walker.go(func() -> Vector2: return Vector2(3500, 2560), func() -> bool: return world.fight > i, 20.0):
				return false
		else:
			await _battle()
		if _over:
			return false
		_shoot("won_" + bouts[i].name)
	return await _read_on(func() -> bool: return world.town.did(world._data.town.scenes[-1].id), "떠나는 아침")


## 나오는 장면을 읽어 넘기며 done 이 될 때까지.
func _read_on(done: Callable, what: String, sec := 20.0) -> bool:
	while not done.call():
		if not await _walker.settled():
			return false
		sec -= get_process_delta_time()      # 읽는 시간은 세지 않습니다
		if sec <= 0.0:
			return _end("FAIL %s 까지 이어지지 않음(%s)" % [what, _walker.where()])
		await _frames(1)
	return true


## 장면이 끝나 다시 움직일 수 있을 때까지. 대화 창의 말은 읽고 넘기고, 말풍선은 흘러가게 둡니다.
func _story(sec := 90.0) -> bool:
	_let_go()
	while world.over or world.cinema.busy:
		if world.dialog.open and world.dialog.full() and not world.dialog.passed:
			await _frames(int(maxf(READ, _read) * 60.0))
			_shoot("line")
			await _tap(KEY_Q, false)
		sec -= get_process_delta_time()
		if sec <= 0.0:
			return _end("FAIL 장면이 끝나지 않음(%s)" % _where())
		await _frames(1)
	return true


## 이야기를 town 의 표로 적은 맵 하나. 할 이야기를 모두 하고 나갑니다. 첫 이야기가 끝난 뒤에(이야기가 하나뿐이면 나가기 전에) 한 번 껐다 켭니다. 눈보라의 고개에서 만든 데까지가 지금 만든 길의 끝입니다.
func _live_in(map: String) -> void:
	if map == "kiln":
		_over = not await _on_kiln()
		return
	if NORTH.get(map, {}).has("beats") and not await _go_north(map):
		_over = true
		return
	if _walker == null:
		_walker = Walkers.new()
		_walker.lent = func(text: String) -> bool: return text.begins_with("OK") or _end(text)
		_walker._shots = _shots
		_walker._read = maxf(_walker._read, _read)
		add_child(_walker)
	_take_over()
	if map == "frost_field" and _scene == "" and not await _on_frost_field():
		_over = true
		return
	var quits := [0]
	var again := func(many: int) -> bool:
		if quits[0] > 0 and not _often:
			return true
		var town := world.town
		if town._whole != "":      # 끝까지 들어야 끝나는 말풍선은 도중에 끄면 처음부터 다시 합니다. 다 들은 뒤에 끕니다
			return true
		if town.calls():      # 가방을 열라는 안내가 뜬 뒤에 끕니다
			if not await _wait_for("가방을 열라는 안내가 뜬다", func() -> bool: return world.coach.done.has("ledger"), 12.0):
				return false
		quits[0] += 1
		await _resume("%s 의 %d번째 이야기 뒤" % [map, many], 9.0)
		return not _over
	if not await _walker.stands() or not await _walker.finish(again):
		_over = true
		return
	if quits[0] == 0 and not _walker.gone():
		await _resume("%s 를 떠나기 전" % map, 9.0)
	if _over or not await _walker.leave():
		_over = true
	elif map == STEPS[-1]:
		_shoot("unmade")
		_over = not await _over_again()


## 맨 끝의 까만 화면에서 Esc 를 눌러 이 맵을 처음부터 다시 합니다. 화면이 다시 밝아지고 걸을 수 있어야 합니다.
func _over_again() -> bool:
	_let_go()
	await _tap(KEY_ESCAPE, false)
	if not world.menu.visible:
		return _end("FAIL 맨 끝의 화면에서 Esc 를 눌러도 멈춤 화면이 열리지 않음")
	await _tap(KEY_DOWN, false)
	_shoot("unmade_menu")
	await _tap(KEY_ENTER, false)
	await _frames(90)
	_shoot("over_again")
	if world.menu.visible or world.passage.busy or world.passage.dark() or world.over or Rules.span(world.hero.position - Fight._point(world._data.start)) > 60.0:
		return _end("FAIL 맨 끝에서 이 맵을 처음부터 다시 하면 화면이 까맣거나 움직일 수 없음")
	if world.tracks:      # 아무도 밟지 않은 눈밭과, 눈이 쌓이지 않은 몸으로 돌아갑니다
		var left := Tracks.MANY - world.tracks._born.count(INF)
		var snow: float = world.coat._people.values().reduce(func(most: float, one: Dictionary) -> float: return maxf(most, one.sky + one.ball), 0.0)
		_check("처음부터 다시 하면 앞서 걸은 발자국과 몸에 쌓인 눈이 없다(발자국 %d, 눈 %.2f)" % [left, snow], left < 12 and snow < 0.06)
	return true


# --- 맵을 넘어가기 ---

## 문까지 걸어가 어두워지기 시작할 때까지.
func _out(sec: float) -> void:
	var door: Dictionary = world._data.exits[world._data.exits.size() / 2]
	await _walk(Fight._point(door.at), func() -> bool: return world.passage.busy, sec)


## 어두워지기 시작한 때부터 새 맵이 다 밝아질 때까지 지켜보고, 넘어가기 전과 견줍니다.
func _arrive(to: String) -> bool:
	_let_go()
	var from := _place
	var tune := Sound.music_id
	var start := _clock
	var goods := {}
	_film = true
	if to in UNLIT:      # 떠나온 맵은 이미 사라졌을 수 있어, 짐은 넘어오며 챙긴 것(Passage.brought)으로 견줍니다
		while not (get_tree().current_scene is Fight and (get_tree().current_scene as Fight).place == to):
			await _frames(1)
			if _clock - start > 30.0:
				return _end("FAIL 어둠에서 %s 로 이어지지 않음" % to)
		_check("%s 로는 로딩 그림 없이 이어진다" % to, Loading.now == null)
		goods = Passage.brought.duplicate(true)
		goods.erase("map")
	else:
		_hp -= 7.0
		world.hero.hp = _hp
		goods = world.passage.belongings().duplicate(true)
		if not await _see_loading(to):
			return false
	var alone: bool = not to in TOWNS and goods.tale.get("ferry", {}).get("far", []).has("reed")
	var gone := _clock - start
	_take_over()
	_entered = _clock
	goods = _trim(goods)
	var now := _trim(world.passage.belongings())
	var off := goods.keys().filter(func(id: String) -> bool: return now[id] != goods[id])
	_check("%s → %s: 짐과 무기와 체력이 그대로다" % [from, to], off.is_empty())
	for id: String in off:
		print("     %s: %s → %s" % [id, goods[id], now[id]])
	var kept := Save.read()
	_check("%s 에 들어서자마자 저장됐다" % to, kept.get("map", "") == to and _trim(kept.get("goods", {})) == goods)
	# 카메라와 사람들
	var half := world.shown().size * 0.5
	var inside := INF      # 주인공의 발에서 가장 가까운 화면 가장자리까지
	var leap := 0.0
	var last := world.eye()
	while _clock - _entered < WATCH and not world.passage.busy:
		await _frames(1)
		var away := (world.eye() - world.hero.position).abs()
		inside = minf(inside, minf(half.x - away.x, half.y - away.y) if not world.over else INF)
		leap = maxf(leap, world.eye().distance_to(last) if not world.over else 0.0)
		last = world.eye()
	_film = false
	_shoot("in")
	var mates: Array[Node2D] = []
	if world.party.on():      # 북쪽 길에서는 함께 싸우는 동료들입니다. 넷째 날에 에일라와 헤어진 뒤로는 둘입니다
		mates.assign(world.party.mates)
		_check("%s: 그 맵의 동료가 모두 함께 걷는다 %d명" % [to, mates.size()], mates.size() == (2 if to == "blizzard_pass" else 3))
		_check("%s: 동료 모두 다친 데 없이 서 있다" % to, world.party.mates.all(func(mate: Fellow) -> bool: return mate.hp >= mate.rules.hp and mate.visible))
	elif world.town.on():      # 마을에서는 지금 따라다니는 사람들입니다
		mates.assign(world.town.folk.values().filter(func(one: Traveler) -> bool: return one.visible and one.following))
	elif world.guest and not alone:      # 건너편에 있으면 곁에 없습니다
		mates.append(world.guest)
	if world.herd.runt:
		mates.append(world.herd.runt)
	elif world.ferry.folk.has("runt") and world.ferry.folk.runt.following:
		mates.append(world.ferry.folk.runt)
	if not to in TOWNS:
		_check("%s 에 동행이 있다(건너편에 있으면 없다)" % to, not mates.is_empty() and ((world.guest != null) != alone or to == "ferry"))
	for mate in mates:
		var gap := mate.position.distance_to(world.hero.position)
		_check("%s: %s 가 곁의 걸을 수 있는 자리에 서 있다 %.0f" % [to, mate.get_script().get_global_name(), gap], gap > 30.0 and gap < 260.0 and world.settle(mate.position).distance_to(mate.position) < 6.0)
	_check("%s: 카메라가 튀지 않고 주인공이 화면 안에 있다(가장자리까지 %.0f, 한 장에 %.1f)" % [to, inside, leap], inside > 60.0 and leap < 14.0)      # 여관처럼 좁은 방에서는 카메라가 벽까지만 가서, 문가에 선 주인공이 화면 아래쪽에 있습니다
	_check("%s: 그 맵의 곡이 흐른다 %s" % [to, Sound.music_id], Sound.music_id in _tunes())
	if not world.over and not world.cinema.busy:      # 들어서자마자 이야기가 시작되는 맵에서는 그 이야기가 사람을 돌려세웁니다
		var ahead: Vector2 = Fight._point(world._data.get("face", [0, -1])).normalized()
		_check("%s: 갈 쪽을 보고 서 있다 %s" % [to, world.hero.facing.snappedf(0.01)], world.hero.facing.distance_to(ahead) < 0.01)
	print("%s → %s %.1f초, 곡 %s" % [from, to, gone, "이어짐" if tune == Sound.music_id else "%s → %s" % [tune, Sound.music_id]])
	return true


## 새 맵이 제 이야기를 적기 시작한 것(그 맵에서 끝난 것, 이어 할 자리, 빈 자리)은 달라진 것이 아니므로 뺍니다.
func _trim(goods: Dictionary) -> Dictionary:
	var out := goods.duplicate(true)
	for id: String in out.get("tale", {}).keys():
		if not out.tale[id] is Dictionary:
			continue
		if out.tale[id].get("done") is Dictionary:
			out.tale[id].done.erase(world.place)
			out.tale[id].erase("here")
			if out.tale[id].done.is_empty():
				out.tale[id].erase("done")
		if out.tale[id].is_empty():
			out.tale.erase(id)
	return out


## 로딩 화면이 떴다가 걷힐 때까지.
func _see_loading(to: String) -> bool:
	var start := _clock
	while Loading.now == null:
		await _frames(1)
		if _clock - start > 3.0:
			return _end("FAIL %s 로 넘어가는 로딩 화면이 나오지 않음" % to)
	var screen := Loading.now
	var shown := false
	while is_instance_valid(screen):
		if not shown and screen.heat > 0.55:
			shown = true
			_check("%s 로 넘어가는 로딩 화면에 그 맵의 그림이 있다" % to, screen.map == to and screen._art.texture != null)
			_shoot("loading")
		await _frames(1)
		if _clock - start > 60.0:
			return _end("FAIL %s 의 로딩 화면이 끝나지 않음" % to)
	return true


## 이 맵에서 나올 수 있는 곡. 마을에서는 장면이 곡을 바꾸기도 합니다(town 의 scenes 의 music).
func _tunes() -> Array:
	var out := [world._data.music[0]]
	for scene: Dictionary in world._data.get("town", {}).get("scenes", []):
		for line: Variant in scene.get("talk", []):
			var what: Variant = line if line is Dictionary else line[2] if line.size() > 2 else ""
			if what is Dictionary and what.get("music", "") is Array:
				out.append(what.music[0])
	return out


## 지금 자리에서 껐다 켜고 "이어하기"를 누릅니다. 앞뒤가 같은지는 tests/save.gd 의 _same 이 견줍니다(opens 는 그 자리를 여는 짧은 장면을 기다리는 시간). 걷다가 이미 나눈 말도 되풀이하지 않아야 합니다.
func _resume(when: String, opens := 0.0) -> void:
	_let_go()
	await _frames(2)      # 바로 앞에서 찍은 사진이 다 찍히기를 기다립니다
	var told := world.remarks.heard()
	await _saves._same("%s(%s)" % [when, _saves._map()], opens)
	_take_over()
	_check("%s: 나눈 말은 다시 하지 않는다 %s" % [when, told], told.all(func(i: int) -> bool: return world.remarks.said.has(i)))
	await _frames(20)
	_shoot("resumed")


func _take_over() -> void:
	world = get_tree().current_scene as Fight
	_place = world.place
	_saves.world = world
	if _nights:
		_nights.world = world
	if _walker:
		_walker.world = world
		_walker.town = world.town
		_walker._down.clear()
	_down.clear()


## M 을 눌러 지도를 펴 보고 닫습니다.
func _look_at_map() -> void:
	await _tap(KEY_M, false)
	await _frames(50)
	_check("M 을 누르면 지도가 펼쳐진다", world.map_window.visible)
	_shoot("map")
	await _tap(KEY_M, false)
	await _frames(30)
	_check("다시 누르면 닫힌다", not world.map_window.visible and not get_tree().paused)


# --- 걷고 싸우기 ---

## at 까지 걷습니다. 싸움이 벌어지면 끝까지 싸우고 다시 걷습니다.
func _walk(at: Vector2, there := Callable(), sec := 24.0) -> bool:
	var road: Array[Vector2] = []
	while sec > 0.0:
		if world.fighting or not world.hero.alive():
			await _battle()
			road.clear()
			if _over:
				return false
		if (there.is_valid() and there.call()) or (not there.is_valid() and world.hero.position.distance_to(at) < STEP):
			_let_go()
			return true
		if road.is_empty():
			road = world.way_to(world.hero.position, at)
		while road.size() > 1 and (world.hero.position.distance_to(road[0]) < STEP or _sat_on(road[0])):
			road.pop_front()
		_steer_to(_beside(road[0]))
		sec -= get_process_delta_time()
		await _frames(1)
	return _end("FAIL %s 까지 가지 못함(%s)" % [at, _where()])


## 항복해 주저앉은 졸개는 밀리지 않습니다(Fight._keep_apart). 그 몸이 덮은 자리는 밟을 수 없습니다.
func _sat_on(at: Vector2) -> bool:
	return world.foes.any(func(foe: Bandit) -> bool: return foe.beaten() and foe.position.distance_to(at) < 34.0 + STEP)


## at 으로 가는 길을 주저앉은 졸개가 막고 있으면, 사람처럼 돌아갈 그 옆의 자리.
func _beside(at: Vector2) -> Vector2:
	var here := world.hero.position
	var way := (at - here).normalized()
	for foe in world.foes:
		if not foe.beaten() or here.distance_to(foe.position) > 90.0:
			continue
		var near := Geometry2D.get_closest_point_to_segment(foe.position, here, at)
		if near.distance_to(foe.position) > 40.0 or near.distance_to(here) < 1.0:
			continue
		var side := way.orthogonal() * (1.0 if (here - foe.position).dot(way.orthogonal()) >= 0.0 else -1.0)
		var spot := foe.position + side * 60.0 + way * 40.0
		return spot if world.settle(spot).distance_to(spot) < 2.0 else foe.position - side * 60.0 + way * 40.0
	return at


## 싸움이 끝날 때까지 가까운 적에게 다가가 벱니다. 예고가 보이면 옆으로 구르지만 가끔 놓칩니다. 체력이 낮으면 회복약을 마십니다.
## 부를 수 있는 싸움이면 리드를 부르고, 리드가 만든 틈의 적부터 벱니다. enough 를 적으면 그것이 맞을 때 싸우다 맙니다.
func _battle(enough := Callable()) -> void:
	var hero := world.hero
	var start := _clock
	var read := {}         # 적마다 지금의 예고를 읽었는지
	var rest := 0.0
	var fell := false
	var road: Array[Vector2] = []      # 적이 물건 뒤에 있을 때 돌아가는 길
	var look := 0.0
	_shoot("fight")
	while (world.fighting or not hero.alive()) and not (enough.is_valid() and enough.call()):
		await _frames(1)
		rest -= get_process_delta_time()
		if _clock - start > (300.0 if world.party.on() else 150.0):      # 넷이 함께인 싸움은 쓰러져 몇 번 다시 할 수 있습니다
			_end("FAIL 싸움이 끝나지 않음 %s" % [world.foes.map(func(foe: Bandit) -> String: return "%s %s %s 체력 %d" % [foe.kind, foe.state, foe.position.round(), foe.hp])])
			return
		if not hero.alive():
			_let_go()
			if not fell:
				_shoot("fall")
			_falls += int(not fell)
			fell = true
			continue
		fell = false
		if NORTH.get(world.place, {}).get("sturdy", false):
			hero.hp = Rules.HERO.hp
			if world.hearth:
				world.hearth.warmth = maxf(world.hearth.warmth, world.hearth.rules.start)
		if hero.state == "bound":      # 거미줄에 묶였거나 꽁꽁 얼었으면 눌러서 끊습니다
			_let_go()
			if rest <= 0.0:
				rest = 0.15
				await _tap(KEY_Q, false)
			continue
		if hero.hp < 40.0 and rest <= 0.0 and hero.bag.count("potion") > 0:
			rest = 0.4
			await _tap(KEY_1, false)
			continue
		var target: Bandit = null
		var threat: Bandit = null
		var least := INF
		for foe in world.foes:
			var gap := Rules.span(foe.position - hero.position)
			var worth := gap - (300.0 if foe.dizzy() > 0.3 else 0.0)
			if foe.can_be_hit() and worth < least:
				least = worth
				target = foe
			if not foe.warning():
				read.erase(foe)
			elif not read.has(foe):
				read[foe] = randf() >= MISS
			if foe.warning() and read[foe] and gap < 230.0:
				threat = foe
		if threat and rest <= 0.0:
			rest = 0.45
			read[threat] = false
			_steer_to(hero.position + (threat.position - hero.position).orthogonal().normalized() * 100.0)
			await _frames(2)
			_send(KEY_SPACE, true)
			await _frames(2)
			_send(KEY_SPACE, false)
		elif target == null:
			_let_go()
		elif rest <= 0.0 and world.tandem.on() and world.tandem.wait <= 0.0 and world.tandem.prey() != null:
			rest = 0.3
			await _tap(KEY_E, false)
			_calls += int(world.tandem.wait > 0.0)
		elif Rules.span(target.position - hero.position) > 108.0:
			look -= get_process_delta_time()
			if look <= 0.0:
				look = 0.3
				road = [] as Array[Vector2] if world.free_line(hero.position, target.position) else world.way_to(hero.position, target.position)
			while road.size() > 1 and hero.position.distance_to(road[0]) < STEP:
				road.pop_front()
			_steer_to(target.position if road.is_empty() else road[0])
		elif rest <= 0.0:
			rest = 0.12
			_steer_to(target.position)
			await _frames(1)
			await _tap(KEY_W if NORTH.has(world.place) and hero.can_release() else KEY_Q, false)      # 북쪽 길의 큰 싸움에서는 대검이 다 달아오르면 불을 풉니다
	_let_go()


# --- 거들기 ---

func _map_of(step: int) -> String:
	return STEPS[step].trim_suffix("_again")


## 우두머리의 방에서 모두 찾아 나온 사람의 짐. 나루터에서 되돌아온 맵부터 시작하면, 거기까지 건넌 것으로 칩니다.
func _goods(from: int) -> Dictionary:
	var bag := Bag.new()
	bag.reset()
	var owned := ["great"]
	for thing: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(Fight.MAP % "lair")) as Dictionary).finds.things:
		bag.gold += int(thing.get("gold", 0))
		for id: String in thing.get("gains", []):
			if Hero.WEAPONS.has(id):
				owned.append(id)
			else:
				bag.add(id)
	if from > STEPS.find("village_morning"):      # 대장장이에게 숟가락을 사고 숫돌을 받았습니다
		bag.add("spoon")
		bag.add("whetstone")
	if from > STEPS.find("first_snow"):      # 헤어진 에일라가 맡긴 것입니다
		bag.add("last_snowball")
	var tale := {}
	if STEPS[from] in ["frontier_back", "ferry_again"]:
		var rules: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(Fight.MAP % "ferry")) as Dictionary).ferry
		tale.ferry = Ferry.after(2, rules)
		if STEPS[from] == "ferry_again":
			tale.ferry.slime = "yellow"
	elif STEPS[from] in TOWNS:      # 나루터에서 하룻밤 자고 나온 사람입니다
		var rules: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(Fight.MAP % "ferry")) as Dictionary).ferry
		tale.ferry = Camp.from("gone", rules)
	return {"hp": 100.0, "cells": bag.cells, "quick": bag.quick, "gold": bag.gold, "owned": owned, "held": "great", "tale": tale,
		"done": {"walk": true, "roll": true, "bag": true, "swap": true, "map": true}}


## 그 맵의 이야기를 id 의 바로 앞까지 다 한 사람의 기록. 그 장면이 기다리는 싸움은 모두 이겼고, 길을 막은 것은 치웠습니다.
func _just_before(id: String, map: String, goods: Dictionary) -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fight.MAP % map))
	var rows: Array = data.town.scenes.slice(0, data.town.scenes.find_custom(func(row: Dictionary) -> bool: return row.id == id) + 1)
	var over: Array = rows.slice(0, -1).map(func(row: Dictionary) -> String: return row.id)
	for row: Dictionary in rows:      # 장면은 아니지만 그 앞에 끝나 있어야 하는 것(말 걸기, 눈싸움의 판)
		var need: Array = row.after if row.get("after") is Array else [row.after] if row.has("after") else []
		over.append_array(need.filter(func(one: String) -> bool: return not over.has(one) and not one.contains("/")))
	var now := goods.duplicate(true)
	now.tale[data.town.chapter] = {"done": {map: over}}
	var won := Town.beaten(data.town, id, data.fights)      # 싸움이 없는 맵(첫눈 언덕)에서는 0 입니다
	return {"goods": now, "fight": maxi(won - 1, 0), "won": won > 0, "met": won > 0, "begun": true, "burnt": data.has("barricade")}


func _here() -> bool:
	return is_instance_valid(world) and world.is_inside_tree()


func _where() -> String:
	return super() if _here() else "맵이 열려 있지 않음"


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	_failed += int(not ok)


func _shoot(label: String) -> void:
	if _shots == "":
		return
	var index := _count
	_count += 1
	var map := _saves._map()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%04d_%s_%s.jpg" % [index, map, label]), 0.9)


func _end(text: String) -> bool:
	if _over:
		return false
	_over = true
	_let_go()
	print("맵마다 ", ", ".join(_times))
	print("JOURNEY %s 모두 %.0f초, 싸움 %d번, 쓰러짐 %d번" % [text, _clock, _fights, _falls])
	get_tree().quit(0 if text.begins_with("OK") else 1)
	return false
