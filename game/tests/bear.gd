extends "res://tests/allies.gd"
## 다섯째 날의 시험: 토비의 짐을 부르기(world/party.gd 의 brace)와, 곰과의 싸움(actors/bear.gd, world/romp.gd).
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=den --party=reed,priest --spot=1300,1150 --bear [--shots=폴더]
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=blizzard_pass --romp --bear [--shots=폴더]
## 1. brace: 부르면 어디에서든 달려와 바람이 오는 쪽을 등지고 버티고, 모루는 그 짐의 바로 뒤에 있으며, 리드도 그 뒤로 모인다. 버티는 동안은 밀리지 않는다. 주저앉았거나 막 불렀으면 부르지 못한다
## 여기부터는 --romp 를 더한 곰의 싸움터에서만 봅니다.
## 2. ram: 바위와 나무를 등지고 부르면, 곰이 좇아 보다가(아직 예고가 없음) 달려들어 들이받고 머리를 흔든다. 토비는 몸을 던져 다치지 않는다. 바위는 두 번에 무너지고 나무는 한 번에 쓰러지며, 다시 하면 도로 선다
## 3. sleep: 졸음이 다 차면 쓰러지지 않고 선 채로 남고, 더 맞지 않는다. 장면이 감추면 길도 막지 않는다
## 4. wait: 앞의 장면을 기다리는 동안에는 보이지도 막지도 않고, 끝나면 장면이 놓아 준 자리에서 이어진다
## 5. again: 쓰러지면 정해진 자리에서 처음부터 다시 하고, 리드와 토비도 다시 함께 싸운다
## 6. yawn: 졸음이 셋에 하나 차면 하품한다. 들이쉬는 동안 끌려가고, 트인 데 서 있으면 한 번 맞고 날려 간다. 바위의 뒤, 토비의 짐 뒤, 곰의 옆구리 너머에서는 맞지 않는다. 곰에 붙어 있다가 불러도 짐의 뒤로 들어가고, 그늘의 끝에 걸쳐도 새어 나가지 않는다. 다 내쉬면 작은 틈이 난다
##    wedge: 바위와 곰의 사이에 끼인 채 하품을 맞아도, 토비를 부르면 걸어서 짐의 뒤로 들어간다(마흔여덟 곳. --gaps 는 삼백예순 곳 모두, --why 는 맞은 자리를 적음)
## 7. twice: 졸음이 셋에 하나 찬 뒤로는, 달려들다 헛디디면 미끄러지며 돌아앉아 모루에게 한 번 더 온다. 그 사이에 토비를 부르면 꿀단지를 보고, 바위를 사이에 두면 제 발로 들이받는다. 세 번은 오지 않는다
## 8. fit: 졸음이 셋에 둘 차면 잠투정한다. 걷어차인 눈덩이는 보인 자리에 보인 때에 떨어지고, 구르는 곰은 처음에 보인 길을 그대로 굴러 보인 자리에 멈춘다. 그 뒤에는 늘 꾸벅 존다. 주인공이 두 번 토닥일 때까지는 모르고(동료의 것은 세지 않음), 세 번째에 깬다
## 9. warm: 바닥에 남은 불을 보면 그 앞에 앉아 앞발을 쬔다. 그동안은 틈이고, 꿀단지가 먼저이며, 금방 또 쬐지는 않는다. 바위 너머의 불과 곧 꺼질 불은 거들떠보지 않는다
## 10. duel: 봇이 곰을 재운다. --slip=0 이면 한 대도 맞지 않는다. --tries=10 --arm=sword(great) --alone(토비를 한 번도 부르지 않는 사람) --cold(불을 한 번도 쓰지 않는 사람)
##   --part=brace    그것만 봅니다.
##   --part=gust --shots=폴더    하품 한 번을 여러 방향과 자리에서 촘촘히 찍습니다(--every=0.3).
##   --part=card --shots=폴더    처음 하품할 때의 안내와, 다 내쉰 뒤의 말을 찍습니다.
##   --part=drill --tries=40 [--alone] [--rocks] [--trace=번호]    셋을 아무 데나 세워 놓고 하품을 거듭 시켜, 누가 몇 번 맞는지 셉니다. --rocks 는 모루를 바위의 뒤에 세워, 셋이 바위 하나를 나눠 쓰게 합니다.
##   --part=fuss --fit=flail --shots=폴더    잠투정 한 번(--fit=roll 은 구르기, --fit=warm 은 불 쬐기)과 그 뒤의 꾸벅을 처음부터 끝까지 촘촘히 찍습니다(--every=0.15).
##   --part=film --shots=폴더    장난마다 여덟 방향(위에서부터 S SE E NE N NW W SW)을 그림 한 장에 차례대로 늘어놓습니다. 시트를 바꾼 뒤 그림의 방향이 바닥의 예고와 맞는지 봅니다(--fit=charge,swipe 는 그것만, --every=0.1).
##   --part=open --shots=폴더    처음 해 보는 사람이 보는 화면을 찍습니다(안내를 켜 둔 채 서 있다가, 안내가 나오면 바위 앞으로 걸어가 E 를 누름).
##   --set=hp:3200,hide:0.35    파일을 고치지 않고 BEAR 의 값을 바꿔 잽니다. --why 는 모루가 맞은 순간마다 까닭을 한 줄 적습니다.

var _rocks := false      # drill 에서 모루를 바위의 뒤에 세웁니다
var _every_gap := false  # wedge 에서 바위 다섯과 틈 셋을 모두 봅니다
var _trace := -1         # drill 의 그 번만, 리드의 움직임을 0.2초마다 적습니다
var _why := false        # 맞은 순간마다 까닭을 적습니다
var _cold := false       # duel 의 봇이 W 를 누르지 않습니다
var _past := []          # 모루가 조금 전까지 하던 것(곰에게서의 거리)
var _noted := 0.0
var _from := 0.0         # 이 판이 시작된 때
var _set := {}           # 바꿔서 재는 값(rules.gd 의 BEAR)
var _bag := {}           # 졸음이 어디에서 왔는지: run 달린 것, bump 들이받은 것, hero 와 mate 두드린 것
var _was := 0.0
var _rams := 0
var _where := {}         # 들이받은 것의 번호(romp.blocks) → 횟수. 모든 판을 더합니다
var _yawned := 0         # 이번 판에 본 하품
var _blown := 0          # 하품에 맞은 횟수. 모든 판을 더합니다
var _stall := 0.0        # 봇이 토비에게 가지 못하고 막힌 시간
var _leave := 0.0        # 이때까지는 일으키러 가지 않습니다
var _fit := ""           # 찍을 잠투정(--fit=roll)
var _nap_t := -1.0       # 조는 곰의 시계. 줄어들면 새로 조는 것입니다
var _greedy := false     # 이번에는 욕심을 내어 세 번 넘게 두드리는지
var _read := {}          # 눈덩이의 번호 → 읽었는지
var _naps := 0           # 본 졸기. 모든 판을 더합니다
var _patted := 0         # 그동안 토닥인 횟수
var _wakes := 0          # 깨운 횟수
var _pats_was := 0
var _basks := 0          # 불을 쬔 횟수. 모든 판을 더합니다
var _sitting := false
var _hurt := {}          # 맞은 순간에 곰이 하던 장난 → 횟수. 모든 판을 더합니다
var _last_at := Vector2.ZERO


func _ready() -> void:
	_parts.assign(["ram", "sleep", "wait", "again", "yawn", "wedge", "wall", "twice", "fit", "warm", "duel"] if Romp.asked() else ["brace"])
	_read_args()
	for arg in OS.get_cmdline_user_args():
		if arg == "--alone":
			_alone = true
		elif arg == "--cold":
			_cold = true
		elif arg == "--rocks":
			_rocks = true
		elif arg == "--gaps":
			_every_gap = true
		elif arg == "--why":
			_why = true
		elif arg.begins_with("--fit="):
			_fit = arg.trim_prefix("--fit=")
		elif arg.begins_with("--trace="):
			_trace = int(arg.trim_prefix("--trace="))
		elif arg.begins_with("--set="):
			for pair in arg.trim_prefix("--set=").split(","):
				_set[pair.get_slice(":", 0)] = float(pair.get_slice(":", 1))
	if Romp.asked():
		for card: String in Coach.CARDS:
			world.coach.done[card] = true
		world.romp._padded = true      # 하품에 맞은 뒤 안내가 한 번 더 나와 시간이 느려지지 않게 합니다
		await _frames(3)
	else:
		await _open("hornet")
	for part in _parts:
		await call("_part_" + part)
	print("BEAR %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


func think(dt: float) -> Vector2:
	var it := _bear()
	if it != null:
		var less := _was - it.hp
		if less > 0.0:
			var from := "run" if it.state == "strike" and it.move in ["charge", "roll"] else ("bump" if it.state == "reel" and it.t < 0.05 else "pat")
			_bag[from] = float(_bag.get(from, 0.0)) + less
			if from == "pat" and (it.move in ["yawn", "flail", "nod"] or it.state == "warm"):
				_bag[it.move] = float(_bag.get(it.move, 0.0)) + less
			if from == "bump":
				_rams += 1
				var near := 0
				for i in world.romp.blocks.size():
					if Rules.span((world.romp.blocks[i].at as Vector2) - it.position) < Rules.span((world.romp.blocks[near].at as Vector2) - it.position):
						near = i
				_where[near] = int(_where.get(near, 0)) + 1
		_yawned = maxi(_yawned, it._yawns)
		_was = it.hp
		if it._pats > _pats_was:
			_patted += it._pats - _pats_was
			_wakes += 1 if it._pats > int(it.rules.deaf) else 0
		_pats_was = it._pats
		var sits := it.state == "warm" and it._basked >= 0.0
		_basks += 1 if sits and not _sitting else 0
		_sitting = sits
	var before := _hits
	var out: Vector2 = super(dt)
	if _hits > before and it != null:
		_hurt[it.move] = int(_hurt.get(it.move, 0)) + _hits - before
		if it.move == "yawn":
			_blown += 1
	if _why and it != null:
		if _hits > before:
			print("  맞음 %.2f초: 곰 %s %s %.2f초(고리 %d, 신남 %.1f)  모루 %s" % [world.clock, it.state, it.move, it.t, it._ring, it.merry, " ← ".join(_past)])
			_past.clear()
		if world.clock - _noted > 0.099:      # 0.1초마다 적어 둔 것 여덟 개를 함께 보입니다
			_noted = world.clock
			_past.push_front("%s%s %.2f(%d)%s" % [world.hero.state, world.hero.stage if world.hero.state == "attack" else "", world.hero.t, Rules.span(world.hero.position - it.position), " 토비 %s %s 모루 %s 곰 %s" % [_mate("priest").mode, Vector2i(_mate("priest").position), Vector2i(world.hero.position), Vector2i(it.position)] if it.yawning() else ""])
			_past.resize(mini(_past.size(), 10))
		if _long(130.0) and int(world.clock * 2.0) != int((world.clock - dt) * 2.0):      # 너무 오래 끄는 판은 무엇을 하고 있는지 적습니다
			print("  오래 끎 %.1f초: 곰 %s %s %.2f초 %s 남은 기운 %.1f  모루 %s %s  토비 %s %s  리드 %s %s  부름 %s %.1f" % [world.clock - _from, it.state, it.move, it.t, it.position, it.hp, world.hero.state, world.hero.position, _mate("priest").mode, _mate("priest").position, _mate("reed").mode, _mate("reed").position, world.romp.calling(), world.romp.wait])
	return out


func _long(sec: float) -> bool:
	return _mind.is_valid() and world.clock - _from > sec


func _bear() -> Bear:
	for foe in world.foes:
		if foe is Bear:
			return foe
	return null


# --- 1. 토비의 짐을 부르기 ---

## 싸우지 않고 셋이 서 있게 합니다.
func _idle_here() -> void:
	await _set_up("hornet", "sword", [Vector2(900, 0)])
	world._data.fights[0].wake_near = 10.0
	world.begin(0)
	await _frames(40)


func _part_brace() -> void:
	var hero := world.hero
	var toby := _mate("priest") as FellowPriest
	var party := world.party
	for way: Vector2 in [Vector2.UP, Vector2(1, -1), Vector2.RIGHT, Vector2(1, 1), Vector2.DOWN, Vector2(-1, 1), Vector2.LEFT, Vector2(-1, -1)]:
		await _idle_here()
		var against := Rules.screen(way.normalized())
		_check("버티지 않을 때는 자리가 없다", party.braced() == Vector2.INF)
		var from := world.clock
		var good := party.brace(against)
		_check("부르면 온다", good and toby.mode == "rush" and not party.brace(against))
		await _until(func() -> bool: return party.braced() != Vector2.INF, 3.0)
		var took := world.clock - from
		await _frames(30)
		var off := Rules.ground(toby.position - hero.position)
		var back := -Rules.ground(toby.facing).normalized()      # 짐이 향한 쪽
		_check("%s: %.1f초 만에 와서, 모루의 그쪽 %d 에 서고, 짐이 그쪽을 본다 (%.2f, %.2f)" % [way, took, off.length(), off.normalized().dot(way.normalized()), back.dot(way.normalized())],
				took < 2.3 and absf(off.length() - float(Rules.BRACE.ahead)) < 24.0 and off.normalized().dot(way.normalized()) > 0.9 and back.dot(way.normalized()) > 0.99)
		await _frames(40)
		var reed := Rules.ground(_mate("reed").position - toby.position)
		_check("리드도 짐의 뒤로 모인다 (뒤로 %d, 옆으로 %d)" % [-reed.dot(way.normalized()), absf(reed.cross(way.normalized()))], -reed.dot(way.normalized()) > 60.0 and absf(reed.cross(way.normalized())) < 70.0)
		await _shoot("brace_%d_%d" % [int(way.x), int(way.y)])
		var at := toby.position
		await _until(func() -> bool: return party.braced() == Vector2.INF, 6.0)
		_check("버티는 동안 제자리에 있고, %.1f초 뒤에 푼다" % (world.clock - from - took), toby.position.distance_to(at) < 1.0 and absf(world.clock - from - took - float(Rules.BRACE.time)) < 0.2)
		_check("다시 부르려면 기다린다 %.2f" % party.pack_full(), not party.brace(against) and party.pack_full() < 1.0)
		await _until(func() -> bool: return party.pack_full() >= 1.0, 6.0)
		_check("%.1f초 뒤에 다시 부를 수 있다" % (world.clock - from), absf(world.clock - from - float(Rules.BRACE.again)) < 0.2)
	# 모루가 달리는 동안 부르면 따라와 섭니다
	await _idle_here()
	_move = Vector2.LEFT
	party.brace(Vector2.UP)
	await _until(func() -> bool: return party.braced() != Vector2.INF, 3.0)
	_move = Vector2.ZERO
	var gap := Rules.span(toby.position - hero.position)
	_check("달리는 모루에게도 따라가 선다 %d" % gap, gap < 90.0)
	# 주저앉아 있으면 부르지 못합니다
	await _idle_here()
	toby.safe = 0.0
	toby.take(9999.0, Vector2.LEFT, 0.0)
	_check("주저앉은 토비는 오지 못한다", not party.brace(Vector2.UP) and party.braced() == Vector2.INF and party.pack_full() >= 1.0)
	# 버티다 맞으면 풀립니다
	await _idle_here()
	party.brace(Vector2.UP)
	await _until(func() -> bool: return party.braced() != Vector2.INF, 3.0)
	toby.safe = 0.0
	toby.take(5.0, Vector2.LEFT, 0.0)
	_check("버티다 맞으면 풀린다 (%s)" % toby.mode, party.braced() == Vector2.INF)


# --- 곰과의 싸움 ---

## 싸움을 처음부터 다시 시작합니다.
func _face_bear(arm := "sword") -> Bear:
	_mind = Callable()
	_move = Vector2.ZERO
	world.hero.bag = Bag.new()
	world.begin(0)
	for id: String in ["sword", "great"]:
		world.hero.own(id)
	world.hero.wield(arm)
	world.hero.cool()
	world.hero.heat = world._first_heat(0) if world.hero.has_fire() else 0.0      # 맵에 적힌 열로 시작합니다(적지 않았으면 HEAT 의 start)
	world.party.gather()
	world.romp.line_up()
	_last_hp = world.hero.hp
	_hits = 0
	_fate.clear()
	_bag.clear()
	_rams = 0
	_leave = 0.0
	await _frames(2)
	var it := _bear()
	if not _set.is_empty():
		it.rules = it.rules.duplicate()
		it.rules.merge(_set, true)
		it.hp = it.rules.hp
	_was = it.hp
	return it


func _call() -> void:
	if not Romp.asked():
		super()


## 바위를 등지고 토비를 부르고, 줄이 굳을 때까지 버티다가 비키고, 어지러운 곰을 두드립니다. 그 밖의 때에는 다른 싸움의 봇과 같습니다.
func _fight(dt: float) -> Vector2:
	if not Romp.asked():
		return super(dt)
	var hero := world.hero
	var it := world.romp.bear()
	if it == null or not world.fighting or not hero.alive():
		return Vector2.ZERO
	_heed()
	if it.yawning() and _fate.get(it, true):
		return _hide_from(it)
	if it.state == "nod":
		return _soothe(it)
	if it.ringing() and _fate.get(it, true):      # 눈의 고리는 달아나지 않고, 닿는 순간에 안쪽으로 굴러 지나갑니다
		var off := Rules.span(hero.position - it.ring_from())
		if off > it._ring and it._ring < float(Rules.BEAR_MOVES.slam.wave) - 4.0:
			if (off - 14.0 - it._ring) / it._spread_pace() < 0.05 and _tap <= 0.0 and off < float(Rules.BEAR_MOVES.slam.wave) + 20.0:
				_tap = 0.3
				hero.press("roll")
				return (it.ring_from() - hero.position).normalized()
			return Vector2.ZERO if off < float(Rules.BEAR_MOVES.slam.wave) + 20.0 else (hero.position - it.ring_from()).normalized()
	if it.move == "slam" and it.state == "warn" and _fate.get(it, true):      # 늦게 바깥으로 구르면 구르기가 끝날 때 고리가 따라와 닿습니다. 걸어서 벗어나거나, 늦었으면 치는 순간에 제자리에서 구릅니다
		var off := Rules.span(hero.position - it.position)
		var need := float(Rules.BEAR_MOVES.slam.reach) + 26.0 - off
		if need <= 0.0 and off < float(Rules.BEAR_MOVES.slam.wave) + 20.0 and it.left() < 0.8:      # 벗어났어도 곧 고리가 옵니다. 휘두르지 않고 기다립니다
			return Vector2.ZERO
		if need > 0.0:
			if need < it.left() * 270.0 and hero.state != "attack":
				return (hero.position - it.position).normalized()
			if it.left() < 0.06 and _tap <= 0.0:
				_tap = 0.3
				hero.press("roll")
			return (it.position - hero.position).normalized() * 0.01
	var romp := world.romp
	if romp.calling() or (it.lured and it.state == "warn" and not it.locked):
		if not it.lured and _in_danger(hero.position, 0.0):      # 부르는 사이에 고리가 옵니다
			return _flee()
		var at := _line_up_at(it)
		return _way(at) if at != Vector2.INF and hero.position.distance_to(at) > 24.0 and not it.lured else Vector2.ZERO
	if not _alone and romp.ready() and romp.toby().standing() and not _in_danger(hero.position, 4.0):
		var at := _line_up_at(it)
		if at != Vector2.INF:
			if hero.position.distance_to(at) < 40.0:
				romp.press()
				return Vector2.ZERO
			var way := _way(at)
			return Vector2.ZERO if _in_danger(hero.position + way * 20.0, 14.0) else way
	if _in_danger(hero.position, 0.0):
		return _flee()
	if it.move == "roll" and it.fussing():      # 멈출 자리 곁에 미리 가서 기다립니다
		var at := it.stop_at()
		var way := _way(at) if Rules.span(hero.position - at) > it.radius + 60.0 else Vector2.ZERO
		return Vector2.ZERO if _in_danger(hero.position + way * 20.0, 14.0) else way
	var toby := _mate("priest")
	if toby.mode == "down" and it.state != "reel" and world.clock > _leave:      # 주저앉은 토비부터 일으킵니다
		if Rules.span(toby.position - hero.position) < 50.0:
			return Vector2.ZERO
		var way := _way(toby.position)
		_stall = _stall + dt if hero.position.distance_to(_last_at) < 0.5 else 0.0
		_last_at = hero.position
		if _stall > 1.0:      # 곰이 길을 막고 있으면 잠시 곰을 두드립니다
			_stall = 0.0
			_leave = world.clock + 5.0
		return Vector2.ZERO if _in_danger(hero.position + way * 20.0, 14.0) else way
	var to := it.position - hero.position
	var reach := (104.0 if hero.held == "sword" else 170.0) + it.radius - 14.0
	if not _cold and hero.can_release() and Rules.span(to) < Rules.HEAT.reach + it.radius:
		hero.press("skill_1")
	if Rules.span(to) < reach:
		if _tap <= 0.0 and not _coming(hero.position):
			_tap = 0.1 if _slip == 0.0 else 0.22
			hero.press("attack")
		return to.normalized() * 0.01
	var way := _way(it.position)
	return Vector2.ZERO if _in_danger(hero.position + way * 20.0, 14.0) else way


## 꾸벅 조는 곰을 두 번만 토닥이고, 깰 것에 대비해 물러납니다. 서툰 봇은 이따금 욕심을 내어 더 두드립니다.
func _soothe(it: Bear) -> Vector2:
	var hero := world.hero
	if it.t < _nap_t or _nap_t < 0.0:
		_greedy = randf() < _slip
		_naps += 1
	_nap_t = it.t
	var far := Rules.span(hero.position - it.position)
	var swing := 1 if (hero.state == "attack" and not hero._struck) or hero._want == "attack" else 0      # 이미 휘두르기 시작한 것
	if not _greedy and it._pats + swing >= int(it.rules.deaf):
		return (hero.position - it.position).normalized() if swing == 0 and far < float(Rules.BEAR_MOVES.slam.reach) + 40.0 else Vector2.ZERO
	if far < (104.0 if hero.held == "sword" else 170.0) + it.radius - 14.0:
		if _tap <= 0.0 and swing == 0:
			_tap = 0.1
			hero.press("attack")
		return (it.position - hero.position).normalized() * 0.01
	return _way(it.position)


## 걷어차인 눈덩이는 하나마다 따로 읽습니다.
func _soon(at: Vector2, more := 0.0) -> float:
	var it := world.romp.bear() if Romp.asked() else null
	if it == null or not it._thrashes():
		return super(at, more)
	var out := INF
	for lump in it._lumps:
		var id := lump.get_instance_id()
		if not _read.has(id):
			_read[id] = randf() >= _slip
		if _read[id] and Rules.span(at - lump.to) < float(Rules.BEAR_MOVES.flail.lump.reach) + world.hero.radius + more:
			out = minf(out, lump.left())
	return out


## 하품을 피합니다: 토비가 막아 줄 수 있으면 부르고 그 뒤에 서고, 아니면 바위의 뒤나 곰의 옆구리 너머로 갑니다.
func _hide_from(it: Bear) -> Vector2:
	var hero := world.hero
	var romp := world.romp
	var toby := romp.toby()
	if not _alone and romp.ready() and it.t > 0.25 and world.gale.shelter(hero.position) < 0.6:
		romp.press()
		return Vector2.ZERO
	if toby != null and toby.mode == "rush":
		return Vector2.ZERO
	if not it.sweeps(hero.position, 20.0) and (it.locked or it.state == "strike"):
		return Vector2.ZERO
	var at: Vector2 = romp.haven(hero)[0]
	if at == Vector2.INF:
		return Vector2.ZERO
	var far := hero.position.distance_to(at)
	if far > 90.0 and (toby == null or not toby.bracing()) and (it.locked or far > 200.0) and it.reaches(hero.position, 0.0) and _tap <= 0.0:      # 들숨을 거슬러 가는 길은 구르면 빠릅니다
		_tap = 0.3
		hero.press("roll")
	if far <= 10.0:
		return Vector2.ZERO
	return (at - hero.position).normalized() if far < 130.0 else _way(at)      # 바로 곁이면 곧장 갑니다. 바위와 곰의 사이에 끼면, 길 찾기가 곰의 몸 쪽으로 둘러 가라고 해서 제자리에 섭니다


## 곰과 들이받을 것 사이에서, 그것을 바짝 등진 자리. 곰이 달려올 거리가 있고 가까운 것을 고릅니다.
func _line_up_at(it: Bear) -> Vector2:
	var best := Vector2.INF
	var least := INF
	for block in world.romp.blocks:
		if not world.romp.stands(block):
			continue
		var to := Rules.ground(block.at - it.position)
		var far := to.length()
		if far < 420.0 or far > 1150.0:
			continue
		var way := Rules.screen(to.normalized())
		var at: Vector2 = block.at - way * (float(block.radius) + 130.0)
		if world.settle(at).distance_to(at) > 6.0:
			continue
		if not world.romp.between(it.position, at, 30.0).is_empty():
			continue
		var cost := Rules.span(at - world.hero.position)
		if cost < least:
			least = cost
			best = at
	return best


## E 를 진짜 키로 누릅니다. 봇이 조종하는 동안에는 게임이 키를 읽지 않아, 그 두 장만 손을 뗍니다.
func _press_e() -> void:
	await _press("skill_2")


func _press(key: String) -> void:
	var bot := world._bot
	world._bot = null
	Input.action_press(key)
	await _frames(2)
	Input.action_release(key)
	world._bot = bot


func _part_open() -> void:
	world.coach.done.erase("lure")
	world.restart()
	world.party.gather()
	world.romp.line_up()
	var it := _bear()
	var hero := world.hero
	for i in 11:
		await _frames(60)
		print("%2d초  곰 %s %s  안내 %s  주인공 %d" % [i + 1, it.state, it.move, world.coach.now, hero.hp])
		await _shoot("open_%02d" % (i + 1))
	_mind = func(_dt: float) -> Vector2:
		var at := _line_up_at(it)
		return Vector2.ZERO if at == Vector2.INF or hero.position.distance_to(at) < 24.0 else _way(at)
	await _until(func() -> bool: return _mind.call(0.0) == Vector2.ZERO and world.romp.ready(), 12.0)
	await _press_e()
	for i in 12:
		await _frames(18)
		await _shoot("open_call_%02d" % i)
		if it.locked and it.lured:
			_mind = Callable()
			_move = Vector2.DOWN if absf(it.facing.x) > 0.7 else Vector2.RIGHT


# --- 2. 들이받기 ---

## 곰을 block 에서 off 만큼 떨어진 데에 세우고, 그 사이에서 등지고 선 주인공이 토비를 부르게 합니다. 줄이 굳으면 옆으로 비킵니다.
func _drive_at(block: Dictionary, off: Vector2, tag: String) -> Bear:
	var it := await _face_bear()
	var hero := world.hero
	var toby := _mate("priest")
	it.position = world.settle(block.at + off)
	it._shown = 3
	it._pause = 99.0
	var way: Vector2 = (block.at - it.position).normalized()
	hero.position = world.settle(block.at - way * (float(block.radius) + 150.0))
	toby.position = world.settle(hero.position + Vector2(-way.y, way.x) * 260.0)
	await _frames(20)
	await _press_e()
	await _frames(18)
	_check("%s: 부르면 토비가 달려오고 곰은 바라보기만 한다 (%s, %s)" % [tag, toby.mode, it.state], toby.mode == "lure" and it.state == "heed" and it.marks().is_empty() and not world.romp.ready())
	await _shoot(tag + "_call")
	await _until(func() -> bool: return it.locked, 6.0)
	_check("%s: 줄이 굳는 순간 토비가 몸을 던진다 (%s)" % [tag, toby.mode], it.lured and it.locked and toby.mode == "dive")
	_move = Rules.screen(Vector2(way.y, -way.x))      # 줄의 너비의 절반(115)과 몸의 크기만큼은 걸어야 벗어납니다
	await _frames(24)
	await _shoot(tag + "_rush")
	await _frames(14)
	_move = Vector2.ZERO
	await _until(func() -> bool: return it.state in ["reel", "rest"], 4.0)
	await _frames(3)
	return it


func _part_ram() -> void:
	var romp := world.romp
	for row: Array in [[2, Vector2(640, -60)], [3, Vector2(60, -620)], [5, Vector2(-620, -40)], [6, Vector2(-520, -240)]]:
		var block: Dictionary = romp.blocks[row[0]]
		var kind: String = block.looks[0].kind
		var wide: float = block.radius
		var it := await _drive_at(block, row[1], kind)
		var near := Rules.span(it.position - block.at)
		_check("%s: 들이받고 머리를 흔든다 (%s, 틈 %.1f초, 거리 %d, 주인공 %d, 토비 %d)" % [kind, it.state, it.gap, near, world.hero.hp, _mate("priest").hp],
				it.state == "reel" and it.gap > 2.2 and near < 260.0 and _hits == 0 and _mate("priest").hp == _mate("priest").rules.hp)
		await _shoot(kind + "_ram")
		var was := it.hp
		it.take(10.0, Vector2.RIGHT, 0.0, false)
		_check("%s: 그동안은 두드린 만큼 다 들어간다 %.1f" % [kind, was - it.hp], is_equal_approx(was - it.hp, 10.0 + float(it.rules.pat)))
		romp.wait = 0.0
		romp.press()
		await _frames(4)
		_check("%s: 머리를 흔드는 동안에는 부르지 않는다" % kind, not romp.calling())
		await _frames(40)
		if block.tree:
			_check("%s: 한 번에 쓰러진다 (%d, 막는 반지름 %d → %d)" % [kind, block.now, wide, block.radius], block.now == 1 and not romp.stands(block) and block.radius < 45.0)
		else:
			_check("%s: 금이 간다 (%d)" % [kind, block.now], block.now == 1 and romp.stands(block))
		await _until(func() -> bool: return it.state == "idle", 4.0)
		was = it.hp
		it.take(10.0, Vector2.RIGHT, 0.0, false)
		_check("%s: 여느 때는 덜 들어간다 %.1f" % [kind, was - it.hp], is_equal_approx(was - it.hp, 10.0 * float(it.rules.hide) + float(it.rules.pat)))
		if block.tree:
			continue
		it.position = world.settle(block.at + row[1])      # 한 번 더 들이받으면 무너집니다
		it._pause = 0.0
		it.only = "charge"
		_mate("priest").position = world.settle(block.at - row[1] * 0.5)
		romp.ran(true, block)
		await _frames(30)
		_check("%s: 두 번이면 무너져 지나다닐 수 있다 (%d, %d)" % [kind, block.now, block.radius], block.now == 2 and block.radius == 0.0 and not romp.stands(block))
		await _shoot(kind + "_gone")
	# 줄 안에 가만히 서 있으면 어디에서든 한 번 맞습니다. 몸에 밀려 앞으로 끌려가기만 하지 않습니다
	var missed := []
	for off: float in [0.0, 50.0, 100.0]:
		for far: float in [190.0, 300.0, 450.0]:
			var it := await _face_bear()
			it._shown = 3
			it.only = "charge"
			it._pause = 0.1
			it.position = Vector2(1700, 2900)
			it.facing = Vector2.RIGHT
			world.hero.position = Vector2(2100, 2900)
			_mate("priest").position = Vector2(2150, 2905)
			_mate("reed").position = Vector2(1500, 3300)
			await _until(func() -> bool: return it.state == "warn" and it.locked, 4.0)
			var along := Rules.ground(it.facing).normalized()
			world.hero.position = it.position + Rules.screen(along * far + along.orthogonal() * off)
			_mate("priest").position = Vector2(1700, 3250)
			await _until(func() -> bool: return it.state not in ["warn", "strike"], 3.0)
			if _hits != 1 or world.hero.hp != 100 - int(Rules.BEAR_MOVES.charge.damage):
				missed.append([off, far, _hits])
	_check("달려드는 줄 안에 서 있으면 어디에서든 한 번 맞는다 %s" % [missed], missed.is_empty())
	await _face_bear()
	_check("다시 하면 모두 도로 선다", romp.blocks.all(func(one: Dictionary) -> bool: return one.now == 0 and one.looks[0].visible and not one.looks[1].visible))


# --- 3. 잠들기 ---

func _part_sleep() -> void:
	var it := await _face_bear()
	it.position = Vector2(1950, 2900)
	world.hero.position = it.position + Vector2(0, 200)
	it.hp = 4.0
	it._tire(50.0)
	_check("달리다가 지친 것만으로는 잠들지 않는다 %.1f" % it.hp, it.alive())
	it.take(50.0, Vector2.UP, 0.0, true)
	await _frames(30)
	_check("졸음이 다 차면 선 채로 남는다 (%s, 싸움 %d)" % [it.state, world.fight], it.state == "dead" and world.foes.has(it) and it.visible and world.fight == 1 and not world.fighting)
	_check("더 맞지 않고, 예고도 막대도 없다", not it.can_be_hit() and it.marks().is_empty() and not it.warning())
	world.hero.position = it.position + Vector2(10, 20)
	await _frames(3)
	_check("보이는 동안에는 몸을 뚫고 지나가지 않는다 %d" % Rules.span(world.hero.position - it.position), Rules.span(world.hero.position - it.position) > 120.0)
	await _shoot("sleep")
	it.visible = false
	world.hero.position = it.position + Vector2(10, 20)
	await _frames(3)
	_check("장면이 감추면 길을 막지 않는다 %d" % Rules.span(world.hero.position - it.position), Rules.span(world.hero.position - it.position) < 40.0)
	await _frames(130)
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	it = _bear()
	_check("해 보기에서는 공격을 누르면 한 판 더 한다 (싸움 %d)" % world.fight, world.fight == 0 and it != null and it.alive() and it.hp == float(it.rules.hp) and not world.romp.calling())
	await _face_bear()
	world.save._win()      # 이긴 뒤에 껐다가 이어 할 때
	await _frames(30)
	it = _bear()
	_check("이긴 뒤에 이어 해도 잠든 곰이 서 있다 (싸움 %d)" % world.fight, world.fight == 1 and it != null and it.state == "dead" and it.visible and not world.fighting)


# --- 4. 앞의 장면을 기다리기 ---

func _part_wait() -> void:
	world._data.fights[0].after = "spring"
	var it := await _face_bear()
	world.hero.position = it.position + Vector2(10, 20)
	await _frames(30)
	_check("기다리는 동안에는 보이지도 막지도 않고 싸움도 시작하지 않는다", it.away and not it.visible and not world.fighting and not it.can_be_hit() and world.hero.position.distance_to(it.position) < 40.0 and world.big_foe() == null)
	world._data.fights[0].erase("after")      # 장면이 끝나며 제 곰의 자리를 넘겨줍니다(bear_scene.gd)
	world.hero.position = Vector2(1950, 3050)
	it.position = Vector2(1840, 2700)
	it.facing = Vector2(0.6, 0.8)
	await _frames(2)
	_check("끝나면 그 자리에서 이어진다 (%s)" % it.position, not it.away and it.visible and it.solid and it.position.distance_to(Vector2(1840, 2700)) < 12.0)
	await _until(func() -> bool: return world.fighting and it.awake, 2.0)
	_check("싸움이 시작된다", world.fighting and it.awake and world.big_foe() == it)
	world._data.fights[0].after = "spring"
	it = await _face_bear()
	it.away = false      # 장면이 끝나기 조금 앞서 먼저 보이게 해도 됩니다
	await _frames(5)
	_check("장면이 먼저 보이게 해도 끝날 때까지는 가만히 있다 (%s)" % it.state, it.visible and not it.solid and not world.fighting and it.state == "idle" and not it.awake)
	world._data.fights[0].erase("after")
	await _frames(3)
	_check("끝나면 몸이 생긴다", it.visible and it.solid)


# --- 5. 쓰러져 다시 하기 ---

func _part_again() -> void:
	var it := await _face_bear()
	var romp := world.romp
	var hero := world.hero
	await _until(func() -> bool: return world.fighting, 3.0)
	romp._wear(romp.blocks[0], 1)
	romp.blocks[5].lean = Vector2(1.0, 0.1)      # 넘어가는 도중입니다
	it.take(900.0, Vector2.UP, 0.0, false)
	romp.press()
	await _frames(10)
	var deaths := world.deaths
	hero.safe = 0.0
	hero.take(999.0, Vector2.DOWN)
	await _until(func() -> bool: return world.deaths > deaths and hero.alive(), 12.0)
	it = _bear()
	_check("쓰러지면 정해진 자리에서 다시 한다 (%s)" % hero.position, hero.alive() and hero.position.distance_to(Vector2(1950, 2980)) < 40.0)
	_check("졸음도 바위도 처음으로 돌아간다 (%d)" % it.hp, it.hp == float(it.rules.hp) and not romp.calling() and romp.wait <= 0.0 and romp.blocks.all(func(one: Dictionary) -> bool: return one.now == 0 and one.lean == Vector2.ZERO))
	for id: String in ["reed", "priest"]:
		_check("%s: 곁에 와 있다 %d" % [id, _mate(id).position.distance_to(hero.position)], _mate(id).standing() and _mate(id).position.distance_to(hero.position) < 260.0)
	await _until(func() -> bool: return world.fighting, 3.0)
	_move = Vector2.ZERO
	var from := world.clock
	while world.clock - from < 14.0 and it.hp > float(it.rules.hp) - 60.0:      # 주인공은 맞지 않고 서 있기만 합니다
		hero.safe = 1.0
		await _frames(1)
	_check("리드가 다시 함께 두드린다 (%.1f초, %d)" % [world.clock - from, float(it.rules.hp) - it.hp], it.hp <= float(it.rules.hp) - 60.0)


# --- 6. 하품 ---

## 곰을 off 만큼 떨어진 데에 세우고, 바로 하품하게 합니다. 처음 하품의 덤은 뺍니다.
func _make_yawn(at: Vector2, off: Vector2) -> Bear:
	var it := await _face_bear()
	var hero := world.hero
	it._shown = 3
	it._yawns = 1
	it.only = "yawn"
	it._pause = 0.4
	hero.position = world.settle(at)
	it.position = world.settle(at + off)
	it.facing = (hero.position - it.position).normalized()
	for id: String in ["reed", "priest"]:
		_mate(id).position = world.settle(at + Vector2(-420.0 if id == "reed" else 420.0, 130.0))
	await _until(func() -> bool: return it.yawning(), 3.0)
	return it


func _part_yawn() -> void:
	var hero := world.hero
	var now: Dictionary = Rules.BEAR_MOVES.yawn
	# 졸음이 차야 하품합니다
	var it := await _face_bear()
	it._shown = 3
	hero.safe = 999.0
	await _until(func() -> bool: return it.yawning(), 9.0)
	_check("졸음이 셋에 하나 차기 전에는 하품하지 않는다 (%d)" % it.hp, not it.yawning())
	it.hp = float(it.rules.hp) * 0.6
	var from := world.clock
	var did := await _until(func() -> bool: return it.yawning(), 9.0)
	_check("그 뒤에는 곧 하품한다 (%.1f초 뒤)" % (world.clock - from), did)
	_check("처음 하품은 더 느리다 %.1f" % it._warn(), is_equal_approx(it._warn(), float(now.warn) + float(now.first)))
	# 트인 데 서 있으면
	it = await _make_yawn(Vector2(1900, 3120), Vector2(40, -430))
	var was := Rules.span(hero.position - it.position)
	await _until(func() -> bool: return it.state == "strike", 4.0)
	var pulled := was - Rules.span(hero.position - it.position)
	_check("들이쉬는 동안 입 쪽으로 끌려간다 %d" % pulled, pulled > 120.0)
	var near := hero.position
	await _frames(40)
	await _shoot("yawn_open")
	_check("트인 데 서 있으면 맞고, 눈을 뒤집어쓴다 (체력 %d, 눈 %.2f)" % [hero.hp, world.coat.of(hero)], hero.hp == float(Rules.HERO.hp) - float(now.damage) and world.coat.of(hero) > 0.5)
	await _until(func() -> bool: return it.state == "rest", 4.0)
	_check("한 숨에 한 번만 맞고, 멀리 날려 간다 (%d, %d)" % [hero.hp, Rules.span(hero.position - near)], hero.hp == float(Rules.HERO.hp) - float(now.damage) and Rules.span(hero.position - near) > 300.0)
	_check("다 내쉬면 눈을 비비는 작은 틈이 난다 %.1f" % it.gap, it.gap > float(now.rest) - 0.1 and is_equal_approx(it.soak(10.0), 10.0 + float(it.rules.pat)))
	await _until(func() -> bool: return world.coat.of(hero) <= 0.0, 5.0)
	_check("뒤집어쓴 눈은 곧 털린다", world.coat.of(hero) <= 0.0)
	# 트인 데서 거듭 구르기
	it = await _make_yawn(Vector2(1900, 3120), Vector2(40, -430))
	await _until(func() -> bool: return it.state == "strike" and it.t * float(now.front) > Rules.span(hero.position - it.position) - 90.0, 4.0)
	while it.state == "strike":
		hero.press("roll")
		await _frames(1)
	_check("구르기만 해서는 숨을 피하지 못한다 (%d)" % hero.hp, hero.hp < float(Rules.HERO.hp))
	# 바위의 뒤
	for i: int in [1, 0]:
		var rock: Dictionary = world.romp.blocks[i]
		it = await _make_yawn(rock.at + Vector2(0, float(rock.radius) * 0.77 + 24.0), Vector2(30, -560))
		near = hero.position
		await _until(func() -> bool: return it.state == "strike", 4.0)
		_check("바위의 뒤에서는 들숨에도 끌려가지 않는다 (%d)" % Rules.span(hero.position - near), Rules.span(hero.position - near) < 30.0)
		await _frames(30)
		await _shoot("yawn_rock_%d" % i)
		await _until(func() -> bool: return it.state == "rest", 4.0)
		_check("바위의 뒤에서는 맞지도 밀리지도 않는다 (%d, %d)" % [hero.hp, Rules.span(hero.position - near)], hero.hp == float(Rules.HERO.hp) and Rules.span(hero.position - near) < 60.0)
	# 토비의 짐 뒤
	for off: Vector2 in [Vector2(40, -430), Vector2(-460, 60), Vector2(430, 30), Vector2(-300, -250), Vector2(0, 360)]:
		it = await _make_yawn(Vector2(1750, 3060) if off.y < 200.0 else Vector2(2100, 2960), off)
		await _frames(30)
		_check("%s: 하품하는 동안의 E 는 짐이다" % off, world.romp.gusty() and world.romp.ready())
		await _press_e()
		await _until(func() -> bool: return world.party.braced() != Vector2.INF, 3.0)
		_check("%s: 내쉬기 전에 와서 버틴다 (%s, %.1f초 남음)" % [off, it.state, it.left()], it.state == "warn" and world.party.braced() != Vector2.INF and not world.romp.ready())
		await _until(func() -> bool: return it.state == "strike", 4.0)
		near = hero.position
		await _frames(45)
		await _shoot("yawn_pack_%d_%d" % [int(off.x), int(off.y)])
		await _until(func() -> bool: return it.state == "rest", 4.0)
		var toby := _mate("priest")
		_check("%s: 짐의 뒤에서는 셋 다 맞지 않고 조금만 밀린다 (모루 %d, 토비 %d, 리드 %d, 밀림 %d)" % [off, hero.hp, toby.hp, _mate("reed").hp, Rules.span(hero.position - near)],
				hero.hp == float(Rules.HERO.hp) and toby.hp == float(toby.rules.hp) and _mate("reed").hp == float(_mate("reed").rules.hp) and Rules.span(hero.position - near) < 90.0)
		_check("%s: 그치면 짐을 거둔다 (%s)" % [off, toby.mode], toby.mode != "brace")
	# 곰에 바짝 붙어 있다가 부르기
	for way: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2(0.8, -0.6)]:
		it = await _make_yawn(Vector2(1900, 3000) + way * 150.0, -way * 150.0)
		await _frames(30)
		await _press_e()
		await _until(func() -> bool: return it.state == "strike", 4.0)
		await _frames(45)
		await _shoot("yawn_close_%d_%d" % [int(way.x * 10), int(way.y * 10)])
		await _until(func() -> bool: return it.state == "rest", 4.0)
		_check("%s: 곰에 붙어 있다가 불러도 짐의 뒤로 들어간다 (%d)" % [way, hero.hp], hero.hp == float(Rules.HERO.hp))
	# 토비가 곰의 바로 맞은편에 있을 때
	for way: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2(0.7, 0.7)]:
		it = await _make_yawn(Vector2(1900, 3000) + way * 170.0, -way * 170.0)
		_mate("priest").position = world.settle(it.position - Rules.screen(way.normalized()) * 190.0)
		await _frames(30)
		await _press_e()
		await _until(func() -> bool: return world.party.braced() != Vector2.INF or it.state == "strike", 4.0)
		_check("%s: 곰의 맞은편에 있어도 돌아서 온다 (%s, %.1f초 남음)" % [way, it.state, it.left()], it.state == "warn" and it.left() > 0.3)
		await _until(func() -> bool: return it.state == "rest", 4.0)
		_check("%s: 그 뒤에 숨어 맞지 않는다 (%d)" % [way, hero.hp], hero.hp == float(Rules.HERO.hp))
	# 그늘의 가장자리
	for hand: float in [-1.0, 1.0]:
		it = await _make_yawn(Vector2(1750, 3060), Vector2(40, -330))
		await _frames(30)
		await _press_e()
		await _until(func() -> bool: return it.state == "strike", 4.0)
		var pack := world.party.braced()
		var along := Rules.ground(pack - world.gale.source).normalized()
		var aside := 60.0
		while aside < 130.0 and world.gale.shelter(pack + Rules.screen(along * 70.0 + along.orthogonal() * hand * aside)) > Gale.SPARED + 0.08:
			aside += 1.0
		hero.position = pack + Rules.screen(along * 70.0 + along.orthogonal() * hand * aside)
		var shade := world.gale.shelter(hero.position)
		await _until(func() -> bool: return it.state == "rest", 4.0)
		_check("짐의 그늘 끝에 걸친 사람도 토비와 함께 밀려 밖으로 새어 나가지 않는다 (체력 %d, 그늘 %.2f, 짐에서 옆으로 %d)" % [hero.hp, shade, aside], hero.hp == float(Rules.HERO.hp) and shade > Gale.SPARED)
	# 옆구리 너머
	it = await _make_yawn(Vector2(1900, 3000) + Vector2(0, 150), Vector2(0, -150))
	await _until(func() -> bool: return it.locked, 4.0)
	hero.position = world.settle(it.position + Rules.screen(Vector2.from_angle(Rules.ground(it.facing).angle() + 1.9) * 190.0))
	await _until(func() -> bool: return it.state == "rest", 4.0)
	_check("곰의 옆구리 너머에서는 맞지 않는다 (%d)" % hero.hp, hero.hp == float(Rules.HERO.hp))
	# 하품하는 도중에 다시 하기
	it = await _make_yawn(Vector2(1900, 3120), Vector2(40, -430))
	await _until(func() -> bool: return it.state == "strike", 4.0)
	await _frames(20)
	_check("내쉬는 동안 바람이 분다 %.1f" % world.gale.power, world.gale.power > 0.5)
	await _face_bear()
	await _frames(3)
	_check("다시 하면 바람도 그치고 눈도 털린다 %.1f" % world.gale.power, is_zero_approx(world.gale.power) and world.coat.of(hero) <= 0.0)
	# 숨을 데가 없으면
	it = await _face_bear()
	it._shown = 3
	it.hp = float(it.rules.hp) * 0.5
	hero.safe = 999.0
	hero.position = world.settle(Vector2(2450, 3330))
	var toby := _mate("priest")
	toby._begin("down")
	toby.t = -999.0
	_check("토비가 주저앉았고 바위도 멀면 하품을 참는다 (%d)" % world.romp.haven(hero)[1], not world.romp.can_hide() and not it._sleepy())


## 처음 하품할 때의 안내와, 다 내쉰 뒤의 말을 찍습니다. 첫 번은 부르지 않고 맞고, 둘째 번에 부릅니다.
func _part_card() -> void:
	var it := await _face_bear()
	var hero := world.hero
	world.coach.done.erase("yawn")
	world.romp._padded = false
	it._shown = 3
	it.hp = float(it.rules.hp) * 0.6
	for turn in 2:
		it._yawn_in = 0.0
		it._pause = 0.1
		hero.position = world.settle(Vector2(1900, 3120))
		it.position = Vector2(1940, 2700)
		it.facing = Vector2.DOWN
		it._idle()
		it._pause = 0.1
		await _until(func() -> bool: return it.yawning(), 9.0)
		var n := 0
		while it.yawning() or (it.state == "rest" and it.t < 1.5):
			await _frames(18)
			print("%d  %s %.2f초  안내 %s  모루 %d" % [turn, it.state, it.t, world.coach.now, hero.hp])
			await _shoot("card_%d_%02d" % [turn, n])
			n += 1
			if turn == 1 and n == 3:
				await _press_e()
		await _until(func() -> bool: return it.state in ["idle", "heed"], 4.0)
		await _frames(20)
		await _shoot("card_%d_over" % turn)
		_check("%d: 안내가 거둬졌다" % turn, world.coach.now == "")


## 아무 데나 세워 놓고 하품을 거듭 시켜, 동료가 스스로 얼마나 잘 피하는지 셉니다(--tries=40). --alone 이면 짐을 부르지 않습니다. --why 를 더하면 맞은 사람이 어디서 무엇을 하고 있었는지 적습니다.
func _part_drill() -> void:
	var hero := world.hero
	var hits := {"hero": 0, "reed": 0, "priest": 0}
	var done := 0
	var field: Array = world._data.bear.field
	for n in _tries:
		seed(n * 131 + 7)
		var at := Vector2(field[0], field[1]) + Vector2(randf_range(250, float(field[2]) - 250.0), randf_range(200, float(field[3]) - 200.0))
		var off := Rules.screen(Vector2.from_angle(randf() * TAU) * randf_range(170.0, 620.0))
		if _rocks:      # 모루는 바위의 뒤에 서 있고, 둘이 그 바위에 함께 숨습니다
			var rock: Dictionary = world.romp.blocks[n % 5]
			var way := Vector2.from_angle(randf() * TAU)
			var back := way * (float(rock.radius) + randf_range(30.0, 90.0)) + way.orthogonal() * randf_range(-50.0, 50.0)
			at = world.settle(rock.at + Rules.screen(back))
			off = rock.at - Rules.screen(way * randf_range(330.0, 620.0)) - at
			if world.settle(at + off).distance_to(at + off) > 30.0 or not world.free_line(at + off, rock.at - Rules.screen(way) * (float(rock.radius) + 20.0)):
				continue
		elif not world.free_line(at, at + off) or not world.free_line(at, at + Vector2(0, 4)):
			continue
		done += 1
		var it := await _make_yawn(at, off)
		for id: String in ["reed", "priest"]:
			_mate(id).position = world.settle(hero.position + Rules.screen(Vector2.from_angle(randf() * TAU) * randf_range(90.0, 420.0)))
		var start := {}
		for id: String in ["reed", "priest"]:
			start[id] = _mate(id).position
		var asked := false
		var told := {}
		var next := 0.0
		if _trace >= 0 and n != _trace:
			continue
		while it.yawning():
			if _trace >= 0 and world.clock >= next:
				next = world.clock + 0.2
				var reed := _mate("reed")
				print("    %s %.2f  리드 %s %s 맞을 자리 %s  숨을 자리 %s  모루 %s 토비 %s %s  곰 %s → %s" % [it.state, it.t, reed.position.round(), reed.mode, it.sweeps(reed.position), world.romp.haven(reed), hero.position.round(), _mate("priest").mode, _mate("priest").position.round(), it.facing, it.aimed()])
			if not _alone and not asked and it.t > 0.55:
				asked = true
				world.romp.press()
			for id: String in ["reed", "priest"]:
				var mate := _mate(id)
				if mate.hp < float(mate.rules.hp) and not told.has(id):
					told[id] = true
					hits[id] += 1
					if _why:
						print("  %d: %s 가 맞음. 떠난 자리 %s, 맞은 자리 %s, 하던 것 %s, 숨을 자리 %s, 곰 %s 를 보고 %s, 모루 %s, 토비 %s %s" % [n, id, start[id], mate.position, mate.mode, world.romp.haven(mate), it.position, it.facing, hero.position, _mate("priest").mode, _mate("priest").position])
			if hero.hp < float(Rules.HERO.hp) and not told.has("hero"):
				told.hero = true
				hits.hero += 1
				if _why:
					print("  %d: 모루가 맞음 %s, 곰 %s 를 보고 %s, 토비 %s %s" % [n, hero.position, it.position, it.facing, _mate("priest").mode, _mate("priest").position])
			await _frames(1)
	print("하품 %d번: 맞은 수 모루 %d, 리드 %d, 토비 %d" % [done, hits.hero, hits.reed, hits.priest])


## 모루가 바위와 곰의 사이에 끼인 채 하품이 시작되는 자리를 모두 만들어 봅니다: 바위마다 곰을 둘레의 열두 쪽에서 바짝 붙여 세우고, 모루를 그 구석의 이쪽과 저쪽에 둡니다.
## 구르지 않고 걷기만 하는 사람이 토비를 부르고, 짐이 서면 그 뒤로 곧장 걸어갑니다. 짐이 틈의 건너편에 서면 들어가지 못하고 맞습니다. --alone 이면 토비를 부르지 않아 모두 맞습니다.
func _part_wedge() -> void:
	await _squeeze("바위와 곰의 사이에 끼어 있어도", _gaps(await _face_bear()))


## 모루가 빈터의 끝에 등을 대고 있고 곰이 안쪽에서 막고 선 자리에서 같은 것을 봅니다. 짐 뒤로 더 물러날 데가 없고, 곰이 바짝 붙어 있으면 토비보다 앞에 서게 됩니다.
func _part_wall() -> void:
	await _squeeze("빈터의 끝에 등을 대고 있어도", _walls(await _face_bear()))


## 바위와 곰의 사이: [모루의 자리, 곰의 자리, 어느 바위의 어디인지].
func _gaps(it: Bear) -> Array:
	var body: float = it.radius + world.hero.radius
	var out := []
	for i in (5 if _every_gap else 2):
		for turn in 12:
			for gap: float in ([72.0, 100.0, 128.0] if _every_gap else [100.0]):
				for hand: float in [-1.0, 1.0]:
					var rock: Dictionary = world.romp.blocks[i]
					var way := Vector2.from_angle(TAU * turn / 12.0)
					var den: Vector2 = rock.at + Rules.screen(way * (float(rock.radius) + gap))
					var at: Vector2 = (rock.at + den) * 0.5 + Rules.screen(way.orthogonal() * hand * 20.0)
					for k in 60:      # 바위와 곰에서 함께 밀려난 자리가 구석입니다
						var off := Rules.ground(at - den)
						if off.length() < body:
							at = den + Rules.screen(off.normalized() * body)
						at = world.settle(at)
					if world.settle(den).distance_to(den) > 6.0 or Rules.span(at - den) < body - 6.0 or Rules.ground(at - rock.at).cross(way) * hand < 0.0:
						continue
					out.append([at, den, "바위 %d 의 %d도, 틈 %d, %s쪽" % [i, turn * 30, gap, "왼" if hand < 0.0 else "오른"]])
	return out


## 빈터의 끝에 등을 대고 선 자리들.
func _walls(it: Bear) -> Array:
	var body: float = it.radius + world.hero.radius
	var out := []
	for turn in (24 if _every_gap else 12):
		var way := Vector2.from_angle(TAU * turn / (24.0 if _every_gap else 12.0))
		var at := Vector2(world.romp._middle)
		while world.settle(at + Rules.screen(way * 8.0)).distance_to(at) > 4.0 and Rules.span(at - world.romp._middle) < 2400.0:
			at = world.settle(at + Rules.screen(way * 8.0))
		for gap: float in ([2.0, 14.0, 30.0, 50.0, 70.0] if _every_gap else [2.0, 30.0]):
			for lean: float in ([-0.6, 0.0, 0.6] if _every_gap else [0.0]):
				var den := at - Rules.screen(way.rotated(lean) * (body + gap))
				if world.settle(den).distance_to(den) > 6.0:
					continue
				out.append([at, den, "끝의 %d도, 틈 %d, 기운 정도 %.1f" % [turn * (15 if _every_gap else 30), gap, lean]])
	return out


## 그 자리들에서 곰이 하품하게 하고, 토비를 불러 짐의 뒤로 들어가 봅니다.
func _squeeze(what: String, spots: Array) -> void:
	var hero := world.hero
	var lost := 0
	var late := 0
	for i in spots.size():
		if _trace >= 0 and _trace != i:
			continue
		var at: Vector2 = spots[i][0]
		var den: Vector2 = spots[i][1]
		var way := Rules.ground(den - at).normalized()
		var it := await _make_yawn(at, den - at)
		hero.position = at
		it.position = den
		it.facing = Rules.screen(Rules.ground(at - den).rotated([1.6, -1.6, 2.4, -2.4, 0.0][i % 5])).normalized()      # 딴 데를 보다가 돌아봅니다. 토비가 먼저 와서 짐을 내려놓을 때도 있습니다
		for off: float in [300.0, -300.0, 220.0, -220.0, 150.0, -150.0]:      # 토비는 곧게 달려올 수 있는 옆에서 옵니다
			var from := at + Rules.screen(way.orthogonal() * (off if i % 4 < 2 else -off) + way * 60.0)
			_mate("priest").position = world.settle(from)
			if world.settle(from).distance_to(from) < 6.0 and world.free_line(from, at):
				break
		_mate("reed").position = world.settle(at + Vector2(0, 420))
		_mind = func(_dt: float) -> Vector2:
			var pack := world.party.braced()
			if pack == Vector2.INF or world.gale.shelter(hero.position) > 0.95:      # 가려졌으면 섭니다
				return Vector2.ZERO
			var lee := pack + Rules.screen(Rules.ground(pack - it.mouth()).normalized() * 62.0)
			return (lee - hero.position).normalized() if lee.distance_to(hero.position) > 8.0 else Vector2.ZERO
		var asked := false
		var pack := Vector2.INF
		while it.yawning():
			if not asked and not _alone and it.t > 0.55:
				asked = true
				world.romp.press()
			if pack == Vector2.INF and world.party.braced() != Vector2.INF:
				pack = world.party.braced()
				if _trace >= 0:
					await _shoot("wedge_pack")
			await _frames(1)
			if _trace >= 0 and it.state == "strike" and it.t < 0.02:
				await _shoot("wedge_blow")
		_mind = Callable()
		late += 1 if pack == Vector2.INF else 0
		if hero.hp < float(Rules.HERO.hp):
			lost += 1
			if _why:
				print("  %d: %s: 모루 %s, 곰 %s, 짐 %s, 맞은 뒤 %s" % [i, spots[i][2], Vector2i(at), Vector2i(den), Vector2i(pack) if pack != Vector2.INF else "없음", Vector2i(hero.position)])
	print("%s %d곳: 맞은 것 %d, 짐이 늦거나 오지 못한 것 %d" % [what, spots.size(), lost, late])
	_check("%s, 토비를 부르면 짐의 뒤로 들어간다 (%d곳에서 %d번 맞음)" % [what, spots.size(), lost], lost == 0)


## 하품 한 번을 처음부터 끝까지 촘촘히 찍습니다.
func _part_gust() -> void:
	for row: Array in [["pack", Vector2(1750, 3060), Vector2(40, -430)], ["open", Vector2(1900, 3120), Vector2(-420, -60)], ["north", Vector2(1950, 2860), Vector2(60, 400)], ["rock", world.romp.blocks[1].at + Vector2(0, 130), Vector2(160, -560)]]:
		var it := await _make_yawn(row[1], row[2])
		var next := world.clock
		var n := 0
		while it.yawning() or (it.state == "rest" and it.t < 0.5):
			if row[0] in ["pack", "north"] and n == 2:
				world.romp.press()
			if world.clock >= next:
				next += _every
				await _shoot("gust_%s_%02d" % [row[0], n])
				n += 1
			await _frames(1)


# --- 7. 헛디디고 한 번 더 ---

## 곰이 트인 데에서 모루에게 달려들게 하고, 줄이 굳으면 모루를 비켜 세워 헛디디게 합니다. 다 달린 그 순간까지 봅니다.
func _make_miss(full := 1.0) -> Bear:
	var it := await _face_bear()
	var hero := world.hero
	it._shown = 3
	it.only = "charge"
	it.hp = float(it.rules.hp) * full
	it._pause = 0.1
	it.position = Vector2(1700, 2900)
	it.facing = Vector2.RIGHT
	hero.position = Vector2(2080, 2900)
	_mate("priest").position = Vector2(2150, 2905)
	_mate("reed").position = Vector2(1500, 3300)
	await _until(func() -> bool: return it.state == "warn" and it.locked, 4.0)
	var along := Rules.ground(it.facing).normalized()
	hero.position = world.settle(it.position + Rules.screen(along * 330.0 + along.orthogonal() * (-200.0 if along.orthogonal().y < 0.0 else 200.0)))      # 줄의 남쪽 바로 바깥
	_mate("priest").position = Vector2(1700, 3250)
	await _until(func() -> bool: return it.state not in ["warn", "strike"], 3.0)
	return it


func _part_twice() -> void:
	var hero := world.hero
	var now: Dictionary = Rules.BEAR_MOVES.charge
	var it := await _make_miss()
	_check("졸음이 셋에 하나 차기 전에는 헛디디고 그대로 쉰다 (%s, 맞은 수 %d)" % [it.state, _hits], it.state == "rest" and not it.again and _hits == 0)
	it = await _make_miss(0.6)
	var from := world.clock
	_check("그 뒤로는 미끄러지며 돌아앉고, 그동안은 위험하지 않다 (%s)" % it.state, it.state == "spin" and not it.warning() and it.marks().is_empty())
	await _shoot("twice_spin")
	await _until(func() -> bool: return it.state == "warn", 1.0)
	var off := absf(Rules.ground(it.facing).angle_to(Rules.ground(hero.position - it.position)))
	_check("%.2f초 만에 모루를 보고 돌아앉는다 (어긋난 각도 %.2f)" % [world.clock - from, off], absf(world.clock - from - float(now.again.spin)) < 0.05 and off < 0.35 and it.again and it.prey == hero)
	await _until(func() -> bool: return it.locked, 1.0)
	await _shoot("twice_warn")
	await _until(func() -> bool: return it.state == "strike", 1.0)
	_check("헛디딘 지 %.2f초 뒤에 다시 달려든다" % (world.clock - from), absf(world.clock - from - float(now.again.spin) - float(now.again.warn)) < 0.06)
	await _until(func() -> bool: return it.state not in ["warn", "strike"], 3.0)
	_check("가만히 서 있으면 이번에는 맞는다 (맞은 수 %d, 체력 %d)" % [_hits, hero.hp], _hits == 1 and hero.hp == 100 - int(now.damage))
	from = world.clock
	_check("세 번은 오지 않고 쉰다 (%s)" % it.state, it.state == "rest")
	await _until(func() -> bool: return it.state != "rest", 3.0)
	_check("여느 때보다 길게 %.2f초 쉰다" % (world.clock - from), absf(world.clock - from - float(now.again.rest)) < 0.05 and not it.again)
	# 그 사이에 부르면
	it = await _make_miss(0.6)
	_mate("priest").position = Vector2(2040, 3260)
	await _frames(6)
	world.romp.press()
	await _frames(3)
	_check("돌아앉는 사이에 토비를 부르면 꿀단지를 본다 (%s)" % it.state, it.state == "heed" and not it.again)
	# 바위를 사이에 두면
	var rock: Dictionary = world.romp.blocks[1]
	it = await _make_miss(0.6)
	var way: Vector2 = Rules.ground(rock.at - it.position).normalized()
	hero.position = world.settle(rock.at + Rules.screen(way) * (float(rock.radius) + 60.0))
	_mate("priest").position = Vector2(2500, 3100)
	await _until(func() -> bool: return it.state == "strike", 2.0)
	await _shoot("twice_rock")
	await _until(func() -> bool: return it.state not in ["warn", "strike"], 3.0)
	await _frames(2)
	_check("바위를 사이에 두면 부르지 않아도 들이받는다 (%s, 바위 %d, 맞은 수 %d)" % [it.state, rock.now, _hits], it.state == "reel" and rock.now == 1 and _hits == 0)
	await _until(func() -> bool: return it.state != "reel", 4.0)
	_check("들이받은 뒤에는 처음으로 돌아간다 (%s)" % it.state, not it.again)


# --- 8. 잠투정 ---

## 잠투정 하나(flail, roll)를 시작하게 합니다. 곰은 at, 모루는 거기서 off 만큼 떨어져 있고, 둘은 멀찍이 있습니다.
func _make_fit(id: String, at: Vector2, off: Vector2) -> Bear:
	var it := await _face_bear()
	it._shown = 3
	it.only = id
	it.hp = float(it.rules.hp) * 0.3
	it.position = at
	it.facing = off.normalized()
	world.hero.position = world.settle(at + off)
	_mate("reed").position = world.settle(at - off.normalized() * 620.0)
	_mate("priest").position = world.settle(at - off.normalized() * 700.0 + Vector2(90, 0))
	it._pause = 0.05
	await _until(func() -> bool: return it.state == "warn", 2.0)
	it.only = "charge"      # 하나만 하고 그칩니다
	return it


## 잠투정: 버둥거리기와 구르기가 예고한 그대로 오는지, 꾸벅 졸 때 두 번까지 모르는지, 차례가 맞는지.
func _part_fit() -> void:
	await _check_flail()
	await _check_roll()
	await _check_nod()
	await _check_turns()


func _check_flail() -> void:
	var hero := world.hero
	var now: Dictionary = Rules.BEAR_MOVES.flail
	var spot := Vector2(2250, 3080)
	var it := await _make_fit("flail", spot, Vector2(-60, 360))
	var marks := it.marks()
	_check("눕기 전에 깔릴 자리를 보인다", it.warning() and marks.size() == 1 and marks[0].shape == "fan" and marks[0].reach == now.reach and not it.reaches(hero.position, hero.radius))
	_check("처음 잠투정할 때 대본의 세 말을 나눈다", Romp.SAY.fit.all(func(line: Array) -> bool: return world.speech._said.any(func(said: Dictionary) -> bool: return said.text == line[1])))
	world.romp.wait = 0.0
	world.romp.press()
	await _frames(4)
	_check("잠투정하는 동안에는 토비를 부르지 못한다", not world.romp.ready() and not world.romp.calling())
	var from := world.clock
	await _until(func() -> bool: return it.state == "strike", 2.0)
	_check("깔리지 않는 자리에 있으면 맞지 않는다 (맞은 수 %d)" % _hits, _hits == 0)
	# 눈덩이
	var seen := {}
	var early := 0
	var moved := 0
	var outside := 0
	var gaps := 0
	from = world.clock
	while it.state == "strike" and world.clock - from < 8.0:
		var here := it._lumps.map(func(lump: Lump) -> int: return lump.get_instance_id())
		for lump in it._lumps:
			var id := lump.get_instance_id()
			if not seen.has(id):
				seen[id] = {"to": lump.to, "from": world.clock, "hit": INF}
				var near := Rules.span(lump.to - hero.position) < 20.0 or Rules.span(lump.to - _mate("priest").position) < 30.0
				outside += 0 if near or world.settle(lump.to).distance_to(lump.to) < 9.0 else 1
				if not it.reaches(lump.to, 1.0):
					early += 1
			elif lump.to != seen[id].to:
				moved += 1
		for id: int in seen:
			if seen[id].hit == INF and id not in here:
				seen[id].hit = world.clock - seen[id].from
		if it.gap > 0.0:
			gaps += 1
		await _frames(1)
	var lasted := world.clock - from
	for id: int in seen:      # 마지막 것은 떨어지는 그 장에 졸기 시작합니다
		if seen[id].hit == INF:
			seen[id].hit = world.clock - seen[id].from
	var flies: Array = seen.values().map(func(row: Dictionary) -> float: return row.hit)
	_check("눈덩이 %d개가 저마다 %.2f~%.2f초 앞에 떨어질 자리를 보이고 그 자리에 떨어진다" % [seen.size(), flies.min(), flies.max()], seen.size() in range(7, 21) and early == 0 and moved == 0 and absf(flies.min() - float(now.lump.fly)) < 0.06 and flies.max() - float(now.lump.fly) < 0.16)      # 누가 맞으면 세상이 잠깐 멎습니다
	_check("걸을 수 있는 땅에만 떨어진다 (벗어난 것 %d)" % outside, outside == 0)
	await _frames(2)      # 마지막 것에 맞은 것까지 셉니다
	_check("가만히 선 모루에게도 떨어진다 (맞은 수 %d, 체력 %d)" % [_hits, hero.hp], _hits >= 1 and hero.hp == 100 - _hits * int(now.lump.damage))
	_check("누워 있는 %.1f초 내내 배가 드러나 있다" % lasted, gaps > int(lasted * 60.0) - 4 and it.state == "nod")
	# 곁에 있으면 깔립니다
	it = await _make_fit("flail", spot, Vector2(-40, 130))
	await _until(func() -> bool: return it.state == "strike", 2.0)
	await _frames(2)
	_check("곁에 있으면 깔려서 밀려난다 (체력 %d)" % hero.hp, hero.hp == 100 - int(now.damage))
	# 떼를 쓰는 동안에는 잠들지 않습니다
	it = await _make_fit("flail", spot, Vector2(-60, 360))
	hero.safe = 99.0
	await _until(func() -> bool: return it._lumps.size() > 1, 3.0)
	it.hp = 30.0
	it.take(200.0, Vector2.UP, 0.0, false)
	await _frames(3)
	var kicked := it._kicks
	_check("떼를 쓰는 동안에는 잠들지 않는다 (남은 기운 %.1f)" % it.hp, it.alive() and it.hp == 1.0)
	await _until(func() -> bool: return not it.alive(), 3.0)
	_check("다 지치면 새로 걷어차지 않고, 날아가던 것이 떨어진 뒤에 잠든다 (%d → %d)" % [kicked, it._kicks], it.state == "dead" and it._kicks == kicked and it._lumps.is_empty())


func _check_roll() -> void:
	var hero := world.hero
	var now: Dictionary = Rules.BEAR_MOVES.roll
	for row: Array in [["트인 데", Vector2(1500, 2950), Vector2(560, -40), ""], ["바위", Vector2(1300, 3095), Vector2(300, 130), "block"], ["벼랑", Vector2(1000, 2760), Vector2(-240, -60), "wall"]]:
		var it := await _make_fit("roll", row[1], row[2])
		for i in 48:      # 길을 본 뒤에 두 토막의 바깥으로 비켜섭니다
			var at := hero.position + Rules.screen(Vector2.from_angle(TAU * i / 16.0)) * (220.0 + 110.0 * (i / 16))
			if not it.reaches(at, hero.radius + 20.0) and world.settle(at).distance_to(at) < 4.0:
				hero.position = at
				break
		var path: Array = it._path.duplicate(true)
		var block: Dictionary = it._path[0].block
		var marks := it.marks()
		_check("%s: 구를 길 두 토막을 처음부터 보이고, 둘째는 아직 옅다" % row[0], marks.size() == 2 and not marks[0].later and marks[1].later and it.locked)
		var one: Dictionary = path[0]
		_check("%s: 첫 토막 %d 의 끝에 있는 것이 맞다 (바위 %s, 벽 %s)" % [row[0], one.far, not one.block.is_empty(), one.wall], (row[3] == "block") == (not one.block.is_empty()) and (row[3] == "wall") == one.wall)
		var back := absf((-Rules.ground(one.way)).angle_to(Rules.ground(path[1].way)))
		var before: int = one.block.now if not one.block.is_empty() else -1
		var off := 0.0
		var from := world.clock
		await _until(func() -> bool: return it.state == "strike", 2.0)
		var wait := world.clock - from
		from = world.clock
		var far := 0.0
		var was := it.position
		var stop := it.stop_at()
		while it.state == "strike" and world.clock - from < 9.0:
			await _frames(1)
			far += Rules.span(it.position - was)
			was = it.position
			var least := INF
			for leg: Dictionary in path:
				least = minf(least, Geometry2D.get_closest_point_to_segment(it.position, leg.from, leg.from + leg.way * float(leg.far)).distance_to(it.position))
			off = maxf(off, least)
		_check("%s: %.2f초 벼르고, 꺾인 각도 %.2f, 길에서 벗어난 것 %.1f, 굴러간 거리 %d, 걸린 시간 %.1f초" % [row[0], wait, back, off, far, world.clock - from], off < 2.0 and back >= Romp.SPLAY[0] - 0.01 and back <= Romp.SPLAY[1] * 1.5 + 0.01 and absf(far - float(path[0].far) - float(path[1].far)) < 6.0)
		_check("%s: 보인 자리에서 멈춰 꾸벅 존다 (%s, 어긋남 %.1f)" % [row[0], it.state, it.position.distance_to(stop)], it.state == "nod" and it.position.distance_to(stop) < 4.0)
		_check("%s: 비켜선 모루는 맞지 않는다 (맞은 수 %d)" % [row[0], _hits], _hits == 0)
		if not one.block.is_empty():
			_check("부딪힌 바위가 상하고 곰은 어지럽지 않다 (%d → %d)" % [before, block.now], not block.tree and block.now == before + 1)
		if one.wall:
			_check("벽에서 튕겨 나온다", world.open_line(stop, stop + Vector2(0, 60)) and Rules.span(stop - path[0].from - path[0].way * float(path[0].far)) > 300.0)
	# 길 위에 가만히 서 있으면
	var it := await _make_fit("roll", Vector2(2250, 2950), Vector2(-360, 10))
	await _until(func() -> bool: return it.state == "nod" or not hero.alive(), 9.0)
	_check("길 위에 가만히 서 있으면 맞는다 (맞은 수 %d, 체력 %d)" % [_hits, hero.hp], _hits in [1, 2] and hero.hp == 100 - _hits * int(now.damage))


func _check_nod() -> void:
	var hero := world.hero
	for arm: String in ["sword", "great"]:
		var it := await _make_nap(arm)
		_check("%s: 조는 동안은 위험하지 않고 틈이다" % arm, not it.warning() and it.gap > 0.0 and world.romp.hushed())
		var was := it.hp
		for i in 2:
			await _swing_once()
			_check("%s: %d번째 토닥임이 무기와 상관없이 졸음이 된다 (%.1f)" % [arm, i + 1, was - it.hp], it.state == "nod" and absf(was - it.hp - float(it.rules.lull)) < 0.01)
			was = it.hp
		if arm == "great":      # 대검은 느려서, 조는 동안 세 번은 휘두르지 못합니다
			continue
		await _swing_once()
		_check("%s: 세 번째에 화들짝 깬다 (%s %s, 남은 시간 %.2f)" % [arm, it.state, it.move, it.left()], it.state == "warn" and it.move == "slam" and it.left() <= float(Rules.BEAR_MOVES.nod.wake))
		var from := world.clock
		await _until(func() -> bool: return it.state == "strike", 1.0)
		_check("%s: 깬 지 %.2f초 안에 땅을 친다" % [arm, world.clock - from], it.state == "strike" and world.clock - from < float(Rules.BEAR_MOVES.nod.wake) + 0.03)
	# 가만히 두면 다시 일어나고, 그동안 동료는 손을 멈춥니다
	var it := await _make_nap("sword")
	hero.position = world.settle(it.position + Vector2(-300, 260))
	_mate("reed").position = world.settle(it.position + Vector2(190, 60))
	_mate("reed")._again = 0.0
	var was := it.hp
	var from := world.clock
	var chains := 0
	while it.state == "nod" and world.clock - from < 4.0:
		chains += 1 if _mate("reed").mode == "chain" else 0
		await _frames(1)
	_check("가만히 두면 %.2f초 뒤에 일어난다 (%s)" % [world.clock - from, it.state], absf(world.clock - from - float(Rules.BEAR_MOVES.nod.time)) < 0.16 and it.state == "idle")
	_check("그동안 리드는 손을 멈춘다 (치는 장 %d, 준 졸음 %.1f)" % [chains, was - it.hp], chains == 0 and it.hp == was)


## 곰을 재워 놓고(꾸벅) 모루를 바로 앞에 세웁니다.
func _make_nap(arm: String) -> Bear:
	var it := await _face_bear(arm)
	it._shown = 3
	it.only = "charge"
	it.hp = float(it.rules.hp) * 0.3
	it.position = Vector2(2250, 3000)
	it.facing = Vector2.DOWN
	world.hero.position = world.settle(it.position + Vector2(0, 165))
	world.hero.facing = Vector2.UP
	_mate("reed").position = world.settle(it.position + Vector2(-700, 200))
	_mate("priest").position = world.settle(it.position + Vector2(-700, 300))
	it._nap()
	await _frames(2)
	return it


## 한 번만 휘두릅니다. 맞고 난 바로 뒤까지 봅니다.
func _swing_once() -> void:
	var hero := world.hero
	await _until(func() -> bool: return hero.state == "idle" or (hero.state == "attack" and hero._struck), 1.5)
	for i in 60:      # 미리 누른 것은 오래 남지 않으므로, 다음 단이 시작될 때까지 누릅니다
		hero.facing = Vector2.UP
		hero.press("attack")
		await _frames(1)
		if hero.state == "attack" and not hero._struck:
			break
	hero._want = ""
	await _until(func() -> bool: return hero._struck or hero.state != "attack", 1.5)
	await _frames(1)


func _check_turns() -> void:
	var hero := world.hero
	var it := await _face_bear()
	it._shown = 3
	hero.safe = 999.0
	it.hp = float(it.rules.hp) * 0.34
	it._pause = 0.05
	it._yawn_in = 99.0
	await _frames(40)
	_check("셋에 둘 차기 전에는 떼를 쓰지 않는다 (%s)" % it.move, not it.fussing() and it._tantrums == 0)
	it.hp = float(it.rules.hp) * 0.32
	await _until(func() -> bool: return it.fussing(), 9.0)
	_check("셋에 둘 차면 바로 떼를 쓴다: 첫 번째는 버둥거리기 (%s)" % it.move, it.move == "flail")
	var from := world.clock
	await _until(func() -> bool: return it.state == "nod", 7.0)
	_check("끝나면 꾸벅 존다", it.state == "nod")
	await _until(func() -> bool: return it.move == "roll" and it.fussing(), 16.0)
	_check("%.1f초 뒤의 두 번째는 구르기 (%s)" % [world.clock - from, it.move], it.move == "roll" and world.clock - from > float(it.rules.fit[0]) - 0.1)
	# 토비를 부른 것이 먼저입니다
	it = await _face_bear()
	it._shown = 3
	hero.safe = 999.0
	hero.position = world.settle(it.position + Vector2(60, 520))
	_mate("priest").position = world.settle(hero.position + Vector2(-260, 60))
	it.hp = float(it.rules.hp) * 0.32
	it._pause = 0.3
	world.romp.wait = 0.0
	world.romp.press()
	await _until(func() -> bool: return it.state in ["heed", "warn"], 2.0)
	_check("토비를 부르면 떼쓰기보다 꿀단지가 먼저다 (%s %s)" % [it.state, it.move], it.state == "heed")


## 잠투정 하나를 시작할 때부터 꾸벅 졸다 깰 때까지 촘촘히 찍습니다. --fit=roll 은 구르기만입니다.
func _part_fuss() -> void:
	if _fit == "warm":
		for off: Vector2 in [Vector2(-60, 300), Vector2(330, 40), Vector2(-80, -270)]:
			var it := await _make_fire(Vector2(2250, 3000), off)
			var next := world.clock
			var n := 0
			while world.clock - next < 1.0 and (n < 4 or it.state == "warm" or it.merry > float(it.rules.merry) - 1.6):      # 다 쬐고 신이 나서 걷는 것까지
				if world.clock >= next:
					next += _every
					await _shoot("warm_%d_%02d" % [int(off.x), n])
					n += 1
				await _frames(1)
		return
	for row: Array in [["flail", Vector2(2250, 3080), Vector2(-60, 330)], ["roll", Vector2(1650, 2900), Vector2(300, 260)], ["roll", Vector2(2500, 3300), Vector2(-420, 20)], ["roll", Vector2(1500, 3350), Vector2(-60, 330)]]:
		if _fit not in ["", row[0]]:
			continue
		var it := await _make_fit(row[0], row[1], row[2])
		var next := world.clock
		var n := 0
		var from := world.clock
		var pats := 0
		while world.clock - from < 12.0:
			if it.state == "nod" and pats == 0:      # 모루가 곁에 가서 세 번 토닥입니다
				world.hero.position = world.settle(it.position + Vector2(-60, 150))
				world.hero.facing = Vector2.UP
			if it.state == "nod" and it.t > 0.15 + 0.4 * pats:
				pats += 1
				_press("attack")
			if it.state == "idle" or (it.state == "rest" and it.t > 0.3):
				break
			if world.clock >= next:
				next += _every
				await _shoot("fuss_%d_%s_%02d" % [int(from), row[0], n])
				n += 1
			await _frames(1)


const FILMS := {"walk": 1.0, "charge": 2.4, "slam": 2.0, "swipe": 2.9, "yawn": 6.2, "flail": 4.6, "roll": 2.2, "reel": 1.7, "nod": 2.2, "warm": 2.2}      # 장난과 찍을 시간(초)
const FRAME := Vector2i(440, 400)      # 오려 낼 곰의 둘레

## 장난을 하나씩 여덟 방향으로 시켜, 곰의 둘레만 오려 한 장에 늘어놓습니다. 줄은 방향, 칸은 시간입니다.
## 모루는 곰이 보는 쪽에, 둘은 등 뒤에 멀리 붙들어 두어 그림을 가리지도 방향을 흐트러뜨리지도 않습니다.
func _part_film() -> void:
	for act in (_fit if _fit != "" else ",".join(FILMS.keys())).split(","):
		var cells := ceili(float(FILMS[act]) / _every)
		var sheet := Image.create_empty(cells * FRAME.x / 2, 8 * FRAME.y / 2, false, Image.FORMAT_RGB8)
		for i in 8:
			var way := Rules.screen(Vector2.from_angle(PI / 2.0 - TAU * i / 8.0))
			var it := await _face_bear("great")
			it._shown = 3
			it.only = "warm"      # 시킨 것 말고는 하지 않습니다
			it.position = Vector2(2150, 2960)
			it.facing = way.normalized()
			it.prey = world.hero
			_pin(it, way)
			match act:
				"walk":
					pass
				"reel":
					it.open_up(it.rules.daze, true, Vector2.ZERO)
				"nod":
					it._nap()
				"warm":
					world.flames.add(it.position + way * (Bear.PAWS - 20.0), 0.0, 6.0)
				_:
					it._begin(act)
			var from := world.clock
			var n := 0
			while n < cells:
				_pin(it, way)
				if world.clock - from >= n * _every:
					_cut_cell(it, sheet, Vector2i(n * FRAME.x / 2, i * FRAME.y / 2))
					n += 1
				await get_tree().physics_frame
			world.ending.look = Vector2.ZERO
		sheet.save_png(_shots.path_join("film_%s.png" % act))
		print("   %s: %d칸" % [act, cells])


## 찍는 동안 사람들을 제자리에, 카메라를 곰에게 붙들어 둡니다. 달려드는 줄이 굳으면 모루는 비켜섭니다.
func _pin(it: Bear, way: Vector2) -> void:
	world.hero.position = world.settle(it.position + (-way * 620.0 if it.state == "strike" and it.move in ["charge", "roll"] else way * 420.0))
	_mate("reed").position = world.settle(it.position - way * 700.0)
	_mate("priest").position = world.settle(it.position + way * 560.0 if it.state == "idle" else it.position - way * 760.0)
	world.ending.look = it.position + Vector2(0, -90)
	world.cut_to(world.ending.look)


func _cut_cell(it: Bear, sheet: Image, at: Vector2i) -> void:
	RenderingServer.force_draw(false)
	var all := get_viewport().get_texture().get_image()
	all.convert(Image.FORMAT_RGB8)
	var middle := Vector2i(it.get_global_transform_with_canvas().origin) - Vector2i(0, 90)
	var cell := Image.create_empty(FRAME.x, FRAME.y, false, Image.FORMAT_RGB8)
	var box := Rect2i(middle - FRAME / 2, FRAME).intersection(Rect2i(Vector2i.ZERO, all.get_size()))
	cell.blit_rect(all, box, box.position - (middle - FRAME / 2))
	cell.resize(FRAME.x / 2, FRAME.y / 2, Image.INTERPOLATE_BILINEAR)
	sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, FRAME / 2), at)


# --- 9. 불 쬐기 ---

## 곰을 세우고, 거기서 off 만큼 떨어진 데에 불을 하나 놓습니다. 다른 장난은 하지 않습니다.
func _make_fire(at: Vector2, off: Vector2, life := 3.6) -> Bear:
	var it := await _face_bear("great")
	it._shown = 3
	it.only = "warm"
	it.position = at
	it.facing = Vector2.DOWN
	world.hero.position = world.settle(at + Vector2(-60, 620))
	_mate("reed").position = world.settle(at + Vector2(-620, 200))
	_mate("priest").position = world.settle(at + Vector2(-700, 300))
	world.flames.add(at + off, 0.0, life)
	return it


func _part_warm() -> void:
	var hero := world.hero
	var spot := Vector2(2250, 3000)
	var it: Bear
	for row: Array in [["앞의 불", Vector2(-60, 300)], ["옆의 불", Vector2(340, 20)], ["뒤의 불", Vector2(-90, -260)], ["발밑의 불", Vector2(30, 40)]]:
		it = await _make_fire(spot, row[1], 1.5)
		var fire: Vector2 = spot + row[1]
		var from := world.clock
		await _until(func() -> bool: return it._basked >= 0.0, 3.0)
		var off := Rules.ground(fire - it.position)
		_check("%s: %.1f초 만에 그 앞에 앉아 불을 본다 (불에서 %d, 어긋난 각도 %.2f)" % [row[0], world.clock - from, off.length(), absf(off.angle_to(Rules.ground(it.facing)))], it.state == "warm" and absf(off.length() - Bear.PAWS) < 20.0 and absf(off.angle_to(Rules.ground(it.facing))) < 0.5)
		_check("%s: 그동안은 위험하지 않은 틈이다 (%.1f)" % [row[0], it.soak(10.0)], not it.warning() and it.marks().is_empty() and it.soak(10.0) > 10.0)
		await _frames(20)
		await _shoot("warm")
		await _until(func() -> bool: return it.state != "warm", 4.0)
		_check("%s: 다 쬘 때까지 불이 꺼지지 않는다 (남은 불 %d)" % [row[0], world.flames.count()], world.flames.count() == 1)
		_check("%s: 다 쬐면 신이 난다 (%.1f초 뒤, 신남 %.1f)" % [row[0], world.clock - from, it.merry], it.state == "idle" and it.gap <= 0.0 and it.merry > float(it.rules.merry) - 0.2)
	# 신이 난 것은 머리 옆의 음표로 보입니다
	await _frames(3)
	var sings := it._cheer != null and it._cheer.visible
	it.merry = 0.05
	await _frames(40)
	_check("신이 난 동안에만 음표가 뜬다 (%s → %s)" % [sings, it._cheer.visible], sings and not it._cheer.visible)
	# 금방 또 쬐지 않습니다
	world.flames.add(it.position + Vector2(0, 260), 0.0, 3.6)
	var again := 0
	for i in 150:
		await _frames(1)
		again += 1 if it.state == "warm" else 0
	_check("방금 쬐었으면 곁에 불이 있어도 또 쬐지 않는다 (%d)" % again, again == 0)
	# 꿀단지가 먼저입니다
	it = await _make_fire(spot, Vector2(-60, 300))
	await _until(func() -> bool: return it._basked >= 0.0, 3.0)
	await _frames(20)
	world.romp.wait = 0.0
	world.romp.press()
	await _until(func() -> bool: return it.state != "warm", 1.0)
	_check("쬐다가도 토비를 부르면 꿀단지를 본다 (%s, 틈 %.1f)" % [it.state, it.gap], it.state == "heed" and it.gap <= 0.0)
	# 거들떠보지 않는 불
	var rock: Dictionary = world.romp.blocks[1]
	it = await _make_fire(rock.at + Vector2(0, -230), Vector2(0, 420))
	await _frames(40)
	_check("바위 너머의 불은 보지 않는다 (%s)" % it.state, it.state != "warm" and world.flames.count() == 1)
	it = await _make_fire(spot, Vector2(-60, 300), 1.0)
	await _frames(40)
	_check("곧 꺼질 불은 보지 않는다 (%s)" % it.state, it.state != "warm" and world.flames.count() == 1)
	it = await _make_fire(spot, Vector2(-60, 480))
	await _frames(30)
	_check("멀리 있는 불은 보지 않는다 (%s)" % it.state, it.state != "warm" and world.flames.count() == 1)
	# 대검으로
	it = await _face_bear("great")
	it._shown = 3
	it._pause = 9.0
	it.position = spot
	it.facing = Vector2.DOWN
	hero.position = world.settle(spot + Vector2(0, 190))
	hero.facing = Vector2.UP
	hero.safe = 99.0
	hero.heat = 1.0
	await _frames(2)
	hero.press("skill_1")
	await _until(func() -> bool: return hero.ablaze > 0.0, 2.0)
	await _until(func() -> bool:
		hero.facing = Vector2.UP
		hero.press("attack")
		return it.state == "warm", 5.0)
	_check("불타는 대검으로 벤 자리의 불도 쬐러 온다 (%s)" % it.state, it.state == "warm")
	hero._want = ""
	await _until(func() -> bool: return it._basked >= 0.0, 2.0)
	for i in 3:
		await _frames(18)
		await _shoot("warm_blade_%d" % i)


# --- 10. 재우기 ---

func _part_duel() -> void:
	for arm in _arms:
		var lost := 0
		var times := []
		var wins := []
		var hits := []
		var rams := []
		var yawns := []
		var left := []
		_where = {}
		_blown = 0
		_hurt = {}
		_naps = 0
		_patted = 0
		_wakes = 0
		_basks = 0
		var sums := {}
		var downs := {"reed": 0, "priest": 0}
		for i in _tries:
			var it := await _face_bear(arm)
			_from = world.clock
			_yawned = 0
			var deaths := world.deaths
			_mind = _fight
			var done: bool = await _until(func() -> bool: return world.fight == 1 or world.deaths > deaths, 300.0)
			var won: bool = done and world.deaths == deaths
			lost += 0 if won else 1
			times.append(snappedf(world.clock - _from, 0.1))
			if won:
				wins.append(times[-1])
			hits.append(_hits)
			rams.append(_rams)
			yawns.append(_yawned)
			if not won:
				left.append("%d%%" % roundi(100.0 * it.hp / float(it.rules.hp)) if is_instance_valid(it) else "?")
			for what: String in _bag:
				sums[what] = float(sums.get(what, 0.0)) + float(_bag[what])
			for id: String in downs:
				downs[id] += int(world.party.downs.get(id, 0))
			_mind = Callable()
			await _frames(2)
		var during := {}
		for what: String in ["yawn", "flail", "nod", "warm"]:
			during[what] = float(sums.get(what, 0.0))
			sums.erase(what)
		var whole: float = sums.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)
		print("%s  slip %.2f%s%s" % [arm, _slip, "  부르지 않음" if _alone else "", "  불을 쓰지 않음" if _cold else ""])
		wins.sort()
		print("  이긴 판 %d/%d: %s초(가운데 %s)" % [_tries - lost, _tries, "없음" if wins.is_empty() else "%.0f~%.0f" % [wins[0], wins[-1]], "-" if wins.is_empty() else "%.0f" % wins[wins.size() / 2]])
		print("  진 판 %d/%d  걸린 시간 %s  맞은 횟수 %s  들이받음 %s  주저앉음 토비 %d 리드 %d  졌을 때 남은 기운 %s" % [lost, _tries, times, hits, rams, downs.priest, downs.reed, left])
		print("  졸음이 온 데: 달린 것 %d%%, 들이받은 것 %d%%, 두드린 것 %d%%(그 가운데 하품하는 동안과 눈을 비비는 동안 %d%%, 누워 버둥거리는 동안 %d%%, 조는 동안 %d%%, 불을 쬐는 동안 %d%%)" % [roundi(100.0 * float(sums.get("run", 0.0)) / whole), roundi(100.0 * float(sums.get("bump", 0.0)) / whole), roundi(100.0 * float(sums.get("pat", 0.0)) / whole), roundi(100.0 * during.yawn / whole), roundi(100.0 * during.flail / whole), roundi(100.0 * during.nod / whole), roundi(100.0 * during.warm / whole)])
		print("  맞을 때 곰이 하던 것 %s  존 것 %d번에 토닥임 %d번, 깨운 것 %d번  불 쬔 것 %d번" % [_hurt, _naps, _patted, _wakes, _basks])
		print("  하품 %s, 거기에 맞은 것 %d번" % [yawns, _blown])
		print("  들이받은 데: %s" % ", ".join(range(world.romp.blocks.size()).map(func(i: int) -> String: return "%s %s %d" % ["나무" if world.romp.blocks[i].tree else "바위", Vector2i(world.romp.blocks[i].at), _where.get(i, 0)])))
		if _slip == 0.0 and not _alone:      # 토비를 부르지 않으면 숨을 데 없이 하품을 맞을 때가 있습니다
			_check("다 읽고 피하는 봇은 한 대도 맞지 않는다", hits.max() == 0 and lost == 0)
