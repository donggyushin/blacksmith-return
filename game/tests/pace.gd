extends Node
## 한 장을 만드는 데 걸리는 시간을 잽니다. 다른 시험이 함께 돌고 있으면 크게 흔들리니, 조용할 때 낮과 밤처럼 두 맵을 나란히 견줍니다.
##   ./game/tests/godot.sh --behind --path game --disable-vsync --max-fps 0 -- --map=village_night --pace [--at=2480,2700;4150,2270] [--zoom=0.262] [--off=smoke,breeze] [--sec=1.5]
## 자리마다(없으면 서 있는 자리에서) 잠깐 숨을 고른 뒤 sec 초 동안 재어, 가운데 값과 느린 쪽 1% 가 시작되는 값을 "가운데/느린 쪽"으로 적습니다. frame 한 장이 나오기까지, step 그 가운데 게임이 셈하는 시간, send 그릴 거리를 보내는 시간(모두 ms), 그리는 묶음과 물건의 수.
## --fight=2 는 그 싸움을 하는 도중을 잽니다. 주인공은 다치지 않고 가만히 서 있고 동료들이 싸웁니다. --from=that_night 는 이야기의 그 장면에서 첫 말이 떠 있는 동안을 잽니다. --from 에 --at 을 더하면 싸움을 모두 이긴 뒤의 그 자리를 잽니다.
## --zoom 은 마을에서 카메라를 그 자리에 두고 멀리 물러나게 하여(1 보다 작으면) 잽니다.
## --shots=폴더 를 더하면 잰 화면을 한 장씩 남깁니다.
## --off=mist;breeze._beams;smoke,lights 는 Fight 의 그 이름의 마디를 감춘 것을, 아무것도 감추지 않은 것과 한 판 안에서 번갈아 잽니다. 무엇이 느린지 하나씩 빼 보며 찾습니다. 쉼표로 이으면 함께 감추고, 점으로 이으면 그 마디 안의 것입니다. _ground 는 땅이고, lights 는 엔진의 빛(PointLight2D)이 아무 데도 닿지 않게 합니다.

const LIMIT := 12.0      # 싸움이나 말이 시작되기를 기다리는 시간
const ROUNDS := 4        # 번갈아 재는 바퀴 수. 컴퓨터가 빨라졌다 느려졌다 하는 것이 고루 섞입니다

var world: Fight
var _sec := 1.5
var _safe := false
var _shots := ""
var _drawing := 0      # 셈을 마치고 그리기 시작한 때
var _ways: Array = [PackedStringArray()]      # 번갈아 감출 것들. 첫째는 아무것도 감추지 않습니다
var _hidden: Array = []


func _ready() -> void:
	var spots: Array[Vector2] = []
	var size := 1.0
	var index := -1
	var told := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--at="):
			for pair in arg.trim_prefix("--at=").split(";"):
				spots.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))
		elif arg.begins_with("--zoom="):
			size = float(arg.trim_prefix("--zoom="))
		elif arg.begins_with("--off="):
			for way in arg.trim_prefix("--off=").split(";"):
				_ways.append(way.split(","))
		elif arg.begins_with("--sec="):
			_sec = float(arg.trim_prefix("--sec="))
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--fight="):
			index = int(arg.trim_prefix("--fight="))
		elif arg.begins_with("--from="):
			told = true
	await get_tree().process_frame
	world._bot = null
	for card: String in Coach.CARDS:      # 안내 창이 떴다 사라지면 값이 흔들립니다
		world.coach.done[card] = true
	if not spots.is_empty():      # 자리를 옮겨 다니며 잴 때는 싸움과 장면이 끼어들어 사람과 카메라를 데려가지 않게 합니다
		if not told:      # 이긴 뒤의 모습(남는 안개, 숲에 든 빛)은 싸움과 장면의 표를 보고 만듭니다
			world._data.fights = []
			world.drama._rules = {}
		world.kiln._rules = {}
		for part: String in ["scenes", "bounds", "nudges"]:
			world._data.get("town", {}).erase(part)
	elif index >= 0:
		await _face(index)
	elif told:
		await _wait(func() -> bool: return world.dialog.open and world.dialog.full())
	print("PACE 창 %s" % get_window().size)      # --resolution 으로 크게 열어도 모니터보다 커지지는 않습니다. 맥북 화면의 값은 맥북 화면을 켜 두고 잽니다
	for way: PackedStringArray in _ways:
		for name in way:
			if name != "lights" and _find(name) == null:
				print("PACE 감출 것이 없음: ", name)
	var screen := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	RenderingServer.frame_pre_draw.connect(func() -> void: _drawing = Time.get_ticks_usec())
	for spot in spots:
		world.hero.position = world.settle(spot)
		if size != 1.0:
			world.town.look(spot, 0.01, size)
		await _measure(screen)
	if spots.is_empty():
		await _measure(screen)
	get_tree().quit()


func _process(_delta: float) -> void:
	if _safe:
		world.hero.safe = 1.0


## 지금의 화면을 잽니다.
func _measure(screen: RID) -> void:
	var took := _ways.map(func(_way: PackedStringArray) -> Dictionary: return {"frame": [], "step": [], "send": []})
	var tails := _ways.map(func(_way: PackedStringArray) -> String: return "")
	await get_tree().create_timer(1.2).timeout
	for round_ in ROUNDS if _ways.size() > 1 else 1:
		for i in _ways.size():
			_hide(_ways[i])
			await get_tree().create_timer(0.4).timeout
			await get_tree().process_frame
			var start := Time.get_ticks_usec()
			var last := start
			while last - start < _sec * 1000000.0:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				took[i].frame.append((now - last) / 1000.0)
				took[i].step.append((_drawing - last) / 1000.0)
				last = now
				took[i].send.append(RenderingServer.viewport_get_measured_render_time_cpu(screen))
			var lights := _lamps().filter(func(one: PointLight2D) -> bool: return one.enabled and one.is_visible_in_tree() and one.range_item_cull_mask > 0)
			tails[i] = "  묶음 %d 물건 %d 빛 %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), lights.size()]
			_show()
	for i in _ways.size():
		var line := "PACE %s %s" % [world.place, world.hero.position.round()]
		for part: String in took[i]:
			var all: Array = took[i][part]
			all.sort()
			line += "  %s %.1f/%.1f" % [part, all[all.size() / 2], all[int(all.size() * 0.99)]]
		print(line, tails[i], "" if _ways[i].is_empty() else "  뺀 것 %s" % ",".join(_ways[i]))
	if _shots != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(_shots.path_join("%s_%d_%d.png" % [world.place, world.hero.position.x, world.hero.position.y]))


## index 번째 싸움의 한가운데. 적이 달려들 때까지 기다립니다.
func _face(index: int) -> void:
	for i in index + 1:
		world._seen[i] = true
	world.begin(index, true)
	world.hero.position = world.settle(Fight._point(world._data.fights[index].retry))
	if world.party.on():
		world.party.gather()
	world.cut_to(world._hero_view())
	_safe = true
	await _wait(func() -> bool: return world.fighting)
	if world.mist:      # 그 싸움의 안개가 바로 다 짙어집니다
		world.mist.reset()
	await get_tree().create_timer(3.0).timeout


func _wait(ready: Callable) -> void:
	var from := Time.get_ticks_msec()
	while not ready.call():
		if Time.get_ticks_msec() - from > LIMIT * 1000.0:
			print("PACE 시작되지 않음")
			return
		await get_tree().process_frame


## 빛은 감추어도 장면이 다시 켤 때가 있어, 켜 둔 채 아무 데도 닿지 않게 합니다. 켜져 있기만 한 빛은 시간을 먹지 않습니다.
func _hide(way: PackedStringArray) -> void:
	for name in way:
		if name == "lights":
			for lamp: PointLight2D in _lamps():
				lamp.range_item_cull_mask = 0
			continue
		var one := _find(name)
		if one and one.visible:
			one.visible = false
			_hidden.append(one)


func _show() -> void:
	for lamp: PointLight2D in _lamps():
		lamp.range_item_cull_mask = 1
	for one: Object in _hidden:
		if is_instance_valid(one):
			one.visible = true
	_hidden.clear()


## Fight 의 그 이름의 마디. 감출 수 있는 것이 아니거나 이 맵에 없으면 null.
func _find(name: String) -> Object:
	var one: Object = world
	for part in name.split("."):
		one = one.get(part) if one else null
	return one if one is CanvasItem or one is CanvasLayer else null


func _lamps() -> Array:
	return world.find_children("*", "PointLight2D", true, false)
