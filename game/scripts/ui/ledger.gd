class_name Ledger
extends CanvasLayer
## 펼친 약탈 장부. 왼쪽 쪽의 큰 글씨는 도적단의 기록이고, 그 밑의 작고 가지런한 글씨는 리드가 덧붙인 것입니다. 주인공이 소리 내어 읽는 만큼 글씨가 진해집니다.
## 틀(town.gd)에 하나씩 딸려 있습니다(town.ledger). 표에는 {"read": "bell"} 처럼 적고, 스크립트에서는 이렇게 씁니다.
##   open(장)         펼칩니다. 이미 펼쳐져 있으면 그 장으로 넘깁니다. 다 읽고 공격 키로 넘기면 passed 가 켜집니다
##   await strike()   펼쳐 둔 장의 글씨에 줄을 죽 긋습니다
##   close()          덮습니다
##   rehearse(장)     곧 펼칠 장을 미리 준비해 둡니다. 표에 적은 것은 rehearsal.gd 가 저절로 부릅니다

const BOOK := "res://assets/ui/ledger_open.png"
const SKETCH := "res://assets/ui/ledger_%s.png"      # 오른쪽 쪽에 리드가 그려 둔 그림. 없으면 빈 쪽입니다
const ROUGH := "res://assets/fonts/Dokdo-Regular.ttf"
const NEAT := "res://assets/fonts/NanumPenScript-Regular.ttf"
## 장 → [도적단의 기록의 줄들, 리드가 덧붙인 말의 줄들]. 대본의 글자 그대로이고, 말이 끊기는 자리에서 줄을 나눴습니다.
const PAGES := {
	"bell": [["여관 —", "저녁 종 하나."], ["이 종이 울리면 온 마을이", "저녁을 먹는다고 함."]],
	"comb": [["방앗간 할머니 —", "은빗 하나."], ["두 손으로 꼭 쥐고 계셨음.", "꼭 돌려드릴 것."]],
	"horse": [["빵집 막내 —", "나무 말 하나."], ["왼쪽 귀가 없음. 이름은 '번개'.", "우느라 숨이 찬데도,", "이름은 알려 줌."]],
	"swords": [["대장간 —", "칼 열두 자루."], ["그중 하나는 내 허리에 있음.", "아직 말하지 못함."]],
}
const BIG := 62
const SMALL := 41
const WRITTEN := Vector2(100, 78)                       # 왼쪽 쪽에서 글이 시작하는 자리(책 그림 안의 자리)
const DRAWN := Vector2(686, 236)                        # 오른쪽 쪽에서 그림의 가운데
const LEAF := Rect2(483, 6, 404, 488)                   # 넘기는 종이가 되는 오른쪽 쪽
const SPINE := 479.0
const BLOOD := Color("3b1d13")                          # 도적의 잉크
const INK := Color("453a63")                            # 리드의 잉크
const FAINT := 0.26                                     # 아직 읽지 않은 글씨의 진하기
const PACE := 13.0                                      # 1초에 읽는 글자
const REST := 0.35                                      # 큰 글씨를 읽고 작은 글씨로 넘어가는 틈
const TURN := 0.42                                      # 종이 한 장이 넘어가는 시간
const STROKE := 0.34                                    # 줄 하나를 긋는 시간
const DAB := 2                                          # 한 장에 미리 그려 보는 글자 수

## 펼쳐져 있는지.
var up := false
## 다 읽고 넘겼는지.
var passed := true
var page := ""

var _face := Control.new()
var _book: Texture2D
var _rough: Font
var _neat: Font
var _small: FontVariation
var _cap: StyleBoxTexture
var _old := ""            # 넘기는 동안 밑에 깔린 앞 장
var _turn := 1.0
var _open := 0.0
var _said := 0.0          # 읽은 글자
var _cut := 0.0           # 그은 줄의 수
var _clock := 0.0
var _drawn := {}          # 장 → 오른쪽 쪽의 그림. 그리는 동안 버려지지 않게 들고 있습니다
var _practice: Array = []      # 보이지 않게 미리 그려 볼 글자들 [글꼴, 크기, 글자]
var _tried := {}               # 그 글자들을 골라 둔 장
var _read := {}                # 뒤에서 읽어 둔 파일


func _ready() -> void:
	layer = 5
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	add_child(_face)


func open(which: String) -> void:
	_fetch(which)
	_old = page if up else ""
	_turn = 0.0 if up else 1.0
	page = which
	up = true
	passed = false
	_said = 0.0
	_cut = 0.0
	Sound.play("page_turn", -3.0)


func _fetch(which: String) -> void:
	if _book == null:
		_book = load(BOOK)
		_rough = load(ROUGH)
		_neat = load(NEAT)
		_small = Coach.font(600)
		_cap = Hud.key_box("key_small", 8, 7, 11)
	if not _drawn.has(which) and ResourceLoader.exists(SKETCH % which):
		_drawn[which] = load(SKETCH % which)


## 곧 펼칠 장을 미리 준비합니다. 다 됐으면 true 이고, 그때까지 매 프레임 부릅니다.
## 책과 글꼴을 뒤에서 읽은 뒤, 그 장의 글자를 한 장에 두 자씩 보이지 않게 그려 봅니다. 붓글씨는 한 자를 처음 그리는 데 1ms 가 넘게 걸려, 펼치는 순간에 한꺼번에 그리면 화면이 멈칫합니다.
func rehearse(which: String) -> bool:
	if not _tried.has(which):
		var reading := false
		for path: String in [BOOK, ROUGH, NEAT, SKETCH % which]:
			if _read.has(path) or not ResourceLoader.exists(path):
				continue
			match ResourceLoader.load_threaded_get_status(path):
				ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
					ResourceLoader.load_threaded_request(path)
					reading = true
				ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					reading = true
				_:
					_read[path] = ResourceLoader.load_threaded_get(path)
		if reading:
			return false
		_fetch(which)
		_tried[which] = true
		for i in 2:
			for letter: String in "".join(PAGES[which][i]):
				var one: Array = [[_rough, BIG], [_neat, SMALL]][i] + [letter]
				if letter not in "— " and one not in _practice:
					_practice.append(one)
	_face.queue_redraw()
	return _practice.is_empty()


func press() -> void:
	if passed or _turn < 1.0:
		return
	if _said < _long():
		_said = _long()
	else:
		passed = true


## 다 읽었는지.
func full() -> bool:
	return up and _said >= _long()


## 펼쳐 둔 장의 글씨에 위에서부터 줄을 죽 긋습니다. small 이 거짓이면 큰 글씨에만 긋습니다.
func strike(small := true) -> void:
	_said = _long()
	var many: int = PAGES[page][0].size() + (PAGES[page][1].size() if small else 0)
	for i in many:
		Sound.play("pen_stroke", -4.0)
		var draw := create_tween()
		draw.tween_property(self, "_cut", i + 1.0, STROKE).set_trans(Tween.TRANS_SINE)
		await draw.finished
		await get_tree().create_timer(0.12).timeout


## sec 가 0 이면 바로 사라집니다.
func close(sec := 0.16) -> void:
	up = false
	passed = true
	if sec <= 0.0:
		_open = 0.0
		_face.queue_redraw()


func _process(delta: float) -> void:
	if not up and _open <= 0.0:
		return
	_clock += delta
	_open = move_toward(_open, 1.0 if up else 0.0, delta / (0.3 if up else 0.16))
	_turn = move_toward(_turn, 1.0, delta / TURN)
	if up and _open >= 1.0 and _turn >= 1.0:
		_said = minf(_said + delta * PACE, _long())
	_face.queue_redraw()


## 다 읽는 데 걸리는 글자 수. 줄과 줄, 두 글 사이의 틈도 셉니다.
func _long() -> float:
	var long := REST * PACE + 1.5
	for line: String in PAGES[page][0] + PAGES[page][1]:
		long += line.length() + 1.0
	return long


# --- 그리기 ---

func _paint() -> void:
	for one: Array in _practice.slice(0, DAB):
		_face.draw_char(one[0], Vector2(-200, -200), one[2], one[1], Color.TRANSPARENT)
	_practice = _practice.slice(DAB)
	if _open <= 0.0:
		return
	var out := 1.0 - pow(1.0 - _open, 3.0)
	_face.draw_rect(Rect2(Vector2.ZERO, _face.size), Color(0.03, 0.02, 0.03, 0.62 * out))
	var size := _book.get_size()
	var grow := lerpf(0.93, 1.0, out)
	var corner := ((_face.size - size * grow) * 0.5 + Vector2(0, 26.0 * (1.0 - out))).round()
	_stand(corner, grow)
	_face.draw_texture_rect(_book, Rect2(Vector2(7, 12), size), false, Color(0, 0, 0, 0.4 * out))
	_face.draw_texture(_book, Vector2.ZERO, Color(1, 1, 1, out))
	var x := smoothstep(0.0, 1.0, _turn)
	if _turn >= 1.0:
		_write(page, out)
		_sketch(page, out)
	else:      # 왼쪽 쪽은 넘어온 종이가 덮을 때까지 앞 장이고, 오른쪽 쪽은 종이가 들리면 다음 장입니다
		_write(_old, 1.0)
		_sketch(page, 1.0)
		if x < 0.5:
			var wide := 1.0 - x * 2.0
			_stand(corner + Vector2(SPINE * (1.0 - wide), 0), 1.0, wide)
			_leaf(LEAF, wide)
			_sketch(_old, 1.0)
		else:
			var wide := x * 2.0 - 1.0
			_stand(corner + Vector2(SPINE * (1.0 - wide), 0), 1.0, wide)
			_leaf(Rect2(72, 6, 404, 488), wide)
			_write(page, 1.0)
	_stand(Vector2.ZERO, 1.0)
	if full() and not passed:
		var at := Vector2(corner.x + size.x + 16.0, _face.size.y - 92.0 + 2.0 * sin(_clock * 4.0)).round()
		FerryPanel._key(_face, _small, _cap, at, "attack")
		_face.draw_string(_small, at + Vector2(36, 20), "넘기기", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("f7efdf"))


func _stand(at: Vector2, grow: float, wide := 1.0) -> void:
	_face.draw_set_transform(at, 0.0, Vector2(grow * wide, grow))


## 넘어가는 종이. 서 있을수록 그늘집니다.
func _leaf(part: Rect2, wide: float) -> void:
	_face.draw_texture_rect_region(_book, part, part, Color.WHITE.darkened(0.34 * (1.0 - wide)))


func _write(which: String, out: float) -> void:
	if which == "":
		return
	var done := _said if which == page else 9999.0
	var at := WRITTEN + Vector2(0, BIG * 0.86)
	var row := 0
	for line: String in PAGES[which][0]:
		done = _line(_rough, BIG, line, at, Color(BLOOD, out), done, which, row)
		at.y += BIG * 1.06
		row += 1
	done -= REST * PACE
	at.y += 4.0
	for line: String in PAGES[which][1]:
		done = _line(_neat, SMALL, line, at + Vector2(4, 0), Color(INK, out), done, which, row)
		at.y += SMALL * 1.1
		row += 1


## 한 줄을 쓰고, 남은 읽은 글자 수를 돌려줍니다. 글꼴에 없는 긴 줄(—)은 붓으로 긋습니다.
func _line(font: Font, size: int, line: String, at: Vector2, ink: Color, done: float, which: String, row: int) -> float:
	var x := at.x
	for i in line.length():
		var shade := lerpf(FAINT, 1.0, clampf((done - i) / 2.5, 0.0, 1.0))
		var tone := Color(ink, ink.a * shade)
		if line[i] == "—":
			var y := at.y - size * 0.33
			_face.draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 16, y - 4), Vector2(x + 50, y - 2), Vector2(x + 54, y + 2), Vector2(x + 30, y + 3), Vector2(x + 3, y + 5)]), tone)
			x += 56.0
		else:
			_face.draw_char(font, Vector2(x, at.y), line[i], size, tone)
			x += font.get_char_size(line.unicode_at(i), size).x
	if which == page and _cut > row:
		var far := lerpf(at.x - 8.0, x + 8.0, minf(_cut - row, 1.0))
		var y := at.y - size * 0.32
		var line_: PackedVector2Array = []
		for k in 13:
			var part := k / 12.0
			line_.append(Vector2(lerpf(at.x - 8.0, far, part), y + 2.2 * sin(part * 5.0 + row * 2.0) - 3.0 * part))
		_face.draw_polyline(line_, Color(INK, ink.a), 4.0 if size == BIG else 3.0)
	return done - line.length() - 1.0


func _sketch(which: String, out: float) -> void:
	if _drawn.has(which):
		_face.draw_texture(_drawn[which], (DRAWN - _drawn[which].get_size() * 0.5).round(), Color(1, 1, 1, 0.92 * out))
