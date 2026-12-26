extends Node
## T자 굴의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=burrow --fork [--shots=폴더]
## 새 굴의 서쪽 끝에서 넘어가기 → 리드를 따라 갈림길로 → 줄기가 아니라 서쪽으로 가면 리드가 말하며 막고 곁으로 돌아옴
## → 줄기로 내려가면 조작을 거두고 나란히 걸으며 말을 나눔(줄마다 Space 로 빨리 넘김. 남은 길은 달려감) → 줄기의 끝에 서서 한마디 하고 조작이 돌아옴(저절로 넘어가지 않음)
## → 어귀로 되돌아가도 다시 나오지 않고, 리드가 따라옴 → 처음부터 다시: 리드가 줄기로 내려간 뒤에 서쪽에 들르고, 이번에는 아무 키도 누르지 않음
## → 처음부터 다시: 서쪽에 들르지 않고, 아무 키도 누르지 않음 → 조작이 돌아온 뒤 걸어서 돌아온 공터로.
## `--talk=auto` 나 `--talk=fast` 를 더하면 그 대화만 봅니다(사진을 찍을 때).
## 끝까지 가면 FORK OK, 어긋나면 FORK FAIL.

var world: Fight
var _shots := ""
var _time := 0.0
var _all := 0.0
var _next := 0.0
var _every := 0.3      # 사진을 찍는 간격(초). --every=0.1 이면 걸음을 볼 수 있을 만큼 촘촘함
var _part := "enter"
var _asked := 0
var _was_asking := false
var _walked := 0.0
var _last := false      # 마지막 차례(대화 뒤에 공터로 넘어감)인지
var _late := false      # 리드가 줄기로 내려간 뒤에 서쪽으로 가는 차례인지
var _fast := true       # 줄마다 눌러 빨리 넘기는 차례인지
var _said: Array[String] = []
var _read := 0.0        # 지금 말을 읽은 시간
var _idle := 0.0        # 걷는 도중에 선 시간
var _top := 0.0         # 두 사람이 옆자리에 모인 뒤 가장 빨랐던 빠르기
var _quiet := 0.0       # 말이 끝난 뒤 말없이 걸은 시간
var _was := Vector2.ZERO
var _key_left := 0
var _way: Array[Vector2] = []

static var _came := false
static var _left := false
static var _talk_size := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		if arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		if arg.begins_with("--talk="):
			_last = true
			_fast = arg == "--talk=fast"
			_late = true


func _start(part: String) -> void:
	print("시험 %s %.1f 주인공 %s 리드 %s" % [part, _all, world.hero.position, world.guest.position])
	_part = part
	_time = 0.0


func think(dt: float) -> Vector2:
	_all += dt
	_time += dt
	if _shots != "" and _all > _next:
		_next = _all + _every
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%05d_%s.jpg" % [int(_all * 100.0), _part]), 0.92)
	if _time > (80.0 if _part == "talk" else 24.0):
		return _end("FAIL %s 에서 멈춤 %s, 리드 %s" % [_part, world.hero.position, world.guest.position], 1)
	return _act(world.hero, world.guest)


func _act(hero: Hero, guest: Companion) -> Vector2:
	if _left and world._data.has("hot"):
		if hero.hp != 61.0 or Rules.span(guest.position - hero.position) > 300.0:
			return _end("FAIL 돌아온 공터로 함께 넘어오지 않음 %s, 리드 %s" % [hero.position, guest.position], 1)
		return _end("OK 말 %d줄, 돌아온 공터로 함께 넘어옴" % _talk_size, 0)
	if not world._data.has("barred"):
		if not _came:
			_came = true
			hero.hp = 61.0
			hero.bag.add("potion", 4)
			hero.position = Vector2(330, 1150)
		return Vector2.LEFT
	var edge := Vector2(world._data.barred.edge[0], world._data.barred.edge[1])
	var far: float = world._data.barred.edge[2]
	var fork := Fight._point(world._data.lead[1])
	var end := Fight._point(world._data.lead[-1])
	if hero.position.distance_to(edge) < far - 3.0:
		return _end("FAIL 서쪽 팔로 들어감 %s" % hero.position, 1)
	match _part:
		"enter":
			if not _came:
				return _end("FAIL 새 굴에서 넘어오지 않음", 1)
			if hero.hp != 61.0 or hero.bag.count("potion") != Items.START.potion + 4 or not world.packed:
				return _end("FAIL 넘어오며 짐이 달라짐", 1)
			if hero.figure.who != "hero_bare" or not world.foes.is_empty():
				return _end("FAIL 맨손이 아니거나 적이 있음", 1)
			_start("lead" if _last else "arm")
		"arm":
			# 리드가 갈림길에서 기다리고, 주인공이 다가가면 아래로 내려갑니다
			if _late and guest.position.distance_to(Fight._point(world._data.lead[3])) < 20.0:
				_start("west")
			elif not _late and hero.position.distance_to(fork) < 90.0:
				_start("west")
			if hero.position.x > fork.x + 200.0 and guest.position.x > hero.position.x:
				return _end("FAIL 달리는 주인공이 리드를 앞지름 %s, 리드 %s" % [hero.position, guest.position], 1)
			return _to(hero, fork + Vector2(60, 0))
		"west":
			# 막힌 뒤에도 위아래로 비비며 계속 밀어 봅니다
			var asking: bool = world.speech.showing().has(world._data.barred.ask)
			if asking and not _was_asking:
				_asked += 1
				print("막힘 %s, 리드 %s 에서 말함" % [hero.position, guest.position])
				if hero.position.distance_to(edge) > far + 12.0:
					return _end("FAIL 서쪽으로 가지 않았는데 말함", 1)
			_was_asking = asking
			if _time > 6.0:
				if _asked == 0:
					return _end("FAIL 서쪽을 막으며 말하지 않음", 1)
				if Rules.span(guest.position - hero.position) > Companion.FAR + 10.0:
					return _end("FAIL 리드가 곁으로 돌아오지 않음 %s, 주인공 %s" % [guest.position, hero.position], 1)
				_walked = 0.0
				_start("down")
			return Vector2(-1.0, sin(_time * 2.5)).normalized()
		"down":
			if world.stroll.on:
				_talk()
				return Vector2.ZERO
			if _way.is_empty():
				_way = _stem()
			return _walk(hero)
		"talk":
			return _listen(hero, guest)
		"rest":
			# 아무것도 누르지 않으면 그 자리에 있어야 합니다
			if world.passage.busy or hero.position.distance_to(_was) > 2.0:
				return _end("FAIL 조작을 돌려받은 뒤 저절로 움직이거나 넘어감 %s" % hero.position, 1)
			if _time > 1.5:
				if _last:
					_left = true
					_talk_size = _said.size()
					_start("leave")
				else:
					_way.assign(_stem().slice(0, -1).filter(func(p: Vector2) -> bool: return p.y < hero.position.y))
					_way.reverse()
					_start("back")
		"back":
			# 어귀로 되돌아갔다가 다시 내려와도 말은 되풀이되지 않습니다
			if world.stroll.on or world.dialog.open:
				return _end("FAIL 대화가 두 번 나옴", 1)
			if hero.position.distance_to(_way[0]) < 20.0 and _way.size() == 1:
				_way = _stem()
				_walked = 0.0
				_start("after")
			return _walk(hero)
		"after":
			if world.stroll.on or world.dialog.open:
				return _end("FAIL 대화가 두 번 나옴", 1)
			var out := _walk(hero)
			if hero.position.distance_to(end) < 20.0:
				_walked += 1.0 / 60.0
				if _walked > 1.5:
					if Rules.span(guest.position - hero.position) > Companion.FAR + 10.0:
						return _end("FAIL 리드가 줄기로 따라오지 않음 %s" % guest.position, 1)
					world.restart()
					_way.clear()
					if _late:
						_last = true
						hero.hp = 61.0
						_start("lead")
					else:
						_late = true
						_fast = false
						_asked = 0
						_start("arm")
			return out
		"lead":
			if world.stroll.on:
				_talk()
				return Vector2.ZERO
			# 리드의 뒤를 따라갑니다
			return _to(hero, guest.position) if guest.position.distance_to(hero.position) > 55.0 else Vector2.ZERO
		"leave":
			return Vector2.DOWN
	return Vector2.ZERO


func _talk() -> void:
	_said.clear()
	_read = 0.0
	_idle = 0.0
	_quiet = 0.0
	_top = 0.0
	_start("talk")


## 나란히 걸으며 말을 나누는 동안. 조작은 듣지 않아야 하므로 위로 가라고 계속 시켜 봅니다.
func _listen(hero: Hero, guest: Companion) -> Vector2:
	var lines: Array = world._data.stroll.talk + world._data.stroll.arrive
	var many: int = world._data.stroll.talk.size()
	if not world.stroll.on:
		print("대화 %d줄, %.1f초, 말없이 간 시간 %.1f초, 도중에 선 시간 %.1f초, 가장 빠를 때 %d, 끝난 자리 %s" % [_said.size(), _time, _quiet, _idle, _top, hero.position])
		if _said.size() != lines.size():
			return _end("FAIL 말이 %d줄만 나옴" % _said.size(), 1)
		if world.cinema.busy or world.dialog.open or not hero.alive():
			return _end("FAIL 대화가 끝났는데 조작이 돌아오지 않음", 1)
		if _idle > 0.2:
			return _end("FAIL 걸음이 도중에 끊김", 1)
		if not _fast and (_quiet < 2.0 or _quiet > 4.0):
			return _end("FAIL 말이 끝난 뒤 말없이 걷는 시간이 2~4초가 아님", 1)
		if not _fast and _top > world._data.stroll.pace + 1.0:
			return _end("FAIL 넘기지 않았는데 달림", 1)
		if _fast and (_quiet > 7.0 or _top < 200.0):
			return _end("FAIL 빨리 넘겼는데 남은 길을 달려가지 않음", 1)
		_was = hero.position
		_start("rest")
		return Vector2.ZERO
	if not world.cinema.busy:
		return _end("FAIL 대화 중에 조작을 거두지 않음", 1)
	if world.dialog.asking():
		return _end("FAIL 저절로 넘어가는 말인데 누르라는 표시가 보임", 1)
	var apart := guest.position - hero.position
	if _time > 2.0 and (absf(apart.y) > 14.0 or absf(apart.x - world._data.stroll.apart * 2.0) > 14.0):
		return _end("FAIL 나란히 걷지 않음 %s, 리드 %s" % [hero.position, guest.position], 1)
	if _time > 2.0 and not world.stroll.arrived() and hero.position.y < _was.y + 0.05:
		_idle += 1.0 / 60.0
	_was = hero.position
	_top = maxf(_top, world.stroll.pace)
	var i: int = world.stroll.line
	var text := world.dialog.showing()
	if text == "":
		_quiet += 0.0 if world.stroll.arrived() else 1.0 / 60.0
		return Vector2.UP
	if _said.size() == i:
		if text != lines[i][1]:
			return _end("FAIL %d번째에 엉뚱한 말: %s" % [i, text], 1)
		if i >= many and not world.stroll.arrived():
			return _end("FAIL 줄기의 끝에 서기 전에 도착한 말을 함", 1)
		_said.append(text)
		_read = 0.0
	_read += 1.0 / 60.0
	if i >= many and _read > 0.5 and (guest.facing.x > -0.5 or hero.facing.x < 0.5):
		return _end("FAIL 멈춘 자리에서 서로를 보지 않음 %s %s" % [hero.facing, guest.facing], 1)
	if _fast and _read > 0.4:      # 한 번에 글자가 다 나오고, 한 번 더 누르면 넘어갑니다
		_read = 0.0
		_press_space()
	return Vector2.UP


## 사람이 누르는 것과 같은 길로 넘깁니다. 시험 봇이 있으면 게임이 키를 읽지 않으므로, 누르는 두 프레임만 자리를 비웁니다.
func _press_space() -> void:
	_key_left = 2
	world._bot = null
	_send(true)


func _send(down: bool) -> void:
	var event := InputEventAction.new()
	event.action = "roll"
	event.pressed = down
	Input.parse_input_event(event)


func _process(_delta: float) -> void:
	if _key_left > 0:
		_key_left -= 1
		if _key_left == 0:
			_send(false)
			world._bot = self
			if world.hero.state != "idle":
				_end("FAIL 말을 넘기다 구름", 1)


## 줄기를 내려가는 길.
func _stem() -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2(1000, 580)]      # 갈림길의 모퉁이에 걸리지 않게 가운데부터
	for row: Array in world._data.lead.slice(2):
		out.append(Fight._point(row))
	return out


func _walk(hero: Hero) -> Vector2:
	while _way.size() > 1 and hero.position.distance_to(_way[0]) < 20.0:
		_way.remove_at(0)
	return _to(hero, _way[0])


func _to(hero: Hero, at: Vector2) -> Vector2:
	return ((at - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)


func _end(text: String, code: int) -> Vector2:
	print("FORK " + text)
	get_tree().quit(code)
	return Vector2.ZERO
