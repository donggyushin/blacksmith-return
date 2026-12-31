extends "res://tests/allies.gd"
## 셋째 날 밤에 불을 지키는 싸움(world/hearth.gd, actors/armour.gd)의 시험입니다. 맵은 frost_field 이고, --fight 는 0 마당, 1~3 물결, 4 대장입니다.
## 해 보기: godot --path game -- --map=frost_field --both --fight=1
## 시험:  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=frost_field --both --fight=1 --vigil [--shots=폴더]
##   --part=measure --tries=24 --slip=0.35 --arm=sword,great,mix    그 싸움의 난이도를 잽니다. 진 판은 불이 꺼진 것과 모루가 쓰러진 것을 나눠 적습니다.
##   mix 는 칼로 싸우다가 불이 작아지면 대검으로 바꿔 들고, 불을 살리고 나면 도로 칼을 드는 사람입니다. sword 는 끝까지 칼만 드는 사람입니다.
##   --alone 은 동료 없이 혼자, --how=guard 는 불가에만 붙어 있는 사람, --how=chase 는 불을 보지 않고 가까운 것부터 때려잡는 사람입니다.
##   --trace 는 5초마다 온기와 갑옷들의 상태를 적습니다.
##   --part=stray    벽 바깥으로 밀려난 갑옷이 모서리에 걸리지 않고 스스로 돌아오는지, 두 틈의 바깥에 세워 봅니다. --box=x0,y0,x1,y1,간격 은 다른 자리입니다.
##   --film=fight --every=0.5 --sec=60 --shots=폴더    봇이 싸우는 것을 찍습니다. --go=x,y;x,y 를 더하면 싸우지 않고 그 자리들을 차례로 걸으며 찍고(카메라 보기), --on=20 이면 이긴 뒤의 장면을 말을 넘기며 20초 더 찍습니다.
##   "--set=steal:0.04;most:6;armour_shield.hp:260"    파일을 고치지 않고 Rules.HEARTH 와 ARMOUR 의 값을 바꿔 잽니다. --come=<JSON> 은 갑옷이 들어오는 차례를 바꿉니다.
## 밤이 장면과 싸움으로 차례차례 이어지는지, 쓰러지면 그 싸움부터 다시 하는지는 tests/frost.gd(--part=night)가 봅니다.

const INSIDE := Vector2(3500, 2560)      # 마당에서 뛰어드는 문 안쪽

var _bout := 1           # 지금 보는 싸움(--fight)
var _how := ""
var _trace := false
var _least := 1.0        # 이 판에서 온기가 가장 낮았던 때
var _set := {}           # 바꿔 볼 갑옷의 값: 종류 → {이름: 값}
var _numb := false       # 봇이 몸을 녹이러 불가로 돌아가는 중인지
var _mix := false        # 칼로 싸우다가 불이 작아지면 대검으로 바꿔 드는 봇인지(--arm=mix)
var _spent := {}         # 봇이 무엇을 하며 시간을 썼는지: 일 → 초
var _chore := ""
var _go: Array[Vector2] = []      # 싸우지 않고 걸어 볼 자리들(--go)
var _on := 0.0           # 이긴 뒤에도 더 찍을 시간(--on)
var _boxes := [[3400, 1460, 4480, 1530, 60], [4220, 1520, 4340, 1520, 20], [2390, 1800, 2460, 2700, 60]]      # 갑옷을 세워 볼 자리(--box): 왼쪽 위, 오른쪽 아래, 간격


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
		elif arg.begins_with("--go="):
			for pair: String in arg.trim_prefix("--go=").split(";"):
				_go.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))
		elif arg.begins_with("--on="):
			_on = float(arg.trim_prefix("--on="))
		elif arg.begins_with("--box="):
			_boxes = [Array(arg.trim_prefix("--box=").split(",")).map(func(s: String) -> int: return int(s))]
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
	_mix = arm == "mix"
	world.hero.wield("sword" if _mix else arm)
	world.hero.cool()
	_fate.clear()
	await _until(func() -> bool: return world.fighting, 5.0)
	if _alone:
		_only([])
	_last_hp = world.hero.hp
	_hits = 0
	_least = 1.0
	_numb = false


# --- 봇 ---

func _fight(dt: float) -> Vector2:
	var fire := world.hearth
	var hero := world.hero
	_tune()
	if _mix and fire.on() and hero.alive() and hero.state in ["idle", "attack"] and _tap <= 0.0:
		if (hero.held == "sword" and fire.warmth < 0.42) or (hero.held == "great" and fire.warmth > 0.6 and hero.ablaze <= 0.0 and not hero.can_release()):
			_tap = 0.3
			hero.press("swap")
	if fire._call > 0.8 and hero.alive():      # 마당에서는 리드가 부르면 문으로 뛰어듭니다. 외침을 듣고 돌아서기까지가 0.8초입니다
		_heed()
		if not _in_danger(hero.position, 4.0) and hero.state != "bound":
			_spend("안으로", dt)
			return _safe_way(INSIDE)
	if _how == "" and fire.on() and hero.alive() and not fire.frozen():
		_heed()
		if not _in_danger(hero.position, 4.0) and hero.state != "bound":
			var way := _tend(fire, hero)
			if way != Vector2.INF:
				_call_in -= dt
				_spend(_chore, dt)
				return way
	_spend("묶임" if hero.state == "bound" else "피하기" if _in_danger(hero.position, 4.0) else "싸움", dt)
	return super(dt)


## 다 읽는 봇(slip 0)은 닿기 바로 앞까지 하던 일을 하는 숙련자입니다. 벼르는 동안 내내 물러나 있으면, 맞지는 않아도 불을 지키지 못합니다.
func _in_danger(at: Vector2, more: float) -> bool:
	return _soon(at, more) < (0.5 if _slip == 0.0 else INF)


## 날아오는 얼음 화살은 그 자리까지 오는 시간을 셉니다.
func _soon(at: Vector2, more := 0.0) -> float:
	var out := INF
	for foe in world.foes:
		if _fate.get(foe, false) and (foe as Beast).reaches(at, world.hero.radius + more):
			out = minf(out, (foe as Armour).flies_to(at, 1.0) if foe is Armour and foe.move in ["loose", "chop"] else (foe as Beast).left())
	return out


func _spend(what: String, dt: float) -> void:
	_spent[what] = _spent.get(what, 0.0) + dt


## 불을 지키는 사람이 싸움보다 먼저 하는 일: 몸이 거의 얼었으면 불가로 돌아가고, 불이 작으면 화로 곁에서 대검의 불을 풀고, 곧 일어날 쇳더미를 불가로 쳐 넣고, 불가가 비었으면 창 너머의 활 갑옷을 베러 갑니다. 할 일이 없으면 INF.
func _tend(fire: Hearth, hero: Hero) -> Vector2:
	var cold := fire.frost.much(hero)
	_numb = cold > (0.15 if _numb else 0.62) and fire.frost.on()
	_chore = "몸 녹이기"
	if _numb and not fire.warm(hero.position):
		return _safe_way(fire.at)
	var lord := fire.warlord()
	if lord != null and lord.inhaling() and lord.state == "breathe" and (_slip == 0.0 or lord.t > 0.45):      # 여느 사람은 입김을 보고 나서 움직입니다
		return _choke(lord, hero)
	_chore = "불 살리기"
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
		return _to_window(fire, hero, cold)
	_chore = "더미 쳐 넣기"
	var home := (fire.at - best.position).normalized()
	var to := best.position - hero.position
	if Rules.span(to) < (104.0 if hero.held == "sword" else 150.0) and absf(Rules.ground(to).angle_to(Rules.ground(home))) < 0.8:
		if _tap <= 0.0:
			_tap = 0.1 if _slip == 0.0 else 0.22
			hero.press("attack")
		return to.normalized() * 0.01
	return _safe_way(best.position - home * 62.0)


## 대장이 화로에 입김을 뿜고 있습니다. 리드를 부르고, 김이 지나는 줄 밖의 옆구리로 돌아가 벱니다.
func _choke(lord: ArmourChief, hero: Hero) -> Vector2:
	_chore = "입김 끊기"
	_call()
	var to := lord.position - hero.position
	if Rules.span(to) < (112.0 if hero.held == "sword" else 170.0):
		if _tap <= 0.0:
			_tap = 0.1 if _slip == 0.0 else 0.22
			hero.press("attack")
		return to.normalized() * 0.01
	var side := Rules.ground(lord.facing).normalized().orthogonal()
	if side.dot(Rules.ground(hero.position - lord.position)) < 0.0:
		side = -side
	return _safe_way(lord.position + Rules.screen(side) * 92.0)


## 대장과 싸울 때는 휘두르며 내딛는 자리까지 봅니다. 넓은 쓸기의 가장자리에서 제 발로 들어가지 않게 합니다.
func _coming(at: Vector2) -> bool:
	return super(at) or (world.hearth.warlord() != null and super(at + world.hero.facing * 34.0))


## 대장과 싸울 때는, 입김을 끊어야 할 때와 다음 입김이 멀었을 때만 리드를 부릅니다.
func _spends(_foe: Bandit) -> bool:
	var lord := world.hearth.warlord()
	return lord == null or lord.inhaling() or lord._blow_in > 9.0


## 불가에 다가온 갑옷이 없으면 깨진 창으로 가서, 창 너머에 선 활 갑옷을 벱니다. 갈 일이 없으면 INF.
func _to_window(fire: Hearth, hero: Hero, cold: float) -> Vector2:
	if cold > 0.45 or fire.armours().any(func(foe: Armour) -> bool: return foe.alive() and foe.post < 0 and Rules.span(foe.position - fire.at) < 420.0):
		return Vector2.INF
	_chore = "창가로 가기"
	for foe in fire.armours():
		if foe.post >= 0 and foe.can_be_hit():
			var to := foe.position - hero.position
			if Rules.span(to) < (112.0 if hero.held == "sword" else 170.0):
				if _tap <= 0.0 and not _coming(hero.position):
					_tap = 0.1 if _slip == 0.0 else 0.22
					hero.press("attack")
				_chore = "창 너머로 베기"
				return to.normalized() * 0.01
			return _safe_way(foe._within + Vector2(0, 14))
	return Vector2.INF


func _safe_way(at: Vector2) -> Vector2:
	var way := _round(_way(at))
	return Vector2.ZERO if _in_danger(world.hero.position + way * 20.0, 14.0) else way


## 대장의 큰 몸이 가는 길을 막고 있으면 옆으로 돌아갑니다. 그러지 않으면 불가로 돌아가려다 그 자리에서 얼어붙습니다.
func _round(way: Vector2) -> Vector2:
	var lord := world.hearth.warlord()
	if lord == null or way == Vector2.ZERO:
		return way
	var to := Rules.ground(lord.position - world.hero.position)
	var go := Rules.ground(way).normalized()
	if to.length() > lord.radius + 70.0 or go.dot(to.normalized()) < 0.45:
		return way
	var side := to.normalized().orthogonal()
	return Rules.screen(side if side.dot(go) >= 0.0 else -side).normalized()


## 다 읽는 봇은, 아직 겨누고 있는 갑옷이 구르는 사람을 따라 돌아 닿을 자리로는 구르지 않습니다. 대장의 도끼를 피하다가 창 앞에서 일어서지 않게 합니다.
func _clear_roll(want: Vector2) -> Vector2:
	if _slip == 0.0:
		for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.7, -1.7, 2.3, -2.3, PI]:
			var at := _rolled(want.rotated(turn))
			if not _in_danger(at, 4.0) and not _followed(at):
				return want.rotated(turn)
	return super(want)


func _followed(at: Vector2) -> bool:
	for foe in world.foes:
		if not foe is Armour or not _fate.get(foe, false) or not foe.warning() or foe.locked or (foe as Armour).left() > 0.7:
			continue
		var now: Dictionary = (foe as Armour)._now()
		var to := Rules.ground(at - foe.position)
		var turns: float = foe.rules.turn * 1.6 * maxf(0.0, (foe as Armour).left() - float(now.lock))
		if to.length() < float(now.get("far", now.get("reach", 0.0))) + world.hero.radius and absf(Rules.ground(foe.facing).angle_to(to)) < turns + 0.3:
			return true
	return false


func _taste(foe: Bandit) -> float:
	if foe is IceBanner:
		return -140.0
	if _how == "chase" or not foe is Armour or not world.hearth.on():
		return 0.0
	if foe is ArmourChief:      # 무릎을 꿇었으면 무엇보다 먼저 벱니다
		return -500.0 if foe.gap > 0.0 or foe.inhaling() else 60.0
	return -320.0 if foe.state == "warm" else Rules.span(foe.position - world.hearth.at) * 0.35


func _wants(foe: Bandit) -> bool:
	if foe is Armour and foe.post >= 0:
		return false
	if foe is ArmourChief and _how == "" and not (foe.soft() or foe.gap > 0.0):      # 밖에서 단단한 대장은 쫓아가지 않고 불가에서 기다립니다
		return Rules.span(foe.position - world.hero.position) < 130.0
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
		var before := _hits
		await _frames(1)
		if _slip == 0.0 and _hits > before:      # 다 읽는 봇이 맞았으면, 그 순간의 예고를 모두 적습니다
			print("  맞음 %.1f초 %s %s %s 추위 %.2f | %s" % [world.clock - from, world.hero.position.round(), world.hero.state, _chore, world.hearth.frost.much(world.hero),
				" ".join(world.hearth.armours().filter(func(foe: Armour) -> bool: return foe.warning() or foe.state in ["strike", "rest"]).map(func(foe: Armour) -> String: return "%s:%s:%s %.2f초 @%s→%s" % [foe.kind.trim_prefix("armour_"), foe.move, foe.state, foe.t, foe.position.round(), foe.facing.snapped(Vector2(0.01, 0.01))]))])
		_least = minf(_least, world.hearth.warmth)
		if _trace and world.clock - from >= next:
			next += _every if _every > 0.0 else 5.0
			print("  %5.1f초  온기 %.2f(둘레 %d)  모루 %d %s  %s" % [world.clock - from, world.hearth.warmth, world.hearth.reach(), world.hero.hp,
				" ".join(world.party.mates.map(func(m: Fellow) -> String: return "%s %d%s" % [NAMES[m.id], m.hp, "(" + m.mode + ")" if m.mode != "" else ""])),
				" ".join(world.hearth.armours().map(func(foe: Armour) -> String: return "%s:%s:%d@%d(%d,%d)" % [foe.kind.trim_prefix("armour_"), foe.state, foe.hp, Rules.span(foe.position - world.hearth.at), foe.position.x, foe.position.y]))])
			print("         봇 %s %s %s 추위 %.2f" % [_chore, world.hero.position.round(), world.hero.state, world.hearth.frost.much(world.hero)])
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
		_spent.clear()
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
		print("  봇이 쓴 시간(100초에) %s" % " ".join(_spent.keys().map(func(id: String) -> String: return "%s %.0f" % [id, _spent[id] / played * 100.0])))
		if sums.planted + sums.breath > 0.0:
			print("  대장 한 판 평균: 입김에 식음 %.2f 가시에 식음 %.2f 입김을 끊음 %.1f 깃발 %.1f(부러뜨림 %.1f)" % [sums.breath, sums.spike, sums.choked, sums.planted, sums.broke])
		if sums.nipped + sums.seized > 0.0:
			print("  추위 한 판 평균: 서리에 맞음 %.1f 꽁꽁 얼어붙음 %.1f" % [sums.nipped, sums.seized])
		print("  준 피해 %s(모루 1초에 %.0f)  주저앉음 %s  일으킴 %s  모루가 맞은 것 %s" % [_shares(tables.dealt), float(tables.dealt.get("hero", 0.0)) / played, _counts(tables.downs), _counts(tables.raised), tables.struck])
		if _slip == 0.0 and not _alone and _how == "":
			_check("다 읽고 피하는 봇은 한 대도 맞지 않는다", hits.max() == 0)
			_check("다 읽고 피하는 봇이 불도 지켜 낸다", out + fell < _tries)


## 맞아서 틈 밖으로 날아간 갑옷이 돌아오지 못하면, 마지막 하나가 남은 채 불이 꺼질 때까지 싸움이 끝나지 않습니다.
func _part_stray() -> void:
	await _face("sword")
	_only([])
	var fire := world.hearth
	fire._due = [[1000.0, "armour_shield", 0]]      # 올 것이 남아 있어야 이긴 것으로 넘어가지 않습니다
	for foe in world.foes.duplicate():
		world.remove(foe)
	var spots: Array[Vector2] = []
	for box: Array in _boxes:
		for y in range(box[1], box[3] + 1, box[4]):
			for x in range(box[0], box[2] + 1, box[4]):
				if world.settle(Vector2(x, y)).distance_to(Vector2(x, y)) < 6.0:
					spots.append(Vector2(x, y))
	var stuck: Array[String] = []
	var count := spots.size()
	var late := 0.0
	while not spots.is_empty():
		var out := {}      # 아직 불가에 닿지 못한 갑옷 → 세운 자리
		for i in mini(12, spots.size()):
			var spot: Vector2 = spots.pop_at(i * 41 % spots.size())      # 서로 밀지 않게 떨어진 자리부터 고릅니다
			var foe := world.join("armour_spear" if i % 2 == 1 else "armour_shield", spot) as Armour
			foe.awake = true
			foe.bout = world.fight
			foe.number = world.foes.size()
			out[foe] = spot
		var from := world.clock
		while not out.is_empty() and world.clock - from < 40.0:
			fire.warmth = 1.0
			fire._t = 0.0
			world.hero.hp = Rules.HERO.hp
			world.hero.position = Vector2(4300, 2600)
			await _frames(1)
			for foe: Armour in out.keys():
				if Rules.span(foe.position - fire.at) < fire.reach():
					late = maxf(late, world.clock - from)
					out.erase(foe)
					world.remove(foe)
		for foe: Armour in out:
			stuck.append("%s→%s" % [out[foe], foe.position.round()])
			world.remove(foe)
		await _frames(2)
	print("  세워 본 자리 %d, 가장 늦게 온 것 %.1f초, 오지 못한 것 %d %s" % [count, late, stuck.size(), " ".join(stuck)])
	_check("벽 바깥으로 밀려난 갑옷이 모두 스스로 돌아온다", stuck.is_empty() and count > 0)


## 싸우지 않고 _go 의 자리들을 차례로 걷습니다. 다치지 않습니다.
func _wander(_dt: float) -> Vector2:
	var hero := world.hero
	hero.hp = Rules.HERO.hp
	if _go.size() > 1 and hero.position.distance_to(_go[0]) < 24.0:
		_go.pop_front()
	return _safe_way(_go[0]) if hero.position.distance_to(_go[0]) > 20.0 else Vector2.ZERO


## 봇이 싸우는 것을 찍습니다.
func _roll() -> void:
	await _face(_arms[0])
	_mind = _fight if _go.is_empty() else _wander
	var next := 0.0
	var shot := 0
	var spent := 0.0
	var won := -1.0      # 이긴 뒤로 지난 시간
	while won < _on and (won >= 0.0 or spent < _sec):
		if world.fight != _bout:
			if won < 0.0:
				_mind = Callable()
				won = 0.0
			for beat: float in [0.0, 0.1]:      # 1.4초마다 Q 를 눌렀다 떼어, 이어지는 장면의 말을 넘깁니다
				if fposmod(won - beat, 1.4) < get_process_delta_time():
					var event := InputEventKey.new()
					event.keycode = KEY_Q
					event.physical_keycode = KEY_Q
					event.pressed = beat == 0.0
					Input.parse_input_event(event)
			won += get_process_delta_time()
		spent += get_process_delta_time()
		if spent >= next:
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
