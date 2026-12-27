class_name Goblin
extends Bandit
## 길에서 만나는 고블린 둘. 값은 rules.gd 의 GOBLIN_KNIFE 와 GOBLIN_SLING 입니다.
## 녹슨 단검(goblin_knife): 살금살금 다가와 달려들어 금화나 산딸기를 낚아채고 달아납니다. 멀어지면 돌아서서 놀리고, 끝까지 놓치면 자루를 흘리고 갑니다.
## 새총(goblin_sling): 멀리서 돌멩이를 쏘고, 다가가면 깡충깡충 물러납니다.
##
## 상태(Bandit 의 것에 더한 것): hop 깡충 물러남, flee 훔친 것을 들고 달아남, tease 돌아서서 놀림, start 놀리다 들켜 화들짝 놀람, giggle 맞히고 킥킥 웃음, away 자루를 흘리고 숲으로 달아남,
##   trip 동행의 발에 걸려 앞으로 엎어짐, sprawl 엎어져 별을 봄(이때도 벨 수 있음).

const LINES := {      # 초안
	"grab": ["히히, 내 거다!", "낚았다!", "잘 쓸게~!"],
	"tease": ["메롱~!", "못 잡겠지?", "느림보~!"],
	"start": ["으악!", "왔다!"],
	"empty": ["쳇, 빈털터리잖아!"],
	"spill": ["앗, 내 보물!", "아이고!"],
	"tripped": ["아이고, 코야!", "내 보물……!"],
	"away": ["앗, 흘렸다!"],
	"giggle": ["키키킥!", "맞았다!"],
	"back": ["오지 마!", "저리 가!"],
}
const RUN_LAP := 168.0       # 달리기 한 바퀴(두 걸음)에 가는 거리
const CREEP_LAP := 74.0      # 살금살금 한 바퀴
const BREATH := 7.0
const WAYS := 16             # 달아날 쪽을 고를 때 살펴보는 방향의 수
const LEASH := 640.0         # 놀던 자리에서 이보다 멀리는 되도록 달아나지 않습니다. 다른 데로 끌고 다니지 않게 합니다
const FADE := 0.7            # 자루를 흘리고 숲으로 사라지는 시간
const SPLAT := 0.62          # 발에 걸려 엎어질 때 배가 땅에 닿는 때(trip 의 몇 할)

## 지금 들고 달아나는 것. {"gold": 금화} 또는 {"berry": 산딸기의 수}. 없으면 빈 것.
var stolen := {}
var _since_grab := 0.0
var _way := Vector2.RIGHT    # 달아나는 쪽(바닥에서 잰 단위 벡터)
var _pick_in := 0.0
var _hop_in := 0.0           # 다시 깡충 물러날 수 있을 때까지
var _hops := 0
var _tease_in := 0.0
var _hop_from := Vector2.ZERO
var _hop_to := Vector2.ZERO
var _home := Vector2.ZERO
var _said := {}              # 말마다 마지막으로 외친 때
var _road: Array[Vector2] = []      # 턱이나 벽 너머로 갈 때 돌아가는 길
var _road_in := 0.0
var _lap := 0.0
var _last := Vector2.ZERO
var _hero_was := Vector2.INF
var _chased := 0.0           # 주인공이 이쪽으로 달려오고 있는 정도 0~1
var _fright := 0.0           # 쫓겨서 앞을 보지 못하는 시간. 주인공이 멈춰 서도 조금 더 이어집니다
var _jam := 0.0              # 달리는데 나아가지 못한 시간
var _rooms := PackedFloat32Array()      # 지금 자리에서 WAYS 의 쪽마다 트인 정도 0~1
var _rooms_at := Vector2.INF
var _shut := Vector2.ZERO    # 막혀서 잠깐 고르지 않는 쪽
var _shut_in := 0.0


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = Rules.GOBLIN_KNIFE if knife() else Rules.GOBLIN_SLING
	hp = rules.hp
	radius = rules.radius
	head = 130.0
	core = 52.0
	add_child(figure)
	figure.setup(kind, true)
	figure.outline()
	_home = position
	_wait = randf_range(0.3, 0.9)
	_hops = rules.get("hops", 1)
	_breath = fmod(position.x * 0.011, 1.6)
	seat = randf() * TAU


func knife() -> bool:
	return kind == "goblin_knife"


func queues() -> bool:
	return knife()


func keeps_turn() -> bool:
	return state in ["idle", "warn", "strike"]


func roams() -> bool:
	return true


func overhead() -> bool:
	return state in ["hop", "away", "strike", "trip", "sprawl"]      # 달려드는 동안에는 주인공을 스치고 지나갑니다. 엎어진 몸은 밀지 않습니다


## 훔친 것을 들고 달아나는 중인지. 돌아서서 놀리는 동안도 셉니다.
func loose() -> bool:
	return not stolen.is_empty() and state in ["flee", "tease", "start"]


## 달아나는 쪽(바닥에서 잰 단위 벡터).
func heading() -> Vector2:
	return _way


## 낚아챈 뒤 지난 시간.
func at_large() -> float:
	return _since_grab


func can_be_hit() -> bool:
	return alive() and state not in ["lie", "away"]


func marks() -> Array[Dictionary]:
	if not knife():
		return []      # 돌멩이의 길은 화살과 같은 줄로 그립니다
	return [{"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": float(rules.dash) + radius, "wide": rules.wide}]


func step(dt: float) -> void:
	step_body(dt)
	_wait = maxf(0.0, _wait - dt)
	_hop_in = maxf(0.0, _hop_in - dt)
	_tease_in = maxf(0.0, _tease_in - dt)
	rested += dt
	_breath += dt
	if _hop_in <= 0.0:
		_hops = rules.get("hops", 1)
	if not stolen.is_empty():
		_since_grab += dt
	var hero := world.hero
	var to := hero.position - position
	var before := position
	var coming := (_hero_was - hero.position).dot(to.normalized()) / maxf(dt, 0.001) if _hero_was != Vector2.INF else 0.0
	_chased = move_toward(_chased, 1.0 if coming > 100.0 else 0.0, dt * (6.0 if coming > 100.0 else 2.0))
	_hero_was = hero.position
	match state:
		"idle":
			if awake and hero.alive():
				if knife():
					_think_knife(dt, to)
				else:
					_think_sling(dt, to)
			elif not awake and Rules.span(_home - position) > 40.0:      # 쫓다가 놓쳤으면 놀던 자리로 돌아갑니다
				facing = (_home - position).normalized()
				_walk(dt, _home, 0.6)
		"warn":
			locked = t >= rules.warn - rules.lock
			if not locked:
				facing = to.normalized()
			if t >= rules.warn:
				_strike()
		"strike":
			if knife():
				_dash(dt)
			elif t >= 0.22:
				enter("rest")
		"rest":
			if t >= rules.rest:
				_wait = randf_range(0.1, 0.5)
				enter("idle")
		"flee":
			_flee(dt, to)
		"tease":
			facing = to.normalized()
			if Rules.span(to) < rules.startle:
				_shout("start", 2.5)
				Sound.play("goblin_yelp", -6.0)
				enter("start")
			elif t >= rules.tease:
				_tease_in = rules.tease_every
				enter("flee")
		"start":
			if t >= 0.26:
				_tease_in = rules.tease_every
				_pick_in = 0.0
				enter("flee")
		"hop":
			_hop()
		"giggle":
			facing = to.normalized()
			if t >= rules.giggle:
				_wait = 0.3
				enter("idle")
		"stagger":
			if t >= rules.stagger:
				_wait = 0.25
				enter("idle")
		"flung":
			world.domino(self, _bumped)
			if air == 0.0 and t > 0.1 and slide.length() < 60.0:
				enter("lie" if alive() else "dead")
		"lie":
			if t >= Rules.DOWN_TIME:
				_wait = 0.4
				enter("idle")
		"trip":
			_tumble(dt)
		"sprawl":
			if t >= rules.sprawl:
				_wait = 0.4
				enter("idle")
		"away":
			_way = escape(to, true)
			_run(dt, 1.15)
			figure.modulate.a = clampf(1.0 - (t - 0.35) / FADE, 0.0, 1.0)
			if t > 0.35 + FADE:      # 여기서 쓰러진 것으로 셉니다. 먼저 세면 하던 말이 곧바로 지워집니다
				hp = 0.0
				world.remove(self)
				return
		"dead":
			if t > 1.15:
				world.dust(position, 9)
				world.puff(position + Vector2(0, -26), 0.75, Color("d9cfae"))
				Sound.play("slime_pop", -14.0, 0.1)
				world.remove(self)
				return
	_last = position - before
	_show(_last.length())


## spot 으로 걷습니다. 턱이나 벽 너머면 돌아가는 길을 찾아 따라갑니다.
func _walk(dt: float, spot: Vector2, pace := 1.0) -> void:
	_road_in -= dt
	if world.open_line(position, spot):
		_road.clear()
		super(dt, spot, pace)
		return
	if _road.is_empty() or _road_in <= 0.0:
		_road_in = 0.5
		_road = world.way_to(position, world.settle(spot))
	while _road.size() > 1 and position.distance_to(_road[0]) < 18.0:
		_road.pop_front()
	super(dt, _road[0], pace)
	facing = (_road[0] - position).normalized()


# --- 녹슨 단검 ---

func _think_knife(dt: float, to: Vector2) -> void:
	facing = to.normalized()
	if _hop_in <= 0.0 and _sees_heavy(to):
		_spring(to)
		return
	if world.my_turn(self):
		if Rules.span(to) <= rules.start:
			world.turn_used()
			locked = false
			enter("warn")
			Sound.play("goblin_giggle", -7.0)
			return
		_walk(dt, world.hero.position)
		return
	# 차례가 아니면 살금살금 맴돕니다
	seat += dt * 0.35
	var spot := world.hero.position + Vector2(cos(seat), sin(seat) * Rules.SQUASH) * float(rules.stand)
	if position.distance_to(spot) > 14.0:
		var far := position.distance_to(spot) > 170.0
		_walk(dt, spot, 0.8 if far else float(rules.creep) / float(rules.speed))


## 주인공이 느린 대검을 젖히고 있고, 그 끝이 닿을 자리인지.
func _sees_heavy(to: Vector2) -> bool:
	var hero := world.hero
	if hero.state != "attack" or not hero.has_fire():
		return false
	var blow: Dictionary = hero.blows[hero.stage]
	return hero.t > 0.08 and hero.t < blow.hit - 0.12 and Rules.span(to) < blow.reach + 40.0


func _strike() -> void:
	_struck = false
	enter("strike")
	if knife():
		Sound.play("goblin_dash", -4.0)
		world.dust(position, 5)
	else:
		world.launch(Pebble.new(), self, facing)
		Sound.play("sling_shot", -2.0)


## 낮게 달려들며 지나가는 길에 있던 주인공에게서 낚아챕니다.
func _dash(dt: float) -> void:
	var x := clampf(t / rules.strike, 0.0, 1.0)
	var pace: float = rules.dash / rules.strike * (1.5 - x)      # 처음이 빠르고 끝에서 잦아듭니다(모두 더하면 dash)
	position = world.settle(position + Rules.screen(Rules.ground(facing).normalized()) * pace * dt)
	if not _struck and Rules.span(world.hero.position - position) < rules.wide * 0.5 + world.hero.radius * 0.5:
		_struck = true
		if world.hero_hit(rules.damage, facing, 26.0):
			_grab()
			return
	if x >= 1.0:
		enter("rest")


func _grab() -> void:
	stolen = world.loot.snatch(rules)
	_since_grab = 0.0
	_pick_in = 0.0
	_tease_in = 0.7
	if stolen.is_empty():
		_shout("empty", 0.0)
		Sound.play("goblin_yelp", -8.0)
		_spring(world.hero.position - position)
		return
	Sound.play("snatch", -1.0)
	_shout("grab", 0.0)
	world.remarks.cue("snatch")
	enter("flee")


## 등을 돌려 달아납니다. 주인공에게서 멀고 트인 쪽을 고르고, 처음 선 자리에서 너무 멀어지면 돌아옵니다.
func _flee(dt: float, to: Vector2) -> void:
	if stolen.is_empty():
		_wait = 0.4
		enter("idle")
		return
	if _since_grab > rules.give_up:
		_drop_and_go()
		return
	_fright = 0.7 if _chased > 0.3 and Rules.span(to) < rules.panic else maxf(0.0, _fright - dt)
	_pick_in -= dt
	if _pick_in <= 0.0:
		_pick_in = 0.16
		_way = escape(to, _fright > 0.0, world.guest.position if world.guest and world.guest.ready_to_trip >= 1.0 else Vector2.INF)
	_run(dt, 1.0)
	if _tease_in <= 0.0 and Rules.span(to) > rules.safe:
		facing = to.normalized()
		_shout("tease", 1.6)
		Sound.play("goblin_giggle", -5.0)
		enter("tease")


## _way 로 달립니다. 물건의 한가운데에 걸려 나아가지 못하면, 잠깐 그쪽을 빼고 다시 고릅니다. 제자리에서 뛰지 않습니다.
func _run(dt: float, pace: float) -> void:
	facing = Rules.screen(_way).normalized()
	var was := position
	position = world.settle(position + Rules.screen(_way) * float(rules.flee) * pace * dt)
	_shut_in = maxf(0.0, _shut_in - dt)
	_jam = _jam + dt if Rules.span(position - was) < float(rules.flee) * pace * dt * 0.35 else 0.0
	if _jam > 0.1:
		_jam = 0.0
		_shut = _way
		_shut_in = 0.6
		_pick_in = 0.0


## 달아날 쪽(바닥의 단위 벡터). 벽과 짐에 막히지 않고, 가던 쪽에서 많이 꺾지 않습니다.
## 바짝 쫓기지(blind) 않으면 동행을 보고 비켜 갑니다. 쫓기면 뒤만 돌아보느라, 발을 걸 채비를 하고 기다리는 동행(lure)에게 그대로 달려듭니다.
func escape(to: Vector2, blind: bool, lure := Vector2.INF) -> Vector2:
	var away := -Rules.ground(to).normalized()
	var shy := Vector2.ZERO
	if world.guest and not blind:
		var off := Rules.ground(world.guest.position - position)
		shy = off.normalized() * maxf(0.0, 1.0 - off.length() / 330.0) * 2.4
	elif blind and lure != Vector2.INF:
		var off := Rules.ground(lure - position)
		if off.length() < 330.0 and off.normalized().dot(away) > 0.15:
			shy = off.normalized() * -1.6
	var home := Rules.ground(_home - position)
	var pull := clampf((home.length() - LEASH * 0.6) / (LEASH * 0.4), 0.0, 1.6)
	var best := _way
	var most := -INF
	if _rooms_at != position:      # 동행이 설 자리를 고르며 같은 자리에서 여러 번 묻습니다. 길을 재는 것은 한 번만 합니다
		_rooms_at = position
		_rooms.resize(WAYS)
		for i in WAYS:
			_rooms[i] = world.walk_way(position, Rules.screen(Vector2.from_angle(TAU * i / WAYS)), 230.0) / 230.0
	for i in WAYS:
		var way := Vector2.from_angle(TAU * i / WAYS)
		var room := _rooms[i]
		var score := way.dot(away) * 1.0 + room * 1.5 + way.dot(_way) * 0.35 + way.dot(home.normalized()) * pull - way.dot(shy)
		score -= maxf(0.0, 0.3 - room) * 16.0      # 구석에 몰려도 벽을 보고 뛰지 않습니다
		if _shut_in > 0.0 and way.dot(_shut) > 0.6:
			score -= 8.0
		if score > most:
			most = score
			best = way
	return best


## 동행의 발에 걸렸습니다. 달리던 쪽으로 붕 떠서 엎어집니다.
func trip() -> void:
	facing = Rules.screen(_way).normalized()
	slide = Vector2.ZERO
	_struck = false
	enter("trip")
	world.freeze(0.05)
	Sound.play("trip", -1.0)
	Sound.play("goblin_yelp", -3.0, 0.08)


## 엎어지는 동안. 배가 땅에 닿을 때 훔친 것을 앞으로 쏟습니다.
func _tumble(dt: float) -> void:
	var x := clampf(t / rules.trip, 0.0, 1.0)
	position = world.settle(position + facing * float(rules.trip_far) / float(rules.trip) * 2.0 * (1.0 - x) * dt)
	air = 26.0 * sin(minf(x / SPLAT, 1.0) * PI)
	air_speed = 0.0
	figure.position.y = -air
	if x >= SPLAT and not _struck:
		_struck = true
		world.dust(position + facing * 20.0, 12)
		world.shake(5.0)
		Sound.play("fall", -2.0)
		if not stolen.is_empty():
			world.loot.spill(stolen, position + facing * 26.0, facing)
			stolen = {}
		world.speech.say(self, (LINES.tripped as Array).pick_random(), 0.35, 1.3)
	if x >= 1.0:
		air = 0.0
		figure.position.y = 0.0
		_hop_in = rules.hop_every
		enter("sprawl")


## 끝내 놓쳤습니다. 자루째 흘리고 숲으로 달아납니다. 쓰러뜨린 것으로 셉니다.
func _drop_and_go() -> void:
	world.speech.say(self, LINES.away[0], 0.0, 1.0)
	Sound.play("sack_drop", -1.0)
	world.loot.drop_sack(stolen, position)
	stolen = {}
	enter("away")


# --- 새총 ---

func _think_sling(dt: float, to: Vector2) -> void:
	facing = to.normalized()
	var d := Rules.span(to)
	if d < rules.near and _hops > 0:
		_shout("back", 5.0)
		_spring(to)
	elif d > rules.far or not world.open_line(position, world.hero.position):
		_walk(dt, world.hero.position)
	elif _wait <= 0.0:
		locked = false
		enter("warn")
		Sound.play("sling_pull", -5.0)


## 쏜 돌멩이가 주인공을 맞혔습니다.
func scored() -> void:
	if alive() and state in ["strike", "rest", "idle"]:
		_shout("giggle", 0.0)
		Sound.play("goblin_giggle", -4.0)
		enter("giggle")


# --- 깡충 물러나기 ---

func _spring(to: Vector2) -> void:
	var away := escape(to, true)
	_hop_from = position
	_hop_to = world.settle(position + Rules.screen(away) * float(rules.hop))
	_hops -= 1
	_hop_in = rules.hop_every
	slide = Vector2.ZERO
	facing = to.normalized()
	enter("hop")
	Sound.play("goblin_hop", -8.0, 0.1)


func _hop() -> void:
	var x := clampf(t / rules.hop_time, 0.0, 1.0)
	position = _hop_from.lerp(_hop_to, x)
	air = float(rules.hop_high) * 4.0 * x * (1.0 - x)
	air_speed = 0.0
	figure.position.y = -air
	facing = (world.hero.position - position).normalized()
	if x < 1.0:
		return
	air = 0.0
	figure.position.y = 0.0
	world.dust(position, 3)
	_wait = maxf(_wait, 0.2)
	enter("idle")


# --- 맞기 ---

func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	if state == "hop":
		air_speed = 0.0
	locked = false
	var flat := [t, facing] if state == "sprawl" else []
	super(damage, way, push, heavy)
	if not flat.is_empty() and state == "stagger":      # 엎어진 채로 맞으면 그대로 엎어져 있습니다
		state = "sprawl"
		t = flat[0]
		facing = flat[1]
	if not stolen.is_empty():
		world.loot.spill(stolen, position, way)
		stolen = {}
		_hop_in = rules.hop_every
		if alive():
			_shout("spill", 0.0)
	Sound.play("goblin_yelp", -3.0 if alive() else 0.0, 0.1)


## 이미 달려들고 있어도 맞으면 멈춥니다. 도적보다 가볍습니다.
func fling(way: Vector2, push: float) -> void:
	super(way, push * 0.9)


## 같은 말을 every 초 안에 되풀이하지 않습니다.
func _shout(what: String, every: float) -> void:
	if _said.has(what) and world.clock - _said[what] < every:
		return
	_said[what] = world.clock
	world.speech.say(self, (LINES[what] as Array).pick_random(), 0.0, 1.25)


# --- 보이는 것 ---

## 한 동작을 t 초 지난 때의 장으로. 한 번만 흐릅니다.
func _once(motion: String, from: int, to: int, x: float) -> void:
	figure.show_frame(motion, from + clampi(int(x * (to - from + 1)), 0, to - from), facing)


func _round(motion: String, fps: float) -> void:
	figure.show_frame(motion, int(t * fps) % maxi(figure.columns(motion), 1), facing)


func _show(moved: float) -> void:
	figure.position.x = 0.0
	match state:
		"warn":
			if knife():      # 웅크려 엉덩이를 씰룩거리다가, 방향을 굳히면 멈춥니다
				var x: float = t / rules.warn
				figure.show_frame("snatch", clampi(int(x * 7.0), 0, 2) if x < 0.42 else (2 + int(t * 9.0) % 2 if not locked else 3), facing)
			else:
				_once("aim", 0, 5, t / rules.warn)
				if locked:
					figure.position.x = roundf(sin(t * 70.0))
		"strike":
			if knife():
				_once("snatch", 4, 7, t / rules.strike)
			else:
				_once("aim", 6, 7, t / 0.22)
		"rest":
			if knife():
				_once("snatch", 8, 9, t / rules.rest)
			else:
				_once("aim", 8, 9, minf(t / 0.4, 1.0))
		"flee", "away":
			_lap += moved
			figure.show_frame("run", int(_lap / RUN_LAP * figure.columns("run")) % maxi(figure.columns("run"), 1), facing)
		"tease":
			_round("tease", 10.0)
		"giggle":
			_round("laugh", 11.0)
		"start":
			figure.position.y = -air - 14.0 * sin(clampf(t / 0.22, 0.0, 1.0) * PI)
			_once("hurt", 0, 1, t / 0.26)
		"hop":
			_once("hop", 0, figure.columns("hop") - 1, t / rules.hop_time)
		"stagger":
			figure.position.x = roundf(sin(t * 50.0) * 2.0 * (1.0 - t / rules.stagger))
			_once("hurt", 0, figure.columns("hurt") - 1, t / rules.stagger)
		"flung":
			_once("down", 0, 3, t / 0.4)
		"trip":
			if figure.columns("trip") > 0:
				_once("trip", 0, 5, t / rules.trip)
			else:
				_once("down", 0, 3, t / rules.trip)
		"sprawl":
			if figure.columns("trip") > 0:
				figure.show_frame("trip", 6 + int(t * 9.0) % maxi(figure.columns("trip") - 6, 1), facing)
			else:
				figure.show_frame("down", 4 + int(t * 9.0) % maxi(figure.columns("down") - 4, 1), facing)
		"lie", "dead":
			var whole := maxi(figure.columns("down") - 4, 1)
			figure.show_frame("down", 4 + int(t * 9.0) % whole, facing)
			figure.modulate.a = 1.0
		_:
			if moved > 0.2:
				_lap += moved
				var quick := moved > 2.2
				var motion := "run" if quick else "sneak"
				if figure.columns("sneak") == 0:
					motion = "run"
				var count := maxi(figure.columns(motion), 1)
				figure.show_frame(motion, int(_lap / (RUN_LAP if motion == "run" else CREEP_LAP) * count) % count, facing)
			else:
				figure.show_frame("idle", int(_breath * BREATH) % maxi(figure.columns("idle"), 1), facing)


func _draw() -> void:
	var size := clampf(1.0 - air / 260.0, 0.45, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 30.0 * size, Color(0.03, 0.02, 0.05, 0.52 * size))
