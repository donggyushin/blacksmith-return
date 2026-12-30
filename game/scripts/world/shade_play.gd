class_name ShadePlay
extends Node2D
## 모닥불이 안개에 비추는 그림자 인형극(북쪽 길의 둘째 저녁). 토비가 전설을 들려주는 동안 절벽 너머의 안개가 막이 되고, 그 위로 커다란 그림자가 지나갑니다.
## 그림은 assets/shades/<이름>.png 이고(까만 그림자, 쓸 크기 그대로) tools/art/tale_props.py 가 넣습니다.
##
## 인형은 절반 크기의 따로 된 화면(SubViewport)에 세우고, 그 한 장을 번지게 해서(shade.gdshader) 먼 풍경(vista)과 땅 사이에 그립니다. 그래서 인형의 발은 땅의 끝에 가려지고, 절벽 너머가 아닌 곳에는 비치지 않습니다.
## 맵을 열 때 setup 을 한 번 부르고, 대목마다 cue("이름") 을 부릅니다. 기다리지 않고 바로 돌아옵니다. 앞 대목이 덜 끝났어도 다음을 불러도 됩니다(남을 인형은 제자리로 가고 나머지는 물러남).
##   rise    이야기꾼이 산만 하게 비칩니다. 그 사람의 지금 몸짓을 그대로 따라 합니다
##   cart    성문이 솟고, 수레가 왼쪽에서 덜컹거리며 굴러 나옵니다
##   arms    불을 뿜는 검, 눈을 내리는 활, 맨발로 뛰어나오는 왕이 차례로 나타납니다
##   tall    대장장이가 세 번에 집채만 하게 커지고, 잠시 뒤 저절로 drink 로 이어집니다
##   drink   쇳물을 국처럼 들이켭니다
##   freeze  모두 그대로 굳습니다
##   child   선 대장장이 곁에 조그만 그림자가 서서 올려다보고, 큰 그림자가 무릎을 꿇어 머리에 손을 얹습니다(약 5초)
##   gone    바람에 안개가 오른쪽으로 흐르며 모두 흩어집니다(약 3초)
##   clear   곧바로 치웁니다. 맵에 들어서거나 이어 할 때 부릅니다

const DIR := "res://assets/shades/%s.png"
const WALL := Rect2(-900, -780, 1840, 660)      # 막의 자리. 모든 자리는 모닥불에서 잰 맵의 px 입니다
const HALF := 0.5          # 인형을 세우는 화면의 배율
const FLOOR := -232.0      # 인형이 딛고 선 높이. 땅의 끝이 이보다 조금 높아 발끝이 가려집니다
## 모든 인형이 380 보다 작아야, 카메라를 (30, -260) 에 두고 0.9 로 물러났을 때 위의 검은 띠에 걸리지 않습니다.
const TELLER := 2.2        # 이야기꾼의 그림자가 커지는 배수
const GATE := 612.0
const CART := 0.0
const KING := Vector2(340, -264)      # 다 뛰어나온 자리. 앞의 덤불에 맨발이 가리지 않게 조금 높습니다
const SMITH := 24.0
const SHRUNK := 0.56       # 대장장이가 커지는 동안 성이 작아 보이게 줄어드는 배수
const FATHER := -30.0      # 아이를 내려다보며 선 자리
const CHILD := 128.0       # 아이가 선 자리. 무릎 꿇은 그림(smith_low)의 손바닥 밑입니다
const HAND := 89.0         # 무릎 꿇은 그림의 가운데에서 아이의 왼쪽 끝까지
const AXLE := Vector2(130, 242)      # 수레 그림에서 바퀴의 가운데
const RIM := 57.5
const PICTURES := {"gate": ["gate"], "cart": ["cart"], "king": ["king_a", "king_b"], "sword": ["sword"], "bow": ["bow"], "smith": ["smith"], "drink": ["smith_drink"], "low": ["smith_low"], "child": ["child"]}
const GLOW := Color(1.0, 0.62, 0.34)

var world: Fight
## 그림자가 되어 비치는 이야기꾼. setup 뒤에 적습니다.
var teller: Companion
var _port := SubViewport.new()
var _stage := Node2D.new()
var _screen := Sprite2D.new()
var _glow := Sprite2D.new()
var _soil := Node2D.new()
var _motes := Node2D.new()
var _wheel := Sprite2D.new()
var _twin := Sprite2D.new()      # 이야기꾼의 지금 그림을 베낀 것
var _tall := Node2D.new()
var _puppets := {}
var _pictures := {}
var _tweens := {}
var _was := {}             # 인형마다 바로 앞 장의 가로 자리와, 걸은 만큼의 까딱임
var _specks: Array[Dictionary] = []      # 검에서 튀는 불티와 활에서 내리는 눈
var _spring := {}          # 티를 뿌리는 인형 → 남은 시간
var _still := false
var _t := 0.0
var _turn := 0             # 대목의 차례. 앞 대목이 미뤄 둔 일은 버립니다


## fire 는 모닥불의 자리(맵 좌표)입니다.
func setup(world_: Fight, fire: Vector2) -> void:
	world = world_
	position = fire
	world.add_child(self)
	if world.vista:
		world.move_child(self, world.vista.get_index() + 1)
	_glow.texture = _soft_disc()
	_glow.position = Vector2(30, -390)
	_glow.scale = Vector2(1750, 880) / 256.0
	_glow.material = CanvasItemMaterial.new()
	_glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.modulate = Color(GLOW, 0.0)
	add_child(_glow)
	_port.size = Vector2i(WALL.size * HALF)
	_port.transparent_bg = true
	_port.disable_3d = true
	_port.gui_disable_input = true
	_port.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(_port)
	_stage.scale = Vector2.ONE * HALF
	_stage.position = -WALL.position * HALF
	_port.add_child(_stage)
	_soil.draw.connect(_draw_soil)
	_motes.draw.connect(_draw_motes)
	_stage.add_child(_soil)
	_twin.modulate = Color.BLACK
	_tall.add_child(_twin)
	_stage.add_child(_tall)
	for id: String in PICTURES:
		_pictures[id] = PICTURES[id].map(func(name_: String) -> Texture2D: return load(DIR % name_))
		var one := Sprite2D.new()
		one.texture = _pictures[id][0]
		one.centered = false
		one.offset = -Vector2(one.texture.get_width() * 0.5, one.texture.get_height())
		_stage.add_child(one)
		_puppets[id] = one
	_puppets["teller"] = _tall
	_wheel.texture = load(DIR % "wheel")
	_wheel.position = _puppets.cart.offset + AXLE
	_puppets.cart.add_child(_wheel)
	_stage.add_child(_motes)
	_screen.texture = _port.get_texture()
	_screen.centered = false
	_screen.position = WALL.position
	_screen.scale = Vector2.ONE / HALF
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/shade.gdshader")
	paint.set_shader_parameter("grain", Flame.noise())
	_screen.material = paint
	add_child(_screen)
	cue("clear")


func cue(what: String) -> void:
	_turn += 1
	match what:
		"rise": _rise()
		"cart": _cart()
		"arms": _arms()
		"tall": _grow_tall()
		"drink": _drink()
		"freeze": _freeze()
		"child": _child()
		"gone": _blow_away()
		"clear": _clear()
		_: push_error("그림자 인형극에 없는 대목: " + what)


# --- 대목 ---

func _rise() -> void:
	_wake()
	_leave(["teller"])
	_soil.modulate.a = 0.0
	_put("teller", Vector2(0, FLOOR), 1.1, 0.0)
	var up := _move("teller").set_parallel()
	up.tween_property(_tall, "modulate:a", 1.0, 0.22)
	up.tween_property(_tall, "scale", Vector2.ONE * TELLER, 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _cart() -> void:
	_wake()
	_leave([], 0.5)
	_lay_soil()
	_put("gate", Vector2(GATE, FLOOR + 380.0))
	_move("gate").tween_property(_puppets.gate, "position:y", FLOOR, 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.35)
	_put("cart", Vector2(-1190, FLOOR))
	_move("cart").tween_property(_puppets.cart, "position:x", CART, 3.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	Sound.play("cart_far", -7.0, 0.0)


func _arms() -> void:
	_wake()
	_leave(["gate", "cart"])
	_lay_soil()
	_settle("gate", Vector2(GATE, FLOOR))
	_settle("cart", Vector2(CART, FLOOR))
	_after(0.35, func() -> void:
		_pop("sword", Vector2(CART - 190.0, FLOOR - 108.0), 0.74)
		_spring["sword"] = 3.0
		Sound.play("fire_pop", -9.0))
	_after(1.15, func() -> void:
		_pop("bow", Vector2(CART - 38.0, FLOOR - 108.0), 0.74)
		_spring["bow"] = 4.0
		Sound.play("map_pin", -14.0))
	_after(2.0, func() -> void:
		var king: Sprite2D = _puppets.king
		_put("king", Vector2(GATE, FLOOR), 0.56)
		var run := _move("king").set_parallel()
		run.tween_property(king, "position", KING, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		run.tween_property(king, "scale", Vector2.ONE, 1.35))


func _grow_tall() -> void:
	_wake()
	_leave(["gate", "king"])
	_lay_soil()
	_settle("gate", Vector2(GATE, FLOOR))
	_settle("king", KING)
	_put("smith", Vector2(SMITH, FLOOR), 0.3, 0.0)
	var smith: Sprite2D = _puppets.smith
	var up := _move("smith")
	up.tween_property(smith, "modulate:a", 1.0, 0.18)
	for i in 3:      # 쑥, 쑥, 쑥. 그만큼 성과 왕은 작아집니다
		up.tween_property(smith, "scale", Vector2.ONE * [0.55, 0.78, 1.0][i], 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		up.parallel().tween_callback(Sound.play.bind("brute_step", -13.0 + i * 3.0)).set_delay(0.1)
		for id: String in ["gate", "king"]:
			up.parallel().tween_property(_puppets[id], "scale", Vector2.ONE * lerpf(1.0, SHRUNK, (i + 1) / 3.0), 0.26).set_trans(Tween.TRANS_SINE)
		up.tween_interval(0.14)
	_after(1.75, _drink)


func _drink() -> void:
	_wake()
	_leave(["gate", "king"], 0.14)
	_lay_soil()
	_put("drink", Vector2(SMITH, FLOOR), 0.92, 0.0)
	var one: Sprite2D = _puppets.drink
	var up := _move("drink").set_parallel()
	up.tween_property(one, "modulate:a", 1.0, 0.14)
	up.tween_property(one, "scale", Vector2.ONE * 0.98, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 하던 것을 끝낸 자리에서 굳습니다.
func _freeze() -> void:
	for id: String in _tweens:
		if _tweens[id].is_valid():
			_tweens[id].custom_step(9.0)
	_spring.clear()
	_still = true


func _child() -> void:
	_wake()
	_leave(["smith"], 0.7)
	_lay_soil()
	_put("smith", Vector2(FATHER, FLOOR), 1.0, 0.0)
	_move("smith").tween_property(_puppets.smith, "modulate:a", 1.0, 0.9)
	_after(1.15, func() -> void:
		_put("child", Vector2(CHILD, FLOOR), 1.0, 0.0)
		_move("child").tween_property(_puppets.child, "modulate:a", 1.0, 0.6))
	_after(2.35, func() -> void:
		_leave(["child", "low"], 0.55)
		_put("low", Vector2(CHILD - _puppets.child.texture.get_width() * 0.5 - HAND, FLOOR), 1.0, 0.0)
		_move("low").tween_property(_puppets.low, "modulate:a", 1.0, 0.55))
	_after(3.15, func() -> void:      # 머리를 두 번 쓰다듬습니다
		for row: Array in [["low", 5.0], ["child", 3.0]]:
			var pat := _move(row[0])
			for i in 2:
				pat.tween_property(_puppets[row[0]], "position:y", FLOOR + row[1], 0.34).set_trans(Tween.TRANS_SINE)
				pat.tween_property(_puppets[row[0]], "position:y", FLOOR, 0.34).set_trans(Tween.TRANS_SINE))


func _blow_away() -> void:
	if not visible:
		return
	Sound.play("wind_hush", -8.0, 0.0)
	var wind := _move("wind").set_parallel()
	wind.tween_method(_scatter, 0.0, 1.0, 2.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	wind.tween_property(_glow, "modulate:a", 0.0, 2.9)
	wind.chain().tween_callback(_clear)


func _clear() -> void:
	for id: String in _tweens:
		_tweens[id].kill()
	_tweens.clear()
	for id: String in _puppets:
		_puppets[id].visible = false
	_specks.clear()
	_spring.clear()
	_glow.modulate.a = 0.0
	_scatter(0.0)
	visible = false
	set_process(false)
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED


# --- 인형을 다루는 손 ---

func _wake() -> void:
	_still = false
	if _tweens.has("wind"):
		_tweens.wind.kill()
	_scatter(0.0)
	if not visible:
		visible = true
		set_process(true)
		_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_move("glow").tween_property(_glow, "modulate:a", 1.0, 0.8)


func _scatter(gone: float) -> void:
	(_screen.material as ShaderMaterial).set_shader_parameter("gone", gone)


func _put(id: String, at: Vector2, size := 1.0, seen := 1.0) -> void:
	var one: Node2D = _puppets[id]
	one.position = at
	one.scale = Vector2.ONE * size
	one.modulate.a = seen
	one.rotation = 0.0
	one.visible = true
	_was[id] = [at.x, 0.0]


## 그 인형을 움직일 새 tween. 하던 움직임은 그칩니다.
func _move(id: String) -> Tween:
	if _tweens.has(id):
		_tweens[id].kill()
	_tweens[id] = create_tween()
	return _tweens[id]


## keep 이 아닌 인형을 모두 옅어지게 해서 치웁니다.
func _leave(keep: Array, sec := 0.35) -> void:
	for id: String in _puppets:
		if _puppets[id].visible and not keep.has(id):
			var out := _move(id)
			out.tween_property(_puppets[id], "modulate:a", 0.0, sec)
			out.tween_callback(_puppets[id].hide)
			_spring.erase(id)


## 아직 가는 중이거나 나오지 않은 인형을 얼른 제자리에 세웁니다.
func _settle(id: String, at: Vector2) -> void:
	if not _puppets[id].visible:
		_put(id, at, 1.0, 0.0)
	var go := _move(id).set_parallel()
	go.tween_property(_puppets[id], "position", at, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	go.tween_property(_puppets[id], "modulate:a", 1.0, 0.3)


## 불쑥 커지며 나타납니다.
func _pop(id: String, at: Vector2, size: float) -> void:
	_put(id, at, size * 0.2)
	_move(id).tween_property(_puppets[id], "scale", Vector2.ONE * size, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 이 대목이 이어지는 동안에만 sec 초 뒤에 합니다.
func _after(sec: float, what: Callable) -> void:
	var turn := _turn
	var wait := create_tween()
	wait.tween_interval(sec)
	wait.tween_callback(func() -> void:
		if turn == _turn:
			what.call())


func _lay_soil() -> void:
	_move("soil").tween_property(_soil, "modulate:a", 1.0, 0.5)


# --- 매 장 ---

func _process(dt: float) -> void:
	_t += dt
	var dark := 1.0 - world.sky.color.get_luminance()      # 어두울수록 모닥불이 안개를 더 붉게 물들입니다
	_glow.self_modulate.a = 0.22 + 0.66 * dark + 0.05 * sin(_t * 6.3) + 0.03 * sin(_t * 11.9 + 1.0)
	(_screen.material as ShaderMaterial).set_shader_parameter("clock", _t)
	if _tall.visible and teller:
		teller.figure.mirror(_twin)
	if _still:
		return
	for id: String in _was:
		var one: Node2D = _puppets[id]
		if one.visible and id != "teller":
			_bob(id, one, dt)
	_mind_specks(dt)


## 막대에 붙인 종이 인형처럼, 가는 동안은 까딱이고 서 있을 때는 조금 흔들립니다.
func _bob(id: String, one: Node2D, dt: float) -> void:
	var went := absf(one.position.x - _was[id][0])
	_was[id][0] = one.position.x
	_was[id][1] += went
	var step: float = _was[id][1]
	var sway := sin(_t * 1.7 + one.get_index()) * 0.006
	match id:
		"cart":
			_wheel.rotation += went / RIM
			one.rotation = 0.010 * sin(step * 0.041) + 0.004 * sin(step * 0.13)
			(one as Sprite2D).offset.y = -300.0 - roundf(4.0 * absf(sin(step * 0.034)))
			_wheel.position.y = (one as Sprite2D).offset.y + AXLE.y
		"king":
			var pace := step / 46.0 + (_t * 2.6 if went < 0.2 else 0.0)      # 다 뛰어온 뒤에는 그 자리에서 동동거립니다
			(one as Sprite2D).texture = _pictures.king[int(pace) % 2]
			(one as Sprite2D).offset.y = -220.0 - 12.0 * absf(sin(pace * PI))
			one.rotation = 0.05 * sin(pace * PI)
		"drink":
			one.rotation = -0.012 + 0.012 * sin(_t * 8.0)      # 꿀꺽꿀꺽
		"gate":
			one.rotation = 0.0
		"low", "child", "smith":
			one.rotation = sway * 0.4
		_:
			one.rotation = sway * 5.0


func _mind_specks(dt: float) -> void:
	for id: String in _spring.keys():
		_spring[id] -= dt
		if _spring[id] <= 0.0:
			_spring.erase(id)
		elif randf() < dt * 26.0:
			var from: Vector2 = _puppets[id].position + Vector2(randf_range(-70, 70), randf_range(-270, -90))
			var fire := id == "sword"
			_specks.append({"at": from, "go": Vector2(randf_range(-26, 26), randf_range(-150, -80)) if fire else Vector2(randf_range(-34, 10), randf_range(34, 62)), "t": 0.0, "sec": randf_range(0.6, 1.2) if fire else randf_range(1.6, 2.6), "big": randf_range(4.0, 9.0), "fire": fire})
	for one in _specks:
		one.t += dt
		one.at += one.go * dt + Vector2(sin(one.t * 5.0 + one.big) * 22.0, 0) * dt
	_specks = _specks.filter(func(one: Dictionary) -> bool: return one.t < one.sec)
	_motes.queue_redraw()


func _draw_motes() -> void:
	for one in _specks:
		var big: float = one.big * (1.0 - one.t / one.sec * 0.7)
		if one.fire:
			_motes.draw_rect(Rect2(one.at - Vector2.ONE * big * 0.5, Vector2.ONE * big), Color.BLACK)
		else:
			for i in 3:
				var arm := Vector2.from_angle(PI * i / 3.0 + 0.3) * big * 1.3
				_motes.draw_line(one.at - arm, one.at + arm, Color.BLACK, 3.0)


## 인형들이 딛고 선 땅. 아래로 갈수록 안개에 묻힙니다.
func _draw_soil() -> void:
	var top := PackedVector2Array()
	for i in 47:
		var x := WALL.position.x + WALL.size.x * i / 46.0
		top.append(Vector2(x, FLOOR - 4.0 + 5.0 * sin(x * 0.0083) + 3.0 * sin(x * 0.023 + 1.0)))
	for i in 46:
		var low := Vector2(0, 96)
		var ends := [Color(0, 0, 0, 0.7 * smoothstep(0.0, 9.0, minf(i, 46 - i))), Color(0, 0, 0, 0.7 * smoothstep(0.0, 9.0, minf(i + 1, 45 - i)))]
		_soil.draw_polygon([top[i], top[i + 1], top[i + 1] + low, top[i] + low], [ends[0], ends[1], Color(0, 0, 0, 0), Color(0, 0, 0, 0)])


static func _soft_disc() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0)])
	var out := GradientTexture2D.new()
	out.gradient = fade
	out.width = 256
	out.height = 256
	out.fill = GradientTexture2D.FILL_RADIAL
	out.fill_from = Vector2(0.5, 0.5)
	out.fill_to = Vector2(1.0, 0.5)
	return out
