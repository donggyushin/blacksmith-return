extends Stage
## 눈보라의 고개(맵 blizzard_pass)에만 있는 일입니다: 북쪽 길의 다섯째 날. 숨 쉬는 눈보라를 켜고 끄고, 날아간 담요로 갈 길을 보이고, 눈사람이 된 주인공을 마지막으로 바람을 피한 자리까지 굴려 보냅니다.
## 바람의 규칙은 gale.gd, 그 모습은 gale_view.gd, 담요는 spare_blanket.gd, 곰이 나오는 장면은 bear_scene.gd 에 있습니다. 대사와 차례와 자리는 tools/art/blizzard_pass_story.py 의 표에 있습니다.

const SHEETS := [BearScene.SHEETS, {"count 1": ["priest/wave"], "sniff": ["hero_great/hurt"], "fold": ["priest/spread"]}]
const BALL := preload("res://assets/props/snowball_moru.png")
const AHEAD := 200.0                   # 담요는 늘 주인공보다 이만큼(바닥의 px) 앞에 있는 자리에 걸려 있습니다
const FLIGHT := 1.85                   # 담요가 다음 자리까지 날아가는 시간. 들숨(Rules.GALE 의 in) 안에 닿습니다
const LAST := 1.0                      # 들숨이 이보다 적게 남았으면(초) 날아가지 않고 다음 들숨을 기다립니다
const PACK_EARLY := 300.0              # 토비의 짐은 마지막 바위의 뒤에서부터 부를 수 있습니다(비탈이 시작되는 데보다 이만큼 앞. 바닥의 px)
const HEAT := 14.0                     # 눈보라 속에서 식은 대검이 도로 달아오르기까지(초). W 를 누르면 몸에 쌓인 눈이 단번에 녹습니다
const FIRST := 0.3                     # 바람 속으로 이만큼(0~1) 들어서면 첫 날숨이 옵니다
const COUNTS := [2, 4, 3, 5]           # 토비가 사람을 세며 드는 손(wave 의 장): 하나, 둘, 셋, 그리고 갈 데 없는 넷째
const ROWS := {"hero": 30.0, "reed": 112.0, "priest": 232.0}      # 담요를 펴는 동안 바위의 뒤에 늘어서는 자리(바위의 가장자리에서. 바닥의 px)
const ROLL := {"speed": 950.0, "least": 0.55, "most": 1.5, "round": 46.0, "hop": 15.0, "lie": 0.45, "rise": 0.07}      # 눈사람: 구르는 빠르기(바닥의 px/초)와 시간의 범위, 눈덩이의 반지름, 튀는 높이, 누워 있는 시간, 일어나는 한 장의 시간

## 눈사람이 된 횟수(시험이 봅니다).
var tumbles := 0
var _rocks: Array[Prop] = []           # 바람막이 바위들. 길목에서 가까운 것부터
var _offered := false                  # 토비가 제 짐 뒤로 오라고 했는지. 그때부터 E 로 부릅니다
var _leaned := false                   # 지금 버티는 동안에 할 말을 했는지
var _bear := BearScene.new()
var _blanket := SpareBlanket.new()
var _hooks: Array[Array] = []          # 담요가 차례로 걸리는 자리들 [걸리는 점, 그 물건의 발]
var _hook := -1                        # 지금 걸린 자리. -1 이면 아직 토비에게 있습니다
var _landed := false                   # 언덕 꼭대기에 걸렸고 주인공이 바람 밖으로 나왔는지
var _haven := Vector2.ZERO             # 마지막으로 바람을 피한 자리
var _best := INF                       # 바람을 피한 자리 가운데 언덕에 가장 가까운 것까지의 거리
var _tumble := {}                      # 굴러 내려가는 중 {"from", "to", "long", "t", "hit": 부딪힌 뒤의 시간(음수면 아직), "puff"}
var _ball := Node2D.new()
var _round := Sprite2D.new()


func setup() -> void:
	_bear.setup(self)
	for row: Array in world._data.town.hooks:
		_hooks.append([Vector2(row[0], row[1]), Vector2(row[2], row[3])])
	world.gale.carry(_blanket)
	world.gale.buried.connect(_bury)
	world.gale.turned.connect(_on_turn)
	_ball.visible = false
	_ball.draw.connect(func() -> void:      # 눈덩이의 그림자
		_ball.draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.42))
		_ball.draw_circle(Vector2.ZERO, ROLL.round, Color("3a427655")))
	_round.texture = BALL
	_ball.add_child(_round)
	world.people_layer().add_child(_ball)


func enter() -> void:
	halt()
	_bear.enter()
	_stop_rolling()
	_hook = -1
	_landed = false
	_haven = world.hero.position
	_best = INF
	_blanket.visible = false
	world.party.calls_pack = false
	_offered = town.did("open")
	_leaned = false
	_rocks.assign(world.gale.rocks().filter(func(rock: Prop) -> bool: return _far(rock.position) > float(world._data.gale.climb[1]) - 200.0))
	_rocks.sort_custom(func(a: Prop, b: Prop) -> bool: return _far(a.position) > _far(b.position))
	var blowing := not town.did("whale")
	world.gale.stay = ""
	world.gale.breathe(blowing)
	if blowing:
		world.hero.warm(1.0)
		world.gale.begin("rest")      # 이어 하자마자 날숨을 맞지 않게, 들숨부터 시작합니다
		if town.did("wall") and not town.did("breath"):
			_hold_breath()
		if town.did("sneeze"):      # 비탈을 건너다가 껐다 켰습니다. 담요는 아직 길 위에 있습니다
			_hook = _next_hook()
			_blanket.hang(_hooks[_hook][0])


func act(what: String, run: int) -> bool:
	if what.begins_with("bear "):
		return await _bear.act(what.trim_prefix("bear "), run)
	var gale := world.gale
	match what:
		"count 1", "count 2", "count 3", "count 4":
			hold_frame("priest", "wave", COUNTS[int(what[-1]) - 1])
		"gust":      # 바람이 먼저 몸을 칩니다
			return await town.wait(0.45, run, true)
		"inhale":
			return await town.until(func() -> bool: return gale.beat == "in", 12.0, run) and await town.wait(0.5, run, true)
		"go":
			gale.let_go()
		"huddle":
			return await _huddle(run)
		"sniff":
			world.hero.facing = Vector2.DOWN
			hold_frame("hero", "hurt", 0)
			Sound.play("sniffle", -4.0)
		"achoo":
			_achoo()
		"fold":
			town.folk.priest.facing = Vector2.DOWN
			hold_frame("priest", "spread", 0)
			Sound.play("cloth_wipe", -9.0)
		"spread":
			return await _spread(run)
		"chase":      # 셋이 담요를 좇고, 날아간 담요가 다음 바위에 걸리는 것까지 보입니다
			var to: Vector2 = _hooks[_hook][0]
			town.act_out("priest", "")
			for id: String in ROWS:
				town.who(id).facing = (to - town.who(id).position).normalized()
			town.look(to + Vector2(360, 220), 1.0, 0.84)
			return await town.wait(0.45, run, true)
		"offer":
			_offered = true
			gale.let_go(0.3)
		"steady":
			gale.let_go(1.0)
	return true


func finished(id: String) -> void:
	match id:
		"wall":
			_hold_breath()
		"sneeze":
			world.gale.let_go()


func key(action: String) -> bool:
	if _bear.key(action):
		return true
	if action == "skill_2" and world.party.calls_pack:      # 바위가 없는 비탈에서는 토비의 짐 뒤에 숨습니다
		world.party.brace(world.gale.source - world.hero.position)
		return true
	return false


## 돌 틈에 꽂아 둔 불의 대검을 켜고 끕니다(bear_scene.gd 도 부름).
func sword(_on: bool) -> void:
	pass


func step(dt: float) -> void:
	_run_flows(dt)
	_bear.step(dt)
	_blanket.step(dt, world.gale.power)
	if _bear.visible:      # 언덕이 일어섭니다. 이제부터 담요는 곰의 등에 걸려 있습니다
		_blanket.visible = false
	if world.halted() or not world.gale.breathing():
		return
	var hero := world.hero
	var deep := world.gale.reach(hero.position)
	_keep_pace(deep)
	world.party.calls_pack = _offered and not world.over and _tumble.is_empty() and deep > 0.1 and _far(hero.position) < float(world._data.gale.climb[1]) + PACK_EARLY
	if deep > 0.2:
		hero.warm(dt / HEAT)
	if not _tumble.is_empty():
		_roll_on(dt)
		return
	if deep < 0.05 or world.gale.hidden(hero.position):
		_haven = hero.position
		if _far(_haven) < _best - 300.0:      # 새 바위에 닿았습니다
			_best = _far(_haven)
			world.gale.tumbled = 0
	_chase()
	if not _landed and _hook == _hooks.size() - 1 and not _blanket.flying() and deep < 0.1:      # 언덕에 닿아 바람 밖으로 나왔습니다
		_landed = true
		_bear.act("drape", 0)
		town.cue("there")


# --- 첫 숨들: 말과 바람을 맞춥니다 ---

## 첫 날숨은 바람 속으로 들어서야 옵니다.
func _hold_breath() -> void:
	world.gale.stay = "rest"
	world.gale.begin("rest")


func _on_turn(beat: String) -> void:
	if world.over or world.passage.busy or not town.did("wall"):
		return
	if beat == "out" and town.quiet():      # 하던 말이 남았으면 처음부터 다시 하지 않습니다
		town.cue("out")
	elif beat == "hold" and town.did("sneeze") and not town.did("open") and _bare():      # 숨을 데가 없는 비탈에서 첫 낌새가 왔습니다
		world.gale.stay = "hold"
		town.cue("bare")


## 바위가 없는 비탈의 트인 데에 있는지.
func _bare() -> bool:
	var at := world.hero.position
	return _tumble.is_empty() and world.gale.reach(at) > 0.1 and _far(at) < float(world._data.gale.climb[1]) and not world.gale.hidden(at)


## 그 바위(길목에서 몇째)를 지나쳐 언덕에 더 가까이 왔는지.
func _past(rock: int) -> bool:
	return _far(world.hero.position) < _far(_rocks[rock].position) - 120.0


func _keep_pace(deep: float) -> void:
	var gale := world.gale
	if gale.stay == "rest" and deep > FIRST:
		gale.stay = "in"      # 첫 들숨은 "들이쉴 때 뛰자."까지 이어집니다
		gale.begin("hold")
	elif gale.stay == "in" and not world.over and _past(1):      # 말을 다 듣지 않고 앞서 달립니다
		gale.let_go(0.3)
	if town.did("breath") and not town.did("sneeze") and town.quiet() and not world.over and _tumble.is_empty():
		if _past(1) or (gale.hidden(world.hero.position) and _near_rock() != _rocks[0]):
			town.cue("sneeze")
	var held := world.party.braced() != Vector2.INF
	if held and not _leaned and gale.power > 0.6:      # 셋이 짐 뒤에 붙은 채 조금씩 밀립니다
		_leaned = true
		if town.did("slip_more"):
			world.party.shout(world.party.mate_of("priest"), "brace", FellowPriest.CRIES.brace, 2.0)
		else:
			if not town.did("slip"):
				gale.stay = "out"
			town.cue("slip")
	elif not held:
		_leaned = false


func _near_rock() -> Prop:
	var at := world.hero.position
	return _rocks.reduce(func(best: Prop, rock: Prop) -> Prop: return rock if Rules.span(rock.position - at) < Rules.span(best.position - at) else best)


## 셋이 곁의 바위 뒤에 늘어섭니다. 이야기하는 동안 둘레에서 날숨이 몰아칩니다.
func _huddle(run: int) -> bool:
	var gale := world.gale
	gale.stay = "out"
	if not gale.beat in ["hold", "out"]:
		gale.begin("hold")
	var rock := _near_rock()
	var way: Vector2 = gale.lee_of(rock).way
	for id: String in ROWS:
		town.send(id, world.settle(rock.position + Rules.screen(way * (rock.radius + float(ROWS[id]))), true), Vector2.RIGHT if id == "hero" else Vector2.LEFT, 230.0)
	town.look(rock.position + Rules.screen(way * (rock.radius + 110.0)) + Vector2(0, -60), 0.8, 1.04)
	return await town.until(func() -> bool: return town.arrived() and gale.beat == "out", 4.0, run) and await town.wait(0.5, run)


func _achoo() -> void:
	var hero := world.hero
	town.act_out("hero", "")
	hero.hop()
	world.coat.shake(hero)
	world.splash(hero.position + Vector2(0, -70), Vector2.DOWN, 22, 0.9, SnowArt.BURST)
	world.shake(3.0)
	Sound.play("sneeze" if Sound.has("sneeze") else "snow_hit_small", 0.0)
	for id: String in ["reed", "priest"]:
		town.folk[id].leap(town.folk[id].position, Callable(), 14.0, 0.24)


## 토비가 담요를 활짝 펴자 바람이 멎었다가, 들숨이 담요를 낚아챕니다.
func _spread(run: int) -> bool:
	var gale := world.gale
	var toby := town.who("priest")
	hold_frame("priest", "spread", 1)
	Sound.play("cloth_wipe", -2.0)
	gale.stay = "in"
	gale.begin("rest")
	if not await town.until(func() -> bool: return gale.beat == "in", 2.0, run) or not await town.wait(0.3, run, true):
		return false
	hold_frame("priest", "spread", 2)
	_hook = _next_hook()
	_blanket.hang(toby.position + Vector2(-82, -116))
	_blanket.fly(_hooks[_hook][0], 2.6)
	town.look(toby.position + Vector2(-150, -90), 0.9, 1.0)
	return await town.wait(0.6, run, true)


# --- 날아가는 담요 ---

## 바람이 나오는 언덕까지의 거리(바닥의 px).
func _far(at: Vector2) -> float:
	return Rules.span(at - world.gale.source)


## 주인공보다 앞에 있는 가장 가까운 자리.
func _next_hook() -> int:
	var far := _far(world.hero.position) - AHEAD
	for i in _hooks.size():
		if _far(_hooks[i][1]) < far:
			return i
	return _hooks.size() - 1


## 들숨이 부는 동안 주인공이 담요에 닿으려 하면, 담요가 다음 자리로 날아갑니다.
func _chase() -> void:
	if world.gale.left("in") < LAST or world.over or _blanket.flying() or not town.did("sneeze"):
		return
	var next := _next_hook()
	if next <= _hook:
		return
	_hook = next
	_blanket.fly(_hooks[next][0], FLIGHT)


# --- 눈사람 ---

## 눈이 다 쌓여 눈덩이가 되었습니다. 마지막으로 바람을 피한 자리까지 굴러 내려갑니다.
func _bury() -> void:
	if not _tumble.is_empty() or world.over:
		return
	tumbles += 1
	world.gale.tumbled += 1
	var hero := world.hero
	_tumble = {"from": hero.position, "to": _haven, "long": clampf(Rules.span(_haven - hero.position) / float(ROLL.speed), ROLL.least, ROLL.most), "t": 0.0, "hit": -1.0, "puff": 0.0}
	hero.enter("idle")
	hero.staged = "idle"
	hero.visible = false
	_ball.visible = true
	_ball.position = hero.position
	world.splash(hero.position + Vector2(0, -60), Vector2.UP, 16, 0.7, SnowArt.BURST)
	Sound.play("snow_slide", 0.0)


func _roll_on(dt: float) -> void:
	var hero := world.hero
	if _tumble.hit >= 0.0:
		_tumble.hit += dt
		var last := maxi(hero.figure.row_frames("down", hero.facing), 1) - 1
		hero.staged_frame = last - maxi(int((_tumble.hit - float(ROLL.lie)) / float(ROLL.rise)), 0)
		if hero.staged_frame < 0:
			_stop_rolling()
		return
	_tumble.t += dt
	var x := minf(_tumble.t / _tumble.long, 1.0)
	var was := hero.position
	hero.position = (_tumble.from as Vector2).lerp(_tumble.to, x * x * (1.5 - 0.5 * x))      # 차츰 빨라집니다
	var gone := Rules.span(hero.position - (_tumble.from as Vector2))
	_ball.position = hero.position
	_round.rotation = snappedf(gone / float(ROLL.round), PI / 8.0) * (-1.0 if _tumble.to.x < _tumble.from.x else 1.0)
	_round.position.y = -float(ROLL.round) - ROLL.hop * absf(sin(gone / 130.0))
	_tumble.puff -= dt
	if _tumble.puff <= 0.0:
		_tumble.puff = 0.045
		world.splash(was, Vector2((_tumble.from - _tumble.to).normalized().x, -0.5), 4, 0.6, SnowArt.BURST)
	if x >= 1.0:      # 철퍼덕. 눈덩이가 바위 뒤에서 부서집니다
		_tumble.hit = 0.0
		hero.position = world.settle(hero.position, true)
		hero.facing = Vector2.DOWN
		hero.visible = true
		hero.staged = "down"
		_ball.visible = false
		world.coat.shake(hero, 0.34)
		world.splash(hero.position + Vector2(0, -40), Vector2.UP, 44, 1.1, SnowArt.BURST)
		world.shake(7.0)
		Sound.play("snow_hit_big", -1.0)
		hero.staged_frame = maxi(hero.figure.row_frames("down", hero.facing), 1) - 1


func _stop_rolling() -> void:
	if not _tumble.is_empty():
		world.hero.staged = ""
		world.hero.visible = true
	_tumble = {}
	_ball.visible = false
