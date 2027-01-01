extends Node
## 막힌 데와 걸을 수 있는 데가 똑같아 보이는 자리를 게임 화면으로 봅니다. 자리는 tools/art/hems.py count 가 찾아 줍니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=<맵> --hems --at=x,y;x,y --shots=<폴더> [--line] [--off] [--hour=dusk]
## 자리마다 주인공이 안쪽에서 그리로 걸어가다가 막혀 멈춘 순간을 찍고, 어디에서 멈췄는지 적습니다. 싸움과 장면은 비워 둡니다.
## --line 은 걸을 자리의 끝을 붉은 점선으로 보여 줍니다. --off 는 심은 것을 감춰 앞뒤를 견주게 합니다. --hour 는 하루의 때(daylight.gd)를 바꿔 놓고 봅니다.

const BACK := 190.0      # 이만큼 안쪽에서 걸어 나옵니다
const LONG := 2.4        # 길어야 이만큼 걷습니다

var world: Fight
var _shots := ""
var _spots: Array[Vector2] = []
var _hour := ""
var _line := false
var _k := -1
var _t := 0.0
var _stuck := 0.0
var _last := Vector2.ZERO


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		elif arg.begins_with("--hour="):
			_hour = arg.trim_prefix("--hour=")
		elif arg.begins_with("--at="):
			for pair in arg.trim_prefix("--at=").split(";"):
				_spots.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))
		_line = _line or arg == "--line"
	world._data.fights = []
	for part: String in ["scenes", "bounds", "nudges"]:
		world._data.get("town", {}).erase(part)
	world._data.erase("exits")
	world.remarks.setup([])
	world.kiln._rules = {}
	world.drama._rules = {}
	await get_tree().process_frame
	world.begin(0)
	world.hud.visible = false
	for card: String in Coach.CARDS:
		world.coach.done[card] = true
	if _hour != "":
		world.daylight.turn(_hour)
	if world.hem and "--off" in OS.get_cmdline_user_args():
		for part: Node2D in [world.hem, world.hem.stood, world.hem.shade]:
			part.hide()
	if _line:
		var rope := Node2D.new()
		rope.draw.connect(_draw_line.bind(rope))
		world._effects.add_child(rope)
	if world.ferry.on():      # 나루터의 놀이는 장면이 저절로 시작하므로 멈춰 둡니다
		world.ferry._rules = {}
		world.ferry.beat = ""
	_next()


func _next() -> void:
	_k += 1
	_t = 0.0
	_stuck = 0.0
	if _k >= _spots.size():
		print("HEMS OK %d곳" % _spots.size())
		get_tree().quit()
		return
	var edge := world.settle(_spots[_k])
	var back := BACK
	while back > 30.0 and not world.open_line(world.settle(edge + (edge - _spots[_k]).normalized() * back), edge):      # 그 사이가 막혀 있으면 더 가까이에서 나옵니다
		back -= 20.0
	world.hero.position = world.settle(edge + (edge - _spots[_k]).normalized() * back)
	world.party.gather()
	world.cut_to(world._hero_view())


func think(dt: float) -> Vector2:
	if _k < 0 or _k >= _spots.size():
		return Vector2.ZERO
	var hero := world.hero
	_t += dt
	_stuck = _stuck + dt if hero.position.distance_to(_last) < 1.0 else 0.0
	_last = hero.position
	if _t > LONG or _stuck > 0.5:
		print("HEMS %s %s 로 가다가 %s 에서 멈춤" % [world.place, _spots[_k], hero.position.round()])
		if _shots != "":
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png(_shots.path_join("%s_%02d.png" % [world.place, _k]))
		_next()
		return Vector2.ZERO
	return (_spots[_k] - hero.position).normalized()


## 걸을 자리의 끝에 있는 칸들. 길로 둘러싸인 안쪽 땅의 둘레도 그려지도록 칸마다 봅니다.
func _draw_line(rope: Node2D) -> void:
	var one := world.map_size / Vector2(world._walk.get_size())
	var size := world._walk.get_size()
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			if (x + y) / 5 % 2 == 0 and world._walk.get_bit(x, y) and not (world._walk.get_bit(x - 1, y) and world._walk.get_bit(x + 1, y) and world._walk.get_bit(x, y - 1) and world._walk.get_bit(x, y + 1)):
				rope.draw_rect(Rect2(Vector2(x, y) * one - Vector2.ONE, one + Vector2(2, 2)), Color(1, 0.16, 0.12))
