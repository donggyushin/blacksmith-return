class_name Fight
extends Node2D
## 소굴 앞에서 안마당까지의 싸움. 판정은 모두 맵의 평면 좌표로 합니다.
## 순서: 주인공이 먼저 움직이고 벤 다음 적이 움직입니다. 같은 때에 치면 먼저 때린 주인공이 이깁니다.

const DUSK := Color(0.55, 0.50, 0.70)
const MAP := "res://assets/map/hideout.json"
const GATE := "res://assets/map/gate.png"
const HINT_START := "WASD 걷기    마우스 왼쪽·J 공격    Space·Shift 구르기    Q 회복약    Esc 멈춤"
const HINT_DODGE := "화살은 옆으로 구르면 피할 수 있습니다"

var map_size := Vector2.ZERO
var zones := {}
var hero: Hero
var foes: Array[Bandit] = []
var hud := Hud.new()
var menu := PauseMenu.new()
var ending := Ending.new()
var fight := 0            # 지금(또는 다음) 싸움
var fighting := false
var over := false
var deaths := 0
var clock := 0.0

var _data: Dictionary
var _open := false
var _stop := 0.0
var _shake := 0.0
var _turn: Bandit
var _turn_wait := 0.0
var _arrows: Array[Arrow] = []
## 저녁의 빛. 셰이더로 그리는 불과 바닥의 예고 표시는 이 빛을 받지 않아 또렷합니다.
var sky := CanvasModulate.new()
var _camera := Camera2D.new()
var _ground := Ground.new()
var _marks := FloorMarks.new()
var _sorted := Node2D.new()
var _effects := Effects.new()
var _gate: Node2D
var _bot: Node
var _drop := 0.0


func _ready() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	map_size = _point(_data.size)
	for id: String in _data.zones:
		var points := PackedVector2Array()
		for pair: Array in _data.zones[id]:
			points.append(_point(pair))
		zones[id] = points
	_ground.world = self
	_marks.world = self
	_sorted.y_sort_enabled = true
	hud.world = self
	sky.color = DUSK
	add_child(sky)
	var clear := CanvasItemMaterial.new()
	clear.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_marks.material = clear
	_effects.material = clear
	add_child(_ground)
	add_child(_marks)
	add_child(_sorted)
	add_child(_effects)
	_make_gate()
	_make_fires()
	hero = Hero.new()
	_sorted.add_child(hero)
	hero.setup(self)
	hero.died.connect(_on_died)
	add_child(_camera)
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(map_size.x)
	_camera.limit_bottom = int(map_size.y)
	add_child(hud)
	add_child(menu)
	ending.world = self
	add_child(ending)
	menu.restart.connect(begin.bind(0))
	for arg in OS.get_cmdline_user_args():
		if arg in ["--bot", "--keys", "--ending"]:
			var test: Node = load("res://tests/%s.gd" % arg.trim_prefix("--")).new()
			test.set("world", self)
			add_child(test)
			if arg != "--keys":
				_bot = test
	begin(0)


static func _point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


func _make_gate() -> void:
	if ResourceLoader.exists(GATE):
		var sprite := Sprite2D.new()
		sprite.texture = load(GATE)
		sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.5)
		_gate = sprite
	else:
		var box := Polygon2D.new()
		box.polygon = PackedVector2Array([Vector2(-125, -150), Vector2(125, -150), Vector2(125, 0), Vector2(-125, 0)])
		box.color = Color("4b3524")
		_gate = box
	_gate.position = _point(_data.gate.at) + Vector2(0, 60)
	_sorted.add_child(_gate)



## 저녁 마당을 밝히는 화로와, 바닥 그림에 있는 모닥불. 자리는 hideout.json 의 braziers, campfires 입니다.
func _make_fires() -> void:
	for kind: String in ["braziers", "campfires"]:
		for pair: Array in _data[kind]:
			var spot := Node2D.new()
			spot.position = _point(pair)
			var bowl := Vector2.ZERO
			if kind == "braziers":
				var stand := Sprite2D.new()
				stand.texture = preload("res://assets/map/brazier.png")
				stand.centered = false
				stand.offset = Vector2(-48, -120)
				spot.add_child(stand)
				bowl = Vector2(0, -68)
			var fire := Flame.column(bowl, 21.0, 62.0)
			fire.power = 1.0
			spot.add_child(fire)
			_sorted.add_child(spot)
			var area := Vector2(760, 560)
			var light := Flame.sheet(preload("res://assets/shaders/fire_glow.gdshader"), area, -area * 0.5)
			light.position = spot.position
			light.flicker = 0.07
			light._put("gain", 0.85)
			_marks.add_child(light)


## index 번째 싸움의 처음으로 돌아갑니다. 쓰러진 뒤에도 이것을 부릅니다.
func begin(index: int) -> void:
	for foe in foes:
		foe.queue_free()
	foes.clear()
	for arrow in _arrows:
		arrow.queue_free()
	_arrows.clear()
	fight = index
	fighting = false
	over = false
	_turn = null
	_open = index > 0
	_gate.visible = not _open
	hero.hp = Rules.HERO.hp
	hero.potions = Rules.HERO.potions
	hero.slide = Vector2.ZERO
	hero.safe = 0.5
	hero.facing = Vector2.UP
	hero.position = _point(_data.start) if index == 0 else _point(_data.gate.at)
	hero.enter("idle")
	_camera.position = hero.position
	var list: Array = _data.fights[index].enemies
	for i in list.size():
		var foe := Bandit.new()
		foe.position = Vector2(list[i][1], list[i][2])
		_sorted.add_child(foe)
		foe.setup(self, list[i][0])
		foe.seat = TAU * i / maxf(list.size(), 1.0) + 0.6
		foes.append(foe)
	ending.stop()
	hud.title("", 0.0)
	hud.hint(HINT_START if index == 0 else "")


func _process(delta: float) -> void:
	var dt := minf(delta, 1.0 / 30.0)
	clock += dt
	var move := Controls.move()
	var aim := Vector2.ZERO
	if _bot:
		move = _bot.call("think", dt)
	else:
		if over:
			pass
		elif Input.is_action_just_pressed("roll"):
			hero.press("roll")
		elif Input.is_action_just_pressed("attack"):
			hero.press("attack")
		elif Input.is_action_pressed("attack"):
			hero.hold_attack()
		if not over and Input.is_action_just_pressed("potion"):
			hero.drink()
		# 싸우다 잘못 누르지 않게, 끝난 화면에서만 듣습니다. 도중에는 멈춤 화면에서 고릅니다.
		if ending.beat == "title" and Input.is_action_just_pressed("restart"):
			begin(0)
			return
		if Controls.pointing:
			aim = get_global_mouse_position() - (hero.position + Vector2(0, -60))
	_effects.step(dt, 0.25 if _stop > 0.0 else 1.0)
	if _stop > 0.0:
		_stop -= dt
	else:
		hero.step(dt, move if not over else ending.walk, aim)
		_turn_wait -= dt
		for foe: Bandit in foes.duplicate():
			foe.step(dt)
		_fly(dt)
		_keep_apart()
		_check()
	_marks.queue_redraw()
	_follow(dt)
	if not hero.alive():
		_drop += dt
		if _drop > 1.8:
			_drop = 0.0
			begin(fight)


func _follow(dt: float) -> void:
	var look := hero.position + Vector2(0, -50) + hero.facing * 26.0
	var quick := 7.0
	if ending.look != Vector2.ZERO:
		look = ending.look
		quick = 2.6
	_camera.position = _camera.position.lerp(look, 1.0 - exp(-quick * dt))
	_camera.zoom = Vector2.ONE * ending.zoom
	_shake = maxf(0.0, _shake - dt * (12.0 + _shake * 5.0))
	_camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake


func _check() -> void:
	if over:
		return
	if not fighting:
		if fight < _data.fights.size() and foes.size() > 0 and (hero.position.y < _data.fights[fight].wake_y or foes.any(func(f: Bandit) -> bool: return f.awake and f.alive())):
			fighting = true
			for foe in foes:
				foe.awake = true
			if fight == 1:
				_open = false
				_gate.visible = true
				Sound.play("gate", -3.0)
				hud.hint(HINT_DODGE)
		return
	if foes.any(func(f: Bandit) -> bool: return f.alive()):
		return
	fighting = false
	if fight + 1 < _data.fights.size():
		var kept := [hero.position, hero.hp, hero.potions, hero.state, hero.t, hero.stage, _camera.position, hero.facing]
		var dying := foes.duplicate()
		foes.clear()
		begin(fight + 1)
		foes.append_array(dying)
		hero.position = kept[0]
		hero.hp = kept[1]
		hero.potions = kept[2]
		hero.state = kept[3]
		hero.t = kept[4]
		hero.stage = kept[5]
		_camera.position = kept[6]
		hero.facing = kept[7]
		hud.hint("문이 열렸습니다")
		Sound.play("gate")
	else:
		over = true
		hud.hint("")
		ending.play()


# --- 자리 ---

## 걸을 수 있는 자리로 고칩니다. 밖이면 가장 가까운 가장자리로 옮겨, 벽을 따라 미끄러집니다.
func settle(at: Vector2) -> Vector2:
	var best := at
	var least := INF
	for id: String in zones:
		if id == "passage" and not _open:
			continue
		var points: PackedVector2Array = zones[id]
		if Geometry2D.is_point_in_polygon(at, points):
			return at
		for i in points.size():
			var near := Geometry2D.get_closest_point_to_segment(at, points[i], points[(i + 1) % points.size()])
			var d := near.distance_squared_to(at)
			if d < least:
				least = d
				best = near
	return best


func apart(me: Bandit) -> Vector2:
	var out := Vector2.ZERO
	for foe in foes:
		if foe != me and foe.alive():
			var gap := me.position - foe.position
			var d := gap.length()
			if d > 0.1 and d < 90.0:
				out += gap / d * (1.0 - d / 90.0)
	return out


## 서 있는 몸끼리 겹치지 않게 밉니다. 구르는 동안에는 적 사이를 빠져나갑니다.
func _keep_apart() -> void:
	for foe in foes:
		if not foe.alive() or foe.state in ["flung", "lie"]:
			continue
		if hero.state != "roll":
			var gap := foe.position - hero.position
			var need := hero.radius + foe.radius
			if gap.length() < need and gap != Vector2.ZERO:
				foe.position = settle(foe.position + gap.normalized() * (need - gap.length()))


# --- 때리고 맞기 ---

## 보는 쪽에서 조금 벗어난 가까운 적 쪽으로 방향을 맞춰 줍니다.
func assist(from: Vector2, facing: Vector2) -> Vector2:
	var best := facing
	var least := INF
	for foe in foes:
		if not foe.can_be_hit():
			continue
		var to := foe.position - from
		var d := Rules.span(to)
		var off := absf(facing.angle_to(to))
		if d < Rules.HERO.assist and off < deg_to_rad(60.0) and d + off * 60.0 < least:
			least = d + off * 60.0
			best = to.normalized()
	return best


func lunge_room(from: Vector2, facing: Vector2, wish: float) -> float:
	var room := wish
	for foe in foes:
		if foe.can_be_hit() and Rules.in_arc(from, facing, foe.position, foe.radius, wish + 60.0, 50.0):
			room = minf(room, maxf(0.0, from.distance_to(foe.position) - 62.0))
	return room


func hero_strike(rules: Dictionary, stage: int) -> void:
	_effects.trail(hero.position, hero.facing, stage, rules)
	var heavy: bool = rules.get("heavy", false)
	var hits := 0
	for foe: Bandit in foes.duplicate():
		if not foe.can_be_hit() or not Rules.in_arc(hero.position, hero.facing, foe.position, foe.radius, rules.reach, rules.arc):
			continue
		var way := (foe.position - hero.position).normalized()
		if way == Vector2.ZERO:
			way = hero.facing
		foe.take(rules.damage, way, rules.push, heavy)
		_effects.sparks(foe.position + Vector2(0, -70), way, 22 if heavy else 9, 1.5 if heavy else 1.0)
		hits += 1
	if hits > 0:
		_stop = rules.stop
		_shake = maxf(_shake, rules.shake)
		Sound.play("hit_heavy" if heavy else "hit")
	if heavy:
		_effects.dust(hero.position + hero.facing * 70.0, 14)
		_shake = maxf(_shake, 4.0)


func hero_hit(damage: float, way: Vector2) -> void:
	if hero.take(damage, way):
		_stop = 0.06
		_shake = maxf(_shake, 7.0)
		hud.hurt()


## 날아가는 적이 다른 적에 부딪히면 그 적도 넘어집니다. 한 번 날 때 한 사람은 한 번만 부딪힙니다.
func domino(flung: Bandit, bumped: Dictionary) -> void:
	if flung.slide.length() < 240.0:
		return
	for foe: Bandit in foes.duplicate():
		if foe == flung or bumped.has(foe) or not foe.can_be_hit() or foe.state == "flung":
			continue
		if Rules.span(foe.position - flung.position) < foe.radius + flung.radius + 16.0:
			bumped[foe] = true
			foe.take(Rules.DOMINO.damage, flung.slide, Rules.DOMINO.push, true)
			_effects.sparks(foe.position + Vector2(0, -60), flung.slide, 10, 1.0)
			_stop = maxf(_stop, 0.05)
			_shake = maxf(_shake, 6.0)
			Sound.play("hit", -2.0)


func shoot(foe: Bandit, way: Vector2) -> void:
	var arrow := Arrow.new()
	arrow.way = way
	arrow.position = foe.position + way * 30.0
	_sorted.add_child(arrow)
	_arrows.append(arrow)
	Sound.play("bow_shot", -2.0)


func _fly(dt: float) -> void:
	for arrow: Arrow in _arrows.duplicate():
		arrow.position += arrow.way * Rules.ARCHER.arrow_speed * dt
		var gone := settle(arrow.position) != arrow.position
		if Rules.span(arrow.position - hero.position) < hero.radius + 8.0 and hero.safe <= 0.0 and hero.alive():
			hero_hit(Rules.ARCHER.damage, arrow.way)
			gone = true
		if gone:
			_arrows.erase(arrow)
			arrow.queue_free()


## 칼 든 도적은 한 번에 한 명씩만 덤빕니다.
func my_turn(foe: Bandit) -> bool:
	if _turn != null and (not is_instance_valid(_turn) or not _turn.alive() or _turn.state in ["flung", "lie", "dead", "stagger", "rest"]):
		_turn = null
		_turn_wait = Rules.TURN_GAP
	if _turn == null and _turn_wait <= 0.0:
		var least := INF
		for other in foes:
			if other.kind == "sword" and other.alive() and other.state == "idle":
				var d := Rules.span(other.position - hero.position) + (400.0 if other.rested < 1.2 else 0.0)
				if d < least:
					least = d
					_turn = other
	return _turn == foe


func turn_used() -> void:
	_turn_wait = Rules.TURN_GAP


func remove(foe: Bandit) -> void:
	foes.erase(foe)
	foe.queue_free()


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func floor_layer() -> Node2D:
	return _marks


func people_layer() -> Node2D:
	return _sorted


func dust(at: Vector2, count: int) -> void:
	_effects.dust(at, count)


func glow(at: Vector2) -> void:
	_effects.glow(at)


func _on_died() -> void:
	deaths += 1
	_drop = 0.0
	hud.title("쓰러졌습니다", 0.7)
