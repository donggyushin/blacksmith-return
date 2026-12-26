extends Node
## 키와 버튼을 "행동"에 잇는 유일한 곳입니다. 다른 코드는 키 이름을 읽지 않고 행동 이름만 씁니다(기획서 8장).

const KEYS := {
	"left": [KEY_LEFT],
	"right": [KEY_RIGHT],
	"up": [KEY_UP],
	"down": [KEY_DOWN],
	"attack": [KEY_Q],
	"skill_1": [KEY_W],      # 달아오른 대검의 불을 풉니다(불의 대검을 든 동안)
	# 나머지 기술은 아직 없습니다. 키의 자리만 잡아 둔 것이고, 게임은 아직 이 행동을 읽지 않습니다.
	"skill_2": [KEY_E],
	"skill_3": [KEY_R],
	"roll": [KEY_SPACE, KEY_SHIFT],
	"slot_1": [KEY_1],
	"slot_2": [KEY_2],
	"bag": [KEY_I, KEY_TAB],
	"restart": [KEY_R],      # 끝 화면에서만 읽으므로 기술 키와 겹쳐도 됩니다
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
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", click)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		pointing = event is InputEventMouseButton


func move() -> Vector2:
	return Input.get_vector("left", "right", "up", "down")
