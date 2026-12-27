class_name Finds
extends Node
## 뒤져서 찾는 방(맵 json 의 finds. 우두머리의 방은 tools/art/lair.py 의 FINDS). 싸움이 없는 방이라 조작을 빼앗지 않고, 말도 말풍선으로 흘러갑니다.
## 찾을 것(things)마다: 다가가면(near) hint 를 말합니다. hits 가 있으면 그만큼 베어야 열리고(first 는 처음 벤 순간의 말), 없으면 다가가기만 해도 얻습니다.
## 베어야 열리는 것 곁에서 베지 않고 PUZZLED 초를 머뭇거리면 nudge 로 귀띔합니다. 다 찾으면 마지막 말 뒤에 done 이 이어집니다(제 말이 이미 나가자는 뜻인 것(leaving)이 마지막이면 겹치므로 잇지 않음).
## 얻으면 소품이 shut 에서 open 으로 바뀌고(open 이 없으면 사라짐), 물건(gains)과 금화(gold)를 챙기며 talk 를 말합니다.
## 무기와 뒤의 이야기에 쓰일 물건이라, 다 챙기기 전에는 나가지 못합니다. 나가려 하면(edge) 동행이 아직 챙기지 않은 첫째 것의 left 를 말합니다.

const WEAPONS := {"sword": "내 칼을 되찾았습니다"}
const GAP := 0.22         # 한 사람의 말이 끝나고 다음 말까지
const SHAKE := 0.26       # 베인 소품이 흔들리는 시간
const PUZZLED := 5.0

var world: Fight
## 이미 찾은 것의 이름. 저장(core/save.gd)도 이것을 적습니다.
var found: Array[String] = []
var _rules := {}
var _shut := {}           # 이름 → 열리기 전의 소품
var _open := {}           # 이름 → 열린 뒤의 소품
var _glints := {}         # 이름 → 찾을 것이 있다고 알리는 반짝임
var _hits := {}
var _told := {}
var _lines: Array = []    # 이어서 할 말
var _talk := ""           # 지금 하는 말의 이름
var _kept := false        # 지금 하는 말이 얻고 하는 말인지
var _wait := 0.0
var _puzzled := 0.0
var _rattle := {}         # 이름 → 흔들릴 남은 시간


func setup(rules: Dictionary) -> void:
	_rules = rules
	for thing: Dictionary in rules.things:
		var at := Fight._point(thing.at)
		for prop in world.props:
			if thing.has("shut") and prop.kind == thing.shut and prop.position.distance_to(at) < 160.0:
				_shut[thing.id] = prop
		if thing.has("open"):
			var prop := Prop.new()
			prop.setup(thing.open, _shut[thing.id].position, _shut[thing.id].flip)
			prop.visible = false
			world.people_layer().add_child(prop)
			_open[thing.id] = prop
		var glint := Pickup.new()
		glint.setup("", _shut[thing.id].position + Vector2(0, 6) if _shut.has(thing.id) else at)
		world.people_layer().add_child(glint)
		_glints[thing.id] = glint


## 방에 처음 들어선 모습으로 되돌립니다. already 는 이미 찾은 것들입니다(이어하기).
func reset(already: Array = []) -> void:
	found.assign(already)
	_hits.clear()
	_told.clear()
	_rattle.clear()
	_lines.clear()
	_talk = ""
	_kept = false
	_puzzled = 0.0
	for id: String in _glints:
		_show(id)
	if already.is_empty():
		_say("enter", _rules.get("enter", []), 0.9)


func step(dt: float) -> void:
	if _rules.is_empty():
		return
	_wait -= dt
	if _wait <= 0.0 and not _lines.is_empty():
		var line: Array = _lines.pop_front()
		var stay := Speech.reading(line[1])
		world.speech.say(world.hero if line[0] == "hero" else world.guest, line[1], 0.01, stay)
		_wait = stay + GAP
	for id: String in _rattle.keys():
		_rattle[id] -= dt
		var prop: Prop = _shut[id]
		prop.nudge(Vector2(roundf(3.0 * sin(_rattle[id] * 70.0)), 0.0) if _rattle[id] > 0.0 else Vector2.ZERO)
		if _rattle[id] <= 0.0:
			_rattle.erase(id)
	if world.guest.arrived():      # 앞장서 온 뒤에는 뒤지는 주인공을 따라다닙니다
		world.guest.fetch()
	for thing: Dictionary in _rules.things:
		if found.has(thing.id) or Rules.span(Fight._point(thing.at) - world.hero.position) > thing.near:
			continue
		if thing.has("hits"):
			if quiet():      # 하던 말이 끝난 뒤에 말합니다
				_say(thing.id + "?", thing.get("hint", []))
				_puzzled += dt
				if _puzzled > PUZZLED and not _hits.has(thing.id):
					_say(thing.id + "~", thing.get("nudge", []))
		else:
			_find(thing)


## 하던 말이 모두 끝났는지.
func quiet() -> bool:
	return _lines.is_empty() and _wait <= 0.0


## 주인공이 휘둘렀습니다. 닿은 자리에 베어서 여는 것이 있으면 흔들리다가 열립니다.
func struck(rules: Dictionary) -> void:
	for thing: Dictionary in _rules.get("things", []):
		if found.has(thing.id) or not thing.has("hits"):
			continue
		var prop: Prop = _shut[thing.id]
		var hero := world.hero
		if not Rules.in_arc(hero.position, hero.facing, prop.position, prop.radius, rules.reach, rules.arc):
			continue
		_hits[thing.id] = _hits.get(thing.id, 0) + 1
		_rattle[thing.id] = SHAKE
		var way := (prop.position - hero.position).normalized()
		world.sparks(prop.position + Vector2(0, -40), way, 14)
		Sound.play("hit_heavy", -4.0)
		world.chips(prop.position, 5, 0.6, way)
		if _hits[thing.id] >= thing.hits:
			_find(thing)
		else:
			_say(thing.id + "!", thing.get("first", []))


## 아직 챙기지 않은 것이 있으면 나가려는 주인공을 붙잡을 자리와 말, 없으면 {} 를 돌려줍니다.
func hold() -> Dictionary:
	for thing: Dictionary in _rules.get("things", []):
		if not found.has(thing.id):
			return {"edge": _rules.edge, "ask": thing.left}
	return {}


func _find(thing: Dictionary) -> void:
	found.append(thing.id)
	_show(thing.id)
	var at: Vector2 = _glints[thing.id].position
	for i in 16:
		world.ember(at + Vector2(randf_range(-30, 30), randf_range(-46, -8)), Vector2(randf_range(-50, 50), randf_range(-90, 0)))
	if thing.has("hits"):
		world.dust(at, 10)
		Sound.play("crate_smash", -3.0)
	else:
		Sound.play("potion", -9.0)
	var bag := world.hero.bag
	for id: String in thing.get("gains", []):
		if WEAPONS.has(id):
			world.hero.own(id)
			world.hud.notice("icon_" + id, WEAPONS[id])
			Sound.play("swing_heavy", -8.0)
		else:
			bag.add(id)
			world.hud.toast(id, 1)
	if thing.has("gold"):
		bag.earn(int(thing.gold))
		world.hud.notice("icon_gold", "금화 +%d" % int(thing.gold))
	var last: bool = found.size() == _rules.things.size() and not thing.get("leaving", false)
	_say(thing.id, thing.get("talk", []) + (_rules.get("done", []) if last else []), 0.35, true)


## lines 를 after 초 뒤부터 이어서 말합니다. 같은 말(key)은 한 번만 하지만, 다른 말에 끊겨 다 하지 못한 것은 나중에 다시 합니다.
## 얻고 하는 말(keep)은 다시 할 때가 없어 끊기지 않습니다. 그동안 또 얻으면 그 말은 뒤에 이어지고, 귀띔 같은 다른 말은 나오지 않습니다.
func _say(key: String, lines: Array, after := 0.0, keep := false) -> void:
	var held := _kept and not quiet()
	if _told.has(key) or (held and not keep):
		return
	_told[key] = true
	if held:
		_lines.append_array(lines)
		return
	if not _lines.is_empty():
		_told.erase(_talk)
	_talk = key
	_kept = keep
	_lines = lines.duplicate()
	_wait = after


## 찾았는지에 맞게 소품과 반짝임을 바꿉니다.
func _show(id: String) -> void:
	var got := found.has(id)
	_glints[id].visible = not got
	if _open.has(id):
		_open[id].visible = got
		_shut[id].visible = not got
	elif _shut.has(id):
		_shut[id].visible = not got
