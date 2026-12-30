class_name Sack
extends Drama
## 붉은 안개 숲(red_forest)의 감자 자루 이야기(기획서 4.7.5 의 둘째 날). 자리와 대사는 tools/art/red_fights.py 에 적습니다(맵 json 의 sack).
## snatch 첫 빈터의 어귀: 토비가 저녁거리라며 감자 자루를 들어 보입니다. 뒤에서 살금살금 다가온 고블린이 낚아채 달아나고, 넷이 빈터 한가운데까지 쫓아갑니다.
##        낄낄대던 고블린 셋이 얼어붙습니다. 안개 속에 눈이 하나씩 켜집니다. 고블린들은 토비의 뒤에 숨고 넷은 등을 맞댑니다. 늙은 늑대가 울면, 그 자리에서 사방의 늑대와 싸웁니다.
## gone   이긴 뒤: 돌아보니 고블린도 자루도 없습니다. 흘리고 간 감자가 서쪽으로 이어져 있습니다.
##        감자는 골짜기까지 길을 알려 주고, 토비가 걸어가며 하나씩 줍습니다(_glean). 셋째를 주우면 걸으며 나누는 말이 시작됩니다(remarks.gd 의 when).
## bait   늑대굴의 골짜기: 바위턱 위의 고블린이 감자 자루를 흔듭니다. 달려 나가는 모루를 리드가 막아서는데, 그 등 뒤에서 새총이 늑대굴을 쏩니다. 딱. 어둠 속에 눈이 하나, 둘, 우르르 켜집니다.
##        늑대가 쏟아져 나와 넷을 둘러싸고, 고블린들은 공평하다고 합니다. 그대로 싸움이 이어집니다.
## hushed 이긴 뒤: 고블린들이 낄낄대며 북쪽 숲으로 달아납니다. 보이지 않게 된 뒤에도 들리던 웃음이 뚝 끊깁니다. 떨어지던 잎도 멈춥니다. 곡은 그 자리에서 멀어진 뒤에야 돌아옵니다.
## pond   거울 못에 처음 닿으면 걸음을 멈추고, 카메라가 말없이 못을 한 번 훑습니다. 무엇이든 새로 누르면 바로 끝납니다. 조용하던 숲에 맵의 곡도 여기서 돌아옵니다.
## 고블린은 싸우는 적이 아니라(Rascal) 벨 수 없습니다. 첫 빈터에서는 싸움이 벌어진 틈에 저희끼리 빠져나갑니다.
## 골짜기의 싸움에서는 표(FIGHTS)에 고블린이 적으로 적혀 있으면, 같은 자리에 선 진짜 적으로 바뀌었다가 이긴 뒤에 이야기 속의 고블린으로 돌아옵니다(_perch, _take_over). 없으면 턱 위에 남아 구경합니다.
## 걷고, 말하고, 카메라를 옮기는 것은 바탕(drama.gd)에 있습니다.

const LANE := "sack"            # 되풀이하는 바람 소리와 웃음소리의 갈래(Sound.loop)
const TENSE := ["drums_of_the_deep", -3.0, 8.0]      # 눈이 켜질 때부터 싸움이 시작될 때까지의 곡
const GANG := {"thief": "goblin_knife", "sling_a": "goblin_sling", "sling_b": "goblin_sling"}
const HASTE := 345.0            # 고블린이 자루를 들고 달리는 빠르기
const COWER := 3.4              # 싸움이 시작된 뒤 토비의 뒤에 웅크리고 있는 시간. 그 뒤에 SLIP 초마다 하나씩 빠져나갑니다
const SLIP := 0.34
const ARMS := {"priest": Vector2(-17, -66), "goblin_knife": Vector2(-27, -90)}      # 왼쪽(고블린은 오른쪽)을 볼 때, 자루의 밑이 놓이는 자리. 토비는 가슴에 안고, 고블린은 등짐 위에 얹습니다(머리 뒤로 그림)
const SPILL := 0.32             # 자루를 든 고블린이 엎어지면 자루가 등에서 머리 앞의 땅으로 굴러떨어지는 시간. 일어나면 그만큼에 걸쳐 도로 짊어집니다
const AHEAD := Vector2(66, 44)  # 그때 자루가 놓이는 자리. 엎어진 몸의 머리보다 앞입니다
const POTATO := preload("res://assets/props/potatoes.png")      # 한 칸 16x12
const SPUDS := {"see": 230.0, "leash": 260.0, "pace": 330.0, "near": 16.0, "aside": 60.0, "air": 0.28, "talk": 3}      # 토비가 감자를 줍는 규칙(_glean): 이만큼 안의 것을 봄, 주인공에게서 이보다 먼 것은 두고 감, 달려가는 빠르기, 닿는 거리, 장면에서 지나가며 줍는 거리, 품으로 튀어 오르는 시간, 말을 꺼내는 개수
const WINK := {"lap": 3.0, "next": 0.15, "sec": 0.5}      # 감자가 하나씩 반짝이는 것. 이만큼마다 한 번, 앞의 것보다 이만큼 늦게, 이만큼 동안. 동쪽에서 서쪽으로 번져 가 갈 쪽을 알려 줍니다
const POUR := 2.9               # 늑대 떼가 굴에서 쏟아져 나와 넷을 둘러싸기까지의 시간
const EACH := 0.2               # 한 마리가 나온 뒤 다음 마리가 나오기까지
const WIDE := 240.0             # 늑대가 둘러서러 갈 때 넷에게서 떨어져 도는 거리
const GAWK := 140.0             # 싸우는 동안 턱 위의 고블린 둘레에서 걷혀 있는 안개
const EYE := [[[0, 3], [0, 5], [0, 7], [1, 7], [3, 4]], [[0, 2], [0, 4], [1, 4]]]      # 굴 속의 눈 하나의 줄마다 [시작하는 자리, 길이]. 바깥쪽 눈꼬리가 0 이고 안쪽이 처집니다. 가까운 것과 먼 것
const LULL := 2000.0            # 웃음이 끊긴 뒤 거울 못에 들르지 않았더라도, 이만큼 멀어지면 맵의 곡이 돌아옵니다
const SHEETS := [["goblin_knife", "sneak"], ["goblin_knife", "snatch"], ["priest", "panic"], ["goblin_knife", "run"], ["goblin_knife", "tease"], ["goblin_sling", "laugh"], ["goblin_sling", "hurt"], ["goblin_knife", "hurt"],
	["goblin_sling", "run"], ["wolf", "idle"], ["reed", "draw"], ["reed", "ready"], ["elf", "ready"], ["wolf", "howl"], ["wolf", "prowl"],
	["goblin_sling", "hop"], ["goblin_sling", "aim"], ["goblin_knife", "hop"], ["reed", "stop"], ["wolf", "run"]]      # 처음 쓰는 순간에 멈칫하지 않게 미리 읽어 둘 그림

var _gang := {}                 # 고블린 셋(GANG 의 이름 → Rascal)
var _sack := Node2D.new()       # 감자 자루. 든 사람의 발밑에 두고 그림(_bag)만 들어 올립니다. 그 사람에게 붙이면, 싸우던 고블린이 치워질 때 자루까지 사라집니다
var _bag := Sprite2D.new()
var _holder: Node2D             # 지금 자루를 든 사람. 없으면 보이지 않습니다
var _spilt := 0.0               # 자루가 등짐 위(0)에서 앞의 땅(1)까지 굴러 내려온 정도
var _giggle := -1.0             # 다음 낄낄 소리까지. 음수면 웃지 않습니다
var _slipping := -1.0           # 싸움이 시작된 뒤의 시간. 음수면 고블린이 곁에 없습니다
var _trail := Node2D.new()      # 고블린이 흘리고 간 감자
var _wail := -1.0               # 늙은 늑대가 운 시간. 음수면 울지 않습니다
var _picked := {}               # 토비가 주운 감자의 차례
var _count := 0                 # 이 맵을 열고 나서 주운 수
var _spud := Sprite2D.new()     # 막 주워 품으로 튀어 오르는 감자와, 줍고 난 시간
var _spud_t := -1.0
var _spud_from := Vector2.ZERO
var _astray := false            # 토비가 감자 쪽으로 비켜 가는 중인지
var _waving := false            # 고블린이 자루를 머리 위로 흔드는 중인지
var _den := Node2D.new()        # 늑대굴의 어둠. 그 속에 켜지는 눈을 그립니다
var _stares: Array[float] = []  # 눈마다 뜨고 있은 시간. 음수면 감고 있습니다
var _shot := Node2D.new()       # 새총이 쏜 돌멩이: 날아간 시간, 다 가는 시간, 떠난 자리
var _shot_t := -1.0
var _shot_sec := 1.0
var _shot_from := Vector2.ZERO
var _pour := -1.0               # 늑대가 굴에서 나오기 시작한 뒤의 시간. 음수면 나오지 않습니다
var _seats := {}                # 늑대 → 둘러설 자리(표의 자리)
var _laughing := false          # 달아나며 웃는 중인지. 멀어질수록 작게 들립니다
var _hush := false              # 숲이 조용해져, 맵의 곡이 아직 돌아오지 않았는지
var _stir: Tween                # 멈췄던 잎이 다시 떨어지기 시작하는 것


## 이야기 속의 고블린. 연출이 정해 주는 동작(staged)이 있으면 그것을 그리고, 없으면 나루터의 사람들처럼 걷고 섭니다.
class Rascal extends Traveler:
	var staged := ""
	var staged_frame := 0
	var lofty := 0.0      # 머리 위에 든 것의 높이. 말풍선이 그 위에 뜹니다

	func step(dt: float) -> void:
		if staged == "":
			super(dt)
			return
		_age += dt
		_speed = 0.0
		figure.show_frame(staged, staged_frame, facing)
		head = tall - figure.position.y + 14.0 + lofty
		queue_redraw()


func setup(rules: Dictionary) -> void:
	super(rules)
	for id: String in GANG:
		var who: String = GANG[id]
		var one := Rascal.new()
		world.people_layer().add_child(one)
		one.setup(world, who)
		one.outfit({"id": id, "side": "them", "near": [0, 0], "far": [0, 0], "legs": 40.0, "size": {who: Figure.body(who)}, "face": [0, 0, 1], "who": who})
		one.stride = Goblin.RUN_LAP / Companion.LAP
		one.figure.outline()
		one.visible = false
		_gang[id] = one
	_bag.texture = load("res://assets/props/sack_potato.png")
	_bag.centered = false
	_bag.offset = Vector2(-28, -46)
	_sack.add_child(_bag)
	_sack.visible = false
	world.people_layer().add_child(_sack)
	_trail.visible = false
	_trail.draw.connect(_draw_trail)
	world.floor_layer().add_child(_trail)
	_spud.texture = POTATO
	_spud.region_enabled = true
	_spud.visible = false
	world.people_layer().add_child(_spud)
	_den.position = _at(_rules.bait.den)
	_den.draw.connect(_draw_den)
	world.people_layer().add_child(_den)
	_shot.position = Vector2(_den.position.x, _at(_rules.bait.ledge.thief).y + 6.0)      # 턱과 굴 사이의 나무보다 앞에 그립니다
	_shot.draw.connect(_draw_shot)
	world.people_layer().add_child(_shot)
	_warming = SHEETS.duplicate()


func stop() -> void:
	super()
	_giggle = -1.0
	_hush_old()
	_leave()
	_shut_den()
	_seats.clear()
	_spud.visible = false
	Sound.stop_loop(0.0, LANE)
	_breathe(0.0)
	if _hush:
		_hush = false
		world.play_map_music()


func _exit_tree() -> void:
	Sound.stop_loop(0.0, LANE)      # 되풀이하는 소리는 맵이 바뀌어도 흐릅니다


func _open(act: String) -> void:
	if act == "bait":
		_bait()
	else:
		_snatch()


func _after() -> void:
	if world.fight == 1 and world._seen.has(0) and not did("gone"):
		_gone()
	elif world.fight == 2 and world._seen.has(1) and not did("hushed"):
		_hushed()
	elif not did("pond") and Rect2(_at(_rules.pond.on), _at((_rules.pond.on as Array).slice(2))).has_point(world.hero.position):
		_behold()


## 늑대는 장면을 보기 전에는 눈을 감고 숨어 있고(Wolf.shut), 골짜기의 고블린은 아직 나오지 않았습니다(away).
func _lay() -> void:
	_leave()
	_trail.visible = did("gone")
	_sweep()
	if world.fight > 1:
		return
	var seen := world._seen.has(world.fight)
	var middle := _at(_rules.vale if world.fight == 1 else _rules.middle)
	for foe in world.foes:
		if foe is Wolf and foe.alive():      # 앞의 싸움에서 쓰러져 달아나는 중인 늑대는 그대로 둡니다
			foe.facing = (middle - foe.position).normalized()
			(foe as Wolf).shut = not seen
		elif foe is Goblin:
			foe.away = not seen
	if world.fight == 1 and seen:
		_perch()


func _mind(dt: float) -> void:
	_glean(dt)
	if _trail.visible and _picked.size() < (_rules.gone.trail as Array).size():      # 반짝임
		_trail.queue_redraw()
	_mind_den(dt)
	if _pour >= 0.0:
		_pour_out(dt)
	if _laughing:
		Sound.level(LANE, -5.0 - clampf((_gang.thief.position.distance_to(world.view()) - 320.0) / 60.0, 0.0, 9.0))
	if beat == "" and world.hero.position.distance_to(_at(_rules.vale)) > LULL:
		_unhush()
	if beat == "" and _slipping >= 0.0:
		_slipping += dt
		var turn := 0
		for one: Rascal in _gang.values():
			if one.visible and one.staged != "" and _slipping > COWER + SLIP * turn:
				_free(one)
				one.walk(_at(_rules.leave), HASTE, func() -> void: one.visible = false)
				Sound.play("goblin_hop", -9.0)
			turn += 1
		if not _gang.values().any(func(one: Rascal) -> bool: return one.visible):      # 모두 안개 속으로 사라졌습니다
			_leave()
	for one: Rascal in _gang.values():
		if one.visible:
			one.step(dt)
			if world.mist:
				world.mist.sink(one)
	_spilt = move_toward(_spilt, 1.0 if _flat() else 0.0, dt / SPILL)
	_mind_sack()
	if _giggle >= 0.0:
		_giggle -= dt
		if _giggle < 0.0:
			Sound.play("goblin_giggle", -6.0, 0.16)
			_giggle = 0.62
	if _wail >= 0.0:
		var was := _wail
		_wail += dt
		var old := _old()
		if old != null and _wail > 0.35 and int(_wail / 0.24) != int(was / 0.24):
			world.howl(old.position + Vector2(old.facing.x * 62.0, -104.0), Vector2(old.facing.x * 0.6, -1.0).normalized())


## 고블린과 자루를 치웁니다.
func _leave() -> void:
	for one: Rascal in _gang.values():
		_free(one)
		_glides.erase(one)
		one.halt()
		one.figure.position = Vector2.ZERO
		one.visible = false
		if world.mist:
			world.mist.lamp(one, 0.0)
	_slipping = -1.0
	_laughing = false
	_carry(null)


## who 가 자루를 듭니다. null 이면 치웁니다.
func _carry(who: Node2D) -> void:
	_flap(false)
	_holder = who
	_spilt = 1.0 if _flat() else 0.0
	_sack.visible = who != null
	_mind_sack()


## 자루를 머리 위로 흔들거나(on) 도로 내립니다.
func _flap(on: bool) -> void:
	_waving = on
	(_gang.thief as Rascal).lofty = 58.0 if on else 0.0


## 자루를 든 고블린이 엎어졌거나 나가떨어져 있는지. 싸우는 고블린은 상태로, 이야기 속의 고블린은 몸짓으로 압니다.
func _flat() -> bool:
	if not is_instance_valid(_holder):
		return false
	return (_holder is Goblin and (_holder as Goblin).state in ["trip", "sprawl", "flung", "lie", "dead"]) or (_holder is Rascal and (_holder as Rascal).staged in ["trip", "down"])


func _mind_sack() -> void:
	if not is_instance_valid(_holder) or _holder.is_queued_for_deletion():      # 든 고블린이 치워졌으면 그 자리의 땅에 떨어뜨립니다
		_holder = null
		_bag.position = Vector2.ZERO
		_bag.rotation = 0.0
		return
	var figure: Figure = _holder.get("figure")
	var thief := _holder is Rascal or _holder is Goblin
	var at: Vector2 = ARMS[figure.who]
	var way: Vector2 = _holder.get("facing")
	var side := (1.0 if way.x >= 0.0 else -1.0) if thief else (-1.0 if way.x > 0.0 else 1.0)
	var hop := absf(sin(world.clock * 11.0)) * 4.0 if _holder is Rascal and (_holder as Rascal).staged == "" and not (_holder as Rascal).idle() else 0.0
	_sack.visible = _holder.visible
	_sack.position = _holder.position + Vector2(0, -0.5 if thief and not _waving else 0.5)      # 고블린의 등짐은 머리 뒤에, 나머지는 앞에 그립니다
	_bag.position = (Vector2(at.x * side, at.y - hop) + figure.position).round()
	_bag.flip_h = side < 0.0
	_bag.rotation = 0.0
	if _waving:      # 치켜든 손에 얹어 머리 위에서 이쪽저쪽으로 흔듭니다
		var swing := sin(world.clock * 8.5)
		_bag.position = (Vector2(32.0 + 5.0 * swing, -98.0) + figure.position).round()
		_bag.rotation = 0.30 * swing
	if _spilt > 0.0:
		var x := smoothstep(0.0, 1.0, _spilt)
		_sack.position += way * AHEAD * x
		_bag.position = (_bag.position.lerp(Vector2.ZERO, x) - Vector2(0, 26.0 * sin(x * PI))).round()
	_sack.modulate = Color.WHITE.lerp(Color(Mist.PALE, 0.0), 1.0 - world.mist.seen(_sack.position)) if world.mist and thief else Color.WHITE


## 표의 자리 [x, y, 크기]로 카메라를 옮깁니다.
func _look_to(at: Array, sec: float) -> void:
	_view(_at(at), at[2], sec)


func _old() -> Wolf:
	for foe in world.foes:
		if foe is Wolf and (foe as Wolf).old:
			return foe
	return null


## 고블린을 그 자리에 세웁니다. 넘겨서 아직 오지 못했을 때에도 다음 대목이 어긋나지 않게 합니다.
func _stand(one: Rascal, at: Vector2, toward: Vector2) -> void:
	_glides.erase(one)
	one.halt()
	one.figure.position = Vector2.ZERO
	one.position = at
	one.visible = true
	one.look_at_spot(toward)


# --- 1. 저녁거리 도둑과 안개 속의 눈 ---

func _snatch() -> void:
	var run := _start("snatch")
	var at: Dictionary = _rules.snatch
	var lines: Dictionary = at.lines
	var hero := world.hero
	var reed := _mate("reed") as FellowReed
	var elf := _mate("elf")
	var priest := _mate("priest")
	var folk := {"hero": hero, "reed": reed, "elf": elf, "priest": priest}
	var thief: Rascal = _gang.thief
	var middle := _at(_rules.middle)

	# 토비가 저녁거리를 자랑합니다. 그 뒤로 고블린이 살금살금 다가옵니다
	moment = "supper"
	_walk_to(_at(at.enter.hero), WALK * 1.2)
	for id: String in ["reed", "elf", "priest"]:
		_near_by(_mate(id), _at(at.enter[id]), 300.0)
		_send(id, at.enter[id], 240.0)
	for id: String in ["hero", "reed", "elf"]:
		_looks[folk[id]] = _at(at.enter.priest) - _at(at.enter[id])
	_looks[priest] = Vector2(-1.0, 0.12)
	_look_to(at.see_supper, 1.1)
	if not await _until(func() -> bool: return not priest.dashing(), 1.6, run):
		return
	_put(priest, _at(at.enter.priest))
	_carry(priest)
	Sound.play("cloth_wipe", -6.0)
	_stand(thief, _at(at.lurk), _at(at.creep))
	_pose(thief, "sneak", 0, 8, 10.0, 0)
	_glide(thief, _at(at.creep), 2.5)
	if not await _bubble(priest, lines.supper[1], run):
		return

	# 낚아채 달아납니다
	moment = "snatch"
	for id: String in ["hero", "reed", "elf"]:
		_put(folk[id], _at(at.enter[id]))
	_stand(thief, _at(at.creep), _at(at.grab))
	_pose(thief, "snatch", 3, 7, 15.0)
	_glide(thief, _at(at.grab), 0.36, false, 30.0)
	Sound.play("goblin_dash", -3.0)
	if not await _pass(0.2, run, true):
		return
	_carry(thief)
	Sound.play("snatch", 0.0)
	world.dust(priest.position, 5)
	_looks.erase(priest)
	priest.facing = Vector2(-1.0, 0.12).normalized()
	_pose(priest, "hurt", 0, 1)
	if not await _pass(0.18, run, true):
		return
	_stand(thief, _at(at.grab), _at(at.dodge[0]))
	_free(thief)
	var road: Array[Vector2] = []
	road.assign(at.dodge.map(Fight._point))
	thief.tread(road, HASTE)
	for id: String in ["hero", "reed", "elf"]:
		_looks[folk[id]] = Vector2(-1.0, 0.12)
	if not await _bubble(thief, lines.mine[1], run, 1.05):
		return
	_pose(priest, "panic", 2, 11, 13.0, 0)
	if not await _bubble(priest, lines.ours[1], run):
		return

	# 빈터 한가운데까지 쫓아갑니다
	moment = "chase"
	_free(priest)
	_walk_to(_at(at.stop.hero), RUN * 1.08)
	for row: Array in [["reed", 1.04], ["elf", 1.0], ["priest", 0.94]]:
		_send(row[0], at.stop[row[0]], RUN * float(row[1]))
	_look_to(at.see_gang, 1.7)
	world.speech.clear()
	world.speech.say(hero, lines.halt[1], 0.0, 1.4)
	if not await _until(func() -> bool: return _road.is_empty() and world.party.mates.all(func(one: Fellow) -> bool: return not one.dashing()), 2.6, run):
		return
	for id: String in folk:
		_put(folk[id], _at(at.stop[id]))
		_looks[folk[id]] = Vector2(-1.0, 0.08)

	# 안개가 옅어진 자리에서 고블린 셋이 낄낄댑니다
	moment = "laugh"
	if world.mist:
		world.mist.lamp(thief, at.clear.gang)
	_carry(thief)
	for id: String in _gang:
		_stand(_gang[id], _at(at.gang[id]), _at(at.stop.hero))
	_pose(thief, "tease", 0, 12, 11.0, 0)
	_pose(_gang.sling_a, "laugh", 0, 8, 11.0, 0)
	_pose(_gang.sling_b, "laugh", 4, 4, 9.0, 0)
	_giggle = 0.0
	if not await _bubble(thief, lines.laugh[1], run):
		return

	# 모루가 다가서다 말고 멈춥니다. 고블린의 귀가 쫑긋 서고 웃음이 뚝 그칩니다
	_walk_to(_at(at.near), WALK)
	world.speech.clear()
	world.speech.say(hero, lines.give[1], 0.0, 2.2)
	if not await _pass(0.95, run):
		return
	moment = "hush"
	_put(hero, _at(at.near))
	_giggle = -1.0
	for one: Rascal in _gang.values():
		one.facing = Vector2(-1.0, -0.05).normalized()
		_pose(one, "hurt", 0, 1)
	Sound.stop_music(0.35)
	Sound.loop("wind_hush", -22.0, LANE)
	if not await _pass(1.25, run):
		return
	if not await _bubble(hero, lines.quiet[1], run):
		return
	_looks[elf] = Vector2(-1.0, -0.05)
	_pose(elf, "ready", 0, maxi(elf.figure.columns("ready"), 1), 6.0, 0)
	if not await _bubble(elf, lines.look[1], run):
		return

	# 안개 속에 눈이 하나씩 켜집니다
	moment = "eyes"
	world.speech.clear()
	Sound.stop_loop(1.2, LANE)
	Sound.music(TENSE[0], TENSE[1], TENSE[2], 1.2)
	_look_to(at.see_ring, 1.9)
	for i in world.foes.size():
		(world.foes[i] as Wolf).shut = false
		if i % 2 == 0 or i == world.foes.size() - 1:
			Sound.play("wolf_growl", -4.0 if i == 0 else -9.0, 0.14)
		if not await _pass(1.0 if i == 0 else 0.3, run):
			return

	# 비명을 지르며 토비의 뒤로 숨습니다. 넷은 한가운데로 모여 등을 맞댑니다
	moment = "hide"
	Sound.play("goblin_yelp", 0.0)
	for id: String in _gang:
		var one: Rascal = _gang[id]
		_free(one)
		one.walk(_at(at.hide[id]), HASTE, func() -> void: _tremble(one))
	_walk_to(_at(at.back.hero), RUN)
	for id: String in ["reed", "elf", "priest"]:
		_free(_mate(id))
		_send(id, at.back[id], RUN)
	for id: String in folk:
		_looks[folk[id]] = _at(at.back[id]) - middle
	world.speech.clear()
	world.speech.call_out(thief, lines.wolves[1], 1.6, 32)
	if not await _until(func() -> bool: return _road.is_empty() and world.party.mates.all(func(one: Fellow) -> bool: return not one.dashing()), 1.5, run):
		return
	for id: String in folk:
		_put(folk[id], _at(at.back[id]))
	for id: String in _gang:
		_stand(_gang[id], _at(at.hide[id]), _at(at.hide[id]) + Vector2(0, 40))
		_tremble(_gang[id])
	if world.mist:
		world.mist.lamp(thief, 0.0)
	if not await _pass(0.45, run):
		return
	_look_to(at.see_back, 1.0)
	_looks.erase(priest)
	priest.facing = Vector2.DOWN
	_pose(priest, "panic", 0, 13, 13.0, 2)
	if not await _bubble(priest, lines.behind[1], run):
		return

	# 리드가 칼을 뽑습니다
	moment = "draw"
	reed.facing = (_looks[reed] as Vector2).normalized()
	_pose(reed, "draw", 0, maxi(reed.figure.columns("draw"), 1), 13.0)
	reed.bare(true)
	Sound.play("blade_draw", -3.0)
	if not await _bubble(reed, lines.backs[1], run):
		return
	_pose(reed, "ready", 0, maxi(reed.figure.columns("ready"), 1), 6.0, 0)
	_pose(elf, "ready", 0, maxi(elf.figure.columns("ready"), 1), 6.0, 0)
	if not await _bubble(hero, lines.later[1], run):
		return
	if not await _bubble(reed, lines.dish[1], run):
		return

	# 늙은 늑대가 웁니다. 그대로 싸움이 이어집니다
	moment = "howl"
	world.speech.clear()
	_look_to(at.see_howl, 0.9)
	var old := _old()
	if old != null:      # 안개가 갈라지며 하얗게 센 늑대가 드러납니다
		_pose(old, "howl", 0, 7, 8.5, 3)
		if world.mist:
			world.mist.lamp(old, at.clear.old)
	_wail = 0.0
	Sound.play("wolf_howl", 0.0, 0.0)
	if not await _pass(1.7, run):
		return
	_hush_old()
	_close()
	_slipping = 0.0
	for one: Rascal in _gang.values():
		_tremble(one)


## 늙은 늑대의 울음을 거둡니다.
func _hush_old() -> void:
	_wail = -1.0
	for foe in world.foes:
		if foe is Wolf and world.mist:
			world.mist.lamp(foe, 0.0)


## 귀를 세우고 덜덜 떱니다.
func _tremble(one: Rascal) -> void:
	one.facing = Vector2.DOWN
	_pose(one, "hurt", 0, 2, 12.0, 0)


# --- 2. 감자가 없습니다 ---

func _gone() -> void:
	var run := _start("gone", false)
	var at: Dictionary = _rules.gone
	var folk := {"hero": world.hero, "reed": _mate("reed"), "elf": _mate("elf"), "priest": _mate("priest")}
	moment = "still"
	if not await _pass(1.0, run):      # 마지막 늑대가 물러나는 것까지 봅니다
		return
	_trail.visible = true
	world.ending.open()
	world.hero.douse()
	if not await _gather(_at(at.stand.hero), at.see, run):
		return
	_near_by(world.hero, _at(at.stand.hero), 430.0)
	_walk_to(_at(at.stand.hero), RUN * 0.8)
	for row: Array in [["reed", 480.0, 0.86], ["elf", 520.0, 0.82], ["priest", 380.0, 0.9]]:
		_near_by(_mate(row[0]), _at(at.stand[row[0]]), row[1])
		_send(row[0], at.stand[row[0]], RUN * float(row[2]))
	for id: String in folk:
		_looks[folk[id]] = _at(at.look[id])
	_look_to(at.see, 1.2)
	if not await _until(func() -> bool: return _road.is_empty() and world.party.mates.all(func(one: Fellow) -> bool: return not one.dashing()), 3.4, run):
		return
	for id: String in folk:
		_put(folk[id], _at(at.stand[id]))
	if not await _pass(0.5, run):
		return
	for line: Array in at.talk:
		match line[2] if line.size() > 2 else "":
			"turn":       # 토비가 뒤를 돌아봅니다. 아무도 없습니다
				moment = "turn"
				for way: Vector2 in [Vector2(0.4, -1.0), Vector2(-0.6, -1.0), Vector2(1.0, 0.2), Vector2(-0.3, 1.0)]:
					_looks[folk.priest] = way
					if not await _pass(0.34, run):
						return
				for id: String in ["hero", "reed", "elf"]:
					_looks[folk[id]] = _at(at.stand.priest) - _at(at.stand[id])
			"glare":      # 모루가 리드를 봅니다
				_looks[folk.hero] = _at(at.stand.reed) - _at(at.stand.hero)
			"trail":      # 에일라가 땅을 봅니다. 감자가 하나씩 서쪽으로 이어져 있습니다
				moment = "trail"
				for id: String in folk:
					_looks[folk[id]] = Vector2(-1.0, 0.2)
				_look_to(at.see_trail, 1.3)
				if not await _pass(0.7, run):
					return
			"back":
				_looks[folk.hero] = _at(at.stand.priest) - _at(at.stand.hero)
				_looks[folk.priest] = Vector2(-1.0, 0.1)
		if not await _say(line, run):
			return
	world.dialog.close()
	world._camp = _at(_rules.gone.camp)      # 적지 않으면, 바로 껐을 때 길을 건너뛰어 다음 싸움터에서 이어집니다
	_mark("gone")
	_close()


## 길에 하나씩 떨어진 감자(tools/art/potatoes.py).
func _draw_trail() -> void:
	for i in (_rules.gone.trail as Array).size():
		if not _picked.has(i):
			var at := _at(_rules.gone.trail[i])
			_trail.draw_rect(Rect2(at + Vector2(-6, -2), Vector2(14, 4)), Color(0.08, 0.03, 0.03, 0.4))
			_trail.draw_texture_rect_region(POTATO, Rect2(at + Vector2(-8, -11), Vector2(16, 12)), _potato(i))
			var x := fposmod(world.clock - i * float(WINK.next), WINK.lap) / float(WINK.sec)
			var arm := 2.0 * roundf(6.0 * sin(minf(x, 1.0) * PI))
			if arm > 0.0:
				var star := (at + Vector2(-4, -10)).round()
				for long: Vector2 in [Vector2(arm, 0), Vector2(0, arm)]:
					_trail.draw_rect(Rect2(star - long, long * 2.0 + Vector2(2, 2)), Color(1.0, 0.86, 0.5, 0.75))
					_trail.draw_rect(Rect2(star - (long / 4.0).round() * 2.0, (long / 4.0).round() * 4.0 + Vector2(2, 2)), Color.WHITE)


## i 째 감자의 그림.
func _potato(i: int) -> Rect2:
	return Rect2(i * 2 % (POTATO.get_width() / 16) * 16, 0, 16, 12)


# --- 3. 토비가 감자를 줍습니다 ---

## 길을 걷는 동안 토비가 가까운 감자로 비켜 가 줍습니다. 혼자 길을 따라가 버리지 않게, 주인공의 곁에 있는 것만 줍습니다.
func _glean(dt: float) -> void:
	var priest := _mate("priest")
	if priest == null:
		return
	if _spud.visible:      # 톡 튀어 올라 품에 안깁니다
		_spud_t += dt
		var x := minf(_spud_t / float(SPUDS.air), 1.0)
		var at := _spud_from.lerp(priest.position + Vector2(0, 3), x)
		_spud.position = at.round()
		_spud.offset = Vector2(0, -6.0 - 52.0 * x - 34.0 * 4.0 * x * (1.0 - x)).round()
		_spud.visible = x < 1.0
	var walking := beat == "" and _trail.visible and not world.over and not world.fighting and priest.following and priest.staged == ""
	if not walking and _astray:      # 줍던 도중에 싸움이나 장면이 시작됐습니다
		_astray = false
		priest.pull = Vector2.INF
	if not walking and beat != "bait":
		return
	var next := -1
	var least: float = SPUDS.see
	for i in (_rules.gone.trail as Array).size():
		var at := _at(_rules.gone.trail[i])
		var gap := Rules.span(at - priest.position)
		if not _picked.has(i) and gap < least and (not walking or Rules.span(at - world.hero.position) < SPUDS.leash):
			next = i
			least = gap
	if next >= 0 and least < (SPUDS.near if walking else SPUDS.aside):
		_pick(next)
		next = -1
	if not walking:
		return
	_astray = next >= 0
	priest.pull = (_at(_rules.gone.trail[next]) - priest.position).normalized() * float(SPUDS.pace) if _astray else Vector2.INF


func _pick(i: int) -> void:
	_picked[i] = true
	_count += 1
	_spud_from = _at(_rules.gone.trail[i])
	_spud_t = 0.0
	_spud.region_rect = _potato(i)
	_spud.visible = true
	Sound.play("pebbles", -13.0, 0.2)
	_trail.queue_redraw()
	if _count == int(SPUDS.talk):
		world.remarks.due("potatoes")


## 이어 할 때, 지나온 길의 감자는 이미 주운 것으로 칩니다.
func _sweep() -> void:
	_picked.clear()
	_count = 0
	_trail.queue_redraw()
	if not did("gone"):
		return
	var trail: Array = _rules.gone.trail
	var here := trail.size()
	if world.fight == 1 and not world._seen.has(1):      # 아직 골짜기로 가는 길입니다
		var least := INF
		for i in trail.size():
			var gap := world.hero.position.distance_to(_at(trail[i]))
			if gap < least:
				least = gap
				here = i
	for i in here:
		_picked[i] = true


# --- 4. 미끼 ---

func _bait() -> void:
	var rest := world.remarks.hand_over()      # 걸으며 나누던 말이 남았으면 골짜기로 들어서며 마저 합니다
	var run := _start("bait", true, false)
	var at: Dictionary = _rules.bait
	var lines: Dictionary = at.lines
	var hero := world.hero
	var reed := _mate("reed") as FellowReed
	var elf := _mate("elf")
	var priest := _mate("priest")
	var folk := {"hero": hero, "reed": reed, "elf": elf, "priest": priest}
	var thief: Rascal = _gang.thief
	var ledge := _ledge()
	var den := _at(at.den)
	_seats.clear()
	for foe in world.foes:
		if foe is Wolf and foe.alive():
			_seats[foe] = foe.position

	# 넷이 골짜기로 들어섭니다
	moment = "enter"
	for id: String in _gang:
		_stand(_gang[id], ledge[id], _at(at.enter.hero))
	_walk_to(_at(at.enter.hero), WALK * 1.2)
	for id: String in ["reed", "elf", "priest"]:
		_near_by(_mate(id), _at(at.enter[id]), 260.0)
		_send(id, at.enter[id], 235.0)
	for id: String in folk:
		_looks[folk[id]] = Vector2(0.35, -1.0)
	_look_to(at.see_enter, 1.4)
	if not await _until(func() -> bool: return world.speech.showing().is_empty(), 3.4, run):
		return
	for line: Array in rest:
		if not await _bubble(_who(line[0]), line[1], run):
			return
	if not await _pass(0.35, run):
		return

	# 바위턱 위에서 고블린이 자루를 흔듭니다. 소리가 먼저 들리고, 모두 올려다봅니다
	moment = "wave"
	_wave(ledge)
	if world.mist:
		world.mist.lamp(thief, at.clear.ledge)
	world.speech.clear()
	world.speech.call_out(thief, lines.here[1], 2.6, 29)
	if not await _pass(0.3, run, true):
		return
	for id: String in folk:
		_looks[folk[id]] = ledge.thief - _at(at.enter[id])
	_look_to(at.see_wave, 1.0)
	if not await _pass(2.3, run):
		return

	# 모루가 달려 나갑니다. 리드가 앞질러 막아섭니다
	moment = "spot"
	for id: String in folk:
		_put(folk[id], _at(at.enter[id]))
	_look_to(at.see_all, 0.8)
	world.speech.clear()
	if not await _pass(0.4, run, true):
		return
	world.speech.say(hero, lines.halt[1], 0.0, 1.8)
	if not await _pass(0.2, run):
		return
	_walk_to(_at(at.rush), RUN * 0.78)
	_send("reed", at.block, RUN * 1.32)
	_looks[reed] = _at(at.rush) - _at(at.block)
	if not await _until(func() -> bool: return _road.is_empty() and not reed.dashing(), 1.8, run):
		return
	moment = "stop"
	_put(hero, _at(at.rush))
	_put(reed, _at(at.block))
	_looks[hero] = _at(at.block) - _at(at.rush)
	reed.facing = (_at(at.rush) - _at(at.block)).normalized()
	_pose(reed, "stop", 0, 1)
	world.dust(reed.position, 5)
	Sound.play("roll", -9.0)
	for id: String in ["elf", "priest"]:
		_send(id, at.after[id], WALK)
	_look_to(at.see_stop, 0.9)
	if not await _bubble(reed, lines.wait[1], run, 2.3):
		return

	# 그 등 뒤에서 새총이 늑대굴의 어둠을 겨눕니다
	moment = "shot"
	for id: String in ["elf", "priest"]:
		_put(folk[id], _at(at.after[id]))
	var sling: Rascal = _gang.sling_a
	sling.look_at_spot(den)
	_pose(sling, "aim", 0, 6, 9.0)
	Sound.play("sling_pull", -3.0)
	if not await _pass(0.72, run, true):
		return
	_pose(sling, "aim", 6, 4, 7.0)
	Sound.play("sling_shot", 0.0)
	_giggle = -1.0
	_flap(false)
	for id: String in ["thief", "sling_b"]:      # 셋의 고개가 돌멩이를 따라갑니다
		_free(_gang[id])
		_gang[id].figure.position = Vector2.ZERO
		_gang[id].look_at_spot(den)
	_shot_from = sling.position + Vector2(-34, -64)
	_shot_sec = 0.62
	_shot_t = 0.0
	Sound.stop_music(0.5)
	if world.mist:
		world.mist.lamp(_den, at.clear.den)
	_look_to(at.see_den, 0.62)
	for id: String in ["hero", "elf", "priest"]:
		_looks[folk[id]] = den - folk[id].position
	if not await _pass(_shot_sec, run, true):
		return

	# 딱. 굴 안에서 되울리고, 아무 소리도 없습니다
	moment = "knock"
	_shot_t = -1.0
	_shot.queue_redraw()
	Sound.play("stone_hit", 1.0, 0.0)
	for echo: Array in [[0.26, -10.0], [0.28, -18.0]]:
		if not await _pass(echo[0], run, true):
			return
		Sound.play("stone_hit", echo[1], 0.0)
	if not await _pass(0.75, run):
		return

	# 어둠 속에 눈이 하나, 둘, 우르르 켜집니다
	moment = "lair"
	_stares.assign((at.eyes as Array).slice(0, _seats.size()).map(func(_eye: Array) -> float: return -1.0))
	for i in _stares.size():
		_stares[i] = 0.0
		if i in [0, 1, 3]:
			Sound.play("wolf_growl" if i < 3 else "wolf_snarl", [-9.0, -7.0, 0.0, -4.0][i], 0.1)
		if not await _pass([0.85, 0.6, 0.12][mini(i, 2)], run):
			return
	if not await _pass(0.45, run):
		return
	moment = "said"
	world.speech.clear()
	_look_to(at.see_said, 0.0)
	if not await _bubble(reed, lines.said[1], run, 1.9):
		return

	# 늑대가 쏟아져 나옵니다. 넷은 한데 모여 등을 맞대고, 리드가 칼을 뽑습니다
	moment = "pour"
	world.speech.clear()
	Sound.music(TENSE[0], TENSE[1], TENSE[2], 0.6)
	Sound.play("wolf_snarl", 0.0)
	_pour = 0.0
	_look_to(at.see_pour, 0.9)
	_free(reed)
	_walk_to(_at(at.back.hero), RUN)
	for id: String in ["reed", "elf", "priest"]:
		_send(id, at.back[id], RUN)
	for id: String in folk:
		_looks[folk[id]] = _at(at.back[id]) - _at(_rules.vale)
	if not await _until(func() -> bool: return _road.is_empty() and world.party.mates.all(func(one: Fellow) -> bool: return not one.dashing()), 1.4, run):
		return
	for id: String in folk:
		_put(folk[id], _at(at.back[id]))
	reed.facing = (_looks[reed] as Vector2).normalized()
	_pose(reed, "draw", 0, maxi(reed.figure.columns("draw"), 1), 13.0)
	reed.bare(true)
	Sound.play("blade_draw", -3.0)
	if not await _until(func() -> bool: return _pour > POUR + 0.2, POUR, run):
		return
	_pose(reed, "ready", 0, maxi(reed.figure.columns("ready"), 1), 6.0, 0)
	_pose(elf, "ready", 0, maxi(elf.figure.columns("ready"), 1), 6.0, 0)

	# 공평하답니다
	moment = "share"
	_ring()
	for id: String in _gang:
		_stand(_gang[id], ledge[id], _at(_rules.vale))
	_pose(thief, "tease", 0, 12, 11.0, 0)
	_look_to(at.see_fair, 0.9)
	if not await _bubble(thief, lines.share[1], run):
		return
	moment = "fair"
	_pose(_gang.sling_a, "laugh", 0, 8, 11.0, 0)
	_pose(_gang.sling_b, "laugh", 4, 4, 9.0, 0)
	_giggle = 0.0
	if not await _bubble(thief, lines.fair[1], run, 1.7):
		return
	moment = "unfair"
	_giggle = -1.0
	_look_to(at.see_end, 0.5)
	world.speech.clear()
	world.speech.call_out(hero, lines.unfair[1], 1.7, 33)
	if not await _pass(1.15, run):
		return
	_ring()
	_close()
	_perch()


## 고블린 셋이 턱 위에 설 자리. 표에 적으로 적혀 있으면 그 자리입니다.
func _ledge() -> Dictionary:
	var out := {}
	for id: String in GANG:
		out[id] = _at(_rules.bait.ledge[id])
	var left := GANG.keys()
	for foe in world.foes:
		for id: String in left:
			if foe is Goblin and foe.alive() and foe.kind == GANG[id]:
				out[id] = foe.position
				left.erase(id)
				break
	return out


## 하나는 폴짝대며 자루를 흔들고, 둘은 옆에서 뛰며 웃습니다.
func _wave(ledge: Dictionary) -> void:
	for id: String in _gang:
		_stand(_gang[id], ledge[id], _at(_rules.bait.enter.hero))
		_gang[id].facing = Vector2.DOWN
	_carry(_gang.thief)
	_flap(true)
	_pose(_gang.thief, "hurt", 0, 4, 9.0, 0)
	_pose(_gang.sling_a, "laugh", 0, 8, 11.0, 0)
	_pose(_gang.sling_b, "hop", 0, 8, 10.0, 0)
	_giggle = 0.5


## 굴 속의 눈과 날아가는 돌멩이.
func _mind_den(dt: float) -> void:
	if _waving:      # 자루를 흔들며 폴짝댑니다
		_gang.thief.figure.position.y = -roundf(absf(sin(world.clock * 8.5)) * 12.0)
	if _shot_t >= 0.0:
		_shot_t += dt
		_shot.queue_redraw()
	if _stares.is_empty():
		return
	for i in _stares.size():
		if _stares[i] >= 0.0:
			_stares[i] += dt
	_den.queue_redraw()


func _shut_den() -> void:
	_stares.clear()
	_shot_t = -1.0
	_pour = -1.0
	_den.queue_redraw()
	_shot.queue_redraw()
	if world.mist:
		world.mist.lamp(_den, 0.0)


## 어둠 속의 눈. 바위 앞에 그려 안개에도 바위에도 가리지 않습니다. 안쪽의 것일수록 작습니다.
func _draw_den() -> void:
	var blue: Color = Wolf.GLOW[false]
	for i in _stares.size():
		var t := _stares[i]
		if t < 0.0 or (t > 0.5 and fposmod(t + i * 0.7, 2.3) < 0.12):      # 이따금 깜박입니다
			continue
		var row: Array = _rules.bait.eyes[i]
		var rows: Array = EYE[0 if row[2] > 0.75 else 1]
		var apart := 6 if row[2] > 0.75 else 4      # 두 눈의 안쪽 끝에서 콧등까지
		var wide: int = rows.map(func(one: Array) -> int: return one[0] + one[1]).max()
		var tall := rows.size()
		for side: int in [-1, 1]:
			var left := func(from: int, many: int) -> float: return row[0] + (from - apart - wide if side < 0 else apart + wide - from - many)
			for ring: Array in [[6, 0.09], [3, 0.16]]:      # 둘레의 푸른 빛
				for k in range(-ring[0], tall + ring[0]):
					var broad := roundi((wide + ring[0] * 2) * sqrt(1.0 - pow((k + 0.5 - tall / 2.0) / (tall / 2.0 + ring[0]), 2.0)))
					_den.draw_rect(Rect2(left.call((wide - broad) / 2, broad), row[1] + k, broad, 1), Color(blue, ring[1]))
			for k in tall:
				if t < 0.14 and k != tall / 2:      # 가늘게 뜨기 시작합니다
					continue
				_den.draw_rect(Rect2(left.call(rows[k][0], rows[k][1]), row[1] + k, rows[k][1], 1), blue if k == 0 else blue.lightened(0.5))
			_den.draw_rect(Rect2(left.call(rows[tall / 2][0] + 2, 2), row[1] + tall / 2, 2, 1), Color.WHITE)


## 새총이 쏜 돌멩이. 살짝 솟았다가 굴의 어둠으로 빨려 들어갑니다.
func _draw_shot() -> void:
	if _shot_t >= 0.0:
		_draw_stone(_shot, _shot_from, _at(_rules.bait.mouth), 46.0, _shot_t, _shot_sec)


## from 에서 to 로 sec 초에 날아가는 돌멩이의 t 초째 모습을 on 에 그립니다. high 는 가운데가 솟는 높이입니다.
func _draw_stone(on: Node2D, from: Vector2, to: Vector2, high: float, t: float, sec: float) -> void:
	for i in 6:      # 지나온 자취가 뒤에 남습니다
		var x := clampf(t / sec - i * 0.028, 0.0, 1.0)
		var at := from.lerp(to, x) + Vector2(0, -high * 4.0 * x * (1.0 - x)) - on.position
		at = (at / 2.0).round() * 2.0
		if i == 0:
			on.draw_rect(Rect2(at - Vector2(7, 5), Vector2(14, 10)), Color("2c2733"))
			on.draw_rect(Rect2(at - Vector2(5, 7), Vector2(10, 14)), Color("2c2733"))
			on.draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), Color("8f8796"))
			on.draw_rect(Rect2(at - Vector2(4, 4), Vector2(4, 4)), Color("d8d2dc"))
		else:
			on.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(1.0, 0.98, 0.9, 0.42 - 0.07 * i))


## 늑대가 굴에서 하나씩 뛰어나와, 넷을 멀찍이 돌아 저마다의 자리로 둘러섭니다. 멀리 도는 늑대일수록 빨리 달려 거의 함께 닿습니다.
func _pour_out(dt: float) -> void:
	_pour += dt
	var i := 0
	for wolf: Wolf in _seats:
		var since := _pour - EACH * i
		if since >= 0.0 and wolf.shut:
			var here := _at(_rules.bait.den) + Vector2(0, 2)
			var road: Array[Vector2] = [_at(_rules.bait.out)]
			road.append_array(world.way_to(road[0], _seats[wolf], _at(_rules.vale), WIDE))
			var far := 0.0
			var last := here
			for spot in road:
				far += last.distance_to(spot)
				last = spot
			wolf.position = here
			wolf.facing = Vector2.DOWN
			wolf.shut = false
			wolf.march = road
			wolf.march_pace = far / (POUR - EACH * i)
			if i < _stares.size():
				_stares[i] = -1.0
		if since >= 0.0:
			wolf.modulate = Color(0.16, 0.16, 0.22).lerp(Color.WHITE, smoothstep(0.05, 0.42, since))      # 어둠에서 나옵니다
			wolf.figure.outline(since > 0.34)
			if wolf.march.is_empty():
				wolf.facing = (_at(_rules.vale) - wolf.position).normalized()
		i += 1


## 늑대를 저마다의 자리에 둘러세웁니다. 장면을 넘겼어도 싸움은 늘 같은 모습에서 시작합니다.
func _ring() -> void:
	_shut_den()
	for wolf: Wolf in _seats:
		wolf.march.clear()
		wolf.modulate = Color.WHITE
		wolf.figure.outline()
		wolf.position = _seats[wolf]
		wolf.facing = (_at(_rules.vale) - wolf.position).normalized()
		if wolf.shut:
			wolf.shut = false


## 싸우는 동안의 고블린 셋. 표에 적으로 적혀 있으면 같은 자리에 선 진짜 적으로 바뀌고, 없으면 턱 위에 남아 낄낄대며 구경합니다.
func _perch() -> void:
	var ledge := _ledge()
	_leave()
	var real := world.foes.filter(func(foe: Bandit) -> bool: return foe is Goblin)
	for foe: Goblin in real:
		foe.away = false
		if foe.knife():
			_carry(foe)
		elif world.mist:      # 턱 위에서 쏘는 둘은 어디서 쏘는지 보여야 합니다
			world.mist.lamp(foe, GAWK)
	if not real.is_empty():
		return
	for id: String in _gang:
		_stand(_gang[id], ledge[id], _at(_rules.vale))
	_carry(_gang.thief)
	_pose(_gang.thief, "tease", 0, 12, 11.0, 0)
	_pose(_gang.sling_a, "laugh", 0, 8, 11.0, 0)
	_pose(_gang.sling_b, "laugh", 4, 4, 9.0, 0)
	if world.mist:
		world.mist.lamp(_gang.thief, GAWK)


# --- 5. 뚝 끊긴 웃음 ---

func _hushed() -> void:
	var run := _start("hushed", false)
	var at: Dictionary = _rules.hushed
	var folk := {"hero": world.hero, "reed": _mate("reed"), "elf": _mate("elf"), "priest": _mate("priest")}
	var thief: Rascal = _gang.thief
	moment = "still"
	_take_over()
	if not await _pass(1.1, run):      # 마지막 늑대가 물러나는 것까지 봅니다
		return

	# 고블린들이 턱 위에서 낄낄대다가 북쪽 숲으로 달아납니다
	moment = "laugh"
	world.ending.open()
	world.hero.douse()
	if not await _gather(_at(at.stand.hero), at.see_laugh, run):
		return
	_near_by(world.hero, _at(at.stand.hero), 430.0)
	_walk_to(_at(at.stand.hero), RUN * 0.8)
	for row: Array in [["reed", 480.0, 0.86], ["elf", 520.0, 0.82], ["priest", 380.0, 0.9]]:
		_near_by(_mate(row[0]), _at(at.stand[row[0]]), row[1])
		_send(row[0], at.stand[row[0]], RUN * float(row[2]))
	for id: String in folk:
		_looks[folk[id]] = thief.position - _at(at.stand[id])
	if world.mist:
		world.mist.lamp(thief, _rules.bait.clear.ledge)
	_pose(thief, "tease", 0, 12, 11.0, 0)
	_pose(_gang.sling_a, "laugh", 0, 8, 11.0, 0)
	_pose(_gang.sling_b, "laugh", 4, 4, 9.0, 0)
	Sound.loop("goblin_laughs", -5.0, LANE)
	_laughing = true
	_look_to(at.see_laugh, 1.2)
	if not await _pass(2.0, run):
		return
	moment = "run"
	var late := 0
	for id: String in ["sling_b", "thief", "sling_a"]:
		_flee(_gang[id], late)
		late += 1
	_look_to(at.see_run, 1.7)
	if not await _until(func() -> bool: return thief.position.x > world.shown().end.x + 40.0 or not thief.visible, 4.2, run):
		return

	# 보이지 않게 된 뒤에도 웃음소리가 이어집니다. 넷이 그쪽으로 걸음을 옮깁니다
	moment = "after"
	if world.mist:
		world.mist.lamp(thief, 0.0)
	for id: String in folk:
		_put(folk[id], _at(at.stand[id]))
		_looks[folk[id]] = Vector2(1.0, -0.35)
	_look_to(at.see, 1.2)
	if not await _pass(0.75, run):
		return
	_walk_to(_at(at.stand.hero) + _at(at.on), WALK)
	for id: String in ["reed", "elf", "priest"]:
		_mate(id).dash(_at(at.stand[id]) + _at(at.on), WALK)
	if not await _pass(0.72, run):
		return

	# 뚝 끊깁니다. 곡도 바람도, 떨어지던 잎도 멈춥니다. 넷은 걷던 발을 든 채 굳습니다
	moment = "cut"
	_leave()
	Sound.stop_loop(0.0, LANE)
	Sound.stop_music(0.0)
	_hush = true
	_breathe(0.0, 0.0)
	_road.clear()
	for id: String in folk:
		if id != "hero":
			(folk[id] as Fellow)._detour.clear()
		var now: Array = (folk[id].get("figure") as Figure).shown
		_pose(folk[id], now[0], now[2], 1)
	if not await _pass(0.55, run, true):
		return
	for id: String in folk:
		_free(folk[id])
	if not await _pass(0.95, run, true):
		return
	moment = "hush"
	for line: Array in at.talk:
		match line[2] if line.size() > 2 else "":
			"hark":       # 에일라가 고개를 들고 귀를 기울입니다
				_looks[folk.elf] = Vector2(0.5, -1.0)
				_looks[folk.priest] = folk.elf.position - folk.priest.position
			"reed":       # 옅은 바람이 돌아옵니다
				Sound.loop("wind_hush", -25.0, LANE)
				_breathe(3.0)
				for id: String in ["hero", "elf", "priest"]:
					_looks[folk[id]] = folk.reed.position - folk[id].position
			"warm":
				_looks[folk.hero] = Vector2(1.0, -0.35)
				for id: String in ["reed", "elf", "priest"]:
					_looks[folk[id]] = folk.hero.position - folk[id].position
		if not await _say(line, run):
			return
	world.dialog.close()
	world._camp = _at(_rules.hushed.camp)
	_mark("hushed")
	_close()


## 싸우던 고블린을 그 자리에서, 그 자세 그대로 이야기 속의 고블린으로 바꿉니다. 남아 있으면 싸움이 끝나지 않은 것으로 칩니다.
func _take_over() -> void:
	var real := world.foes.filter(func(foe: Bandit) -> bool: return foe is Goblin)
	if real.is_empty():
		if not _gang.thief.visible:
			_perch()
		return
	var ledge := {}
	for id: String in GANG:
		ledge[id] = _at(_rules.bait.ledge[id])
	var left := GANG.keys()
	var last := {}
	_leave()
	for foe: Goblin in real:
		for id: String in left:
			if foe.kind == GANG[id]:
				if foe.alive():
					ledge[id] = foe.position
					last[id] = [foe.figure.shown[0], foe.figure.shown[2], foe.facing]
				left.erase(id)
				break
		world.remove(foe)
	for id: String in _gang:
		_stand(_gang[id], ledge[id], world.hero.position)
		if last.has(id) and last[id][0] != "":
			_gang[id].facing = last[id][2]
			_pose(_gang[id], last[id][0], last[id][1])
	_carry(_gang.thief)


## 북쪽 숲으로 달아납니다. 턱 위에서는 정해 둔 길로, 아래로 내려와 있었으면 길을 찾아 갑니다.
func _flee(one: Rascal, late: int) -> void:
	var road: Array[Vector2] = []
	road.assign((_rules.hushed.run as Array).map(Fight._point))
	_free(one)
	if world.open_line(one.position, road[0]) or one.position.distance_to(_at(_rules.bait.ledge.thief)) < 160.0:
		one.tread(road, HASTE * (1.0 - 0.05 * late), func() -> void: one.visible = false)
	else:
		one.walk(road[-1], HASTE * 1.15, func() -> void: one.visible = false)
	Sound.play("goblin_hop", -9.0)


## 조용하던 숲에 맵의 곡이 돌아옵니다.
func _unhush() -> void:
	if _hush:
		_hush = false
		Sound.stop_loop(5.0, LANE)
		world.play_map_music()


## 바람에 떠다니는 것들을 sec 초에 걸쳐 다시 움직이게 합니다. to 가 0 이면 그 자리에 멈춥니다.
func _breathe(sec: float, to := 1.0) -> void:
	if _stir:
		_stir.kill()
	if world.breeze == null:
		return
	if sec <= 0.0:
		world.breeze.pace = to
		return
	_stir = create_tween()
	_stir.tween_property(world.breeze, "pace", to, sec)


# --- 6. 거울 못 ---

func _behold() -> void:
	var run := _start("pond", false, false)
	afar = true
	var at: Dictionary = _rules.pond
	var here := world.view()
	world.ending.open()
	for id: String in ["hero", "reed", "elf", "priest"]:
		_looks[_who(id)] = _at(at.see) - _who(id).position
	_unhush()
	moment = "sweep"
	_look_to(at.see, at.sweep)
	if not await _pass(at.sweep + at.rest, run):
		return
	if not _skip:      # 다 봤으면 천천히 돌아옵니다. 눌러서 끝냈으면 바로 걸을 수 있게 합니다
		moment = "back"
		_view(here, 1.0, at.back)
		if not await _pass(at.back, run):
			return
	_mark("pond")
	_close()


## 못을 보는 동안에는 공격이 아닌 아무 키나 듣습니다. 걸어오며 누르고 있던 키는 치지 않습니다.
func _input(event: InputEvent) -> void:
	if beat == "pond" and event.is_pressed() and not event.is_echo():
		press()
