class_name Campsite
extends Node2D
## 길에서 하룻밤 묵는 야영지의 모닥불과 천막과 짐. 저녁마다 되풀이해 쓰도록 자리만 표에서 받습니다(맵 json 의 town 의 camp).
##   fire [x, y] 불의 자리. 둘레의 그을린 돌은 땅의 그림에 그려 두고, 낮에도 밟고 지나가지 못합니다
##   folds true  그을린 돌까지 물건으로 놓는 자리. 물건이 놓여 있는 동안에만 밟고 지나가지 못합니다. 적지 않아도 됩니다
##   gear {무리: [[물건, x, y, 뒤집기], ...], ...} 한꺼번에 놓고 거두는 물건들(assets/props 의 이름)
##
## 놓고 거두는 것은 이야기의 일 {"camp": {"gear": [무리, ...], "fire": [크기, 초], "smoke": true}} 이고 town.gd 가 turn 을 부릅니다.
## 불빛은 하늘이 어두울수록 둘레를 밝게 비춥니다. 나루터의 밤(camp.gd)은 가마솥과 퍼즐에 얽혀 있어 따로 둡니다.

const SOUND := -12.0         # 다 타오른 모닥불의 소리
const WARM := 1.05           # 밤에 둘레를 비추는 세기
const HALO := 0.30           # 밤의 불 둘레에 번지는 빛의 진하기
const CLEAR := 380.0         # 다 타오른 불이 걷는 안개의 둘레(바닥의 px. mist.gd)

## 불의 크기. 0 꺼짐, 0.4 냄비 밑의 작은 불, 1 모닥불.
var size := 0.0

var _world: Fight
var _gear := {}
var _out := {}               # 지금 놓여 있는 무리 → [Prop, ...]
var _fire: Flame
var _whole: Vector2          # 크기가 1 일 때의 불의 배율
var _lamp: PointLight2D
var _halo := Sprite2D.new()
var _smoke := Node2D.new()   # 꺼진 불에서 오르는 가는 연기
var _growing: Tween
var _crackles := false       # 타는 소리가 흐르는지
var _folds := false
var _blocks := false         # 지금 이 자리를 막고 있는지
var _t := 0.0


func setup(world: Fight, rules: Dictionary) -> void:
	_world = world
	_gear = rules.gear
	position = Fight._point(rules.fire)
	_folds = rules.get("folds", false)
	_block(not _folds)
	_fire = Flame.column(Vector2(0, 6), 66.0, 74.0)
	_whole = _fire.scale
	add_child(_fire)
	_lamp = Flame.light(1200.0, 0.0, Color(1.0, 0.60, 0.30))
	_lamp.position = Vector2(0, -14)
	_fire.lamp = _lamp
	add_child(_lamp)
	_halo.texture = _lamp.texture
	_halo.scale = Vector2(3.0, 2.3)
	_halo.position = Vector2(0, -26)
	_halo.material = CanvasItemMaterial.new()
	_halo.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add_child(_halo)
	_smoke.visible = false
	_smoke.draw.connect(_paint_smoke)
	add_child(_smoke)
	_set_size(0.0)


func _exit_tree() -> void:
	Sound.stop_loop(0.6, "fire")


## 표에 적은 대로 놓습니다. gear 에 적지 않은 무리는 거두고, fire 를 적지 않으면 불은 그대로입니다.
func turn(what: Dictionary) -> void:
	_smoke.visible = what.get("smoke", false)
	if what.has("fire"):
		burn(what.fire[0], what.fire[1])
	if not what.has("gear"):
		return
	for group: String in _out.keys():
		if what.gear.has(group):
			continue
		for prop: Prop in _out[group]:
			_world.props.erase(prop)
			prop.queue_free()
		_out.erase(group)
	for group: String in what.gear:
		if not _out.has(group):
			_out[group] = _gear[group].map(_lay)
	if _folds:
		_block(not _out.is_empty())
	_world._patched = false      # 물건이 바뀌었으니, 몸이 부딪히는 자리와 길 찾기의 칸을 다시 살핍니다
	_world.refit()


## 불의 자리를 밟고 지나가지 못하게 막거나, 도로 틉니다.
func _block(on: bool) -> void:
	if on == _blocks:
		return
	_blocks = on
	if on:
		_world._stands.append(position)
	else:
		_world._stands.erase(position)
	_world.regrid(Rect2(position, Vector2.ZERO).grow(70.0))      # 길을 찾는 칸이 아직 없으면 아무 일도 하지 않습니다


func _lay(row: Array) -> Prop:
	var prop := Prop.new()
	prop.setup(row[0], Vector2(row[1], row[2]), row.size() > 3 and row[3])
	_world.people_layer().add_child(prop)
	_world.props.append(prop)
	return prop


## 지금 놓여 있는 무리들.
func gear() -> Array:
	return _out.keys()


## 놓여 있는 물건 하나(들썩이는 천막처럼 따로 움직일 것).
func prop(kind: String) -> Prop:
	for group: Array in _out.values():
		for one: Prop in group:
			if one.kind == kind:
				return one
	return null


## 불을 sec 초에 걸쳐 그 크기로 키우거나 줄입니다.
func burn(to: float, sec := 0.0) -> void:
	if _growing:
		_growing.kill()
	if to > 0.0 and not _crackles:
		Sound.loop("fire_loop", _loud(size), "fire")
	elif to <= 0.0:
		Sound.stop_loop(maxf(sec, 0.6), "fire")
	_crackles = to > 0.0
	if sec <= 0.0:
		_set_size(to)
		return
	_growing = create_tween()
	_growing.tween_method(_set_size, size, to, sec).set_trans(Tween.TRANS_SINE)


## 장작이 불에 떨어졌습니다. 불티가 일고 불이 확 올랐다가 가라앉습니다.
func feed() -> void:
	var was := size
	Sound.play("fire_burst", -17.0, 0.04)
	for i in 30:
		_world.ember(position + Vector2(randf_range(-22, 22), randf_range(-34, -8)), Vector2(randf_range(-80, 80), randf_range(-230, -40)))
	if _growing:
		_growing.kill()
	_growing = create_tween()
	_growing.tween_method(_set_size, was, 1.45, 0.16)
	_growing.tween_method(_set_size, 1.45, was, 1.5).set_trans(Tween.TRANS_SINE)


func _set_size(to: float) -> void:
	size = to
	_fire.power = minf(size * 1.4, 1.0)
	_fire.scale = Vector2(_whole.x * lerpf(0.42, 1.0, size), _whole.y * lerpf(0.5, 1.0, size))
	Sound.level("fire", _loud(size))
	if _world.mist:
		_world.mist.lamp(self, CLEAR * minf(size, 1.0))


static func _loud(size_: float) -> float:
	return SOUND + 8.0 * (minf(size_, 1.5) - 1.0)


func _process(dt: float) -> void:
	_t += dt
	var dark := minf(_world.breeze.night * 1.4, 1.0)
	_fire.lamp_power = WARM * dark * minf(size * 1.4, 1.0 + 0.5 * maxf(size - 1.0, 0.0))
	_lamp.visible = _fire.lamp_power > 0.0
	_halo.modulate = Color(1.0, 0.50, 0.18, HALO * _fire.lamp_power * (0.93 + 0.07 * sin(_t * 7.3) * sin(_t * 3.1)))
	if randf() < dt * 2.4 * size:
		_world.ember(position + Vector2(randf_range(-16, 16), -30.0))
	if _smoke.visible:
		_smoke.queue_redraw()


func _paint_smoke() -> void:
	for i in 26:
		var x := fposmod(_t * 0.12 + i / 26.0, 1.0)
		var at := Vector2(9.0 * sin(_t * 0.8 + x * 8.0) * x + 46.0 * x * x, -10.0 - 230.0 * x)
		_smoke.draw_circle((at * 0.5).round() * 2.0, 3.5 + 12.0 * x, Color(1.0, 0.99, 0.97, 0.30 * sin(PI * minf(x * 1.1 + 0.08, 1.0))))
