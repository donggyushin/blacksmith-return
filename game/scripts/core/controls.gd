extends Node
## 키와 버튼을 "행동"에 잇는 유일한 곳입니다. 다른 코드는 키 이름을 읽지 않고 행동 이름만 씁니다(기획서 8장).

const KEYS := {
	"left": [KEY_A, KEY_LEFT],
	"right": [KEY_D, KEY_RIGHT],
	"up": [KEY_W, KEY_UP],
	"down": [KEY_S, KEY_DOWN],
	"attack": [KEY_J],
	"roll": [KEY_SPACE, KEY_SHIFT],
	"slot_1": [KEY_Q],
	"slot_2": [KEY_E],
	"bag": [KEY_I, KEY_TAB],
	"restart": [KEY_R],
	"pause": [KEY_ESCAPE],
}

## 마지막 공격이 가리키는 도구(마우스)에서 왔는지. 그때만 가리킨 쪽으로 벱니다.
var pointing := false


func _enter_tree() -> void:
	for action: String in KEYS:
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	for pair: Array in [["ui_up", KEY_W], ["ui_down", KEY_S]]:
		var event := InputEventKey.new()
		event.physical_keycode = pair[1]
		InputMap.action_add_event(pair[0], event)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", click)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		pointing = event is InputEventMouseButton


func move() -> Vector2:
	return Input.get_vector("left", "right", "up", "down")
