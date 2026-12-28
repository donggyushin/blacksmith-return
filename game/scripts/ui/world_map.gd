class_name WorldMap
extends Control
## 세계의 지도. 말린 양피지를 펼치고(unroll), 곳을 표시하고(mark), 길을 점선으로 톡톡 찍어 나가고(trace), 한 곳으로 다가갑니다(focus).
## 동그라미를 치고(ring), 찍은 길을 지우고(rub), 지금 있는 곳의 표시를 길을 따라 떠나보낼 수도 있습니다(travel).
## 곳과 길은 story/atlas.gd 의 이름으로 부릅니다. M 으로 펼쳐 보는 창(map_window.gd)과, 지도를 보며 길을 고르는 장면(world/plan.gd)이 함께 씁니다.
## 양피지 뒤의 햇살과 펼치는 순간의 빛, 소리까지 여기에 있으므로, 부르는 쪽은 화면을 가득 채우게 놓기만 합니다.
## 그림은 tools/import_art.sh 가 넣습니다(tools/art/world_map.py).

const PICTURE := "res://assets/ui/world_map.png"
const PUFF := preload("res://assets/ui/map_smoke.png")
const SIZE := Vector2(1920, 1080)      # 그림의 크기. 길의 점선은 이 점으로 잽니다
const MIDDLE := Vector2(0.5, 0.5)
const MARGIN := 12.0                   # 양피지 둘레로 보이는 햇살의 폭
const PAPER := Color("fff6df")
const INK := Color("4a2c1a")
const ROUTE := Color("bd2a18")         # 길의 점선과 표시. 양피지에 찍은 붉은 잉크
const EDGE := Color("f7e6ba", 0.8)     # 점선과 동그라미가 그림에 묻히지 않게 두르는 테
const LIGHT := Color("fffbea")
const GLOW := Color("ffd684")
const BY_FIRE := Color("eed8bd")       # 밤에 불빛으로 보는 양피지
const DASH := 20.0                     # 점선 한 칸의 길이와 사이
const GAP := 16.0
const POP := 0.13                      # 한 칸이 도장처럼 찍히는 시간
const FALL := 0.2                      # 표시가 떨어져 꽂히기까지
const TEXT := 22

static var _loaded: Texture2D          # 맵이 바뀌어도 다시 읽지 않습니다

## 그릴 그림. 시안을 바꿔 볼 때만 따로 넣습니다.
var art: Texture2D
## 첫 마을의 대장간 굴뚝에 연기가 오르는지(Atlas.kindled).
var smoking := false
## 양피지 뒤에 햇살을 그릴지. 밤에 펴는 지도의 뒤에는 어둠만 있습니다.
var sunny := true
## 아래에서 이만큼은 대화 창에 가립니다. 지도를 그만큼 올려, 보는 곳이 늘 창의 위에 옵니다.
var low := 0.0

var _over := Control.new()             # 길과 표시. 도트 그림이라 흐려지지 않게 따로 그립니다
var _spread := 1.0                     # 펼쳐진 정도(0~1)
var _eye := MIDDLE                     # 가운데에 오는 그림 안의 자리
var _zoom := 1.0
var _marks: Array[Dictionary] = []     # {"at", "name", "here", "t": 나타난 뒤 지난 시간(음수면 기다리는 중), "hop": 뛰어오른 높이}
var _roads: Array[Dictionary] = []     # {"id", "line": 지나는 점들, "long": 점마다 처음부터의 길이, "dashes": 칸마다 시작하는 길이, "step": 한 칸에 걸리는 시간, "t", "gone": 지워진 정도(0~1)}
var _rings: Array[Dictionary] = []     # {"at", "wide", "t"}
var _tweens: Array[Tween] = []
var _pan: Tween
var _clock := 0.0
var _age := 0.0                        # 펼친 뒤 지난 시간
var _font := Coach.font(700)
var _face: Texture2D = load("res://assets/ui/plate_hero.png")


## 지도의 그림. 읽는 데 한순간 걸리므로, 펼칠 장면은 화면이 어두울 때 먼저 불러 둡니다.
static func picture() -> Texture2D:
	if _loaded == null:
		_loaded = load(PICTURE)
	return _loaded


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
	_age += delta
	for sign_ in _marks:
		if absf(sign_.at.x - 0.5) <= 0.5 * _spread:      # 그 자리까지 펼쳐진 뒤에 나타납니다
			sign_.t += delta
			if sign_.t >= FALL and sign_.t - delta < FALL:
				Sound.play("map_pin", -5.0, 0.05)
	for ring_ in _rings:
		ring_.t += delta
		if ring_.t > 0.0 and ring_.t - delta <= 0.0:
			Sound.play("map_ring", -4.0, 0.03)
	for road in _roads:
		var before := _stamped(road)
		road.t += delta
		var now := _stamped(road)
		if now > before and (road.step > 0.08 or now % 2 == 1):      # 빨리 찍을 때는 한 칸 걸러 소리를 냅니다
			Sound.play("map_dot", -9.0, 0.1)
	queue_redraw()
	_over.queue_redraw()


## 표시와 길을 모두 지우고 전체가 보이는 처음 모습으로 돌립니다.
func clear() -> void:
	for tween in _tweens:
		tween.kill()
	_tweens.clear()
	_marks.clear()
	_roads.clear()
	_rings.clear()
	low = 0.0
	sunny = true
	_spread = 1.0
	_eye = MIDDLE
	_zoom = 1.0


## 말린 양피지가 가운데에서 양옆으로 sec 초에 걸쳐 펼쳐집니다.
func unroll(sec := 0.6) -> void:
	_spread = 0.0
	_age = 0.0
	Sound.play("map_open", -4.0, 0.03)
	_tween().tween_property(self, "_spread", 1.0, sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## 양옆에서 가운데로 도르르 말려 치워집니다.
func roll_up(sec := 0.45) -> void:
	Sound.play("map_open", -9.0, 0.03)
	var away := _tween()
	away.tween_property(self, "_spread", 0.0, sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	away.tween_callback(hide)


## 아래의 px 만큼을 대화 창에 내주고 지도를 올립니다. 0 이면 되돌립니다.
func lift(px: float, sec: float) -> void:
	_tween().tween_property(self, "low", px, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## 곳(Atlas.PLACES)을 after 초 뒤에 표시합니다. here 이면 지금 있는 곳이라 주인공의 얼굴이 꽂힙니다.
func mark(place: String, here := false, after := 0.0) -> void:
	_marks.append({"at": Atlas.PLACES[place].at, "name": Atlas.PLACES[place].get("name", ""), "here": here, "t": -after, "hop": 0.0})


## 곳의 둘레에 after 초 뒤에 동그라미를 칩니다.
func ring(place: String, after := 0.0) -> void:
	_rings.append({"at": Atlas.PLACES[place].at, "wide": Atlas.PLACES[place].get("wide", 1.0), "t": -after})


## 길(Atlas.ROADS)의 점선을 after 초 뒤부터 sec 초에 걸쳐 한 칸씩 찍어 나갑니다.
func trace(road: String, sec: float, after := 0.0) -> void:
	var line := _smooth(Atlas.ROADS[road])
	var row := {"id": road, "line": line, "long": _lengths(line), "dashes": [], "t": -after, "gone": 0.0}
	for k in int((row.long[-1] + GAP) / (DASH + GAP)):
		var middle := _along(row, k * (DASH + GAP) + DASH * 0.5)
		if not Atlas.PLACES.values().any(func(place: Dictionary) -> bool: return middle.distance_to(place.at * SIZE) < place.get("keep", 0.0)):
			row.dashes.append(k * (DASH + GAP))
	row.step = sec / row.dashes.size()
	_roads.append(row)


## 찍은 길을 처음부터 끝까지 sec 초에 걸쳐 쓸어 지웁니다. 찍는 도중이었으면 거기서 멈춥니다.
func rub(road: String, sec: float) -> void:
	for row in _roads.filter(func(r: Dictionary) -> bool: return r.id == road):
		row.dashes.resize(_stamped(row))
		Sound.play("map_rub", -8.0, 0.05)
		var wipe := _tween()
		wipe.tween_method(func(part: float) -> void: row.gone = part, 0.0, 1.0, sec)
		wipe.tween_callback(func() -> void: _roads.erase(row))


## 아직 찍히지 않은 표시나 점선이 있는지. 서둘러 넘긴 연출이 다 찍히기를 기다릴 때 봅니다.
func busy() -> bool:
	return _roads.any(func(road: Dictionary) -> bool: return _stamped(road) < road.dashes.size()) or _marks.any(func(sign_: Dictionary) -> bool: return sign_.t < FALL)


## 지금 있는 곳의 표시가 점선을 한 칸씩 밟고 뛰어, sec 초 동안 길에서 to 에 가장 가까운 데까지 갑니다.
func travel(road: String, to: Vector2, sec: float) -> void:
	var line := _smooth(Atlas.ROADS[road])
	var row := {"line": line, "long": _lengths(line)}
	var near := 0
	for i in line.size():
		if line[i].distance_to(to * SIZE) < line[near].distance_to(to * SIZE):
			near = i
	for sign_ in _marks:
		if sign_.here:
			sign_.name = ""
			sign_.home = sign_.at
			_tween().tween_method(_hop.bind(sign_, row), 0.0, roundf(row.long[near] / (DASH + GAP)), sec)


func _hop(steps: float, sign_: Dictionary, road: Dictionary) -> void:
	var before: int = sign_.get("steps", 0)
	sign_.at = (sign_.home as Vector2).lerp(_along(road, steps * (DASH + GAP)) / SIZE, minf(steps, 1.0))
	sign_.hop = 13.0 * absf(sin(steps * PI))
	sign_.steps = int(steps + 0.02)
	if sign_.steps > before:
		Sound.play("map_dot", -6.0, 0.08)


## sec 초에 걸쳐 그림 안의 자리 at 으로 다가갑니다. closer 는 크기의 배수이고, 1 이면 전체가 보이는 크기입니다.
func focus(at: Vector2, sec: float, closer := 1.0) -> void:
	if _pan:
		_pan.kill()      # 다 가기 전에 다른 곳을 보면, 앞의 것이 뒤늦게 끌고 가지 않게 합니다
	_pan = _tween().set_parallel()
	_pan.tween_property(self, "_eye", at, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pan.tween_property(self, "_zoom", closer, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## 그림 안의 자리(0~1)가 지금 놓인 자리.
func spot(at: Vector2) -> Vector2:
	var frame := _frame()
	return frame.position + at * frame.size


## 대화 창에 가리지 않는 자리.
func room() -> Rect2:
	return Rect2(Vector2.ONE * MARGIN, size - Vector2(MARGIN * 2.0, MARGIN * 2.0 + low))


func _tween() -> Tween:
	var tween := create_tween()
	_tweens.append(tween)
	return tween


## 지금 그림이 놓이는 네모. 다가가도 지도 밖의 빈 자리가 들어오지 않게 막습니다.
func _frame() -> Rect2:
	var clear_ := room()
	var whole := SIZE * minf(clear_.size.x / SIZE.x, (size.y - MARGIN * 2.0) / SIZE.y) * _zoom
	var eye := _eye
	for i in 2:
		var half := clear_.size[i] * 0.5 / whole[i]
		eye[i] = clampf(eye[i], half, 1.0 - half) if half < 0.5 else 0.5
	return Rect2(clear_.get_center() - eye * whole, whole)


## 점들을 매끄럽게 이은 선. 그림의 점으로 돌려줍니다.
static func _smooth(points: Array) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in points.size() - 1:
		for k in 16:
			line.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], k / 16.0) * SIZE)
	line.append(points[-1] * SIZE)
	return line


## 선의 점마다 처음부터의 길이.
static func _lengths(line: PackedVector2Array) -> PackedFloat32Array:
	var long := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		long.append(long[-1] + line[i].distance_to(line[i - 1]))
	return long


## 지금까지 찍힌 칸 수.
static func _stamped(road: Dictionary) -> int:
	return mini(floori(road.t / road.step) + 1, road.dashes.size()) if road.t >= 0.0 else 0


# --- 그리기 ---

func _draw() -> void:
	if sunny:
		_sunshine()
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.06, 0.72 * _spread))
	if art == null:
		art = picture()
	var frame := _frame()
	var from := 0.5 - 0.5 * _spread
	var tex := art.get_size()
	draw_texture_rect_region(art, Rect2(frame.position + Vector2(from * frame.size.x, 0), frame.size * Vector2(_spread, 1.0)), Rect2(from * tex.x, 0.0, _spread * tex.x, tex.y), Color.WHITE if sunny else BY_FIRE)
	if smoking and absf(Atlas.SMOKE.x - 0.5) < 0.5 * _spread:
		draw_texture_rect(PUFF, Rect2(frame.position + Atlas.SMOKE * frame.size, PUFF.get_size() * frame.size.x / SIZE.x), false, Color.WHITE if sunny else BY_FIRE)
	if _spread < 1.0:
		for side: float in [-1.0, 1.0]:
			_roll(Vector2(frame.get_center().x + side * 0.5 * _spread * frame.size.x, frame.position.y), frame.size.y, side)


## 양피지 뒤의 햇살. 펼쳐지는 동안에는 양옆으로 쏟아지고, 다 펼쳐지면 둘레로만 보입니다.
func _sunshine() -> void:
	var middle := size * 0.5
	var far := middle.length() * 1.05
	var alpha := minf(_age * 8.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(GLOW, alpha))
	for i in 24:
		var from := Vector2.from_angle(TAU * i / 24.0) * far
		var to := Vector2.from_angle(TAU * (i + 1) / 24.0) * far
		draw_polygon(PackedVector2Array([middle, middle + from, middle + to]), PackedColorArray([Color(LIGHT, alpha), Color(LIGHT, 0.0), Color(LIGHT, 0.0)]))
	for i in 14:
		var way := TAU * i / 14.0 + _age * 0.12
		var half := 0.075 + 0.03 * sin(i * 2.4)
		draw_polygon(PackedVector2Array([middle, middle + Vector2.from_angle(way - half) * far, middle + Vector2.from_angle(way + half) * far]),
			PackedColorArray([Color(1, 1, 1, 0.9 * alpha), Color(1, 1, 1, 0.15 * alpha), Color(1, 1, 1, 0.15 * alpha)]))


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
	for ring_ in _rings:
		if ring_.t > 0.0:
			_circle(ring_)
	for sign_ in _marks:
		if sign_.t > 0.0:
			_pin(sign_)
	# 펼치는 순간 지도가 환하게 빛났다가 가라앉습니다
	var flash := maxf(0.0, 1.0 - _age * 1.6)
	_over.draw_rect(Rect2(Vector2.ZERO, size), Color(LIGHT, 0.65 * flash * flash))
	_twinkle()


## 길의 점선. 한 칸씩 크게 떠 있다가 꾹 찍힙니다. 빼곡한 그림 위에서도 보이게 밝은 테를 먼저 깝니다.
func _dashes(road: Dictionary) -> void:
	var scale_ := _frame().size.x / SIZE.x
	var strokes: Array[Array] = []      # [칸의 점들, 두께의 배수, 진하기]
	for k in range(int(road.gone * road.dashes.size()), _stamped(road)):
		var press := clampf((road.t - k * road.step) / POP, 0.0, 1.0)
		var big := lerpf(2.1, 1.0, 1.0 - pow(1.0 - press, 3.0))
		var stroke := PackedVector2Array()
		var from: float = road.dashes[k]
		var middle := spot(_along(road, from + DASH * 0.5) / SIZE)
		for i in 5:
			var at := spot(_along(road, minf(from + DASH * i / 4.0, road.long[-1])) / SIZE)
			stroke.append(middle + (at - middle) * big)
		strokes.append([stroke, big, minf(press * 3.0, 1.0)])
	for coat: Array in [[12.5, EDGE], [7.0, ROUTE]]:
		for row in strokes:
			var stroke: PackedVector2Array = row[0]
			var thick: float = coat[0] * scale_ * row[1]
			var color := Color(coat[1], coat[1].a * row[2])
			if stroke[0].distance_to(stroke[-1]) > 0.5:
				_over.draw_polyline(stroke, color, thick, true)
				for tip: Vector2 in [stroke[0], stroke[-1]]:
					_over.draw_circle(tip, thick * 0.5, color, true, -1.0, true)


## 길을 처음부터 long 만큼 간 자리.
static func _along(road: Dictionary, long: float) -> Vector2:
	var i := clampi((road.long as PackedFloat32Array).bsearch(long), 1, road.long.size() - 1)
	return road.line[i - 1].lerp(road.line[i], inverse_lerp(road.long[i - 1], road.long[i], long))


## 붓으로 친 동그라미. 손으로 그린 것처럼 한 바퀴를 조금 넘겨 그립니다.
func _circle(ring_: Dictionary) -> void:
	var scale_ := _frame().size.x / SIZE.x
	var drawn := 1.0 - pow(1.0 - clampf(ring_.t / 0.45, 0.0, 1.0), 2.0)
	var line := PackedVector2Array()
	for i in int(54.0 * drawn) + 1:
		var way := -2.2 + TAU * i / 48.0
		line.append(spot(ring_.at) + Vector2.from_angle(way) * Vector2(96.0, 62.0) * ring_.wide * (1.0 + 0.0022 * i) * scale_)
	if line.size() > 1:
		for coat: Array in [[11.5, EDGE], [6.0, ROUTE]]:
			_over.draw_polyline(line, coat[1], coat[0] * scale_, true)
			for tip: Vector2 in [line[0], line[-1]]:
				_over.draw_circle(tip, coat[0] * scale_ * 0.5, coat[1], true, -1.0, true)


## 곳의 표시. 위에서 떨어져 꽂히고, 지금 있는 곳은 발밑에서 고리가 번집니다. 다른 곳은 막 꽂혔을 때만 고리가 크게 번져 눈길을 끕니다.
## 이름이 정해진 곳에는 그 옆에 이름을 답니다.
func _pin(sign_: Dictionary) -> void:
	var at := spot(sign_.at).round()
	var fall := maxf(0.0, 1.0 - sign_.t / FALL)
	var landed := clampf((sign_.t - FALL) * 5.0, 0.0, 1.0)
	_over.draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
	_over.draw_circle(Vector2.ZERO, 12.0 - 6.0 * fall, Color(INK, 0.55 * (1.0 - fall)), true, -1.0, true)
	for i in 2 if sign_.here else 3:
		var beat := fposmod(_clock * 0.55 + i * 0.5, 1.0) if sign_.here else clampf((sign_.t - FALL) / 0.8 - i * 0.45, 0.0, 1.0)
		for coat: Array in [[8.0, PAPER], [4.0, ROUTE]] if sign_.here else [[17.0, PAPER], [9.0, ROUTE]]:
			if beat > 0.0:
				_over.draw_arc(Vector2.ZERO, 12.0 + (34.0 if sign_.here else 98.0) * beat, 0.0, TAU, 48, Color(coat[1], (1.0 - beat) * landed), coat[0], true)
	_over.draw_set_transform(Vector2.ZERO)
	var bounce := 14.0 * sin(landed * PI) if landed < 1.0 else 2.0 + 2.0 * sin((sign_.t - 0.4) * 3.0)      # 한 번 튀어 오른 뒤에는 천천히 떠 있습니다
	var tip := (at + Vector2(0, -2.0 - 120.0 * fall * fall - bounce - sign_.hop)).round()
	var tint := Color(1, 1, 1, minf(sign_.t * 12.0, 1.0))
	var r := 30.0 if sign_.here else 19.0
	var head := tip + Vector2(0, -r - 11.0)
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
		_over.draw_circle(head, 6.5, PAPER * tint, true, -1.0, true)


## 곳의 이름표. at 은 표시의 머리에 닿는 자리이고, 꽂힌 뒤에 side 쪽으로 펼쳐집니다(open).
func _tag(at: Vector2, side: float, text: String, open: float) -> void:
	var wide := roundf((_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT).x + 32.0) * open)
	if wide < 12.0:
		return
	var box := Rect2((at - Vector2(wide if side < 0.0 else 0.0, 19)).round(), Vector2(wide, 38.0))
	note(_over, box)
	if open >= 1.0:
		_over.draw_string(_font, box.position + Vector2(15.0 if side < 0.0 else 17.0, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT, INK)


## 지도 위에서 반짝이는 별빛. 한 번 반짝일 때마다 자리를 옮깁니다. 거의 모두 펼치는 동안 한 번만 반짝이고, 다섯만 남습니다.
func _twinkle() -> void:
	for i in 26:
		var beat := _age * 0.9 + fposmod(i * 0.618, 1.0)
		if i >= 5 and beat >= 1.0:
			continue
		var where := floorf(beat) * 26.0 + i
		var at := (Vector2(fposmod(where * 0.6180, 1.0), fposmod(where * 0.7549, 1.0)) * size * 0.5).floor() * 2.0      # 도트 두 칸에 맞춥니다
		var long := 2.0 * roundf((3.0 + i % 3) * sin(fposmod(beat, 1.0) * PI))
		for arm: Vector2 in [Vector2(long, 0), Vector2(0, long)]:
			_over.draw_rect(Rect2(at - arm, arm * 2.0 + Vector2(2, 2)), GLOW)
			_over.draw_rect(Rect2(at - arm * 0.5, arm + Vector2(2, 2)), Color.WHITE)
		if long >= 6.0:
			_over.draw_rect(Rect2(at - Vector2(2, 2), Vector2(6, 6)), Color.WHITE)


## 모서리를 한 칸씩 깎은 종이쪽지. 말풍선과 같은 모양이고, 지도를 펼친 창의 안내도 이것을 씁니다.
static func note(on: CanvasItem, box: Rect2) -> void:
	for coat: Array in [[Vector2(3, 4), 0.0, Color(INK, 0.35)], [Vector2.ZERO, 0.0, INK], [Vector2.ZERO, 3.0, PAPER]]:
		var slab := Rect2(box.position + coat[0], box.size).grow(-coat[1])
		on.draw_rect(slab.grow_individual(-3, 0, -3, 0), coat[2])
		on.draw_rect(slab.grow_individual(0, -3, 0, -3), coat[2])
