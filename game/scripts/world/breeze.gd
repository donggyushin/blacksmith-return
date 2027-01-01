class_name Breeze
extends Node2D
## 바람에 실려 떠다니는 것들(맵 json 의 breeze)과, 그 위로 지나가는 구름 그림자·햇살. 여행길을 살아 있게 하는 장식이고 놀이에는 닿지 않습니다.
##
## 맵 json: "breeze": [{"kind": "spore", "in": [x, y, 너비, 높이]}, ...]. 뒤에 적은 자리가 앞의 것을 덮습니다. 종류:
##   spore 버섯에서 피어오르는 빛나는 홀씨, petal 꽃잎, pollen 볕에 반짝이는 꽃가루, sky 절벽 너머로 하늘이 보이는 자리(아무것도 떠다니지 않음),
##   leaf 우듬지에서 팔랑이며 떨어져 땅에 눕는 붉은 잎, shine 그 잎에 비스듬한 햇살까지 드는 자리(거울 못), snag 거미줄에 걸려 허공에 멈춘 잎(거미의 숲),
##   rime 언 들판의 공기에서 천천히 내려앉으며 반짝이는 얼음 가루(서리 싸움터), snow 하늘에서 내리는 눈(첫눈 언덕. flurry.gd).
## snow 의 "much" 는 내리는 정도 0~1 이고, 하루의 때마다 다르면 {"때": 0~1} 로 적습니다(적지 않은 때는 0). 때가 넘어갈 때 SETTLE 초에 걸쳐 따라 바뀝니다. 이야기가 눈을 내리거나 그치게 하려면 let_snow 를 부릅니다.
## 나비는 petal 과 pollen 의 자리에, 비스듬한 햇살은 spore 의 자리(숲)에만 있습니다. 저마다 정해진 넓이마다 되풀이되는 무늬이고 화면에 보이는 것만 그리므로(_spots), 맵이 넓거나 카메라가 물러나도 됩니다.
## 밤에는(night) 모두 쉬고 반딧불이가 날아다닙니다. 언 들판(rime)에는 반딧불이가 없고, 얼음 가루가 별빛에 반짝입니다. 눈밭(snow)에도 반딧불이는 없습니다. 이른 아침에는(dawn) 어디에나 비스듬한 햇살이 들고 옅은 안개가 낍니다(world/camp.gd).
## snag 의 "sun": [[x, y, 너비], ...] 은 거미가 쓰러진 뒤(brighten) 햇살이 한 줄기씩 닿는 바닥의 자리입니다. 그때 허공에 멈춰 있던 잎도 하나둘 풀려 떨어지고, 그 뒤로는 leaf 의 자리처럼 잎이 집니다.

const ON_GROUND := preload("res://assets/shaders/on_ground.gdshader")      # 구름 그림자와 안개를 땅 위에만 그립니다(aloft). 로딩하는 동안 미리 만들어 둡니다(rehearsal.gd)
const TILE := Vector2(1500, 900)      # 떠다니는 것들의 무늬가 되풀이되는 넓이
const SKY := Vector2(4200, 2300)      # 구름 그림자와
const BANK := Vector2(2600, 1560)     # 아침 안개의 무늬가 되풀이되는 넓이
const CLOUD := Vector2(4.0, 3.4)      # 그림을 키우는 배율: 구름 그림자와
const PUFF := Vector2(4.0, 2.1)       # 안개
const MOTES := 62
const WINGS := 7
const SHADE := 3          # 구름 그림자의 수
const SHADOW := 0.17      # 구름 그림자의 진하기
const FLIES := 46         # 반딧불이
const GLOW := Color("d9ff86")
const HAZE := 6           # 아침 안개
const SPORE := [Color("ffdf9a"), Color("a6f2e4"), Color("ffc9b0")]
const PETAL := [Color("ffd3e0"), Color("ffb7cd"), Color("fff3f6")]
const POLLEN := [Color("fff2b8"), Color("ffffff")]
const RIME := [Color("ffffff"), Color("e2f2ff"), Color("fff4d6")]
const STARLIT := Color("c4deff")      # 밤의 얼음 가루
const LEAFY := ["leaf", "shine"]
const LEAF := 24          # 잎의 시트(assets/map/leaves.png. tools/art/forest_props.py)의 한 칸. 줄은 잎의 종류, 칸은 뒤집히는 차례입니다
const FALLING := 54       # 떨어지는 잎
const SNAGGED := 30       # 허공에 멈춘 잎
const LAND := 0.76        # 한 바퀴 가운데 땅에 닿는 때. 그 뒤에는 누워 있다가 흐려집니다
const SLACK := [1.2, 1.9]      # 거미줄이 풀려 잎이 떨어지기 시작하는 때: 거미에게서 화면 하나만큼 멀면 앞의 초만큼 늦고, 잎마다 뒤의 초 안에서 흩어집니다
const SINK := 105.0           # 풀린 잎이 1초에 내려오는 높이
const SUN := Color(1.0, 0.80, 0.42)      # 해 질 녘 바로 앞의 금빛
const LEAN := 330.0 / 640.0   # 햇살이 1 올라갈 때 오른쪽으로 기우는 만큼
const COME := [0.35, 0.32, 1.5]      # 첫 줄기가 들기까지, 다음 줄기까지, 한 줄기가 우듬지에서 바닥에 닿기까지의 시간
const SHAFT := 0.68           # 거미의 숲에 드는 햇살의 한가운데가 밝아지는 정도. 거울 못의 것은 0.15~0.38 입니다
const PATCH := 0.70           # 햇살이 닿은 바닥이 밝아지는 정도
const SETTLE := 9.0           # 눈발이 0 에서 1 까지 바뀌는 데 걸리는 시간
const COATS := [[Color("ffb347"), Color("fff0c9")], [Color("8fd3ff"), Color("eaf8ff")], [Color("ffffff"), Color("ffe6f0")], [Color("f58fb1"), Color("ffe0ea")]]

var _zones: Array = []
var _motes: Array[Dictionary] = []
var _wings: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _shade := Node2D.new()
var _beams := Node2D.new()
## 밤이 된 정도와 아침 안개가 낀 정도 0~1.
var night := 0.0
var dawn := 0.0
## 눈이 내리는 정도 0~1(첫눈 언덕). 사람의 몸에 쌓이는 눈(snowcoat.gd)과 메워지는 발자국(tracks.gd)이 읽습니다.
var snowfall := 0.0
var _flurry: Flurry
## 눈밭이 햇살에 반짝이는 정도 0~1(glitter.gd). 눈이 내리는 맵에서 이야기가 켜고 끕니다. 저절로 켜지지 않습니다. 햇살이 없는 밤에는 켜져 있어도 보이지 않습니다.
var glitter := 0.0
var _glitter: Glitter
var _snow := -1.0          # 이야기가 정한 눈발. 음수면 맵의 표대로입니다
var _ease := SETTLE
## 절벽 너머로 하늘이 보이는 동안 true(vista.gd 의 north). 구름 그림자와 아침 안개가 땅 위에만 깔리고, 비스듬한 햇살은 들지 않습니다.
var aloft := false:
	set(value):
		aloft = value
		if value and _shade.material == null:
			var world: Fight = get_parent()
			_shade.material = ShaderMaterial.new()
			_shade.material.shader = ON_GROUND
			_shade.material.set_shader_parameter("ground", load("res://assets/map/%s" % world._data.picture))
			_shade.material.set_shader_parameter("size", world.map_size)
			_mist.material = _shade.material
		if _shade.material:
			_shade.material.set_shader_parameter("only", 1.0 if value else 0.0)
var _flies: Array[Dictionary] = []
var _glows := Node2D.new()
var _haze: Array[Dictionary] = []
var _mist := Node2D.new()
var _leaves: Array[Dictionary] = []
var _snags: Array[Dictionary] = []
var _litter := Node2D.new()      # 땅에 누운 잎. 사람과 안개의 밑에 그립니다
var _lying: Array = []           # 이번에 그릴 누운 잎: [자리, 줄, 진하기]
var _sheet: Texture2D      # 잎의 시트. 잎이 지는 맵에서만 읽습니다
var _suns: Array = []      # 거미의 숲에서 햇살이 닿는 자리와, 그 바닥을 비추는 빛
var _pools: Array[PointLight2D] = []
var _bright := -1.0        # 거미의 숲에 빛이 들기 시작한 뒤의 시간. 음수면 아직 어두운 숲입니다
var _heart := Vector2.ZERO # 거미가 쓰러진 자리. 가까운 잎부터 풀립니다
var _seen := Rect2()
var _t := 0.0
## 시간이 흐르는 빠르기. 숲이 숨을 참는 동안(sack.gd 의 hushed) 이야기가 0 으로 두면, 떨어지던 잎이 그 자리에 멈춥니다.
var pace := 1.0


func setup(zones: Array) -> void:
	var world: Fight = get_parent()
	_zones = zones
	var dice := RandomNumberGenerator.new()
	dice.seed = 23
	for i in MOTES:
		_motes.append({"seat": Vector2(dice.randf(), dice.randf()) * TILE, "pace": dice.randf_range(0.7, 1.4), "turn": dice.randf() * TAU, "tint": dice.randi()})
	for i in WINGS:
		_wings.append({"seat": Vector2(dice.randf(), dice.randf()) * TILE, "pace": dice.randf_range(0.8, 1.2), "turn": dice.randf() * TAU, "coat": COATS[i % COATS.size()]})
	for i in SHADE:
		_clouds.append({"seat": Vector2(dice.randf() * SKY.x, 700.0 * i + dice.randf() * 200.0), "picture": load("res://assets/map/mist_%s.png" % ["a", "b", "c"][i % 3])})
	_shade.draw.connect(_cloud_shadows)
	add_child(_shade)
	var bright := CanvasItemMaterial.new()
	bright.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beams.material = bright
	_beams.draw.connect(_sunbeams)
	add_child(_beams)
	for i in FLIES:
		_flies.append({"seat": Vector2(dice.randf(), dice.randf()) * TILE, "pace": dice.randf_range(0.6, 1.3), "turn": dice.randf() * TAU, "big": dice.randf() < 0.4})
	_glows.material = CanvasItemMaterial.new()
	_glows.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glows.draw.connect(_fireflies)
	for i in HAZE:
		_haze.append({"seat": Vector2(dice.randf() * BANK.x, 260.0 * i + dice.randf() * 120.0), "picture": load("res://assets/map/mist_%s.png" % ["b", "c", "a"][i % 3]), "flip": i % 2 == 1})
	_mist.draw.connect(_morning_mist)
	add_child(_mist)
	if zones.any(func(zone: Dictionary) -> bool: return zone.kind in LEAFY or zone.kind == "snag"):
		_sheet = load("res://assets/map/leaves.png")
		var kinds := _sheet.get_height() / LEAF
		for i in FALLING:
			_leaves.append({"seat": Vector2(dice.randf(), dice.randf()) * TILE, "sec": dice.randf_range(9.0, 15.0), "turn": dice.randf(), "tall": dice.randf_range(300.0, 520.0), "row": dice.randi() % kinds, "sway": dice.randf_range(16.0, 38.0), "beat": dice.randf_range(1.5, 2.9), "done": -1})
		for i in SNAGGED:
			_snags.append({"seat": Vector2(dice.randf(), dice.randf()) * TILE, "tall": dice.randf_range(46.0, 230.0), "turn": dice.randf() * TAU, "row": dice.randi() % kinds, "cell": dice.randi() % 8})
		_litter.draw.connect(_lay_leaves)
		world.add_child(_litter)
		world.move_child(_litter, (world.mist if world.mist else world._marks).get_index())
	if zones.any(func(zone: Dictionary) -> bool: return zone.kind == "snow"):
		var ground: Texture2D = load("res://assets/map/%s" % world._data.picture)
		_glitter = Glitter.new(world.map_size, ground)
		add_child(_glitter)
		_flurry = Flurry.new(world.map_size, ground)
		add_child(_flurry)
		snowfall = -1.0      # 맵을 연 첫 장에는 그때의 눈발로 바로 시작합니다
	for zone: Dictionary in zones:
		for sun: Array in zone.get("sun", []):
			var pool := world.glows.lamp(sun[2] * 3.4, 0.0, SUN)
			pool.position = Vector2(sun[0], sun[1])
			pool.enabled = false
			add_child(pool)
			_suns.append(sun)
			_pools.append(pool)


## 눈발을 바꿉니다. much 는 0~1, sec 은 0 에서 1 까지 바뀌는 데 걸리는 시간입니다. much 가 음수면 맵의 표대로 돌아갑니다.
func let_snow(much: float, sec := SETTLE) -> void:
	_snow = much
	_ease = sec


## 지금 내려야 할 눈의 정도.
func _falling() -> float:
	if _snow >= 0.0:
		return _snow
	var world: Fight = get_parent()
	for k in range(_zones.size() - 1, -1, -1):
		var box: Array = _zones[k]["in"]
		if _zones[k].kind == "snow" and Rect2(box[0], box[1], box[2], box[3]).has_point(world.hero.position):
			var much: Variant = _zones[k].get("much", 0.5)
			return much.get(world.daylight.hour, 0.0) if much is Dictionary else much
	return 0.0


## 반딧불이를 그리는 층. 둘레를 비추는 빛(glows.gd)의 위에 붙입니다(fight.gd).
func over() -> Node2D:
	return _glows


## 거미의 숲에 빛이 듭니다. 잎은 from 에서 가까운 것부터 하나둘 풀려 떨어지고, 햇살은 한 줄기씩 들어옵니다. 이미 빛이 든 숲이면 그대로 둡니다.
func brighten(from: Vector2) -> void:
	if _bright < 0.0:
		_bright = 0.0
		_heart = from


## 거미의 숲을 빛이 다 든 모습(true)이나, 잎이 거미줄에 걸려 멈춘 처음의 모습(false)으로 바로 둡니다.
func set_bright(on: bool) -> void:
	_bright = 999.0 if on else -1.0


## 거미의 숲에 빛이 다 들었는지 0~1.
func brightness() -> float:
	return clampf(_bright / (COME[0] + COME[1] * _suns.size() + COME[2]), 0.0, 1.0)


## seen 은 지금 화면에 보이는 맵의 자리(Fight.shown).
func step(dt: float, seen: Rect2) -> void:
	_t += dt * pace
	if _bright >= 0.0:
		_bright += dt
	for i in _pools.size():
		_pools[i].energy = PATCH * smoothstep(0.55, 1.0, _reach(i)) * (1.0 - night)
		_pools[i].enabled = _pools[i].energy > 0.0 and seen.grow(_suns[i][2] * 1.7).has_point(_pools[i].position)
	_seen = seen
	if _flurry:
		var fall := _falling()
		snowfall = fall if snowfall < 0.0 or _ease <= 0.0 else move_toward(snowfall, fall, dt / _ease)
		_flurry.step(dt * pace, snowfall, seen, night)
		_glitter.step(dt * pace, glitter * (1.0 - night), seen)
	self_modulate.a = (1.0 - night) * (1.0 - smoothstep(1.7, 2.3, seen.size.x / TILE.x))      # 꽃잎과 나비. 온 마을이 보일 만큼 카메라가 물러나면 점보다 작아져 쉽니다
	queue_redraw()
	_shade.queue_redraw()
	_beams.queue_redraw()
	_glows.queue_redraw()
	_mist.queue_redraw()
	_litter.queue_redraw()


## 그 자리에 무엇이 떠다니는지. 아무것도 없으면 "" 입니다.
func kind_at(at: Vector2) -> String:
	for k in range(_zones.size() - 1, -1, -1):
		var box: Array = _zones[k]["in"]
		if Rect2(box[0], box[1], box[2], box[3]).has_point(at):
			return _zones[k].kind
	return ""


## 무늬 안의 자리 seat 가 화면에 보이는 맵의 자리들. 무늬가 tile 마다 되풀이되므로 화면이 그보다 넓으면 여럿입니다. room 은 그림이 그 자리에서 뻗는 만큼입니다.
func _spots(seat: Vector2, room := Vector2(40, 40), tile := TILE) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var from := _seen.position - room
	var first := from + (seat - from).posmodv(tile)
	var times := ((_seen.end + room - first) / tile).ceil()
	for y in int(times.y):
		for x in int(times.x):
			out.append((first + Vector2(x, y) * tile).round())
	return out


func _draw() -> void:
	_lying.clear()
	if self_modulate.a <= 0.0:
		return
	var near := _seen.grow_individual(TILE.x * 0.5, TILE.y * 0.5, TILE.x * 0.5, TILE.y * 0.5)
	var kinds := {}
	for zone: Dictionary in _zones:
		var box: Array = zone["in"]
		if near.intersects(Rect2(box[0], box[1], box[2], box[3])):
			kinds[zone.kind] = true
	for mote in _motes:
		var sway := sin(_t * 0.9 * mote.pace + mote.turn)
		for kind: String in kinds:
			if kind == "snow":
				continue
			var gone := Vector2(16.0 * _t * mote.pace, sway * 16.0 - 4.0 * _t)      # pollen
			if kind == "spore":
				gone = Vector2(sway * 22.0, -13.0 * _t * mote.pace)
			elif kind == "petal":
				gone = Vector2(38.0 * _t * mote.pace + sway * 20.0, 24.0 * _t * mote.pace)
			elif kind == "rime":
				gone = _sink(mote)
			var home := (gone + TILE * 0.5).posmodv(TILE) - TILE * 0.5      # 무엇인지는 떠나온 자리에서 정해, 떠가는 동안 바뀌지 않습니다
			for at in _spots(mote.seat + gone):
				if kind_at(at - home) == kind:
					_mote(kind, at, mote)
	for wing in _wings:
		var way := Vector2(sin(_t * 0.42 * wing.pace + wing.turn) * 90.0 + sin(_t * 1.7 + wing.turn) * 16.0, cos(_t * 0.55 * wing.pace + wing.turn) * 48.0 + sin(_t * 3.1 * wing.pace) * 9.0)
		for at in _spots(wing.seat + way):
			if kind_at(at - way) in ["petal", "pollen"]:
				_butterfly(at, wing.coat, fposmod(_t * 9.0 * wing.pace + wing.turn, 2.0) < 1.0)
	if _sheet:
		_fall()
		_hang()


## 우듬지에서 떨어지는 잎. 좌우로 흔들리며 내려와 제 그림자에 닿고, 잠깐 누워 있다가 흐려집니다. 바퀴마다 다른 자리에 떨어집니다.
func _fall() -> void:
	var pond: Mirror = get_parent().mirror
	for leaf in _leaves:
		var gone: float = _t / leaf.sec + leaf.turn
		var turn := floori(gone)
		var part := gone - turn
		var air := 1.0 - minf(part / LAND, 1.0)
		var wave := sin(part * leaf.beat * TAU + leaf.turn * 9.0)
		var off := Vector2(wave * leaf.sway * (0.3 + 0.7 * air) - 80.0 * air, -leaf.tall * air - absf(wave) * 7.0 * air)
		var much := smoothstep(0.0, 0.07, part) * (1.0 - smoothstep(0.90, 1.0, part))
		var cell := 0 if air <= 0.0 else int(fposmod(part * leaf.beat * 6.0 + leaf.turn * 8.0, 8.0))
		var landed: bool = air <= 0.0 and leaf.done != turn
		if landed:
			leaf.done = turn
		for at in _spots(leaf.seat + Vector2(turn * 0.618034, turn * 0.754877) * TILE, Vector2(90.0, leaf.tall + 40.0)):
			var here := kind_at(at)
			var some := much if here in LEAFY else much * smoothstep(2.0, 6.0, _bright) if here == "snag" else 0.0
			if some <= 0.0:
				continue
			if landed and pond:
				pond.ring(at)
			if air > 0.0:
				draw_rect(Rect2((at + Vector2(off.x * 0.4 - 4.0, -1.0)).round(), Vector2(8, 3)), Color(0.05, 0.02, 0.05, 0.26 * (1.0 - air) * some))
				_leaf(at + off, leaf.row, cell, some)
			else:
				_lying.append([at, leaf.row, some])


## 거미줄에 걸려 허공에 멈춘 잎. 가는 실에 매달려 아주 조금씩 흔들립니다. 거미가 쓰러지면 실이 툭 풀려 위로 말려 올라가고, 잎은 팔랑이며 내려와 땅에 눕습니다.
func _hang() -> void:
	for leaf in _snags:
		var sway := sin(_t * 0.8 + leaf.turn) * 2.0
		for at in _spots(leaf.seat, Vector2(60.0, 380.0)):
			if kind_at(at) != "snag":
				continue
			var loose := maxf(_loose(at), 0.0)
			var part: float = loose * SINK / leaf.tall      # 내려온 만큼
			if part >= 1.0:
				_lying.append([at, leaf.row, 1.0])
				continue
			var hung := at + Vector2(sway, -leaf.tall)
			var thread := 1.0 - minf(loose / 0.5, 1.0)
			for k in 5 if thread > 0.0 else 0:
				draw_rect(Rect2((hung + Vector2(-sway * k * 0.2, -26.0 * (k + 1) - 60.0 * (1.0 - thread))).round(), Vector2(1, 26)), Color(1.0, 0.98, 0.96, (0.30 - 0.055 * k) * thread))
			draw_rect(Rect2((at - Vector2(4, 1)).round(), Vector2(8, 3)), Color(0.05, 0.02, 0.05, 0.12 + 0.14 * part))
			var wave := (sin(loose * 3.4 + leaf.turn) - sin(leaf.turn)) * 13.0 * minf(loose * 1.6, 1.0) * (1.0 - part)
			_leaf((hung.lerp(at, part * (0.55 + 0.45 * part)) + Vector2(wave, 0)).round(), leaf.row, int(leaf.cell + loose * 7.0) % 8, 1.0)


func _lay_leaves() -> void:
	for one: Array in _lying:
		_leaf(one[0], one[1], 0, one[2], _litter)


## 그 자리의 잎이 거미줄에서 풀린 뒤의 시간. 음수면 아직 걸려 있습니다.
func _loose(at: Vector2) -> float:
	var luck := fposmod(sin(at.x * 12.9898 + at.y * 78.233) * 43758.5453, 1.0)
	return _bright - SLACK[0] * minf(at.distance_to(_heart) / TILE.x * 2.0, 1.6) - SLACK[1] * luck


func _leaf(at: Vector2, row: int, cell: int, much: float, on: Node2D = self) -> void:
	on.draw_texture_rect_region(_sheet, Rect2((at - Vector2(LEAF, LEAF) * 0.5).round(), Vector2(LEAF, LEAF)), Rect2(cell * LEAF, row * LEAF, LEAF, LEAF), Color(1.0, 1.0, 1.0, much))


func _mote(kind: String, at: Vector2, mote: Dictionary) -> void:
	match kind:
		"spore":
			var glow: Color = SPORE[mote.tint % SPORE.size()]
			var beat := 0.55 + 0.45 * sin(_t * 1.7 * mote.pace + mote.turn * 2.0)
			for ring: Array in [[8, 0.10], [6, 0.14], [4, 0.24]]:      # 모서리를 깎은 네모를 겹쳐 둥근 빛처럼 보이게 합니다
				var r: int = ring[0]
				draw_rect(Rect2(at - Vector2(r, r - 2), Vector2(r * 2 + 2, r * 2 - 2)), Color(glow, ring[1] * beat))
				draw_rect(Rect2(at - Vector2(r - 2, r), Vector2(r * 2 - 2, r * 2 + 2)), Color(glow, ring[1] * beat))
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(4, 4)), Color(glow.lightened(0.5), 0.45 + 0.55 * beat))
		"petal":
			var skin: Color = PETAL[mote.tint % PETAL.size()]
			var side := int(fposmod(_t * 3.0 * mote.pace + mote.turn, 3.0))      # 팔랑이며 도는 세 모습
			draw_rect(Rect2(at, [Vector2(6, 2), Vector2(4, 4), Vector2(2, 6)][side]), skin)
			draw_rect(Rect2(at, Vector2(2, 2)), skin.darkened(0.14))
		"rime":
			_glint(self, at, mote, RIME[mote.tint % RIME.size()], 1.0)
		"pollen":
			var beat := 0.5 + 0.5 * sin(_t * 2.3 * mote.pace + mote.turn)
			draw_rect(Rect2(at, Vector2(2, 2)), Color(POLLEN[mote.tint % POLLEN.size()], 0.25 + 0.6 * beat))


## 얼음 가루 하나. 거의 보이지 않다가, 빛을 받는 짧은 순간에만 십자로 반짝입니다.
func _glint(on: Node2D, at: Vector2, mote: Dictionary, ice: Color, much: float) -> void:
	var beat := pow(maxf(0.0, sin(_t * 1.6 * mote.pace + mote.turn * 3.0)), 5.0)
	on.draw_rect(Rect2(at, Vector2(2, 2)), Color(ice, (0.34 + 0.66 * beat) * much))
	if beat > 0.35:
		var long := 4.0 if beat > 0.8 and mote.tint % 3 == 0 else 2.0
		on.draw_rect(Rect2(at - Vector2(long, 0), Vector2(long * 2.0 + 2.0, 2)), Color(ice, 0.62 * beat * much))
		on.draw_rect(Rect2(at - Vector2(0, long), Vector2(2, long * 2.0 + 2.0)), Color(ice, 0.62 * beat * much))


## 얼음 가루가 처음 자리에서 흘러온 만큼.
func _sink(mote: Dictionary) -> Vector2:
	return Vector2(9.0 * _t * mote.pace + sin(_t * 0.9 * mote.pace + mote.turn) * 12.0, 15.0 * _t * mote.pace)


func _cloud_shadows() -> void:
	var much := SHADOW * (1.0 - night) * (1.0 - 0.7 * dawn)
	var tint := Color(0.04, 0.10, 0.26)
	if _flurry:      # 하얀 땅에 짙은 빛을 얹으면 때처럼 보여, 푸른 그늘로 둡니다. 눈이 내릴 때는 온 하늘이 흐려 그림자가 없습니다
		tint = Color(0.34, 0.40, 0.78)
		much *= 1.5 * (1.0 - smoothstep(0.10, 0.45, snowfall))
	if much > 0.0:
		for cloud in _clouds:
			_drift(_shade, cloud, Vector2(26.0, 7.0) * _t, SKY, CLOUD, Color(tint, much))


func _morning_mist() -> void:
	if dawn > 0.0:
		for puff in _haze:
			_drift(_mist, puff, Vector2(15.0, 0.0) * _t, BANK, PUFF, Color(1.0, 0.97, 0.90, 0.92 * dawn))


## 커다란 그림 한 장(구름 그림자, 안개)을 gone 만큼 떠간 자리에 그립니다.
func _drift(on: Node2D, row: Dictionary, gone: Vector2, tile: Vector2, grow: Vector2, tint: Color) -> void:
	var size: Vector2 = row.picture.get_size() * grow
	var turned := Vector2(-size.x if row.get("flip", false) else size.x, size.y)      # 너비가 음수이면 뒤집어 그립니다
	for at in _spots(row.seat + gone, size * 0.5, tile):
		on.draw_texture_rect(row.picture, Rect2(at - size * 0.5, turned), false, tint)


## 천천히 떠다니며 저마다 켜졌다 꺼지는 반딧불이와, 언 들판의 밤에 반짝이는 얼음 가루.
func _fireflies() -> void:
	if night <= 0.0:
		return
	if _zones.any(func(zone: Dictionary) -> bool: return zone.kind == "rime"):
		var much := night * (1.0 - smoothstep(1.7, 2.3, _seen.size.x / TILE.x))
		for mote in _motes if much > 0.0 else []:
			var gone := _sink(mote)
			var home := (gone + TILE * 0.5).posmodv(TILE) - TILE * 0.5
			for at in _spots(mote.seat + gone):
				if kind_at(at - home) == "rime":
					_glint(_glows, at, mote, STARLIT, much)
	for fly in _flies:
		var beat := pow(maxf(0.0, sin(_t * 1.15 * fly.pace + fly.turn * 3.0)), 1.6) * night
		if beat < 0.03:
			continue
		var way := Vector2(sin(_t * 0.23 * fly.pace + fly.turn) * 120.0 + sin(_t * 0.71 + fly.turn * 2.0) * 26.0, cos(_t * 0.31 * fly.pace + fly.turn) * 58.0 + sin(_t * 0.93 * fly.pace) * 14.0)
		for at in _spots(fly.seat + way):
			if kind_at(at - way) in ["sky", "rime", "snow"]:
				continue
			for ring: Array in ([[11, 0.06], [7, 0.12], [4, 0.24]] if fly.big else [[7, 0.08], [4, 0.18]]):
				var r: int = ring[0]
				_glows.draw_rect(Rect2(at - Vector2(r, r - 2), Vector2(r * 2 + 2, r * 2 - 2)), Color(GLOW, ring[1] * beat))
				_glows.draw_rect(Rect2(at - Vector2(r - 2, r), Vector2(r * 2 - 2, r * 2 + 2)), Color(GLOW, ring[1] * beat))
			_glows.draw_rect(Rect2(at - Vector2(1, 1), Vector2(4, 4) if fly.big else Vector2(2, 2)), Color(GLOW.lightened(0.55), beat))


func _butterfly(at: Vector2, coat: Array, open: bool) -> void:
	draw_rect(Rect2(at + Vector2(-2, 30), Vector2(6, 2)), Color(0.05, 0.1, 0.1, 0.22))
	draw_rect(Rect2(at, Vector2(2, 6)), Color("4a3428"))
	if open:
		for side in [-1.0, 1.0]:
			draw_rect(Rect2(at + Vector2(-4.0 if side < 0.0 else 2.0, -2), Vector2(4, 6)), coat[0])
			draw_rect(Rect2(at + Vector2(-6.0 if side < 0.0 else 6.0, -4), Vector2(2, 6)), coat[0])
			draw_rect(Rect2(at + Vector2(-4.0 if side < 0.0 else 4.0, 0), Vector2(2, 2)), coat[1])
	else:
		draw_rect(Rect2(at + Vector2(-2, -4), Vector2(2, 8)), coat[0])
		draw_rect(Rect2(at + Vector2(2, -4), Vector2(2, 8)), coat[0].darkened(0.12))


## 숲에 비스듬히 드는 햇살. 낮에는 그늘진 숲과 거울 못에만 있고, 이른 아침에는 어디에나 듭니다. 화면의 위쪽 끝에서 들어와 아래로 옅어지고, 카메라가 물러나면 그만큼 길어집니다.
func _sunbeams() -> void:
	if aloft:
		return
	if _bright >= 0.0:
		_shafts()
	var tall := _seen.size.y / 720.0
	var lean := 330.0 * tall
	for k in range(floori((_seen.position.x - 260.0) / 330.0), ceili((_seen.end.x + lean + 120.0) / 330.0)):
		var luck := fposmod(sin(k * 91.7) * 437.5, 1.0)
		var x := k * 330.0 + luck * 190.0
		var top := Vector2(x, _seen.position.y - 20.0)
		var woods := kind_at(Vector2(clampf(x - 200.0, 0.0, INF), _seen.get_center().y)) in ["spore", "shine"]
		if luck < 0.28 or not (woods or dawn > 0.0):
			continue
		var power := ((0.5 + 0.5 * sin(_t * 0.35 + k * 1.9)) * 0.075 + 0.05) * (1.0 - night if woods else 1.5 * dawn)
		var wide := 60.0 + 70.0 * luck
		for ring in [1.0, 0.66, 0.34]:
			var half: float = wide * ring * 0.5
			var tint := Color(1.0, 0.90, 0.58, power)
			var low := top + Vector2(-lean, 640.0 * tall)
			_beams.draw_polygon(PackedVector2Array([top + Vector2(-half, 0), top + Vector2(half, 0), low + Vector2(half * 1.7, 0), low + Vector2(-half * 1.7, 0)]), PackedColorArray([tint, tint, Color(tint, 0.0), Color(tint, 0.0)]))


## 거미의 숲에 드는 햇살의 i 째 줄기가 우듬지에서 바닥까지 내려온 만큼 0~1.
func _reach(i: int) -> float:
	return smoothstep(0.0, 1.0, (_bright - COME[0] - COME[1] * i) / COME[2])


## 거미가 쓰러진 뒤 우듬지 사이로 드는 햇살. 정해 둔 바닥의 자리에 닿으므로 카메라가 움직여도 미끄러지지 않습니다. 그 속에서 먼지가 반짝이며 내려옵니다.
func _shafts() -> void:
	for i in _suns.size():
		var come := _reach(i)
		var foot := Vector2(_suns[i][0], _suns[i][1])
		var rise := foot.y - _seen.position.y + 20.0
		if come < 0.001 or rise <= 0.0 or not _seen.grow_individual(120.0, 0.0, 120.0, 0.0).intersects(Rect2(foot.x - 100.0, foot.y - rise, 200.0 + rise * LEAN, rise)):
			continue
		var power := SHAFT * come * (0.86 + 0.14 * sin(_t * 0.5 + i * 1.9)) * (1.0 - night)
		var top := foot + Vector2(rise * LEAN, -rise)
		var low := top.lerp(foot + Vector2(-46.0 * LEAN, 46.0), come)
		var thin := maxf(1.0 - rise * 0.00055, 0.45)      # 우듬지 쪽이 가늡니다
		for ring in [1.0, 0.8, 0.6, 0.4, 0.2]:
			var half: float = _suns[i][2] * ring * 0.5
			var tint := Color(SUN, power * 0.2)
			_beams.draw_polygon(PackedVector2Array([top + Vector2(-half * thin, 0), top + Vector2(half * thin, 0), low + Vector2(half, 0), low + Vector2(-half, 0)]), PackedColorArray([tint, tint, Color(tint, 0.0), Color(tint, 0.0)]))
		for n in 7:
			var high := fposmod(n * 97.0 + i * 41.0 - _t * (11.0 + 3.0 * (n % 3)), 640.0)
			var at := foot + Vector2(high * LEAN + sin(_t * 0.6 + n * 2.1 + i) * _suns[i][2] * 0.26, -high)
			var glint := (0.5 + 0.5 * sin(_t * 2.1 + n * 1.7 + i)) * sin(high / 640.0 * PI) * come * (1.0 - night)
			_beams.draw_rect(Rect2(at.round(), Vector2(2, 2)), Color(1.0, 0.93, 0.72, 0.85 * glint))
