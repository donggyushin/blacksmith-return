class_name Pod
extends Prop
## 거미줄에 감겨 굵은 가지에 매달린 것: 고블린이 든 고치(props/pod_a, pod_b)와, 실에 묶인 감자 자루(sack_webbed). 그림과 매달린 높이는 tools/art/goblin_pods.py 가 정하고, 매다는 것은 grove.gd 입니다.
## 가지에 묶인 자리를 축으로 흔들립니다. 고블린은 눈만 내놓고 이쪽저쪽을 보다가(look), 이따금 버둥거립니다(squirm). 베면(cut) 크게 흔들리며 뜯기고, 다 뜯기면 열려 빈 고치만 남습니다(unwrap).
## 안개에 묻히는 것과 뒤에 선 사람이 비치는 것은 다른 물건(prop.gd)과 같습니다.

enum {LEFT, RIGHT, YELL, EMPTY}      # 고치의 그림 넉 장의 차례

const BOUGH := 372.0        # 매단 가지의 높이. 그림의 맨 위에서 여기까지는 실만 그립니다
const FADE := 76.0          # 실의 끝이 이만큼에 걸쳐 잎 속으로 사라집니다
const THREAD := Rect2(-8, 8, 16, 40)      # 그림에서 실만 있는 자리(가로는 실의 가운데에서 잰 것). 이것을 이어 붙여 위로 늘입니다
const PULL := 9.0           # 되돌아오는 세기와 잦아드는 세기
const CALM := 0.9

## 말풍선이 뜨는 높이(speech.gd).
var head := 0.0
## 비어 있는지.
var empty := false
## 앞으로 더 베어야 하는 만큼.
var left := 0.0
var _frames: Array[AtlasTexture] = []
var _line := Node2D.new()
var _angle := 0.0
var _speed := 0.0
var _t := 0.0
var _squirm := 0.0          # 버둥거리는 남은 시간
var _way := LEFT


## 그림 한 장의 너비는 실이 붙은 자리(foot 의 x)의 두 배입니다. 고치는 넉 장, 자루는 한 장입니다.
func setup(kind_: String, at: Vector2, flip_: bool, bright := 1.0) -> void:
	super(kind_, at, flip_, bright)
	var strip := _sprite.texture
	var cell := Vector2i(int(_foot.x) * 2, strip.get_height())
	for i in strip.get_width() / cell.x:
		var one := AtlasTexture.new()
		one.atlas = strip
		one.region = Rect2(Vector2(cell.x * i, 0), cell)
		_frames.append(one)
	_image = _image.get_region(Rect2i(Vector2i.ZERO, cell))      # 뒤에 선 사람을 가리는지는 한 장만큼만 봅니다
	_t = fmod(at.x * 0.0137, 5.0)
	head = _foot.y - 62.0
	_line.use_parent_material = true
	_line.draw.connect(_draw_line.bind(strip))
	hang(_line)
	bundle()


## 말풍선이 묻습니다(speech.gd). 고치가 열리면 그 속에서 하던 말도 끊깁니다.
func alive() -> bool:
	return not empty


## 몸의 가운데(맵의 자리). 조각이 여기서 날립니다.
func middle() -> Vector2:
	return position + Vector2(0, -_foot.y * 0.46)


## 도로 감아 매답니다.
func bundle() -> void:
	empty = false
	left = Rules.POD.tough
	_angle = 0.0
	_speed = 0.0
	_squirm = 0.0
	_wear()


## 비웁니다.
func unwrap() -> void:
	empty = true
	left = 0.0
	_wear()


## much 만큼 벱니다. way 쪽으로 크게 흔들리고, 다 뜯겼으면 true 입니다.
func cut(much: float, way: Vector2) -> bool:
	left -= much
	push(1.5 if way.x < 0.0 else -1.5)
	squirm(0.9)
	return left <= 0.0


## 흔듭니다. 양수면 밑이 왼쪽으로 갑니다.
func push(much: float) -> void:
	_speed += much


## 그쪽(맵의 자리)을 봅니다.
func look(at: Vector2) -> void:
	_way = LEFT if at.x < position.x else RIGHT


## sec 초 동안 귀를 세우고 버둥거립니다.
func squirm(sec: float) -> void:
	_squirm = maxf(_squirm, sec)


## 굳은 듯이 가만히 있습니다.
func hush() -> void:
	_squirm = 0.0


func step(dt: float) -> void:
	_t += dt
	_squirm = maxf(0.0, _squirm - dt)
	if _squirm > 0.0 and not empty and int(_t / 0.19) != int((_t - dt) / 0.19):      # 몸을 이쪽저쪽으로 뒤챕니다
		push(0.34 if int(_t / 0.19) % 2 == 0 else -0.34)
	_speed += (-_angle * PULL - _speed * CALM) * dt
	_angle += _speed * dt
	var a := _angle + 0.011 * sin(_t * 1.25)
	tilt(a)
	nudge(Vector2(0, -BOUGH) - Vector2(0, -BOUGH).rotated(a))      # 땅이 아니라 가지를 축으로 돕니다
	_wear()


func _wear() -> void:
	wear_picture(_frames[(EMPTY if empty else YELL if _squirm > 0.0 else _way) if _frames.size() > 1 else 0])


## 그림의 실을 가지까지 늘입니다. 끝은 잎 속으로 사라집니다.
func _draw_line(strip: Texture2D) -> void:
	var low := 4.0 - _foot.y      # 그림의 실은 끝이 가늘어, 조금 겹쳐 잇습니다
	for k in int((BOUGH + low) / 8.0):
		var y := low - 8.0 * (k + 1)
		var from := THREAD.position.y + fposmod(-8.0 * (k + 1), THREAD.size.y)
		_line.draw_texture_rect_region(strip, Rect2(THREAD.position.x, y, THREAD.size.x, 8.0), Rect2(_foot.x + THREAD.position.x, from, THREAD.size.x, 8.0), Color(1, 1, 1, clampf((BOUGH + y) / FADE, 0.0, 1.0)))
