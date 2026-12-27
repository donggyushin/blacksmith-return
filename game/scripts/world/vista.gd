class_name Vista
extends Node2D
## 절벽 너머로 멀리 내려다보이는 계곡(맵 json 의 vista). 땅의 그림에서 비워 둔 곳으로만 보이고, 땅보다 천천히 따라와 깊어 보입니다.
## 그 위로 옅은 안개가 바람을 타고 흐르고, 새들이 지나갑니다. 그림과 강물(흰 곳)은 tools/art/valley.py 가 만듭니다.
##
## 맵 json: "vista": {"at": [x, y], "look": [x, y]}. 카메라의 가운데가 at 에 있을 때 그림의 look 이 화면의 가운데에 옵니다.

const PICTURE := "res://assets/map/valley.webp"
const RIVER := "res://assets/map/valley_river.png"
## 카메라가 움직인 만큼에 대한, 골짜기 바닥과 안개가 화면에서 움직이는 몫. 작을수록 멀어 보입니다.
const FAR := 0.45
const MIST := 0.66
const PUFFS := 9
const FIELD := Vector2(3400, 1900)      # 안개가 되풀이되는 넓이(화면 px)
const VIEW := Vector2(1280, 720)

var _at := Vector2.ZERO
var _look := Vector2.ZERO
var _floor := Node2D.new()
var _puffs: Array[Sprite2D] = []
var _birds := Node2D.new()
var _eye := Vector2.ZERO
var _t := 0.0


func setup(rules: Dictionary) -> void:
	_at = Vector2(rules.at[0], rules.at[1])
	_look = Vector2(rules.look[0], rules.look[1])
	add_child(_floor)
	var land := Sprite2D.new()
	land.texture = load(PICTURE)
	land.centered = false
	_floor.add_child(land)
	var river := Sprite2D.new()
	river.texture = load(RIVER)
	river.centered = false
	river.scale = Vector2(2, 2)
	river.material = ShaderMaterial.new()
	river.material.shader = preload("res://assets/shaders/creek.gdshader")
	river.material.set_shader_parameter("far", 1.0)
	_floor.add_child(river)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for k in PUFFS:
		var puff := Sprite2D.new()
		puff.texture = load("res://assets/map/mist_%s.png" % ["a", "b", "c"][k % 3])
		puff.set_meta("seat", Vector2(dice.randf(), dice.randf()) * FIELD)
		puff.set_meta("pace", dice.randf_range(9.0, 20.0))
		puff.scale = Vector2.ONE * dice.randf_range(1.6, 2.6)
		puff.flip_h = dice.randf() < 0.5
		puff.modulate.a = dice.randf_range(0.30, 0.52)
		_puffs.append(puff)
		add_child(puff)
	add_child(_birds)
	_birds.draw.connect(_flock)


## eye 는 지금 카메라의 가운데(맵의 자리).
func step(dt: float, eye: Vector2) -> void:
	_t += dt
	_eye = eye
	_floor.position = (eye - _look - (eye - _at) * FAR).round()
	for puff in _puffs:
		var seat: Vector2 = puff.get_meta("seat") + Vector2(puff.get_meta("pace") * _t, 0) - (eye - _at) * MIST
		seat = Vector2(fposmod(seat.x, FIELD.x), fposmod(seat.y, FIELD.y)) - (FIELD - VIEW) * 0.5
		puff.position = (eye - VIEW * 0.5 + seat).round()
	_birds.queue_redraw()


## 맵의 자리 at 바로 아래의 골짜기 바닥(맵의 자리로). 하늘에 뜬 배의 그림자처럼 바닥에 떨어지는 것을 둘 때 씁니다.
func below(at: Vector2) -> Vector2:
	return _eye + (at - _eye) * FAR + Vector2(0, 150)


## 골짜기 위를 비스듬히 지나가는 새 떼. 40초마다 한 번 지나갑니다.
func _flock() -> void:
	var lap := fposmod(_t, 40.0)
	if lap > 17.0:
		return
	var lead := _eye + Vector2(-820.0 + lap * 98.0, 120.0 - lap * 17.0)
	for k in 7:
		var side := (1.0 if k % 2 == 0 else -1.0) * float((k + 1) / 2)
		var at := (lead + Vector2(-26.0 * absf(side), 15.0 * side)).round()
		var beat := sin(_t * 7.0 + k * 1.3)
		var lift := roundf(beat * 4.0)
		for wing in [-1.0, 1.0]:
			_birds.draw_rect(Rect2(at + Vector2(wing * 2.0 - 1.0, -lift * 0.5), Vector2(2, 2)), Color("f4f7fa"))
			_birds.draw_rect(Rect2(at + Vector2(wing * 4.0 - 1.0, -lift), Vector2(2, 2)), Color("e3ebf2"))
			_birds.draw_rect(Rect2(at + Vector2(wing * 6.0 - 1.0, -lift * 1.2), Vector2(2, 2)), Color("a9bccb"))
		_birds.draw_rect(Rect2(at - Vector2(1, 0), Vector2(2, 2)), Color("ffffff"))
