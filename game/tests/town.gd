extends Node
## 마을의 틀(scripts/world/town.gd)로 만든 맵을 사람처럼 방향키와 Q 만 눌러 끝까지 지나가 봅니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=village --town [--shots=폴더]
## 할 이야기가 있는 사람과 살펴볼 것을 가까운 차례로 찾아가 모두 이야기하고, 들어서면 시작되는 장면의 자리를 차례로 지나고, 더 할 것이 없으면 나가는 문으로 갑니다. 다음 맵도 틀을 쓰면 거기서 이어 합니다.
## 끝까지 가면 TOWN OK 와 장면마다 걸린 시간을 적고, 막히면 TOWN FAIL. 맵마다 따로 볼 것이 있는 시험(village.gd)은 이것을 이어받아 run 만 고쳐 쓰고 손은 빌려 씁니다.
##   --read=0.5   말마다 읽는 시간(초). -1 이면 글자 수만큼(사람이 읽는 빠르기의 길이를 잴 때).   --every=0.1   촘촘히 찍음. --beat=welcome 을 더하면 그 장면이 나오는 동안만.   --stop   맵이 바뀌면 멈춤.
##   --until=scale   그 장면이나 이야기가 끝나면 멈춤. 게임의 --from=smithy(그 앞부터 시작함. town.gd 의 _skip_to)와 함께 쓰면 한 대목만 봅니다.
##   --cross   나가는 문을 지나 다음 맵이 열리는 데까지만 봅니다. 앞 맵을 도중부터 열었어도(--from) 넘어온 맵은 처음부터이고 저절로 환해져야 합니다. 창을 띄우면 로딩 화면도 게임과 똑같이 지납니다.
##   --hold=0.9   장면에서 눈뭉치를 던질 때(첫눈 언덕) 누르고 있는 시간(초). 길면 큰 것을 던집니다.
##   --arm=sword   그 무기를 들고 시작합니다.
##   --doze=3900,3100   곰과의 싸움(눈보라의 고개)이 그 자리에서 끝난 것으로 합니다. 먼 데서 재운 뒤의 장면을 볼 때 씁니다.
##   --trace=<파일>   장면이나 말풍선이 나오는 동안 매 장의 모습(사람마다 동작과 장과 자리, 카메라, 어둠, 대사)을 한 줄씩 적습니다. 연출의 코드를 옮기거나 다듬은 뒤 앞뒤를 견줄 때 씁니다(same_play.sh).

const STEP := 12.0      # 가려는 자리에 이만큼 가까우면 다 온 것으로 봅니다
const PRESSES := ["soothe", "lay_ball"]      # 장면이 공격 키 한 번을 기다리며 띄우는 안내(Coach.ask): 곰의 콧등 쓸어 주기(bear_scene.gd), 눈뭉치 내려놓기(pass_camp.gd)

# 맵이 바뀌어도 이어지는 것
static var _count := 0
static var _clock := 0.0
static var _maps: Array[String] = []
static var _spent := {}      # 장면마다 걸린 시간
static var _trace: FileAccess

## 다른 시험(tests/journey.gd)이 손만 빌려 쓸 때 적습니다. 제 차례의 시험은 하지 않고, 끝나거나 어긋나면 그 글로 이것을 부릅니다.
var lent := Callable()
var world: Fight
var town: Town
var _title := "TOWN"
var _shots := ""
var _every := 0.0
var _beat := ""
var _read := 0.5
var _stop := false
var _until := ""
var _arm := ""
var _cross := false
var _next := 0.0
var _down: Array[Key] = []
## 말풍선과 대화 창에 나온 말들.
var _heard: Array[String] = []
var _aims: PackedStringArray = ["high", "hit"]      # 활을 어떻게 쏠지(_aim_bow)
var _loosed := 0
var _hold := 0.1
var _doze := Vector2.INF
var _line := ""              # 대화 창에 지금 나온 말과, 그 말이 나오기 시작한 때
var _line_at := 0.0


func _ready() -> void:
	process_priority = 1000      # 사람마다 이번 장에 그릴 그림을 고른 뒤에 봅니다. 먼저 보면 막 옷을 갈아입은 사람이 사라진 것으로 보입니다
	if lent.is_valid():
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		elif arg.begins_with("--beat="):
			_beat = arg.trim_prefix("--beat=")
		elif arg.begins_with("--read="):
			_read = float(arg.trim_prefix("--read="))
		elif arg.begins_with("--aim="):
			_aims = arg.trim_prefix("--aim=").split(",")
		elif arg.begins_with("--hold="):
			_hold = float(arg.trim_prefix("--hold="))
		elif arg.begins_with("--until="):
			_until = arg.trim_prefix("--until=")
		elif arg.begins_with("--arm="):
			_arm = arg.trim_prefix("--arm=")
		elif arg.begins_with("--doze="):
			var at := arg.trim_prefix("--doze=").split_floats(",")
			_doze = Vector2(at[0], at[1])
		elif arg.begins_with("--trace=") and _trace == null:
			_trace = FileAccess.open(arg.trim_prefix("--trace="), FileAccess.WRITE)
		elif arg == "--stop":
			_stop = true
		elif arg == "--cross":
			_cross = true
			Loading.quick = DisplayServer.get_name() == "headless"
	await frames(1)
	world._bot = null      # 사람과 똑같이 키 입력으로 움직입니다
	town = world.town
	await frames(1)
	if _arm != "" and _maps.is_empty():
		world.hero.wield(_arm)
	_maps.append(world.place)
	var bag := world.hero.bag
	if _maps.size() == 1 and (bag.gold != 50 or bag.count("map") != 1 or bag.count("order") != 1):
		end("FAIL %s 부터 바로 열었는데 우두머리의 방에서 얻은 것이 없음(금화 %d, 지도 %d, 명령서 %d)" % [world.place, bag.gold, bag.count("map"), bag.count("order")])
		return
	run()


func _process(delta: float) -> void:
	_clock += delta
	if gone():
		return
	for text: String in world.speech.showing() + [world.dialog.showing()]:
		if text != "" and not _heard.has(text):
			_heard.append(text)
	if town and town.playing != "":
		_spent[town.playing] = _spent.get(town.playing, 0.0) + delta
	if world.dialog.showing() != _line:
		_line = world.dialog.showing()
		_line_at = _clock
	for one: Node2D in town.folk.values() + [world.hero] if town else []:
		if one.visible and _blank(one.figure):
			end("FAIL %s 이(가) 보이지 않음: %s 동작에 %s 쪽 %d번째 장이 없음(%s)" % [one.get("id") if one != world.hero else "주인공", one.figure.shown[0], one.figure._facing.snappedf(0.01), one.figure.shown[2], where()])
			return
	if _trace and town and (town.playing != "" or not world.speech.showing().is_empty()):
		_trace.store_line(_pose_of(town.folk))
	if _every > 0.0 and _clock >= _next and town and _beat in ["", town.playing]:
		_next = _clock + _every
		shoot("t%06.2f" % _clock)


## 이번 장의 모습을 한 줄로.
func _pose_of(folk: Dictionary) -> String:
	var out := [town.playing, world.dialog.showing(), world.dialog.said(), world.speech.showing(), world.eye().round(), snappedf(world.ending.zoom, 0.01), snappedf(world.ending._black.modulate.a, 0.01)]
	for id: String in ["hero"] + folk.keys():
		var one: Node2D = world.hero if id == "hero" else folk[id]
		if one.visible:
			out.append([id, one.figure.who, one.figure.shown[0], one.figure.shown[2], one.facing.snappedf(0.01), one.position.round(), snappedf(one.modulate.a, 0.01)])
	return str(out)


## 시트에 그림이 없는 칸을 그리고 있는지. 그러면 사람이 통째로 사라져 보입니다.
## 이번 장을 그린 뒤에 다른 시트로 갈아입었으면(거미줄이 막 풀린 주인공) 새 시트에는 그 동작이 없습니다. 화면에는 그려 둔 그림이 그대로 있으니 보지 않습니다.
func _blank(figure: Figure) -> bool:
	return figure.visible and figure.shown[0] != "" and figure.columns(figure.shown[0]) > 0 and figure.shown[2] >= figure.row_frames(figure.shown[0], figure._facing)


## 이 맵을 처음부터 끝까지 지나갑니다.
func run() -> void:
	if _cross and _maps.size() > 1:      # 넘어온 맵에 아직 이야기의 표가 없어도 봅니다
		await _crossed()
		return
	if world._data.get("town", {}).is_empty() or (_stop and _maps.size() > 1):
		end("OK 지나온 맵 %s, %.0f초" % [_maps, _clock])
		return
	if _cross:
		if await finish():
			await leave()
		return
	var night := _night()
	if town.playing == night:      # 자고 일어나는 장면부터 열어(--from=morning) 체력은 이미 찼습니다
		night = ""
	if night != "":      # 지친 채로 저녁을 맞습니다
		world.hero.hp = 40.0
	if await stands() and await finish():
		if night != "" and town.did(night) and world.hero.hp < Rules.HERO.hp:
			end("FAIL 하룻밤을 잤는데 체력이 %d 그대로임" % world.hero.hp)
			return
		await leave()


## 넘어온 맵이 처음부터, 환하게 열렸는지.
func _crossed() -> void:
	await frames(240)
	shoot("crossed")
	await frames(2)
	var over: Array = town.story().get("done", {}).get(world.place, [])
	if not over.is_empty():
		end("FAIL 막 넘어온 %s 에서 보지도 않은 장면을 본 것으로 침: %s" % [world.place, over])
	elif world.passage.dark() or world.ending.veiling():
		end("FAIL 막 넘어온 %s 의 화면이 어두운 채임" % world.place)
	elif world.hero.position.distance_to(Fight._point(world._data.start)) > 40.0:
		end("FAIL 막 넘어온 %s 의 처음이 아닌 데 서 있음: %s" % [world.place, world.hero.position.round()])
	else:
		end("OK %s, 넘어온 맵이 처음부터 환하게 열림" % [_maps])


## 하룻밤을 자고 난 장면(일의 rest)의 id. 자지 않는 맵이면 "" 입니다.
func _night() -> String:
	for scene: Dictionary in world._data.town.get("scenes", []):
		if scene.get("talk", []).any(func(line: Variant) -> bool: return line is Dictionary and line.get("rest", false)):
			return scene.id
	return ""


## 이 맵에서 할 것을 모두 합니다. between 은 하나를 할 때마다 몇 번째인지로 불러, 거짓이면 그만둡니다. 하다가 다음 맵으로 넘어가도 다 한 것입니다.
func finish(between := Callable()) -> bool:
	var many := 0
	while await settled():
		if gone():
			return true
		if _until != "" and town.did(_until):
			return end("OK %s 까지, %.0f초" % [_until, _clock])
		if many > 0 and between.is_valid() and not await between.call(many):
			return false
		many += 1
		if town.calls():
			if not await fetch():
				return false
			continue
		var next := errand()
		if next != "":
			if not await talk(next):
				return false
			continue
		var scene := ahead()
		if scene.is_empty():
			if town._whole == "":
				return true
			if not await wait_for("걸으며 하는 말이 끝나기", func() -> bool: return gone() or town._whole == "", 60.0):      # 다 들어야 끝나는 말풍선(whole)
				return false
			continue
		var spot := _into(scene)
		if not await go(func() -> Vector2: return spot, func() -> bool: return gone() or town.did(scene.id) or town._whole == scene.id):
			return false
	return false


## 이 맵을 떠나는 중이거나 이미 떠났는지. 손만 빌려 준 때에는 맵이 사라져도 여기 남아 있습니다.
func gone() -> bool:
	return not is_instance_valid(world) or not world.is_inside_tree() or world.passage.busy


## 남은 이야기 가운데 가장 가까운 것. 없으면 "" 입니다. 지금 넘지 못하는 자리(bounds) 너머의 것은 길이 열린 뒤에 갑니다.
func errand() -> String:
	var best := ""
	var least := INF
	for row: Dictionary in town._now.values() + world._data.get("town", {}).get("looks", []):
		if not row.is_empty() and town.news(row) and town._speaks(row) and _open_to(_place(row)):
			var gap := world.hero.position.distance_to(_place(row))
			if gap < least:
				least = gap
				best = row.id
	return best


func _open_to(spot: Vector2) -> bool:
	return town._rules.get("bounds", []).filter(town.holds).all(func(rule: Dictionary) -> bool: return Town.kept(rule, spot).distance_to(spot) < 0.5)


## 들어서거나 멀어지면 시작되는 장면 가운데 아직 보지 않은 첫 장면. 없으면 {} 입니다. spot 은 cue 로 시작하지만 그 자리에 가야 나오는 것입니다.
func ahead() -> Dictionary:
	for scene: Dictionary in world._data.get("town", {}).get("scenes", []):
		if (scene.has("in") or scene.has("away") or scene.has("spot")) and not town.did(scene.id) and town.holds(scene) and town._whole != scene.id:
			return scene
	return {}


## 그 장면이 시작되는 자리. 멀어지면 시작되는 것은 주인공에게서 가장 가까운 바깥입니다.
func _into(scene: Dictionary) -> Vector2:
	if scene.has("spot"):
		return Fight._point(scene.spot)
	if scene.has("in"):
		var area: Array = scene["in"]
		return world.settle(Vector2(area[0] + area[2], area[1] + area[3]) * 0.5)
	var best := Vector2.INF
	for i in 24:
		var at: Vector2 = Fight._point(scene.away) + Vector2.from_angle(i * TAU / 24.0) * (scene.away[2] + 60.0)
		if world.settle(at).distance_to(at) < 2.0 and at.distance_to(world.hero.position) < best.distance_to(world.hero.position):
			best = at
	return best


func _place(row: Dictionary) -> Vector2:
	return town.folk[row.id].position if town.folk.has(row.id) else Fight._point(row.at)


## 가방(I)을 열어, 이야기에 필요한 물건(반짝이는 칸)을 방향키로 골라 꺼냅니다.
func fetch() -> bool:
	if not await wait_for("가방을 열라는 안내", func() -> bool: return world.coach.done.has("ledger"), 12.0):
		return false
	await frames(40)
	shoot("coach")
	await tap(KEY_I)
	var bag := world.bag_window
	if not await wait_for("가방 창", func() -> bool: return bag.visible, 2.0):
		return false
	var at := bag.world.hero.bag.cells.find_custom(func(cell: Dictionary) -> bool: return bag._wanted(cell))
	if at < 0:
		return end("FAIL 가방에 꺼낼 것이 없음(%s)" % where())
	while bag.chosen != at:
		await tap(KEY_RIGHT if bag.chosen % BagWindow.COLUMNS != at % BagWindow.COLUMNS else KEY_DOWN)
	await frames(20)
	shoot("bag")
	await tap(KEY_ENTER)
	if not await wait_for("꺼낸 물건의 장면", func() -> bool: return town.playing != "", 2.0):
		return false
	return await settled()


## 표에 적은 사람들의 자리와, 장면에서 주인공이 걸어갈 자리가 모두 서 있을 수 있는 데인지. 물건 속이나 물 위에 적은 자리는 여기서 걸립니다.
## 주인공이 아닌 사람은 장면에서 문밖이나 계산대 뒤로도 가므로 보지 않습니다.
func stands() -> bool:
	var bad := []
	for spot in _steps(world._data.get("town", {})):
		_stood("hero", spot, bad)
	for row: Dictionary in world._data.get("town", {}).get("folk", []):
		if row.has("reach"):      # 좌판이나 식탁 너머에 있는 사람입니다
			continue
		for spot: Array in ([row.at] if row.has("at") else []) + row.get("stroll", []):
			_stood(row.id, spot, bad)
	return true if bad.is_empty() else end("FAIL 설 수 없는 자리: %s" % [bad])


func _stood(id: String, spot: Array, bad: Array) -> void:
	var at := Fight._point(spot)
	if world.settle(at).distance_to(at) > 2.0 and not _cleared(at):
		bad.append("%s %s → %s" % [id, at, world.settle(at).round()])


## 이야기가 나중에 치우는 물건(town 의 clears. 일어나는 언덕)이 없을 때는 설 수 있는 자리인지.
func _cleared(at: Vector2) -> bool:
	var placed := world.props.filter(func(prop: Prop) -> bool: return prop.kind in world._data.town.get("clears", []) and not prop.broken)
	for prop: Prop in placed:
		prop.broken = true
	var free := world.settle(at).distance_to(at) <= 2.0
	for prop: Prop in placed:
		prop.broken = false
	return free


## 표의 일(town.gd 의 happen) 가운데 주인공이 걸어갈 자리를 모두 모읍니다.
func _steps(what: Variant) -> Array:
	var out := []
	if what is Dictionary and what.get("go") is Dictionary and what.go.has("hero"):
		out.append(what.go.hero)
	for one: Variant in what.values() if what is Dictionary else what if what is Array else []:
		out.append_array(_steps(one))
	return out


## 그 사람이나 물건에 다가가 말을 걸고, 나오는 말을 끝까지 읽습니다.
func talk(id: String) -> bool:
	if not await near(id):
		return false
	await frames(8)
	shoot("call_" + id)
	await tap(KEY_Q)
	return await settled()


## 말을 걸 수 있을 만큼 다가갑니다.
func near(id: String) -> bool:
	return await go(func() -> Vector2: return _place(_find(id)), func() -> bool: return town.target.get("id", "") == id)


func _find(id: String) -> Dictionary:
	for row: Dictionary in town._now.values() + world._data.town.get("looks", []):
		if row.get("id", "") == id:
			return row
	return {}


## 장면이 끝나 다시 움직일 수 있을 때까지. 그 사이의 말은 읽고 넘깁니다.
func settled(sec := 400.0) -> bool:
	while sec > 0.0:
		if gone() or (_until != "" and town.did(_until)):      # 다음 장면으로 그대로 이어져도 거기서 멈춥니다
			return true
		if world.dialog.open and world.dialog.full() and not world.dialog.passed:
			await frames(int((_read if _read >= 0.0 else maxf(Speech.reading(_line) - (_clock - _line_at), 0.3)) * 60.0))
			shoot("say")
			if not _present():
				return end("FAIL 말하는 사람이 곁에 없음: %s \"%s\" (%s)" % [world.dialog.tag(), world.dialog.showing(), where()])
			await tap(KEY_Q)
		elif town.ledger.full() and not town.ledger.passed:
			await frames(int(_read * 60.0))
			shoot("page")
			await tap(KEY_Q)
		elif _shop() and _shop().asking:
			await _trade(_shop())
		elif town.stage and town.stage.get("mode") in ["light", "answer", "bowls", "bow", "toss"]:
			await _work()
		elif world.coach._asked in PRESSES:
			await frames(int(_read * 60.0) + 4)
			shoot(world.coach._asked)
			await tap(KEY_Q)
			await frames(2)
		elif snowing():
			if not await bout():
				return false
		elif romping():
			if not await lull():
				return false
		elif not world.over and not world.cinema.busy and not world.passage.dark() and world.hud.visible:
			return true
		sec -= get_process_delta_time()
		await frames(1)
	return end("FAIL 장면이 끝나지 않음(%s)" % where())


## 곰과의 싸움(눈보라의 고개)이 열렸거나, 앞의 장면이 끝나 막 열리려는지.
func romping() -> bool:
	return world.foes.any(func(foe: Bandit) -> bool: return foe is Bear and foe.alive()) and not world.cinema.busy and not world.passage.dark() and world.fight < world._data.fights.size() and not town.waits(world._data.fights[world.fight])


## 곰과의 싸움. 열린 것만 보고 재운 것으로 끝냅니다. 겨루는 것은 tests/bear.gd 입니다.
func lull() -> bool:
	let_go()
	if not await wait_for("곰과의 싸움이 시작되기", func() -> bool: return world.romp.on(), 4.0):
		return false
	await frames(50)
	shoot("romp")
	var it := world.romp.bear()
	if _doze != Vector2.INF:
		it.position = world.settle(_doze)
		world.hero.position = world.settle(it.position + Vector2(-190, 70))
		for one in world.party.mates:
			one.position = world.settle(it.position + Vector2(-270, 130 if one.id == "priest" else 20))
		await frames(60)      # 카메라가 따라올 때까지
	it.hp = 1.0
	it.take(50.0, Vector2.UP, 0.0, true)
	return await wait_for("곰이 잠들기", func() -> bool: return not world.fighting, 8.0)


## 눈싸움 판(첫눈 언덕)을 하는 중인지.
func snowing() -> bool:
	return world.snowfight != null and world.snowfight.on()


## 눈싸움 판. 열린 것만 보고 이긴 것으로 끝냅니다. 판을 겨루는 것은 tests/snowfight.gd 입니다.
func bout() -> bool:
	let_go()
	await frames(60)
	shoot("round")
	await frames(30)
	world.snowfight._finish("won")
	return await wait_for("눈싸움 판이 끝나기", func() -> bool: return not snowing(), 8.0)


## 지금 말하는 사람이 화면 안이나 주인공의 곁에 있는지. 아직 걸어오는 중인데 말만 나오면 걸립니다. 이 맵에 나와 있지 않은 사람의 말(문밖의 목소리)은 보지 않습니다.
func _present() -> bool:
	var who: Array = town.folk.keys().filter(func(id: String) -> bool: return Names.key(id) == world.dialog._key).map(func(id: String) -> Node2D: return town.folk[id])
	if world.guest and world.dialog._key == "reed":
		who.append(world.guest)
	who = who.filter(func(one: Node2D) -> bool: return one.visible)
	return who.is_empty() or who.any(func(one: Node2D) -> bool: return world.shown().has_point(one.position + Vector2(0, -50)) or one.position.distance_to(world.hero.position) < 600.0)


## 이 맵의 가게 창. 없으면 null 입니다.
func _shop() -> Shop:
	return town.stage.get("shop") if town.stage else null


## 가게 창에서 하나를 고릅니다.
func _trade(shop: Shop) -> void:
	await frames(24 + int(_read * 60.0))
	var one := want(shop.lines.map(func(row: Array) -> String: return row[0]))
	var to := shop.lines.find_custom(func(line: Array) -> bool: return line[0] == one)
	if to < 0:
		end("FAIL 가게 창에 '%s' 가 없음: %s (%s)" % [one, shop.lines, where()])
		return
	while shop.pick != to:
		await tap(KEY_DOWN)
	shoot("shop")
	await tap(KEY_Q)
	await frames(2)


## 이야기 도중에 손으로 하는 일. 밤의 대장간(world/village_night.gd)에서는 화덕 앞에서 불을 풀고 대장장이가 짚은 박자대로 치며(일부러 어긋나 보는 것은 tests/forge.gd), 붉은 숲의 저녁(world/red_forest.gd)에서는 장작에 불을 풀고 그릇을 놓습니다.
func _work() -> void:
	var stage := town.stage
	if stage.mode == "bow":
		await _aim_bow(stage)
		return
	if stage.mode == "toss" and not stage.asking:
		return
	await frames(int(_read * 60.0) + 4)
	if stage.mode == "light":
		shoot("light")
		await tap(KEY_W)
		return
	if stage.mode == "bowls":
		shoot("bowl")
		await tap(KEY_Q)
		return
	if stage.mode == "toss":
		shoot("toss")
		_send(KEY_Q, true)
		await frames(maxi(int(_hold * 60.0), 3))
		_send(KEY_Q, false)
		await frames(2)
		return
	if stage.mode == "":
		return
	shoot("beat")
	for i in stage.beat.size():
		if i > 0:
			await frames(roundi((stage.beat[i] - stage.beat[i - 1]) * 60.0) - 3)
		if gone() or stage.mode != "answer":      # 어긋나서 다시 짚습니다
			break
		_send(KEY_Q, true)
		await frames(3)
		_send(KEY_Q, false)
	await frames(3)


## 활을 한 번 쏩니다(서리 싸움터). 누르고 있다가, 조준점이 뜻한 데에 왔을 때 뗍니다.
## --aim=short,high,low,hit 처럼 차례로 적습니다: 덜 당기고 놓기, 투구 위로, 가슴에, 맞히기. 마지막 것은 되풀이합니다.
func _aim_bow(stage: Stage) -> void:
	if not stage.asking:
		return
	await frames(int(_read * 60.0) + 6)
	shoot("bow_ask")
	var how := _aims[mini(_loosed, _aims.size() - 1)]
	_loosed += 1
	_send(KEY_Q, true)
	for i in 1200:
		await frames(1)
		if gone() or stage.mode != "bow":
			break
		var there: bool = {"short": stage._drawn > 0.4, "high": stage._drawn >= 1.0 and stage._aim < -stage._slack - 10.0, "low": stage._drawn >= 1.0 and stage._aim > stage._slack + 10.0, "hit": stage._drawn >= 1.0 and absf(stage._aim) < 8.0}[how]
		if there:
			break
	shoot("bow_" + how)
	_send(KEY_Q, false)
	await frames(2)


## 고를 일들(lines) 가운데 고를 것. 통하는 방법으로 한 번 깎고 삽니다. 달리 사 보는 시험(village.gd)은 이것만 고쳐 씁니다.
func want(lines: Array) -> String:
	return "haggle" if lines.has("haggle") else "buy" if lines.has("buy") else world._data.town.shops[town.playing].soft


## 나가는 문으로 갑니다. "만드는 중"이라는 한 줄이 나와도 끝까지 온 것입니다.
## 장면이 이미 다음 맵으로 넘기고 있으면 바로 돌아옵니다. 손을 빌린 여정(journey.gd)이 어두워지기 시작한 이때의 짐과 체력을 다음 맵과 견주므로, 여기서 기다리면 옛 맵이 사라져 버립니다.
func leave() -> bool:
	if gone():
		if not _dead_end():
			return true
		return await _unmade()
	var doors: Array = world._data.get("exits", []).filter(town.holds)
	if doors.is_empty() and not world._data.get("exits", []).is_empty():
		return end("FAIL 할 것이 더 없는데 나가는 문이 열리지 않음(%s)" % where())
	if doors.is_empty():
		return end("OK 지나온 맵 %s, %.0f초(나가는 문이 아직 없음)" % [_maps, _clock])
	if not await go(func() -> Vector2: return Fight._point(doors[0].at), func() -> bool: return world.passage.busy, 60.0):
		return false
	if doors[0].to == "":
		return await _unmade()
	return true


## 다 본 장면 가운데 이 맵을 "만드는 중"이라는 한 줄로 끝내는 것(to 가 빈 장면)이 있는지.
func _dead_end() -> bool:
	return is_instance_valid(world) and world.is_inside_tree() and world._data.get("town", {}).get("scenes", []).any(func(scene: Dictionary) -> bool: return scene.get("to", "-") == "" and town.did(scene.id))


## "만드는 중"이라는 한 줄이 나오면 거기까지가 다입니다.
func _unmade() -> bool:
	if not await wait_for("만드는 중이라는 말", func() -> bool: return not world.passage._lines.is_empty(), 3.0):
		return false
	await frames(30)
	shoot("unmade")
	return end("OK 지나온 맵 %s, %.0f초" % [_maps, _clock])


# --- 손 ---

## 방향키로 to(자리를 돌려주는 함수)까지 갑니다. there 를 적으면 그것이 맞을 때 멈춥니다. 길이 아주 멀면 sec 보다 더 기다립니다.
func go(to: Callable, there := Callable(), sec := 40.0) -> bool:
	var road := _road(to.call())
	var far := world.hero.position.distance_to(road[0])
	for i in range(1, road.size()):
		far += road[i - 1].distance_to(road[i])
	sec = maxf(sec, 1.5 * far / Rules.HERO.speed)
	if world.gale.breathing():      # 눈보라 속에서는 날숨마다 밀려납니다
		sec += 60.0
	var again := 1.0
	while sec > 0.0:
		if (there.is_valid() and there.call()) or (not there.is_valid() and world.hero.position.distance_to(to.call()) < STEP):
			let_go()
			await frames(2)
			return true
		if world.over or snowing():      # 가는 길에 장면이 시작되었습니다
			let_go()
			if not await settled():
				return false
			if gone():      # 그 장면이 다음 맵으로 이어졌습니다
				return true
			again = 0.0
		again -= get_process_delta_time()
		if again <= 0.0:      # 걸어 다니는 사람을 쫓아갑니다
			again = 1.0
			road = _road(to.call())
		while road.size() > 1 and world.hero.position.distance_to(road[0]) < STEP:
			road.pop_front()
		if world.gale.breathing() and world.hero.can_release() and world.coat.of(world.hero) > 0.5:      # 몸에 쌓인 눈을 불로 녹입니다
			await tap(KEY_W)
		steer(road[0])
		sec -= get_process_delta_time()
		await frames(1)
	return end("FAIL %s 까지 가지 못함(%s)" % [to.call().round(), where()])


## at 까지의 길. 길목에 서 있는 사람은 돌아서 갑니다.
func _road(at: Vector2) -> Array[Vector2]:
	var shun := Vector2.INF
	for one: Traveler in town.folk.values():
		if one.visible and not one.following and one.position.distance_to(at) > 60.0 and one.position.distance_to(world.hero.position) < shun.distance_to(world.hero.position):
			shun = one.position
	return world.way_to(world.hero.position, at, shun, 56.0)


## 방향키 네 개만으로 at 쪽으로 걷습니다.
func steer(at: Vector2) -> void:
	var way := at - world.hero.position
	hold(KEY_LEFT, way.x < -6.0)
	hold(KEY_RIGHT, way.x > 6.0)
	hold(KEY_UP, way.y < -6.0)
	hold(KEY_DOWN, way.y > 6.0)


func hold(code: Key, on: bool) -> void:
	if on == _down.has(code):
		return
	if on:
		_down.append(code)
	else:
		_down.erase(code)
	_send(code, on)


func let_go() -> void:
	for code: Key in _down.duplicate():
		hold(code, false)


func tap(code: Key) -> void:
	let_go()
	_send(code, true)
	await frames(3)
	_send(code, false)
	await frames(2)


func _send(code: Key, on: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = on
	Input.parse_input_event(event)


func wait_for(what: String, done: Callable, sec: float) -> bool:
	while sec > 0.0:
		if done.call():
			return true
		sec -= get_process_delta_time()
		await frames(1)
	return end("FAIL %s 를 기다렸으나 아님(%s)" % [what, where()])


func where() -> String:
	return "%s, 주인공 %s, 장면 '%s', 할 수 있는 것 '%s', 끝난 것 %s, 마지막 말 %s" % [world.place, world.hero.position.round(), town.playing, town.target.get("id", ""), town.story().get("done", {}).get(world.place, []), _heard.slice(-2)]


func frames(many: int) -> void:
	for i in many:
		await get_tree().process_frame


func shoot(label: String) -> void:
	if _shots == "":
		return
	var index := _count
	_count += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%04d_%s.jpg" % [index, label]), 0.93)


func end(text: String) -> bool:
	let_go()
	if lent.is_valid():
		return lent.call(text)
	if text.begins_with("OK") and not _spent.is_empty():
		print("장면마다 " + ", ".join(_spent.keys().map(func(id: String) -> String: return "%s %.0f초" % [id, _spent[id]])))
	print("%s %s" % [_title, text])
	get_tree().quit(0 if text.begins_with("OK") else 1)
	return false
