class_name BagWindow
extends CanvasLayer
## 가방 창. 여는 동안 게임이 멈춥니다. 칸을 고르고 쓰거나, 단축 칸에 넣습니다.

const COLUMNS := 4
const CELL := 74.0
const PANEL := Vector2(760, 400)
const GOLD := Color("e8c27a")
const INK := Color("f7efdf")
const DIM := Color("a99b88")

var world: Fight
var chosen := 0
## 창을 닫고 게임이 다시 움직이기까지의 짧은 동안에도 true. 그동안 멈춤 화면이 열리지 않게 합니다.
var busy := false

var _face := Control.new()
var _body: FontVariation
var _strong: FontVariation
var _board := StyleBoxTexture.new()
var _cap: StyleBoxTexture
var _cell: Texture2D
var _said := ""
var _press := 0.0
var _clock := 0.0


func _ready() -> void:
	layer = 9
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_body = Coach.font(500)
	_strong = Coach.font(700)
	_board.texture = load(Coach.PLAQUE)
	_board.set_texture_margin_all(44)
	_cap = Hud.key_box("key_small", 8, 7, 11)
	_cell = load("res://assets/ui/cell.png")
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.draw.connect(_paint)
	add_child(_face)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("bag") and (visible or world.packed):      # 가방을 챙기기 전에는 열리지 않습니다
		if visible:
			close()
		elif not get_tree().paused and not world.over and not world.cinema.busy and world.hero.alive() and not (world.snowfight and world.snowfight.on()):
			open()
		return
	if not visible:
		return
	_press = maxf(0.0, _press - delta * 5.0)
	_clock += delta
	if Input.is_action_just_pressed("pause"):
		close()
		return
	var step := Vector2i(int(Input.is_action_just_pressed("right")) - int(Input.is_action_just_pressed("left")), int(Input.is_action_just_pressed("down")) - int(Input.is_action_just_pressed("up")))
	if step != Vector2i.ZERO:
		var rows := int(Bag.SIZE / float(COLUMNS))
		chosen = posmod(chosen % COLUMNS + step.x, COLUMNS) + posmod(int(chosen / float(COLUMNS)) + step.y, rows) * COLUMNS
		_said = ""
	var pointed := _pointed()
	if pointed >= 0 and Input.get_last_mouse_velocity() != Vector2.ZERO and pointed != chosen:
		chosen = pointed
		_said = ""
	if Input.is_action_just_pressed("ui_accept") or (Input.is_action_just_pressed("attack") and (not Controls.pointing or pointed == chosen)):
		_use()
	for i in 2:
		if Input.is_action_just_pressed("slot_%d" % (i + 1)) and _usable():
			world.hero.bag.assign(i, _here().id)
			_said = "%s 칸에 넣었습니다." % ["1", "2"][i]
			_press = 1.0
			Sound.play("roll", -14.0)
	_face.queue_redraw()


func open() -> void:
	visible = true
	busy = true
	_said = ""
	get_tree().paused = true
	world.coach.did("bag")
	if world.town.calls():      # 이 이야기에서 꺼낼 때만입니다. 그 전에 가방을 열어 본 사람에게도 알려 줍니다
		world.coach.did("ledger")
	Sound.play("roll", -14.0)
	_face.queue_redraw()


## 닫을 때 누른 키가 게임의 행동으로 이어지지 않게, 조금 뒤에 다시 움직입니다.
func close() -> void:
	visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	busy = false


func _here() -> Dictionary:
	return world.hero.bag.cells[chosen]


## 고른 것이 쓰거나 단축 칸에 넣을 수 있는 것인지.
func _usable() -> bool:
	return not _here().is_empty() and Items.usable(_here().id)


func _use() -> void:
	if _wanted(_here()):      # 이야기에 필요한 물건(약탈 장부)은 창을 닫고 꺼내 씁니다
		var item: String = _here().id
		await close()
		world.town.use(item)
		return
	if not _usable():
		return
	var id: String = _here().id
	_said = Items.used(id) if world.hero.use(id) else "체력이 이미 가득합니다."
	_press = 1.0


## 지금 이야기에 필요한 물건인지. 그 칸이 반짝입니다.
func _wanted(cell: Dictionary) -> bool:
	return not cell.is_empty() and world.town.wants(cell.id)


func _corner() -> Vector2:
	return ((_face.size - PANEL) * 0.5).round()


func _spot(i: int) -> Vector2:
	return _corner() + Vector2(48 + (i % COLUMNS) * (CELL + 6.0), 92 + int(i / float(COLUMNS)) * (CELL + 6.0))


func _pointed() -> int:
	var mouse := _face.get_local_mouse_position()
	for i in Bag.SIZE:
		if Rect2(_spot(i), Vector2.ONE * CELL).has_point(mouse):
			return i
	return -1


# --- 그리기 ---

func _paint() -> void:
	var bag := world.hero.bag
	var corner := _corner()
	_face.draw_rect(Rect2(Vector2.ZERO, _face.size), Color(0.03, 0.02, 0.03, 0.55))
	var under := StyleBoxFlat.new()
	under.bg_color = Color(0.02, 0.01, 0.03, 0.5)
	under.set_corner_radius_all(6)
	_face.draw_style_box(under, Rect2(corner + Vector2(6, 10), PANEL))
	_face.draw_style_box(_board, Rect2(corner, PANEL))
	var gem: Texture2D = load(Coach.GEM)
	for y: float in [6.0, PANEL.y - 6.0]:
		_face.draw_texture(gem, (corner + Vector2(PANEL.x * 0.5, y) - gem.get_size() * 0.5).round())
	_write(_strong, corner + Vector2(48, 66), "가방", 26, GOLD)
	for i in Bag.SIZE:
		var at := _spot(i)
		_face.draw_texture_rect(_cell, Rect2(at, Vector2.ONE * CELL), false)
		var cell := bag.cells[i]
		if _wanted(cell):
			var glow := 0.5 + 0.5 * sin(_clock * 4.2)
			for k in 3:
				_face.draw_rect(Rect2(at, Vector2.ONE * CELL).grow(1.0 + k * 3.0), Color(GOLD, (0.75 - 0.22 * k) * (0.35 + 0.65 * glow)), false, 3.0)
			_face.draw_rect(Rect2(at, Vector2.ONE * CELL).grow(-4.0), Color(GOLD, 0.10 + 0.14 * glow))
		if not cell.is_empty():
			var icon := Items.icon(cell.id)
			_face.draw_texture(icon, (at + Vector2.ONE * CELL * 0.5 - icon.get_size() * 0.5).round())
			if Items.usable(cell.id) or cell.count > 1:
				_number(at + Vector2(CELL - 12, CELL - 11), str(cell.count))
			var slot := bag.quick.find(cell.id)
			if slot >= 0:
				_key(at + Vector2(14, 12), ["1", "2"][slot])
		if i == chosen:
			_face.draw_rect(Rect2(at, Vector2.ONE * CELL).grow(2.0), Color(GOLD, 0.75 + 0.25 * _press), false, 3.0)
	if bag.gold > 0:
		var coin := Items.icon("gold")
		_face.draw_texture(coin, (corner + Vector2(66, PANEL.y - 34) - coin.get_size() * 0.5).round())
		_write(_strong, corner + Vector2(94, PANEL.y - 27), str(bag.gold), 20, GOLD)
	# 오른쪽: 고른 것의 설명
	var x := corner.x + 404.0
	_face.draw_line(Vector2(x - 20, corner.y + 56), Vector2(x - 20, corner.y + PANEL.y - 50), Color(GOLD, 0.25), 2.0)
	var here := _here()
	if here.is_empty():
		_write(_body, Vector2(x + 6, corner.y + 116), "빈 칸입니다.", 18, DIM)
	else:
		var big := Items.icon(here.id)
		_face.draw_texture_rect(big, Rect2(Vector2(x + 6, corner.y + 84), big.get_size() * 2.0), false)
		var beside := x + maxf(76.0, big.get_width() * 2.0 + 20.0)
		_write(_strong, Vector2(beside, corner.y + 110), Items.label(here.id), 23, INK)
		_face.draw_multiline_string(_body, Vector2(x + 6, corner.y + 192), Dialog.lay(_body, Items.TABLE[here.id].about, 18, PANEL.x - 404.0 - 44.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, -1, INK)
		if _usable():
			_write(_body, Vector2(beside, corner.y + 138), "%d개" % here.count, 17, DIM)
			_hint(Vector2(x + 6, corner.y + 246), ["Enter"], Items.verb(here.id))
			_hint(Vector2(x + 6, corner.y + 286), ["1", "2"], "단축 칸에 넣기")
		elif _wanted(here):
			_hint(Vector2(x + 6, corner.y + 286), ["Enter"], "펼치기")
	if _said != "":
		_write(_body, Vector2(x + 6, corner.y + PANEL.y - 74), _said, 17, GOLD)
	_hint(Vector2(corner.x + PANEL.x - 128, corner.y + 58), ["I"], "닫기")


func _hint(at: Vector2, keys: Array, text: String) -> void:
	var x := at.x
	for key: String in keys:
		var w := _key(Vector2(x, at.y), key, false)
		x += w + 5.0
	_write(_body, Vector2(x + 5.0, at.y + 6.0), text, 17, INK)


## at 은 가운데(centered) 또는 왼쪽 가운데. 그린 너비를 돌려줍니다.
func _key(at: Vector2, text: String, centered := true) -> float:
	var tw := _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var w := maxf(28.0, roundf(tw + 16.0))
	var spot := Rect2((at - Vector2(w * 0.5 if centered else 0.0, 14)).round(), Vector2(w, 28))
	_face.draw_style_box(_cap, spot)
	_face.draw_string(_strong, (spot.position + Vector2((w - tw) * 0.5, 16)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("33261c"))
	return w


func _number(end: Vector2, text: String) -> void:
	var w := _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	_face.draw_string_outline(_strong, (end - Vector2(w, 0)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0.05, 0.03, 0.04, 0.9))
	_face.draw_string(_strong, (end - Vector2(w, 0)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)


func _write(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	_face.draw_string(font, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
