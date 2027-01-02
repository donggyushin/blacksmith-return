class_name Vista
extends Node2D
## 절벽 너머로 멀리 내려다보이는 계곡(맵 json 의 vista). 땅의 그림에서 비워 둔 곳으로만 보이고, 땅보다 천천히 따라와 깊어 보입니다.
## 그 위로 옅은 안개가 바람을 타고 흐르고, 새들이 지나갑니다. 그림과 강물(흰 곳)은 tools/art/valley.py 가 만듭니다.
## 밤이 되면(night) 집마다 불빛이 하나둘 켜지고 강에 달빛이 비칩니다(world/camp.gd).
##
## 맵 json: "vista": {"at": [x, y], "look": [x, y], "far": 0.3}. 카메라의 가운데가 at 에 있을 때 그림의 look 이 화면의 가운데에 옵니다.
## far 는 FAR 대신 쓸 값입니다. 적지 않아도 됩니다. 아주 넓은 맵에서는 작게 적어야 그림이 모자라지 않습니다. 가로와 세로를 다르게 하려면 [가로, 세로] 로 적습니다.
##
## 한 맵에서 보이는 풍경이 여럿이면 "vista": {"views": [{...}, ...]} 로 적습니다. 줄마다 위의 세 칸에 더해 이런 칸이 있습니다(모두 적지 않아도 됨).
##   in       [[x, y, 너비, 높이], ...]. 카메라의 가운데가 이 안에 있는 동안 이 풍경을 보입니다(위의 줄이 먼저). 어디에도 없으면 보이던 것을 그대로 둡니다.
##            풍경은 한 번에 바뀌므로, 경계는 절벽 너머가 화면에 하나도 보이지 않는 곳에 둡니다.
##   picture  그림의 이름. 강물은 <이름>_river.png 이고, 적지 않으면 valley 입니다
##   mill     [x, y] 그림 속 풍차의 축. 날개(<이름>_sails.png)가 돕니다          smoke    [[x, y, 크기], ...] 그림 속에서 연기가 오르는 굴뚝의 끝
##   mist     안개의 진하기. 1 이 보통                  dry      true 이면 강물 그림이 없는 풍경입니다(안개의 바다)
##   north    아래로 내려다보는 그림 대신 지평선까지 트인 북쪽의 풍경을 보입니다(horizon.gd 의 표)
##   low      화면의 위쪽 끝이 이보다 남쪽(아래)이면 북쪽의 풍경을 그리지 않습니다. 풍경이 하나뿐인 넓은 맵에서, 땅에 다 가린 하늘을 그리느라 느려지지 않게 합니다

const PICTURE := "res://assets/map/%s.webp"
const RIVER := "res://assets/map/%s_river.png"
const SAILS := "res://assets/map/%s_sails.png"
const SAIL := {"cols": 9, "frames": 36, "turn": 5.0}      # 날개 그림의 칸과, 네 갈래 날개가 4분의 1바퀴 도는 시간(초)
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
const REEK := 13           # 먼 굴뚝 하나에서 한꺼번에 떠오르는 연기의 덩이 수

var _views: Array = []
var _view := {}
var _at := Vector2.ZERO
var _look := Vector2.ZERO
var _far := Vector2(FAR, FAR)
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
## 북쪽 풍경(horizon.gd)에서 하늘을 올려다본 만큼(px). 산과 호수가 내려가고 하늘이 넓게 열립니다.
var tilt := 0.0
## 북쪽 풍경의 비탈에 켜진 작은 모닥불 0~1 과, 그 길을 걸어 내려간 사람 0~1(음수면 아무도 없음). 이야기가 바꿉니다(horizon.gd. 첫눈 언덕에만 있습니다).
var fire := 0.0
var walk := -1.0
## 북쪽 풍경의 호수 위 마을에 켜진 불빛의 수(lake.gd. 눈보라의 고개에만 있습니다). 이야기가 하나씩 늘립니다.
var lamps := 0
## 그 얼음 위의 길을 셋이 걸어간 시간(초). 음수면 아무도 없습니다.
var trek := -1.0
var _land := Sprite2D.new()
var _river := Sprite2D.new()
var _lights: Array[Dictionary] = []
var _homes := Node2D.new()
var _mill := Sprite2D.new()
var _reek := Node2D.new()
var _horizon: Horizon
var _kept: Array = []      # 풍경마다의 그림. 바뀌는 순간 멈칫하지 않게 처음부터 붙잡아 둡니다


## 맵을 열기 전에 읽어 둘 그림(loading.gd). rules 는 맵 json 의 vista 입니다.
static func files(rules: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for view: Dictionary in rules.get("views", []):
		if view.has("north"):
			out.append_array(Horizon.files(view.north))
		else:
			out.append(PICTURE % view.picture)
			if not view.get("dry", false):
				out.append(RIVER % view.picture)
			if view.has("mill"):
				out.append(SAILS % view.picture)
	return out


func setup(rules: Dictionary) -> void:
	_views = rules.get("views", [rules])
	for path in files(rules):
		_kept.append(load(path))
	add_child(_floor)
	_land.centered = false
	_floor.add_child(_land)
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
	_mill.region_enabled = true
	_mill.light_mask = 0
	_floor.add_child(_mill)
	_reek.light_mask = 0
	_reek.draw.connect(_smoke)
	_floor.add_child(_reek)
	for view: Dictionary in _views:
		if view.has("north"):
			_horizon = Horizon.new()
			add_child(_horizon)
			_horizon.setup(view.north, get_parent())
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
	_show(_views[0])


## 이 풍경을 보입니다. view 는 json 의 views 의 한 줄이고, 풍경이 하나뿐인 맵에서는 vista 그대로입니다.
func _show(view: Dictionary) -> void:
	_view = view
	var north: bool = view.has("north")
	_floor.visible = not north
	if _horizon:
		_horizon.visible = north
	var breeze: Breeze = get_parent().breeze      # 맵을 여는 동안에는 아직 없습니다
	if breeze:
		breeze.aloft = north
	for puff in _puffs:
		puff.visible = not north
		puff.self_modulate.a = view.get("mist", 1.0)
	if north:
		return
	var name_: String = view.get("picture", "valley")
	_at = Vector2(view.at[0], view.at[1])
	_look = Vector2(view.look[0], view.look[1])
	var far: Variant = view.get("far", FAR)
	_far = Vector2(far[0], far[1]) if far is Array else Vector2(far, far)
	_land.texture = load(PICTURE % name_)
	_river.visible = not view.get("dry", false)
	if _river.visible:
		_river.texture = load(RIVER % name_)
	_homes.visible = name_ == "valley"
	_mill.visible = view.has("mill")
	if _mill.visible:
		_mill.texture = load(SAILS % name_)
		_mill.position = Vector2(view.mill[0], view.mill[1])
	_reek.visible = view.has("smoke")


## 카메라가 있는 자리에 맞는 풍경을 고릅니다.
func _choose(eye: Vector2) -> void:
	for view: Dictionary in _views:
		for area: Array in view.get("in", []):
			if Rect2(area[0], area[1], area[2], area[3]).has_point(eye):
				if view != _view:
					_show(view)
				return


## seen 은 지금 화면에 보이는 맵의 자리(Fight.shown).
func step(dt: float, seen: Rect2) -> void:
	_t += dt
	_seen = seen
	var eye := seen.get_center()
	_eye = eye
	if _views.size() > 1:
		_choose(eye)
	if _view.has("north"):
		var breeze: Breeze = (get_parent() as Fight).breeze
		var open: bool = seen.position.y < _view.get("low", INF)
		_horizon.visible = open
		if breeze and breeze.aloft != open:
			breeze.aloft = open
		_birds.visible = open and (breeze == null or breeze.night < 0.3)
		if open:
			_horizon.tilt = tilt
			_horizon.fire = fire
			_horizon.walk = walk
			_horizon.lamps = lamps
			_horizon.trek = trek
			_horizon.step(dt, seen)
			_birds.queue_redraw()
		return
	# 그림의 끝에 다다르면 더 흐르지 않고 화면에 붙어 따라와, 절벽 너머가 까맣게 비지 않습니다
	_floor.position = (eye - _look - Vector2(aside, 0) - (eye - _at) * _far).clamp(seen.end - _land.texture.get_size() + Vector2.ONE, seen.position - Vector2.ONE).round()
	_river.material.set_shader_parameter("moon", night)
	_land.modulate = Color.WHITE.lerp(DUSKY, night)
	_homes.queue_redraw()
	if _mill.visible:
		var cell := _mill.texture.get_size() / Vector2(SAIL.cols, SAIL.frames / SAIL.cols)
		var i := int(fposmod(_t / SAIL.turn, 1.0) * SAIL.frames)
		_mill.region_rect = Rect2(Vector2(i % int(SAIL.cols), i / int(SAIL.cols)) * cell, cell)
	if _reek.visible:
		_reek.queue_redraw()
	for puff in _puffs:
		var seat: Vector2 = puff.get_meta("seat") + Vector2(puff.get_meta("pace") * _t, 0) - (eye - _at) * MIST
		puff.position = (eye + Vector2(fposmod(seat.x, FIELD.x), fposmod(seat.y, FIELD.y)) - FIELD * 0.5).round()
	_birds.visible = night < 0.3
	_birds.queue_redraw()


## 북쪽 하늘에 뜬 해가 있는 맵의 자리(horizon.gd).
func sun() -> Vector2:
	return _horizon.sun()


## 북쪽 풍경의 길을 걸어 내려가는 사람(walk)의 발이 있는 맵의 자리. 카메라가 움직이면 함께 바뀝니다.
func walker() -> Vector2:
	return _horizon.walker()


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


## 멀리 있는 굴뚝의 연기. 작은 덩이들이 떠오르며 커지고 바람을 따라 동쪽으로 눕습니다.
func _smoke() -> void:
	for vent: Array in _view.smoke:
		var from := Vector2(vent[0], vent[1])
		var much: float = vent[2]
		for k in REEK:
			var age := fposmod(_t * 0.16 + float(k) / REEK + vent[0] * 0.37, 1.0)
			var at := from + Vector2(age * age * 34.0 + sin(k * 2.4 + _t * 0.7) * 3.0 * age, -age * 46.0) * much
			var size := maxf(2.0, roundf(lerpf(2.0, 7.0, age) * much))
			var thick := (1.0 - age) * smoothstep(0.0, 0.08, age) * 0.62
			_reek.draw_rect(Rect2((at - Vector2(size, size) * 0.5).round(), Vector2(size, size)), Color(0.93, 0.95, 0.97, thick))
			_reek.draw_rect(Rect2((at - Vector2(size * 0.5 - 1.0, size * 0.5 + 1.0)).round(), Vector2(size * 0.6, size * 0.6).round()), Color(1.0, 1.0, 1.0, thick * 0.6))


## 골짜기 위를 비스듬히 지나가는 새 떼. 40초마다 한 번 지나갑니다.
func _flock() -> void:
	var gone := fposmod(_t, 40.0) * 98.0 - FLOCK
	if gone > FLOCK:
		return
	var lead := _eye + (Vector2(gone, -22.0 - gone * 0.1735) if not _view.has("north") else Vector2(gone, -_seen.size.y * 0.40 - gone * 0.03))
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
