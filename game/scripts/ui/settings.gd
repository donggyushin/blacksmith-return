class_name Settings
extends CanvasLayer
## 설정 창. 소리의 크기 셋(전체, 배경음악, 효과음)과 전체 화면입니다. 시작 화면과 멈춤 화면이 함께 씁니다.
## ↑↓ 로 고르고 ←→ 로 바꾸며, 마우스로는 막대를 누르거나 끕니다. Esc 나 "닫기"로 닫습니다. 바꾼 값은 바로 들리고, 닫을 때 저장됩니다.

signal closed

const ROWS := [["all", "전체 소리"], ["music", "배경음악"], ["effects", "효과음"]]
const FULL := 3            # 소리 셋의 아래에 있는 "전체 화면"의 줄
const SHUT := 4            # 그 아래의 "닫기"
const PANEL := Vector2(620, 428)
const TRACK := Rect2(206, 0, 300, 16)      # 판 안에서 막대의 왼쪽 끝과 크기
const TOP := 132.0                         # 첫 줄의 가운데 높이
const GAP := 56.0
const GOLD := Color("e8c27a")
const INK := Color("f7efdf")
const DIM := Color("a99b88")

## 닫을 때 누른 키가 뒤의 화면까지 닫지 않게, 닫힌 뒤에도 두 프레임 동안 true 입니다.
var busy := false
var chosen := 0

var _face := Control.new()
var _body: FontVariation
var _strong: FontVariation
var _board := StyleBoxTexture.new()
var _gem: Texture2D          # 붙잡아 두지 않으면 그리기 전에 사라져 흰 네모로 나옵니다
var _held := -1            # 마우스로 끌고 있는 줄
var _full := false         # 지금 그려 둔 전체 화면의 켬과 끔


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


func open() -> void:
	visible = true
	busy = true
	chosen = 0
	_held = -1
	Sound.tuning = true
	_face.queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	Sound.tuning = false
	Sound.save_levels()
	await get_tree().process_frame
	await get_tree().process_frame
	busy = false
	closed.emit()


## 전체 화면은 F11 로도, 게임 밖에서도 바뀝니다.
func _process(_delta: float) -> void:
	if visible and _full != Screen.full():
		_face.queue_redraw()


## 열려 있는 동안에는 뒤의 단추가 함께 움직이지 않게 입력을 모두 여기서 받습니다.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouse:
		_mouse(event)
	elif event.is_action_pressed("pause") or (event.is_action_pressed("ui_accept") and chosen == SHUT):
		close()
	elif chosen == FULL and (event.is_action_pressed("ui_accept") or event.is_action_pressed("left") or event.is_action_pressed("right")):
		Screen.fill(not Screen.full())
	elif event.is_action_pressed("up", true):
		chosen = posmod(chosen - 1, SHUT + 1)
	elif event.is_action_pressed("down", true):
		chosen = posmod(chosen + 1, SHUT + 1)
	elif chosen < ROWS.size() and event.is_action_pressed("left", true):
		_change(chosen, Sound.levels[ROWS[chosen][0]] - 1)
	elif chosen < ROWS.size() and event.is_action_pressed("right", true):
		_change(chosen, Sound.levels[ROWS[chosen][0]] + 1)
	_face.queue_redraw()


func _mouse(event: InputEventMouse) -> void:
	var at := event.position
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		_held = -1
		if button.pressed:
			if _shut().has_point(at):
				close()
				return
			if _switch().grow_individual(16, 18, 60, 18).has_point(at):
				chosen = FULL
				Screen.fill(not Screen.full())
				return
			for i in ROWS.size():
				if _track(i).grow_individual(16, 18, 16, 18).has_point(at):
					_held = i
	elif _held < 0:
		for i in FULL + 1:
			if absf(at.y - _track(i).get_center().y) < GAP * 0.5 and absf(at.x - _face.size.x * 0.5) < PANEL.x * 0.5:
				chosen = i
		if _shut().has_point(at):
			chosen = SHUT
	if _held >= 0:
		chosen = _held
		_change(_held, roundi((at.x - _track(_held).position.x) / TRACK.size.x * Sound.STEPS))


func _change(row: int, level: int) -> void:
	var kind: String = ROWS[row][0]
	level = clampi(level, 0, Sound.STEPS)
	if level == Sound.levels[kind]:
		return
	Sound.set_level(kind, level)
	if kind != "music":       # 배경음악은 흐르고 있으므로 그대로 들립니다
		Sound.play("hit", -6.0, 0.0)


func _corner() -> Vector2:
	return ((_face.size - PANEL) * 0.5).round()


func _track(row: int) -> Rect2:
	return Rect2(_corner() + Vector2(TRACK.position.x, TOP + row * GAP - TRACK.size.y * 0.5), TRACK.size)


## 전체 화면을 켜고 끄는 자리.
func _switch() -> Rect2:
	return Rect2(_track(FULL).position, Vector2(64, TRACK.size.y))


## "닫기"의 자리.
func _shut() -> Rect2:
	return Rect2(_corner() + Vector2(PANEL.x * 0.5 - 70, PANEL.y - 82), Vector2(140, 42))


func _paint() -> void:
	var corner := _corner()
	_face.draw_rect(Rect2(Vector2.ZERO, _face.size), Color(0.03, 0.02, 0.03, 0.62))
	_face.draw_style_box(_board, Rect2(corner, PANEL))
	for y: float in [6.0, PANEL.y - 6.0]:
		_face.draw_texture(_gem, (corner + Vector2(PANEL.x * 0.5, y) - _gem.get_size() * 0.5).round())
	_write(_strong, corner + Vector2(48, 72), "설정", 28, GOLD)
	for i in ROWS.size():
		var here := i == chosen
		var track := _track(i)
		var middle := track.get_center().y
		var level: int = Sound.levels[ROWS[i][0]]
		if here:
			_gem_mark(Vector2(corner.x + 40, middle))
		_write(_body, Vector2(corner.x + 62, middle + 8), ROWS[i][1], 22, INK if here else DIM)
		_face.draw_rect(track.grow(3), Color("5a4636") if not here else GOLD)
		_face.draw_rect(track, Color("1b1412"))
		var wide := track.size.x * level / Sound.STEPS
		_face.draw_rect(Rect2(track.position, Vector2(wide, track.size.y)), Color("d08a3c") if here else Color("8f6334"))
		var knob := Rect2(Vector2(roundf(track.position.x + wide) - 6, middle - 15), Vector2(12, 30))
		_face.draw_rect(knob.grow(3), Color("1b1412"))
		_face.draw_rect(knob, INK if here else DIM)
		var number := str(level * 100 / Sound.STEPS)
		var end := corner.x + PANEL.x - 46
		_write(_strong, Vector2(end - _strong.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, middle + 7), number, 20, INK if here else DIM)
	_paint_full(corner)
	var shut := _shut()
	var on := chosen == SHUT
	var word := _strong.get_string_size("닫기", HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_write(_strong, Vector2(shut.get_center().x - word * 0.5, shut.get_center().y + 8), "닫기", 22, INK if on else DIM)
	if on:
		_gem_mark(Vector2(shut.get_center().x - word * 0.5 - 20, shut.get_center().y))


func _paint_full(corner: Vector2) -> void:
	_full = Screen.full()
	var here := chosen == FULL
	var box := _switch()
	var middle := box.get_center().y
	if here:
		_gem_mark(Vector2(corner.x + 40, middle))
	_write(_body, Vector2(corner.x + 62, middle + 8), "전체 화면", 22, INK if here else DIM)
	_face.draw_rect(box.grow(3), GOLD if here else Color("5a4636"))
	_face.draw_rect(box, (Color("d08a3c") if here else Color("8f6334")) if _full else Color("1b1412"))
	var knob := Rect2(Vector2(box.end.x - 12 if _full else box.position.x, middle - 15), Vector2(12, 30))
	_face.draw_rect(knob.grow(3), Color("1b1412"))
	_face.draw_rect(knob, INK if here else DIM)
	_write(_body, Vector2(box.end.x + 20, middle + 7), "F11", 18, DIM)
	var word := "켬" if _full else "끔"
	_write(_strong, Vector2(corner.x + PANEL.x - 46 - _strong.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, middle + 7), word, 20, INK if here else DIM)


## 고른 줄의 왼쪽에 놓이는 작은 마름모. 시작 화면의 것과 같습니다.
func _gem_mark(at: Vector2) -> void:
	_face.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(7, 0), at + Vector2(0, 7), at + Vector2(-7, 0)]), Color("e8a24a"))


func _write(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	_face.draw_string(font, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
