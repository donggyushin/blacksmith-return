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
##   --part=stuck 장면이 끝난 자리마다 갈 곳을 모르는 사람처럼 가만히 서서 귀띔(town 의 nudges)을 듣고, 그 말에 적힌 쪽만 믿고 걸어 다음 장면에 닿는지 봅니다. 번갈아 나오는 말을 모두 한 번씩 믿어 봅니다(--after=edge 를 더하면 그 장면 뒤부터만)
##   --part=record 야영지에서 토비가 적는 전적이 플레이어가 한 대로인지, 두 판의 끝 아홉 가지를 모두 물어봅니다
##                쉼표로 이어 적으면 차례로 봅니다(--part=corners,stuck)
##   --part=again 장면의 곳곳(MOMENTS)에서 멈춤 화면의 "이 맵 처음부터"를 골라, 막 들어섰을 때와 같은지 봅니다. 장면에 새로 꺼내는 것이 생기면 그 순간을 MOMENTS 에, 볼 것을 _state 에 더합니다
## 모두 맞으면 FIRST_SNOW OK, 어긋나면 FIRST_SNOW FAIL.

## 처음부터를 고르는 순간 → 그 앞을 모두 본 것으로 치고 시작할 장면. "" 는 맵의 처음부터 걸어갑니다(늘 그러면 너무 깁니다). 언제가 그때인지는 _now 에 적습니다
const MOMENTS := {"flake": "", "snowing": "", "sweeping": "wind", "flying": "wind", "toss": "wind", "wiping": "wind", "lying": "wind", "round": "wind", "cheering": "wind", "sitting": "wind",
	"capped": "woods", "braced": "fold", "second": "fold", "toppled": "fold", "pleading": "more2", "found": "more3", "laughing": "more3", "third": "more3",
	"growing": "tree", "thrown": "tree", "burst": "tree", "falling": "tree", "buried": "tree", "sunlit": "tree",
	"gifting": "fork", "handing": "fork", "opening": "fork", "raising": "edge", "whistling": "edge", "lighting": "beacon", "blazing": "beacon", "answering": "beacon",
	"cooking": "camp", "half": "bowls", "covering": "bowls", "crowned": "bowls", "shouting": "bowls", "snoring": "rumble", "peeking": "rumble", "picking": "leave", "squall": "leave"}

const END := "leave"      # 지금 만든 데까지의 마지막 장면이나 판

## 끝나면 다음 장면까지 걸어가야 하는 장면과, 그 다음 장면. "" 는 북쪽 끝의 문입니다
const LEGS := {"first": "signpost", "signpost": "wind", "more1": "woods", "woods": "fold", "more2": "more3", "fork": "edge", "edge": "camp", "leave": ""}
## 그 장면 뒤에 지나온 데나 곁길로 되돌아간 사람이 설 만한 자리
const STRAYS := {"more1": [Vector2(2560, 4800), Vector2(1500, 5200), Vector2(5990, 3150)], "woods": [Vector2(5990, 3150)], "more2": [Vector2(700, 3200), Vector2(4200, 2900), Vector2(3660, 2600)], "tree": [Vector2(4200, 2900), Vector2(2980, 3200), Vector2(3800, 2300)],
	"edge": [Vector2(4700, 1650), Vector2(4200, 2900), Vector2(3800, 2300)], "leave": [Vector2(3300, 1150), Vector2(4700, 1650), Vector2(3800, 2300)]}
## 장면의 끝에 카메라가 비추는 길목의 양 끝. 둘이 한 화면에 들어와 있어야 갈 길이 보입니다
const GATES := {"more1": [Vector2(4480, 3866), Vector2(5240, 4000)], "more2": [Vector2(3300, 2440), Vector2(3880, 2020)], "leave": [Vector2(545, 380), Vector2(775, 380)]}
## 귀띔에 적힌 쪽
const WAYS := {"오른쪽": Vector2.RIGHT, "왼쪽": Vector2.LEFT, "위": Vector2.UP, "올라가": Vector2.UP}

var _part := "whole"
var _end := ""
var _slip := -1.0       # 0 이상이면 봇이 판을 끝까지 합니다
var _player: GDScript   # 그 봇. 판이 열린 뒤에 읽으면 그 한 장이 30ms 길어져, 게임이 멈칫한 것처럼 잡힙니다
var _straight := false
var _cut := ""          # 지금 기다리는 순간
var _hints: Array[String] = []      # 이 맵의 귀띔 모두
var _gate := ""         # 지금 하고 있는, 끝에 길목(GATES)을 비추는 장면
var _shown := 0.0       # 그 장면에서 길목이 대화 창 없이 보인 시간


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
	_hints.assign(town._rules.nudges.map(func(rule: Dictionary) -> String: return rule.say[0][1]))
	if _part != "whole":
		var told := PackedStringArray()
		for part in _part.split(","):
			var done: String = await {"again": _again, "corners": _corners, "stuck": _stuck, "record": _record}[part].call()
			if done == "":      # 어긋난 것은 이미 적었습니다
				return
			told.append(done)
		end("OK %s, %.0f초" % [". ".join(told), _clock])
	elif not await _before():
		return
	elif await finish(_between):
		if not town.did(END):
			end("FAIL 만든 데의 끝(%s)까지 가지 못함(%s)" % [END, where()])
		elif _amiss() != "":
			end("FAIL 다 지난 뒤: " + _amiss())
		else:
			end("OK 지나온 장면 %s, %.0f초" % [town.story().done[world.place], _clock])


func _process(delta: float) -> void:
	super(delta)
	if town == null or gone():
		return
	if town.playing != "" or snowing():
		for text: String in world.speech.showing():
			if _hints.has(text):
				end("FAIL 장면이나 판을 하는 중에 귀띔이 나옴: %s (%s)" % [text, where()])
				return
	var gate: String = town.playing if GATES.has(town.playing) else ""
	if gate != _gate:
		if town.did(_gate) and _shown < 1.0:
			end("FAIL %s 의 끝에 카메라가 갈 길목을 %.1f초만 비춤" % [_gate, _shown])
			return
		_gate = gate
		_shown = 0.0
	if _gate != "" and not world.dialog.open and GATES[_gate].all(_sight(world.shown().get_center()).grow_individual(0.0, -120.0, 0.0, -120.0).has_point):      # 위아래의 검은 띠를 뺀 자리
		_shown += delta


## center 를 보는 1280x720 화면에 들어오는 맵의 자리. 창 없이 돌리면 화면이 정사각형이라, world.shown() 은 위아래가 실제보다 훨씬 넓습니다.
func _sight(center: Vector2) -> Rect2:
	var size := Vector2(16, 9) * world.shown().size.x / 16.0
	return Rect2(center.clamp(size / 2.0, Fight._point(world._data.size) - size / 2.0) - size / 2.0, size)


## 막 들어섰을 때에는 눈이 내리지 않습니다.
func _before() -> bool:
	await frames(30)
	return true if town.did("first") or world.breeze.snowfall < 0.02 else end("FAIL 첫 눈송이도 내려앉기 전에 눈이 내림(%.2f)" % world.breeze.snowfall)


func _between(_many: int) -> bool:
	if town.did("first") and not town.did("wind") and world.breeze._snow >= 0.0:
		return end("FAIL 첫 장면이 끝났는데 내리는 눈이 맵의 표를 따르지 않음(%.2f)" % world.breeze._snow)
	var bad := _amiss()
	return true if bad == "" else end("FAIL " + bad)


## --straight 이면 사람에게만 말을 겁니다(야영지의 두 사람). 그러지 않으면 이야기가 나아가지 않습니다.
func errand() -> String:
	if not _straight:
		return super()
	for row: Dictionary in town._now.values():
		if not row.is_empty() and town.news(row) and town._speaks(row):
			return row.id
	return ""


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
	for left: String in [_camped(stage._camp), _parted(stage._parting), _fallen(town.did("tree"))]:
		if left != "":
			return left
	return ""


## 헤어진 뒤의 일행과 가방, 그 밤에 쏘아 올린 불이 그때의 모습이 아닌 데.
func _parted(one: Parting) -> String:
	var mates := world.party.mates.map(func(mate: Fellow) -> String: return mate.id)
	if mates != (["reed", "priest"] if town.did("fork") else ["reed", "elf", "priest"]):
		return "일행이 %s" % [mates]
	if town.did("fork") and town.folk.elf.visible and not town.leaving("elf"):
		return "떠난 에일라가 %s 에 서 있음" % town.folk.elf.position.round()
	var ball := 1 if town.did("fork") and (not town.did("bowls") or town.did("leave")) else 0
	if world.hero.bag.count("last_snowball") != ball:
		return "가방의 마지막 눈뭉치가 %d 개" % world.hero.bag.count("last_snowball")
	if one._umbrella.visible or one._fly >= 0.0 or one._pillar.visible or one._flash.visible or world.vista.fire != 0.0 or world.vista.tilt != 0.0:
		return "작별과 밤의 것이 남아 있음(우산 %s, 눈뭉치 %.2f, 불기둥 %s, 먼 불 %.2f, 기운 풍경 %.0f)" % [one._umbrella.visible, one._fly, one._pillar.visible, world.vista.fire, world.vista.tilt]
	if (world.vista.walk >= 0.0) != (town.did("edge") and not town.did("camp")):
		return "비탈을 내려가는 우산이 %.2f" % world.vista.walk
	return ""


## 셋의 야영지가 그때의 모습이 아닌 데. 그릇과 눈뭉치는 장면 안에서만 보이고, 떠난 뒤에는 그을린 돌만 남습니다.
func _camped(camp: SnowCamp) -> String:
	var out := camp._things.keys().filter(func(id: String) -> bool: return camp._things[id].visible)
	if not out.is_empty() or camp._ball.visible or not camp._bits.is_empty() or camp._roar > 0.0 or town.who("reed").figure.lift != Color.WHITE:
		return "저녁의 것이 남아 있음(%s, 손의 눈뭉치 %s, 눈가루 %d)" % [out, camp._ball.visible, camp._bits.size()]
	var gear := ["ring"] if town.did("leave") else ["ring", "pot", "pack"] if town.did("camp") else []
	if town.camp.gear() != gear or (town.camp.size > 0.0) != (gear.size() > 1):
		return "야영지의 짐이 %s, 불이 %.2f" % [town.camp.gear(), town.camp.size]
	return ""


## 큰 나무의 눈이 무너지기 앞(false)이나 뒤(true)의 모습인지.
func _fallen(done: bool) -> String:
	var last: LastThrow = town.stage._last
	var snow := last.avalanche
	if last.visible or last._swept > -INF or last._lumps.values().any(func(lump: Sprite2D) -> bool: return lump.visible) or snow._veil.color.a > 0.0 or not snow._heads.is_empty():
		return "마지막 한 판의 것이 남아 있음"
	if snow._load.visible == done or snow._pile.visible != done or world.props.has(snow._post) != done or snow._post.visible != done:
		return "나무의 눈이 %s의 모습이 아님" % ("무너진 뒤" if done else "무너지기 앞")
	var hour := "morning" if town.did("leave") else "blush" if town.did("camp") else "honey"
	if done and world.daylight.hour != hour:
		return "때가 %s 여야 하는데 %s" % [hour, world.daylight.hour]
	return ""


# --- 마지막 판이 끝난 자리 ---

## 마지막 판은 눈밭 어디에서나 끝납니다. 에일라는 모루의 맞은편 구석에, 눈사람이 될 둘은 그 사이에 둡니다.
func _corners() -> String:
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
				return ""
			await frames(6)
			var spots := {"hero": Vector2(x, y), "elf": Vector2(1.0 - x, 1.0 - y), "reed": Vector2(0.4, 0.55), "priest": Vector2(0.6, 0.55)}
			for kid: SnowKid in world.snowfight.kids:
				kid.who.position = world.settle(area.position + area.size * spots[kid.id])
			await frames(2)
			var from := [world.hero.position.round(), world.party.mate_of("elf").position.round()]
			for id: String in ["reed", "priest"]:
				world.snowfight.last._bury(world.snowfight._mind(id))
			if not await wait_for("장면이 이어짐", func() -> bool: return town.playing == "tree", 8.0):
				return ""
			var t := _clock
			if not await wait_for("첫 말", func() -> bool: return world.dialog.open, 12.0):
				return ""
			slowest = maxf(slowest, _clock - t)
			for id: String in face:
				var off := town.who(id).position.distance_to(Fight._point(face[id]))
				if off > 10.0:      # 주인공은 8px 안에 들면 다 온 것으로 칩니다(town.gd 의 _lead_hero)
					end("FAIL 판이 %s 에서 끝나면 %s 가 마주 설 자리에서 %.0fpx 떨어진 채 말을 시작함(%.1f초)" % [from, id, off, _clock - t])
					return ""
			world.restart()
			await frames(40)
	return "눈밭의 열두 곳 어디에서 끝나도 마주 선 뒤에 말을 시작함(첫 말까지 길어야 %.1f초)" % slowest


# --- 토비가 적는 전적 ---

func _record() -> String:
	const COUNT := ["", "일", "이", "삼"]
	await frames(30)
	var told := {}
	for one: String in ["won", "lost", "draw"]:
		for two: String in ["won", "lost", "draw"]:
			world.restart()
			await frames(20)
			town._skip_to("ask_priest")
			town.story().bouts = {"one": one, "two": two, "three": "draw"}
			town._fresh = true
			await frames(30)
			_heard.clear()
			if not await talk("priest") or not await settled():
				return ""
			var ends := [one, two, "draw"]
			var score := " ".join([["won", "승"], ["lost", "패"], ["draw", "무"]].filter(func(kind: Array) -> bool: return ends.has(kind[0])).map(func(kind: Array) -> String: return COUNT[ends.count(kind[0])] + kind[1]))
			if not _heard.any(func(text: String) -> bool: return text.contains(" %s. " % score)):
				end("FAIL %s 인데 토비가 적은 것은 %s" % [score, _heard])
				return ""
			told[score] = true
	return "토비가 적는 전적 %d 가지가 모두 한 대로임" % told.size()


# --- 갈 곳을 모르고 선 사람 ---

## 눈이 길을 다 덮어, 장면이 끝난 자리에서는 갈 곳이 보이지 않습니다. 번갈아 나오는 두 말을 한 번씩 믿어 보고, 엉뚱한 데(STRAYS)로 되돌아간 사람도 해 봅니다.
func _stuck() -> String:
	await frames(30)
	var told := {}      # 믿고 걸어 본 말
	var legs := LEGS.keys()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--after="):
			legs = legs.slice(legs.find(arg.trim_prefix("--after=")))
	for id: String in legs:
		var spots: Array = [Vector2.INF, Vector2.INF] + STRAYS.get(id, [])      # INF 는 장면이 끝난 자리
		for turn in spots.size():
			await _stop_after(id, spots[turn])
			var wrong := _wrong(LEGS[id]) if turn == 0 else ""
			if wrong != "":
				end("FAIL %s 뒤에 %s" % [id, wrong])
				return ""
			var road := PackedStringArray()
			while not _there(LEGS[id]):
				var text := await _hear(told, spots[turn] != Vector2.INF)
				if text == "" or road.size() == 8:      # 두 자리 사이를 오가기만 하면 여기에 걸립니다
					end("FAIL %s 뒤에 %s (들은 말 %s, %s)" % [id, "귀띔이 나오지 않음" if text == "" else "귀띔대로 걸어도 다음 장면에 닿지 못함", road, where()])
					return ""
				await frames(20)      # 말풍선이 다 떠오를 때까지
				shoot("told_%s_%d_%d" % [id, turn, road.size()])
				told[text] = true
				road.append(text)
				await _trust(text, LEGS[id])
			let_go()
			await frames(12)
			print("FIRST_SNOW %s 뒤%s: %s" % [id, "" if spots[turn] == Vector2.INF else " %s 에서" % spots[turn], " → ".join(road)])
	if legs.has("edge") and not await _called(told):
		return ""
	var left := _hints.filter(func(text: String) -> bool: return not told.has(text))
	if not left.is_empty() and legs.size() == LEGS.size():
		end("FAIL 아무 데서도 듣지 못한 귀띔: %s" % [left])
		return ""
	return "가만히 서 있으면 어디서나 갈 곳을 일러 주고, 말 %d 가지를 어느 것이나 믿고 걸으면 다음 장면에 닿음" % told.size()


## 야영지에서는 갈 곳이 아니라, 말을 걸 사람을 일러 줍니다. 두 사람이 한마디씩 부르고, 한 사람과 이야기하고 나면 남은 사람만 부릅니다. 길을 일러 주는 말보다 먼저 나와야 하므로, 여기서는 시간을 건너뛰지 않습니다.
func _called(told: Dictionary) -> bool:
	await _stop_after("camp", Vector2.INF)
	var calls := {"ask_reed": "", "ask_priest": ""}
	for id: String in calls:
		var rules: Array = town._rules.nudges.filter(func(rule: Dictionary) -> bool: return rule.get("until", "") == id)
		if rules.size() != 1:
			return end("FAIL 야영지에서 %s 를 일러 주는 말이 %d 가지" % [id, rules.size()])
		calls[id] = rules[0].say[0][1]
	for i in 2:
		var text := await _hear(told, false)
		if not calls.values().has(text) or told.has(text):
			return end("FAIL 야영지에 서 있는데 두 사람이 번갈아 부르지 않음: '%s' (%s)" % [text, where()])
		await frames(20)
		shoot("told_camp_%d" % i)
		told[text] = true
		while world.speech.showing().has(text):
			await frames(1)
	town.mark("ask_reed")
	for i in 2:
		var text := await _hear({}, false)
		if text != calls.ask_priest:
			return end("FAIL 리드와 이야기한 뒤인데 부르는 말이 '%s'" % text)
		while world.speech.showing().has(text):
			await frames(1)
	print("FIRST_SNOW camp 뒤: %s" % " / ".join(calls.values()))
	return true


## 그 장면까지 모두 보고 막 조작이 돌아온 때로. spot 을 주면 거기까지 걸어가 있습니다.
func _stop_after(id: String, spot: Vector2) -> void:
	world.restart()
	await frames(20)
	town._skip_to(id)
	town.story().done[world.place].append(id)
	var scene: Dictionary = town._rules.scenes.filter(func(row: Dictionary) -> bool: return row.id == id)[0]
	world.hero.position = Fight._point(_last_step(scene)) if spot == Vector2.INF else world.settle(spot)
	town._fresh = true      # 이어 할 때처럼, 끝난 것만 보고 사람과 물건과 하늘빛을 놓습니다
	await frames(30)


## 장면이 끝나며 주인공이 서 있는 자리. 표에 적힌 마지막 걸음입니다.
static func _last_step(scene: Dictionary) -> Array:
	var at: Array = scene.start
	for line: Variant in scene.talk:
		var what: Variant = line if line is Dictionary else line[2] if line.size() > 2 else null
		for how: String in ["go", "put"]:
			if what is Dictionary and what.get(how) is Dictionary and what[how].has("hero"):
				at = what[how].hero
	return at


## 다음 장면이 시작되었는지. 마지막에는 북쪽 끝의 문을 나섰는지.
func _there(next: String) -> bool:
	return town.playing == next if next != "" else world.passage.busy


## 가만히 서서 귀띔을 기다립니다. 이미 믿어 본 말(told)이고 이 자리에서 들을 새 말이 남아 있으면 한 번 더 듣습니다. hurry 이면 벌써 한참 서 있은 것으로 칩니다.
func _hear(told: Dictionary, hurry: bool) -> String:
	let_go()
	var text := ""
	for i in 2:
		if hurry:
			town._still = 19.5
		var left := 26.0
		while left > 0.0 and not world.speech.showing().any(_hints.has):
			left -= get_process_delta_time()
			await frames(1)
		if left <= 0.0:
			return ""
		text = world.speech.showing().filter(_hints.has)[0]
		if not told.has(text) or _said_here().all(func(line: String) -> bool: return told.has(line)):
			break
		while world.speech.showing().has(text):
			await frames(1)
	return text


## 귀띔에 적힌 쪽으로 갑니다. 화면에 보이는 데까지 가서 다시 보고, 더 갈 수 없거나 다른 말을 들을 자리에 들어서면 멈춥니다.
func _trust(text: String, next: String) -> void:
	if text.contains("수레"):
		await _walk_to(_gap(), next)
	var way := _way(text, world.hero.position)
	var here := _said_here()
	while not _there(next) and _said_here() == here:
		var at := _farthest(way)
		if at == Vector2.INF:
			return
		await _walk_to(at, next)


## 그 말을 at 에서 들은 사람이 갈 쪽. 수레를 말하면 먼저 그 길목으로, 거기서는 위로 갑니다. "여기"라고 하면 그렇게 말한 사람 쪽입니다.
func _way(text: String, at: Vector2) -> Vector2:
	if text.begins_with("여기"):
		var rule: Dictionary = town._rules.nudges.filter(func(row: Dictionary) -> bool: return row.say[0][1] == text)[0]
		return at.direction_to(town.folk[rule.say[0][0]].position)
	if text.contains("수레"):
		return at.direction_to(_gap()) if at.distance_to(_gap()) > 200.0 else Vector2.UP
	var way := Vector2.ZERO
	for word: String in WAYS:
		if text.contains(word):
			way += WAYS[word]
	return way.sign().normalized()


## 울타리와 건초 수레 사이를 막 지난 데.
func _gap() -> Vector2:
	return world.settle(world.props.filter(func(prop: Prop) -> bool: return prop.kind == "snow_hay")[0].position + Vector2(-300, -250))


func _walk_to(at: Vector2, next: String) -> void:
	var here := _said_here()
	var road := _road(at)
	var left := 12.0
	while left > 0.0 and not _there(next) and not road.is_empty():
		while not road.is_empty() and world.hero.position.distance_to(road[0]) < STEP:
			road.pop_front()
		if road.is_empty() or (_said_here() != here and world.hero.position.distance_to(at) < 400.0):
			break
		steer(road[0])
		left -= get_process_delta_time()
		await frames(1)
	let_go()


## 지금 선 자리에서 들을 수 있는 말들.
func _said_here() -> Array:
	return town._rules.nudges.filter(func(rule: Dictionary) -> bool: return town.holds(rule) and (not rule.has("in") or town._due(rule))).map(func(rule: Dictionary) -> String: return rule.say[0][1])


## 화면에 보이는 데 가운데 곧장 걸어갈 만하면서 way 쪽으로 가장 먼 자리. 거의 나아가지 못하면 Vector2.INF.
func _farthest(way: Vector2) -> Vector2:
	var from := world.hero.position
	var view := _sight(from).grow(-70.0)
	var spots := []
	for x in range(int(view.position.x), int(view.end.x), 60):
		for y in range(int(view.position.y), int(view.end.y), 60):
			var at := Vector2(x, y)
			var gain := (at - from).dot(way) - 0.7 * absf((at - from).cross(way))      # 옆으로 새는 만큼은 덜 간 것으로 칩니다
			if gain > 90.0 and world.settle(at).distance_to(at) < 1.0:
				spots.append([gain, at])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for spot: Array in spots.slice(0, 40):
		var road := world.way_to(from, spot[1])
		var far := from.distance_to(road[0])
		for i in range(1, road.size()):
			far += road[i - 1].distance_to(road[i])
		if far < from.distance_to(spot[1]) * 1.5:
			return spot[1]
	return Vector2.INF


## 다음 장면의 네모(마지막에는 북쪽 끝의 문)를 밟지 않고 갈 수 있는 데를 모두 훑어, 서 있어도 들을 말이 없는 자리와 들은 말이 엉뚱한 쪽을 가리키는 자리를 찾습니다. 없으면 "".
func _wrong(next: String) -> String:
	var exits: Array = world._data.exits
	var goal := Fight._point(exits[0].at)
	var shut := func(at: Vector2) -> bool: return exits.any(func(exit: Dictionary) -> bool: return Rules.span(at - Fight._point(exit.at)) < exit.near)
	if next != "":
		var area := _rect(town._rules.scenes.filter(func(row: Dictionary) -> bool: return row.id == next)[0]["in"])
		goal = area.get_center()
		shut = func(at: Vector2) -> bool: return area.has_point(at) or not _open_to(at)      # 작별 뒤에는 벼랑 끝의 둘레가 막혀 있습니다
	world.way_to(world.hero.position, goal)      # 길 찾기의 칸을 만들어 둡니다
	var grid := world._grid
	var rules: Array = town._rules.nudges.filter(town.holds)
	var edge: Array[Vector2i] = [world._open_cell(world.hero.position)]
	var seen := {edge[0]: true}
	while not edge.is_empty():
		var cell: Vector2i = edge.pop_back()
		var at := grid.get_point_position(cell)
		var heard := rules.filter(func(rule: Dictionary) -> bool: return not rule.has("in") or _rect(rule["in"]).has_point(at))
		if heard.is_empty():
			return "%s 에 서 있으면 아무도 갈 곳을 일러 주지 않음" % at
		if cell.x % 6 == 0 and cell.y % 6 == 0:      # 120px 마다
			var ahead := at
			for spot in world.way_to(at, goal):
				ahead = spot
				if at.distance_to(ahead) > 400.0:
					break
			for rule: Dictionary in heard:
				var off := rad_to_deg(absf(_way(rule.say[0][1], at).angle_to(ahead - at)))
				if off > 100.0 and at.distance_to(ahead) > 200.0:
					return "%s 에서 들은 말이 엉뚱한 쪽을 가리킴: %s (갈 데는 %s, %.0f도 어긋남)" % [at, rule.say[0][1], ahead.round(), off]
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to := cell + side
			if not seen.has(to) and grid.region.has_point(to) and not grid.is_point_solid(to) and not shut.call(grid.get_point_position(to)):
				seen[to] = true
				edge.append(to)
	return ""


static func _rect(area: Array) -> Rect2:
	return Rect2(area[0], area[1], area[2] - area[0], area[3] - area[1])


# --- 도중에 처음부터 ---

func _again() -> String:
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
				return ""
			await _push_on()
		shoot("again_" + moment)
		let_go()
		world.restart()
		await frames(40)
		var now := _state()
		if now != fresh:
			end("FAIL %s 에서 처음부터를 고른 뒤가 막 들어섰을 때와 다름\n  처음 %s\n  지금 %s" % [moment, fresh, now])
			return ""
		print("FIRST_SNOW 처음부터: %s 괜찮음" % moment)
	return "곳곳 %d 에서 처음부터를 골라도 막 들어섰을 때와 같음" % MOMENTS.size()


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
		"gifting": return town.playing == "fork" and town.folk.elf.motion == "accept"
		"handing": return town.playing == "fork" and world.hero.staged == "take"
		"opening": return town.playing == "fork" and town.folk.elf.motion == "parasol"
		"raising": return town.playing == "edge" and stage.mode == "toss"
		"whistling": return stage._parting._fly >= 0.0
		"lighting": return stage.mode == "light"
		"blazing": return stage._parting._pillar.power > 0.5
		"answering": return town.playing == "beacon" and world.vista.fire == 0.0
		"cooking": return world.hero.staged == "chop"
		"half": return stage._camp._things.bowl1.visible
		"covering": return town.folk.reed.figure.shown[0] == "cover"
		"crowned": return town.playing == "bowls" and stage._camp._things.ears.visible
		"shouting": return town.playing == "bowls" and town.folk.priest.motion == "loud"
		"snoring": return stage._camp._roar > 0.0 and not stage._camp._bits.is_empty()
		"peeking": return town.folk.reed.figure.shown[0] == "peek" and town.folk.reed.figure.shown[2] > 5
		"picking": return town.playing == "leave" and stage._camp._ball.visible
		"squall": return town.playing == "leave" and world.breeze._snow > 0.5
	return false


## 그 순간까지 조금 나아갑니다.
func _push_on() -> void:
	if world.snowfight.on() and _cut in ["cheering", "sitting", "toppled"] and world.snowfight.clock > 0.5 and not world.snowfight.over():
		world.snowfight._finish("lost" if _cut == "toppled" else "won")
	elif world.dialog.open and world.dialog.full() and not world.dialog.passed:
		await tap(KEY_Q)
	elif town.stage.mode == "toss" and _cut == "growing":
		hold(KEY_Q, true)      # 떼지 않고 누르고 있습니다
	elif town.stage.mode in ["bowls", "light"] or (town.stage.asking and _cut != "toss"):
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
		"last": _fallen(false), "camp": _camped(stage._camp), "ball": world.hero.bag.count("last_snowball"), "tree": stage._tree.state, "long": stage._shade.much, "hour": world.daylight.hour, "glitter": world.breeze.glitter, "lean": world.hero.figure.position.x, "shade": world.hero.self_modulate.a,
		"umbrella": stage._parting._umbrella.visible, "fire": world.vista.fire, "tilt": world.vista.tilt, "walk": world.vista.walk, "pillar": stage._parting._pillar.visible, "elf": town.folk.elf.figure.who,
		"coach": world.coach._asked, "snow": world.breeze._snow, "tune": Sound.music_id, "done": town.story().get("done", {}).get(world.place, []).duplicate(), "held": world.hero.held, "sheathed": world.hero.sheathed,
	}
