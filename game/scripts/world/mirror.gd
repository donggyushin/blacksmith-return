class_name Mirror
extends Node2D
## 거울처럼 고요한 못(맵 json 의 mirror). 물에 비친 나무는 땅의 그림에 구워져 있고(tools/art/red_forest.py 의 reflect), 여기서는 그 위에 살아 있는 것을 더합니다:
## 일렁이는 물낯, 북쪽 물가를 걷는 사람들의 거꾸로 선 모습, 남쪽 물가를 따라 천천히 떠가는 낙엽 뗏목, 잎이 떨어진 자리에서 번지는 고리(ring).
##
## 맵 json: "mirror": {"in": [x, y, 너비, 높이] 못을 담는 네모, "mask": 물이 흰 그림(assets/map. 그 네모를 절반으로 줄인 것), "rafts": 낙엽 뗏목의 수}

const STEP := 20           # 북쪽 물가를 재어 두는 칸의 너비
const REACH := 200.0       # 물가에서 이만큼 물러서면 비치지 않습니다
const RINGS := 4           # 한꺼번에 번지는 고리(mirror.gdshader 의 rings)
const SPREAD := 2.4        # 고리가 다 번지는 시간
const RAFT := ["leafraft_a", "leafraft_b"]

var world: Fight
var _in := Rect2()
var _water: Image
var _shore: PackedFloat32Array = []      # 칸마다 북쪽 물가의 y. 물이 없는 칸은 INF
var _glass := Sprite2D.new()
var _twins := {}           # 사람 → 물에 비친 그림
var _coat: ShaderMaterial
var _rafts: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _t := 0.0


## 맵을 열기 전에 읽어 둘 그림(loading.gd).
static func files(row: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	if not row.is_empty():
		out.append("res://assets/map/%s" % row.mask)
		for name_: String in RAFT:
			out.append("res://assets/map/%s.png" % name_)
	return out


func setup(world_: Fight, row: Dictionary) -> void:
	world = world_
	var box: Array = row["in"]
	_in = Rect2(box[0], box[1], box[2], box[3])
	var mask: Texture2D = load("res://assets/map/%s" % row.mask)
	_water = mask.get_image()
	if _water.is_compressed():
		_water.decompress()
	for k in int(_in.size.x) / STEP:
		_shore.append(_north(int((k + 0.5) * STEP / _in.size.x * _water.get_width())))
	_glass.texture = load("res://assets/map/%s" % world._data.picture)
	_glass.region_enabled = true
	_glass.region_rect = _in
	_glass.centered = false
	_glass.position = _in.position
	_glass.material = _paint(preload("res://assets/shaders/mirror.gdshader"), mask)
	add_child(_glass)
	_coat = _paint(preload("res://assets/shaders/mirrored.gdshader"), mask)
	var float_ := _paint(preload("res://assets/shaders/mirrored.gdshader"), mask)
	float_.set_shader_parameter("twin", false)
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	for i in int(row.get("rafts", 0)):
		var raft := Sprite2D.new()
		raft.texture = load("res://assets/map/%s.png" % RAFT[i % RAFT.size()])
		raft.flip_h = dice.randf() < 0.5
		raft.material = float_
		add_child(raft)
		_rafts.append({"node": raft, "seat": Vector2((i + dice.randf() * 0.6) / float(row.rafts), dice.randf_range(0.66, 0.92)) * _in.size, "pace": dice.randf_range(3.0, 7.0), "turn": dice.randf() * TAU})


func _paint(shader: Shader, mask: Texture2D) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader
	out.set_shader_parameter("mask", mask)
	out.set_shader_parameter("from", _in.position)
	out.set_shader_parameter("room", _in.size)
	return out


func _north(x: int) -> float:
	for y in _water.get_height():
		if _water.get_pixel(x, y).r > 0.05:
			return _in.position.y + float(y) / _water.get_height() * _in.size.y
	return INF


## 그 자리가 물 위인지.
func wet(at: Vector2) -> bool:
	if not _in.has_point(at):
		return false
	var spot := Vector2i((at - _in.position) / _in.size * Vector2(_water.get_size()))
	return _water.get_pixelv(spot.min(_water.get_size() - Vector2i.ONE)).r > 0.3


## 물낯의 at 에서 고리가 번집니다(잎이 내려앉을 때). 물이 아니면 아무 일도 없습니다.
func ring(at: Vector2) -> void:
	if wet(at):
		_rings.append({"at": at, "t": 0.0})
		if _rings.size() > RINGS:
			_rings.pop_front()


## seen 은 지금 화면에 보이는 맵의 자리(Fight.shown).
func step(dt: float, seen: Rect2) -> void:
	_t += dt
	visible = seen.intersects(_in.grow(40.0))
	if not visible:
		return
	var spread := PackedVector4Array()
	for one: Dictionary in _rings.duplicate():
		one.t += dt / SPREAD
		if one.t >= 1.0:
			_rings.erase(one)
		else:
			spread.append(Vector4(one.at.x, one.at.y, 4.0 + 58.0 * sqrt(one.t), pow(1.0 - one.t, 1.5)))
	spread.resize(RINGS)
	(_glass.material as ShaderMaterial).set_shader_parameter("rings", spread)
	for raft in _rafts:
		var gone := Vector2(raft.seat.x + raft.pace * _t, raft.seat.y + sin(_t * 0.17 + raft.turn) * 9.0)
		raft.node.position = (_in.position + Vector2(fposmod(gone.x + 90.0, _in.size.x + 180.0) - 90.0, gone.y)).round()
	_reflect()


## 북쪽 물가를 걷는 사람들을 비춥니다. 물가에서 멀수록 옅습니다.
func _reflect() -> void:
	var people: Array = [world.hero]
	people.append_array(world.party.mates)
	if world.guest:
		people.append(world.guest)
	for one: Node2D in people:
		var far := _far(one.position)
		var shown_ := far < REACH and one.is_visible_in_tree()
		if not _twins.has(one):
			if not shown_:
				continue
			var twin := Sprite2D.new()
			twin.material = _coat
			add_child(twin)
			_twins[one] = twin
		var sprite: Sprite2D = _twins[one]
		sprite.visible = shown_
		if shown_:
			one.figure.mirror(sprite)
			sprite.scale.y = -sprite.scale.y
			sprite.position = Vector2(one.position.x, one.position.y + maxf(far, 0.0) + 6.0).round()      # 물가에 바투 선 것처럼 비춥니다
			sprite.modulate.a = 0.80 * (1.0 - smoothstep(50.0, REACH, far))


## 그 자리에서 남쪽으로 물가까지의 거리(화면의 px). 물이 없으면 INF.
func _far(at: Vector2) -> float:
	var k := floori((at.x - _in.position.x) / STEP)
	if k < 0 or k >= _shore.size() or at.y > _shore[k] + 24.0:
		return INF
	return _shore[k] - at.y
