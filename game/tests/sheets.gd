extends Node
## 담은 시트(addons/sheets)가 본디 PNG 와 한 점도 다르지 않은지, 표만 보고 센 장 수가 맞는지 모든 시트에서 봅니다. 화면이 없어도 됩니다(10초쯤).
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 res://tests/sheets.tscn
## 담지 않은 시트가 있으면 이름을 알려 줍니다(틀린 것은 아님. tools/art/pack_sheets.py). 모두 맞으면 SHEETS OK, 어긋나면 SHEETS FAIL.

const ROOT := "res://assets/characters/"
## 시트가 아니거나 Figure 를 거치지 않고 그리는 그림. tools/art/pack_sheets.py 의 PLAIN 과 같습니다.
const PLAIN := ["priest/spring", "priest/loud", "priest/cart", "bow/arrow", "bow/loose", "sword/loose", "brute/boulder", "chief/stand", "chief_flail/ball", "chief_flail/ball_sunk", "chief_flail/links", "hero/still", "hero_bare/still", "pot/pot", "spider/web_ball", "spider/web_floor"]

var _names: Array[String] = []
var _now: Array[String] = []
var _held: Array = []
var _whole: Array[Image] = []
var _wrong: Array[String] = []
var _loose: Array[String] = []
var _mb := [0.0, 0.0]
var _lock := Mutex.new()


func _ready() -> void:
	for who in DirAccess.get_directories_at(ROOT):
		for file in DirAccess.get_files_at(ROOT + who):
			var name_ := "%s/%s" % [who, file.trim_suffix(".png")]
			if file.ends_with(".png") and name_ not in PLAIN:
				_names.append(name_)
	var many := OS.get_processor_count()
	for from in range(0, _names.size(), many):      # 시트는 여기서 읽고, 견주는 것만 나눠서 합니다
		_now = _names.slice(from, from + many)
		_held = _now.map(func(one: String) -> Texture2D: return load(Figure.DIR % [one.get_slice("/", 0), one.get_slice("/", 1)]))
		_whole = []
		for texture: Texture2D in _held:
			_whole.append(Figure.unpack(texture, Rect2i(Vector2i.ZERO, Figure.whole(texture))) if Figure._packed(texture) else texture.get_image())
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_look, _now.size()))
	print("SHEETS 시트 %d장, 그림 메모리 %.0fMB(담지 않으면 %.0fMB)" % [_names.size(), _mb[0], _mb[1]])
	if not _loose.is_empty():
		print("SHEETS 담지 않은 시트: ", ", ".join(_loose))
	for one in _wrong:
		print("SHEETS FAIL ", one)
	if _wrong.is_empty():
		print("SHEETS OK")
	get_tree().quit(0 if _wrong.is_empty() else 1)


func _look(i: int) -> void:
	var name_ := _now[i]
	var who := name_.get_slice("/", 0)
	var motion := name_.get_slice("/", 1)
	var texture: Texture2D = _held[i]
	var first := Image.load_from_file(ProjectSettings.globalize_path(Figure.DIR % [who, motion]))
	first.convert(Image.FORMAT_RGBA8)
	var said := ""
	var side := Figure.cell(who, motion)
	var whole := Figure.whole(texture)
	if whole != first.get_size():
		said = "크기가 %s 인데 %s 로 알려 줌" % [first.get_size(), whole]
	elif whole.x % side != 0 or whole.y % side != 0:
		said = "칸(%d)으로 나누어떨어지지 않음(figure.gd 의 CELLS)" % side
	else:
		var again := _whole[i]
		again.convert(Image.FORMAT_RGBA8)
		if _seen(first) != _seen(again):
			said = "담은 그림이 PNG 와 다름"
		var counted: Array[int] = []
		Figure._tally(first, side, counted)
		if Figure._count(texture, side) != counted:
			said = "줄마다의 장 수가 %s 인데 %s 로 셈" % [counted, Figure._count(texture, side)]
	_lock.lock()
	_mb[0] += Figure.weight(texture)
	_mb[1] += whole.x * whole.y * 4 / 1048576.0
	if not Figure._packed(texture):
		_loose.append(name_)
	if said != "":
		_wrong.append("%s: %s" % [name_, said])
	_lock.unlock()


## 보이는 점만 남긴 것. 투명한 점의 빛깔은 화면에 나오지 않습니다.
static func _seen(image: Image) -> PackedByteArray:
	var clean := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	clean.blit_rect_mask(image, image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
	return clean.get_data()
