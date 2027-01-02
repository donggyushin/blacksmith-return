class_name Title
extends Control
## 게임을 켜면 처음 나오는 화면. 일러스트 위에 제목과 "시작하기", "설정", "끝내기"가 있습니다. 화살표와 Enter, 또는 마우스로 고릅니다.
## 저장한 기록(core/save.gd)이 있으면 "시작하기" 대신 "이어하기"와 "처음부터"가 있고, "처음부터"는 기록을 지워도 되는지 한 번 묻습니다.
## 맵이나 다른 시험을 여는 인자(-- --map=... 등)가 있으면 이 화면을 건너뜁니다.
## 화풍을 고르는 동안: ./tools/title_styles.sh 로 열면 ←→ 로 그림을 바꿔 볼 수 있습니다.

const GAME := "res://scenes/main.tscn"
const ART := "res://assets/title/title.png"
const FONT := "res://assets/fonts/Hahmlet-Variable.ttf"
const MUSIC := ["world_op2", -9.5, 8.0]
const CREAM := Color("f3d9b0")
const DIM := Color("b9a58c")
const LEFT := 84.0          # 제목은 벽의 쇠고리 위에, 단추는 모루의 위쪽에 놓아 그림을 가리지 않습니다
const TESTS := ["--title", "--save", "--loading", "--journey"]

var _art := TextureRect.new()
var _black := ColorRect.new()
var _styles: PackedStringArray = []
var _style := 0
var _note := Label.new()
var _items: Array[Button] = []
var _settings := Settings.new()
var _ask := Ask.new()
var _clock := 0.0
var _leaving := false


func _ready() -> void:
	_start_test()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--styles="):
			var folder := arg.trim_prefix("--styles=")
			for file in DirAccess.get_files_at(folder):
				if file.ends_with(".png") and file.left(1).is_valid_int():
					_styles.append(folder.path_join(file))
		elif not (arg in TESTS or arg.get_slice("=", 0) in ["--shots", "--part", "--to", "--every", "--time", "--again", "--covers", "--all", "--hitch", "--over", "--told", "--read"]):
			get_tree().change_scene_to_file.call_deferred(GAME)
			return
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color("120d12")
	add_child(back)
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_art)
	_art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shade()
	_embers()
	_words()
	_black.color = Color.BLACK
	_black.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_black)
	_black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	create_tween().tween_property(_black, "modulate:a", 0.0, 1.2)
	_show_style(0)
	Sound.music(MUSIC[0], MUSIC[1], MUSIC[2])
	_items[0].grab_focus()


## 시작 화면부터 하는 시험(-- --title, -- --save, -- --loading, -- --journey)을 붙입니다. 화면이 바뀌어도 남아 있고, 이 화면을 다시 열어도 또 붙이지 않습니다.
func _start_test() -> void:
	for arg: String in TESTS:
		if arg in OS.get_cmdline_user_args() and not get_tree().root.has_node("Test"):
			var node: Node = load("res://tests/%s.gd" % arg.trim_prefix("--")).new()
			node.name = "Test"
			node.set("title", self)
			get_tree().root.add_child.call_deferred(node)


## 글자가 놓이는 왼쪽을 어둡게 눌러, 어떤 그림 위에서도 읽힙니다.
func _shade() -> void:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.03, 0.02, 0.03, 0.72), Color(0.03, 0.02, 0.03, 0.0)])
	var ramp := GradientTexture2D.new()
	ramp.gradient = fade
	ramp.fill_to = Vector2(1, 0)
	var veil := TextureRect.new()
	veil.texture = ramp
	veil.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.anchor_right = 0.62
	veil.anchor_bottom = 1.0
	veil.set_offsets_preset(PRESET_TOP_LEFT)
	veil.offset_right = 0.0
	veil.offset_bottom = 0.0


func _embers() -> void:
	var bits := CPUParticles2D.new()
	bits.amount = 34
	bits.lifetime = 9.0
	bits.preprocess = 9.0
	bits.position = Vector2(700, 760)
	bits.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bits.emission_rect_extents = Vector2(760, 20)
	bits.direction = Vector2(0.25, -1)
	bits.spread = 22.0
	bits.gravity = Vector2(3, -5)
	bits.initial_velocity_min = 24.0
	bits.initial_velocity_max = 74.0
	bits.scale_amount_min = 1.5
	bits.scale_amount_max = 3.5
	var glow := Gradient.new()
	glow.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	glow.colors = PackedColorArray([Color(1.0, 0.7, 0.35, 0.0), Color(1.0, 0.68, 0.32, 0.85), Color(1.0, 0.42, 0.16, 0.5), Color(0.8, 0.2, 0.1, 0.0)])
	bits.color_ramp = glow
	add_child(bits)


func _words() -> void:
	var name_ := Label.new()
	name_.text = ProjectSettings.get_setting("application/config/name")
	name_.add_theme_font_override("font", Coach.font(700))
	name_.add_theme_font_size_override("font_size", 74)
	name_.add_theme_color_override("font_color", CREAM)
	name_.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	name_.add_theme_constant_override("shadow_offset_y", 4)
	add_child(name_)
	name_.position = Vector2(LEFT, 104)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.position = Vector2(LEFT + 4.0, 306)
	var saved := Save.read()
	var rows := [["시작하기", _begin]] if saved.is_empty() else [["이어하기", _begin.bind(saved)], ["처음부터", _ask.open.bind("지금까지의 기록을 지우고\n처음부터 시작할까요?", "처음부터 시작", "취소")]]
	for row: Array in rows + [["설정", _settings.open], ["끝내기", func() -> void: get_tree().quit()]]:
		var item := Button.new()
		item.text = row[0]
		item.flat = true
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.custom_minimum_size = Vector2(260, 52)
		item.add_theme_font_override("font", Coach.font(600))
		item.add_theme_font_size_override("font_size", 29)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			item.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			item.add_theme_color_override(state, DIM if state == "font_color" else CREAM)
		item.pressed.connect(row[1])
		item.mouse_entered.connect(item.grab_focus)
		item.draw.connect(_mark.bind(item))
		column.add_child(item)
		_items.append(item)
	_settings.closed.connect(func() -> void: _items[-2].grab_focus())
	add_child(_settings)
	_ask.answered.connect(func(yes: bool) -> void:
		_items[1].grab_focus()
		if yes:
			_begin())
	add_child(_ask)
	_note.add_theme_font_size_override("font_size", 18)
	_note.add_theme_color_override("font_color", CREAM)
	_note.add_theme_color_override("font_outline_color", Color.BLACK)
	_note.add_theme_constant_override("outline_size", 6)
	add_child(_note)
	_note.position = Vector2(LEFT + 4.0, 660)


## 고른 것의 왼쪽에 놓이는 작은 마름모.
func _mark(item: Button) -> void:
	if item.has_focus():
		var at := Vector2(-20, item.size.y * 0.5)
		item.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(7, 0), at + Vector2(0, 7), at + Vector2(-7, 0)]), Color("e8a24a"))


func _show_style(index: int) -> void:
	if _styles.is_empty():
		_art.texture = load(ART) if ResourceLoader.exists(ART) else null
		return
	_style = posmod(index, _styles.size())
	_art.texture = ImageTexture.create_from_image(Image.load_from_file(_styles[_style]))
	_note.text = "←→  %s  (%d / %d)" % [_styles[_style].get_file().get_basename(), _style + 1, _styles.size()]


func _process(delta: float) -> void:
	_clock += delta
	# 그림이 아주 천천히 숨 쉬듯 다가왔다 물러납니다
	_art.pivot_offset = _art.size * Vector2(0.66, 0.5)
	_art.scale = Vector2.ONE * (1.025 + 0.02 * sin(_clock * 0.16))
	if not _styles.is_empty():
		if Input.is_action_just_pressed("ui_right"):
			_show_style(_style + 1)
		elif Input.is_action_just_pressed("ui_left"):
			_show_style(_style - 1)


## saved 는 이어 할 기록입니다. 비어 있으면 처음부터 시작하고, 앞의 기록은 첫 맵이 열리며 새 기록으로 바뀝니다.
func _begin(saved := {}) -> void:
	if _leaving:
		return
	_leaving = true
	Save.open(saved)
	var tween := create_tween()
	tween.tween_property(_black, "modulate:a", 1.0, 0.8)
	tween.tween_callback(func() -> void: Loading.open(get_tree(), saved.get("map", Fight.FIRST_MAP)))

