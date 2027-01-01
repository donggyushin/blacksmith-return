class_name Rehearsal
extends RefCounted
## 그림을 처음 쓰는 순간에 화면이 멈칫하지 않게, 쓰기 조금 전에 미리 준비해 둡니다. 준비하는 것은 둘이고, 둘 다 저절로 됩니다.
##
## 1. 시트와 곡, 장부의 장(town.gd 에 하나씩 딸림). 큰 시트를 처음 쓰는 순간에 읽으면 그 한 장이 40~90ms 걸립니다. 무엇이 나올지 이야기의 표에서 스스로 찾아, 지금 나오는 장면, 지금 시작할 수 있는 장면과 이야기, 그것이 끝나면 시작할 것의 차례로 뒤에서 읽습니다. 표만 적은 맵은 고칠 것이 없습니다.
##    표에 적히지 않고 stage 의 스크립트가 직접 시키는 몸짓만 그 스크립트에 SHEETS 로 적습니다. 일(act)의 이름마다, 그 일에서 처음 쓰는 것을 쓰는 차례로 적습니다. "ledger:장" 은 장부의 그 장이고, 시트가 아닌 그림과 곡은 "res://" 부터 적습니다.
##      const SHEETS := {"hang": ["smith/look", "smith/hang"], "upstairs": ["res://assets/map/inn_night.webp"]}
##    쓰지 않는 일에 적으면 안 됩니다. 그 일이 지나가면 쓰이지 않은 것으로 보고 놓아 버려, 정작 쓰는 순간에 다시 읽습니다(싸움이 미리 읽어 둔 것까지 놓습니다).
##    빠뜨린 것이 있어도 예전처럼 쓰는 순간에 읽을 뿐입니다. 무엇을 빠뜨렸는지는 tests/measure_hitch.sh 가 알려 줍니다.
##
## 2. 셰이더(coat. 맵이 열릴 때 fight.gd 가 부름). 셰이더는 화면에 처음 그려지는 순간에 만들어지고, 그 한 장이 15~80ms 길어집니다. 맵이 열리는 어둠 속에서, 그 맵에 놓인 노드들의 재질을 한 번씩 보이지 않게 그려 만들어 둡니다.
##    그러니 재질을 입힌 노드는 쓸 때 만들지 말고, setup 에서 만들어 감춰 둡니다. 재질을 나중에 입히는 것은 coat 보다 먼저 한 번 입힙니다(안개 속의 물건. mist.gd 의 dress).

const ROOM := 64.0      # 읽어 두고 아직 쓰지 않은 시트가 이만큼(MB) 쌓이면 더 읽지 않습니다. 먼저 쓰일 것이 아직 없으면, 가장 나중에 쓰일 것을 놓고 읽습니다
const STEPS := 3        # 몇 장면 앞까지 볼지
const UNDER := -100     # 셰이더를 만들려고 그려 보는 겹. 맵의 그림이 모두 이 위를 덮습니다
const SHOTS := 3        # 그만큼 그려 보고 치웁니다. 로딩 화면은 새 맵이 네 장 그려진 뒤에 걷힙니다(ui/loading.gd)

static var _made := {}      # 만들어 둔 셰이더. 아무도 쓰지 않으면 엔진이 버리므로 들고 있습니다

var town: Town
var _stale := false
var _order: Array[String] = []     # 앞으로 나올 것 모두. 쓰일 차례
var _list: Array[String] = []      # 그 가운데 아직 읽지 않은 것
var _doing := ""                   # 지금 읽는 것
var _mine: Array[String] = []      # 읽어 두고 아직 쓰지 않은 시트
var _files := {}                   # 시트가 아닌 그림과 곡. 맵을 떠날 때까지 들고 있습니다


## 이야기가 나아갔습니다(맵에 들어섬, 장면이 시작하거나 끝남). 앞으로 나올 것을 다시 찾습니다.
func again() -> void:
	_stale = true


func step() -> void:
	if _stale:
		_stale = false
		_plan()
	while _doing == "" and not _list.is_empty():
		if _sheet(_list[0]) and not Figure.ready(_who(_list[0]), _motion(_list[0])) and not _make_room(_list[0]):
			return
		_doing = _list.pop_front()
		if not _fetched(_doing):
			return
		_done()
	if _doing != "" and _fetched(_doing):
		_done()


## 맵을 떠납니다. 쓰지 않은 것을 놓아 줍니다.
func leave() -> void:
	if _doing != "" and _sheet(_doing):
		_mine.append(_doing)
	for one in _mine:
		Figure.drop(_who(one), _motion(one))
	_mine.clear()
	_files.clear()
	_order.clear()
	_list.clear()
	_doing = ""


func _plan() -> void:
	var worn := {"hero": town.world.hero.figure.who}
	for id: String in town.folk:
		worn[id] = town.folk[id].figure.who
	_order = coming(town._rules, town.did, worn, town.playing)
	var world := town.world
	var tune: Array = world._data.fights[world.fight].get("music", []) if world.fight < world._data.fights.size() else []
	if not tune.is_empty():      # 다음 싸움의 곡. 시트는 자리가 차면 기다리므로 그보다 먼저 읽습니다
		_order.push_front(Sound.MUSIC % tune[0])
	_list = _order.duplicate()
	for one: String in _mine.filter(func(was: String) -> bool: return was not in _order):      # 나오지 않고 지나갔습니다
		Figure.drop(_who(one), _motion(one))
		_mine.erase(one)
	for one: String in _list.filter(_sheet):      # 맵이 막 열렸으면 로딩 화면이 읽어 둔 것이 아직 남아 있습니다
		if _waiting() >= ROOM:
			break
		Figure.keep(_who(one), _motion(one))
		if one not in _mine:
			_mine.append(one)


## 다 됐으면 true. 그때까지 매 프레임 부릅니다.
func _fetched(one: String) -> bool:
	if one.begins_with("ledger:"):
		return town.ledger.rehearse(one.trim_prefix("ledger:"))
	if _sheet(one):
		return Figure.warm(_who(one), _motion(one))
	if not _files.has(one) and ResourceLoader.exists(one):
		match ResourceLoader.load_threaded_get_status(one):
			ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				ResourceLoader.load_threaded_request(one)
				return false
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
		_files[one] = ResourceLoader.load_threaded_get(one)
	return true


## next 를 읽을 자리가 있으면 true. 없으면 next 보다 나중에 쓰일 것을 놓아 자리를 냅니다.
func _make_room(next: String) -> bool:
	while _waiting() >= ROOM:
		var last: String = _mine.reduce(func(a: String, b: String) -> String: return a if _order.find(a) > _order.find(b) else b)
		if _order.find(last) <= _order.find(next):
			return false
		Figure.drop(_who(last), _motion(last))
		_list.append(last)
		_list.sort_custom(func(a: String, b: String) -> bool: return _order.find(a) < _order.find(b))
	return true


func _done() -> void:
	if _doing not in _order:      # 읽는 사이에 이야기가 바뀌어 쓰지 않게 되었습니다
		Figure.drop(_who(_doing), _motion(_doing))
	elif _sheet(_doing) and _doing not in _mine:
		_mine.append(_doing)
	_doing = ""


## 읽어 두고 아직 쓰지 않은 시트의 크기(MB).
func _waiting() -> float:
	_mine = _mine.filter(func(one: String) -> bool: return Figure.waiting(_who(one), _motion(one)) > 0.0)
	return _mine.reduce(func(sum: float, one: String) -> float: return sum + Figure.waiting(_who(one), _motion(one)), 0.0)


static func _sheet(one: String) -> bool:
	return not one.contains(":")


static func _who(one: String) -> String:
	return one.get_slice("/", 0)


static func _motion(one: String) -> String:
	return one.get_slice("/", 1)


# --- 표에서 찾기 ---

## 앞으로 나올 것을 쓰일 차례로 찾습니다. did 는 그 이야기가 끝났는지, worn 은 사람마다 지금 입은 시트, playing 은 나오고 있는 장면입니다.
static func coming(rules: Dictionary, did: Callable, worn: Dictionary, playing: String) -> Array[String]:
	var out := {}       # 같은 것은 한 번만, 먼저 쓰이는 자리에
	var past := {}      # 여기까지 오면 끝나 있을 것들
	var stage: Dictionary = load("res://scripts/world/%s.gd" % rules.stage).get_script_constant_map() if rules.has("stage") else {}
	var acts: Dictionary = stage.get("SHEETS", {})
	var bouts: Dictionary = stage.get("BOUTS", {})      # 장면 사이에 끼는 놀이(눈싸움 판). 표에는 없지만, 이것이 끝나면 이어질 장면까지 내다봅니다
	var met := func(ids: Variant) -> bool:
		return ([ids] if ids is String else ids).all(func(id: String) -> bool: return past.has(id) or did.call(id))
	var holds := func(row: Dictionary) -> bool:
		return met.call(row.get("after", [])) and not (row.has("until") and met.call(row.until))
	var tales: Array = rules.get("scenes", []) + rules.get("folk", []).filter(func(row: Dictionary) -> bool: return row.has("talk")) + bouts.keys().map(func(id: String) -> Dictionary: return {"id": id, "after": bouts[id]})
	_add(worn.hero, "run", out)      # 장면이 끝나면 언제든 걸어 나갑니다
	var stood := _stand(rules, holds, {}, worn, out)
	for i in STEPS:
		var next := tales.filter(func(row: Dictionary) -> bool: return not past.has(row.id) and not did.call(row.id) and (row.id == playing or holds.call(row)))
		next = next.filter(func(row: Dictionary) -> bool: return row.id == playing) + next.filter(func(row: Dictionary) -> bool: return row.id != playing)
		for row: Dictionary in next:
			for line: Variant in row.get("talk", []):
				_happen(line if line is Dictionary else line[2] if line.size() > 2 else "", worn, acts, out)
		for row: Dictionary in next:
			past[row.id] = true
		stood = _stand(rules, holds, stood, worn, out)
	var list: Array[String] = []
	list.assign(out.keys())
	return list


## 그때 서 있을 사람들. 앞 장면(before)과 자리가 달라졌으면 보는 앞에서 걸어갑니다.
static func _stand(rules: Dictionary, holds: Callable, before: Dictionary, worn: Dictionary, out: Dictionary) -> Dictionary:
	var now := {}
	for row: Dictionary in rules.get("folk", []):
		if holds.call(row):
			now[row.id] = row
	for id: String in now:
		var row: Dictionary = now[id]
		if before.has(id) and is_same(before[id], row):
			continue
		worn[id] = row.get("who", id)
		if row.has("follow"):
			_add(worn[id], "run", out)
		elif row.has("stroll") or (before.has(id) and before[id].get("at") != row.get("at")):
			_walk(worn[id], out)
		if row.has("motion"):
			_add(worn[id], row.motion, out)
	return now


## 대사 한 줄에 딸린 일(town.gd 의 happen)이 쓰는 것.
static func _happen(what: Variant, worn: Dictionary, acts: Dictionary, out: Dictionary) -> void:
	if what is String:
		for one: String in acts.get(what, []):
			out[one] = true
		return
	if what.get("bare", false):
		worn.hero = "hero_bare"
		_add(worn.hero, "idle", out)
	for id: String in what.get("dress", {}):
		worn[id] = what.dress[id]
		_add(worn[id], "idle", out)
	for id: String in what.get("go", {}):
		var to: Array = what.go[id]
		if id == "hero" or (to.size() > 4 and to[4] >= Traveler.SLOW):
			_add(worn.get(id, id), "run", out)
		else:
			_walk(worn.get(id, id), out)
	for id: String in what.get("motion", {}):
		if what.motion[id] != "":
			_add(worn.get(id, id), what.motion[id].trim_prefix("-"), out)
	for id: String in what.get("leap", []):
		_walk(worn.get(id, id), out)
	if what.has("do"):
		_happen(what["do"], worn, acts, out)
	if what.get("read", "") != "":
		out["ledger:" + what.read] = true
	if what.get("music") is Array:
		out[Sound.MUSIC % what.music[0]] = true
	for word: String in what.get("words", {}):
		_happen(what.words[word], worn, acts, out)


## 천천히 걷는 사람은 달리는 그림과 걷는 그림을 둘 다 찾아봅니다(traveler.gd 의 _gait).
static func _walk(who: String, out: Dictionary) -> void:
	_add(who, "run", out)
	_add(who, "walk", out)


## 맨손 주인공에게 없는 동작은 칼 든 주인공의 것으로 그립니다(figure.gd 의 spare).
static func _add(who: String, motion: String, out: Dictionary) -> void:
	for one: String in [who, "hero"] if who.begins_with("hero_") else [who]:
		if ResourceLoader.exists(Figure.DIR % [one, motion]):
			out["%s/%s" % [one, motion]] = true
			return


# --- 셰이더 ---

## world 에 놓인 재질마다 한 번씩 보이지 않게 그려 봅니다. 한 번 만든 것은 게임이 끝날 때까지 남으므로, 다음 맵에서는 새 재질만 그립니다.
## 셰이더 하나도 불빛(PointLight2D)이 닿는 것과 닿지 않는 것, 네모와 선과 다각형과 알갱이가 저마다 따로 만들어집니다. 그래서 낮에 연 맵에서 모닥불을 처음 켜면 땅과 풀과 사람의 것을 한꺼번에 새로 만드느라 80ms 가 걸렸습니다.
static func coat(world: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var found := {"/rect": null, "/line": null, "/shape": null}
	# 그때그때 만드는 것이라 맵에 놓여 있지 않습니다: 터지는 불(Ending.burst), 잔상(Figure.ghost), 북쪽 하늘이 처음 열릴 때 구름 그림자에 입히는 것(Breeze.aloft)
	for shader: Shader in [Flame.WALL, Ending.RING, Ending.GLOW, Figure.plain().shader, Breeze.ON_GROUND]:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		found["%d/rect" % shader.get_instance_id()] = mat
	_gather(world, found)
	var under := CanvasLayer.new()
	under.layer = UNDER
	var lamp := Flame.light(192.0, 0.0, Color.WHITE)      # 세기가 0 이라 아무것도 밝히지 않습니다
	lamp.position = Vector2(48, 48)
	lamp.range_layer_min = UNDER
	lamp.range_layer_max = UNDER
	under.add_child(lamp)
	for id: String in found:
		if not _made.has(id):
			_made[id] = _core(found[id])
			for x: float in [48.0, 384.0]:      # 불빛이 닿는 자리와 닿지 않는 자리
				under.add_child(_dab(found[id], id.get_slice("/", 1), Vector2(x, 48)))
	world.add_child(under)
	var tree := world.get_tree()
	for i in SHOTS:
		await tree.process_frame
	if is_instance_valid(under):
		under.queue_free()


## node 아래의 재질을 모두 찾아 "셰이더의 이름/그리는 꼴" 마다 하나씩 out 에 적습니다.
static func _gather(node: Node, out: Dictionary) -> void:
	if node is CanvasItem and (node.material or node is CPUParticles2D):
		var mat: Material = node.material
		var core := _core(mat)
		var id := "" if core == null else str(core.get_instance_id()) if core is Shader else "%d-%d" % [mat.blend_mode, mat.light_mode]
		for shape: String in _shapes(node, mat):
			out[id + "/" + shape] = mat
	for child in node.get_children():
		_gather(child, out)


## node 가 그리는 꼴. 그림(Sprite2D)은 네모뿐이고, 스스로 그리는 노드는 셰이더를 입혀도 다각형을 그립니다(안개의 그물, 안개 속 물건의 발밑 그림자).
static func _shapes(node: Node, mat: Material) -> Array:
	if node is CPUParticles2D:
		return ["grain"]
	if node is Sprite2D:
		return ["rect"]
	if mat is CanvasItemMaterial:
		return ["rect", "line", "shape"]
	return ["rect"] if node is Control else ["rect", "shape"]


## 재질에서 들고 있을 것. 셰이더를 입힌 재질은 맵의 그림을 물고 있을 수 있어 셰이더만 남깁니다.
static func _core(mat: Material) -> Resource:
	return mat.shader if mat is ShaderMaterial else mat


static func _dab(mat: Material, shape: String, at: Vector2) -> Node2D:
	var out: Node2D = CPUParticles2D.new() if shape == "grain" else Node2D.new()
	out.position = at
	out.material = mat
	out.self_modulate = Color(0, 0, 0, 0)
	if out is CPUParticles2D:
		out.amount = 1
		out.preprocess = 0.1
	else:
		out.draw.connect(_stroke.bind(out, shape))
	return out


static func _stroke(on: Node2D, shape: String) -> void:
	match shape:
		"rect":
			on.draw_rect(Rect2(0, 0, 8, 8), Color.WHITE)
		"line":
			on.draw_line(Vector2.ZERO, Vector2(8, 8), Color.WHITE, 2.0)
		"shape":
			on.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(8, 0), Vector2(8, 8)]), Color.WHITE)
