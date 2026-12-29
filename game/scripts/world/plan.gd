class_name Plan
extends CanvasLayer
## 굴을 나온 아침, 두 사람이 지도를 펴고 갈 길을 고르는 장면(기획서 4.7.3 의 2, 3번). 맵 json 의 plan(tools/art/terrain.py 의 BACK)을 읽습니다.
## 눈부신 바깥으로 걸어 나와 한마디 → 지도가 화면 가득 펼쳐지고, 말에 맞춰 표시가 꽂히고 점선이 찍힘 → 길을 정하면 주인공의 표시가 그 길로 떠나고, 어두워지며 다음 맵(to)으로 넘어갑니다.
## 대사의 셋째 칸에 적힌 일은 그 말을 하는 동안 지도에서 일어납니다(_show). 말을 서둘러 넘겨도 표시와 길은 빠짐없이 찍힙니다.
## 카메라와 검은 띠는 Ending 의 것을 빌려 쓰고, 지도는 WorldMap 이 그립니다. 이 맵의 땅은 저녁에 칠한 것이라 아침 빛(morning.gdshader)도 여기서 덮습니다.

const MORNING := preload("res://assets/shaders/morning.gdshader")
const DAZZLE := 1.9        # 눈부신 바깥에 눈이 익는 시간
const NEAR := 1.4          # 굴에서 막 나올 때와
const FAR := 1.0           # 다 나와 둘러볼 때의 카메라 크기
const RUSH := 250.0        # 먼저 뛰어나오는 주인공과
const STROLL := 165.0      # 뒤따라 걸어 나오는 동행의 빠르기
const JOY := 0.34          # 기뻐서 한 번 뛰는 시간
const LEAP := 20.0         # 뛰는 높이
const BIRDS := -13.0
const OPEN := 0.7          # 지도가 펼쳐지는 시간

var world: Fight
## 지금의 마디: out(걸어 나옴), air(한마디), map(지도를 봄), leave(표시가 떠남), gone(다음 맵으로). 비어 있으면 이 장면이 아닙니다. 시험이 읽습니다.
var beat := ""
var map := WorldMap.new()
var _run := 0
var _road: Array[Vector2] = []      # 주인공이 걸어 나갈 길
var _light := CanvasLayer.new()
var _morning := ColorRect.new()
var _motes: CPUParticles2D
var _glare: Tween


func _ready() -> void:
	layer = 5
	_light.layer = 1
	_light.visible = false
	add_child(_light)
	_morning.material = ShaderMaterial.new()
	_morning.material.shader = MORNING
	map.visible = false
	for part: Array in [[_light, _morning], [self, map]]:
		part[1].set_anchors_preset(Control.PRESET_FULL_RECT)
		part[1].mouse_filter = Control.MOUSE_FILTER_IGNORE
		part[0].add_child(part[1])


func stop() -> void:
	if beat == "":
		return
	_run += 1
	beat = ""
	_road.clear()
	map.clear()
	map.visible = false
	_light.visible = false
	_motes.queue_free()
	world.hero.figure.position = Vector2.ZERO
	Sound.stop_loop()


func _exit_tree() -> void:
	if beat != "":
		Sound.stop_loop()


func play(scene: Dictionary) -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var guest := world.guest
	var stage := world.ending
	beat = "out"
	world.over = true
	hero.heat = 0.0
	hero.facing = Vector2.DOWN
	guest.following = false      # 제 걸음으로 정해진 자리까지 갑니다
	if hero.bag.count("map") == 0:      # 방에 지도를 놓기 전의 기록에서 이어 온 판입니다
		hero.bag.add("map")
	WorldMap.picture()
	_dawn(Fight._point(scene.hero))
	stage.open(0.0)
	stage.zoom = NEAR
	stage.look = hero.position + Vector2(0, -40)
	world.cut_to(stage.look)
	# 1. 눈부신 바깥. 주인공이 먼저 뛰어나오고, 동행은 걸어서 뒤따릅니다
	if not await _wait(0.75, run):
		return
	_road = world.way_to(hero.position, Fight._point(scene.hero))
	stage.drift(FAR, 2.4)
	stage.look = _between(Fight._point(scene.hero), Fight._point(scene.mate))
	if not await _wait(0.45, run):
		return
	guest.dash(Fight._point(scene.mate), STROLL)
	var left := 3.0
	while (not _road.is_empty() or guest.dashing()) and left > 0.0:
		await get_tree().process_frame
		if run != _run:
			return
		left -= _beat()
	beat = "air"
	hero.facing = Vector2(0.35, 1.0).normalized()
	guest.facing = Vector2(-0.8, 0.6).normalized()
	for line: Array in scene.talk:
		var what: String = line[2] if line.size() > 2 else ""
		if what == "open":
			world.dialog.close()
			beat = "map"
			map.visible = true
			map.unroll(OPEN)
			if not await _wait(OPEN, run):
				return
			_light.visible = false      # 지도가 다 덮었습니다
			map.lift(covered(), 0.5)
		elif what != "":
			_show(what)
		elif beat == "air":
			_leap(run)
		if not await _say(line, run):
			return
	# 2. 길이 정해졌습니다. 다 찍힌 점선을 따라 표시가 먼저 떠나고, 그 위로 어두워집니다
	world.dialog.close()
	while map.busy():
		await get_tree().process_frame
		if run != _run:
			return
	beat = "leave"
	map.lift(0.0, 0.8)
	map.focus(Atlas.PLACES.frontier.at, 1.9, 2.1)
	map.travel("ferry", Atlas.PLACES.frontier.at, 1.7)
	if not await _wait(1.35, run):
		return
	beat = "gone"
	Sound.stop_loop(0.6)
	world.passage._go(scene.to)


## 말하는 동안 지도에서 일어나는 일. 다가가는 자리는 대화 창에 가리지 않는 곳의 가운데에 옵니다.
func _show(what: String) -> void:
	match what:
		"here":
			map.mark("den", true)
			map.focus(Vector2(0.34, 0.62), 1.0, 1.4)
		"lake":
			map.mark("lake", false, 0.6)
			map.focus(Vector2(0.47, 0.38), 1.0, 1.24)
		"village":
			map.mark("village", false, 0.25)
		"detour":
			map.trace("detour", 1.9, 0.3)
			map.focus(Vector2(0.37, 0.735), 1.1, 1.62)
		"ferry":
			map.ring("ferry", 0.7)
			map.focus(Atlas.PLACES.ferry.at, 0.9, 2.3)
		"woods":
			map.focus(Vector2(0.33, 0.66), 1.2, 1.9)
		"go":
			map.rub("detour", 0.45)
			map.trace("ferry", 1.5, 0.45)
			map.focus(Vector2(0.37, 0.65), 0.9, 1.75)


func _say(line: Array, run: int) -> bool:
	world.dialog.say(line[0], line[1])
	while not world.dialog.passed:
		await get_tree().process_frame
		if run != _run:
			return false
	return true


func _process(_delta: float) -> void:
	if beat == "":
		return
	var hero := world.hero
	while not _road.is_empty() and hero.position.distance_to(_road[0]) < 9.0:
		_road.remove_at(0)
	world.ending.walk = (_road[0] - hero.position).normalized() * RUSH / Rules.HERO.speed if not _road.is_empty() else Vector2.ZERO
	if _light.visible:
		var seen := world.shown()
		_morning.material.set_shader_parameter("from", seen.position)
		_morning.material.set_shader_parameter("span", seen.size)


## 신이 나서 제자리에서 두 번 뜁니다.
func _leap(run: int) -> void:
	for i in 2:
		var t := 0.0
		while t < JOY:
			await get_tree().process_frame
			if run != _run:
				return
			t += _beat()
			world.hero.figure.position.y = -roundf(LEAP * sin(clampf(t / JOY, 0.0, 1.0) * PI))
		Sound.play("map_pin", -16.0)


## 아침이 됩니다. at 둘레의 공기에는 볕을 받은 꽃가루가 떠다닙니다.
func _dawn(at: Vector2) -> void:
	_light.visible = true
	_morning.material.set_shader_parameter("glare", 1.0)
	if _glare:
		_glare.kill()
	_glare = create_tween()
	_glare.tween_interval(0.35)
	_glare.tween_method(func(much: float) -> void: _morning.material.set_shader_parameter("glare", much), 1.0, 0.0, DAZZLE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	Sound.loop("morning_birds", BIRDS)
	_motes = CPUParticles2D.new()
	_motes.position = at + Vector2(-120, -130)
	_motes.z_index = 20
	_motes.amount = 110
	_motes.lifetime = 7.0
	_motes.preprocess = 7.0
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = get_viewport().get_visible_rect().size * 0.5 / world.scale_at(FAR)
	_motes.direction = Vector2(1.0, 0.25)
	_motes.spread = 40.0
	_motes.gravity = Vector2.ZERO
	_motes.initial_velocity_min = 9.0
	_motes.initial_velocity_max = 26.0
	_motes.scale_amount_min = 2.0
	_motes.scale_amount_max = 5.0
	var glow := Gradient.new()
	glow.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	var gold := Color(0.78, 0.50, 0.14)      # 아침 빛을 거치면 밝은 금빛이 됩니다
	glow.colors = PackedColorArray([Color(gold, 0.0), Color(gold, 0.8), Color(gold, 0.6), Color(gold, 0.0)])
	_motes.color_ramp = glow
	world.add_child(_motes)


## 화면의 아래에서 대화 창과 이름표가 가리는 높이.
func covered() -> float:
	return map.size.y - world.dialog.place().position.y + 20.0


## 두 사람의 머리부터 발까지가 검은 띠와 대화 창 사이에 들어오는, 다 물러났을 때(FAR)의 카메라의 자리.
func _between(one: Vector2, two: Vector2) -> Vector2:
	var body := (one + two) * 0.5 + Vector2(0, -world.hero.head * 0.5)
	var clear := (Cinema.BAR + world.dialog.place().position.y - 20.0) * 0.5      # 이름표가 창 위로 20px 나와 있습니다
	return body + Vector2(0, (get_viewport().get_visible_rect().size.y * 0.5 - clear) / world.scale_at(FAR))


## 멈춤 화면에서는 흐르지 않는, 한 프레임의 시간.
func _beat() -> float:
	return 0.0 if get_tree().paused else get_process_delta_time()


func _wait(sec: float, run: int) -> bool:
	await get_tree().create_timer(sec, false).timeout
	return run == _run
