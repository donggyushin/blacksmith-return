extends Node
## 카메라가 어디에 가도 화면에 빈 곳이 보이지 않는지 봅니다. 카메라의 멀기(fight.gd 의 ROAM)나 땅의 그림을 바꾼 뒤에 돌립니다. 모든 맵을 두 화면 비율로 보는 것은 ./game/tests/rim.sh 입니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 --resolution 1280x800 -- --map=<맵> --rim [--step=300] [--shots=폴더]      (16:9 는 1280x720)
## 걸을 수 있는 자리를 step 마다 하나씩 골라 주인공을 세우고, 걸어 다닐 때의 카메라로 한 장씩 봅니다. 둘러보는 자리(맵 json 의 gaze)는 귀퉁이까지 봅니다. 보는 것은 둘입니다:
##   1. 아무것도 그려지지 않은 점이 있는지(바탕을 분홍으로 칠해 두고 셈). 골짜기의 풍경(vista)이 모자라거나 맵의 바깥이 보이면 나옵니다
##   2. 여정과 마을의 땅(webp)은 걸을 자리에서 FAR 안쪽만 그려져 있으므로(tools/art/journey_ground.py 의 SIGHTS), 화면이 그리지 않은 데까지 닿는지
## 장면의 카메라가 가는 자리는 보지 않습니다. 장면은 걸어 다닐 때보다 가깝습니다

const PINK := Color(1, 0, 1)
const FAR := Vector2(992, 688)
const LOOK := Vector2i(320, 200)      # 이 크기로 줄여 분홍을 찾습니다
const CELL := 16
const EDGE := Vector2i(8, 8)

var world: Fight
var _shots := ""
var _step := 300.0
var _bad := 0
var _bare := PackedInt32Array()      # 그리지 않은 칸을 왼쪽 위부터 더해 온 수. 네모 안에 몇 칸이 있는지 바로 셉니다. 비어 있으면 온 맵을 그린 것입니다
var _cells := Vector2i.ZERO


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--step="):
			_step = float(arg.trim_prefix("--step="))
	RenderingServer.set_default_clear_color(PINK)
	await get_tree().process_frame
	world._bot = null
	world._data.fights = []
	for part: String in ["scenes", "bounds", "nudges"]:
		world._data.get("town", {}).erase(part)
	world._data.erase("exits")
	world.kiln._rules = {}
	world.begin(0)
	world.hud.visible = false
	for card: String in Coach.CARDS:
		world.coach.done[card] = true
	await get_tree().process_frame
	if world._data.picture.ends_with(".webp") and not world.place.begins_with("inn"):
		_bare = _undrawn(load("res://assets/map/%s" % world._data.walk).get_image(), load("res://assets/map/%s" % world._data.picture).get_image())
	var spots := _spots()
	var unseen := 0
	for spot in spots:
		for k in 2:      # 골짜기의 풍경은 카메라보다 한 걸음 늦게 따라옵니다
			world.hero.position = spot
			world._follow(100.0)
			await get_tree().process_frame
		RenderingServer.force_draw(false)
		var image := get_viewport().get_texture().get_image()
		var seen := world.shown()
		var hole := _hole(image)
		var blank := _count(_bare, Vector2i((seen.position / CELL).ceil()), Vector2i((seen.end / CELL).floor())) if not _bare.is_empty() else 0
		if hole > 0.0 or blank > 0:
			_bad += 1
			unseen += 1 if blank > 0 else 0
			print("  빈 곳 %.2f%%, 그리지 않은 칸 %d  주인공 %s 화면 %s" % [hole * 100.0, blank, spot.round(), seen])
			if _shots != "":
				image.save_png(_shots.path_join("%s_%d_%d.png" % [world.place, spot.x, spot.y]))
	print("RIM %s %s  자리 %d곳, 크기 %.3f" % ["OK" if _bad == 0 else "FAIL %d(그리지 않은 땅 %d)" % [_bad, unseen], world.place, spots.size(), world._camera.zoom.x])
	get_tree().quit(mini(_bad, 100))


## 걸을 자리에서 FAR 안쪽이 아니라서 그리지 않은 칸들을 더해 온 수(journey_ground.py 의 Garden 의 near 와 같은 셈). 그보다 먼데도 따로 더 그린 데(그 파일의 SEEN)는 그림을 보고 압니다.
## 절벽 너머는 본디 비워 두고 골짜기의 풍경을 보이는 곳이라, 둘레(EDGE 칸 안)에 땅이 그려져 있지 않으면 세지 않습니다.
func _undrawn(walk: Image, picture: Image) -> PackedInt32Array:
	_cells = Vector2i(world.map_size) / CELL
	var land := PackedByteArray()
	var solid := PackedByteArray()
	var bare := PackedByteArray()
	for image: Image in [walk, picture]:
		if image.is_compressed():
			image.decompress()
	walk.resize(_cells.x, _cells.y, Image.INTERPOLATE_NEAREST)
	for y in _cells.y:
		for x in _cells.x:
			land.append(1 if walk.get_pixel(x, y).r > 0.5 else 0)
			solid.append(1 if picture.get_pixelv(Vector2i(x, y) * CELL + Vector2i.ONE * CELL / 2).a > 0.5 else 0)
	var sums := _add_up(land)
	var drawn := _add_up(solid)
	var far := Vector2i(FAR) / CELL
	for y in _cells.y:
		for x in _cells.x:
			var at := Vector2i(x, y)
			var out := _count(sums, at - far, at + Vector2i.ONE + far) == 0
			bare.append(1 if out and _count(drawn, at - EDGE, at + Vector2i.ONE + EDGE) > 0 and _plain(picture, at) else 0)
	return _add_up(bare)


## 그 칸이 빛깔 한 가지로 고른지. 그리지 않은 칸만 그렇습니다.
func _plain(picture: Image, cell: Vector2i) -> bool:
	var first := picture.get_pixelv(cell * CELL + Vector2i(2, 2))
	for k in range(1, 16):
		var one := picture.get_pixelv(cell * CELL + Vector2i(2 + k % 4 * 4, 2 + k / 4 * 4))
		if maxf(maxf(absf(one.r - first.r), absf(one.g - first.g)), absf(one.b - first.b)) > 2.5 / 255.0:
			return false
	return true


## 왼쪽 위부터 더해 온 수. 한 줄과 한 칸이 더 있습니다.
func _add_up(cells: PackedByteArray) -> PackedInt32Array:
	var row := _cells.x + 1
	var out := PackedInt32Array()
	out.resize(row * (_cells.y + 1))
	for y in range(1, _cells.y + 1):
		var line := 0
		for x in range(1, row):
			line += cells[(y - 1) * _cells.x + x - 1]
			out[y * row + x] = out[(y - 1) * row + x] + line
	return out


## from 부터 to 앞까지의 칸에 든 수.
func _count(sums: PackedInt32Array, from: Vector2i, to: Vector2i) -> int:
	from = from.clamp(Vector2i.ZERO, _cells)
	to = to.clamp(Vector2i.ZERO, _cells)
	var row := _cells.x + 1
	return sums[to.y * row + to.x] - sums[from.y * row + to.x] - sums[to.y * row + from.x] + sums[from.y * row + from.x]


## 걸을 수 있는 자리들: 들어서는 자리에서 이어진 땅을 step 칸으로 나눠 칸마다 네 끝과 가운데에 가장 가까운 자리, 그리고 둘러보는 자리의 귀퉁이.
func _spots() -> Array[Vector2]:
	if world._walk == null:      # 예전 마당(hideout)은 한 화면에 가깝습니다
		return [world.hero.position]
	world.way_to(world.hero.position, world.hero.position)
	var grid := world._grid
	var from := Vector2i((world.hero.position / grid.cell_size).floor())
	var mark := {from: true}
	var land: Array[Vector2i] = [from]
	var k := 0
	while k < land.size():
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to := land[k] + way
			if grid.region.has_point(to) and not grid.is_point_solid(to) and not mark.has(to):
				mark[to] = true
				land.append(to)
		k += 1
	var boxes := {}
	for cell in land:
		var at := grid.get_point_position(cell)
		var box := Vector2i((at / _step).floor())
		var ends: Array = boxes.get_or_add(box, [at, at, at, at])
		if at.x < ends[0].x:
			ends[0] = at
		if at.x > ends[1].x:
			ends[1] = at
		if at.y < ends[2].y:
			ends[2] = at
		if at.y > ends[3].y:
			ends[3] = at
	var out: Array[Vector2] = []
	for box: Vector2i in boxes:      # 땅의 한가운데는 한 자리만, 가장자리의 칸은 네 끝을 모두 봅니다
		var inner := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].all(func(way: Vector2i) -> bool: return boxes.has(box + way))
		for at: Vector2 in boxes[box].slice(0, 1 if inner else 4):
			if not out.has(at):
				out.append(at)
	for row: Array in world._data.get("gaze", []):
		for corner: Vector2 in [Vector2(0.02, 0.05), Vector2(0.98, 0.05), Vector2(0.02, 0.95), Vector2(0.98, 0.95), Vector2(0.5, 0.5)]:
			var at := Vector2(row[0], row[1]) + corner * Vector2(row[2], row[3])
			var best := Vector2.INF
			for cell in land:
				var here := grid.get_point_position(cell)
				if Rect2(row[0], row[1], row[2], row[3]).has_point(here) and here.distance_squared_to(at) < best.distance_squared_to(at):
					best = here
			if best != Vector2.INF:
				out.append(best)
	return out


func _hole(image: Image) -> float:
	image = image.duplicate()
	image.resize(LOOK.x, LOOK.y, Image.INTERPOLATE_NEAREST)
	image.convert(Image.FORMAT_RGB8)
	var data := image.get_data()
	var count := 0
	for i in range(0, data.size(), 3):
		if data[i] > 250 and data[i + 1] < 5 and data[i + 2] > 250:
			count += 1
	return float(count) / (LOOK.x * LOOK.y)
