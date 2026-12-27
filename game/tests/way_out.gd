extends Node
## 막힌 굴 입구를 불의 대검으로 태우고 나가는 길(cave_back)의 시험.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=cave_back --way_out [--shots=폴더] [--every=0.1]
## 북쪽 길에서 더미까지 달림(대검을 들고, 동행이 따라옴. 더미를 보면 누가 막았는지 말을 나눔) → 걷거나 굴러도 지나가지 못함 → 불 없이 베면 대검만 달아오르고, 동행이 귀띔함 → 불을 풀지 않고 있으면 안내가 한 번만 나옴
## → W 로 불을 풀면 터진 불이 옮겨 붙어, 양옆으로 번지며 타다가 무너져 길이 트임 → 다시 시작하면 더미가 도로 막음 → 불타는 대검으로 베거나(blade) 바닥에 남긴 불이 닿아도(floor) 붙음
## → 트인 입구로 나가면 아침이 된 굴 밖(mountain_back)에 동행과 함께 섬. 끝까지 가면 WAY_OUT OK, 어긋나면 WAY_OUT FAIL.
## 막혀 있는 동안에는 바닥의 불이 더미 너머에 붙지 않고, 한꺼번에 켜진 빛은 엔진의 한도(16개)를 넘지 않습니다.
## 한 대목만 촘촘히 찍기: --from=cut(베며 달아오르기), burst(불을 풀어 태우기), blade, floor, leave(트인 뒤 나가기) 를 더하면 거기서 시작해 그 대목이 끝나면 멈춥니다.

const FAR := Vector2(452, 1850)      # 휘두른 대검은 닿지 않고 넷째 단의 불길은 닿는 자리

static var _spent := 0.0             # 맵이 바뀌면 시험도 새로 시작하므로, 굴에서 걸린 시간을 들고 갑니다

var world: Fight
var _shots := ""
var _every := 0.4
var _next := 0.0
var _all := 0.0
var _part := "run"
var _t := 0.0
var _step := 0
var _heat := 0.0
var _hinted := false
var _told := {}           # 더미를 보고 나눈 말
var _carded := 0
var _was := ""
var _want := ""           # 이번에 불이 붙어야 하는 까닭
var _lit := 0.0
var _spread := 0          # 불이 붙고 0.25초 뒤에 솟은 불기둥의 수
var _from := ""           # 이 대목만 봅니다
var _lights := 0          # 한꺼번에 켜진 빛이 가장 많았을 때


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		elif arg.begins_with("--from="):
			_from = arg.trim_prefix("--from=")


func _start(part: String) -> void:
	print("시험 %s %.1f 주인공 %s 열 %.2f" % [part, _all, world.hero.position, world.hero.heat])
	_part = part
	_t = 0.0
	_step = 0


func think(dt: float) -> Vector2:
	_all += dt
	_t += dt
	if world._data.has("plan"):
		return _outside()
	if _shots != "" and _all >= _next:
		_next = _all + _every
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%05d_%s.jpg" % [int(_all * 100.0), _part]), 0.92)
	if _t > 30.0:
		return _end("FAIL %s 에서 멈춤 %s" % [_part, world.hero.position], 1)
	var hero := world.hero
	var pile := world.barricade
	var top: float = pile._box.position.y
	if world.coach.now == "release" and _was != "release":
		_carded += 1
	_was = world.coach.now
	_hinted = _hinted or world.speech.showing().has(world._data.barricade.hint)
	for line: String in world.speech.showing():
		_told[line] = true
	_lights = maxi(_lights, get_tree().root.find_children("*", "PointLight2D", true, false).filter(func(lamp: PointLight2D) -> bool: return lamp.enabled and lamp.is_visible_in_tree()).size())
	if _lights > 16:
		return _end("FAIL 빛이 %d개라 땅 그림이 다 받지 못함(엔진의 한도 16)" % _lights, 1)
	if not pile.open and hero.position.y > top + 1.0:
		return _end("FAIL 더미가 막고 있는데 지나감 %s" % hero.position, 1)
	if not pile.open and world.flames._spots.any(func(spot: Dictionary) -> bool: return spot.at.y > pile._box.end.y):
		return _end("FAIL 막혀 있는데 바닥의 불이 더미 너머에 붙음", 1)
	match _part:
		"run":
			if _from != "":
				return _jump(hero, top)
			if world.unarmed() or hero.figure.who != "hero_great" or not hero.has_fire() or world.guest == null or not world.foes.is_empty():
				return _end("FAIL 대검을 들고 동행과 함께, 적이 없는 굴에 들어오지 않음", 1)
			var route: Array = world._data.route
			if hero.position.distance_to(Fight._point(route[_step])) < 12.0:
				_step += 1
			if _step < route.size():
				return _to(hero, Fight._point(route[_step]))
			print("더미까지 %.1f초, 동행은 %.0f 뒤" % [_t, world.guest.position.distance_to(hero.position)])
			if world.guest.position.distance_to(hero.position) > 400.0:
				return _end("FAIL 동행이 따라오지 않음 %s" % world.guest.position, 1)
			_start("push")
		"push":
			# 가운데와 양쪽 벽 곁에서 아래로 걷고 구릅니다
			if _t > 1.2:
				_t = 0.0
				_step += 1
			if _step == 3:
				if hero.position.y < top - 12.0:
					return _end("FAIL 더미 곁까지 다가가지 못함 %s" % hero.position, 1)
				_start("cut")
				_heat = hero.heat
				return Vector2.ZERO
			if _t < 0.6:
				return _to(hero, Vector2([452, 366, 545][_step], top - 30.0))
			if _t < 0.62:
				hero.facing = Vector2.DOWN
				hero.press("roll")
			return Vector2.DOWN
		"cut":
			if hero.heat != _heat:
				var rise: float = Rules.HEAT.heavy if hero.blows[hero.stage].get("heavy", false) else Rules.HEAT.hit
				if absf(hero.heat - minf(1.0, _heat + rise)) > 0.001:
					return _end("FAIL %d번째에 열이 %.2f 에서 %.2f 로 오름" % [pile.blows, _heat, hero.heat], 1)
				_heat = hero.heat
			if pile.cause != "" or world.flames.count() > 0:
				return _end("FAIL 불 없이 베었는데 불이 붙음", 1)
			if hero.can_release() and hero.state == "idle":
				print("달아오르기까지 %d번 벰, %.1f초" % [pile.blows, _t])
				if _from != "":
					return _end("OK (cut 만)", 0)
				if not _hinted or not world._data.barricade.sight.all(func(line: Array) -> bool: return _told.has(line[1])):
					return _end("FAIL 더미를 보고도 말을 나누지 않거나 귀띔하지 않음 %s" % [_told.keys()], 1)
				_start("wait")
			elif not hero.can_release() and hero.state != "attack" or hero.state == "attack" and hero._struck:
				if not hero.can_release():
					hero.press("attack")
				return Vector2.DOWN * 0.01
		"wait":
			if _carded == 0 and _t > 2.5 or _carded > 1:
				return _end("FAIL 불을 풀라는 안내가 %d번 나옴" % _carded, 1)
			if _t > Coach.STAY + 5.0:
				_want = "burst"
				hero.press("skill_1")
				_start("burn")
		"burn":
			if pile.cause == "":
				return _end("FAIL %s 에 불이 붙지 않음" % _want, 1) if _t > 2.0 else Vector2.ZERO
			if pile.cause != _want:
				return _end("FAIL %s 이어야 하는데 %s 로 붙음" % [_want, pile.cause], 1)
			if _step == 0:
				_step = 1
				_lit = _t
				_spread = 0
			if _step == 1 and _t - _lit > 0.25:
				_step = 2
				_spread = _burning()
			if pile.open:
				var lasted := _t - _lit
				print("%s: %.1f초 타고 무너짐, 처음 0.25초에 불기둥 %d개" % [_want, lasted, _spread])
				if Sound.music_id != world._data.barricade.music[0]:
					return _end("FAIL 무너졌는데 곡이 바뀌지 않음 " + Sound.music_id, 1)
				if lasted < 2.0 or lasted > 3.1 or _spread < 1 or _spread > Barricade.FLAMES.size() - 3:
					return _end("FAIL 타는 시간이나 번지는 빠르기가 이상함", 1)
				if _want == "floor" and _from == "" or _from == "leave":
					_start("leave")
				else:
					_start("look")
		"look":
			if _from != "" and _t > 6.0:
				return _end("OK (%s 만)" % _from, 0)
			if _from == "" and _t > 2.0:      # 불이 사그라지는 것을 보고 다시 시작합니다
				world.restart()
				if pile.open or pile.cause != "" or not pile._pile.visible or pile._ashes.visible or _burning() > 0 or Sound.music_id != world._data.music[0]:
					return _end("FAIL 다시 시작했는데 더미나 곡이 돌아오지 않음", 1)
				hero.position = FAR
				hero.heat = 1.0
				hero.press("skill_1")
				_start("blade" if _want == "burst" else "floor")
		"blade":
			# 멀리서 불을 풀고, 불타는 대검으로 다가가 벱니다
			if pile.cause != "":
				_want = "blade"
				_start("burn")
			elif hero.ablaze > 0.0 and hero.state == "idle":
				if hero.position.y < top - 40.0:
					return Vector2.DOWN
				hero.press("attack")
		"floor":
			# 멀리 서서 네 단을 잇습니다. 넷째 단의 불길만 닿습니다
			hero.position = FAR
			hero.slide = Vector2.ZERO
			hero.facing = Vector2.DOWN
			if pile.cause != "":
				_want = "floor"
				if hero.stage != 3:
					return _end("FAIL 넷째 단이 아닌데 불이 닿음", 1)
				_start("burn")
			elif hero.ablaze > 0.0:
				hero.press("attack")
		"leave":
			# 벽 곁으로 비스듬히 다가가도 트인 가운데로 미끄러져 나갑니다
			if _step == 0:
				if hero.position.distance_to(Vector2(544, top - 20.0)) < 10.0:
					_step = 1
				return _to(hero, Vector2(544, top - 20.0))
			if world.passage.busy:
				print("나가기까지 %.1f초" % _t)
				_start("gone")
				return Vector2.ZERO
			return Vector2.DOWN
		"gone":
			if _carded != 1 and _from == "":
				return _end("FAIL 불을 푼 뒤에도 안내가 다시 나옴 (%d번)" % _carded, 1)
			if _t == dt:
				print("한꺼번에 켜진 빛은 많아야 %d개" % _lights)
			_spent = _all
			if _t > 3.0:
				return _end("FAIL 나갔는데 굴 밖이 열리지 않음", 1)
	return Vector2.ZERO


## 굴 밖에 나온 모습. 굴에서 흐르던 곡이 끊기지 않고 이어집니다. 여기서 펼치는 지도는 tests/plan.gd 가 봅니다.
func _outside() -> Vector2:
	if _t < 0.5:
		return Vector2.ZERO
	if world.plan.beat != "out" or world.guest == null or not world.hero.has_fire() or Sound.music_id != "world_op2" or world.hero.position.distance_to(Fight._point(world._data.start)) > 30.0:
		return _end("FAIL 굴 밖에 나온 모습이 다름 %s %s %s" % [world.plan.beat, world.hero.position, Sound.music_id], 1)
	return _end("OK time=%.1f" % _spent, 0)


## --from 의 대목이 시작되는 자리로 바로 갑니다.
func _jump(hero: Hero, top: float) -> Vector2:
	hero.position = FAR if _from in ["blade", "floor"] else Vector2(452, top - 4.0)
	world.guest.place(hero.position + Vector2(-30, -110), Vector2.DOWN)
	world.guest.following = true
	world.cut_to(hero.position)
	world.coach.did("walk")
	_heat = hero.heat
	if _from == "cut":
		_start("cut")
		return Vector2.ZERO
	hero.heat = 1.0
	hero.press("skill_1")
	_want = "burst"
	_start(_from if _from in ["blade", "floor"] else "burn")
	return Vector2.ZERO


## 지금 타오르는 불기둥의 수.
func _burning() -> int:
	return world.barricade._fires.filter(func(fire: Dictionary) -> bool: return fire.flame.power > 0.05).size()


func _to(hero: Hero, at: Vector2) -> Vector2:
	return ((at - hero.position) / (Rules.HERO.speed / 60.0)).limit_length(1.0)


func _end(text: String, code: int) -> Vector2:
	print("WAY_OUT " + text)
	get_tree().quit(code)
	return Vector2.ZERO
