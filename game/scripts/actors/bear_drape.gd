class_name BearDrape
extends Figure
## 곰의 등에 걸친 토비의 빨간 담요. 싸우는 곰(actors/bear.gd)과 이야기의 곰(world/bear_scene.gd)이 함께 씁니다.
## 그림은 tools/art/bear_sheets.py 가 묶습니다: drape 는 선 곰(stand)의 여덟 방향 위에, drape_low 는 언덕과 엎드린 곰 위에 그대로 겹치는 담요만의 그림입니다.
## 다른 자세에서는 담요가 걸리는 등의 점(back.json)이 선 모습에서 옮겨 간 만큼 함께 옮깁니다.

const BACK := "res://assets/characters/bear/back.json"
const LOW := {"hill": 0, "lie": 1}      # 누운 모습과, 그 위에 겹치는 drape_low 의 장
const FLAP := 0.12                      # 달리는 바람에 자락이 펄럭이는 한 장의 초

static var _points := {}                # 동작 → 줄 → 장 → [x, y]


## body 와 같은 크기로 그리게 맞춥니다.
func wear(body: Figure) -> void:
	setup("bear", true)
	zoom = body.zoom
	foot = body.foot


## body 의 지금 그림 위에 얹습니다. flutter 는 달리고 있는지, clock 은 흐르는 시간(초)입니다.
func lay(body: Figure, flutter: bool, clock: float) -> void:
	transform = body.transform
	if LOW.has(body.shown[0]):
		show_frame("drape_low", LOW[body.shown[0]], Vector2.DOWN)
		return
	show_frame("drape", int(clock / FLAP) % 2 if flutter else 0, body._facing)
	position += body.transform.basis_xform(spot(body, body.shown[0], body.shown[1], body.shown[2]) - spot(body, "stand", body.shown[1], 0))


## 담요가 걸리는 등의 점. body 의 안쪽 자리(발이 0, 0)입니다.
static func spot(body: Figure, motion: String, row: int, frame: int) -> Vector2:
	if _points.is_empty():
		_points = JSON.parse_string(FileAccess.get_file_as_string(BACK))
	var rows: Array = _points[motion]
	var line: Array = rows[mini(row, rows.size() - 1)]
	var at: Array = line[mini(frame, line.size() - 1)]
	return (Vector2(at[0], at[1]) - body.foot - Vector2.ONE * (Figure.cell("bear", motion) - Figure.CELL) * 0.5) * body.zoom
