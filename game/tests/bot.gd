extends Node
## 스스로 한 판을 하는 시험. 끝까지 가면 BOT OK 를, 시간이 넘으면 BOT FAIL 을 적고 끝냅니다.
##   ./game/tests/godot.sh --path game --fixed-fps 60 -- --bot [--lazy] [--shots=폴더]
## --lazy 는 구르지 않고 천천히 누르는 서툰 사람입니다. 난이도를 어림할 때 씁니다.
## 게임과 같은 값(Rules)과 같은 조작(press)만 씁니다.

const LIMIT := 150.0

var world: Fight
var _shots := ""
var _taken := {}
var _lazy := false
var _tap := 0.0
var _done := 0.0
var _beat := ""
var _hits := 0
var _last_hp := 100.0


func _ready() -> void:
	seed(3)
	_lazy = "--lazy" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func think(dt: float) -> Vector2:
	var hero := world.hero
	_tap -= dt
	if hero.hp < _last_hp:
		_hits += 1
	_last_hp = hero.hp
	_look()
	if world.over:
		if world.ending.beat != _beat:
			_beat = world.ending.beat
			_done = 0.0
		_done += dt
		for at: float in [0.25, 0.8, 1.6, 2.9]:
			if _done > at and _shots != "":
				_shot("%s_%s_%d" % ["1", _beat, int(at * 100.0)])
		if _beat == "title" and _done > 3.2:
			print("BOT OK time=%.1f hits=%d hp=%d potions=%d deaths=%d" % [world.clock, _hits, hero.hp, hero.bag.count("potion"), world.deaths])
			get_tree().quit(0)
		return Vector2.ZERO
	if world.clock > LIMIT:
		print("BOT FAIL time=%.1f fight=%d at=%s foes=%d" % [world.clock, world.fight, hero.position, world.foes.size()])
		get_tree().quit(1)
	var move := battle()
	if move != Vector2.INF:
		return move
	var goal := Vector2(960, 700)
	return (goal - hero.position).normalized() if absf(hero.position.x - 960) < 60 or hero.position.y < 1300 else Vector2(signf(960 - hero.position.x), 0)


## 싸우는 동안의 움직임. 싸울 상대가 없으면 Vector2.INF 입니다. 다른 시험(den.gd)도 씁니다.
func battle() -> Vector2:
	var hero := world.hero
	if hero.hp < 45.0:
		hero.use_quick(0)
	var target: Bandit
	for foe in world.foes:
		if not foe.can_be_hit():
			continue
		if not _lazy and foe.warning() and foe.ripe() > 0.7 and foe.kind == "sword" and Rules.span(foe.position - hero.position) < 150.0 and _tap <= 0.0:
			_tap = 0.3
			hero.press("roll")
			return (hero.position - foe.position).normalized().rotated(1.2)
		if target == null or Rules.span(foe.position - hero.position) < Rules.span(target.position - hero.position):
			target = foe
	if target == null or not world.fighting:
		return Vector2.INF
	var to := target.position - hero.position
	if hero.can_release() and Rules.span(to) < Rules.HEAT.reach:      # 대검이 다 달아오르면 불을 풉니다
		hero.press("skill_1")
	if Rules.span(to) < 110.0:
		if _tap <= 0.0:
			_tap = 0.42 if _lazy else 0.1
			hero.press("attack")
		return to.normalized() * 0.01
	return to.normalized()


func _look() -> void:
	if _shots == "":
		return
	var hero := world.hero
	if world.coach.now != "" and world.coach._open >= 1.0:
		_shot("coach_" + world.coach.now)
	if world.clock > 0.6:
		_shot("01_start")
	for foe in world.foes:
		if foe.warning() and foe.ripe() > 0.6:
			_shot("02_warn" if foe.kind == "sword" else "06_aim")
		if foe.state == "flung" and foe.t > 0.12:
			_shot("04_flung" if world.fight == 0 else "07_flung_yard")
	if hero.state == "attack" and hero.t > hero.blows[hero.stage].hit:
		_shot("03_atk%d" % (hero.stage + 1))
	if hero.state == "roll" and hero.t > 0.12:
		_shot("05_roll")


func _shot(id: String) -> void:
	if _taken.has(id):
		return
	_taken[id] = true
	# 창이 다른 창에 완전히 가려지면 macOS 가 그리지 않으므로 직접 그리게 합니다.
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join(id + ".png"))
