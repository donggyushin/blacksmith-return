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
	_key(KEY_SPACE, true)
	await _frames(2)
	_check("공격 도중 구르기로 끊는다", world.hero.state == "roll" and world.hero.safe > 0.0)
	_key(KEY_SPACE, false)
	await _frames(40)
	var here := world.hero.position
	await _tap(KEY_R)
	_check("싸우는 중에는 R 이 듣지 않는다", world.hero.position == here)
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
