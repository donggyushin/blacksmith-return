extends Node
## 대검의 열과 불(Rules.HEAT, HERO_FIRE)의 시험. 돌아온 공터의 보초 네 명을 곁에 세워 두고 차례로 확인합니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=den_back --fight=1 --fire [--shots=폴더]
## 막 쥔 대검은 다 달아 있음 → 다 달아오르기 전의 W 는 아무 일도 없음 → 베어서 달아오름 → W 로 불을 풀면 둘레가 데고 밀려남 → 바닥의 불은 적만 뎀
## → 넷째 단의 불길이 멀리 선 적까지 한 번 닿음 → 벗어나 있던 적이 불을 밟으면 한 번 크게 데고, 벗어난 뒤에도 잠깐 탐 → 정해진 시간 뒤에 꺼짐
## → 다시 시작하면 처음의 열로 돌아감. 끝까지 가면 FIRE OK.
## 우두머리가 바닥의 불을 가로질러 걸으면 얼마나 다치고 어떻게 보이는지:  ... -- --map=den_back --fight=2 --fire [--shots=폴더]

const SPOT := Vector2(950, 900)
const TOUGH := 9000.0

var world: Fight
var _shots := ""
var _part := "early"
var _t := 0.0
var _hits := 0
var _heat := 0.0
var _hp := {}
var _lit_at := 0.0
var _pressed := false
var _far := 0
var _first := 0.0          # 불을 밟은 순간에 다친 만큼
var _lag := 0.0            # 막대에 남은 탄 자리가 가장 길 때
var _n := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func think(dt: float) -> Vector2:
	var hero := world.hero
	_t += dt
	if world.clock > 60.0:
		return _end("FAIL %s 에서 멈춤" % _part, 1)
	world.coach.visible = false      # 처음 뜨는 안내 창이 사진을 가리지 않게
	if world.chief() != null:
		return _cross(hero, world.chief() as FlailChief)
	if not world.fighting:
		return Vector2.ZERO
	if _part != "again":
		hero.safe = maxf(hero.safe, 0.2)      # 보초의 칼에 끊기지 않게
	match _part:
		"early":
			if _t < 0.3:
				return Vector2.ZERO
			if not hero.has_fire() or not hero.can_release():
				return _end("FAIL 막 쥔 대검이 다 달아 있지 않음 (열 %.2f)" % hero.heat, 1)
			hero.cool()
			hero.press("skill_1")
			_go("cold")
		"cold":
			if hero.state == "release" or hero.ablaze > 0.0:
				return _end("FAIL 다 달아오르지 않았는데 불이 풀림", 1)
			if _t > 0.4:
				_heat = hero.heat
				_go("warm")
		"warm":
			# 앞에 세운 한 명을 베며 달아오르게 합니다
			_stand([Vector2(0, 90)])
			hero.facing = Vector2.DOWN
			if hero.heat > _heat:
				_hits += 1
				_heat = hero.heat
			if hero.can_release():
				print("달아오르기까지 %d번 맞힘, %.1f초" % [_hits, _t])
				_shot("1_full")
				if _hits < 4 or _hits > 9:
					return _end("FAIL 달아오르는 빠르기가 이상함", 1)
				_go("full")
			else:
				hero.press("attack")
		"full":
			_stand([Vector2(0, 100), Vector2(110, 0), Vector2(-110, 0), Vector2(0, -420)])
			if _t > 0.5:
				_shot("2_wait")
				_mark()
				hero.press("skill_1")
				_go("burst")
		"burst":
			if hero.ablaze > 0.0 and not _pressed:
				_pressed = true
				_lit_at = world.clock
				if hero.heat > 0.0:
					return _end("FAIL 불을 푼 뒤에도 열이 남음", 1)
				var near := range(3).filter(func(i: int) -> bool: return world.foes[i].hp <= _hp[i] - Rules.HEAT.damage)
				if near.size() != 3 or world.foes[3].hp < _hp[3]:
					return _end("FAIL 터진 불에 덴 적 %s, 멀리 선 적의 체력 %d" % [near, world.foes[3].hp], 1)
			if _pressed and world.clock - _lit_at > 0.12:
				_shot("3_burst")
			if hero.state == "idle":
				if not _pressed:
					return _end("FAIL 다 달아올라 W 를 눌렀는데 불이 풀리지 않음", 1)
				_go("cut")
		"cut":
			# 불타는 동안의 네 단. 멀리(땅 위 500) 세운 한 명은 넷째 단의 불길에만 닿습니다
			_stand([Vector2(300, 60), Vector2(300, -60), Vector2(320, 0), Vector2(0, 500)], hero.stage < 3 or hero.state != "attack" or not hero._struck)
			hero.facing = Vector2.DOWN
			if hero.state == "attack" and hero._struck and hero.t > hero.blows[hero.stage].hit + 0.10:
				_shot("4_cut%d" % (hero.stage + 1))
				if world.flames.count() == 0:
					return _end("FAIL %d단이 지나간 자리에 불이 없음" % (hero.stage + 1), 1)
				if hero.stage == 3:
					_mark(false)
					_go("line")
					return Vector2.ZERO
			hero.press("attack")
		"line":
			if _far == 0 and world.foes[3].hp < TOUGH:
				_far = int(TOUGH - world.foes[3].hp)
				_shot("5_line")
			if _t > 0.5:
				_shot("5_line_far")
			if _t > 0.62:
				var most: int = Rules.HERO_FIRE.flare + Rules.HERO_FIRE.floor * 2
				if _far == 0 or TOUGH - world.foes[3].hp > most:
					return _end("FAIL 멀리 선 적이 불길에 다친 만큼이 %d (0 보다 크고 %d 이하여야 함)" % [TOUGH - world.foes[3].hp, most], 1)
				print("멀리 선 적이 불길에 다친 만큼 %d" % (TOUGH - world.foes[3].hp))
				_go("stand")
		"stand":
			# 제 불 위에 서도 주인공은 데지 않고, 적은 조금씩 뎁니다
			hero.safe = 0.0
			_stand([Vector2(300, 60), Vector2(300, -60), Vector2(320, 0), Vector2(0, 160)], false)
			if _t < 0.05:
				hero.position = SPOT + Rules.screen(Vector2(0, 160))
				hero.hp = Rules.HERO.hp
				_mark()
			if _t > 0.5:
				_shot("6_stand")
				if hero.hp < Rules.HERO.hp:
					return _end("FAIL 주인공이 제 불에 뎀", 1)
				if world.foes[3].hp >= _hp[3] or world.foes[3].afire <= 0.0:
					return _end("FAIL 바닥의 불이 적을 데지 않음", 1)
				_go("step")
		"step":
			# 불에서 벗어나 있다가 다시 밟습니다
			var out := _t < 0.9 or _t > 1.2
			_stand([Vector2(300, 60), Vector2(300, -60), Vector2(320, 0), Vector2(0, -420) if out else Vector2(0, 300)])
			var foe := world.foes[3]
			if _t < 0.85:
				foe.hp = TOUGH
				foe.afire = 0.0
			elif not out:
				_first = TOUGH - foe.hp
				_shot("6_step")
			elif foe.afire > 0.0:
				if foe._blazing == null or not foe._blazing.visible:
					return _end("FAIL 타는 적의 몸에 불꽃이 보이지 않음", 1)
			elif _t > 3.4:
				var fire: Dictionary = Rules.HERO_FIRE
				var after := TOUGH - foe.hp - _first
				if _first != fire.flare + fire.floor or after < fire.burn * 3 or after > fire.burn * 5:
					return _end("FAIL 불을 밟은 순간에 다친 만큼 %d, 벗어난 뒤에 다친 만큼 %d" % [_first, after], 1)
				if foe._blazing.visible:
					return _end("FAIL 불이 꺼진 적의 몸에 불꽃이 남음", 1)
				print("불을 밟은 순간 %d, 벗어난 뒤 %d" % [_first, after])
				_go("last")
		"last":
			_stand([Vector2(300, 60), Vector2(300, -60), Vector2(320, 0), Vector2(300, 120)])
			if hero.heat > 0.0:
				return _end("FAIL 불타는 동안에 다시 달아오름", 1)
			if hero.ablaze <= 0.0:
				var lasted := world.clock - _lit_at
				print("불타는 시간 %.1f초" % lasted)
				if absf(lasted - Rules.HEAT.time) > 1.0:
					return _end("FAIL 불타는 시간이 %.1f초" % lasted, 1)
				_shot("7_out")
				_go("again")
		"again":
			# 쓰러져 다시 할 때는 막 쥔 때로 돌아갑니다
			if world.deaths == 0 and hero.alive():
				hero.safe = 0.0
				hero.take(999.0, Vector2.DOWN)
			elif world.deaths > 0 and hero.alive():
				if not hero.can_release() or hero.ablaze > 0.0 or world.flames.count() > 0:
					return _end("FAIL 다시 할 때 열이 %.2f, 불이 %.1f초" % [hero.heat, hero.ablaze], 1)
				return _end("OK", 0)
	return Vector2.ZERO


## 우두머리가 뻗어 있는 불을 제 빠르기로 가로질러 걷습니다.
func _cross(hero: Hero, chief: FlailChief) -> Vector2:
	if chief == null or world.cinema.busy:
		return Vector2.ZERO
	var fire: Dictionary = Rules.HERO_FIRE
	var full := float(chief.rules.hp)
	var lost := full - chief.hp
	hero.safe = 9.0
	hero.figure.modulate.a = 1.0
	hero.facing = Vector2.DOWN
	match _part:
		"early":
			hero.position = SPOT
			chief.position = SPOT + Rules.screen(Vector2(330, 330))
			chief.awake = true
			if world.fighting:
				_go("lay")
		"lay":
			chief.awake = false
			if _t > 1.0:
				world.flames.line(hero.position, hero.facing)
				_go("grow")
		"grow":
			if _t > 0.7:
				var from := SPOT + Rules.screen(Vector2(330, 330))
				var to := SPOT + Rules.screen(Vector2(-330, 330))
				chief.tread([[from.x, from.y], [to.x, to.y]], chief.rules.speed)
				_go("cross")
		"cross":
			if _shots != "" and _t > _n * 0.1:
				_shot("cross_%02d" % _n)
				_n += 1
			if _first == 0.0 and lost > 0.0:
				_first = lost
				_lit_at = world.clock
			_lag = maxf(_lag, world.hud._boss_lag - chief.hp / full)
			if chief.afire > 0.0 and world.clock - _lit_at > 0.1 and not chief._blazing.visible:
				return _end("FAIL 타는 우두머리의 몸에 불꽃이 보이지 않음", 1)
			if _t > 5.0:
				print("우두머리가 불을 가로질러 걸으면: 밟은 순간 %d, 모두 %d, 막대에 남은 탄 자리 %.1f%%" % [_first, lost, _lag * 100.0])
				if _first < fire.flare or lost < fire.flare + fire.floor + fire.burn * 3 or lost > fire.flare + fire.floor * 3 + fire.burn * 5:
					return _end("FAIL 우두머리가 불을 밟아 다친 만큼이 이상함", 1)
				if _lag < 0.02 or world.hud._boss_lag > chief.hp / full + 0.001:
					return _end("FAIL 막대에 탄 자리가 보이지 않거나 사라지지 않음", 1)
				if chief._blazing.visible or chief.afire > 0.0:
					return _end("FAIL 우두머리의 불이 꺼지지 않음", 1)
				return _end("OK", 0)
	return Vector2.ZERO


## 주인공을 제자리에 두고, 보초들을 주인공에게서 잰 땅 위의 자리에 세웁니다. held 가 false 면 세워 둔 자리에 두기만 하고 붙들지 않습니다.
func _stand(spots: Array, held := true) -> void:
	world.hero.position = SPOT
	world.hero.slide = Vector2.ZERO
	for i in world.foes.size():
		var foe := world.foes[i]
		foe.awake = true
		foe.hp = maxf(foe.hp, TOUGH - 500.0)
		if i < spots.size() and held:
			foe.slide = Vector2.ZERO
			foe.air = 0.0
			foe.enter("idle")
			foe.position = SPOT + Rules.screen(spots[i])
		elif i >= spots.size():
			foe.position = SPOT + Rules.screen(Vector2(-420, -200 + 60 * i))


func _mark(all := true) -> void:
	for i in world.foes.size():
		if all or i < 3:
			world.foes[i].hp = TOUGH
			_hp[i] = TOUGH
		world.foes[i].afire = 0.0
	world.foes[3].hp = TOUGH


func _go(part: String) -> void:
	_part = part
	_t = 0.0


func _shot(id: String) -> void:
	if _shots == "" or FileAccess.file_exists(_shots.path_join(id + ".png")):
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join(id + ".png"))


func _end(text: String, code: int) -> Vector2:
	print("FIRE " + text)
	get_tree().quit(code)
	return Vector2.ZERO
