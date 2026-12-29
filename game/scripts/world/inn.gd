extends Stage
## 첫 마을의 여관(맵 inn, inn_morning)에만 있는 일입니다: 불가의 불, 물이 새는 주전자, 달빛이 드는 다락방의 잠자리, 새벽의 꿈과 아침.
## 사람의 자리와 대사, 여기 일들을 부르는 차례는 tools/art/inn.py 의 표에 있습니다. 밤의 다락방과 꿈은 맵이 아니라 화면을 덮는 한 겹(_cover)에 그립니다.

const ART := "res://assets/props/%s.png"
const SILHOUETTE := preload("res://assets/shaders/silhouette.gdshader")
const ROOM := Vector2(300, 150)                   # 하늘 그림 안에서 다락방의 왼쪽 위(inn.py 의 ROOM)
const BEDS := {"hero": Vector2(210, 224), "reed": Vector2(610, 224)}      # 다락방 안에서 침대에 겹쳐 놓는 그림의 자리
const BED_FOOT := 258.0                           # 그 그림에서 침대 다리가 바닥에 닿는 높이
const MOONLIT := Color(0.41, 0.48, 0.83)          # 달빛 아래의 침대. inn.py 의 moonlit 과 같은 빛깔입니다
const DRIP := 1.9                                 # 주전자에서 물이 한 방울 떨어지기까지
const FALL := 26.0                                # 떨어지는 높이
const BLOW := 1.3                                 # 망치질 한 번(열세 장)
const HIT := 6                                    # 그 가운데 망치가 모루에 닿는 장
const STAGE := Vector2(1280, 720)                 # 꿈을 그리는 넓이. 이 가운데가 화면의 가운데에 옵니다
const PEOPLE := {"smith": ["smith_apron", "dream", Vector2(652, 474)], "kid": ["kid_sit", "swing", Vector2(462, 494)]}      # 꿈속의 두 사람: 시트, 동작, 그 안의 자리
const IRON := Vector2(740, 387)                   # 망치가 닿는 자리, 모루 위의 달군 쇠
const SHEETS := {"upstairs": ["res://assets/map/inn_night.webp"], "dream": ["smith_apron/dream", "kid_sit/swing"]}      # 미리 읽어 둘 것(rehearsal.gd)

var _cover := CanvasLayer.new()
var _scene := Node2D.new()          # 덮은 겹에 그리는 그림
var _black := ColorRect.new()
var _dawn := ColorRect.new()        # 꿈의 불빛이 번져 아침 햇살이 되는 순간의 흰빛
var _beds := {}                     # 누구 → 침대에 겹친 그림
var _drop: Node2D
var _drips := 0.0
var _landed := false
var _dream := {}                    # 꿈속의 그림자들. 비어 있으면 꿈이 아닙니다
var _glow: Array[Sprite2D] = []
var _sparks: CPUParticles2D
var _iron: ColorRect
var _forge := -1.0                  # 망치질의 시계. 음수면 멈춤
var _loud := 0.0                    # 망치 소리의 크기(dB)
var _warmth := 0.0
var _flash := 0.0


func setup() -> void:
	_cover.layer = 3
	add_child(_cover)
	_cover.add_child(_scene)
	for sheet: ColorRect in [_dawn, _black]:
		sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheet.modulate.a = 0.0
		_cover.add_child(sheet)
	_black.color = Color.BLACK
	_dawn.color = Color("fff0cf")
	var place: Dictionary = world._data.get("inn", {})
	if place.has("hearth"):
		_light_hearth(Fight._point(place.hearth))
		_set_kettle(Fight._point(place.kettle), place.counter)


func enter() -> void:
	_clear()
	for sheet: ColorRect in [_dawn, _black]:
		sheet.modulate.a = 0.0
	if world.place == "inn":
		Sound.loop("fire_loop", -19.0, "fire")
	else:
		var up := town.did("dream")
		world.hero.visible = up
		if not up:
			_black.modulate.a = 1.0      # 꿈이 시작될 때까지 방이 비치지 않게
		_forge = 0.0 if up else -1.0
		_loud = -19.0
		if up:
			Sound.loop("morning_birds", -16.0, "dawn")


func _exit_tree() -> void:
	for lane: String in ["fire", "night", "dawn"]:
		Sound.stop_loop(0.5, lane)


func act(what: String, run: int) -> bool:
	match what:
		"drip":      # 말하는 동안 주전자에서 한 방울이 떨어집니다
			town.look(_drop.position + Vector2(0, float(_drop.get_meta("up")) + 40.0), 0.7, 1.7)
			_drips = DRIP - 1.6
			return await town.wait(1.7, run, true)
		"upstairs":
			return await _go_up(run)
		"turns":
			_lay("reed", "awake")
			Sound.play("cloth_wipe", -17.0)
			return await town.wait(0.7, run)
		"asleep":
			return await _fall_asleep(run)
		"dream":
			return await _start_dream(run)
		"dawn":
			return await _wake(run)
		"knock":
			Sound.play("knock", -4.0)
			return await town.wait(0.7, run)
		"bell":
			for i in 2:
				Sound.play("dinner_bell", -5.0, 0.0)
				if not await town.wait(1.15, run, true):
					return false
			return true
		"up":
			return await _get_up(run)
	return true


func step(dt: float) -> void:
	if _drop:
		_mind_drip(dt)
	if _forge >= 0.0:
		_mind_forge(dt)


# --- 저녁의 식당 ---

func _light_hearth(at: Vector2) -> void:
	for row: Array in [[-38, 15.0, 40.0], [30, 17.0, 46.0], [-4, 22.0, 66.0]]:
		var fire := Flame.column(at + Vector2(row[0], 0), row[1], row[2])
		fire.power = 1.0
		world.people_layer().add_child(fire)
		if row[0] == -4:
			fire.lamp_power = 0.42
			fire.lamp = Flame.light(1050.0, fire.lamp_power, Color("ff9440"))
			fire.lamp.position = Vector2(0, 60)
			fire.add_child(fire.lamp)


## 계산대 위의 주전자. 주둥이에서 물이 똑똑 떨어지고, 그 밑에 빈 그릇을 받쳐 두었습니다.
func _set_kettle(at: Vector2, counter: float) -> void:
	for row: Array in [["inn_kettle", Vector2.ZERO], ["inn_bowl", Vector2(-40, 5)]]:
		var one := Sprite2D.new()
		one.texture = load(ART % row[0])
		one.position = Vector2(at.x + row[1].x, counter + 1.0)      # 계산대보다 앞에 그려지게 발을 계산대에 맞추고, 그림만 올립니다
		one.centered = false
		one.offset = Vector2(-one.texture.get_width() * 0.5, at.y + row[1].y - one.position.y - one.texture.get_height())
		world.people_layer().add_child(one)
	_drop = Node2D.new()
	_drop.position = Vector2(at.x - 27.0, counter + 2.0)
	_drop.set_meta("up", at.y - 36.0 - _drop.position.y)
	_drop.draw.connect(_draw_drop)
	world.people_layer().add_child(_drop)


func _mind_drip(dt: float) -> void:
	_drips += dt
	if _drips >= DRIP:
		_drips -= DRIP
		_landed = false
	if _drips > DRIP - 0.34 and not _landed:
		_landed = true
		var far := _drop.position.distance_to(world.hero.position)
		Sound.play("well_drip", -9.0 - 16.0 * smoothstep(120.0, 620.0, far), 0.08)
	_drop.queue_redraw()


func _draw_drop() -> void:
	var from := Vector2(0, _drop.get_meta("up"))
	var fall := clampf((_drips - (DRIP - 0.62)) / 0.28, 0.0, 1.0)
	var grow := clampf(_drips / (DRIP - 0.62), 0.0, 1.0)
	if fall < 1.0:
		var size := Vector2(3, 3) if grow < 0.55 else Vector2(4, 5)
		_drop.draw_rect(Rect2((from + Vector2(-2, FALL * fall * fall)).round(), size), Color("9fd4ee"))
		_drop.draw_rect(Rect2((from + Vector2(-1, FALL * fall * fall + 1)).round(), Vector2(1, 2)), Color("eaf8ff"))
	else:
		var x := (_drips - (DRIP - 0.34)) / 0.34
		for side: float in [-1.0, 1.0]:
			_drop.draw_rect(Rect2((from + Vector2(side * (3.0 + 7.0 * x), FALL - 2.0 - 7.0 * sin(PI * x))).round(), Vector2(2, 2)), Color(0.72, 0.89, 0.97, 1.0 - x))


# --- 달빛이 드는 다락방 ---

func _go_up(run: int) -> bool:
	Sound.play("stairs_up", -6.0, 0.0)
	_fade(_black, 1.0, 0.8)
	Sound.stop_loop(1.0, "fire")
	world.play_tune(["night_lullaby", -17.0, 0.0], 1.6)
	if not await town.wait(1.9, run, true):
		return false
	Sound.loop("night_crickets", -21.0, "fire")
	Sound.loop("brook", -23.0, "night")
	var night := Sprite2D.new()
	night.texture = load("res://assets/map/inn_night.webp")
	night.centered = false
	_scene.add_child(night)
	for who: String in BEDS:
		_make_bed(who, _scene, ROOM + BEDS[who], MOONLIT)
	_lay("hero", "awake")
	_lay("reed", "sleep")
	_add_motes()
	_aim(1.0, 446.0)
	_scene.create_tween().tween_method(func(x: float) -> void: _aim(lerpf(1.0, 1.16, x), lerpf(446.0, 500.0, x)), 0.0, 1.0, 24.0).set_trans(Tween.TRANS_SINE)
	_fade(_black, 0.0, 1.6)
	return await town.wait(2.2, run, true)


## 덮은 겹의 그림에서 (800, y) 가 화면의 가운데에 오게 합니다. 그림은 맵과 같은 넓이라, 카메라처럼 그림의 끝에서 멈춥니다.
func _aim(size: float, y: float) -> void:
	size = world.scale_at(size)
	var half := _scene.get_viewport_rect().size.y * 0.5 / size
	_frame(size, Vector2(800, clampf(y, half, world.map_size.y - half)))


## 덮은 겹의 자리 middle 이 화면의 가운데에 오게 합니다.
func _frame(size: float, middle: Vector2) -> void:
	_scene.scale = Vector2.ONE * size
	_scene.position = (_scene.get_viewport_rect().size * 0.5 - middle * size).round()


## 창으로 드는 달빛 속에 떠다니는 먼지.
func _add_motes() -> void:
	var motes := CPUParticles2D.new()
	motes.position = ROOM + Vector2(536, 470)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(70, 120)
	motes.amount = 16
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.gravity = Vector2.ZERO
	motes.direction = Vector2(1, -0.4)
	motes.initial_velocity_min = 3.0
	motes.initial_velocity_max = 8.0
	motes.scale_amount_min = 2.0
	motes.scale_amount_max = 2.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(0.8, 0.9, 1.0, 0.0), Color(0.86, 0.93, 1.0, 0.55), Color(0.86, 0.93, 1.0, 0.45), Color(0.8, 0.9, 1.0, 0.0)])
	motes.color_ramp = ramp
	_scene.add_child(motes)


func _fall_asleep(run: int) -> bool:
	if not await town.wait(0.9, run, true):
		return false
	_lay("hero", "sleep")
	if not await town.wait(1.1, run, true):
		return false
	_lay("reed", "sleep")
	_fade(_black, 1.0, 2.4)
	Sound.stop_music(2.4)
	if not await town.wait(2.6, run, true):
		return false
	Sound.play("snore", -15.0, 0.0)      # 리드가 골았나 봅니다
	return await town.wait(2.0, run, true)


# --- 침대 ---

func _make_bed(who: String, parent: Node, at: Vector2, tint := Color.WHITE) -> void:
	var one := Sprite2D.new()
	one.centered = false
	one.position = at + Vector2(0, BED_FOOT)
	one.offset = Vector2(0, -BED_FOOT)
	one.modulate = tint
	parent.add_child(one)
	_beds[who] = one


## 침대의 모습을 바꿉니다: sleep, awake, sit(주인공이 벌떡 일어나 앉음), pillow(리드가 베개를 뒤집어씀).
func _lay(who: String, how: String) -> void:
	_beds[who].texture = load(ART % ("bed_%s_%s" % [who, how]))


# --- 새벽의 꿈과 아침 ---

func _start_dream(run: int) -> bool:
	for who: String in BEDS:
		_make_bed(who, world.people_layer(), ROOM + BEDS[who])
		_lay(who, "sleep")
	if world.guest:
		world.guest.position = ROOM + BEDS.reed + Vector2(90, 214)      # 말풍선이 베개 위에 뜨게. 몸은 보이지 않습니다
	town.gaze = Vector2(800, 520)
	world.cut_to(town.gaze)
	_make_dream()
	_black.modulate.a = 0.0
	_warmth = 0.0
	_loud = -19.0
	_forge = 0.0
	# 캄캄한 데서 망치 소리부터 들리고, 칠 때마다 조금씩 환해집니다
	if not await town.wait(BLOW * 1.6, run, true):
		return false
	create_tween().tween_property(self, "_warmth", 1.0, BLOW * 2.4)
	create_tween().tween_property(self, "_loud", -11.0, BLOW * 2.4)
	return await town.wait(BLOW * 3.4, run, true)


func _make_dream() -> void:
	_frame(world.scale_at(1.0), STAGE * 0.5)
	var dark := ColorRect.new()
	dark.color = Color("0a0506")
	dark.size = _scene.get_viewport_rect().size / _scene.scale
	dark.position = (STAGE - dark.size) * 0.5
	_scene.add_child(dark)
	var lamp := Flame.light(1.0, 1.0, Color.WHITE)
	for row: Array in [[Vector2(110, -14), 1300.0, Color("a8380c")], [Vector2(84, 0), 640.0, Color("ff8a2c")], [Vector2(46, 2), 240.0, Color("ffd98a")]]:
		var one := Sprite2D.new()
		one.texture = lamp.texture
		one.position = IRON + row[0]
		one.scale = Vector2.ONE * row[1] / 256.0
		one.modulate = row[2]
		one.material = CanvasItemMaterial.new()
		one.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_scene.add_child(one)
		_glow.append(one)
	lamp.free()
	_shadow("anvil", load(ART % "anvil_clean"), IRON + Vector2(33, 119), Vector2.ZERO, 1.05)
	_iron = ColorRect.new()
	_iron.position = IRON + Vector2(-16, -3)
	_iron.size = Vector2(46, 5)
	_iron.color = Color("ffe3a0")
	_scene.add_child(_iron)
	for who: String in PEOPLE:
		var row: Array = PEOPLE[who]
		_shadow(who, Figure.sheet(row[0], row[1]), row[2], Vector2(256, 256), 1.5)
	_sparks = CPUParticles2D.new()
	_sparks.position = IRON
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 1.0
	_sparks.amount = 22
	_sparks.lifetime = 0.7
	_sparks.direction = Vector2(0.1, -1)
	_sparks.spread = 70.0
	_sparks.initial_velocity_min = 120.0
	_sparks.initial_velocity_max = 330.0
	_sparks.gravity = Vector2(0, 620)
	_sparks.scale_amount_min = 2.0
	_sparks.scale_amount_max = 4.0
	_sparks.color = Color("ffc96a")
	_scene.add_child(_sparks)
	_paint_dream(0)      # 첫 장이 환하게 비치지 않게


## 불빛을 등진 그림자 하나. cell 이 있으면 시트에서 북동쪽을 보는 줄을 씁니다.
func _shadow(id: String, texture: Texture2D, at: Vector2, cell: Vector2, size: float) -> void:
	var one := Sprite2D.new()
	one.texture = texture
	one.centered = false
	one.position = at
	one.scale = Vector2.ONE * size
	if cell != Vector2.ZERO:
		one.region_enabled = true
		one.region_rect = Rect2(Vector2(0, cell.y * 3), cell)
		one.offset = -Figure.FOOT
	else:
		one.offset = -texture.get_size() * Vector2(0.5, 1.0)
	one.material = ShaderMaterial.new()
	one.material.shader = SILHOUETTE
	_scene.add_child(one)
	_dream[id] = one


## 망치질. 꿈속에서도, 깬 뒤의 창밖에서도 같은 박자로 이어집니다.
func _mind_forge(dt: float) -> void:
	var before := int(_forge / BLOW * 13.0)
	_forge = fmod(_forge + dt, BLOW)
	var frame := int(_forge / BLOW * 13.0)
	if before < HIT and frame >= HIT:
		Sound.play("anvil_hit", _loud, 0.02)
		_flash = 1.0
		if _sparks and _warmth > 0.25:
			_sparks.restart()
	_flash = maxf(0.0, _flash - dt * 2.6)
	if _dream.is_empty():
		return
	_paint_dream(frame)


func _paint_dream(frame: int) -> void:
	_dream.smith.region_rect.position.x = 256.0 * frame
	_dream.kid.region_rect.position.x = 256.0 * (int(town.age * 7.0) % Figure.frames("kid_sit", "swing"))
	var light := _warmth * (0.62 + 0.38 * _flash * _flash + 0.04 * sin(town.age * 9.0))
	for i in _glow.size():
		_glow[i].modulate.a = light * [0.75, 0.62, 0.55][i]
	for one: Sprite2D in _dream.values():
		(one.material as ShaderMaterial).set_shader_parameter("lit", light)
	_iron.modulate.a = clampf(light * 1.3, 0.0, 1.0)


func _wake(run: int) -> bool:
	_dawn.modulate.a = 0.0
	_fade(_dawn, 1.0, 1.5)
	if not await town.wait(1.6, run, true):
		return false
	_empty_scene()
	_loud = -17.0
	Sound.loop("morning_birds", -16.0, "dawn")
	_fade(_dawn, 0.0, 1.8)
	town.look(Vector2(800, 486), 2.6, 1.12)
	if not await town.wait(1.5, run, true):
		return false
	_lay("hero", "sit")
	var bed: Sprite2D = _beds.hero
	var foot := bed.position.y
	var hop := create_tween()
	hop.tween_property(bed, "position:y", foot - 7.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(bed, "position:y", foot, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sound.play("cloth_wipe", -10.0)
	if not await town.wait(1.1, run):
		return false
	_lay("reed", "pillow")
	Sound.play("cloth_wipe", -14.0)
	return await town.wait(0.35, run)


## 잠깐 어두워진 사이에 둘 다 일어나 옷을 챙겨 입습니다.
func _get_up(run: int) -> bool:
	_fade(_black, 1.0, 0.4)
	if not await town.wait(0.75, run, true):
		return false
	_clear()
	world.hero.visible = true
	town.look_back(0.01)
	_loud = -19.0
	_fade(_black, 0.0, 0.6)
	return await town.wait(0.3, run, true)


# --- 함께 쓰는 것 ---

func _fade(sheet: ColorRect, to: float, sec: float) -> void:
	sheet.create_tween().tween_property(sheet, "modulate:a", to, sec)


func _empty_scene() -> void:
	for one in _scene.get_children():
		one.queue_free()
	_dream.clear()
	_glow.clear()
	_sparks = null


func _clear() -> void:
	_empty_scene()
	for one: Sprite2D in _beds.values():
		if is_instance_valid(one):
			one.queue_free()
	_beds.clear()
