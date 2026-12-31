extends Node
## 전체 화면. F11 이나 설정 창(ui/settings.gd)에서 켜고 끄며, 고른 것은 다음에 켤 때도 그대로입니다.
## 내려받은 Windows 판은 처음부터 전체 화면으로 열립니다. 창으로 열리면 1280x720 이라 요즘 화면에서는 작습니다.
## 시험에서는 창을 건드리지 않고 켠 셈만 치며, 플레이어의 설정 파일을 읽지도 고치지도 않습니다.

const FULL := [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

var _testing := OS.has_environment("BLACKSMITH_TEST") or DisplayServer.get_name() == "headless"
var _pretend := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _testing:
		return
	var file := ConfigFile.new()
	file.load(Sound.FILE)
	if file.get_value("screen", "full", OS.has_feature("template") and OS.has_feature("windows")):
		_apply(true)


## 설정 창이 입력을 모두 가져가는 동안에도 듣도록, 눌린 키를 여기서 직접 봅니다.
func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("full"):
		fill(not full())


## 지금 전체 화면인지. macOS 의 초록 단추처럼 게임 밖에서 바꾼 것도 맞게 읽습니다.
func full() -> bool:
	return _pretend if _testing else DisplayServer.window_get_mode() in FULL


func fill(on: bool) -> void:
	_apply(on)
	if _testing:
		return
	var file := ConfigFile.new()
	file.load(Sound.FILE)
	file.set_value("screen", "full", on)
	if file.save(Sound.FILE) != OK:
		push_warning("설정을 저장하지 못했습니다: " + Sound.FILE)


func _apply(on: bool) -> void:
	_pretend = on
	if not _testing:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
