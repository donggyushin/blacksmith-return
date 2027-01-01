extends "res://tests/town.gd"
## 첫눈 언덕(first_snow)을 사람처럼 방향키와 Q 만 눌러 지나갑니다: 북쪽 길의 넷째 날.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=first_snow --both --first_snow [--shots=폴더 --every=0.4 --read=0.5 --covers]
##   볼록한 눈을 모두 파 보고, 장면을 모두 지나며, 장면마다 눈이 쌓인 사람과 곡과 내리는 눈이 뜻한 대로인지 봅니다.
##   --end=lost   눈싸움의 판을 이렇게 끝냅니다(won, lost, draw). 판은 열리는 것만 보고 바로 끝냅니다(판의 규칙과 난이도는 tests/snowfight.gd). 적지 않으면 앞의 두 판은 이기고,
##                마지막 판은 시간이 다 된 것으로 해서 리드와 토비가 맞부딪쳐 눈사람이 되는 데까지 봅니다. 적으면 마지막 판도 바로 비긴 것으로 끝냅니다(둘이 눈사람이 아닌 채로 다음 장면이 시작됨)
##   --play=0.35  판을 바로 끝내지 않고 눈싸움의 봇(tests/snowfight.gd)이 끝까지 합니다. 수는 봇이 피하지 못하는 몫입니다. 처음부터 끝까지 사람이 하는 것과 가장 가깝습니다
##   --hold=0.9   장면에서 눈뭉치를 큰 것으로 던집니다(tests/town.gd)
##   --straight   볼록한 눈과 살펴볼 것에 들르지 않고 장면만 지나갑니다. 한 장면을 찍어 볼 때 씁니다(--from=woods --until=woods --straight)
##   --part=corners 마지막 판을 눈밭의 구석구석에서 끝내 보고, 모루와 에일라가 어디에 있었든 마주 선 자리까지 걸어간 뒤에 말을 시작하는지 봅니다
##   --part=again 장면의 곳곳(MOMENTS)에서 멈춤 화면의 "이 맵 처음부터"를 골라, 막 들어섰을 때와 같은지 봅니다. 장면에 새로 꺼내는 것이 생기면 그 순간을 MOMENTS 에, 볼 것을 _state 에 더합니다
## 모두 맞으면 FIRST_SNOW OK, 어긋나면 FIRST_SNOW FAIL.

## 처음부터를 고르는 순간 → 그 앞을 모두 본 것으로 치고 시작할 장면. "" 는 맵의 처음부터 걸어갑니다(늘 그러면 너무 깁니다). 언제가 그때인지는 _now 에 적습니다
const MOMENTS := {"flake": "", "snowing": "", "sweeping": "wind", "flying": "wind", "toss": "wind", "wiping": "wind", "lying": "wind", "round": "wind", "cheering": "wind", "sitting": "wind",
	"capped": "woods", "braced": "fold", "second": "fold", "toppled": "fold", "pleading": "more2", "found": "more3", "laughing": "more3", "third": "more3",
	"growing": "tree", "thrown": "tree", "burst": "tree", "falling": "tree", "buried": "tree", "sunlit": "tree"}

const END := "tree"      # 지금 만든 데까지의 마지막 장면이나 판

var _part := "whole"
var _end := ""
var _slip := -1.0       # 0 이상이면 봇이 판을 끝까지 합니다
var _player: GDScript   # 그 봇. 판이 열린 뒤에 읽으면 그 한 장이 30ms 길어져, 게임이 멈칫한 것처럼 잡힙니다
var _straight := false
var _cut := ""          # 지금 기다리는 순간


func _init() -> void:
	_title = "FIRST_SNOW"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			_part = arg.trim_prefix("--part=")
		elif arg.begins_with("--end="):
			_end = arg.trim_prefix("--end=")
		elif arg.begins_with("--play="):
			_slip = float(arg.trim_prefix("--play="))
			_player = load("res://tests/snowfight.gd")
		elif arg == "--straight":
			_straight = true


func run() -> void:
	if not await stands():
		return
	if _part == "again":
		await _again()
	elif _part == "corners":
		await _corners()
	elif not await _before():
		return
	elif await finish(_between):
		if not town.did(END):
			end("FAIL 만든 데의 끝(%s)까지 가지 못함(%s)" % [END, where()])
		elif _amiss() != "":
			end("FAIL 다 지난 뒤: " + _amiss())
		else:
			end("OK 지나온 장면 %s, %.0f초" % [town.story().done[world.place], _clock])


## 막 들어섰을 때에는 눈이 내리지 않습니다.
func _before() -> bool:
	await frames(30)
	return true if town.did("first") or world.breeze.snowfall < 0.02 else end("FAIL 첫 눈송이도 내려앉기 전에 눈이 내림(%.2f)" % world.breeze.snowfall)


func _between(_many: int) -> bool:
	if town.did("first") and not town.did("wind") and world.breeze._snow >= 0.0:
		return end("FAIL 첫 장면이 끝났는데 내리는 눈이 맵의 표를 따르지 않음(%.2f)" % world.breeze._snow)
	var bad := _amiss()
	return true if bad == "" else end("FAIL " + bad)


func errand() -> String:
	return "" if _straight else super()


## 볼록한 눈은 다 팔 때까지 기다립니다. 말은 걸으며 듣는 말풍선입니다.
func talk(id: String) -> bool:
	return await super(id) and await wait_for("%s 를 다 파기" % id, func() -> bool: return town.stage._digging == "", 3.0)


## 눈싸움 판. 열린 것을 보고 뜻한 대로 끝낸 뒤, 그 뒤의 장면을 봅니다.
func bout() -> bool:
	let_go()
	var id := world.snowfight.bout()
	print("FIRST_SNOW 판이 열림: %s, %s" % [id, ", ".join(world.snowfight.kids.map(func(kid: SnowKid) -> String: return "%s %s" % [kid.id, kid.who.position.round()]))])
	if town.stage._balls.size() > 0 or world.coach._asked != "":
		return end("FAIL 판이 열렸는데 장면의 눈뭉치나 안내가 남아 있음")
	for kid: SnowKid in world.snowfight.kids:
		if kid.id != "hero" and kid.who.position.distance_to(town.folk[kid.id].position) > 60.0:
			return end("FAIL 판이 열리며 %s 가 장면의 자리 %s 에서 %s 로 튐" % [kid.id, town.folk[kid.id].position.round(), kid.who.position.round()])
	await frames(90)
	shoot("round")
	await frames(60)
	var how := "draw" if id == "three" else "won" if _end == "" else _end
	if _slip >= 0.0:
		how = await _play_on()
	elif id == "three" and _end == "":
		world.snowfight.clock = world.snowfight.rule("last")
	else:
		world.snowfight._finish(how)
	if not await wait_for("판 %s 이 끝난 것으로 적힘" % id, func() -> bool: return town.did(id), 20.0):
		return false
	if town.story().bouts[id] != how:
		return end("FAIL 판의 결과가 %s 로 적힘" % town.story().bouts[id])
	await frames(2)
	if not await settled():
		return false
	for line: Variant in world._data.town.ends.get(id, {}).get(how, []):      # 말 사이에 동작만 있는 줄(사전)도 있습니다
		if line is Array and not _heard.has(line[1]):
			return end("FAIL %s 뒤의 말이 나오지 않음: %s" % [how, line[1]])
	return true


## 봇이 판을 끝까지 합니다. 봇은 트리에 넣지 않아, 제 시험은 하지 않고 어디로 걷고 언제 던질지만 정합니다.
func _play_on() -> String:
	var bot: Node = _player.new()
	bot.world = world
	bot._fight = world.snowfight
	bot._slip = _slip
	bot._mind = bot._play
	seed(1)
	world._bot = bot
	var from := _clock
	var how: String = await world.snowfight.ended
	world._bot = null
	bot.free()
	print("FIRST_SNOW 봇이 끝까지 한 판: %s, %.0f초" % [how, _clock - from])
	return how


## 걸을 수 있을 때마다 보는 것. 어긋난 것을 글로 돌려주고, 맞으면 "" 입니다.
func _amiss() -> String:
	var stage := town.stage
	if not world.snowfight._left.is_empty():
		return "마지막 판의 눈덩이가 %s 에게 남아 있음" % ", ".join(world.snowfight._left.map(func(kid: SnowKid) -> String: return kid.id))
	if not stage._balls.is_empty() or not stage._flows.is_empty() or stage._pack.visible or stage._flake.visible or stage._tip.visible or world.coach._asked != "":
		return "장면의 것이 남아 있음(공 %d, 몸짓 %s, 짐 %s, 눈송이 %s, 화살표 %s, 안내 '%s')" % [stage._balls.size(), stage._flows.keys(), stage._pack.visible, stage._flake.visible, stage._tip.visible, world.coach._asked]
	for id: String in stage._heaps:
		var bare: bool = town.did("wind" if id == "bump" else id)
		for part: Array in [["mound", not bare], ["find", bare]]:
			var prop: Prop = stage._heaps[id][part[0]]
			if prop and (prop.visible != part[1] or world.props.has(prop) != part[1]):
				return "%s 의 %s 가 %s" % [id, prop.kind, "보이지 않음" if part[1] else "아직 보임"]
	if world.settle(world.hero.position).distance_to(world.hero.position) > 2.0:
		return "주인공이 물건 속에 서 있음 %s" % world.hero.position.round()
	if world.hero.staged != "":
		return "주인공이 %s 동작에 멈춰 있음" % world.hero.staged
	if stage._tree.state != ("bare" if town.did("woods") else "full"):
		return "숲길의 나무가 %s" % stage._tree.state
	if town.did("more2") and not town.did("tree") and not world.daylight.hour in ["slant", "veil"]:
		return "해가 기운 뒤인데 때가 %s" % world.daylight.hour
	if (stage._shade.much > 0.0) != (world.daylight.hour == "slant") and not world.daylight.turning():
		return "때가 %s 인데 긴 그림자가 %.2f" % [world.daylight.hour, stage._shade.much]
	return _fallen(town.did("tree"))


## 큰 나무의 눈이 무너지기 앞(false)이나 뒤(true)의 모습인지.
func _fallen(done: bool) -> String:
	var last: LastThrow = town.stage._last
	var snow := last.avalanche
	if last.visible or last._swept > -INF or last._lumps.values().any(func(lump: Sprite2D) -> bool: return lump.visible) or snow._veil.color.a > 0.0 or not snow._heads.is_empty():
		return "마지막 한 판의 것이 남아 있음"
	if snow._load.visible == done or snow._pile.visible != done or world.props.has(snow._post) != done or snow._post.visible != done:
		return "나무의 눈이 %s의 모습이 아님" % ("무너진 뒤" if done else "무너지기 앞")
	if done and world.daylight.hour != "honey":
		return "햇살이 든 뒤인데 때가 %s" % world.daylight.hour
	return ""


# --- 마지막 판이 끝난 자리 ---

## 마지막 판은 눈밭 어디에서나 끝납니다. 에일라는 모루의 맞은편 구석에, 눈사람이 될 둘은 그 사이에 둡니다.
func _corners() -> void:
	await frames(30)
	var field: Array = world._data.snowfight.filter(func(row: Dictionary) -> bool: return row.id == "three")[0].field
	var area := Rect2(field[0], field[1], field[2], field[3]).grow(-16.0)
	var scene: Dictionary = town._rules.scenes.filter(func(row: Dictionary) -> bool: return row.id == "tree")[0]
	var face: Dictionary = scene.talk[0].go
	var slowest := 0.0
	for x: float in [0.0, 0.33, 0.66, 1.0]:
		for y: float in [0.0, 0.5, 1.0]:
			town._skip_to("tree")
			town.story().done[world.place].erase("three")
			world.party.gather()
			if not await wait_for("마지막 판이 열림", func() -> bool: return world.snowfight.on(), 5.0):
				return
			await frames(6)
			var spots := {"hero": Vector2(x, y), "elf": Vector2(1.0 - x, 1.0 - y), "reed": Vector2(0.4, 0.55), "priest": Vector2(0.6, 0.55)}
			for kid: SnowKid in world.snowfight.kids:
				kid.who.position = world.settle(area.position + area.size * spots[kid.id])
			await frames(2)
			var from := [world.hero.position.round(), world.party.mate_of("elf").position.round()]
			for id: String in ["reed", "priest"]:
				world.snowfight.last._bury(world.snowfight._mind(id))
			if not await wait_for("장면이 이어짐", func() -> bool: return town.playing == "tree", 8.0):
				return
			var t := _clock
			if not await wait_for("첫 말", func() -> bool: return world.dialog.open, 12.0):
				return
			slowest = maxf(slowest, _clock - t)
			for id: String in face:
				var off := town.who(id).position.distance_to(Fight._point(face[id]))
				if off > 10.0:      # 주인공은 8px 안에 들면 다 온 것으로 칩니다(town.gd 의 _lead_hero)
					end("FAIL 판이 %s 에서 끝나면 %s 가 마주 설 자리에서 %.0fpx 떨어진 채 말을 시작함(%.1f초)" % [from, id, off, _clock - t])
					return
			world.restart()
			await frames(40)
	end("OK 눈밭의 열두 곳 어디에서 끝나도 마주 선 뒤에 말을 시작함(첫 말까지 길어야 %.1f초)" % slowest)


# --- 도중에 처음부터 ---

func _again() -> void:
	await frames(30)
	var fresh := _state()
	for moment: String in MOMENTS:
		_cut = moment
		if MOMENTS[moment] != "":
			town._skip_to(MOMENTS[moment])
			world.party.gather()
			world.cut_to(world.hero.position)
		var left := 90.0
		while not _now():
			left -= get_process_delta_time()
			if left < 0.0:
				end("FAIL %s 의 순간이 오지 않음(%s)" % [moment, where()])
				return
			await _push_on()
		shoot("again_" + moment)
		let_go()
		world.restart()
		await frames(40)
		var now := _state()
		if now != fresh:
			end("FAIL %s 에서 처음부터를 고른 뒤가 막 들어섰을 때와 다름\n  처음 %s\n  지금 %s" % [moment, fresh, now])
			return
		print("FIRST_SNOW 처음부터: %s 괜찮음" % moment)
	end("OK 곳곳 %d 에서 처음부터를 골라도 막 들어섰을 때와 같음, %.0f초" % [MOMENTS.size(), _clock])


## 지금이 그 순간인지.
func _now() -> bool:
	var stage := town.stage
	match _cut:
		"flake": return stage._flake.visible and stage._flake.t > 1.0
		"snowing": return town.playing == "first" and world.hero.staged == "stretch"
		"sweeping": return town.playing == "wind" and world.hero.staged == "pack"
		"flying": return not stage._balls.is_empty()
		"toss": return stage.asking
		"wiping": return town.folk.priest.motion == "snowface"
		"lying": return town.folk.reed.motion == "flop"
		"round": return world.snowfight.on() and world.snowfight.clock > 1.0
		"capped": return town.playing == "woods" and stage._tree.state == "bare"
		"braced": return town.folk.priest.motion == "shield" and not town.did("fold")
		"second": return world.snowfight.on() and world.snowfight.bout() == "two" and world.snowfight.clock > 1.0
		"toppled": return town.folk.priest.motion == "flop" and town.did("two")
		"pleading": return town.folk.priest.motion == "bless"
		"found": return stage._tip.visible
		"laughing": return town.folk.reed.motion == "laugh"
		"third": return world.snowfight.on() and world.snowfight.bout() == "three" and world.snowfight.clock > 1.0
		"cheering": return town.folk.priest.motion == "cheer"
		"sitting": return town.folk.elf.motion == "sit"
		"growing": return stage._last._size >= 2 and stage.mode == "toss"
		"thrown": return stage._last._t > 0.4
		"burst": return stage._last._puff > 0.3
		"falling": return stage._last.avalanche._t > 0.5
		"buried": return not stage._last.avalanche._heads.is_empty() and stage._last.avalanche.popped()
		"sunlit": return stage._last._swept > 0.0
	return false


## 그 순간까지 조금 나아갑니다.
func _push_on() -> void:
	if world.snowfight.on() and _cut in ["cheering", "sitting", "toppled"] and world.snowfight.clock > 0.5 and not world.snowfight.over():
		world.snowfight._finish("lost" if _cut == "toppled" else "won")
	elif world.dialog.open and world.dialog.full() and not world.dialog.passed:
		await tap(KEY_Q)
	elif town.stage.mode == "toss" and _cut == "growing":
		hold(KEY_Q, true)      # 떼지 않고 누르고 있습니다
	elif town.stage.asking and _cut != "toss":
		await _work()
	elif not world.over and not world.cinema.busy and town.on() and town.playing == "":
		var scene := ahead()
		if not scene.is_empty():
			var road := _road(_into(scene))
			while road.size() > 1 and world.hero.position.distance_to(road[0]) < STEP:
				road.pop_front()
			steer(road[0])
	else:
		let_go()
	await frames(1)


## 맵에 막 들어섰을 때와 견줄 모습.
func _state() -> Dictionary:
	var stage := town.stage
	var folk := {}
	for id: String in town.folk:      # 감춰 둔 사람의 자세는 나올 때(put) 고쳐지므로 보지 않습니다
		var one: Traveler = town.folk[id]
		folk[id] = [one.visible, one.motion if one.visible else "", world.coat.of(one)]
	for mate in world.party.mates:
		folk["mate " + mate.id] = [mate.visible, mate.following, world.coat.of(mate)]
	return {
		"hero": world.hero.position.distance_to(Fight._point(world._data.start)) < 30.0, "staged": world.hero.staged, "coat": world.coat.of(world.hero), "folk": folk,
		"mates": world.party.mates.size(), "playing": town.playing, "on": town.on(), "round": world.snowfight.on(), "heaps": stage._heaps.keys().map(func(id: String) -> Array: return [id, world.props.has(stage._heaps[id].mound), world.props.has(stage._heaps[id].find)]),
		"pack": stage._pack.visible, "flake": stage._flake.visible, "tip": stage._tip.visible, "balls": stage._balls.size(), "flows": stage._flows.keys(), "mode": stage.mode, "asking": stage.asking, "digging": stage._digging, "bout": stage._bout,
		"last": _fallen(false), "tree": stage._tree.state, "long": stage._shade.much, "hour": world.daylight.hour, "glitter": world.breeze.glitter, "lean": world.hero.figure.position.x, "shade": world.hero.self_modulate.a,
		"coach": world.coach._asked, "snow": world.breeze._snow, "tune": Sound.music_id, "done": town.story().get("done", {}).get(world.place, []).duplicate(), "held": world.hero.held, "sheathed": world.hero.sheathed,
	}
