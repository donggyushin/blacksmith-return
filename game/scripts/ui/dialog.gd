class_name Dialog
extends CanvasLayer
## 화면 아래의 대화 창. 이름표와 큰 글씨로, 플레이어가 누를 때까지 기다립니다(기획서 4.9).
## 말풍선(speech.gd)은 싸움을 멈추지 않는 짧은 외침에, 이 창은 이야기를 전하는 대화에 씁니다.
## 글자가 나오는 중에 누르면 한 번에 다 나오고, 다 나온 뒤에 누르면 넘어갑니다(press).

const SIZE := Vector2(920, 128)
const FLOOR := 14.0          # 화면 아래 끝에서 띄우는 높이
const TEXT := 29
const WIDE := SIZE.x - 80.0  # 한 줄의 너비
const NAME := 21
const FAST := 34.0           # 1초에 나오는 글자 수
const PAPER := Color("17110f")
const EDGE := Color("8a6a3c")
const INK := Color("f7efdf")
const DIM := Color("a99b88")
const FLIP := 0.5            # 이름을 듣고 이름표가 바뀌며 반짝이는 시간
# 초상화. 누구의 어느 그림을 어떤 모양으로 쓸지는 story/faces.gd 에 있습니다
const BUST := 320.0          # 상반신의 너비
const BUST_EDGE := 30.0      # 상반신과 화면 옆 끝의 사이. 대화 창보다 바깥으로 나가야 가운데의 사람들을 가리지 않습니다
const ROUND := 76.0          # 둥근 초상화의 반지름
const ROUND_AT := Vector2(10, -52)      # 대화 창의 위 모서리에서 바깥쪽과 아래쪽으로 잰 그 가운데. 말의 첫 글자를 덮지 않을 만큼 바깥입니다
const COME := 0.18           # 나타나는 시간
const LEAVE := 0.12          # 물러나는 시간
const NOD := 0.16            # 같은 사람이 말을 이을 때 살짝 움직이는 시간
const EVEN := preload("res://assets/shaders/portrait.gdshader")

## 창이 떠 있는지.
var open := false
## 지금의 말이 넘어갔는지. 연출이 기다리며 읽습니다.
var passed := true
## 연출의 아래쪽 검은 띠가 덮은 높이(cinema.gd 가 적습니다). 상반신은 띠의 위에 섭니다.
var bar := 0.0
## 세계의 지도가 그 띠까지 덮고 있는지(fight.gd 가 적습니다). 그동안에는 상반신이 설 띠를 여기서 그립니다.
var papered := func() -> bool: return false
## 일러스트나 어둠이 화면을 덮고 있는지(fight.gd 가 적습니다). 그동안에는 상반신이 서지 않습니다.
var veiled := func() -> bool: return false
## 그 사람이 지금 입은 시트의 이름(fight.gd 가 적습니다). 앞치마를 두른 대장장이처럼 차림이 바뀌면 초상화도 바뀝니다.
var wearing := func(who: String) -> String: return who
## 이 이야기에서만 바꾸는 쪽: 누구 → "left" 나 "right". 적지 않은 사람은 주인공이 왼쪽, 나머지는 오른쪽입니다. 바뀐 쪽의 초상화는 뒤집어, 늘 화면의 가운데를 봅니다.
var sides := {}

var _face := Control.new()
var _stand := Control.new()      # 초상화를 그리는 겹. 상반신은 대화 창의 뒤, 둥근 것은 앞입니다
var _style := Faces.style()
var _busts: Array[Dictionary] = []      # 서 있는 초상화: {who, art, left(왼쪽에 서는지), turned(뒤집었는지), show(나타난 정도), nod}. 말하는 사람이 바뀌면 앞사람은 물러나는 동안만 남습니다
var _speaking := ""      # 초상화가 있는 사람이 말하고 있으면 그 사람
var _who := {}
var _key := ""
var _left := false      # 이름표와 초상화가 왼쪽에 서는지
var _news := []      # 이 말에서 처음 듣는 이름(Names.news). 그 이름의 글자가 다 나오는 순간 이름표가 바뀝니다
var _flip := 0.0     # 이름표가 이름으로 막 바뀌어 반짝이는 남은 시간
var _text := ""
var _laid := ""      # 줄을 나눈 _text. 빈칸 하나를 줄바꿈 하나로 바꾼 것이라 글자 수는 같습니다
var _shown := 0.0
var _rise := 0.0
var _clock := 0.0
var _font: FontVariation
var _strong: FontVariation
## 저절로 넘어가는 말의 글자가 나오는 빠르기. 0 이면 누를 때까지 기다리는 말입니다. 저절로 넘어가는 말에는 누르라는 표시를 하지 않습니다.
var _auto := 0.0
## 넘기는 방법을 아직 알려 주지 않았으면 true. 처음 한 번만 적습니다.
var _hint := true


func _ready() -> void:
	layer = 7
	_font = Coach.font(600)
	_strong = Coach.font(800)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	_stand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stand.clip_contents = _style == "bust"
	_stand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR      # 섞는 것은 EVEN 이 도트의 사이에서만 합니다
	_stand.material = ShaderMaterial.new()
	_stand.material.shader = EVEN
	_stand.draw.connect(_paint_busts)
	add_child(_stand)
	add_child(_face)
	if _style == "round":
		move_child(_face, 0)


## who 는 Names.WHO 의 열쇠입니다. auto(1초에 나오는 글자 수)를 적으면 부른 쪽이 때맞춰 다음 말로 넘기는 말입니다.
func say(who: String, text: String, auto := 0.0) -> void:
	_learn()
	_auto = auto
	_key = Names.key(who)
	_who = Names.row(who)
	_left = sides.get(_key, "left" if _who.left else "right") == "left"
	_news = Names.news(text)
	_flip = 0.0
	_text = text
	_laid = lay(_font, text, TEXT, WIDE)
	_shown = 0.0
	open = true
	passed = false
	_call_face()


## 말하는 사람의 초상화를 세웁니다. 이미 서 있으면 그림만 바꾸고 살짝 움직입니다.
func _call_face() -> void:
	var art := Faces.art(_key, _text, wearing.call(_key)) if _style != "none" else null
	_speaking = "" if art == null else _key
	if art == null:
		return
	for one in _busts:
		if one.who == _key and one.left == _left:
			one.art = art
			one.nod = NOD
			_busts.erase(one)
			_busts.append(one)
			return
	_busts.append({"who": _key, "art": art, "left": _left, "turned": _left != _who.left, "show": 0.0, "nod": 0.0})


## 한글은 그대로 두면 낱말 가운데에서도 줄이 바뀝니다. 넘치는 낱말을 통째로 다음 줄로 내립니다.
static func lay(font: Font, text: String, size: int, wide: float) -> String:
	var out := ""
	var line := ""
	for word in text.split(" "):
		if line == "":
			line = word
		elif font.get_string_size(line + " " + word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide:
			out += line + "\n"
			line = word
		else:
			line += " " + word
	return out + line


func close() -> void:
	_learn()
	open = false
	passed = true


## 글자가 upto 만큼 나왔을 때까지 들은 이름을 압니다. 적지 않으면 이 말을 끝까지 들은 것입니다.
func _learn(upto := 9999) -> void:
	for one: Array in _news.duplicate():
		if one[1] <= upto:
			_news.erase(one)
			Names.heard[one[0]] = true
			if one[0] == _key:
				_flip = FLIP


## 지금 이름표에 적힌 말. 시험이 읽습니다.
func tag() -> String:
	return Names.tag(_key) if open else ""


## 글자가 다 나왔는지.
func full() -> bool:
	return _shown >= _text.length()


func press() -> void:
	if not open or passed:
		return
	if not full():
		_shown = _text.length()
	else:
		passed = true
		_hint = _hint and _auto > 0.0


## 누르라는 표시가 보이는지.
func asking() -> bool:
	return full() and not passed and _auto <= 0.0


## 지금 떠 있는 말. 시험이 읽습니다.
func showing() -> String:
	return _text if open else ""


## 지금까지 나온 글자의 수. 말에 맞춰 무엇을 하나씩 보일 때 읽습니다.
func said() -> int:
	return int(_shown) if open else 0


## 창이 놓이는 자리.
func place() -> Rect2:
	return Rect2(Vector2((_face.size.x - SIZE.x) * 0.5, _face.size.y - SIZE.y - FLOOR), SIZE)


func _process(delta: float) -> void:
	_clock += delta
	_rise = move_toward(_rise, 1.0 if open else 0.0, delta * 6.0)
	if open and not passed:
		_shown = minf(_shown + delta * (_auto if _auto > 0.0 else FAST), _text.length())
	_learn(int(_shown))
	_flip = maxf(_flip - delta, 0.0)
	_step_busts(delta)
	_face.queue_redraw()


func _step_busts(delta: float) -> void:
	_stand.position = Vector2.ZERO
	_stand.size = _face.size - Vector2(0, bar if _style == "bust" else 0.0)
	var hidden: bool = veiled.call()
	for one: Dictionary in _busts.duplicate():
		var on: bool = open and one.who == _speaking and one.left == _left
		var up := on and not hidden
		one.show = move_toward(one.show, float(up), delta / (COME if up else LEAVE))
		one.nod = maxf(one.nod - delta, 0.0)
		if not on and one.show <= 0.0:
			_busts.erase(one)
	_stand.queue_redraw()


func _paint() -> void:
	if _rise <= 0.0 or _who.is_empty():
		return
	var ease_ := 1.0 - pow(1.0 - _rise, 3.0)
	var box := place()
	box.position.y += roundf(16.0 * (1.0 - ease_))
	var tint: Color = _who.color
	if _style == "bust" and papered.call():
		_face.draw_rect(Rect2(0, _face.size.y - bar, _face.size.x, bar), Color(0, 0, 0, ease_))
	# 모서리를 한 칸씩 깎은 네모. 도트 그림 옆에서 어울리게 둥글리지 않습니다
	_slab(Rect2(box.position + Vector2(4, 6), box.size), Color(0.0, 0.0, 0.0, 0.45 * ease_))
	_slab(box, Color(EDGE, ease_))
	_slab(box.grow(-3.0), Color(PAPER, 0.94 * ease_))
	_face.draw_rect(Rect2(box.position + Vector2(10, 9), Vector2(box.size.x - 20, 2)), Color(EDGE, 0.35 * ease_))
	# 이름표. 주인공은 왼쪽, 상대는 오른쪽에 달아 누가 말하는지 자리로도 알게 합니다
	var label := Names.tag(_key)
	var wide := roundf(_strong.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME).x) + 34.0
	var in_ := 26.0 if _style != "round" or _speaking == "" else ROUND - ROUND_AT.x + 10.0      # 둥근 초상화가 있으면 그 안쪽에 답니다
	var tag := Rect2(Vector2(box.position.x + in_ if _left else box.end.x - in_ - wide, box.position.y - 20.0), Vector2(wide, 36.0))
	var fresh := _flip / FLIP      # 이름을 막 들었으면 이름표가 살짝 튀며 밝아집니다
	tag.position.y -= roundf(5.0 * sin(fresh * PI))
	_slab(tag, Color(EDGE.lerp(tint.lightened(0.5), fresh), ease_))
	_slab(tag.grow(-3.0), Color(tint.darkened(0.62).lerp(tint, fresh * 0.6), ease_))
	_face.draw_string(_strong, tag.position + Vector2(17, 26), label, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME, Color(tint.lightened(0.35 + 0.5 * fresh), ease_))
	# 말. 창보다 길면 줄을 바꿉니다
	var said := _laid.substr(0, int(_shown))
	_face.draw_multiline_string(_font, box.position + Vector2(40, 60), said, HORIZONTAL_ALIGNMENT_LEFT, WIDE, TEXT, 2, Color(INK, ease_))
	if asking():
		var blink := 0.5 + 0.5 * sin(_clock * 6.0)
		var at := box.end + Vector2(-44, -28 + roundf(blink * 3.0))
		for i in 4:      # 아래를 가리키는 세모
			_face.draw_rect(Rect2(at + Vector2(i * 3, i * 3), Vector2(24 - i * 6, 3)), Color(EDGE.lightened(0.4), ease_))
		if _hint:
			var how := "Space 또는 클릭"
			var w := _font.get_string_size(how, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			_face.draw_string(_font, box.end + Vector2(-56 - w, -15), how, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(DIM, ease_))


func _paint_busts() -> void:
	for one in _busts:
		if one.show <= 0.0:
			continue
		var ease_: float = 1.0 - pow(1.0 - one.show, 3.0)
		var art: Texture2D = one.art
		var dip := roundf(4.0 * sin(one.nod / NOD * PI))
		if _style == "round":
			_medal(one, ease_, dip)
			continue
		var box := _bust_box(one)
		box.position += Vector2((-1.0 if one.left else 1.0) * roundf(26.0 * (1.0 - ease_)), dip)
		if one.turned:
			box.size.x = -box.size.x      # 너비가 음수이면 같은 자리에 뒤집어 그립니다
		_stand.draw_texture_rect(art, box, false, Color(1, 1, 1, ease_))


## 같은 그림의 얼굴만 둥글게 오려 대화 창의 모서리에 붙입니다.
func _medal(one: Dictionary, ease_: float, dip: float) -> void:
	var mid := _medal_at(one.left) + Vector2(0, dip)
	var art: Texture2D = one.art
	var head: Array = Faces.HEAD[one.who]
	var tall := float(art.get_height()) / art.get_width()
	var rim := PackedVector2Array()
	var cut := PackedVector2Array()
	for i in 64:
		var way := Vector2.from_angle(TAU * i / 64.0)
		rim.append(mid + way * ROUND)
		cut.append(Vector2(head[0] + (-way.x if one.turned else way.x) * head[2], (head[1] + way.y * head[2]) / tall))
	_stand.draw_circle(mid + Vector2(3, 5), ROUND + 5.0, Color(0, 0, 0, 0.4 * ease_))
	_stand.draw_circle(mid, ROUND + 5.0, Color(EDGE, ease_))
	_stand.draw_circle(mid, ROUND + 2.0, Color(PAPER, ease_))
	_stand.draw_polygon(rim, PackedColorArray([Color(1, 1, 1, ease_)]), cut, art)


func _medal_at(left: bool) -> Vector2:
	var box := place()
	return Vector2(box.position.x - ROUND_AT.x if left else box.end.x + ROUND_AT.x, box.position.y + ROUND_AT.y)


func _bust_box(one: Dictionary) -> Rect2:
	var tall: float = BUST * one.art.get_height() / one.art.get_width()
	return Rect2(BUST_EDGE if one.left else _stand.size.x - BUST_EDGE - BUST, _stand.size.y - tall, BUST, tall)


## 말하는 사람의 초상화가 화면에서 덮는 자리. 서 있지 않으면 빈 네모입니다. 시험이 사람을 가리는지 봅니다.
func covers() -> Rect2:
	for one in _busts:
		if one.who == _speaking and one.left == _left and one.show > 0.0:
			return _bust_box(one) if _style == "bust" else Rect2(_medal_at(one.left) - Vector2.ONE * ROUND, Vector2.ONE * ROUND * 2.0)
	return Rect2()


func _slab(box: Rect2, color: Color) -> void:
	_face.draw_rect(Rect2(box.position + Vector2(3, 0), Vector2(box.size.x - 6.0, 3)), color)
	_face.draw_rect(Rect2(box.position + Vector2(0, 3), box.size - Vector2(0, 6)), color)
	_face.draw_rect(Rect2(box.position + Vector2(3, box.size.y - 3.0), Vector2(box.size.x - 6.0, 3)), color)
