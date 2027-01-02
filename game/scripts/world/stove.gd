class_name Stove
extends Node2D
## 돌 틈에 꽂아 불을 붙여 둔 불의 대검(눈보라의 고개, 맵 blizzard_pass). 모루가 "화덕"이라고 불러 놓고 안 했다고 하는 것입니다. blizzard_pass.gd 가 만들어 켜고 끕니다.
## 이 노드의 자리는 불이 솟는 돌 틈입니다. 꽂힌 대검과 앞뒤의 불꽃은 사람과 앞뒤로 정렬되게 사람의 층에 따로 놓습니다. 돌은 맵의 물건입니다.
## 표(맵 json 의 town 의 stove. tools/art/blizzard_pass_story.py):
##   at [x, y] 돌 틈   tip [x, y] 꽂힌 대검의 칼끝   kettle [x, y, 높이] 주전자를 올려 두는 돌의 발과 그 위의 높이

const SWORD := "res://assets/props/stuck_great.png"
const HILT := Vector2(24, 32)        # 그 그림에서 손잡이와 칼끝의 자리(달아오른 칼날의 셰이더도 읽음)
const TIP := Vector2(93, 127)
const CALM := {"size": 0.95, "heat": 0.72, "fire": 0.42}      # 다 붙은 뒤의 불. 물을 끓이기 좋게 잦아든 것입니다
const SETTLE := 2.4                  # 확 솟았다가 잦아들기까지(초)
const SHINE := 0.3                   # 불이 크기 1 일 때 둘레를 비추는 세기. 낮이라 옅습니다
const LOUD := -15.0                  # 타는 소리
const KETTLE := "res://assets/props/hang_kettle.png"
const SPOUT := Vector2(-11, -19)     # 주전자의 발에서 잰, 김이 나오는 주둥이
const STEAM := 7                     # 한꺼번에 떠 있는 김의 수

var _world: Fight
var _sword := Sprite2D.new()
var _blade := Sprite2D.new()         # 대검의 그림 위에 겹치는 달아오른 쇠와 불꽃
var _back: Flame
var _front: Flame
var _wide := {}                      # 크기가 1 일 때의 불꽃의 배율
var _lamp: PointLight2D
var _kettle := Sprite2D.new()
var _steam := Node2D.new()
var _growing: Tween                  # 불의 크기를 바꾸는 중
var _cooling: Tween                  # 칼날이 식는 중
var _heat := 0.0
var _fire := 0.0
var _size := 0.0
var _t := 0.0


func setup(stage: Stage, rules: Dictionary) -> void:
	_world = stage.world
	position = Fight._point(rules.at)
	_sword.position = Fight._point(rules.tip)
	_blade.material = ShaderMaterial.new()
	_blade.material.shader = preload("res://assets/shaders/hot_blade.gdshader")
	for one: Sprite2D in [_sword, _blade]:
		one.texture = load(SWORD)
		one.centered = false
		one.offset = -TIP
	var size := _sword.texture.get_size()
	for part: Array in [["noise", Flame.noise()], ["cell", Vector4(0, 0, size.x, size.y)], ["hilt", HILT], ["tip", TIP]]:
		_blade.material.set_shader_parameter(part[0], part[1])
	_sword.add_child(_blade)
	_world.people_layer().add_child(_sword)
	_back = _flame(-3.0, 32.0, 74.0)
	_front = _flame(3.0, 18.0, 42.0)
	_lamp = _world.glows.lamp(820.0, 0.0, Color("ff8f45"))
	_lamp.position = Vector2(0, -20)
	_back.lamp = _lamp
	add_child(_lamp)
	_kettle.texture = load(KETTLE)
	_kettle.centered = false
	_kettle.position = Vector2(rules.kettle[0], rules.kettle[1])
	_kettle.offset = Vector2(-_kettle.texture.get_width() * 0.5, -_kettle.texture.get_height() - rules.kettle[2]).round()
	_world.people_layer().add_child(_kettle)
	_steam.position = Vector2(0, -rules.kettle[2]) + SPOUT
	_steam.draw.connect(_paint_steam)
	_kettle.add_child(_steam)
	put(false)
	boil(false)


## 돌 틈에서 솟는 불꽃 하나. aside 는 대검보다 앞(양수)인지 뒤(음수)인지입니다.
func _flame(aside: float, half: float, tall: float) -> Flame:
	var out := Flame.column(Vector2(position.x, _sword.position.y + aside), half, tall)
	_wide[out] = out.scale
	_world.people_layer().add_child(out)
	return out


func _exit_tree() -> void:
	Sound.stop_loop(0.6, "stove")


func burning() -> bool:
	return _size > 0.0


## 꽂아 둔 대검과 불을 바로 켜거나 끕니다.
func put(on: bool) -> void:
	_still()
	_sword.visible = on
	_burn(CALM.size if on else 0.0)
	_heat = CALM.heat if on else 0.0
	_fire = CALM.fire if on else 0.0
	if on:
		Sound.loop("fire_loop", LOUD, "stove")
	else:
		Sound.stop_loop(0.5, "stove")


## 불 없이 도로 꽂아 둡니다(곰을 재운 뒤부터 새벽에 떠날 때까지). warm 만큼 달아올라 있던 칼날은 천천히 식습니다. put(false) 가 거둡니다.
func lay(warm := 0.0) -> void:
	put(false)
	_sword.visible = true
	_heat = warm
	if warm > 0.0:
		_cooling = create_tween()
		_cooling.tween_property(self, "_heat", 0.0, SETTLE * warm)


## 화르륵. 돌 틈에서 불길이 확 솟았다가, 물을 끓일 만큼 잦아듭니다.
func blaze_up() -> void:
	_still()
	Sound.play("fire_burst", -1.0, 0.0)
	Sound.loop("fire_loop", LOUD, "stove")
	_world.ending.burst(position, 0.42)
	for i in 40:
		_world.ember(position + Vector2(randf_range(-26, 26), randf_range(-70, 0)), Vector2(randf_range(-150, 150), randf_range(-330, -70)))
	_growing = create_tween()
	_growing.tween_method(_burn, 0.3, 1.9, 0.09)
	_growing.tween_method(_burn, 1.9, CALM.size, SETTLE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## 손을 놓아 꽂아 둔 대검이 드러납니다. 손에 들려 있던 것과 같은 만큼 달아올라 있다가 불과 함께 잦아듭니다.
func stick() -> void:
	_sword.visible = true
	_heat = 1.0
	_fire = 1.0
	_cooling = create_tween().set_parallel()
	_cooling.tween_property(self, "_heat", CALM.heat, SETTLE)
	_cooling.tween_property(self, "_fire", CALM.fire, SETTLE)


## 돌 위에 주전자를 올려 두거나 치웁니다. 불이 붙어 있으면 김이 오릅니다.
func boil(on: bool) -> void:
	_kettle.visible = on


func _still() -> void:
	for one: Tween in [_growing, _cooling]:
		if one:
			one.kill()


func _burn(to: float) -> void:
	_size = to
	for one: Flame in [_back, _front]:
		one.visible = to > 0.0
		one.power = minf(to * 1.4, 1.0)
		one.scale = Vector2(_wide[one].x * lerpf(0.45, 1.0, to), _wide[one].y * lerpf(0.4, 1.0, to))
	_back.lamp_power = SHINE * minf(to, 1.3)      # 눈 위라 더 세면 하얗게 날아갑니다
	_lamp.visible = to > 0.0


func step(dt: float) -> void:
	_t += dt
	_blade.visible = _heat > 0.0 or _fire > 0.0
	if _sword.visible and _blade.visible:
		for part: Array in [["heat", _heat], ["fire", _fire], ["clock", _t]]:
			_blade.material.set_shader_parameter(part[0], part[1])
	if randf() < dt * 3.0 * _size:
		_world.ember(position + Vector2(randf_range(-14, 14), -26.0))
	_steam.visible = burning()
	if _kettle.visible and _steam.visible:
		_steam.queue_redraw()


func _paint_steam() -> void:
	for i in STEAM:
		var x := fposmod(_t * 0.42 + float(i) / STEAM, 1.0)
		var at := Vector2(-7.0 * x + 5.0 * sin(_t * 1.7 + x * 7.0) * x, -52.0 * x)
		_steam.draw_circle((at * 0.5).round() * 2.0, 2.0 + 6.0 * x, Color(1.0, 1.0, 1.0, 0.5 * sin(PI * minf(x * 1.15 + 0.06, 1.0))))
