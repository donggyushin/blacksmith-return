class_name Thaw
extends Barricade
## 다리에 몰렸던 군대가 통째로 얼어붙어 길을 막은 얼음덩이(맵 json 의 barricade 에 "ice": true. tools/art/frost_field.py 의 ICE).
## 동굴 입구의 나무 더미(Barricade)와 같은 놀이이고, "불이 얼음을 녹인다"를 밤의 싸움보다 먼저 가르칩니다: 베면 얼음 조각만 튀고 대검이 달아오르며, 불(W)을 풀거나 불타는 대검으로 베면 녹습니다.
## 나무 더미와 다른 것은 둘입니다. 주인공이 남쪽에서 올라오다 부딪히고(더미는 북쪽에서), 타지 않고 녹습니다:
## 닿은 자리부터 김을 뿜으며 흘러내리다가, 쩍 쩍 갈라지고, 무너져 얕은 물이 됩니다. 얼음 속에 있던 갑옷들은 물 위에 흩어져 남습니다.
## 칸은 at, wide, deep, whole, burnt(녹은 뒤 바닥에 남는 그림), sight, hint 이고 뜻은 나무 더미와 같습니다.

const SPREAD_ICE := 300.0      # 녹는 자리가 1초에 옆으로 번지는 거리
const MELT := 3.1              # 불이 닿고 나서 무너지기까지
const CRACKS := [1.0, 2.0]     # 그 사이에 쩍 갈라지는 때
const ICE: Array[Color] = [Color("ffffff"), Color("d6f2fb"), Color("a9dcee"), Color("7fbfd8"), Color("5c9dbd")]
const WATER := [Color("bfe6f2"), Color("6fb1cc"), Color("ffffff")]
const VENTS := [[-0.82, 30, 1.0], [-0.55, 92, 1.5], [-0.26, 150, 1.8], [0.04, 176, 2.0], [0.33, 140, 1.8], [0.60, 88, 1.5], [0.84, 26, 1.0]]      # 김이 오르는 자리 [x(반너비를 1 로), 밑변에서의 높이, 크기]
const COOL := 7.0              # 무너진 뒤 김이 남아 오르는 시간
const DECK := 308.0            # 다리의 두 난간 사이. 녹은 물은 이 안에만 고입니다

var _ice := ShaderMaterial.new()
var _pool := Sprite2D.new()    # 녹아 흩어진 자리. 바닥에 그려서 사람이 밟고 지나갑니다
var _steam := Smoke.new()
var _drip := 0.0
var _hint := -1.0              # 귀띔이 나오기까지 남은 시간. 음수면 없습니다. 그 전에 불을 풀면 하지 않습니다


func reset(world_: Fight, rules: Dictionary) -> void:
	world = world_
	_rules = rules
	if _pile == null:
		_build()
	cause = ""
	open = false
	blows = 0
	_known = false
	_talk = 0.0
	_full = 0.0
	_jolt = 0.0
	_sags = 0
	_hint = -1.0
	_pile.visible = true
	_pile.modulate.a = 1.0
	_pool.visible = false
	_ice.set_shader_parameter("front", 0.0)
	_glow.enabled = false
	for k in VENTS.size():
		_steam.power(str(k), 0.0, true)
	_shut(func(_off: Vector2) -> bool: return true)


func _build() -> void:
	_at = Fight._point(_rules.at)
	_box = Rect2(_at.x - _rules.wide * 0.5, _at.y - _rules.deep, _rules.wide, _rules.deep)
	var one := world.map_size / Vector2(world._walk.get_size())
	for y in range(int(_box.position.y / one.y), int(_box.end.y / one.y) + 1):
		for x in range(int(_box.position.x / one.x), int(_box.end.x / one.x) + 1):
			if world._walk.get_bit(x, y):
				_cells.append(Vector2i(x, y))
	_pile = _prop(_rules.whole)
	_half = _pile.picture().get_width() * 0.5
	_ice.shader = preload("res://assets/shaders/thaw.gdshader")
	_ice.set_shader_parameter("noise", Flame.noise())
	_pile.wear(_ice)
	_pool.texture = load("res://assets/props/%s.png" % _rules.burnt)
	_pool.region_enabled = true
	_pool.region_rect = Rect2((_pool.texture.get_width() - DECK) * 0.5, 0, DECK, _pool.texture.get_height())
	_pool.position = _at + Vector2(0, -_rules.deep * 0.5)
	world._ground.add_child(_pool)
	_glow = world.glows.lamp(1100.0, 0.0, Color("ff9a4a"))
	_glow.position = _at + Vector2(0, -50)
	world.add_child(_glow)
	world.add_child(_steam)
	_steam.setup(range(VENTS.size()).map(func(k: int) -> Array: return [_at.x + VENTS[k][0] * _half, _at.y - VENTS[k][1], VENTS[k][2], str(k), "f4f9ff"]))


func struck(blow: Dictionary, burning: bool) -> void:
	var hero := world.hero
	if open or not Rules.in_arc(hero.position, hero.facing, _near(hero.position), 1.0, blow.reach, blow.arc):
		return
	var heavy: bool = blow.get("heavy", false)
	var spot := Vector2(clampf(hero.position.x + hero.facing.x * 60.0, _box.position.x + 30.0, _box.end.x - 30.0), _box.end.y + 2.0)
	_jolt = 1.0
	world.freeze(0.08 if heavy else 0.06)
	world.shake(10.0 if heavy else 6.0)
	world._effects.splinters(spot + Vector2(0, -52), 34 if heavy else 20, 1.1 if heavy else 0.85, -hero.facing, ICE)
	Sound.play("stone_crack", -5.0 if heavy else -9.0)
	if cause != "":
		world._flying_embers(spot, Vector2.UP, 10)
	elif burning:
		_catch(spot.x, "blade")
	else:
		blows += 1
		hero.warm(Rules.HEAT.heavy if heavy else Rules.HEAT.hit)
		if blows % AGAIN == HINT_AT:
			_hint = _talk + 0.2


func stop(at: Vector2) -> Vector2:
	if open or absf(at.x - _at.x) > _half or world.hero.position.y < _box.end.y:
		return at
	return at.max(Vector2(-INF, _box.end.y))


## 곁에서 말을 거는 동행. 넷이 함께 걷는 맵에서는 리드입니다.
func _reed() -> Node2D:
	return world.party.mate_of("reed") if world.party.on() else world.guest


func _notice() -> void:
	_known = true
	for line: Array in _rules.get("sight", []):
		var stay := Speech.reading(line[1])
		world.speech.say(world.hero if line[0] == "hero" else _reed(), line[1], _talk + 0.2, stay)
		_talk += stay + 0.2


func step(dt: float) -> void:
	_steam.step(dt, world.shown())
	_jolt = move_toward(_jolt, 0.0, dt * 4.0)
	_pile.position.x = _at.x + roundf(sin(world.clock * 70.0) * 2.0 * _jolt) * 2.0
	_talk = maxf(0.0, _talk - dt)
	if cause == "":
		if not _known and world.hero.position.distance_to(_at) < SIGHT and _reed():
			_notice()
		if _hint >= 0.0:
			_hint -= dt
			if _hint < 0.0 and _reed():
				world.speech.say(_reed(), _rules.hint, 0.0, 3.4)
		var close := Rules.span(_near(world.hero.position) - world.hero.position) < Rules.HEAT.reach
		_full = _full + dt if close and world.hero.can_release() else 0.0
		var fire := world.flames.touching(_box)
		if fire != Vector2.INF:
			_catch(fire.x, "floor")
		return
	if _t > MELT + COOL:
		return
	_t += dt
	_ice.set_shader_parameter("front", 40.0 + _t * SPREAD_ICE)
	_ice.set_shader_parameter("gone", ease(minf(_t / MELT, 1.0), 1.5) * 0.74)
	_ice.set_shader_parameter("clock", world.clock)
	_glow.energy = 0.50 * smoothstep(0.0, 0.25, _t) * (1.0 - smoothstep(MELT * 0.7, MELT + 1.4, _t)) * (1.0 + 0.10 * sin(world.clock * 13.0))
	_glow.enabled = _glow.energy > 0.0
	for k in VENTS.size():
		var from: float = absf(VENTS[k][0] * _half - _from) / SPREAD_ICE
		if _t - dt < from and _t >= from:
			_steam.power(str(k), 1.0)
		var last: float = MELT + COOL * (0.25 + 0.09 * ((k * 3) % VENTS.size()))
		if _t - dt < last and _t >= last:
			_steam.power(str(k), 0.0)
	if open:
		_pile.modulate.a = maxf(0.0, _pile.modulate.a - dt * 6.0)
		_pool.modulate.a = minf(1.0, _pool.modulate.a + dt * 6.0)
		return
	_drip -= dt
	while _drip < 0.0:      # 흘러내리는 물방울
		_drip += 0.03
		var x := clampf(_from + randf_range(-1.0, 1.0) * _t * SPREAD_ICE, -_half + 40.0, _half - 40.0)
		world._effects.splash(_at + Vector2(x, -randf_range(20.0, 150.0) * (1.0 - 0.6 * _t / MELT)), Vector2.DOWN, 2, 0.42, WATER)
	if _t >= MELT:
		_fall()
	elif _sags < CRACKS.size() and _t >= CRACKS[_sags]:
		_sags += 1
		_jolt = 1.0
		world.shake(5.0 + 2.0 * _sags)
		world._effects.splinters(_at + Vector2(randf_range(-120, 120), -90.0), 26, 0.9, Vector2.ZERO, ICE)
		Sound.play("stone_crack", -3.0)
		Sound.play("quench", -8.0)


func _catch(x: float, why: String) -> void:
	cause = why
	_full = 0.0
	_t = 0.0
	_drip = 0.0
	_from = clampf(x - _at.x, -_half + 60.0, _half - 60.0)
	_ice.set_shader_parameter("from", Vector2(_from + _half, _pile.foot().y - 40.0))
	var hero := world.hero
	var room := BACK - (hero.position.y - _box.end.y)
	if room > 0.0 and hero.position.y >= _box.end.y:
		hero.shove(Vector2.DOWN, room)
	world.shake(6.0)
	Sound.play("fire_rush", -4.0)
	Sound.play("quench", -1.0)


## 이미 다 녹아 트여 있던 모습으로 둡니다(이어하기).
func burn_down() -> void:
	cause = "floor"
	open = true
	_t = MELT + COOL + 1.0
	_pile.visible = false
	_pool.visible = true
	_pool.modulate.a = 1.0
	_shut(func(_off: Vector2) -> bool: return false)


func _fall() -> void:
	open = true
	_pool.visible = true
	_pool.modulate.a = 0.0
	_shut(func(_off: Vector2) -> bool: return false)
	for i in 5:
		var spot := _at + Vector2((i - 2) * 92.0, -randf_range(10.0, 50.0))
		world._effects.splinters(spot, 16, 0.9, Vector2.ZERO, ICE)
		world._effects.splash(spot, Vector2.UP, 14, 0.8, WATER)
	world.freeze(0.10)
	world.shake(15.0)
	Sound.play("stone_crack", 0.0)
	Sound.play("pebbles", -2.0)
	Sound.play("quench", -4.0)
