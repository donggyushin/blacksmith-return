class_name Kiln
extends Node
## 마을 뒷산의 숯가마(기획서 4.7.4, 퀘스트 「열두 번째 칼」의 싸움). 층마다 하나씩 세 번 싸우고, 그 앞뒤의 장면을 여기서 잇습니다. 대사와 자리는 tools/art/kiln.py 에 적습니다.
## hear  아랫마당: 모닥불에서 노닥거리는 졸개들의 말을 엿듣다가 앞으로 나섭니다. 냄비를 쓴 "두목"은 위로 달아납니다.
##       가운데 마당의 빈 가마에서는 셋이 낮잠을 잡니다(코 고는 소리와 함께 가마가 부풉니다).
## trap  윗마당: 자던 셋이 깨어 뒤에서 비탈을 오르고, 리드가 묶어 둔 통나무의 끈을 눈짓합니다. 끈을 베면 통나무가 굴러 내려갑니다(logs.gd).
## after 이긴 뒤: 항복한 졸개들이 줄지어 앉고, 되찾은 칼은 열두 자루 가운데 열한 자루입니다. 모루가 꾸러미를 안고, 리드가 앞장서 서쪽의 산등성이 길로 내려갑니다.
## 내려가는 동안 하늘이 저물고 골짜기의 불빛이 켜집니다. 되찾은 칼의 수는 화면 위에 늘 보입니다(ui/tally.gd).
## 카메라와 검은 띠와 어둠은 Ending 의 것을 빌려 씁니다. 장면은 한 번만 나오고, 끝난 것은 Passage.tale 의 village 에 적습니다(town.gd 와 같은 모양).

const WALK := 170.0             # 장면에서 걷는 빠르기
const SNORE := 3.6              # 코 고는 소리가 되풀이되는 간격
const HEARD := 620.0            # 코 고는 소리가 들리는 거리
const NAG := 3.2                # 셋이 오르는데 끈을 이만큼 두면 리드가 한 번 더 일러 줍니다
const CLIMB := 0.94             # 비탈을 오르는 셋의 빠르기(Rules.SWORDSMAN.speed 의 배수)
const WATCH := 3.0              # 구르는 통나무를 따라가 보는 시간
const HOLD := 2.8               # 셋째 싸움이 시작되고, 윗마당의 적이 둘러서기만 하는 시간
const COUNT := 0.10             # 칼을 한 자루씩 세는 간격
const VALLEY := Vector2(-120, -80)      # 내려가는 동안, 골짜기가 넓게 보이게 카메라를 앞과 위로 두는 만큼. 아래로 꺾인 길에서는 앞이 보이게 거둡니다
const BEAMS := preload("res://assets/shaders/sunbeams.gdshader")
const SHAFT := {"slant": 0.40, "early": 290.0, "reach": 1900.0}      # 저녁 햇살: 빛줄기의 기울기, 절벽에 닿기 전의 허공에서부터 보이는 거리, 볕이 닿는 거리

var world: Fight
var logs := Logs.new()
var tally := Tally.new()
## 지금의 마디: hear, trap, watch(통나무를 따라가 보는 중), after, down(꾸러미를 안고 내려가는 중). 비어 있으면 장면이 아닙니다. 시험이 읽습니다.
var beat := ""
var _rules := {}
var _run := 0
var _skip := false
var _boss: Bandit               # 첫 장면에만 나오는, 달아나는 두목
var _bundle: Prop
var _road: Array[Vector2] = []  # 장면에서 주인공이 걸어갈 길
var _cam := Vector2.ZERO
var _climb := -1.0              # 셋이 오르기 시작한 뒤 지난 시간. 음수면 아직 자고 있습니다
var _nagged := false
var _snore := 0.0
var _mumble := 0.0
var _late := 0.0                # 저문 정도. 정수마다 표의 하늘빛(sky)이 하나씩입니다
var _beams := Node2D.new()      # 서쪽에서 드는 저녁 햇살
var _left := false              # 돌아서 내려가는 두 사람의 등 뒤에서 졸개들이 말을 나눴는지
var _fresh := true              # 막 열렸거나 다시 시작한 뒤의 첫 걸음인지. 이미 되찾은 칼은 번쩍이지 않고 처음부터 빛나 있습니다


func setup(rules: Dictionary) -> void:
	_rules = rules
	add_child(tally)
	_beams.material = ShaderMaterial.new()
	_beams.material.shader = BEAMS
	_beams.z_index = 5
	for id: String in SHAFT:
		_beams.material.set_shader_parameter(id, SHAFT[id])
	_beams.draw.connect(_shafts.bind(rules.rim.map(Fight._point)))
	world.add_child(_beams)
	logs.world = world
	add_child(logs)
	logs.setup(rules.logs)


func on() -> bool:
	return not _rules.is_empty()


func stop() -> void:
	_run += 1
	if beat == "down":
		world.ending.look = Vector2.ZERO
	beat = ""
	_road.clear()


## 싸움을 처음부터 다시 할 때.
func reset() -> void:
	if not on():
		return
	stop()
	logs.reset()
	tally.reset()
	for thing: Node in [_boss, _bundle]:
		if is_instance_valid(thing):
			thing.queue_free()
	_boss = null
	_bundle = null
	_climb = -1.0
	_nagged = false
	_snore = 0.0
	_left = false
	_fresh = true
	_late = _hour()
	_paint()


## 싸움 앞의 장면(맵 json 의 싸움의 scene 의 act).
func play(scene: Dictionary) -> void:
	call("_" + str(scene.act), scene)


## 말풍선의 말을 넘깁니다.
func press() -> void:
	_skip = true


## 통나무가 구르는 것을 보는 동안, 비탈에 없는 적은 멈춰 있습니다.
func holds(foe: Bandit) -> bool:
	return beat == "watch" and foe.alive() and foe.errand.is_empty() and foe.state != "flung"


## 화면이 주인공을 떠나 있어, 날아오던 화살도 멈추는지.
func watching() -> bool:
	return beat == "watch"


## 주인공이 벱니다.
func struck(blow: Dictionary) -> void:
	if not on():
		return
	if world.fighting and world.fight == _last() and logs.struck(blow):
		world.hud.pressed("attack")
		if world.foes.any(func(f: Bandit) -> bool: return not f.away and not f.errand.is_empty()):
			_watch()
	elif _napping() and _mumble <= 0.0 and Rules.in_arc(world.hero.position, world.hero.facing, Fight._point(_rules.den), 90.0, blow.reach, blow.arc):
		_mumble = 3.0
		world.shake(3.0)
		Sound.play("sack_drop", -6.0)
		world.speech.say(_sleepers()[0], _rules.mumble, 0.25, 1.6)


func step(dt: float) -> void:
	if not on():
		return
	logs.step(dt)
	_step_boss(dt)
	_snoring(dt)
	_mind_climb(dt)
	_late = move_toward(_late, _hour(), dt * 0.4)
	_paint()
	tally.open = (world.fighting or world.fight > 0) and not world.passage.busy
	world.speech.above = tally.frame()
	if _fresh:
		_fresh = false
		tally.put(world.tandem.swords())
	elif beat != "after":
		tally.set_to(world.tandem.swords())
	else:      # 곧 꾸러미를 안습니다. 안는 순간에 읽으면 멈칫합니다
		Figure.warm("hero_bare", "carry")
	if world.fight > _last() and world.hero.alive():
		if beat == "" and not done():
			_after(_rules.after)
		elif beat == "":
			_settle_down()
		elif beat == "down":
			world.ending.look = world._hero_view() + VALLEY * (1.0 - maxf(0.0, world.hero.facing.y))
			if not _left and world.hero.position.x < _rules.after.away:
				_left = true
				if logs.cut:
					_chatter(_rules.after.chatter)


func _last() -> int:
	return world._data.fights.size() - 1


# --- 어디까지 했는지 ---

## 이긴 뒤의 장면까지 봤는지. 첫 마을의 다른 맵에서는 did("kiln/won") 으로 묻습니다.
func done() -> bool:
	return world.passage.tale.get("village", {}).get("done", {}).get(world.place, []).has("won")


func _mark() -> void:
	world.passage.tale.get_or_add("village", {}).get_or_add("done", {}).get_or_add(world.place, []).append("won")
	world.save.mark()


# --- 하늘빛 ---

## 지금 있어야 할 때. 싸움이 넘어갈 때마다 조금씩 저물고, 꾸러미를 안고 내려가는 만큼 밤이 됩니다.
func _hour() -> float:
	if world.fight <= _last() or beat != "down":
		return minf(world.fight, _last() + 1.0)
	var top := Fight._point(_rules.after.path[1])
	var down := 0.0
	for exit: Dictionary in world._data.exits:      # 산등성이 길로 내려가든, 올라온 비탈로 되돌아가든 나가는 자리에 가까워진 만큼입니다
		var out := Fight._point(exit.at)
		down = maxf(down, smoothstep(top.distance_to(out), float(exit.near) + 30.0, world.hero.position.distance_to(out)))      # 문을 밟기 조금 전에 다 저뭅니다
	return _last() + 1.0 + down


## 햇살이 닿는 자리에만 띠를 놓습니다. 절벽의 끝(rim)을 잇는 두 점마다 빛줄기를 따라 누운 띠가 하나이고, 그 사이의 끝은 곧은 선이라 x = UV.x + UV.y * (줄기에 비껴 잰 자리) 로 적습니다.
## 셰이더가 점마다 모든 토막을 훑어 찾게 하면 2880x1800 창에서 한 장이 2ms 느려집니다.
func _shafts(rim: Array) -> void:
	var along := Vector2(1, SHAFT.slant)
	var points := PackedVector2Array()
	var lines := PackedVector2Array()
	var order := PackedInt32Array()
	for i in range(1, rim.size()):
		var a: Vector2 = rim[i - 1]
		var b: Vector2 = rim[i]
		var top := a.y - a.x * along.y
		var lean := (b.x - a.x) / (b.y - b.x * along.y - top)
		var first := points.size()
		for end: Vector2 in [a, b]:
			points.append(end - along * (SHAFT.early + 260.0))
			points.append(end + along * (SHAFT.reach - SHAFT.early))
		for k in 4:
			lines.append(Vector2(a.x - lean * top, lean))
		order.append_array([first, first + 1, first + 3, first, first + 3, first + 2])
	RenderingServer.canvas_item_add_triangle_array(_beams.get_canvas_item(), order, points, PackedColorArray([Color.WHITE]), lines)


func _paint() -> void:
	var skies: Array = _rules.sky
	var i := clampi(int(_late), 0, skies.size() - 1)
	var next := mini(i + 1, skies.size() - 1)
	var part := clampf(_late - i, 0.0, 1.0)
	world.dusk = Color(skies[i][0]).lerp(Color(skies[next][0]), part)
	world.sky.color = world.dusk
	var night := lerpf(skies[i][1], skies[next][1], part)
	_beams.material.set_shader_parameter("power", lerpf(skies[i][2], skies[next][2], part))
	if world.vista:
		world.vista.night = night
	if world.breeze:
		world.breeze.night = maxf(0.0, night - 0.4) / 0.6


# --- 낮잠 자는 셋 ---

func _sleepers() -> Array:
	return world.foes.filter(func(f: Bandit) -> bool: return f.away)


func _napping() -> bool:
	return world.fight == _last() and not _sleepers().is_empty()


func _den() -> Prop:
	for prop in world.props:
		if prop.kind == "kiln_open":
			return prop
	return null


## 빈 가마가 코 고는 소리에 맞춰 부풀었다 꺼집니다.
func _snoring(dt: float) -> void:
	_mumble = maxf(0.0, _mumble - dt)
	if _rules.den.is_empty():
		return
	var gap := Rules.span(world.hero.position - Fight._point(_rules.den))
	if not _napping() or world.fighting or beat != "" or gap > HEARD:
		if _snore > 0.0:
			_snore = 0.0
			_den().swell(0.0)
		return
	var was := _snore
	_snore = fposmod(_snore + dt, SNORE)
	if was == 0.0 or _snore < was:
		Sound.play("snore", lerpf(-9.0, -24.0, gap / HEARD), 0.03)
	if was < Camp.SWELL[0] and _snore >= Camp.SWELL[0] and gap < 470.0 and world.speech.showing().is_empty():
		world.speech.say(_sleepers()[0], _rules.snore, 0.0, Camp.SWELL[1] - Camp.SWELL[0])
	_den().swell(0.035 * sin(minf(_snore / Camp.SWELL[0], 1.0) * PI * 0.5) * (1.0 - smoothstep(Camp.SWELL[0], Camp.SWELL[1], _snore)))


## i 번째로 자던 foe 가 가마에서 튀어나옵니다.
func _wake(foe: Bandit, i: int) -> void:
	foe.away = false
	foe.position = world.settle(Fight._point(_rules.den) + Vector2((i - 1) * 74.0, 34.0 + 10.0 * (i % 2)))
	foe.facing = Vector2.DOWN
	foe.air_speed = 260.0
	world.dust(foe.position, 8)
	Sound.play("goblin_hop", -8.0)


## 깨어난 셋이 비탈을 나란히 오릅니다.
func _send(foes: Array) -> void:
	_climb = 0.0
	for i in foes.size():
		var foe: Bandit = foes[i]
		foe.haste = CLIMB
		foe.errand.assign(_rules.lanes[i % _rules.lanes.size()].map(func(pair: Array) -> Vector2: return Fight._point(pair)))


## 셋째 싸움이 도는 동안: 다시 할 때는 장면 없이 바로 오르고, 끈을 오래 두면 리드가 한 번 더 일러 줍니다.
func _mind_climb(dt: float) -> void:
	if world.fight != _last() or not world.fighting:
		return
	logs.hint = true
	if _climb < 0.0:
		var foes := _sleepers()
		for i in foes.size():
			_wake(foes[i], i)
			foes[i].awake = true
		_send(foes)
		_ease_in()
	_climb += dt
	if not _nagged and _climb > NAG and not logs.cut and beat == "" and world.foes.any(func(f: Bandit) -> bool: return not f.errand.is_empty()):
		_nagged = true
		world.speech.say(world.guest, _rules.nag, 0.0, 1.8)


## 윗마당의 적은 잠깐 둘러서기만 합니다. 그 사이에 끈을 벱니다.
func _ease_in() -> void:
	world._turn_wait = HOLD
	for foe in world.foes:
		if foe.alive() and foe.kind == "bow":
			foe._wait = maxf(foe._wait, HOLD * 0.8)


# --- 장면 ---

## 1. 아랫마당. 졸개들의 잡담을 엿듣다가 앞으로 나섭니다.
func _hear(scene: Dictionary) -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var guest := world.guest
	beat = "hear"
	world.over = true
	guest.following = false
	_boss = Bandit.new()
	_boss.position = Fight._point(scene.pot)
	_boss.adorn({"pot": true})
	world.people_layer().add_child(_boss)
	_boss.setup(world, "sword")
	world.ending.open()
	_look(Fight._point(scene.look), 1.2, 1.6)
	if not await _pass(1.5, run):
		return
	for line: Array in scene.talk:
		match line[2] if line.size() > 2 else "":
			"step":      # 모루가 앞으로 나섭니다
				_rest()
				_walk_to(Fight._point(scene.hero))
				guest.dash(Fight._point(scene.mate), WALK)
				_look(Fight._point(scene.front), 1.2, 1.0)
				if not await _pass(1.1, run):
					return
			"up":        # 모두 벌떡 일어납니다
				for foe in _crew(0) + [_boss]:
					foe.rise(hero.position)
					foe.air_speed = 210.0
				_boss.pot.nod(1.4)
				Sound.play("warn", -2.0)
				world.play_fight_music()
			"you":
				guest.facing = (_who(line[0]).position - guest.position).normalized()
		var one := _who(line[0])
		if one is Bandit:
			_rest()
			if one.seated:
				one.act("talk")
			if one.pot:
				one.pot.nod(0.9)
				one.facing = (_who("a").position - one.position).normalized()
			if not one.seated and one != _boss:
				one.facing = ((guest if line[1].begins_with("리") or line[1].begins_with("……") else hero).position - one.position).normalized()
		elif one == hero:
			hero.facing = (_boss.position - hero.position).normalized()
		if not await _bubble(one, line[1], run):
			return
	# 두목은 위로 달아나고, 셋이 막아섭니다
	world.speech.clear()
	_boss.pot.nod(1.0)
	world.speech.say(_boss, scene.flee, 0.0, 2.6)
	_boss.haste = 1.75
	_boss.errand = world.way_to(_boss.position, Fight._point(scene.out))
	guest.following = true
	for foe in _crew(0):
		foe.awake = true
	world._turn_wait = 1.1
	_close()


## 2. 윗마당. 자던 셋이 뒤에서 오르고, 리드가 끈을 눈짓합니다.
func _trap(scene: Dictionary) -> void:
	_run += 1
	var run := _run
	var guest := world.guest
	beat = "trap"
	world.over = true
	guest.following = false
	world.ending.open()
	_walk_to(Fight._point(scene.hero))
	guest.dash(Fight._point(scene.mate), WALK * 1.4)
	var boss := _who("pot") as Bandit
	_look(Fight._point(scene.boss), 1.0, 0.9)
	if not await _pass(1.1, run):
		return
	boss.facing = Vector2.LEFT
	boss.pot.nod(1.3)
	if not await _bubble(boss, scene.shout, run):
		return
	_look(Fight._point(scene.den), 1.06, 0.9)
	if not await _pass(1.0, run):
		return
	var foes := _sleepers()
	for i in foes.size():
		_wake(foes[i], i)
		if not await _bubble(foes[i], scene.wake[i % scene.wake.size()], run, 0.75 if i + 1 < foes.size() else 1.3):
			return
	_send(foes)
	_look(Fight._point(scene.look), 1.12, 0.9)
	logs.hint = true
	if not await _pass(0.85, run):
		return
	guest.facing = (logs.pile.position - guest.position).normalized()
	world.hero.facing = guest.facing
	if not await _bubble(guest, scene.nudge, run):
		return
	guest.following = true
	world.speech.clear()
	_ease_in()
	_close()


## 구르는 통나무를 잠깐 따라가 봅니다. 그동안 비탈 밖의 적과 화살은 멈춰 있습니다.
func _watch() -> void:
	_run += 1
	var run := _run
	beat = "watch"
	_skip = false
	# 장면이 끝나자마자 베었으면 걷히던 띠와 다가간 카메라에서 그대로 이어집니다
	var tall := world.cinema._tall
	var size := world.ending.zoom
	world.ending.stop()
	world.cinema._set_bars(tall)
	world.cinema.busy = true
	world.cinema.zoom = size
	world.cinema.eye = world.view()
	world.cinema.open(0.2)
	var low := logs.pile.position
	var left := WATCH
	while left > 0.0 and not _skip:
		await get_tree().process_frame
		if run != _run:
			return
		var dt := _beat()
		left -= dt
		low.y = maxf(low.y, minf(logs.front(), logs._down.y - 230.0))
		world.cinema.eye = world.cinema.eye.lerp(low + Vector2(-110, -40), 1.0 - exp(-5.5 * dt))
		world.cinema.zoom = lerpf(world.cinema.zoom, 1.0, 1.0 - exp(-5.5 * dt))
	var from := world.cinema.eye
	var back := 0.0
	while back < 1.0:
		await get_tree().process_frame
		if run != _run:
			return
		back = minf(back + _beat() / 0.45, 1.0)
		world.cinema.eye = from.lerp(world._hero_view(), smoothstep(0.0, 1.0, back))
	world.cinema.busy = false
	world.cinema.close(0.3)
	beat = ""
	world.hero.safe = maxf(world.hero.safe, 0.5)
	world._turn_wait = maxf(world._turn_wait, 0.8)
	var boss := _who("pot") as Bandit
	if logs.struck_down > 0 and boss and boss.alive():
		boss.pot.nod(1.2)
		world.speech.say(boss, _rules.foul, 0.1, 1.9, Names.tag("pot"))
		world.speech.say(world.guest, _rules.gain % ["하나", "둘", "셋"][clampi(logs.struck_down, 1, 3) - 1], 2.0, 2.2)


## 3. 이긴 뒤. 어두워졌다가, 항복한 졸개들이 줄지어 앉은 앞에서 이어집니다.
func _after(scene: Dictionary) -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var guest := world.guest
	var stage := world.ending
	beat = "after"
	world.over = true
	guest.following = false
	hero.safe = 4.0
	hero._want = ""
	hero.douse()
	if not await _pass(1.7, run):      # 마지막 칼이 땅에 꽂히는 것까지 봅니다
		return
	stage.open(0.5)
	stage.dark(1.0, 0.45)
	if not await _pass(0.6, run):
		return
	world.speech.clear()
	tally.set_to(world.tandem.swords())
	_line_up(scene)
	stage.zoom = 1.14
	stage.look = world.lockup._between(Vector2(guest.position.x, float(scene.seats[-1][1])), hero.position, 150.0, 1.14)
	stage.look.x = (hero.position.x + guest.position.x) * 0.5
	world.cut_to(stage.look)
	Sound.play("swords_down", -4.0)
	if not await _pass(0.5, run):
		return
	stage.dark(0.0, 0.7)
	if not await _pass(1.0, run):
		return
	for line: Array in scene.talk:
		match line[2] if line.size() > 2 else "":
			"doff":      # 냄비를 벗어 내던집니다
				var boss := _who("pot") as Bandit
				if not await _pass(0.3, run):
					return
				boss.pot.doff(Vector2(scene.pot[0], scene.pot[1]))
				if not await _pass(0.8, run):
					return
			"hug":       # 칼을 한데 모아 안습니다. 한 자루씩 세어 보면 끝의 한 자리가 빕니다
				if not await _hug(run):
					return
			"aside":     # 리드가 눈길을 돌립니다
				world.dialog.close()
				if not await _pass(0.35, run):
					return
				guest.facing = Vector2(0.9, 0.45).normalized()
				if not await _pass(0.6, run):
					return
			"go":        # 먼저 내려갑니다
				world.dialog.close()
				guest.dash(Fight._point(scene.path[0]), WALK)
				if not await _pass(0.5, run):
					return
				hero.facing = (guest.position - hero.position).normalized()
		if not await _say(line, run):
			return
	world.dialog.close()
	_mark()
	_close()
	_go_down()


func _hug(run: int) -> bool:
	var hero := world.hero
	world.dialog.close()
	_walk_to(_bundle.position + Vector2(-58, 14))
	if not await _pass(0.7, run):
		return false
	hero.facing = Vector2.RIGHT
	if not await _pass(0.2, run):
		return false
	hero.sheathe()
	hero.burden = true
	hero.air_speed = 130.0
	_bundle.visible = false
	Sound.play("cloth_wipe", -4.0)
	Sound.play("swords_down", -9.0, 0.1)
	if not await _pass(0.5, run):
		return false
	hero.facing = Vector2(0.8, 0.6).normalized()
	tally.put(0)
	for i in world.blades_in(0) + world.blades_in(1) + world.blades_in(2):
		tally.set_to(i + 1)
		if not await _pass(COUNT, run):
			return false
	tally.ask()
	return await _pass(0.9, run)


## 이긴 뒤의 자리에 모두를 놓습니다. 땅에 떨어진 무기는 꾸러미에 들었습니다.
func _line_up(scene: Dictionary) -> void:
	world.tandem.sweep()
	world.blaze.clear()
	world.flames.clear()
	logs.clear() if logs.cut else logs.reset()
	var crew: Array = [_who("pot")] + _crew(0) + _crew(1) + _crew(2).filter(func(f: Bandit) -> bool: return f.pot == null)
	for i in mini(crew.size(), scene.seats.size()):
		var foe: Bandit = crew[i]
		foe.away = false
		foe.position = Fight._point(scene.seats[i])
		foe.slide = Vector2.ZERO
		foe.air = 0.0
		foe.sit_beaten(Vector2.DOWN)
	var hero := world.hero
	hero.enter("idle")
	hero.slide = Vector2.ZERO
	hero.position = Fight._point(scene.hero)
	hero.facing = Vector2(0.6, -0.8)
	world.guest.place(Fight._point(scene.mate), Vector2(-0.6, -0.8))
	if _bundle == null:
		_bundle = Prop.new()
		_bundle.setup("swords_bundle", Fight._point(scene.bundle), false)
		world.people_layer().add_child(_bundle)
	_bundle.visible = true


## 저장한 데서 이어 할 때, 장면을 이미 봤으면 그 끝의 모습으로 둡니다.
func _settle_down() -> void:
	var scene: Dictionary = _rules.after
	logs.cut = true
	_line_up(scene)
	var boss := _who("pot") as Bandit
	boss.pot.lay(Vector2(scene.pot[0], scene.pot[1]))
	_bundle.visible = false
	world.hero.sheathe()
	world.hero.burden = true
	world.hero.facing = Vector2.LEFT
	world.guest.place(Fight._point(scene.path[0]), Vector2.LEFT)
	tally.put(world.tandem.swords())
	world.cut_to(world._hero_view())
	_left = true
	_go_down()


## 리드가 앞장서고, 꾸러미를 안은 모루가 뒤따라 내려갑니다.
func _go_down() -> void:
	beat = "down"
	world.guest.following = false
	world.guest.lead(_rules.after.path, WALK * 1.35)


## 등 뒤에서 졸개들이 저희끼리 나누는 말.
func _chatter(lines: Array) -> void:
	var after := 0.2
	for line: Array in lines:
		var stay := Speech.reading(line[1])
		world.speech.say(_who(line[0]), line[1], after, stay)
		after += stay + 0.1


# --- 도구 ---

## a, b, c 는 첫 싸움의 졸개, pot 은 냄비를 쓴 두목입니다.
func _who(id: String) -> Node2D:
	match id:
		"hero":
			return world.hero
		"reed":
			return world.guest
		"pot":
			if is_instance_valid(_boss) and _boss != null:
				return _boss
			for foe in world.foes:
				if foe.pot:
					return foe
			return null
	return _crew(0)["abc".find(id)]


## i 번째 싸움의 적들. 적힌 차례대로입니다.
func _crew(i: int) -> Array:
	return world.foes.filter(func(f: Bandit) -> bool: return f.bout == i)


func _rest() -> void:
	for foe in _crew(0):
		if foe.seated:
			foe.act("rest")


func _step_boss(dt: float) -> void:
	if _boss == null:
		return
	_boss.step(dt)
	if beat == "" and (_boss.errand.is_empty() or not world.shown().grow(200.0).has_point(_boss.position)):      # 온몸이 화면을 벗어났습니다
		_boss.queue_free()
		_boss = null


func _look(at: Vector2, size: float, sec: float) -> void:
	world.ending.look = at
	world.ending.drift(size, sec)


func _walk_to(at: Vector2) -> void:
	_road = world.way_to(world.hero.position, at)


## 장면을 닫고 조작을 돌려줍니다.
func _close() -> void:
	_road.clear()
	beat = ""
	world.ending.walk = Vector2.ZERO
	world.ending.finish()
	world.over = false


func _process(_delta: float) -> void:
	if beat not in ["hear", "trap", "after"]:
		return
	var hero := world.hero
	while not _road.is_empty() and hero.position.distance_to(_road[0]) < 9.0:
		_road.remove_at(0)
	world.ending.walk = (_road[0] - hero.position).normalized() * WALK / Rules.HERO.speed if not _road.is_empty() else Vector2.ZERO


## 말풍선으로 한 마디. 누르면 바로 넘어갑니다. sec 를 적지 않으면 읽을 만큼 보입니다.
func _bubble(who: Node2D, text: String, run: int, sec := 0.0) -> bool:
	var stay := sec if sec > 0.0 else Speech.reading(text)
	world.speech.clear()
	world.speech.say(who, text, 0.0, stay + 0.1)
	return await _pass(stay, run)


## 대화 창으로 한 마디. 누를 때까지 기다립니다.
func _say(line: Array, run: int) -> bool:
	world.dialog.say(line[0], line[1])
	while not world.dialog.passed:
		await get_tree().process_frame
		if run != _run:
			return false
	return true


## sec 초를 기다립니다. 누르면 바로 지나가고, 그 사이 처음으로 돌아갔으면 false 입니다.
func _pass(sec: float, run: int) -> bool:
	_skip = false
	var left := sec
	while left > 0.0 and not _skip:
		await get_tree().process_frame
		if run != _run:
			return false
		left -= _beat()
	return true


func _beat() -> float:
	return 0.0 if get_tree().paused else get_process_delta_time()
