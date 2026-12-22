extends Node
## 산속 맵을 처음 자리에서 동굴 입구까지 걸어 봅니다. 여덟 방향의 달리기 시트도 확인합니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --stroll [--shots=폴더]
## 길은 맵 json 의 route 를 따라갑니다. 끝까지 가면 STROLL OK, 막히면 STROLL FAIL.
## --side 를 붙이면 지름길과 회복약이 놓인 자리를 차례로 찾아가 줍습니다(걸을 자리 그림에서 길을 찾음).

var world: Fight
var _shots := ""
var _leg := 0
var _time := 0.0
var _next := 0.0
var _stuck := 0.0
var _last := Vector2.ZERO
var _route: Array[Vector2] = []
var _side := false
var _since := 0.0        # 지금 목표를 향해 걸은 시간


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		if arg == "--side":
			_side = true


func think(dt: float) -> Vector2:
	var hero := world.hero
	_time += dt
	if _shots != "" and _time > _next:
		_next = _time + 0.7
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%05d.jpg" % int(_time * 100.0)), 0.92)
	if _route.is_empty():
		_plan()
	if _leg >= _route.size():
		if not Sound.music_playing():
			return _end("FAIL 배경음악이 흐르지 않음", 1)
		if _side and not world._pickups.is_empty():
			return _end("FAIL 줍지 못한 물건 %d" % world._pickups.size(), 1)
		for i in 8:
			if hero.figure.row_frames("run", Vector2.from_angle(i * PI / 4.0)) < 6:
				return _end("FAIL 달리기 장이 모자란 방향 %d" % i, 1)
		return _end("OK time=%.1f" % _time, 0)
	var goal := _route[_leg]
	if hero.position.distance_to(goal) < 14.0:
		_leg += 1
		_since = 0.0
	_stuck = _stuck + dt if hero.position.distance_to(_last) < 0.5 else 0.0
	_last = hero.position
	_since += dt
	if _stuck > 1.5 or _since > 12.0:
		return _end("FAIL %s 에서 %s 로 가다 막힘" % [hero.position, goal], 1)
	return (goal - hero.position).normalized()


func _plan() -> void:
	if not _side:
		for pair: Array in world._data.route:
			_route.append(Fight._point(pair))
		return
	var grid := AStarGrid2D.new()
	var size := world._walk.get_size()
	var scale := world.map_size.x / size.x
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in size.y:
		for x in size.x:
			var at := Vector2(x + 0.5, y + 0.5) * scale
			var free := world._walk.get_bit(x, y)
			if free:
				for prop in world.props:
					if absf(prop.position.x - at.x) < 120.0 and absf(prop.position.y - at.y) < 80.0 and prop.push_out(at, 18.0) != at:
						free = false
						break
			grid.set_point_solid(Vector2i(x, y), not free)
	var from := world.hero.position
	for pair: Array in world._data.side:
		var goal := Fight._point(pair)
		var path := grid.get_id_path(Vector2i(from / scale), Vector2i(goal / scale), true)
		if path.is_empty():
			_end("FAIL %s 에서 %s 로 가는 길이 없음" % [from, goal], 1)
			return
		for i in range(6, path.size(), 6):
			_route.append((Vector2(path[i]) + Vector2(0.5, 0.5)) * scale)
		from = (Vector2(path[-1]) + Vector2(0.5, 0.5)) * scale
		if from.distance_to(goal) > 40.0:
			_end("FAIL %s 에 닿지 못하고 %s 까지만 감" % [goal, from], 1)
			return
		_route.append(from)


func _end(text: String, code: int) -> Vector2:
	print("STROLL " + text)
	get_tree().quit(code)
	return Vector2.ZERO
