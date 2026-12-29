class_name Tally
extends CanvasLayer
## 되찾은 칼의 셈. 화면 위 가운데에 작은 칼 열두 자루가 한 줄로 서 있고, 되찾을 때마다 왼쪽부터 하나씩 빛납니다(숯가마: world/kiln.gd).
## 열한 자루를 되찾으면 끝의 한 자리가 빈 채로 남습니다. 연출의 검은 띠 위에도 그대로 보입니다.

const ART := preload("res://assets/ui/sword_mark.png")
const MANY := 12
const STEP := 30.0          # 한 자루의 너비와 사이
const TOP := 18.0
const POP := 0.5            # 막 되찾은 칼이 번쩍이며 제자리에 앉는 시간
const EMPTY := Color(0.07, 0.05, 0.08, 0.62)
const RIM := Color(0.97, 0.86, 0.60, 0.40)
const SHAPE := "shader_type canvas_item; varying vec4 tint; void vertex() { tint = COLOR; } void fragment() { COLOR = vec4(tint.rgb, tint.a * step(0.5, texture(TEXTURE, UV).a)); }"

## 보이는지.
var open := false
## 빛나는 칼의 수.
var count := 0
var _seen := 0.0
var _pops: Array[float] = []      # 칼마다, 빛나기 시작한 뒤 지난 시간
var _ask := 9.0                   # 빈 자리를 짚어 보이기 시작한 뒤 지난 시간
var _slots := Control.new()       # 빈 자리(그림의 모양만)
var _face := Control.new()


func _ready() -> void:
	layer = 5
	var flat := ShaderMaterial.new()
	flat.shader = Shader.new()
	flat.shader.code = SHAPE
	_slots.material = flat
	for face: Control in [_slots, _face]:
		face.set_anchors_preset(Control.PRESET_FULL_RECT)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(face)
	_slots.draw.connect(_paint_slots)
	_face.draw.connect(_paint)
	_pops.resize(MANY)
	reset()


func reset() -> void:
	open = false
	_seen = 0.0
	put(0)


## 소리와 번쩍임 없이 바로 many 자루로 둡니다.
func put(many: int) -> void:
	count = many
	_pops.fill(9.0)
	_ask = 9.0


## 되찾은 수가 many 가 됐습니다. 늘었으면 새로 빛나는 칼이 하나씩 번쩍입니다.
func set_to(many: int) -> void:
	for i in range(count, mini(many, MANY)):
		_pops[i] = -0.09 * (i - count)
	if many > count:
		Sound.play("anvil_tap", -13.0, 0.03)
	count = mini(many, MANY)


## 셈이 차지하는 자리. 보이지 않는 동안에는 비어 있습니다. 말풍선이 여기를 비킵니다(ui/speech.gd 의 above). 위에서 내려오는 동안에도 다 내려온 자리라, 말풍선이 한 번에 비켜 놓입니다.
func frame() -> Rect2:
	if not open:
		return Rect2()
	var half := Vector2(ART.get_size()) * 0.5
	return Rect2(_seat(0) - half, Vector2.ZERO).expand(_seat(MANY - 1) + half)


## 아직 비어 있는 자리가 천천히 두 번 밝아집니다.
func ask() -> void:
	_ask = 0.0


func _process(delta: float) -> void:
	_seen = move_toward(_seen, 1.0 if open else 0.0, delta * 3.0)
	visible = _seen > 0.0
	_ask += delta
	for i in MANY:
		_pops[i] += delta
	_slots.queue_redraw()
	_face.queue_redraw()


## 다 내려왔을 때의 자리.
func _seat(i: int) -> Vector2:
	var left := (_face.size.x - STEP * (MANY - 1)) * 0.5
	return Vector2(roundf(left + STEP * i), TOP + ART.get_height() * 0.5)


func _at(i: int) -> Vector2:
	return _seat(i) - Vector2(0, roundf(24.0 * (1.0 - smoothstep(0.0, 1.0, _seen))))


func _paint_slots() -> void:
	var size := Vector2(ART.get_size())
	for i in MANY:
		var at := _at(i) - (size * 0.5).floor()
		var call_ := sin(clampf(_ask / 2.6, 0.0, 1.0) * TAU * 2.0 - PI * 0.5) * 0.5 + 0.5 if i >= count and _ask < 2.6 else 0.0
		for off: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_slots.draw_texture(ART, at + off * (1.0 + call_), Color(RIM, (RIM.a + 0.6 * call_) * _seen))
		_slots.draw_texture(ART, at, Color(EMPTY, EMPTY.a * _seen))
		if call_ > 0.0:
			_slots.draw_texture(ART, at, Color(1.0, 0.84, 0.5, 0.30 * call_ * _seen))


func _paint() -> void:
	var size := Vector2(ART.get_size())
	for i in count:
		var t := _pops[i]
		if t < 0.0:
			continue
		var x := clampf(t / POP, 0.0, 1.0)
		var big := 1.0 + 0.55 * pow(1.0 - x, 3.0)
		var rect := Rect2(_at(i) - (size * big * 0.5).floor(), size * big)
		_face.draw_texture_rect(ART, rect, false, Color(1.0 + 1.6 * (1.0 - x), 1.0 + 1.5 * (1.0 - x), 1.0 + 1.1 * (1.0 - x), _seen))
		if x < 1.0:      # 칼끝에서 번지는 별빛
			var ray := roundf(18.0 * sin(x * PI))
			var at := _at(i) + Vector2(0, -6)
			_face.draw_rect(Rect2(at - Vector2(ray, 1), Vector2(ray * 2.0, 2)), Color(1.0, 0.97, 0.82, (1.0 - x) * _seen))
			_face.draw_rect(Rect2(at - Vector2(1, ray), Vector2(2, ray * 2.0)), Color(1.0, 0.97, 0.82, (1.0 - x) * _seen))
