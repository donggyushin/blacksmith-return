class_name Loading
extends CanvasLayer
## 맵이 바뀌는 동안의 화면. 다음 맵의 이야기를 담은 그림이 천천히 다가오고, 파일을 다 읽는 만큼 대검이 칼끝부터 달아오릅니다.
## 화면이 다 어두워진 뒤에 open 을 부르면, 그림을 보이는 동안 뒤에서 다음 맵의 파일을 읽어 두고, 다시 어두워진 뒤에 맵을 엽니다.
## 맵을 여는 동안(0.1~0.3초 멈춤)에도 이 화면이 맨 위에서 가려 줍니다. 가리는 것이 없으면 그사이 엔진의 빈 화면이 비칩니다.
## 곳의 이름과 그림, 한 줄은 scripts/story/places.gd 에서 고칩니다. 공격이나 확인을 누르면 다 읽은 뒤 바로 넘어갑니다.

const ART := "res://assets/loading/%s.webp"
const SWORD := "res://assets/loading/sword.png"
const HALO := preload("res://assets/shaders/heating_halo.gdshader")
const HEATING := preload("res://assets/shaders/heating_sword.gdshader")
const SHOW := 0.4          # 어둠에서 그림이 드러나는 시간
const HOLD := 2.1          # 드러나기 시작해서 대검이 다 달아오르기까지, 적어도 걸리는 시간
const GLINT := 0.45        # 다 달아올라 날밑의 별이 번쩍이는 시간
const HIDE := 0.35         # 그림이 다시 어두워지는 시간
const CLOSER := 0.05       # 그림이 다가오는 만큼
const EDGE := 72.0         # 글자와 대검이 화면의 끝에서 떨어진 만큼
const WIDE := 430.0        # 대검의 너비
const NARROW := 900.0      # 화면이 이보다 좁으면(세로 화면) 글자를 LIFT 만큼 올려 대검의 위에 놓습니다
const LIFT := 88.0
const GUARD := 0.661       # 대검의 그림에서 날이 끝나는 자리(가로 0~1)
const STAR := Vector2(0.712, 0.5)      # 날밑의 별이 있는 자리
const CREAM := Color("fdf1d8")
const GOLD := Color("ffd27a")

## 시험에서는 그림 없이 바로 넘어갑니다. 로딩 화면의 시험(tests/loading.gd)만 이것을 끕니다.
static var quick := OS.has_environment("BLACKSMITH_TEST")
## 지금 떠 있는 로딩 화면. 없으면 null.
static var now: Loading
static var _last := {}      # 맵마다 지난번에 보인 그림과 한 줄의 차례

var map := ""
## 지금의 마디: read(그림을 읽음), show, open(맵을 엶), done. 시험이 읽습니다.
var beat := "read"
var heat := 0.0
var _clock := 0.0
var _hurry := false
var _wait: PackedStringArray = []      # 아직 읽는 중인 파일
var _all := 1
var _kept: Array[Resource] = []        # 읽어 둔 것. 맵이 열릴 때까지 붙잡아 둡니다
var _black := ColorRect.new()
var _art := TextureRect.new()
var _sword := TextureRect.new()
var _halo := ColorRect.new()
var _sparks := CPUParticles2D.new()
var _glint := Control.new()
var _shine := 0.0


## 화면이 다 어두워진 뒤에 부릅니다. 지금 화면을 치우고 to 맵을 엽니다. 들고 갈 짐(Passage.brought)은 먼저 챙겨 둡니다.
static func open(tree: SceneTree, to: String) -> void:
	if quick:
		tree.change_scene_to_file(Title.GAME)
		return
	now = Loading.new()
	now.map = to
	tree.root.add_child(now)
	tree.unload_current_scene.call_deferred()


## to 맵을 여는 데 읽어야 하는 파일들.
static func files(to: String) -> PackedStringArray:
	var out: PackedStringArray = [Title.GAME]
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fight.MAP % to))
	for part: String in ["picture", "walk", "water", "turf"]:
		if data.has(part):
			out.append("res://assets/map/%s" % data[part])
	out.append_array(Vista.files(data.get("vista", {})))
	out.append_array(Mirror.files(data.get("mirror", {})))
	out.append_array(Host.files(data))
	out.append_array(Hem.files(data))
	for row: Array in data.get("props", []):
		var at := Prop.DIR % (row[0] + ".png")
		if not out.has(at):
			out.append(at)
	out.append_array(Homes.files(data))
	for id in Ending.needs(data):
		out.append(Ending.DIR % ("cut_" + id))
	out.append_array(Town.files(data.get("town", {})))
	out.append_array(Faces.files(data))
	return out


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_run()


func _exit_tree() -> void:
	if now == self:
		now = null


func _run() -> void:
	var tree := get_tree()
	# 1. 그림부터 읽습니다
	var place := _place()
	var art: String = ART % _next("art", place.get("art", [""]))
	if ResourceLoader.exists(art):
		_request([art])
		while not _wait.is_empty():
			await tree.process_frame
		_art.texture = _kept[0]
	# 2. 그림을 보이며 나머지를 읽습니다. 처음에 읽기를 맡기는 일이 그림을 멈칫하게 하지 않도록, 아직 어두울 때 맡깁니다
	_request(files(map))
	await tree.process_frame
	beat = "show"
	_clock = 0.0
	_sparks.emitting = true
	create_tween().tween_property(_black, "modulate:a", 0.0, SHOW)
	while heat < 1.0:
		await tree.process_frame
	var tween := create_tween()
	tween.tween_property(self, "_shine", 1.0, GLINT * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "_shine", 0.0, GLINT * 0.6)
	await tween.finished
	tween = create_tween()
	tween.tween_property(_black, "modulate:a", 1.0, HIDE)
	await tween.finished
	# 3. 어둠 속에서 맵을 엽니다. 새 맵이 두어 장 그려진 뒤에 걷습니다
	beat = "open"
	tree.change_scene_to_file(Title.GAME)
	while not tree.current_scene is Fight:
		await tree.process_frame
	for i in 3:
		await tree.process_frame
	beat = "done"
	_kept.clear()
	queue_free()


## 이어서 할 때는 저장된 이야기를, 맵을 넘어갈 때는 들고 가는 이야기를 봅니다.
func _place() -> Dictionary:
	return Places.at(map, Save.opened.get("goods", Passage.brought).get("tale", {}))


## 볼 때마다 다른 것이 나오게, 맵마다 차례를 넘겨 가며 고릅니다. 게임을 켜고 처음 볼 때는 아무 데서나 시작합니다.
func _next(what: String, from: Array) -> String:
	var id := map + "/" + what
	_last[id] = (_last.get(id, randi()) + 1) % from.size()
	return from[_last[id]]


func _request(paths: PackedStringArray) -> void:
	for path in paths:
		if ResourceLoader.load_threaded_request(path) == OK:
			_wait.append(path)
	_all = maxi(_wait.size(), 1)


func _process(delta: float) -> void:
	for path in _wait.duplicate():
		match ResourceLoader.load_threaded_get_status(path):
			ResourceLoader.THREAD_LOAD_LOADED:
				_kept.append(ResourceLoader.load_threaded_get(path))
				_wait.remove_at(_wait.find(path))
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_wait.remove_at(_wait.find(path))      # 읽지 못한 것은 맵이 열릴 때 다시 읽고, 그때 오류가 남습니다
	if beat == "read":
		return
	_clock += minf(delta, 0.05)      # 파일을 읽느라 한 장이 길어져도 그림이 튀지 않습니다
	if beat == "show" and _clock > SHOW and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_accept")):
		_hurry = true
	var ready_ := 1.0 - float(_wait.size()) / _all
	var goal := minf(ready_, 1.0 if _hurry else smoothstep(SHOW * 0.6, HOLD, _clock))
	heat = move_toward(heat, goal, delta * (5.0 if _hurry else 1.6))
	_look()


## 지금의 열과 시간에 맞춰 그림을 고칩니다.
func _look() -> void:
	_art.pivot_offset = _art.size * Vector2(0.5, 0.42)
	_art.scale = Vector2.ONE * (1.0 + CLOSER * minf(_clock / (HOLD + 1.0), 1.4))
	var iron := _sword.material as ShaderMaterial
	iron.set_shader_parameter("heat", heat)
	iron.set_shader_parameter("flash", _shine)
	var front := WIDE * GUARD * heat
	var halo := _halo.material as ShaderMaterial
	halo.set_shader_parameter("to", halo.get_shader_parameter("from") + Vector2(front, 0))
	halo.set_shader_parameter("power", smoothstep(0.02, 0.3, heat) * (0.85 + 0.5 * _shine))
	_sparks.position.x = _sword.position.x + front * 0.5
	_sparks.emission_rect_extents.x = maxf(front * 0.5, 2.0)
	_sparks.modulate.a = clampf(heat * 1.6, 0.0, 1.0)
	_glint.queue_redraw()


func _build() -> void:
	var back := ColorRect.new()
	back.color = Color.BLACK
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	for node: Control in [back, _art, _veil()]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(node)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var low := Control.new()      # 화면의 아래쪽에 붙은 자리. 글자와 대검이 여기에 놓입니다
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(low)
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var place := _place()
	_word(low, place.get("land", ""), 17, 600, GOLD, -146.0)
	_word(low, place.get("name", ""), 42, 700, CREAM, -122.0)
	_word(low, _next("line", place.lines) if place.has("lines") else "", 19, 500, CREAM, -62.0)
	_lay_sword(low)
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## 글자가 놓이는 아래쪽에만 깔리는 옅은 그늘. 그림의 밝은 빛을 해치지 않게 검정 대신 짙은 자두빛입니다.
func _veil() -> TextureRect:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	fade.colors = PackedColorArray([Color(0.13, 0.07, 0.12, 0.0), Color(0.13, 0.07, 0.12, 0.5), Color(0.10, 0.05, 0.09, 0.86)])
	var ramp := GradientTexture2D.new()
	ramp.gradient = fade
	ramp.fill_to = Vector2(0, 1)
	var veil := TextureRect.new()
	veil.texture = ramp
	veil.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	veil.offset_top = -270.0 - _lift()
	return veil


func _word(low: Control, text: String, size: int, weight: int, color: Color, y: float) -> void:
	var word := Label.new()
	word.text = text
	word.add_theme_font_override("font", Coach.font(weight))
	word.add_theme_font_size_override("font_size", size)
	word.add_theme_color_override("font_color", color)
	word.add_theme_color_override("font_shadow_color", Color(0.08, 0.03, 0.07, 0.75))
	word.add_theme_constant_override("shadow_offset_x", 0)
	word.add_theme_constant_override("shadow_offset_y", 2)
	word.add_theme_constant_override("shadow_outline_size", 6)
	word.position = Vector2(EDGE, y - _lift())
	if _lift() > 0.0:
		word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		word.size.x = get_viewport().get_visible_rect().size.x - EDGE * 2.0
	low.add_child(word)


func _lift() -> float:
	return LIFT if get_viewport().get_visible_rect().size.x < NARROW else 0.0


func _lay_sword(low: Control) -> void:
	var picture: Texture2D = load(SWORD)
	var tall := WIDE * picture.get_height() / picture.get_width()
	var right := Control.new()      # 화면의 오른쪽 아래에 붙은 자리
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.add_child(right)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	var at := Vector2(-EDGE - WIDE, -58.0 - tall * 0.5)
	var room := Vector2(70.0, 60.0)
	_halo.material = ShaderMaterial.new()
	_halo.material.shader = HALO
	_halo.position = at - room
	_halo.size = Vector2(WIDE * GUARD, tall) + room * 2.0
	_halo.material.set_shader_parameter("area", _halo.size)
	_halo.material.set_shader_parameter("from", room + Vector2(4.0, tall * 0.5))
	_sword.texture = picture
	_sword.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sword.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sword.position = at
	_sword.size = Vector2(WIDE, tall)
	_sword.material = ShaderMaterial.new()
	_sword.material.shader = HEATING
	_sword.material.set_shader_parameter("guard", GUARD)
	_embers()
	_sparks.position.y = at.y + tall * 0.5
	_glint.position = at + STAR * Vector2(WIDE, tall)
	_glint.draw.connect(_paint_glint)
	for node: Node in [_halo, _sword, _sparks, _glint]:
		if node is Control:
			(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		right.add_child(node)


func _embers() -> void:
	_sparks.emitting = false
	_sparks.amount = 26
	_sparks.lifetime = 1.5
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparks.emission_rect_extents = Vector2(2, 9)
	_sparks.direction = Vector2(-0.2, -1)
	_sparks.spread = 24.0
	_sparks.gravity = Vector2(0, -22)
	_sparks.initial_velocity_min = 14.0
	_sparks.initial_velocity_max = 46.0
	_sparks.scale_amount_min = 1.2
	_sparks.scale_amount_max = 2.8
	var glow := Gradient.new()
	glow.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	glow.colors = PackedColorArray([Color(1.0, 0.8, 0.45, 0.0), Color(1.0, 0.78, 0.4, 0.95), Color(1.0, 0.45, 0.16, 0.6), Color(0.85, 0.2, 0.1, 0.0)])
	_sparks.color_ramp = glow


## 다 달아오르면 날밑의 별이 한 번 반짝입니다.
func _paint_glint() -> void:
	if _shine <= 0.0:
		return
	for ray: Array in [[34.0, 4.5, 0.9], [19.0, 9.0, 0.55]]:
		var r: float = ray[0] * (0.4 + 0.6 * _shine)
		var w: float = ray[1] * _shine
		_glint.draw_colored_polygon(PackedVector2Array([Vector2(0, -r), Vector2(w, -w), Vector2(r, 0), Vector2(w, w), Vector2(0, r), Vector2(-w, w), Vector2(-r, 0), Vector2(-w, -w)]), Color(1.0, 0.95, 0.75, ray[2] * _shine))
