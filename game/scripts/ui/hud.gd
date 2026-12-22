class_name Hud
extends CanvasLayer
## 싸우는 동안의 화면: 체력, 회복약, 한 줄 안내, 가운데 글.

var world: Fight
var _face := Control.new()
var _hint := Label.new()
var _title := Label.new()
var _shade := ColorRect.new()
var _lag := 1.0
var _red := 0.0


func _ready() -> void:
	_shade.color = Color(0.03, 0.02, 0.03, 0.0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	add_child(_face)
	for label: Label in [_hint, _title]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.03, 0.9))
		label.add_theme_constant_override("outline_size", 8)
		add_child(label)
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -74.0
	_title.add_theme_font_size_override("font_size", 33)
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func hint(text: String) -> void:
	_hint.text = text


func title(text: String, shade := 0.0) -> void:
	_title.text = text
	create_tween().tween_property(_shade, "color:a", shade, 0.5)


func hurt() -> void:
	_red = 1.0


func _process(delta: float) -> void:
	var now: float = world.hero.hp / Rules.HERO.hp
	_lag = maxf(now, move_toward(_lag, now, delta * 0.5))
	_red = maxf(0.0, _red - delta * 2.5)
	_face.queue_redraw()


func _paint() -> void:
	var hero := world.hero
	var bar := Rect2(32, 30, 300, 20)
	_face.draw_rect(bar.grow(4), Color(0.08, 0.05, 0.05, 0.85))
	_face.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _lag, bar.size.y)), Color("f0c9a0"))
	_face.draw_rect(Rect2(bar.position, Vector2(bar.size.x * hero.hp / Rules.HERO.hp, bar.size.y)), Color("c8402f"))
	for i in int(Rules.HERO.potions):
		var at := Vector2(44 + i * 30, 76)
		_face.draw_circle(at, 11, Color(0.08, 0.05, 0.05, 0.85))
		_face.draw_circle(at, 8, Color("6fce7a") if i < hero.potions else Color(0.3, 0.28, 0.28))
	if _red > 0.0:
		var size := _face.size
		for i in 8:
			_face.draw_rect(Rect2(Vector2.ONE * i * 9.0, size - Vector2.ONE * i * 18.0), Color(0.8, 0.08, 0.04, _red * 0.32 * (1.0 - i / 8.0)), false, 9.0)
