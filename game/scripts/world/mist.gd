class_name Mist
extends Node2D
## 숲에 흐르는 안개(맵 json 의 mist). 없는 맵에서는 world.mist 가 null 입니다. 어느 맵에서나 `-- --mist=1` 로 켜 볼 수 있습니다(숫자는 늘 그만한 짙기).
## 네 사람이 저마다 둘레의 안개를 걷고, 모여 있으면 걷힌 자리가 넓어집니다(혼자면 NEAR, 넷이 붙어 있으면 그 1.7배).
##
## 온 화면을 한 겹으로 덮지 않습니다. 땅에는 붉은 예고의 밑에 깔고(이 마디. mist.gdshader), 나무와 바위와 적은 저마다 발이 놓인 자리의 짙기만큼 안개 빛깔로 물들입니다(misty.gdshader, Figure.veil).
## 그래서 바닥의 예고는 안개에 가리지 않고, 멀리 선 나무일수록 옅은 형체로 보입니다. 빛나는 눈(eyes)은 모두의 위에 그립니다.
##
## 맵 json: "mist": {"thick": 걸어 다닐 때의 짙기 0~1, "lie": 안개가 고이는 자리를 그린 회색 그림(assets/map. 없으면 어디나 같음), "pale": 밝은 덩이의 빛깔, "deep": 그늘진 골의 빛깔}
## 싸움의 줄에 "mist": 1.0 을 적으면 그 싸움 동안 그만큼 짙어지고, 끝나면 돌아옵니다. "mist_in": [왼쪽, 위, 너비, 높이] 를 함께 적으면 거기에 들어설 때부터 짙어지고, "mist_after": 0.2 를 적으면 이긴 뒤 그 자리에는 그만큼만 남습니다. 이야기가 turn 을 부르면 turn(-1) 을 부를 때까지 그 짙기로 있습니다.

const NEAR := 200.0        # 한 사람이 걷는 둘레(바닥의 px). 여기에 선 것이 절반쯤 보입니다
const ABLAZE := 1.5        # 불타는 대검을 든 동안 넓어지는 배수
const BURST := [640.0, 4.0]      # 대검의 불을 풀 때 걷히는 둘레와, 도로 차기까지의 시간
const GATHER := 2.4        # 싸움이 시작되거나 끝날 때 짙기가 바뀌는 시간
const WIDEN := 260.0       # 걷힌 둘레가 1초에 넓어지거나 좁아지는 빠르기
const MOST := 12           # 한꺼번에 걷을 수 있는 자리(mist.gdshaderinc 의 MIST_MOST)
const NET := Vector2i(46, 28)      # 바닥의 안개를 셈하는 그물의 칸 수
const PALE := Color("f3dcd6")
const DEEP := Color("cf9f98")
const BLINK := 0.13        # 눈을 깜박이는 시간
const SHADOW := [0.34, 0.70]      # 눈이 빛나는 적이 아주 묻혔을 때 남는 그림자: 안개보다 어두운 만큼, 옅어지는 만큼

var world: Fight
## 지금의 짙기 0~1.
var level := 0.0
var _from := 0.0
var _to := 0.0
var _sec := 0.0
var _gone := 0.0
var _rest := 0.0           # 걸어 다닐 때의 짙기
var _fixed := false        # -- --mist 로 켰는지
var _told := false         # 이야기가 짙기를 정했는지
var _lamps := {}           # 사람이나 불 → [지금의 둘레, 되고 싶은 둘레]
var _met := {}             # 처음부터 둘레를 걷는 동료들. 이야기가 lamp(동료, 0) 으로 거두면 다시 걸지 않습니다
var _bursts: Array[Dictionary] = []
var _burning := false
var _lie: Image
var _coats: Array[ShaderMaterial] = []
var _bends := {}           # 바람에 눕는 만큼 → 재질
var _worn := 0             # 재질을 입힌 물건의 수
var _net: ArrayMesh
var _seen := Rect2()
var _spots := PackedVector4Array()      # 셰이더에 보낸 것과 같은 [x, y, 둘레, 세기]
var _eyes := Node2D.new()
var _stares := {}          # 눈이 빛나는 것 → [자리 둘, 빛깔, 깜박임의 때]
var _t := 0.0


## 맵 json 의 mist. `-- --mist=0.8` 은 그 짙기로 켭니다. 안개가 없는 맵이면 빈 것입니다.
static func of(data: Dictionary) -> Dictionary:
	var out: Dictionary = data.get("mist", {})
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mist="):
			out = out.duplicate()
			out.thick = float(arg.trim_prefix("--mist="))
			out.fixed = true
	return out


func setup(world_: Fight, row: Dictionary) -> void:
	world = world_
	_rest = row.thick
	_fixed = row.get("fixed", false)
	level = _rest
	_to = _rest
	var lie: Texture2D
	if row.has("lie"):
		lie = load("res://assets/map/%s" % row.lie)
		_lie = lie.get_image()
		if _lie.is_compressed():
			_lie.decompress()
	else:
		var grey := Image.create(1, 1, false, Image.FORMAT_L8)
		grey.fill(Color(0.5, 0.5, 0.5))
		lie = ImageTexture.create_from_image(grey)
	material = _paint(preload("res://assets/shaders/mist.gdshader"), lie, row)
	_bends[0.0] = _paint(preload("res://assets/shaders/misty.gdshader"), lie, row)
	for kin: String in Ground.SWAY:
		if not _bends.has(Ground.SWAY[kin]):
			_bends[Ground.SWAY[kin]] = _paint(preload("res://assets/shaders/misty.gdshader"), lie, row)
			_bends[Ground.SWAY[kin]].set_shader_parameter("bend", Ground.SWAY[kin])
	_net = weave(NET)
	_eyes.material = CanvasItemMaterial.new()
	_eyes.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_eyes.draw.connect(_draw_eyes)


## 빛나는 눈을 그리는 층. 사람과 물건, 떠다니는 것의 위에 붙입니다(fight.gd).
func over() -> Node2D:
	return _eyes


func _paint(shader: Shader, lie: Texture2D, row: Dictionary) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader
	out.set_shader_parameter("mist_lie", lie)
	out.set_shader_parameter("mist_grain", preload("res://assets/map/mist_grain.png"))
	out.set_shader_parameter("mist_size", world.map_size)
	out.set_shader_parameter("mist_pale", Color(row.get("pale", PALE)))
	out.set_shader_parameter("mist_deep", Color(row.get("deep", DEEP)))
	_coats.append(out)
	return out


## 0~1 의 네모를 net 만큼의 칸으로 나눈 그물. 그릴 때 화면만 하게 늘입니다.
static func weave(net: Vector2i) -> ArrayMesh:
	var points := PackedVector2Array()
	var order := PackedInt32Array()
	for y in net.y + 1:
		for x in net.x + 1:
			points.append(Vector2(x, y) / Vector2(net))
	for y in net.y:
		for x in net.x:
			var at := y * (net.x + 1) + x
			order.append_array([at, at + 1, at + net.x + 1, at + 1, at + net.x + 2, at + net.x + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## 맵이나 싸움을 처음부터 다시 할 때.
func reset() -> void:
	_bursts.clear()
	_burning = false
	_met.clear()
	turn(-1.0)


# --- 밖에서 쓰는 것 ---

## 그 자리에 선 것이 보이는 정도 0(안 보임)~1. 셰이더(mist.gdshaderinc 의 mist_hides)와 같은 식입니다.
func seen(at: Vector2) -> float:
	var thick := clampf(level * _lies(at) * 2.0, 0.0, 1.0)
	if thick <= 0.0:
		return 1.0
	var lit := 0.0
	for spot in _spots:
		var off := Rules.ground(at - Vector2(spot.x, spot.y))
		lit += spot.w * pow(2.0, -off.length_squared() / (spot.z * spot.z))
		if lit >= 0.75:
			return 1.0
	return 1.0 - pow(thick, 1.3) * (1.0 - smoothstep(0.25, 0.75, lit))


## from 에서 way(화면의 방향) 쪽으로 걸어갈 때, 보이는 정도가 seen_ 밑으로 떨어지는 거리(바닥의 px). 안개의 가장자리를 맴돌 때 씁니다. 끝까지 보이면 most 입니다.
func edge(from: Vector2, way: Vector2, seen_ := 0.25, most := 900.0) -> float:
	var one := Rules.screen(Rules.ground(way).normalized())
	var near := 0.0
	while near < most and seen(from + one * near) >= seen_:
		near += 40.0
	var low := maxf(near - 40.0, 0.0)
	for i in 4:
		var middle := (low + near) * 0.5
		if seen(from + one * middle) >= seen_:
			low = middle
		else:
			near = middle
	return minf(near, most)


## 짙기를 sec 초에 걸쳐 바꿉니다. 0 걷힘, 1 가장 짙음. -1 은 이야기가 손을 떼는 것이고, 맵과 싸움에 적힌 짙기로 돌아갑니다.
func turn(thick: float, sec := 0.0) -> void:
	_told = thick >= 0.0
	_glide(thick if _told else _own(), sec)


## at 의 둘레 radius(바닥의 px)가 확 걷혔다가 sec 초에 걸쳐 도로 찹니다.
func open(at: Vector2, radius: float, sec: float) -> void:
	_bursts.append({"at": at, "far": radius, "sec": sec, "t": 0.0})


## node 를 따라다니며 둘레 radius 의 안개를 걷습니다. 네 사람에게는 처음부터 NEAR 로 걸려 있고, 다시 부르면 그 둘레로 바뀝니다. 0 이면 거둡니다.
func lamp(node: Node2D, radius: float) -> void:
	if _lamps.has(node):
		_lamps[node][1] = radius
	elif radius > 0.0:
		_lamps[node] = [0.0, radius]


## node 의 두 눈이 안개 위에서 빛납니다. spots 는 발에서 잰 자리(화면의 px) 하나나 둘이고, 매 프레임 불러도 됩니다. 비우면 끕니다. 안개에 묻혀 있을수록 또렷합니다.
func eyes(node: Node2D, spots: Array, color := Color("4fb8ff")) -> void:
	if spots.is_empty():
		_stares.erase(node)
	else:
		_stares[node] = [spots, color, _stares[node][2] if _stares.has(node) else randf() * 4.0]


## who(그림 figure 를 지닌 사람)를 발이 놓인 자리의 짙기만큼 안개에 묻습니다. 먼저 안개 빛깔의 형체가 되고, 더 묻히면 사라집니다. 적은 저절로 묻히고, 이야기 속의 고블린처럼 적이 아닌 사람은 걸음마다 부릅니다.
func sink(who: Node2D) -> void:
	var hid := 1.0 - seen(who.position)
	var gone := smoothstep(0.50, 0.96, hid)
	var figure: Figure = who.get("figure")
	if _stares.has(who):      # 눈이 빛나는 것은 아주 묻혀도 옅은 그림자가 남습니다. 눈만 떠 있으면 날리는 낙엽과 섞여 알아보기 어렵습니다
		figure.veil(DEEP.darkened(SHADOW[0]), minf(hid * 1.2, 0.94), gone * SHADOW[1])
	else:
		figure.veil(DEEP.lerp(PALE, 0.55), minf(hid * 1.2, 0.94), gone)
	who.self_modulate.a = 1.0 - hid


# --- 안에서 하는 일 ---

func _glide(to: float, sec: float) -> void:
	_from = level
	_to = to
	_sec = sec
	_gone = 0.0
	if sec <= 0.0:
		level = to


## 이야기가 정하지 않았을 때의 짙기.
func _own() -> float:
	var fights: Array = world._data.get("fights", [])
	if _fixed:
		return _rest
	if world.fight < fights.size() and (world.fighting or _within(fights[world.fight])):
		return fights[world.fight].get("mist", _rest)
	for i in mini(world.fight, fights.size()):
		if fights[i].has("mist_after") and _within(fights[i]):
			return fights[i].mist_after
	return _rest


## 주인공이 그 싸움의 mist_in 안에 있는지.
func _within(row: Dictionary) -> bool:
	var near: Array = row.get("mist_in", [0, 0, 0, 0])
	return Rect2(near[0], near[1], near[2], near[3]).has_point(world.hero.position)


## 그 자리에 안개가 고이는 정도(그림의 밝기 0~1. 0.5 가 맵의 짙기 그대로). 셰이더처럼 네 점을 부드럽게 잇습니다.
func _lies(at: Vector2) -> float:
	if _lie == null:
		return 0.5
	var size := _lie.get_size()
	var spot := at / world.map_size * Vector2(size) - Vector2(0.5, 0.5)
	var low := Vector2i(spot.floor())
	var part := spot - Vector2(low)
	var a := low.clamp(Vector2i.ZERO, size - Vector2i.ONE)
	var b := (low + Vector2i.ONE).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	return lerpf(lerpf(_lie.get_pixel(a.x, a.y).r, _lie.get_pixel(b.x, a.y).r, part.x), lerpf(_lie.get_pixel(a.x, b.y).r, _lie.get_pixel(b.x, b.y).r, part.x), part.y)


## view 는 지금 화면에 보이는 맵의 자리(Fight.shown).
func step(dt: float, view: Rect2) -> void:
	_t += dt
	_seen = view.grow(48.0)      # 흔들리는 화면의 가장자리까지
	if not _told and not is_equal_approx(_to, _own()):
		_glide(_own(), GATHER)
	if _gone < _sec:
		_gone = minf(_gone + dt, _sec)
		level = lerpf(_from, _to, smoothstep(0.0, _sec, _gone))
	_light(dt)
	for coat in _coats:
		coat.set_shader_parameter("mist_level", level)
		coat.set_shader_parameter("mist_count", mini(_spots.size(), MOST))
		coat.set_shader_parameter("mist_lamps", _full())
	dress()
	for foe in world.foes:
		sink(foe)
	queue_redraw()
	_eyes.queue_redraw()


## 물건마다 안개에 물드는 재질을 입힙니다. 나중에 놓인 물건에도 입힙니다. 맵을 열 때는 셰이더를 미리 만드는 rehearsal.gd 의 coat 보다 먼저 한 번 부릅니다.
func dress() -> void:
	if _worn == world.props.size():
		return
	_worn = world.props.size()
	for prop: Prop in world.props:
		prop.sink(_bends[Ground.SWAY.get(prop.kind.get_slice("_", 0), 0.0) if world._data.has("turf") else 0.0])


## 안개를 걷는 자리들을 모읍니다.
func _light(dt: float) -> void:
	var fire: bool = world.hero.ablaze > 0.0 and world.hero.has_fire()
	if fire and not _burning and not world.over:
		open(world.hero.position, BURST[0], BURST[1])
	_burning = fire
	lamp(world.hero, NEAR * (ABLAZE if fire else 1.0))
	for mate in world.party.mates:
		if not _met.has(mate):
			_met[mate] = true
			lamp(mate, NEAR)
	_spots.clear()
	for node: Variant in _lamps.keys():
		if not is_instance_valid(node):
			_lamps.erase(node)
			continue
		var row: Array = _lamps[node]
		row[0] = move_toward(row[0], row[1], WIDEN * dt) if row[0] > 0.0 else minf(row[1], 40.0)
		if row[0] <= 1.0 and row[1] <= 0.0:
			_lamps.erase(node)
		elif node.is_inside_tree():
			var at := _stands(node)
			if at:
				_spots.append(Vector4(at.global_position.x, at.global_position.y, maxf(row[0], 1.0), 1.0))
	for one: Dictionary in _bursts.duplicate():
		one.t += dt
		var part: float = one.t / one.sec
		if part >= 1.0:
			_bursts.erase(one)
			continue
		var far: float = one.far * minf(one.t / 0.14, 1.0) * (1.0 - smoothstep(0.30, 1.0, part))
		if far > 4.0:
			_spots.append(Vector4(one.at.x, one.at.y, far, 1.0 - 0.5 * part))


## 그 사람이 지금 나와 있는 모습. 이야기의 장면에서는 함께 걷는 동료를 감춰 두고 같은 이름의 연기하는 사람(town.gd 의 folk)이 나옵니다. 둘 다 보이지 않으면 null 입니다.
func _stands(node: Node2D) -> Node2D:
	if node.visible or not node is Fellow:
		return node
	var one: Node2D = world.town.folk.get(node.id)
	return one if one and one.visible else null


func _full() -> PackedVector4Array:
	var out := _spots.slice(0, MOST)
	out.resize(MOST)
	return out


func _draw() -> void:
	if level > 0.0:
		var one := _seen.size / Vector2(NET)
		var from := (_seen.position / one).floor() * one      # 그물의 점이 맵에 붙어 있어, 걸을 때 안개의 가장자리가 어른거리지 않습니다
		RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, _seen)      # 그물만 그리는 마디는 엔진이 넓이를 새로 재지 않아, 알려 주지 않으면 화면 밖으로 여겨 빼 버립니다
		draw_mesh(_net, null, Transform2D(0.0, _seen.size + one, 0.0, from))


func _draw_eyes() -> void:
	for node: Variant in _stares.keys():
		if not is_instance_valid(node) or not node.is_inside_tree():
			_stares.erase(node)
			continue
		if not node.is_visible_in_tree():
			continue
		var row: Array = _stares[node]
		if fposmod(_t + row[2], 3.1 + fposmod(row[2] * 1.7, 1.6)) < BLINK:
			continue
		var power := lerpf(0.22, 1.0, smoothstep(0.15, 0.65, 1.0 - seen(node.global_position)))
		for spot: Vector2 in row[0]:
			var at: Vector2 = ((node.global_position + spot) / 2.0).round() * 2.0
			var dark: Color = (row[1] as Color).darkened(0.62)      # 안개가 밝아, 둘레를 한 겹 어둡게 눌러야 빛이 도드라집니다
			for ring: Array in [[20, 0.09, dark], [14, 0.16, dark], [10, 0.34, row[1]], [6, 0.80, row[1]]]:
				var r: int = ring[0]
				_blot(at, r, Color(ring[2], ring[1] * power))
			_eyes.draw_rect(Rect2(at - Vector2(12, 1), Vector2(24, 2)), Color(row[1], 0.45 * power))
			_eyes.draw_rect(Rect2(at - Vector2(5, 2), Vector2(10, 4)), Color((row[1] as Color).lightened(0.55), power))
			_eyes.draw_rect(Rect2(at - Vector2(3, 1), Vector2(6, 2)), Color(1.0, 1.0, 1.0, power))


## 모서리를 두 번 깎은 네모. 겹치면 둥글게 번진 빛처럼 보입니다.
func _blot(at: Vector2, r: int, color: Color) -> void:
	var cut := r - 3
	_eyes.draw_rect(Rect2(at - Vector2(r, cut), Vector2(r * 2, cut * 2)), color)
	_eyes.draw_rect(Rect2(at - Vector2(cut, r), Vector2(cut * 2, r - cut)), color)
	_eyes.draw_rect(Rect2(at + Vector2(-cut, cut), Vector2(cut * 2, r - cut)), color)
