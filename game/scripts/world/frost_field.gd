extends Stage
## 서리 싸움터(맵 frost_field)에만 있는 일입니다: 북쪽 길의 셋째 날. 차례로 엎드리는 넷, 텅 빈 투구를 두드리는 리드, 마침내 붙는 토비의 불,
## 그리고 밤: 플레이어가 직접 쏘는 활, 떨어진 투구를 더듬어 주워 쓰고 모닥불을 쬐러 오는 갑옷입니다.
## 대사와 사람의 자리와 차례는 tools/art/frost_story.py 의 표에 있고, 여기에는 표로 적을 수 없는 것만 둡니다.

## 차례로 엎드리는 [사람, 다음 사람까지의 초, 소리, dB]. 리드는 잠깐 서서 보다가 마지못해 엎드립니다
const DROPS := [["priest", 0.20, "sack_drop", -4.0], ["hero", 0.14, "fall", -13.0], ["elf", 0.95, "cloth_wipe", -9.0], ["reed", 0.6, "cloth_wipe", -8.0]]
const RAPS := [3, 6]                   # 주먹이 투구에 닿는 장(reed/knock)
const FIST := Vector2(63, -166)        # 그 장에서 주먹의 자리(발에서)
const CLICKS := [2, 6]                 # 부싯돌이 부딪는 장(priest/flint)
const STRIKE := Vector2(-14, -66)      # 부싯돌이 부딪는 자리(발에서)
const FROST := [Color(0.97, 0.99, 1.0), Color(0.78, 0.88, 1.0), Color(1.0, 1.0, 1.0)]
const BESIDE := Vector2(40, 8)         # 엎드린 모루의 곁에 대검이 눕는 자리(발에서 자루 끝까지)
## 여기서 직접 시키는 몸짓. 틀이 쓰기 조금 전에 뒤에서 읽어 둡니다(rehearsal.gd). 나머지는 표에서 저절로 찾습니다.
const SHEETS := {"drop": ["priest/prone", "hero_bare/prone", "elf/prone", "reed/prone"], "knock": ["reed/knock"], "hush_flint": ["priest/flint"], "cheer": ["priest/cheer"],
	"bow": ["hero_bare/bow"], "shoot": ["armour_spear/refit"], "refit": ["armour_spear/walk_askew"], "pass": ["armour_spear/warm"], "warm": ["armour_spear/puzzled"], "aghast": ["priest/sorry"],
	"bar": ["hero_great/overhead", "hero_great/slam"], "kindle": ["armour_shield/walk", "armour_spear/walk"],
	"stoke": ["priest/toss", "armour_chief/walk"], "palm": ["priest/letter", "priest/pray", "hero_bare/pray", "elf/pray"],
	"rummage": ["priest/sorry", "priest/umbrella", "priest/letters", "reed/umbrella", "reed/letters"],
	"beaten": ["armour_chief/kneel", "armour_chief/warm", "armour_shield/warm", "armour_spear/warm"], "song": ["armour_chief/crumble", "armour_shield/crumble", "armour_spear/crumble"], "settled": ["priest/letter", "priest/wipe"]}

# 활 연습. 조준점은 투구의 위아래로 오르내리고, 떼는 순간에 가리키던 데로 날아갑니다
const PULL := 0.62                     # 활을 다 당기기까지
const TIP := Vector2(56, -125)         # 화살이 떠나는 자리(발에서)
const FACE := -152.0                   # 갑옷의 투구의 높이(발에서)
const SWAY := 64.0                     # 조준점이 오르내리는 폭
const EASY := [[1.9, 25.0], [2.5, 27.0], [3.2, 34.0]]      # [한 번 오르내리는 시간, 맞은 것으로 치는 폭]. 빗나갈 때마다 다음 줄로 넘어가 느리고 너그러워집니다
const TREMBLE := 3.0                   # 이보다 오래 쥐고 있으면 손이 떨립니다
const FLIGHT := 0.26                   # 화살이 투구까지 날아가는 시간
const GOLD := Color("ffd27a")
const LIT := Color("fffbe6")
const DARK := Color("3a2a18")

# 투구를 주워 쓰는 갑옷 [장, 초]. 허리를 굽혀 두어 번 더듬다가, 쥐고, 들어 올려, 비뚜름하게 씁니다
const REFIT := [[0, 0.55], [1, 0.20], [2, 0.24], [3, 0.34], [4, 0.24], [5, 0.34], [4, 0.22], [3, 0.30], [4, 0.20], [5, 0.22], [6, 0.36], [7, 0.16], [8, 0.16], [9, 0.22], [10, 0.22], [11, 0.44], [12, 0.24], [13, 0.34], [14, 0.18], [15, 0.18], [16, 0.7]]
const CLINKS := {3: ["pebbles", -15.0], 6: ["lid_bang", -11.0], 12: ["helm_knock", -7.0]}      # 그 장이 처음 보일 때의 소리
const PACE := 66.0                     # 그 갑옷이 걷는 빠르기
const PUZZLE := 0.30                   # 제 손과 꺼진 불을 번갈아 보는 그림의 한 장

# 화로에 불을 붙이는 대검(그림은 hero_great)
const HIGH := 10                       # 머리 위로 치켜든 장(overhead)
const DOWN := [1, 5, 10]               # 내려치는 장(slam): 처음, 장작에 닿는 장, 끝
## 벽의 틈 밖에서 몰려오는 갑옷들 [종류, 틈에서 떨어진 거리, 옆으로 비킨 거리, 빠르기]
const CROWD := [["armour_spear", 360.0, -60.0, 80.0], ["armour_shield", 440.0, -150.0, 74.0], ["armour_shield", 410.0, 50.0, 72.0], ["armour_spear", 550.0, -20.0, 84.0], ["armour_shield", 600.0, -120.0, 78.0], ["armour_shield", 530.0, 130.0, 76.0], ["armour_spear", 680.0, 60.0, 88.0], ["armour_shield", 750.0, -50.0, 84.0]]
const WEST := 0                        # 틈의 차례(맵 json 의 chapel 의 gaps)
const NORTH := 1
# 첫째 틈: 토비가 뒤지는 짐
const DIG := [[5, 0.13], [6, 0.17], [4, 0.07], [7, 0.12], [4, 0.05]]      # 짐 뒤에서 머리를 박았다가 드는 [priest/sorry 의 장, 초]. HEAVE 장에서 하나씩 날아 나옵니다
const HEAVE := 7
const PROPS := "res://assets/props/%s.png"
const ICONS := "res://assets/ui/%s.png"
## 고개를 들 때마다 날아 나오는 것들 [[그림, 땅에 닿는 점, 떨어지는 자리(짐에서 잰), 높이, 초, 바퀴, 소리, 크기], ...]
const HEAP := [
	[[PROPS % "bowl_wood", Vector2(15, 15), Vector2(-40, 84), 90.0, 0.50, -1.5, "knock", -9.0], [PROPS % "spoon_down", Vector2(12, 22), Vector2(-76, 98), 120.0, 0.60, -2.5, "pebble_hit", -14.0]],
	[[PROPS % "hang_pan", Vector2(14, 48), Vector2(92, 66), 96.0, 0.52, 1.5, "pot_clang", -9.0]],
	[[PROPS % "umbrella_a", Vector2(5, 90), Vector2(-236, -8), 130.0, 0.66, -2.0, "blade_stick", -7.0]],
	[[ICONS % "icon_shoes", Vector2(21, 38), Vector2(34, 104), 84.0, 0.50, 1.0, "pebble_hit", -10.0], [PROPS % "hang_pot", Vector2(14, 25), Vector2(128, 24), 110.0, 0.58, 1.5, "lid_bang", -11.0]],
	[[PROPS % "letters", Vector2(19, 25), Vector2(-127, -22), 92.0, 0.52, -1.0, "page_turn", -5.0]],
]
const PLANTED := 4      # HEAP 을 차례대로 셀 때, 리드의 곁에 와 꽂히는 우산과
const BUNDLE := 7       # 편지 뭉치의 차례
const PLANK := Rect2(309, 53, 31, 24)      # 부서진 문의 그림에서 떼어 쓰는 나뭇조각
const POINT := 3                       # 팔을 앞으로 뻗은 장(priest/toss)
const PALM := 0.10                     # 손바닥만 해진 불
const AJAR := 0.35                     # 대장과의 싸움이 시작될 때의 불(frost_night.py 의 warlord 의 start)
const EYES := 0.55                     # 대장의 눈빛. 크게 그리는 몸이라 이보다 밝으면 투구가 빛에 묻힙니다
const PLANTED_AT := Vector2(-62, -6)     # 대장이 이쪽을 보고 찍은 도끼 자루의 끝(발에서)
## 문밖의 길 양옆에 늘어서는 자리(문에서)
const GUARD := [Vector2(-178, 146), Vector2(182, 150), Vector2(-296, 200), Vector2(300, 196), Vector2(-414, 154), Vector2(420, 160), Vector2(-530, 208), Vector2(536, 204)]
const LAND := Vector2(-58, 56)      # 편지를 낚아챈 토비가 내려서는 자리(리드에게서)
# 해돋이
const EMBER := 0.2                     # 날이 밝을 때 남아 있는 작은 불
const COOL := 7.0                      # 밤새 달아올랐던 대검이 식는 시간
const EAST := Vector2.RIGHT
## 해가 뜰 때까지도 불을 쬐러 걸어 들어오는 갑옷들(CROWD 의 차례) [멈춰 서는 자리(불에서), 걸어온 쪽, 틈에서 거기까지의 거리]. 서쪽 틈으로 셋, 북쪽 틈으로 둘, 부서진 문으로 셋입니다. 틈을 막 들어설 때부터 보입니다
const GATHER := [[Vector2(-590, -46), Vector2(-1, 0.1), 900.0], [Vector2(-470, 118), Vector2(-1, -0.04), 900.0], [Vector2(-700, 84), Vector2(-1, 0), 900.0], [Vector2(470, -262), Vector2(0.40, -0.92), 290.0], [Vector2(558, -392), Vector2(0.24, -0.97), 150.0], [Vector2(-96, 252), Vector2(0.1, 1), 900.0], [Vector2(172, 296), Vector2(-0.4, 0.92), 900.0], [Vector2(404, 206), Vector2(-0.68, 0.73), 900.0]]
const TRUDGE := 62.0                   # 그 갑옷들이 걷는 빠르기
const SWEEP := 640.0                   # 햇빛의 선이 1초에 가는 거리
const LEAD := 720.0                    # 그 선이 해에서 이만큼 뒤에서 떠납니다
const CRASH := 980.0                   # 무너지는 물결이 1초에 번지는 거리

## 손으로 하는 놀이가 나오는 동안 그 이름: "bow" 활, "light" 화로에 불 붙이기. 아니면 "" 입니다.
var mode := ""
var _rules := {}                       # 맵 json 의 town 의 night(frost_story.py 의 NIGHT)
var _blade: Prop                       # 바닥에 누운 대검
var _aim := 0.0                        # 조준점이 투구의 가운데에서 벗어난 만큼(아래가 +)
var _drawn := 0.0                      # 활을 당긴 정도 0~1
var _slack := 25.0
var _pressed := false                  # 이번 화살을 위해 새로 누른 것인지. 앞의 말을 넘기던 손은 세지 않습니다
## 활을 당기기를 기다리는 중인지(시험의 손이 봅니다).
var asking := false
var _ring := Node2D.new()              # 조준점
var _bolts: Array[Dictionary] = []     # 쏜 화살들
var _guest: Husk                       # 투구를 맞은 갑옷
var _suit: Host.Suit                   # 그 갑옷이 줄에서 차지하던 자리(Host.lend)
var _chief: Husk                       # 문을 부수고 들어서는 대장
var _dim := -1.0                       # 이야기가 붙잡아 둔 화로의 온기. 음수면 싸움의 값을 따릅니다
var _crowd: Array[Husk] = []           # 화로의 불빛을 보고 몰려오는 갑옷들
var _flung: Array[Flung] = []          # 짐에서 날아 나온 것들(HEAP 의 차례대로)
var _brolly: Flung                     # 둘째 우산. 짐에 비죽 꽂혀 있습니다
var _dug := 0                          # 고개를 몇 번 들었는지
var _poured := false                   # W 를 눌러 대검의 불을 풀었는지
var _dawn := Sunrise.new()             # 색유리와 바닥의 빛, 들판을 쓸고 가는 햇빛
var _song := 0.0                       # 해돋이의 곡이 흐른 시간. 장면의 일들이 이 곡의 큰 자리에 맞춰 일어납니다
var _puzzled := -1.0                   # 제 손과 꺼진 불을 번갈아 보기 시작한 뒤의 시간. 음수면 아닙니다


func setup() -> void:
	_rules = world._data.town.night
	_blade = Prop.new()
	_blade.setup("great_flat", Vector2.ZERO, false)
	_blade.visible = false
	world.people_layer().add_child(_blade)
	_guest = _husk("armour_spear")
	_chief = _husk("armour_chief")
	for row: Array in CROWD:
		_crowd.append(_husk(row[0]))
	_dawn.setup(world)
	world.host.sank.connect(func(at: Vector2) -> void: _dawn.breathe(at))
	_ring.draw.connect(_draw_ring)
	_ring.visible = false
	world.add_child(_ring)


## 이야기에 나올 갑옷 한 벌을 만들어 감춰 둡니다.
func _husk(kind: String) -> Husk:
	var one := Husk.new()
	one.visible = false
	world.people_layer().add_child(one)
	one.setup(world, kind)
	return one


func enter() -> void:
	halt()
	mode = ""
	_dismiss()
	asking = false
	_blade.visible = false
	_ring.visible = false
	_guest.visible = false
	_puzzled = -1.0
	for bolt in _bolts:
		bolt.node.queue_free()
	_bolts.clear()
	world.host.recall()
	_suit = null
	_dawn.clear()
	world.vista.tilt = 0.0
	if town.did("sunrise"):
		_settled()
		return
	if town.did("bow"):
		_behead()
	if town.did("guest"):      # 꺼진 모닥불 앞에 서 있다가, 마당의 싸움에서 맨 먼저 덤빕니다
		_guest.position = Fight._point(_rules.warm)
		_guest.shade = 1.0
		_guest.lit = 1.0
		_guest.pose("puzzled", 0)
		_stand_by()
		world.host.face(_guest.position)
		world.host.kindle(1.0)


func key(action: String) -> bool:
	if mode == "bow" and action == "attack":
		_pressed = true      # 얼마나 누르고 있는지와 떼는 순간은 _draw_bow 가 봅니다
		return true
	if mode == "light" and action == "skill_1":
		_poured = true
		return true
	return false


func finished(id: String) -> void:
	if not id in ["sunrise", "leave"]:
		_dismiss(0.8 if id == "gap3" else 0.0)


func step(dt: float) -> void:
	if town.playing != "":
		world.hero.douse()      # 싸움에서 타던 대검의 불을 거둡니다. 장면 동안에는 불이 줄지 않아, 그대로 두면 내내 타고 있습니다
	if town.playing == "sunrise":      # 물결 사이의 틈에서는 달아오른 열이 다음 싸움으로 이어지고, 다 끝난 아침에는 식습니다
		world.hero.heat = maxf(0.0, world.hero.heat - dt / COOL)
	_song += dt
	_dawn.step(dt)
	_fly(dt)
	if _suit and _guest.visible == _suit.gone:      # 싸움이 불러냈거나, 그 싸움을 다시 합니다
		_guest.visible = not _suit.gone
	for one: Husk in [_guest, _chief] + _crowd:
		if one.visible:
			one.step(dt)
	if _chief.visible and world.fighting:      # 싸울 대장이 그 자리에 나왔습니다
		_chief.visible = false
	if _dim >= 0.0:
		world.hearth.warmth = _dim
	for one in _flung:
		one.step(dt)
	if _puzzled >= 0.0:
		_puzzled += dt
		_guest.pose("puzzled", int(_puzzled / PUZZLE) % 8)


func act(what: String, run: int) -> bool:
	if what.begins_with("beat "):      # 곡의 그 자리까지 기다립니다
		var at := float(what.trim_prefix("beat "))
		return await town.until(func() -> bool: return _song >= at, 60.0, run)
	match what:
		"drop": return await _drop(run)
		"knock": return await _knock(run)
		"up": return await _up(run)
		"hush_flint": hold_frame("priest", "flint", 0)
		"flint": return await _flint(run)
		"cheer": _cheer()
		"bow": hold_frame("hero", "bow", 0)
		"shoot": return await _shoot(run)
		"refit": return await _refit(run)
		"pass": return await _pass(run)
		"warm": return await _warm(run)
		"aghast": return await play_frames("priest", "sorry", [0, 1, 2], 0.09, run)
		"wake": _wake()
		"bar": world.hearth.swing("shut")
		"kindle": return await _kindle(run)
		"march": _march(WEST, 0.0)
		"near": _march(WEST, 340.0)
		"north": _march(NORTH, 300.0)
		"rummage": _rummage()
		"pick": return await _pick(run)
		"second": _second()
		"pop": _pop()
		"swap": return await _swap(run)
		"offer": hold_frame("reed", "letters", 6)
		"snatch": _snatch()
		"ashamed": _ashamed()
		"lift": hold_frame("priest", "letters", 8)
		"tidy": _tidy()
		"stoke": return await _stoke(run)
		"point": _point()
		"palm":
			_dim = PALM
			hold_frame("priest", "letter", 0)      # 짐은 리드의 곁에 내려놓았습니다
		"unfold": return await play_frames("priest", "letter", [0, 1, 2, 3, 4, 5, 6, 7], 0.13, run)
		"fold": return await play_frames("priest", "letter", [6, 5, 4, 3, 2, 1, 0], 0.10, run)
		"pray": return await _pray(run)
		"amen": _amen()
		"bang": world.hearth.batter()
		"breach": _breach()
		"summon": return await _summon(run)
		"beaten": _beaten()
		"kneel": return await _kneel(run)
		"song": _hear()
		"glass": later().tween_property(_dawn, "pane", 1.0, 4.4)
		"spill": _spill()
		"hush": _hush()
		"greet": return await _greet(run)
		"rise": _rise()
		"one": _let_go(0)
		"two": _let_go(1)
		"all": _collapse()
		"gone": _emptied()
		"lay": return await _lay(run)
		"settled": _settled()
		"together":
			_settled()
			hold_frame("priest", "letter", 0)
		"reread": return await play_frames("priest", "letter", [0, 1, 2, 3, 4, 5, 6, 7], 0.17, run)
		"wipe": return await play_frames("priest", "wipe", [0, 1, 2, 3, 4, 5, 6, 7], 0.12, run)
		"dab": _dab()
		"beam":
			halt()
			return await play_frames("priest", "wipe", [8, 9, 10, 11], 0.14, run)
		_: push_error("서리 싸움터에 없는 일: " + what)
	return true


# --- 2. 계세요? ---

## 토비부터 차례로 납작 엎드립니다.
func _drop(run: int) -> bool:
	world.dialog.close()
	for row: Array in DROPS:
		var one := town.who(row[0])
		one.facing = Vector2.UP
		if one == world.hero:
			_blade.position = one.position + BESIDE
			_blade.visible = world.hero.held == "great"
			if _blade.visible:
				Sound.play("chief_drop", -9.0, 0.0)
			world.hero.sheathe()
		town.act_out(row[0], "prone")
		Sound.play(row[2], row[3], 0.08)
		if row[0] == "priest":
			world.shake(5.0)
		if not await town.wait(row[1], run, true):
			return false
	return true


## 모루와 에일라가 일어납니다. 모루는 내려놓은 것을 다시 듭니다.
func _up(run: int) -> bool:
	world.dialog.close()
	town.act_out("elf", "-prone")
	if not await play_frames("hero", "prone", range(8, -1, -1), Town.UNDO / 9.0, run):
		return false
	fade_out(world.hero)
	_blade.visible = false
	town.act_out("hero", "")
	world.hero.wield(world.hero.sheathed if world.hero.sheathed != "" else "sword")
	fade_in(world.hero)
	return true


## 텅, 텅. 두드릴 때마다 텅 빈 갑옷이 잘게 떨리고, 투구에 앉은 서리가 떨어집니다.
func _knock(run: int) -> bool:
	world.dialog.close()
	var reed: Traveler = town.folk.reed
	for frame in 9:
		hold_frame("reed", "knock", frame)
		var hits := frame in RAPS
		if hits:
			var at := reed.position + FIST
			Sound.play("helm_knock", 1.0, 0.02)
			world.host.rap(at + Vector2(16, 166))
			world.splash(at + Vector2(14, 0), Vector2(0.4, 1), 9, 0.42, FROST)
		if not await town.wait(0.24 if hits else 0.10, run, true):
			return false
	town.act_out("reed", "")
	return true


# --- 4. 예배당의 마당 ---

## 딱. 딱. 화르륵. 늘 붙지 않던 토비의 부싯돌에 마침내 불이 붙습니다.
func _flint(run: int) -> bool:
	world.dialog.close()
	var toby: Traveler = town.folk.priest
	for strike: int in CLICKS:
		for frame in range(strike - 2, strike + 1):
			hold_frame("priest", "flint", frame)
			if not await town.wait(0.11, run, true):
				return false
		Sound.play("pebbles", -2.0, 0.05)
		world.sparks(toby.position + STRIKE, Vector2(-0.6, 1), 10, 0.6)
		if strike == CLICKS[0] and not await town.wait(0.85, run, true):
			return false
	hold_frame("priest", "flint", 7)
	town.happen({"camp": {"fire": [0.14, 0.25]}}, run)      # 작은 불씨가 하나 앉습니다
	if not await town.wait(1.15, run, true):
		return false
	Sound.play("fire_rush", -5.0, 0.0)
	town.happen({"camp": {"fire": [1.25, 0.14]}}, run)
	later(town.camp).tween_callback(town.camp.burn.bind(0.85, 1.6)).set_delay(0.35)
	for i in 26:
		world.ember(town.camp.position + Vector2(randf_range(-24, 24), randf_range(-26, 0)), Vector2(randf_range(-120, 120), randf_range(-300, -60)))
	return await town.wait(0.55, run, true)


## 두 손을 치켜들고 제자리에서 폴짝폴짝 뜁니다.
func _cheer() -> void:
	var toby: Traveler = town.folk.priest
	toby.facing = Vector2.DOWN
	town.act_out("priest", "cheer")
	toby.glee = 1.0


# --- 5. 활 연습 ---

## 플레이어가 직접 쏩니다. 공격 키를 누르고 있으면 당기고, 떼면 날아갑니다. 투구를 맞힐 때까지 하고, 빗나갈 때마다 쉬워집니다.
func _shoot(run: int) -> bool:
	world.dialog.close()
	var missed := 0
	_pressed = false
	while true:
		mode = "bow"
		_slack = EASY[mini(missed, EASY.size() - 1)][1]
		if not await _draw_bow(EASY[mini(missed, EASY.size() - 1)][0], run):
			return _put_down()
		var full := _drawn >= 1.0
		var hit := full and absf(_aim) <= _slack
		if not await _loose(full, hit, run):
			return _put_down()
		if hit:
			break
		if full:
			missed += 1
			if missed == 1:
				mode = ""
				if not await town.tell(_rules.miss, run):
					return _put_down()
				world.dialog.close()
	mode = ""
	world.coach.did("bow")
	return await town.wait(0.8, run, true)


## 도중에 맵을 처음부터 다시 열었습니다.
func _put_down() -> bool:
	mode = ""
	asking = false
	_ring.visible = false
	world.coach.ask("")
	return false


## 누르고 있는 동안 활을 당겨 겨눕니다. 떼는 순간 돌아가며, 그때의 _drawn 과 _aim 이 남습니다. lap 은 조준점이 한 번 오르내리는 시간입니다.
func _draw_bow(lap: float, run: int) -> bool:
	hold_frame("hero", "bow", 0)
	_drawn = 0.0
	world.coach.ask("bow")
	asking = true
	while not (_pressed and Input.is_action_pressed("attack")):
		if not await town._frame(run):
			return false
	asking = false
	Sound.play("bow_draw", -1.0, 0.04)
	var t := 0.0
	while Input.is_action_pressed("attack"):
		t += town._tick()
		_drawn = minf(t / PULL, 1.0)
		var held := t - PULL
		hold_frame("hero", "bow", 1 + int(_drawn * 5.99) if held < 0.0 else 7 + int(held * 4.0) % 6)
		var shiver := 11.0 * smoothstep(TREMBLE, TREMBLE + 3.0, held)
		_aim = SWAY * cos(TAU * maxf(held, 0.0) / lap) + shiver * (sin(held * 37.0) + 0.6 * sin(held * 23.0))
		_ring.visible = held > -0.15
		_ring.queue_redraw()
		if not await town._frame(run):
			return false
	_pressed = false
	_ring.visible = false
	world.coach.ask("")
	return true


## 지금 떼면 투구에 맞는지(시험의 손이 봅니다).
func aimed() -> bool:
	return mode == "bow" and _drawn >= 1.0 and absf(_aim) <= _slack


## 화살을 놓습니다. 맞았거나 빗나간 것이 다 보일 때까지 기다립니다.
func _loose(full: bool, hit: bool, run: int) -> bool:
	var hero := world.hero
	var bolt := {"node": Node2D.new(), "up": -TIP.y, "vx": 200.0 + 420.0 * _drawn, "vy": 90.0 * _drawn, "g": 1500.0, "spin": 2.6, "lies": false}
	var picture := Sprite2D.new()
	picture.texture = load("res://assets/characters/bow/arrow.png")
	bolt.node.add_child(picture)
	bolt.node.position = Vector2(hero.position.x + TIP.x, hero.position.y + 3.0)
	world.people_layer().add_child(bolt.node)
	Sound.play("bow_shot", 0.0 if full else -9.0, 0.04)
	if not full:      # 덜 당기고 놓은 화살은 앞에 툭 떨어집니다
		_bolts.append(bolt)
		if not await play_frames("hero", "bow", [13, 14, 15, 16], 0.11, run):
			return false
		return await town.wait(0.35, run, true)
	var target := Fight._point(_rules.target)
	bolt.vx = (target.x - bolt.node.position.x) / FLIGHT
	bolt.g = 520.0
	bolt.spin = 0.0
	bolt.vy = (-FACE - _aim + TIP.y) / FLIGHT + bolt.g * FLIGHT * 0.5
	_bolts.append(bolt)
	if not await play_frames("hero", "bow", [13, 14], FLIGHT * 0.5, run):
		return false
	if hit:
		_strike(bolt, target)
	elif _aim > 0.0:      # 갑옷의 가슴에 맞고 튕겨 떨어집니다
		Sound.play("helm_knock", -8.0, 0.05)
		world.sparks(target + Vector2(-26, FACE + _aim), Vector2(-1, -0.4), 7, 0.5)
		world.host.rap(target)
		bolt.merge({"vx": -150.0, "vy": 190.0, "g": 1500.0, "spin": -15.0}, true)
	else:                 # 투구 위로 날아가 버립니다
		later().tween_callback(Sound.play.bind("blade_stick", -15.0)).set_delay(0.42)
	if not await play_frames("hero", "bow", [15, 16], 0.12, run):
		return false
	return await town.wait(0.0 if hit else 0.5, run, true)


## 땅. 투구가 날아가고, 화살은 위로 튕깁니다.
func _strike(bolt: Dictionary, target: Vector2) -> void:
	_behead()
	_guest.lose_helm()
	_guest.rattle()
	Sound.play("helm_roll", 1.0, 0.0)
	world.freeze(0.07)
	world.shake(5.0)
	world.sparks(target + Vector2(-20, FACE), Vector2(-0.6, -1), 16, 0.8)
	world.splash(target + Vector2(0, FACE), Vector2(0.5, -1), 12, 0.5, FROST)
	bolt.merge({"vx": -90.0, "vy": 420.0, "g": 1500.0, "spin": -17.0}, true)


## 과녁이 되었던 갑옷을 줄에서 빼고, 투구 없이 서 있는 모습으로 세웁니다. 투구는 발치에 떨어져 있습니다.
func _behead() -> void:
	var target := Fight._point(_rules.target)
	_suit = world.host.lend(target, "spear", target, Vector2.DOWN)
	_guest.position = target
	_guest.facing = Vector2.DOWN
	_guest.lit = 0.0
	_guest.shade = 0.0      # 그늘은 땅의 그림에 구워져 있습니다
	_guest.visible = true
	_guest.modulate.a = 1.0
	_guest.pose("refit", 0)


## 날아가는 화살들. 땅에 닿으면 눕습니다.
func _fly(dt: float) -> void:
	for bolt in _bolts:
		if bolt.lies:
			continue
		var picture: Sprite2D = bolt.node.get_child(0)
		bolt.node.position.x += bolt.vx * dt
		bolt.up += bolt.vy * dt - bolt.g * dt * dt * 0.5
		bolt.vy -= bolt.g * dt
		if bolt.spin == 0.0:
			picture.rotation = Vector2(bolt.vx, -bolt.vy).angle()
		else:
			picture.rotation += bolt.spin * dt
		if bolt.up <= 3.0:
			bolt.up = 3.0
			bolt.lies = true
			picture.rotation = 0.10 if cos(picture.rotation) > 0.0 else PI - 0.14
			Sound.play("pebble_hit", -17.0, 0.1)
		picture.position = Vector2(0, -bolt.up)


## 조준점: 화살이 날아갈 데를 두른 작은 고리. 당길수록 좁아지고, 투구에 겹치면 환해집니다.
func _draw_ring() -> void:
	var at := Fight._point(_rules.target) + Vector2(0, FACE + _aim)
	var on := aimed()
	var tint := Color(LIT if on else GOLD, _drawn)
	var dark := Color(DARK, 0.8 * _drawn)
	var far := 26.0 + 26.0 * (1.0 - _drawn)
	var dots: Array[Rect2] = []
	for i in 12:
		dots.append(Rect2(((at + Vector2.from_angle(TAU * i / 12.0 + world.clock * 0.6) * far) * 0.5).round() * 2.0 - Vector2(2, 2), Vector2(4, 4)))
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:      # 가운데를 가리키는 네 눈금
		var from := (at * 0.5).round() * 2.0 + way * (far + 4.0)
		dots.append(Rect2(from.min(from + way * 10.0) - Vector2(1, 1), (way * 10.0).abs() + Vector2(2, 2)))
	for dot in dots:
		_ring.draw_rect(dot.grow(2.0), dark)
	for dot in dots:
		_ring.draw_rect(dot, tint)


# --- 추운 손님 ---

## 이 갑옷이 지금 선 자리에서 싸움에 불려 나가게 합니다(마당의 싸움. world/hearth.gd).
func _stand_by() -> void:
	_suit = world.host.lend(Fight._point(_rules.target), "spear", _guest.position, _guest.facing)

## 머리 없는 갑옷이 삐걱, 허리를 굽힙니다. 더듬더듬 투구를 찾아 쓰고, 틈에 푸른빛이 켜집니다. 보던 넷은 굳어 버립니다.
func _refit(run: int) -> bool:
	world.dialog.close()
	Sound.play("armour_creak", 1.0, 0.0)
	var heard := {}
	for beat: Array in REFIT:
		_guest.pose("refit", beat[0])
		if CLINKS.has(beat[0]) and not heard.has(beat[0]):
			heard[beat[0]] = true
			Sound.play(CLINKS[beat[0]][0], CLINKS[beat[0]][1], 0.04)
			if beat[0] == 3:
				_stiffen(true)
			elif beat[0] == 12:
				_guest.rattle(0.3)
				var blink := later(_guest)
				for step_: Array in [[0.9, 0.10], [0.1, 0.12], [1.0, 0.14], [0.65, 0.5]]:
					blink.tween_property(_guest, "lit", step_[0], step_[1])
		if not await town.wait(beat[1], run, true):
			return false
	return true


## 넷이 숨도 쉬지 않고 굳습니다(false 면 풀림).
func _stiffen(on: bool) -> void:
	for id: String in town.folk:
		var one: Traveler = town.folk[id]
		one.held_still = [one.figure.shown[0], one.figure.shown[2]] if on else []


## 갑옷은 모루를 그냥 지나쳐 모닥불로 걸어갑니다. 보던 사람들의 고개만 따라 돕니다.
func _pass(run: int) -> bool:
	world.dialog.close()
	_stiffen(false)
	_guest.walk(Fight._point(_rules.warm), PACE, "walk_askew")
	later(_guest).tween_property(_guest, "shade", 1.0, 0.5)
	town.look(Vector2(_rules.watch[0], _rules.watch[1]), 2.6, _rules.watch[2])
	while not _guest.arrived():
		if not await town._frame(run):
			return false
		for id: String in ["hero", "elf", "reed"]:
			town._look_at(town.who(id), _guest.position)
	return await town.wait(0.3, run, true)


## 두 손을 내밀어 불을 쬡니다. 불이 손으로 빨려 들듯 작아지다가, 푸쉬. 꺼집니다.
func _warm(run: int) -> bool:
	var camp := town.camp
	_guest.pose("warm", 0)
	Sound.play("lid_bang", -8.0, 0.05)
	if not await town.wait(0.42, run, true):
		return false
	camp.burn(0.42, 1.9)
	for i in 17:
		_guest.pose("warm", mini(1 + i, 3 + (i - 2) % 5 if i > 2 else 3))
		if i > 1:
			for k in 2:
				var from := camp.position + Vector2(randf_range(-14, 14), randf_range(-50, -20))
				world.ember(from, (_guest.position + Vector2(randf_range(-30, 30), -92) - from) * randf_range(1.4, 2.0) + Vector2(0, 60))
		if not await town.wait(0.13, run, true):
			return false
	Sound.play("quench", 0.0, 0.0)
	town.happen({"camp": {"fire": [0.0, 0.22], "smoke": true}, "loop": {"pot": ""}}, run)
	world.puff(camp.position + Vector2(0, -34), 0.8, Color(0.92, 0.95, 1.0, 0.7))
	if not await town.wait(1.3, run, true):
		return false
	_puzzled = 0.0      # 제 손과 꺼진 불을 번갈아 내려다봅니다. 이어지는 말들이 끝날 때까지 되풀이합니다
	return await town.wait(PUZZLE * 7.0, run, true)


## 들판 끝까지, 투구마다 푸른빛이 하나둘 켜지며 이쪽을 돌아봅니다.
func _wake() -> void:
	_stand_by()
	var at := Fight._point(_rules.warm)
	Sound.play("eyes_light", 2.0, 0.0)
	Sound.play("armour_creak", -10.0, 0.0)
	world.host.face(at, 620.0)
	world.host.kindle(1.0, at, 430.0)


# --- 6. 불을 켜 둘까 ---

## 플레이어가 W 를 눌러 대검의 불을 화로에 옮겨 붙입니다. 치켜든 대검에 불이 붙고, 내려친 날에서 장작으로 번집니다. 대검을 든 채 첫 물결을 맞습니다.
func _kindle(run: int) -> bool:
	var hero := world.hero
	var fire := world.hearth.at
	if hero.held != "great":
		fade_out(hero)
		hero.wield("great")
		fade_in(hero)
	town.send("hero", Fight._point(_rules.stoke), Vector2(1, -1), 210.0)
	town.look(fire + Vector2(-10, -58), 1.8, 1.2)
	if not await town.until(town.arrived, 4.0, run):
		return false
	hero.warm(1.0)
	_poured = false
	mode = "light"
	world.coach.ask("kindle")
	while not _poured:
		if not await town._frame(run):
			mode = ""
			world.coach.ask("")
			return false
	mode = ""
	world.coach.ask("")
	world.coach.did("release")
	hero.staged = "overhead"
	hero.staged_frame = HIGH
	hero.pose_fire(1)
	Sound.play("swing_heavy", -4.0)
	Sound.play("fire_rush", -2.0)
	for i in 18:
		world.ember(hero.position + Vector2(randf_range(-90, 10), -128.0), Vector2(randf_range(-60, 60), randf_range(-160, -40)))
	if not await town.wait(0.75, run, true):
		return false
	hero.staged = "slam"
	Sound.play("great_slam", 0.0, 0.0)
	for frame in range(DOWN[0], DOWN[2]):
		hero.staged_frame = frame
		if frame == DOWN[1]:
			_catch(fire)
		if not await town.wait(0.055, run, true):
			return false
	if not await town.wait(0.5, run, true):
		return false
	fade_out(hero)
	hero.staged = ""
	hero.cool()
	fade_in(hero)
	return true


## 화르륵. 장작에 불이 옮겨 붙고, 바라보던 셋이 움찔 물러섭니다. 들판의 갑옷들이 모두 이쪽으로 돌아섭니다.
func _catch(fire: Vector2) -> void:
	world.hearth.kindle()
	Sound.play("fire_burst", 0.0, 0.0)
	Sound.play("great_land", -6.0)
	world.shake(12.0)
	world.ending.burst(fire, 0.55)
	world.host.face(fire, 900.0)
	for id: String in town.folk:
		var one: Traveler = town.folk[id]
		one.leap(one.position + (one.position - fire).normalized() * 14.0, Callable(), 16.0, 0.24)
		one.facing = one.position.direction_to(fire)


## gap 번째 틈의 밖에서 갑옷들이 불빛을 보고 걸어옵니다. ahead 만큼 더 가까이 와 있습니다.
func _march(gap: int, ahead: float) -> void:
	var row: Array = world._data.chapel.gaps[gap]
	var sill := Vector2(row[0], row[1])
	var out := sill.direction_to(Vector2(row[2], row[3]))
	for i in CROWD.size():
		var one := _crowd[i]
		one.position = Vector2(row[2], row[3]) + Rules.screen(out * (float(CROWD[i][1]) - ahead) + out.orthogonal() * float(CROWD[i][2]))
		one.modulate = Color.WHITE
		one.visible = true
		one.lit = 1.0
		one.walk(sill, CROWD[i][3])


## 이야기에만 나오던 갑옷들과 물건을 치웁니다.
func _dismiss(sec := 0.0) -> void:
	for one in _crowd:
		if sec > 0.0 and one.visible:      # 문밖에 늘어선 것이 싸움이 시작되는 화면에 들어 있습니다
			var out := one.create_tween()
			out.tween_property(one, "modulate:a", 0.0, sec)
			out.tween_callback(one.hide)
		else:
			one.visible = false
	_dim = -1.0
	_tidy()


# --- 7. 첫째 틈: 태울 것 ---

## 토비가 큰 짐 뒤에서 머리를 박고 뒤집니다. 고개를 들 때마다 살림이 하나씩 날아 나옵니다.
func _rummage() -> void:
	_tidy()
	var at := Fight._point(_rules.pack)
	_brolly = _thing([PROPS % "umbrella_b", Vector2(48, 24)])
	_brolly.lay(at + Vector2(30, -34), PI / 2.0, 34.0)
	hold_frame("reed", "letters", 8)
	_dug = 0
	var move := later().set_loops()
	for row: Array in DIG:
		move.tween_callback(_dive.bind(row[0]))
		move.tween_interval(row[1])


func _dive(frame: int) -> void:
	hold_frame("priest", "sorry", frame)
	if frame != HEAVE or _dug >= HEAP.size():
		return
	var at := Fight._point(_rules.pack)
	for row: Array in HEAP[_dug]:
		_flung.append(_thing(row))
		_flung[-1].fling(at + Vector2(0, -20), 100.0, at + (row[2] as Vector2), row[3], row[4], row[5], row[6], row[7], _flung.size() == PLANTED)
	Sound.play("cloth_wipe", -8.0, 0.1)
	_dug += 1


func _thing(row: Array) -> Flung:
	var one := Flung.new(row[0] if row[0] is Texture2D else load(row[0]), row[1])
	world.people_layer().add_child(one)
	return one


## 아직 날아 나오지 않은 것이 있으면 마저 내놓습니다. 말을 빨리 넘긴 사람에게도 우산과 편지는 그 자리에 있어야 합니다.
func _heap(which: int) -> Flung:
	while _flung.size() < which:
		_dive(HEAVE)
	_flung[which - 1].settle()
	return _flung[which - 1]


## 리드가 곁에 꽂힌 우산을 뽑아 무릎에 걸치고 봅니다.
func _pick(run: int) -> bool:
	fade_out(town.folk.reed, 0.2)
	if not await play_frames("reed", "umbrella", [0, 1, 2, 3], 0.09, run):
		return false
	_heap(PLANTED).visible = false
	Sound.play("cloth_wipe", -6.0)
	if not await play_frames("reed", "umbrella", [4], 0.3, run):
		return false
	return await play_frames("reed", "umbrella", [5, 6, 7], 0.09, run)


## 짐에서 둘째 우산이 쑥 올라옵니다.
func _second() -> void:
	Sound.play("knock", -10.0)
	var move := later()
	move.tween_method(func(up: float) -> void: _brolly.lay(_brolly.position, PI / 2.0, up), 34.0, 86.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 토비가 그 우산을 끌어안고 튀어나옵니다.
func _pop() -> void:
	halt()
	_brolly.visible = false
	var one: Traveler = town.folk.priest
	hold_frame("priest", "umbrella", 0)
	one.poised = true
	one.leap(one.position, Callable(), 22.0, 0.26)
	Sound.play("fall", -10.0)


## 우산은 도로 꽂아 두고, 오른쪽에 떨어진 종이 뭉치를 집어 듭니다. 토비가 한시름 놓는 사이입니다.
func _swap(run: int) -> bool:
	world.dialog.close()
	hold_frame("priest", "umbrella", 2)
	if not await play_frames("reed", "umbrella", [6, 5, 4], 0.09, run):
		return false
	_heap(PLANTED).visible = true
	Sound.play("blade_stick", -12.0)
	if not await play_frames("reed", "umbrella", [3, 1, 0], 0.08, run):
		return false
	fade_out(town.folk.reed, 0.2)
	_heap(BUNDLE).visible = false
	if not await play_frames("reed", "letters", [0, 1, 2], 0.13, run):
		return false
	Sound.play("page_turn", -4.0)
	return await play_frames("reed", "letters", [3, 4, 5], 0.12, run)


## 토비가 리드의 머리 위를 뛰어넘어, 불에 닿기 직전의 뭉치를 낚아챕니다. 안고 있던 우산은 내팽개칩니다.
func _snatch() -> void:
	var one: Traveler = town.folk.priest
	hold_frame("priest", "umbrella", 0)
	Sound.play("swing_heavy", -10.0)
	one.leap(town.folk.reed.position + LAND, func() -> void:
		hold_frame("priest", "letters", 0)
		hold_frame("reed", "letters", 7)
		_brolly.fling(one.position + Vector2(20, 0), 70.0, one.position + Vector2(104, 36), 46.0, 0.42, 1.25, "knock", -8.0)
		_flung.append(_brolly)
		Sound.play("brute_step", -9.0)
		world.dust(one.position, 8)
		world.shake(7.0), 96.0, 0.40)
	one.facing = Vector2.DOWN


## 소리를 지른 것을 깨닫고, 편지를 안은 채 고개를 숙입니다.
func _ashamed() -> void:
	hold_frame("reed", "letters", 8)
	var move := later()
	for frame: int in [1, 2, 3, 4, 5]:
		move.tween_callback(hold_frame.bind("priest", "letters", frame))
		move.tween_interval(0.13)


## 흩어진 살림을 거둡니다.
func _tidy() -> void:
	(town.folk.priest as Traveler).poised = false
	for one in _flung:
		one.queue_free()
	if _brolly and not _flung.has(_brolly):
		_brolly.queue_free()
	_flung.clear()
	_brolly = null


# --- 8. 둘째 틈: 올해는 여름이 오게 ---

func _plank() -> Flung:
	var piece := AtlasTexture.new()
	piece.atlas = load(PROPS % "gate_broken")
	piece.region = PLANK
	return _thing([piece, PLANK.size * 0.5])


## 토비가 부서진 의자 조각을 불에 던져 넣습니다.
func _stoke(run: int) -> bool:
	var one: Traveler = town.folk.priest
	hold_frame("priest", "toss", POINT)
	var piece := _plank()
	_flung.append(piece)
	piece.fling(one.position + Vector2(40, 0), 76.0, world.hearth.at, 46.0, 0.44, 1.0)
	if not await town.wait(0.44, run, true):
		return false
	piece.visible = false
	var was: float = world.hearth.warmth
	_fuel(0.06)
	world.hearth.warmth = was      # 불꽃만 솟습니다. 온기까지 오르면 다음 물결을 처음 할 때와 다시 할 때가 다릅니다
	if not await play_frames("priest", "toss", [4, 5, 6, 7], 0.10, run):
		return false
	town.act_out("priest", "")
	return true


## 불에 나무가 떨어졌습니다. 불티가 일고 불이 확 올랐다가 가라앉습니다.
func _fuel(much: float) -> void:
	world.hearth.feed(much, "log")
	Sound.play("fire_burst", -13.0, 0.05)
	for i in 24:
		world.ember(world.hearth.at + Vector2(randf_range(-26, 26), randf_range(-30, -6)), Vector2(randf_range(-90, 90), randf_range(-240, -50)))


## 무너진 벽 너머를 가리킵니다.
func _point() -> void:
	(town.folk.priest as Traveler).facing = Vector2.RIGHT
	hold_frame("priest", "toss", POINT)


# --- 9. 고마웠어요, 10. 기도 ---

## 토비가 손을 모읍니다. 모루도, 에일라도. 리드는 딴 데를 보다가 눈만 감습니다.
func _pray(run: int) -> bool:
	world.dialog.close()
	if not await play_frames("priest", "pray", [7, 8, 9, 10, 11], 0.13, run) or not await town.wait(0.35, run, true):
		return false
	world.hero.facing = Vector2.DOWN      # 손을 모으는 그림은 앞을 본 것뿐입니다
	town.act_out("hero", "pray")
	if not await town.wait(0.75, run, true):
		return false
	town.act_out("elf", "pray")
	var reed: Traveler = town.folk.reed
	reed.facing = Vector2.LEFT
	if not await town.wait(1.1, run, true):
		return false
	reed.facing = Vector2.DOWN
	hold_frame("reed", "sit", 4)
	return await town.wait(0.6, run, true)


## 하나씩 눈을 뜹니다. 아무 일도 일어나지 않았습니다.
func _amen() -> void:
	hold_frame("priest", "pray", 9)
	town.act_out("hero", "sit")
	town.act_out("elf", "sit")
	town.act_out("reed", "sit")


## 문이 부서지며 나뭇조각이 방 안으로 쏟아집니다. 몇은 불에 떨어져, 꺼져 가던 불이 되살아납니다. 그 사이로 대장이 걸어 들어옵니다.
func _breach() -> void:
	world.hearth.swing("broken")
	var fire := world.hearth.at
	var gate := Vector2(world._data.chapel.door[0], world._data.chapel.door[1])
	for i in 7:
		var piece := _plank()
		_flung.append(piece)
		var into := i < 3
		var to := fire + Vector2(randf_range(-30, 30), randf_range(-8, 16)) if into else gate + Vector2(randf_range(-420, 420), randf_range(-300, -130))
		piece.fling(gate + Vector2(randf_range(-90, 90), -10), randf_range(60, 170), to, randf_range(70, 130), 0.62 if into else randf_range(0.5, 0.75), randf_range(1.0, 2.0) * signf(to.x - gate.x + 0.5), "" if into else "pebble_hit", -14.0)
		if into:
			later().tween_callback(func() -> void:
				piece.visible = false
				if i == 0:
					_dim = -1.0
					_fuel(AJAR - PALM)).set_delay(0.62)
	_chief.position = gate + Vector2(0, 330)
	_chief.visible = true
	_chief.lit = EYES
	_chief.pose("walk", 0)
	_chief.walk(Fight._point(_rules.throne), 150.0)
	for i in GUARD.size():      # 문밖의 길 양옆에, 아직 눈이 꺼진 갑옷들이 서로 마주 보고 늘어서 있습니다
		var one := _crowd[i]
		one.position = gate + GUARD[i]
		one.facing = Vector2(-signf(GUARD[i].x), 0)
		one.halt()
		one.modulate = Color.WHITE
		one.visible = true
		one.lit = 0.0
		one.pose("still")


## 대장이 이쪽으로 돌아서서 도끼 자루를 땅에 찍습니다. 그 소리에 문밖에 늘어선 갑옷들의 눈이 한꺼번에 켜지고, 대장은 다시 불 쪽으로 돌아섭니다.
func _summon(run: int) -> bool:
	if not await _wheel(_chief, [Vector2(1, -1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], run) or not await town.wait(0.35, run, true):
		return false
	for row: Array in [[0, 0.14], [1, 0.34], [2, 0.09], [3, 0.09], [4, 0.09], [5, 0.10], [6, 0.10], [7, 0.75]]:
		_chief.pose("plant", row[0])
		if row[0] == 2:
			Sound.play("great_land", 0.0, 0.0)
			Sound.play("armour_settle", -4.0, 0.0)
			Sound.play("eyes_light", -3.0, 0.0)
			world.shake(15.0)
			world.splash(_chief.position + PLANTED_AT, Vector2.UP, 26, 0.8, [Color("d8ecff"), Color.WHITE, Color("a9c4e6")])
			world.dust(_chief.position + PLANTED_AT, 12)
			for one in _crowd:
				one.lit = 1.0
				one.rattle(0.3)
			_chief.lit = 1.0      # 함께 번쩍였다가 가라앉습니다
			later().tween_property(_chief, "lit", EYES, 0.7)
		if not await town.wait(row[1], run, true):
			return false
	return await _wheel(_chief, [Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1)], run)


## 갑옷이 뚝뚝 끊기며 돌아섭니다.
func _wheel(one: Husk, ways: Array, run: int) -> bool:
	for way: Vector2 in ways:
		one.facing = way.normalized()
		one.pose("still")
		Sound.play("armour_creak", -14.0, 0.1)
		if not await town.wait(0.11, run, true):
			return false
	return true


# --- 11. 해돋이 ---

## 마지막 싸움이 끝난 자리. 대장이 불 앞에 버티고 서 있고, 벽의 틈마다 갑옷들이 아직도 걸어 들어옵니다.
func _beaten() -> void:
	_dim = EMBER
	_suit = null
	_guest.visible = false
	_chief.position = Fight._point(_rules.knees)
	_chief.facing = EAST
	_chief.halt()
	_chief.modulate = Color.WHITE
	_chief.visible = true
	_chief.lit = EYES
	_chief.pose("kneel", 0)
	_gather(9.0)


## 갑옷들이 sec 초 뒤에 제자리에 닿도록 놓고 걸립니다. 아직 틈을 들어서지 않았을 것은 그때까지 감춰 둡니다.
func _gather(sec: float) -> void:
	for i in GATHER.size():
		var one := _crowd[i]
		var stop: Vector2 = world.hearth.at + (GATHER[i][0] as Vector2)
		var room := minf(TRUDGE * sec, GATHER[i][2])
		one.position = stop + (GATHER[i][1] as Vector2).normalized() * room
		one.modulate = Color.WHITE
		one.lit = 1.0
		one.halt()
		one.visible = room >= TRUDGE * sec
		if one.visible:
			one.walk(stop, TRUDGE)
		else:
			later(one).tween_callback(func() -> void:
				one.visible = true
				one.walk(stop, TRUDGE)).set_delay(sec - room / TRUDGE)


## 대장이 비틀, 도끼에 기대어 무릎을 꿇습니다.
func _kneel(run: int) -> bool:
	for row: Array in [[0, 0.5], [1, 0.16], [2, 0.14], [3, 0.12], [4, 0.14], [5, 0.12], [6, 0.12], [7, 0.4]]:
		_chief.pose("kneel", row[0])
		if row[0] == 1:
			Sound.play("armour_creak", -3.0, 0.0)
		elif row[0] == 3:
			Sound.play("chief_kneel", -1.0, 0.0)
			world.shake(9.0)
			world.dust(_chief.position + Vector2(20, 0), 10)
			later().tween_property(_chief, "lit", EYES * 0.55, 1.2)
		if not await town.wait(row[1], run, true):
			return false
	return true


## 곡이 시작됩니다. 보이지 않는 사이에 들판의 줄을 다시 채워, 모두 불을 바라보고 서 있게 합니다.
func _hear() -> void:
	_song = 0.0
	world.host.recall()
	world.host.face(world.hearth.at)
	world.host.kindle(1.0)
	_gather(12.6)


## 색유리를 지난 빛이 창 밑에서부터 불까지 바닥에 눕습니다. 등지고 서 있던 넷이 돌아봅니다.
func _spill() -> void:
	later().tween_property(_dawn, "spill", 1.0, 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	later().tween_property(_dawn, "haze", 1.0, 3.4)
	var turns := later()
	turns.tween_interval(2.4)
	for id: String in ["elf", "priest", "hero", "reed"]:
		turns.tween_callback(func() -> void: town._look_at(town.who(id), Sunrise.landing(130, 420)))
		turns.tween_interval(0.35)


## 쇠 발소리가 뚝 그칩니다. 갑옷들이 모두 그 자리에 멈춰 섭니다.
func _hush() -> void:
	Sound.stop_loop(0.1, "march")
	Sound.play("armour_settle", -15.0, 0.0)
	for i in GATHER.size():
		_crowd[i].halt()
		_crowd[i].pose("still")


## 하나씩 동쪽으로 돌아서서, 무기를 내려놓고 불을 쬐듯 두 손을 내밉니다. 푸른빛이 가라앉습니다. 마지막으로 대장도 천천히 손을 듭니다.
func _greet(run: int) -> bool:
	for i in GATHER.size():
		var one := _crowd[i]
		var move := later(one)
		move.tween_interval(0.16 * i)
		var way := Host.way_to(one.facing)
		while way != Host.EAST:
			way = posmod(way + (1 if posmod(Host.EAST - way, 8) <= 4 else -1), 8)
			move.tween_callback(func() -> void:
				one.facing = Vector2.from_angle(PI * 0.5 - way * TAU / 8.0)
				one.pose("still"))
			move.tween_interval(0.12)
		move.tween_callback(Sound.play.bind("armour_creak", -13.0, 0.12))
		for frame in 3:
			move.tween_callback(one.pose.bind("warm", frame))
			move.tween_interval(0.22)
		move.tween_property(one, "lit", 0.0, 0.9)
	if not await town.wait(1.5, run, true):
		return false
	Sound.play("armour_creak", -5.0, 0.0)
	for frame in 8:
		_chief.pose("warm", frame)
		if not await town.wait(0.24, run, true):
			return false
	later().tween_property(_chief, "lit", 0.0, 1.0)
	return true


## 해가 산등성이를 넘습니다. 햇빛의 선이 들판을 쓸고 지나가고, 닿는 것부터 동쪽을 보고 두 손을 내밉니다.
func _rise() -> void:
	world.daylight.turn("flood", 1.8)
	_dawn.origin = world.vista.sun() + Vector2(0, Horizon.HOURS.flood[11][1] - Horizon.HOURS.first[11][1])
	_dawn.after = Daylight.HOURS.rise[0]
	_dawn.backlit = true
	later().tween_property(_dawn, "disc", 1.0, 1.6)
	var room := world.shown()
	var far := 0.0
	for corner: Vector2 in [room.position, room.end, Vector2(room.position.x, room.end.y), Vector2(room.end.x, room.position.y)]:
		far = maxf(far, _dawn.reach(corner))
	far += Sunrise.FRONT + 300.0
	_dawn.swept = -LEAD
	var move := later()
	move.tween_property(_dawn, "swept", far, (far + LEAD) / SWEEP)
	move.tween_callback(func() -> void:      # 다 쓸고 지나갔습니다. 이제 온 하늘빛이 그 빛입니다
		_dawn.swept = -INF
		world.daylight.turn("rise"))
	world.host.greet(func(at: Vector2) -> float: return maxf(0.0, (_dawn.reach(at) + LEAD - Sunrise.FRONT * 0.5) / SWEEP))


## 맨 앞줄의 한 벌이 손을 내리고, 편히 섰다가 가만히 무너집니다.
func _let_go(which: int) -> void:
	var at := world.host.drop(Fight._point(_rules.first[which]))
	var move := later()
	move.tween_callback(Sound.play.bind("armour_creak", -9.0, 0.05))
	move.tween_interval(0.72)
	move.tween_callback(func() -> void:
		Sound.play("armour_settle", 1.0, 0.04)
		_dawn.breathe(at + Vector2(-30, 6), 1.3)
		world.splash(at + Vector2(0, -60), Vector2.UP, 14, 0.35, FROST))


## 온 들판이 해가 뜬 쪽에서부터 와르르 무너집니다.
func _collapse() -> void:
	world.host.fallen = true
	Sound.play("host_fall", 0.0, 0.0)
	var from := world.shown().end.x
	world.host.fall(func(at: Vector2) -> float: return maxf(0.0, (from - at.x) / CRASH))
	var move := later()
	for i in 12:      # 땅이 잘게 울립니다
		move.tween_callback(world.shake.bind(7.0 * (1.0 - i / 14.0)))
		move.tween_interval(0.22)


## 예배당 안. 다른 갑옷은 이미 모두 무너졌고, 손을 내민 대장 하나만 남았습니다.
func _emptied() -> void:
	world.host.lie()
	world.vista.tilt = 0.0
	_dawn.full()
	_ruins()
	_chief.pose("warm", 7)
	_chief.lit = 0.0


func _ruins() -> void:
	for i in GATHER.size():
		var one := _crowd[i]
		one.halt()
		one.position = world.hearth.at + (GATHER[i][0] as Vector2)
		one.facing = EAST
		one.modulate = Color.WHITE
		one.visible = true
		one.lit = 0.0
		one.pose("crumble", 7)


## 대장이 손을 내리고 고개를 듭니다. 잠깐 그대로 있다가, 깃발과 도끼를 놓고 가만히 내려앉습니다.
func _lay(run: int) -> bool:
	for row: Array in [[0, 0.35], [1, 0.35], [2, 1.0], [3, 0.30], [4, 0.10], [5, 0.10], [6, 0.12], [7, 0.4]]:
		_chief.pose("crumble", row[0])
		if row[0] == 1:
			Sound.play("armour_creak", -5.0, 0.0)
		elif row[0] == 4:
			Sound.play("armour_settle", 2.0, 0.0)
			Sound.play("chief_drop", -9.0, 0.0)
			world.shake(5.0)
			_dawn.breathe(_chief.position + Vector2(-20, 6), 1.8)
			_dawn.breathe(_chief.position + Vector2(90, 4), 1.4)
			world.splash(_chief.position + Vector2(0, -110), Vector2.UP, 22, 0.4, FROST)
		if not await town.wait(row[1], run, true):
			return false
	return true


## 해가 다 뜬 아침의 예배당과 들판: 작은 불, 바닥에 누운 색색의 빛, 무너진 갑옷들.
func _settled() -> void:
	_dim = EMBER
	_emptied()
	_chief.position = Fight._point(_rules.knees)
	_chief.facing = EAST
	_chief.halt()
	_chief.modulate = Color.WHITE
	_chief.visible = true
	_chief.pose("crumble", 7)


## 소매로 눈을 문지르는 것을 멈추지 않습니다.
func _dab() -> void:
	var move := later().set_loops()
	for frame: int in [4, 5, 6, 7, 6, 5]:
		move.tween_callback(hold_frame.bind("priest", "wipe", frame))
		move.tween_interval(0.15)
