extends "res://tests/town.gd"
## 첫 마을의 시험. 방향키와 Q, I 만 눌러 첫날(village), 이튿날(village_day), 셋째 날(village_morning)을 지나갑니다. 다 지나가면 VILLAGE OK, 어긋나면 VILLAGE FAIL.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=village --village [--shots=폴더]
##   --tour          이야기와 막힌 자리를 치워 놓고, 마을의 갈 만한 데를 모두 차례로 걸어 가 봅니다(TOUR).
##   --at=x,y;x,y    걷지 않고 그 자리들에 서서 한 장씩 찍습니다. 함께 쓸 수 있는 것: --zoom=0.6(카메라의 크기),
##                   --set=turn:dusk;light:*:1;shut:inn:1;door:inn:1;smoke:smithy:1 (때와 집의 모습을 바꿔 놓고 찍음. homes.gd 와 daylight.gd 의 함수 이름)
##                   lamps:17 은 얼어붙은 호수의 마을에 켜진 불빛의 수, trek:8 은 얼음 위를 걷기 시작한 지 8초가 지난 셋(둘 다 lake.gd), calm 은 눈보라와 눈을 거둠. --hold=240 은 자리마다 찍기 전에 기다리는 장 수
##   --shops         이튿날의 가게 셋을 네 가지로 사 봅니다(SPREES). --from=bread 와 함께 씁니다.
##   --orders        대장간을 나온 뒤의 망치 표시 셋을 여섯 차례로 모두 찾아봅니다. --from=villager_well 과 함께 씁니다.
## --read, --every, --beat, --stop, --until 은 town.gd 와 같습니다.

const TOUR := {"다리": [1560, 1732], "대장간 처마 밑": [2480, 2545], "앞마당": [2420, 2740], "화덕 앞": [2830, 2560], "길": [2700, 1700], "여관 문": [3480, 1540], "빵집 문": [2540, 1530], "광장": [4150, 2270],
	"우물": [4640, 2060], "좌판 앞(빵)": [3590, 2470], "좌판 앞(약초)": [4130, 2620], "좌판 앞(잡화)": [4690, 2490], "좌판 뒤(빵)": [3590, 2335], "좌판 뒤(약초)": [4130, 2485], "좌판 뒤(잡화)": [4690, 2355], "그네": [3850, 2110],
	"풍차 밑": [4400, 790], "언덕 끝": [3790, 760], "호수 가는 길": [5500, 420], "동쪽 집": [5390, 2110], "뒷산 길": [5980, 2930], "남쪽": [3850, 2740], "폭포 곁": [1640, 1120], "밭": [930, 2660], "서쪽 길": [260, 1760]}

## 이름, 가게를 도는 차례, 가게마다 차례로 고를 것(soft 통하는 방법, hard 아직 해 보지 않은 통하지 않는 방법), 남을 금화, 리드가 돈을 보태는지
const SPREES := [
	["깎지 않고", ["bread", "herbs", "goods"], ["buy"], 0, true],
	["통하는 방법으로", ["herbs", "goods", "bread"], ["haggle", "soft", "buy"], 19, false],
	["통하지 않는 방법부터 모두", ["goods", "bread", "herbs"], ["haggle", "hard", "haggle", "hard", "haggle", "soft", "buy"], 19, false],
	["그냥 나갔다가, 깎아만 두고 나갔다가", ["bread", "goods", "herbs"], ["quit", "haggle", "soft", "quit", "buy"], 19, false],
]
const MARKS := ["villager_well", "kid", "innkeeper"]

var _tour := false
var _spree := false
var _orders := false
var _picks: Array = []      # 지금 가게에서 앞으로 고를 것들
var _views: Array[Vector2] = []


func _init() -> void:
	_title = "VILLAGE"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--tour":
			_tour = true
		elif arg == "--shops":
			_spree = true
		elif arg == "--orders":
			_orders = true
		elif arg.begins_with("--at="):
			for pair in arg.trim_prefix("--at=").split(";"):
				_views.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))
	super._ready()


func run() -> void:
	if not _views.is_empty():
		await _look_around()
	elif _tour:
		await _walk_all()
	elif _spree:
		await _shop_around()
	elif _orders:
		await _every_order()
	elif world.place == "village_morning" and not await _third_morning():
		return
	else:
		await super.run()


## 대장장이에게 인사하기 전에는 북쪽 길로 떠날 수 없고, 벽에는 살림살이 열하나가 걸려 있으며 마지막 걸이만 비어 있습니다. 망치 소리는 여관 앞에서도 들립니다.
func _third_morning() -> bool:
	var wall: Array = town.stage.hooks.things()
	if wall.size() != 12 or wall.count("") != 1 or wall[11] != "":
		return end("FAIL 벽의 걸이가 다름 %s" % [wall])
	var before: int = town.stage.blows
	await frames(170)
	if town.stage.blows - before < 2:
		return end("FAIL 망치질이 들리지 않음")
	return town.did("last") or await _held_back(Vector2(5500, 420), "영감님한테 인사는 하고 가야지.")


## 첫날에는 장부를 꺼내기 전에 여관으로도, 다리 너머로도 갈 수 없습니다.
func fetch() -> bool:
	if world.place == "village" and (not await _held_back(Vector2(3480, 1542), "(……장부. 내 가방에 있는데.)") \
			or not await _held_back(Vector2(4300, 2100), "리드 님은 저쪽으로 가셨어요.") or not await _held_back(Vector2(2300, 1730), "(……장부. 내 가방에 있는데.)")):
		return false
	return await super.fetch()


## at 으로 가려 하면 line 을 듣고 막히는지.
func _held_back(at: Vector2, line: String) -> bool:
	_heard.erase(line)
	var sec := 12.0
	while sec > 0.0 and not _heard.has(line):
		var road := world.way_to(world.hero.position, at)
		steer(road[0] if not road.is_empty() and world.hero.position.distance_to(road[0]) > STEP else road[1] if road.size() > 1 else at)
		sec -= get_process_delta_time()
		await frames(1)
	let_go()
	if world.passage.busy or (world.place == "village" and not town.calls()):
		return end("FAIL 할 일을 마치기 전에 떠남(%s)" % where())
	return _heard.has(line) or end("FAIL 막히지 않음: %s (%s)" % [line, where()])


func _look_around() -> void:
	var size := 1.0
	var hold := 36
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--set="):
			for row in arg.trim_prefix("--set=").split(";"):
				var part := row.split(":")
				match part[0]:
					"turn": world.daylight.turn(part[1])
					"light": world.homes.light(part[1], float(part[2]))
					"smoke": world.homes.smoke(part[1], float(part[2]), true)
					"lamps": world.vista.lamps = int(part[1])
					"trek": world.vista.trek = float(part[1])
					"calm":
						world.gale.breathe(false)
						world.breeze.let_snow(0.0, 0.0)
					_: world.homes.call(part[0], part[1], part[2] == "1")
		elif arg.begins_with("--zoom="):
			size = float(arg.trim_prefix("--zoom="))
		elif arg.begins_with("--hold="):
			hold = int(arg.trim_prefix("--hold="))
	for at in _views:
		world.hero.position = at
		world.cut_to(world._hero_view())
		if size != 1.0:
			world.town.look(at, 0.01, size)
		await frames(hold)
		shoot("%d_%d" % [int(at.x), int(at.y)])
		await frames(2)
	end("OK 사진 %d장" % _views.size())


## 이 맵을 처음부터 다시 합니다(--from 을 적었으면 그 앞부터).
func _afresh() -> bool:
	world.menu.restart.emit()
	await frames(10)
	return await settled()


func want(lines: Array) -> String:
	if _picks.is_empty():
		return super.want(lines)
	var one: String = _picks.pop_front()
	var soft: String = world._data.town.shops[town.playing].soft
	if one == "hard":
		return lines.filter(func(way: String) -> bool: return way != soft and not _shop().tried.has(way))[0]
	return soft if one == "soft" else one


func _shop_around() -> void:
	var purse := "……모자라? 하아. 이건 내 비상금인데."
	var bag := world.hero.bag
	for row: Array in SPREES:
		if not await _afresh():
			return
		for i in bag.cells.size():
			bag.cells[i] = {}
		bag.gold = 50
		var helped := false
		for id: String in row[1]:
			var seller: String = world._data.town.scenes.filter(func(scene: Dictionary) -> bool: return scene.id == id)[0].with
			_picks = row[2].duplicate()
			while not town.did(id):
				if _picks.is_empty():
					end("FAIL %s: 고를 것을 다 골랐는데 %s 에서 사지 못함" % [row[0], id])
					return
				var back: bool = town._left.has(id)
				_heard.clear()
				if not await talk(seller):
					return
				if back and _heard.any(func(line: String) -> bool: return line == "……지금 왔는데요." or line.begins_with("어서 와요!") or line.begins_with("아이고, 젊은")):
					end("FAIL %s: 다시 온 손님에게 또 인사함 %s" % [row[0], _heard])
					return
				helped = helped or _heard.has(purse)
		var got := ["bread", "potion", "blanket", "shoes"].map(bag.count)
		if got != [5, 3, 4, 1] or bag.gold != row[3] or helped != row[4]:
			end("FAIL %s: 산 것 %s, 남은 금화 %d, 리드가 보탬 %s" % [row[0], got, bag.gold, helped])
			return
		print("VILLAGE %s: 남은 금화 %d" % [row[0], bag.gold])
	end("OK 가게 셋을 %d가지로, %.0f초" % [SPREES.size(), _clock])


func _every_order() -> void:
	for i in 6:
		if not await _afresh():
			return
		var left := MARKS.duplicate()
		var order := [left.pop_at(i / 2), left.pop_at(i % 2), left[0]]
		for id: String in order:
			if town.did("creak"):
				end("FAIL %s: 셋을 다 보기 전에 풍차가 삐걱거림" % [order])
				return
			if not await talk(id):
				return
			if not town.did(id):
				end("FAIL %s: %s 의 이야기가 끝나지 않음" % [order, id])
				return
		if not town.did("creak") or not town.news(town._now.granny):
			end("FAIL %s: 셋을 다 보았는데 풍차로 이어지지 않음" % [order])
			return
	end("OK 망치 표시를 여섯 차례로, %.0f초" % _clock)


func _walk_all() -> void:
	town._rules = town._rules.merged({"scenes": [], "bounds": [], "nudges": []}, true)
	for id: String in TOUR:
		var from := _clock
		if not await go(func() -> Vector2: return Fight._point(TOUR[id])):
			return
		print("VILLAGE %s %.1f초" % [id, _clock - from])
		shoot(id)
	end("OK %d곳 %.1f초" % [TOUR.size(), _clock])
