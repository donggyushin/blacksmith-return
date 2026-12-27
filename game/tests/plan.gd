extends Node
## 굴을 나온 아침에 지도를 펴고 길을 고르는 장면의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=mountain_back --plan [--shots=폴더]
## 1. 서둘러 넘기기: 말마다 바로 눌러 넘겨도 표시와 길이 빠짐없이 찍힌 뒤에 떠나는지. 지도가 없던 옛 기록이어도 지도가 생기는지
## 2. 점선이 찍히는 도중에 처음부터 다시 해도 말짱한지. 지도를 지닌 채 와도 하나뿐인지
## 3. 끝까지 보기: 두 사람이 제자리에 서고 눈부심이 가라앉는지, 말마다 있어야 할 표시와 길이 있고 말하는 곳과 점선이 대화 창에 가리지 않는지, 끝나면 다음 맵으로 넘어가는지
## 끝까지 가면 PLAN OK, 어긋나면 PLAN FAIL.
##   --every=0.1    장면을 그 간격(초)으로 찍습니다(3 만 함). 주지 않으면 말이 다 나온 때마다 한 장씩 찍습니다.   --read=0.6  말이 다 나온 뒤 넘기기까지의 시간(초).

## 그 일이 있는 말까지 하고 나면 지도에 있어야 하는 것: [표시의 수, 찍힌 길, 동그라미의 수, 대화 창에 가리지 않고 보여야 하는 곳]
const WANT := {
	"": [0, [], 0, []],
	"open": [0, [], 0, []],
	"here": [1, [], 0, ["den"]],
	"lake": [2, [], 0, ["lake"]],
	"village": [3, [], 0, ["lake", "village"]],
	"detour": [3, ["detour"], 0, ["den", "village"]],
	"ferry": [3, ["detour"], 1, ["ferry"]],
	"woods": [3, ["detour"], 1, ["den", "ferry"]],
	"go": [3, ["ferry"], 1, ["den", "ferry", "village"]],
}

var world: Fight
var _shots := ""
var _every := 0.0
var _read := 1.8
var _part := "hasty"
var _time := 0.0
var _next := 0.0
var _count := 0
var _full := 0.0
var _said: Array[String] = []
var _beats: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":      # 창이 없으면 화면이 세로로 길게 잡혀, 가리는지를 볼 수 없습니다
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
			_part = "whole"
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
			_part = "whole"
		elif arg.begins_with("--read="):
			_read = float(arg.trim_prefix("--read="))


## 장면이 나오는 동안에는 M 을 눌러도 지도의 창이 열리지 않아야 합니다. 열리면 게임이 멈춰 think 가 불리지 않으므로 여기서 봅니다.
func _process(_delta: float) -> void:
	if get_tree().paused:
		_end("FAIL 장면 도중에 게임이 멈춤", 1)


func think(dt: float) -> Vector2:
	_time += dt
	var plan := world.plan
	var map := plan.map
	if plan.beat != "" and (_beats.is_empty() or _beats[-1] != plan.beat):
		_beats.append(plan.beat)
	if _every > 0.0 and _time > _next:
		_next = _time + _every
		_shoot(plan.beat)
	if _time > 110.0:
		return _end("FAIL %s 의 %s 에서 멈춤 %s" % [_part, plan.beat, world.dialog.showing()], 1)
	if not world.over or world._bot != self or (world.hud.visible and _time > 0.1):
		return _end("FAIL 장면이 끝나기 전에 조작이나 화면 틀이 돌아옴", 1)
	match _part:
		"hasty":
			if world.hero.bag.count("map") != 1:      # 이 맵부터 바로 연 판이라 처음의 짐에는 지도가 없습니다
				return _end("FAIL 지도가 없던 판에서 지도가 생기지 않음", 1)
			world.dialog.press()
			Input.action_press("map")
			Input.action_release("map")
			if plan.beat == "leave":
				if map._marks.size() != 3 or map._rings.size() != 1 or _roads(map) != ["ferry"] or map.busy():
					return _end("FAIL 서둘러 넘기자 다 찍히기 전에 떠남 표시 %d 길 %s" % [map._marks.size(), _roads(map)], 1)
				print("서둘러 넘기면 %.1f초" % _time)
				_again("break")
		"break":
			_read_on()
			if _roads(map) == ["detour"] and map.busy() and map._roads[0].t > 0.5:
				Passage.brought = world.passage.belongings()      # 이번에는 지도를 지닌 채 넘어온 것과 같습니다
				_again("whole")
				if map.visible or world.dialog.open or not map._roads.is_empty() or plan.beat != "out" or not plan._light.visible or world.hero.bag.count("map") != 1:
					return _end("FAIL 도중에 다시 시작하자 처음 모습이 아님 %s" % plan.beat, 1)
		"whole":
			var wrong := _read_on()
			if wrong != "":
				return _end("FAIL " + wrong, 1)
			if plan.beat == "gone" and world.passage._black.modulate.a >= 1.0:
				return _over()
	return Vector2.ZERO


## 말이 다 나오면 잠깐 읽고, 화면이 맞는지 본 뒤 넘깁니다. 어긋나면 무엇이 어긋났는지 돌려줍니다.
func _read_on() -> String:
	var line := world.dialog.showing()
	if line == "" or world.dialog.passed:
		_full = 0.0
	elif world.dialog.full():
		_full += get_process_delta_time()
		if _full >= _read:
			_full = 0.0
			_said.append(line)
			if _shots != "" and _every <= 0.0:
				_shoot("line")
			var wrong := _looks() if _part == "whole" and _read > 1.5 else ""
			if wrong != "":
				return "\"%s\" 에서 %s" % [line, wrong]
			world.dialog.press()
	return ""


func _looks() -> String:
	var plan := world.plan
	var map := plan.map
	var talk: Array = world._data.plan.talk
	var now := ""
	for i in _said.size():
		if talk[i].size() > 2:
			now = talk[i][2]
	if map.visible != (now != ""):
		return "지도가 %s" % ("펼쳐지지 않음" if now != "" else "벌써 펼쳐짐")
	if now == "":
		for who: Node2D in [world.hero, world.guest]:
			var want := Fight._point(world._data.plan["hero" if who == world.hero else "mate"])
			var head := who.get_global_transform_with_canvas() * Vector2(0, 14.0 - who.get("head"))
			if who.position.distance_to(want) > 20.0 or head.y < Cinema.BAR or (who.get_global_transform_with_canvas().origin.y > _floor()):
				return "%s 가 제자리에 없거나 화면에서 잘림 %s %s" % [who.get_script().get_global_name(), who.position, head]
		if plan._morning.material.get_shader_parameter("glare") > 0.01:
			return "아직 눈이 부심"
		return ""
	var want: Array = WANT[now]
	if map._marks.size() != want[0] or _roads(map) != want[1] or map._rings.size() != want[2] or map.busy():
		return "지도의 표시 %d 길 %s 동그라미 %d" % [map._marks.size(), _roads(map), map._rings.size()]
	for place: String in want[3]:
		var at := map.spot(Atlas.PLACES[place].at)
		if at.y > _floor() - 10.0 or at.y < 90.0 or at.x < 40.0 or at.x > map.size.x - 40.0:      # 표시의 머리는 자리보다 80px 위에 있습니다
			return "%s 가 가리거나 화면 밖에 있음 %s" % [place, at]
	if now in ["detour", "go"]:      # 길을 막 찍었을 때는 점선이 처음부터 끝까지 보여야 합니다
		for from: float in map._roads[0].dashes:
			var at := map.spot(WorldMap._along(map._roads[0], from + WorldMap.DASH * 0.5) / WorldMap.SIZE)
			if not Rect2(0.0, 0.0, map.size.x, _floor()).grow(-10.0).has_point(at):
				return "점선이 가리거나 화면 밖에 있음 %s" % at
	return ""


## 대화 창의 이름표보다 위까지가 보이는 자리입니다.
func _floor() -> float:
	return world.dialog.place().position.y - 20.0


func _over() -> Vector2:
	var lines: Array[String] = []
	for line: Array in world._data.plan.talk:
		lines.append(line[1])
	if _said != lines or _beats != ["out", "air", "map", "leave", "gone"]:
		return _end("FAIL 말이나 마디의 차례가 다름 %s %s" % [_said, _beats], 1)
	if not world.passage.busy:
		return _end("FAIL 다음 맵으로 넘어가지 않음", 1)
	return _end("OK 말 %d줄, %.1f초" % [_said.size(), _time], 0)


## 다 찍힌 길의 이름들.
func _roads(map: WorldMap) -> Array:
	return map._roads.map(func(road: Dictionary) -> String: return road.id)


func _again(part: String) -> void:
	world.restart()
	_part = part
	_time = 0.0
	_said.clear()
	_beats.clear()


func _shoot(label: String) -> void:
	if _shots == "":
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%04d_%s.jpg" % [_count, label]), 0.92)
	_count += 1


func _end(text: String, code: int) -> Vector2:
	print("PLAN " + text)
	get_tree().quit(code)
	return Vector2.ZERO
