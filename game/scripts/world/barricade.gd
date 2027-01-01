class_name Barricade
extends RefCounted
## 달아난 졸개들이 굴 입구를 막아 놓은 나무 더미(맵 json 의 barricade. tools/art/cave.py 의 BACK). 되찾은 무기가 길을 여는 첫 자리입니다(기획서 3장의 3번).
## 불 없이 베면 나무 조각이 튀고 흔들리기만 합니다. 대신 벨 때마다 대검이 달아오릅니다(Rules.HEAT 의 값 그대로).
## 불이 붙는 것은 셋입니다: 불타는 대검으로 벰(blade), 불을 풀 때 터지는 불(burst), 바닥에 남은 불이 닿음(floor).
## 닿은 자리에서 양옆으로 번지며 타다가 무너지고, 가운데가 트이며 바깥의 빛이 쏟아져 들어옵니다. 그동안에도 조작은 그대로입니다.
## 맵에 barricade 가 없으면 아무 일도 하지 않습니다.

const SPREAD := 200.0      # 불이 1초에 번지는 거리
const BURN := 2.6          # 불이 붙고 나서 무너지기까지
const SAG := [1.5, 2.1]    # 그 사이에 더미가 덜컥 내려앉는 때
const SIGHT := 400.0       # 더미가 이만큼 가까워지면 두 사람이 알아보고 말을 나눕니다(맵 json 의 sight)
const HINT_AT := 3         # 불 없이 이만큼 베면 동행이 귀띔하고, 그 뒤로도 AGAIN 번마다 되풀이합니다
const AGAIN := 6
const WAIT := 1.4          # 다 달아오른 뒤 이만큼 불을 풀지 않으면 조작을 알려 줍니다(coach.gd 의 release)
const LEAK := 0.30         # 막혀 있는 동안 틈으로 새어 드는 바깥의 빛(무너진 뒤의 몇 배인지)
const SMOULDER := 5.0      # 무너진 뒤 양옆의 숯에 불이 남아 있는 시간
const BACK := 66.0         # 불이 붙으면 두 사람이 열기에 밀려, 더미에서 이만큼 물러섭니다. 불길이 사람을 가리지 않습니다
const SIDE := 14.0         # 트인 자리의 양옆에서 몸이 숯에 닿지 않게 남기는 폭
const MOUTH := 104.0       # 숯 사이로 들어서는 어귀의 너비의 절반. 길의 너비와 같습니다
## 더미에 붙는 불기둥 [x(그림의 반너비를 1 로), 밑변에서의 높이, 반너비, 키]. 뒤에서 타는 것부터 적습니다. 서로 겹쳐 한 덩어리로 타오릅니다.
const FLAMES := [
	[-0.52, 84, 32, 84], [0.06, 98, 36, 96], [0.58, 82, 32, 84],
	[-0.82, 42, 32, 88], [-0.28, 50, 38, 102], [0.32, 48, 38, 98], [0.82, 40, 30, 86],
	[-0.94, 5, 26, 66], [-0.64, 5, 36, 82], [-0.17, 7, 38, 88], [0.24, 5, 36, 84], [0.66, 5, 36, 82], [0.94, 5, 26, 66]]
const WOOD: Array[Color] = [Color("f0d3b4"), Color("d9b091"), Color("d3ada2"), Color("a27d78"), Color("7f5d5c")]      # 튀는 나무 조각의 빛깔. 베인 속살은 밝습니다
const PIECES := 30         # 무너질 때 쪼개지는 조각의 수
const COAL := Color(0.72, 0.42, 0.34)      # 무너지며 날리는 조각은 아직 벌겋습니다
const DAY := preload("res://assets/shaders/daybreak.gdshader")

var world: Fight
## 불이 붙은 까닭(blade, burst, floor). 아직 타지 않았으면 "".
var cause := ""
## 무너져 길이 트였는지.
var open := false
## 불 없이 벤 횟수.
var blows := 0

var _rules := {}
var _at := Vector2.ZERO           # 밑변의 가운데
var _box := Rect2()               # 막는 자리
var _cells: Array[Vector2i] = []  # 막는 자리와 그 너머에서 본디 걸을 수 있던 칸. 너머도 닫아 두어, 바닥의 불이 더미를 건너뛰지 않습니다
var _pile: Prop
var _ashes: Prop
var _half := 0.0                  # 그림의 너비의 절반
var _wood := ShaderMaterial.new()
var _fires: Array[Dictionary] = []      # flame 불기둥, x 가운데에서 잰 자리, high 밑변에서의 높이, stays 무너진 뒤에도 남는지
var _glow: PointLight2D           # 타는 불의 빛
var _day: PointLight2D            # 바깥에서 드는 빛
var _rays: Flame                  # 무너진 뒤 비껴드는 빛줄기
var _known := false               # 더미를 알아보았는지
var _talk := 0.0                  # 알아보고 나누는 말이 끝나기까지 남은 시간
var _t := 0.0                     # 불이 붙은 뒤 지난 시간
var _from := 0.0                  # 불이 붙은 자리(가운데에서 잰 x)
var _full := 0.0                  # 다 달아오른 채 지난 시간
var _jolt := 0.0                  # 베이거나 내려앉아 흔들리는 정도
var _sags := 0
var _spark := 0.0


## 싸움(맵)을 처음부터 할 때마다 부릅니다. 더미를 멀쩡한 모습으로 되돌립니다.
func reset(world_: Fight, rules: Dictionary) -> void:
	world = world_
	_rules = rules
	if _rules.is_empty():
		return
	if _pile == null:
		_build()
	if open:      # 무너지며 바뀐 곡을 되돌립니다
		world.play_map_music()
	cause = ""
	open = false
	blows = 0
	_known = false
	_talk = 0.0
	_full = 0.0
	_jolt = 0.0
	_sags = 0
	_pile.visible = true
	_pile.scale = Vector2.ONE
	_ashes.visible = false
	_wood.set_shader_parameter("front", 0.0)
	for fire in _fires:
		fire.flame.power = 0.0
	_glow.enabled = false
	_day.energy = _rules.light[3] * LEAK
	_rays.power = 0.0
	_shut(func(_off: Vector2) -> bool: return true)
	world.hero.facing = Vector2.DOWN      # 북쪽 길로 들어와 입구 쪽을 봅니다


func _build() -> void:
	_at = Fight._point(_rules.at)
	_box = Rect2(_at.x - _rules.wide * 0.5, _at.y - _rules.deep, _rules.wide, _rules.deep)
	var one := world.map_size / Vector2(world._walk.get_size())
	for y in range(int(_box.position.y / one.y), world._walk.get_size().y):
		for x in range(int(_box.position.x / one.x), int(_box.end.x / one.x) + 1):
			if world._walk.get_bit(x, y):
				_cells.append(Vector2i(x, y))
	_pile = _prop(_rules.whole)
	_ashes = _prop(_rules.burnt)
	_half = _pile.picture().get_width() * 0.5
	_pile.radius = _half      # 무너질 때 조각이 이 너비로 고르게 흩어집니다
	Shards.pieces(_rules.whole, _pile.picture(), PIECES)
	_wood.shader = preload("res://assets/shaders/burn.gdshader")
	_wood.set_shader_parameter("noise", Flame.noise())
	_pile.wear(_wood)
	for row: Array in FLAMES:
		var x: float = row[0] * _half
		var spot := Node2D.new()      # 불꽃은 더미보다 앞에서 탑니다
		spot.position = _at + Vector2(x, 1.0)
		var flame := Flame.column(Vector2(0, -row[1]), row[2], row[3])
		spot.add_child(flame)
		world.people_layer().add_child(spot)
		_fires.append({"flame": flame, "x": x, "high": row[1], "stays": row[1] < 10 and absf(x) > _rules.gap * 0.5 + 12.0})
	_glow = Flame.light(1000.0, 0.0, Color("ff8a3a"))
	_glow.position = _at + Vector2(0, -60)
	world.add_child(_glow)
	_day = Flame.light(_rules.light[2], 0.0, Color(_rules.light[4]))
	_day.position = Vector2(_rules.light[0], _rules.light[1])
	world.add_child(_day)
	_rays = Flame.sheet(DAY, Vector2(560, 380), Vector2(-280, -380))
	_rays.position = Vector2(_at.x, world.map_size.y)
	_rays._put("tone", Color(_rules.light[4]))
	world.add_child(_rays)


func _prop(kind: String) -> Prop:
	var prop := Prop.new()
	prop.setup(kind, _at + Vector2(0, -4), false)      # 그림의 발은 밑변에서 4px 위입니다(cave_props.py)
	world.people_layer().add_child(prop)
	return prop


## 막는 자리의 칸마다, 밑변의 가운데에서 잰 자리를 blocks 에 물어 막거나 엽니다.
func _shut(blocks: Callable) -> void:
	var one := world.map_size / Vector2(world._walk.get_size())
	for cell in _cells:
		world._walk.set_bitv(cell, not blocks.call((Vector2(cell) + Vector2(0.5, 0.5)) * one - _at))
	world.regrid(Rect2(_box.position, Vector2(_box.size.x, (_cells[-1].y + 1) * one.y - _box.position.y)).grow(one.x))      # _cells 는 위에서부터 적혀 있습니다
	world.refit()


## 타고 남은 숯은 양옆만 막습니다. 어귀에서 트인 가운데로 좁아지는 모양이라, 벽 곁으로 다가가도 걸리지 않고 미끄러져 들어갑니다.
func _coal_blocks(off: Vector2) -> bool:
	return off.y < 0.0 and absf(off.x) > lerpf(MOUTH, _rules.gap * 0.5 - SIDE, 1.0 + off.y / _rules.deep)


## 휘두른 대검이 닿았으면 나무 조각이 튑니다. 불타는 대검이면 불이 붙고, 아니면 대검이 달아오릅니다. 때리는 순간마다 부릅니다(Fight.hero_strike).
func struck(blow: Dictionary, burning: bool) -> void:
	var hero := world.hero
	if _rules.is_empty() or open or not Rules.in_arc(hero.position, hero.facing, _near(hero.position), 1.0, blow.reach, blow.arc):
		return
	var heavy: bool = blow.get("heavy", false)
	var spot := Vector2(clampf(hero.position.x + hero.facing.x * 60.0, _box.position.x + 30.0, _box.end.x - 30.0), _box.position.y - 6.0)
	_jolt = 1.0
	world.freeze(0.08 if heavy else 0.06)
	world.shake(10.0 if heavy else 6.0)
	world._effects.splinters(spot + Vector2(0, -44), 34 if heavy else 20, 1.15 if heavy else 0.9, -hero.facing, WOOD)
	world.dust(spot + Vector2(0, -20), 6)
	Sound.play("crate_smash", -3.0 if heavy else -7.0)
	if cause != "":
		world._flying_embers(spot, Vector2.UP, 16)
	elif burning:
		_catch(spot.x, "blade")
	else:
		blows += 1
		hero.warm(Rules.HEAT.heavy if heavy else Rules.HEAT.hit)
		if blows % AGAIN == HINT_AT and world.guest:
			world.speech.say(world.guest, _rules.hint, _talk + 0.2, 3.4)


## 불을 풀 때 터진 불(Fight.hero_release). 둘레의 적이 데는 거리와 같습니다.
func scorched() -> void:
	var near := _near(world.hero.position)
	if not _rules.is_empty() and cause == "" and Rules.span(near - world.hero.position) < Rules.HEAT.reach:
		_catch(near.x, "burst")


## 막혀 있는 동안에는 내려찍은 칼끝이 더미를 뚫고 나가지 않고 앞줄에 박힙니다(Fight.hero_strike).
func stop(at: Vector2) -> Vector2:
	if _rules.is_empty() or open or absf(at.x - _at.x) > _half or world.hero.position.y > _box.position.y:
		return at
	return at.min(Vector2(INF, _box.position.y))


## 다 달아올랐는데 더미 앞에서 불을 풀지 않고 있는지. 안내 창이 봅니다.
func wants_fire() -> bool:
	return _full > WAIT


func step(dt: float) -> void:
	if _rules.is_empty():
		return
	_jolt = move_toward(_jolt, 0.0, dt * 4.0)
	_pile.position.x = _at.x + roundf(sin(world.clock * 70.0) * 2.0 * _jolt) * 2.0
	_talk = maxf(0.0, _talk - dt)
	if cause == "":
		if not _known and world.guest and world.hero.position.distance_to(_at) < SIGHT:
			_notice()
		var close := Rules.span(_near(world.hero.position) - world.hero.position) < Rules.HEAT.reach
		_full = _full + dt if close and world.hero.can_release() else 0.0
		var fire := world.flames.touching(_box)
		if fire != Vector2.INF:
			_catch(fire.x, "floor")
		return
	_t += dt
	_wood.set_shader_parameter("front", 30.0 + _t * SPREAD)
	_wood.set_shader_parameter("heat", _t / BURN)
	_wood.set_shader_parameter("clock", world.clock)
	_blaze()
	if open:
		var pour := 1.0 + 0.8 * exp(-(_t - BURN) * 2.2)      # 확 쏟아졌다가 가라앉습니다
		_day.energy = _rules.light[3] * pour
		_rays.power = 0.34 * pour
	elif _t >= BURN:
		_fall()
	elif _sags < SAG.size() and _t >= SAG[_sags]:
		_sags += 1
		_jolt = 1.0
		_pile.scale.y = 1.0 - 0.07 * _sags
		world.shake(5.0 + 2.0 * _sags)
		world.dust(_at + Vector2(randf_range(-80, 80), -20), 10)
		Sound.play("crate_smash", -9.0)
	_spark -= dt
	while _spark < 0.0:      # 불티는 타고 있는 불기둥에서 날립니다
		_spark += 0.012
		var fire: Dictionary = _fires.pick_random()
		if randf() < fire.flame.power:
			world.ember(_at + Vector2(fire.x + randf_range(-22, 22), fire.flame.position.y - randf_range(10.0, 60.0)))


## 더미를 처음 알아보고 나누는 말. 걸음을 멈추지 않고 말풍선으로 흐릅니다.
func _notice() -> void:
	_known = true
	for line: Array in _rules.get("sight", []):
		var stay := Speech.reading(line[1])
		world.speech.say(world.hero if line[0] == "hero" else world.guest, line[1], _talk + 0.2, stay)
		_talk += stay + 0.2


## at 에서 가장 가까운, 막는 자리의 가장자리.
func _near(at: Vector2) -> Vector2:
	return at.clamp(_box.position, _box.end)


func _catch(x: float, why: String) -> void:
	cause = why
	_full = 0.0
	_t = 0.0
	_from = clampf(x - _at.x, -_half + 24.0, _half - 24.0)
	_wood.set_shader_parameter("from", Vector2(_from + _half, 60.0))
	_glow.enabled = true
	var hero := world.hero
	var room := BACK - (_box.position.y - hero.position.y)
	if room > 0.0 and hero.position.y <= _box.position.y:
		hero.shove(Vector2.UP, room)
		if world.guest:
			var side := 92.0 if world.guest.position.x > hero.position.x else -92.0
			var aside := world.settle(Vector2(hero.position.x + side, _box.position.y - BACK - 40.0))
			if world.open_line(world.guest.position, aside):
				world.guest.go(aside, Vector2.DOWN)
	world.shake(6.0)
	Sound.play("fire_rush", -2.0)
	Sound.loop("fire_loop", -1.0)


## 이미 다 타서 트여 있던 모습으로 둡니다(이어하기).
func burn_down() -> void:
	cause = "floor"
	open = true
	_t = BURN + SMOULDER      # 남은 불도 사그라진 뒤입니다
	_pile.visible = false
	_ashes.visible = true
	_shut(_coal_blocks)
	world.play_tune(_rules.get("music", []), 1.0)


## 불기둥과 그 빛. 붙은 자리에서 가까운 것부터 차례로 솟고, 무너지면 양옆의 낮은 것만 남아 사그라집니다.
func _blaze() -> void:
	var lit := 0.0
	for fire in _fires:
		var age: float = _t - absf(fire.x - _from) / SPREAD
		var power := minf(maxf(age, 0.0) / 0.14, 1.0) * (0.8 + 0.5 * smoothstep(0.0, BURN, _t) + 0.6 * exp(-maxf(age, 0.0) * 5.0))
		if open:
			var since := _t - BURN
			power *= lerpf(0.42, 1.0, exp(-since * 4.0)) * clampf((SMOULDER - since) / 1.5, 0.0, 1.0) if fire.stays else maxf(0.0, 1.0 - since * 3.5)
		fire.flame.power = power
		fire.flame.position.y = -fire.high * _pile.scale.y      # 더미가 내려앉으면 함께 내려앉습니다
		lit += power / FLAMES.size()
	_glow.energy = 1.5 * minf(lit, 1.2) * (1.0 + 0.07 * sin(world.clock * 13.0) + 0.05 * sin(world.clock * 31.0))
	_glow.enabled = lit > 0.0


## 다 탄 더미가 무너지며 가운데가 트입니다.
func _fall() -> void:
	open = true
	_pile.visible = false
	_ashes.visible = true
	_shut(_coal_blocks)
	world._effects.shatter(_pile, Vector2.ZERO, world, COAL)
	for i in 5:
		world.dust(_at + Vector2((i - 2) * 54.0, -randf_range(10.0, 60.0)), 9)
	for i in 70:
		world.ember(_at + Vector2(randf_range(-_half, _half), -randf_range(10.0, 120.0)), Vector2(randf_range(-240, 240), -randf_range(40.0, 420.0)))
	world.freeze(0.10)
	world.shake(17.0)
	Sound.stop_loop(SMOULDER)
	Sound.play("crate_smash", 0.0)
	world.play_tune(_rules.get("music", []), 3.0)
	Sound.play("chief_land", -3.0)
	Sound.play("fire_burst", -3.0)
