extends Node
## 우두머리의 방의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=lair --lair [--shots=폴더]
## 들어서며 리드가 말하는지 → 챙기지 않은 것이 있으면 나가지 못하고, 리드가 그것을 짚어 말하는지 → 칼 → 곧장 벽의 지도를 떼도 두 말이 끊기지 않는지
## → 무기와 지도의 안내가 하나씩 나오고 지도가 펼쳐지는지 → 금고를 세 번 베어 여는지 → 꼬리표 달린 물건들까지 다 챙기면 나가자고 말하는지
## → 처음부터 다시 하면 모두 되돌아가는지(여기서 한 바퀴 더) → 지도를 마지막에 떼면, 지도를 두고 하는 말이 이미 나가자는 뜻이라 거기서 끝나는지
## → 가방에서 읽히는지 → 나가면 얻은 것을 모두 들고 다음 맵에 서는지.
## 끝까지 가면 LAIR OK, 어긋나면 LAIR FAIL.

var world: Fight
var _shots := ""
var _part := "enter"
var _time := 0.0
var _all := 0.0
var _count := 0
var _round := 0
var _road: Array[Vector2] = []
var _goal := Vector2.INF
var _said: Array[String] = []
var _shown: Array = []
var _wait := 0.0
var _page := 0
var _cards: Array[String] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func think(dt: float) -> Vector2:
	_time += dt
	_all += dt
	_wait -= dt
	var now := world.speech.showing()
	for line: String in now:
		if not _shown.has(line):
			_said.append(line)
	_shown = now
	if not world._data.has("finds"):
		return _outside(world.hero)
	if _time > 30.0:
		return _end("FAIL %s 에서 멈춤 %s, 말 %s" % [_part, world.hero.position, _said.slice(-6)], 1)
	return _act(world.hero, world._data.finds)


func _act(hero: Hero, rules: Dictionary) -> Vector2:
	var things: Array = rules.things
	var box: Prop = world.finds._shut.box
	match _part:
		"enter":
			if _time < 1.6:
				return Vector2.ZERO
			if _said != _lines(rules.enter) or not hero.has_fire() or hero.owned != ["great"] or hero.bag.gold != 0 or hero.bag.count("order") != 0 or hero.bag.count("map") != 0 \
					or not world.finds.found.is_empty() or not box.visible or world.finds._open.box.visible or not world.finds._shut.sword.visible or not world.finds._shut.map.visible:
				return _end("FAIL %d번째로 들어선 모습이 다름 %s %s 금화 %d" % [_round + 1, _said, hero.owned, hero.bag.gold], 1)
			_shoot("enter")
			_go("stay")
		"stay":
			return _held(things[0].left, "sword")
		"sword":
			if not world.finds.found.has("sword"):
				return _walk(Fight._point(things[0].at))
			if hero.owned != ["great", "sword"] or world.finds._shut.sword.visible:
				return _end("FAIL 칼을 집었는데 들리지 않거나 그 자리에 남음 %s" % [hero.owned], 1)
			if _round == 0:
				_go("rush")
				return Vector2.ZERO
			if _time > 0.0 and _wait <= 0.0 and not _shown.is_empty():
				_wait = 1.2
				_shoot("sword")
			if _heard(things[0].talk):
				_go("past")
		"rush":      # 칼을 두고 하는 말이 끝나기 전에 곧장 지도를 뗍니다. 앞의 말이 끊기지 않고 뒤의 말이 이어져야 합니다
			if not world.finds.found.has("map"):
				if world.finds.quiet():
					return _end("FAIL 지도에 닿기 전에 칼을 두고 하는 말이 끝남", 1)
				return _walk(Fight._point(things[3].at))
			if _wait <= 0.0:
				_wait = 2.4
				_shoot("map")
			if hero.bag.count("map") != 1 or world.finds._shut.map.visible:
				return _end("FAIL 지도를 뗐는데 가방에 없거나 벽에 남음", 1)
			if world.coach.now in ["swap", "map"] and not _heard(things[0].talk + things[3].talk):
				return _end("FAIL 말이 다 끝나기 전에 안내가 나옴 %s" % [_said], 1)
			if _heard(things[0].talk + things[3].talk) and world.finds.quiet():
				_go("cards")
		"cards":      # 두 안내는 하나씩 나옵니다
			if world.coach.now != "" and (_cards.is_empty() or _cards[-1] != world.coach.now):
				_cards.append(world.coach.now)
				_wait = 0.4
			elif _cards == ["swap"] and world.coach.now == "swap" and _wait <= 0.0:
				_shoot("swap")
				world.coach.did("swap")
			elif _cards == ["swap", "map"] and world.coach.now == "map" and _wait <= 0.0:
				_shoot("map")
				world.map_window.open()      # 여는 동안 이 시험도 멈추므로, 닫는 것은 따로 맡깁니다
				get_tree().create_timer(1.6).timeout.connect(func() -> void:
					_shoot("window")
					world.map_window.close())
				_go("closed")
			elif _cards.size() > 2 or _time > 12.0:
				return _end("FAIL 안내의 차례가 다름 %s" % [_cards], 1)
		"closed":
			if world.map_window.visible or world.coach.now != "" or not world.coach.done.has("map"):
				return _end("FAIL 지도를 펼쳐 봤는데 안내가 남아 있음 %s" % world.coach.now, 1)
			_go("past")
		"past":
			return _held(things[1].left, "box")
		"box":
			if not world.finds.found.has("box"):
				return _open_box(hero, box, things[1])
			if box.visible or not world.finds._open.box.visible or hero.bag.gold != int(things[1].gold) or hero.bag.count("order") != 1:
				return _end("FAIL 금고에서 나온 것이 다름 금화 %d 명령서 %d" % [hero.bag.gold, hero.bag.count("order")], 1)
			if not _said.has(things[1].first[0][1]):
				return _end("FAIL 처음 벤 순간의 말이 없음 %s" % [_said], 1)
			if _wait <= 0.0:
				_wait = 1.6
				_shoot("opened")
			if _heard(things[1].talk):
				_go("last")
		"again":
			world.restart()
			_said.clear()
			_shown.clear()
			_go("enter")
		"last":
			return _held(things[2].left, "stolen")
		"stolen":
			if not world.finds.found.has("stolen"):
				return _walk(Fight._point(things[2].at))
			if hero.bag.count("ledger") != 1:
				return _end("FAIL 장부가 가방에 없음", 1)
			if _wait <= 0.0:
				_wait = 1.6
				_shoot("stolen")
			if _round == 0 and _heard(things[2].talk + rules.done):
				_round += 1
				_go("again")
			elif _round == 1 and _heard(things[2].talk):
				_go("late")
		"late":
			return _held(things[3].left, "map")
		"map":
			if not world.finds.found.has("map"):
				return _walk(Fight._point(things[3].at))
			if _heard(things[3].talk) and world.finds.quiet():
				if _said[-1] != things[3].talk[-1][1]:
					return _end("FAIL 지도를 마지막에 뗐는데 나가자는 말이 겹침 %s" % [_said.slice(-3)], 1)
				_go("bag")
		"bag":      # 창을 열어 넘겨 봅니다. 게임은 멈추지 않습니다
			if hero.bag.quick != ["potion", ""]:
				return _end("FAIL 쓸 수 없는 것이 단축 칸에 들어감 %s" % [hero.bag.quick], 1)
			if _page == 8:
				world.bag_window.visible = false
				_go("leave")
			elif _page % 2 == 0:
				world.bag_window.chosen = int(_page * 0.5)
				world.bag_window.visible = true
			else:
				_shoot("bag")
			_page += 1
		"leave":
			return _walk(Fight._point(world._data.exits[1].at))
	return Vector2.ZERO


## 나가 보면 리드가 ask 라며 붙잡습니다. 붙잡혔으면 next 로 넘어갑니다.
func _held(ask: String, next: String) -> Vector2:
	var way := _walk(Fight._point(world._data.exits[1].at))
	var edge: Array = world._data.finds.edge
	if world.passage.busy or world.hero.position.distance_to(Vector2(edge[0], edge[1])) < edge[2] - 6.0:
		return _end("FAIL 다 챙기지 않았는데 나감 %s" % [world.hero.position], 1)
	if _said[-1] == ask and _time > 1.0:
		_shoot("held")
		_go(next)
	return way


func _open_box(hero: Hero, box: Prop, thing: Dictionary) -> Vector2:
	if not _heard(thing.hint) or Rules.span(box.position - hero.position) > box.radius + 66.0 or (_round == 1 and not _heard(thing.nudge)):      # 둘째 바퀴에는 머뭇거려 봅니다
		return _walk(Fight._point(thing.at))
	hero.facing = (box.position - hero.position).normalized()
	if _wait <= 0.0:
		_wait = 0.9
		hero.press("attack")
	elif _wait < 0.55 and _wait > 0.53:
		_shoot("strike")
	return Vector2.ZERO


## 나온 뒤의 맵에서, 얻은 것을 다 들고 왔는지 봅니다.
func _outside(hero: Hero) -> Vector2:
	if _time < 0.5:
		return Vector2.ZERO
	if hero.owned != ["great", "sword"] or not hero.has_fire() or hero.bag.gold != 50 or hero.bag.count("order") != 1 or hero.bag.count("ledger") != 1 or hero.bag.count("map") != 1 or hero.bag.count("potion") != 3:
		return _end("FAIL 다음 맵에 들고 온 것이 다름 %s 금화 %d %s" % [hero.owned, hero.bag.gold, hero.bag.cells.slice(0, 4)], 1)
	return _end("OK", 0)


func _go(part: String) -> void:
	_part = part
	_time = 0.0
	_wait = 0.0
	_goal = Vector2.INF


## 벽과 소품을 돌아 걸어갑니다.
func _walk(to: Vector2) -> Vector2:
	var hero := world.hero
	if _goal != to:
		_goal = to
		_road = world.way_to(hero.position, to)
	while not _road.is_empty() and hero.position.distance_to(_road[0]) < 12.0:
		_road.remove_at(0)
	return (_road[0] - hero.position).normalized() if not _road.is_empty() else Vector2.ZERO


## 이 말들을 끊기지 않고 차례대로 모두 했는지. 문 앞에서 붙잡는 말은 다른 말의 사이에 끼어들 수 있어 빼고 봅니다.
func _heard(talk: Array) -> bool:
	var want := _lines(talk)
	var asks: Array = world._data.finds.things.map(func(thing: Dictionary) -> String: return thing.left)
	var said := _said.filter(func(line: String) -> bool: return not asks.has(line))
	for i in range(said.size() - want.size(), -1, -1):
		if said.slice(i, i + want.size()) == want:
			return true
	return false


static func _lines(talk: Array) -> Array[String]:
	var out: Array[String] = []
	for line: Array in talk:
		out.append(line[1])
	return out


func _shoot(label: String) -> void:
	if _shots == "":
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%03d_%s_%s.jpg" % [_count, _part, label]), 0.92)
	_count += 1


func _end(text: String, code: int) -> Vector2:
	print("LAIR " + text)
	get_tree().quit(code)
	return Vector2.ZERO
