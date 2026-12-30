class_name Unsheathe
extends Node
## 들꽃 고개(flower_pass)의 두 싸움 앞뒤의 장면(기획서 4.7.5 의 첫날). 자리와 대사는 tools/art/pass_fights.py 에 적습니다(맵 json 의 unsheathe).
## flower 들꽃 초원: 토비가 가리킨 큰 주황색 꽃이 날아오릅니다. 왕말벌이었습니다. 벌집에서 셋이 더 날아옵니다. 이 싸움에서 리드는 칼을 뽑지 않습니다(싸움의 sheathed).
## honey  이긴 뒤: 벌집이 떨어지고 모루가 꿀단지를 얻습니다.
## draw   빈터: 숲에서 나무가 걸어옵니다. 큰 괴물이 뿌리째 뽑아 안고 온 것이었습니다. 모루가 나가떨어지고, 토비가 그 앞을 막아서고, 리드가 처음으로 칼을 뽑습니다.
##        마지막 말이 끝나자마자 조작이 돌아와, 벌어진 틈(GAP)에 플레이어의 첫 칼이 크게 들어갑니다. 여기까지가 한 장면입니다.
## won    이긴 뒤: 토비가 주저앉고, 리드가 이 나간 칼날을 들여다봅니다.
## 검은 띠와 어둠은 Ending 의 것을 빌려 쓰고, 카메라는 여기서 직접 움직입니다(_view. 0초면 뚝 끊어 보임).
## 이긴 뒤의 두 장면을 봤는지는 Passage.tale 의 flower_pass 에 "honey", "won" 으로 적습니다(town.gd 와 같은 모양이라 did 로 물을 수 있음). 싸움 앞의 두 장면은 Fight._seen 이 압니다.

const CHAPTER := "flower_pass"
const LANE := "unsheathe"       # 되풀이하는 바람 소리의 갈래(Sound.loop)
const WALK := 170.0             # 장면에서 걷는 빠르기와 달리는 빠르기
const RUN := 330.0
const FALL := [1.15, 0.62]      # 떠밀린 나무가 우지끈 쓰러지는 시간과, 안고 있던 나무를 내던져 땅에 닿기까지. 소리(tree_fall)는 1.4초째에 쿵 하므로 그만큼 앞을 건너뜁니다
const CRASH := 1.4
const TOTE := Vector2(46, 10)   # 큰 괴물이 안고 걷는 나무의 밑동(괴물의 발에서). 잎이 얼굴을 가리고, 나무에 팔다리가 달린 것처럼 보입니다
const LEAVES := [Color("7fb24a"), Color("4e7f35"), Color("c9d86a")]
const PETALS := [Color("f4f0e6"), Color("e79ab4"), Color("f2c64a")]
const FLURRY := [Color("fff6e2"), Color("ff9dbb"), Color("ffd552"), Color("e4f57e"), Color("a9d653"), Color("3c6e2e")]      # 포효에 날리는 꽃잎과 잎. 풀밭 위에서도 보이게 더 또렷합니다
const HONEYED := [Color("f2b632"), Color("c97f1e"), Color("ffe08a")]
const BURIED := 86.0            # 꽃인 척하는 동안 땅에 박힌 머리에서 몸통 끝까지(말벌의 그림에서 잰 것)
const GAP := 3.2                # 조작이 돌아온 뒤에 틈이 열려 있는 시간
const FIRST := 4.0              # 그 틈에 들어간 플레이어의 첫 칼은 이만큼 크게 들어갑니다(한 번만)
const STAND_BACK := 1.1         # 그동안 동료들은 첫 칼을 플레이어에게 맡깁니다
const TENSE := ["drums_of_the_deep", -3.0, 8.0]      # 나무가 쓰러질 때부터 토비가 막아설 때까지의 곡. 리드가 그 등을 보는 순간 뚝 끊깁니다
const TIP := Vector2(-127, -184)      # 북서로 찌른 리드의 칼끝(발에서 잰 자리. reed/thrust 의 셋째 장)
const HUSH := 0.8               # 리드의 얼굴을 비추기 전의 고요. 눌러도 넘어가지 않습니다
const SHEETS := [["priest", "panic"], ["priest", "shield"], ["priest", "down"], ["priest", "rise"], ["elf", "shoot"], ["reed", "draw"], ["reed", "dash"], ["reed", "thrust"], ["reed", "ready"], ["reed", "inspect"],
	["brute", "walk"], ["brute", "roar"], ["brute", "sweep"], ["brute", "pound"], ["brute", "reel"], ["hornet", "fly"]]      # 처음 쓰는 순간에 멈칫하지 않게 미리 읽어 둘 그림

var world: Fight
## 지금의 장면: flower, honey, draw, won. 비어 있으면 장면이 아닙니다.
var beat := ""
## 장면 안의 대목. 시험이 읽고 사진을 찍습니다.
var moment := ""
var _rules := {}
var _run := 0
var _skip := false
var _fresh := true              # 막 열렸거나 다시 시작한 뒤의 첫 걸음인지
var _road: Array[Vector2] = []  # 장면에서 주인공이 걸어갈 길과 빠르기
var _pace := WALK
var _poses := {}                # 사람 → 장면이 시키는 몸짓(_pose)
var _glides := {}               # 사람 → 옮겨 가는 자리(_glide)
var _looks := {}                # 사람 → 서 있는 동안 보는 쪽
var _cam := {}                  # 카메라가 옮겨 가는 중인 것(_view)
var _bloom: Hornet              # 꽃인 척하는 말벌과, 지금 하는 일("hide", "shake", "rise")
var _act := ""
var _act_t := 0.0
var _hung: Prop                 # 매달린 벌집과 떨어진 벌집
var _dropped: Prop
var _drop := -1.0               # 벌집이 흔들리기 시작한 뒤의 시간. 음수면 가만히 있습니다
var _trees: Array[Dictionary] = []      # 쓰러질 나무: stand 서 있는 것, down 쓰러진 것, home 서 있던 자리, t 기울기 시작한 뒤의 시간(음수면 아직), sec 쓰러지는 시간
var _toted := false             # 마지막 나무를 큰 괴물이 안고 걷는 중인지
var _gloom := 0.0               # 큰 괴물의 그림자가 두 사람을 덮은 정도와, 되려는 정도
var _gloom_to := 0.0
var _shade := Node2D.new()      # 땅에 드리운 큰 괴물의 그림자. 치켜든 주먹까지 그 모습 그대로입니다
var _cast := Sprite2D.new()
var _gleam := Node2D.new()      # 칼날을 따라 지나가는 빛
var _gleam_t := 1.0
var _held := Sprite2D.new()     # 머리 위로 들어 보이는 꿀단지, 토비가 꺼낸 약병
var _held_high := 0.0
var _held_t := 0.0
var _gust := 0.0                # 포효하는 숨이 부는 남은 시간
var _tramp := -1.0              # 화면 밖에서 다가오는 다음 발소리까지. 음수면 나지 않습니다
var _bow := false               # 큰 괴물이 주먹을 내리려고 기우는 중인지
var _first := -1.0              # 플레이어의 첫 칼을 기다리는 동안, 그때까지 준 피해. 음수면 기다리지 않습니다
var _warming := []


func setup(rules: Dictionary) -> void:
	_rules = rules
	for prop in world.props:
		if prop.kind == "hornet_nest":
			_hung = prop
	_dropped = Prop.new()
	_dropped.setup("hornet_nest_down", _at(rules.honey.hive), false)
	world.people_layer().add_child(_dropped)
	for row: Array in rules.draw.trees:
		var stand := Prop.new()
		stand.setup(row[0], Vector2(row[1], row[2]), false)
		var down := Prop.new()
		down.setup(row[3], Vector2(row[4], row[5]), false)
		for one: Prop in [stand, down]:
			world.people_layer().add_child(one)
		_trees.append({"stand": stand, "down": down, "home": stand.position, "t": -1.0, "sec": FALL[0]})
	_shade.visible = false
	_shade.add_child(_cast)
	_cast.material = ShaderMaterial.new()
	_cast.material.shader = load("res://assets/shaders/cast_shadow.gdshader")
	world.floor_layer().add_child(_shade)
	_gleam.draw.connect(_draw_gleam)
	world.people_layer().add_child(_gleam)
	_held.visible = false
	world.people_layer().add_child(_held)
	_warming = SHEETS.duplicate()


func on() -> bool:
	return not _rules.is_empty()


## 이긴 뒤의 장면을 봤는지: "honey", "won".
func did(id: String) -> bool:
	return id in world.passage.tale.get(CHAPTER, {}).get("done", {}).get(world.place, [])


func _mark(id: String) -> void:
	world.passage.tale.get_or_add(CHAPTER, {}).get_or_add("done", {}).get_or_add(world.place, []).append(id)
	world.save.mark()


func stop() -> void:
	if not on():
		return
	_run += 1
	beat = ""
	moment = ""
	_road.clear()
	_glides.clear()
	_looks.clear()
	_cam.clear()
	for who: Node2D in _poses.keys():
		_free(who)
	_shed_gloom()
	_held.visible = false
	_gust = 0.0
	_tramp = -1.0
	_first = -1.0
	_toted = false
	_stand_up()
	Sound.stop_loop(0.0, LANE)
	Sound.soften(0.0)
	world.speech.clear()


## 싸움을 처음부터 다시 할 때. 무엇을 봤는지는 이 뒤에 정해지므로, 그 모습으로 두는 것은 그다음에(_settle) 합니다.
func reset() -> void:
	if not on():
		return
	stop()
	_bloom = null
	_act = ""
	_drop = -1.0
	_fresh = true


func _exit_tree() -> void:
	Sound.stop_loop(0.0, LANE)      # 되풀이하는 소리는 맵이 바뀌어도 흐릅니다


## 싸움 앞의 장면(맵 json 의 싸움의 scene 의 act).
func play(scene: Dictionary) -> void:
	if _fresh:      # 맵이 열리자마자 벌써 그 자리에 서 있었습니다. 이 장면을 보기 전의 모습으로 둡니다
		world._seen.erase(world.fight)
		_settle()
		world._seen[world.fight] = true
	if scene.act == "flower":
		_flower()
	else:
		_blade()


## 말풍선의 말을 넘깁니다.
func press() -> void:
	_skip = true


func step(dt: float) -> void:
	if not on():
		return
	if not _warming.is_empty():
		_warming = _warming.filter(func(one: Array) -> bool: return not Figure.warm(one[0], one[1]))
	_settle()
	_move(dt)
	if beat == "flower":      # 먼저 날아온 것도 말이 끝날 때까지 기다립니다
		for foe in world.foes:
			(foe as Hornet)._again = maxf((foe as Hornet)._again, 0.9)
	_mind_bloom(dt)
	_mind_nest(dt)
	_mind_trees(dt)
	_mind_gloom(dt)
	_mind_first()
	if beat != "" or world.over or world.fighting or not world.hero.alive():
		return
	if world.fight == 1 and world._seen.has(0) and not did("honey"):
		_honey()
	elif world.fight == 2 and world._seen.has(1) and not did("won"):
		_won()


## 이미 본 장면까지의 모습으로 둡니다: 꽃인 척하는 말벌, 아직 숲에 있는 괴물, 떨어진 벌집, 쓰러진 나무.
func _settle() -> void:
	if not _fresh:
		return
	_fresh = false
	for foe in world.foes:
		if foe is Hornet and foe.alive() and world.fight == 0 and not world._seen.has(0):
			if foe == world.foes[0]:
				_disguise(foe)
			else:
				foe.away = true
		elif foe is Brute and foe.alive() and not world._seen.has(1):
			foe.away = true
	_lay_nest(did("honey"))
	for tree: Dictionary in _trees:
		_lay_tree(tree, world._seen.has(1))


# --- 1. 꽃인 척하던 왕말벌 ---

func _flower() -> void:
	var run := _start("flower")
	var table: Dictionary = _rules.flower
	var hero := world.hero
	var priest := _mate("priest")
	var elf := _mate("elf")
	var at: Vector2 = _bloom.position
	_walk_to(_at(table.stand.hero), WALK)
	for id: String in ["reed", "priest", "elf"]:
		_send(id, table.stand[id], WALK * 1.35)
	for who: Node2D in [hero, _mate("reed"), priest, elf]:
		_looks[who] = Vector2(1.0, -0.35)
	_view(at + Vector2(-150, -70), 1.2, 1.2)
	if not await _pass(0.8, run):
		return
	for line: Array in table.talk:
		match line[2]:
			"see":        # 토비가 꽃을 보고 다가갑니다
				moment = "flower"
				_send("priest", table.near, WALK)
				_looks[priest] = Vector2(1.0, -0.6)
				_view(at + Vector2(-58, -50), 1.62, 1.6)
			"wings":      # 에일라는 이미 알아봤습니다. 꽃이 한 번 꿈틀합니다
				_looks[elf] = (at - elf.position).normalized()
				_wiggle()
			"fly":
				moment = "fly"
				_act = "shake"
				_act_t = 0.0
				Sound.play("hornet_buzz", -1.0, 0.0)
				if not await _pass(0.55, run, true):
					return
				_take_off()
				_view(at + Vector2(90, -40), 1.08, 0.7)
				if not await _pass(0.5, run, true):
					return
				_swarm(table)
				_looks.erase(priest)
				_pose(priest, "panic", 0, 13, 13.0, 2)
				if not await _pass(0.35, run):
					return
		if not await _bubble(_who(line[0]), line[1], run):
			return
	if not await _until(func() -> bool: return world.foes.all(func(foe: Bandit) -> bool: return foe.awake or foe == _bloom), 1.6, run):
		return
	for foe: Hornet in world.foes:
		if foe == _bloom:
			_unmask()
		elif not foe.awake:      # 넘겨서 아직 날아오는 중이면 다 온 것으로 합니다
			foe.position = foe._to
			foe.enter("idle")
		foe.awake = true
		foe._again = 1.0 + 0.8 * foe.number
	world._turn_wait = 1.0
	_close()


## 머리를 꽃 사이에 박고 있어, 줄무늬 진 몸통이 큰 꽃봉오리로 보입니다. 날개는 잎처럼 양옆에 나와 있습니다.
func _disguise(bee: Hornet) -> void:
	_bloom = bee
	_act = "hide"
	_act_t = 0.0
	bee.staged = "fly"
	bee.staged_frame = 2
	bee.facing = Vector2.UP
	bee.air = 0.0
	bee._high = 0.0
	bee.figure.outline(false)      # 풀숲에서 도드라지지 않게


func _wiggle() -> void:
	_act_t = 0.0
	_act = "wiggle"


func _take_off() -> void:
	_act = "rise"
	_act_t = 0.0
	_bloom.facing = Vector2.DOWN
	_bloom.figure.outline()
	world.splash(_bloom.position + Vector2(0, -40), Vector2.UP, 22, 1.0, PETALS)
	world.splash(_bloom.position + Vector2(0, -24), Vector2.RIGHT, 14, 0.8, LEAVES)
	world.shake(3.0)


## 스스로 날게 합니다.
func _unmask() -> void:
	if _bloom == null:
		return
	_bloom.staged = ""
	_bloom.figure.rotation = 0.0
	_bloom.figure.outline()
	_bloom._high = maxf(_bloom._high, 60.0)
	_bloom.enter("idle")
	_act = ""


## 꽃봉오리는 바람에 조금씩 흔들립니다. 땅에 박힌 머리를 축으로 기웁니다.
func _mind_bloom(dt: float) -> void:
	if _act == "" or not is_instance_valid(_bloom):
		return
	_act_t += dt
	var lean := 0.05 * sin(world.clock * 1.9)
	var root := Vector2(0, -20)
	match _act:
		"wiggle":         # 한 번 부르르 떱니다
			var x := _act_t / 0.45
			lean += 0.13 * sin(_act_t * 46.0) * maxf(0.0, 1.0 - x)
			_bloom.staged_frame = int(_act_t * 26.0) % 4 if x < 1.0 else 2
			if x >= 1.0:
				_act = "hide"
		"shake":
			lean += 0.10 * sin(_act_t * 60.0)
			_bloom.staged_frame = int(_act_t * 34.0) % 4
		"rise":           # 머리를 빼며 바로 서서 솟아오릅니다
			var x := clampf(_act_t / 0.42, 0.0, 1.0)
			_bloom._high = 128.0 * smoothstep(0.0, 1.0, x)
			_bloom.air = _bloom._high
			_bloom.staged_frame = int(_act_t * Hornet.FLY_FPS) % 4
			_bloom.figure.rotation = PI * (1.0 - smoothstep(0.0, 0.8, x))
			_bloom.figure.position = (root + Vector2(0, BURIED).rotated(_bloom.figure.rotation)) * (1.0 - x) + Vector2(4.0 * sin(_act_t * 9.0), -_bloom._high + 5.0 * sin(_act_t * 7.0) * x)
			return
	_bloom.figure.rotation = PI + lean
	_bloom.figure.position = root + Vector2(0, BURIED).rotated(_bloom.figure.rotation)


## 벌집에서 나머지가 날아옵니다.
func _swarm(table: Dictionary) -> void:
	var from := _at(table.hive)
	var i := 0
	world.splash(from + Vector2(0, -float(table.hive[2])), Vector2.DOWN, 12, 0.6, HONEYED)
	for foe: Hornet in world.foes:
		if foe != _bloom:
			foe.away = false
			foe.position = from + Vector2(-30 + 30 * i, -6 * i)
			foe.come(_at(table.swarm[i]), table.hive[2])
			i += 1


# --- 2. 꿀 ---

func _honey() -> void:
	var run := _start("honey", false)
	var table: Dictionary = _rules.honey
	var hero := world.hero
	var hive := _at(table.hive)
	var folk: Array[Node2D] = [hero, _mate("reed"), _mate("priest"), _mate("elf")]
	moment = "nest"
	if not await _pass(0.9, run):      # 마지막 말벌이 사라지는 것까지 봅니다
		return
	world.ending.open()
	hero.douse()
	_view(hive + Vector2(-20, -110), 1.2, 1.1)
	if not await _pass(0.9, run):
		return
	_near_by(hero, _at(table.stand.hero), 430.0)      # 멀리서 이겼으면, 화면 밖에서 가까이 옮겨 와 걸어 들어옵니다
	_walk_to(_at(table.stand.hero), RUN * 0.8)
	for row: Array in [["reed", 480.0, 0.86], ["elf", 520.0, 0.82], ["priest", 560.0, 0.72]]:      # 저마다 다른 빠르기라 겹쳐 뛰지 않습니다
		_near_by(_mate(row[0]), _at(table.stand[row[0]]), row[1])
		_send(row[0], table.stand[row[0]], RUN * float(row[2]))
	for who in folk:
		_looks[who] = Vector2(signf(hive.x - (_at(table.stand[_name(who)])).x), -0.1)
	_drop = 0.0      # 벌집이 흔들리다 떨어집니다
	if not await _until(func() -> bool: return _dropped.visible and _road.is_empty() and world.party.mates.all(func(one: Fellow) -> bool: return not one.dashing()), 3.4, run):
		return
	if not _dropped.visible:
		_lay_nest(true)
	for who in folk:
		_put(who, _at(table.stand[_name(who)]))
	var view: Vector2 = world.lockup._between(hive, _at(table.stand.reed), 118.0, 1.3)
	_view(view, 1.3, 0.8)
	if not await _pass(0.6, run):
		return
	for line: Array in table.talk:
		match line[2] if line.size() > 2 else "":
			"pick":       # 벌집에서 꿀단지를 건져 올립니다
				moment = "honey"
				_walk_to(hive + Vector2(-78, 22), WALK)
				if not await _pass(0.35, run):
					return
				if hero.bag.count("honey") == 0:
					hero.bag.add("honey")
				_hold_up("icon_honey", hero.position + Vector2(0, 1), 178.0)
				Sound.play("bottle", -3.0)
				Sound.play("potion", -8.0)
				world.splash(hive + Vector2(-30, -50), Vector2.UP, 12, 0.5, HONEYED)
				_looks[hero] = Vector2.DOWN
				if not await _pass(0.5, run):
					return
			"stare":      # 모루가 리드를 가만히 봅니다
				moment = "stare"
				world.dialog.close()
				_held.visible = false
				_looks[hero] = (_mate("reed").position - hero.position).normalized()
				if not await _pass(1.1, run):
					return
				_looks[_mate("reed")] = Vector2(-1.0, 0.25)
				if not await _pass(0.35, run):
					return
			"shy":        # 토비가 한 걸음 물러섭니다
				_pose(_mate("priest"), "panic", 2, 11, 12.0, 0)
		if line[0] == "elf":
			_free(_mate("priest"))
		if not await _say(line, run):
			return
	world.dialog.close()
	_mark("honey")
	world._camp = _at(table.camp)
	world.hud.toast("honey", 1)
	_close()


## 벌집을 매달린 모습이나 떨어진 모습으로 둡니다. 떨어진 것은 몸을 막습니다.
func _lay_nest(down: bool) -> void:
	_drop = -1.0
	if _hung:
		_hung.visible = not down
		_hung.nudge(Vector2.ZERO)
	_dropped.visible = down
	if down != world.props.has(_dropped):
		if down:
			world.props.append(_dropped)
			if world._grid != null:
				world._block(_dropped.position, _dropped.radius + 14.0, func(at: Vector2) -> bool: return _dropped.push_out(at, 14.0).distance_to(at) > 1.0)
		else:
			world.props.erase(_dropped)
			world._grid = null
		world._patched = false


## 흔들리다가(0.7초) 뚝 떨어집니다.
func _mind_nest(dt: float) -> void:
	if _drop < 0.0 or _hung == null:
		return
	var was := _drop
	_drop += dt
	if _drop < 0.7:
		if int(was * 6.0) != int(_drop * 6.0):
			Sound.play("swing_creak", -12.0, 0.1)
		_hung.nudge(Vector2(3.0 * sin(_drop * 38.0) * _drop / 0.7, 0))
		return
	var x := (_drop - 0.7) / 0.3
	_hung.nudge(Vector2(0, 108.0 * x * x))
	if x >= 1.0:
		_lay_nest(true)
		world.quake(_dropped.position, 7.0)
		world.splash(_dropped.position + Vector2(0, -50), Vector2.UP, 24, 0.9, HONEYED)
		Sound.play("sack_drop", 1.0)
		Sound.play("crate_smash", -9.0)


# --- 3. 리드가 칼을 뽑습니다 ---

func _blade() -> void:
	var run := _start("draw")
	var at: Dictionary = _rules.draw
	var lines: Dictionary = at.lines
	var hero := world.hero
	var reed := _mate("reed") as FellowReed
	var elf := _mate("elf")
	var priest := _mate("priest")
	var foe := _brute()

	# 토비가 발밑을 헛디디고 폴짝 물러섭니다. 웅덩이가 아니라 발자국입니다
	moment = "print"
	Sound.stop_music(1.2)
	Sound.loop("wind_hush", -24.0, LANE)      # 새소리도 곡도 그친 정적에 옅은 바람만 깔립니다. 아무것도 없으면 소리가 끊긴 것처럼 들립니다
	_walk_to(_at(at.stand.hero), WALK)
	for row: Array in [["reed", at.stand.reed], ["elf", at.stand.elf], ["priest", at.slip]]:
		_near_by(_mate(row[0]), _at(row[1]), 380.0)
		_send(row[0], row[1], 250.0)
	for who: Node2D in [hero, reed, priest, elf]:
		_looks[who] = Vector2(-1.0, 0.25)
	_view(_at(at.see_slip), 1.5, 1.2)
	if not await _until(func() -> bool: return not priest.dashing(), 2.4, run):
		return
	_put(priest, _at(at.slip))
	priest.facing = Vector2(-1.0, 0.1).normalized()
	priest.figure.position.y = 7.0
	_pose(priest, "hurt", 0, 1)
	Sound.play("trip", -9.0)
	world.dust(priest.position, 5)
	world.speech.clear()
	world.speech.say(priest, lines.slip[1], 0.0, Speech.reading(lines.slip[1]) + 0.3)
	if not await _pass(0.16, run, true):
		return
	_glide(priest, _at(at.stand.priest), 0.32, false, 18.0)
	for who: Node2D in [hero, reed, elf]:
		_looks[who] = (_at(at.stand.priest) - who.position).normalized()
	if not await _pass(0.32, run, true):
		return
	_put(priest, _at(at.stand.priest))
	world.dust(priest.position, 4)
	_pose(priest, "panic", 2, 11, 13.0, 0)
	if not await _pass(Speech.reading(lines.slip[1]) - 0.3, run):
		return
	_free(priest)
	_looks[elf] = Vector2(1.0, 0.3)
	_looks[priest] = Vector2(-1.0, 0.1)
	_view(_at(at.see_prints), 0.9, 2.4)      # 카메라가 물러나면 숲에서 이쪽으로 난 발자국이 줄지어 보입니다
	if not await _bubble(elf, lines.print[1], run):
		return
	world.speech.clear()
	for who: Node2D in [hero, reed, priest, elf]:
		_looks[who] = Vector2(-1.0, 0.25)
	if not await _pass(0.6, run):            # 바람 소리뿐입니다
		return

	# 쿵, 쿵. 땅이 울립니다
	moment = "step"
	_thud(-13.0, 2.0)
	if not await _pass(0.8, run):
		return
	_thud(-9.0, 3.5)
	if not await _pass(0.65, run):
		return

	# 남서쪽 숲에서 나무 한 그루가 성큼성큼 걸어오고, 떠밀린 나무가 우지끈 쓰러집니다
	moment = "trees"
	Sound.stop_loop(1.6, LANE)
	Sound.music(TENSE[0], TENSE[1], TENSE[2], 1.6)
	for who: Node2D in [hero, reed, priest, elf]:
		_looks[who] = Vector2(-1.0, 0.8)
	var path: Array = at.path.map(Fight._point)
	foe.away = false
	foe.position = path[0]
	foe.facing = Vector2.RIGHT
	foe.march.assign([path[1]])
	foe.march_pace = 128.0
	_toted = true
	_view(_at(at.see_trees), 1.1)
	if not await _until(func() -> bool: return _trees[0].down.visible, 3.8, run):
		return
	if not await _pass(0.25, run):
		return
	# 넷의 얼굴. 화면 밖에서 쿵쿵 다가옵니다
	moment = "walks"
	foe.march.clear()
	_lay_tree(_trees[0], true)
	_view(_at(at.see_four), 1.6)
	_tramp = 0.35
	if not await _bubble(priest, lines.tree[1], run):
		return
	_lay_tree(_trees[1], true)
	Sound.play("tree_fall", -4.0, 0.0, CRASH - 0.05)
	world.shake(6.0)
	if not await _bubble(reed, lines.not[1], run, 1.6):
		return
	# 나무가 멈춰 서더니 휙 내던져지고, 그 뒤에서 얼굴이 나옵니다
	moment = "face"
	_tramp = -1.0
	world.speech.clear()
	_toted = true
	foe.position = path[2]
	foe.facing = Vector2.RIGHT
	foe.march.assign([path[3]])
	_view(_at(at.see_face), 1.25)
	if not await _until(func() -> bool: return foe.march.is_empty(), 1.6, run):
		return
	foe.march.clear()
	foe.position = path[3]
	_pose(foe, "idle", 0, 1)
	if not await _pass(0.3, run):
		return
	_toted = false
	_pose(foe, "heave", 6, 5, 9.0)
	_fell(_trees[2], FALL[1], 0.0)
	Sound.play("brute_grunt", -2.0)
	if not await _pass(FALL[1] + 0.75, run):
		return
	# 빈터로 걸어 들어옵니다
	moment = "out"
	_toted = false
	_free(foe)
	_lay_tree(_trees[2], true)
	for who: Node2D in [hero, reed, priest, elf]:
		_put(who, _at(at.stand[_name(who)]))
		_looks[who] = Vector2(-1.0, 0.1)
	foe.position = path[4]
	foe.facing = Vector2.RIGHT
	foe.march.assign([path[5]])
	foe.march_pace = 212.0
	_view(Vector2(3230, 2110), 0.92)
	if not await _until(func() -> bool: return foe.march.is_empty(), 3.4, run):
		return
	foe.march.clear()
	foe.position = path[5]

	# 울부짖습니다. 잎과 꽃잎이 이쪽으로 날립니다
	moment = "roar"
	_looks.erase(priest)
	foe.facing = Vector2(1.0, 0.12).normalized()
	_pose(foe, "roar", 0, 8, 8.0 / 1.2)
	Sound.play("brute_roar", 1.0, 0.0)
	world.shake(10.0)
	_gust = 1.1
	priest.facing = Vector2(-1.0, 0.1).normalized()
	_pose(priest, "panic", 0, 13, 13.0, 2)
	for row: Array in [[hero, 16.0], [reed, 9.0], [elf, 12.0], [priest, 26.0]]:      # 바람에 밀립니다
		_glide(row[0], (row[0] as Node2D).position + Vector2(row[1], 1.0), 0.6)
	if not await _pass(0.45, run):
		return
	world.shake(9.0)
	if not await _pass(1.0, run):
		return

	# 모루가 먼저 나서서 벱니다. 칼이 들어가지 않습니다
	moment = "charge"
	_pose(foe, "idle", 0, maxi(foe.figure.columns("idle"), 1), 6.0, 0)      # 스스로 하게 두면 칼에 맞습니다
	_walk_to(_at(at.charge), RUN * 1.12)
	_looks[hero] = Vector2(-1.0, -0.2)
	_view(Vector2(3210, 2110), 1.14, 1.2)
	_send("elf", at.elf_out, 200.0)
	if not await _until(func() -> bool: return _road.is_empty(), 2.2, run):
		return
	_put(hero, _at(at.charge))
	hero.facing = _looks[hero].normalized()
	hero.press("attack")
	if not await _until(func() -> bool: return hero.state == "attack" and hero._struck, 0.7, run, true):
		return
	var way := (foe.position - hero.position).normalized()
	foe.spatter(way, 26, 1.3)
	foe.flash()
	Sound.play("stone_hit", 0.0, 0.05)
	world.freeze(0.10)
	world.shake(4.0)
	if not await _pass(0.14, run, true):
		return
	_pose(hero, hero.figure.shown[0], hero.figure.shown[2])      # 칼을 댄 채로 멎습니다
	if not await _pass(0.3, run):
		return
	if not await _bubble(hero, lines.hard[1], run):
		return

	# 팔을 한 번 휘두르자 나가떨어집니다
	moment = "swept"
	world.speech.clear()
	_view(Vector2(3250, 2130), 1.0, 0.7)
	_pose(foe, "sweep", 0, 3, 7.0)
	Sound.play("brute_grunt", -3.0)
	if not await _pass(0.52, run, true):
		return
	_pose(foe, "sweep", 3, 4, 15.0)
	Sound.play("chief_sweep", 2.0)
	if not await _pass(0.09, run, true):
		return
	hero.enter("idle")
	hero._want = ""
	hero.facing = Vector2.LEFT
	_looks.erase(hero)
	_pose(hero, "down", 0, 5, 7.5)
	_glide(hero, _at(at.thrown), 0.56)
	hero.air_speed = 420.0
	hero.flash()
	Sound.play("hit_heavy", 0.0)
	Sound.play("hurt", -5.0)
	world.sparks(hero.position + Vector2(0, -80), Vector2.RIGHT, 20, 1.4)
	world.freeze(0.10)
	world.shake(13.0)
	_view(Vector2(3330, 2130), 1.0, 0.5)
	if not await _pass(0.66, run, true):
		return
	_put(hero, _at(at.thrown))
	Sound.play("fall", 1.0)
	world.dust(hero.position, 18)
	world.shake(7.0)
	if not await _pass(0.35, run):
		return
	# 토비가 제일 먼저 달려가고, 에일라의 화살은 가죽에 부러집니다
	_free(priest)
	_send("priest", at.kneel, RUN * 1.05)
	_send("reed", at.reed_out, 230.0)
	_put(elf, _at(at.elf_out))
	for part in 2:
		_pose(elf, "shoot", 0 if part == 0 else 2, 8 if part == 0 else 6, 15.0)
		Sound.play("bow_draw", -9.0, 0.1)
		if not await _pass(0.30 if part == 0 else 0.18, run, true):
			return
		_loose(elf, foe)
		if not await _pass(0.34, run, true):
			return
	_pose(foe, "sweep", 7, 2, 7.0)

	# 토비가 무릎을 꿇고 약병을 꺼내는데, 둘 위로 그림자가 집니다
	moment = "kneel"
	Sound.soften(-7.0)
	_pose(elf, "shoot", 0, 3, 6.0)      # 다시 겨누지만 쏠 데가 없습니다
	_view(Vector2(3340, 2200), 1.36, 1.0)
	if not await _until(func() -> bool: return not priest.dashing(), 1.4, run):
		return
	_put(priest, _at(at.kneel))
	_looks.erase(priest)
	priest.facing = Vector2.RIGHT
	_pose(priest, "down", 1, 4, 11.0)
	Sound.play("cloth_wipe", -6.0)
	if not await _pass(0.45, run):
		return
	_hold_up("icon_potion", priest.position + Vector2(46, 3), 34.0)
	Sound.play("bottle", -9.0)
	if not await _pass(0.5, run):
		return
	moment = "shadow"
	_free(foe)
	foe.march.assign([_at(at.loom)])
	foe.march_pace = 88.0
	_gloom_to = 1.0
	world.shake(3.0)
	if not await _until(func() -> bool: return foe.march.is_empty(), 1.6, run):
		return
	foe.march.clear()
	foe.position = _at(at.loom)
	foe.facing = Vector2(1.0, 0.8).normalized()
	_pose(foe, "pound", 0, 1)
	_thud(-3.0, 5.0)
	if not await _pass(0.5, run):      # 토비의 손이 멎습니다
		return
	priest.facing = Vector2(-1.0, -0.3).normalized()      # 천천히 돌아보고
	_pose(priest, "down", 1, 1)
	if not await _pass(0.45, run):
		return
	moment = "loom"                     # 올려다봅니다. 두 주먹이 올라갑니다
	_view(Vector2(3150, 1960), 1.3, 0.7)
	if not await _pass(0.25, run):
		return
	_pose(foe, "pound", 0, 3, 4.5)
	Sound.play("brute_grunt", -2.0)
	if not await _pass(0.95, run):
		return

	# 도망치지 않고 막아섭니다
	moment = "shield"
	_pose(foe, "pound", 2, 1)
	_held.visible = false
	_view(Vector2(3290, 2036), 0.9, 0.5)
	_pose(priest, "run", 0, 8, 15.0, 0)
	priest.facing = Vector2(-1.0, -0.3).normalized()
	_glide(priest, _at(at.shield), 0.42)
	if not await _pass(0.42, run, true):
		return
	_put(priest, _at(at.shield))
	priest.facing = Vector2(-1.0, -0.72).normalized()
	_pose(priest, "shield", 0, 2, 5.0)      # 움찔했다가
	_put(reed, _at(at.reed_out))
	_looks[reed] = Vector2.LEFT
	if not await _pass(0.4, run, true):
		return
	_pose(priest, "shield", 2, 10, 13.0, 2)      # 두 팔을 벌리고, 벌린 채로 떱니다
	if not await _pass(0.15, run, true):
		return
	world.speech.clear()
	world.speech.call_out(priest, lines.shield[1], 2.6, 27)
	if not await _pass(2.5, run):
		return

	# 뚝. 바람 소리만 남습니다. 리드가 그 등을 봅니다
	moment = "still"
	Sound.stop_music(0.05)
	Sound.soften(0.0)
	Sound.loop("wind_hush", -9.0, LANE)
	world.speech.clear()
	_view(Vector2(3392, 2186), 1.6)
	if not await _pass(HUSH, run, true):
		return
	moment = "sigh"
	_view(Vector2(3536, 2196), 2.2, 0.6)
	if not await _bubble(reed, lines.sigh[1], run, 1.8):
		return
	moment = "hand"
	world.speech.clear()
	_looks.erase(reed)
	reed.facing = Vector2.LEFT
	_pose(reed, "draw", 0, 1)
	_view(Vector2(3546, 2234), 2.7, 0.4)
	if not await _pass(0.55, run):
		return
	_pose(reed, "draw", 1, 3, 9.0)
	if not await _pass(0.33, run):
		return
	if not await _pass(0.4, run, true):
		return

	# 뽑습니다
	moment = "drawn"
	Sound.play("blade_draw", 2.0, 0.0)
	_pose(reed, "draw", 4, 4, 15.0)
	_view(Vector2(3520, 2180), 1.9, 0.18)
	if not await _pass(0.16, run, true):
		return
	_gleam_t = 0.0
	if not await _pass(0.62, run, true):
		return

	# 주먹이 떨어지기 전에, 토비의 곁을 스쳐 겨드랑이를 찌릅니다
	moment = "dash"
	_view(Vector2(3262, 2006), 0.94, 0.2)
	Sound.play("great_sweep", -4.0)
	_bow = true
	reed.facing = Vector2.LEFT
	_pose(reed, "dash", 0, maxi(reed.figure.columns("dash"), 1), 24.0, 0)
	_glide(reed, _at(at.stab), 0.36, true)
	if not await _pass(0.16, run, true):
		return
	_pose(priest, "panic", 0, 13, 13.0, 2)      # 스쳐 가는 바람에 놀라 비켜납니다
	_glide(priest, _at(at.aside), 0.2)
	if not await _pass(0.2, run, true):
		return
	moment = "stab"
	_put(reed, _at(at.stab))
	_put(priest, _at(at.aside))
	way = Vector2(-1.0, -0.8).normalized()
	reed.facing = way
	_pose(reed, "thrust", 3, 1)
	_free(foe)
	_stand_up()
	foe.open_up(60.0, true, way)
	foe.shove(way, 50.0)
	reed.figure.show_frame("thrust", 3, way)      # 찌른 모습으로 멎습니다
	foe.figure.show_frame("reel", 0, foe.facing)
	var ribs := reed.position + TIP
	world.chips(ribs, 34, 1.6, Vector2(0.6, -0.4))
	world.sparks(ribs, -way, 36, 2.2)
	world.puff(ribs, 0.7, Color("d9d2c4"))
	Sound.play("stone_crack", 2.0, 0.0)
	Sound.play("sheath_rap", 0.0)
	Sound.play("chief_thrust", 0.0)
	world.freeze(0.13)
	world.shake(10.0)
	Sound.stop_loop(0.2, LANE)
	world.play_tune(world._data.fights[1].music, 0.05)
	_gloom_to = 0.0
	_view(Vector2(3205, 2026), 0.9, 0.35)      # 별이 도는 괴물의 머리부터 누운 모루까지
	_glide(priest, _at(at.behind), 0.55)
	if not await _pass(0.5, run, true):
		return
	_pose(reed, "thrust", 4, 2, 9.0)
	if not await _pass(0.4, run):
		return

	# 모루가 일어납니다
	moment = "rise"
	_put(priest, _at(at.behind))
	_pose(hero, "down", 4, -5, 10.0)
	if not await _pass(0.5, run):
		return
	_free(hero)
	hero.facing = Vector2(-1.0, -0.3).normalized()
	_pose(reed, "ready", 0, maxi(reed.figure.columns("ready"), 1), 6.0, 0)
	if not await _pass(0.25, run):
		return
	if not await _bubble(hero, lines.sword[1], run, 1.8):
		return
	moment = "now"
	_looks[hero] = (foe.position - _at(at.beside)).normalized()
	_walk_to(_at(at.beside), RUN)      # 리드의 곁으로 나섭니다
	if not await _bubble(reed, lines.now[1], run, 2.3):
		return

	# 플레이어의 첫 칼
	world.speech.clear()
	_put(hero, _at(at.beside))
	hero.facing = (foe.position - hero.position).normalized()
	_shed_gloom()
	reed.bare(true)
	hero.hp = Rules.HERO.hp
	foe.gap = GAP
	foe.gap_full = GAP
	_close()
	reed._again = STAND_BACK
	(elf as FellowElf)._again = STAND_BACK
	_first = float(world.party.dealt.get("hero", 0.0))


func _brute() -> Brute:
	for foe in world.foes:
		if foe is Brute and foe.alive():
			return foe
	return null


## 멀리서 울리는 발소리. 잎이 떨어집니다.
func _thud(volume_db: float, amount: float) -> void:
	Sound.play("brute_step", volume_db, 0.0)
	world.shake(amount)
	var seen := world.shown()
	for i in 4:
		world.splash(Vector2(randf_range(seen.position.x + 200.0, seen.end.x - 200.0), seen.position.y + randf_range(90.0, 260.0)), Vector2.DOWN, 4, 0.45, LEAVES)


## 울부짖는 숨에 잎과 꽃잎이 이쪽으로 쓸려 옵니다.
func _mind_gust(dt: float) -> void:
	if _gust <= 0.0:
		return
	var was := _gust
	_gust -= dt
	var foe := _brute()
	if int(was / 0.16) != int(_gust / 0.16):
		world.howl(foe.mouth(), foe.facing)
	world.blow(foe.position + Vector2(randf_range(60, 640), randf_range(-250, 60)), Vector2(1.0, 0.05), 2, FLURRY)


## 기울어 있던 괴물을 바로 세웁니다.
func _stand_up() -> void:
	_bow = false
	for foe in world.foes:
		if foe is Brute:
			foe.figure.rotation = 0.0


## 틈에 들어간 플레이어의 첫 칼. 돌조각이 튀고 화면이 멎습니다.
func _mind_first() -> void:
	if _first < 0.0 or beat != "":
		return
	var foe := _brute()
	if foe == null or foe.gap <= 0.0 or not world.fighting:
		_first = -1.0
		return
	var gave := float(world.party.dealt.get("hero", 0.0)) - _first
	if gave <= 0.0:
		return
	_first = -1.0
	var way := (foe.position - world.hero.position).normalized()
	var more := minf(foe.hp - 1.0, gave * (FIRST - 1.0))
	foe.hp -= more
	world.party.blame(foe, more)
	foe.spatter(way, 40, 1.7)
	foe.flash()
	world.sparks(foe.position + Vector2(0, -96) - way * 40.0, -way, 30, 1.9)
	Sound.play("hit_heavy", 3.0, 0.0)
	Sound.play("stone_crack", -1.0)
	world.freeze(0.12)
	world.shake(11.0)


## 에일라의 화살 하나. 가죽에 부러져 튕깁니다.
func _loose(elf: Fellow, foe: Brute) -> void:
	var shot := Shot.new()
	world.party.send(shot)
	var out := (elf as FellowElf).grip("shoot")
	shot.fling("arrow", out[0], out[1], foe, foe.position, 176.0, elf.position.distance_to(foe.position) / 1500.0, 10.0)
	shot.landed = func() -> void:
		world.chips(foe.position + Vector2(30, -176), 7, 0.7, Vector2.RIGHT)
		Sound.play("stone_hit", -5.0, 0.15)
	Sound.play("bow_shot", -4.0, 0.1)


## 나무를 서 있거나 쓰러진 모습으로 둡니다. 쓰러진 것은 뒤에 사람이 가려지면 비쳐 보이게 물건에 듭니다.
func _lay_tree(tree: Dictionary, down: bool) -> void:
	tree.t = -1.0
	tree.stand.position = tree.home
	tree.stand.tilt(0.0)
	tree.stand.nudge(Vector2.ZERO)
	tree.stand.visible = not down
	tree.down.visible = down
	if down != world.props.has(tree.down):
		if down:
			world.props.append(tree.down)
		else:
			world.props.erase(tree.down)
		world._patched = false


## 나무가 sec 초 만에 쓰러지기 시작합니다. 땅에 닿을 때 쿵 소리가 나게 소리의 앞을 건너뜁니다.
func _fell(tree: Dictionary, sec: float, volume_db: float) -> void:
	tree.t = 0.0
	tree.sec = sec
	Sound.play("tree_fall", volume_db, 0.0, CRASH - sec)
	world.shake(3.0)
	world.splash(tree.stand.position + Vector2(0, -230), Vector2.RIGHT, 14, 0.8, LEAVES)


## 큰 괴물이 안고 걷는 나무는 걸음마다 들썩이고, 거기에 떠밀린 나무는 천천히 기울다가 쿵 쓰러집니다.
func _mind_trees(dt: float) -> void:
	var foe := _brute() if beat == "draw" else null
	var last: Dictionary = _trees[-1]
	if _toted and foe != null:
		var step := sin(foe._lap * TAU)
		var was: Vector2 = last.stand.position
		last.stand.position = foe.position + TOTE
		last.stand.tilt(deg_to_rad(4.0) * step)
		last.stand.nudge(Vector2(0, -12.0 * absf(step)))
		if randf() < dt * 14.0 and was != last.stand.position:
			world.splash(foe.position + TOTE + Vector2(randf_range(-110, 110), -230), Vector2.DOWN, 2, 0.4, LEAVES)
	for tree: Dictionary in _trees:
		if tree.down.visible:
			continue
		if tree.t < 0.0:
			if _toted and foe != null and tree != last and last.stand.position.x > tree.home.x - 170.0:
				_fell(tree, FALL[0], -5.0)
			continue
		tree.t += dt
		var x: float = minf(tree.t / tree.sec, 1.0)
		tree.stand.tilt(deg_to_rad(83.0) * pow(x, 2.4))
		if x >= 1.0:
			var foot: Vector2 = tree.stand.position
			_lay_tree(tree, true)
			for i in 4:
				world.dust(foot + Vector2(70 + 80 * i, 4), 7)
				world.splash(foot + Vector2(150 + 60 * i, -50), Vector2.UP, 9, 1.0, LEAVES)
			world.shake(8.0)


## 큰 괴물이 해를 가려, 두 사람 위로 그늘이 집니다. 땅에는 괴물의 모습이 그대로 길게 눕습니다.
func _mind_gloom(dt: float) -> void:
	if _gloom == _gloom_to and _gloom == 0.0:
		return
	_gloom = move_toward(_gloom, _gloom_to, dt / (1.1 if _gloom_to > 0.0 else 0.35))
	var dim := Color.WHITE.lerp(Color(0.56, 0.52, 0.70), smoothstep(0.35, 1.0, _gloom))
	for who: Node2D in [world.hero, _mate("priest")]:
		var figure: Figure = who.get("figure")
		figure.modulate = Color(dim, figure.modulate.a)
	var foe := _brute()
	_shade.visible = _gloom > 0.0 and foe != null
	if not _shade.visible:
		return
	var long := (_at(_rules.draw.kneel) + Vector2(70, 26) - _at(_rules.draw.loom)) / 330.0 * lerpf(0.35, 1.12, _gloom)      # 머리의 그림자가 누운 모루에게 닿습니다
	foe.figure.mirror(_cast)
	_shade.transform = Transform2D(Vector2(0.66, -0.46), -long, foe.position + Vector2(0, -4))
	_shade.modulate.a = smoothstep(0.0, 0.5, _gloom)


func _shed_gloom() -> void:
	if _gloom > 0.0 or _gloom_to > 0.0:
		_gloom = 0.0001
		_gloom_to = 0.0
		_mind_gloom(1.0)


## 칼날을 따라 지나가는 빛. 네 갈래의 별이 칼끝까지 미끄러지며 커졌다 스러집니다.
func _draw_gleam() -> void:
	if _gleam_t >= 1.0:
		return
	var size := 0.35 + 0.65 * sin(clampf(_gleam_t * 1.6 - 0.6, 0.0, 1.0) * PI) if _gleam_t < 0.95 else 0.0
	var spot := Vector2(-14, -88).lerp(Vector2(-76, -86), minf(_gleam_t * 1.6, 1.0))      # 손잡이에서 칼끝까지(reed/draw 의 여섯째 장)
	for arm: Array in [[Vector2(1, 0), 26.0], [Vector2(0, 1), 34.0]]:
		var far: Vector2 = arm[0] * arm[1] * size
		_gleam.draw_line(spot - far, spot + far, Color(1.0, 1.0, 0.92, 0.95), 2.0)
		_gleam.draw_line(spot - far * 0.45, spot + far * 0.45, Color.WHITE, 5.0)


# --- 4. 이긴 뒤 ---

func _won() -> void:
	var run := _start("won", false)
	var table: Dictionary = _rules.won
	var hero := world.hero
	var reed := _mate("reed") as FellowReed
	var priest := _mate("priest")
	var stage := world.ending
	moment = "down"
	hero.safe = 5.0
	hero.douse()
	if not await _pass(2.3, run):      # 괴물이 엎어지고 먼지가 가라앉을 때까지
		return
	stage.open(0.5)
	stage.dark(1.0, 0.45)
	if not await _pass(0.6, run, true):
		return
	world.speech.clear()
	hero.enter("idle")
	hero.slide = Vector2.ZERO
	for id: String in table.stand:
		_put(_who(id), _at(table.stand[id]))
	_looks[hero] = Vector2(-1.0, 0.2)
	_looks[_mate("elf")] = Vector2(1.0, 0.3)
	_looks[priest] = Vector2(0.7, 0.9)
	_looks.erase(reed)
	reed.facing = Vector2(-1.0, 0.9).normalized()
	_pose(reed, "inspect", 0, 1)
	var view: Vector2 = world.lockup._between(_at(table.stand.elf), _at(table.stand.hero), 172.0, 1.35)
	_view(Vector2(3270, view.y), 1.35)
	if not await _pass(0.4, run, true):
		return
	stage.dark(0.0, 0.7)
	if not await _pass(1.0, run):
		return
	moment = "alive"
	for line: Array in table.talk:
		if line.size() > 2:      # 리드가 칼날을 들어 들여다봅니다
			moment = "blade"
			world.dialog.close()
			_looks[hero] = Vector2(1.0, 0.1)
			_view(Vector2(3360, world.lockup._between(reed.position, _at(table.stand.hero), 172.0, 1.6).y), 1.6, 1.0)
			_pose(reed, "inspect", 0, 6, 4.5)
			if not await _pass(1.3, run):
				return
		if not await _say(line, run):
			return
		if line[0] == "elf":     # 그 말을 듣고서야 다리가 풀립니다
			moment = "flop"
			world.dialog.close()
			_looks.erase(priest)
			_pose(priest, "down", 0, 8, 9.0, 5)
			if not await _pass(0.35, run):
				return
			Sound.play("fall", -9.0)
			world.dust(priest.position, 6)
			if not await _pass(0.9, run):
				return
	world.dialog.close()
	reed.facing = Vector2(-1.0, 0.4).normalized()
	_pose(reed, "draw", 7, -8, 13.0)
	Sound.play("roll", -10.0, 0.1)
	if not await _pass(0.65, run):
		return
	Sound.play("sheath_rap", -14.0)
	reed.bare(false)
	_free(reed)
	_pose(priest, "rise", 0, maxi(priest.figure.columns("rise"), 1), 10.0)
	if not await _pass(0.6, run):
		return
	_mark("won")
	_close()


# --- 도구 ---

static func _at(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


func _mate(id: String) -> Fellow:
	return world.party.mate_of(id)


func _who(id: String) -> Node2D:
	return world.hero if id == "hero" else _mate(id)


func _name(who: Node2D) -> String:
	return (who as Fellow).id if who is Fellow else "hero"


## 장면을 시작합니다. bars 가 아니면 검은 띠는 나중에 스스로 덮습니다.
func _start(id: String, bars := true) -> int:
	_run += 1
	beat = id
	moment = ""
	world.over = true
	world.hero._want = ""
	world.speech.clear()      # 걸으며 나누던 말이나 싸우며 외치던 말
	for mate in world.party.mates:
		mate.following = false
	if bars:      # 싸움 앞의 두 장면
		world.ending.open()
		world._camp = Vector2.INF      # 여기까지 왔으니, 쓰러지면 지나온 쉼터가 아니라 이 싸움의 앞에서 다시 합니다
	return _run


## 장면을 닫고 조작을 돌려줍니다.
func _close() -> void:
	_road.clear()
	_glides.clear()
	_looks.clear()
	_cam.clear()
	for who: Node2D in _poses.keys():
		_free(who)
	for mate in world.party.mates:
		mate.following = true
		mate.figure.position.y = 0.0
	_held.visible = false
	beat = ""
	moment = ""
	world.ending.walk = Vector2.ZERO
	world.ending.finish()
	world.over = false


## who 가 motion 의 first 째 장부터 count 장을 1초에 fps 장씩 보입니다. count 가 음수면 거꾸로입니다.
## 다 보이면 마지막 장에 멈추고, back 을 적으면(0 이상) 그 장부터 되풀이합니다.
func _pose(who: Node2D, motion: String, first := 0, count := 1, fps := 10.0, back := -1) -> void:
	_poses[who] = {"first": first, "count": count, "fps": fps, "back": back, "t": 0.0}
	who.set("staged", motion)
	who.set("staged_frame", first)


func _free(who: Node2D) -> void:
	_poses.erase(who)
	if is_instance_valid(who):
		who.set("staged", "")


## who 를 to 로 sec 초에 옮깁니다. swift 면 지나간 자리에 잔상이 남고, hop 을 적으면 그 높이로 폴짝 뜁니다.
func _glide(who: Node2D, to: Vector2, sec: float, swift := false, hop := 0.0) -> void:
	_glides[who] = {"from": who.position, "to": to, "sec": sec, "t": 0.0, "swift": swift, "hop": hop}


## 그 자리에 세웁니다. 넘겨서 아직 오지 못했을 때에도 다음 대목이 어긋나지 않게 합니다.
func _put(who: Node2D, at: Vector2) -> void:
	_glides.erase(who)
	if who == world.hero:
		_road.clear()
	else:
		(who as Fellow)._detour.clear()
		(who as Fellow).following = false
		(who as Fellow).figure.position.y = 0.0
	if who.position.distance_to(at) > 16.0:
		who.position = at


func _send(id: String, to: Array, pace: float) -> void:
	_mate(id).dash(_at(to), pace)


## to 로 가는 길에서, 길의 끝에서 far 만큼 앞까지 옮겨 둡니다. 화면에 보이면 그대로 둡니다.
func _near_by(who: Node2D, to: Vector2, far: float) -> void:
	if world.shown().grow(90.0).has_point(who.position):
		return
	var way: Array[Vector2] = world.way_to(who.position, to)
	var left := far
	var here := to
	for i in range(way.size() - 1, -1, -1):
		var gap := here.distance_to(way[i])
		if gap >= left:
			who.position = world.settle(here.move_toward(way[i], left))
			return
		left -= gap
		here = way[i]


func _walk_to(at: Vector2, pace: float) -> void:
	_pace = pace
	_road = world.way_to(world.hero.position, at)


## 머리 위로(또는 손에) 물건을 들어 보입니다.
func _hold_up(icon: String, at: Vector2, high: float) -> void:
	_held.texture = load("res://assets/ui/%s.png" % icon)
	_held.position = at
	_held_high = high
	_held_t = 0.0
	_held.offset = Vector2(0, -high * 0.6)
	_held.visible = true


func _move(dt: float) -> void:
	for who: Node2D in _poses:
		var one: Dictionary = _poses[who]
		one.t += dt
		var gone := int(one.t * one.fps)
		var most := absi(one.count) - 1
		if gone > most and one.back >= 0:
			gone = one.back + (gone - one.back) % (most + 1 - one.back)
		who.set("staged_frame", one.first + signi(one.count) * mini(gone, most))
	for who: Node2D in _glides.keys():
		var one: Dictionary = _glides[who]
		one.t += dt
		var x := clampf(one.t / one.sec, 0.0, 1.0)
		who.position = (one.from as Vector2).lerp(one.to, x)
		if one.swift:
			(who as Fellow)._leave_ghost(dt)
		if one.hop > 0.0:
			who.get("figure").position.y = -one.hop * sin(x * PI)
		if x >= 1.0:
			_glides.erase(who)
	if _held.visible:      # 톡 튀어 올라 자리를 잡습니다
		_held_t += dt
		_held.offset.y = -_held_high * (1.0 - 0.4 * pow(1.0 - minf(_held_t / 0.22, 1.0), 2.0))
	if _tramp >= 0.0:
		_tramp -= dt
		if _tramp < 0.0:
			_thud(-6.0, 4.0)
			_tramp = 0.66
	if _bow and _brute() != null:
		_brute().figure.rotation = move_toward(_brute().figure.rotation, 0.09, dt * 0.25)
	_mind_gust(dt)
	for who: Node2D in _looks:
		if not _poses.has(who) and (_road.is_empty() if who == world.hero else not (who as Fellow).dashing()):
			who.set("facing", (_looks[who] as Vector2).normalized())
	if _gleam_t < 1.0:
		_gleam_t = minf(1.0, _gleam_t + dt / 0.46)
		_gleam.position = _mate("reed").position + Vector2(0, 2)
		_gleam.queue_redraw()


## 카메라를 sec 초에 걸쳐 옮깁니다. 0초면 뚝 끊어 보입니다.
func _view(at: Vector2, size: float, sec := 0.0) -> void:
	_cam = {"from": world.view(), "to": at, "small": world.ending.zoom, "size": size, "sec": sec, "t": 0.0}


func _process(_delta: float) -> void:
	if on():
		_settle()      # 이어 해서 화면이 아직 밝아지는 동안에도, 숨어 있어야 할 것이 보이지 않게 합니다
	if beat == "":
		return
	var hero := world.hero
	while not _road.is_empty() and hero.position.distance_to(_road[0]) < 9.0:
		_road.remove_at(0)
	world.ending.walk = (_road[0] - hero.position).normalized() * _pace / Rules.HERO.speed if not _road.is_empty() else Vector2.ZERO
	if _cam.is_empty():
		return
	_cam.t += _beat()
	var x := smoothstep(0.0, 1.0, _cam.t / _cam.sec) if _cam.sec > 0.0 else 1.0
	var at: Vector2 = (_cam.from as Vector2).lerp(_cam.to, x)
	world.ending.look = at
	world.ending.zoom = lerpf(_cam.small, _cam.size, x)
	world.cut_to(at)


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


## sec 초를 기다립니다. 누르면 바로 지나가고(firm 이면 넘어가지 않음), 그 사이 처음으로 돌아갔으면 false 입니다.
func _pass(sec: float, run: int, firm := false) -> bool:
	return await _until(func() -> bool: return false, sec, run, firm)


## 그렇게 될(done) 때까지, 길어도 sec 초를 기다립니다.
func _until(done: Callable, sec: float, run: int, firm := false) -> bool:
	_skip = false
	var left := sec
	while left > 0.0 and (firm or not _skip) and not done.call():
		await get_tree().process_frame
		if run != _run:
			return false
		left -= _beat()
	return true


func _beat() -> float:
	return 0.0 if get_tree().paused else get_process_delta_time()
