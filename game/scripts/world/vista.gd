class_name Vista
extends Node2D
## 절벽 너머로 멀리 내려다보이는 계곡(맵 json 의 vista). 땅의 그림에서 비워 둔 곳으로만 보이고, 땅보다 천천히 따라와 깊어 보입니다.
## 그 위로 옅은 안개가 바람을 타고 흐르고, 새들이 지나갑니다. 그림과 강물(흰 곳)은 tools/art/valley.py 가 만듭니다.
## 밤이 되면(night) 집마다 불빛이 하나둘 켜지고 강에 달빛이 비칩니다(world/camp.gd).
##
## 맵 json: "vista": {"at": [x, y], "look": [x, y], "far": 0.3}. 카메라의 가운데가 at 에 있을 때 그림의 look 이 화면의 가운데에 옵니다.
## far 는 FAR 대신 쓸 값입니다. 적지 않아도 됩니다. 아주 넓은 맵에서는 작게 적어야 그림이 모자라지 않습니다.

const PICTURE := "res://assets/map/valley.webp"
const RIVER := "res://assets/map/valley_river.png"
## 카메라가 움직인 만큼에 대한, 골짜기 바닥과 안개가 화면에서 움직이는 몫. 작을수록 멀어 보입니다.
const FAR := 0.45
const MIST := 0.66
const PUFFS := 9
const FIELD := Vector2(3400, 1900)      # 안개가 되풀이되는 넓이
const FLOCK := 1200.0      # 새 떼가 화면의 가운데에서 이만큼 떨어진 데서 나타나고, 그만큼 지나가 사라집니다
## 그림에서 집이 모여 있는 곳 [x, y, 가로로 퍼진 만큼, 세로로 퍼진 만큼, 창문의 불빛 수]. 그 둘레의 밭과 길에도 불빛이 드문드문 더 있습니다.
const HOMES := [[1810, 838, 40, 17, 14], [1848, 868, 32, 14, 10], [1440, 1138, 34, 16, 17], [1500, 1128, 44, 18, 9], [1244, 1264, 46, 14, 17], [1252, 1328, 26, 18, 11], [1794, 1418, 44, 18, 18], [1870, 1440, 40, 18, 9], [1648, 1614, 34, 19, 17], [1956, 1636, 52, 17, 20], [2090, 1700, 44, 24, 14], [1632, 626, 32, 12, 10], [1546, 664, 26, 15, 11], [2000, 336, 54, 18, 16], [1704, 176, 30, 14, 9], [1660, 1885, 32, 14, 9]]
const DUSKY := Color(0.60, 0.64, 0.74)      # 밤의 골짜기. 불빛이 돋보이게 절벽 위보다 어둡습니다
const WINDOWS := [Color("ffd27a"), Color("ffbe62"), Color("ffe7ad")]

var _at := Vector2.ZERO
var _look := Vector2.ZERO
var _far := FAR
var _floor := Node2D.new()
var _puffs: Array[Sprite2D] = []
var _birds := Node2D.new()
var _eye := Vector2.ZERO
var _seen := Rect2()
var _t := 0.0
## 밤이 된 정도 0~1. 오를수록 집집의 불빛이 하나둘 켜집니다.
var night := 0.0
## 그림을 옆으로 이만큼 옮겨 보입니다. 밤에 골짜기를 내려다보는 자리에서 마을들이 보이게 합니다. 화면이 어두울 때만 바꿉니다.
var aside := 0.0
var _land := Sprite2D.new()
var _river := Sprite2D.new()
var _lights: Array[Dictionary] = []
var _homes := Node2D.new()


func setup(rules: Dictionary) -> void:
	_at = Vector2(rules.at[0], rules.at[1])
	_look = Vector2(rules.look[0], rules.look[1])
	_far = rules.get("far", FAR)
	add_child(_floor)
	_land.texture = load(PICTURE)
	_land.centered = false
	_floor.add_child(_land)
	_river.texture = load(RIVER)
	_river.centered = false
	_river.scale = Vector2(2, 2)
	_river.material = ShaderMaterial.new()
	_river.material.shader = preload("res://assets/shaders/creek.gdshader")
	_river.material.set_shader_parameter("far", 1.0)
	_floor.add_child(_river)
	for far: Sprite2D in [_land, _river]:      # 절벽 위의 불빛은 까마득한 바닥에 닿지 않습니다
		far.light_mask = 0
	_homes.material = CanvasItemMaterial.new()
	_homes.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_homes.draw.connect(_windows)
	_floor.add_child(_homes)
	_light_up()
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
		puff.light_mask = 0
		_puffs.append(puff)
		add_child(puff)
	add_child(_birds)
	_birds.draw.connect(_flock)


## seen 은 지금 화면에 보이는 맵의 자리(Fight.shown).
func step(dt: float, seen: Rect2) -> void:
	_t += dt
	_seen = seen
	var eye := seen.get_center()
	_eye = eye
	# 그림의 끝에 다다르면 더 흐르지 않고 화면에 붙어 따라와, 절벽 너머가 까맣게 비지 않습니다
	_floor.position = (eye - _look - Vector2(aside, 0) - (eye - _at) * _far).clamp(seen.end - _land.texture.get_size() + Vector2.ONE, seen.position - Vector2.ONE).round()
	_river.material.set_shader_parameter("moon", night)
	_land.modulate = Color.WHITE.lerp(DUSKY, night)
	_homes.queue_redraw()
	for puff in _puffs:
		var seat: Vector2 = puff.get_meta("seat") + Vector2(puff.get_meta("pace") * _t, 0) - (eye - _at) * MIST
		puff.position = (eye + Vector2(fposmod(seat.x, FIELD.x), fposmod(seat.y, FIELD.y)) - FIELD * 0.5).round()
	_birds.visible = night < 0.3
	_birds.queue_redraw()


## 맵의 자리 at 바로 아래의 골짜기 바닥(맵의 자리로). 하늘에 뜬 배의 그림자처럼 바닥에 떨어지는 것을 둘 때 씁니다.
func below(at: Vector2) -> Vector2:
	return _eye + (at - _eye) * _far + Vector2(0, 150)


## 불빛의 자리와, 저마다 켜지는 때를 정합니다. 집이 모인 곳에 많고, 둘레의 밭과 길로 갈수록 드뭅니다.
func _light_up() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for home: Array in HOMES:
		for i in int(home[4]) + 3:
			var spread := 1.0 if i < int(home[4]) else dice.randf_range(2.0, 4.0)
			var off := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * spread
			_lights.append({"at": (Vector2(home[0], home[1]) + off * Vector2(home[2], home[3])).round(), "when": dice.randf_range(0.12, 0.9), "tint": WINDOWS[dice.randi() % WINDOWS.size()],
				"big": dice.randf() < 0.45, "turn": dice.randf() * TAU})


## 켜진 창문들. 둘레에 옅은 빛무리가 있고, 아주 조금씩 일렁입니다.
func _windows() -> void:
	if night <= 0.0:
		return
	var seen := Rect2(_seen.position - _floor.position, _seen.size).grow(24.0)
	for light: Dictionary in _lights:
		if not seen.has_point(light.at):
			continue
		var power := smoothstep(light.when, light.when + 0.1, night) * (0.86 + 0.14 * sin(_t * 1.6 + light.turn))
		if power <= 0.0:
			continue
		var at: Vector2 = light.at
		var tint: Color = light.tint
		var size := Vector2(4, 4) if light.big else Vector2(2, 2)
		for ring: Array in [[10.0, 0.06], [6.0, 0.10], [2.0, 0.26]]:
			var r: float = ring[0] * (1.3 if light.big else 1.0)
			_homes.draw_rect(Rect2((at - Vector2(r, r * 0.7)).round(), (size + Vector2(r, r * 0.7) * 2.0).round()), Color(tint, ring[1] * power))
		_homes.draw_rect(Rect2(at, size), Color(tint.lightened(0.25), power))


## 골짜기 위를 비스듬히 지나가는 새 떼. 40초마다 한 번 지나갑니다.
func _flock() -> void:
	var gone := fposmod(_t, 40.0) * 98.0 - FLOCK
	if gone > FLOCK:
		return
	var lead := _eye + Vector2(gone, -22.0 - gone * 0.1735)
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
