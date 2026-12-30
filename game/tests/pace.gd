extends Node
## 한 장을 만드는 데 걸리는 시간을 잽니다. 다른 시험이 함께 돌고 있으면 크게 흔들리니, 조용할 때 낮과 밤처럼 두 맵을 나란히 견줍니다.
##   ./game/tests/godot.sh --behind --path game --disable-vsync --max-fps 0 -- --map=village_night --pace [--at=2480,2700;4150,2270] [--zoom=0.262] [--off=smoke,breeze]
## 자리마다(없으면 서 있는 자리에서) 잠깐 숨을 고른 뒤 SEC 초 동안 재어 가운데 값을 적습니다. frame 한 장이 나오기까지, step 그 가운데 게임이 셈하는 시간, send 그릴 거리를 보내는 시간(모두 ms), 그리는 묶음과 물건의 수.
## --zoom 은 마을에서 카메라를 그 자리에 두고 멀리 물러나게 하여(1 보다 작으면) 잽니다.
## --off 는 Fight 의 그 이름의 마디를 감추고 잽니다. 무엇이 느린지 하나씩 빼 보며 찾습니다. lights 는 모든 빛을, ground 는 땅을 감춥니다.

const SEC := 1.5

var world: Fight


func _ready() -> void:
	var spots: Array[Vector2] = []
	var off: PackedStringArray = []
	var size := 1.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--at="):
			for pair in arg.trim_prefix("--at=").split(";"):
				spots.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))
		elif arg.begins_with("--zoom="):
			size = float(arg.trim_prefix("--zoom="))
		elif arg.begins_with("--off="):
			off = arg.trim_prefix("--off=").split(",")
	await get_tree().process_frame
	world._bot = null
	if not spots.is_empty():      # 자리를 옮겨 다니며 잴 때는 싸움과 장면이 끼어들어 사람과 카메라를 데려가지 않게 합니다
		world._data.fights = []
		world.kiln._rules = {}
		world.drama._rules = {}
		for part: String in ["scenes", "bounds", "nudges"]:
			world._data.get("town", {}).erase(part)
	else:
		spots.append(world.hero.position)
	print("PACE 창 %s" % get_window().size)      # --resolution 으로 크게 열어도 모니터보다 커지지는 않습니다. 맥북 화면의 값은 맥북 화면을 켜 두고 잽니다
	var screen := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	for spot in spots:
		world.hero.position = world.settle(spot)
		if size != 1.0:
			world.town.look(spot, 0.01, size)
		await get_tree().create_timer(1.2).timeout
		_hide(off)
		await get_tree().create_timer(0.4).timeout
		var took := {"frame": [], "step": [], "send": []}
		var start := Time.get_ticks_usec()
		var last := start
		while last - start < SEC * 1000000.0 or took.frame.size() < 20:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			took.frame.append((now - last) / 1000.0)
			last = now
			took.step.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			took.send.append(RenderingServer.viewport_get_measured_render_time_cpu(screen))
		var line := "PACE %s %s" % [world.place, world.hero.position.round()]
		for part: String in took:
			took[part].sort()
			line += "  %s %.1f" % [part, took[part][took[part].size() / 2]]
		var lights := world.find_children("*", "PointLight2D", true, false).filter(func(one: PointLight2D) -> bool: return one.enabled and one.is_visible_in_tree())
		print(line, "  묶음 %d 물건 %d 빛 %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), lights.size()], "" if off.is_empty() else "  뺀 것 %s" % [off])
	get_tree().quit()


func _hide(off: PackedStringArray) -> void:
	for name in off:
		if name == "lights":
			for one: PointLight2D in world.find_children("*", "PointLight2D", true, false):
				one.visible = false
		elif world.get(name) is CanvasItem or world.get(name) is CanvasLayer:
			world.get(name).visible = false
		else:
			print("PACE 감출 것이 없음: ", name)
