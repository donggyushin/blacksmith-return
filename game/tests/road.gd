extends Node
## 나루터까지 가는 길(frontier)을 처음부터 끝까지 걸어 봅니다. 길에서 만난 몬스터와는 싸우고, 끝의 문에서 다음 맵으로 넘어가면 됩니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=frontier --road [--shots=폴더]
## 길은 맵 json 의 route 이고, --side 를 붙이면 호수로 돌아가는 길(side)을 걷습니다. 끝까지 가면 ROAD OK, 막히면 ROAD FAIL.
## 길에 있는 이야기(맵 json 의 town)는 이미 한 것으로 치고, 싸움의 앞뒤에 나오는 장면(scripts/world/drama.gd)은 바로 넘깁니다. 걸으며 나누는 말은 마디마다 시작하고 끝난 때와 자리를 적습니다.
## --dash --hear=0,2,3 은 어디에도 들르지 않고 가장 짧은 길로 문까지 달려도, 그 차례의 말들이 다음 장면의 자리(싸움의 scene 의 in)에 닿기 전에 끝까지 나오는지 봅니다. 싸움은 하지 않습니다.
## --at=x,y;x,y 는 걷지 않고 그 자리들에 서서 한 장씩만 찍습니다(풍경 보기. 적은 나오지 않음). --hour=sunset 은 그 때로 바꿔 놓고(daylight.gd), --wait=3 은 자리마다 그만큼 서 있다가, --bare 는 화면 틀과 안내 창을 감추고, --tilt=250 은 하늘을 그만큼 올려다보고 찍습니다. --fire=1 과 --walk=0.4 는 첫눈 언덕의 먼 비탈에 작은 모닥불과 길을 내려가는 사람을 보이고(horizon.gd), --glitter=1 은 눈밭을 반짝이게 합니다(glitter.gd). --snow=0 은 이야기가 눈발을 그만큼으로 붙잡은 때를 보이고(breeze.gd 의 let_snow), 자리를 옮겨 때가 바뀌어도 그대로인지 봅니다.
## 걸리는 시간을 잴 때(measure_road.sh): --arm=sword 는 드는 무기, --shun 은 싸우지 않고 문까지 달아나기, --peace 는 적이 없는 길, --slip=0.3 은 예고를 놓치는 비율, --seed=3 은 운.
## --sturdy 는 싸우는 동안 체력이 줄지 않습니다. 이 봇은 곧장 다가가 베고 구를 뿐이라 큰 싸움에서는 지므로, 끝까지 이어지는지만 볼 때 씁니다(싸움의 난이도는 forest.gd 와 allies.gd 가 잽니다).

## --leg=11 은 길(route)의 그 차례의 자리에서 시작하고, --every=0.1 은 촘촘히 찍습니다.

var world: Fight
var _every := 0.8          # 걷는 동안 사진을 찍는 간격
var _shots := ""
var _route: Array[Vector2] = []
var _leg := 0
var _time := 0.0
var _next := 0.0
var _stuck := 0.0
var _strayed := false        # 싸우느라 길에서 벗어났을 수 있는지. 다음 자리에 닿으면 풀립니다
var _last := Vector2.ZERO
var _since := 0.0
var _tap := 0.0
var _views: Array[Vector2] = []
var _still := 0.0
var _words := {}
var _fights := 0
var _was := false
var _arm := ""
var _shun := false
var _peace := false
var _sturdy := false
var _slip := 0.0
var _fate := {}            # 적마다 지금의 예고를 읽었는지
var _way: Array[Vector2] = []
var _look := 0.0           # 다음에 길을 다시 살필 때까지
var _hour := ""
var _bare := false
var _tilt := 0.0
var _fire := 0.0
var _walk := -1.0
var _glitter := 0.0
var _snow := -1.0
var _hear: Array = []      # 끝까지 들려야 하는 말들의 차례
var _told := {}            # 말의 차례 → [시작한 때, 자리]
var _ended := []           # 끝까지 나온 말들
var _wait := 0.9


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		if arg.begins_with("--at="):
			for pair in arg.trim_prefix("--at=").split(";"):
				_views.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))
		if arg == "--bare":
			_bare = true
		if arg.begins_with("--hour="):
			_hour = arg.trim_prefix("--hour=")
		if arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
		if arg.begins_with("--leg="):
			_leg = int(arg.trim_prefix("--leg="))
		if arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
		if arg.begins_with("--tilt="):
			_tilt = float(arg.trim_prefix("--tilt="))
		if arg.begins_with("--fire="):
			_fire = float(arg.trim_prefix("--fire="))
		if arg.begins_with("--walk="):
			_walk = float(arg.trim_prefix("--walk="))
		if arg.begins_with("--glitter="):
			_glitter = float(arg.trim_prefix("--glitter="))
		if arg.begins_with("--snow="):
			_snow = float(arg.trim_prefix("--snow="))
		if arg.begins_with("--hear="):
			_hear = Array(arg.trim_prefix("--hear=").split(",")).map(func(one: String) -> int: return int(one))
		if arg.begins_with("--arm="):
			_arm = arg.trim_prefix("--arm=")
		if arg.begins_with("--slip="):
			_slip = float(arg.trim_prefix("--slip="))
		if arg.begins_with("--seed="):
			seed(int(arg.trim_prefix("--seed=")))
		_shun = _shun or arg == "--shun"
		_peace = _peace or arg == "--peace"
		_sturdy = _sturdy or arg == "--sturdy"


func _snap(label: String) -> void:
	if _shots != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join(label + ".jpg"), 0.92)


func think(dt: float) -> Vector2:
	var hero := world.hero
	_time += dt
	if not _views.is_empty():
		return _look_around(dt)
	if _shots != "" and _time > _next:
		_next = _time + (minf(0.25, _every) if world.fighting else _every)
		_snap("%05d" % int(_time * 100.0))
	if _route.is_empty():
		for pair: Array in world._data["side" if "--side" in OS.get_cmdline_user_args() else "route"]:
			_route.append(Fight._point(pair))
		if _leg > 0:
			hero.position = _route[_leg]
			world.party.gather()
			world.cut_to(world._hero_view())
		if "--dash" in OS.get_cmdline_user_args():
			_peace = true
			_route = world.way_to(hero.position, Fight._point(world._data.exits[0].at))
			world.passage._black.modulate.a = 1.0      # 앞 맵에서 넘어온 때처럼, 어두운 동안에도 달리고 첫말은 밝아진 뒤에 나옵니다
			world.passage._dawning = true
		if _arm != "":
			hero.owned.assign(["sword", "great"])
			hero.wield(_arm)
		if _peace:
			_clear()
		for row: Dictionary in world._data.get("town", {}).get("scenes", []) + world._data.get("town", {}).get("folk", []):
			if row.has("talk"):
				world.town.mark(row.id)
		for row: Dictionary in world._data.get("snowfight", []):      # 이야기 사이에 이어지는 눈싸움도 이미 한 것으로 칩니다
			world.town.mark(row.id)
	for text: String in world.speech.showing():
		_words[text] = true
	if not _listen():
		return _end("FAIL 말 %d 이 끝나기 전에 장면의 자리에 닿음 %s" % [world.remarks._now, hero.position.round()], 1)
	if world.fighting != _was:
		_was = world.fighting
		if _was:
			_fights += 1
			print("ROAD 싸움 %d %.1f초 %s" % [world.fight, _time, hero.position.round()])
		else:
			print("ROAD 싸움 끝 %.1f초 체력 %d" % [_time, hero.hp])
	if world.passage.busy:
		var left: int = world._data.get("remarks", []).size() - world.remarks.said.size()
		var lost := _hear.filter(func(i: int) -> bool: return i not in _ended)
		if not lost.is_empty():
			return _end("FAIL 달리는 동안 끝까지 나오지 않은 말 %s" % [lost], 1)
		return _end("OK %.1f초 싸움 %d번 말 %d마디 남은 말 %d 체력 %d 쓰러짐 %d" % [_time, _fights, _words.size(), left, hero.hp, world.deaths], 0)
	if not hero.alive():
		return Vector2.ZERO
	if world.drama and world.drama.beat != "":      # 싸움의 앞뒤에 나오는 장면은 말마다 바로 넘기고, 끝나면 그 자리에서 가장 가까운 길부터 이어서 걷습니다
		if world.dialog.open:
			world.dialog.press()
		else:
			world.drama.press()
		for i in range(_leg, _route.size()):
			if hero.position.distance_to(_route[i]) < hero.position.distance_to(_route[_leg]):
				_leg = i
		_since = 0.0
		_stuck = 0.0
		_strayed = true
		return Vector2.ZERO
	if _shun:
		if _time > 120.0:
			return _end("FAIL 문까지 달아나지 못함 %s" % hero.position.round(), 1)
		var next := _route[_leg] if _leg < _route.size() else Fight._point(world._data.exits[0].at)
		if hero.position.distance_to(next) < 60.0 and _leg < _route.size():
			_leg += 1
		return _pass_by(dt, next)
	if world.fighting:
		_since = 0.0
		_strayed = true
		return _battle(dt)
	if _blocked():
		return _burn_through(dt)
	if _leg >= _route.size():
		return (Fight._point(world._data.exits[0].at) - hero.position).normalized()
	var goal := _route[_leg]
	if world.snowfight:      # 들를 자리에 눈싸움의 둔덕이나 나무에서 무너진 눈이 놓였으면 그 가장자리까지만 갑니다
		goal = world.settle(world.snowfight.skirt(goal, 20.0), true)
	if hero.position.distance_to(goal) < 16.0:
		_leg += 1
		_since = 0.0
		_strayed = false
	_stuck = _stuck + dt if hero.position.distance_to(_last) < 0.5 else 0.0
	_last = hero.position
	_since += dt
	if _stuck > 0.5 and (_strayed or _at_bank(goal)):      # 싸우던 자리와 다음 자리 사이에 물건이 있으면 사람처럼 돌아갑니다. 싸우지 않았는데 걸리면 길이 막힌 것입니다
		_strayed = false
		var detour := world.way_to(hero.position, goal)
		for i in detour.size() - 1:
			_route.insert(_leg + i, detour[i])
	if _stuck > 1.5 or _since > 14.0:
		return _end("FAIL %s 에서 %s 로 가다 막힘" % [hero.position, goal], 1)
	return (goal - hero.position).normalized()


## 눈싸움의 둔덕에 걸렸는지. 눈밭 한가운데에 훤히 보이게 놓인 것이라 누구나 돌아갑니다. 길이 막힌 것이 아닙니다.
func _at_bank(goal: Vector2) -> bool:
	if not world.snowfight:
		return false
	var next := world.hero.position + (goal - world.hero.position).normalized() * 6.0
	return not world.snowfight.skirt(next, 14.0).is_equal_approx(next)


## 불로 태우거나 녹여야 하는 것(barricade.gd, thaw.gd)이 바로 앞을 막고 있는지.
func _blocked() -> bool:
	var pile := world.barricade
	return not world._data.get("barricade", {}).is_empty() and not pile.open and Rules.span(pile._near(world.hero.position) - world.hero.position) < 90.0


## 달아오를 때까지 베고, 다 달아오르면 불을 풉니다. 길이 트일 때까지 기다립니다.
func _burn_through(dt: float) -> Vector2:
	var hero := world.hero
	_since = 0.0
	_stuck = 0.0
	_tap -= dt
	if world.barricade.cause == "":
		if _tap <= 0.0:
			_tap = 0.15
			if hero.can_release():
				print("ROAD 불을 푼다 %.1f초 (그 앞에 %d번 벰)" % [_time, world.barricade.blows])
			hero.press("skill_1" if hero.can_release() else "attack")
		return (world.barricade._near(hero.position) - hero.position).normalized() * 0.01
	return Vector2.ZERO


## 걸으며 나누는 말이 언제 어디서 시작하고 끝나는지 적습니다. 끝까지 들려야 할 말(--hear)을 하는 동안 장면의 자리에 들어섰으면 false 입니다.
func _listen() -> bool:
	var talk := world.remarks
	if talk._now < 0 or talk._now in _ended:
		return true
	if not _told.has(talk._now):
		_told[talk._now] = [_time, world.hero.position.round()]
	if talk._queue.is_empty() and talk._wait <= Remarks.PAUSE:
		_ended.append(talk._now)
		print("ROAD 말 %d: %.1f초 %s → %.1f초 %s" % [talk._now, _told[talk._now][0], _told[talk._now][1], _time, world.hero.position.round()])
		return true
	var ahead: Array = world._data.fights.slice(world._data.remarks[talk._now].get("after", -1) + 1)      # 그 말을 할 때 아직 이기지 않은 싸움들
	return not (talk._now in _hear and ahead.any(func(rules: Dictionary) -> bool:
		var box: Array = rules.get("scene", {}).get("in", [])
		return not box.is_empty() and Rect2(box[0], box[1], box[2], box[3]).has_point(world.hero.position)))


## 가까운 적에게 다가가 벱니다. 예고가 보이면 옆으로 구릅니다.
func _battle(dt: float) -> Vector2:
	var hero := world.hero
	_tap -= dt
	if _sturdy:
		hero.hp = Rules.HERO.hp
	elif hero.hp < 40.0:
		hero.use_quick(0)
	if hero.state == "bound":      # 거미줄에 묶였으면 눌러서 끊습니다
		if _tap <= 0.0:
			_tap = 0.15
			hero.press("attack")
		return Vector2.ZERO
	var target: Bandit
	for foe in world.foes:
		if foe.can_be_hit() and (target == null or Rules.span(foe.position - hero.position) < Rules.span(target.position - hero.position)):
			target = foe
	if target == null:
		return Vector2.ZERO
	var to := target.position - hero.position
	if _reads(target) and Rules.span(to) < 120.0 and _tap <= 0.0:
		_tap = 0.4
		hero.press("roll")
		return to.orthogonal().normalized()
	if Rules.span(to) < 110.0:
		if _tap <= 0.0:
			_tap = 0.15
			hero.press("attack")
		return to.normalized() * 0.01
	return to.normalized()


## 싸우지 않고 지나갑니다. 가까운 적은 돌아가고, 예고가 보이면 가던 쪽으로 구릅니다.
func _pass_by(dt: float, goal: Vector2) -> Vector2:
	var hero := world.hero
	_tap -= dt
	_look -= dt
	var close := Vector2.INF
	for foe in world.foes:
		var gap := Rules.span(foe.position - hero.position)
		if foe.alive() and gap < 300.0 and (close == Vector2.INF or gap < Rules.span(close - hero.position)):
			close = foe.position
		if _reads(foe) and gap < 200.0 and _tap <= 0.0:
			_tap = 0.6
			hero.press("roll")
	if _look <= 0.0 or _way.is_empty():
		_look = 0.25
		_way = world.way_to(hero.position, goal, close, 130.0)
	while _way.size() > 1 and hero.position.distance_to(_way[0]) < 20.0:
		_way.pop_front()
	return (_way[0] - hero.position).normalized()


## 지금 보이는 예고를 읽었는지. slip 만큼은 놓칩니다.
func _reads(foe: Bandit) -> bool:
	if not foe.warning():
		_fate.erase(foe)
		return false
	if not _fate.has(foe):
		_fate[foe] = randf() >= _slip
	return _fate[foe]


func _clear() -> void:
	for foe in world.foes:
		foe.queue_free()
	world.foes.clear()
	world.fight = world._data.fights.size()


## 자리마다 1초쯤 서서 한 장씩 찍습니다.
func _look_around(dt: float) -> Vector2:
	if world.fight < world._data.fights.size():      # 풍경만 봅니다
		_clear()
	if _leg >= _views.size():
		return _end("OK 풍경 %d장" % _views.size(), 0)
	if _still == 0.0:
		if _hour != "":
			world.daylight.turn(_hour)
		world.hero.position = _views[_leg]
		if world.guest:
			world.guest.place(world.settle(_views[_leg] + Vector2(-90, 30)), Vector2.DOWN)
			world.guest.following = true
		if _snow >= 0.0 and _leg == 0:
			world.breeze.let_snow(_snow, 0.0)
		world.cut_to(world._hero_view())
	world.vista.tilt = _tilt
	world.vista.fire = _fire
	world.vista.walk = _walk
	if _glitter > 0.0:
		world.breeze.glitter = _glitter
	if _bare:
		world.hud.hide()
		world.coach.hide()
	_still += dt
	if _still > _wait:
		if _snow >= 0.0:
			print("ROAD 때 %s 눈발 %.2f" % [world.daylight.hour, world.breeze.snowfall])
			if not is_equal_approx(world.breeze.snowfall, _snow):
				return _end("FAIL 붙잡아 둔 눈발이 %.2f 에서 바뀜" % _snow, 1)
		_snap("view_%02d" % _leg)
		_still = 0.0
		_leg += 1
	return Vector2.ZERO


func _end(text: String, code: int) -> Vector2:
	print("ROAD " + text)
	get_tree().quit(code)
	return Vector2.ZERO
