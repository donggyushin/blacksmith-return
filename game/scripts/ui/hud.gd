class_name Hud
extends CanvasLayer
## 싸우는 동안의 화면: 왼쪽 위의 체력, 오른쪽 아래의 행동 아이콘(누를 키를 함께 적음), 가운데 글.
## 칸(SLOTS)은 행동 이름으로 이어집니다. 기술이나 아이템이 생기면 여기에 칸을 더합니다.

const ART := "res://assets/ui/%s.png"
const GOLD := Color("e8c27a")
const INK := Color("f7efdf")
const SHADOW := Color(0.02, 0.01, 0.03, 0.42)
## at 은 오른쪽 아래 모서리에서 잰 버튼의 가운데, frame 은 틀, hole 은 틀 안쪽 빈 자리의 반지름.
const SLOTS := [
	{"id": "attack", "key": "Q", "at": Vector2(-98, -104), "frame": "button_big", "hole": 34.0},
	{"id": "roll", "key": "Space", "at": Vector2(-196, -74), "frame": "button_small", "hole": 17.0},
	{"id": "slot_1", "key": "1", "at": Vector2(-184, -164), "frame": "button_small", "hole": 17.0, "quick": 0},
	{"id": "slot_2", "key": "2", "at": Vector2(-116, -214), "frame": "button_small", "hole": 17.0, "quick": 1},
	{"id": "bag", "key": "I", "at": Vector2(-54, -662), "frame": "button_small", "hole": 17.0},
]
## 왼쪽 위의 체력: 초상화 판(tools/art/hud_art.py 의 plate)을 놓을 자리, 그 오른쪽으로 뻗는 막대의 크기, 그 밑의 동행의 판.
const HEALTH_AT := Vector2(16, 14)
const BAR := Vector2(168, 10)
const MATE_AT := Vector2(22, 70)
const DARK := Color("1a1216")

var world: Fight
var _face := Control.new()
var _title := Label.new()
var _shade := ColorRect.new()
var _lag := 1.0
var _red := 0.0
var _boss_lag := 1.0
var _boss_in := 0.0       # 우두머리의 체력 칸이 나타난 정도(0~1)
var _toasts: Array[Dictionary] = []
var _press := {}          # 행동 이름 → 눌린 느낌(1 → 0)
var _art := {}
var _cap_box := StyleBoxTexture.new()
var _body: FontVariation
var _strong: FontVariation


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # 가방에서 쓴 것이 뒤의 체력과 칸에도 바로 보이게
	_body = Coach.font(500)
	_strong = Coach.font(700)
	for id: String in ["plate_hero", "plate_reed", "button_big", "button_small", "icon_attack", "icon_roll", "icon_bag"]:
		_art[id] = load(ART % id)
	_cap_box = key_box("key_small", 8, 7, 11)
	_shade.color = Color(0.03, 0.02, 0.03, 0.0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	add_child(_face)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.03, 0.9))
	_title.add_theme_constant_override("outline_size", 8)
	_title.add_theme_font_size_override("font_size", 33)
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_title)


## 키 모양의 틀. 글자가 길면 가운데만 늘어납니다.
static func key_box(art: String, side: int, top: int, low: int) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(ART % art)
	box.texture_margin_left = side
	box.texture_margin_right = side
	box.texture_margin_top = top
	box.texture_margin_bottom = low
	return box


func title(text: String, shade := 0.0) -> void:
	_title.text = text
	create_tween().tween_property(_shade, "color:a", shade, 0.5)


func hurt() -> void:
	_red = 1.0


## 그 행동을 했습니다. 아이콘이 눌렸다 돌아옵니다.
func pressed(id: String) -> void:
	_press[id] = 1.0


## 주운 것을 잠깐 알립니다.
func toast(id: String, amount: int) -> void:
	_toasts.append({"icon": Items.icon(id), "text": "%s +%d" % [Items.label(id), amount], "t": 0.0})


## 화면 가운데 위에 잠깐 뜨는 알림. art 는 화면 틀의 그림 이름입니다.
func notice(art: String, text: String) -> void:
	_toasts.append({"icon": _art[art], "text": text, "t": 0.0})


func _process(delta: float) -> void:
	for note: Dictionary in _toasts.duplicate():
		note.t += delta
		if note.t > 2.4:
			_toasts.erase(note)
	var now: float = world.hero.hp / Rules.HERO.hp
	_lag = maxf(now, move_toward(_lag, now, delta * 0.5))
	_red = maxf(0.0, _red - delta * 2.5)
	var chief := world.chief()
	_boss_in = move_toward(_boss_in, 1.0 if chief != null and world.fighting else 0.0, delta * 2.5)
	if chief != null and _boss_in > 0.0:
		var left: float = chief.hp / Rules.CHIEF.hp
		_boss_lag = maxf(left, move_toward(_boss_lag, left, delta * 0.3))
	else:
		_boss_lag = 1.0
	for id: String in _press:
		_press[id] = maxf(0.0, _press[id] - delta * 6.0)
	_face.queue_redraw()


func _paint() -> void:
	_health()
	_boss()
	for slot: Dictionary in SLOTS:
		if world.packed or not (slot.id == "bag" or slot.has("quick")):      # 가방을 빼앗긴 동안에는 가방과 단축 칸이 없습니다
			_slot(slot)
	_notes()
	if _red > 0.0:
		var size := _face.size
		for i in 8:
			_face.draw_rect(Rect2(Vector2.ONE * i * 9.0, size - Vector2.ONE * i * 18.0), Color(0.8, 0.08, 0.04, _red * 0.32 * (1.0 - i / 8.0)), false, 9.0)


func _health() -> void:
	var hero := world.hero
	var part: float = clampf(hero.hp / Rules.HERO.hp, 0.0, 1.0)
	var plate: Texture2D = _art.plate_hero
	# 막대는 판의 뒤에서 나와 오른쪽으로 뻗습니다
	var at := HEALTH_AT + Vector2(plate.get_width() - 5.0, roundf((plate.get_height() - BAR.y) * 0.5))
	_face.draw_rect(Rect2(at + Vector2(1, 3), BAR + Vector2(1, 1)), SHADOW)
	_face.draw_rect(Rect2(at + Vector2(0, -1), BAR + Vector2(0, 2)), DARK)
	_face.draw_rect(Rect2(at + Vector2(-1, 0), BAR + Vector2(2, 0)), DARK)
	_face.draw_rect(Rect2(at, BAR), Color("33222a"))
	_face.draw_rect(Rect2(at, Vector2(roundf(BAR.x * _lag), BAR.y)), Color("f3e6cb", 0.85))
	# 체력이 적으면 천천히 깜빡입니다.
	var low := 0.5 * (0.5 + 0.5 * sin(world.clock * 6.0)) if part < 0.3 else 0.0
	var tint := Color(1.0 + low, 1.0 + low, 1.0 + low)
	var wide := roundf(BAR.x * part)
	_face.draw_rect(Rect2(at, Vector2(wide, BAR.y)), Color("c8372f") * tint)
	_face.draw_rect(Rect2(at, Vector2(wide, 4)), Color("e25a44") * tint)
	_face.draw_rect(Rect2(at + Vector2(0, 1), Vector2(wide, 1)), Color("f6a184") * tint)
	_face.draw_rect(Rect2(at + Vector2(0, BAR.y - 2.0), Vector2(wide, 2)), Color("98262b") * tint)
	if part > 0.0 and part < 1.0:
		_face.draw_rect(Rect2(at + Vector2(wide - 1.0, 0), Vector2(1, BAR.y)), Color("ffd2a0"))
	_face.draw_texture(plate, HEALTH_AT + Vector2(1, 2), SHADOW)
	_face.draw_texture(plate, HEALTH_AT)
	_text(at + Vector2(BAR.x + 9.0, BAR.y), "%d" % ceili(hero.hp), 13, Color(INK, 0.9))
	if world.guest:
		_mate()


## 동행의 작은 칸: 초상화와 이름. 아직 체력이 없어 막대는 없습니다.
func _mate() -> void:
	var plate: Texture2D = _art.plate_reed
	_face.draw_texture(plate, MATE_AT + Vector2(1, 2), SHADOW)
	_face.draw_texture(plate, MATE_AT)
	var who: Dictionary = Names.WHO[world.guest.figure.who]
	_text(MATE_AT + Vector2(plate.get_width() + 7.0, plate.get_height() * 0.5 + 5.0).round(), who.name, 14, Color(INK, 0.92))
	# 둘러대 줄 수 있는 횟수만큼의 작은 말풍선. 쓴 것은 어둡습니다
	var x := MATE_AT.x + plate.get_width() + 7.0 + _strong.get_string_size(who.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 10.0
	for i in world.excuses():
		var spot := Vector2(x + i * 21.0, MATE_AT.y + plate.get_height() * 0.5 - 6.0).round()
		var fresh := i < world.excuses_left()
		for part: Array in [[Rect2(0, 0, 16, 11), DARK], [Rect2(3, 11, 5, 3), DARK], [Rect2(1, 1, 14, 9), Color("f3e6cb") if fresh else Color("4a3a40")], [Rect2(4, 10, 3, 2), Color("f3e6cb") if fresh else Color("4a3a40")]]:
			_face.draw_rect(Rect2(spot + part[0].position, part[0].size), part[1])
		for dot in 3:
			_face.draw_rect(Rect2(spot + Vector2(4 + dot * 3, 5), Vector2(2, 2)), DARK)


## 우두머리의 체력. 싸우는 동안 화면 위 가운데에 보입니다. 아직 임시 그림이라 네모로 그립니다.
## 가운데의 눈금은 대검에 불이 붙는 절반입니다.
func _boss() -> void:
	var chief := world.chief()
	if chief == null or _boss_in <= 0.0:
		return
	var wide := 440.0
	var at := Vector2(roundf((_face.size.x - wide) * 0.5), 46.0 - roundf(10.0 * (1.0 - _boss_in)))
	var part: float = clampf(chief.hp / Rules.CHIEF.hp, 0.0, 1.0)
	var name_wide := _strong.get_string_size(Chief.NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var name_at := Vector2(roundf(_face.size.x * 0.5 - name_wide * 0.5), at.y - 9.0)
	_face.draw_string_outline(_strong, name_at, Chief.NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.05, 0.03, 0.04, 0.85 * _boss_in))
	_face.draw_string(_strong, name_at, Chief.NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, _boss_in))
	_face.draw_rect(Rect2(at + Vector2(-1, 3), Vector2(wide + 8, 22)), Color(SHADOW, SHADOW.a * _boss_in))
	_face.draw_rect(Rect2(at - Vector2(4, 4), Vector2(wide + 8, 22)), Color(Color("2a1c18"), _boss_in))
	_face.draw_rect(Rect2(at - Vector2(2, 2), Vector2(wide + 4, 18)), Color(GOLD.darkened(0.35), _boss_in))
	_face.draw_rect(Rect2(at, Vector2(wide, 14)), Color(Color("1a1216"), _boss_in))
	_face.draw_rect(Rect2(at, Vector2(roundf(wide * _boss_lag), 14)), Color(Color("f3e6cb"), 0.85 * _boss_in))
	var fill := Color("ff8a2a") if chief.burning else Color("c2382c")
	_face.draw_rect(Rect2(at, Vector2(roundf(wide * part), 14)), Color(fill, _boss_in))
	_face.draw_rect(Rect2(at, Vector2(roundf(wide * part), 4)), Color(fill.lightened(0.3), _boss_in))
	_face.draw_rect(Rect2(at + Vector2(roundf(wide * Rules.CHIEF.half) - 1.0, -2.0), Vector2(2, 18)), Color(GOLD, 0.9 * _boss_in))


func _slot(slot: Dictionary) -> void:
	var id: String = slot.id
	var hero := world.hero
	var push: float = _press.get(id, 0.0)
	var rest: Vector2 = (_face.size + slot.at).round()
	var at := rest + Vector2(0, roundf(3.0 * push))      # 누르면 버튼이 들어갑니다
	var hole: float = slot.hole
	var item: String = hero.bag.quick[slot.quick] if slot.has("quick") else ""
	var count := hero.bag.count(item) if item != "" else 0
	var ready: bool = not slot.has("quick") or count > 0
	var tint := Color.WHITE if ready else Color(0.5, 0.48, 0.52)
	_middle(slot.frame, rest + Vector2(3, 6), SHADOW)
	_middle(slot.frame, at, tint * Color(1.0 + 0.35 * push, 1.0 + 0.3 * push, 1.0 + 0.15 * push))
	if push > 0.0:
		_face.draw_circle(at, hole, Color(GOLD, 0.4 * push), true, -1.0, true)
	if item != "":
		var icon := Items.icon(item)
		_face.draw_texture(icon, (at - icon.get_size() * 0.5).round(), tint)
	elif not slot.has("quick") and not (id == "attack" and world.unarmed()):      # 칼을 빼앗긴 동안에는 공격 칸이 비어 있습니다
		_middle("icon_" + id, at, tint)
	if id == "roll":
		_wait(at, hole, clampf(hero.roll_wait() / Rules.ROLL.every, 0.0, 1.0))
	var half := (_art[slot.frame] as Texture2D).get_height() * 0.5
	if item != "":
		_text(at + Vector2(half * 0.55, -half * 0.45), str(count), 18, INK if ready else Color("d08a7a"))
	_cap(at + Vector2(0, half), slot.key)
	if id == "attack":
		_mouse(at + Vector2(-half * 0.72, -half * 0.72))


func _notes() -> void:
	for i in _toasts.size():
		var note := _toasts[_toasts.size() - 1 - i]
		var alpha := minf(note.t * 6.0, 1.0) * clampf((2.4 - note.t) * 2.5, 0.0, 1.0)
		var icon: Texture2D = note.icon
		var wide := _strong.get_string_size(note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var at := Vector2(_face.size.x * 0.5 - wide * 0.5, _face.size.y * 0.30 - i * 40.0 - 10.0 * minf(note.t, 1.0)).round()
		_face.draw_texture(icon, (at + Vector2(-26, -7) - icon.get_size() * 0.5).round(), Color(1, 1, 1, alpha))
		_face.draw_string_outline(_strong, at, note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 6, Color(0.05, 0.03, 0.04, 0.85 * alpha))
		_face.draw_string(_strong, at, note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(INK, alpha))


## 다시 쓸 수 있을 때까지 남은 만큼 어두운 부채꼴로 덮습니다.
func _wait(at: Vector2, r: float, part: float) -> void:
	if part <= 0.02:
		return
	var points := PackedVector2Array([at])
	for i in 25:
		points.append(at + Vector2.from_angle(-PI * 0.5 - TAU * part * i / 24.0) * r)
	_face.draw_colored_polygon(points, Color(0.04, 0.03, 0.06, 0.66))


## 누를 키를 적은 작은 키.
func _cap(at: Vector2, text: String) -> void:
	var tw := _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var w := maxf(28.0, roundf(tw + 16.0))
	var spot := Rect2((at - Vector2(w * 0.5, 13)).round(), Vector2(w, 28))
	_face.draw_style_box(_cap_box, spot)
	_face.draw_string(_strong, Vector2(at.x - tw * 0.5, spot.position.y + 16.0).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("33261c"))


## 왼쪽 버튼을 칠한 작은 마우스. at 은 가운데.
func _mouse(at: Vector2) -> void:
	var spot := Rect2((at - Vector2(10, 14)).round(), Vector2(20, 28))
	_round(Rect2(spot.position + Vector2(0, 2), spot.size), Color("7a5a3c"), 10)
	_round(spot, Color("3d2b20"), 10)
	_round(spot.grow(-1.0), Color("f3e6cb"), 9)
	_round(Rect2(spot.position + Vector2(1, 14), Vector2(18, 13)), Color("dcc7a2"), 9)
	var left := StyleBoxFlat.new()
	left.bg_color = Color("d9583a")
	left.corner_radius_top_left = 9
	_face.draw_style_box(left, Rect2(spot.position + Vector2(1, 1), Vector2(9, 12)))
	_face.draw_rect(Rect2(spot.position + Vector2(1, 13), Vector2(18, 1)), Color("7a5a3c"))
	_face.draw_rect(Rect2(spot.position + Vector2(10, 1), Vector2(1, 12)), Color("7a5a3c"))


func _round(rect: Rect2, color: Color, radius: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	_face.draw_style_box(box, rect)


## 그림을 가운데 맞춰, 점이 흐려지지 않게 그립니다.
func _middle(art: String, at: Vector2, tint: Color) -> void:
	var texture: Texture2D = _art[art]
	_face.draw_texture(texture, (at - texture.get_size() * 0.5).round(), tint)


func _text(at: Vector2, text: String, size: int, color: Color) -> void:
	_face.draw_string_outline(_strong, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0.05, 0.03, 0.04, 0.85))
	_face.draw_string(_strong, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
