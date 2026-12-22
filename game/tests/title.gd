extends Node
## 시작 화면의 시험. 그림마다 사진을 찍고, "시작하기"를 눌러 게임이 열리는지 봅니다.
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


func _wait(sec: float) -> Signal:
	return get_tree().create_timer(sec).timeout


func _end(text: String, code: int) -> void:
	print("TITLE " + text)
	get_tree().quit(code)
