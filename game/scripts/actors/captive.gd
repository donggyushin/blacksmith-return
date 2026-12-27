class_name Captive
extends Node2D
## 감방 바닥에 앉은 우두머리. 걷지도 싸우지도 않고, 고개를 들거나(look) 덴 손을 들어 봅니다(hand).
## 그림은 assets/characters/chief_flail/ 의 sit(고개를 숙인 채 숨쉬기), sit_look(고개 들기), sit_up(든 채 숨쉬기), sit_hand(손 들기), sit_gaze(든 손을 보며 숨쉬기)이고
## 남쪽만 있습니다(tools/art/chief_sit_sheets.py). position 은 앞으로 뻗은 발끝이 닿는 바닥입니다.

const BREATH := 4.0       # 숨 쉬는 그림을 1초에 넘기는 장
const MOVE := 8.0         # 고개나 손을 드는 그림을 1초에 넘기는 장
const HIPS := Vector2(0, -34)      # 발끝에서, 바닥에 앉은 엉덩이까지
## 자세마다 [드는 그림, 든 채 숨 쉬는 그림].
const POSES := {"look": ["sit_look", "sit_up"], "hand": ["sit_hand", "sit_gaze"]}

var figure := Figure.new()
var facing := Vector2.DOWN
var head := 202.0         # 발끝에서 치켜든 머리의 꼭대기까지
## 지금 취했거나 취하러 가는 자세: bow(고개를 숙임), look, hand.
var pose := "bow"
var _moves: Array = []    # 자세를 바꾸며 틀 그림들 [그림, 거꾸로인지]
var _t := 0.0


func setup(kind: String) -> void:
	add_child(figure)
	figure.setup(kind, true)
	figure.foot = Chief.FOOT
	figure.zoom = Chief.ZOOM
	_show()


## what 자세로 천천히 바꿉니다. 들고 있던 고개나 손은 먼저 내립니다.
func turn(what: String) -> void:
	if what == pose:
		return
	_moves = []
	if POSES.has(pose):
		_moves.append([POSES[pose][0], true])
	if POSES.has(what):
		_moves.append([POSES[what][0], false])
	pose = what
	_t = 0.0


## 처음 모습(고개를 숙임)으로 바로 되돌립니다.
func reset() -> void:
	pose = "bow"
	_moves = []
	_t = 0.0
	_show()


func _process(delta: float) -> void:
	_t += delta
	if not _moves.is_empty() and _t * MOVE >= figure.columns(_moves[0][0]):
		_moves.remove_at(0)
		_t = 0.0
	_show()


func _show() -> void:
	if _moves.is_empty():
		var still: String = POSES[pose][1] if POSES.has(pose) else "sit"
		figure.show_frame(still, int(_t * BREATH) % figure.columns(still), Vector2.DOWN)
		return
	var last := figure.columns(_moves[0][0]) - 1
	var frame := mini(int(_t * MOVE), last)
	figure.show_frame(_moves[0][0], last - frame if _moves[0][1] else frame, Vector2.DOWN)


func _draw() -> void:
	draw_set_transform(HIPS, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 66.0, Color(0.03, 0.02, 0.05, 0.42))


## 말풍선이 말하는 사람이 살아 있는지 물을 때 씁니다(Actor 와 같은 이름).
func alive() -> bool:
	return true
