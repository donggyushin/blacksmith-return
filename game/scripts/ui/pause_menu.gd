class_name PauseMenu
extends CanvasLayer
## Esc 로 여닫는 멈춤 화면. 마우스로도, 화살표와 Enter 로도 고를 수 있습니다.

signal restart

## 가방 창이나 지도 창이 열려 있으면 Esc 는 그 창을 닫습니다.
var bag: BagWindow
var map: MapWindow

var _buttons: Array[Button] = []
var _settings := Settings.new()


func _ready() -> void:
	layer = 10
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.03, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	var title := Label.new()
	title.text = "멈춤"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	column.add_child(title)
	_add(column, "계속하기", close)
	_add(column, "이 맵 처음부터", _restart)
	_add(column, "설정", _settings.open)
	_settings.closed.connect(func() -> void: _buttons[2].grab_focus())
	add_child(_settings)
	_add(column, "끝내기", func() -> void: get_tree().quit())


func _add(column: VBoxContainer, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300, 58)
	button.add_theme_font_size_override("font_size", 22)
	for state: Array in [["normal", "2a2020", "5a4636"], ["hover", "4a3226", "e0a860"], ["focus", "4a322600", "e0a860"], ["pressed", "6a4028", "ffd08a"]]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(state[1])
		box.border_color = Color(state[2])
		box.set_border_width_all(3)
		button.add_theme_stylebox_override(state[0], box)
	button.pressed.connect(action)
	# 고른 자리는 하나만 보이게, 마우스를 올린 단추를 고른 것으로 칩니다.
	button.mouse_entered.connect(button.grab_focus)
	column.add_child(button)
	_buttons.append(button)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("pause") and not (bag and bag.busy) and not (map and map.busy) and not _settings.busy:
		if visible:
			close()
		else:
			open()


func open() -> void:
	visible = true
	get_tree().paused = true
	_buttons[0].grab_focus()


## 고를 때 누른 키가 게임의 구르기나 공격으로 이어지지 않게, 한 프레임 뒤에 다시 움직입니다.
func close() -> void:
	visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false


func _restart() -> void:
	await close()
	restart.emit()
