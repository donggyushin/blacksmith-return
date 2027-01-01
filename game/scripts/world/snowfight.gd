class_name Snowfight
extends Node
## 넷째 날의 눈싸움 한 판: 모루와 토비가 한편, 리드와 에일라가 한편입니다. 맞을수록 눈이 쌓이다가 눈사람이 되고, 한 편의 둘이 함께 눈사람이면 그 편이 집니다.
## 사람마다의 몸짓과 머리는 actors/snow_kid.gd(공통), snow_hero.gd(모루), snow_mind.gd(나머지 셋), 눈뭉치는 snowball.gd, 둔덕은 snow_bank.gd 이고 값은 rules.gd 의 SNOW, SNOW_FOLK 입니다.
##
## 맵 json: "snowfight": [{"id": "one", "field": [x, y, 너비, 높이], "ours": [[모루], [토비]], "theirs": [[리드], [에일라]], "banks": [[x, y, 그림], ...]}, ...]
## 장면에서 쓰기: var end: String = await world.snowfight.play("one")      → "won", "lost", "draw"
## 해 보기: godot --path game -- --map=<맵> --both --snow=one      끝나면 Q 로 한 판 더 합니다.

signal ended(end: String)

const EDGE := 14.0        # 판의 끝에서 이만큼 안쪽까지 걷습니다
const SLOW := 0.9         # 끝나는 순간을 천천히 보이는 시간
const SHOW := 2.4         # 끝난 모습을 보이는 시간
const FLOAT := 0.34       # 카메라가 판의 한가운데에서 모루 쪽으로 따라가는 몫
## 사람마다 그때 하는 말. 한 사람이 같은 말을 거듭하지 않게 돌아가며 나옵니다.
const LINES := {
	"reed": {"hit": ["빈틈!", "어이쿠, 손이 미끄러졌네."], "hurt": ["치사하게!", "이 녀석이!"], "dodge": ["바람이야, 바람!", "느려, 느려!"], "won": ["봤지?"]},
	"elf": {"hit": ["죄송해요!", "맞았다!"], "hurt": ["앗, 차가워!"], "won": ["이겼어요!"]},
	"priest": {"hit": ["맞았습니다! 맞았어요!"], "hurt": ["으앗!"], "rescue": ["모루 님! 지금 갑니다!"], "won": ["이겼습니다! 저희가요!"]},
	"hero": {"hit": ["받아라!"], "hurt": ["치사해!"], "frozen": ["토비 님!"], "won": ["이겼다!"]},
}
const QUIET := 2.6        # 한 사람이 말한 뒤 다시 말하기까지
## 땅(first_snow)이 올 때까지 쓰는 임시 판. 맵 json 에 snowfight 가 없는 맵에서 `--snow=one` 을 적으면 씁니다.
const TRIAL := {
	"flower_pass": [{"id": "one", "field": [2648, 3470, 1740, 960], "ours": [[2900, 3980], [2830, 3780]], "theirs": [[4130, 3800], [4200, 4040]],
		"banks": [[3150, 3750, "snow_bank_b"], [3080, 4130, "snow_bank_a"], [3890, 3730, "snow_bank_a"], [3960, 4150, "snow_bank_b"]]}],
}

var world: Fight
var kids: Array[SnowKid] = []
var hero: SnowHero
var balls: Array[Snowball] = []
var banks: Array[SnowBank] = []
var clock := 0.0
## 이 판의 셈(시험이 읽음): 공중에서 부딪힌 수, 둔덕에 막힌 수, 걸린 시간.
var tally := {"clash": 0, "blocked": 0, "sec": 0.0}
## 모루를 겨눈 눈뭉치가 어떻게 됐는지(시험이 읽음).
var fates := {"at": 0, "hit": 0, "clash": 0, "bank": 0, "miss": 0, "still": 0}
var _rows: Array = []
var _row := {}
var _area := Rect2()
var _end := ""
var _end_t := 0.0
var _said := {}
var _turn := {}
var _marks := Node2D.new()
var _armed := ""          # 판이 끝나면 도로 들 무기
var _again := false       # 해 보기: 끝나면 한 판 더


func setup(rows: Array) -> void:
	_rows = rows
	_marks.draw.connect(_paint_floor)
	world.floor_layer().add_child(_marks)


## 손으로 해 보거나 시험하려고 맵을 열자마자 시작할 판(`--snow=one`). 적지 않았으면 "".
static func asked() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--snow="):
			return arg.trim_prefix("--snow=")
	return ""


## 이 맵의 판들. 해 보기로 연 맵에서는 이야기와 싸움을 걷어 내고 눈싸움만 남깁니다.
static func rows_of(map: String, data: Dictionary) -> Array:
	if asked() != "":
		for key: String in ["town", "unsheathe", "sack", "remarks", "barricade", "chapel", "guest", "camps"]:
			data.erase(key)
		data.fights = []
		data.exits = []
	return data.get("snowfight", TRIAL.get(map, []) if asked() != "" else [])


func on() -> bool:
	return not _row.is_empty()


func over() -> bool:
	return _end != ""


func middle() -> Vector2:
	return _area.get_center()


## id 의 판을 열고, 끝나면 "won", "lost", "draw" 를 돌려줍니다. 뒤에 아무도 쓰지 않아도 되게 사람들은 그 자리에 그대로 둡니다.
func play(id: String) -> String:
	open(id)
	return await ended


func open(id: String) -> void:
	close()
	for row: Dictionary in _rows:
		if row.id == id:
			_row = row
	_area = Rect2(_row.field[0], _row.field[1], _row.field[2], _row.field[3])
	_end = ""
	_end_t = 0.0
	clock = 0.0
	tally = {"clash": 0, "blocked": 0, "sec": 0.0}
	fates = {"at": 0, "hit": 0, "clash": 0, "bank": 0, "miss": 0, "still": 0}
	_said.clear()
	var moru := world.hero
	_armed = moru.held
	if moru.sheathed == "":
		moru.sheathe()
	moru.enter("idle")
	hero = SnowHero.new()
	hero.setup(self, moru, "hero", 0, _point(_row.ours[0]))
	kids.append(hero)
	for seat: Array in [["priest", 0, _row.ours[1]], ["reed", 1, _row.theirs[0]], ["elf", 1, _row.theirs[1]]]:
		var mind := SnowMind.new()
		mind.setup(self, world.party.mate_of(seat[0]), seat[0], seat[1], _point(seat[2]))
		kids.append(mind)
	for kid in kids:
		if kid is SnowMind:
			(kid as SnowMind).begin()
	for row: Array in _row.get("banks", []):
		var bank := SnowBank.new()
		bank.setup(row[2] if row.size() > 2 else "snow_bank_b", Vector2(row[0], row[1]))
		world.people_layer().add_child(bank)
		banks.append(bank)
	world.coat.clear()
	world.hud.title("")


## 해 보기: 판을 열고, 끝나면 몇 번이고 다시 합니다.
func rehearse(id: String) -> void:
	_again = true
	open(id)
	world._camera.position = middle()


func close() -> void:
	for kid in kids:
		kid.leave()
	kids.clear()
	hero = null
	for ball in balls:
		ball.queue_free()
	balls.clear()
	for bank in banks:
		bank.queue_free()
	banks.clear()
	_row = {}
	_marks.queue_redraw()


## 맵을 처음부터 다시 할 때.
func stop() -> void:
	if on():
		close()
		world.hero.wield(_armed)


# --- 누르기 ---

## 플레이어의 누름을 받습니다(fight.gd 의 _process).
func listen(move: Vector2, aim: Vector2) -> void:
	hero.move = move
	hero.aim = aim
	if over():
		if _again and _end_t > SHOW and Input.is_action_just_pressed("attack"):
			open(_row.id)
		return
	if Input.is_action_just_pressed("roll"):
		hero.roll()
	if Input.is_action_just_pressed("attack"):
		world.hud.pressed("attack")
		hero.press()
	if not Input.is_action_pressed("attack"):
		hero.let_go()


## 플레이어가 누른 걸음을 지금 걸을 수 있는 만큼으로 줄입니다.
func steer(move: Vector2) -> Vector2:
	hero.move = move
	return Vector2.ZERO if over() else hero.steer(move)


# --- 한 장마다 ---

func step(dt: float) -> void:
	if not on():
		return
	clock += dt
	if over():
		_end_t += dt
		if _end_t - dt <= SHOW and _end_t > SHOW:
			if _again:
				world.hud.title("Q 를 누르면 한 판 더", 0.0)
			else:
				var end := _end
				world.hud.title("")
				close()
				ended.emit(end)
				return
	else:
		tally.sec = clock
	for bank in banks:
		bank.step(dt)
	for kid in kids:
		kid.step(dt)
		kid.who.position = keep(kid.who.position)
	_part()
	_fly(dt)
	for kid in kids:
		kid.pose()
	_marks.queue_redraw()


## 판의 끝과 둔덕 밖에 머물게 합니다.
func keep(at: Vector2) -> Vector2:
	for bank in banks:
		at = bank.push_out(at, 18.0)
	return at.clamp(_area.position + Vector2(EDGE, EDGE + 40.0), _area.end - Vector2(EDGE, EDGE))


func inside(at: Vector2, room: float) -> bool:
	return Rect2(_area.position + Vector2(EDGE, EDGE + 40.0), _area.size - Vector2(EDGE * 2.0, EDGE * 2.0 + 40.0)).grow(-room).has_point(at)


func in_bank(at: Vector2, body: float) -> bool:
	return banks.any(func(bank: SnowBank) -> bool: return bank.push_out(at, body) != at)


## 그 자리에 다른 사람이 서 있는지.
func taken(at: Vector2, by: SnowKid) -> bool:
	return kids.any(func(kid: SnowKid) -> bool: return kid != by and Rules.span(kid.who.position - at) < 52.0)


## from 에서 to 로 낮게 던지면 둔덕에 막히는지.
func blocked(from: Vector2, to: Vector2) -> bool:
	var far := Rules.span(to - from)
	var arc := float(Rules.SNOW.arc[0]) + far * float(Rules.SNOW.arc[1])
	for bank in banks:
		if not bank.standing():
			continue
		var x := clampf(Geometry2D.get_closest_point_to_segment(Rules.ground(bank.position - from), Vector2.ZERO, Rules.ground(to - from)).length() / maxf(far, 1.0), 0.0, 1.0)
		if bank.stops(from, to, Snowball.height(x, arc)):
			return true
	return false


## 사람끼리 겹치지 않게 밀어냅니다.
func _part() -> void:
	for i in kids.size():
		for j in range(i + 1, kids.size()):
			var a := kids[i]
			var b := kids[j]
			var off := Rules.ground(b.who.position - a.who.position)
			var need := 46.0
			if off.length() >= need or off == Vector2.ZERO:
				continue
			var push := Rules.screen(off.normalized() * (need - off.length()))
			if a.still() and not b.still():
				b.who.position += push
			elif b.still() and not a.still():
				a.who.position -= push
			else:
				a.who.position -= push * 0.5
				b.who.position += push * 0.5


## hand 는 공이 손을 떠나는 자리(맵)입니다.
func launch(by: SnowKid, at: Vector2, aim: Vector2, big: bool, lob: bool, hand: Vector2) -> void:
	var ball := Snowball.new()
	world.people_layer().add_child(ball)
	ball.fling(by, at, aim, big, lob, hand)
	ball.target = (by as SnowMind).foe if by is SnowMind else (by as SnowHero).mark
	balls.append(ball)
	fates.at += int(ball.target == hero)


func _fly(dt: float) -> void:
	for ball in balls:
		ball.step(dt)
	for i in balls.size():
		for j in range(i + 1, balls.size()):
			_clash(balls[i], balls[j])
	for ball: Snowball in balls.duplicate():
		if ball.thrower == null:
			_drop(ball)
		elif _hits_bank(ball) or _hits_someone(ball):
			_drop(ball)
		elif ball.high <= 0.0 or ball.t > 4.0:
			fates.miss += int(ball.target == hero)
			burst(ball.position, 0.0, Rules.screen(ball.velocity()).normalized(), 12 if ball.big else 5, 0.42)
			if ball.big:
				Sound.play("snow_hit_small", -14.0, 0.15)
			_drop(ball)


func _drop(ball: Snowball) -> void:
	balls.erase(ball)
	ball.queue_free()


## 마주 오는 두 눈뭉치가 공중에서 부딪히면 둘 다 터집니다.
func _clash(a: Snowball, b: Snowball) -> void:
	if a.thrower == null or b.thrower == null or a.thrower.team == b.thrower.team:
		return
	var off := Rules.ground(b.was - a.was)
	var go := Rules.ground((b.position - b.was) - (a.position - a.was))
	var when := clampf(-off.dot(go) / maxf(go.length_squared(), 0.001), 0.0, 1.0)
	if (off + go * when).length() > float(Rules.SNOW.clash) + (14.0 if a.big or b.big else 0.0) or absf(a.high - b.high) > 70.0:
		return
	var at := a.was.lerp(a.position, when).lerp(b.was.lerp(b.position, when), 0.5)
	var high := (a.high + b.high) * 0.5
	tally.clash += 1
	fates.clash += int(a.target == hero) + int(b.target == hero)
	burst(at, high, Vector2.ZERO, 30, 0.95)
	world.puff(at + Vector2(0, -high), 0.8, SnowArt.SHADE)
	Sound.play("snow_hit_small", -4.0, 0.05)
	Sound.play("snow_hit_big", -13.0, 0.05)
	if a.thrower == hero or b.thrower == hero:
		world.freeze(0.045)
		world.shake(3.0)
	a.thrower = null
	b.thrower = null


func _hits_bank(ball: Snowball) -> bool:
	for bank in banks:
		if bank.stops(ball.was, ball.position, ball.high, 12.0 if ball.big else 6.0):
			tally.blocked += 1
			fates.bank += int(ball.target == hero)
			var fell := bank.struck(3 if ball.big else 1)
			burst(ball.position, maxf(ball.high, 20.0), -Rules.screen(ball.velocity()).normalized(), 34 if fell else 16, 0.9 if fell else 0.6)
			Sound.play("snow_hit_big" if fell or ball.big else "snow_hit_small", -8.0, 0.12)
			if fell:
				world.puff(bank.position + Vector2(0, -30), 1.0, SnowArt.BASE)
			return true
	return false


func _hits_someone(ball: Snowball) -> bool:
	if ball.high > float(Rules.SNOW.tall):
		return false
	var reach: float = Rules.SNOW.big_reach if ball.big else Rules.SNOW.reach
	for kid in kids:
		if kid.team == ball.thrower.team or kid.ducking():
			continue
		var at := Rules.ground(kid.who.position)
		if Geometry2D.get_closest_point_to_segment(at, Rules.ground(ball.was), Rules.ground(ball.position)).distance_to(at) > reach:
			continue
		_land(ball, kid)
		return true
	return false


func _land(ball: Snowball, kid: SnowKid) -> void:
	var still := kid.still()
	fates.hit += int(ball.target == hero and kid == hero)
	fates.still += int(ball.target == hero and kid == hero and still)
	var much := 0 if over() else kid.take(ball)
	var way := Rules.screen(ball.velocity()).normalized()
	var mine := ball.thrower == hero or kid == hero
	burst(kid.who.position, ball.high, way, 34 if ball.big else 18, 1.0 if ball.big else 0.7)
	Sound.play("snow_hit_big" if ball.big else "snow_hit_small", (-3.0 if mine else -9.0) - (0.0 if much > 0 else 5.0), 0.1)
	if much == 0:
		return
	kid.who.set("_flash", 0.8)
	ball.thrower.tally.hit += 1
	if not still:
		ball.thrower.tally.moving += 1
	if mine:
		world.freeze(0.075 if ball.big else 0.035)
		world.shake(6.5 if ball.big else 2.6)
	if ball.big:
		world.puff(kid.who.position + Vector2(0, -60), 0.9, SnowArt.BASE)
	if over():
		return
	say(ball.thrower, "hit", 0.34 if kid == hero else 0.2, kid)
	say(kid, "hurt", 0.25)


## 눈이 부서져 흩어집니다.
func burst(at: Vector2, high: float, way: Vector2, count: int, power: float) -> void:
	world.splash(at + Vector2(0, -high), way, count, power, SnowArt.BURST)


## 눈사람이 됐습니다. 한 편의 둘이 모두 눈사람이면 끝입니다.
func froze(kid: SnowKid) -> void:
	Sound.play("snow_hit_big", -2.0, 0.02)
	Sound.play("boing", -12.0)
	burst(kid.who.position, 60.0, Vector2.ZERO, 34, 0.9)
	world.shake(5.0)
	var other := kid.mate()
	if other and other.state == "frozen":
		_finish("lost" if kid.team == 0 else "won")
	elif kid == hero:
		say(kid, "frozen", 1.0)


func _finish(end: String) -> void:
	_end = end
	_end_t = 0.0
	world.freeze(0.16)
	world.shake(9.0)
	for kid in kids:
		kid.won = (kid.team == 0) == (end == "won") and end != "draw"
		kid.enter("done")
		if kid.won:
			say(kid, "won", 1.0)
	world.hud.title({"won": "이겼습니다!", "lost": "졌습니다", "draw": "비겼습니다"}[end], 0.0)


## 그때의 말을 chance 의 확률로 합니다.
func say(kid: SnowKid, what: String, chance: float, _to: SnowKid = null) -> void:
	if clock < _said.get(kid, -9.0) or randf() > chance or not LINES[kid.id].has(what):
		return
	var lines: Array = LINES[kid.id][what]
	var key := kid.id + what
	_turn[key] = _turn.get(key, randi() % lines.size()) + 1
	_said[kid] = clock + QUIET
	world.speech.say(kid.who, lines[_turn[key] % lines.size()], 0.0, 1.1)


# --- 보기 ---

## 카메라가 볼 자리. 판이 거의 한 화면이라, 한가운데에 두고 모루 쪽으로 조금만 따라갑니다.
func view(look: Vector2) -> Vector2:
	return middle().lerp(look, FLOAT) if on() else look


func _paint_floor() -> void:
	if not on():
		return
	# 발로 그어 놓은 금. 이 너머로는 나가지 않습니다
	var line := Color(0.35, 0.45, 0.72, 0.40)
	for row: Array in [[_area.position, Vector2(_area.size.x, 0)], [_area.position + Vector2(0, _area.size.y), Vector2(_area.size.x, 0)], [_area.position, Vector2(0, _area.size.y)], [_area.position + Vector2(_area.size.x, 0), Vector2(0, _area.size.y)]]:
		var length: float = row[1].length()
		var way: Vector2 = row[1].normalized()
		var at := 0.0
		while at < length:
			_marks.draw_rect(Rect2(((row[0] + way * at) / 2.0).round() * 2.0, (way * 26.0).abs() + Vector2(4, 4)), line)
			at += 44.0
	for kid in kids:
		if kid is SnowMind and kid.id == "elf" and kid.state == "wind":      # 에일라가 겨눈 자리
			var mind := kid as SnowMind
			var x := clampf(kid.t / mind._windup(), 0.0, 1.0)
			_ring(mind.aim, lerpf(58.0, 26.0, x), Color(0.25, 0.62, 0.95, 0.30 + 0.45 * x))
	for ball in balls:
		if ball.lobbed:      # 높이 뜬 것이 떨어질 자리
			var x := clampf(ball.t / ball.sec, 0.0, 1.0)
			_marks.draw_set_transform(ball.to, 0.0, Vector2(1.0, 0.5))
			_marks.draw_circle(Vector2.ZERO, lerpf(12.0, 30.0, x), Color(0.12, 0.18, 0.42, 0.20 + 0.25 * x))
			_marks.draw_set_transform(Vector2.ZERO)
	if hero and hero.mark and not over():
		_ring(hero.mark.who.position, 38.0, Color(1.0, 0.78, 0.30, 0.85 if hero.state == "hold" else 0.45))


func _ring(at: Vector2, half: float, color: Color) -> void:
	var count := 20
	for i in count:
		if i % 2 == 0:
			var spot := at + Vector2.from_angle(TAU * i / count + clock * 0.6) * Vector2(half, half * 0.5)
			_marks.draw_rect(Rect2((spot / 2.0).round() * 2.0 - Vector2(2, 2), Vector2(6, 4)), color)


static func _point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])
