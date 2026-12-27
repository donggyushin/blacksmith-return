class_name Comeback
extends Node
## 보초들을 이긴 뒤 우두머리가 철퇴를 들고 돌아오는 장면(기획서 4.7 의 5번, 14장의 57번). 맵 json 의 싸움의 comeback 을 읽습니다(tools/art/den.py 의 COMEBACK).
## 북쪽 어둠에서 사슬 끄는 소리 → 동행이 곁으로 달려와 알아챔 → 우두머리가 쇠공을 끌며 걸어 나옴 → 셋이 마주 서서 말을 나눔
## → 그대로 싸움이 시작되고, 동행은 외치며 물러납니다. 쓰러져 다시 할 때는 나오지 않습니다(Fight 의 _seen).
## 카메라와 검은 띠, 터지는 불은 Ending 의 것을 빌려 씁니다. 대검은 불타는 모습만 보이고, 싸움에 쓰는 열과 남은 불은 그대로입니다.

const PACE := 150.0        # 우두머리가 걸어오는 빠르기
const DARK := 1.8          # 어둠에서 다 드러나기까지
const AGAIN := 2.6         # 동행의 말을 읽는 동안 사슬 소리가 되풀이되는 간격
const RUSH := 380.0        # 동행이 곁으로 달려오는 빠르기
const OUTSIDE := 90.0      # 멀리 있던 동행은 화면 밖 이만큼에서 달려 들어옵니다
const BESIDE := 88.0       # 동행이 주인공의 곁에 서는 거리
const GO := 1.3            # 카메라가 북쪽 길로 가는 시간
const GATE := Vector2(0, 215)      # 우두머리가 나타나는 자리에서, 걸어 나오는 동안 카메라가 볼 자리까지
const TURN := 330.0        # 우두머리가 이만큼 걸어 나오면 카메라가 함께 내려옵니다
const CLOSE := 1.12        # 조용해지는 한마디에 다가가는 크기
const PAUSE := 0.6         # 그 한마디 앞의 침묵

var world: Fight
## 지금의 마디: hush, hear, come, talk. 비어 있으면 이 장면이 아닙니다. 시험이 읽습니다.
var beat := ""
var _run := 0
var _road: Array[Vector2] = []      # 주인공이 걸어갈 길
var _pan: Tween
var _eyes: Node2D                   # 서 있는 두 사람이 보는 사람
var _raised := false                # 불타는 대검을 치켜들고 있는지


func stop() -> void:
	_run += 1
	beat = ""
	_road.clear()
	_eyes = null
	_raised = false
	if _pan:
		_pan.kill()


func play(boss: FlailChief, scene: Dictionary) -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var guest := world.guest
	var stage := world.ending
	var gate := Fight._point(scene.way[0])
	# 1. 조용해집니다. 동행이 곁으로 달려옵니다
	beat = "hush"
	world.over = true
	hero.pose_fire(-1)      # 보초들과 싸우던 불이 남아 있어도, 치켜들 때 다시 솟게 감춰 둡니다. 남은 불은 싸움이 시작되면 이어집니다
	boss.veil()
	stage.open()
	Sound.stop_music(1.2)
	_call_mate()
	if not await _wait(1.2, run):
		return
	# 2. 북쪽 어둠에서 사슬 끄는 소리가 납니다. 동행이 알아챕니다
	beat = "hear"
	_far_chain(-3.0)
	hero.facing = (gate - hero.position).normalized()
	var left := 2.6
	while guest.dashing() and left > 0.0:
		await get_tree().process_frame
		if run != _run:
			return
		left -= _beat()
	guest.facing = (gate - guest.position).normalized()
	if not await _wait(0.5, run):
		return
	world.dialog.say("reed", scene.hear)
	left = 0.7
	while not world.dialog.passed:
		await get_tree().process_frame
		if run != _run:
			return
		left -= _beat()
		if left <= 0.0:
			left = AGAIN
			_far_chain(0.0)
	world.dialog.close()
	# 3. 우두머리가 쇠공을 끌며 어둠에서 걸어 나옵니다. 그동안 두 사람은 마주 설 자리로 갑니다
	beat = "come"
	stage.look = world.view()
	_pan = create_tween()
	_pan.tween_property(stage, "look", gate + GATE, GO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	stage.drift(1.15, 2.0)
	guest.dash(Fight._point(scene.mate), Rules.HERO.speed)
	_road = world.way_to(hero.position, Fight._point(scene.hero))
	if not await _wait(GO - 0.2, run):
		return
	_eyes = boss
	boss.tread(scene.way, PACE)
	boss.unveil()
	boss.create_tween().tween_method(boss.shade, 0.0, 1.0, DARK)
	world.play_map_music()
	var stand := Fight._point(scene.way[-1])
	var back := false
	while boss.treading():
		if boss.position.y > gate.y + TURN:
			if not back:
				back = true
				stage.drift(1.0, 2.2)
			stage.look = (gate + GATE).lerp(_frame(1.0, scene, boss), smoothstep(gate.y + TURN, stand.y, boss.position.y))
		await get_tree().process_frame
		if run != _run:
			return
	left = 2.0
	while (guest.dashing() or not _road.is_empty()) and left > 0.0:
		await get_tree().process_frame
		if run != _run:
			return
		left -= _beat()
	_arrive(Fight._point(scene.hero))
	# 4. 마주 서서 말을 나눕니다
	beat = "talk"
	_face(boss, hero)
	if not await _wait(0.5, run):
		return
	for line: Array in scene.talk:
		if line.size() > 2 and not await _cue(line[2], scene, boss, run):
			return
		world.dialog.say(line[0], line[1])
		while not world.dialog.passed:
			await get_tree().process_frame
			if run != _run:
				return
	# 5. 말이 끝나자마자 싸움이 시작됩니다
	world.dialog.close()
	stop()
	Sound.play("flail_yank", 0.0)
	stage.finish()
	world.face_again(scene.shout)


## 말하기 전에 일어나는 일.
func _cue(what: String, scene: Dictionary, boss: FlailChief, run: int) -> bool:
	var hero := world.hero
	match what:
		"raise":      # 불을 푸는 동작(Hero 의 release)과 같은 그림입니다. 적은 다치지 않습니다
			world.dialog.close()
			hero.staged = "slam"
			hero.staged_frame = hero.figure.columns("slam") - 1
			Sound.play("swing_heavy", -4.0)
			if not await _wait(0.24, run):
				return false
			hero.staged = "overhead"
			_raised = true
			hero.pose_fire(1)
			world.flare()
			return await _wait(0.5, run)
		"turn":
			world.dialog.close()
			_lower()
			_face(boss, world.guest)
			return await _wait(0.45, run)
		"hush":
			world.dialog.close()
			Sound.soften(-24.0)
			_near(CLOSE, 1.6, scene, boss)
			return await _wait(PAUSE, run)
		"loud":
			Sound.soften(0.0)
			_near(1.0, 0.8, scene, boss)
			_face(boss, hero)
	return true


func _process(_delta: float) -> void:
	if beat == "":
		return
	var hero := world.hero
	if _raised:
		hero.staged_frame = hero.figure.columns("overhead") - 2 + int(world.clock * 7.0) % 2
	while not _road.is_empty() and hero.position.distance_to(_road[0]) < 9.0:
		_road.remove_at(0)
	world.ending.walk = (_road[0] - hero.position).normalized() if not _road.is_empty() else Vector2.ZERO
	if _eyes != null:
		if _road.is_empty() and hero.state == "idle":
			_face(hero, _eyes)
		if not world.guest.dashing():
			_face(world.guest, _eyes)


## 동행이 주인공의 곁으로 달려옵니다. 멀리 물러나 있었으면 화면 바로 밖에서부터 달려옵니다.
func _call_mate() -> void:
	var guest := world.guest
	var side := _beside()
	var road := world.way_to(guest.position, side)
	var seen := Rect2(world.view(), Vector2.ZERO).grow_individual(640.0, 360.0, 640.0, 360.0)
	if not seen.grow(OUTSIDE).has_point(guest.position):
		for i in range(road.size() - 1, -1, -1):
			if not seen.grow(OUTSIDE).has_point(road[i]):
				guest.place(road[i], Vector2.UP)
				break
	guest.dash(side, RUSH)


## 주인공의 곁에서 동행이 설 만한 자리. 가까운 쪽부터 봅니다.
func _beside() -> Vector2:
	var at := world.hero.position
	var near := signf(world.guest.position.x - at.x)
	for way: Vector2 in [Vector2(near if near != 0.0 else -1.0, 0.15), Vector2(-near if near != 0.0 else 1.0, 0.15), Vector2(0, 0.8), Vector2(0, -0.8)]:
		var spot := at + way * BESIDE
		if world.settle(spot).distance_to(spot) < 2.0 and world.open_line(at, spot):
			return spot
	return at


## 가지 못하고 걸려 있으면 제자리에 세웁니다.
func _arrive(at: Vector2) -> void:
	_road.clear()
	world.ending.walk = Vector2.ZERO
	if world.hero.position.distance_to(at) > 24.0:
		world.hero.position = at


## 치켜든 대검을 어깨에 메고 불을 거둡니다.
func _lower() -> void:
	_raised = false
	world.hero.staged = ""
	world.hero.pose_fire(0)


## 검은 띠와 대화 창 사이에 세 사람이 모두 들어오는 카메라의 자리.
func _frame(size: float, scene: Dictionary, boss: FlailChief) -> Vector2:
	var stand := Fight._point(scene.way[-1])
	var hero := Fight._point(scene.hero)
	var mate := Fight._point(scene.mate)
	var middle := (stand.y - boss.head + maxf(hero.y, mate.y)) * 0.5
	var clear := (Cinema.BAR + world.dialog.place().position.y - 20.0) * 0.5      # 이름표가 창 위로 20px 나와 있습니다
	return Vector2((stand.x + mate.x) * 0.5, middle + (get_viewport().get_visible_rect().size.y * 0.5 - clear) / size)


func _near(size: float, sec: float, scene: Dictionary, boss: FlailChief) -> void:
	world.ending.drift(size, sec)
	world.ending.look = _frame(size, scene, boss)


static func _face(who: Node2D, at: Node2D) -> void:
	who.set("facing", (at.position - who.position).normalized())


func _far_chain(volume_db: float) -> void:
	if Sound.has("chain_far"):
		Sound.play("chain_far", volume_db)


## 멈춤 화면에서는 흐르지 않는, 한 프레임의 시간.
func _beat() -> float:
	return 0.0 if get_tree().paused else get_process_delta_time()


func _wait(sec: float, run: int) -> bool:
	await get_tree().create_timer(sec, false).timeout
	return run == _run
