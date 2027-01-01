class_name Hem
extends Node2D
## 걸을 자리의 가장자리에 심은 덤불과 바위, 눈 둔덕. 땅의 바로 위, 사람의 밑에 깔립니다.
## 기획자가 "걸을 수 있는 길이랑 못걷는 길이 똑같이 생긴 경우가 있어"라고 해서(2027-01-01) 정한 약속, "트인 땅은 걸을 수 있고, 못 가는 데는 꼭 무엇인가가 막고 있다"를 지키려고 tools/art/hems.py 가 자리를 정해 assets/hems/<땅의 이름>.json 에 적습니다. 손으로 고치지 않습니다.
## 몸을 막는 것은 예전 그대로 걸을 자리의 그림(_walk.png)이고, 이것은 왜 막혔는지를 보여 주는 그림일 뿐입니다. 걸을 자리를 가리지 않게 심으므로, 사람이 늘 이 위에 그려져도 앞뒤가 어긋나지 않습니다.
## 모두 한 장의 그림에서 오려 그리고 높이 STRIP 의 띠마다 노드 하나라, 수백 개를 심어도 화면에 걸친 띠만 한두 번에 그려집니다. 같은 땅을 쓰는 맵(마을의 낮과 밤)은 표도 함께 씁니다.

const DIR := "res://assets/hems/%s"
const STRIP := 640.0
const SHADE := preload("res://assets/shaders/hem_shade.gdshader")

## 꽃이 빽빽해 밑에 깔면 가려지는 데에서, 물건들 사이에 앞뒤가 맞게 세운 것들. 없으면 비어 있습니다.
var stood := Node2D.new()
## 심은 것이 땅에 길게 눕히는 그림자(첫눈 언덕). 땅에 구운 그림자와 같은 것으로 보이게 땅의 바로 위, 물과 발자국의 밑에 깝니다. 묶음의 그림에 둥근 그림자가 들어 있는 땅에서는 비어 있습니다.
var shade := Node2D.new()


static func _path(data: Dictionary, tail: String) -> String:
	return DIR % (str(data.get("picture", "")).get_basename() + tail)


## 그 맵에 심은 것의 표. part 가 "_shade" 이면 그 그림자의 표입니다. 없으면 비어 있습니다.
static func table(data: Dictionary, part := "") -> Dictionary:
	var path := _path(data, part + ".json")
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}


## 로딩 화면이 미리 읽어 둘 그림.
static func files(data: Dictionary) -> Array[String]:
	var hem := table(data)
	var out: Array[String] = []
	if not hem.is_empty():
		out.append(DIR % (hem.sheet + ".png"))
	if not table(data, "_shade").is_empty():
		out.append(_path(data, "_shade.png"))
	return out


## among 은 사람과 물건이 앞뒤로 정렬되는 노드입니다.
func setup(data: Dictionary, among: Node2D) -> void:
	_cast(data)
	var hem := table(data)
	var sheet: Texture2D = load(DIR % (hem.sheet + ".png"))
	var pieces: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR % (hem.sheet + ".json")))
	var strips := {}
	stood.y_sort_enabled = true      # 안에 든 것들이 바깥의 물건, 사람과 함께 앞뒤로 정렬됩니다
	among.add_child(stood)
	for row: Array in hem.rows:      # 북쪽에 선 것부터 적혀 있습니다
		if row.size() > 5:
			var one := Node2D.new()
			one.position = Vector2(row[1], row[2])
			one.draw.connect(_paint.bind(one, [row], sheet, pieces))
			stood.add_child(one)
			continue
		var k := int(row[2] / STRIP)
		if not strips.has(k):
			strips[k] = []
		strips[k].append(row)
	for k: int in strips:
		var strip := Node2D.new()
		strip.draw.connect(_paint.bind(strip, strips[k], sheet, pieces))
		add_child(strip)


## 그림자도 띠마다 나눠 깝니다. 조각은 [땅의 x, y, 너비, 높이, 그림의 x, y] 입니다(tools/art/hems.py 의 shade).
func _cast(data: Dictionary) -> void:
	var cast := table(data, "_shade")
	if cast.is_empty():
		return
	var sheet: Texture2D = load(_path(data, "_shade.png"))
	var ink := ShaderMaterial.new()
	ink.shader = SHADE
	ink.set_shader_parameter("dim", Vector3(cast.dim[0], cast.dim[1], cast.dim[2]))
	ink.set_shader_parameter("most", cast.most)
	var strips := {}
	for cell: Array in cast.cells:
		strips.get_or_add(int(cell[1] / STRIP), []).append(cell)
	for cells: Array in strips.values():
		var strip := Node2D.new()
		strip.material = ink
		strip.draw.connect(func() -> void:
			for cell: Array in cells:
				strip.draw_texture_rect_region(sheet, Rect2(cell[0], cell[1], cell[2], cell[3]), Rect2(cell[4], cell[5], cell[2], cell[3])))
		shade.add_child(strip)


func _paint(strip: Node2D, rows: Array, sheet: Texture2D, pieces: Dictionary) -> void:
	for row: Array in rows:
		var cut: Array = pieces[row[0]]      # 묶음에서 오릴 네모와, 그 안에서 발의 자리
		var foot := Vector2(cut[2] - cut[4] if row[3] else cut[4], cut[5])
		var from := Rect2(cut[0], cut[1], -cut[2] if row[3] else cut[2], cut[3])      # 너비가 음수면 좌우로 뒤집힙니다
		strip.draw_texture_rect_region(sheet, Rect2(Vector2(row[1], row[2]) - strip.position - foot, Vector2(cut[2], cut[3])), from, Color(row[4], row[4], row[4]))
