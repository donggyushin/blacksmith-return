class_name Forge
extends Node
## 대장간의 화덕과 모루. 화덕의 불과 그 빛, 모루에 올린 달군 쇠, 망치가 닿을 때 튀는 불티입니다. 밤의 대장간과 셋째 날 아침이 함께 씁니다(벽걸이는 hooks.gd).
## 자리는 맵 json 의 forge 이고, 불은 대장간의 그림에, 쇠와 불티는 모루의 그림에 매달려 앞뒤가 어긋나지 않습니다.
##
##   var forge := Forge.new(); add_child(forge); forge.setup(world)
##   forge.burn(1.0, 2.0)     화덕의 불. 0 꺼짐, 1 보통, 1.6 풀무질한 불. sec 초에 걸쳐 바뀝니다
##   forge.lay(true)          모루에 달군 쇠를 올리거나 치웁니다
##   forge.strike()           망치가 닿은 순간의 불티와 번쩍임. 세게 치면 1 보다 크게. 소리는 부르는 쪽에서 냅니다

const FIRES := [[-30, 13.0, 34.0], [26, 14.0, 38.0], [-3, 19.0, 56.0]]      # 불꽃마다 [가운데에서 옆으로, 반 너비, 높이]
const LAMP := 1150.0           # 화덕의 빛이 퍼지는 너비
const IRON := Rect2(-24, -87, 34, 5)      # 모루의 발에서 잰, 달군 쇠의 자리
const HOT := Color("ffdf8f")
const SPARKS := 20

var _fires: Array[Flame] = []
var _lamp: PointLight2D
var _flash: PointLight2D       # 망치가 닿을 때 번쩍이는 빛
var _iron := Node2D.new()
var _sparks: Array[CPUParticles2D] = []
var _heat := 0.0
var _turn: Tween
var _next := 0


func setup(world: Fight) -> void:
	var data: Dictionary = world._data.forge
	var house := _prop(world, data.smithy, "smithy")
	for row: Array in FIRES:
		var fire := Flame.column(Fight._point(data.hearth) - house.position + Vector2(row[0], 4), row[1], row[2])
		house.hang(fire)
		_fires.append(fire)
	_lamp = world.glows.lamp(LAMP, 0.0, Color("ff9440"))
	_lamp.position = Fight._point(data.mouth) + Vector2(0, 36)
	world.people_layer().add_child(_lamp)
	var block := _prop(world, data.anvil, "anvil")
	_iron.draw.connect(_paint_iron)
	block.hang(_iron)
	for i in 2:      # 앞의 불티가 다 사라지기 전에 또 쳐도 끊기지 않게 둘을 번갈아 씁니다
		var few := _make_sparks()
		_iron.add_child(few)
		_sparks.append(few)
	_flash = world.glows.lamp(520.0, 0.0, Color("ffb35c"))
	_flash.position = block.position + Vector2(0, -20)
	world.people_layer().add_child(_flash)
	burn(0.0)
	lay(false)


static func _prop(world: Fight, at: Array, kind: String) -> Prop:
	for prop in world.props:
		if prop.kind.begins_with(kind) and prop.position == Fight._point(at):
			return prop
	assert(false, "%s 의 자리에 물건이 없습니다" % kind)
	return null


func burn(much: float, sec := 0.0) -> void:
	if _turn:
		_turn.kill()
	if sec <= 0.0:
		_glow(much)
		return
	_turn = create_tween()
	_turn.tween_method(_glow, _heat, much, sec).set_trans(Tween.TRANS_SINE)


## 지금 화덕의 불.
func heat() -> float:
	return _heat


func _glow(much: float) -> void:
	_heat = much
	for fire in _fires:
		fire.power = minf(much, 1.0)
		fire.scale.y = fire.get_meta("tall", fire.scale.y) * (1.0 + 0.45 * maxf(much - 1.0, 0.0))
		fire.set_meta("tall", fire.get_meta("tall", fire.scale.y))
		fire.visible = much > 0.0
	_lamp.enabled = much > 0.0


func lay(on: bool) -> void:
	_iron.visible = on


func strike(much := 1.0) -> void:
	if not _iron.visible:
		return
	var few := _sparks[_next]
	_next = (_next + 1) % _sparks.size()
	few.amount = int(SPARKS * much)
	few.initial_velocity_max = 300.0 * sqrt(much)
	few.restart()
	_flash.energy = 0.9 * much


func _process(dt: float) -> void:
	_flash.energy = maxf(0.0, _flash.energy - dt * 4.5)
	_flash.enabled = _flash.energy > 0.0
	if _lamp.enabled:
		var t := Time.get_ticks_msec() * 0.001
		_lamp.energy = 0.5 * _heat * (1.0 + 0.055 * sin(t * 5.3) + 0.03 * sin(t * 13.0))


## 모루 위의 달군 쇠. 가운데가 가장 밝습니다.
func _paint_iron() -> void:
	_iron.draw_rect(IRON.grow(1), Color("7a2a10"))
	_iron.draw_rect(IRON, Color("ff7a22"))
	_iron.draw_rect(Rect2(IRON.position + Vector2(6, 0), Vector2(IRON.size.x - 12, 3)), HOT)


func _make_sparks() -> CPUParticles2D:
	var out := CPUParticles2D.new()
	out.position = IRON.get_center()
	out.emitting = false
	out.one_shot = true
	out.explosiveness = 1.0
	out.amount = SPARKS
	out.lifetime = 0.55
	out.direction = Vector2(-0.35, -1)
	out.spread = 72.0
	out.initial_velocity_min = 90.0
	out.initial_velocity_max = 300.0
	out.gravity = Vector2(0, 700)
	out.scale_amount_min = 2.0
	out.scale_amount_max = 4.0
	out.color = Color("ffcf70")
	out.material = CanvasItemMaterial.new()
	out.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return out
