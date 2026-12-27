class_name Speech
extends CanvasLayer
## 인물 머리 위의 말풍선. 싸움을 멈추지 않는 짧은 외침에 씁니다. 말은 맵 json 의 싸움의 lines([몇 번째 적, 말, 몇 초 뒤])에 적습니다.
## 머리가 화면 밖에 있어도 말풍선은 화면 안에 남고, 왼쪽 위의 체력 칸을 가리지 않습니다.

const STAY := 1.7
const SIZE := 23
const PAPER := Color("f7efdf")
const INK := Color("2a1c18")
const EDGE := 14.0
const HEALTH := Vector2(300, 118)      # 체력 칸이 차지하는 왼쪽 위의 자리

## 연출의 검은 띠가 덮은 높이(cinema.gd 가 적습니다). 말풍선은 띠 안쪽에만 놓입니다.
var bar := 0.0
var _face := Control.new()
var _said: Array[Dictionary] = []
var _font: FontVariation


func _ready() -> void:
	layer = 2
	_font = Coach.font(700)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	add_child(_face)


## who 는 머리의 높이(head)를 아는 사람입니다(Actor 또는 Companion).
func say(who: Node2D, text: String, after := 0.0, stay := STAY) -> void:
	_said.append({"who": who, "text": text, "t": -after, "stay": stay})


## 읽는 데 걸리는 만큼 말풍선이 머무는 시간.
static func reading(text: String) -> float:
	return clampf(0.8 + 0.085 * text.length(), 1.5, 3.2)


func clear() -> void:
	_said.clear()


## 지금 보이는 말들.
func showing() -> Array:
	return _said.filter(func(line: Dictionary) -> bool: return line.t >= 0.0).map(func(line: Dictionary) -> String: return line.text)


func step(dt: float) -> void:
	for line: Dictionary in _said.duplicate():
		var before: float = line.t
		line.t += dt
		# 뒷말이 나오면 앞말은 바로 물러나, 가까이 선 두 사람의 말이 겹치지 않습니다
		if before < 0.0 and line.t >= 0.0:
			for other: Dictionary in _said:
				if other != line and other.t >= 0.0:
					other.t = maxf(other.t, other.stay - 0.08)
		# 말하던 사람이 쓰러지면 말도 끊깁니다
		if line.t > line.stay or not is_instance_valid(line.who) or not line.who.alive():
			_said.erase(line)
	_face.queue_redraw()


func _paint() -> void:
	for line: Dictionary in _said:
		if line.t >= 0.0 and is_instance_valid(line.who):
			_bubble(line)


## 말하는 사람의 머리 위. 꼬리가 가리킬 자리입니다.
func _tip(line: Dictionary) -> Vector2:
	var view: Transform2D = line.who.get_global_transform_with_canvas()
	return view.origin + Vector2(0, -line.who.head) * view.get_scale().y


## 말풍선이 놓일 자리.
func place(line: Dictionary) -> Rect2:
	var wide := _font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	var size := Vector2(roundf(wide) + 36.0, 46.0)
	var at := _tip(line) + Vector2(-size.x * 0.5, -size.y - 12.0)
	at.x = clampf(at.x, EDGE, _face.size.x - size.x - EDGE)
	at.y = clampf(at.y, bar + EDGE, _face.size.y - bar - size.y - EDGE)
	if bar <= 0.0 and at.x < HEALTH.x and at.y < HEALTH.y:
		at.y = HEALTH.y       # 연출 중에는 화면 틀이 숨어 있어 피하지 않아도 됩니다
	return Rect2(at, size)


## 지금 보이는 말풍선이 모두 검은 띠 안쪽에 있는지. 시험이 봅니다.
func in_frame() -> bool:
	var open := Rect2(0, bar, _face.size.x, _face.size.y - bar * 2.0)
	return _said.all(func(line: Dictionary) -> bool: return line.t < 0.0 or open.encloses(place(line)))


func _bubble(line: Dictionary) -> void:
	var tip := _tip(line)
	var pop := 1.0 - pow(1.0 - minf(line.t * 7.0, 1.0), 3.0)
	var alpha := minf(pop, clampf((line.stay - line.t) * 6.0, 0.0, 1.0))
	var box := place(line)
	var size := box.size
	var at := (box.position + Vector2(0, 10.0 * (1.0 - pop))).round()
	var paper := Color(PAPER, alpha)
	var ink := Color(INK, alpha)
	# 모서리를 한 칸씩 깎은 네모. 도트 그림 옆에서 어울리게 둥글리지 않습니다
	_slab(Rect2(at + Vector2(3, 5), size), Color(0.02, 0.01, 0.03, 0.35 * alpha))
	_slab(Rect2(at, size), ink)
	_slab(Rect2(at + Vector2(3, 3), size - Vector2(6, 6)), paper)
	# 꼬리는 말풍선이 머리 위에 있을 때만 답니다
	if at.y + size.y < tip.y:
		var x := clampf(tip.x, at.x + 20.0, at.x + size.x - 20.0)
		for i in 4:
			var half := 10.0 - i * 3.0
			_face.draw_rect(Rect2(roundf(x) - half, at.y + size.y - 3.0 + i * 3.0, half * 2.0, 3.0), ink)
			if half > 3.0:
				_face.draw_rect(Rect2(roundf(x) - half + 3.0, at.y + size.y - 3.0 + i * 3.0, half * 2.0 - 6.0, 3.0), paper)
	_face.draw_string(_font, at + Vector2(18, 31), line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, ink)


func _slab(rect: Rect2, color: Color) -> void:
	_face.draw_rect(Rect2(rect.position + Vector2(3, 0), Vector2(rect.size.x - 6.0, 3)), color)
	_face.draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size - Vector2(0, 6)), color)
	_face.draw_rect(Rect2(rect.position + Vector2(3, rect.size.y - 3.0), Vector2(rect.size.x - 6.0, 3)), color)
