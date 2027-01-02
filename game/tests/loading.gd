extends Node
## 로딩 화면의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --loading [--shots=폴더]
## 시작 화면에서 "시작하기"를 누른 뒤 맵을 차례로 넘겨 가며 봅니다.
##   - 길로 이어진 맵마다 이름과 그림과 한 줄이 적혀 있고, 그림 파일이 있는지(scripts/story/places.gd)
##   - 그 맵의 그림이 나오고, 대검이 다 달아오른 뒤에 맵이 열리는지. 볼 때마다 다른 그림이 나오는지
##   - 짐과 체력이 그대로인지, 보는 동안 Esc 를 눌러도 멈추지 않는지, 공격을 누르면 빨리 넘어가는지
##   - 맵이 바뀌는 동안 아무것도 가리지 않은 화면이 한 장도 없는지. 창이 있으면 바탕색을 자홍으로 바꾸고 화면의 점을 매 장 읽습니다
## 끝까지 가면 LOADING OK, 어긋나면 LOADING FAIL.
##   --shots=폴더   맵마다 대검이 반쯤 달아올랐을 때와 별이 반짝일 때를 찍습니다.
##   --part=den     그 맵으로 넘어가는 것만(쉼표로 여럿).   --every=0.1  촘촘히 찍음.
##   --told=turn,lake   --part 로 고른 맵의 이야기를 거기까지 한 것으로 치고 넘어갑니다(같은 맵의 밤이나 아침의 그림을 볼 때).
##   --time         화면을 읽지 않고 시간만 잽니다(--fixed-fps 를 빼고 돌립니다): 그림이 떠 있는 동안 가장 길었던 한 장과, 맵을 여느라 멈춘 시간.

const ROUTE := ["cave", "den", "burrow", "fork", "den_back", "jail_back", "lair", "cave_back", "mountain_back", "jail", "mountain", "mountain"]
const BLANK := Color(1, 0, 1)
const HP := 37.0
const PATIENCE := 40000    # 파일은 진짜 시간으로 읽히므로, 이만큼(ms)은 진짜 시간으로 기다립니다

var title: Title
var _shots := ""
var _every := 0.0
var _route: Array = ROUTE
var _told := []
var _full := 3             # 이만큼은 누르지 않고 끝까지 봅니다
var _seen := {}
var _bare := 0
var _next := 0.0
var _clock := 0.0
var _count := 0
var _time := false
var _tick := 0
var _long := 0            # 그림이 떠 있는 동안 가장 길었던 한 장(ms)
var _stall := 0           # 맵을 여는 동안 가장 길었던 한 장(ms)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Loading.quick = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		elif arg == "--time":
			_time = true
		elif arg.begins_with("--part="):
			_route = Array(arg.trim_prefix("--part=").split(","))
		elif arg.begins_with("--told="):
			_told = Array(arg.trim_prefix("--told=").split(","))
	if _shots != "":
		_full = 99
	RenderingServer.set_default_clear_color(BLANK)
	var wrong := _table()
	if wrong != "":
		return _end("FAIL " + wrong, 1)
	await _wait(1.6)
	if not title._items[0] == get_viewport().gui_get_focus_owner():
		return _end("FAIL 시작하기가 골라져 있지 않음", 1)
	title._begin()
	if not await _pass("mountain", false):
		return
	for to: String in _route:
		_full -= 1
		_world().hero.hp = HP
		_world().hero.bag.gold = 7
		if not _told.is_empty():
			_world().passage.tale[to] = {"done": {to: _told}}
		_world().passage._go(to)
		if not await _pass(to, _full <= 0):
			return
		if _world().hero.hp != HP or _world().hero.bag.gold != 7:
			return _end("FAIL %s 로 넘어가며 체력이나 돈이 바뀜 %.0f %d" % [to, _world().hero.hp, _world().hero.bag.gold], 1)
	if _seen.get("mountain", {}).size() < 2 and _route == ROUTE:
		return _end("FAIL 산속으로 세 번 들어갔는데 그림이 바뀌지 않음", 1)
	if _bare > 0:
		return _end("FAIL 가리지 않은 화면이 %d장 비침" % _bare, 1)
	_end("OK 맵 %d번, 비친 빈 화면 0장%s" % [_route.size() + 1, "(창이 없어 화면은 보지 않음)" if _headless() or _time else ""], 0)


func _table() -> String:
	var need := {Fight.FIRST_MAP: true}
	for file in DirAccess.get_files_at("res://assets/map"):
		if file.ends_with(".json"):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/map/" + file))
			if data is Dictionary:
				for exit: Dictionary in data.get("exits", []) + [data.get("plan", {"to": ""})]:      # plan 은 길을 고르고 떠나는 장면입니다
					need[exit.to] = true
	need.erase("")
	for map: String in need:
		if not Places.OF.has(map):
			return map + " 의 이름과 그림이 places.gd 에 없음"
	for map: String in Places.OF:
		for art: String in Places.OF[map].art:
			if not ResourceLoader.exists(Loading.ART % art):
				return map + " 의 그림이 없음: " + art
	return ""


## 로딩 화면이 떴다가 to 맵이 열릴 때까지. press 면 도중에 공격을 누릅니다.
func _pass(to: String, press: bool) -> bool:
	var start := _clock
	var since := Time.get_ticks_msec()
	while Loading.now == null:
		await get_tree().process_frame
		if _clock - start > 3.0:
			return _wrong("%s 로 넘어가는데 로딩 화면이 뜨지 않음" % to)
	var screen := Loading.now
	if screen.map != to:
		return _wrong("다른 맵의 로딩 화면이 뜸 %s %s" % [screen.map, to])
	while screen.beat == "read":
		await get_tree().process_frame
	start = _clock
	if screen._art.texture == null:
		return _wrong(to + " 의 그림이 뜨지 않음")
	if not _seen.has(to):
		_seen[to] = {}
	_seen[to][screen._art.texture.resource_path] = true
	await _wait(0.7)
	_tap("pause")
	var shot := false
	var glint := false
	while is_instance_valid(screen):
		await get_tree().process_frame
		if get_tree().paused:
			return _wrong("로딩 화면에서 Esc 를 누르자 멈춤")
		if press and _clock - start > 0.9:
			press = false
			_tap("attack")
		if not is_instance_valid(screen):
			break
		if screen.heat > 0.55 and not shot:
			shot = true
			_shoot(to)
		if screen._shine > 0.9 and not glint:
			glint = true
			_shoot(to + "_glint")
		if Time.get_ticks_msec() - since > PATIENCE:
			return _wrong("%s 에서 넘어가지 않음 (%s, 열 %.2f, 남은 파일 %s)" % [to, screen.beat, screen.heat, screen._wait])
	print("%-10s 로딩 화면 %.1f초%s" % [to, _clock - start, ", 그림이 떠 있는 동안 가장 긴 한 장 %d ms, 맵을 여느라 멈춘 시간 %d ms" % [_long, _stall] if _time else ""])
	_long = 0
	_stall = 0
	if not get_tree().current_scene is Fight or Passage.brought.get("map", Fight.FIRST_MAP) != to:
		return _wrong(to + " 맵이 열리지 않음")
	await _wait(1.0)
	return true


func _process(delta: float) -> void:
	_clock += delta
	var ms := (Time.get_ticks_usec() - _tick) / 1000
	_tick = Time.get_ticks_usec()
	if Loading.now and Loading.now.beat == "show":
		_long = maxi(_long, ms)
	elif Loading.now and Loading.now.beat == "open":
		_stall = maxi(_stall, ms)
	if _time:
		pass
	elif _headless():
		if Loading.now:
			OS.delay_msec(3)      # 창이 없으면 게임의 시간이 훨씬 빨리 흘러, 파일을 읽을 틈을 줍니다
		elif get_tree().current_scene == null:
			_bare += 1
	elif _clock > 0.2:
		var screen := get_viewport().get_texture().get_image()
		for at: Vector2 in [Vector2(0.5, 0.3), Vector2(0.02, 0.02), Vector2(0.98, 0.97)]:
			var dot := screen.get_pixelv(Vector2i(at * Vector2(screen.get_size() - Vector2i.ONE)))
			if dot.r > 0.9 and dot.g < 0.1 and dot.b > 0.9:
				_bare += 1
				print("빈 화면 %.2f초" % _clock)
				break
	if _every > 0.0 and _clock > _next:
		_next = _clock + _every
		_shoot("film")


func _world() -> Fight:
	return get_tree().current_scene as Fight


func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)


func _shoot(label: String) -> void:
	if _shots == "" or _headless():
		return
	get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%03d_%s.jpg" % [_count, label]), 0.93)
	_count += 1


func _wrong(text: String) -> bool:
	_end("FAIL " + text, 1)
	return false


func _wait(sec: float) -> Signal:
	return get_tree().create_timer(sec).timeout


func _end(text: String, code: int) -> void:
	print("LOADING " + text)
	get_tree().quit(code)


func _exit_tree() -> void:
	if Save.path() != "":
		DirAccess.remove_absolute(Save.path())      # 게임이 열리며 저장한 것
