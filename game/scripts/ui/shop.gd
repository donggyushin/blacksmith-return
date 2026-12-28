class_name Shop
extends CanvasLayer
## 가게 창. 좌판 곁에 내려오는 나무판의 종이에, 파는 것과 값, 지닌 금화와 고를 일을 적습니다. 말은 아래의 대화 창이 하고 여기서는 고르기만 합니다.
## 부르는 쪽(world/village_day.gd)이 open 으로 걸고, ask 로 고를 일을 내밀고 asking 이 꺼지기를 기다려 answer 를 읽고, close 로 거둡니다.
## 위아래로 고르고 공격 키나 Enter 로 정합니다. 마우스로는 그 줄을 누릅니다.

const BOARD := "res://assets/ui/shop_board.png"
const COIN := "res://assets/ui/coin.png"
const GOODS := "res://assets/ui/goods_%s.png"      # 좌판에 내놓은 물건의 큰 그림(64px). 없으면 가방의 아이콘을 두 배로 그립니다
const AT := Vector2(640, 84)            # 화면에서 나무판의 왼쪽 위. 왼쪽에는 좌판과 사람들이, 아래에는 대화 창이 있습니다
const PAPER := Rect2(114, 104, 384, 200)      # 나무판의 그림에서 글을 적을 수 있는 종이
const LEFT := 170.0                     # 종이의 왼쪽 칸(물건과 값)의 너비
const LINE := 40.0
const INK := Color("3a2416")
const FADED := Color("9a7c56")
const RED := Color("b23a22")
const CREAM := Color("fbeecb")
const DOWN := 0.34                      # 나무판이 내려오는 시간
const PAUSE := 0.14                     # 고를 일을 내민 뒤 이만큼은 누르는 것을 받지 않습니다. 말을 넘긴 그 누름이 첫 줄까지 고르지 않게

## 고르기를 기다리는 중인지와, 고른 것의 이름.
var asking := false
var answer := ""
## 고를 일들 [[이름, 글], ...] 과 지금 가리키는 줄.
var lines: Array = []
var pick := 0
## 이미 해 본 일. 줄을 그어 둡니다.
var tried: Array[String] = []

var _face := Control.new()
var _board: Texture2D
var _coin: Texture2D
var _art: Array[Texture2D] = []      # 그리는 동안 붙잡아 둡니다
var _strong: FontVariation
var _body: FontVariation
var _shown := false
var _slide := 0.0
var _title := ""
var _label := ""
var _full := 0            # 처음의 값
var _price := 0           # 지금의 값
var _purse := 0.0         # 종이에 적힌 금화. 낼 때 하나씩 줄어듭니다
var _hop := 0.0           # 값이 막 바뀌어 튀어 오른 정도
var _short := 0.0         # 금화가 모자라 붉어진 정도
var _clock := 0.0
var _wait := 0.0


func _ready() -> void:
	layer = 5
	_strong = Coach.font(800)
	_body = Coach.font(600)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	add_child(_face)


## 나무판을 겁니다. row 는 가게의 줄(title, label, goods, price), price 는 지금의 값, gold 는 지닌 금화입니다.
func open(row: Dictionary, price: int, gold: int) -> void:
	if _board == null:
		_board = load(BOARD)
		_coin = load(COIN)
	_title = row.title
	_label = row.label
	_art.clear()
	for goods: Array in row.goods:
		_art.append(load(GOODS % goods[0]) if ResourceLoader.exists(GOODS % goods[0]) else Items.icon(goods[0]))
	_full = int(row.price)
	_price = price
	_purse = gold
	_hop = 0.0
	_short = 0.0
	tried.clear()
	lines = []
	asking = false
	_shown = true
	Sound.play("knock", -11.0)


func close(at_once := false) -> void:
	_shown = false
	asking = false
	if at_once:
		_slide = 0.0
		_face.queue_redraw()


## 고를 일을 내밉니다. 첫 줄이 골라져 있습니다.
func ask(what: Array) -> void:
	lines = what
	pick = 0
	while pick < lines.size() - 1 and tried.has(lines[pick][0]):
		pick += 1
	answer = ""
	asking = true
	_wait = PAUSE


## 값을 고쳐 적습니다. 처음의 값에는 붉은 줄이 그어집니다.
func cut(price: int) -> void:
	if price == _price:
		return
	_price = price
	_hop = 1.0
	Sound.play("coin", -3.0)


func price() -> int:
	return _price


## 금화를 left 닢까지 내놓습니다.
func pay(left: int) -> void:
	create_tween().tween_property(self, "_purse", float(left), 0.45)


## 금화가 모자랍니다. 지닌 금화의 글자가 붉게 떨립니다.
func fall_short() -> void:
	_short = 1.0


func _process(delta: float) -> void:
	if not _shown and _slide <= 0.0:
		return
	_clock += delta
	_slide = move_toward(_slide, 1.0 if _shown else 0.0, delta / DOWN)
	_hop = move_toward(_hop, 0.0, delta * 3.2)
	_short = move_toward(_short, 0.0, delta * 0.7)
	_wait -= delta
	if asking and _slide >= 1.0 and _wait <= 0.0:
		_choose()
	_face.queue_redraw()


func _choose() -> void:
	var step := int(Input.is_action_just_pressed("down")) - int(Input.is_action_just_pressed("up"))
	if step != 0:
		pick = posmod(pick + step, lines.size())
		Sound.play("roll", -20.0)
	var under := lines.find_custom(func(line: Array) -> bool: return _spot(lines.find(line)).has_point(_face.get_local_mouse_position()))
	if under >= 0 and under != pick and Input.get_last_mouse_velocity() != Vector2.ZERO:
		pick = under
	if Input.is_action_just_pressed("ui_accept") or (Input.is_action_just_pressed("attack") and (not Controls.pointing or under == pick)):
		answer = lines[pick][0]
		asking = false
		Sound.play("roll", -13.0)


## i 번째 줄의 자리(화면).
func _spot(i: int) -> Rect2:
	return Rect2(AT + PAPER.position + Vector2(LEFT + 14.0, 10.0 + i * LINE), Vector2(PAPER.size.x - LEFT - 22.0, LINE - 5.0))


# --- 그리기 ---

func _paint() -> void:
	if _slide <= 0.0:
		return
	var fall := 1.0 - _slide if not _shown else 1.0 - _bounce(_slide)
	var at := (AT - Vector2(0, (AT.y + 380.0) * fall)).round()
	for x: float in [96.0, 520.0]:      # 위에서 내려온 줄
		_face.draw_line(Vector2(at.x + x, -4), at + Vector2(x, 10), Color("2c1a10"), 7.0)
		_face.draw_line(Vector2(at.x + x, -4), at + Vector2(x, 10), Color("8a6238"), 3.0)
	_face.draw_texture(_board, at)
	_middle(_strong, at + Vector2(310, 49), _title, 25, CREAM, Color("4a2a12"))
	var paper := at + PAPER.position
	# 왼쪽: 물건과 값
	var middle := paper + Vector2(LEFT * 0.5 + 2.0, 0)
	for i in _art.size():
		var size := _art[i].get_size() * (1.0 if _art[i].get_width() >= 60 else 2.0)
		var spot := middle + Vector2((i - (_art.size() - 1) * 0.5) * 76.0, 44) - size * 0.5
		_face.draw_texture_rect(_art[i], Rect2(spot.round(), size), false)
	_middle(_body, middle + Vector2(0, 98), _label, 18, INK)
	_face.draw_rect(Rect2(paper + Vector2(16, 111), Vector2(LEFT - 28.0, 2)), Color(FADED, 0.5))
	_tag(middle + Vector2(0, 156))
	# 오른쪽: 고를 일과 지닌 금화
	_face.draw_rect(Rect2(paper + Vector2(LEFT + 4.0, 12), Vector2(2, PAPER.size.y - 26.0)), Color(FADED, 0.5))
	for i in lines.size():
		var row := _spot(i)
		row.position += at - AT
		var here := i == pick and asking
		var old := tried.has(lines[i][0])
		if here:
			FerryPanel.pill(_face, row, Color("5a3218"))
			FerryPanel.pill(_face, Rect2(row.position + Vector2(9.0 + roundf(2.0 * sin(_clock * 7.0)), row.size.y * 0.5 - 5.0), Vector2(6, 10)), Color("ffcf7a"))
		var tint := CREAM if here else Color(INK, 0.5 if old or not asking else 1.0)
		var text := row.position + Vector2(25, 25)
		_face.draw_string(_strong, text.round(), lines[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tint)
		if old:
			var wide := _strong.get_string_size(lines[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			_face.draw_line(text + Vector2(-3, -7), text + Vector2(wide + 3.0, -8), Color(RED, 0.75), 2.0)
	var shake := roundf(3.0 * sin(_clock * 46.0)) * _short
	var purse := paper + Vector2(LEFT + 22.0 + shake, PAPER.size.y - 22.0)
	_face.draw_string(_body, purse, "가진 금화", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.75))
	_face.draw_texture_rect(_coin, Rect2(purse + Vector2(74, -17), Vector2(22, 22)), false)
	_face.draw_string(_strong, purse + Vector2(102, 1), str(roundi(_purse)), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, INK.lerp(RED, minf(_short * 2.0, 1.0)))


## 값. 깎였으면 처음의 값에 붉은 줄을 긋고, 그 곁에 새 값을 크게 적습니다.
func _tag(at: Vector2) -> void:
	var now := str(_price)
	var size := 36 + roundi(12.0 * _hop)
	var wide := _strong.get_string_size(now, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	var old := str(_full) if _price != _full else ""
	var before := _strong.get_string_size(old, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 14.0 if old != "" else 0.0
	var x := at.x - (32.0 + 8.0 + before + wide) * 0.5
	_face.draw_texture(_coin, Vector2(x, at.y - 25.0).round())
	x += 40.0
	if old != "":
		_face.draw_string(_strong, Vector2(x, at.y).round(), old, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, FADED)
		_face.draw_line(Vector2(x - 4.0, at.y - 4.0), Vector2(x + before - 9.0, at.y - 13.0), RED, 3.0)
		x += before
	_face.draw_string(_strong, Vector2(x - (size - 36) * 0.3, at.y + 1.0 - 9.0 * sin(_hop * PI)).round(), now, HORIZONTAL_ALIGNMENT_LEFT, -1, size, RED if old != "" else INK)


## at 을 가운데로 글을 적습니다. edge 를 적으면 테두리를 두릅니다.
func _middle(font: Font, at: Vector2, text: String, size: int, tint: Color, edge := Color.TRANSPARENT) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var spot := (at - Vector2(wide * 0.5, 0)).round()
	if edge.a > 0.0:
		_face.draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, edge)
	_face.draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)


## 다 내려와 줄 끝에서 한 번 출렁입니다.
static func _bounce(x: float) -> float:
	return 1.0 + 2.2 * pow(x - 1.0, 3.0) + 1.2 * pow(x - 1.0, 2.0)
