class_name Passage
extends CanvasLayer
## 맵에서 맵으로 넘어가는 길. 맵 json 의 exits([{"at", "near", "to"}])에 다가가면 화면이 어두워지고, 로딩 화면(ui/loading.gd)을 지나 다음 맵이 열립니다.
## 싸우는 중에는 열리지 않습니다(넓은 길에서 쫓기는 중에는 열려, 문으로 달아날 수 있습니다). 짐과 체력, 이미 본 안내는 다음 맵으로 들고 갑니다.

const DARK := 0.55
const UNMADE := "(얼어붙은 호수로 가는 길은 아직 만드는 중입니다)"      # exits 의 to 가 비어 있으면 어두워진 채 이 한 줄로 끝납니다. 다른 글로 끝내려면 그 줄에 unmade 를 적습니다
const UNMADE_KEY := "Esc 를 누르면 끝내거나, 이 맵을 처음부터 다시 할 수 있습니다"
const LIGHT := 0.88        # 새 맵이 어둠에서 다 밝아지는 시간
const HOARD := "lair"      # 금화와 지도를 얻는 맵(우두머리의 방)

## 지난 맵에서 들고 온 것. 게임을 막 켰으면 비어 있습니다.
static var brought := {}

var world: Fight
var busy := false
## 여정에서 벌어진 일. 맵이 바뀌어도 들고 다니고 저장에도 들어갑니다(예: 나룻배를 어디까지 풀었는지). 열쇠는 일의 이름이고 뜻은 그 장면의 스크립트가 정합니다.
## 저장되는 값이라 객체는 담지 못합니다.
var tale := {}:
	set(value):
		tale = value
		Names.open(tale, world.place)      # 이름을 들은 사람도 이 안에 적습니다
var _black := ColorRect.new()
var _dawning := false      # 새 맵이 어둠에서 밝아지는 중
var _dusk: Tween           # 이 맵이 어두워지는 중
var _lines: Array[Label] = []      # 맨 끝에 띄운 글(_unmade)


func _ready() -> void:
	layer = 6
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	add_child(_black)
	if not brought.is_empty() or Loading.now != null:
		_black.modulate.a = 1.0
		_dawning = true


## 맵을 여느라 길어진 한 장 때문에 갑자기 밝아지지 않게, 한 장에 밝아지는 만큼을 묶어 둡니다.
func _process(delta: float) -> void:
	if _dawning:
		_black.modulate.a = move_toward(_black.modulate.a, 0.0, minf(delta, 0.034) / LIGHT)
		_dawning = _black.modulate.a > 0.0


func step(exits: Array) -> void:
	if busy or (world.fighting and not world.wild()) or not world.hero.alive():
		return
	for exit: Dictionary in exits:
		if Rules.span(world.hero.position - Vector2(exit.at[0], exit.at[1])) < exit.near:
			world.slip_away(DARK)
			_go(exit.to, exit.get("unmade", UNMADE))
			return


func _go(to: String, unmade := UNMADE) -> void:
	busy = true
	_dawning = false
	_dusk = create_tween()
	_dusk.tween_property(_black, "modulate:a", 1.0, DARK)
	_dusk.tween_callback(_leave.bind(to) if to != "" else _unmade.bind(unmade))


## 맵을 처음부터 다시 할 때, 어두워지던 화면과 맨 끝의 한 줄을 걷습니다.
func reopen() -> void:
	if not busy:
		return
	busy = false
	if _dusk:
		_dusk.kill()
	for line in _lines:
		line.queue_free()
	_lines.clear()
	_dawning = true


## 이 맵을 길을 지나 넘어왔거나 이어하기로 열었는지. 그러면 도중부터 해 보려고 적은 인자(--map, --fight, --from)를 쓰지 않습니다.
## 다음 맵에도 이름이 같은 장면이 있을 수 있기 때문입니다. 들꽃 고개를 --from=morning 으로 열고 넘어가면, 붉은 안개 숲도 이튿날 아침(morning)의 앞까지 다 본 것이 되어 밤의 어둠에서 멈췄습니다.
static func crossed() -> bool:
	return brought.get("map", "") != ""


## 짐을 챙겨 로딩 화면으로 넘어갑니다.
func _leave(to: String) -> void:
	_pack(to, world.hero.hp)
	Loading.open(get_tree(), to)


func _unmade(text: String) -> void:
	for row: Array in [[text, 24, 0.0, 1.0], [UNMADE_KEY, 17, 46.0, 0.55]]:      # 글, 크기, 가운데에서 내려오는 만큼, 밝기
		var line := Label.new()
		line.text = row[0]
		line.add_theme_font_size_override("font_size", row[1])
		line.modulate.a = row[3]
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.set_anchors_preset(Control.PRESET_FULL_RECT)
		line.offset_top = row[2]
		line.offset_bottom = row[2]
		add_child(line)
		_lines.append(line)


## 짐과 hp 만큼의 체력을 들고, 로딩 화면 없이 바로 to 맵을 엽니다. 화면은 이미 어두워져 있어야 합니다. 이야기가 어둠 속에서 이어지는 자리에서 씁니다.
func carry(to: String, hp: float) -> void:
	busy = true
	_pack(to, hp)
	get_tree().reload_current_scene()


func _pack(to: String, hp: float) -> void:
	brought = belongings()
	brought.map = to
	brought.hp = hp


## 맵이 바뀌어도 들고 다니는 것. 저장(core/save.gd)도 이것을 그대로 적습니다. 무기나 돈처럼 새로 더하는 것은 여기와 unpack 에 한 줄씩 적습니다.
func belongings() -> Dictionary:
	var hero := world.hero
	return {"hp": hero.hp, "cells": hero.bag.cells.duplicate(true), "quick": hero.bag.quick.duplicate(), "gold": hero.bag.gold, "owned": hero.owned.duplicate(), "held": hero.held if hero.held != "" else hero.sheathed, "tale": tale.duplicate(true), "done": world.coach.done}


## 들고 온 짐(goods)을 주인공에게 돌려줍니다. 적혀 있지 않은 것은 그대로 둡니다.
func unpack(hero: Hero, goods := brought) -> void:
	hero.hp = goods.get("hp", hero.hp)
	hero.bag.cells.assign(goods.get("cells", hero.bag.cells).duplicate(true))
	hero.bag.quick.assign(goods.get("quick", hero.bag.quick))
	hero.bag.gold = goods.get("gold", hero.bag.gold)
	if goods.has("tale"):      # 쓰러져 다시 할 때의 짐에는 무기만 적혀 있습니다. 그때 벌어진 일을 지우면 안 됩니다
		tale = goods.tale.duplicate(true)
	if not world.unarmed():      # 무기를 빼앗긴 맵에서는 들고 온 것도 없습니다
		hero.owned.assign(goods.get("owned", hero.owned))
		if hero.owned.has(goods.get("held", "")):      # 옛 기록에는 든 무기가 적혀 있지 않습니다. 그때는 이 맵이 들려 준 것을 그대로 듭니다
			hero.wield(goods.held)
	hero.bag.changed.emit()
	world.coach.done = goods.get("done", world.coach.done)


## 앞의 맵을 지나지 않고 바로 연 맵(`-- --map=ferry`)이 우두머리의 방보다 뒤면, 그 방에서 얻었을 금화와 물건을 지니게 합니다. 무기는 Fight._first_weapons 가 정합니다.
## 장부는 첫 마을에 이를 때까지만 지니는 것이라 넣지 않습니다. 그 마을의 표가 스스로 넣습니다(village_story.py 의 states 의 gain).
func outfit(hero: Hero) -> void:
	var order := Places.OF.keys()
	if order.find(world.place) <= order.find(HOARD):
		return
	for thing: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(Fight.MAP % HOARD)).finds.things:
		hero.bag.gold += int(thing.get("gold", 0))
		for id: String in thing.get("gains", []):
			if Items.TABLE.has(id) and id != "ledger":
				hero.bag.add(id)
	for row: Array in [["village_night", "spoon"], ["village_morning", "whetstone"], ["first_snow", "last_snowball"]]:      # 첫 마을의 대장장이와, 헤어진 에일라에게 받은 것들. 받은 맵의 다음부터 지닙니다
		if order.find(world.place) > order.find(row[0]):
			hero.bag.add(row[1])
	world.coach.done["map"] = true      # 지도를 펴는 안내는 지도를 얻은 방에서 나옵니다


## 맵이 열리거나 닫히느라 화면이 어두운지.
func dark() -> bool:
	return _black.modulate.a > 0.2
