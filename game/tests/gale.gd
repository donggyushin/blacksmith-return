extends Node
## 숨 쉬는 눈보라(world/gale.gd)의 시험입니다. 맵은 blizzard_pass 입니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=blizzard_pass --both --gale --part=look --at=6078,4339 --shots=<폴더>      그 자리에 서서 한 숨을 봅니다(--every=0.2 마다 한 장)
##   … --gale --part=cross                  첫 바위의 앞에서 언덕 밑까지 건넙니다. 바위마다 날숨을 피하고, 바위가 없는 비탈에서는 낌새에 토비를 부릅니다
##        --late=0.4 그만큼 늦게 알아차림   --skip 시간이 남으면 바위를 지나쳐 달림   --rush 숨을 보지 않고 달리기만 함   --alone 토비를 부르지 않음   --melt 눈이 반쯤 쌓이면 W
##   … --gale --part=story                  말까지 그대로 두고, 길목의 앞에서 시작해 언덕 밑의 이야기(warm)를 마치고 조작이 돌아올 때까지 이어 합니다. 대화 창의 말은 --read=0.6 초 뒤에 넘깁니다. 위의 --late, --skip 들을 함께 쓸 수 있습니다
##   … --gale --part=dawn                   눈보라가 그친 이튿날 새벽, 조작이 돌아오는 세 때(혼자 일어난 뒤, 불빛을 본 뒤, 둘을 깨운 뒤)마다 가만히 서 있으면 귀띔이 나오는지, 온 길(불빛을 본 뒤에는 고갯마루의 동쪽 끝도)로 가려 하면 까닭을 말하며 막는지, 자는 둘과 꿀단지를 밟고 지나가지 못하는지 봅니다
##        --tries=5 여러 번 해 보고 걸린 시간과 맞은 날숨을 잼   --shots=<폴더> --every=0.5 사진(--rolls 는 눈사람이 되어 구르는 동안만)   --tell 맞을 때마다 자리를 적음

const START := Vector2(6290, 5330)      # 두 돌기둥 사이
const AFORE := Vector2(5980, 5440)      # 그 앞의 길
const MORNS := {"dawn": "glimmer", "glimmer": "wake", "wake": "lake"}      # 그 장면의 뒤에 조작이 돌아오고, 그다음 장면까지 걸어갑니다
const TOLD := ["wall", "breath", "sneeze", "open", "warm"]      # 건너는 동안 나와야 하는 장면들. 토비를 불렀으면 slip 도 나옵니다

var world: Fight
var _shots := ""
var _every := 0.0
var _parts: Array = ["look"]
var _spots: Array[Vector2] = []
var _leg := 0
var _t := 0.0
var _next := 0.0
var _late := 0.15
var _flags := {}
var _tries := 1
var _way: Array[Vector2] = []           # 남은 길
var _stops: Array = []                  # 바위마다 [숨는 자리, 옆으로 나가는 자리]
var _to := 0                            # 다음에 숨을 바위
var _in := false                        # 그 바위의 뒤에 들어와 있는지
var _mood := ""                         # 봇이 알아차린 때와, 그것이 바뀐 지
var _seen := 0.0
var _hit := 0.0                         # 트인 데서 날숨을 맞은 시간
var _most := 0.0
var _falls := 0
var _rolled := 0
var _rolling := 0.0
var _calls := 0
var _marks := []
var _rows := []
var _read := 0.6
var _full := 0.0                        # 대화 창의 말이 다 찍힌 지
var _clock := 0.0
var _said: Array[String] = []           # 나온 말들(말풍선과 대화 창)
var _spent := {}                        # 장면마다 걸린 시간
var _push := Vector2.ZERO               # 새벽에 누르고 있는 쪽


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		elif arg.begins_with("--part="):
			_parts = Array(arg.trim_prefix("--part=").split(","))
		elif arg.begins_with("--late="):
			_late = float(arg.trim_prefix("--late="))
		elif arg.begins_with("--read="):
			_read = float(arg.trim_prefix("--read="))
		elif arg.begins_with("--tries="):
			_tries = int(arg.trim_prefix("--tries="))
		elif arg in ["--skip", "--rush", "--alone", "--melt", "--tell", "--rolls"]:
			_flags[arg.trim_prefix("--")] = true
		elif arg.begins_with("--at="):
			for pair in arg.trim_prefix("--at=").split(";"):
				_spots.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))


func think(dt: float) -> Vector2:
	return call("_" + _parts[0], dt)


## 이야기를 그대로 두고 할 때: 나온 말을 적고, 대화 창의 말을 읽고 넘기고, 장면 도중에도 사진을 찍습니다.
func _process(dt: float) -> void:
	if _parts[0] != "story" or _clock < 0.0:
		return
	_clock += dt
	var town := world.town
	for text: String in world.speech.showing() + [world.dialog.showing()]:
		if text != "" and not _said.has(text):
			_said.append(text)
			print("GALE %5.1f초 %s %s: %s" % [_clock, world.gale.beat + ("(머묾)" if world.gale.stay == world.gale.beat else ""), town.playing if town.playing != "" else "걸으며", text])
	if town.playing != "":
		_spent[town.playing] = _spent.get(town.playing, 0.0) + dt
	_full = _full + dt if world.dialog.open and world.dialog.full() and not world.dialog.passed else 0.0
	if _full > _read:
		_full = 0.0
		world.dialog.passed = true
	if _every > 0.0 and _clock >= _next:
		_next = _clock + _every
		_snap("story_%05d_%s_%s" % [int(_clock * 100.0), town.playing if town.playing != "" else "walk", world.gale.beat])
	if town.did("warm") and town.playing == "" and not world.over:
		var missed := (TOLD + (["slip"] if _calls > 0 else [])).filter(func(id: String) -> bool: return not town.did(id))
		print("GALE 장면마다 %s, 눈사람 %d번, 토비를 부른 것 %d번" % [_spent.keys().map(func(id: String) -> String: return "%s %.1f초" % [id, _spent[id]]), town.stage.tumbles - _falls, _calls])
		if world.coat.of(world.hero) > 0.5:
			missed.append("따뜻한 땅에서 몸의 눈이 녹는 것")
		_end("OK 언덕 밑까지 %.1f초" % _clock if missed.is_empty() else "FAIL 나오지 않은 것 %s" % [missed], int(not missed.is_empty()))
		_clock = -1.0
	elif _clock > 240.0:
		_end("FAIL 240초가 지나도 끝나지 않음. 자리 %s, 장면 '%s', %s" % [world.hero.position.round(), town.playing, world.gale.beat], 1)
		_clock = -1.0


func _snap(label: String) -> void:
	if _shots != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join(label + ".jpg"), 0.92)


func _end(text: String, code: int) -> Vector2:
	print("GALE " + text)
	get_tree().quit(code)
	return Vector2.ZERO


## 그 자리에 가만히 서서 한 숨을 봅니다.
func _look(dt: float) -> Vector2:
	if _leg >= _spots.size():
		return _end("OK 자리 %d곳" % _spots.size(), 0)
	if _t == 0.0:
		world.hero.position = _spots[_leg]
		world.party.gather()
		world.coat.clear()
		world.cut_to(world._hero_view())
		world.coach.hide()
		world.gale.begin("hold")
		_next = 0.0
	_t += dt
	var turn: float = Rules.GALE.hold + Rules.GALE.out + Rules.GALE.rest + Rules.GALE["in"]
	if _t >= _next:
		_next += _every if _every > 0.0 else turn / 8.0
		_snap("gale_%02d_%04d_%s" % [_leg, int(_t * 100.0), world.gale.beat])
	if _t > turn + 1.4:
		_t = 0.0
		_leg += 1
	return Vector2.ZERO


# --- 새벽 ---

func _dawn(_dt: float) -> Vector2:
	if _t == 0.0:
		_t = 1.0
		_mornings()
	return _push


func _mornings() -> void:
	var town := world.town
	var bad := []
	for id: String in MORNS:
		var now := func(rule: Dictionary) -> bool: return rule.get("after", "") == id and rule.get("until", "") == MORNS[id]
		world.passage.tale.erase("blizzard_pass")
		world.begin(1)
		town.skip([id])
		await _wait(0.5)
		var hint: String = town._rules.nudges.filter(now)[0].say[0][1]
		var heard := 0.0
		while heard < 20.0 and not world.speech.showing().has(hint):
			heard += 0.1
			await _wait(0.1)
		if heard >= 20.0 or heard < 8.0:
			bad.append("%s 뒤의 귀띔이 %.1f초에 나옴" % [id, heard])
		await _wait(5.0)
		var rule: Dictionary = town._rules.bounds.filter(now)[0]
		var ways := [[Vector2(3400, rule["in"][3] - 90.0), Vector2.DOWN]]
		if id == "glimmer":      # 나머지 두 때에는 고갯마루에 올라서면 바로 다음 장면입니다
			ways.append([Vector2(rule["in"][2] - 90.0, 1400), Vector2.RIGHT])
		for way: Array in ways:
			world.hero.position = world.settle(way[0])
			var said := false
			_push = way[1]
			for i in 15:
				await _wait(0.1)
				said = said or world.speech.showing().has(rule.say[0][1])
			_push = Vector2.ZERO
			if not said or Town.kept(rule, world.hero.position).distance_to(world.hero.position) > 1.0:
				bad.append("%s 뒤에 %s 에서 %s 쪽으로 걸어 %s 에 닿음. 말 %s" % [id, way[0], way[1], world.hero.position.round(), said])
			await _wait(4.0)
		var bed: Array = town._rules.camp.walls["jar" if id == "wake" else "nest"][0]
		world.hero.position = world.settle(Vector2(bed[0] + 2.0, bed[1] + 150.0))
		_push = Vector2.UP
		for i in 15:
			await _wait(0.1)
			var off := world.hero.position - Vector2(bed[0], bed[1])
			if Vector2(off.x, off.y / Prop.FLAT).length() < bed[2]:
				bad.append("%s 뒤에 %s 를 밟고 지나감" % [id, bed])
				break
		_push = Vector2.ZERO
		print("GALE %s 뒤: 귀띔 %.1f초, 그때 선 자리 %s" % [id, heard, world.hero.position.round()])
	_end("OK 새벽의 세 때" if bad.is_empty() else "FAIL %s" % [bad], int(not bad.is_empty()))


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, true).timeout


# --- 건너기 ---

func _begin(told := false) -> void:
	var gale := world.gale
	world.hero.position = AFORE if told else START
	if not told:      # 건너는 것만 봅니다
		world.town.skip(["slip_more"])
		world.town._rules.scenes = world.town._rules.scenes.filter(func(row: Dictionary) -> bool: return row.id != "warm")
	world.hero.douse()
	world.hero.warm(1.0)
	world.party.gather()
	world.coat.clear()
	world.town.stage.enter()
	world.cut_to(world._hero_view())
	if not told:
		gale.begin("hold")
	_stops.clear()
	var rocks := gale.rocks().filter(func(rock: Prop) -> bool: return Rules.span(rock.position - gale.source) > 2000.0)
	rocks.sort_custom(func(a: Prop, b: Prop) -> bool: return Rules.span(a.position - gale.source) > Rules.span(b.position - gale.source))
	for rock: Prop in rocks:
		var way := Rules.ground(rock.position - gale.source).normalized()
		_stops.append([rock.position + Rules.screen(way * (rock.radius + 70.0)), rock.position + Rules.screen(Vector2(-way.y, way.x) * (rock.radius + 80.0))])
	_to = 0
	_in = false
	_way.assign([Vector2(6290, 5200)] if told else [])
	if _flags.has("rush"):
		_way.append_array(_sides())
	else:
		_way.append(_stops[0][0])
	_mood = ""
	_hit = 0.0
	_most = 0.0
	_calls = 0
	_marks = []
	_falls = world.town.stage.tumbles
	_rolled = 0
	_rolling = 0.0


## 말까지 그대로 두고 건넙니다.
func _story(dt: float) -> Vector2:
	if _t == 0.0:
		_begin(true)
		_t = dt
	return _cross(dt)


func _cross(dt: float) -> Vector2:
	if _t == 0.0:
		_begin()
	_t += dt
	var gale := world.gale
	var hero := world.hero
	var rolls: int = world.town.stage.tumbles - _falls
	if rolls != _rolled:
		_rolled = rolls
		_rolling = 3.2
		print("GALE 눈사람 %d번째 %.1f초 %s" % [rolls, _t, hero.position.round()])
	_rolling -= dt
	if _every > 0.0 and _parts[0] == "cross" and _t >= _next and (_rolling > 0.0 or not _flags.has("rolls")):
		_next = _t + _every
		_snap("cross_%05d_%s" % [int(_t * 100.0), gale.beat])
	if gale.power > 0.5 and gale.reach(hero.position) > 0.5 and gale.shelter(hero.position) < 0.5:
		_hit += dt
		if _flags.has("tell") and int(_hit * 5.0) != int((_hit - dt) * 5.0):
			var toby := world.party.mate_of("priest")
			print("맞음 %.1f초 %s 주인공 %s 토비 %s %s %s 막힘 %.2f" % [_t, gale.beat, hero.position.round(), toby.position.round(), toby.mode, world.party.braced(), gale.shelter(hero.position)])
	_most = maxf(_most, world.coat.of(hero))
	if gale.reach(hero.position) < 0.05 and Rules.span(hero.position - gale.source) < 800.0:
		if _parts[0] == "story":
			return Vector2.ZERO
		_rows.append([_t, _hit, _most, world.town.stage.tumbles - _falls, _calls])
		print("GALE 건넘 %.1f초, 맞은 날숨 %.1f초, 가장 쌓인 눈 %.2f, 눈사람 %d번, 토비를 부른 것 %d번  %s" % [_t, _hit, _most, world.town.stage.tumbles - _falls, _calls, " ".join(_marks)])
		_t = 0.0
		_next = 0.0
		_leg += 1
		if _leg < _tries:
			return Vector2.ZERO
		var mean := func(k: int) -> float: return _rows.reduce(func(sum: float, row: Array) -> float: return sum + row[k], 0.0) / _rows.size()
		return _end("OK %d번 건넘. 평균 %.1f초, 맞은 날숨 %.1f초, 눈사람 %.1f번" % [_rows.size(), mean.call(0), mean.call(1), mean.call(3)], 0)
	if _t > 150.0:
		return _end("FAIL 150초가 지나도 건너지 못함. 자리 %s" % hero.position, 1)
	if gale.beat != _mood:      # 바뀐 것을 조금 늦게 알아차립니다
		_seen += dt
		if _seen >= _late:
			_mood = gale.beat
			_seen = 0.0
	else:
		_seen = 0.0
	if hero.staged != "":
		_way.clear()
		return Vector2.ZERO
	if _flags.has("melt") and world.coat.of(hero) >= 0.5:
		hero.press("skill_1")
	return _step_on()


func _step_on() -> Vector2:
	var gale := world.gale
	var hero := world.hero
	if _flags.has("rush"):      # 바위의 옆으로 난 길을 쉬지 않고 달립니다
		if _way.is_empty():
			_way = _sides()
		return _go()
	if _to < _stops.size() and not _in:
		if hero.position.distance_to(_stops[_to][0]) < 30.0:
			_in = true
			_marks.append("%d:%.1f" % [_to + 1, _t])
			return Vector2.ZERO
		if _way.is_empty():      # 눈사람이 되어 굴러 내려왔습니다
			_way.assign([_stops[_to][0]])
		return _go()
	if _in:      # 바위 뒤에서 기다립니다. 들숨이 한창이면 다음 것을 기다립니다
		if _mood in ["hold", "out"] or (_mood == "in" and gale._sec > (1.6 if _flags.has("skip") else 0.8)) or (gale.stay == "in" and not _flags.has("skip")):      # 첫 들숨에는 하는 말을 다 듣습니다
			return Vector2.ZERO
		_in = false
		_to += 1
		_way.assign([_stops[_to - 1][1], _stops[_to][0] if _to < _stops.size() else gale.source])
		return _go()
	if gale.hidden(hero.position) and hero.position.distance_to(_stops[-1][0]) < 60.0 and _mood in ["hold", "out"]:      # 굴러서 마지막 바위로 돌아왔습니다
		return Vector2.ZERO
	if _mood in ["hold", "out"] and not _flags.has("alone"):      # 바위가 없는 비탈에서는 짐 뒤에 섭니다
		if world.party.calls_pack and world.party.pack_full() >= 1.0:
			world.town.stage.key("skill_2")
			_calls += int(world.party.pack_full() < 1.0)
		return Vector2.ZERO
	if _way.is_empty():
		_way.assign([_stops[-1][1], gale.source] if gale.hidden(hero.position) else [gale.source])
	return _go()


## 남은 바위들의 옆을 지나 언덕까지 가는 길.
func _sides() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var far := Rules.span(world.hero.position - world.gale.source)
	for stop: Array in _stops:
		if Rules.span((stop[1] as Vector2) - world.gale.source) < far - 40.0:
			out.append(stop[1])
	out.append(world.gale.source)
	return out


func _go() -> Vector2:
	while _way.size() > 1 and world.hero.position.distance_to(_way[0]) < 40.0:
		_way.pop_front()
	return (_way[0] - world.hero.position).normalized()
