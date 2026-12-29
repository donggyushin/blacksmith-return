extends Node
## 나루터까지 가는 길(frontier)을 처음부터 끝까지 걸어 봅니다. 길에서 만난 몬스터와는 싸우고, 끝의 문에서 다음 맵으로 넘어가면 됩니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=frontier --road [--shots=폴더]
## 길은 맵 json 의 route 이고, --side 를 붙이면 호수로 돌아가는 길(side)을 걷습니다. 끝까지 가면 ROAD OK, 막히면 ROAD FAIL.
## --at=x,y;x,y 는 걷지 않고 그 자리들에 서서 한 장씩만 찍습니다(풍경 보기. 적은 나오지 않음). --hour=sunset 은 그 때로 바꿔 놓고(daylight.gd), --wait=3 은 자리마다 그만큼 서 있다가, --bare 는 화면 틀과 안내 창을 감추고 찍습니다.
## 걸리는 시간을 잴 때(measure_road.sh): --arm=sword 는 드는 무기, --shun 은 싸우지 않고 문까지 달아나기, --peace 는 적이 없는 길, --slip=0.3 은 예고를 놓치는 비율, --seed=3 은 운.

const EVERY := 0.8         # 걷는 동안 사진을 찍는 간격

var world: Fight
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
var _slip := 0.0
var _fate := {}            # 적마다 지금의 예고를 읽었는지
var _way: Array[Vector2] = []
var _look := 0.0           # 다음에 길을 다시 살필 때까지
var _hour := ""
var _bare := false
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
		if arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
		if arg.begins_with("--arm="):
			_arm = arg.trim_prefix("--arm=")
		if arg.begins_with("--slip="):
			_slip = float(arg.trim_prefix("--slip="))
		if arg.begins_with("--seed="):
			seed(int(arg.trim_prefix("--seed=")))
		_shun = _shun or arg == "--shun"
		_peace = _peace or arg == "--peace"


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
		_next = _time + (0.25 if world.fighting else EVERY)
		_snap("%05d" % int(_time * 100.0))
	if _route.is_empty():
		for pair: Array in world._data["side" if "--side" in OS.get_cmdline_user_args() else "route"]:
			_route.append(Fight._point(pair))
		if _arm != "":
			hero.owned.assign(["sword", "great"])
			hero.wield(_arm)
		if _peace:
			_clear()
	for text: String in world.speech.showing():
		_words[text] = true
	if world.fighting != _was:
		_was = world.fighting
		if _was:
			_fights += 1
			print("ROAD 싸움 %d %.1f초 %s" % [world.fight, _time, hero.position.round()])
		else:
			print("ROAD 싸움 끝 %.1f초 체력 %d" % [_time, hero.hp])
	if world.passage.busy:
		var left: int = world._data.get("remarks", []).size() - world.remarks.said.size()
		return _end("OK %.1f초 싸움 %d번 말 %d마디 남은 말 %d 체력 %d 쓰러짐 %d" % [_time, _fights, _words.size(), left, hero.hp, world.deaths], 0)
	if not hero.alive():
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
	if _leg >= _route.size():
		return (Fight._point(world._data.exits[0].at) - hero.position).normalized()
	var goal := _route[_leg]
	if hero.position.distance_to(goal) < 16.0:
		_leg += 1
		_since = 0.0
		_strayed = false
	_stuck = _stuck + dt if hero.position.distance_to(_last) < 0.5 else 0.0
	_last = hero.position
	_since += dt
	if _stuck > 0.5 and _strayed:      # 싸우던 자리와 다음 자리 사이에 물건이 있으면 사람처럼 돌아갑니다. 싸우지 않았는데 걸리면 길이 막힌 것입니다
		_strayed = false
		var detour := world.way_to(hero.position, goal)
		for i in detour.size() - 1:
			_route.insert(_leg + i, detour[i])
	if _stuck > 1.5 or _since > 14.0:
		return _end("FAIL %s 에서 %s 로 가다 막힘" % [hero.position, goal], 1)
	return (goal - hero.position).normalized()


## 가까운 적에게 다가가 벱니다. 예고가 보이면 옆으로 구릅니다.
func _battle(dt: float) -> Vector2:
	var hero := world.hero
	_tap -= dt
	if hero.hp < 40.0:
		hero.use_quick(0)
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
		world.cut_to(world._hero_view())
	if _bare:
		world.hud.hide()
		world.coach.hide()
	_still += dt
	if _still > _wait:
		_snap("view_%02d" % _leg)
		_still = 0.0
		_leg += 1
	return Vector2.ZERO


func _end(text: String, code: int) -> Vector2:
	print("ROAD " + text)
	get_tree().quit(code)
	return Vector2.ZERO
