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
	{"id": "skill_1", "key": "W", "at": Vector2(-270, -122), "frame": "button_small", "hole": 17.0},      # 불의 대검을 든 동안에만 보입니다
	{"id": "skill_2", "key": "E", "at": Vector2(-264, -206), "frame": "button_small", "hole": 17.0},      # 동행을 부를 수 있는 싸움에서만 보입니다(tandem.gd)
	{"id": "swap", "at": Vector2(-46, -184), "frame": "button_small", "hole": 17.0},      # 바꿔 들 다른 무기. 둘을 지닌 동안에만 보입니다. 키는 core/controls.gd 의 표에서 읽습니다
	{"id": "slot_1", "key": "1", "at": Vector2(-184, -164), "frame": "button_small", "hole": 17.0, "quick": 0},
	{"id": "slot_2", "key": "2", "at": Vector2(-116, -214), "frame": "button_small", "hole": 17.0, "quick": 1},
	{"id": "bag", "key": "I", "at": Vector2(-54, -662), "frame": "button_small", "hole": 17.0},
	{"id": "map", "at": Vector2(-130, -662), "frame": "button_small", "hole": 17.0},      # 지도를 얻은 뒤에만 보입니다
]
## 왼쪽 위의 체력: 초상화 판을 놓을 자리, 거기서 잰 막대의 자리와 크기, 글자의 왼쪽 끝, 그 밑의 동행의 띠.
## 그림은 tools/art/hud_art.py 의 plate, band, bar, scraps 가 만들고, 막대의 자리와 크기는 그 파일의 값과 같습니다.
const HEALTH_AT := Vector2(16, 14)
const BAR := Vector2(160, 8)
const BAR_AT := Vector2(58, 29)
const SAVED := 1.2         # 저장했다고 알리는 불씨가 켜졌다 꺼지는 시간
const SAVED_AT := Vector2(34, -34)      # 왼쪽 아래 모서리에서 잰 그 불씨의 가운데
const TEXT_X := 58.0
const MATE_AT := Vector2(16, 66)
const MATE_BAR := Rect2(58, 33, 84, 4)      # 그 띠에서 잰, 다시 부를 수 있을 때까지 차오르는 막대
const READY := Color("8fd0c4")
const MATE_STEP := 38.0    # 함께 싸우는 동료의 칸이 아래로 이어지는 간격
const MATE_HP := Rect2(58, 31, 96, 5)      # 그 칸에서 잰 체력 막대
const BURNT := 0.55        # 우두머리가 불에 탄 만큼이 막대에 남아 있는 시간
const BOSS_HOLE := Vector2(50, 22)      # 우두머리의 막대 틀(boss_frame) 안에서 채움이 들어갈 자리의 왼쪽 위

var world: Fight
var _face := Control.new()
var _snow := SnowBoard.new()      # 눈싸움 동안의 칸(snow_board.gd)
var _title := Label.new()
var _shade := ColorRect.new()
var _lag := 1.0
var _red := 0.0
var _boss_lag := 1.0
var _boss_was := 1.0
var _boss_hold := 0.0     # 불에 탄 만큼이 사라지지 않고 막대에 남아 있을 시간
var _fire_in := 0.0       # 화로의 막대가 나타난 정도(0~1)
var _fire_lag := 0.0      # 막대에서 줄어든 자리가 뒤따라 줄어드는 정도
var _boss_in := 0.0       # 우두머리의 체력 칸이 나타난 정도(0~1)
var _toasts: Array[Dictionary] = []
var _press := {}          # 행동 이름 → 눌린 느낌(1 → 0)
var _saved := SAVED       # 마지막으로 저장한 뒤 지난 시간
var _call_ready := 9.0    # 동행을 다시 부를 수 있게 된 뒤 지난 시간
var _art := {}
var _cap_box := StyleBoxTexture.new()
var _body: FontVariation
var _strong: FontVariation


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # 가방에서 쓴 것이 뒤의 체력과 칸에도 바로 보이게
	_body = Coach.font(500)
	_strong = Coach.font(700)
	for id: String in ["plate_hero", "plate_reed", "plate_elf", "plate_priest", "band_hero", "band_reed", "bar_fill", "bar_lag", "ember", "excuse", "button_big", "button_small", "icon_attack", "icon_roll", "icon_skill_1", "icon_reed", "icon_pack", "icon_honey", "icon_bag", "icon_map", "icon_gold", "icon_sword", "icon_great", "icon_slash", "icon_hammer", "boss_frame", "boss_fill", "boss_mark"]:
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


## 방금 저장했습니다. 왼쪽 아래 구석에 작은 불씨가 켜졌다 꺼집니다. 장면이 나오는 동안에는 화면 틀과 함께 보이지 않습니다.
func saved() -> void:
	_saved = 0.0


## 주운 것을 잠깐 알립니다.
func toast(id: String, amount: int) -> void:
	_toasts.append({"icon": Items.icon(id), "text": "%s %+d" % [Items.label(id), amount], "t": 0.0})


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
	if not world.passage.dark():      # 맵이 어둠에서 열리면, 밝아진 뒤에 켜집니다
		_saved += delta
	var chief := world.big_foe()
	_boss_in = move_toward(_boss_in, 1.0 if chief != null and world.fighting else 0.0, delta * 2.5)
	if world.hearth:
		_fire_in = move_toward(_fire_in, 1.0 if world.hearth.on() and (world.fighting or world.hearth.frozen()) else 0.0, delta * 2.5)
		_fire_lag = maxf(world.hearth.warmth, move_toward(_fire_lag, world.hearth.warmth, delta * 0.12))
	if chief != null and _boss_in > 0.0:
		var left: float = chief.hp / float(chief.rules.hp)
		if left < _boss_was and chief.afire > 0.0:
			_boss_hold = BURNT
		_boss_was = left
		_boss_hold = maxf(0.0, _boss_hold - delta)
		if _boss_hold <= 0.0:
			_boss_lag = maxf(left, move_toward(_boss_lag, left, delta * 0.3))
	else:
		_boss_lag = 1.0
		_boss_was = 1.0
		_boss_hold = 0.0
	_call_ready = _call_ready + delta if _can_call() else 0.0
	for id: String in _press:
		_press[id] = maxf(0.0, _press[id] - delta * 6.0)
	_face.queue_redraw()


## 사람의 둥근 초상화.
func plate(id: String) -> Texture2D:
	return _art["plate_" + id]


## 화면 가운데에 맞춘 한 줄(y 는 글자의 밑줄). 어두운 테를 두릅니다.
func banner(text: String, y: float, size: int, color: Color) -> void:
	var at := Vector2(roundf((_face.size.x - _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) * 0.5), y)
	_face.draw_string_outline(_strong, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, roundi(size * 0.34), Color(0.10, 0.12, 0.26, 0.9 * color.a))
	_face.draw_string(_strong, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _paint() -> void:
	if world.snowfight and world.snowfight.on():      # 눈싸움에서는 체력도 가방도 없습니다
		_snow.paint(_face, self, world.snowfight, get_process_delta_time())
		for slot: Dictionary in SLOTS:
			if slot.id in ["attack", "roll"] or slot.id == "skill_2" and world.snowfight.rule("wall"):
				_slot(slot)
		_notes()
		return
	_health()
	_boss()
	if world.hearth and _fire_in > 0.0:
		_hearth()
	for slot: Dictionary in SLOTS:
		if (slot.id == "skill_2" and not (world.tandem.on() or world.party.calls_pack)) or (slot.id == "skill_1" and (not world.hero.has_fire() or world.ferry.on())) or (slot.id == "swap" and world.hero.other() == "") or (slot.id == "map" and world.hero.bag.count("map") == 0):
			continue
		if slot.id == "attack" and (world.ferry.camp.on() or world.town.rests()):      # 무기를 내려놓고 쉬는 밤입니다. 말을 거는 키는 그 사람의 머리 위에 적습니다
			continue
		if world.hero.burden and slot.id not in ["bag", "map"]:      # 두 팔에 짐을 안고 있습니다
			continue
		if world.packed or not (slot.id == "bag" or slot.has("quick")):      # 가방을 빼앗긴 동안에는 가방과 단축 칸이 없습니다
			_slot(slot)
	_notes()
	if _saved < SAVED:
		_spark(Vector2(0, _face.size.y) + SAVED_AT, _saved / SAVED)
	if _red > 0.0:
		var size := _face.size
		for i in 8:
			_face.draw_rect(Rect2(Vector2.ONE * i * 9.0, size - Vector2.ONE * i * 18.0), Color(0.8, 0.08, 0.04, _red * 0.32 * (1.0 - i / 8.0)), false, 9.0)


## 왼쪽 위의 체력 칸. 기획자가 고른 시안 H3(2026-12-26): 초상화 뒤로 오른쪽으로 사라지는 띠, 그 위에 숫자와 가는 막대.
func _health() -> void:
	var hero := world.hero
	var part: float = clampf(hero.hp / Rules.HERO.hp, 0.0, 1.0)
	_face.draw_texture(_art.band_hero, HEALTH_AT + Vector2(0, 3))
	var at := HEALTH_AT + BAR_AT
	_fill(_art.bar_lag, at, _lag, Color.WHITE)
	# 체력이 적으면 천천히 깜빡입니다.
	var low := 0.4 * (0.5 + 0.5 * sin(world.clock * 6.0)) if part < 0.3 else 0.0
	_fill(_art.bar_fill, at, part, Color(1.0 + low, 1.0 + low, 1.0 + low))
	_face.draw_texture(_art.ember, at + Vector2(BAR.x + 10.0, -3))
	_portrait(_art.plate_hero, HEALTH_AT)
	var now := str(ceili(hero.hp))
	var where := HEALTH_AT + Vector2(TEXT_X, 22)
	_text(where, now, 15, INK)
	_text(where + Vector2(_strong.get_string_size(now, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 5.0, 0).round(), "/ %d" % int(Rules.HERO.hp), 13, Color(INK, 0.72))
	if world.party.on():
		_mates()
		_astray()
	elif world.guest:
		_mate()


## 막대를 왼쪽부터 part 만큼 채웁니다. 닳은 끝도 둥글게 보이도록 마지막 네 칸은 그림의 오른쪽 끝을 씁니다.
func _fill(art: Texture2D, at: Vector2, part: float, tint: Color) -> void:
	var wide := roundf(BAR.x * part)
	var cap := minf(4.0, wide)
	if wide <= 0.0:
		return
	_face.draw_texture_rect_region(art, Rect2(at, Vector2(wide - cap, BAR.y)), Rect2(0, 0, wide - cap, BAR.y), tint)
	_face.draw_texture_rect_region(art, Rect2(at + Vector2(wide - cap, 0), Vector2(cap, BAR.y)), Rect2(BAR.x - cap, 0, cap, BAR.y), tint)


func _portrait(plate: Texture2D, at: Vector2) -> void:
	_face.draw_texture(plate, at + Vector2(1, 2), SHADOW)
	_face.draw_texture(plate, at)


## 동행의 작은 칸: 초상화와 이름. 아직 체력이 없어 막대는 없습니다.
func _mate() -> void:
	_face.draw_texture(_art.band_reed, MATE_AT)
	_portrait(_art.plate_reed, MATE_AT + Vector2(4, 0))
	var called := Names.tag(world.guest.figure.who)
	var where := Vector2(HEALTH_AT.x + TEXT_X, MATE_AT.y + 26.0)
	_text(where, called, 15, INK)
	# 둘러대 줄 수 있는 횟수만큼의 작은 말풍선. 쓴 것은 어둡습니다
	var x := roundf(where.x + _strong.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 12.0)
	for i in world.excuses():
		_face.draw_texture(_art.excuse, Vector2(x + i * 18.0, MATE_AT.y + 15.0), Color.WHITE if i < world.excuses_left() else Color(0.45, 0.42, 0.5, 0.6))
	if world.tandem.on():
		var part := world.tandem.full()
		var bar := Rect2(MATE_AT + MATE_BAR.position, MATE_BAR.size)
		var glow := maxf(0.0, 1.0 - _call_ready * 2.5) if part >= 1.0 else 0.0
		_face.draw_rect(bar.grow(1.0), Color(0.05, 0.03, 0.05, 0.78))
		_face.draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * part), bar.size.y)), READY.lerp(Color.WHITE, glow) if part >= 1.0 else Color(READY, 0.62).darkened(0.18))
		_face.draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * part), 1)), Color(1, 1, 1, 0.35))


## 함께 싸우는 동료들의 작은 칸: 초상화, 이름, 가는 체력 막대. 독에 쏘이면 막대가 풀빛이, 거미줄에 묶이면 흰빛이 되고, 주저앉으면 칸이 어두워지며 일으켜 세워지는 만큼 막대가 차오릅니다.
func _mates() -> void:
	world.speech.corner.y = MATE_AT.y + MATE_STEP * world.party.mates.size() + 8.0
	for i in world.party.mates.size():
		var mate := world.party.mates[i]
		var at := MATE_AT + Vector2(0, i * MATE_STEP)
		var down := mate.mode == "down"
		var dim := Color(0.52, 0.48, 0.56) if down else Color.WHITE
		_face.draw_texture(_art.band_reed, at, dim)
		_face.draw_texture(_art["plate_" + mate.id], at + Vector2(5, 2), SHADOW)
		_face.draw_texture(_art["plate_" + mate.id], at + Vector2(4, 0), dim)
		_text(at + Vector2(TEXT_X, 24), Names.tag(mate.id), 14, INK if not down else Color("f0a08a"))
		var bar := Rect2(at + MATE_HP.position, MATE_HP.size)
		var part := clampf(mate.lift, 0.0, 1.0) if down else world.party.health(mate)
		var color := Color("e0584a") if not world.party.ills.has(mate) else (Color("8fc94a") if not world.party.bound(mate) else Color("dfe6ea") if world.party.ills[mate].id == "web" else Color("8fc8f4"))
		if down:
			color = Color("7df0b4")
		elif part < 0.35:      # 위태로우면 깜빡입니다
			color = color.lightened(0.25 + 0.25 * sin(world.clock * 9.0))
		_face.draw_rect(bar.grow(1.0), Color(0.05, 0.03, 0.05, 0.78))
		_face.draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * part), bar.size.y)), color)
		_face.draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * part), 1)), Color(1, 1, 1, 0.35))


## 끌려가거나, 거미줄에 감기거나, 주저앉은 동료가 화면 밖에 있으면 그쪽 가장자리에 그 사람의 초상화를 띄웁니다. 붉은 세모가 있는 쪽을 가리킵니다.
func _astray() -> void:
	var size := _face.size
	var seen := _face.get_global_transform_with_canvas().affine_inverse() * world.get_global_transform_with_canvas()
	for mate in world.party.mates:
		if mate.mode not in ["dragged", "down"] and not world.party.bound(mate):
			continue
		var at: Vector2 = seen * (mate.position + Vector2(0, -48))
		if Rect2(Vector2.ZERO, size).grow(-10.0).has_point(at):
			continue
		var edge := at.clamp(Vector2(40, 40), size - Vector2(40, 40))
		if edge.x < 290.0 and edge.y < 214.0:      # 왼쪽 위의 체력 칸과 오른쪽 아래의 단축 칸을 비켜 갑니다
			edge = Vector2(290, edge.y) if at.y < 40.0 else Vector2(edge.x, 214)
		elif edge.x > size.x - 330.0 and edge.y > size.y - 270.0:
			edge = Vector2(size.x - 330.0, edge.y) if at.y > size.y - 40.0 else Vector2(edge.x, size.y - 270.0)
		edge = edge.round()
		var beat := 0.5 + 0.5 * sin(world.clock * 9.0)
		var red := Color("e8483a").lerp(Color("ffb09a"), beat * 0.6)
		var way := (at - edge).normalized() if at != edge else Vector2.UP
		var tip := edge + way * (34.0 + 3.0 * beat)
		_face.draw_circle(edge, 25.0, Color(0.05, 0.03, 0.05, 0.62), true, -1.0, true)
		_face.draw_arc(edge, 24.0, 0.0, TAU, 32, red, 2.0, true)
		_face.draw_colored_polygon(PackedVector2Array([tip, tip - way * 10.0 + way.orthogonal() * 8.0, tip - way * 10.0 - way.orthogonal() * 8.0]), red)
		_middle("plate_" + mate.id, edge, Color.WHITE)


## 우두머리나 큰 괴물의 체력. 싸우는 동안 화면 위 가운데에 보입니다. 아직 임시 그림이라 네모로 그립니다.
## 가운데의 눈금은 싸움이 거세지는 절반입니다(대검에 불이 붙거나, 철퇴를 더 자주 이어 칩니다).
## 주인공의 불에 타는 동안에는 막대도 달아오르고, 탄 만큼이 불꽃으로 남아 있다가 꺼지며 사라집니다.
func _boss() -> void:
	var chief := world.big_foe()
	if chief == null or _boss_in <= 0.0:
		return
	if chief is Bear:
		_drowse(chief)
		return
	var wide: float = _art.boss_fill.get_width()
	var tall: float = _art.boss_fill.get_height()
	var at := Vector2(roundf((_face.size.x - wide) * 0.5), 48.0 - roundf(10.0 * (1.0 - _boss_in)))
	var part: float = clampf(chief.hp / float(chief.rules.hp), 0.0, 1.0)
	var called := Names.banner("chief" if chief is Chief else chief.kind)
	var name_wide := _strong.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var name_at := Vector2(roundf(_face.size.x * 0.5 - name_wide * 0.5), at.y - 11.0)
	_face.draw_string_outline(_strong, name_at, called, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.05, 0.03, 0.04, 0.85 * _boss_in))
	_face.draw_string(_strong, name_at, called, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, _boss_in))
	_face.draw_rect(Rect2(at, Vector2(wide, tall)), Color(Color("1c121c"), 0.92 * _boss_in))
	var afire := chief.afire > 0.0 or _boss_hold > 0.0
	var beat := 0.5 + 0.5 * sin(world.clock * 19.0)
	_face.draw_rect(Rect2(at, Vector2(roundf(wide * _boss_lag), tall)), Color(Color("ffb13d").lerp(Color("ffe08a"), beat), _boss_in) if afire else Color(Color("f3e6cb"), 0.85 * _boss_in))
	# 붉은 막대는 불이 붙은 동안 주황빛으로 달아오릅니다(초록만 밝혀 색을 옮깁니다)
	var hot := 1.0 if chief is Chief and (chief as Chief).burning else (0.45 + 0.3 * beat if afire else 0.0)
	var left := Rect2(Vector2.ZERO, Vector2(roundf(wide * part), tall))
	_face.draw_texture_rect_region(_art.boss_fill, Rect2(at, left.size), left, Color(1.0, 1.0 + 1.1 * hot, 1.0 - 0.3 * hot, _boss_in))
	_face.draw_texture(_art.boss_frame, at - BOSS_HOLE, Color(1, 1, 1, _boss_in))
	if afire:
		_lick(at + Vector2(roundf(wide * part), 0), roundf(wide * (_boss_lag - part)))
	var mark: Texture2D = _art.boss_mark
	_face.draw_texture(mark, at + Vector2(roundf(wide * float(chief.rules.half)) - mark.get_width() * 0.5, (tall - mark.get_height()) * 0.5), Color(1, 1, 1, _boss_in))


## 곰의 막대는 거꾸로 찹니다. 비어 있다가, 지치게 한 만큼 졸음이 푸르스름하게 차오르고, 다 차면 잠듭니다. 막 찬 만큼은 잠깐 밝습니다.
func _drowse(bear: Bear) -> void:
	var wide: float = _art.boss_fill.get_width()
	var tall: float = _art.boss_fill.get_height()
	var at := Vector2(roundf((_face.size.x - wide) * 0.5), 48.0 - roundf(10.0 * (1.0 - _boss_in)))
	var called := Names.banner(bear.kind)
	var name_wide := _strong.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var name_at := Vector2(roundf(_face.size.x * 0.5 - name_wide * 0.5), at.y - 11.0)
	_face.draw_string_outline(_strong, name_at, called, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.05, 0.03, 0.04, 0.85 * _boss_in))
	_face.draw_string(_strong, name_at, called, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, _boss_in))
	_face.draw_rect(Rect2(at, Vector2(wide, tall)), Color(Color("1c121c"), 0.92 * _boss_in))
	var sleepy := 1.0 - clampf(bear.hp / float(bear.rules.hp), 0.0, 1.0)
	var fill := Vector2(roundf(wide * sleepy), tall)
	_face.draw_rect(Rect2(at, fill), Color(Color("7d78d8"), _boss_in))
	_face.draw_rect(Rect2(at, Vector2(fill.x, 2)), Color(Color("c9c4ff"), 0.9 * _boss_in))
	_face.draw_rect(Rect2(at + Vector2(0, tall - 2.0), Vector2(fill.x, 2)), Color(Color("4f4a9c"), _boss_in))
	var fresh := roundf(wide * (1.0 - _boss_lag))
	_face.draw_rect(Rect2(at + Vector2(fresh, 0), Vector2(maxf(0.0, fill.x - fresh), tall)), Color(Color("e9e6ff"), 0.85 * _boss_in))
	_face.draw_texture(_art.boss_frame, at - BOSS_HOLE, Color(1, 1, 1, _boss_in))


## 불을 지키는 싸움에서 화면 위쪽의 화로: 불꽃 하나와 가는 막대, 그 밑에 지금 불을 쬐고 있는 갑옷마다 점 하나(world/hearth.gd).
func _hearth() -> void:
	var fire := world.hearth
	var warmth := fire.warmth
	var low := warmth < float(fire.rules.low)
	var beat := 0.5 + 0.5 * sin(world.clock * 11.0)
	var guests := fire.guests()
	var wide := 236.0
	var bar := Rect2(roundf((_face.size.x - wide) * 0.5) + 10.0, 40.0 + roundf(44.0 * _boss_in) - roundf(10.0 * (1.0 - _fire_in)), wide, 6.0)
	var fade := _fire_in
	_face.draw_rect(bar.grow(1.0), Color(0.05, 0.03, 0.05, 0.78 * fade))
	_face.draw_rect(Rect2(bar.position, Vector2(roundf(wide * _fire_lag), bar.size.y)), Color(0.62, 0.86, 1.0, 0.85 * fade))      # 막 빼앗긴 만큼은 푸르게 남았다가 사라집니다
	var gold := Color("ffb545") if not low else Color("ff5a2c").lerp(Color("ffd08a"), beat)
	_face.draw_rect(Rect2(bar.position, Vector2(roundf(wide * warmth), bar.size.y)), Color(gold, fade))
	_face.draw_rect(Rect2(bar.position, Vector2(roundf(wide * warmth), 1)), Color(1, 1, 1, 0.45 * fade))
	var at := bar.position + Vector2(-17.0, 3.0)
	var swell := 0.75 + 0.5 * warmth + (0.12 * beat if low else 0.0)
	for i in 4:
		_face.draw_circle(at, (8.0 + i * 5.0) * swell, Color(1.0, 0.5, 0.16, (0.16 - i * 0.034) * fade), true, -1.0, true)
	var ember: Texture2D = _art.ember
	var size := (ember.get_size() * 2.0 * swell / 2.0).round() * 2.0
	_face.draw_texture_rect(ember, Rect2((at - size * 0.5).round(), size), false, Color(1.0, 1.0, 1.0, fade))
	for i in guests:
		var spot := bar.position + Vector2(4.0 + i * 13.0, 15.0)
		_face.draw_circle(spot, 4.5, Color(0.05, 0.03, 0.05, 0.75 * fade), true, -1.0, true)
		_face.draw_circle(spot, 3.0, Color(Color("9fd8ff").lerp(Color.WHITE, beat * 0.5), fade), true, -1.0, true)


## 막대에서 타 없어지는 자리(at 에서 오른쪽으로 wide)에 이는 작은 불꽃. 2px 칸으로 그립니다.
func _lick(at: Vector2, wide: float) -> void:
	var x := -4.0
	while x < wide + 4.0:
		var tall := 5.0 + 5.0 * sin(world.clock * 13.0 + x * 0.9) + 3.0 * sin(world.clock * 29.0 + x * 1.7)
		if tall > 1.0:
			tall = roundf(tall * 0.5) * 2.0
			_face.draw_rect(Rect2(at + Vector2(x, -tall), Vector2(2, tall)), Color(Color("ff7a2a"), 0.85 * _boss_in))
			_face.draw_rect(Rect2(at + Vector2(x, -tall * 0.5), Vector2(2, tall * 0.5)), Color(Color("ffd76a"), 0.9 * _boss_in))
		x += 2.0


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
	elif id == "bag" and world.town.calls():      # 가방에서 꺼낼 것이 있으면 칸 둘레가 일렁입니다
		var beat := 0.5 + 0.5 * sin(world.clock * 4.2)
		for i in 3:
			_face.draw_circle(at, _ring(slot) + 2.0 + i * 5.0 + 3.0 * beat, Color(GOLD, (0.34 - i * 0.09) * (0.4 + 0.6 * beat)), true, -1.0, true)
		_middle(slot.frame, at, tint)
		_middle("icon_bag", at, tint)
	elif id == "attack" and world.snowfight and world.snowfight.on():
		_snow.hand(_face, at, hole, world.snowfight.hero)
	elif id == "skill_1":
		_heat(at, hole)
	elif id == "skill_2":
		_call(at, hole)
	elif id == "swap":
		_middle("icon_" + hero.other(), at, tint)
	elif id == "attack" and hero.other() != "":      # 무기가 둘이면 지금 든 것을 보입니다
		_middle("icon_slash", at, tint)
		_middle("icon_" + hero.held, at, tint)
	elif not slot.has("quick") and not (id == "attack" and world.unarmed()):      # 칼을 빼앗긴 동안에는 공격 칸이 비어 있습니다
		_middle("icon_" + id, at, tint)
	if id == "roll":
		_wait(at, hole, clampf(hero.roll_wait() / Rules.ROLL.every, 0.0, 1.0))
	var half := _ring(slot)
	if item != "":
		_text(at + Vector2(half * 0.55, -half * 0.45), str(count), 18, INK if ready else Color("d08a7a"))
	_cap(at + Vector2(0, half), slot.get("key", Controls.label(id)))
	if id == "attack":
		_mouse(at + Vector2(-half * 0.72, -half * 0.72))


## 칸의 둥근 테의 반지름.
func _ring(slot: Dictionary) -> float:
	return (_art[slot.frame] as Texture2D).get_height() * 0.5


## 불의 대검의 열. 달아오른 만큼 아이콘이 아래에서부터 밝아지고, 다 차면 칸 둘레가 일렁이며 빛납니다. 불타는 동안에는 남은 시간만큼 줄어듭니다.
func _heat(at: Vector2, r: float) -> void:
	var hero := world.hero
	var burning := hero.ablaze > 0.0
	var full := hero.can_release()
	var part: float = hero.ablaze / Rules.HEAT.time if burning else hero.heat
	var beat := 0.5 + 0.5 * sin(world.clock * 7.0)
	if full or burning:
		var glow := 0.34 + 0.22 * beat if full else 0.22
		for i in 4:
			_face.draw_circle(at, r + 15.0 + i * 4.0 + (3.0 * beat if full else 0.0), Color(1.0, 0.45, 0.10, glow * (0.42 - i * 0.09)), true, -1.0, true)
		_face.draw_circle(at, r, Color(1.0, 0.42, 0.10, 0.30 + (0.18 * beat if full else 0.0)), true, -1.0, true)
	_middle("icon_skill_1", at, Color(0.40, 0.34, 0.40))
	var icon: Texture2D = _art["icon_skill_1"]
	var tall := icon.get_height()
	var lit := roundi(tall * part)
	if lit > 0:
		var corner := (at - icon.get_size() * 0.5).round()
		_face.draw_texture_rect_region(icon, Rect2(corner + Vector2(0, tall - lit), Vector2(icon.get_width(), lit)), Rect2(0, tall - lit, icon.get_width(), lit))


## 지금 동행을 부를 수 있는지. 눈싸움과 눈보라와 곰 앞에서는 토비, 다른 싸움에서는 리드입니다.
func _can_call() -> bool:
	if world.romp.on():
		return world.romp.ready()
	return world.snowfight.wall_ready() if _snowing() else _call_full() >= 1.0


## 다시 부를 수 있을 때까지 찬 정도 0~1.
func _call_full() -> float:
	if world.romp.on():
		return world.romp.full()
	return world.snowfight.wall_full() if _snowing() else (world.party.pack_full() if world.party.calls_pack else world.tandem.full())


func _snowing() -> bool:
	return world.snowfight != null and world.snowfight.on()


## 동행을 부르는 칸. 부르고 나면 어두운 부채꼴로 덮였다가 걷히고, 다시 부를 수 있게 되면 한 번 번쩍입니다.
func _call(at: Vector2, r: float) -> void:
	var ready := _can_call()
	if ready:
		var wave := clampf(_call_ready * 2.2, 0.0, 1.0)
		for i in 3:
			_face.draw_circle(at, r + 14.0 + i * 4.0, Color(READY, 0.13 - i * 0.035), true, -1.0, true)
		if wave < 1.0:
			_face.draw_circle(at, r + 6.0 + 26.0 * wave, Color(READY, 0.9 * (1.0 - wave)), false, 3.0, true)
	_middle("icon_honey" if world.romp.on() and not world.romp.gusty() else ("icon_pack" if world.romp.gusty() or _snowing() or world.party.calls_pack else "icon_reed"), at, Color.WHITE if ready else Color(0.55, 0.52, 0.58))
	_wait(at, r, 1.0 - _call_full())


## 저장했다고 알리는 불씨. x 는 0(켜짐)에서 1(꺼짐)까지입니다. 확 켜졌다가 천천히 꺼지며 불티 몇 개가 오릅니다.
func _spark(at: Vector2, x: float) -> void:
	var power := minf(x * 9.0, 1.0) * minf((1.0 - x) * 2.2, 1.0)
	for i in 4:
		_face.draw_circle(at, 9.0 + i * 5.0, Color(1.0, 0.5, 0.16, power * (0.16 - i * 0.034)), true, -1.0, true)
	var ember: Texture2D = _art.ember
	_face.draw_texture_rect(ember, Rect2((at - ember.get_size()).round(), ember.get_size() * 2.0), false, Color(1.0, 1.0, 1.0, power))
	for i in 3:
		var rise := x * 1.5 - i * 0.22
		if rise > 0.0 and rise < 1.0:
			_face.draw_rect(Rect2((at + Vector2(7.0 * sin(i * 2.4 + rise * 3.0), -10.0 - 26.0 * rise)).round(), Vector2(2, 2)), Color(1.0, 0.82, 0.5, power * (1.0 - rise)))


func _notes() -> void:
	for i in _toasts.size():
		var note := _toasts[_toasts.size() - 1 - i]
		var alpha := minf(note.t * 6.0, 1.0) * clampf((2.4 - note.t) * 2.5, 0.0, 1.0)
		var icon: Texture2D = note.icon
		var wide := _strong.get_string_size(note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var at := Vector2(_face.size.x * 0.5 - wide * 0.5, _face.size.y * 0.21 - i * 40.0 - 10.0 * minf(note.t, 1.0)).round()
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
