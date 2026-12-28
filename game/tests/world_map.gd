extends Node
## 세계의 지도만 따로 여는 시험(펼치기, 표시, 길, 다가가기). 지도를 보며 길을 고르는 장면은 tests/plan.gd 가 봅니다.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 res://tests/world_map.tscn -- [--shots=폴더]
## 다른 그림으로 보기: --picture=<그림 파일>. 곳과 길의 자리(story/atlas.gd)가 그 그림에서도 맞는지 사진으로 봅니다.
## 끝까지 맞으면 WORLD_MAP OK, 어긋나면 WORLD_MAP FAIL. M 으로 여닫는 것은 tests/keys.gd, 지도를 얻는 것은 tests/lair.gd 가 봅니다.

var _shots := ""
var _failed := 0
var _count := 0
var _map := WorldMap.new()


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("ffd684")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_map.size = Vector2(1280, 720)      # 창 없이(headless) 돌리면 화면이 세로로 길게 잡혀서 크기를 정해 둡니다
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--picture="):
			_map.art = ImageTexture.create_from_image(Image.load_from_file(arg.trim_prefix("--picture=")))
	add_child(_map)
	await _frames(2)
	_atlas()
	await _unroll()
	await _trace()
	await _focus()
	await _smoke()
	print("WORLD_MAP OK" if _failed == 0 else "WORLD_MAP FAIL %d" % _failed)
	get_tree().quit(_failed)


## 자리의 표. 새 맵을 만들고 지도의 어느 곳인지 적지 않으면 여기서 걸립니다.
func _atlas() -> void:
	var inside := Rect2(0.02, 0.02, 0.96, 0.96)
	_check("곳이 모두 그림 안에 있다", Atlas.PLACES.values().all(func(place: Dictionary) -> bool: return inside.has_point(place.at)))
	for road: String in Atlas.ROADS:
		var points: Array = Atlas.ROADS[road]
		var from: String = "ferry" if road == "village" else "den"      # village 는 협곡을 건넌 뒤의 남은 길입니다
		_check("%s 길은 %s 에서 첫 마을까지 간다" % [road, from], points.all(inside.has_point) and points[0].distance_to(Atlas.PLACES[from].at) < 0.05 and points[-1].distance_to(Atlas.PLACES.village.at) < 0.06)
	var line := WorldMap._smooth(Atlas.ROADS.ferry)
	var near := INF
	for point in line:
		near = minf(near, point.distance_to(Atlas.PLACES.ferry.at * WorldMap.SIZE))
	_check("빠른 길은 배를 지난다 (%.0f점 떨어짐)" % near, near < 20.0)
	for file in DirAccess.get_files_at("res://assets/map"):
		if file.ends_with(".json"):
			_check("%s 맵이 지도의 어느 곳인지 적혀 있다" % file.get_basename(), Atlas.PLACES.has(Atlas.MAPS.get(file.get_basename(), "")))


func _unroll() -> void:
	_map.mark("den", true)
	_map.unroll(0.6)
	await _frames(1)
	_check("말린 채로 시작한다", _map._spread < 0.2 and _map._marks[0].t == 0.0)
	for i in 5:
		await _shoot("unroll")
		await _frames(5)
	await _frames(60)
	_check("다 펼쳐지고, 지금 있는 곳이 표시된다", _map._spread == 1.0 and _map._marks[0].t > 0.5)
	var frame := _map._frame()
	_check("지도 전체가 화면 안에 들어온다 %s" % frame, Rect2(Vector2.ZERO, _map.size).grow(0.5).encloses(frame) and frame.get_center().distance_to(_map.size * 0.5) < 1.0)
	await _shoot("here")


func _trace() -> void:
	for road: String in Atlas.ROADS:
		_map.trace(road, 1.5)
		await _frames(45)
		var row: Dictionary = _map._roads[-1]
		var half: float = float(WorldMap._stamped(row)) / row.dashes.size()
		await _shoot("trace")
		await _frames(48)
		_check("%s 길을 1.5초에 걸쳐 한 칸씩 찍어 나간다 (절반의 때에 %.2f)" % [road, half], absf(half - 0.5) <= 1.0 / row.dashes.size() and WorldMap._stamped(row) == row.dashes.size() and not _map.busy())
	var gaps: Array = range(1, _map._roads[0].dashes.size()).map(func(i: int) -> float: return _map._roads[0].dashes[i] - _map._roads[0].dashes[i - 1])
	_check("빠른 길의 점선은 배 위에서만 한 번 끊긴다 %s" % [gaps.max()], gaps.filter(func(gap: float) -> bool: return gap > WorldMap.DASH + WorldMap.GAP + 0.1).size() == 1)
	for place: String in Atlas.PLACES:
		if place != "den":
			_map.mark(place)
	await _frames(40)
	_check("표시와 길이 함께 남아 있다", _map._marks.size() == Atlas.PLACES.size() and _map._roads.size() == Atlas.ROADS.size())
	await _shoot("all")


func _focus() -> void:
	for place: String in ["ferry", "den", "village", ""]:
		_map.focus(Atlas.PLACES[place].at if place != "" else WorldMap.MIDDLE, 0.8, 2.1 if place != "" else 1.0)
		var bare := 0
		for i in 50:
			await _frames(1)
			if place != "" and not _map._frame().grow(0.5).encloses(_map.room()) and _map._zoom > 1.05:
				bare += 1
		if place == "":
			_check("물러나면 다시 전체가 보인다", _map._zoom == 1.0 and _map._frame().get_center().distance_to(_map.size * 0.5) < 1.0)
		else:
			var at := _map.spot(Atlas.PLACES[place].at)
			_check("%s(으)로 다가가면 화면에 크게 들어오고, 빈 자리가 보이지 않는다 %s" % [place, at], Rect2(Vector2.ZERO, _map.size).grow(-150.0).has_point(at) and _map._zoom > 1.5 and bare == 0)
			await _shoot("focus_" + place)
	_map.trace("ferry", 5.0)
	_map.rub("detour", 5.0)
	_map.travel("ferry", Atlas.PLACES.village.at, 5.0)
	_map.lift(200.0, 5.0)
	_map.focus(Atlas.PLACES.lake.at, 5.0, 2.0)
	await _frames(3)
	_map.clear()
	await _frames(30)
	_check("지우면 도중에 그리던 것도 멈춘다", _map._marks.is_empty() and _map._roads.is_empty() and _map._spread == 1.0 and _map._zoom == 1.0 and _map.low == 0.0)


## 대장장이가 다시 망치를 든 뒤에만 그 굴뚝에 연기가 오릅니다.
func _smoke() -> void:
	var morning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/map/inn_morning.json"))
	_check("연기의 때로 삼은 장면이 여관의 아침에 있다", morning.town.scenes.any(func(row: Dictionary) -> bool: return row.id == "dream"))
	_check("그 새벽의 앞에는 연기가 없고, 뒤에는 오른다", not Atlas.kindled({}) and not Atlas.kindled({"village": {"done": {"inn": ["night"]}}}) and Atlas.kindled({"village": {"done": {"inn_morning": ["dream"]}}}))
	_map.mark("village", true)
	for on: bool in [false, true]:
		_map.smoking = on
		_map.focus(Atlas.PLACES.village.at, 0.1, 2.1)
		await _frames(40)
		await _shoot("smoke_%s" % on)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shoot(label: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join("%02d_%s.png" % [_count, label]))
	_count += 1


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failed += 1
