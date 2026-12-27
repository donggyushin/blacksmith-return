class_name WorldMap
extends Control
## 세계의 지도. 놓인 네모에 맞춰 그리고, 말린 양피지를 펼치고(unroll), 곳을 표시하고(mark), 길을 점선으로 그려 나가고(trace), 한 곳으로 다가갑니다(focus).
## 곳과 길은 story/atlas.gd 의 이름으로 부릅니다. M 으로 펼쳐 보는 창(map_window.gd)과, 지도를 보며 길을 고르는 장면이 함께 씁니다.
## 그림은 tools/import_art.sh 가 넣습니다(tools/art/world_map.py).

const PICTURE := "res://assets/ui/world_map.png"
const SIZE := Vector2(1920, 1080)      # 그림의 크기. 길의 점선은 이 점으로 잽니다
const MIDDLE := Vector2(0.5, 0.5)
const PAPER := Color("fff6df")
const INK := Color("4a2c1a")
const ROUTE := Color("d0361f")         # 길의 점선과 표시
const DASH := 20.0                     # 점선 한 칸의 길이와 사이
const GAP := 16.0
const TEXT := 22

static var _loaded: Texture2D          # 맵이 바뀌어도 다시 읽지 않습니다

## 그릴 그림. 시안을 바꿔 볼 때만 따로 넣습니다.
var art: Texture2D

var _over := Control.new()             # 길과 표시. 도트 그림이라 흐려지지 않게 따로 그립니다
var _spread := 1.0                     # 펼쳐진 정도(0~1)
var _eye := MIDDLE                     # 가운데에 오는 그림 안의 자리
var _zoom := 1.0
var _marks: Array[Dictionary] = []     # {"at", "name", "here", "t": 나타난 뒤 지난 시간}
var _roads: Array[Dictionary] = []     # {"line": 지나는 점들, "long": 점마다 처음부터의 길이, "part": 그려진 정도(0~1)}
var _tweens: Array[Tween] = []
var _clock := 0.0
var _font := Coach.font(700)
var _face: Texture2D = load("res://assets/ui/plate_hero.png")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(_paint)
	add_child(_over)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	for sign_: Dictionary in _marks:
		if absf(sign_.at.x - 0.5) <= 0.5 * _spread:      # 그 자리까지 펼쳐진 뒤에 나타납니다
			sign_.t += delta
	queue_redraw()
	_over.queue_redraw()


## 표시와 길을 모두 지우고 전체가 보이는 처음 모습으로 돌립니다.
func clear() -> void:
	for tween in _tweens:
		tween.kill()
	_tweens.clear()
	_marks.clear()
	_roads.clear()
	_spread = 1.0
	_eye = MIDDLE
	_zoom = 1.0


## 말린 양피지가 가운데에서 양옆으로 sec 초에 걸쳐 펼쳐집니다.
func unroll(sec := 0.6) -> void:
	_spread = 0.0
	_tween().tween_property(self, "_spread", 1.0, sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## 곳(Atlas.PLACES)을 표시합니다. here 이면 지금 있는 곳이라 주인공의 얼굴이 꽂힙니다.
func mark(place: String, here := false) -> void:
	_marks.append({"at": Atlas.PLACES[place].at, "name": Atlas.PLACES[place].get("name", ""), "here": here, "t": 0.0})


## 길(Atlas.ROADS)을 처음부터 끝까지 sec 초에 걸쳐 점선으로 그려 나갑니다.
func trace(road: String, sec: float) -> void:
	var line := _smooth(Atlas.ROADS[road])
	var long := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		long.append(long[-1] + line[i].distance_to(line[i - 1]))
	_roads.append({"line": line, "long": long, "part": 0.0})
	var row := _roads[-1]
	_tween().tween_method(func(part: float) -> void: row.part = part, 0.0, 1.0, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## sec 초에 걸쳐 곳으로 다가갑니다. closer 는 크기의 배수이고, place 가 "" 이면 전체가 보이게 물러납니다.
func focus(place: String, sec: float, closer := 1.6) -> void:
	var go := _tween().set_parallel()
	go.tween_property(self, "_eye", Atlas.PLACES[place].at if place != "" else MIDDLE, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	go.tween_property(self, "_zoom", closer if place != "" else 1.0, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## 그림 안의 자리(0~1)가 지금 놓인 자리.
func spot(at: Vector2) -> Vector2:
	var frame := _frame()
	return frame.position + at * frame.size


func _tween() -> Tween:
	var tween := create_tween()
	_tweens.append(tween)
	return tween


## 지금 그림이 놓이는 네모. 다가가도 지도 밖의 빈 자리가 들어오지 않게 막습니다.
func _frame() -> Rect2:
	var whole := SIZE * minf(size.x / SIZE.x, size.y / SIZE.y) * _zoom
	var eye := _eye
	for i in 2:
		var half := size[i] * 0.5 / whole[i]
		eye[i] = clampf(eye[i], half, 1.0 - half) if half < 0.5 else 0.5
	return Rect2(size * 0.5 - eye * whole, whole)


## 점들을 매끄럽게 이은 선. 그림의 점으로 돌려줍니다.
static func _smooth(points: Array) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in points.size() - 1:
		for k in 16:
			line.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], k / 16.0) * SIZE)
	line.append(points[-1] * SIZE)
	return line


# --- 그리기 ---

func _draw() -> void:
	if art == null:
		if _loaded == null:
			_loaded = load(PICTURE)
		art = _loaded
	var frame := _frame()
	var from := 0.5 - 0.5 * _spread
	var tex := art.get_size()
	draw_texture_rect_region(art, Rect2(frame.position + Vector2(from * frame.size.x, 0), frame.size * Vector2(_spread, 1.0)), Rect2(from * tex.x, 0.0, _spread * tex.x, tex.y))
	if _spread < 1.0:
		for side: float in [-1.0, 1.0]:
			_roll(Vector2(frame.get_center().x + side * 0.5 * _spread * frame.size.x, frame.position.y), frame.size.y, side)


## 아직 펼쳐지지 않은 쪽의 말린 끝. 다 펼쳐질수록 가늘어집니다.
func _roll(at: Vector2, tall: float, side: float) -> void:
	var wide := lerpf(54.0, 12.0, _spread)
	var tint := Color(1, 1, 1, minf((1.0 - _spread) * 12.0, 1.0))
	draw_polygon(_box(Rect2(at.x - side * 34.0, at.y + 12.0, side * 34.0, tall - 24.0)), PackedColorArray([Color(INK, 0.0), Color(INK, 0.45 * tint.a), Color(INK, 0.45 * tint.a), Color(INK, 0.0)]))
	var stops := [[0.0, Color("8a5a30")], [0.22, Color("e9c68a")], [0.45, Color("fff0c9")], [0.75, Color("d9ab69")], [1.0, Color("6e4524")]]
	for i in stops.size() - 1:
		var left: Color = stops[i][1] * tint
		var right: Color = stops[i + 1][1] * tint
		draw_polygon(_box(Rect2(at.x + (stops[i][0] - 0.5) * wide, at.y - 5.0, (stops[i + 1][0] - stops[i][0]) * wide, tall + 10.0)), PackedColorArray([left, right, right, left]))


static func _box(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)])


func _paint() -> void:
	for road in _roads:
		_dashes(road)
	for sign_ in _marks:
		if sign_.t > 0.0:
			_pin(sign_)


## 길의 점선. 빼곡한 그림 위에서도 보이게 밝은 테를 먼저 깝니다.
func _dashes(road: Dictionary) -> void:
	var scale_ := _frame().size.x / SIZE.x
	var end: float = road.long[-1] * road.part
	var strokes: Array[PackedVector2Array] = []
	var from := 0.0
	while from < end:
		var stroke := PackedVector2Array()
		for i in 5:
			stroke.append(spot(_along(road, minf(from + DASH * i / 4.0, end)) / SIZE))
		strokes.append(stroke)
		from += DASH + GAP
	for coat: Array in [[13.0, Color(PAPER, 0.85)], [7.0, ROUTE]]:
		for stroke in strokes:
			if stroke[0].distance_to(stroke[-1]) > 0.5:
				_over.draw_polyline(stroke, coat[1], coat[0] * scale_, true)
				for tip: Vector2 in [stroke[0], stroke[-1]]:
					_over.draw_circle(tip, coat[0] * scale_ * 0.5, coat[1], true, -1.0, true)


## 길을 처음부터 long 만큼 간 자리.
static func _along(road: Dictionary, long: float) -> Vector2:
	var i := clampi((road.long as PackedFloat32Array).bsearch(long), 1, road.long.size() - 1)
	return road.line[i - 1].lerp(road.line[i], inverse_lerp(road.long[i - 1], road.long[i], long))


## 곳의 표시. 위에서 떨어져 꽂히고, 지금 있는 곳은 발밑에서 고리가 번집니다. 이름이 정해진 곳에는 그 옆에 이름을 답니다.
func _pin(sign_: Dictionary) -> void:
	var at := spot(sign_.at).round()
	var fall := maxf(0.0, 1.0 - sign_.t * 5.0)
	var landed := clampf((sign_.t - 0.2) * 5.0, 0.0, 1.0)
	_over.draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
	_over.draw_circle(Vector2.ZERO, 10.0 - 5.0 * fall, Color(INK, 0.55 * (1.0 - fall)), true, -1.0, true)
	if sign_.here:
		for i in 2:
			var beat := fposmod(_clock * 0.55 + i * 0.5, 1.0)
			for coat: Array in [[8.0, PAPER], [4.0, ROUTE]]:
				_over.draw_arc(Vector2.ZERO, 12.0 + 34.0 * beat, 0.0, TAU, 48, Color(coat[1], (1.0 - beat) * landed), coat[0], true)
	_over.draw_set_transform(Vector2.ZERO)
	var bounce := 14.0 * sin(landed * PI) if landed < 1.0 else 2.0 + 2.0 * sin((sign_.t - 0.4) * 3.0)      # 한 번 튀어 오른 뒤에는 천천히 떠 있습니다
	var tip := (at + Vector2(0, -2.0 - 120.0 * fall * fall - bounce)).round()
	var tint := Color(1, 1, 1, minf(sign_.t * 12.0, 1.0))
	var r := 30.0 if sign_.here else 12.0
	var head := tip + Vector2(0, -r - (10.0 if sign_.here else 9.0))
	if sign_.name != "":
		var side := -1.0 if sign_.at.x < 0.5 else 1.0      # 지도의 가운데를 가리지 않게 바깥쪽에 답니다
		_tag(head + Vector2(side * (r - 6.0), 0), side, sign_.name, landed)
	for coat: Array in [[0.0, INK], [3.0, PAPER if sign_.here else ROUTE]]:      # 테를 두른 동그라미와 뾰족한 끝
		var half: float = r * 0.55 - coat[0]
		_over.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -coat[0] * 1.6), head + Vector2(-half, r * 0.72), head + Vector2(half, r * 0.72)]), coat[1] * tint)
		_over.draw_circle(head, r - coat[0], coat[1] * tint, true, -1.0, true)
	if sign_.here:
		_over.draw_texture(_face, (head - _face.get_size() * 0.5).round(), tint)
	else:
		_over.draw_circle(head + Vector2(-3, -3), 2.5, PAPER * tint, true, -1.0, true)


## 곳의 이름표. at 은 표시의 머리에 닿는 자리이고, 꽂힌 뒤에 side 쪽으로 펼쳐집니다(open).
func _tag(at: Vector2, side: float, text: String, open: float) -> void:
	var wide := roundf((_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT).x + 32.0) * open)
	if wide < 12.0:
		return
	var box := Rect2((at - Vector2(wide if side < 0.0 else 0.0, 19)).round(), Vector2(wide, 38.0))
	note(_over, box)
	if open >= 1.0:
		_over.draw_string(_font, box.position + Vector2(15.0 if side < 0.0 else 17.0, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT, INK)


## 모서리를 한 칸씩 깎은 종이쪽지. 말풍선과 같은 모양이고, 지도를 펼친 창의 안내도 이것을 씁니다.
static func note(on: CanvasItem, box: Rect2) -> void:
	for coat: Array in [[Vector2(3, 4), 0.0, Color(INK, 0.35)], [Vector2.ZERO, 0.0, INK], [Vector2.ZERO, 3.0, PAPER]]:
		var slab := Rect2(box.position + coat[0], box.size).grow(-coat[1])
		on.draw_rect(slab.grow_individual(-3, 0, -3, 0), coat[2])
		on.draw_rect(slab.grow_individual(0, -3, 0, -3), coat[2])
