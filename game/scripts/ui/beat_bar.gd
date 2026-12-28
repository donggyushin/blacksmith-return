class_name BeatBar
extends CanvasLayer
## 망치질의 박자(밤의 대장간). 달군 쇠막대 위에, 대장장이가 짚은 자리마다 마을의 쇠붙이에 있던 그 작은 망치 표시가 찍히고, 플레이어가 따라 칠 때마다 그 표시가 달아오릅니다.
## 표시 사이의 너비가 곧 시간이라, 소리를 듣지 못해도 보고 따라 칠 수 있습니다. 첫 표시를 친 뒤로는 작은 불씨가 그 빠르기로 막대 위를 흘러갑니다.
##   lay([0, 0.8])   새 막대를 올립니다(치는 때들). 아직 아무 표시도 없습니다
##   tap(i)          대장장이가 i 번째를 짚었습니다
##   turn()          플레이어의 차례. 누를 키가 나옵니다
##   hit(i)          플레이어가 i 번째를 쳤습니다
##   wipe()          어긋나서 다시 짚습니다. 표시가 지워집니다
##   clear()         거둡니다

const STAMP := "res://assets/ui/stamp.png"
const WIDE := 176.0              # 1초의 너비
const END := 46.0                # 첫 표시와 마지막 표시 바깥으로 남는 쇠
const TALL := 44.0
const FOOT := 116.0              # 화면의 아래 끝에서 막대의 가운데까지
const RISE := 128.0              # 안내 창(coach.gd)이 떠 있는 동안 비켜 올라가는 높이
const DARK := Color("1c0f12")
const COLD := Color("6d2b22")    # 식어 가는 쇠
const WARM := Color("e2571f")
const HOT := Color("ffc24a")
const POP := 0.16                # 표시가 찍히며 커졌다 줄어드는 시간

## 지금 막대가 떠 있는지.
var up := false
## 플레이어의 차례인지.
var asking := false
## 안내 창이 떠 있어 그 위로 비켜 있는지. 누를 키는 안내 창에 적혀 있습니다.
var lift := false

var _face := Control.new()
var _beat: Array = []
var _taps: Array[float] = []     # 표시마다 대장장이가 짚은 뒤 지난 시간. 아직이면 -1
var _hits: Array[float] = []     # 플레이어가 친 뒤 지난 시간
var _open := 0.0
var _high := 0.0
var _clock := 0.0
var _sparks: Array[Dictionary] = []
var _stamp: Texture2D
var _small: FontVariation
var _cap: StyleBoxTexture


func _ready() -> void:
	layer = 4
	_stamp = load(STAMP)
	_small = Coach.font(600)
	_cap = Hud.key_box("key_small", 8, 7, 11)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	add_child(_face)


func lay(beat: Array) -> void:
	_beat = beat
	up = true
	wipe()


func wipe() -> void:
	asking = false
	_taps.assign(_beat.map(func(_at: float) -> float: return -1.0))
	_hits.assign(_taps)


func tap(i: int) -> void:
	_taps[i] = 0.0


func turn() -> void:
	asking = true


func hit(i: int) -> void:
	_hits[i] = 0.0
	for k in 14:
		_sparks.append({"at": Vector2(_x(i), 0.0) + Vector2(randf_range(-10, 10), -TALL * 0.3), "go": Vector2(randf_range(-150, 150), randf_range(-260, -90)), "t": randf_range(0.0, 0.12)})


func clear() -> void:
	up = false
	asking = false


func _process(dt: float) -> void:
	if not up and _open <= 0.0:
		return
	_clock += dt
	_open = move_toward(_open, 1.0 if up else 0.0, dt / 0.22)
	_high = move_toward(_high, 1.0 if lift else 0.0, dt / 0.2)
	for list: Array[float] in [_taps, _hits]:
		for i in list.size():
			if list[i] >= 0.0:
				list[i] += dt
	for spark in _sparks:
		spark.t += dt
		spark.at += spark.go * dt
		spark.go.y += 700.0 * dt
	_sparks.assign(_sparks.filter(func(spark: Dictionary) -> bool: return spark.t < 0.5))
	_face.queue_redraw()


## i 번째 표시가 막대의 가운데에서 옆으로 얼마나 떨어져 있는지.
func _x(i: int) -> float:
	return (_beat[i] - _beat[-1] * 0.5) * WIDE


## 마지막으로 친 것의 번호. 없으면 -1 입니다.
func _last() -> int:
	var last := -1
	for i in _hits.size():
		if _hits[i] >= 0.0:
			last = i
	return last


func _paint() -> void:
	if _open <= 0.0 or _beat.is_empty():
		return
	var out := 1.0 - pow(1.0 - _open, 3.0)
	var middle := Vector2(_face.size.x * 0.5, _face.size.y - FOOT - RISE * smoothstep(0.0, 1.0, _high) + 24.0 * (1.0 - out)).round()
	_face.draw_set_transform(middle)
	var half := roundf(_beat[-1] * WIDE * 0.5 + END)
	_iron(half, out)
	for i in _beat.size():
		_mark(i, out)
	var last := _last()
	if asking and last >= 0 and last < _beat.size() - 1:      # 다음 표시로 흘러가는 불씨
		var x := minf(_x(last) + _hits[last] * WIDE, _x(last + 1))
		for row: Array in [[6.0, Color(1, 0.62, 0.2, 0.5 * out)], [4.0, Color(1, 0.86, 0.45, out)], [2.0, Color(1, 1, 0.9, out)]]:
			_face.draw_rect(Rect2(Vector2(x, -TALL * 0.5 - 6.0).round() - Vector2.ONE * row[0], Vector2.ONE * row[0] * 2.0), row[1])
	for spark in _sparks:
		var fade: float = 1.0 - spark.t / 0.5
		_face.draw_rect(Rect2((spark.at * 0.5).round() * 2.0, Vector2(4, 4) if spark.t < 0.18 else Vector2(2, 2)), Color(1.0, 0.6 + 0.35 * fade, 0.3 * fade, fade * out))
	if asking and not lift and last < _beat.size() - 1:
		var beat := 3.0 * maxf(0.0, sin(_clock * 7.0)) if last < 0 else 0.0
		FerryPanel._key(_face, _small, _cap, Vector2(-half - 48.0, -14.0 - beat), "attack")
	_face.draw_set_transform(Vector2.ZERO)


## 막대. 친 자리의 둘레부터 달아오릅니다. 2px 칸으로 그립니다.
func _iron(half: float, out: float) -> void:
	var body := Rect2(-half, -TALL * 0.5, half * 2.0, TALL)
	_face.draw_rect(body.grow(6), Color(0.03, 0.02, 0.03, 0.42 * out))
	_face.draw_rect(body.grow(2), Color(DARK, out))
	var x := -half
	while x < half:
		var heat := 0.16 + 0.05 * sin(_clock * 2.2 + x * 0.05)
		for i in _beat.size():
			if _hits[i] >= 0.0:
				var near := maxf(0.0, 1.0 - absf(x - _x(i)) / 58.0)
				heat += near * near * (0.95 + 0.9 * exp(-_hits[i] * 5.0))
			elif _taps[i] >= 0.0:
				heat += maxf(0.0, 1.0 - absf(x - _x(i)) / 34.0) * 0.5 * exp(-_taps[i] * 6.0)
		var tone := COLD.lerp(WARM, clampf(heat, 0.0, 1.0)).lerp(HOT, clampf(heat - 0.75, 0.0, 1.0))
		_face.draw_rect(Rect2(x, -TALL * 0.5, 2, TALL), Color(tone, out))
		_face.draw_rect(Rect2(x, -TALL * 0.5, 2, 4), Color(tone.lightened(0.28), out))
		_face.draw_rect(Rect2(x, TALL * 0.5 - 6, 2, 6), Color(tone.darkened(0.34), out))
		x += 2.0


## 망치 표시. 짚은 것은 어둡게 눌려 있고, 친 것은 노랗게 달아오릅니다.
func _mark(i: int, out: float) -> void:
	if _taps[i] < 0.0:
		return
	var since := _hits[i] if _hits[i] >= 0.0 else _taps[i]
	var grow := 1.0 + 0.45 * maxf(0.0, 1.0 - since / POP)
	var size := (_stamp.get_size() * grow).round()
	var tone := Color(1.0, 0.95, 0.72) if _hits[i] >= 0.0 else Color("d98a62")
	if since < POP:
		tone = tone.lerp(Color.WHITE, 0.6)
	_face.draw_texture_rect(_stamp, Rect2((Vector2(_x(i), 0.0) - size * 0.5).round(), size), false, Color(tone, out * (1.0 if _hits[i] >= 0.0 else 0.82)))
