extends Stage
## 눈보라의 고개(맵 blizzard_pass)에만 있는 일입니다: 북쪽 길의 다섯째 날. 숨 쉬는 눈보라를 켜고 끄고, 날아간 담요로 갈 길을 보이고, 눈사람이 된 주인공을 마지막으로 바람을 피한 자리까지 굴려 보냅니다.
## 바람의 규칙은 gale.gd, 그 모습은 gale_view.gd, 담요는 spare_blanket.gd, 곰이 나오는 장면은 bear_scene.gd 에 있습니다. 대사와 차례와 자리는 tools/art/blizzard_pass_story.py 의 표에 있습니다.

const SHEETS := [BearScene.SHEETS]
const BALL := preload("res://assets/props/snowball_moru.png")
const AHEAD := 200.0                   # 담요는 늘 주인공보다 이만큼(바닥의 px) 앞에 있는 자리에 걸려 있습니다
const FLIGHT := 1.85                   # 담요가 다음 자리까지 날아가는 시간. 들숨(Rules.GALE 의 in) 안에 닿습니다
const LAST := 1.0                      # 들숨이 이보다 적게 남았으면(초) 날아가지 않고 다음 들숨을 기다립니다
const PACK_EARLY := 300.0              # 토비의 짐은 마지막 바위의 뒤에서부터 부를 수 있습니다(비탈이 시작되는 데보다 이만큼 앞. 바닥의 px)
const HEAT := 14.0                     # 눈보라 속에서 식은 대검이 도로 달아오르기까지(초). W 를 누르면 몸에 쌓인 눈이 단번에 녹습니다
const ROLL := {"speed": 950.0, "least": 0.55, "most": 1.5, "round": 46.0, "hop": 15.0, "lie": 0.45, "rise": 0.07}      # 눈사람: 구르는 빠르기(바닥의 px/초)와 시간의 범위, 눈덩이의 반지름, 튀는 높이, 누워 있는 시간, 일어나는 한 장의 시간

## 눈사람이 된 횟수(시험이 봅니다).
var tumbles := 0
var _bear := BearScene.new()
var _blanket := SpareBlanket.new()
var _hooks: Array[Array] = []          # 담요가 차례로 걸리는 자리들 [걸리는 점, 그 물건의 발]
var _hook := -1                        # 지금 걸린 자리. -1 이면 아직 토비에게 있습니다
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
	_haven = world.hero.position
	_best = INF
	_blanket.visible = false
	world.party.calls_pack = false
	var blowing := not town.did("whale")
	world.gale.breathe(blowing)
	if blowing:
		world.hero.warm(1.0)
		if _loosed():      # 비탈을 건너다가 껐다 켰습니다. 담요는 아직 길 위에 있습니다
			_hook = _next_hook()
			_blanket.hang(_hooks[_hook][0])
			_bear._hang = ""


func act(what: String, run: int) -> bool:
	if what.begins_with("bear "):
		return await _bear.act(what.trim_prefix("bear "), run)
	return true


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
	if world.halted() or not world.gale.breathing():
		return
	var hero := world.hero
	var deep := world.gale.reach(hero.position)
	world.party.calls_pack = not world.over and _tumble.is_empty() and deep > 0.1 and _far(hero.position) < float(world._data.gale.climb[1]) + PACK_EARLY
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
	if _blanket.visible and _hook == _hooks.size() - 1 and not _blanket.flying() and deep < 0.1:      # 언덕에 닿아 바람 밖으로 나왔습니다. 이제부터는 언덕에 걸린 담요입니다
		_blanket.visible = false
		_bear.act("drape", 0)


# --- 날아가는 담요 ---

## 바람이 나오는 언덕까지의 거리(바닥의 px).
func _far(at: Vector2) -> float:
	return Rules.span(at - world.gale.source)


## 담요가 토비의 손을 떠났는지.
func _loosed() -> bool:
	return town.did("sneeze") or (world.hero.position.x > 2000.0 and _far(world.hero.position) < _far(_hooks[0][1]) + 1150.0)


## 주인공보다 앞에 있는 가장 가까운 자리.
func _next_hook() -> int:
	var far := _far(world.hero.position) - AHEAD
	for i in _hooks.size():
		if _far(_hooks[i][1]) < far:
			return i
	return _hooks.size() - 1


## 들숨이 부는 동안 주인공이 담요에 닿으려 하면, 담요가 다음 자리로 날아갑니다.
func _chase() -> void:
	if world.gale.left("in") < LAST or world.over or _blanket.flying() or not _loosed():
		return
	var next := _next_hook()
	if next <= _hook:
		return
	if _hook < 0:
		_blanket.hang(town.who("priest").position + Vector2(10, -120))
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
