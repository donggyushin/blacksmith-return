extends "res://tests/bot.gd"
## 우두머리와의 싸움 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=den --fight=1 --chief [--shots=폴더]
## 한 번 쓰러져 우두머리 앞에서 다시 하기 → 읽고 피하며 이기기. 끝까지 가면 CHIEF OK, 어긋나면 CHIEF FAIL.
##
## 난이도를 잴 때:  ... -- --map=den --fight=1 --chief --tries=10 [--slip=0.3] [--lag=0.2] [--mash] [--seed=7]
##   --tries=N  N 판을 하고 이긴 판과 걸린 시간을 적습니다(검사는 하지 않습니다).
##   --slip=P   공격을 P 의 확률로 읽지 못하고 그대로 벱니다. 처음 하는 사람을 흉내 냅니다.
##   --lag=S    예고를 보고 S 초 뒤에야 움직입니다.
##   --mash     피하지 않고 베기만 합니다. 이기면 안 됩니다.
##   --why      맞을 때마다 무엇에 맞았는지 적습니다.
##
## 우두머리와 한꺼번에 쓰러진 판:  ... -- --map=den --fight=1 --chief --together  (진 것으로 하지 않고, 일어난 뒤에 압도하는 연출이 이어지는지)

const MOST := 280.0

var _part := "wake"
var _tries := 0
var _slip := 0.0
var _lag := 0.0
var _mash := false
var _why := false
var _together := false
var _wins := 0
var _beats: Array[String] = []
static var _carried := -1      # 제목 뒤에 감옥으로 들고 가야 할 회복약의 수. 음수면 아직 넘어가지 않았습니다
var _next_shot := 0.0
var _read_for := 0.0
var _told := 0
var _games := 0
var _times: Array[float] = []
var _began := 0.0
var _read := -1           # 읽을지 정한 공격의 번호
var _reads := true
var _side := 1.0
var _fires := 0
var _burned := false
var _next := 0.0
var _n := 0
var _killed := false
var _seen := {}
var _walked := 0.0        # 우두머리가 싸우는 동안 움직인 거리
var _fought := 0.0
var _was := Vector2.INF


func _ready() -> void:
	super()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tries="):
			_tries = int(arg.trim_prefix("--tries="))
		elif arg.begins_with("--slip="):
			_slip = float(arg.trim_prefix("--slip="))
		elif arg.begins_with("--lag="):
			_lag = float(arg.trim_prefix("--lag="))
		elif arg.begins_with("--seed="):
			seed(int(arg.trim_prefix("--seed=")))
		elif arg == "--mash":
			_mash = true
		elif arg == "--why":
			_why = true
		elif arg == "--together":
			_together = true


func think(dt: float) -> Vector2:
	var hero := world.hero
	if _carried >= 0 and _part == "wake":
		# 제목이 사라지고 감옥에서 눈을 뜹니다. 짐은 그대로이고 체력은 차 있어야 합니다
		if not world._data.has("wake") or world.ending.beat != "wake" or hero.hp != Rules.HERO.hp or hero.bag.count("potion") != _carried:
			return _end("FAIL 감옥으로 이어지지 않음 (%s, 체력 %d, 회복약 %d/%d)" % [world.ending.beat, hero.hp, hero.bag.count("potion"), _carried], 1)
		return _end("OK 제목 뒤에 감옥에서 눈을 뜸", 0)
	var chief := world.chief()
	_tap -= dt
	_done += dt
	if hero.hp < _last_hp:
		_hits += 1
		if _why and chief != null:      # 무엇에 맞았는지
			print("  맞음 -%d: %s %s t=%.2f 불=%s 불밟음=%s 읽음=%s 거리=%d" % [_last_hp - hero.hp, chief.move, chief.state, chief.t, chief.burning, world.blaze.hot(hero.position, 12.0), _reads, Rules.span(hero.position - chief.position)])
	_last_hp = hero.hp
	_fires = maxi(_fires, world.blaze.count())
	if chief != null and world.fighting:
		if _was != Vector2.INF and chief.position.distance_to(_was) < 200.0:
			_walked += Rules.span(chief.position - _was)
		_fought += dt
		_was = chief.position
	else:
		_was = Vector2.INF
	_look_at(chief)
	if world.clock > MOST * maxi(_tries, 1):
		return _end("FAIL %s 에서 멈춤 %s" % [_part, hero.position], 1)
	if _tries > 0:
		return _measure(chief)
	match _part:
		"wake":
			if chief == null or world.foes.size() != 1:
				return _end("FAIL 우두머리가 혼자 서 있지 않음", 1)
			if world.fighting:
				if Rules.span(hero.position - chief.position) > world._data.fights[1].wake_near + 20.0:
					return _end("FAIL 다가가기 전에 싸움이 시작됨", 1)
				_part = "together" if _together else "fall"
				_done = 0.0
				return Vector2.ZERO
			if hero.position.distance_to(Vector2(world._data.fights[1].retry[0], world._data.fights[1].retry[1])) > 400.0 and _done < 0.5:
				return _end("FAIL 다시 할 자리에서 시작하지 않음 %s" % hero.position, 1)
			return (chief.position - hero.position).normalized()
		"together":
			if _done < 0.1 and hero.alive() and chief.alive():
				chief.take(chief.hp, Vector2.UP, 0.0, false)
				hero.safe = 0.0
				hero.take(hero.hp, Vector2.DOWN)
			elif _done > 0.5 and _done < 0.6 and (world.over or hero.alive()):
				return _end("FAIL 쓰러져 있는데 연출이 시작됨", 1)
			elif _done > 8.0:
				if not world.over or world.ending.beat != "kneel" or not world.dialog.open or not hero.alive():      # 무릎 꿇은 우두머리 앞에서 첫마디가 나와 있어야 합니다
					return _end("FAIL 함께 쓰러진 뒤 압도하는 연출로 이어지지 않음 (%s)" % world.ending.beat, 1)
				return _end("OK 함께 쓰러져도 압도하는 연출로 이어짐", 0)
		"fall":
			# 조금 싸우다 일부러 쓰러집니다. 우두머리 앞에서, 채워진 체력으로 다시 해야 합니다
			if hero.alive() and _done < 4.0:
				return _play(chief)
			if hero.alive() and world.deaths == 0:
				_killed = true
				hero.safe = 0.0
				hero.take(999.0, Vector2.DOWN)
				return Vector2.ZERO
			if world.deaths > 0 and hero.alive():
				chief = world.chief()
				if world.fight != 1 or chief == null or chief.hp != Rules.CHIEF.hp or chief.burning or world.blaze.count() > 0:
					return _end("FAIL 다시 할 때 우두머리가 처음 모습이 아님", 1)
				if hero.hp != Rules.HERO.hp or hero.bag.count("potion") < Items.START.potion:
					return _end("FAIL 다시 할 때 체력이나 회복약이 채워지지 않음", 1)
				_part = "win"
				_done = 0.0
				_hits = 0
				_last_hp = hero.hp
				_began = world.clock
		"win":
			if world.deaths > 1:
				return _end("FAIL 읽고 피하는 봇이 쓰러짐. 우두머리 체력 %d" % chief.hp, 1)
			if chief.burning:
				_burned = true
			if chief.state == "kneel":
				if not _burned or _fires == 0:
					return _end("FAIL 대검에 불이 붙지 않았거나 바닥에 불이 남지 않음", 1)
				print("쓴 공격: ", _seen.keys())
				for id: String in ["sweep", "slam", "late", "thrust"]:
					if not _seen.has(id):
						return _end("FAIL 한 번도 쓰지 않은 공격: " + id, 1)
				_part = "after"
				_done = 0.0
				print("싸운 시간 %.1f초, 맞은 횟수 %d, 남은 체력 %d, 회복약 %d" % [world.clock - _began, _hits, hero.hp, hero.bag.count("potion")])
				return Vector2.ZERO
			if world.fighting and not _seen.has("thrust") and chief.state == "idle" and hero.state != "roll":
				return (hero.position - chief.position).normalized()      # 멀어져서 돌진 찌르기를 한 번 끌어냅니다
			return _play(chief)
		"after":
			if _done > 1.5:
				if world.fighting or world.blaze.count() > 0:
					return _end("FAIL 이긴 뒤에도 싸움이나 불이 남음", 1)
				if not world._data.fights[1].has("overpower"):
					return _end("OK", 0)
				if world.ending.beat == "" or not world.over:
					return _end("FAIL 무릎 꿇은 뒤의 연출이 시작되지 않음", 1)
				_part = "over"
				_done = 0.0
		"over":
			# 우두머리가 불을 모두 풀고 주인공을 제압합니다. 말을 넘기며 제목이 뜰 때까지 봅니다
			var now: String = world.ending.beat
			if not _beats.has(now):
				_beats.append(now)
				_next_shot = 0.0
			_next_shot -= dt
			if _shots != "" and _next_shot <= 0.0:
				_next_shot = 0.3
				_shot("over_%03d_%s" % [int(_done * 10.0), now])
			if world.dialog.showing() != "" and world.dialog.full():
				_read_for += dt
				if _read_for > 0.7:
					_read_for = 0.0
					_told += 1
					world.dialog.press()
			if _done > 70.0:
				return _end("FAIL 무릎 꿇은 뒤의 연출이 끝나지 않음 (%s)" % now, 1)
			if now == "title":
				for beat: String in ["kneel", "unleash", "heat", "stalk", "clash", "fly", "burn", "drop", "hand", "dark", "gate"]:
					if not _beats.has(beat):
						return _end("FAIL 지나가지 않은 마디: " + beat, 1)
				if hero.state != "down" or chief.position.distance_to(hero.position) > 210.0:
					return _end("FAIL 주인공이 쓰러지지 않았거나 우두머리가 곁에 서지 않음 (%s, %d)" % [hero.state, chief.position.distance_to(hero.position)], 1)
				if world.ending._black.modulate.a < 0.99:
					return _end("FAIL 제목이 뜰 때 화면이 다 어두워지지 않음", 1)
				if _told < 3:
					return _end("FAIL 말이 모두 나오지 않음 (%d)" % _told, 1)
				if not world._data.fights[1].overpower.has("to"):
					return _end("OK over=%.1f" % _done, 0)
				print("연출 %.1f초" % _done)
				if world.ending.brought() != ["chief", "that_night", "child", "now", "hand"] or world.ending.brought() != Ending.needs(world._data):
					return _end("FAIL 읽은 일러스트가 맵에 적힌 것과 다름 %s" % [world.ending.brought()], 1)
				_carried = hero.bag.count("potion")
				_part = "title"
				_done = 0.0
		"title":
			_next_shot -= dt
			if _shots != "" and _next_shot <= 0.0:
				_next_shot = 0.3
				_shot("title_%03d" % int(_done * 10.0))
			if _done > 12.0:
				return _end("FAIL 제목 뒤에 감옥이 열리지 않음", 1)
	return Vector2.ZERO


## 여러 판을 하며 이긴 판을 셉니다.
func _measure(chief: Chief) -> Vector2:
	var hero := world.hero
	if chief == null:      # 졸개 싸움부터 시작했으면(--fight 없이) 졸개를 먼저 물리칩니다
		var move := battle()
		return Vector2.UP if move == Vector2.INF else move
	if not world.fighting and chief.state != "kneel" and hero.alive():
		_began = world.clock
		return (chief.position - hero.position).normalized()
	var lost := world.deaths > _games - _wins
	if chief.state == "kneel" or lost:
		_games += 1
		if not lost:
			_wins += 1
			_times.append(world.clock - _began)
		print("%d판: %s %.1f초, 우두머리 체력 %d, 내 체력 %d" % [_games, "짐" if lost else "이김", world.clock - _began, chief.hp, hero.hp])
		_began = world.clock
		if _games >= _tries:
			var mean := 0.0
			for time in _times:
				mean += time / _times.size()
			return _end("MEASURE wins=%d/%d time=%.1f slip=%.2f lag=%.2f mash=%s 우두머리의 움직임=%d px/초" % [_wins, _tries, mean, _slip, _lag, _mash, _walked / maxf(_fought, 1.0)], 0)
		if not lost:
			world.restart()
		return Vector2.ZERO
	return _play(chief) if hero.alive() else Vector2.ZERO


## 읽고 파고드는 사람의 움직임. 게임과 같은 값(Rules)과 같은 조작(press)만 씁니다.
func _play(chief: Chief) -> Vector2:
	var hero := world.hero
	if hero.hp < 45.0:
		hero.use_quick(0)
	if not chief.can_be_hit() and chief.state != "ignite":
		return Vector2.ZERO
	var to := chief.position - hero.position
	var d := Rules.span(to)
	var away := -to.normalized()
	var beside := Rules.screen(Rules.ground(chief.facing).normalized().orthogonal()) * _side
	if chief.move != "":
		_seen[chief.move] = true
	if chief.moves_done != _read:
		_read = chief.moves_done
		_reads = not _mash and randf() >= _slip
		# 공터의 가운데에 가까운 옆으로 비켜납니다. 벽으로 몰리지 않습니다
		_side = 1.0 if beside.dot(world.map_size * 0.5 - hero.position) >= 0.0 else -1.0
		beside *= _side
	if not _mash and world.blaze.hot(hero.position, 26.0) and hero.state != "roll":
		return _clear(to.normalized())
	if chief.state == "ignite":
		return away if d < Rules.CHIEF.burst + 60.0 and not _mash else Vector2.ZERO
	if _reads and chief.state == "warn" and chief.t >= _lag:
		var now: Dictionary = Rules.CHIEF_MOVES[chief.move]
		var left := chief.left()
		match chief.move:
			"sweep", "back", "spin":
				# 닿는 거리 밖으로 물러납니다. 늦었으면 구릅니다
				if d < now.reach + now.lunge + 50.0:
					if left < 0.22 and _tap <= 0.0:
						_tap = 0.3
						hero.press("roll")
					return away
				return Vector2.ZERO
			"slam":
				# 방향을 굳힐 때까지 베다가 옆으로 나옵니다. 칼을 휘두르는 중이면 걸을 수 없으므로 구릅니다
				if left < now.lock + 0.05:
					if (hero.state == "attack" or left < 0.15) and _tap <= 0.0:
						_tap = 0.3
						hero.press("roll")
					return beside
			"late":
				# 내려치는 순간에 맞춰 옆으로 구릅니다
				if left < 0.2:
					if _tap <= 0.0:
						_tap = 0.3
						hero.press("roll")
					return beside
			"thrust":
				if left < 0.3 and _tap <= 0.0:
					_tap = 0.3
					hero.press("roll")
				return beside
			"leap":
				# 떨어질 자리의 동그라미 밖으로 나갑니다
				var off := hero.position - chief.target
				if Rules.span(off) < now.radius + 50.0:
					if left < 0.25 and _tap <= 0.0:
						_tap = 0.3
						hero.press("roll")
					return off.normalized() if off != Vector2.ZERO else away
				return Vector2.ZERO
	if _reads and chief.state == "strike" and chief.move in ["sweep", "back", "spin", "thrust"]:
		return beside if chief.move == "thrust" else away
	# 벱니다. 타는 불 속으로는 들어가지 않습니다
	if d < 96.0 + chief.radius:
		if _tap <= 0.0:
			_tap = 0.12
			hero.press("attack")
		return to.normalized() * 0.01
	return to.normalized() if _mash else _clear(to.normalized())


## wish 쪽으로 가되 불을 밟지 않는 방향. 불 위에 서 있으면 가까운 빈 자리로 나갑니다.
func _clear(wish: Vector2) -> Vector2:
	var hero := world.hero
	var best := wish
	var least := INF
	for i in 16:
		var way := Vector2.from_angle(wish.angle() + TAU * i / 16.0)
		var cost := absf(way.angle_to(wish))
		if world.blaze.hot(hero.position + way * 35.0, 22.0):
			cost += 4.0
		if world.blaze.hot(hero.position + way * 75.0, 22.0):
			cost += 10.0
		if world.settle(hero.position + way * 60.0).distance_to(hero.position + way * 60.0) > 2.0:
			cost += 6.0
		if cost < least:
			least = cost
			best = way
	return best


func _look_at(chief: Chief) -> void:
	if _shots == "" or chief == null:
		return
	if chief.state == "warn" and chief.ripe() > 0.75:
		_shot("%s_warn_%s" % ["hot" if chief.burning else "cold", chief.move])
	if chief.state == "strike" and chief.t > 0.04:
		_shot("%s_strike_%s" % ["hot" if chief.burning else "cold", chief.move])
	if chief.state == "rest" and chief.t > 0.35:
		_shot("%s_rest_%s" % ["hot" if chief.burning else "cold", chief.move])
	if chief.state == "hop" and chief.t > 0.12:
		_shot("hop_%s" % chief._last)
	if chief.state == "idle" and world.fighting and chief._pause > 0.0:
		_shot("prowl_%d" % int(world.clock * 4.0))      # 맴도는 모습을 0.25초마다
	if chief.state == "ignite" and chief.t > Rules.CHIEF.ignite * 0.6:
		_shot("ignite")
	if chief.state == "kneel" and chief.t > 0.8:
		_shot("kneel")
	if chief.state == "idle" and not world.fighting and world.clock > 0.5:
		_shot("before")
	if not world.hero.alive() and world.hero.t > 0.6 and not _killed:
		_shot("fallen")


func _end(text: String, code: int) -> Vector2:
	print("CHIEF " + text)
	get_tree().quit(code)
	return Vector2.ZERO
