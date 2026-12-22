extends Node
## 홍보 영상에 쓸 장면을 세로 화면으로 연기합니다. 화면 틀과 안내, 배경음악은 뺍니다. 찍는 것은 --write-movie 가 합니다.
## 찍고 묶는 것은 tools/promo/make.sh 가 합니다. 장면을 더하려면 SCENES 에 한 줄을 넣습니다.

const SCENES := {
	"slam": {"sec": 2.2, "at": Vector2(890, 1800), "foes": [Vector2(74, -46), Vector2(112, -6), Vector2(78, 40)], "way": Vector2.RIGHT},
	"combo": {"sec": 3.6, "at": Vector2(960, 700), "foes": [Vector2(-130, -40), Vector2(120, -70), Vector2(10, -170), Vector2(150, 60)]},
	"roll": {"sec": 3.0, "at": Vector2(900, 1080), "foes": [Vector2(95, -20), Vector2(170, -110)]},
	"stairs": {"sec": 2.4, "walk": [Vector2(1235, 1985), Vector2(1212, 1660), Vector2(1190, 1500)]},
	"bridge": {"sec": 2.4, "walk": [Vector2(2040, 1770), Vector2(2170, 1768), Vector2(2500, 1832), Vector2(2650, 1840)]},
	"pickup": {"sec": 2.4, "walk": [Vector2(500, 1346), Vector2(430, 1340), Vector2(352, 1336)], "hud": true},
	"bag": {"sec": 2.6, "walk": [Vector2(352, 1336), Vector2(352, 1336)], "big": true},
	"cave": {"sec": 3.4, "walk": [Vector2(1800, 960), Vector2(1705, 610), Vector2(1600, 480), Vector2(1560, 440)]},
}

var world: Fight
var _scene := {}
var _id := ""
var _time := -0.1
var _leg := 1
var _tap := 0.0


func _ready() -> void:
	seed(5)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			_id = arg.trim_prefix("--scene=")
	_scene = SCENES[_id]


func _begin() -> void:
	Sound.music("")
	world.hud.visible = _scene.has("hud")
	world.coach.visible = false
	world.coach.done = {"walk": true, "roll": true, "bag": true}
	var hero := world.hero
	hero.safe = 0.0
	if _scene.has("walk"):
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)       # 걷는 장면에는 보초와 카메라 연출이 없습니다
		hero.position = _scene.walk[0]
		hero.facing = (_scene.walk[1] - _scene.walk[0]).normalized()
	else:
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)
		hero.position = _scene.at
		world.fighting = true
		for offset: Vector2 in _scene.foes:
			var foe := Bandit.new()
			foe.position = hero.position + offset
			world._sorted.add_child(foe)
			foe.setup(world, "sword")
			foe.awake = true
			foe.facing = -offset.normalized()
			foe.enter("warn" if _id == "roll" else "idle")
			world.foes.append(foe)
	if _scene.has("big"):
		# 가방 창은 세로 화면보다 넓어, 1080x1920 으로 그리고 맵만 두 배로 키웁니다
		world._camera.zoom = Vector2(2, 2)
		world.ending.zoom = 2.0
		world.hero.hp = 40.0
		world.hero.bag.add("potion")
		world.bag_window.scale = Vector2(1.36, 1.36)
		world.bag_window._face.set_anchors_preset(Control.PRESET_TOP_LEFT)
		world.bag_window._face.size = Vector2(1080, 1920) / 1.36
		_play_bag()
	if _id == "slam":
		hero.stage = 2
		hero._grace = 1.0
		hero.press("attack")
	world._camera.position = hero.position + Vector2(0, -50)


## 가방을 열고, 한 병을 마시고, E 칸에 넣습니다.
func _play_bag() -> void:
	await get_tree().create_timer(0.15).timeout
	world.bag_window.open()
	await get_tree().create_timer(0.55).timeout
	world.bag_window._use()
	await get_tree().create_timer(0.55).timeout
	_press(KEY_E)
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func _press(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame


func think(dt: float) -> Vector2:
	if _time < 0.0:
		_time = 0.0
		_begin()
	_time += dt
	_tap -= dt
	if _time > _scene.sec:
		get_tree().quit()
	var hero := world.hero
	match _id:
		"stairs", "bridge", "pickup", "cave":
			var goal: Vector2 = _scene.walk[_leg]
			if hero.position.distance_to(goal) < 14.0:
				_leg += 1
				if _leg >= _scene.walk.size():
					_leg -= 1
					return Vector2.ZERO
			return (goal - hero.position).normalized()
		"slam":
			return _scene.way * 0.01
		"roll":
			if _time > 0.34 and _time < 0.40:
				hero.press("roll")
				return Vector2(0.9, 0.45).normalized()
	var target: Bandit
	for foe in world.foes:
		if foe.can_be_hit() and (target == null or Rules.span(foe.position - hero.position) < Rules.span(target.position - hero.position)):
			target = foe
	if target == null or _time < 0.4:
		return Vector2.ZERO
	var to := target.position - hero.position
	if Rules.span(to) < 112.0:
		if _tap <= 0.0:
			_tap = 0.08
			hero.press("attack")
		return to.normalized() * 0.01
	return to.normalized()
