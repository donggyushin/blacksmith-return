extends Node
## 진짜 키와 마우스 입력이 행동까지 이어지는지 봅니다.
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --keys

var world: Fight
var _failed := 0
var _shots := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	await _frames(40)
	_check("처음에는 안내가 없다", world.coach.now == "")
	await _frames(150)
	_check("가만히 있으면 걷는 법을 알려 준다", world.coach.now == "walk")
	if _shots != "":
		await _shot("coach_walk")
	var before := world.hero.position
	_key(KEY_UP, true)
	await _frames(20)
	_key(KEY_UP, false)
	_check("위 화살표로 위로 걷는다", world.hero.position.y < before.y - 60.0)
	_check("걸으면 안내가 사라진다", world.coach.now == "")
	await _frames(5)
	var where := world.hero.position
	_key(KEY_W, true)
	_key(KEY_J, true)
	await _frames(10)
	_key(KEY_W, false)
	_key(KEY_J, false)
	_check("옛 키(W, J)로는 걷지도 베지도 않는다", world.hero.position.distance_to(where) < 1.0 and world.hero.state == "idle")
	_check("기술 키(W, E, R)의 자리가 잡혀 있다", InputMap.has_action("skill_1") and InputMap.has_action("skill_2") and InputMap.has_action("skill_3"))
	for stage in Rules.SWORD.size():
		_key(KEY_Q, true)
		_key(KEY_Q, false)
		await _frames(4)
		_check("Q %d번째는 %d단" % [stage + 1, stage + 1], world.hero.state == "attack" and world.hero.stage == stage)
		await _frames(int(Rules.SWORD[stage].next * 60.0) - 2)
	await _frames(60)
	_check("쉬면 idle 로 돌아온다", world.hero.state == "idle")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(1200, 330)
	click.global_position = click.position
	Input.parse_input_event(click)
	await _frames(2)
	_check("마우스 왼쪽으로 1단부터 공격한다", world.hero.state == "attack" and world.hero.stage == 0)
	var let_go: InputEventMouseButton = click.duplicate()
	let_go.pressed = false
	Input.parse_input_event(let_go)
	_key(KEY_SPACE, true)
	await _frames(2)
	_check("공격 도중 구르기로 끊는다", world.hero.state == "roll" and world.hero.safe > 0.0)
	_key(KEY_SPACE, false)
	await _frames(40)
	var here := world.hero.position
	var seen: Array[int] = []
	_key(KEY_Q, true)
	for i in 110:
		await _frames(1)
		if world.hero.state == "attack" and (seen.is_empty() or seen[-1] != world.hero.stage):
			seen.append(world.hero.stage)
	_check("Q 를 누르고 있으면 1~4단을 되풀이한다 %s" % [seen], seen.slice(0, 5) == [0, 1, 2, 3, 0])
	_key(KEY_SPACE, true)
	await _frames(3)
	_key(KEY_SPACE, false)
	_check("누른 채로도 구를 수 있다", world.hero.state == "roll")
	await _frames(40)
	_check("구른 뒤 누르고 있으면 다시 벤다", world.hero.state == "attack")
	_key(KEY_Q, false)
	await _frames(70)
	_check("떼면 멈춘다", world.hero.state == "idle")
	here = world.hero.position
	await _tap(KEY_R)
	# 도적에게 맞아 밀릴 수 있으므로, 처음 자리로 돌아갔는지로 봅니다.
	_check("싸우는 중에는 R 이 듣지 않는다 %s → %s, 체력 %d, %s" % [here, world.hero.position, world.hero.hp, world.hero.state],
		world.hero.position.distance_to(here) < 60.0 and here.distance_to(Vector2(960, 2360)) > 100.0)
	await _bag()
	await _map()
	await _tap(KEY_ESCAPE)
	_check("Esc 로 멈춘다", get_tree().paused and world.menu.visible)
	var stopped := world.clock
	await _frames(20)
	_check("멈춘 동안 시간이 가지 않는다", world.clock == stopped)
	if _shots != "":
		await _shot("pause")
	await _tap(KEY_SPACE)
	_check("Space 로 계속하기를 골라도 구르지 않는다", not get_tree().paused and world.hero.state != "roll")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	_check("멈춤 화면에서 설정을 연다", world.menu._settings.visible and get_tree().paused)
	await _tap(KEY_LEFT)
	_check("설정에서 전체 소리를 줄인다", Sound.levels.all == 9)
	if _shots != "":
		await _shot("pause_settings")
	await _tap(KEY_RIGHT)
	await _tap(KEY_ESCAPE)
	_check("Esc 는 설정만 닫고 멈춤 화면은 남는다", not world.menu._settings.visible and world.menu.visible and get_tree().paused)
	await _tap(KEY_ESCAPE)
	_check("Esc 를 다시 누르면 이어진다", not get_tree().paused and not world.menu.visible)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	_check("처음부터를 고르면 처음 자리로 간다", not get_tree().paused and world.hero.position == Vector2(960, 2360))
	await _assist()
	world.over = true
	world.ending.play()
	await _frames(360)
	_check("끝 장면이 나아간다 (%s)" % world.ending.beat, world.ending.beat not in ["", "quiet", "smile"])
	world.hero.bag.add("map")
	await _tap(KEY_M)
	_check("장면이 나오는 동안에는 지도가 펼쳐지지 않는다", not world.map_window.visible and not get_tree().paused)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await _frames(240)
	_check("끝 장면 도중에도 처음부터 할 수 있다", world.ending.beat == "" and not world.over and world.hud.visible \
		and world.hero.position == Vector2(960, 2360) and world.sky.color == Fight.DUSK)
	await _swap()
	await _heat()
	print("INPUT OK" if _failed == 0 else "INPUT FAIL %d" % _failed)
	get_tree().quit(_failed)


## M 으로 여닫는 지도. 지도를 얻기 전이나 다른 것이 나와 있는 동안에는 펼쳐지지 않습니다.
func _map() -> void:
	var window := world.map_window
	await _tap(KEY_M)
	_check("지도를 얻기 전에는 M 을 눌러도 아무 일도 없다", not window.visible and not get_tree().paused)
	world.hero.bag.add("map")
	var health := world.hero.hp
	for round: Array in [["대화가 나오는 동안", func(on: bool) -> void: world.dialog.say("hero", "……") if on else world.dialog.close()],
			["적을 비추는 동안", func(on: bool) -> void: world.cinema.busy = on], ["맵을 넘어가는 동안", func(on: bool) -> void: world.passage.busy = on],
			["쓰러져 있는 동안", func(on: bool) -> void: world.hero.hp = 0.0 if on else health]]:
		round[1].call(true)
		await _tap(KEY_M)
		_check("%s에는 펼쳐지지 않는다" % round[0], not window.visible and not get_tree().paused)
		round[1].call(false)
	for key: Key in [KEY_I, KEY_ESCAPE]:
		await _tap(key)
		await _tap(KEY_M)
		_check("%s 열려 있는 동안에는 펼쳐지지 않는다" % ("가방이" if key == KEY_I else "멈춤 화면이"), get_tree().paused and not window.visible)
		await _tap(key)
	await _tap(KEY_M)
	var stopped := world.clock
	_check("지도를 얻으면 M 으로 펼쳐지고 게임이 멈춘다", window.visible and get_tree().paused)
	await _frames(12)
	if _shots != "":
		await _shot("map_unroll")
	await _frames(70)
	_check("지금 있는 곳만 표시된다", window.map._marks.map(func(sign_: Dictionary) -> String: return sign_.name) == ["도적 소굴"] and window.map._marks[0].here and window.map._roads.is_empty() and window.map._spread == 1.0)
	if _shots != "":
		await _shot("map")
	await _tap(KEY_I)
	_check("펼친 동안에는 시간이 가지 않고 가방도 열리지 않는다", world.clock == stopped and window.visible and not world.bag_window.visible)
	await _tap(KEY_M)
	_check("M 을 다시 누르면 접히고 이어진다", not window.visible and not get_tree().paused)
	await _tap(KEY_M)
	await _tap(KEY_ESCAPE)
	_check("Esc 는 지도만 접는다", not window.visible and not world.menu.visible and not get_tree().paused)
	await _tap(KEY_ESCAPE)
	_check("그 뒤의 Esc 는 멈춤 화면을 연다", world.menu.visible)
	await _tap(KEY_ESCAPE)
	world.hero.bag.take("map")


## 공격을 누르면 가까운 적 쪽으로 돌아서는지. 한 명만 주인공의 왼쪽에 세워 두고 봅니다.
func _assist() -> void:
	var hero := world.hero
	var foe := world.foes[0]
	for round: Array in [["가만히 서서 누르면 뒤의 적에게 돌아서서 벤다", 0, true], ["적과 반대쪽을 누르고 있으면 누른 쪽으로 벤다", KEY_RIGHT, false],
			["옆(아래)을 누르고 있으면 가까운 적에게 돌아선다", KEY_DOWN, true]]:
		await _frames(50)
		hero.position = Vector2(960, 2200)
		hero.facing = Vector2.RIGHT
		hero.safe = 9.0
		foe.position = hero.position + Vector2(-110, 0)
		foe.hp = 60.0
		if round[1] != 0:
			_key(round[1], true)
		_key(KEY_Q, true)
		_key(KEY_Q, false)
		await _frames(8)
		if round[1] != 0:
			_key(round[1], false)
		_check("%s (본 쪽 %s, 적 체력 %d)" % [round[0], hero.facing, foe.hp], (hero.facing.x < -0.8 and foe.hp < 60.0) == round[2])


## 무기를 바꾸는 A 와 마우스 휠. 휠은 한 번 굴려도 여러 칸이 잇달아 들어옵니다.
func _swap() -> void:
	var hero := world.hero
	await _tap(KEY_A)
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	await _frames(20)
	_check("무기가 하나뿐이면 A 와 휠은 아무 일도 하지 않는다", hero.held == "sword" and hero.state == "idle")
	hero.own("great")
	_key(KEY_A, true)
	_key(KEY_A, false)
	await _frames(2)
	_check("A 를 누르면 바로 바뀐다", hero.held == "great")
	await _tap(KEY_A)
	_check("다시 누르면 되돌아온다", hero.held == "sword")
	_key(KEY_A, true)
	await _frames(40)
	_key(KEY_A, false)
	_check("누르고 있어도 한 번만 바뀐다", hero.held == "great")
	for round: Array in [["위로", MOUSE_BUTTON_WHEEL_UP, "sword"], ["아래로", MOUSE_BUTTON_WHEEL_DOWN, "great"]]:
		for i in 6:
			_wheel(round[1])
			await _frames(i % 3)
		await _frames(20)
		_check("휠을 %s 굴리면 여러 칸이 들어와도 한 번만 바뀐다" % round[0], hero.held == round[2])
	_key(KEY_A, true)      # 같은 프레임에 누른 공격이 묻히지 않습니다
	_key(KEY_Q, true)
	_key(KEY_A, false)
	_key(KEY_Q, false)
	await _frames(2)
	_check("A 와 Q 를 함께 누르면 바꿔 든 무기로 벤다", hero.held == "sword" and hero.state == "attack" and hero.stage == 0)
	await _frames(60)
	_key(KEY_Q, true)
	await _frames(12)
	await _tap(KEY_A)
	await _frames(30)
	_check("Q 를 누른 채 바꾸면 바꿔 든 무기로 이어 벤다", hero.held == "great" and hero.state == "attack")
	_key(KEY_Q, false)
	await _frames(70)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_A)
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	await _frames(6)
	await _tap(KEY_ESCAPE)
	await _frames(20)
	_check("멈춘 동안 누른 것은 듣지 않는다", hero.held == "great" and not get_tree().paused)
	await _tap(KEY_A)
	hero.owned.erase("great")


func _wheel(way: MouseButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = way
		event.pressed = down
		Input.parse_input_event(event)


## 불의 대검을 들려 주고 W 를 누릅니다. 다 달아올랐을 때만 불이 풀려야 합니다.
func _heat() -> void:
	var hero := world.hero
	_check("평범한 칼에는 불을 푸는 칸이 없다", not hero.has_fire())
	hero.wield_great()
	await _tap(KEY_W)
	_check("다 달아오르기 전에는 W 를 눌러도 불이 풀리지 않는다 (열 %.2f)" % hero.heat, hero.state == "idle" and hero.ablaze <= 0.0)
	hero.warm(1.0)
	_key(KEY_Q, true)      # 베는 도중에 눌러도 끊고 바로 풉니다
	_key(KEY_Q, false)
	await _frames(6)
	_key(KEY_W, true)
	_key(KEY_W, false)
	await _frames(3)
	_check("다 달아오르면 베는 도중에도 W 로 불을 푼다", hero.state == "release" and hero.safe > 0.0)
	await _frames(40)
	_check("불을 풀면 대검이 불탄다 (남은 불 %.1f초)" % hero.ablaze, hero.ablaze > 6.0 and hero.heat <= 0.0 and hero.state == "idle")


func _bag() -> void:
	var bag := world.hero.bag
	_check("회복약 세 개를 들고 시작하고 1 칸에 들어 있다", bag.count("potion") == 3 and bag.quick[0] == "potion")
	world.hero.hp = 100.0
	await _tap(KEY_1)
	_check("체력이 가득하면 회복약이 줄지 않는다", bag.count("potion") == 3)
	world.hero.hp = 30.0
	world.hero.safe = 5.0
	await _tap(KEY_1)
	_check("1 로 마시면 체력이 차고 하나 줄어든다", world.hero.hp == 75.0 and bag.count("potion") == 2)
	await _tap(KEY_I)
	_check("I 로 가방이 열리고 게임이 멈춘다", world.bag_window.visible and get_tree().paused)
	await _tap(KEY_2)
	_check("2 를 누르면 2 칸으로 옮겨진다", bag.quick[1] == "potion" and bag.quick[0] == "")
	if _shots != "":
		await _shot("bag")
	await _tap(KEY_ENTER)
	_check("가방에서 Enter 로 마신다", world.hero.hp == 100.0 and bag.count("potion") == 1)
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	_check("빈 칸에서는 아무 일도 없다", bag.count("potion") == 1)
	await _tap(KEY_ESCAPE)
	_check("Esc 는 가방만 닫는다", not world.bag_window.visible and not world.menu.visible and not get_tree().paused)
	world.hero.hp = 30.0
	world.hero.safe = 5.0
	await _tap(KEY_2)
	_check("옮긴 2 칸으로 마신다. 다 쓰면 0 개", world.hero.hp == 75.0 and bag.count("potion") == 0)
	bag.add("potion")
	_check("다시 얻으면 같은 2 칸에서 쓸 수 있다", bag.quick == (["", "potion"] as Array[String]) and bag.count("potion") == 1)
	world.hero.hp = 100.0


func _shot(id: String) -> void:
	await _frames(10)
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join(id + ".png"))


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _tap(code: Key) -> void:
	_key(code, true)
	await _frames(2)
	_key(code, false)
	await _frames(6)


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failed += 1
