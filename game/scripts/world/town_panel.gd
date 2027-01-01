class_name TownPanel
extends Control
## 마을(town.gd)에서 사람과 물건 위에 뜨는 것: 가까운 사람의 이름표, 새로 할 이야기가 있는 사람 위의 금빛 말줄임표, 지금 할 수 있는 일, 살펴볼 것의 반짝임.
## 모양은 나루터의 것(ferry_panel.gd)과 같습니다.

const NEAR := 330.0      # 이만큼 가까운 사람만 이름표를 답니다. 광장에는 사람이 많아 모두 달면 어지럽습니다
const INK := FerryPanel.INK
const PAPER := FerryPanel.PAPER
const GOLD := FerryPanel.GOLD
const DARK := Color("33261c")

var town: Town
## 장면이 짚어 보이는 자리 [x, y]. 표의 일 glint 가 적습니다.
var shown: Array = []
var _strong: FontVariation
var _cap: StyleBoxTexture


func _ready() -> void:
	_strong = Coach.font(700)
	_cap = Hud.key_box("key_small", 8, 7, 11)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if not shown.is_empty():
		_glint(_on_screen(Fight._point(shown)), shown[0])
	if town.world == null or not town.on() or town.world.over or town.world.cinema.busy or town.world.passage.busy:
		return
	var said := town.world.speech.talking()
	var here := town.world.hero.position
	for id: String in town.folk:
		var one: Traveler = town.folk[id]
		var row: Dictionary = town._now.get(id, {})
		if not one.visible or row.is_empty() or said.has(one):
			continue
		var called: bool = town.target.get("id", "") == id
		if not called and not one.following and Rules.span(one.position - here) < NEAR:
			_name(one)
		if town.news(row):
			_waiting(one, 32.0 if called else 22.0)
			if row.has("glint"):
				_glint(_on_screen(Fight._point(row.glint)), row.glint[0])
	for row: Dictionary in town._rules.get("looks", []):
		if row.get("glint", false) and town.holds(row) and town.news(row):
			_glint(_at(row) + Vector2(0, 14), row.at[0])
	if not town.target.is_empty() and not said.has(town.folk.get(town.target.id)):
		_call(town.target)


## 이름표가 뜨는 화면의 자리.
func _above(one: Node2D) -> Vector2:
	return one.get_global_transform_with_canvas() * Vector2(0, -one.head)


func _at(row: Dictionary) -> Vector2:
	return _on_screen(Fight._point(row.at) - Vector2(0, row.get("up", 60.0)))


## 맵의 자리가 이 화면 틀에서 어디인지. get_viewport_transform 은 창을 키운 만큼까지 곱해져 있어, 창이 1280x720 이 아니면 자리가 어긋납니다.
func _on_screen(at: Vector2) -> Vector2:
	return town.world.get_global_transform_with_canvas() * at


func _off(at: Vector2, room: float) -> bool:
	return at.x < -room or at.x > size.x + room or at.y < -room or at.y > size.y + room


func _name(one: Traveler) -> void:
	var at := _above(one)
	if _off(at, 60.0):
		return
	var wide := _strong.get_string_size(one.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	FerryPanel.pill(self, Rect2(at + Vector2(-wide * 0.5 - 8.0, -20), Vector2(wide + 16.0, 21)), PAPER)
	draw_string(_strong, (at + Vector2(-wide * 0.5, -5)).round(), one.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Names.row(one.id).color.lightened(0.45))


## 새로 할 이야기가 있는 사람 위에서 통통거리는 금빛 말줄임표. 멀리서도 보입니다.
func _waiting(one: Traveler, up: float) -> void:
	var at := (_above(one) + Vector2(0, -up - 21.0 + 2.0 * sin(town.age * 3.4 + one.position.x))).round()
	if _off(at, 20.0):
		return
	FerryPanel.pill(self, Rect2(at + Vector2(-17, -9), Vector2(34, 18)), Color(PAPER, 0.92))
	FerryPanel.pill(self, Rect2(at + Vector2(-15, -7), Vector2(30, 14)), GOLD)
	for i in 3:
		draw_rect(Rect2(at + Vector2(-9.0 + i * 7.0, -2.0 - (2.0 if int(town.age * 4.0) % 4 == i else 0.0)), Vector2(4, 4)), DARK)


## 살펴볼 것에서 이따금 반짝이는 네 갈래 별.
func _glint(at: Vector2, late: float) -> void:
	if _off(at, 20.0):
		return
	var x := fposmod(town.age * 0.8 + late * 0.0137, 1.0)
	var big := roundf(11.0 * sin(PI * minf(x / 0.55, 1.0)))
	if big < 2.0:
		return
	at = at.round()
	for row: Array in [[big, 1.0, Color(1.0, 0.86, 0.5, 0.95)], [big * 0.5, 2.0, Color(1.0, 0.97, 0.86)]]:
		draw_rect(Rect2(at - Vector2(row[0], row[1]), Vector2(row[0], row[1]) * 2.0), row[2])
		draw_rect(Rect2(at - Vector2(row[1], row[0]), Vector2(row[1], row[0]) * 2.0), row[2])


## 지금 공격 키로 할 수 있는 일. 이 맵에서 처음 말을 걸 때까지는 누를 키를 함께 적습니다.
func _call(row: Dictionary) -> void:
	var one: Traveler = town.folk.get(row.id)
	var text: String = row.get("do", "%s에게 말 걸기" % one.title if one else "살펴보기")
	var at := _above(one) if one else _at(row)
	var mine := _above(town.world.hero)
	if absf(mine.x - at.x) < 130.0:      # 상대가 주인공의 발치에 있으면 주인공의 머리 위로 올립니다
		at.y = minf(at.y, mine.y - 4.0)
	at.y += roundf(2.0 * sin(town.age * 5.0))
	var wide := _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var more := 0.0 if town.knows else 34.0
	var box := Rect2(at + Vector2(-(wide + more) * 0.5 - 12.0, -30), Vector2(wide + more + 24.0, 32))
	box.position.x = clampf(box.position.x, 10.0, size.x - box.size.x - 10.0)
	FerryPanel.pill(self, box.grow(2.0), GOLD)
	FerryPanel.pill(self, box, Color(PAPER, 0.96))
	if more > 0.0:
		FerryPanel._key(self, _strong, _cap, box.position + Vector2(8, 2), "attack")
	draw_string(_strong, (box.position + Vector2(12.0 + more, 22)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
