class_name Speech
extends CanvasLayer
## 인물 머리 위의 말풍선. 싸움을 멈추지 않는 짧은 외침에 씁니다. 말은 맵 json 의 싸움의 lines([몇 번째 적, 말, 몇 초 뒤])에 적습니다.
## 머리가 화면 밖에 있어도 말풍선은 화면 안에 남고, 왼쪽 위의 체력 칸을 가리지 않습니다.

const STAY := 1.7
const SIZE := 23
const PAPER := Color("f7efdf")
const INK := Color("2a1c18")
const WIDE := 400.0      # 이보다 길게 뻗는 말은 두 줄로 접습니다. 한 줄로 두면 곁에 선 사람의 머리를 가립니다
const LEAD := 31.0       # 두 줄로 접은 말의 줄 사이
const EDGE := 14.0
const ARROW := 22.0       # 화면 밖의 사람을 가리키는 화살촉의 자리
const GAP := 14.0         # 함께 나온 말풍선 사이의 틈. 위로 비킨 것의 꼬리가 들어갑니다
const SLIDE := 420.0      # 비켜 놓은 말풍선이 옮겨 가는 빠르기(px/초)
const FADE := 0.1         # 이만큼 남으면 사라지는 중이라 자리를 비켜 주지 않습니다(초)

## 연출의 검은 띠가 덮은 높이(cinema.gd 가 적습니다). 말풍선은 띠 안쪽에만 놓입니다.
var bar := 0.0
## 화면 위에 늘 떠 있는 것(되찾은 칼의 셈. ui/tally.gd)의 자리. 말풍선이 겹치면 그 아래로 내려옵니다.
var above := Rect2()
## 체력 칸이 차지하는 왼쪽 위의 자리. 함께 싸우는 동료가 많으면 칸도 늘어나 아래로 길어집니다(hud.gd).
var corner := Vector2(300, 118)
## 화면 틀. 숨어 있는 동안에는 체력 칸의 자리에도 말풍선을 놓습니다.
var hud: Hud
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
## tag 는 말하는 사람의 이름입니다. 적어 두면, 그 사람이 화면 밖에 있을 때 이름과 그쪽을 가리키는 화살촉을 함께 그립니다(멀리서 외치는 말).
## beside 를 적으면 말풍선이 그 사람을 가리지 않게 옆으로 비켜 놓입니다.
func say(who: Node2D, text: String, after := 0.0, stay := STAY, tag := "", beside: Node2D = null) -> void:
	_said.append({"who": who, "text": text, "t": -after, "stay": stay, "tag": tag, "beside": beside})


## 크게 외치거나(size 는 글자의 크기) 여럿이 한목소리로 말합니다. 곧바로 나오고, 다른 사람의 말풍선을 밀어내지 않습니다.
func call_out(who: Node2D, text: String, stay: float, size := SIZE) -> void:
	_said.append({"who": who, "text": text, "t": 0.0, "stay": stay, "tag": "", "beside": null, "size": size})


## 읽는 데 걸리는 만큼 말풍선이 머무는 시간.
static func reading(text: String) -> float:
	return clampf(0.8 + 0.085 * text.length(), 1.5, 3.2)


func clear() -> void:
	_said.clear()


## 떠 있는 text 를 먼저 거둡니다. 그 말의 뒤에 가려지면 안 되는 볼거리가 나올 때 씁니다.
func cut(text: String) -> void:
	for line: Dictionary in _said:
		if line.text == text and line.t >= 0.0:
			line.t = maxf(line.t, line.stay - FADE)


## 지금 보이는 말들.
func showing() -> Array:
	return _said.filter(func(line: Dictionary) -> bool: return line.t >= 0.0).map(func(line: Dictionary) -> String: return line.text)


## 지금 말하고 있는 사람들.
func talking() -> Array:
	return _said.filter(func(line: Dictionary) -> bool: return line.t >= 0.0).map(func(line: Dictionary) -> Node2D: return line.who)


func step(dt: float) -> void:
	for line: Dictionary in _said.duplicate():
		var before: float = line.t
		line.t += dt
		if line.t >= 0.0 and not line.has("heard"):      # 말풍선에서 들은 이름도 그때부터 압니다(names.gd)
			line.heard = true
			Names.hear(line.text)
			for other: Dictionary in _said.duplicate():      # 같은 사람의 앞말은 그 자리에서 지웁니다
				if not is_same(other, line) and is_same(other.who, line.who) and other.has("heard"):
					_said.erase(other)
		# 조금이라도 늦춰 적은 말(after)은 앞말을 물러나게 하고 나옵니다. 곧바로 나온 말은 함께 떠 있고, _arrange 가 비켜 놓습니다
		if before < 0.0 and line.t >= 0.0:
			for other: Dictionary in _said:
				if not is_same(other, line) and other.t >= 0.0:
					other.t = maxf(other.t, other.stay - 0.08)
		# 말하던 사람이 쓰러지면 말도 끊깁니다
		if line.t > line.stay or not is_instance_valid(line.who) or not line.who.alive():
			_said.erase(line)
	_arrange(dt)
	_face.queue_redraw()


## 함께 떠 있는 말풍선이 겹치지 않게 놓습니다. 먼저 나온 것은 제자리에 두고 뒤에 나온 것을 비켜 놓습니다. 옮겨 가는 길이 다른 말풍선을 덮으면 미끄러지지 않고 바로 옮깁니다.
func _arrange(dt: float) -> void:
	var taken: Array[Rect2] = []
	for line: Dictionary in _said:
		if line.t < 0.0 or not is_instance_valid(line.who) or line.stay - line.t <= FADE:
			continue
		var home := _home(line)
		var off := _aside(home, taken, line.get("off", Vector2.ZERO))
		var next := (line.get("off", off) as Vector2).move_toward(off, SLIDE * dt)
		var box := Rect2(home.position + next, home.size)
		line.off = off if taken.any(func(other: Rect2) -> bool: return other.intersects(box)) else next
		taken.append(Rect2(home.position + (line.off as Vector2), home.size))


## home 에 놓일 말풍선이 taken 과 겹치지 않으려면 옮길 만큼. 위, 왼쪽, 오른쪽 가운데 가장 조금 옮기는 쪽이고, 이미 비켜 있으면(was) 그쪽을 지킵니다.
func _aside(home: Rect2, taken: Array[Rect2], was: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var least := INF
	for way: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		var at := home
		var moved := true
		while moved:
			moved = false
			for other in taken:
				if at.grow(GAP * 0.5).intersects(other):
					at.position = Vector2(at.position.x, other.position.y - at.size.y - GAP) if way == Vector2.UP else Vector2(other.position.x - at.size.x - GAP if way == Vector2.LEFT else other.end.x + GAP, at.position.y)
					moved = true
		var off := at.position - home.position
		if off == Vector2.ZERO:
			return off
		if not _open(at):
			continue
		var cost := off.length() - (60.0 if was.dot(way) > 1.0 else 0.0)
		if cost < least:
			least = cost
			best = off
	return best


## 말풍선을 놓아도 되는 자리인지. 화면 안이고, 체력 칸과 위의 셈을 가리지 않습니다.
func _open(box: Rect2) -> bool:
	var frame := Rect2(EDGE, bar + EDGE, _face.size.x - EDGE * 2.0, _face.size.y - (bar + EDGE) * 2.0)
	return frame.encloses(box) and not above.intersects(box) and not (bar <= 0.0 and hud.visible and box.position.x < corner.x and box.position.y < corner.y)


func _paint() -> void:
	for line: Dictionary in _said:
		if line.t >= 0.0 and is_instance_valid(line.who):
			_bubble(line)


## 말하는 사람의 머리 위. 꼬리가 가리킬 자리입니다.
func _tip(line: Dictionary) -> Vector2:
	var view: Transform2D = line.who.get_global_transform_with_canvas()
	return view.origin + Vector2(0, -line.who.head) * view.get_scale().y


## 말풍선이 놓이는 자리. 함께 떠 있는 것들과 겹치지 않게 비킨 만큼까지 셉니다.
func place(line: Dictionary) -> Rect2:
	var home := _home(line)
	return Rect2(home.position + line.get("off", Vector2.ZERO), home.size)


## 저 혼자일 때 놓일 자리. 말하는 사람의 머리 위입니다.
func _home(line: Dictionary) -> Rect2:
	var letter: int = line.get("size", SIZE)
	var rows := _rows(line)
	var size := Vector2(roundf(_wide(rows, letter)) + 36.0, letter * 2.0 + LEAD * (rows.size() - 1))
	var tip := _tip(line)
	var at := tip + Vector2(-size.x * 0.5, -size.y - 12.0)
	if is_instance_valid(line.beside):
		var view: Transform2D = line.beside.get_global_transform_with_canvas()
		var feet := view.origin
		var body := Rect2(feet + Vector2(-46, -line.beside.head) * view.get_scale().y, Vector2(92, line.beside.head) * view.get_scale().y)
		if body.intersects(Rect2(at, size)):      # 꼬리가 머리 위에 남는 데까지 비킵니다
			at.x = maxf(body.position.x - size.x - 4.0, tip.x - size.x + 26.0) if feet.x >= tip.x else minf(body.end.x + 4.0, tip.x - 26.0)
	var edge := EDGE + (ARROW if _away(line) != 0.0 else 0.0)
	at.x = clampf(at.x, edge, _face.size.x - size.x - edge)
	at.y = clampf(at.y, bar + EDGE, _face.size.y - bar - size.y - EDGE)
	if bar <= 0.0 and hud.visible and at.x < corner.x and at.y < corner.y:
		at.y = corner.y       # 연출 중에는 화면 틀이 숨어 있어 피하지 않아도 됩니다
	if above.intersects(Rect2(at, size)):
		at.y = above.end.y + 8.0
	return Rect2(at, size)


## 말풍선에 적을 줄들. 너무 길면 가운데에 가까운 낱말 사이에서 한 번 접고, 그 둘레에 문장의 끝이 있으면 거기서 접습니다. 크게 외치는 말은 접지 않습니다.
func _rows(line: Dictionary) -> PackedStringArray:
	if not line.has("rows"):
		line.rows = PackedStringArray([line.text])
		if not line.has("size") and _wide(line.rows, SIZE) > WIDE:
			var least := INF
			for i in range(1, line.text.length() - 1):
				if line.text[i] == " ":
					var two := PackedStringArray([line.text.left(i), line.text.substr(i + 1)])
					var cost := _wide(two, SIZE) - (70.0 if line.text[i - 1] in ".!?…" else 0.0)
					if cost < least:
						least = cost
						line.rows = two
	return line.rows


func _wide(rows: PackedStringArray, letter: int) -> float:
	var out := 0.0
	for row in rows:
		out = maxf(out, _font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, letter).x)
	return out


## 이름을 적어 둔 사람이 화면 밖에 있으면 그쪽(-1 왼쪽, 1 오른쪽). 화면 안이면 0.
func _away(line: Dictionary) -> float:
	var x := _tip(line).x
	return 0.0 if line.tag == "" or (x >= 0.0 and x <= _face.size.x) else signf(x - _face.size.x * 0.5)


## 지금 보이는 말풍선이 모두 검은 띠 안쪽에 있는지. 시험이 봅니다.
func in_frame() -> bool:
	var open := Rect2(0, bar, _face.size.x, _face.size.y - bar * 2.0)
	return _said.all(func(line: Dictionary) -> bool: return line.t < 0.0 or open.encloses(place(line)))


## 함께 떠 있는 말풍선이 서로 겹치지 않는지. 시험이 봅니다.
func apart() -> bool:
	var boxes: Array[Rect2] = []
	for line: Dictionary in _said:
		if line.t >= 0.0 and is_instance_valid(line.who) and line.stay - line.t > FADE:
			var box := place(line)
			if boxes.any(func(other: Rect2) -> bool: return other.intersects(box)):
				return false
			boxes.append(box)
	return true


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
	var letter: int = line.get("size", SIZE)
	var rows := _rows(line)
	for i in rows.size():
		_face.draw_string(_font, at + Vector2(18, roundf(letter * 1.35) + LEAD * i), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, letter, ink)
	var side := _away(line)
	if side != 0.0:
		var from := at + Vector2(size.x + 5.0 if side > 0.0 else -5.0, size.y * 0.5)
		for i in 5:
			_face.draw_rect(Rect2(roundf(from.x + side * i * 3.0) - 1.5, from.y - 13.0 + i * 3.0, 3.0, 26.0 - i * 6.0), paper)
		var wide := _font.get_string_size(line.tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0
		var name_at := (at + Vector2(size.x - wide - 8.0 if side > 0.0 else 8.0, -17)).round()
		_slab(Rect2(name_at, Vector2(wide, 22)), ink)
		_face.draw_string(_font, name_at + Vector2(8, 16), line.tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, paper)


func _slab(rect: Rect2, color: Color) -> void:
	_face.draw_rect(Rect2(rect.position + Vector2(3, 0), Vector2(rect.size.x - 6.0, 3)), color)
	_face.draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size - Vector2(0, 6)), color)
	_face.draw_rect(Rect2(rect.position + Vector2(3, rect.size.y - 3.0), Vector2(rect.size.x - 6.0, 3)), color)
