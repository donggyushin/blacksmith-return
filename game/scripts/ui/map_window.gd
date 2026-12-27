class_name MapWindow
extends CanvasLayer
## 세계의 지도를 펼쳐 보는 창(M). 여는 동안 게임이 멈추고, M 이나 Esc 로 닫습니다. 지금 있는 곳만 표시합니다.
## 지도(가방의 "map")를 얻은 뒤에만 열리고, 장면이나 대화가 나오는 동안에는 열리지 않습니다. 지도를 그리는 것은 world_map.gd 입니다.
## 그림을 고르는 동안: ./tools/map_styles.sh 로 열면 지도를 얻지 않아도 펼칠 수 있고, ←→ 로 그림을 바꿔 봅니다.

const MARGIN := 12.0      # 양피지 둘레로 보이는 햇살의 폭
const LIGHT := Color("fffbea")
const GLOW := Color("ffd684")

var world: Fight
## 지금 맵의 이름. 지도의 어느 곳인지는 Atlas.MAPS 에서 찾습니다.
var here := ""
## 창을 닫고 게임이 다시 움직이기까지의 짧은 동안에도 true. 그동안 멈춤 화면이 열리지 않게 합니다.
var busy := false
var map := WorldMap.new()

var _back := Control.new()
var _face := Control.new()
var _clock := 0.0         # 펼친 뒤 지난 시간
var _strong := Coach.font(700)
var _cap := Hud.key_box("key_small", 8, 7, 11)
var _styles: PackedStringArray = []
var _style := 0


func _ready() -> void:
	layer = 9
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	for part: Control in [_back, map, _face]:
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	map.offset_left = MARGIN
	map.offset_top = MARGIN
	map.offset_right = -MARGIN
	map.offset_bottom = -MARGIN
	_back.draw.connect(_sunshine)
	_face.draw.connect(_paint)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--maps="):
			var folder := arg.trim_prefix("--maps=")
			for file in DirAccess.get_files_at(folder):
				if file.ends_with(".png") and file[1] == "_":
					_styles.append(folder.path_join(file))


func _process(delta: float) -> void:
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
	_clock += delta
	_back.queue_redraw()
	_face.queue_redraw()
	if not _styles.is_empty() and Input.is_action_just_pressed("right") != Input.is_action_just_pressed("left"):
		_wear(_style + (1 if Input.is_action_just_pressed("right") else -1))


func _ready_to_open() -> bool:
	return (world.hero.bag.count("map") > 0 or not _styles.is_empty()) and world.hero.alive() \
		and not (get_tree().paused or world.over or world.cinema.busy or world.dialog.open or world.passage.busy)


func open() -> void:
	visible = true
	busy = true
	get_tree().paused = true
	world.coach.did("map")
	_clock = 0.0
	map.clear()
	if Atlas.MAPS.has(here):
		map.mark(Atlas.MAPS[here], true)
	map.unroll()
	Sound.play("roll", -10.0)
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


# --- 그리기 ---

## 양피지 뒤의 햇살. 펼쳐지는 동안에는 양옆으로 쏟아지고, 다 펼쳐지면 둘레로만 보입니다.
func _sunshine() -> void:
	var middle := _back.size * 0.5
	var far := middle.length() * 1.05
	var alpha := minf(_clock * 8.0, 1.0)
	_back.draw_rect(Rect2(Vector2.ZERO, _back.size), Color(GLOW, alpha))
	for i in 24:
		var from := Vector2.from_angle(TAU * i / 24.0) * far
		var to := Vector2.from_angle(TAU * (i + 1) / 24.0) * far
		_back.draw_polygon(PackedVector2Array([middle, middle + from, middle + to]), PackedColorArray([Color(LIGHT, alpha), Color(LIGHT, 0.0), Color(LIGHT, 0.0)]))
	for i in 14:
		var way := TAU * i / 14.0 + _clock * 0.12
		var half := 0.075 + 0.03 * sin(i * 2.4)
		_back.draw_polygon(PackedVector2Array([middle, middle + Vector2.from_angle(way - half) * far, middle + Vector2.from_angle(way + half) * far]),
			PackedColorArray([Color(1, 1, 1, 0.9 * alpha), Color(1, 1, 1, 0.15 * alpha), Color(1, 1, 1, 0.15 * alpha)]))


func _paint() -> void:
	# 펼치는 순간 지도가 환하게 빛났다가 가라앉습니다
	var flash := maxf(0.0, 1.0 - _clock * 1.6)
	_face.draw_rect(Rect2(Vector2.ZERO, _face.size), Color(LIGHT, 0.65 * flash * flash))
	_twinkle()
	_hint(_face.size + Vector2(-122, -46), Controls.label("map"), "닫기")
	if not _styles.is_empty():
		_hint(Vector2(44, _face.size.y - 46), "←→", _styles[_style].get_file().get_basename())


## 지도 위에서 반짝이는 별빛. 한 번 반짝일 때마다 자리를 옮깁니다. 열넷은 펼치는 동안 한 번만 반짝입니다.
func _twinkle() -> void:
	for i in 26:
		var beat := _clock * 0.9 + fposmod(i * 0.618, 1.0)
		if i >= 12 and beat >= 1.0:
			continue
		var where := floorf(beat) * 26.0 + i
		var at := (Vector2(fposmod(where * 0.6180, 1.0), fposmod(where * 0.7549, 1.0)) * _face.size * 0.5).floor() * 2.0      # 도트 두 칸에 맞춥니다
		var long := 2.0 * roundf((3.0 + i % 3) * sin(fposmod(beat, 1.0) * PI))
		for arm: Vector2 in [Vector2(long, 0), Vector2(0, long)]:
			_face.draw_rect(Rect2(at - arm, arm * 2.0 + Vector2(2, 2)), GLOW)
			_face.draw_rect(Rect2(at - arm * 0.5, arm + Vector2(2, 2)), Color.WHITE)
		if long >= 6.0:
			_face.draw_rect(Rect2(at - Vector2(2, 2), Vector2(6, 6)), Color.WHITE)


## 왼쪽 가운데가 at 인 키 하나와 설명. 종이쪽지에 적습니다.
func _hint(at: Vector2, key: String, text: String) -> void:
	var tall := 17
	var key_wide := maxf(28.0, roundf(_strong.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16.0))
	var wide := key_wide + 9.0 + _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	WorldMap.note(_face, Rect2((at + Vector2(-10, -20)).round(), Vector2(roundf(wide) + 20.0, 40)))
	_face.draw_style_box(_cap, Rect2((at + Vector2(0, -14)).round(), Vector2(key_wide, 28)))
	_face.draw_string(_strong, at + Vector2(0, 2), key, HORIZONTAL_ALIGNMENT_CENTER, key_wide, 13, Color("33261c"))
	_face.draw_string(_strong, at + Vector2(key_wide + 9.0, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, WorldMap.INK)
