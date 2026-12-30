extends "res://tests/allies.gd"
## 붉은 안개 숲의 표에 적힌 싸움(tools/art/red_fights.py 의 FIGHTS)을 그대로 여는 시험입니다.  ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=red_forest --both --forest
## 안개의 짙기와 적의 자리와 넷이 선 자리가 게임과 같습니다. `--foes` 로 부른 싸움은 맵의 옅은 안개에서 벌어져 늑대가 훨씬 멀리 도므로, 난이도는 꼭 이것으로 잽니다.
## 싸움마다 봇으로 잽니다.  --pick=0(몇 번째 싸움. 적지 않으면 모두) --tries=8 --slip=0.35 --arm=sword(great) --seed=1.  slip 0 은 한 대도 맞지 않아야 합니다
##   --alone 은 동료 없이 혼자, --chase 는 맴도는 늑대까지 쫓아다니는 사람입니다
##   --film=pick --pick=0    그 싸움을 봇이 하는 것을 찍습니다(--shots, --every, --sec). 파일 이름의 끝은 그때 떼가 하는 일입니다

const NAMES_ := ["첫 빈터의 늑대", "늑대굴", "거미의 숲"]

var _picks: Array = []


func _ready() -> void:
	_parts = ["measure"]
	_tries = 2
	_arms = ["sword"]
	_read_args()
	_picks = range(world._data.fights.size())
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pick="):
			_picks = Array(arg.trim_prefix("--pick=").split(",")).map(func(one: String) -> int: return int(one))
		elif arg == "--chase":
			_chase = true
		elif arg == "--alone":
			_alone = true
	for card: String in Coach.CARDS:      # 처음 보는 예고에서 시간이 느려지는 안내를 끕니다
		world.coach.done[card] = true
	if DisplayServer.get_name() == "headless":      # 창이 없으면 화면이 정사각형으로 잡힙니다
		get_window().size = Vector2i(1280, 720)
	await _frames(3)
	if _film != "":
		await _roll()
	else:
		for part in _parts:
			await call("_part_" + part)
	print("FOREST %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


## 장면은 이미 본 것으로 치고, index 번째 싸움을 다시 하는 자리에서 엽니다. 쓰러졌다가 다시 할 때와 같습니다.
func _face_fight(index: int, arm: String) -> bool:
	world.restart()
	await _frames(2)
	for i in index + 1:
		world._seen[i] = true
	world.begin(index, true)
	world._calm = 0.0
	world.hero.position = world.settle(Fight._point(world._data.fights[index].retry))
	for id: String in ["sword", "great"]:
		world.hero.own(id)
	world.hero.cool()
	world.hero.wield(arm)
	world.party.gather()
	_spot = world.hero.position
	if _alone:
		_only([])
	world.cut_to(world._hero_view())
	if world.mist:
		world.mist.reset()
	_mind = Callable()
	_move = Vector2.ZERO
	_fate.clear()
	var toward := Fight._point(world._data.fights[index].enemies[0].slice(1))
	var got := await _until(func() -> bool:
		_move = _way(toward)
		return world.fighting, 20.0)
	_move = Vector2.ZERO
	_last_hp = world.hero.hp
	return got


## 봇이 이 싸움을 끝까지 합니다. 이겼으면 true.
func _finish(index: int, sec := 240.0) -> bool:
	var deaths := world.deaths
	var from := world.clock
	_hits = 0
	_mind = _fight
	while world.fight == index and world.clock - from < sec and world.deaths == deaths and world.hero.alive():
		await _frames(1)
	_mind = Callable()
	_move = Vector2.ZERO
	return world.fight > index or (world.hero.alive() and world.foes.is_empty())


func _part_measure() -> void:
	for arm in _arms:
		for index: int in _picks:
			var lost := 0
			var times := []
			var hits := []
			var left := []
			var tables := {}
			for i in _tries:
				if not await _face_fight(index, arm):
					_check("%s: 싸움이 시작된다" % NAMES_[index], false)
					return
				var from := world.clock
				var won := await _finish(index)
				lost += 0 if won else 1
				times.append(snappedf(world.clock - from, 0.1))
				hits.append(_hits)
				left.append(0 if won else roundi(world.foes.reduce(func(sum: float, foe: Bandit) -> float: return sum + maxf(foe.hp, 0.0), 0.0)))
				for what: String in ["dealt", "downs", "raised", "dragged", "struck"]:
					var row: Dictionary = world.party.get(what)
					var sum: Dictionary = tables.get_or_add(what, {})
					for id: String in row:
						sum[id] = float(sum.get(id, 0.0)) + float(row[id])
			print("%s  %s  함께 %s  slip %.2f" % [NAMES_[index], arm, "혼자" if _alone else " ".join(world.party.mates.map(func(m: Fellow) -> String: return m.id)), _slip])
			print("  진 판 %d/%d  걸린 시간 %s  맞은 횟수 %s  졌을 때 남은 체력 %s" % [lost, _tries, times, hits, left])
			print("  준 피해 %s  주저앉음 %s  일으킴 %s  끌려감 %s  모루가 맞은 것 %s" % [_shares(tables.dealt), _counts(tables.downs), _counts(tables.raised), _counts(tables.dragged), tables.struck])
			if _slip == 0.0 and not _alone:
				_check("%s: 다 읽고 피하는 봇은 한 대도 맞지 않고 이긴다" % NAMES_[index], hits.max() == 0 and lost == 0)


func _roll() -> void:
	var index: int = _picks[0]
	if not await _face_fight(index, _arms[0]):
		return
	_mind = _fight
	var from := world.clock
	var next := 0.0
	while world.clock - from < _sec and world.fight == index and world.hero.alive():
		if world.clock - from >= next:
			next += _every
			_shoot("%06.2f%s" % [world.clock - from, _doing()])
		await _frames(1)
	_mind = Callable()
