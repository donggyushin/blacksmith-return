extends Node
## 넷째 날의 눈싸움(world/snowfight.gd)의 시험입니다.
##   해 보기: godot --path game -- --map=<눈싸움이 있는 맵> --both --snow=one
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=<맵> --both --snow=one --snowfight
##   --part=measure --tries=20 --slip=0.35    봇으로 여러 판을 해서 이긴 몫, 걸린 시간, 맞힌 것 가운데 멈춰 있던 사람의 몫, 공중에서 부딪힌 수를 잽니다. slip 은 피하지 못하는 몫(0 은 다 읽고 피하는 사람)입니다.
##   --part=aim                                움직이는 사람과 멈춘 사람에게 거리마다 던져, 어느 쪽이 맞는지 잽니다.
##   --film=all --every=0.1 --sec=12 --shots=폴더    봇이 싸우는 것을 찍습니다.

var world: Fight
var _parts: Array[String] = ["measure"]
var _tries := 4
var _slip := 0.35
var _film := ""
var _every := 0.1
var _sec := 10.0
var _shots := ""
var _seed := 1
var _failed := 0
var _trace := false
var _move := Vector2.ZERO
var _mind := Callable()
var _fight: Snowfight


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--part="):
			_parts.assign(Array(value.split(",")))
		elif arg.begins_with("--tries="):
			_tries = int(value)
		elif arg.begins_with("--slip="):
			_slip = float(value)
		elif arg.begins_with("--film="):
			_film = value
		elif arg.begins_with("--every="):
			_every = float(value)
		elif arg.begins_with("--sec="):
			_sec = float(value)
		elif arg.begins_with("--shots="):
			_shots = value
		elif arg.begins_with("--seed="):
			_seed = int(value)
		elif arg == "--trace":
			_trace = true
	for card: String in Coach.CARDS:
		world.coach.done[card] = true
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(1280, 720)
	await _frames(4)
	_fight = world.snowfight
	_fight._again = false
	if _film != "":
		await _roll()
	else:
		for part in _parts:
			await call("_part_" + part)
	print("SNOWFIGHT %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


func think(dt: float) -> Vector2:
	if _mind.is_valid() and _fight and _fight.on() and not _fight.over():
		_move = _mind.call(dt)
	return _move


# --- 봇 ---

var _plan := Vector2.ZERO      # 걷는 쪽. 가만히 서 있을 때는 ZERO
var _plan_t := 0.0
var _fate := {}                # 눈뭉치 → 보고 비킬지
var _roll_t := 0.0
var _act_t := 0.0
var _hold := 0.0               # 누르고 있을 남은 시간
var _seen := 0.0               # 겨눈 상대가 멈춰 있는 것을 본 시간
var _react := 0.3
var _itch := 1.5               # 이만큼 못 던졌으면 움직이는 사람에게라도 던집니다


## 사람처럼 하는 봇. 옆으로 걷다가 가끔 멈춰 서고, 상대가 멈춘 것을 보면 조금 뒤에 던지며, 못 참고 아무 때나 던지기도 합니다. 날아오는 것은 slip 의 몫만큼 놓칩니다.
## slip 이 0 이면 멈춰 서지 않고, 움직이는 사람에게 헛되이 던지지 않습니다(다 읽고 피하는 사람).
func _play(dt: float) -> Vector2:
	var me := _fight.hero
	_plan_t -= dt
	_roll_t -= dt
	_act_t -= dt
	_itch -= dt
	if me.state == "frozen":
		if _act_t <= 0.0:
			_act_t = 0.16
			me.press()
			me.let_go()
		return Vector2.ZERO
	if _hold > 0.0:
		_hold -= dt
		if _hold <= 0.0:
			me.let_go()
	var foe := me.mark
	var dodge := _dodge(me)
	if dodge != Vector2.ZERO:
		return dodge
	if foe == null:
		return Vector2.ZERO
	var pal := me.mate()
	if pal.state == "frozen" and me.state in ["free", "brush"]:      # 토비를 구하러 갑니다
		_hold = 0.0
		var to := pal.who.position - me.who.position
		return Vector2.ZERO if Rules.span(to) < Rules.SNOW.brush_near + 14.0 else to.normalized()
	var far := Rules.span(foe.who.position - me.who.position)
	_seen = _seen + dt if foe.still() and foe.state != "toss" else 0.0
	if _seen == 0.0:
		_react = randf_range(0.2, 0.26) if _slip <= 0.0 else randf_range(0.22, 0.42)
	if _act_t <= 0.0 and me.state == "free" and _hold <= 0.0:
		if me.hands == 0:
			_act_t = 0.1
			me.press()
			me.let_go()
		elif far < 640.0 and (_seen > _react or _slip > 0.0 and _itch <= 0.0):
			_act_t = randf_range(0.24, 0.34)
			_itch = randf_range(0.8, 1.9)
			me.press()
			_hold = 0.76 if foe.state in ["scoop", "brush"] and foe.t < 0.3 or _slip > 0.0 and randf() < 0.10 else 0.07      # 오래 멈춰 있을 사람에게는 크게 뭉쳐 던집니다
	if _plan_t <= 0.0:
		_plan_t = randf_range(0.5, 1.1)
		if _slip > 0.0 and randf() < 0.22:
			_plan_t = randf_range(0.3, 0.7)
			_plan = Vector2.ZERO
			return _plan
		var toward := Rules.ground(foe.who.position - me.who.position).normalized()
		var side := toward.orthogonal() * (1.0 if randf() < 0.5 else -1.0)
		var pull := 0.9 if far > 420.0 else -0.9 if far < 240.0 else 0.0
		var way := (side + toward * pull).normalized()
		if not _fight.inside(me.who.position + Rules.screen(way * 170.0), 40.0):
			way = (-side + toward * 0.6).normalized()
		_plan = Rules.screen(way).normalized()
	return _plan


## 날아오는 것을 보고 비킬 쪽. 늦었으면 구릅니다.
func _dodge(me: SnowHero) -> Vector2:
	for ball in _fight.balls:
		if ball.thrower == null or ball.thrower.team == 0:
			continue
		if not _fate.has(ball):
			_fate[ball] = randf() >= _slip
		if not _fate[ball] or ball.t < 0.20:      # 던지는 것을 보고 움직이기까지
			continue
		var off := Rules.ground(me.who.position - ball.position)
		var speed := ball.velocity()
		var when := off.dot(speed) / maxf(speed.length_squared(), 1.0)
		if when < 0.0 or when > 0.7 or (off - speed * when).length() > 64.0:
			continue
		var side := speed.normalized().orthogonal()
		if side.dot(off) < 0.0:
			side = -side
		if when < 0.16 and _roll_t <= 0.0:
			_roll_t = 0.7
			_move = Rules.screen(side).normalized()
			me.roll()
		return Rules.screen(side).normalized()
	return Vector2.ZERO


# --- 재기 ---

func _bout(number: int) -> String:
	seed(number)
	_fate.clear()
	_hold = 0.0
	_act_t = 0.0
	_plan_t = 0.0
	_fight.open("one")
	_mind = _play
	var last := [""]
	_fight.ended.connect(func(end: String) -> void: last[0] = end, CONNECT_ONE_SHOT)
	var t := 0.0
	while last[0] == "" and t < 240.0:
		await get_tree().process_frame
		t += 1.0 / 60.0
	return last[0]


func _part_measure() -> void:
	var wins := 0
	var total := {"sec": 0.0, "clash": 0, "blocked": 0}
	var fates := {"at": 0, "hit": 0, "clash": 0, "bank": 0, "miss": 0, "still": 0}
	var folk := {}
	for i in _tries:
		var end: String = ""
		end = await _bout(_seed + i)
		var kids := _last_kids
		wins += int(end == "won")
		for key: String in total:
			total[key] += _fight.tally[key]
		for key: String in fates:
			fates[key] += _fight.fates[key]
		for kid: SnowKid in kids:
			var row: Dictionary = folk.get_or_add(kid.id, {"thrown": 0, "hit": 0, "moving": 0, "taken": 0, "frozen": 0, "freed": 0})
			for key: String in row:
				row[key] += kid.tally[key]
		if _trace:
			print("  판 %d: %s %.0f초, 공중 %d, 둔덕 %d, 모루가 맞은 눈 %d" % [_seed + i, end, _fight.tally.sec, _fight.tally.clash, _fight.tally.blocked, (kids[0] as SnowKid).tally.taken])
	print("눈싸움 slip %.2f: %d판에 %d 이김, 평균 %.0f초, 공중에서 %.1f번, 둔덕에 %.1f번" % [_slip, _tries, wins, total.sec / _tries, float(total.clash) / _tries, float(total.blocked) / _tries])
	print("  모루를 겨눈 것 %.1f: 맞음 %.1f(멈춰 있다가 %.1f), 공중 %.1f, 둔덕 %.1f, 빗나감 %.1f" % [float(fates.at) / _tries, float(fates.hit) / _tries, float(fates.still) / _tries, float(fates.clash) / _tries, float(fates.bank) / _tries, float(fates.miss) / _tries])
	for id: String in folk:
		var row: Dictionary = folk[id]
		print("  %s: 던짐 %.1f, 맞힘 %.1f (%d%%), 그 가운데 움직이던 사람 %d%%, 맞은 눈 %.1f, 눈사람 %.1f, 풀려남 %.1f" % [id, float(row.thrown) / _tries, float(row.hit) / _tries, 100 * row.hit / maxi(row.thrown, 1), 100 * row.moving / maxi(row.hit, 1), float(row.taken) / _tries, float(row.frozen) / _tries, float(row.freed) / _tries])


var _last_kids: Array = []


func _process(_dt: float) -> void:
	if _fight and not _fight.kids.is_empty():
		_last_kids = _fight.kids.duplicate()


# --- 찍기 ---

func _roll() -> void:
	seed(_seed)
	_fight.open("one")
	world._camera.position = _fight.middle()
	_mind = _play
	var t := 0.0
	var next := 0.0
	var count := 0
	while t < _sec:
		await get_tree().process_frame
		t += 1.0 / 60.0
		if t >= next:
			next += _every
			_snap("f_%04d" % count)
			count += 1


func _snap(label: String) -> void:
	if _shots != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(_shots.path_join(label + ".png"))


func _check(what: String, good: bool) -> void:
	print(("  맞음 " if good else "  틀림 ") + what)
	_failed += 0 if good else 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
