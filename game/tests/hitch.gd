extends Node
## 화면이 멈칫하는 자리를 찾습니다. 맵을 지나가는 다른 시험에 얹어 쓰고, 이것은 보기만 합니다. 맵마다 차례로 재는 것은 measure_hitch.sh 입니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 --disable-vsync --resolution 2880x1800 -- --map=village --village --stop --read=0.3 --hitch [--over=40]
## 한 장이 40ms(--over) 넘게 걸릴 때마다 HITCH 한 줄: 맵을 연 뒤 흐른 진짜 시간(초), 나오던 장면, 걸린 시간(괄호 안은 그 가운데 스크립트가 도는 데 든 시간 + 그리는 데 든 시간), 그 장에서 그림 메모리가 늘었으면 그 크기, 처음 쓴 시트와 소리, 나와 있던 말. 눈싸움 판이 열려 있으면 장면 대신 판의 이름입니다. 화면이 다 덮여 있었으면 (어둠), 가방이나 멈춤 화면이 떠 있었으면 (멈춤)이 붙습니다.
## 맵을 떠날 때 HITCH 맵 한 줄로 모아 적고, 이야기의 틀이 미리 읽어 두지 못한 시트가 있으면 그 이름을 이어 적습니다(표에 없는 몸짓이면 stage 의 SHEETS 에 적습니다. rehearsal.gd). 다른 시험이 함께 돌면 크게 흔들리니 조용할 때 잽니다.

const OPENING := 5      # 맵이 열린 뒤 이만큼의 장은 로딩 화면이 가립니다(ui/loading.gd)

var world: Fight
var _over := 40.0
var _was := 0
var _drew := 0          # 앞 장을 그리는 데 든 시간(마이크로초)
var _draw_from := 0
var _begun := 0         # 이번 장의 스크립트가 돌기 시작한 때
var _full := 0.0        # 앞 장까지의 그림 메모리(MB)
var _clock := 0.0
var _many := 0
var _took: Array[float] = []
var _slow := {"보이는 동안": [], "가려진 동안": []}
var _sheets := {}       # 여기서 이미 본 시트
var _sounds := 0
var _known := {}        # 바로 앞 장에서, 미리 읽혀 있던 시트
var _cold: Array[String] = []
var _memory := 0.0      # 그림이 차지하는 메모리(MB): 맵이 열린 뒤, 가장 많을 때
var _most := 0.0
var _fullest := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # 가방이 열려 있는 동안 함께 멈추면, 열어 둔 시간이 통째로 한 장으로 잡힙니다
	process_priority = 2000
	get_tree().process_frame.connect(func() -> void: _begun = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _draw_from = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _drew = Time.get_ticks_usec() - _draw_from)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--over="):
			_over = float(arg.trim_prefix("--over="))


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _was) / 1000.0
	_was = now
	_many += 1
	var grown := _held() - _full
	_full += grown
	var used: Array = Figure._sheets.keys().filter(func(path: String) -> bool: return Figure._sheets[path] != null and not _sheets.has(path))
	var name_of := func(path: String) -> String: return path.get_slice("characters/", 1).trim_suffix(".png")
	if _many > OPENING and (world.town.on() or _bout() != ""):
		_cold.append_array(used.filter(func(path: String) -> bool: return not _known.has(path)).map(func(path: String) -> String: return "%s(%s)" % [name_of.call(path), _scene()]))
	_known = Figure._ahead.duplicate()
	var fresh: Array = used.map(name_of) + Sound._streams.keys().slice(_sounds)
	for path: String in used:
		_sheets[path] = true
	_sounds = Sound._streams.size()
	if _many <= OPENING:
		_memory = _held()
		return
	if _held() > _most:
		_most = _held()
		_fullest = _weigh()
	_clock += ms / 1000.0
	_took.append(ms)
	if ms < _over:
		return
	var hidden: bool = world.ending.covered() or world.passage.busy
	_slow["가려진 동안" if hidden else "보이는 동안"].append(ms)
	print("HITCH %6.1f초 %-10s %3.0fms(%2.0f+%2.0f)%s%s%s %s 말 '%s'" % [_clock, _scene(), ms, (now - _begun) / 1000.0, _drew / 1000.0, " 그림 +%.1fMB" % grown if grown > 0.1 else "", " (어둠)" if hidden else "", " (멈춤)" if get_tree().paused else "", fresh, world.dialog.showing().left(16)])


func _exit_tree() -> void:
	if _took.is_empty():
		return
	_took.sort()
	var seen: Array = _slow["보이는 동안"]
	print("HITCH 맵 %s: %.0fms 넘게 멈칫한 것이 보이는 동안 %d번(가장 긴 것 %.0fms), 가려진 동안 %d번. 한 장의 가운데 %.1fms, 95%%째 %.1fms. 그림 메모리 %.0fMB 에서 많게는 %.0fMB" % [
		world.place, _over, seen.size(), seen.max() if not seen.is_empty() else 0.0, _slow["가려진 동안"].size(), _took[_took.size() / 2], _took[int(_took.size() * 0.95)], _memory, _most])
	print("HITCH 가장 많을 때의 시트 %s: %s" % [world.place, _fullest])
	if not _cold.is_empty():
		print("HITCH 미리 읽지 않고 쓴 시트 %s: %s" % [world.place, ", ".join(_cold)])


## 지금 나오는 장면이나 열려 있는 눈싸움 판.
func _scene() -> String:
	return "판 " + _bout() if _bout() != "" else world.town.playing if world.town.playing != "" else "-"


func _bout() -> String:
	return world.snowfight.bout() if world.snowfight and world.snowfight.on() else ""


func _held() -> float:
	return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0


## 지금 붙잡고 있는 시트의 크기를 모두 더한 것과, 큰 사람부터 몇.
func _weigh() -> String:
	var by := {}
	var all := 0.0
	for held: Dictionary in [Figure._sheets, Figure._ahead]:
		for path: String in held:
			if held[path] != null:
				var mb: float = held[path].get_width() * held[path].get_height() * 4 / 1048576.0
				var who := path.get_slice("characters/", 1).get_slice("/", 0)
				by[who] = by.get(who, 0.0) + mb
				all += mb
	var names := by.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return by[a] > by[b])
	return "모두 %.0fMB. %s" % [all, ", ".join(names.slice(0, 12).map(func(who: String) -> String: return "%s %.0f" % [who, by[who]]))]
