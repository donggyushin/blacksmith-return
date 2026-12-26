class_name Grasp
extends Node
## 달아오른 대검을 쥐는 장면(기획서 4.7 의 4번, 14장의 54번). 맵 json 의 싸움의 grasp 를 읽습니다(돌아온 공터는 tools/art/den.py 의 GRASP).
## 주인공이 대검 앞에 섬 → 보초들 너머의 동행이 말림 → 낡은 장갑을 내려다봄 → 플레이어가 공격 키를 누를 때까지 기다림
## → 장갑 낀 손이 자루를 쥐는 일러스트 → 대검을 들고 일어서고, 보초들이 돌아보며 다음 싸움(armed)이 시작됩니다.

const NEAR := 1.3          # 장갑을 내려다볼 때 다가가는 크기
const LOOK := 1.5          # 장갑을 펴 보고 주먹을 쥐기까지
const HOLD := 2.3          # 일러스트가 떠 있는 시간
const GRIP := Vector2(0.5, 0.5)

var world: Fight
## 지금의 마디: hush, warn, glove, wait, grip, rise. 비어 있으면 이 장면이 아닙니다. 시험이 읽습니다.
var beat := ""
var _run := 0
var _pressed := false


func stop() -> void:
	_run += 1
	beat = ""
	_pressed = false
	world.coach.ask("")


## 플레이어가 공격 키를 눌렀습니다. 기다리는 동안에만 듣습니다.
func press() -> void:
	if beat == "wait":
		_pressed = true


func play(scene: Dictionary) -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var guest := world.guest
	var stage := world.ending
	var at := Vector2(scene.at[0], scene.at[1])
	# 1. 대검 앞에 섭니다. 보초들은 동행만 보고 있습니다
	beat = "hush"
	world.over = true
	world.speech.clear()
	for foe in world.foes:
		foe.fool(INF)
		_look(foe, guest)
	stage.open()
	Sound.soften(-9.0)
	stage.look = at + Vector2(0, 40)
	var left := 2.5
	while hero.position.distance_to(at) > 7.0 and left > 0.0:
		stage.walk = (at - hero.position).normalized() * 0.4
		await get_tree().process_frame
		if run != _run:
			return
		if not get_tree().paused:
			left -= get_process_delta_time()
	stage.walk = Vector2.ZERO
	hero.position = at
	hero.facing = Vector2.DOWN
	# 2. 동행이 눈이 마주치자 말립니다
	beat = "warn"
	guest.facing = (hero.position - guest.position).normalized()
	world.speech.say(guest, scene.warn, 0.3, 2.0)
	if not await _wait(2.5, run):
		return
	# 3. 낡은 장갑을 내려다보고, 주먹을 쥡니다
	beat = "glove"
	stage.look = at + Vector2(0, -50)
	stage.drift(NEAR, 1.4)
	hero.staged = "glove"
	if not await _frames("glove", LOOK, run):
		return
	# 4. 누를 때까지 기다립니다
	beat = "wait"
	_pressed = false
	world.coach.ask("grasp")
	while not _pressed:
		await get_tree().process_frame
		if run != _run:
			return
	world.coach.ask("")
	# 5. 무릎을 꿇고 손을 뻗어, 자루를 쥡니다
	beat = "grip"
	hero.staged = "reach"
	if not await _frames("reach", 0.34, run):
		return
	Sound.play("hit_heavy", -2.0, 0.0)
	Sound.play("fire_burst", 0.0, 0.0)
	world.shake(12.0)
	stage.show_cut("grip", 0.08, HOLD + 1.0, 1.0, 1.08, GRIP)
	if not await _wait(HOLD * 0.5, run):
		return
	world.take_sword()          # 그림 뒤에서 대검이 바닥에서 손으로 옮겨집니다
	hero.staged = "overhead"
	hero.staged_frame = 0
	if not await _wait(HOLD * 0.5, run):
		return
	# 6. 대검을 머리 위로 휘돌리며 일어섭니다
	beat = "rise"
	stage.hide_cut("grip", 0.25)
	stage.drift(1.0, 0.6)
	if not await _wait(0.2, run):
		return
	Sound.play("chief_sweep", 0.0, 0.0)
	if not await _frames("overhead", 0.7, run):
		return
	stage.burst(hero.position)
	world.shake(16.0)
	hero.staged = ""
	hero.enter("idle")
	for foe in world.foes:
		_look(foe, hero)
	Sound.play("warn", -2.0)
	stage.look = at + Vector2(0, 55)
	if not await _wait(0.45, run):
		return
	for line: Array in scene.after:
		var who: Node2D = world.foes[int(line[0])] if not line[0] is String else (hero if line[0] == "hero" else guest)
		world.speech.clear()
		world.speech.say(who, line[1], 0.0, line[2])
		if not await _wait(line[2] + 0.1, run):
			return
	beat = ""
	stage.finish()
	world.hud.pressed("attack")
	world.stand_and_fight()


## 보초가 who 쪽으로 돌아서서 그대로 봅니다.
func _look(foe: Bandit, who: Node2D) -> void:
	foe.turn_to([[rad_to_deg(Rules.ground(who.position - foe.position).angle()), 99.0]])


## 지금 동작의 장을 sec 초에 걸쳐 처음부터 끝까지 넘깁니다.
func _frames(motion: String, sec: float, run: int) -> bool:
	var hero := world.hero
	var count := maxi(hero.figure.row_frames(motion, hero.facing), 1)
	var t := 0.0
	while t < sec:
		hero.staged_frame = mini(int(t / sec * count), count - 1)
		await get_tree().process_frame
		if run != _run:
			return false
		if not get_tree().paused:
			t += get_process_delta_time()
	hero.staged_frame = count - 1
	return true


func _wait(sec: float, run: int) -> bool:
	await get_tree().create_timer(sec, false).timeout
	return run == _run
