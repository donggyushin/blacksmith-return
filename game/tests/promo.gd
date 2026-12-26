extends Node
## 홍보 영상에 쓸 장면을 세로 화면으로 연기합니다. 화면 틀과 안내, 배경음악은 뺍니다. 찍는 것은 --write-movie 가 합니다.
## 찍고 묶는 것은 tools/promo/make.sh 가 합니다. 장면을 더하려면 SCENES 에 한 줄을 넣습니다.

static var SCENES := {
	"slam": {"sec": 2.2, "at": Vector2(890, 1800), "foes": [Vector2(74, -46), Vector2(112, -6), Vector2(78, 40)], "way": Vector2.RIGHT},
	"combo": {"sec": 3.6, "at": Vector2(960, 700), "foes": [Vector2(-130, -40), Vector2(120, -70), Vector2(10, -170), Vector2(150, 60)]},
	"roll": {"sec": 3.0, "at": Vector2(900, 1080), "foes": [Vector2(95, -20), Vector2(170, -110)]},
	"stairs": {"sec": 2.4, "walk": [Vector2(1235, 1985), Vector2(1212, 1660), Vector2(1190, 1500)]},
	"bridge": {"sec": 2.4, "walk": [Vector2(2040, 1770), Vector2(2170, 1768), Vector2(2500, 1832), Vector2(2650, 1840)]},
	"pickup": {"sec": 2.4, "walk": [Vector2(500, 1346), Vector2(430, 1340), Vector2(352, 1336)], "hud": true},
	"bag": {"sec": 2.6, "walk": [Vector2(352, 1336), Vector2(352, 1336)], "big": true},
	"cave": {"sec": 3.4, "walk": [Vector2(1800, 960), Vector2(1705, 610), Vector2(1600, 480), Vector2(1560, 440)]},
	# 2일차. route 는 동굴에서 들키지 않는 길(ghost)이나 그냥 뛰는 길(rush)의 [이름, 몇 번째 점부터], stab 은 [보초 번호, 주인공이 다가올 쪽]
	"strike": {"sec": 2.8, "stab": [7, Vector2(-270, 0)]},
	"stab": {"sec": 2.4, "stab": [2, Vector2(220, 0)]},
	"guards": {"sec": 4.0, "stand": Vector2(1790, 920)},
	"shout": {"sec": 3.0, "stand": Vector2(1582, 660), "go": Vector2.UP},
	"first": {"sec": 4.6, "path": [Vector2(620, 1290), Vector2(620, 1010), Vector2(690, 900), Vector2(745, 800)]},
	"room": {"sec": 4.9, "route": ["ghost", 312]},
	"hide": {"sec": 3.0, "route": ["ghost", 120]},
	"caught": {"sec": 3.4, "route": ["rush", 24]},
	# 3일차. 모두 공터(den)에서 찍습니다. duel 은 우두머리와 싸우고(값은 처음 체력의 비율), finish 는 불이 붙으면 곧 이겨 그 뒤의 연출까지 갑니다.
	# unveil 은 졸개를 모두 물리친 뒤의 등장 연출입니다. 대화 창은 세로 화면보다 넓어 숨기고, 말은 봇이 넘깁니다
	"brawl": {"sec": 6.4, "at": Vector2(1010, 1010), "foes": [Vector2(-120, -50), Vector2(125, -60), Vector2(0, -160), Vector2(140, 70), Vector2(-130, 80), Vector2(20, 190), Vector2(-210, -150)]},
	"temp": {"sec": 9.0, "duel": 1.0},
	"duel": {"sec": 10.0, "duel": 1.0},
	"blaze": {"sec": 14.0, "duel": 0.515},
	"unveil": {"sec": 12.0, "unveil": Vector2(1300, 1120)},
	"over": {"sec": 46.0, "duel": 0.515, "finish": true},
	# 4일차. 감옥에서 눈을 떠 리드가 문을 열어 주고, 가방 없이 떠나려다 불려 세워져 가방을 챙겨 다시 떠납니다.
	# 대화 창은 세로 화면보다 넓어 숨기고, 말은 봇이 넘깁니다. 단계가 바뀔 때마다 몇째 장인지 적어 둡니다(PROMO ...)
	"jail": {"sec": 44.0, "jail": true},
	# 5일차. creep 은 맨손으로 새 굴을 숨어 가고, vouch 는 그냥 뛰다 들켜 리드가 둘러댑니다. great 는 대검(--great)으로 네 단을 이어 치고,
	# tumble 은 대검을 든 채 이쪽저쪽으로 구릅니다. 졸개는 쓰러지지 않고 주인공은 맞지 않습니다(tough)
	"creep": {"sec": 23.0, "route": ["ghost", 0]},
	"vouch": {"sec": 18.0, "route": ["rush", 0]},
	"great": {"sec": 14.0, "tough": true, "at": Vector2(1010, 1010), "foes": [Vector2(-130, -50), Vector2(135, -60), Vector2(0, -150), Vector2(140, 80), Vector2(-140, 80), Vector2(10, 150)]},
	"tumble": {"sec": 7.0, "tough": true, "at": Vector2(960, 1010), "foes": [Vector2(190, -80), Vector2(-190, 90)]},
	# 6일차. 모두 돌아온 공터(den_back)입니다. lure 와 grasp 는 리드가 보초의 등을 돌려 놓는 사이에 숨어들어 대검을 쥐기까지의 같은 연기이고(watch 는 숨어들기 전에 카메라가 볼 자리), guards4(--fight=1)는
	# 보초들이 깨어나지 않던 판에서 넷을 쓰러뜨리고 멍하니 서 있습니다. 나머지(--fight=2)는 철퇴를 든 우두머리와의 싸움이고, flail 에 적은 공격만 되풀이합니다(비우면 평소대로).
	# 공격이 시작될 때마다 몇째 장인지 적어 두고(PROMO ...), short.py 가 그것을 보고 자를 자리를 찾습니다. eye 는 두 사람을 놓을 화면의 세로 자리(0~1)입니다
	"lure": {"sec": 60.0, "lure": true, "watch": Vector2(1300, 780)},
	"grasp": {"sec": 60.0, "lure": true},
	"guards4": {"sec": 13.0, "wait": 1.7, "still": Vector2(1330, 1290)},
	"opening": {"sec": 16.0, "flail": "", "eye": 0.47, "boss": Vector2(1300, 1010), "from": Vector2(0, 250)},
	"flail": {"sec": 30.0, "flail": "", "eye": 0.63, "boss": Vector2(1300, 1010), "from": Vector2(0, 300)},
	"throw": {"sec": 8.0, "flail": "throw", "eye": 0.63, "boss": Vector2(1330, 1150), "from": Vector2(40, 330)},
	"whirl": {"sec": 8.0, "flail": "whirl", "eye": 0.63, "boss": Vector2(1300, 1010), "from": Vector2(-60, 200)},
	"ride": {"sec": 8.0, "flail": "ride", "eye": 0.63, "boss": Vector2(1330, 1130), "from": Vector2(-60, 380)},
	"fend": {"sec": 8.0, "flail": "fend", "eye": 0.63, "boss": Vector2(1330, 1190), "from": Vector2(0, 120)},
}

var world: Fight
var _scene := {}
var _id := ""
var _time := -0.1
var _leg := 1
var _tap := 0.0
var _pro: Node            # 우두머리와 싸우는 솜씨는 시험 봇(tests/chief.gd)의 것을 빌립니다
var _read := 0.0
var _stage := ""
var _route: Array[Vector2] = []
var _rest := 0.0
var _frame := 0
var _moves := 0


func _ready() -> void:
	seed(5)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			_id = arg.trim_prefix("--scene=")
	_scene = SCENES[_id]


func _begin() -> void:
	Sound.music("")
	if _scene.has("jail"):      # 눈을 뜨는 연출이 화면 틀을 숨기고 끝나면 다시 보입니다
		world.coach.visible = false
		world.coach.done = {"walk": true, "roll": true, "bag": true}
		return
	world.hud.visible = _scene.has("hud")
	world.coach.visible = false
	world.coach.done = {"walk": true, "roll": true, "bag": true}
	var hero := world.hero
	hero.safe = 0.0
	if _scene.has("lure"):
		pass
	elif _scene.has("still"):
		hero.position = _scene.still
	elif _scene.has("flail"):
		_pro = load("res://tests/flail.gd").new()
		_pro.set("world", world)
		var boss = world.call("chief")
		world._seen[world.fight] = true      # 우두머리를 비추는 연출 없이 곧바로 싸웁니다
		world.fighting = true
		boss.awake = true
		boss.only = _scene.flail
		boss.set("_pause", 0.5)
		boss.position = _scene.boss
		hero.position = boss.position + _scene.from
		hero.facing = Vector2.UP
	elif _scene.has("route"):
		var from: int = _scene.route[1]
		hero.position = Fight._point(world._data[_scene.route[0]][from])
		for foe: Bandit in world.foes:
			foe.set("_watch_t", from * 0.1)       # 보초도 그 순간에 보던 쪽을 봅니다
	elif _scene.has("stab"):
		hero.position = Fight._point(world._data.fights[0].enemies[_scene.stab[0]].slice(1, 3)) + _scene.stab[1]
		hero.facing = -_scene.stab[1].normalized()
	elif _scene.has("path"):
		_scene.walk = _scene.path       # 보초를 남겨 둔 채 걷습니다
		hero.position = _scene.path[0]
	elif _scene.has("stand"):
		hero.position = _scene.stand
	elif _scene.has("duel"):
		_pro = load("res://tests/chief.gd").new()
		_pro.set("world", world)
		var boss = world.call("chief")
		boss.hp = Rules.CHIEF.hp * _scene.duel
		hero.position = boss.position + Vector2(0, 250)
	elif _scene.has("unveil"):
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)       # 졸개를 모두 물리친 것으로 칩니다
		world._data.fights[1].erase("talk")
		world.fighting = true
		hero.position = _scene.unveil
		hero.facing = Vector2.UP
	elif _scene.has("walk"):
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
	world._camera.position = hero.position + Vector2(0, -50) if not _scene.has("flail") else _both()


## 가방을 열고, 한 병을 마시고, 2 칸에 넣습니다.
func _play_bag() -> void:
	await get_tree().create_timer(0.15).timeout
	world.bag_window.open()
	await get_tree().create_timer(0.55).timeout
	world.bag_window._use()
	await get_tree().create_timer(0.55).timeout
	_press(KEY_2)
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
	_frame += 1
	if _scene.has("tough"):
		hero.hp = Rules.HERO.hp
		hero.safe = 1.0
		for foe in world.foes:
			foe.hp = 9000.0
	if _scene.has("jail"):
		return _jail(dt)
	if _scene.has("unveil"):
		return Vector2.ZERO
	if _scene.has("duel"):
		return _duel(dt)
	if _scene.has("flail"):
		return _flail(dt)
	if _scene.has("lure"):
		return _lure()
	match _id:
		"tumble":
			if hero.roll_wait() <= 0.0 and hero.state == "idle" and _time > 0.4:
				_leg += 1
				hero.press("roll")
				return Vector2.from_angle([0.0, PI, PI / 4.0, PI * 1.25, PI / 2.0, -PI / 2.0, PI * 0.75, -PI / 4.0][_leg % 8])
			return Vector2.ZERO
		"strike", "stab":
			var guard: Bandit
			for foe in world.foes:
				if foe.number == _scene.stab[0]:
					guard = foe
			if guard == null or not guard.alive() or hero.state != "idle" and hero.state != "walk":
				return Vector2.ZERO
			var way := guard.position - hero.position
			if way.length() < 74.0:
				hero.press("attack")
				return way.normalized() * 0.01
			return way.normalized()
		"room", "hide", "caught", "creep", "vouch":
			var route: Array = world._data[_scene.route[0]]
			var at: float = _scene.route[1] + _time * 10.0
			var next := Fight._point(route[mini(int(at), route.size() - 1)]).lerp(Fight._point(route[mini(int(at) + 1, route.size() - 1)]), at - int(at))
			if not world.fighting:
				return ((next - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)
		"guards":
			return Vector2.ZERO
		"shout":
			if not world.fighting:
				return _scene.go
		"guards4":
			world.ending.look = hero.position + Vector2(0, -150)      # 아래쪽의 벽 대신 보초들이 보이게 합니다
		"stairs", "bridge", "pickup", "cave", "first":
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
	if _scene.has("still") and world.foes.all(func(f: Bandit) -> bool: return not f.alive()):
		_mark("alone")
	if target == null or _time < _scene.get("wait", 0.4):
		return Vector2.ZERO
	var to := target.position - hero.position
	if Rules.span(to) < 112.0:
		if _tap <= 0.0:
			_tap = 0.08
			hero.press("attack")
		return to.normalized() * 0.01
	return to.normalized()


## 우두머리와 싸웁니다. 예전 판에서도 찍으므로, 그때 없던 것(대화 창, 불)은 있는지 물어보고 씁니다.
func _duel(dt: float) -> Vector2:
	var hero := world.hero
	var boss = world.call("chief")
	var talk = world.get("dialog")
	_quiet()
	if talk != null:
		talk.visible = false
		_read = _read + dt if talk.showing() != "" and talk.full() else 0.0
		if _read > 0.7:
			_read = 0.0
			talk.press()
	if world.over or boss == null:
		return Vector2.ZERO
	if _scene.has("finish") and boss.burning and boss.state != "ignite" and boss.hp > 30.0:
		boss.hp = 30.0
	if not world.fighting:
		return (boss.position - hero.position).normalized()
	_pro.set("_tap", _pro.get("_tap") - dt)
	return _pro.call("_play", boss)


## 철퇴를 든 우두머리와 싸웁니다. 읽고 피하는 솜씨는 tests/flail.gd 의 것이고, 주인공은 쓰러지지 않습니다.
func _flail(dt: float) -> Vector2:
	var hero := world.hero
	var boss = world.call("chief")
	_quiet()
	hero.hp = Rules.HERO.hp
	if boss == null or not boss.alive():
		return Vector2.ZERO
	if boss.moves_done != _moves:
		_moves = boss.moves_done
		print("PROMO %s %d" % [boss.move, _frame])
	world.ending.look = world._camera.position.lerp(_both(), 1.0 - exp(-6.0 * dt))
	world._camera.position = world.ending.look
	_pro.set("_tap", _pro.get("_tap") - dt)
	return _pro.call("_play", boss)


## 세로 화면에 우두머리와 주인공을 함께 담는 카메라의 자리. 둘 다 담지 못할 만큼 멀면 주인공이 먼저입니다.
func _both() -> Vector2:
	var hero := world.hero
	var boss: Vector2 = world.call("chief").position
	var room := get_viewport().get_visible_rect().size
	var look := Vector2((boss.x + hero.position.x) * 0.5, (boss.y - 200.0 + hero.position.y + 20.0) * 0.5 - (_scene.eye - 0.5) * room.y)
	return look.clamp(hero.position - Vector2(room.x * 0.5 - 70.0, room.y * 0.46), hero.position + Vector2(room.x * 0.5 - 70.0, room.y * 0.25))


## 돌아온 공터: 어귀에서 리드가 보초들의 등을 돌려 놓기를 기다렸다가 den.py 가 찾은 길로 숨어들고, 잠시 머뭇거리다 대검을 쥡니다.
func _lure() -> Vector2:
	var hero := world.hero
	var lure = world.get("lure")
	var grasp = world.get("grasp")
	_quiet()
	_rest -= get_process_delta_time()
	if _scene.has("watch") and grasp.beat == "":
		world._camera.position = _scene.watch if _stage == "" else world._camera.position.lerp(hero.position + Vector2(0, 60), 0.035)
		world.ending.look = world._camera.position
	if grasp.beat != "":
		if _stage != grasp.beat:
			_mark(grasp.beat)
			_rest = 1.2
		if grasp.beat == "wait" and _rest <= 0.0:
			grasp.press()
		return Vector2.ZERO
	if _stage == "rise":
		return Vector2.ZERO
	if _stage == "" and lure.on:
		_mark("sneak")
		_leg = _frame
	if _stage == "sneak":
		var route: Array = world._data.ghost
		var at := (_frame - _leg) / 6.0
		var i := mini(int(at), route.size() - 1)
		var next := Fight._point(route[i]).lerp(Fight._point(route[mini(i + 1, route.size() - 1)]), at - int(at))
		return ((next - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)
	var here := Fight._point(world._data.lead[0])
	return ((here - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0) if hero.position.y < here.y - 130.0 or world.guest._next > 0 else Vector2.ZERO


## 게임의 곡은 영상의 음악과 겹치므로 끕니다.
func _quiet() -> void:
	var tune = Sound.get("_music")
	if tune != null:
		tune.stream_paused = true


func _mark(stage: String) -> void:
	if _stage != stage:
		_to(stage, [], 0.0)


## 감옥: 말을 넘기며 눈을 뜨는 연출을 보고, 문으로 나가 서쪽으로 가다 불려 세워지고, 돌아가 가방을 챙겨 다시 떠납니다.
func _jail(dt: float) -> Vector2:
	var hero := world.hero
	var talk := world.dialog
	talk.visible = false
	if talk.open and not talk.passed:
		_read += dt
		if _read > 0.34:
			_read = 0.0
			talk.press()
	if world.over or world.ending.beat != "":
		return Vector2.ZERO
	var data: Dictionary = world._data
	var gap: Array = data.door.gap
	var door := Vector2((gap[0] + gap[2]) * 0.5, (gap[1] + gap[3]) * 0.5)
	var edge := Vector2(data.pack.edge[0], data.pack.edge[1])
	var out: Array[Vector2] = [door + Vector2(0, -34), door + Vector2(0, 66), Vector2(700, 900), Vector2(390, 920), edge + Vector2(20, 0)]
	_rest -= dt
	match _stage:
		"":
			_to("free", [], 0.7)
		"free":
			if _rest <= 0.0:
				_to("leave", out, 0.0)
		"leave":
			if world.speech.showing().has(data.pack.ask):
				_to("asked", [], 1.5)
		"asked":
			if _rest <= 0.0:
				_to("fetch", [Vector2(700, 900), door + Vector2(0, 66), door + Vector2(0, -34), Vector2(data.pack.at[0], data.pack.at[1])], 0.0)
		"fetch":
			if world.packed:
				_to("packed", [], 1.0)
		"packed":
			if _rest <= 0.0:
				_to("go", out, 0.0)
	while _route.size() > 1 and hero.position.distance_to(_route[0]) < 16.0:
		_route.remove_at(0)
	return (_route[0] - hero.position).normalized() if not _route.is_empty() and hero.position.distance_to(_route[0]) > 4.0 else Vector2.ZERO


func _to(stage: String, route: Array, rest: float) -> void:
	_stage = stage
	_rest = rest
	_route.assign(route)
	print("PROMO %s %d" % [stage, _frame])
