extends Node
## 하늘 나룻배의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=ferry --ferry [--shots=폴더]
## 1. 모든 태우는 방법을 게임의 판정(Ferry.danger, refuses)으로 훑습니다: 슬라임 없이는 끝까지 갈 수 없고, 있으면(언제 잡아 왔든) 되는 차례가 하나뿐인지.
## 2. 사람처럼 방향키와 Q, H 만 눌러, 엘프와 성직자를 만나고 오크들과 손을 잡은 뒤(parley.gd) 끝까지 풉니다. 잘못 태우는 네 가지(이쪽 1:4, 이쪽 2:3, 배 1:2, 저쪽 2:4)를 먼저 해 보고, 되는 차례로 두 번 건넌 뒤,
##    둘뿐이라 뜨지 않는 배를 보고, 이전 맵으로 되돌아가 슬라임을 잡아 와 마지막 배로 건넙니다. 맵을 넘어갈 때마다 다시 만들어지므로 어디까지 했는지는 _leg 가 기억합니다.
## 끝까지 가면 FERRY OK(누른 횟수와 걸린 시간), 어긋나면 FERRY FAIL.
##   --only=solve   잘못 태우는 것 없이 되는 차례로만.
##   --only=early   첫 배가 뜨기도 전에 슬라임부터 잡아 와서 풀기. 버섯을 받아먹지 않고 기다리기만 하고, 말은 글자가 다 나오기도 전에 마구 넘깁니다.
##   --only=meet    손을 잡기까지만(--orcs 를 더하면 오크들이 나타나는 장면부터, --read=1.2 는 줄마다 그만큼 읽고 넘깁니다).
##   --only=hunt    슬라임 몰기만 되풀이해 걸리는 시간을 잽니다(--map=frontier_back --tries=30). --naive 는 돌아가서 몰 줄 모르고 곧장 쫓아가기만 하는 사람입니다.
##   --only=swat    처음 지나는 길의 꽃밭에서 순한 슬라임을 칼, 대검, 불타는 대검으로 베어 봅니다(--map=frontier). 베이지 않고 튕겨 달아나기만 하는지.
##   --every=0.5    촘촘히 찍음(--beat=danger 를 더하면 그 마디에서만. 마디는 ferry.gd 의 beat).   --fast  배가 건너는 동안 Q 를 누르고 있음.

const STEP := 12.0         # 가려는 자리에 이만큼 가까우면 다 온 것으로 봅니다
const HUSH := 12.0         # 손을 잡기까지의 장면에서 말이 없는 시간을 모두 더하면 이보다 짧아야 합니다

# 맵이 바뀌어도 이어지는 것
static var _leg := "first"          # first 나루터에 처음 옴 → fetch 이전 맵 → again 다시 나루터
static var _count := 0
static var _pressed := 0
static var _clock := 0.0
static var _met_at := 0.0
static var _hunted := 0.0
static var _spent: Array[String] = []      # 대목마다 누른 횟수와 걸린 시간

var world: Fight
var _shots := ""
var _every := 0.0
var _beat := ""
var _only := ""
var _tries := 20
var _read := 0.0
var _naive := false
var _fast := false
var _next := 0.0
var _quiet := 0.0          # 손을 잡기까지의 장면에서 말이 없던 시간
var _heard: Array[String] = []
var _down: Array[Key] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		elif arg.begins_with("--beat="):
			_beat = arg.trim_prefix("--beat=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg.begins_with("--tries="):
			_tries = int(arg.trim_prefix("--tries="))
		elif arg.begins_with("--read="):
			_read = float(arg.trim_prefix("--read="))
		elif arg == "--naive":
			_naive = true
		elif arg == "--fast":
			_fast = true
	await _frames(1)
	world._bot = null      # 사람과 똑같이 키 입력으로 움직입니다
	if _only == "hunt":
		await _hunts()
	elif _only == "swat":
		await _swat()
	elif _leg == "fetch":
		await _fetch()
	elif _leg == "again":
		await _again()
	elif _every_way():
		await _play()


func _process(delta: float) -> void:
	_clock += delta
	if world.ferry.beat in ["meet", "orcs"] and not world.dialog.open:
		_quiet += delta
	for text: String in world.speech.showing():
		if _heard.is_empty() or _heard[-1] != text:
			_heard.append(text)
	if _every > 0.0 and _clock >= _next and _beat in ["", "treat" if world.ferry.beat == "wait" and world.ferry.parley.ate else world.ferry.beat]:
		_next = _clock + _every
		_shoot("t%06.2f" % _clock)


# --- 1. 모든 방법 ---

func _every_way() -> bool:
	var rules: Dictionary = world._data.ferry
	var sides: Dictionary = world.ferry.sides
	var everyone := sides.keys().filter(func(id: String) -> bool: return id != "slime")
	for early in [-1, 0, 1, 2]:      # 슬라임을 잡아 온 때: 끝내 안 잡음, 첫 배 앞, 둘째 배 앞, 셋째 배 앞
		var won: Array = []
		var tally: Array = []      # 배마다 [태울 수 있는 방법, 되는 방법]
		_search(everyone, [], [], rules, sides, early, won, tally)
		var ways := won.map(func(way: Array) -> String: return " → ".join(way.map(func(crew: Array) -> String: return "·".join(crew))))
		print("슬라임을 %s: 끝까지 가는 차례 %d가지 %s, 배마다 [태우는 방법, 되는 방법] %s" % ["잡지 않으면" if early < 0 else "%d번째 배 앞에 잡으면" % (early + 1), won.size(), ways, tally])
		if won.size() != (0 if early < 0 else 1):
			return _end("FAIL 되는 차례가 %d가지" % won.size())
		if early >= 0 and won[0] != [["boss", "axe", "club"], ["reed", "elf", "priest"], ["runt", "hero", "slime"]]:
			return _end("FAIL 되는 차례가 다름 %s" % [won[0]])
	return true


## near 의 사람들을 태워 보내는 모든 방법을 끝까지 따라갑니다. 슬라임은 졸개 오크의 냄비에 있으므로 늘 함께 탑니다.
func _search(near: Array, far: Array, way: Array, rules: Dictionary, sides: Dictionary, early: int, won: Array, tally: Array) -> void:
	if near.is_empty() or near == ["slime"]:
		won.append(way)
		return
	var here := near.duplicate()
	if way.size() == early:
		here.append("slime")
	for crew: Array in _choose(here, int(rules.seats)):
		if crew.has("slime") != (crew.has("runt") and here.has("slime")):
			continue
		if crew.any(func(id: String) -> bool: return id != "slime" and Ferry.refuses(id, here, rules, sides)):
			continue
		while tally.size() <= way.size():
			tally.append([0, 0])
		tally[way.size()][0] += 1
		var stay := here.filter(func(id: String) -> bool: return not crew.has(id))
		if Ferry.danger(stay, crew, far, sides) == "":
			tally[way.size()][1] += 1
			_search(stay, far + crew, way + [crew], rules, sides, early, won, tally)


func _choose(from: Array, many: int) -> Array:
	if many == 0:
		return [[]]
	var out: Array = []
	for i in from.size() - many + 1:
		for rest: Array in _choose(from.slice(i + 1), many - 1):
			out.append([from[i]] + rest)
	return out


# --- 2. 사람처럼 풀기 ---

func _play() -> void:
	if not await _meet():
		return
	if _only == "meet":
		_end("OK")
	elif _only == "early":
		await _leave()
	elif (_only == "solve" or await _stumble()) and await _cross(["boss", "axe", "club"]) and await _second():
		await _leave()


## 선착장으로 걸어가 엘프와 성직자를 만나고, 기다리다가, 오크 넷과 손을 잡기까지. 끝나면 모두 퍼즐이 시작되는 자리에 서 있어야 합니다.
func _meet() -> bool:
	var ferry := world.ferry
	var rules: Dictionary = world._data.ferry
	var hasty := _only == "early"
	await _frames(3)      # 이어하는 판은 첫 장에 자리를 잡습니다
	if not ferry.parley.came and not await _company(hasty):
		return false
	if not await _wait_for("발소리가 들린다", func() -> bool: return ferry.beat == "orcs", 8.0) or not await _listen("orcs", rules.clash.talk, hasty):
		return false
	print("손을 잡기까지 말이 없던 시간 %.1f초" % _quiet)
	if _quiet > HUSH:
		return _end("FAIL 말이 없는 연출이 %.1f초" % _quiet)
	# 여기서부터는 예전의 퍼즐 그대로입니다
	if not await _wait_for("모두 제자리에 선다", func() -> bool: return ferry.folk.values().all(func(one: Traveler) -> bool: return one.id == "runt" or (one.idle() and one.position.distance_to(one.home) < 2.0)), 4.0):
		return false
	if world.over or ferry.beat != "load" or ferry.near().size() != 8 or not ferry.folk.runt.following or ferry.folk.runt.held != "" \
		or world.hero.position.distance_to(Fight._point(rules.clash.start)) > 12.0 or world.hero.staged != "" or ferry.parley._chalk.region_rect.size != ferry.parley._chalk.texture.get_size() \
		or ferry.folk.values().any(func(one: Traveler) -> bool: return not one.visible or one.motion != "" or not one.held_still.is_empty() or one.z_index != 0 or one.scared or one.rage > 0.0):
		return _end("FAIL 퍼즐이 시작되는 모습이 다름 %s %s" % [ferry.beat, world.hero.position])
	await _frames(50)
	if Sound.music_id != world._data.music[0] or world.sky.color != world.dusk or not world.hud.visible or world.ending.zoom != 1.0:
		return _end("FAIL 장면이 끝났는데 곡, 빛, 화면이 돌아오지 않음 %s %s" % [Sound.music_id, world.sky.color])
	_shoot("ready")
	_pressed = 0
	_met_at = _clock
	return true


## 엘프와 성직자를 만나 발소리가 들릴 때까지 기다립니다.
func _company(hasty: bool) -> bool:
	var ferry := world.ferry
	var rules: Dictionary = world._data.ferry
	if ferry.beat != "arrive":
		return _end("FAIL 처음 마디가 %s" % ferry.beat)
	_shoot("arrive")
	if not await _turned_back() or not await _go_to(Fight._point(rules.meet.stand), func() -> bool: return ferry.beat != "arrive"):      # 만나기 전에는 들어온 문으로 되돌아가지 못합니다
		return false
	if ["boss", "axe", "club", "runt"].any(func(id: String) -> bool: return ferry.folk[id].visible) or ferry.parley._chalk.visible:
		return _end("FAIL 둘이 기다리고 있을 때인데 오크나 금이 보임")
	if not await _listen("meet", rules.meet.talk, hasty):
		return false
	return await _linger() if hasty else await _taste()


## 장면(beat)의 말을 끝까지 넘기며 들어, 대본(talk)과 같은지 봅니다. hasty 는 글자가 다 나오기도 전에 마구 누르는 사람입니다.
func _listen(beat: String, talk: Array, hasty: bool) -> bool:
	var lines: Array = []
	while world.ferry.beat == beat:
		await _frames(1)
		var text := world.dialog.showing()
		if text == "":
			continue
		if lines.is_empty() or lines[-1] != text:
			lines.append(text)
		if not world.dialog.passed and (hasty or world.dialog.full()):
			if world.dialog.full():
				await _frames(int(_read * 60.0))
				_shoot(beat)
			await _tap(KEY_Q, false)
	return true if lines == talk.map(func(line: Array) -> String: return line[1]) else _end("FAIL %s 의 대화가 다름 %s" % [beat, lines])


## 들어온 문으로 되돌아가려 하면 리드가 막아섭니다.
func _turned_back() -> bool:
	var rules: Dictionary = world._data.ferry
	_heard.clear()
	await _go_to(Vector2(rules.door[0], rules.door[1]), func() -> bool: return world.speech.showing().has(rules.say.early[1]))
	return _end("FAIL 손을 잡기 전에 되돌아감") if world.passage.busy or not _heard.has(rules.say.early[1]) else true


## 기다리는 동안 문까지 가 보고, 돌아와 구운 버섯을 받아먹습니다. 멀리 있는 동안에는 오크들이 오지 않습니다.
func _taste() -> bool:
	var ferry := world.ferry
	var rules: Dictionary = world._data.ferry
	if world.over or ferry.beat != "wait":
		return _end("FAIL 만난 뒤의 마디가 %s" % ferry.beat)
	if not await _turned_back():
		return false
	await _frames(int(rules.wait.sec * 60.0))
	if ferry.beat != "wait" or ferry.parley.came:
		return _end("FAIL 멀리 있는데 오크들이 옴")
	world.hero.hp -= 30.0
	var hp := world.hero.hp
	ferry.parley._t = 0.0
	if not await _go_to(Fight._point(rules.meet.elf) + Vector2(-66, 44), func() -> bool: return ferry.target.get("do", "") == "eat" and world.hero.position.x < rules.meet.elf[0] - 40.0):
		return false
	await _frames(10)
	_shoot("offer")
	await _tap(KEY_Q)
	for line: Array in rules.wait.treat:
		if not await _hears(line[1]):
			return false
		await _frames(12)
		_shoot("treat")
	if world.hero.hp != hp + rules.wait.heal or not ferry.parley.ate:
		return _end("FAIL 버섯을 먹었는데 체력이 %.0f → %.0f" % [hp, world.hero.hp])
	return true


## 아무것도 하지 않고 기다립니다.
func _linger() -> bool:
	for line: Array in world._data.ferry.wait.chat:
		if not await _hears(line[2]):
			return false
	return true


## 처음 푸는 사람이 해 볼 만한 것을 모두 해 봅니다: 먼저 타 보고, 비석을 읽고, 빈 배의 사슬을 풀고, 힌트를 듣고, 잘못 태우고, 태웠던 사람을 내립니다.
func _stumble() -> bool:
	var ferry := world.ferry
	var say: Dictionary = world._data.ferry.say
	# 아직 아무도 없는 배에 주인공이 먼저 타려 하면
	await _stand_by_edge()
	await _tap(KEY_Q)
	if not await _hears(say.steer[1]):
		return false
	_shoot("steer")
	# 비석을 읽고, 빈 배의 사슬을 풀려고 해 봅니다
	for row: Array in [[Fight._point(world._data.ferry.stele) + Vector2(0, 26), "sign", say.sign[1]], [ferry._post.position, "early", say.empty[1]]]:
		if not await _go_to(row[0], func() -> bool: return ferry.target.get("do", "") == row[1]):
			return false
		_shoot(row[1])
		await _tap(KEY_Q)
		if not await _hears(row[2]):
			return false
	if not await _asks([0, "steps", 0], "hint"):
		return false
	for wrong: Array in [[["reed", "elf", "priest"], "near", [1, 4], 0], [["reed", "elf", "boss"], "near", [2, 3], 1], [["elf", "boss", "axe"], "boat", [1, 2], 2]]:
		if not await _fail_with(wrong[0], wrong[1], wrong[2]):
			return false
		if not await _asks([0, "why", wrong[3]], "hint_why"):      # 방금 밀린 까닭에 맞춘 힌트가 먼저 나옵니다
			return false
	if not await _asks([0, "steps", 1], ""):
		return false
	# 곁에 선 자리의 사람이 내립니다. 뛰어오르는 사람을 도로 내리게 해도 물가로 돌아옵니다
	if not await _call("reed") or not await _call("elf") or not await _wait_for("둘 다 앉는다", func() -> bool: return ferry.folk.reed.aboard and ferry.folk.elf.aboard, 5.0):
		return false
	await _go_to(ferry._ledge(1))
	if ferry.target != {"do": "off", "who": "elf"}:
		return _end("FAIL 둘째 자리 곁인데 할 일이 %s" % ferry.target)
	await _tap(KEY_Q)
	await _go_to(ferry._ledge(0))
	if ferry.target != {"do": "off", "who": "reed"}:
		return _end("FAIL 첫 자리 곁인데 할 일이 %s" % ferry.target)
	await _tap(KEY_Q)
	if not await _call("elf") or not await _wait_for("엘프가 뛰어오른다", ferry.folk.elf.airborne, 5.0):
		return false
	ferry.target = {"do": "off", "who": "elf"}
	ferry.press()
	if not await _wait_for("엘프가 제자리로 돌아온다", func() -> bool: return ferry.crew().is_empty() and ferry.folk.elf.position.distance_to(ferry.folk.elf.home) < 2.0, 6.0):
		return false
	if ferry.boat.lit.any(func(on: bool) -> bool: return on):
		return _end("FAIL 다 내렸는데 등불이 켜져 있음 %s" % [ferry.boat.lit])
	return await _refused()      # 첫 배에 졸개 오크를 태우면 뛰어내려 돌아옵니다


## 오크 셋이 건너간 뒤. 둘째 배로 우리 셋을 건네 보내고, 둘뿐이라 뜨지 않는 셋째 배를 봅니다.
func _second() -> bool:
	var ferry := world.ferry
	var say: Dictionary = world._data.ferry.say
	if not await _wait_for("졸개 오크가 제가 먼저 탄다", func() -> bool: return ferry.crew() == ["runt"] and ferry.folk.runt.aboard, 7.0):
		return false
	_shoot("runt_first")
	if _only != "solve":
		if not await _fail_with(["reed", "elf"], "far", [2, 4]):
			return false
		if ferry.crew() != ["runt"] or not ferry.boat.lit[ferry.seats.find("runt")]:
			return _end("FAIL 되돌아온 뒤 졸개 오크가 앉아 있지 않음 %s %s" % [ferry.seats, ferry.boat.lit])
		if not await _asks([1, "why", 0], ""):
			return false
	await _stand_by_edge()
	await _tap(KEY_Q)
	if not ferry.crew().is_empty():
		return _end("FAIL 졸개 오크가 내리지 않음 %s" % [ferry.crew()])
	if not await _cross(["reed", "elf", "priest"]):
		return false
	# 주인공이 물가에 다가가면 졸개 오크가 먼저 타지만, 둘로는 뜨지 않습니다
	await _stand_by_edge()
	if ferry.target.get("do", "") != "ride":
		return _end("FAIL 셋째 배에 주인공이 타지 못함 %s" % ferry.target)
	await _tap(KEY_Q)
	if not await _wait_for("둘만 탄다", func() -> bool: return ferry.boat.lit.count(true) == 2, 5.0):
		return false
	await _frames(40)
	_shoot("short")
	if not await _hears(say.stuck[1]) or not await _wait_for("도로 내린다", func() -> bool: return not world.over and world.hero.visible, 8.0):
		return false
	for i in 4:      # 힌트를 끝까지 들으면 마지막 것이 되풀이됩니다. 리드는 건너편에 있으므로 화면 밖에서 외칩니다
		if not await _asks([2, "steps", mini(i, 3)], "hint_far" if i == 0 else ""):
			return false
	return await _asks([2, "steps", 3], "")


## 서쪽 문으로 되돌아갑니다. 졸개 오크가 냄비를 쳐들고 따라옵니다.
func _leave() -> void:
	var ferry := world.ferry
	if not await _go_to(Vector2(800, 1450)):
		return
	await _frames(50)
	_shoot("west")
	if not ferry.folk.runt.following or ferry.folk.runt.held != "lid" or not _heard.has(world._data.ferry.say.wait[1]):
		return _end("FAIL 졸개 오크가 냄비를 들고 따라오지 않음(%s, %s)" % [ferry.folk.runt.following, ferry.folk.runt.held])
	if ferry.near().has("reed") and not ferry.folk.reed.following:
		return _end("FAIL 이쪽에 남은 리드가 따라오지 않음")
	_leg = "fetch"
	await _go_to(Vector2(world._data.exits[0].at[0], world._data.exits[0].at[1]), func() -> bool: return world.passage.busy)
	_let_go()


## 이전 맵에서 슬라임을 몰아 잡고, 문으로 되돌아옵니다.
func _fetch() -> void:
	var herd := world.herd
	await _frames(50)
	_shoot("meadow")
	var alone: bool = world.passage.tale.ferry.far.has("reed")
	if (world.guest == null) != alone:
		return _end("FAIL 이전 맵의 리드가 있어야 할 때와 다름 %s" % world.guest)
	if herd.runt.held != "lid" or not herd.runt.following:
		return _end("FAIL 이전 맵에서 졸개 오크가 따라다니지 않음")
	await _tap(KEY_H, false)
	if not await _hears(world.herd._rules.herd.hints[1 if alone else 0][0]):
		return
	var from := _clock
	if not await _herd():
		return
	_hunted = _clock - from
	if not await _wait_for("졸개 오크가 냄비를 안고 따라온다", func() -> bool: return herd.beat == "tag" and not world.over, 5.0):
		return
	if herd.runt.held != "catch" or world.passage.tale.ferry.slime == "":
		return _end("FAIL 잡은 슬라임이 적히지 않음 %s" % world.passage.tale.ferry)
	await _frames(40)
	_shoot("hug")
	_leg = "again"
	await _go_back()


func _go_back() -> void:
	await _go_to(Vector2(world._data.exits[0].at[0], world._data.exits[0].at[1]), func() -> bool: return world.passage.busy)
	_let_go()


## 슬라임을 데리고 나루터로 돌아왔습니다. 건너던 자리 그대로입니다.
func _again() -> void:
	var ferry := world.ferry
	await _frames(40)
	_shoot("again")
	var trip: int = world.passage.tale.ferry.trip
	if ferry.beat != "load" or ferry.trip != trip or ferry.far.size() != trip * 3 or ferry.slime == "" or ferry.folk.runt.held != "catch":
		return _end("FAIL 건너던 자리로 돌아오지 않음(마디 %s, 배 %d, 저쪽 %s, 슬라임 %s)" % [ferry.beat, ferry.trip, ferry.far, ferry.slime])
	if trip == 0:      # 일찍 잡아 왔습니다. 되는 차례는 같습니다
		if not await _cross(["boss", "axe", "club"]) or not await _wait_for("졸개 오크가 냄비를 안고 두 자리를 차지한다", func() -> bool: return ferry.boat.lit.count(true) == 2, 7.0):
			return
		_shoot("two_seats")
		await _stand_by_edge()
		await _tap(KEY_Q)
		if not ferry.crew().is_empty():
			return _end("FAIL 졸개 오크와 슬라임이 함께 내리지 않음 %s" % [ferry.crew()])
		if not await _cross(["reed", "elf", "priest"]):
			return
	await _stand_by_edge()
	if not await _wait_for("졸개 오크와 슬라임이 탄다", func() -> bool: return ferry.boat.lit.count(true) == 2, 6.0):
		return
	_shoot("slime_aboard")
	await _tap(KEY_H, false)
	if not await _hears(world._data.ferry.hints[2].done):
		return
	await _tap(KEY_Q)
	if not await _wait_for("마지막 배에 셋이 찬다", ferry.full, 6.0):
		return
	await _frames(30)
	_shoot("last")
	_hurry()
	if not await _wait_for("모두 건넌다", func() -> bool: return ferry.beat == "over", 14.0):
		return
	_let_go()
	var crossed := _clock
	var seen := ""
	while ferry.beat == "over" and _clock - crossed < 70.0:
		await _frames(1)
		var now := world.speech.showing()
		if not now.is_empty() and now[0] != seen:
			seen = now[0]
			await _frames(30)
			_shoot("feast")
	if ferry.beat != "free" or world.over:
		return _end("FAIL 반전이 끝나지 않음(마디 %s)" % ferry.beat)
	for line: Array in world._data.ferry.feast.talk:
		if not _heard.has(line[1]):
			return _end("FAIL 반전에서 하지 않은 말 %s" % line[1])
	await _frames(60)
	_shoot("done")
	print("대목마다 ", " / ".join(_spent))
	print("누른 횟수 %d, 만남 뒤 다 건널 때까지 %.0f초(슬라임 몰기 %.0f초), 스튜 장면 %.0f초" % [_pressed, crossed - _met_at, _hunted, _clock - crossed - 1.0])
	await _go_east()


## 냄비에서 풀려난 슬라임은, 주인공이 바로 곁에 와서 무기를 휘둘러도 달아나지 않고 솥 앞에서 놉니다. 놀던 자리에서 가장 멀어진 거리를 돌려줍니다.
func _by_the_pot() -> float:
	var pet := world.ferry.pet
	var home := Fight._point(world._data.ferry.feast.slime)
	if not await _go_to(home + Vector2(-70, 0)):
		return INF
	_hold(KEY_Q, true)
	await _frames(2)
	_let_go()
	var far := 0.0 if pet.visible else INF
	for i in 240:
		far = maxf(far, pet.position.distance_to(home))
		await _frames(1)
	_shoot("by_the_pot")
	return far


## 끝난 뒤에는 동쪽 끝까지 걸어가 맵을 떠납니다.
func _go_east() -> void:
	var far := await _by_the_pot()
	if far > 100.0:
		_end("FAIL 풀려난 슬라임이 솥 앞에 없음(%.0f)" % far)
	elif await _go_to(Vector2(6300, 1270), func() -> bool: return world.passage.busy, 20.0) and await _over_again():
		_end("OK")


## 맨 끝의 까만 화면에서 Esc 를 눌러 이 맵을 처음부터 다시 합니다. 화면이 다시 밝아지고 걸을 수 있어야 합니다.
func _over_again() -> bool:
	_let_go()
	await _frames(70)
	_shoot("unmade")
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
	return true


## H 를 눌러 들은 말이 hints[at[0]][at[1]][at[2]] 인지.
func _asks(at: Array, shot: String) -> bool:
	var rows: Array = world._data.ferry.hints[at[0]][at[1]]
	var text: String = rows[at[2]][2] if at[1] == "why" else rows[at[2]]
	await _tap(KEY_H, false)
	if not await _hears(text):
		return false
	if shot != "":
		await _frames(12)
		_shoot(shot)
	return true


## 태워 보냈다가 where 에서 number 로 밀려 되돌아오는지.
func _fail_with(crew: Array, where: String, number: Array) -> bool:
	var ferry := world.ferry
	var from := [_pressed, _clock]
	if not await _fill(crew):
		return false
	_shoot("full_" + where)
	await _cast()
	_hurry()
	if not await _wait_for("%s 에서 밀린다" % where, func() -> bool: return not ferry.clash.is_empty(), 9.0):
		return false
	if ferry.clash.at != where or [ferry.clash.us, ferry.clash.orc] != number:
		_end("FAIL %s 을 태웠는데 %s" % [crew, ferry.clash])
		return false
	await _frames(35)
	_shoot("danger_" + where)
	if where != "boat":
		var mob := ["axe", "club"].filter(func(id: String) -> bool: return not crew.has(id)).map(func(id: String) -> Traveler: return ferry.folk[id])
		var spots: Array = world._data.ferry.charge[where].mob
		if not await _wait_for("오크들이 우리 코앞까지 달려든다", func() -> bool: return mob.all(func(one: Traveler) -> bool:
			return one.idle() and one.rage > 0.0 and spots.any(func(spot: Array) -> bool: return one.position.distance_to(Fight._point(spot)) < 8.0)), 6.0):
			return false
		_hurry()
		await _frames(10)
		_shoot("charge_" + where)
	await _frames(120)
	_shoot("scream_" + where)
	if not await _wait_for("되돌아온다", func() -> bool: return ferry.beat == "load" and ferry.folk.values().all(func(one: Traveler) -> bool: return one.following or one.idle() or one.aboard), 30.0):
		return false
	_let_go()
	await _frames(50)
	_shoot("back")
	_note("%s %d:%d 로 밀림" % [where, number[0], number[1]], from)
	for one: Traveler in ferry.folk.values():      # 달려들었던 오크들도 제자리로 돌아갔는지
		if not one.following and not one.aboard and one.position.distance_to(one.away if ferry.far.has(one.id) else one.home) > 6.0:
			_end("FAIL %s 가 제자리로 돌아가지 않음 %s" % [one.title, one.position])
			return false
	if ferry.far.size() != ferry.trip * 3 or not ferry.crew().all(func(id: String) -> bool: return id == "runt"):
		_end("FAIL 되돌아온 뒤의 자리가 다름 %s %s" % [ferry.crew(), ferry.far])
		return false
	return true


func _refused() -> bool:
	var ferry := world.ferry
	var runt: Traveler = ferry.folk.runt
	await _go_to(Vector2(1120, 1420))
	if not await _wait_for("졸개 오크가 곁에 온다", func() -> bool: return ferry.target.get("who", "") == "runt", 4.0):
		return false
	await _tap(KEY_Q)
	if not await _wait_for("졸개 오크가 배에 오른다", func() -> bool: return not runt.following and runt.position.distance_to(ferry.boat.seat(0)) < 30.0, 6.0):
		return false
	if not await _wait_for("졸개 오크가 돌아온다", func() -> bool: return runt.following and ferry.crew().is_empty(), 4.0):
		return false
	return await _hears(world._data.ferry.say.clingy[1])


## 되는 배를 태워 건네 보냅니다. 카메라는 배를 따라 건너갔다가 빈 배와 함께 돌아옵니다.
func _cross(crew: Array) -> bool:
	var ferry := world.ferry
	var from := [_pressed, _clock]
	if not await _fill(crew):
		return false
	_shoot("full")
	await _cast()
	_hurry()
	await _frames(130 if not _fast else 45)
	_shoot("sail")
	if world.view().distance_to(ferry.boat.position) > 260.0:
		_end("FAIL 카메라가 배를 따라가지 않음(카메라 %s, 배 %s)" % [world.view(), ferry.boat.position])
		return false
	if not await _wait_for("저쪽에 닿는다", func() -> bool: return ferry.far.size() == ferry.trip * 3 and ferry.far.slice(-3).all(func(id: String) -> bool: return crew.has(id)) and not ferry.far.is_empty(), 9.0):
		return false
	await _frames(100)
	_shoot("landed")
	if not await _wait_for("빈 배와 함께 돌아온다", func() -> bool: return ferry.beat == "load", 20.0):
		return false
	_let_go()
	_note("%s 건넘" % "·".join(crew), from)
	return true


func _note(what: String, from: Array) -> void:
	_spent.append("%s: %d번, %.0f초" % [what, _pressed - from[0], _clock - from[1]])


func _fill(crew: Array) -> bool:
	for id: String in crew:
		if not await _call(id):
			return false
	return await _wait_for("셋이 다 탄다", world.ferry.full, 7.0)


## 그 사람 곁으로 가서 Q 를 눌러 태웁니다.
func _call(id: String) -> bool:
	var ferry := world.ferry
	var one: Traveler = ferry.folk[id]
	if not await _wait_for("%s 이 제자리에 선다" % id, one.idle, 6.0):
		return false
	if not await _go_to(one.position, func() -> bool: return ferry.target.get("who", "") == id and one.idle()):
		return false
	if ferry.target != {"do": "board", "who": id}:
		_end("FAIL %s 곁인데 할 일이 %s" % [id, ferry.target])
		return false
	await _tap(KEY_Q)
	if not ferry.crew().has(id):
		_end("FAIL %s 이 타지 않음" % id)
		return false
	return true


func _cast() -> void:
	await _go_to(world.ferry._post.position, func() -> bool: return world.ferry.target.get("do", "") == "cast")
	await _tap(KEY_Q)


## 빨리 감아 보는 사람이면 Q 를 누르고 있습니다.
func _hurry() -> void:
	if _fast:
		_hold(KEY_Q, true)


func _stand_by_edge() -> void:
	await _go_to(_edge(), func() -> bool: return world.ferry.target.get("do", "") in ["off", "ride", "steer"])


func _edge() -> Vector2:
	return Fight._point(world._data.ferry.near_edge[0]).lerp(Fight._point(world._data.ferry.near_edge[1]), 0.7)


## 슬라임을 졸개 오크 쪽으로 몹니다: 졸개 오크의 맞은편으로 돌아가 슬라임에게 다가갑니다.
func _herd() -> bool:
	var herd := world.herd
	var left := 90.0
	while herd.beat != "catch" and left > 0.0:
		var trap := herd.runt.position if herd.beat == "wait" else herd._stand
		var hero := world.hero.position
		var pick: Critter = null      # 졸개 오크에게 가장 가까운 것을 몹니다
		for one in herd.critters:
			if one.visible and (pick == null or one.position.distance_to(trap) < pick.position.distance_to(trap)):
				pick = one
		var at := pick.position
		var behind := at + (at - trap).normalized() * 150.0
		# 맞은편으로 돌아갔으면 곧장 다가가고, 아니면 멀찍이 돌아갑니다
		if herd.beat != "wait":
			_steer_to(trap)
		elif _naive or (hero - at).normalized().dot((at - trap).normalized()) > 0.6:
			_steer_to(at)
		else:
			var side := (at - trap).orthogonal().normalized() * signf((hero - at).dot((at - trap).orthogonal()) + 0.01)
			_steer_to(world.settle(behind if hero.distance_to(behind) < 160.0 or hero.distance_to(at) > 230.0 else at + side * 260.0))
		left -= get_process_delta_time()
		await _frames(1)
	_let_go()
	if herd.beat != "catch":
		_end("FAIL 슬라임을 90초 안에 잡지 못함 %s" % [herd.critters.map(func(one: Critter) -> Vector2: return one.position.round())])
		return false
	await _frames(34)
	_shoot("caught")
	return true


## 슬라임 몰기만 되풀이해 걸리는 시간을 잽니다. 문을 막 나선 자리에서 시작합니다.
func _hunts() -> void:
	var times: Array[float] = []
	for i in _tries:
		world.passage.tale.clear()
		world.herd.reset()
		world.speech.clear()
		world.over = false
		world.hero.position = Fight._point(world._data.start)
		await _frames(2)
		var from := _clock
		if not await _herd():
			return
		times.append(_clock - from)
		await _wait_for("잡고 난 뒤", func() -> bool: return world.herd.beat == "tag", 5.0)
	times.sort()
	print("슬라임 몰기 %d번(문에서부터): 가운데 %.1f초, 가장 짧게 %.1f초, 가장 길게 %.1f초 %s" % [_tries, times[times.size() / 2], times[0], times[-1], times.map(func(t: float) -> int: return roundi(t))])
	_end("OK" if times[-1] < 60.0 else "FAIL 너무 오래 걸림")


## 길에서 슬라임 베는 법을 배운 사람이, 문 앞의 순한 슬라임도 베려고 합니다. 세 가지 무기로 네 번씩 맞힙니다.
func _swat() -> void:
	var hero := world.hero
	var herd := world.herd
	var many := herd.critters.size()
	hero.position = world.settle(Vector2(herd._meadow.position.x + 60.0, herd._meadow.get_center().y))
	hero.owned.assign(["sword", "great"])
	await _frames(20)
	for arm: String in ["sword", "great", "fire"]:
		hero.wield("sword" if arm == "sword" else "great")
		var goal := herd.knocked + 4
		var from := _clock
		while herd.knocked < goal and _clock - from < 60.0:
			if arm == "fire":
				hero.ablaze = 5.0
			var near: Critter = herd.critters[0]
			for one in herd.critters:
				if Rules.span(one.position - hero.position) < Rules.span(near.position - hero.position):
					near = one
			if Rules.span(near.position - hero.position) > 120.0:
				_steer_to(near.position if world.open_line(hero.position, near.position) else world.way_to(hero.position, near.position)[0])
				await _frames(1)
				continue
			_let_go()
			hero.facing = (near.position - hero.position).normalized()
			var before := herd.knocked
			await _tap(KEY_Q)
			await _frames(16)
			if herd.knocked > before:
				await _frames(6)
				_shoot("swat_" + arm)
			await _frames(16)
		_let_go()
		print("%s: 네 번 맞히는 데 %.1f초, 남은 슬라임 %d" % [arm, _clock - from, herd.critters.filter(func(one: Critter) -> bool: return one.visible).size()])
		if herd.knocked < goal:
			_end("FAIL %s 로 순한 슬라임을 맞히지 못함(%d번, 주인공 %s %s, 슬라임 %s)" % [arm, herd.knocked, hero.position.round(), hero.state, herd.critters.map(func(one: Critter) -> Vector2: return one.position.round())])
			return
	await _frames(120)
	for one in herd.critters:
		if not one.visible or not herd._meadow.has_point(one.position):
			_end("FAIL 순한 슬라임이 베였거나 꽃밭을 벗어남 %s" % one.position)
			return
	_end("OK 순한 슬라임 %d마리가 모두 그대로" % many if herd.critters.size() == many and not world.fighting else "FAIL 싸움이 벌어짐")


# --- 손과 눈 ---

func _go_to(at: Vector2, there := Callable(), sec := 14.0) -> bool:
	var left := sec
	var road: Array[Vector2] = world.way_to(world.hero.position, at)
	while left > 0.0:
		if (there.is_valid() and there.call()) or (not there.is_valid() and world.hero.position.distance_to(at) < STEP):
			_let_go()
			await _frames(2)
			return true
		while road.size() > 1 and world.hero.position.distance_to(road[0]) < STEP:
			road.pop_front()
		_steer_to(road[0])
		left -= get_process_delta_time()
		await _frames(1)
	_let_go()
	_end("FAIL %s 까지 가지 못함(%s)" % [at, _where()])
	return false


## 방향키 네 개만으로 at 쪽으로 걷습니다.
func _steer_to(at: Vector2) -> void:
	var way := at - world.hero.position
	var dead := 6.0
	_hold(KEY_LEFT, way.x < -dead)
	_hold(KEY_RIGHT, way.x > dead)
	_hold(KEY_UP, way.y < -dead)
	_hold(KEY_DOWN, way.y > dead)


func _hold(code: Key, on: bool) -> void:
	if on == _down.has(code):
		return
	if on:
		_down.append(code)
	else:
		_down.erase(code)
	_send(code, on)


func _let_go() -> void:
	for code: Key in _down.duplicate():
		_hold(code, false)


func _tap(code: Key, counted := true) -> void:
	_let_go()
	if counted:
		_pressed += 1
	_send(code, true)
	await _frames(3)
	_send(code, false)
	await _frames(2)


func _send(code: Key, on: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = on
	Input.parse_input_event(event)


func _hears(text: String) -> bool:
	return await _wait_for("\"%s\" 하고 말한다" % text, func() -> bool: return world.speech.showing().has(text), 4.0)


func _wait_for(what: String, done: Callable, sec: float, meanwhile := Callable()) -> bool:
	while sec > 0.0:
		if done.call():
			_let_go()
			return true
		if meanwhile.is_valid():
			await meanwhile.call()
		sec -= get_process_delta_time()
		await _frames(1)
	_let_go()
	_end("FAIL %s 를 기다렸으나 아님(%s)" % [what, _where()])
	return false


## 막힌 자리를 적을 때 쓰는, 지금의 모습.
func _where() -> String:
	var out := "주인공 %s, 마지막 말 %s" % [world.hero.position.round(), _heard.slice(-3)]
	var ferry := world.ferry
	return out if ferry.folk.is_empty() else out + ", 마디 %s, 할 일 %s, 배 %s, 등불 %s, 저쪽 %s" % [ferry.beat, ferry.target, ferry.seats, ferry.boat.lit, ferry.far]


func _frames(many: int) -> void:
	for i in many:
		await get_tree().process_frame


func _shoot(label: String) -> void:
	if _shots == "":
		return
	var index := _count
	_count += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join("%03d_%s.png" % [index, label]))


func _end(text: String) -> bool:
	print("FERRY " + text)
	get_tree().quit(0 if text.begins_with("OK") else 1)
	return false
