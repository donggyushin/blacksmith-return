extends Node
## 시작 화면의 시험. 그림마다 사진을 찍고, 설정 창에서 소리의 크기를 바꿔 보고, "시작하기"를 눌러 게임이 열리는지 봅니다.
##   ./game/tests/godot.sh --behind --path game -- --title --shots=<폴더> [--styles=<그림 폴더>]

var title: Title


func _ready() -> void:
	var shots := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	await _wait(1.6)
	if title._items[0] != get_viewport().gui_get_focus_owner():
		return _end("FAIL 시작하기가 골라져 있지 않음", 1)
	for i in maxi(title._styles.size(), 1):
		title._show_style(i)
		await _wait(0.4)
		if shots != "":
			get_viewport().get_texture().get_image().save_png(shots.path_join("title_%d.png" % (i + 1)))
	if not await _settings(shots):
		return
	var enter := InputEventAction.new()
	enter.action = "ui_accept"
	enter.pressed = true
	Input.parse_input_event(enter)
	await _wait(0.1)
	enter = enter.duplicate()
	enter.pressed = false
	Input.parse_input_event(enter)
	await _wait(2.5)
	if not get_tree().current_scene is Fight:
		return _end("FAIL 게임이 열리지 않음", 1)
	if Sound.music_id != "skye_cuillin":
		return _end("FAIL 산속 음악으로 바뀌지 않음 " + Sound.music_id, 1)
	_end("OK", 0)


## 설정 창: 열고, 키와 마우스로 바꾸고, 닫으면 저장되는지.
func _settings(shots: String) -> bool:
	var panel := title._settings
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	if not panel.visible:
		return _wrong("설정이 열리지 않음")
	await _tap(KEY_DOWN)
	for i in 4:
		await _tap(KEY_LEFT)
	if Sound.levels != {"all": 10, "music": 6, "effects": 10}:
		return _wrong("←→ 로 배경음악만 바뀌지 않음 %s" % Sound.levels)
	if absf(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music")) - 0.36) > 0.01 or Sound._music.bus != &"Music":
		return _wrong("배경음악의 크기가 실제로 줄지 않음")
	var track := panel._track(2)
	await _click(track.position + Vector2(track.size.x * 0.3, 8))
	if Sound.levels.effects != 3:
		return _wrong("마우스로 효과음이 바뀌지 않음 %s" % Sound.levels)
	if shots != "":
		await _wait(0.2)
		get_viewport().get_texture().get_image().save_png(shots.path_join("settings.png"))
	await _click(track.position + Vector2(-10, 8))
	if not AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")):
		return _wrong("0 인데 효과음이 꺼지지 않음")
	await _tap(KEY_DOWN)      # 전체 화면은 고른 줄에서 Enter 로, 마우스로, 어디서나 F11 로 바뀝니다
	await _tap(KEY_ENTER)
	if not Screen.full() or not panel.visible:
		return _wrong("전체 화면이 켜지지 않음")
	if shots != "":
		await _wait(0.2)
		get_viewport().get_texture().get_image().save_png(shots.path_join("settings_full.png"))
	await _click(panel._switch().get_center())
	if Screen.full():
		return _wrong("마우스로 전체 화면이 꺼지지 않음")
	await _tap(KEY_F11)
	await _tap(KEY_F11)
	if Screen.full() or not panel.visible:
		return _wrong("F11 로 전체 화면을 켰다 끄지 못함")
	await _tap(KEY_ESCAPE)
	if panel.visible or get_viewport().gui_get_focus_owner() != title._items[1]:
		return _wrong("Esc 로 닫고 설정 단추로 돌아오지 않음")
	for kind: String in Sound.levels:
		Sound.set_level(kind, 10)
	Sound.load_levels()
	if Sound.levels != {"all": 10, "music": 6, "effects": 0}:
		return _wrong("저장한 값이 돌아오지 않음 %s" % Sound.levels)
	DirAccess.remove_absolute(Sound.TEST_FILE)
	Sound.load_levels()
	await _tap(KEY_UP)
	if get_viewport().gui_get_focus_owner() != title._items[0]:
		return _wrong("시작하기로 돌아가지 않음")
	return true


func _wrong(text: String) -> bool:
	_end("FAIL " + text, 1)
	return false


func _tap(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(0.06)


## at 은 창 안(1280x720 기준)의 자리.
func _click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = get_viewport().get_screen_transform() * at
		event.global_position = event.position
		Input.parse_input_event(event)
		await _wait(0.06)


func _exit_tree() -> void:
	DirAccess.remove_absolute(Save.path())      # 게임이 열리며 저장한 것


func _wait(sec: float) -> Signal:
	return get_tree().create_timer(sec).timeout


func _end(text: String, code: int) -> void:
	print("TITLE " + text)
	get_tree().quit(code)
