class_name Avalanche
extends Node
## 큰 나무가 이고 있던 눈이 통째로 무너져 넷을 파묻는 것(북쪽 길의 넷째 날, 마지막 눈싸움의 끝). 장면(first_snow.gd)이 차례대로 부릅니다:
##   creak()    머리 위에서 우지끈. 가지가 떨고 부스러기가 떨어집니다
##   fall()     꼭대기부터 눈이 미끄러져 쏟아집니다. 땅에 닿을 무렵 화면이 하얗게 덮입니다(white() 가 참)
##   bury(넷)   하얀 동안 눈더미를 놓고 사람들을 그 속에 묻습니다. 높이 솟아 있던 눈더미가 쓸려 나가고, 그 속의 이정표가 섭니다
##   clear(초)  하얀 것이 걷힙니다
##   pop(누구)  머리 하나가 쏙 나옵니다
##   laugh(켬)  나와 있는 머리들이 들썩이며 웃습니다
##   dig_out()  눈더미에서 나옵니다. 설 자리는 장면이 놓습니다
## reset(done) 은 장면 없이 그때의 모습(무너지기 앞이나 뒤)으로 놓습니다.

const PROP := "res://assets/props/%s.png"
## 떨어지는 눈의 그림 [그림, 그 안의 자리]. 가지마다 소복하던 모양 그대로의 덩이와, 부서진 알갱이입니다.
const CLUMPS := [["snow_mound_a", Rect2(0, 0, 130, 45)], ["snow_mound_b", Rect2(0, 0, 90, 35)], ["snowball_big", Rect2(0, 0, 80, 80)], ["snowball_big", Rect2(240, 0, 80, 80)], ["snowball", Rect2(0, 0, 28, 28)], ["snowball", Rect2(84, 0, 28, 28)]]
const ODDS := [0.26, 0.5, 0.6, 0.68, 0.84, 1.0]
const FOOT := Vector2(524, 1050)       # 나무 그림에서 땅에 닿는 점(props.json 과 같음)
const SLIDE := 0.95                    # 꼭대기에서 아래 가지까지 눈이 다 떨어져 나가는 시간
const WHITE := [0.95, 0.35]            # 무너지기 시작하고 화면이 하얘지기까지와, 다 하얘지는 데 걸리는 시간
const PULL := 2300.0                   # 눈덩이가 떨어지는 빠르기
const PILE := Vector2(-20, 290)        # 나무의 발에서 잰 눈더미의 밑변 가운데
const PILE_FOOT := Vector2(550, 345)
## 머리가 나오는 자리 [눈더미 그림의 x, 목의 높이 y]. 왼쪽부터입니다.
const NECKS := {"priest": Vector2(212, 262), "hero": Vector2(404, 166), "elf": Vector2(592, 116), "reed": Vector2(752, 196)}
const NECK := {"priest": 100.0, "hero": 106.0, "elf": 108.0, "reed": 112.0}      # 발에서 목까지
const COLLARS := {"priest": "snow_mound_a", "hero": "snow_mound_b", "elf": "snow_mound_b", "reed": "snow_mound_b"}      # 목 둘레에 밀려 올라온 눈. 반듯하게 잘린 데를 가립니다
const DEEP := 72.0                     # 나오기 전에 파묻혀 있는 깊이
const POST := Vector2(390, 230)        # 나무의 발에서 잰 이정표의 자리. 마지막 판의 높은 눈더미가 있던 곳입니다
## 눈더미가 막는 자리 [나무의 발에서 잰 가운데, 반지름].
const BLOCKS := [[Vector2(-310, 228), 130.0], [Vector2(-20, 214), 190.0], [Vector2(260, 232), 120.0]]
## 눈이 다 쏟아지고 나서 뒤늦게 팔랑팔랑 내려오는 잎 하나 [시작, 끝(나무의 발에서), 걸리는 초].
const LEAF := [Vector2(-60, -520), Vector2(34, 6), 2.6]
const LEAF_SHAPE := ["..##..", ".####.", "######", ".####.", "..#..."]
const POP := 0.30

var world: Fight
var _tree: Prop
var _load := Sprite2D.new()            # 아직 떨어지지 않은 눈
var _slip := ShaderMaterial.new()
var _air := Node2D.new()               # 떨어지는 눈덩이들
var _clumps: Array[Dictionary] = []
var _layer := CanvasLayer.new()
var _veil := ColorRect.new()
var _pile := Sprite2D.new()
var _post := Prop.new()
var _skirt := Prop.new()               # 이정표의 밑동을 덮은 눈
var _blocks: Array[Prop] = []
var _leaf := -1.0
var _collars := {}
var _heads := {}                       # 이름 → {"who", "t": 나오기 시작한 뒤의 시간(음수면 아직)}
var _laughing := 0.0
var _laugh := false
var _creak := 0.0
var _t := -1.0                         # 무너지기 시작한 뒤의 시간
var _clearing := 0.0
var _age := 0.0
var _rain := 0.0


func setup(tree: Prop) -> void:
	_tree = tree
	_slip.shader = load("res://assets/shaders/slip.gdshader")
	_load.texture = load(PROP % "giant_snow")
	_load.centered = false
	_load.offset = -FOOT
	_load.material = _slip
	_tree.hang(_load)
	_air.z_index = 2
	_air.draw.connect(_paint_clumps)
	world.people_layer().add_child(_air)
	_layer.layer = 1
	_veil.color = Color(0.955, 0.965, 1.0, 0.0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_veil)
	add_child(_layer)
	_pile.texture = load(PROP % "giant_heap")
	_pile.centered = false
	_pile.position = Vector2(_tree.position.x + PILE.x, _tree.position.y + 6.0)      # 머리들보다 먼저 그려지게, 앞뒤를 가리는 점만 나무 바로 앞으로 올려 둡니다
	_pile.offset = _tree.position + PILE - _pile.position - PILE_FOOT
	world.people_layer().add_child(_pile)
	_post.setup("signpost_stone", _tree.position + POST, false)
	world.people_layer().add_child(_post)
	_skirt.setup("snow_mound_a", _post.position + Vector2(4, 12), false)
	world.people_layer().add_child(_skirt)
	for id: String in COLLARS:
		var collar := Sprite2D.new()
		collar.texture = load(PROP % COLLARS[id])
		collar.centered = false
		collar.visible = false
		world.people_layer().add_child(collar)
		_collars[id] = collar
	for row: Array in BLOCKS:
		var block := Prop.new()
		block.setup("giant_heap", _tree.position + row[0], false)
		block.radius = row[1]
		block.see = true
		block.visible = false
		world.people_layer().add_child(block)
		_blocks.append(block)
	reset(false)


## 장면 없이 무너지기 앞(false)이나 다 무너진 뒤(true)의 모습으로 놓습니다.
func reset(done: bool) -> void:
	_t = -1.0
	_clearing = 0.0
	_creak = 0.0
	_laugh = false
	_laughing = 0.0
	_let_go()
	_clumps.clear()
	_air.queue_redraw()
	_veil.color.a = 0.0
	_slip.set_shader_parameter("front", 0.0)
	_load.visible = not done
	_tree.wear_picture(load(PROP % ("giant_green" if done else "giant_snow")))
	_tree.nudge(Vector2.ZERO)
	_pile.visible = done
	_post.visible = done
	_skirt.visible = done
	_leaf = -1.0
	if world.snowfight:
		for bank: SnowBank in world.snowfight.all_banks():
			if Rect2(_tree.position + PILE, Vector2.ZERO).grow_individual(560, 260, 560, 60).has_point(bank.position):      # 무너진 눈에 쓸려 나갑니다
				bank.visible = not done
				bank.hp = 0 if done else bank.HP
	_block(done)


## 눈더미와 이정표가 길을 막는지. 사람들이 눈더미에 파묻혀 있는 동안에는 막지 않습니다(저마다 밖으로 밀려납니다).
## 길 찾기의 칸(cells)까지 고치면 0.1초쯤 멈칫하므로, 화면이 하얀 동안 한 번만 고치고 그 뒤로는 물건의 목록만 바꿉니다.
func _block(on: bool, cells := true) -> void:
	for prop: Prop in [_post] + _blocks:
		if world.props.has(prop) != on:
			if on:
				world.props.append(prop)
			else:
				world.props.erase(prop)
	world._patched = false
	if cells:
		world.regrid(Rect2(_tree.position, Vector2.ZERO).grow_individual(520, 40, 520, 420))


func creak() -> void:
	_creak = 1.0
	Sound.play("bough_creak", -2.0, 0.0)
	Sound.play("branch_shake", -8.0, 0.0)


func fall() -> void:
	_t = 0.0
	_rain = 0.0
	Sound.play("snow_avalanche", 1.0, 0.0)
	_tree.wear_picture(load(PROP % "giant_green"))
	_load.visible = true


## 나무의 발.
func home() -> Vector2:
	return _tree.position


## 화면이 다 하얘졌는지.
func white() -> bool:
	return _veil.color.a >= 1.0


## 하얀 동안 눈더미와 사람들을 놓습니다. 사람들은 목까지 파묻혀 있습니다.
func bury(people: Dictionary) -> void:
	reset(true)
	_block(false, false)
	_veil.color.a = 1.0
	for id: String in people:
		var who: Node2D = people[id]
		who.position = _tree.position + PILE - PILE_FOOT + NECKS[id] + Vector2(0, NECK[id])
		who.self_modulate.a = 0.0      # 발밑의 그림자
		who.figure.wade(NECK[id], DEEP)
		_heads[id] = {"who": who, "t": -1.0}
		world.coat.dust(id, 2.2)


func clear(sec: float) -> void:
	_clearing = sec
	_leaf = 0.0


func pop(id: String) -> void:
	_heads[id].t = 0.0
	var at: Vector2 = _heads[id].who.position + Vector2(0, -NECK[id])
	var collar: Sprite2D = _collars[id]
	collar.position = _heads[id].who.position + Vector2(0, 1)      # 머리 바로 앞에 그려지게
	collar.offset = Vector2(-collar.texture.get_width() * 0.5, -NECK[id] - 13.0)
	collar.visible = true
	world.splash(at, Vector2.UP, 26, 0.8, SnowArt.BURST)
	Sound.play("snow_hit_small", -5.0, 0.12)
	Sound.play("boing", -13.0, 0.12)


func popped() -> bool:
	return _heads.values().all(func(head: Dictionary) -> bool: return head.t > POP * 1.6)


func laugh(on: bool) -> void:
	_laugh = on


func dig_out() -> void:
	_let_go()
	_block(true, false)


func _let_go() -> void:
	for id: String in _heads:
		_heads[id].who.figure.wade(0.0)
		_heads[id].who.self_modulate.a = 1.0
	for id: String in _collars:
		_collars[id].visible = false
	_heads.clear()


func step(dt: float) -> void:
	_age += dt
	if _creak > 0.0:
		_creak = maxf(0.0, _creak - dt * 1.1)
		_tree.nudge(Vector2(roundf(sin(_age * 70.0) * 3.0 * _creak), 0.0))
		if randf() < dt * 40.0 * _creak:
			world.splash(_bough(randf_range(0.5, 0.95)), Vector2.DOWN, 3, 0.3, SnowArt.BURST)
	if _t >= 0.0:
		_slide(dt)
	if _clearing > 0.0:
		_veil.color.a = maxf(0.0, _veil.color.a - dt / _clearing)
		if _veil.color.a <= 0.0:
			_clearing = 0.0
	if _leaf >= 0.0:
		_leaf += dt
		_air.queue_redraw()
	if not _heads.is_empty():
		_stir(dt)


## 그림에서 위에서부터 down(0~1)만큼 내려온 높이의 가지 하나. 위로 갈수록 좁습니다.
func _bough(down: float) -> Vector2:
	var half := lerpf(70.0, 500.0, sqrt(clampf(down / 0.62, 0.0, 1.0)))
	return _tree.position - FOOT + Vector2(520.0 + randf_range(-half, half), down * 1120.0)


func _slide(dt: float) -> void:
	_t += dt
	var front := clampf(_t / SLIDE, 0.0, 1.0)
	front = lerpf(front, front * front, 0.6)
	_slip.set_shader_parameter("front", front)
	_load.visible = front < 1.0
	world.shake(1.5 + 7.0 * clampf(_t / (WHITE[0] + WHITE[1]), 0.0, 1.0))
	_rain += dt * (320.0 if _t < SLIDE * 1.1 else 0.0)
	while _rain >= 1.0:
		_rain -= 1.0
		var dice := randf()
		var kind := ODDS.find_custom(func(odd: float) -> bool: return dice <= odd)
		_clumps.append({"at": _bough(clampf(front * 0.72 + randf_range(-0.10, 0.04), 0.02, 0.66)), "way": Vector2(randf_range(-70, 70), randf_range(40, 460)), "kind": kind, "size": 1.0 if kind < 2 else randf_range(0.5, 1.0), "lean": randf_range(-0.5, 0.5), "flip": -1.0 if randf() < 0.5 else 1.0, "floor": _tree.position.y + randf_range(30.0, 420.0)})
	for one: Dictionary in _clumps.duplicate():
		one.way.y += PULL * dt
		one.at += one.way * dt
		if one.at.y >= one.floor:
			_clumps.erase(one)
			if one.kind < 4:
				world.splash(one.at, Vector2(signf(one.at.x - _tree.position.x) * 0.5, -0.6), 12, 0.9, SnowArt.BURST)
				world.puff(one.at, 1.3, SnowArt.MID)
	_air.queue_redraw()
	_veil.color.a = clampf((_t - WHITE[0]) / WHITE[1], 0.0, 1.0)
	if white():
		_t = -1.0
		_clumps.clear()


func _paint_clumps() -> void:
	if _leaf >= 0.0:
		var x := clampf(_leaf / LEAF[2], 0.0, 1.0)
		var at := _tree.position + (LEAF[0] as Vector2).lerp(LEAF[1], x) + Vector2(sin(_leaf * 4.2) * 46.0 * (1.0 - x), 0.0)
		var thin := 1.0 if x >= 1.0 else 0.35 + 0.65 * absf(cos(_leaf * 4.2))      # 뒤집히며 떨어집니다
		for y in LEAF_SHAPE.size():
			for i: int in LEAF_SHAPE[y].length():
				if LEAF_SHAPE[y][i] == "#":
					_air.draw_rect(Rect2((at / 2.0).round() * 2.0 + Vector2(i * 2 - 6, roundf((y * 2 - 5) * thin)), Vector2(2, 2)), Color("7fbf3a") if (i + y) % 3 else Color("4c8a2a"))
	for one: Dictionary in _clumps:
		var art: Rect2 = CLUMPS[one.kind][1]
		_air.draw_set_transform((one.at as Vector2).round(), one.lean * (1.0 + 0.2 * sin(_age * 9.0 + one.floor)), Vector2(one.flip, 1.0) * one.size)
		_air.draw_texture_rect_region(load(PROP % CLUMPS[one.kind][0]), Rect2(-art.size * 0.5, art.size), art)


## 머리들을 밀어 올리고 들썩입니다.
func _stir(dt: float) -> void:
	_laughing = move_toward(_laughing, 1.0 if _laugh else 0.0, dt * 3.0)
	for i in _heads.size():
		var id: String = _heads.keys()[i]
		var head: Dictionary = _heads[id]
		if head.t < 0.0:
			continue
		head.t += dt
		var x := clampf(head.t / POP, 0.0, 1.0)
		var out := 1.0 + 2.2 * pow(x - 1.0, 3.0) + 1.2 * pow(x - 1.0, 2.0)      # 조금 지나쳤다가 돌아옵니다
		head.who.figure.wade(NECK[id], roundf(DEEP * (1.0 - out)) - roundf(absf(sin(_age * 7.5 + i * 1.3)) * 6.0 * _laughing))
		if _laughing > 0.5 and randf() < dt * 2.2:
			world.splash(head.who.position + Vector2(randf_range(-22, 22), -NECK[id] - 46.0), Vector2.DOWN, 2, 0.2, SnowArt.BURST)
