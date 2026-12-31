extends Node
## 키와 버튼을 "행동"에 잇는 유일한 곳입니다. 다른 코드는 키 이름을 읽지 않고 행동 이름만 씁니다(기획서 8장).

const KEYS := {
	"left": [KEY_LEFT],
	"right": [KEY_RIGHT],
	"up": [KEY_UP],
	"down": [KEY_DOWN],
	"attack": [KEY_Q, MOUSE_BUTTON_LEFT],
	"swap": [KEY_A, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN],      # 지닌 무기를 바꿔 듭니다. 임시 키라, 이 줄만 고치면 화면의 칸과 안내 창의 글자까지 바뀝니다
	"skill_1": [KEY_W],      # 달아오른 대검의 불을 풉니다(불의 대검을 든 동안)
	"skill_2": [KEY_E],      # 리드를 부릅니다(함께 싸우는 곳에서만. tandem.gd)
	"skill_3": [KEY_R],      # 아직 없는 기술입니다. 키의 자리만 잡아 두었고, 게임은 이 행동을 읽지 않습니다
	"roll": [KEY_SPACE, KEY_SHIFT],
	"slot_1": [KEY_1],
	"slot_2": [KEY_2],
	"bag": [KEY_I, KEY_TAB],
	"map": [KEY_M],
	"hint": [KEY_H],         # 퍼즐(나룻배)에서 막혔을 때 한 단계씩 듣는 힌트
	"restart": [KEY_R],      # 끝 화면에서만 읽으므로 기술 키와 겹쳐도 됩니다
	"pause": [KEY_ESCAPE],
	"full": [KEY_F11],       # 전체 화면(core/screen.gd)
}

const WHEEL := [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
const WHEEL_REST := 0.25      # 휠은 한 번 굴려도 여러 칸이 잇달아 들어옵니다. 이만큼 쉬었다가 굴린 첫 칸만 한 번 누른 것으로 칩니다

## 마지막 공격이 가리키는 도구(마우스)에서 왔는지. 그때만 가리킨 쪽으로 벱니다.
var pointing := false
var _wheel := {}              # 휠의 칸 → 행동
var _wheel_still := INF       # 휠이 멈춰 있던 시간


func _enter_tree() -> void:
	for action: String in KEYS:
		InputMap.add_action(action)
		for code: int in KEYS[action]:
			if code in WHEEL:
				_wheel[code] = action
			elif code < KEY_SPACE:      # 마우스의 버튼. 자판의 키는 모두 이보다 큰 값입니다
				var click := InputEventMouseButton.new()
				click.button_index = code as MouseButton
				InputMap.action_add_event(action, click)
			else:
				var event := InputEventKey.new()
				event.physical_keycode = code as Key
				InputMap.action_add_event(action, event)


func _process(delta: float) -> void:
	_wheel_still += delta


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		pointing = event is InputEventMouseButton
	if event is InputEventMouseButton and event.pressed and _wheel.has(event.button_index):
		if _wheel_still > WHEEL_REST:
			Input.action_press(_wheel[event.button_index])
			Input.action_release(_wheel[event.button_index])
		_wheel_still = 0.0


## 그 행동의 키를 화면에 적을 이름. 표에 적힌 첫째 키입니다.
func label(action: String) -> String:
	return OS.get_keycode_string(KEYS[action][0])


func move() -> Vector2:
	return Input.get_vector("left", "right", "up", "down")
