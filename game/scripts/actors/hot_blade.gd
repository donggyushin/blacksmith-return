class_name HotBlade
extends Sprite2D
## 달아오른 불의 대검. 주인공의 그림과 똑같은 칸을 위에 겹쳐, 대검의 색으로 그려진 점만 달아오른 쇠와 불꽃으로 바꿔 그립니다
## (assets/shaders/hot_blade.gdshader). 그래서 달아오른 시트를 따로 만들지 않습니다.
## 칸마다 손잡이와 칼끝이 놓인 자리는 blade.json 에 있습니다(tools/art/hero_great_sheets.py). 불티와 빛도 그 자리에서 나옵니다.

const SPOTS := "res://assets/characters/hero_great/blade.json"
const SHOW := 5.0          # 열이 보이는 값이 실제 값을 따라가는 빠르기(1초에)
const CATCH := 0.12        # 불을 푼 뒤 칼날에 불이 다 붙기까지
const FADE := 0.55         # 불이 꺼지는 시간
const LICK := 0.24         # 다 달아올라 불을 풀기를 기다리는 동안 칼날에 이는 작은 불꽃

static var _spots: Dictionary = {}

## 연출이 정한 대검의 모습. 1 은 불타고, -1 은 불을 감추고 달아오른 빛만 남기고, 0 은 있는 그대로입니다. 그림만 바뀌고, 싸움에 쓰는 열과 불(Hero.heat, ablaze)은 그대로입니다.
var posing := 0
var _hero: Hero
var _seen := 0.0           # 지금 보이는 열
var _fire := 0.0           # 지금 보이는 불
var _shed := 0.0
var _clock := 0.0
var _lit := false
var _lamp: PointLight2D


func setup(hero: Hero) -> void:
	_hero = hero
	if _spots.is_empty():
		_spots = JSON.parse_string(FileAccess.get_file_as_string(SPOTS))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/hot_blade.gdshader")
	mat.set_shader_parameter("noise", Flame.noise())
	material = mat
	visible = false
	_lamp = hero.world.glows.lamp(430.0, 0.0, Color("ff8a3a"))
	_lamp.enabled = false
	hero.add_child(_lamp)


## 막 다 달아올랐습니다. 칼날에서 불티가 한꺼번에 튑니다.
func flare_up() -> void:
	_burst(22, 150.0)


## 불을 풉니다.
func ignite() -> void:
	_burst(34, 320.0)


## 불이 다했습니다.
func die_down() -> void:
	Sound.play("fire_out", -2.0, 0.0)


## 주인공이 이번 프레임에 그린 칸을 그대로 따라 그립니다.
func follow(dt: float) -> void:
	var great := _hero.has_fire()
	_clock += dt
	var burning := posing > 0 or (posing == 0 and _hero.ablaze > 0.0)
	_seen = move_toward(_seen, 1.0 if burning or _hero.ablaze > 0.0 else _hero.heat, dt * SHOW) if great else 0.0
	var want := 1.0 if burning else (LICK if _hero.heat >= 1.0 else 0.0)
	_fire = move_toward(_fire, want, dt / (CATCH if want > _fire else FADE)) if great else 0.0
	var line := _line()
	visible = great and not line.is_empty() and (_seen > 0.02 or _fire > 0.0)
	_lamp.enabled = visible
	if not visible:
		if _lit:      # 연출이 주인공을 비추는 빛(ending.gd)은 건드리지 않습니다
			_lit = false
			_hero.figure.light(0.0)
		return
	_hero.figure.mirror(self)
	var corner := region_rect.position
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("heat", _seen)
	mat.set_shader_parameter("fire", _fire)
	mat.set_shader_parameter("clock", _clock)
	mat.set_shader_parameter("cell", Vector4(corner.x, corner.y, corner.x + region_rect.size.x, corner.y + region_rect.size.y))
	mat.set_shader_parameter("hilt", corner + line[0])
	mat.set_shader_parameter("tip", corner + line[1])
	# 칼날의 불빛이 굴과 주인공을 비춥니다
	var bright := 0.16 * _seen * _seen + 0.78 * _fire
	_lamp.position = _place((line[0] + line[1]) * 0.5) + Vector2(0, 30)
	_lamp.energy = _hero.world.glare() * bright * (1.0 + 0.07 * sin(_clock * 17.0) + 0.05 * sin(_clock * 31.0))
	_lit = true
	_hero.figure.light(0.20 * _fire + 0.05 * _seen)
	# 불티: 뜨거울수록 자주, 휘두르는 동안에는 더 많이
	var rate := 46.0 * _fire + (7.0 if _seen >= 1.0 else 2.5 * smoothstep(0.5, 1.0, _seen)) * (1.0 - _fire)
	_shed += dt * rate * (2.2 if _hero.state == "attack" else 1.0)
	while _shed > 1.0:
		_shed -= 1.0
		_hero.world.ember(_hero.position + _place(line[0].lerp(line[1], randf_range(0.15, 1.0))))


func _burst(count: int, power: float) -> void:
	var line := _line()
	if line.is_empty():
		return
	for i in count:
		_hero.world.ember(_hero.position + _place(line[0].lerp(line[1], randf())), Vector2.from_angle(randf() * TAU) * randf_range(0.2, 1.0) * power)


## 지금 그린 칸의 [손잡이, 칼끝](칸 안의 점). 대검이 보이지 않는 칸이면 [].
func _line() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var shown: Array = _hero.figure.shown
	var rows: Array = _spots.get(shown[0], [])
	if _hero.figure.who == "hero_great" and not rows.is_empty() and shown[2] < rows[shown[1]].size():
		var pair: Array = rows[shown[1]][shown[2]]
		if not pair.is_empty():
			out.append(Vector2(pair[0], pair[1]))
			out.append(Vector2(pair[2], pair[3]))
	return out


## 칸 안의 점이 주인공의 발에서 떨어진 자리.
func _place(at: Vector2) -> Vector2:
	return _hero.figure.position + position + offset + at
