class_name Grove
extends Sack
## 감자 자루 이야기의 뒷부분인 거미의 숲(red_forest 의 셋째 싸움)입니다. 앞부분과 고블린 셋, 감자 자루는 바탕(sack.gd)에 있고, 자리와 대사는 tools/art/red_fights.py 의 COCOON, FAIR 입니다.
## cocoon 거미의 숲에 들어서면: 감자 자루와 고블린 셋이 거미줄에 감겨 나무에 매달려 있습니다(pod.gd). 읍! 으브브! 쉿, 위에 있어요. 땅에 그림자가 커지고 거미가 실을 타고 내려옵니다. 그대로 싸움이 이어집니다.
##        싸우는 동안 고치를 베어 주면 고블린이 떨어져 나와 거듭니다(값은 Rules.POD). 새총 둘은 멀찍이서 거미의 눈에 돌멩이를 쏘아 잠깐 휘청이게 하고, 단검 고블린은 자루를 주워 안고 토비의 뒤에 숨습니다.
##        고치의 실은 거미의 실과 이어져 있습니다: 베면 거미가 알아채고 달려오고(Spider.feel), 열리는 순간 곁에 있거나 실에 매달려 있으면 걸려듭니다(Spider.lash). 거미가 고치 위로 떨어지면 제 무게로 끊습니다(crushed).
## fair   이긴 뒤: 아직 매달려 있는 고블린은 에일라가 화살로 내려 줍니다. 셋은 머리를 맞대고 쑥덕거리더니 자루를 들고 달아납니다. 넷이 어이없어하는데, 자루에 버섯을 한 아름 얹어 돌아와 내밉니다. "이제…… 공평하다."
## 고블린은 앞에서와 같이 싸우는 적이 아니라 벨 수도, 거미에게 맞지도 않습니다.

const HIGH := 78.0              # 고치에서 떨어지는 높이와 시간
const DROP := 0.2
const SKY := 720.0              # 거미가 내려오기 시작하는 높이(화면의 위쪽 바깥)와, 눈앞에 멈춰 매달리는 높이
const LOOM := 196.0
const OFFER := Vector2(34, -18) # 자루를 두 손으로 내밀 때 자루의 밑이 놓이는 자리(오른쪽을 볼 때, 발에서)
const PACK := 0.42              # 토비가 자루를 어깨 너머로 넘기는 시간
const HEAP := Vector2(-1, -33)  # 자루의 주둥이에 얹은 버섯의 자리(자루의 밑에서)
const PLUS := [["priest", "toss"], ["spider", "hang"], ["spider", "land"], ["spider", "rear"], ["elf", "shoot"], ["goblin_sling", "down"], ["goblin_knife", "down"], ["goblin_knife", "idle"], ["goblin_sling", "idle"], ["priest", "bless"]]      # 미리 읽어 둘 그림

var _pods := {}                 # 매달린 것: 고블린 셋(GANG 의 이름)과 감자 자루(load) → Pod
var _out := {}                  # 고치에서 나온 고블린 → {t 나온 뒤의 시간, do 하는 일, s 그 일을 한 시간, post 서 있을 자리, next 다음 돌멩이까지}
var _stones: Array[Dictionary] = []
var _sky := Node2D.new()        # 날아가는 돌멩이를 그립니다
var _said := {}                 # 이 싸움에서 이미 외친 말
var _since := 0.0               # 거미와 싸운 시간
var _heap := Sprite2D.new()     # 자루에 얹은 버섯
var _piled := false
var _offering := false          # 자루를 두 손으로 앞에 내미는 중인지
var _fall_t := -1.0             # 실이 끊긴 자루가 떨어지는 시간. 음수면 떨어지지 않습니다
var _pack_t := -1.0             # 토비가 자루를 등짐에 넣는 시간
var _thread := {}               # 거미가 실을 타고 내려오는 중인 것: from, to 높이, sec, t, fast


func setup(rules: Dictionary) -> void:
	super(rules)
	for id: String in _rules.cocoon.hung:
		var row: Array = _rules.cocoon.hung[id]
		var pod := Pod.new()
		pod.setup(row[2], _at(row), false)
		pod.set_broken(true)
		world.people_layer().add_child(pod)
		world.props.append(pod)
		_pods[id] = pod
	world._patched = false
	_heap.texture = load("res://assets/props/mushroom_heap.png")
	_heap.centered = false
	_heap.offset = Vector2(-34, -24)
	_heap.position = HEAP
	_heap.visible = false
	_bag.add_child(_heap)
	_sky.draw.connect(_draw_stones)
	world.people_layer().add_child(_sky)
	_warming.append_array(PLUS)


func stop() -> void:
	super()
	_out.clear()
	_stones.clear()
	_sky.queue_redraw()
	_thread.clear()


func _open(act: String) -> void:
	if act == "cocoon":
		_cocoon()
	else:
		super(act)


func _after() -> void:
	if world.fight > 2 and world._seen.has(2) and not did("fair"):
		_fair()
	else:
		super()


## 웃음이 끊긴 뒤부터 고치가 매달려 있습니다. 자루를 돌려받은 뒤에는 빈 고치만 남습니다.
func _lay() -> void:
	super()
	_out.clear()
	_said.clear()
	_since = 0.0
	_piled = false
	_offering = false
	_fall_t = -1.0
	_pack_t = -1.0
	var there := world.fight > 1
	var over := did("fair") or (world.fight > 2 and not world._seen.has(2))      # 뒤엣것은 저녁부터 해 보는 판(--from)입니다
	for id: String in _pods:
		var pod: Pod = _pods[id]
		pod.bundle()
		pod.set_broken(not there or (id == "load" and over))
		if over:
			pod.unwrap()
		if world.mist:
			world.mist.lamp(pod, float(_rules.cocoon.clear.pod) if there and not pod.empty else 0.0)
	if world.breeze:
		world.breeze.set_bright(world.fight > 2)
	var spider := _spider()
	if world.fight == 2 and spider != null:
		spider.away = not world._seen.has(2)
		spider.facing = Vector2(0.4, 1.0).normalized()


func _mind(dt: float) -> void:
	if _fall_t >= 0.0:
		_fall_t += dt
	if _pack_t >= 0.0:
		_pack_t += dt
		if _pack_t >= PACK:
			_stow()
	super(dt)
	for pod: Pod in _pods.values():
		if not pod.broken:
			pod.step(dt)
	for id: String in _out:
		_get_up(id, dt)
		if beat == "" and world.fighting and world.fight == 2 and _out[id].do != "fall":
			if id == "thief":
				_cling(dt)
			else:
				_sling(id, dt)
	_fly(dt)
	if not _thread.is_empty():
		_let_down(dt)
	if beat == "" and world.fighting and world.fight == 2:
		_plead(dt)
	if moment == "huddle":      # 쑥덕거리는 머리가 번갈아 까딱입니다
		var late := 0.0
		for one: Rascal in _gang.values():
			one.figure.position.y = -roundf(absf(sin(world.clock * 7.0 + late)) * 4.0) if one.idle() else 0.0
			late += 1.1


## 매달린 셋의 눈이 거미를 좇습니다. 주인공이 곁에 오면 풀어 달라고 버둥거리고, 한동안 아무도 풀어 주지 않으면 토비가 한 번 일러 줍니다.
func _plead(dt: float) -> void:
	var spider := _spider()
	if spider == null:
		return
	_since += dt
	if _since > float(_rules.cocoon.remind) and _out.is_empty() and not _said.has("free") and _mate("priest").mode != "down":
		_said["free"] = true
		world.speech.say(_mate("priest"), _rules.cocoon.lines.free[1], 0.0, 2.2, "토비")
	for id: String in GANG:
		var pod: Pod = _pods[id]
		if pod.empty:
			continue
		pod.look(spider.position)
		if randf() < dt * 0.12:
			pod.squirm(0.8)
		if not _said.has(id) and Rules.span(world.hero.position - pod.position) < 250.0:
			_said[id] = true
			pod.squirm(1.6)
			world.speech.say(pod, _rules.cocoon.lines.mmph[1], 0.0, 1.4)


func _spider() -> Spider:
	for foe in world.foes:
		if foe is Spider:
			return foe
	return null


# --- 고치를 베기 ---

func struck(blow: Dictionary, fire := false) -> void:
	if beat != "" or not world.fighting:
		return
	var hero := world.hero
	for id: String in GANG:
		var pod: Pod = _pods[id]
		if pod.empty or pod.broken or not Rules.in_arc(hero.position, hero.facing, pod.position, Rules.POD.body, blow.reach, blow.arc):
			continue
		var way := (pod.position - hero.position).normalized()
		world.splash(pod.middle(), way, 12, 0.9, Webs.EMBER if fire else Webs.WHITE)
		world.freeze(0.04)
		_noise("web_cut", -1.0, "cloth_wipe", 0.0)
		var spider := _spider()
		if spider != null:      # 실이 울려, 땅에 있는 거미가 압니다
			spider.feel(hero)
		if pod.cut(INF if fire else float(blow.damage), way):
			_let_go(id, way)


func targets() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if beat == "" and world.fighting and world.fight == 2:
		for id: String in GANG:
			if not _pods[id].empty and not _pods[id].broken:
				out.append(_pods[id].position)
	return out


## 거미가 고치 위로 떨어지면 제 무게로 실을 끊습니다. 고치 곁에서 떨어지게 꾀어도 됩니다.
func crushed(at: Vector2, reach: float) -> void:
	if beat != "" or not world.fighting:
		return
	for id: String in GANG:
		var pod: Pod = _pods[id]
		if not pod.empty and not pod.broken and Rules.span(pod.position - at) < reach + float(Rules.POD.body):
			var way := (pod.position - at).normalized()
			_noise("web_cut", 0.0, "cloth_wipe", 0.0)
			pod.cut(INF, way)
			_let_go(id, way)


## 고치가 열리고 고블린이 떨어집니다.
func _let_go(id: String, way := Vector2.DOWN) -> void:
	var pod: Pod = _pods[id]
	if pod.empty:
		return
	pod.unwrap()
	pod.push(1.1 if way.x < 0.0 else -1.1)
	world.splash(pod.middle(), way, 26, 1.2, Webs.WHITE)
	Sound.play("goblin_yelp", -3.0, 0.12)
	var one: Rascal = _gang[id]
	_stand(one, world.settle(pod.position + Vector2(0, 8)), world.hero.position)
	one.facing = Vector2(0.1, 1.0).normalized()
	one.figure.position.y = -HIGH
	_pose(one, "down", 0, 1)
	_out[id] = {"t": 0.0, "do": "fall", "s": 0.0, "post": Vector2.INF, "next": float(Rules.POD.first)}
	if world.mist:      # 안개가 걷힌 자리가 고치에서 고블린에게로 옮겨 갑니다
		world.mist.lamp(pod, 0.0)
		world.mist.lamp(one, _rules.cocoon.clear.goblin)
	if id == "thief" and not (_pods.load as Pod).broken:      # 곁에 매달린 자루도 함께 떨어집니다
		_drop_load()
	var spider := _spider()
	if spider != null and beat == "" and world.fighting and spider.lash(pod.position):      # 팽팽하던 실이 튕깁니다
		world.freeze(0.08)
		_noise("web_cut", 2.0, "cloth_wipe", 2.0)


## 실이 끊긴 자루가 땅에 떨어집니다.
func _drop_load() -> void:
	var hung: Pod = _pods.load
	hung.set_broken(true)
	_carry(null)
	_sack.position = world.settle(hung.position + Vector2(0, 6))
	_sack.modulate = Color.WHITE
	_sack.visible = true
	_fall_t = 0.0


## 떨어져서 별을 보다가 벌떡 일어납니다.
func _get_up(id: String, dt: float) -> void:
	var job: Dictionary = _out[id]
	if job.do != "fall":
		return
	var one: Rascal = _gang[id]
	var was: float = job.t
	job.t += dt
	if was < DROP:
		one.figure.position.y = -HIGH * (1.0 - pow(minf(job.t / DROP, 1.0), 2.0))
		if job.t >= DROP:
			one.figure.position.y = 0.0
			_pose(one, "down", 1, 11, 10.0, 3)
			world.dust(one.position, 8)
			Sound.play("roll", -5.0, 0.1)
	elif job.t >= float(Rules.POD.daze):
		_free(one)
		_shout(one, "saved")
		Sound.play("goblin_hop", -8.0, 0.1)
		job.do = "up"
		job.s = 0.0


## 싸움마다 한 번만 외치는 말.
func _shout(one: Rascal, line: String) -> void:
	if beat == "" and not _said.has(line):
		_said[line] = true
		world.speech.say(one, _rules.cocoon.lines[line][1], 0.0, 1.5)


## 거미의 소리. 거미의 싸움과 함께 들어오는 파일이라, 아직 없으면 비슷한 소리(spare)로 대신합니다.
func _noise(id: String, db: float, spare: String, spare_db: float) -> void:
	if Sound.has(id):
		Sound.play(id, db, 0.1)
	else:
		Sound.play(spare, spare_db, 0.1)


# --- 풀려난 고블린이 거들기 ---

## 새총을 든 고블린. 거미에게서 떨어진 자리로 달려가, 땅에 내려와 있는 거미의 눈에 돌멩이를 쏩니다.
func _sling(id: String, dt: float) -> void:
	var one: Rascal = _gang[id]
	var job: Dictionary = _out[id]
	var spider := _spider()
	if spider == null or not spider.alive():
		return
	job.s += dt
	if job.do in ["go", "wait"]:
		job.next -= dt
	match job.do:
		"up":
			_take_post(id, spider)
		"go":
			if one.idle():
				job.do = "wait"
		"wait":
			one.look_at_spot(spider.position)
			var gap := Rules.span(spider.position - one.position)
			var far := gap > float(Rules.POD.far)
			if job.s > 0.5 and (far or (gap < float(Rules.POD.shy) and not spider.overhead())):
				_take_post(id, spider)
			elif job.next <= 0.0 and not far and _worth(spider, job.next) and not _out.values().any(func(other: Dictionary) -> bool: return other.do == "aim"):
				_do(job, "aim")
				_pose(one, "aim", 0, 6, 6.0 / Rules.POD.aim)
				Sound.play("sling_pull", -6.0, 0.06)
		"aim":
			one.look_at_spot(spider.position)
			if job.s >= float(Rules.POD.aim) and (spider.opens() or spider.aloft()):
				_do(job, "loose")
				job.next = float(Rules.POD.every)
				for other: Dictionary in _out.values():      # 둘이 한꺼번에 쏘지 않고 번갈아 쏩니다
					if other != job and other.do != "aim":
						other.next = maxf(other.next, float(Rules.POD.every) * 0.45)
				_pose(one, "aim", 6, 4, 8.0)
				Sound.play("sling_shot", -2.0, 0.05)
				_stones.append({"from": one.position + Vector2(signf(one.facing.x) * 30.0, -64.0), "to": _eye(spider), "at": spider, "by": one, "t": 0.0})
			elif job.s > float(Rules.POD.aim) + 2.5:      # 그새 실을 타고 올라가 버렸습니다
				_free(one)
				_do(job, "wait")
				job.next = 0.6
		"loose":
			if job.s > 0.5:
				_free(one)
				_do(job, "wait")


## 지금 쏠 만한지. 거미가 실에 매달려 있거나 묶인 사람을 덮치려 웅크린 때를 기다리고, 한동안 그런 때가 없으면 아무 때나 쏩니다.
func _worth(spider: Spider, late: float) -> bool:
	return spider.aloft() or (spider.opens() and (late < -float(Rules.POD.bide) or spider.lurks()))


func _do(job: Dictionary, what: String) -> void:
	job.do = what
	job.s = 0.0


## 거미에게서 떨어져 있고 다른 고블린이 서지 않은 자리 가운데 가까운 데로 달려갑니다. 싸움이 숲 밖으로 흘러 나가 정해 둔 자리가 모두 멀면, 거미에게서 본 넷의 뒤쪽 두 자리입니다.
func _take_post(id: String, spider: Spider) -> void:
	var one: Rascal = _gang[id]
	var job: Dictionary = _out[id]
	var best := one.position
	var least := INF
	var posts: Array = _rules.cocoon.posts.map(func(pair: Array) -> Vector2: return _at(pair))
	if posts.all(func(at: Vector2) -> bool: return Rules.span(at - spider.position) > float(Rules.POD.far)):
		var back := (world.party.pack.hub() - spider.position).normalized() * float(Rules.POD.shy) * 1.8
		posts = [world.settle(spider.position + back.rotated(0.5)), world.settle(spider.position + back.rotated(-0.5))]
	for at: Vector2 in posts:
		if _out.keys().any(func(other: String) -> bool: return other != id and (_out[other].post as Vector2).distance_to(at) < 60.0):
			continue
		var room := Rules.span(at - spider.position)
		var cost := one.position.distance_to(at)
		if room < float(Rules.POD.shy) * 1.35:
			cost += 3000.0 - room
		elif room > float(Rules.POD.far) * 0.85:
			cost += 1500.0 + room
		if cost < least:
			least = cost
			best = at
	_free(one)
	job.post = best
	_do(job, "go")
	one.walk(best, HASTE)


## 단검 고블린. 떨어진 자루를 주워 안고 토비의 뒤에 숨습니다. 거미의 반대쪽입니다.
func _cling(dt: float) -> void:
	var one: Rascal = _gang.thief
	var job: Dictionary = _out.thief
	var priest := _mate("priest")
	var spider := _spider()
	if priest == null or spider == null:
		return
	job.s -= dt
	if job.do == "up":
		_do(job, "fetch")
		one.walk(_sack.position + Vector2(-20, 2), HASTE, func() -> void:
			_carry(one)
			Sound.play("snatch", -6.0)
			_do(job, "hide"))
	elif job.do == "hide" and job.s <= 0.0:
		job.s = 0.2
		var off := (priest.position - spider.position).normalized()
		var at := world.settle(priest.position + Vector2(off.x * 50.0, off.y * 26.0 - 6.0))
		if one.position.distance_to(at) > (20.0 if one.staged == "" else 56.0):
			_free(one)
			one.walk(at, HASTE)
		elif one.staged == "":
			one.halt()
			_tremble(one)


func _eye(spider: Spider) -> Vector2:
	return spider.position + Vector2(spider.facing.x * 62.0, -52.0 + spider.facing.y * 16.0) + Vector2(0, -spider.air)


func _fly(dt: float) -> void:
	if _stones.is_empty():
		return
	for stone: Dictionary in _stones.duplicate():
		stone.t += dt
		if is_instance_valid(stone.at):
			stone.to = _eye(stone.at)
		if stone.t >= float(Rules.POD.fly):
			_stones.erase(stone)
			_sting(stone)
	_sky.position = Vector2(0, _stones.map(func(stone: Dictionary) -> float: return maxf(stone.from.y + 66.0, stone.to.y + 90.0)).max() if not _stones.is_empty() else 0.0)
	_sky.queue_redraw()


func _draw_stones() -> void:
	for stone: Dictionary in _stones:
		_draw_stone(_sky, stone.from, stone.to, 34.0, stone.t, Rules.POD.fly)


## 돌멩이가 거미의 눈에 맞습니다.
func _sting(stone: Dictionary) -> void:
	var way: Vector2 = (stone.to - stone.from).normalized()
	world.sparks(stone.to, way, 9, 1.0)
	var spider: Spider = stone.at if is_instance_valid(stone.at) else null
	if spider != null and spider.aloft():
		spider.shoot_down(Rules.POD.jolt, way)
	elif spider != null and spider.opens():
		spider.open_up(Rules.POD.open, true, way)
	else:      # 날아가는 사이에 뒤집혔거나 뛰어올랐습니다
		Sound.play("pebble_hit", -6.0, 0.1)
		return
	Sound.play("stone_hit", 0.0, 0.06)
	_shout(stone.by, "eye")


## 고블린의 자리와 하던 일을 거둡니다. 장면이 이어받을 때 부릅니다.
func _call_off() -> void:
	_stones.clear()
	_sky.queue_redraw()
	for id: String in _out:
		var one: Rascal = _gang[id]
		if _out[id].do != "fall":
			_free(one)
			one.halt()
			_do(_out[id], "up")


# --- 자루 ---

func _mind_sack() -> void:
	super()
	_heap.visible = _piled
	if _holder == _gang.thief and _offering:      # 두 손으로 앞에 내밉니다
		_sack.position = _holder.position + Vector2(0, 0.5)
		_bag.position = (OFFER + (_holder as Rascal).figure.position).round()
		_bag.flip_h = false
	if _fall_t >= 0.0 and _holder == null:      # 떨어져 한 번 튑니다
		var x := _fall_t / 0.24
		_bag.position.y = -96.0 * (1.0 - x * x) if x < 1.0 else -9.0 * maxf(0.0, sin(minf((_fall_t - 0.24) / 0.18, 1.0) * PI))
	if _pack_t >= 0.0:      # 어깨 너머로 넘겨 등짐에 넣습니다. 뒤로 넘어가면 몸에 가려집니다
		var y := _pack_t / PACK
		_bag.position += Vector2(46.0 * y, -58.0 * sin(y * PI * 0.62))
		_sack.position.y += -2.0 if y > 0.5 else 0.0


## 자루가 토비의 등짐 속으로 들어갔습니다.
func _stow() -> void:
	_pack_t = -1.0
	_piled = false
	_carry(null)


# --- 1. 매달린 고블린과 거미 ---

func _cocoon() -> void:
	var run := _start("cocoon")
	var at: Dictionary = _rules.cocoon
	var lines: Dictionary = at.lines
	var hero := world.hero
	var reed := _mate("reed") as FellowReed
	var elf := _mate("elf")
	var priest := _mate("priest")
	var folk := {"hero": hero, "reed": reed, "elf": elf, "priest": priest}
	var spider := _spider()
	var caught: Pod = _pods.thief

	# 넷이 거미줄이 걸린 숲으로 들어섭니다
	moment = "enter"
	_walk_to(_at(at.enter.hero), RUN * 0.8)
	for id: String in ["reed", "elf", "priest"]:
		_near_by(_mate(id), _at(at.enter[id]), 340.0)
		_send(id, at.enter[id], 275.0)
	for id: String in folk:
		_looks[folk[id]] = Vector2(-0.8, -0.6)
	_look_to(at.see_enter, 1.5)
	if not await _until(func() -> bool: return _road.is_empty() and world.party.mates.all(func(one: Fellow) -> bool: return not one.dashing()), 2.8, run):
		return
	for id: String in folk:
		_put(folk[id], _at(at.enter[id]))
	if not await _pass(0.3, run):
		return

	# 토비가 감자 자루를 찾아냅니다. 카메라가 물러나면 그 옆에 고치가 매달려 있습니다
	moment = "sack"
	_looks.erase(priest)
	priest.facing = Vector2(-1.0, -0.1).normalized()
	_pose(priest, "toss", 3, 1)      # 손을 뻗어 가리킵니다
	_look_to(at.see_sack, 0.9)
	if not await _bubble(priest, lines.there[1], run):
		return
	moment = "hung"
	_looks[priest] = Vector2(-1.0, -0.4)
	_look_to(at.see_hung, 1.5)
	if not await _bubble(priest, lines.what[1], run):
		return

	# 고치 속에서 고블린이 버둥거립니다
	moment = "squirm"
	_free(priest)
	world.speech.clear()
	_look_to(at.see_squirm, 0.6)
	if not await _pass(0.5, run):
		return
	caught.squirm(1.9)
	Sound.play("goblin_yelp", -9.0, 0.0)
	if not await _bubble(caught, lines.mmph[1], run, 1.8):
		return

	# 쉿. 곡이 멎고, 떨어지던 잎도 느려집니다
	moment = "hush"
	for pod: Pod in _pods.values():
		pod.hush()
	Sound.stop_music(0.7)
	Sound.loop("wind_hush", -22.0, LANE)
	_breathe(1.0, 0.15)
	_looks[elf] = Vector2(-0.4, -1.0)
	_look_to(at.see_hush, 0.8)
	if not await _bubble(elf, lines.above[1], run, 2.0):
		return

	# 땅에 그림자가 커집니다
	moment = "shade"
	world.speech.clear()
	for id: String in folk:
		_looks[folk[id]] = Vector2(-0.7, -0.75)
	_look_to(at.see_drop, 1.2)
	if spider != null:
		spider.away = false
		spider.position = _at(_rules.grove)
		spider.facing = Vector2(0.4, 1.0).normalized()
		spider.move = "drop"
		spider.enter("hang")
		spider.modulate.a = 0.0
		_pose(spider, "hang", 0, maxi(spider.figure.columns("hang"), 1), Spider.HANG_FPS, 0)
		_thread = {"from": SKY, "to": SKY, "sec": 1.3, "t": 0.0, "fast": false}
		if world.mist:
			world.mist.lamp(spider, at.clear.spider)
	if not await _pass(1.3, run):
		return

	# 거미가 실을 타고 내려와, 눈앞에 멈춰 매달립니다
	moment = "down"
	_thread = {"from": SKY, "to": LOOM, "sec": 1.7, "t": 0.0, "fast": false}
	_noise("spider_thread", -3.0, "bow_draw", -4.0)
	if not await _pass(0.9, run):
		return
	for id: String in GANG:
		(_pods[id] as Pod).look(_at(_rules.grove))
		(_pods[id] as Pod).squirm(1.0)
	Sound.play("goblin_yelp", -10.0, 0.1)
	_looks.erase(priest)
	priest.facing = Vector2(-1.0, 0.0)
	_pose(priest, "panic", 2, 11, 13.0, 0)
	for id: String in ["hero", "reed", "elf"]:
		_looks[folk[id]] = _at(_rules.grove) - _at(at.enter[id])
	if not await _pass(1.5, run):
		return

	# 뚝 떨어져 몸을 세우고 쉿 소리를 냅니다. 리드가 칼을 뽑습니다
	moment = "land"
	_thread = {"from": LOOM, "to": 0.0, "sec": 0.2, "t": 0.0, "fast": true}
	if spider != null:
		_pose(spider, "land", 0, 2, 10.0)
	if not await _pass(0.2, run, true):
		return
	_touch_down()
	world.play_fight_music()
	if not await _pass(0.34, run):
		return
	moment = "rear"
	if spider != null:
		_pose(spider, "rear", 0, 7, 13.0, 3)
	_noise("spider_hiss", 2.0, "brute_roar", -3.0)      # 울부짖는 소리(spider_cry)는 싸우다가 거세질 때까지 아껴 둡니다
	world.shake(7.0)
	_look_to(at.see_end, 0.9)
	if not await _pass(0.3, run):
		return
	reed.facing = (_at(_rules.grove) - _at(at.enter.reed)).normalized()
	_pose(reed, "draw", 0, maxi(reed.figure.columns("draw"), 1), 13.0)
	reed.bare(true)
	Sound.play("blade_draw", -3.0)
	_pose(elf, "ready", 0, maxi(elf.figure.columns("ready"), 1), 6.0, 0)
	if not await _pass(0.95, run):
		return
	for id: String in folk:
		_put(folk[id], _at(at.enter[id]))
	_let_fight()
	_close()


## 실에 매달린 거미의 높이와, 바닥에서 차츰 커지는 그림자.
func _let_down(dt: float) -> void:
	_thread.t += dt
	var spider := _spider()
	if spider == null:
		return
	var x := clampf(_thread.t / _thread.sec, 0.0, 1.0)
	spider._high = lerpf(_thread.from, _thread.to, x * x if _thread.fast else x * (2.0 - x))
	spider.figure.position = Vector2(0.0 if _thread.fast else roundf(3.0 * sin(world.clock * 2.6)), -spider._high)
	spider.modulate.a = move_toward(spider.modulate.a, 1.0, dt * 1.6)
	spider.t = float(Rules.SPIDER_MOVES.drop.follow) * clampf(spider.t / float(Rules.SPIDER_MOVES.drop.follow) + dt / 2.6, 0.0, 1.0)      # 그림자는 매달려 따라가는 동안처럼 커집니다


## 거미가 땅에 닿습니다. 둘레의 고치가 흔들립니다.
func _touch_down() -> void:
	var spider := _spider()
	if spider == null:
		return
	_thread.clear()
	spider._high = 0.0
	spider.figure.position = Vector2.ZERO
	spider.modulate.a = 1.0
	_pose(spider, "land", 2, 4, 9.0)
	world.quake(spider.position, 11.0)
	world.chips(spider.position, 14, 1.0)
	_noise("spider_land", 0.0, "flail_land", -1.0)
	for pod: Pod in _pods.values():
		pod.push(0.5 if pod.position.x < spider.position.x else -0.5)


## 거미를 스스로 싸우게 놓아줍니다. 장면을 넘겼어도 싸움은 늘 같은 모습에서 시작합니다.
func _let_fight() -> void:
	Sound.stop_loop(0.8, LANE)
	_breathe(1.2)
	var spider := _spider()
	if spider == null:
		return
	_free(spider)
	_thread.clear()
	spider._high = 0.0
	spider.figure.position = Vector2.ZERO
	spider.modulate.a = 1.0
	spider.position = _at(_rules.grove)
	spider.move = ""
	spider.facing = (world.hero.position - spider.position).normalized()
	spider.enter("idle")
	if world.mist:
		world.mist.lamp(spider, 0.0)


# --- 2. 이제 공평하다 ---

func _fair() -> void:
	var run := _start("fair", false)
	var at: Dictionary = _rules.fair
	var lines: Dictionary = at.lines
	var hero := world.hero
	var reed := _mate("reed")
	var elf := _mate("elf")
	var priest := _mate("priest")
	var folk := {"hero": hero, "reed": reed, "elf": elf, "priest": priest}
	var thief: Rascal = _gang.thief
	moment = "still"
	_call_off()
	if not await _pass(at.fall, run):      # 거미가 쓰러지는 것까지 봅니다
		return

	# 거미줄이 풀린 숲에 빛이 듭니다. 멀리서 이겼으면 어두워졌다가, 빛이 드는 숲에서 이어집니다
	moment = "light"
	world.ending.open()
	hero.douse()
	var strayed := hero.position.distance_to(_at(at.stand.hero)) > STRAY
	if strayed:
		if not await _gather(_at(at.stand.hero), at.see_free, run):
			return
		_light_up()
	else:
		_light_up()
		_look_to(at.see_light, at.light)
		if not await _pass(at.light, run):
			return

	# 넷이 모이고, 아직 매달려 있는 고블린은 에일라가 화살로 내려 줍니다
	moment = "free"
	if strayed:      # 풀려나 거들던 고블린들도 함께 옵니다
		for id: String in _out:
			if _out[id].do != "fall":
				_stand(_gang[id], world.settle(_at(at.huddle[id]) + Vector2(70, -26)), _at(at.stand.priest))
	_near_by(hero, _at(at.stand.hero), 430.0)
	_walk_to(_at(at.stand.hero), RUN * 0.8)
	for row: Array in [["reed", 480.0, 0.86], ["elf", 420.0, 0.95], ["priest", 380.0, 0.9]]:
		_near_by(_mate(row[0]), _at(at.stand[row[0]]), row[1])
		_send(row[0], at.stand[row[0]], RUN * float(row[2]))
	for id: String in folk:
		_looks[folk[id]] = Vector2(-0.5, -1.0)
	_look_to(at.see_free, 1.3)
	var hung := GANG.keys().filter(func(id: String) -> bool: return not (_pods[id] as Pod).empty)
	if not hung.is_empty():
		if not await _until(func() -> bool: return not elf.dashing(), 2.4, run):
			return
		_put(elf, _at(at.stand.elf))
		for id: String in hung:
			if not await _shoot_down(id, elf, run):
				return
	if not await _until(func() -> bool: return _road.is_empty() and world.party.mates.all(func(one: Fellow) -> bool: return not one.dashing()) and _out.values().all(func(job: Dictionary) -> bool: return job.do != "fall"), 2.6, run):
		return

	# 셋이 머리를 맞대고 쑥덕거립니다. 그러더니 자루를 들고 달아납니다
	moment = "huddle"
	for id: String in GANG:      # 넘겼으면 여기서 모두 내려옵니다
		_let_go(id)
		_free(_gang[id])
		_gang[id].figure.position = Vector2.ZERO
		_out[id].do = "up"
	for id: String in folk:
		_put(folk[id], _at(at.stand[id]))
		_free(folk[id])
		_looks[folk[id]] = Vector2(-1.0, -0.25)
	_look_to(at.see_huddle, 1.0)
	var pace := func(one: Rascal, to: Vector2) -> float: return maxf(HASTE, one.position.distance_to(to) / 1.1)
	for id: String in ["sling_a", "sling_b"]:
		_gang[id].walk(_at(at.huddle[id]), pace.call(_gang[id], _at(at.huddle[id])))
	if _holder == thief:
		thief.walk(_at(at.huddle.thief), pace.call(thief, _at(at.huddle.thief)))
	else:      # 떨어진 자루를 주워 옵니다
		thief.walk(_sack.position + Vector2(-20, 2), pace.call(thief, _sack.position), func() -> void:
			_carry(thief)
			Sound.play("snatch", -6.0)
			thief.walk(_at(at.huddle.thief), HASTE))
	if not await _until(func() -> bool: return _holder == thief and _gang.values().all(func(one: Rascal) -> bool: return one.idle()), 2.4, run):
		return
	_stand(thief, _at(at.huddle.thief), _at(at.huddle.thief) + Vector2(0, 40))
	_stand(_gang.sling_a, _at(at.huddle.sling_a), _at(at.huddle.sling_b))
	_stand(_gang.sling_b, _at(at.huddle.sling_b), _at(at.huddle.sling_a))
	_carry(thief)
	Sound.play("goblin_giggle", -9.0, 0.1)
	if not await _bubble(thief, lines.whisper[1], run, 1.7):
		return
	moment = "off"
	world.speech.clear()
	for one: Rascal in _gang.values():
		one.figure.position = Vector2.ZERO
		_shine_on(one, 0.0)
	Sound.play("goblin_dash", -4.0)
	_look_to(at.see_off, 0.9)
	var late := 0
	for id: String in ["sling_a", "thief", "sling_b"]:      # 왼쪽에 선 고블린부터 앞서 뛰어, 한데 겹치지 않습니다
		var road: Array[Vector2] = []
		road.assign((at.off as Array).map(Fight._point))
		_gang[id].tread(road, HASTE * (1.12 - 0.1 * late))
		late += 1
	_looks.erase(priest)
	if not await _pass(0.4, run):
		return
	priest.facing = Vector2(-1.0, 0.0)
	_pose(priest, "panic", 2, 11, 13.0, 0)
	for id: String in ["hero", "reed", "elf"]:
		_looks[folk[id]] = Vector2(-1.0, 0.1)
	if not await _until(func() -> bool: return _gang.values().all(func(one: Rascal) -> bool: return one.idle()), 2.6, run):
		return

	# 넷이 어이없어합니다
	moment = "stare"
	for one: Rascal in _gang.values():
		one.visible = false
	_free(priest)
	_looks[priest] = Vector2(-1.0, 0.1)
	_look_to(at.see_stare, 0.9)
	if not await _bubble(priest, lines.dots[1], run, 1.5):
		return
	_looks[hero] = _at(at.stand.reed) - _at(at.stand.hero)
	_looks[reed] = _at(at.stand.hero) - _at(at.stand.reed)
	if not await _pass(0.7, run):
		return

	# 부스럭거리더니, 자루에 버섯을 한 아름 얹어 돌아와 한 줄로 섭니다
	moment = "back"
	_shine_on(thief, at.clear)
	_piled = true
	Sound.play("goblin_hop", -8.0, 0.1)
	late = 0
	for id: String in ["thief", "sling_a", "sling_b"]:      # 자루를 인 고블린이 앞서고, 둘이 저만치 떨어져 따라옵니다
		var one: Rascal = _gang[id]
		var road: Array[Vector2] = [_at(at.come), _at(at.row[id])]
		one.position = _at(at.off[-1]) + (_at(at.off[-1]) - _at(at.come)).normalized() * 74.0 * late
		one.visible = true
		one.tread(road, HASTE * 1.1)
		late += 1
	_carry(thief)
	_look_to(at.see, 1.5)
	if not await _pass(0.35, run):
		return
	for id: String in folk:
		_looks[folk[id]] = _at(at.row.thief) - _at(at.stand[id])
	if not await _until(func() -> bool: return _gang.values().all(func(one: Rascal) -> bool: return one.idle()), 2.6, run):
		return
	moment = "row"
	for id: String in GANG:
		_stand(_gang[id], _at(at.row[id]), _at(at.stand.priest))
	if not await _pass(0.5, run):
		return
	for line: Array in at.talk:
		match line[2] if line.size() > 2 else "":
			"offer":      # 고개를 푹 숙이고 자루를 내밉니다
				moment = "offer"
				_offering = true
				_pose(thief, "snatch", 1, 1)
				Sound.play("cloth_wipe", -8.0)
				if not await _pass(0.5, run):
					return
			"me":         # 토비가 저를 가리킵니다
				_looks.erase(priest)
				_pose(priest, "bless", 0, 1)
			"peek":       # 고개를 듭니다
				_pose(thief, "snatch", 0, 1)
			"take":       # 토비가 자루를 받아 안습니다
				moment = "take"
				_free(priest)
				priest.facing = Vector2(-1.0, 0.0)
				_pose(priest, "toss", 3, 1)
				if not await _pass(0.35, run):
					return
				_offering = false
				_carry(priest)
				_free(priest)
				_free(thief)
				thief.look_at_spot(_at(at.stand.priest))
				Sound.play("cloth_wipe", -5.0)
				if not await _pass(0.45, run):
					return
			"reed":       # 리드가 고블린들을 보며 말하는 사이, 토비는 자루를 등짐에 넣습니다
				_pack_t = 0.0
				Sound.play("cloth_wipe", -9.0)
			"tease":      # 모루가 리드를 봅니다
				_looks[hero] = _at(at.stand.reed) - _at(at.stand.hero)
				_looks[reed] = _at(at.stand.hero) - _at(at.stand.reed)
			"so":
				_looks[reed] = Vector2(-1.0, 0.1)
		if not await _say(line, run):
			return
	world.dialog.close()

	# 달려가다가 돌아서서 외칩니다
	moment = "bye"
	_offering = false
	_stow()
	for id: String in folk:
		_looks[folk[id]] = Vector2(-1.0, 0.05)
	_look_to(at.see_bye, 1.0)
	Sound.play("goblin_hop", -8.0, 0.1)
	for id: String in GANG:
		_gang[id].walk(_at(at.turn[id]), HASTE)
	if not await _until(func() -> bool: return _gang.values().all(func(one: Rascal) -> bool: return one.idle()), 1.9, run):
		return
	for id: String in GANG:
		_stand(_gang[id], _at(at.turn[id]), _at(at.stand.priest))
	_pose(thief, "hurt", 0, 4, 9.0, 0)
	_pose(_gang.sling_a, "laugh", 0, 8, 11.0, 0)
	_pose(_gang.sling_b, "hop", 0, 8, 10.0, 0)
	_shine_on(_gang.sling_a, at.clear)      # 뒤에 선 둘까지 안개 밖에 있습니다
	world.speech.clear()
	world.speech.call_out(thief, lines.bye[1], 2.3, 27)
	Sound.play("goblin_giggle", -6.0, 0.1)
	if not await _pass(2.1, run):
		return
	moment = "never"
	_shine_on(thief, 0.0)
	_shine_on(_gang.sling_a, 0.0)
	late = 0
	for id: String in ["sling_b", "sling_a", "thief"]:
		var road: Array[Vector2] = []
		road.assign((at.gone as Array).map(Fight._point))
		_free(_gang[id])
		_gang[id].tread(road, HASTE * (1.12 - 0.07 * late))
		late += 1
	_looks.erase(priest)
	priest.facing = Vector2(-1.0, 0.0)
	_pose(priest, "panic", 2, 11, 13.0, 0)
	world.speech.clear()
	world.speech.call_out(priest, lines.never[1], 1.7, 27)
	if not await _until(func() -> bool: return _gang.values().all(func(one: Rascal) -> bool: return one.idle()), 2.0, run):
		return
	_leave()
	_out.clear()
	_mark("fair")
	_close()


## 햇살이 한 줄기씩 들고, 거미줄에 걸려 멈춰 있던 잎이 떨어집니다(breeze.gd). 고여 있던 안개는 싸움이 끝나면 저절로 옅어집니다(싸움의 mist_after). 장면을 넘겨도 저 혼자 끝까지 흐릅니다.
func _light_up() -> void:
	if world.breeze.brightness() >= 1.0:      # 이 장면의 도중에 껐다가 이어 하면 이미 빛이 든 숲입니다
		return
	var spider := _spider()
	world.breeze.brighten(spider.position if spider else _at(_rules.grove))
	Sound.play("wind_hush", -12.0, 0.0)


## 고블린의 둘레에서 안개를 걷거나(much) 도로 채웁니다(0).
func _shine_on(one: Rascal, much: float) -> void:
	if world.mist:
		world.mist.lamp(one, much)


## 에일라가 화살로 고치를 엽니다.
func _shoot_down(id: String, elf: Fellow, run: int) -> bool:
	var pod: Pod = _pods[id]
	_looks.erase(elf)
	elf.facing = (pod.position - elf.position).normalized()
	_pose(elf, "shoot", 1, 7, 13.0)
	if not await _pass(0.24, run):
		return false
	Sound.play("bow_shot", -3.0, 0.05)
	var shot := Shot.new()
	shot.fling("arrow", elf.position, 92.0, null, pod.position, 118.0, 0.2, 6.0)
	shot.landed = func() -> void:
		if run == _run:
			_let_go(id, elf.facing)
	world.party.send(shot)
	return await _pass(0.42, run)
