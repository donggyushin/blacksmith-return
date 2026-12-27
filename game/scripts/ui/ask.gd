class_name Ask
extends CanvasLayer
## 되돌릴 수 없는 일을 하기 전에 한 번 묻는 창. 설정 창(settings.gd)과 같은 판자에 물음과 두 대답을 보입니다.
## 잘못 눌러 지나치지 않게, 처음에는 그만두는 쪽이 골라져 있습니다. 화살표로 고르고 Enter 로 대답하며, 마우스로는 대답을 누릅니다. Esc 는 그만두는 것입니다.

signal answered(yes: bool)

const PANEL := Vector2(560, 236)
const TOP := 82.0            # 물음의 첫 줄의 높이
const LINE := 34.0
const SIZE := 24

var _face := Control.new()
var _body: FontVariation
var _strong: FontVariation
var _board := StyleBoxTexture.new()
var _gem: Texture2D          # 붙잡아 두지 않으면 그리기 전에 사라져 흰 네모로 나옵니다
var _lines: PackedStringArray = []
var _words: Array[String] = ["", ""]
var _yes := false            # 하는 쪽을 골랐는지


func _ready() -> void:
	layer = 11
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_body = Coach.font(600)
	_strong = Coach.font(700)
	_board.texture = load(Coach.PLAQUE)
	_board.set_texture_margin_all(44)
	_gem = load(Coach.GEM)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.draw.connect(_paint)
	add_child(_face)


## text 를 묻습니다. yes 는 하는 쪽, no 는 그만두는 쪽의 대답입니다. 고르면 answered 로 알립니다.
func open(text: String, yes: String, no: String) -> void:
	_lines = text.split("\n")
	_words = [yes, no]
	_yes = false
	visible = true
	_face.queue_redraw()


## 대답할 때 누른 키가 뒤의 화면까지 누르지 않게, 두 프레임 뒤에 알립니다.
func _answer(yes: bool) -> void:
	visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	answered.emit(yes)


## 열려 있는 동안에는 뒤의 단추가 함께 움직이지 않게 입력을 모두 여기서 받습니다.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouse:
		for yes: bool in [true, false]:
			if _spot(yes).has_point(event.position):
				_yes = yes
				if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
					_answer(yes)
	elif event.is_action_pressed("pause"):
		_answer(false)
	elif event.is_action_pressed("ui_accept"):
		_answer(_yes)
	elif event.is_action_pressed("left") or event.is_action_pressed("right") or event.is_action_pressed("up") or event.is_action_pressed("down"):
		_yes = not _yes
	_face.queue_redraw()


## 대답이 놓이는 자리. 하는 쪽이 왼쪽입니다.
func _spot(yes: bool) -> Rect2:
	var middle := (_face.size * 0.5).round()
	return Rect2(middle + Vector2(-210 if yes else 30, PANEL.y * 0.5 - 86), Vector2(180, 46))


func _paint() -> void:
	var corner := ((_face.size - PANEL) * 0.5).round()
	_face.draw_rect(Rect2(Vector2.ZERO, _face.size), Color(0.03, 0.02, 0.03, 0.62))
	_face.draw_style_box(_board, Rect2(corner, PANEL))
	for y: float in [6.0, PANEL.y - 6.0]:
		_face.draw_texture(_gem, (corner + Vector2(PANEL.x * 0.5, y) - _gem.get_size() * 0.5).round())
	for i in _lines.size():
		_write(_body, Vector2(_face.size.x * 0.5, corner.y + TOP + i * LINE), _lines[i], Settings.INK)
	for yes: bool in [true, false]:
		var spot := _spot(yes)
		var word := _words[0 if yes else 1]
		var half := _write(_strong, spot.get_center() + Vector2(0, 8), word, Settings.INK if yes == _yes else Settings.DIM)
		if yes == _yes:
			var at := Vector2(spot.get_center().x - half - 20, spot.get_center().y)
			_face.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(7, 0), at + Vector2(0, 7), at + Vector2(-7, 0)]), Color("e8a24a"))


## at 을 가운데로 씁니다. 글의 너비의 절반을 돌려줍니다.
func _write(font: Font, at: Vector2, text: String, color: Color) -> float:
	var half := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x * 0.5
	_face.draw_string(font, (at - Vector2(half, 0)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, color)
	return half
