class_name Ending
extends CanvasLayer
## 첫 2~3분의 끝(기획서 12.0). 조용해짐 → 불길이 마당을 가름 → 우두머리가 드러남 → 일러스트 컷(그의 검, 그날 밤, 아이, 지금) → 제목.
## 싸움이 끝나면 play, 처음으로 돌아가면 stop 을 부릅니다. 모든 기다림은 멈춤 화면(Esc)에서 함께 멈춥니다.

const DIR := "res://assets/ending/%s.png"
const CHIEF := "res://assets/characters/chief/stand.png"
const TITLE_FONT := "res://assets/fonts/Hahmlet-Variable.ttf"
const GROUND := preload("res://assets/shaders/fire_ground.gdshader")
const SMOKE := preload("res://assets/shaders/smoke.gdshader")
const HAZE := preload("res://assets/shaders/heat_haze.gdshader")
const RING := preload("res://assets/shaders/shock_ring.gdshader")
const GLOW := preload("res://assets/shaders/fire_glow.gdshader")
const LIT := preload("res://assets/shaders/firelit.gdshader")
## 일러스트 컷(assets/ending/cut_*.png). 그리는 순서대로 적습니다. 한 장을 읽는 데 0.05초쯤 걸려, 맵을 열 때는 그 맵에 적힌 것(needs)만 읽습니다.
const CUTS := ["smile", "chief", "that_night", "child", "now", "hand", "grip", "lock", "table"]
## 마당의 끝 장면(play)이 보여 주는 컷들. 맵 json 에 적혀 있지 않아 장면을 시작하며 뒤에서 읽습니다.
const PLAYED := ["smile", "chief", "that_night", "child", "now"]
## 아이와 지금의 주인공의 두 눈 사이(화면에서 0~1).
const EYES := Vector2(0.5, 0.29)
## 대화에 맞춰 띄우는 컷의 움직임: [나타나는 초, 처음 크기, 끝 크기, 다가가는 자리]. 읽는 동안 떠 있어야 해서 아주 천천히 움직입니다.
const HELD := {
	"chief": [0.25, 1.0, 1.10, Vector2(0.30, 0.45)],
	"that_night": [0.45, 1.10, 1.0, Vector2(0.72, 0.35)],
	"child": [0.5, 1.0, 1.14, EYES],
}
const HOLD := 9.0
## 말 없이 지나가는 컷이 떠 있는 시간.
const SILENT := 2.4
## 불을 모두 풀었을 때 우두머리의 둘레에 솟는 불기둥의 수와 둘레의 크기.
const RING_FIRES := 14
const RING_WIDE := 175.0
## 대검을 놓치는 시트(drop)에서 쳐들고 버티는 장의 수. 그다음 장에서 놓치고, 두 장 뒤부터 덴 손을 듭니다(chief_sheets.py 의 DROP).
const DROP_HOLD := 6
## 감옥에서 눈을 뜰 때 누운 방향, 가까이 볼 때와 물러나 볼 때의 카메라 크기.
const LIE := Vector2(1.0, 0.0)
const WAKE_NEAR := 1.45
const WAKE_FAR := 1.3
## 불이 나타난 뒤의 하늘빛. 불이 도드라지도록 저녁보다 더 어둡습니다.
const NIGHT := Color(0.30, 0.27, 0.42)
## 불빛을 받기 전 우두머리의 그림자.
const SHADE := Color(0.06, 0.045, 0.09)
## 불빛을 받는 사람의 색.
const FIRELIT := Color(1.0, 0.8, 0.66)

var world: Fight
## 문 앞에서 불이 시작하는 자리, 불이 가로로 갈라지는 줄, 우두머리와 주인공이 서는 자리. 처음 값은 마당(hideout)의 것이고, reveal 은 우두머리가 선 자리에 맞춥니다.
var door := Vector2(960, 470)
var line_y := 780.0
var chief_at := Vector2(972, 668)
var hero_at := Vector2(960, 872)
## 지금의 마디. 시험과 다시 시작이 읽습니다. 비어 있으면 끝 장면이 아닙니다.
var beat := ""
## 제목이 게임의 끝인지. 아니면 제목 뒤에 다음 맵이 열립니다.
var last := true
## 주인공을 걷게 하는 방향과, 카메라가 볼 자리(0 이면 주인공).
var walk := Vector2.ZERO
var look := Vector2.ZERO
var zoom := 1.0

var _run := 0
var _things: Array[Node] = []
var _tweens: Array[Tween] = []
var _black := ColorRect.new()
var _shade: Tween          # 화면을 어둡게 하거나 밝히는 중(dark)
var _white := ColorRect.new()
## 일러스트 컷들(이름 → 그림이 놓일 자리). 뒤의 것이 위에 그려집니다. 그림은 _bring 이 넣습니다.
var _cuts := {}
var _asked := {}      # 뒤에서 읽고 있는 컷들
var _sparkle := CPUParticles2D.new()
var _title := Label.new()
var _again := Label.new()


func _ready() -> void:
	layer = 5
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	_white.color = Color(1.0, 0.93, 0.8)
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white.offset_top = Cinema.BAR          # 검은 띠는 번쩍이지 않습니다
	_white.offset_bottom = -Cinema.BAR
	for id: String in CUTS:
		var cut := TextureRect.new()
		cut.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		cut.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cut.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		cut.set_anchors_preset(Control.PRESET_FULL_RECT)
		cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cut)
		_cuts[id] = cut
	for id in needs(world._data):
		_bring(id)
	_make_sparkle()
	var font := FontVariation.new()
	font.base_font = load(TITLE_FONT)
	font.variation_opentype = {"wght": 600}
	_title.text = ProjectSettings.get_setting("application/config/name")
	_title.add_theme_font_override("font", font)
	_title.add_theme_font_size_override("font_size", 78)
	_title.add_theme_color_override("font_color", Color("f3d9b0"))
	_again.text = "R 처음부터 다시"
	_again.add_theme_font_size_override("font_size", 22)
	_again.add_theme_color_override("font_color", Color("9a8570"))
	for label: Label in [_title, _again]:
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(label)
	_again.offset_top = 250.0
	add_child(_white)
	for node: Control in [_black, _title, _again]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reset()


## 맵 json(data)에 적힌 일러스트 컷의 이름들: 대사 줄([누가, 말, 함께 일어나는 일])의 셋째 칸과, 장면의 cut 칸.
## 맵을 열 때 이것만 읽습니다. 로딩 화면이 다음 맵의 것을 미리 읽을 때도 씁니다.
static func needs(data: Dictionary) -> Array[String]:
	var named := _named(data)
	var out: Array[String] = []
	out.assign(CUTS.filter(func(id: String) -> bool: return named.has(id)))
	return out


static func _named(part: Variant) -> Array:
	var out := []
	if part is Dictionary:
		out.append(part.get("cut", ""))
		for line: Variant in part.get("talk", []):
			if line is Array:
				out.append_array(line.slice(2, 3))
		part = part.values()
	if part is Array:
		for inner: Variant in part:
			out.append_array(_named(inner))
	return out


## 그림을 읽어 둔 컷들. 시험이 needs 와 견줍니다.
func brought() -> Array:
	return CUTS.filter(func(id: String) -> bool: return _cuts[id].texture != null)


## 맵 json 에 적히지 않은 컷을 곧 쓸 때, 보이는 순간 멈칫하지 않게 뒤에서 미리 읽습니다.
func fetch(ids: Array) -> void:
	for id: String in ids:
		if _cuts[id].texture == null and not _asked.has(id):
			_asked[id] = true
			ResourceLoader.load_threaded_request(DIR % ("cut_" + id))


## 그림이 들어 있는 컷. 아직 읽지 않은 것이면 이 자리에서 읽습니다.
func _bring(id: String) -> TextureRect:
	var cut: TextureRect = _cuts[id]
	if cut.texture == null:
		var path := DIR % ("cut_" + id)
		cut.texture = ResourceLoader.load_threaded_get(path) if _asked.erase(id) else load(path)
	return cut


func stop() -> void:
	if beat == "":
		return
	_run += 1
	_reset()


## 다른 연출(grasp.gd, comeback.gd, lockup.gd)이 이 장면의 카메라, 검은 띠, 일러스트 컷을 빌려 쓰기 시작합니다. sec 는 띠가 덮이는 시간입니다.
func open(sec := 0.6) -> void:
	_run += 1
	beat = "lent"
	visible = true
	world.cinema.open(sec)


## 빌려 쓰던 것을 돌려주고 게임 화면으로 돌아갑니다.
func finish() -> void:
	_run += 1
	var run := _run
	look = Vector2.ZERO
	drift(1.0, 0.4)
	world.cinema.close(0.35)
	if await _wait(0.5, run):
		_reset()


func drift(size: float, sec: float) -> void:
	_tween().tween_property(self, "zoom", size, sec).set_trans(Tween.TRANS_SINE)


## 화면을 sec 초에 걸쳐 검게 덮거나(1) 걷습니다(0). 0초면 바로 바뀝니다. 이 층을 빌리지 않고(open) 불러도 보입니다.
func dark(amount: float, sec := 0.0) -> void:
	if _shade:      # 어두워지던 중이었으면 거기서 그칩니다
		_shade.kill()
	visible = true
	if sec > 0.0:
		_shade = _tween()
		_shade.tween_property(_black, "modulate:a", amount, sec)
		_shade.tween_callback(_clear)
	else:
		_black.modulate.a = amount
		_clear()


## 다 걷혔고 이 층을 빌려 쓰는 연출도 없으면 층을 끕니다.
func _clear() -> void:
	visible = beat != "" or _black.modulate.a > 0.0


## 화면이 다 덮여 아무것도 보이지 않는지.
func covered() -> bool:
	return visible and _black.modulate.a >= 1.0


## 어둠이나 일러스트가 맵을 덮고 있는지. 그동안에는 대화 창에 초상화의 상반신이 서지 않습니다(ui/dialog.gd).
func veiling() -> bool:
	return visible and (_black.modulate.a > 0.5 or CUTS.any(func(id: String) -> bool: return _cuts.has(id) and _cuts[id].visible and _cuts[id].modulate.a > 0.3))


func show_cut(id: String, fade: float, sec: float, from: float, to: float, at: Vector2) -> void:
	_sparkle.modulate.a = 1.0
	_sparkle.visible = true
	_sparkle.emitting = true
	_flash(0.8, 0.35)
	_cut(id, fade, sec, from, to, at)


func hide_cut(id: String, sec: float) -> void:
	_fade(_cuts[id], 0.0, sec)
	_fade(_sparkle, 0.0, sec)


## 떠오른 기억처럼 컷 하나가 sec 초만 스칩니다. 번쩍임도 불티도 없고, 이 층을 빌리지 않고(open) 불러도 보입니다. 그림은 그 장면의 cut 에 적어 두어야 미리 읽습니다.
func glimpse(id: String, sec: float) -> void:
	visible = true
	_cut(id, 0.06, sec + 0.4, 1.03, 1.07, Vector2(0.5, 0.5))
	var off := _tween()
	off.tween_interval(sec)
	off.tween_property(_cuts[id], "modulate:a", 0.0, 0.2)
	off.tween_callback(_clear)


## 불이 한 번 터집니다. 싸우는 동안에도 쓰므로(대검의 불을 풀 때) 다 보인 뒤에는 스스로 치웁니다.
## size 는 크기의 배수, behind 는 불기둥을 at 에 선 사람의 뒤에 둘지입니다.
func burst(at: Vector2, size := 1.0, behind := false) -> void:
	var before := _things.size()
	_burst(at, 40.0, 210.0, 1000.0 * size, -10.0 if behind else 8.0)
	var made := _things.slice(before)
	get_tree().create_timer(1.8, false).timeout.connect(func() -> void:
		for thing: Variant in made:      # 그 전에 장면이 끝나 이미 치워졌을 수 있습니다
			if is_instance_valid(thing):
				_things.erase(thing)
				thing.queue_free())


func _reset() -> void:
	beat = ""
	walk = Vector2.ZERO
	look = Vector2.ZERO
	zoom = 1.0
	visible = false
	for tween in _tweens:
		tween.kill()
	_tweens.clear()
	for thing in _things:
		if is_instance_valid(thing):
			thing.queue_free()
	_things.clear()
	_sparkle.emitting = false
	_sparkle.visible = false
	for node: Control in [_black, _white, _title, _again] + _cuts.values():
		node.modulate.a = 0.0
	_title.hide()      # 큰 글자는 처음 그리는 데 50ms 가 걸립니다. 보이지 않게만 두면, 제목과 상관없는 장면이 처음 어두워지는 순간에 그리느라 멈칫합니다
	if world and world.hero:
		world.dialog.close()
		world.cinema.stop()
		world.sky.color = world.dusk
		world.hero.figure.light(0.0)
	Sound.stop_loop()


func _tween() -> Tween:
	var tween := create_tween()
	_tweens.append(tween)
	return tween


func _fade(node: CanvasItem, alpha: float, sec: float) -> void:
	_tween().tween_property(node, "modulate:a", alpha, sec)


## sec 초를 기다립니다. 그 사이 처음으로 돌아갔으면 false.
func _wait(sec: float, run: int) -> bool:
	await get_tree().create_timer(sec, false).timeout
	return run == _run


func play() -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	visible = true
	fetch(PLAYED)
	# 1. 조용해집니다. 주인공이 안쪽 문을 보며 마당 가운데로 걸어갑니다.
	beat = "quiet"
	world.cinema.open(0.8)
	if not await _wait(0.9, run):
		return
	# 싸움을 이기고 웃습니다. 뒤에 이 웃음이 사라진 얼굴이 나옵니다.
	beat = "smile"
	_cut("smile", 0.25, 2.2, 1.0, 1.06, Vector2(0.5, 0.35))
	if not await _wait(1.7, run):
		return
	_fade(_cuts.smile, 0.0, 0.35)
	var fires: Array = await _fire_line(run)
	if fires.is_empty():
		return
	var ground: Flame = fires[0]
	var back: Flame = fires[1]
	var front: Flame = fires[2]
	# 3. 가운데 불길이 낮아지며 우두머리의 그림자가 드러납니다.
	beat = "chief"
	look = Vector2(960, line_y - 92.0)
	var chief := _chief()
	var picture: Sprite2D = chief.get_node("Picture")
	_tween().tween_property(chief, "modulate:a", 1.0, 0.8)
	for wall: Flame in [back, front]:
		_tween().tween_property(wall, "part", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	if not await _wait(1.5, run):
		return
	# 땅에 짚은 대검에 불이 붙고, 마당의 불이 모두 그 검에 답하듯 솟구칩니다.
	beat = "ignite"
	Sound.play("fire_burst", 1.0, 0.0)
	world.shake(15.0)
	var tip := chief_at + Vector2(-36, 2)
	_burst(tip, 46.0, 230.0, 1100.0)
	# 뒤에는 크게 치솟는 불, 앞에는 칼날을 핥는 불.
	for spec: Array in [[Vector2(0, -7), 34.0, 185.0], [Vector2(0, 2), 17.0, 135.0]]:
		var blade := _fire(Flame.column(Vector2.ZERO, spec[1], spec[2]), tip + spec[0])
		var burn := _tween()
		burn.tween_property(blade, "power", 1.9, 0.10)
		burn.tween_property(blade, "power", 1.0, 0.9)
	_tween().tween_property(self, "zoom", 1.2, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	look = Vector2(957, line_y - 80.0)
	for wall: Flame in [back, front]:
		var surge := _tween()
		surge.tween_property(wall, "power", 1.75, 0.16).set_ease(Tween.EASE_OUT)
		surge.tween_property(wall, "power", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	var hot := _tween()
	hot.tween_property(ground, "glow", 2.3, 0.12)
	hot.tween_property(ground, "glow", 1.0, 1.2)
	_tween().tween_property(picture, "self_modulate", FIRELIT, 0.3)
	_tween().tween_method(func(v: float) -> void: (picture.material as ShaderMaterial).set_shader_parameter("lit", v), 0.35, 1.0, 0.2)
	if not await _wait(2.6, run):
		return
	# 4. 일러스트 컷. 저 검 → 12년 전 그 검을 빼앗긴 밤 → 장갑을 안은 아이 → 자란 주인공.
	beat = "cut_chief"
	_sparkle.modulate.a = 1.0
	_sparkle.visible = true
	_sparkle.emitting = true
	_cut("chief", 0.2, 3.0, 1.0, 1.10, Vector2(0.30, 0.45))
	world.shake(6.0)
	if not await _wait(2.2, run):
		return
	beat = "cut_night"
	Sound.play("fire_burst", -4.0, 0.0)
	_cut("that_night", 0.45, 4.2, 1.10, 1.0, Vector2(0.72, 0.35))
	if not await _wait(3.4, run):
		return
	beat = "cut_child"
	_cut("child", 0.5, 5.6, 1.0, 1.14, EYES)
	if not await _wait(2.4, run):
		return
	# 같은 자리의 두 눈이 겹치며 아이가 자랍니다. 두 컷은 같은 빠르기로 다가갑니다.
	beat = "cut_now"
	var child: TextureRect = _cuts.child
	var now := _bring("now")
	now.pivot_offset = child.pivot_offset
	now.scale = child.scale
	_tween().tween_method(func(_v: float) -> void: now.scale = child.scale, 0.0, 1.0, 3.6)
	_fade(now, 1.0, 1.1)
	if not await _wait(3.0, run):
		return
	for id: String in ["chief", "that_night", "child"]:
		_cuts[id].modulate.a = 0.0
	_black.modulate.a = 1.0
	_fade(now, 0.0, 0.6)
	_fade(_sparkle, 0.0, 0.6)
	Sound.stop_loop(1.4)
	if not await _wait(1.3, run):
		return
	beat = "title"
	_title.show()
	_fade(_title, 1.0, 1.4)
	if not await _wait(2.0, run):
		return
	_fade(_again, 1.0, 0.8)


## 주인공이 제자리로 걸어가고, 불길 한 줄기가 달려와 터진 뒤 양옆으로 갈라져 벽이 됩니다.
## [땅의 불빛, 뒤쪽 불의 벽, 앞쪽 불의 벽, 연기, 아지랑이]를 돌려줍니다. 도중에 처음으로 돌아갔으면 빈 배열입니다.
func _fire_line(run: int) -> Array:
	var hero := world.hero
	beat = "walk"
	look = hero_at + Vector2(0, -130)
	var spent := 0.0
	while hero.position.distance_to(hero_at) > 12.0 and spent < 4.0:
		walk = (hero_at - hero.position).normalized() * 0.62
		await get_tree().process_frame
		if run != _run:
			return []
		if not get_tree().paused:
			spent += get_process_delta_time()
	walk = Vector2.ZERO
	hero.facing = Vector2.UP
	if not await _wait(0.8, run):
		return []
	# 2. 불길 한 줄기가 문에서 주인공 앞까지 달려옵니다.
	beat = "streak"
	Sound.play("fire_rush", 0.0, 0.0)
	world.shake(5.0)
	_tween().tween_property(world.sky, "color", NIGHT, 0.6)
	var ground := _fire(Flame.sheet(GROUND, Vector2(1640, 620), Vector2(-820, -420)), Vector2(door.x, line_y), world.floor_layer())
	_tween().tween_property(ground, "run", line_y - door.y, 0.42)
	var streak: Array[Flame] = []
	var steps := 14
	for i in steps:
		var near := (i + 1) / float(steps)
		var at := Vector2(door.x + sin(lerpf(door.y, line_y, near) * 0.03) * 10.0, lerpf(door.y, line_y, near))
		var column := _fire(Flame.column(at, lerpf(26.0, 46.0, near), lerpf(80.0, 150.0, near)), at)
		streak.append(column)
		var swell := _tween()
		swell.tween_property(column, "power", 1.5, 0.07)
		swell.tween_property(column, "power", 0.75, 0.35)
		_sparks(at, 9, 260.0, 0.7)
		world.shake(3.0 + 6.0 * near)
		if not await _wait(0.03, run):
			return []
	# 주인공 앞에서 터집니다. 주인공이 몸을 젖히며 물러섭니다.
	hero.shove(Vector2.DOWN, 72.0)
	hero.enter("hurt")
	world.dust(hero.position, 14)
	world.shake(17.0)
	Sound.play("fire_burst", 0.0, 0.0)
	Sound.loop("fire_loop", -6.0)
	_tween().tween_method(hero.figure.light, 1.0, 0.55, 0.9)
	_burst(Vector2(door.x, line_y), 90.0, 300.0, 900.0)
	# 불이 양옆으로 갈라져 마당을 가릅니다.
	beat = "split"
	var back := _fire(Flame.wall(Vector2.ZERO, 1640, 205, 1.0), Vector2(door.x, line_y - 16.0))
	var front := _fire(Flame.wall(Vector2.ZERO, 1640, 150, 0.0), Vector2(door.x, line_y + 6.0))
	var smoke := _fire(Flame.sheet(SMOKE, Vector2(1640, 520), Vector2(-820, -540)), Vector2(door.x, line_y - 20.0))
	var haze := _fire(Flame.sheet(HAZE, Vector2(1640, 420), Vector2(-820, -440)), Vector2(door.x, line_y))
	haze.z_index = 1
	var spread := _tween().set_parallel()
	for wall: Flame in [back, front]:
		wall.power = 1.0
		spread.tween_property(wall, "reach", 900.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	spread.tween_property(ground, "reach", 900.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	spread.tween_property(smoke, "power", 1.0, 1.4).set_delay(0.3)
	spread.tween_property(haze, "power", 1.0, 0.6)
	for i in 8:
		for side: float in [-1.0, 1.0]:
			_sparks(Vector2(door.x + side * (i + 1) * 88.0, line_y), 12, 340.0, 0.9)
		if not await _wait(0.05, run):
			return []
	for i in streak.size():
		_tween().tween_property(streak[i], "power", 0.0, 0.5 + 0.04 * i)
	_tween().tween_property(ground, "cool", 1.0, 1.1)
	_embers()
	if not await _wait(0.8, run):
		return []
	return [ground, back, front, smoke, haze]


## 공터에서 우두머리가 처음 드러나는 연출(기획서 4.7.1 의 12). 불길이 달려와 공터를 가르고, 갈라진 불 사이로 우두머리가 보인 뒤 불이 잦아듭니다.
## talk 는 그 자리에서 나누는 대화입니다(맵 json 의 싸움의 talk: [[누가, 말, 함께 띄울 컷]]. 말이 비어 있으면 컷만 잠깐 보입니다).
## 대화가 있으면 끝나자마자 싸움이 시작되고, 없으면 조작이 돌아온 뒤 평소대로(다가가면) 시작됩니다.
func reveal(chief: Chief, talk: Array = []) -> void:
	_run += 1
	var run := _run
	chief_at = chief.position
	door = chief_at + Vector2(0, -210)
	line_y = chief_at.y + 112.0
	hero_at = chief_at + Vector2(-12, 204)
	visible = true
	world.over = true
	beat = "quiet"
	world.cinema.open(0.8)
	if not await _wait(1.3, run):
		return
	var lamp := Flame.light(1500.0, 0.0, Color("ff8a3a"))       # 어두운 굴에서는 불이 둘레와 사람을 함께 비춥니다
	lamp.position = Vector2(door.x, line_y)
	world.floor_layer().add_child(lamp)
	_things.append(lamp)
	var fires: Array = await _fire_line(run)
	if fires.is_empty():
		return
	_tween().tween_property(lamp, "energy", 1.3, 0.5)
	beat = "chief"
	look = Vector2(chief_at.x, line_y - 92.0)
	chief.unveil()
	for wall: Flame in [fires[1], fires[2]]:
		_tween().tween_property(wall, "part", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	if not await _wait(2.6 if talk.is_empty() else 1.9, run):
		return
	if not talk.is_empty():
		beat = "talk"
		# 대화 창이 화면 아래를 가리므로, 검은 띠와 대화 창 사이에 두 사람이 모두 들어오게 카메라를 내립니다
		var clear := (Cinema.BAR + world.dialog.place().position.y) * 0.5
		look = Vector2(chief_at.x, (chief.position.y - chief.head + world.hero.position.y) * 0.5 + (get_viewport().get_visible_rect().size.y * 0.5 - clear) / world.scale_at(zoom))
		if not await _talk(talk, run):
			return
	beat = "calm"
	for fire: Flame in [fires[1], fires[2], fires[3], fires[4]]:
		_tween().tween_property(fire, "power", 0.0, 1.3)
	_tween().tween_property(fires[0], "modulate:a", 0.0, 1.3)
	_tween().tween_property(lamp, "energy", 0.0, 1.3)
	_tween().tween_property(world.sky, "color", world.dusk, 1.3)
	_tween().tween_method(world.hero.figure.light, 0.55, 0.0, 1.1)
	Sound.stop_loop(1.3)
	if not await _wait(1.5, run):
		return
	look = Vector2.ZERO
	world.cinema.close()
	if not await _wait(0.7, run):
		return
	_reset()
	world.over = false
	if not talk.is_empty():
		chief.awake = true


## 감옥에서 눈을 뜨는 장면(기획서 4.7.2). 어둠이 걷히면 주인공이 누워 있고, 철창 밖의 동행과 대화 창으로 말을 나눕니다.
## scene 은 맵 json 의 wake 입니다: come(일어나 다가설 자리), key(동행이 문을 열러 서는 자리), talk [[누가, 말, 말하기 전에 일어나는 일]].
## 일어나는 일: rise(주인공이 일어남), come(철창 앞으로 다가섬), unlock(동행이 문을 엶), hush(배경음악이 잦아들고 다가감), loud(돌아옴).
func wake(scene: Dictionary) -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var guest := world.guest
	var come := Vector2(scene.come[0], scene.come[1])
	var home := guest.position
	var lying := maxi(hero.figure.columns("down"), 1) - 1
	visible = true
	world.over = true
	beat = "wake"
	_black.modulate.a = 1.0
	world.cinema.open(0.0)
	hero.facing = LIE
	hero.staged = "down"
	hero.staged_frame = lying
	# 검은 띠와 대화 창 사이에 누운 자리, 다가설 자리, 동행이 모두 들어오게 잡습니다
	var top := minf(hero.position.y, come.y) - 170.0
	var bottom := maxf(home.y, scene.key[1]) + 16.0
	var clear := (Cinema.BAR + world.dialog.place().position.y) * 0.5
	var frame := func(size: float) -> Vector2:
		return Vector2((minf(hero.position.x, come.x) + home.x) * 0.5, (top + bottom) * 0.5 + (get_viewport().get_visible_rect().size.y * 0.5 - clear) / world.scale_at(size))
	zoom = WAKE_NEAR
	look = frame.call(zoom)
	world.cut_to(look)
	if not await _wait(1.2, run):
		return
	_fade(_black, 0.0, 2.6)
	if not await _wait(3.0, run):
		return
	beat = "talk"
	for line: Array in scene.talk:
		match line[2] if line.size() > 2 else "":
			"rise":
				world.dialog.close()
				_tween().tween_method(func(x: float) -> void: hero.staged_frame = roundi(lying * (1.0 - x)), 0.0, 1.0, 0.75)
				_tween().tween_method(_zoom_to.bind(frame), zoom, WAKE_FAR, 1.2).set_trans(Tween.TRANS_SINE)
				if not await _wait(0.8, run):
					return
				hero.staged = ""
				hero.facing = (home - hero.position).normalized()
				hero.enter("idle")
				if not await _wait(0.5, run):
					return
			"come":
				world.dialog.close()
				var left := 3.0
				while hero.position.distance_to(come) > 9.0 and left > 0.0:
					walk = (come - hero.position).normalized()
					left -= get_process_delta_time()
					await get_tree().process_frame
					if run != _run:
						return
				walk = Vector2.ZERO
				hero.facing = (home - hero.position).normalized()
			"unlock":
				world.dialog.close()
				guest.go(Vector2(scene.key[0], scene.key[1]))
				if not await _wait(0.8, run):
					return
				Sound.play("jail_unlock" if Sound.has("jail_unlock") else "gate", 0.0, 0.0)
				world.shake(3.0)
				if not await _wait(0.55, run):
					return
				world.set_door(true)
				if Sound.has("jail_door"):
					Sound.play("jail_door", 5.0, 0.0)      # 녹음이 작아 올려 틉니다
				if not await _wait(0.9, run):
					return
				guest.go(home, Vector2.LEFT)
				if not await _wait(0.8, run):
					return
			"hush":
				Sound.soften(-10.0)
				_tween().tween_method(_zoom_to.bind(frame), zoom, WAKE_NEAR, 1.4).set_trans(Tween.TRANS_SINE)
			"loud":
				Sound.soften(0.0)
				_tween().tween_method(_zoom_to.bind(frame), zoom, WAKE_FAR, 1.0).set_trans(Tween.TRANS_SINE)
		world.dialog.say(line[0], line[1])
		while not world.dialog.passed:
			await get_tree().process_frame
			if run != _run:
				return
	world.dialog.close()
	beat = "free"
	_tween().tween_property(self, "zoom", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	look = Vector2.ZERO
	world.cinema.close()
	if not await _wait(0.8, run):
		return
	_reset()
	world.over = false
	guest.following = true


## 눈을 뜨는 장면의 카메라 크기를 바꾸며, 대화 창 위에 사람들이 그대로 들어오게 볼 자리를 함께 옮깁니다.
func _zoom_to(size: float, frame: Callable) -> void:
	zoom = size
	look = frame.call(size)


## 우두머리가 무릎을 꿇은 뒤의 연출(기획서 4.7.1 의 7과 "압도하는 연출"). 그제야 대검의 불을 모두 풀어 놓고, 주인공은 다가가지 못하며,
## 한 번 막지만 날아가 정신을 잃습니다. 어두워진 뒤 철창 닫히는 소리가 나고 제목이 뜹니다.
## talk 는 맵 json 의 싸움의 overpower 입니다: at(장면을 펼칠 자리. 우두머리가 서는 곳), win(이긴 줄 안 주인공), unleash(불을 풀기 전의 우두머리), last(정신을 잃는 주인공이 듣는 말), to(제목 뒤에 이어질 맵. 없으면 제목에서 끝남).
func overpower(chief: Chief, talk: Dictionary) -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	visible = true
	world.over = true
	# 우두머리에게서 주인공 쪽. 겹쳐 서 있었으면 화면 아래쪽으로 봅니다.
	var away := hero.position - chief.position
	away = away.normalized() if away.length() > 24.0 else Vector2.DOWN
	# 1. 무릎을 꿇습니다. 조용해지고, 이긴 줄 압니다.
	beat = "kneel"
	world.cinema.open(0.8)
	Sound.stop_music(1.8)
	hero.facing = -away
	chief.burning = true
	look = (chief.position + hero.position) * 0.5 + Vector2(0, -70)
	if not await _wait(1.5, run):
		return
	if talk.has("at"):
		# 싸움이 어디서 끝났든, 잠깐 어두워졌다가 공터 가운데에서 이어집니다. 우두머리가 위, 주인공이 아래에 섭니다(첫 만남과 같은 자리).
		_fade(_black, 1.0, 0.35)
		if not await _wait(0.5, run):
			return
		away = Vector2.DOWN
		chief.position = Vector2(talk.at[0], talk.at[1])
		chief.facing = away
		chief.act("kneel", Figure.frames(chief.kind, "kneel") - 1)
		hero.position = chief.position + away * 150.0
		hero.slide = Vector2.ZERO
		hero.enter("idle")
		hero.facing = -away
		look = (chief.position + hero.position) * 0.5 + Vector2(0, -70)
		world.cut_to(look)
		_fade(_black, 0.0, 0.6)
	_tween().tween_property(self, "zoom", 1.15, 1.8).set_trans(Tween.TRANS_SINE)
	if not await _wait(1.3, run):
		return
	if not await _talk(talk.get("win", []), run):
		return
	# 2. 무릎 꿇은 채 대검의 불을 모두 풉니다. 땅이 달아오르며 떨리다가 터집니다.
	beat = "unleash"
	look = chief.position + Vector2(0, -80)
	if not await _wait(0.6, run):
		return
	if not await _talk(talk.get("unleash", []), run):
		return
	Sound.play("fire_rush", -4.0, 0.0)
	world.scars.crack(chief.position, away, 170.0, true)
	for i in 12:
		world.shake(2.0 + i * 1.3)
		_sparks(chief.position + Vector2(randf_range(-60, 60), randf_range(-20, 24)), 7, 230.0, 0.6)
		if not await _wait(0.085, run):
			return
	Sound.play("fire_burst", 2.0, 0.0)
	Sound.loop("fire_loop", -3.0)
	world.shake(24.0)
	world.freeze(0.1)
	_flash(0.75, 0.5)
	_tween().tween_property(world.sky, "color", NIGHT, 0.4)
	_tween().tween_property(self, "zoom", 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)      # 불이 터지며 화면이 물러납니다
	var lamp := Flame.light(1700.0, 0.0, Color("ff8a3a"))
	lamp.position = chief.position
	world.floor_layer().add_child(lamp)
	_things.append(lamp)
	_tween().tween_property(lamp, "energy", 1.5, 0.25)
	_burst(chief.position, 80.0, 380.0, 1500.0)
	# 우두머리의 둘레에 불기둥이 둥글게 솟습니다
	var ring: Array[Flame] = []
	for i in RING_FIRES:
		var turn := TAU * i / RING_FIRES
		var at := chief.position + Vector2(cos(turn), sin(turn) * Rules.SQUASH) * RING_WIDE
		var column := _fire(Flame.column(Vector2.ZERO, 34.0, randf_range(150.0, 215.0)), at)
		ring.append(column)
		var swell := _tween()
		swell.tween_property(column, "power", 1.8, 0.1).set_delay(0.02 * i)
		swell.tween_property(column, "power", 0.95, 0.6)
	door = chief.position
	line_y = chief.position.y
	_embers()
	var far := hero.position.distance_to(chief.position)
	hero.shove(away, maxf(130.0, RING_WIDE + 150.0 - far))
	hero.enter("hurt")
	world.dust(hero.position, 14)
	_tween().tween_method(hero.figure.light, 1.0, 0.55, 0.9)
	# 대검을 짚고 천천히 일어섭니다
	var bent := Figure.frames(chief.kind, "kneel") - 1
	_tween().tween_method(func(x: float) -> void: chief.act("kneel", bent - int(x * bent)), 0.0, 1.0, 0.9).set_delay(0.5)
	if not await _wait(1.7, run):
		return
	chief.act("idle", 0)
	chief.facing = away
	# 3. 주인공은 다가가지 못합니다. 한 걸음 내딛자 열기가 다시 밀어냅니다.
	beat = "heat"
	look = (chief.position + hero.position) * 0.5 + Vector2(0, -100)      # 두 사람이 위아래의 검은 띠 사이에 모두 들어옵니다
	walk = -away * 0.4
	if not await _wait(0.7, run):
		return
	walk = Vector2.ZERO
	Sound.play("fire_burst", -3.0, 0.0)
	world.shake(13.0)
	_burst(chief.position, 46.0, 240.0, 1200.0)
	for column in ring:
		var surge := _tween()
		surge.tween_property(column, "power", 1.7, 0.12)
		surge.tween_property(column, "power", 0.9, 0.7)
	hero.facing = -away
	hero.shove(away, 105.0)
	hero.enter("hurt")
	world.dust(hero.position, 10)
	if not await _wait(1.1, run):
		return
	# 4. 우두머리가 제 불을 헤치고 걸어옵니다
	beat = "stalk"
	var reach := hero.position - away * 122.0
	var sec := clampf(chief.position.distance_to(reach) / 105.0, 1.0, 2.6)
	chief.act("walk")
	_tween().tween_property(chief, "position", reach, sec)
	_tween().tween_property(self, "zoom", 1.25, sec).set_trans(Tween.TRANS_SINE)
	_tween().tween_property(lamp, "position", reach, sec)
	look = hero.position - away * 60.0 + Vector2(0, -80)
	for column in ring:
		_tween().tween_property(column, "power", 0.6, sec)
	var walked := 0.0
	while walked < sec:
		world.shake(4.5)
		Sound.play("chief_land", -14.0)
		world.dust(chief.position, 4)
		if not await _wait(0.42, run):
			return
		walked += 0.42
	# 5. 내려찍기와, 평범한 칼로 한 번의 막기
	beat = "clash"
	var cells := Figure.frames(chief.kind, "slam")
	Sound.play("warn", -2.0, 0.02)
	_tween().tween_method(func(x: float) -> void: chief.act("slam", mini(int(x * 3.0), 2)), 0.0, 1.0, 0.42)
	if not await _wait(0.78, run):
		return
	hero.facing = -away
	hero.press("attack")
	if not await _wait(maxf(0.0, hero.blows[0].hit - 0.06), run):
		return
	_tween().tween_method(func(x: float) -> void: chief.act("slam", 3 + mini(int(x * (cells - 5)), cells - 6)), 0.0, 1.0, 0.1)
	if not await _wait(0.1, run):
		return
	var met := hero.position - away * 46.0
	Sound.play("chief_slam", 2.0, 0.0)
	Sound.play("hit_heavy", 0.0, 0.0)
	world.freeze(0.3)
	world.shake(28.0)
	_flash(0.9, 0.4)
	_sparks(met + Vector2(0, -62), 52, 580.0, 0.9)
	_burst(met, 40.0, 210.0, 1000.0)
	world.scars.crack(met, away, 210.0, true)
	if not await _wait(0.32, run):
		return
	# 6. 날아가 정신을 잃습니다
	beat = "fly"
	hero.shove(away, 330.0)
	hero.enter("hurt")
	Sound.play("hurt")
	world.dust(hero.position, 12)
	look = Vector2.ZERO
	_tween().tween_property(self, "zoom", 1.0, 0.5)
	chief.act("slam", cells - 3)
	if not await _wait(0.5, run):
		return
	hero.enter("down")
	Sound.play("fall", -2.0)
	world.dust(hero.position, 16)
	world.shake(8.0)
	_tween().tween_method(hero.figure.light, 0.55, 0.2, 1.2)
	if not await _wait(1.3, run):
		return
	# 7. 대검을 뽑아 들고, 쓰러진 소년에게 걸어갑니다. 둘레의 불이 잦아듭니다.
	beat = "burn"
	look = chief.position + Vector2(0, -90)
	chief.act("slam", cells - 2)
	if not await _wait(0.35, run):
		return
	chief.act("idle", 0)
	for column in ring:
		_tween().tween_property(column, "power", 0.0, 1.8)
	_tween().tween_property(lamp, "energy", 0.6, 1.8)
	Sound.stop_loop(2.2)
	if not await _wait(0.5, run):
		return
	var over_him := hero.position - away * 172.0      # 떨어뜨린 대검이 소년의 몸과 겹치지 않을 만큼 떨어져 섭니다
	sec = clampf(chief.position.distance_to(over_him) / 105.0, 0.5, 3.2)
	chief.act("walk")
	_tween().tween_property(chief, "position", over_him, sec)
	_tween().tween_property(lamp, "position", over_him, sec)
	look = over_him + Vector2(0, -60)
	walked = 0.0
	while walked < sec:
		world.shake(3.5)
		Sound.play("chief_land", -16.0)
		if not await _wait(minf(0.42, sec - walked), run):
			return
		walked += 0.42
	chief.act("idle", 0)
	if not await _wait(0.6, run):
		return
	# 8. 불을 다 푼 대검이 너무 달아올라 쥐고 있을 수 없습니다. 쳐든 채 버티다 놓치고, 덴 손을 들어 봅니다.
	beat = "drop"
	if Figure.sheet(chief.kind, "drop") != null:
		_tween().tween_property(self, "zoom", 1.3, 0.8).set_trans(Tween.TRANS_SINE)
		look = chief.position + Vector2(0, -25)      # 발밑의 대검과 쓰러진 소년까지 함께 보입니다
		Sound.play("fire_rush", -6.0, 0.0)
		chief.flash()
		_tween().tween_method(func(x: float) -> void: chief.act("drop", mini(int(x * DROP_HOLD), DROP_HOLD - 1)), 0.0, 1.0, 0.9)
		for i in 6:
			world.shake(2.0 + i)
			_sparks(chief.position + Vector2(randf_range(10, 44), randf_range(-190, -130)), 5, 160.0, 0.5)
			if not await _wait(0.15, run):
				return
		chief.act("drop", DROP_HOLD)
		if not await _wait(0.09, run):
			return
		chief.act("drop", DROP_HOLD + 1)
		Sound.play("chief_drop", 0.0, 0.0)
		world.shake(9.0)
		world.dust(chief.position + Vector2(0, 16), 8)
		_sparks(chief.position + Vector2(0, 10), 14, 220.0, 0.6)
		if not await _wait(0.12, run):
			return
		chief.act("drop", DROP_HOLD + 2)
		if not await _wait(0.7, run):
			return
		var last := Figure.frames(chief.kind, "drop") - 1
		_tween().tween_method(func(x: float) -> void: chief.act("drop", DROP_HOLD + 3 + int(x * (last - DROP_HOLD - 3))), 0.0, 1.0, 1.0)
		if not await _wait(1.7, run):
			return
	# 9. 덴 손의 일러스트 위로 마지막 말이 나옵니다. 그대로 어두워지고, 어둠 속에서 철창이 닫히며 제목이 뜹니다.
	beat = "hand"
	_sparkle.modulate.a = 1.0
	_sparkle.visible = true
	_sparkle.emitting = true
	_cut(talk.cut, 0.35, HOLD, 1.0, 1.08, Vector2(0.70, 0.50))       # 덴 손 쪽으로 천천히 다가갑니다
	if not await _wait(1.3, run):
		return
	if not await _say(talk.get("last", []), run):
		return
	beat = "dark"
	_black.modulate.a = 1.0
	_fade(_cuts[talk.cut], 0.0, 1.1)
	_fade(_sparkle, 0.0, 1.1)
	if not await _wait(2.0, run):
		return
	_sparkle.emitting = false
	beat = "gate"
	Sound.play("gate", 2.0, 0.0)
	if not await _wait(1.9, run):
		return
	last = not talk.has("to")
	beat = "title"
	_title.show()
	_fade(_title, 1.0, 1.4)
	if not await _wait(2.0 if last else 4.0, run):
		return
	if not last:
		# 제목이 사라진 어둠 속에서 다음 맵(지하감옥)이 이어집니다. 짐은 그대로이고 체력은 채워 줍니다
		_fade(_title, 0.0, 1.2)
		if not await _wait(1.8, run):
			return
		world.passage.carry(talk.to, Rules.HERO.hp)
		return
	_fade(_again, 1.0, 0.8)


## 화면이 하얗게 번쩍입니다.
func _flash(alpha: float, sec: float) -> void:
	_white.modulate.a = alpha
	_fade(_white, 0.0, sec)


## 대화 창으로 말을 하나씩 보여 주고, 말에 딸린 컷을 그 뒤에 띄웁니다. 플레이어가 누르면 넘어갑니다.
func _talk(lines: Array, run: int) -> bool:
	var shown := ""
	for line: Array in lines:
		var cut: String = line[2] if line.size() > 2 else ""
		if cut != shown:
			if cut == "":
				await _cuts_off(run)
			elif cut == "now" and shown == "child":
				# 같은 자리의 두 눈이 겹치며 아이가 자랍니다. 두 컷은 같은 빠르기로 다가갑니다.
				var child: TextureRect = _cuts.child
				var now := _bring("now")
				now.pivot_offset = child.pivot_offset
				now.scale = child.scale
				_tween().tween_method(func(_v: float) -> void: now.scale = child.scale, 0.0, 1.0, HOLD)
				_fade(now, 1.0, 1.1)
			else:
				var move: Array = HELD[cut]
				if shown == "":
					_sparkle.modulate.a = 1.0
					_sparkle.visible = true
					_sparkle.emitting = true
					world.shake(6.0)
				_cut(cut, move[0], HOLD, move[1], move[2], move[3])
			shown = cut
			if run != _run:
				return false
		if line[1] == "":
			world.dialog.close()
			if not await _wait(SILENT, run):
				return false
			continue
		world.dialog.say(line[0], line[1])
		while not world.dialog.passed:
			await get_tree().process_frame
			if run != _run:
				return false
	world.dialog.close()
	if shown != "":
		await _cuts_off(run)
	return run == _run


## 컷이나 장면을 그대로 둔 채 대화 창으로 말만 합니다. 플레이어가 누르면 넘어갑니다.
func _say(lines: Array, run: int) -> bool:
	for line: Array in lines:
		world.dialog.say(line[0], line[1])
		while not world.dialog.passed:
			await get_tree().process_frame
			if run != _run:
				return false
	world.dialog.close()
	return run == _run


## 떠 있는 컷을 모두 걷고 게임 화면으로 돌아옵니다.
func _cuts_off(run: int) -> void:
	var top := ""
	for id: String in CUTS:
		if _cuts[id].modulate.a > 0.0:
			top = id
	for id: String in CUTS:
		if id != top:
			_cuts[id].modulate.a = 0.0
	if top != "":
		_fade(_cuts[top], 0.0, 0.6)
		_fade(_sparkle, 0.0, 0.6)
		await _wait(0.6, run)
	_sparkle.emitting = false


## 컷 하나를 fade 초 동안 띄우고, sec 초 동안 크기를 from 에서 to 로 바꿉니다. at 은 다가가는 자리(0~1).
func _cut(id: String, fade: float, sec: float, from: float, to: float, at: Vector2) -> void:
	var cut := _bring(id)
	cut.pivot_offset = cut.size * at
	cut.scale = Vector2.ONE * from
	_tween().tween_property(cut, "scale", Vector2.ONE * to, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade(cut, 1.0, fade)


## 컷 위로 날리는 불티.
func _make_sparkle() -> void:
	_sparkle.position = Vector2(640, 760)
	_sparkle.amount = 46
	_sparkle.lifetime = 4.5
	_sparkle.preprocess = 4.0
	_sparkle.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparkle.emission_rect_extents = Vector2(760, 20)
	_sparkle.direction = Vector2(0.35, -1)
	_sparkle.spread = 22.0
	_sparkle.gravity = Vector2(18, -26)
	_sparkle.initial_velocity_min = 60.0
	_sparkle.initial_velocity_max = 170.0
	_sparkle.scale_amount_min = 2.0
	_sparkle.scale_amount_max = 6.0
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sparkle.material = add
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.72, 0.3, 0.9))
	ramp.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	_sparkle.color_ramp = ramp
	add_child(_sparkle)


## 불 한 겹을 자리에 놓습니다. layer 를 주지 않으면 사람과 앞뒤로 정렬됩니다.
func _fire(fire: Flame, at: Vector2, layer_ := world.people_layer()) -> Flame:
	fire.position = at
	layer_.add_child(fire)
	_things.append(fire)
	return fire


## 한 번 크게 터지는 불: 섬광, 불기둥, 땅을 훑는 충격파, 튀는 불티.
func _burst(at: Vector2, half_width: float, tall: float, wide: float, down := 8.0) -> void:
	var pillar := _fire(Flame.column(Vector2.ZERO, half_width, tall), at + Vector2(0, down))
	var rise := _tween()
	rise.tween_property(pillar, "power", 1.35, 0.09).set_ease(Tween.EASE_OUT)
	rise.tween_property(pillar, "power", 0.0, 0.65).set_trans(Tween.TRANS_SINE)
	var area := Vector2(wide, wide * 0.77 * 0.62)
	var ring := _fire(Flame.sheet(RING, area, -area * 0.5), at, world.floor_layer())
	_tween().tween_property(ring, "k", 1.0, 0.85)
	var flash_area := Vector2(wide, wide * 0.8)
	var flash := _fire(Flame.sheet(GLOW, flash_area, -flash_area * 0.5 - Vector2(0, tall * 0.3)), at)
	flash.z_index = 2
	flash._put("gain", 1.5)
	_tween().tween_method(func(v: float) -> void: flash._put("strength", v), 1.0, 0.0, 0.42)
	_sparks(at, 90, 620.0, 1.5)


## 한 번 튀는 불티.
func _sparks(at: Vector2, count: int, speed: float, sec: float) -> void:
	var sparks := _particles(at, count, sec)
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.spread = 70.0
	sparks.gravity = Vector2(0, 420)
	sparks.damping_min = 40.0
	sparks.damping_max = 160.0
	sparks.initial_velocity_min = speed * 0.2
	sparks.initial_velocity_max = speed
	sparks.scale_amount_min = 1.0
	sparks.scale_amount_max = 3.5


func _particles(at: Vector2, count: int, sec: float) -> CPUParticles2D:
	var out := CPUParticles2D.new()
	out.position = at
	out.z_index = 1
	out.amount = count
	out.lifetime = sec
	out.lifetime_randomness = 0.6
	out.direction = Vector2.UP
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	out.material = add
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(1, 0.95, 0.7), Color(1, 0.62, 0.15), Color(0.9, 0.2, 0.03, 0.9), Color(0.3, 0.02, 0, 0)])
	out.color_ramp = ramp
	world.people_layer().add_child(out)
	_things.append(out)
	return out


func _chief() -> Node2D:
	var chief := Node2D.new()
	chief.position = chief_at
	chief.modulate.a = 0.0
	var picture := Sprite2D.new()
	picture.name = "Picture"
	picture.self_modulate = SHADE
	var mat := ShaderMaterial.new()
	mat.shader = LIT
	mat.set_shader_parameter("from", Vector2(0, 3))
	mat.set_shader_parameter("lit", 0.35)
	picture.material = mat
	picture.texture = load(CHIEF)
	picture.centered = false
	picture.offset = Vector2(-66, -188)
	# 발밑 그림자와, 땅에 짚은 대검이 비추는 빛.
	var shadow := Polygon2D.new()
	var oval := PackedVector2Array()
	for i in 20:
		oval.append(Vector2(cos(TAU * i / 20.0) * 34.0, sin(TAU * i / 20.0) * 13.0))
	shadow.polygon = oval
	shadow.color = Color(0.03, 0.02, 0.05, 0.45)
	chief.add_child(shadow)
	chief.add_child(picture)
	world.people_layer().add_child(chief)
	_things.append(chief)
	# 숨 쉬는 만큼만 아주 조금 움직입니다.
	var breath := _tween().set_loops()
	breath.tween_property(picture, "scale:y", 1.012, 1.3).set_trans(Tween.TRANS_SINE)
	breath.tween_property(picture, "scale:y", 1.0, 1.5).set_trans(Tween.TRANS_SINE)
	return chief


## 불길 위로 계속 날리는 불티. 멀리 작은 것과, 화면 가까이 크게 흐린 것 두 겹입니다.
func _embers() -> void:
	for close in [false, true]:
		var embers := _particles(Vector2(door.x, line_y + (60.0 if close else 0.0)), 18 if close else 220, 2.8)
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		embers.emission_rect_extents = Vector2(740, 14)
		embers.spread = 30.0
		embers.gravity = Vector2(26, -70)
		embers.initial_velocity_min = 40.0
		embers.initial_velocity_max = 190.0
		embers.tangential_accel_min = -60.0
		embers.tangential_accel_max = 60.0
		embers.scale_amount_min = 4.0 if close else 1.5
		embers.scale_amount_max = 7.0 if close else 4.0
		if close:
			embers.modulate.a = 0.45
