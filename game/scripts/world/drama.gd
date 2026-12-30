class_name Drama
extends Node
## 싸움의 앞뒤에 장면이 나오는 맵의 바탕입니다. 장면은 맵마다 이것을 이어받아 적습니다: unsheathe.gd(들꽃 고개), sack.gd 와 그것을 이어받은 grove.gd(붉은 안개 숲). 그런 장면이 없는 맵에서는 아무 일도 하지 않습니다.
## 이어받은 쪽이 적는 것: setup(물건과 층을 미리 만들어 감춰 둠), _open(싸움 앞의 장면), _after(이긴 뒤에 볼 장면), _lay(이미 본 장면까지의 모습), _mind(걸음마다), struck(주인공이 휘두를 때마다).
## 검은 띠와 어둠은 Ending 의 것을 빌려 쓰고, 카메라는 여기서 직접 움직입니다(_view. 0초면 뚝 끊어 보임).
## 이긴 뒤의 장면을 봤는지는 Passage.tale 에 맵의 이름으로 적습니다(town.gd 와 같은 모양이라 did 로 물을 수 있음). 싸움 앞의 장면은 Fight._seen 이 압니다.

const WALK := 170.0             # 장면에서 걷는 빠르기와 달리는 빠르기
const RUN := 330.0
const STRAY := 700.0            # 싸우다가 장면의 자리에서 이보다 멀리 벗어나 이겼으면, 걸어오지 않고 어두워졌다가 그 자리에서 이어집니다(_gather)

var world: Fight
## 지금의 장면. 비어 있으면 장면이 아닙니다.
var beat := ""
## 장면 안의 대목. 시험이 읽고 사진을 찍습니다.
var moment := ""
## 켜 두면 이 장면은 걸을 때의 거리에서 봅니다(말없이 풍경만 보는 장면). 장면이 시작될 때마다 꺼집니다.
var afar := false
var _rules := {}
var _run := 0
var _skip := false
var _fresh := true              # 막 열렸거나 다시 시작한 뒤의 첫 걸음인지
var _road: Array[Vector2] = []  # 장면에서 주인공이 걸어갈 길과 빠르기
var _pace := WALK
var _poses := {}                # 사람 → 장면이 시키는 몸짓(_pose)
var _glides := {}               # 사람 → 옮겨 가는 자리(_glide)
var _looks := {}                # 사람 → 서 있는 동안 보는 쪽
var _cam := {}                  # 카메라가 옮겨 가는 중인 것(_view)
var _held := Sprite2D.new()     # 머리 위나 손에 들어 보이는 물건(_hold_up)
var _held_high := 0.0
var _held_t := 0.0
var _warming := []              # 처음 쓰는 순간에 멈칫하지 않게 미리 읽어 둘 그림 [[누구, 동작], ...]


## 맵 json 의 표로 장면을 차립니다.
func setup(rules: Dictionary) -> void:
	_rules = rules
	if on():
		_held.visible = false
		world.people_layer().add_child(_held)


func on() -> bool:
	return not _rules.is_empty()


## 이긴 뒤의 장면을 봤는지.
func did(id: String) -> bool:
	return id in world.passage.tale.get(world.place, {}).get("done", {}).get(world.place, [])


func _mark(id: String) -> void:
	world.passage.tale.get_or_add(world.place, {}).get_or_add("done", {}).get_or_add(world.place, []).append(id)
	world.save.mark()


## 장면을 그 자리에서 그칩니다.
func stop() -> void:
	if not on():
		return
	_run += 1
	beat = ""
	moment = ""
	afar = false
	_road.clear()
	_glides.clear()
	_looks.clear()
	_cam.clear()
	for who: Node2D in _poses.keys():
		_free(who)
	_held.visible = false
	Sound.soften(0.0)
	world.speech.clear()


## 싸움을 처음부터 다시 할 때. 무엇을 봤는지는 이 뒤에 정해지므로, 그 모습으로 두는 것은 그다음에(_settle) 합니다.
func reset() -> void:
	if on():
		stop()
		_fresh = true


## 싸움 앞의 장면(맵 json 의 싸움의 scene 의 act).
func play(scene: Dictionary) -> void:
	if _fresh:      # 맵이 열리자마자 벌써 그 자리에 서 있었습니다. 이 장면을 보기 전의 모습으로 둡니다
		world._seen.erase(world.fight)
		_settle()
		world._seen[world.fight] = true
	_open(scene.act)


## 말풍선의 말을 넘깁니다.
func press() -> void:
	_skip = true


func step(dt: float) -> void:
	if not on():
		return
	if not _warming.is_empty():
		_warming = _warming.filter(func(one: Array) -> bool: return not Figure.warm(one[0], one[1]))
	_settle()
	_move(dt)
	_mind(dt)
	if beat == "" and not world.over and not world.fighting and world.hero.alive():
		_after()


func _settle() -> void:
	if _fresh:
		_fresh = false
		_lay()


# --- 이어받은 쪽이 적는 것 ---

## 싸움 앞의 장면 act 를 엽니다.
func _open(_act: String) -> void:
	pass


## 싸우지 않고 걷는 동안 걸음마다 불립니다. 이긴 뒤에 볼 장면이 남았으면 여기서 엽니다.
func _after() -> void:
	pass


## 막 열렸거나 다시 시작했을 때, 이미 본 장면까지의 모습으로 둡니다.
func _lay() -> void:
	pass


## 장면이 아닐 때에도 걸음마다 할 일.
func _mind(_dt: float) -> void:
	pass


## 싸우다가 주인공이 휘둘렀습니다(판정의 값 rules). fire 면 불타는 대검이나 터진 불입니다. 벨 수 있는 물건이 있는 장면만 적습니다.
func struck(_blow: Dictionary, _fire := false) -> void:
	pass


## 싸우는 동안 주인공이 벨 수 있는 물건의 자리. 공격이 적에게 하듯 그쪽으로 돌아서고, 그 앞에서 멈춥니다(fight.gd 의 assist, lunge_room).
func targets() -> Array[Vector2]:
	return []


## 큰 괴물이 at 의 둘레 reach 에 떨어졌습니다. 그 밑에서 부서질 것이 있는 장면만 적습니다.
func crushed(_at_: Vector2, _reach: float) -> void:
	pass


# --- 도구 ---

static func _at(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


func _mate(id: String) -> Fellow:
	return world.party.mate_of(id)


func _who(id: String) -> Node2D:
	return world.hero if id == "hero" else _mate(id)


func _name(who: Node2D) -> String:
	return (who as Fellow).id if who is Fellow else "hero"


## 장면을 시작합니다. bars 가 아니면 검은 띠는 나중에 스스로 덮습니다. hush 가 아니면 지금 떠 있는 말풍선을 끝까지 둡니다(걸으며 나누던 말을 이어서 할 때).
func _start(id: String, bars := true, hush := true) -> int:
	_run += 1
	beat = id
	moment = ""
	afar = false
	world.over = true
	world.hero._want = ""
	if hush:
		world.speech.clear()      # 걸으며 나누던 말이나 싸우며 외치던 말
	for mate in world.party.mates:
		mate.following = false
	if bars:      # 싸움 앞의 두 장면
		world.ending.open()
		world._camp = Vector2.INF      # 여기까지 왔으니, 쓰러지면 지나온 쉼터가 아니라 이 싸움의 앞에서 다시 합니다
	return _run


## 장면을 닫고 조작을 돌려줍니다.
func _close() -> void:
	_road.clear()
	_glides.clear()
	_looks.clear()
	_cam.clear()
	for who: Node2D in _poses.keys():
		_free(who)
	for mate in world.party.mates:
		mate.following = true
		mate.figure.position.y = 0.0
	_held.visible = false
	beat = ""
	moment = ""
	afar = false
	world.ending.walk = Vector2.ZERO
	world.ending.finish()
	world.over = false


## who 가 motion 의 first 째 장부터 count 장을 1초에 fps 장씩 보입니다. count 가 음수면 거꾸로입니다.
## 다 보이면 마지막 장에 멈추고, back 을 적으면(0 이상) 그 장부터 되풀이합니다.
func _pose(who: Node2D, motion: String, first := 0, count := 1, fps := 10.0, back := -1) -> void:
	_poses[who] = {"first": first, "count": count, "fps": fps, "back": back, "t": 0.0}
	who.set("staged", motion)
	who.set("staged_frame", first)


func _free(who: Node2D) -> void:
	_poses.erase(who)
	if is_instance_valid(who):
		who.set("staged", "")


## who 를 to 로 sec 초에 옮깁니다. swift 면 지나간 자리에 잔상이 남고, hop 을 적으면 그 높이로 폴짝 뜁니다.
func _glide(who: Node2D, to: Vector2, sec: float, swift := false, hop := 0.0) -> void:
	_glides[who] = {"from": who.position, "to": to, "sec": sec, "t": 0.0, "swift": swift, "hop": hop}


## 그 자리에 세웁니다. 넘겨서 아직 오지 못했을 때에도 다음 대목이 어긋나지 않게 합니다.
func _put(who: Node2D, at: Vector2) -> void:
	_glides.erase(who)
	if who == world.hero:
		_road.clear()
	else:
		(who as Fellow)._detour.clear()
		(who as Fellow).following = false
		(who as Fellow).figure.position.y = 0.0
	if who.position.distance_to(at) > 16.0:
		who.position = at


func _send(id: String, to: Array, pace: float) -> void:
	_mate(id).dash(_at(to), pace)


## to 로 가는 길에서, 길의 끝에서 far 만큼 앞까지 옮겨 둡니다. 화면에 보이면 그대로 둡니다.
func _near_by(who: Node2D, to: Vector2, far: float) -> void:
	if world.shown().grow(90.0).has_point(who.position):
		return
	var way: Array[Vector2] = world.way_to(who.position, to)
	var left := far
	var here := to
	for i in range(way.size() - 1, -1, -1):
		var gap := here.distance_to(way[i])
		if gap >= left:
			who.position = world.settle(here.move_toward(way[i], left))
			return
		left -= gap
		here = way[i]


## 이긴 뒤의 장면을 여는 손. 싸우다가 장면의 자리 at 에서 멀리(STRAY) 벗어나 있으면, 어두워졌다가 카메라 see([x, y, 크기])에서 이어집니다. 검은 띠를 덮은(ending.open) 뒤에 부르고, 바로 이어서 _near_by 로 모두를 길목에 세웁니다.
## 그사이 처음으로 돌아갔으면 false 입니다.
func _gather(at: Vector2, see: Array, run: int) -> bool:
	if world.hero.position.distance_to(at) <= STRAY:
		return true
	world.ending.dark(1.0, 0.4)
	if not await _until(world.ending.covered, 1.0, run, true):
		return false
	_cam.clear()
	world.ending.zoom = see[2]
	world.ending.look = _at(see)
	world.cut_to(_at(see))
	world.ending.dark(0.0, 0.7)
	return true


func _walk_to(at: Vector2, pace: float) -> void:
	_pace = pace
	_road = world.way_to(world.hero.position, at)


## 머리 위로(또는 손에) 물건을 들어 보입니다.
func _hold_up(icon: String, at: Vector2, high: float) -> void:
	_held.texture = load("res://assets/ui/%s.png" % icon)
	_held.position = at
	_held_high = high
	_held_t = 0.0
	_held.offset = Vector2(0, -high * 0.6)
	_held.visible = true


func _move(dt: float) -> void:
	for who: Node2D in _poses:
		var one: Dictionary = _poses[who]
		one.t += dt
		var gone := int(one.t * one.fps)
		var most := absi(one.count) - 1
		if gone > most and one.back >= 0:
			gone = one.back + (gone - one.back) % (most + 1 - one.back)
		who.set("staged_frame", one.first + signi(one.count) * mini(gone, most))
	for who: Node2D in _glides.keys():
		var one: Dictionary = _glides[who]
		one.t += dt
		var x := clampf(one.t / one.sec, 0.0, 1.0)
		who.position = (one.from as Vector2).lerp(one.to, x)
		if one.swift:
			(who as Fellow)._leave_ghost(dt)
		if one.hop > 0.0:
			who.get("figure").position.y = -one.hop * sin(x * PI)
		if x >= 1.0:
			_glides.erase(who)
	if _held.visible:      # 톡 튀어 올라 자리를 잡습니다
		_held_t += dt
		_held.offset.y = -_held_high * (1.0 - 0.4 * pow(1.0 - minf(_held_t / 0.22, 1.0), 2.0))
	for who: Node2D in _looks:
		if not _poses.has(who) and (_road.is_empty() if who == world.hero else not (who as Fellow).dashing()):
			who.set("facing", (_looks[who] as Vector2).normalized())


## 카메라를 sec 초에 걸쳐 옮깁니다. 0초면 뚝 끊어 보입니다.
func _view(at: Vector2, size: float, sec := 0.0) -> void:
	_cam = {"from": world.view(), "to": at, "small": world.ending.zoom, "size": size, "sec": sec, "t": 0.0}


func _process(_delta: float) -> void:
	if on():
		_settle()      # 이어 해서 화면이 아직 밝아지는 동안에도, 숨어 있어야 할 것이 보이지 않게 합니다
	if beat == "":
		return
	var hero := world.hero
	while not _road.is_empty() and hero.position.distance_to(_road[0]) < 9.0:
		_road.remove_at(0)
	world.ending.walk = (_road[0] - hero.position).normalized() * _pace / Rules.HERO.speed if not _road.is_empty() else Vector2.ZERO
	if _cam.is_empty():
		return
	_cam.t += _beat()
	var x := smoothstep(0.0, 1.0, _cam.t / _cam.sec) if _cam.sec > 0.0 else 1.0
	var at: Vector2 = (_cam.from as Vector2).lerp(_cam.to, x)
	world.ending.look = at
	world.ending.zoom = lerpf(_cam.small, _cam.size, x)
	world.cut_to(at)


## 말풍선으로 한 마디. 누르면 바로 넘어갑니다. sec 를 적지 않으면 읽을 만큼 보입니다.
func _bubble(who: Node2D, text: String, run: int, sec := 0.0) -> bool:
	var stay := sec if sec > 0.0 else Speech.reading(text)
	world.speech.clear()
	world.speech.say(who, text, 0.0, stay + 0.1)
	return await _pass(stay, run)


## 대화 창으로 한 마디. 누를 때까지 기다립니다.
func _say(line: Array, run: int) -> bool:
	world.dialog.say(line[0], line[1])
	while not world.dialog.passed:
		await get_tree().process_frame
		if run != _run:
			return false
	return true


## sec 초를 기다립니다. 누르면 바로 지나가고(firm 이면 넘어가지 않음), 그 사이 처음으로 돌아갔으면 false 입니다.
func _pass(sec: float, run: int, firm := false) -> bool:
	return await _until(func() -> bool: return false, sec, run, firm)


## 그렇게 될(done) 때까지, 길어도 sec 초를 기다립니다.
func _until(done: Callable, sec: float, run: int, firm := false) -> bool:
	_skip = false
	var left := sec
	while left > 0.0 and (firm or not _skip) and not done.call():
		await get_tree().process_frame
		if run != _run:
			return false
		left -= _beat()
	return true


func _beat() -> float:
	return 0.0 if get_tree().paused else get_process_delta_time()
