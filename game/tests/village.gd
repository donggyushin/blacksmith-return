extends Node
## 첫 마을(village)을 걸어 봅니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=village --village --tour [--shots=폴더]
## --tour 는 마을의 갈 만한 데를 모두 차례로 걸어 가 봅니다(TOUR). 다 가면 VILLAGE OK, 막히면 VILLAGE FAIL. --at=x,y;x,y 는 걷지 않고 그 자리들에 서서 한 장씩 찍습니다.

const TOUR := {"다리": [1560, 1732], "대장간 처마 밑": [2480, 2545], "앞마당": [2420, 2740], "화덕 앞": [2830, 2560], "길": [2700, 1700], "여관 문": [3480, 1540], "빵집 문": [2540, 1530], "광장": [4150, 2270],
	"우물": [4520, 2150], "좌판 앞(빵)": [3650, 2350], "좌판 앞(약초)": [4100, 2500], "좌판 앞(잡화)": [4590, 2420], "좌판 뒤(빵)": [3650, 2215], "좌판 뒤(약초)": [4100, 2365], "좌판 뒤(잡화)": [4590, 2285], "그네": [3850, 2110],
	"풍차 밑": [4400, 790], "언덕 끝": [3790, 760], "호수 가는 길": [5500, 420], "동쪽 집": [5390, 2110], "뒷산 길": [5980, 2930], "남쪽": [3850, 2700], "폭포 곁": [1640, 1120], "밭": [930, 2660], "서쪽 길": [260, 1760]}

var world: Fight
var _shots := ""
var _views: Array[Vector2] = []
var _still := 0.0
var _way: Array[Vector2] = []
var _names: Array = TOUR.keys()
var _goal := 0
var _time := 0.0
var _since := 0.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		if arg.begins_with("--at="):
			for pair in arg.trim_prefix("--at=").split(";"):
				_views.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))


func _snap(label: String) -> void:
	if _shots != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join(label + ".jpg"), 0.92)


func _end(text: String, code: int) -> Vector2:
	print("VILLAGE " + text)
	get_tree().quit(code)
	set_process(false)
	return Vector2.ZERO


func think(dt: float) -> Vector2:
	_time += dt
	if not _views.is_empty():
		return _look_around(dt)
	return _tour(dt)


func _look_around(dt: float) -> Vector2:
	if _still == 0.0:
		world.hero.position = _views[0]
		world.cut_to(world._hero_view())
	_still += dt
	if _still > 0.6:
		_snap("%d_%d" % [int(_views[0].x), int(_views[0].y)])
		_views.pop_front()
		_still = 0.0
		if _views.is_empty():
			return _end("OK 사진", 0)
	return Vector2.ZERO


func _tour(dt: float) -> Vector2:
	var hero := world.hero
	if _goal >= _names.size():
		return _end("OK %d곳 %.1f초" % [_names.size(), _time], 0)
	var to := Fight._point(TOUR[_names[_goal]])
	if _way.is_empty() and _since == 0.0:
		_way.assign(world.way_to(hero.position, to))
	_since += dt
	if hero.position.distance_to(to) < 26.0:
		print("VILLAGE %s %.1f초" % [_names[_goal], _since])
		_snap("%02d_%s" % [_goal, _names[_goal]])
		_goal += 1
		_since = 0.0
		_way.clear()
		return Vector2.ZERO
	if _since > 40.0:
		return _end("FAIL %s 에 닿지 못함 %s" % [_names[_goal], hero.position.round()], 1)
	while not _way.is_empty() and hero.position.distance_to(_way[0]) < 14.0:
		_way.pop_front()
	return ((_way[0] if not _way.is_empty() else to) - hero.position).normalized()
