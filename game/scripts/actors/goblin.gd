class_name Goblin
extends Bandit
## 길에서 만나는 고블린 둘. 값은 rules.gd 의 GOBLIN_KNIFE 와 GOBLIN_SLING 입니다.
## 녹슨 단검(goblin_knife): 살금살금 다가와 달려들어 금화나 산딸기를 낚아채고 달아납니다. 멀어지면 돌아서서 놀리고, 끝까지 놓치면 자루를 흘리고 갑니다.
## 새총(goblin_sling): 멀리서 돌멩이를 쏘고, 다가가면 깡충깡충 물러납니다.
##
## 상태(Bandit 의 것에 더한 것): hop 깡충 물러남, flee 훔친 것을 들고 달아남, tease 돌아서서 놀림, start 놀리다 들켜 화들짝 놀람, giggle 맞히고 킥킥 웃음, away 자루를 흘리고 숲으로 달아남,
##   trip 동행의 발에 걸려 앞으로 엎어짐, sprawl 엎어져 별을 봄(이때도 벨 수 있음).
##
## 늑대와의 싸움에 끼어든 고블린(적의 줄의 {"guest": true}. 둘째 날의 늑대굴)은 늑대와 한편이 아니라 구경꾼이고, 값은 Rules.GOBLIN_GUEST 입니다. 쓰러지지 않습니다: 맞으면 나동그라져 한참 별을 보다가 벌떡 일어납니다.
## 늑대가 모두 달아나면 싸움이 끝나고, 고블린은 훔친 것을 흘리고 그 자리에 멈춥니다(calm). 이어지는 장면(world/sack.gd)이 데려갑니다.
##   새총은 바위턱 위에 올라앉아({"ledge": true}) 내려오지 않고 쏩니다. 돌멩이가 길에 선 늑대를 맞히면 늑대가 움찔합니다(pebble.gd). 에일라의 화살에 맞거나 주인공이 턱 위로 올라오면 쏘지 못합니다.
##   단검은 턱 위에서 놀리다가 뛰어내려, 안개 속에서 등 뒤로 돌아가 살금살금 다가와 낚아챕니다. 늑대 곁을 지나다가 으르렁 소리에 화들짝 놀라기도 합니다.
##   상태: vault 턱에서 뛰어내림, topple 턱 위에서 뒤로 나자빠져 별을 봄, rise 벌떡 일어남, cower 턱 위에서 주인공과 마주쳐 움츠림.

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
	"wolf": ["히익!", "나, 난 맛없어!", "저기! 저쪽을 물어!"],
	"topple": ["아이고고!", "으갸갹!"],
	"again": ["안 아프거든!", "나 여기 있지~!"],
	"climbed": ["으악, 올라왔다!"],
	"oops": ["앗, 쟤 말고!", "어이쿠, 미안!"],
	"served": ["내 돌이잖아!", "그건 안 공평해!"],
	"vault": ["내 차례다!"],
	"fair": ["이것도 내 거! 공평하다!"],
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
var guest := false           # 늑대와의 싸움에 끼어든 고블린
var ledge := false           # 그 가운데 바위턱 위에 올라앉은 새총
var _up := false             # 단검 고블린이 아직 바위턱 위에 있는지
var _bold := false           # 때를 보다가 훔치러 뛰어드는 중인지
var _daze := 0.0             # 이번에 별을 보는 시간
var _patience := 0.0         # 줄을 당긴 채 때를 기다리는 남은 시간
var _spook_in := 0.0         # 다시 늑대에게 놀랄 수 있을 때까지
var _laugh_in := 0.0         # 다시 웃을 수 있을 때까지


func adorn(look: Dictionary) -> void:
	super(look)
	ledge = look.get("ledge", false)
	guest = ledge or look.get("guest", false)
	_up = guest and not ledge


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
	if guest:
		_wait = randf_range(Rules.GOBLIN_GUEST.first[0], Rules.GOBLIN_GUEST.first[1]) if knife() else randf_range(0.6, 2.2)


func knife() -> bool:
	return kind == "goblin_knife"


func counts() -> bool:
	return not guest


func ambushable() -> bool:
	return super() and not guest


func queues() -> bool:
	return knife() and not guest


func keeps_turn() -> bool:
	return state in ["idle", "warn", "strike"]


func roams() -> bool:
	return true


func aims() -> float:
	return position.distance_to(world.hero.position) + 200.0 if ledge else super()


## 쏜 돌멩이가 날아가는 빠르기(1초에 px).
func pace() -> float:
	return Rules.GOBLIN_GUEST.stone if guest else rules.stone_speed


func overhead() -> bool:
	return state in ["hop", "away", "strike", "trip", "sprawl", "vault", "topple", "rise"]      # 달려드는 동안에는 주인공을 스치고 지나갑니다. 엎어진 몸은 밀지 않습니다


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
	return alive() and state not in ["lie", "away", "vault", "topple", "rise"] and not (guest and state in ["trip", "sprawl"])


## 벼르는 것이 at 에 선 사람에게 닿기까지 남은 시간. 벼르지 않으면 INF 입니다. 늑대는 주인공에게 이것과 어중간하게 겹쳐 덤비지 않습니다(Party.clear_of).
func due(at: Vector2) -> float:
	if state != "warn" or (ledge and not locked):      # 때를 보며 겨누기만 하는 동안에는 언제 쏠지 모릅니다
		return INF
	return rules.warn - t + (float(rules.strike) * 0.5 if knife() else position.distance_to(at) / pace())


func marks() -> Array[Dictionary]:
	if not knife():
		return []      # 돌멩이의 길은 화살과 같은 줄로 그립니다
	return [{"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": float(rules.dash) + radius, "wide": rules.wide}]


func step(dt: float) -> void:
	if away:
		return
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
	if guest:
		_mind_guest(dt)
	match state:
		"idle":
			if awake and hero.alive():
				if ledge:
					_think_ledge(to)
				elif guest:
					_think_thief(dt, to)
				elif knife():
					_think_knife(dt, to)
				else:
					_think_sling(dt, to)
			elif not awake and not guest and Rules.span(_home - position) > 40.0:      # 쫓다가 놓쳤으면 놀던 자리로 돌아갑니다
				facing = (_home - position).normalized()
				_walk(dt, _home, 0.6)
		"warn":
			if ledge and not locked:
				_hold(dt, to)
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
				_wait = _pause() if guest else randf_range(0.1, 0.5)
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
				_wait = maxf(_wait, 0.3) if guest else 0.3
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
			if guest:
				if t >= _daze:
					enter("rise")
			elif t >= rules.sprawl:
				_wait = 0.4
				enter("idle")
		"vault":
			_vault()
		"topple":
			_topple()
		"rise":
			_rise()
		"cower":
			facing = to.normalized()
			if Rules.span(to) > float(Rules.GOBLIN_GUEST.climb) + 50.0:
				_wait = 0.5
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
		var stone := Pebble.new()
		stone.over = _wall_far(facing) if ledge else 0.0
		world.launch(stone, self, facing)
		Sound.play("sling_shot", -2.0)


## 낮게 달려들며 지나가는 길에 있던 주인공에게서 낚아챕니다.
func _dash(dt: float) -> void:
	var x := clampf(t / rules.strike, 0.0, 1.0)
	var pace: float = rules.dash / rules.strike * (1.5 - x)      # 처음이 빠르고 끝에서 잦아듭니다(모두 더하면 dash)
	position = world.settle(position + Rules.screen(Rules.ground(facing).normalized()) * pace * dt)
	if not _struck and Rules.span(world.hero.position - position) < rules.wide * 0.5 + world.hero.radius * 0.5:
		_struck = true
		if world.hero_hit(rules.damage, facing, 26.0):
			world.party.note(world.party.struck, "snatch")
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
	_shout("fair" if guest and not _said.has("fair") else "grab", 0.0)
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
	if guest:
		_wait = _pause()
		enter("idle")
		return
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
	world.party.note(world.party.struck, "stone")
	if alive() and state in ["strike", "rest", "idle"]:
		_shout("giggle", 0.0)
		Sound.play("goblin_giggle", -4.0)
		_laugh_in = Rules.GOBLIN_GUEST.laugh
		enter("giggle")


# --- 늑대와의 싸움에 끼어든 고블린 ---

## 다음에 쏘거나 훔치러 오기까지 쉬는 시간.
func _pause() -> float:
	var every: Array = Rules.GOBLIN_GUEST.steal if knife() else Rules.GOBLIN_GUEST.shoot
	return randf_range(every[0], every[1])


## 둘레의 안개가 걷혀 있어, 겨누고 낄낄대는 것이 보입니다. 단검 고블린은 늑대 곁을 지나다가 놀랍니다.
func _mind_guest(dt: float) -> void:
	_spook_in -= dt
	_laugh_in -= dt
	if world.mist:
		world.mist.lamp(self, Rules.GOBLIN_GUEST.lamp[0 if ledge else 1])
	if not awake or not knife() or _up or _spook_in > 0.0 or state not in ["idle", "flee"]:
		return
	for foe in world.foes:
		if foe is Wolf and (foe as Wolf).snarls_at(self, Rules.GOBLIN_GUEST.near):
			_spook_in = Rules.GOBLIN_GUEST.scare
			_bold = false
			_wait = maxf(_wait, 1.5)
			_shout("wolf", 2.0)
			Sound.play("goblin_yelp", -5.0, 0.1)
			_spring(foe.position - position)
			return


## 턱 위의 새총: 번갈아 가며 겨눕니다(_hold). 주인공이 다치면 배를 잡고 웃느라 잠깐 손을 놓습니다.
func _think_ledge(to: Vector2) -> void:
	facing = to.normalized()
	var d := Rules.span(to)
	if d < float(Rules.GOBLIN_GUEST.climb) and world.open_line(position, world.hero.position):
		_shout("climbed", 3.0)
		Sound.play("goblin_yelp", -3.0, 0.08)
		enter("cower")
	elif world.hero.state == "hurt" and _laugh_in <= 0.0:
		_laugh_in = Rules.GOBLIN_GUEST.laugh
		_laugh()
	elif _wait <= 0.0:
		_patience = randf_range(Rules.GOBLIN_GUEST.hold[0], Rules.GOBLIN_GUEST.hold[1])
		locked = false
		enter("warn")
		Sound.play("sling_pull", -5.0)


## 줄을 다 당긴 채 따라 겨누다가, 주인공이 칼을 휘두르느라 멈춰 선 순간에 쏩니다. 오래 기다렸으면 그냥 쏩니다. 늑대의 공격과 어중간하게 겹치면 더 기다립니다.
func _hold(dt: float, to: Vector2) -> void:
	var full: float = rules.warn - rules.lock
	if t < full:
		return
	_patience -= dt
	var ready := _patience <= 0.0 or world.hero.state in ["attack", "release"]
	if not ready or not world.party.clear_of(null, world.hero, float(rules.lock) + to.length() / pace()):
		t = full - 0.001
		return
	facing = (to + _lead()).normalized()


## 칼을 휘두르는 주인공이 이제 내딛을 걸음(화면의 px). 그만큼 앞을 겨눠야 합니다. 선 자리를 겨누면 돌멩이가 늘 등 뒤로 지나갑니다.
func _lead() -> Vector2:
	var hero := world.hero
	var out := hero.slide / Actor.SLIDE_DRAG
	if hero.state == "attack" and not hero._stepped:
		out += hero.facing * world.lunge_room(hero.position, hero.facing, hero.blows[hero.stage].lunge)
	return out


## 단검: 턱 위에서 놀리다가(tease 의 그림) 뛰어내립니다. 그 뒤로는 늑대가 도는 자리의 바깥에서 주인공의 등 뒤로 돌아가 때를 보다가, 주인공이 싸우느라 바쁠 때 늑대 사이로 뛰어듭니다.
func _think_thief(dt: float, to: Vector2) -> void:
	facing = to.normalized()
	if _up:
		if _wait <= 0.0:
			_leap_down()
		return
	if _hop_in <= 0.0 and _sees_heavy(to):
		_spring(to)
		return
	var d := Rules.span(to)
	var far: float = Rules.GOBLIN_GUEST.lurk
	if not _bold:
		_bold = _wait <= 0.0 and (world.hero.state in ["attack", "hurt"] or t > 3.0)
		seat = rotate_toward(Rules.ground(-to).angle(), Rules.ground(-world.hero.facing).angle(), 0.5)
		var spot := world.settle(world.hero.position + Rules.screen(Vector2.from_angle(seat)) * far)
		if position.distance_to(spot) > 30.0:
			_walk(dt, spot, 1.0 if absf(d - far) > 110.0 else float(rules.creep) / float(rules.speed))
	elif d > float(rules.start) or not world.open_line(position, world.hero.position):
		_walk(dt, world.hero.position)
	elif world.party.clear_of(null, world.hero, float(rules.warn) + float(rules.strike) * 0.5):
		_bold = false
		locked = false
		enter("warn")
		Sound.play("goblin_giggle", -7.0)


## way 쪽으로 가다가 벽이 끝나는 데까지의 거리(화면의 px). 벽이 없으면 0 입니다. 턱에서 쏜 돌멩이는 거기까지 벽 위를 날아가고, 뛰어내리는 고블린은 그 너머에 내려섭니다.
func _wall_far(way: Vector2) -> float:
	var out := 0.0
	var far := position.distance_to(world.hero.position)
	var d := 0.0
	while d < far:
		d += 10.0
		if not world.open_line(position + way * d, position + way * d):
			out = d
	return out + 24.0 if out > 0.0 else 0.0


func _leap_down() -> void:
	_up = false
	var far := _wall_far(facing)
	if far <= 0.0:      # 턱이 아닌 데에 세운 것입니다
		return
	_hop_from = position
	_hop_to = world.settle(position + facing * (far + 20.0))
	_home = _hop_to
	enter("vault")
	_shout("vault", 0.0)
	Sound.play("goblin_hop", -4.0, 0.1)


func _vault() -> void:
	var x := clampf(t / float(Rules.GOBLIN_GUEST.vault), 0.0, 1.0)
	position = _hop_from.lerp(_hop_to, x)
	air = 90.0 * 4.0 * x * (1.0 - x)
	air_speed = 0.0
	figure.position.y = -air
	facing = (_hop_to - _hop_from).normalized()
	if x < 1.0:
		return
	air = 0.0
	figure.position.y = 0.0
	world.dust(position, 9)
	Sound.play("fall", -12.0)
	_wait = randf_range(0.2, 0.8)
	enter("idle")


## 베이거나 화살에 맞았습니다. way 는 맞은 쪽입니다. 단검은 그쪽으로 붕 떠서 엎어지며 훔친 것을 쏟고, 새총은 턱 위에서 뒤로 나자빠집니다.
func _knock(way: Vector2, cry := "topple") -> void:
	flash()
	locked = false
	slide = Vector2.ZERO
	air = 0.0
	air_speed = 0.0
	_struck = false
	_bold = false
	_daze = randf_range(Rules.GOBLIN_GUEST.dizzy[0], Rules.GOBLIN_GUEST.dizzy[1])
	Sound.play("goblin_yelp", -2.0, 0.1)
	if ledge:
		enter("topple")
		_shout(cry, 0.0)
		return
	_way = Rules.ground(way).normalized() if way != Vector2.ZERO else Rules.ground(-facing).normalized()
	facing = Rules.screen(_way).normalized()
	enter("trip")


func _topple() -> void:
	var x := minf(t / float(Rules.GOBLIN_GUEST.topple), 1.0)
	air = 26.0 * sin(minf(x / 0.8, 1.0) * PI)
	air_speed = 0.0
	figure.position.y = -air
	if x >= 0.8 and not _struck:
		_struck = true
		world.dust(position, 8)
		Sound.play("fall", -9.0)
	if t >= float(Rules.GOBLIN_GUEST.topple) + _daze:
		enter("rise")


## 벌떡 뛰어 일어납니다. 새총은 곧 다시 쏘고, 단검은 멀찍이 물러나 다음 때를 봅니다.
func _rise() -> void:
	var x := minf(t / float(Rules.GOBLIN_GUEST.rise), 1.0)
	air = 30.0 * 4.0 * x * (1.0 - x)
	air_speed = 0.0
	figure.position.y = -air
	if x < 1.0:
		return
	air = 0.0
	figure.position.y = 0.0
	_wait = _pause() if knife() else 0.8
	world.dust(position, 3)
	if awake:
		_shout("again", 0.0)
		Sound.play("goblin_giggle", -6.0)
	enter("idle")


## 쏜 돌멩이가 길에 선 늑대를 맞혔습니다.
func missed() -> void:
	if guest and state in ["strike", "rest", "idle"]:
		_shout("oops", 7.0)
		Sound.play("goblin_yelp", -8.0, 0.1)


## 제가 쏜 돌멩이에 도로 맞았습니다. 이미 나자빠져 있으면 그 위로 지나갑니다.
func served(way: Vector2) -> void:
	if can_be_hit():
		_knock(way, "served")


func _laugh() -> void:
	_shout("giggle", 3.0)
	Sound.play("goblin_giggle", -4.0)
	enter("giggle")


## 불에 데면 다치지 않고 펄쩍 뛰어 물러납니다.
func sear(damage: float) -> void:
	if not guest:
		super(damage)
		return
	_seared = 1.0
	if state in ["idle", "flee", "tease"] and _hop_in <= 0.0:
		_shout("spill", 1.0)
		_spring(world.hero.position - position)


## 늑대가 모두 달아나 싸움이 끝났습니다. 훔친 것을 흘리고, 하던 짓을 멈춘 채 그 자리에 섭니다. 엎어져 있던 것은 마저 일어납니다.
func calm() -> void:
	super()
	if not guest:
		return
	if not stolen.is_empty():
		world.loot.spill(stolen, position, facing)
		stolen = {}
	locked = false
	if state not in ["vault", "hop", "trip", "sprawl", "topple", "rise"]:
		enter("idle")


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
	enter("idle" if stolen.is_empty() or not guest else "flee")


# --- 맞기 ---

func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	if guest:
		if can_be_hit():
			_knock(way)
		return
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
		"vault":
			_once("hop", 0, figure.columns("hop") - 1, t / float(Rules.GOBLIN_GUEST.vault))
		"topple":
			if t < float(Rules.GOBLIN_GUEST.topple):
				_once("down", 0, 3, t / float(Rules.GOBLIN_GUEST.topple))
			else:
				figure.show_frame("down", 4 + int(t * 9.0) % maxi(figure.columns("down") - 4, 1), facing)
		"rise":
			_once("hop", 0, figure.columns("hop") - 1, t / float(Rules.GOBLIN_GUEST.rise))
		"cower":
			figure.position.x = roundf(sin(t * 60.0))
			figure.show_frame("hurt", int(t * 10.0) % 2, facing)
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
			if _up and awake:
				_round("tease", 10.0)
			elif moved > 0.2:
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
