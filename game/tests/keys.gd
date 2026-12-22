extends Node
## 진짜 키와 마우스 입력이 행동까지 이어지는지 봅니다.
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --keys

var world: Fight
var _failed := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _frames(40)
	var before := world.hero.position
	_key(KEY_W, true)
	await _frames(20)
	_key(KEY_W, false)
	_check("W 로 위로 걷는다", world.hero.position.y < before.y - 60.0)
	await _frames(5)
	for stage in Rules.SWORD.size():
		_key(KEY_J, true)
		_key(KEY_J, false)
		await _frames(4)
		_check("J %d번째는 %d단" % [stage + 1, stage + 1], world.hero.state == "attack" and world.hero.stage == stage)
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
	_key(KEY_J, true)
	for i in 110:
		await _frames(1)
		if world.hero.state == "attack" and (seen.is_empty() or seen[-1] != world.hero.stage):
			seen.append(world.hero.stage)
	_check("J 를 누르고 있으면 1~4단을 되풀이한다 %s" % [seen], seen.slice(0, 5) == [0, 1, 2, 3, 0])
	_key(KEY_SPACE, true)
	await _frames(3)
	_key(KEY_SPACE, false)
	_check("누른 채로도 구를 수 있다", world.hero.state == "roll")
	await _frames(40)
	_check("구른 뒤 누르고 있으면 다시 벤다", world.hero.state == "attack")
	_key(KEY_J, false)
	await _frames(70)
	_check("떼면 멈춘다", world.hero.state == "idle")
	here = world.hero.position
	await _tap(KEY_R)
	# 도적에게 맞아 밀릴 수 있으므로, 처음 자리로 돌아갔는지로 봅니다.
	_check("싸우는 중에는 R 이 듣지 않는다 %s → %s, 체력 %d, %s" % [here, world.hero.position, world.hero.hp, world.hero.state],
		world.hero.position.distance_to(here) < 60.0 and here.distance_to(Vector2(960, 2360)) > 100.0)
	await _tap(KEY_ESCAPE)
	_check("Esc 로 멈춘다", get_tree().paused and world.menu.visible)
	var stopped := world.clock
	await _frames(20)
	_check("멈춘 동안 시간이 가지 않는다", world.clock == stopped)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join("pause.png"))
	await _tap(KEY_SPACE)
	_check("Space 로 계속하기를 골라도 구르지 않는다", not get_tree().paused and world.hero.state == "idle")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_ESCAPE)
	_check("Esc 를 다시 누르면 이어진다", not get_tree().paused and not world.menu.visible)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_S)
	await _tap(KEY_ENTER)
	_check("처음부터를 고르면 처음 자리로 간다", not get_tree().paused and world.hero.position == Vector2(960, 2360))
	world.over = true
	world.ending.play()
	await _frames(360)
	_check("끝 장면이 나아간다 (%s)" % world.ending.beat, world.ending.beat not in ["", "quiet", "smile"])
	await _tap(KEY_ESCAPE)
	await _tap(KEY_S)
	await _tap(KEY_ENTER)
	await _frames(240)
	_check("끝 장면 도중에도 처음부터 할 수 있다", world.ending.beat == "" and not world.over and world.hud.visible \
		and world.hero.position == Vector2(960, 2360) and world.sky.color == Fight.DUSK)
	print("INPUT OK" if _failed == 0 else "INPUT FAIL %d" % _failed)
	get_tree().quit(_failed)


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
