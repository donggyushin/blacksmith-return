class_name FerryPanel
extends Control
## 하늘 나룻배의 퍼즐(ferry.gd)이 화면에 띄우는 것: 위쪽 가운데의 표(이쪽·배·저쪽에 우리와 오크가 몇인지), 머리 위의 이름표, 지금 할 수 있는 일, 힌트와 빨리 감기의 키.
## 퍼즐이 시작되기 전(parley.gd)에는 할 수 있는 일과, 대장 오크가 센 사람의 머리 위에 뜨는 표뿐입니다.

const US := Color("9fd0ff")
const ORC := Color("b4e06a")
const PAPER := Color(0.07, 0.05, 0.08, 0.82)
const INK := Color("f7efdf")
const GOLD := Color("ffd27a")
const RED := Color("ff5a3c")
const FACE := 40.0           # 얼굴 그림의 크기
const CELL := Vector2(162, 72)
const GAP := 6.0
const TOP := 12.0
const DOES := {"board": "태우기", "off": "내리기", "ride": "타기", "steer": "타기", "cast": "사슬 풀기", "early": "사슬 풀기", "sign": "읽기", "eat": "버섯 받기", "talk": "말 걸기", "sleep": "들어가 자기"}

var ferry: Ferry
var _strong: FontVariation
var _cap: StyleBoxTexture


func _ready() -> void:
	_strong = Coach.font(700)
	_cap = Hud.key_box("key_small", 8, 7, 11)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)      # 이미 화면에 올라온 뒤라, 크기까지 함께 맞춰야 합니다
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if ferry.camp.on():
		_night()
		return
	if not ferry.on() or ferry.world.cinema.busy or ferry.world.passage.busy or ferry.beat not in ["wait", "orcs", "load", "sail", "danger"]:
		return
	var said := ferry.world.speech.talking()
	if ferry.beat in ["wait", "orcs"]:
		for id: String in ferry.parley.counted:
			_count(ferry._who(id), ferry.parley.counted[id])
		if not ferry.target.is_empty() and not said.has(ferry.mark()):
			_call()
		return
	for one: Traveler in ferry.folk.values():
		if not said.has(one) and ferry.target.get("who", "") != one.id:
			_name(one)
	if ferry.beat == "load" and ferry.full() and ferry.target.get("do", "") != "cast":
		_point_at(ferry.post())
	if not ferry.target.is_empty() and not said.has(ferry.mark()):
		_call()
	_table()
	if ferry.beat == "load":
		if not ferry.world.over:
			hint_key(self, _strong, _cap, Vector2(size.x * 0.5 + CELL.x * 1.5 + GAP * 2.0 + 8.0, TOP + 20.0), ferry.fails >= 2 and not ferry.used.has("hint"), ferry.age)
	elif ferry.world.over:
		_key_line(self, _strong, _cap, Vector2(size.x * 0.5, size.y - 52.0), "attack", "누르고 있으면 빨리")


## 야영하는 밤(camp.gd). 불가에 앉은 사람들의 이름과, 말을 걸거나 자러 들어갈 수 있다는 표시만 있습니다.
func _night() -> void:
	if ferry.world.over or ferry.world.passage.busy:
		return
	var said := ferry.world.speech.talking()
	for id: String in ferry.camp.awake():
		var one: Traveler = ferry.folk[id]
		if said.has(one):
			continue
		if ferry.target.get("who", "") != id:
			_name(one)
		if ferry.camp.waits(id):
			_waiting(one, 30.0 if ferry.target.get("who", "") == id else 20.0)
	if not ferry.target.is_empty() and not said.has(ferry.mark()):
		_call()


## 아직 이야기하지 않은 사람의 이름표 위에서 통통거리는 금빛 말줄임표.
func _waiting(one: Traveler, up: float) -> void:
	var at := (_above(one) + Vector2(0, -up - 21.0 + 2.0 * sin(ferry.age * 3.4 + one.position.x))).round()
	if at.x < -20.0 or at.x > size.x + 20.0:
		return
	pill(self, Rect2(at + Vector2(-17, -9), Vector2(34, 18)), Color(PAPER, 0.92))
	pill(self, Rect2(at + Vector2(-15, -7), Vector2(30, 14)), GOLD)
	for i in 3:
		draw_rect(Rect2(at + Vector2(-9.0 + i * 7.0, -2.0 - (2.0 if int(ferry.age * 4.0) % 4 == i else 0.0)), Vector2(4, 4)), Color("33261c"))


# --- 표 ---

func _table() -> void:
	var full := ferry._room() == 0
	var risk: String = ferry.clash.get("at", Ferry.danger(ferry.near(), ferry.crew(), ferry.far, ferry.sides) if full else "")
	var left := size.x * 0.5 - CELL.x * 1.5 - GAP
	var cells := [["near", "이쪽", ferry.near()], ["boat", "배", ferry.crew()], ["far", "저쪽 (내리면)" if full and ferry.trip > 0 else "저쪽", ferry.far + (ferry.crew() if full else [])]]
	for last: bool in [false, true]:      # 밀린 칸은 커지므로 맨 나중에, 다른 칸 위에 그립니다
		for i in cells.size():
			if (cells[i][0] == risk) == last:
				_cell(cells[i], Vector2(left + i * (CELL.x + GAP), TOP), last)
	draw_set_transform(Vector2.ZERO)


func _cell(cell: Array, at: Vector2, bad: bool) -> void:
	var beat := 0.5 + 0.5 * sin(ferry.age * 10.0)
	var grow := 1.18 if bad and not ferry.clash.is_empty() else 1.0
	draw_set_transform((at + Vector2(CELL.x * 0.5 * (1.0 - grow), 0)).round(), 0.0, Vector2.ONE * grow)
	if bad:
		pill(self, Rect2(Vector2.ZERO, CELL).grow(2.0 + 2.0 * beat), RED.lerp(Color("ffb03c"), beat))
	pill(self, Rect2(Vector2.ZERO, CELL), Color("3a1512") if bad else PAPER)
	_middle(cell[1], CELL.x * 0.5, 17.0, 13, Color(INK, 0.8))
	if cell[0] == "boat":
		for i in ferry.seats.size():
			var box := Rect2(Vector2(CELL.x * 0.5 - 68.0 + i * 46.0, 23), Vector2(FACE + 4.0, FACE + 4.0))
			pill(self, box, Color(1.0, 0.86, 0.5, 0.9) if ferry.boat.lit[i] else Color(1, 1, 1, 0.16))
			pill(self, box.grow(-2.0), Color("241c28"))
			if ferry.seats[i] != "":
				_face(ferry.seats[i], box.position + Vector2(2, 2))
		return
	var number := Ferry.count(cell[2], ferry.sides)
	for i in 2:
		var x := 10.0 + i * 74.0
		_face(["hero", "boss"][i], Vector2(x, 25), 1.0 if number[i] > 0 else 0.35)
		draw_string(_strong, Vector2(x + FACE + 6.0, 55), str(number[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, [US, ORC][i] if number[i] > 0 else Color(INK, 0.4))


## 인물의 그림에서 오린 얼굴.
func _face(id: String, at: Vector2, alpha := 1.0) -> void:
	if id == "slime":
		var art := Critter.portrait(ferry.slime)
		draw_texture_rect(art, Rect2(at, Vector2.ONE * FACE), false, Color(1, 1, 1, alpha))
		return
	var one: Traveler = ferry._double if id == "hero" else ferry.folk[id]
	draw_texture(one.face(int(FACE)), at, Color(1, 1, 1, alpha))


func _middle(text: String, x: float, y: float, font_size: int, color: Color) -> void:
	var wide := _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(_strong, Vector2(roundf(x - wide * 0.5), y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# --- 머리 위 ---

func _above(who: Node2D) -> Vector2:
	var tall: float = who.get("head") if who.get("head") != null else 88.0
	return who.get_global_transform_with_canvas() * Vector2(0, -tall)


## 머리 위의 작은 이름표.
func _name(one: Traveler) -> void:
	var at := _above(one)
	if at.x < -60.0 or at.x > size.x + 60.0:
		return
	var wide := _strong.get_string_size(one.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	pill(self, Rect2(at + Vector2(-wide * 0.5 - 8.0, -20), Vector2(wide + 16.0, 21)), PAPER)
	draw_string(_strong, (at + Vector2(-wide * 0.5, -5)).round(), one.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, US if one.side == "us" else ORC)


## 대장 오크가 센 사람의 머리 위에 뜨는 금빛 표. "하나", "둘", 그다음부터는 모두 "많이"입니다.
func _count(who: Node2D, word: String) -> void:
	var at := _above(who)
	at.y = maxf(at.y, Cinema.BAR + 38.0)      # 키 큰 오크의 표가 검은 띠에 가리지 않게
	var wide := _strong.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var box := Rect2(at + Vector2(-wide * 0.5 - 10.0, -30), Vector2(wide + 20.0, 28))
	pill(self, box.grow(3.0), Color("2a1c18"))
	pill(self, box, GOLD)
	draw_string(_strong, (at + Vector2(-wide * 0.5, -10)).round(), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("33261c"))


## 셋이 다 탔으니 가야 할 곳을 가리키는 화살촉.
func _point_at(who: Node2D) -> void:
	var at := (_above(who) + Vector2(0, -6.0 + 5.0 * sin(ferry.age * 6.0))).round()
	for i in 6:
		draw_rect(Rect2(at + Vector2(-(14 - i * 2) - 2, -16 + i * 3 - 2), Vector2((14 - i * 2) * 2 + 4, 7)), Color(PAPER, 0.9))
	for i in 6:
		draw_rect(Rect2(at + Vector2(-(14 - i * 2), -16 + i * 3), Vector2((14 - i * 2) * 2, 3)), GOLD)


## 지금 할 수 있는 일. 아직 해 보지 않은 손짓에는 누를 키를 함께 적습니다.
func _call() -> void:
	var text: String = DOES[ferry.target.do]
	if ferry.folk.has(ferry.target.who) and ferry.target.do != "eat":
		text = ("%s에게 %s" if ferry.target.do == "talk" else "%s %s") % [ferry.folk[ferry.target.who].title, text]
	var key := "" if ferry.used.has(ferry.target.do) else Controls.label("attack")
	var wide := _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var more := 34.0 if key != "" else 0.0
	var at := _above(ferry.mark())
	if ferry.target.do == "talk":      # 앉은 사람의 뒤에 서 있을 때는, 주인공을 가리지 않게 그 머리 위로 올립니다
		var mine := _above(ferry.world.hero)
		if absf(mine.x - at.x) < 130.0:
			at.y = minf(at.y, mine.y - 4.0)
	at.y += roundf(2.0 * sin(ferry.age * 5.0))
	var box := Rect2(at + Vector2(-(wide + more) * 0.5 - 12.0, -30), Vector2(wide + more + 24.0, 32))
	box.position.x = clampf(box.position.x, 10.0, size.x - box.size.x - 10.0)
	pill(self, box.grow(2.0), GOLD)
	pill(self, box, Color(PAPER, 0.96))
	if key != "":
		draw_style_box(_cap, Rect2((box.position + Vector2(8, 2)).round(), Vector2(28, 28)))
		draw_string(_strong, (box.position + Vector2(16, 20)).round(), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("33261c"))
	draw_string(_strong, (box.position + Vector2(12.0 + more, 22)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)


# --- 키를 적은 한 줄 ---

## 표 곁의 "H 힌트". 자꾸 막히면 은은하게 빛납니다. 슬라임을 몰러 간 맵(herd.gd)에서도 씁니다.
static func hint_key(on: Control, font: FontVariation, cap: StyleBoxTexture, at: Vector2, glow: bool, age: float) -> void:
	if glow:
		var beat := 0.5 + 0.5 * sin(age * 4.0)
		pill(on, Rect2(at + Vector2(-6, -6), Vector2(88, 40)).grow(2.0 * beat), Color(GOLD, 0.30 + 0.45 * beat))
	pill(on, Rect2(at + Vector2(-6, -6), Vector2(88, 40)).grow(-2.0), PAPER)
	_key(on, font, cap, at, "hint")
	on.draw_string(font, at + Vector2(36, 20), "힌트", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)


## 가운데를 at 에 맞춘 [키] 글.
static func _key_line(on: Control, font: FontVariation, cap: StyleBoxTexture, at: Vector2, action: String, text: String) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 36.0
	var from := (at - Vector2(wide * 0.5, 0)).round()
	pill(on, Rect2(from - Vector2(10, 6), Vector2(wide + 20.0, 40)), PAPER)
	_key(on, font, cap, from, action)
	on.draw_string(font, from + Vector2(36, 20), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)


static func _key(on: Control, font: FontVariation, cap: StyleBoxTexture, at: Vector2, action: String) -> void:
	var key := Controls.label(action)
	on.draw_style_box(cap, Rect2(at.round(), Vector2(28, 28)))
	var wide := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	on.draw_string(font, (at + Vector2(14.0 - wide * 0.5, 18)).round(), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("33261c"))


## 모서리를 한 칸 깎은 네모.
static func pill(on: Control, box: Rect2, color: Color) -> void:
	box = Rect2(box.position.round(), box.size.round())
	on.draw_rect(Rect2(box.position + Vector2(3, 0), Vector2(box.size.x - 6.0, 3)), color)
	on.draw_rect(Rect2(box.position + Vector2(0, 3), box.size - Vector2(0, 6)), color)
	on.draw_rect(Rect2(box.position + Vector2(3, box.size.y - 3.0), Vector2(box.size.x - 6.0, 3)), color)
