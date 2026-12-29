class_name Lockup
extends Node
## 이긴 뒤 우두머리를 제 감옥에 가두는 장면(기획서 4.7 의 6, 7번). 두 토막이고 사이에 맵이 바뀝니다.
## take: 공터에서 무릎 꿇은 우두머리와 두 마디 → 어두워지고, 어둠 속에서 사슬을 끄는 소리와 철창이 닫히는 소리 → 감옥의 맵이 열립니다.
##       맵 json 의 싸움의 defeat(tools/art/den.py 의 DEFEAT)를 읽습니다.
## play: 감방에 앉은 우두머리와 철창 밖의 두 사람. 동행이 제 열쇠로 잠그고, 다음 자루의 실마리를 듣고 돌아서 나갑니다.
##       맵 json 의 lockup(tools/art/jail.py 의 LOCKUP)을 읽습니다.
## 카메라와 검은 띠, 일러스트 컷은 Ending 의 것을 빌려 씁니다.

const RUSH := 380.0        # 동행이 곁으로 달려오는 빠르기
const BEFORE := 150.0      # 무릎 꿇은 우두머리 앞에 서는 거리
const STROLL := 150.0      # 감옥을 나서는 두 사람의 빠르기
const COOL := 3.2          # 싸움에 달아올랐던 대검이 식는 시간
const FAR := 1.22          # 감옥에서 물러나 볼 때와
const NEAR := 1.36         # 가까이 볼 때의 카메라 크기
const SEE := 2.8           # 떠나는 주인공의 장갑 낀 손을 볼 때와
const GAZE := 1.9          # 제 덴 손을 내려다보는 우두머리를 볼 때의 크기
const HAND := Vector2(-28, -106)      # 대검을 멘 채 남서쪽을 보고 선 주인공의 발에서 장갑 낀 손까지

var world: Fight
## 지금의 마디: kneel, mercy, dark(공터) / open, talk, lock, leave, gaze(감옥). 비어 있으면 이 장면이 아닙니다. 시험이 읽습니다.
var beat := ""
## 감방에 앉은 우두머리. 감옥의 맵에만 있습니다.
var captive: Captive
var _run := 0
var _road: Array[Vector2] = []      # 주인공이 걸어갈 길
var _pace := 1.0                    # 그 길을 걷는 빠르기(달릴 때가 1)


## 감옥의 맵에 앉은 우두머리를 놓습니다.
func setup(scene: Dictionary) -> void:
	captive = Captive.new()
	captive.position = Fight._point(scene.captive)
	world.people_layer().add_child(captive)
	captive.setup("chief_flail")


func stop() -> void:
	_run += 1
	beat = ""
	_road.clear()


## 1. 공터. 무릎 꿇은 우두머리를 살려 두기로 하고, 어둠 속에서 감옥으로 데려갑니다.
func take(boss: Chief, scene: Dictionary) -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var stage := world.ending
	beat = "kneel"
	_pace = 1.0
	world.over = true
	hero.douse()
	stage.open()
	Sound.stop_music(1.6)
	var gap := hero.position - boss.position
	var stand := world.settle(boss.position + (gap.normalized() if gap.length() > 24.0 else Vector2.DOWN) * BEFORE)
	_road = world.way_to(hero.position, stand)
	world.guest.join(stand, RUSH)
	stage.look = _between(boss.position, stand, boss.head, 1.12)
	stage.drift(1.12, 2.0)
	var left := 3.4      # 멀리 있던 동행이 달려오는 데 많아야 3초쯤 걸립니다. 다 오면 기다리지 않습니다
	while (left > 2.0 or not _road.is_empty() or world.guest.dashing()) and left > 0.0:
		await get_tree().process_frame
		if run != _run:
			return
		left -= _beat()
	_road.clear()
	stage.walk = Vector2.ZERO
	_face(hero, boss)
	_face(world.guest, boss)
	beat = "mercy"
	for line: Array in scene.talk:
		if not await _say(line, run):
			return
	world.dialog.close()
	# 어두워지고, 사슬에 묶인 우두머리를 끌고 가는 소리 뒤에 철창이 닫힙니다
	beat = "dark"
	stage.dark(1.0, 0.7)
	if not await _wait(1.0, run):
		return
	for i in 4:
		Sound.play("chain_drag", -2.0 - i * 2.0)
		if not await _wait(0.55, run):
			return
	Sound.play("jail_door", 5.0, 0.0)
	if not await _wait(1.3, run):
		return
	world.passage.carry(scene.to, Rules.HERO.hp)


## 2. 감옥. 어둠이 걷히면 철창을 사이에 두고 마주 봅니다.
func play(scene: Dictionary) -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var guest := world.guest
	var stage := world.ending
	beat = "open"
	world.over = true
	captive.reset()
	hero.heat = 0.0
	hero.facing = (captive.position - hero.position).normalized()
	guest.facing = (captive.position - guest.position).normalized()
	stage.open(0.0)
	stage.dark(1.0)
	stage.zoom = NEAR
	stage.look = _cell(NEAR)
	world.cut_to(stage.look)
	if not await _wait(1.0, run):
		return
	stage.dark(0.0, 1.6)
	_push_in(FAR, 3.2)
	if not await _wait(1.9, run):
		return
	beat = "talk"
	for line: Array in scene.talk:
		match line[2] if line.size() > 2 else "":
			"lift":      # 우두머리가 고개를 듭니다
				world.dialog.close()
				captive.turn("look")
				if not await _wait(0.8, run):
					return
			"lock":      # 동행이 자물쇠로 돌아서서 제 열쇠를 돌립니다. 일러스트 위로 철컥 소리가 나고, 조용해진 뒤에 말합니다
				world.dialog.close()
				guest.facing = (captive.position - guest.position).normalized()
				Sound.soften(-24.0)
				if not await _wait(0.7, run):
					return
				beat = "lock"
				stage.show_cut("lock", 0.4, 9.0, 1.0, 1.10, Vector2(0.60, 0.40))
				if not await _wait(1.3, run):
					return
				Sound.play("jail_unlock", 2.0, 0.0)
				world.shake(3.0)
				if not await _wait(1.3, run):
					return
			"back":      # 일러스트가 걷히고 감옥으로 돌아옵니다
				world.dialog.close()
				stage.hide_cut("lock", 0.6)
				if not await _wait(0.8, run):
					return
				beat = "talk"
			"near":
				_push_in(NEAR, 1.4)
			"loud":      # 할 말을 마친 우두머리는 고개를 떨굽니다
				captive.turn("bow")
				Sound.soften(0.0)
				_push_in(FAR, 1.2)
		if not await _say(line, run):
			return
	world.dialog.close()
	# 3. 주인공이 먼저 나가다 화로 곁에 멈춰 동행을 기다립니다. 고개를 든 우두머리의 눈길을 따라, 대검을 멘 손의 낡은 장갑을 봅니다
	beat = "leave"
	Sound.soften(-24.0)
	captive.turn("look")
	_pace = STROLL / Rules.HERO.speed
	_road.assign([Fight._point(scene.halt)])
	if not await _wait(0.8, run):
		return
	stage.drift(SEE, 1.8)
	stage.look = Fight._point(scene.halt) + HAND
	if not await _wait(0.8, run):
		return
	guest.dash(Fight._point(scene.mate_out), STROLL)      # 동행은 우두머리를 조금 더 보다가 따라 나섭니다
	if not await _wait(1.4, run):
		return
	# 눈길이 돌아오면, 제 덴 손을 내려다봅니다
	beat = "gaze"
	stage.drift(GAZE, 1.0)
	stage.look = _between(captive.position, captive.position, captive.head, GAZE) - Vector2(0, 24)      # 나가던 주인공의 머리끝이 화면 아래에 걸리지 않는 높이
	if not await _wait(0.8, run):
		return
	captive.turn("hand")
	if not await _wait(1.3, run):
		return
	if not await _say(scene.last, run):
		return
	world.dialog.close()
	if not await _wait(1.1, run):
		return
	_road.clear()
	stage.walk = Vector2.ZERO
	hero.position = Fight._point(scene.hero_out)
	hero.facing = Vector2.LEFT
	guest.place(Fight._point(scene.mate_out), Vector2.LEFT)
	# 4. 조작이 돌아오고, 동행이 앞장섭니다
	stop()
	stage.finish()
	Sound.soften(0.0)
	world.over = false
	world.speech.say(guest, scene.shout, 0.7, 4.0)


## 한 마디. 줄은 [누가, 말, 말하기 전에 일어나는 일, 누구에게]입니다. 누구에게가 적혀 있으면 두 사람이 마주 봅니다.
func _say(line: Array, run: int) -> bool:
	if line.size() > 3 and line[3] != "":
		var who := _person(line[0])
		var to := _person(line[3])
		_face(who, to)
		_face(to, who)
	world.dialog.say(line[0], line[1])
	while not world.dialog.passed:
		await get_tree().process_frame
		if run != _run:
			return false
	return true


func _person(id: String) -> Node2D:
	match id:
		"hero":
			return world.hero
		"reed":
			return world.guest
	return captive


func _process(_delta: float) -> void:
	if beat == "":
		return
	var hero := world.hero
	while not _road.is_empty() and hero.position.distance_to(_road[0]) < 9.0:
		_road.remove_at(0)
	world.ending.walk = (_road[0] - hero.position).normalized() * _pace if not _road.is_empty() else Vector2.ZERO
	hero.heat = maxf(0.0, hero.heat - _beat() / COOL)


## 앉은 우두머리의 머리부터 철창 밖에 선 두 사람의 발까지가 검은 띠와 대화 창 사이에 들어오는 카메라의 자리.
func _cell(size: float) -> Vector2:
	var hero := world.hero.position
	var mate := world.guest.position
	return Vector2((hero.x + mate.x) * 0.5, _between(captive.position, Vector2(hero.x, maxf(hero.y, mate.y)), captive.head, size).y)


## high(머리의 높이가 tall)와 low 가 검은 띠와 대화 창 사이에 들어오는 카메라의 자리.
func _between(high: Vector2, low: Vector2, tall: float, size: float) -> Vector2:
	var top := minf(high.y - tall, low.y - world.hero.head)
	var bottom := maxf(high.y, low.y) + 14.0
	var clear := (Cinema.BAR + world.dialog.place().position.y - 20.0) * 0.5      # 이름표가 창 위로 20px 나와 있습니다
	return Vector2((high.x + low.x) * 0.5, (top + bottom) * 0.5 + (get_viewport().get_visible_rect().size.y * 0.5 - clear) / world.scale_at(size))


## 카메라의 크기를 sec 초에 걸쳐 바꾸며, 세 사람이 그대로 들어오게 볼 자리를 함께 옮깁니다.
func _push_in(size: float, sec: float) -> void:
	world.ending.drift(size, sec)
	world.ending.look = _cell(size)


static func _face(who: Node2D, at: Node2D) -> void:
	if who is not Captive:
		who.set("facing", (at.position - who.position).normalized())


## 멈춤 화면에서는 흐르지 않는, 한 프레임의 시간.
func _beat() -> float:
	return 0.0 if get_tree().paused else get_process_delta_time()


func _wait(sec: float, run: int) -> bool:
	await get_tree().create_timer(sec, false).timeout
	return run == _run
