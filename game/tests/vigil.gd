extends "res://tests/allies.gd"
## 셋째 날 밤에 불을 지키는 싸움(world/hearth.gd, actors/armour.gd)의 시험입니다. 맵은 frost_field 이고, --fight 는 0 마당, 1~3 물결, 4 대장입니다.
## 해 보기: godot --path game -- --map=frost_field --both --fight=1
## 시험:  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=frost_field --both --fight=1 --vigil [--shots=폴더]
##   --part=measure --tries=24 --slip=0.35 --arm=sword,great    그 싸움의 난이도를 잽니다. 진 판은 불이 꺼진 것과 모루가 쓰러진 것을 나눠 적습니다.
##   --alone 은 동료 없이 혼자, --how=guard 는 불가에만 붙어 있는 사람, --how=chase 는 불을 보지 않고 가까운 것부터 때려잡는 사람입니다.
##   --trace 는 5초마다 온기와 갑옷들의 상태를 적습니다.
##   --film=fight --every=0.5 --sec=60 --shots=폴더    봇이 싸우는 것을 찍습니다.
##   "--set=steal:0.04;most:6;armour_shield.hp:260"    파일을 고치지 않고 Rules.HEARTH 와 ARMOUR 의 값을 바꿔 잽니다. --come=<JSON> 은 갑옷이 들어오는 차례를 바꿉니다.
## 밤이 장면과 싸움으로 차례차례 이어지는지, 쓰러지면 그 싸움부터 다시 하는지는 tests/frost.gd(--part=night)가 봅니다.

var _bout := 1           # 지금 보는 싸움(--fight)
var _how := ""
var _trace := false
var _least := 1.0        # 이 판에서 온기가 가장 낮았던 때
var _set := {}           # 바꿔 볼 갑옷의 값: 종류 → {이름: 값}


func _ready() -> void:
	_parts = ["measure"]
	_tries = 2
	_arms = ["sword"]
	_read_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fight="):
			_bout = int(arg.trim_prefix("--fight="))
	for arg in OS.get_cmdline_user_args():
		if arg == "--alone":
			_alone = true
		elif arg.begins_with("--how="):
			_how = arg.trim_prefix("--how=")
		elif arg == "--trace":
			_trace = true
		elif arg.begins_with("--near="):
			_beside = arg.trim_prefix("--near=")
			_near = true
		elif arg.begins_with("--come="):
			world._data.fights[_bout].hearth.come = JSON.parse_string(arg.trim_prefix("--come="))
		elif arg.begins_with("--set="):
			for pair: String in arg.trim_prefix("--set=").split(";"):
				var id := pair.get_slice(":", 0)
				var value: Variant = str_to_var(pair.get_slice(":", 1))
				if "." in id:
					_set.get_or_add(id.get_slice(".", 0), {})[id.get_slice(".", 1)] = value
				else:
					world._data.fights[_bout].hearth[id] = value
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
	print("VIGIL %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


## 그 싸움을 처음부터 엽니다. 쓰러졌다가 다시 할 때와 같습니다.
func _face(arm: String) -> void:
	_mind = Callable()
	_move = Vector2.ZERO
	world.restart()
	for id: String in ["sword", "great"]:
		world.hero.own(id)
	world.hero.wield(arm)
	world.hero.cool()
	_fate.clear()
	await _until(func() -> bool: return world.fighting, 5.0)
	if _alone:
		_only([])
	_last_hp = world.hero.hp
	_hits = 0
	_least = 1.0


# --- 봇 ---

func _fight(dt: float) -> Vector2:
	var fire := world.hearth
	var hero := world.hero
	if _how == "" and fire.on() and hero.alive() and not fire.frozen():
		_heed()
		if not _in_danger(hero.position, 4.0) and hero.state != "bound":
			var way := _tend(fire, hero)
			if way != Vector2.INF:
				return way
	return super(dt)


## 불을 지키는 사람이 싸움보다 먼저 하는 일: 불이 작으면 화로 곁에서 대검의 불을 풀고, 곧 일어날 쇳더미를 불가로 쳐 넣습니다. 할 일이 없으면 INF.
func _tend(fire: Hearth, hero: Hero) -> Vector2:
	if hero.can_release() and (fire.warmth < 0.62 or fire.guests() > 1):
		if Rules.span(fire.at - hero.position) < float(fire.rules.near) - 40.0:
			hero.press("skill_1")
			return Vector2.ZERO
		return _safe_way(fire.at)
	var best: Armour
	var least := 460.0
	for heap in fire.armours():
		if heap.state == "heap" and heap.t > 0.35:
			var far := Rules.span(heap.position - hero.position)
			if far < least:
				least = far
				best = heap
	if best == null or fire.guests() > 1:
		return Vector2.INF
	var home := (fire.at - best.position).normalized()
	var to := best.position - hero.position
	if Rules.span(to) < (104.0 if hero.held == "sword" else 150.0) and absf(Rules.ground(to).angle_to(Rules.ground(home))) < 0.8:
		if _tap <= 0.0:
			_tap = 0.1 if _slip == 0.0 else 0.22
			hero.press("attack")
		return to.normalized() * 0.01
	return _safe_way(best.position - home * 62.0)


func _safe_way(at: Vector2) -> Vector2:
	var way := _way(at)
	return Vector2.ZERO if _in_danger(world.hero.position + way * 20.0, 14.0) else way


func _taste(foe: Bandit) -> float:
	if _how == "chase" or not foe is Armour or not world.hearth.on():
		return 0.0
	return -320.0 if foe.state == "warm" else Rules.span(foe.position - world.hearth.at) * 0.35


func _wants(foe: Bandit) -> bool:
	return Rules.span(foe.position - world.hearth.at) < 230.0 if _how == "guard" else super(foe)


func _may_burn() -> bool:
	return _how == "chase" or not world.hearth.on() or Rules.span(world.hearth.at - world.hero.position) < float(world.hearth.rules.near) - 10.0


## 칠 것이 없으면 화로 곁으로 돌아갑니다.
func _wait_way() -> Vector2:
	var at := world.hearth.at + Vector2(0, 120)
	return _safe_way(at) if world.hearth.on() and Rules.span(at - world.hero.position) > 60.0 else Vector2.ZERO


## 봇이 이 싸움을 끝까지 합니다. 이겼으면 true.
func _finish(_index := 0, sec := 240.0) -> bool:
	var deaths := world.deaths
	var from := world.clock
	var next := 0.0
	_mind = _fight
	while world.fight == _bout and world.clock - from < sec and world.deaths == deaths:
		await _frames(1)
		_tune()
		_least = minf(_least, world.hearth.warmth)
		if _trace and world.clock - from >= next:
			next += 5.0
			print("  %5.1f초  온기 %.2f(둘레 %d)  모루 %d %s  %s" % [world.clock - from, world.hearth.warmth, world.hearth.reach(), world.hero.hp,
				" ".join(world.party.mates.map(func(m: Fellow) -> String: return "%s %d%s" % [NAMES[m.id], m.hp, "(" + m.mode + ")" if m.mode != "" else ""])),
				" ".join(world.hearth.armours().map(func(foe: Armour) -> String: return "%s:%s:%d@%d" % [foe.kind.trim_prefix("armour_"), foe.state, foe.hp, Rules.span(foe.position - world.hearth.at)]))])
	_mind = Callable()
	_move = Vector2.ZERO
	return world.fight > _bout


## --set 으로 준 갑옷의 값을, 막 들어선 갑옷에게 입힙니다.
func _tune() -> void:
	for foe in world.foes:
		if _set.has(foe.kind) and foe.rules == Rules.ARMOUR[foe.kind]:
			foe.rules = foe.rules.merged(_set[foe.kind], true)
			foe.hp = foe.rules.hp


func _part_measure() -> void:
	for arm in _arms:
		var out := 0
		var fell := 0
		var times := []
		var hits := []
		var lows := []
		var ends := []
		var sums := {}
		var tables := {}
		for i in _tries:
			await _face(arm)
			var from := world.clock
			var tally: Dictionary = world.hearth.tally      # 이기고 나면 새 표로 바뀌므로 붙들어 둡니다
			var won := await _finish()
			if not won:
				if world.hearth.frozen():
					out += 1
				else:
					fell += 1
			times.append(roundi(world.clock - from) if won else -roundi(world.clock - from))
			hits.append(_hits)
			lows.append(snappedf(_least, 0.01))
			ends.append(snappedf(world.hearth.warmth, 0.01))
			for id: String in tally:
				sums[id] = float(sums.get(id, 0.0)) + float(tally[id]) / _tries
			for what: String in ["dealt", "downs", "raised", "struck", "aimed"]:
				var row: Dictionary = world.party.get(what)
				var sum: Dictionary = tables.get_or_add(what, {})
				for id: String in row:
					sum[id] = float(sum.get(id, 0.0)) + float(row[id])
		print("%s  %s  %s  %s  slip %.2f" % [world._data.fights[_bout].name, arm, "혼자" if _alone else "넷", _how if _how != "" else "불을 보며", _slip])
		print("  진 판 %d/%d (불이 꺼짐 %d, 모루가 쓰러짐 %d)  걸린 시간(진 판은 음수) %s" % [out + fell, _tries, out, fell, times])
		print("  맞은 횟수 %s  가장 낮은 온기 %s  끝난 때의 온기 %s" % [hits, lows, ends])
		print("  온기 한 판 평균: 손 내밂 %.2f 둘레 안 %.2f 저절로 %.2f | 장작 %.2f(%.1f개) 대검의 불 %.2f 때려서 %.2f 녹여서 %.2f   더미 침 %.1f 부딪힘 %.1f 다시 일어남 %.1f 녹음 %.1f" % [
			sums.steal, sums.sap, sums.fade, sums.log, sums.logs, sums.flare, sums.spill, sums.back, sums.knocked, sums.bowled, sums.rose, sums.melted])
		var played := 0.0
		for sec: int in times:
			played += absf(sec)
		print("  준 피해 %s(모루 1초에 %.0f)  주저앉음 %s  일으킴 %s  모루가 맞은 것 %s" % [_shares(tables.dealt), float(tables.dealt.get("hero", 0.0)) / played, _counts(tables.downs), _counts(tables.raised), tables.struck])
		if _slip == 0.0 and not _alone and _how == "":
			_check("다 읽고 피하는 봇은 한 대도 맞지 않는다", hits.max() == 0)


## 봇이 싸우는 것을 찍습니다.
func _roll() -> void:
	await _face(_arms[0])
	_mind = _fight
	var next := 0.0
	var shot := 0
	var from := world.clock
	while world.clock - from < _sec and world.fight == _bout:
		if world.clock - from >= next:
			next += _every
			shot += 1
			if _trace:      # 어느 장에 무엇이 있는지 적어 둡니다
				print("shot %04d  온기 %.2f %s  모루 %s  %s" % [shot, world.hearth.warmth, "꺼짐" if world.hearth.frozen() else "", world.hero.state,
					" ".join(world.hearth.armours().map(func(foe: Armour) -> String: return "%s:%s%s" % [foe.kind.trim_prefix("armour_"), foe.state, ":" + foe.move if foe.state in ["warn", "strike", "rest"] else ""]))])
			if _shots != "":
				RenderingServer.force_draw(false)
				var image := get_viewport().get_texture().get_image()
				image.save_png(_shots.path_join("%04d.png" % shot))
		await _frames(1)
