class_name BodyFire
extends Node2D
## 적의 몸에 붙은 불꽃(주인공의 불, Rules.HERO_FIRE). 덴 적이 지금 타고 있는 것이 한눈에 보이게 합니다.
## 큰 불꽃은 몸의 뒤에서 어깨 너머와 허리 옆으로 솟고, 작은 불꽃은 다리께에서 몸의 앞에 붙습니다. 동작과 예고를 가리지 않게 가슴과 팔 앞에는 두지 않습니다.

const CATCH := 0.10        # 불이 다 붙기까지
const FADE := 0.40         # 꺼지기까지
## 불꽃마다 [가로 자리, 밑동의 높이, 반 폭, 키, 쓰러져 누웠을 때의 가로 자리]. 모두 몸의 키(Actor.head)에 대한 비율입니다.
## 여섯째 값을 더하면 옆을 볼 때(오른쪽)의 가로 자리이고, 몸을 돌리는 만큼 그리로 옮겨 갑니다(큰 괴물의 등).
const BEHIND := [[-0.13, 0.60, 0.075, 0.36, -0.30], [0.12, 0.64, 0.08, 0.40, 0.28], [-0.20, 0.26, 0.09, 0.42, -0.10], [0.20, 0.29, 0.095, 0.46, 0.10]]
const FRONT := [[-0.13, -0.01, 0.055, 0.19, -0.20], [0.12, 0.01, 0.06, 0.22, 0.19]]
const FLAT := 0.07         # 누운 몸에서 불꽃 밑동의 높이
const SHORT := 0.62        # 누운 몸에서 불꽃이 낮아지는 정도

var _who: Actor
var _back := Node2D.new()      # 몸의 뒤에 그릴 불꽃
var _flames: Array[Flame] = []
var _rows: Array = []
var _power := 0.0
var _down := 0.0               # 누운 정도 0~1


## who 의 몸에 붙입니다. who 에게 그림(figure)을 넣은 뒤에 부릅니다. where 는 [몸의 뒤에 그릴 것, 앞에 그릴 것]입니다.
func wear(who: Actor, where := [BEHIND, FRONT]) -> void:
	_who = who
	_rows = where[0] + where[1]
	who.add_child(_back)
	who.move_child(_back, 0)
	who.add_child(self)
	for row: Array in _rows:
		var flame := Flame.column(Vector2.ZERO, row[2] * who.head, row[3] * who.head)
		(_back if _flames.size() < where[0].size() else self).add_child(flame)
		_flames.append(flame)
	_place()


## burning 이면 타오르고 아니면 잦아듭니다. jolt(0~1)는 방금 덴 만큼 솟구치는 정도, lying 은 쓰러져 누웠는지입니다.
func follow(burning: bool, jolt: float, lying: bool, dt: float) -> void:
	if not burning and _power <= 0.0:
		return
	_power = move_toward(_power, 1.0 if burning else 0.0, dt / (CATCH if burning else FADE))
	_down = move_toward(_down, 1.0 if lying else 0.0, dt * 6.0)
	for flame in _flames:
		flame.power = _power * (1.0 + 0.55 * jolt) * lerpf(1.0, SHORT, _down)
	_place()


func _place() -> void:
	visible = _power > 0.0
	_back.visible = visible
	position.y = -_who.air
	_back.position.y = -_who.air
	for i in _flames.size():
		var row: Array = _rows[i]
		var x: float = row[0] if row.size() < 6 else lerpf(row[0], row[5] * signf(_who.facing.x), absf(_who.facing.x))
		_flames[i].position = Vector2(x, -row[1]).lerp(Vector2(row[4], -FLAT), _down) * _who.head
		_flames[i].set_process(visible)
