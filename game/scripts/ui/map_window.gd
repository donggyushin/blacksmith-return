class_name MapWindow
extends CanvasLayer
## 세계의 지도를 펼쳐 보는 창(M). 여는 동안 게임이 멈추고, M 이나 Esc 로 닫습니다. 지금 있는 곳만 표시합니다.
## 지도(가방의 "map")를 얻은 뒤에만 열리고, 장면이나 대화가 나오는 동안에는 열리지 않습니다. 지도와 그 뒤의 햇살을 그리는 것은 world_map.gd 입니다.
## 그림을 고르는 동안: ./tools/map_styles.sh 로 열면 지도를 얻지 않아도 펼칠 수 있고, ←→ 로 그림을 바꿔 봅니다.

var world: Fight
## 지금 맵의 이름. 지도의 어느 곳인지는 Atlas.MAPS 에서 찾습니다.
var here := ""
## 창을 닫고 게임이 다시 움직이기까지의 짧은 동안에도 true. 그동안 멈춤 화면이 열리지 않게 합니다.
var busy := false
var map := WorldMap.new()

var _face := Control.new()
var _strong := Coach.font(700)
var _cap := Hud.key_box("key_small", 8, 7, 11)
var _styles: PackedStringArray = []
var _style := 0


func _ready() -> void:
	layer = 9
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	for part: Control in [map, _face]:
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_face.draw.connect(_paint)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--maps="):
			var folder := arg.trim_prefix("--maps=")
			for file in DirAccess.get_files_at(folder):
				if file.ends_with(".png") and file[1] == "_":
					_styles.append(folder.path_join(file))


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("map"):
		if visible:
			close()
		elif _ready_to_open():
			open()
		return
	if not visible:
		return
	if Input.is_action_just_pressed("pause"):
		close()
		return
	if not _styles.is_empty() and Input.is_action_just_pressed("right") != Input.is_action_just_pressed("left"):
		_wear(_style + (1 if Input.is_action_just_pressed("right") else -1))


func _ready_to_open() -> bool:
	return (world.hero.bag.count("map") > 0 or not _styles.is_empty()) and world.hero.alive() \
		and not (get_tree().paused or world.over or world.cinema.busy or world.dialog.open or world.passage.busy or world.snowfight and world.snowfight.on())


func open() -> void:
	visible = true
	busy = true
	get_tree().paused = true
	world.coach.did("map")
	map.clear()
	map.smoking = Atlas.kindled(world.passage.tale)
	if Atlas.MAPS.has(here):
		map.mark(Atlas.MAPS[here], true)
	map.unroll()
	if not _styles.is_empty():
		_wear(_style)


## 닫을 때 누른 키가 게임의 행동으로 이어지지 않게, 조금 뒤에 다시 움직입니다.
func close() -> void:
	visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	busy = false


func _wear(index: int) -> void:
	_style = posmod(index, _styles.size())
	map.art = ImageTexture.create_from_image(Image.load_from_file(_styles[_style]))
	_face.queue_redraw()


# --- 그리기 ---

func _paint() -> void:
	_hint(_face.size + Vector2(-122, -46), Controls.label("map"), "닫기")
	if not _styles.is_empty():
		_hint(Vector2(44, _face.size.y - 46), "←→", _styles[_style].get_file().get_basename())


## 왼쪽 가운데가 at 인 키 하나와 설명. 종이쪽지에 적습니다.
func _hint(at: Vector2, key: String, text: String) -> void:
	var tall := 17
	var key_wide := maxf(28.0, roundf(_strong.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16.0))
	var wide := key_wide + 9.0 + _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	WorldMap.note(_face, Rect2((at + Vector2(-10, -20)).round(), Vector2(roundf(wide) + 20.0, 40)))
	_face.draw_style_box(_cap, Rect2((at + Vector2(0, -14)).round(), Vector2(key_wide, 28)))
	_face.draw_string(_strong, at + Vector2(0, 2), key, HORIZONTAL_ALIGNMENT_CENTER, key_wide, 13, Color("33261c"))
	_face.draw_string(_strong, at + Vector2(key_wide + 9.0, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, WorldMap.INK)
