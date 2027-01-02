extends Node
## 대화 창의 초상화(ui/dialog.gd)가 이야기하는 사람들을 가리는 자리를 찾습니다. 맵을 지나가는 다른 시험에 얹어 쓰고, 이것은 보기만 합니다.
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=village --village --covers
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --journey --covers        (여러 맵을 이어서)
## 말하는 사람, 주인공, 그 장면에서 말한 사람의 몸이 절반(--over=0.5) 넘게 가려진 말마다 "COVER!" 한 줄이 나오고, 그러면 그 시험은 실패한 것입니다(run.sh).
## 말마다 초상화가 선 때에 보고, 사람이 읽을 만큼(READ) 떠 있던 말은 넘기는 때에 한 번 더 봅니다. 말하는 동안 카메라가 옮겨 가다가 사람을 가리는 데는 --read=2.0 으로 천천히 넘기며 지나가야 나옵니다(-- --journey 도 받음). 끝에 적는 "넘길 때까지 본 것"이 초상화가 선 말보다 적으면, 그만큼은 너무 빨리 넘겨 보지 못한 것입니다.
## 창 없이는 16:9 로 봅니다. 16:10 화면으로 보려면 --headless 대신 --behind --resolution 1920x1200 을 적습니다.
## 구경만 하는 사람은 가려져도 됩니다. 그런 말까지 보려면 --all 을 더합니다("COVER " 한 줄). 그러면 사람들이 화면(1280x720)의 어디에 섰는지도 적어, 카메라를 얼마나 옮길지 셈할 수 있습니다.
## 고치는 방법: 카메라를 그 말에서 조금 옮기거나(view), 카메라가 더 갈 수 없는 구석이면 표의 그 이야기에 sides 를 적습니다(world/town.gd).

const BODY := Rect2(-18, -100, 36, 100)      # 발에서 잰 한 사람의 몸
const GRID := Vector2i(6, 14)      # 몸을 이만큼의 점으로 나눠, 초상화의 그림(빈 데는 빼고)이 덮는 점을 셉니다
const SETTLED := 0.35      # 말이 나오고 이만큼 지나, 초상화가 다 선 뒤에 봅니다
const READ := 1.5      # 이만큼 떠 있던 말은 사람이 다 읽고 넘긴 것으로 칩니다

var world: Fight
var _over := 0.5
var _all := false
var _line := ""
var _since := 0.0
var _seen := false
var _left := false      # 넘기는 때에도 보았는지
var _lines := 0
var _ends := 0      # 그 가운데 넘기는 때에 한 번 더 본 것
var _bad := 0
var _scene := ""
var _spoke: Array[String] = []      # 이 장면에서 말한 사람들


func _ready() -> void:
	if DisplayServer.get_name() == "headless":      # 창이 없으면 화면이 정사각형이라, 게임의 화면과 같은 모양으로 맞춥니다
		get_window().size = Vector2i(1280, 720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--over="):
			_over = float(arg.trim_prefix("--over="))
		_all = _all or arg == "--all"


func _process(delta: float) -> void:
	var now := world.dialog.showing()
	if now != _line:
		_line = now
		_since = 0.0
		_seen = false
		_left = false
	_since += delta
	if _scene != _part():
		_scene = _part()
		_spoke.clear()
	if now == "" or _left or not (world.dialog.passed or (not _seen and _since >= SETTLED)):
		return
	_left = world.dialog.passed
	if _seen and _since < READ:
		return
	var again := _seen      # 말하는 동안 카메라가 옮겨 가면, 처음에는 보이던 사람이 넘길 때에는 가려져 있을 수 있습니다
	_seen = true
	if not world.dialog._key in _spoke:
		_spoke.append(world.dialog._key)
	var box := world.dialog.covers()
	if not box.has_area():
		return
	_lines += int(not again)
	_ends += int(again)
	if _papered():
		return
	var hidden := []
	var seats := []
	var matters := false
	for one: Node2D in world._sorted.get_children().filter(func(node: Node) -> bool: return node is Hero or node is Companion or node is Traveler or node is Bandit or node is Captive):
		if not one.is_visible_in_tree() or one.modulate.a < 0.3:
			continue
		var seat := one.get_global_transform_with_canvas()
		var body := Rect2(seat.origin + BODY.position * seat.get_scale(), BODY.size * seat.get_scale())
		var part := _hidden(body, box) if body.intersects(box) else 0.0
		seats.append("%s %d,%d" % [_name(one), seat.origin.x, seat.origin.y])
		if part > _over:
			var who := _name(one)
			hidden.append("%s %d%%" % [who, roundi(part * 100.0)])
			matters = matters or who == "hero" or who in _spoke
	if hidden.is_empty():
		return
	_bad += int(matters)
	if matters or _all:
		print("COVER%s %s %s %s 가림 %s '%s'" % ["!" if matters else "", world.place, _scene if _scene != "" else "-", world.dialog._key, hidden, now.left(24)])
		if _all:
			print("      화면에서 선 자리 %s, 화면의 맵 %s" % [seats, world.shown()])


## 지금 나오는 장면의 이름. 바뀌면 말한 사람을 새로 셉니다. 한 맵에 장면이 하나뿐인 데서는 비어 있습니다.
func _part() -> String:
	for part: String in [world.town.playing, world.drama.beat, world.ferry.camp.part, world.ferry.beat]:
		if part != "":
			return part
	return ""


## 사람들이 선 맵을 다른 그림이 덮고 있는지: 세계의 지도와, 여관의 다락방과 꿈(world/inn.gd 의 _scene).
func _papered() -> bool:
	var loft: Variant = world.town.stage.get("_scene") if world.town.stage != null else null
	return world.plan.map.visible or (loft is Node2D and loft.get_child_count() > 0)


## 화면의 네모 body 에서 초상화에 가려진 몫. 초상화의 비어 있는 자리로는 뒤가 보입니다.
func _hidden(body: Rect2, box: Rect2) -> float:
	var bust: Dictionary = world.dialog._busts.filter(func(one: Dictionary) -> bool: return one.who == world.dialog._speaking and one.show > 0.0)[-1]
	var picture: Image = bust.art.get_image()
	var many := 0
	for x in GRID.x:
		for y in GRID.y:
			var share := (body.position + body.size * (Vector2(x, y) + Vector2(0.5, 0.5)) / Vector2(GRID) - box.position) / box.size
			if share.x < 0.0 or share.y < 0.0 or share.x >= 1.0 or share.y >= 1.0:
				continue
			if world.dialog._style == "round":
				many += int(share.distance_to(Vector2(0.5, 0.5)) < 0.5)
				continue
			if bust.turned:
				share.x = 1.0 - share.x
			many += int(picture.get_pixelv(Vector2i(share * Vector2(picture.get_size()))).a > 0.5)
	return many / float(GRID.x * GRID.y)


func _exit_tree() -> void:
	if _lines > 0:
		print("COVER 맵 %s: 초상화가 선 말 %d(넘길 때까지 본 것 %d), 이야기하는 사람을 가린 말 %d" % [world.place, _lines, _ends, _bad])


## 그 사람의 열쇠(names.gd). 모르면 노드의 종류입니다.
func _name(one: Node2D) -> String:
	if one is Hero:
		return "hero"
	if one is Fellow:      # 넷이 함께 싸우는 맵의 동료는 town 의 표에 없습니다
		return Names.key((one as Fellow).id)
	for folk: Dictionary in [world.town.folk, world.ferry.folk]:
		for id: String in folk:
			if folk[id] == one:
				return Names.key(id)
	if one == world.guest:
		return "reed"
	return one.get_script().get_global_name()
