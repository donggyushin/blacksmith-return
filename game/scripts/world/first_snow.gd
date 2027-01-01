extends Stage
## 첫눈 언덕(맵 first_snow)에만 있는 일입니다: 북쪽 길의 넷째 날. 콧등에 내려앉는 첫 눈송이, 볼록한 눈 파기, 장면 속에서 오가는 눈뭉치(하나는 플레이어가 직접 던집니다),
## 그리고 장면과 장면 사이에 눈싸움 판을 부르는 일입니다. 판의 규칙은 snowfight.gd 에 있습니다.
## 대사와 사람의 자리와 차례는 tools/art/first_snow_story.py 의 표에 있고, 여기에는 표로 적을 수 없는 것만 둡니다.
## 장면의 눈뭉치도 판의 것과 같은 그림, 같은 빠르기로 날고, 맞은 눈은 그대로 몸에 쌓입니다(snowball.gd, snowcoat.gd). 넘어지는 몸짓의 때도 판과 같습니다(actors/snow_kid.gd).

const BOUTS := {"one": "wind", "two": "fold", "three": "more3"}      # 눈싸움 판 → 그 바로 앞의 장면. 그 장면이 끝나면 저마다 선 자리에서 바로 시작합니다
const NOSE := Vector2(28, -126)        # 오른쪽 아래를 보고 선 토비의 콧등(발에서)
const TOBY := Vector2(-28, -124)       # 왼쪽을 보고 선 토비의 얼굴
const REED := Vector2(-14, -130)       # 왼쪽을 보고 선 리드의 얼굴
const CHEST := Vector2(12, -104)       # 오른쪽을 보고 선 리드의 가슴
const NAPE := Vector2(8, -124)         # 등을 보이고 선 모루의 뒤통수와, 눈 앞에 쪼그린 때의 것
const LOW_NAPE := Vector2(-10, -94)
const SLIP := 8.0                      # 뒤통수를 맞은 모루가 앞으로 밀리는 거리
const DUCK := 0.27                     # 눈뭉치가 머리 위를 지나기 이만큼 앞서 리드가 몸을 숙입니다
const PILE := Vector2(190, -66)        # 모루가 던져 보인 눈뭉치가 떨어지는 자리(발에서)
const HURRAY := [1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]      # 두 팔을 번쩍 드는 몸짓(stretch)
const WIPE := [[1, 0.20], [2, 0.17], [3, 0.17], [4, 0.17], [5, 0.17], [6, 0.17], [7, 0.30], [8, 0.30], [9, 0.15], [10, 0.12], [11, 0.12], [12, 0.25]]      # 얼굴의 눈을 닦는 [장, 초](snowface)
const GATHER := 2.2                    # 판이 끝나고 저마다 모여 서기까지
const CAP := 1.9                       # 가지에서 쏟아진 눈을 뒤집어쓴 리드의 머리와 어깨에 쌓인 눈(하늘의 눈이 가장 많이 쌓인 것의 몇 배). 걷는 동안 조금씩 떨어집니다
const WALL := [2, 3, 4, 5, 6, 7, 8, 9, 10, 11]      # 두 팔을 벌리고 버티는 장(shield)
const TIP := preload("res://assets/props/snow_drift_tip.png")      # 높은 눈더미에서 눈이 떨어져 나가 드러난 화살표의 끝. 눈더미와 같은 크기라 그대로 겹칩니다
const DRIFTWARD := Vector2(-0.7, -0.7)  # 그 앞에 앉은 에일라가 보는 쪽
const TIP_AT := Vector2(62, -78)       # 그 끝의 자리(눈더미의 발에서)
## 여기서 직접 시키는 몸짓. 틀이 쓰기 조금 전에 뒤에서 읽어 둡니다(rehearsal.gd). 나머지는 표에서 저절로 찾습니다.
## 열쇠는 일의 글 전체입니다("last" 가 아니라 "last face"). 판의 끝말(ends)에만 있는 일은 틀이 보지 못하므로, 그것을 부르는 "verdict one" 에 적습니다.
const SHEETS := {"hurray": ["hero_bare/stretch"], "sweep": ["hero_bare/pack"], "pelt": ["hero_bare/hurt"], "whistle": ["reed/whistle"],
	"throw": ["hero_bare/throw", "hero_bare/heave", "reed/dodge_sheathed", "priest/snowface"], "behind": ["priest/heave"], "lesson": ["reed/flop"], "copy": ["elf/pack"], "loose": ["elf/throw"],
	"gather one": ["reed/walk", "priest/walk"], "verdict one": ["priest/cheer"], "cheek": ["elf/cheek"], "flat reed": ["reed/flop"], "ball reed": ["reed/pack"], "wall": ["priest/shield"], "scoop": ["elf/pack"], "last face": ["hero_bare/hoist", "elf/hoist", "hero_bare/heave", "elf/heave", "hero_bare/pack", "elf/pack", "elf/flop", "res://assets/props/giant_green.png"],
	"camp bowls": ["hero_bare/set_l", "hero_bare/set_r"], "camp cover": ["reed/cover"], "camp uneasy": ["priest/ears"], "camp sleep": ["reed/peek", "priest/peek"], "camp pick": ["hero_bare/set_r", "hero_bare/keep"],
	"part gift": ["priest/gift"], "part accept": ["elf/accept"], "part press": ["elf/pack"], "part give": ["elf/give"], "part take": ["hero_bare/take"], "part let": ["elf/let", "hero_bare/keep"],
	"part parasol": ["elf/parasol", "elf/sway"], "part leave": ["elf_umbrella/walk", "elf_umbrella/idle"], "part raise": ["hero_bare/throw", "hero_bare/lower"], "part whistle": ["reed/bonk"], "part beacon": ["hero_great/idle", "hero_great/hail"]}

## 손으로 하는 놀이가 나오는 동안 그 이름: "toss" 눈뭉치 던지기. 아니면 "" 입니다.
var mode := ""
## 누르기를 기다리는 중인지(시험의 손이 봅니다).
var asking := false
var _pressed := false                  # 이번에 새로 누른 것인지. 앞의 말을 넘기던 손은 세지 않습니다
var _rules := {}
var _heaps := {}                       # 볼록한 눈의 id → {"mound": 눈더미, "find": 그 밑에 있던 것}
var _digging := ""                     # 지금 파고 있는 것
var _pack: Prop                        # 벗어 놓은 토비의 짐
var _tree := SnowTree.new()            # 숲길에서 리드의 머리에 눈을 쏟는 나무
var _flake := Flake.new()
var _balls: Array[Dictionary] = []     # 날고 있는 것들 {"ball", "then": 닿으면 할 일, "floor": 눈밭에 떨어지는 것인지}
var _flows := {}                       # 저절로 이어지는 몸짓들(_flow)
var _flash := {}                       # 맞아서 하얗게 번쩍이는 사람 → 남은 정도
var _bout := ""                        # 지금 부른 눈싸움 판
var _last := LastThrow.new()           # 마지막 한 판의 끝과 무너지는 나무의 눈
var _parting := Parting.new()         # 갈림길의 작별과, 밤에 혼자 켜진 불빛
var _camp := SnowCamp.new()           # 셋이 맞는 첫 저녁과 이튿날 아침
var _shade := LongShade.new()          # 해가 기운 뒤(slant)에만 눕는 긴 그림자
var _tip := Sprite2D.new()             # 마지막 판의 높은 눈더미에 잠깐 드러나는 화살표의 끝
var _slow := Figure.AMBLES.keys()      # 느린 걸음의 그림을 아직 읽지 않은 사람. 표에는 걸어갈 자리만 있어, 틀은 느린 걸음이 나올지 모릅니다


## 콧등에 내려앉는 눈송이 하나. 여섯 갈래의 결정을 2px 칸으로 그립니다.
class Flake extends Node2D:
	const SHAPE := ["...#...", "#..#..#", ".#.#.#.", "..###..", ".#.#.#.", "#..#..#", "...#..."]
	const FALL := 2.8         # 내려앉기까지
	const TALL := 340.0       # 떨어지기 시작하는 높이(콧등에서)
	const SWAY := 34.0
	const STAY := 1.5         # 콧등에 머물다가
	const MELT := 0.8         # 녹습니다
	const RIM := Color(0.24, 0.34, 0.60, 0.50)
	var nose := Vector2.ZERO
	var t := -1.0

	func drop(at: Vector2, nose_: Vector2) -> void:
		position = at
		nose = nose_
		t = 0.0
		z_index = 1
		visible = true

	func landed() -> bool:
		return t < 0.0 or t >= FALL

	func step(dt: float) -> void:
		if t < 0.0:
			return
		t += dt
		modulate.a = 1.0 - smoothstep(FALL + STAY, FALL + STAY + MELT, t)
		if t > FALL + STAY + MELT:
			t = -1.0
			visible = false
		queue_redraw()

	func _draw() -> void:
		var up := 1.0 - minf(t / FALL, 1.0)
		var at := ((nose + Vector2(sin(t * 2.5) * SWAY * sqrt(up), -TALL * up)) / 2.0).round() * 2.0
		for pass_ in 2:
			for y in SHAPE.size():
				for x in SHAPE[y].length():
					if SHAPE[y][x] == "#":
						var spot := at + Vector2(x - 3, y - 3) * 2.0
						draw_rect(Rect2(spot, Vector2(2, 2)).grow(2.0 - 2.0 * pass_), Color.WHITE if pass_ else RIM)


func setup() -> void:
	_rules = world._data.town
	_flake.visible = false
	world.people_layer().add_child(_flake)
	_pack = _hidden("bigpack", Vector2.ZERO)
	for id: String in _rules.mounds:
		var row: Dictionary = _rules.mounds[id]
		var at := Fight._point(row.at)
		var mound := world.props.find_custom(func(prop: Prop) -> bool: return prop.kind.begins_with("snow_mound") and prop.position.distance_to(at) < 2.0)
		_heaps[id] = {"mound": world.props[mound] if mound >= 0 else null, "find": _hidden(row.find, at) if row.has("find") else null}
	_heaps.bump = {"mound": _hidden("snow_mound_a", Fight._point(_rules.bump)), "find": _hidden("snow_rock_c", Fight._point(_rules.bump))}
	var tree := Fight._point(_rules.tree)
	for one: Node2D in town.folk.values() + [world.hero]:
		one.figure.ambles = true
	_tree.setup(world.snowfight, world.props[world.props.find_custom(func(prop: Prop) -> bool: return prop.kind.begins_with("snow_pine") and prop.position.distance_to(tree) < 2.0)])
	_last.setup(self)
	_parting.setup(self)
	_camp.setup(self)
	_shade.setup(world)
	var drift: SnowBank = world.snowfight.all_banks().filter(func(bank: SnowBank) -> bool: return bank.hard())[0]
	_tip.texture = TIP
	_tip.centered = false
	_tip.offset = -SnowBank.KINDS[drift.kind][0]
	drift.add_child(_tip)


## 맵에 없던 물건을 감춰 둔 채로 만듭니다.
func _hidden(kind: String, at: Vector2) -> Prop:
	var prop := Prop.new()
	prop.setup(kind, at, false)
	prop.visible = false
	world.people_layer().add_child(prop)
	return prop


func enter() -> void:
	halt()
	_flows.clear()
	for one in _balls:
		one.ball.queue_free()
	_balls.clear()
	mode = ""
	asking = false
	_digging = ""
	_bout = ""
	world.coach.ask("")
	_flake.visible = false
	_flake.t = -1.0
	_pack.visible = false
	for id: String in _heaps:
		_uncover(id, town.did("wind" if id == "bump" else id))
	world.coat.clear()
	_shade.much = 0.0
	_tip.visible = false
	if town.did("woods"):
		_tree.spend()
	else:
		_tree.load_up()
	world.breeze.let_snow(-1.0 if town.did("first") else 0.0, 0.0)      # 첫 눈송이가 내려앉을 때까지는 내리지 않습니다
	_last.enter(town.did("tree"))
	_parting.enter()
	_camp.enter()


func act(what: String, run: int) -> bool:
	match what.get_slice(" ", 0):
		"flake":
			_flake.drop(town.who("priest").position, NOSE)
			return await town.until(_flake.landed, 4.0, run) and await town.wait(0.45, run, true)
		"snowfall":
			world.breeze.let_snow(-1.0, 7.0)
		"hurray":
			world.hero.facing = Vector2.DOWN
			_hop("hero")
			_flow("hero", "stretch", HURRAY, 0.08, town.act_out.bind("hero", ""))
		"startle":
			_hop(what.get_slice(" ", 1))
		"sweep":
			return await _sweep(run)
		"pelt":
			return await _pelt(run)
		"whistle":
			town.act_out("reed", "whistle")
			Sound.play("reed_whistle", -5.0, 0.0)
		"throw":
			return await _throw(run)
		"wipe":
			return await _wipe(run)
		"behind":
			return await _behind(run)
		"lesson":
			_pitch("priest", _spot("reed", CHEST), true, 0.0, func() -> void:
				_hit("reed", _spot("reed", CHEST), Vector2.LEFT, true)
				_knock_down("reed", Vector2.RIGHT))
		"settled":
			return await town.until(func() -> bool: return _balls.is_empty() and not town.folk.reed.airborne(), 2.0, run) and await town.wait(0.5, run, true)
		"press":
			town.act_out("hero", "pack")
			Sound.play("snow_pack", -6.0)
		"toss":
			world.hero.facing = PILE.normalized()
			_pitch("hero", world.hero.position + PILE, false, 0.14, _plop.bind(world.hero.position + PILE), true)
		"copy":
			town.folk.elf.facing = Vector2(0.5, 1).normalized()
			town.act_out("elf", "pack")
			Sound.play("snow_pack", -7.0)
			return await town.wait(1.5, run)
		"loose":
			return await _loose(run)
		"up":
			var lying: Array = town.folk.keys().filter(func(id: String) -> bool: return town.folk[id].motion == "flop")
			lying.map(_rise)
			return await town.until(func() -> bool: return lying.all(func(id: String) -> bool: return town.folk[id].motion != "flop"), 2.0, run)
		"gather":
			return await _gather(_rules.meet[what.get_slice(" ", 1)], run)
		"verdict":
			var bout := what.get_slice(" ", 1)
			return await town.tell(_rules.ends[bout][town.story().get("bouts", {}).get(bout, "won")], run)
		"cheer":
			_put_pack_down()
			town.act_out("priest", "cheer")
		"shoulder":
			_take_pack_up()
		"cheek":
			town.act_out("elf", "cheek")
			return await town.wait(1.1, run, true)
		"lower":
			var many: int = town.folk.elf.figure.columns("cheek")
			_flow("elf", "cheek", range(many - 1, -1, -1), 0.07, town.act_out.bind("elf", "sit"))
		"flat":      # 제풀에 벌렁 눕습니다. 보던 쪽으로 발을 뻗습니다
			var who := what.get_slice(" ", 1)
			_knock_down(who, Vector2(signf(town.folk[who].facing.x), 0.0), 14.0)
		"decline":
			world.daylight.advance("slant", 7.0)
		"turn":
			_turn_back()
		"dump":
			return await _dump(run)
		"ball":      # 눈을 떠서 뭉쳐 쥡니다
			town.act_out(what.get_slice(" ", 1), "pack")
			Sound.play("snow_pack", -7.0)
		"wall":
			_flow("priest", "shield", [0, 1], 0.07, Callable(), WALL, 0.11)
		"scoop":     # 혼자 눈더미 앞에 앉아 눈을 뜹니다. 카메라가 오기 전이라 소리부터 들립니다
			town.folk.elf.facing = DRIFTWARD
			_flow("elf", "pack", [0, 1], 0.16, Callable(), [2, 1], 0.34)
			Sound.play("snow_pack", -9.0, 0.05)
		"find":
			return await _find(run)
		"hold":      # 뭉쳐 둔 눈뭉치를 도로 쥡니다
			_flow(what.get_slice(" ", 1), "pack", [4], 0.1, Callable(), [4, 5, 6, 7], 0.12)
		"last":
			return await _last.act(what.trim_prefix("last "), run)
		"part":
			return await _parting.act(what.trim_prefix("part "), run)
		"camp":
			return await _camp.act(what.trim_prefix("camp "), run)
	return true


func key(action: String) -> bool:
	if mode == "toss" and action == "attack":
		_pressed = true      # 얼마나 누르고 있는지와 떼는 순간은 _throw 가 봅니다
		_last.pressed = true
		return true
	return _parting.key(action) or _camp.key(action)


func press(id: String) -> bool:
	if not _rules.mounds.has(id):
		return false
	if _digging == "":
		_dig(id)
	return true


func step(dt: float) -> void:
	_flake.step(dt)
	while not _slow.is_empty() and Figure.warm(_slow[0], "amble"):
		_slow.pop_front()
	if world.halted():
		return
	for id: String in _flash.keys():
		_flash[id] = maxf(0.0, _flash[id] - dt * 9.0)
		town.who(id).figure.flash(_flash[id])
		if _flash[id] <= 0.0:
			_flash.erase(id)
	for one: Dictionary in _balls.duplicate():
		one.ball.step(dt)
		if one.ball.high <= 0.0 if one.floor else one.ball.t >= one.ball.sec:
			_balls.erase(one)
			one.ball.queue_free()
			one.then.call()
	_tree.step(dt)
	_last.step(dt)
	_parting.step(dt)
	_camp.step(dt)
	_shade.much = world.daylight.part() if world.daylight.hour == "slant" else maxf(0.0, _shade.much - dt / 5.0)
	_run_flows(dt)
	_mind_bouts()


# --- 몸짓 ---

## id 에게 what 의 장들을 하나에 sec 초씩 보입니다. 기다리지 않고 저절로 흐르고, 다 보이면 then 을 부릅니다. rest 를 적으면 그 뒤로 그 장들을 되풀이하고, 아니면 마지막 장에 멈춰 있습니다.
## 그 사이에 표가 그 사람에게 다른 동작을 시키거나 걸려 보내면 거기서 그칩니다.
func _flow(id: String, what: String, frames: Array, sec: float, then := Callable(), rest := [], beat := 0.2) -> void:
	_flows[id] = {"what": what, "frames": frames, "sec": sec, "then": then, "rest": rest, "beat": beat, "t": 0.0}
	hold_frame(id, what, frames[0])


func _run_flows(dt: float) -> void:
	for id: String in _flows.keys():
		var flow: Dictionary = _flows[id]
		if (world.hero.staged if id == "hero" else town.folk[id].motion) != flow.what:
			_flows.erase(id)
			continue
		flow.t += dt
		var at := int(flow.t / flow.sec)
		if at < flow.frames.size():
			hold_frame(id, flow.what, flow.frames[at])
			continue
		if flow.rest.is_empty():
			_flows.erase(id)
		else:
			hold_frame(id, flow.what, flow.rest[int((flow.t - flow.sec * flow.frames.size()) / flow.beat) % flow.rest.size()])
		var then: Callable = flow.then
		flow.then = Callable()
		if then.is_valid():
			then.call()


## 깜짝 놀라거나 신이 나서 제자리에서 폴짝 뜁니다.
func _hop(id: String) -> void:
	if id == "hero":
		world.hero.air_speed = 280.0
	else:
		town.folk[id].leap(town.folk[id].position, Callable(), 26.0, 0.37)


## id 가 from 쪽에서 온 것에 맞아 far 만큼 밀려나며 벌러덩 넘어집니다.
func _knock_down(id: String, from: Vector2, far := 78.0) -> void:
	var one: Traveler = town.folk[id]
	_flow(id, "flop", [0, 1, 2, 3, 4, 5], 0.066, Callable(), [6, 7])
	one.poised = true
	one.leap(world.settle(one.position - from * far), func() -> void:
		one.poised = false
		world.coat.flatten(one, true)
		world.splash(one.position + Vector2(0, -6), Vector2.ZERO, 22, 0.7, SnowArt.BURST)
		world.tracks.fall(one.position, -from)
		Sound.play("snow_hit_big", -12.0, 0.08), 26.0, 0.18)
	one.facing = from


func _rise(id: String) -> void:
	world.coat.flatten(town.folk[id], false)
	_flow(id, "flop", [5, 4, 2, 1, 0], 0.11, town.act_out.bind(id, ""))


## 걸어가던 셋이 한꺼번에 멈춰 토비를 돌아봅니다.
func _turn_back() -> void:
	for id: String in ["hero", "elf", "reed"]:
		var at := town.who(id).position
		town.send(id, at, town.folk.priest.position - at)
	Sound.play("snow_step_2", -6.0)


# --- 눈뭉치 ---

## 그 사람의 발에서 잰 자리를 맵의 자리로.
func _spot(id: String, from_foot: Vector2) -> Vector2:
	return town.who(id).position + from_foot


## id 가 wind 초 동안 젖혔다가 화면의 to 로 던집니다. 닿으면 then 을 부릅니다. floor_ 면 to 는 눈밭의 자리입니다.
func _pitch(id: String, to: Vector2, big: bool, wind: float, then: Callable, floor_ := false) -> void:
	var what := "heave" if big else "throw"
	var loose := func() -> void:
		_release(id, to, big, then, floor_)
		_flow(id, what, [5, 6, 7] if big else [3, 4, 5, 6, 7, 7], 0.11 if big else 0.055, town.act_out.bind(id, ""))
	if wind > 0.0:
		_flow(id, what, [0, 1, 2], wind / 3.0, loose)
	else:
		loose.call()


## 눈뭉치가 손을 떠납니다.
func _release(id: String, to: Vector2, big: bool, then: Callable, floor_ := false) -> void:
	var who := town.who(id)
	var from := who.position + Rules.screen(Rules.ground(who.facing).normalized() * 16.0)
	var ball := Snowball.new()
	world.people_layer().add_child(ball)
	ball.z_index = 1      # 얼굴을 겨눈 것은 그 사람의 발보다 위쪽을 나는 셈이라, 그냥 두면 몸에 가립니다
	# 겨눈 자리에 닿을 때의 높이가 SNOW.top 이므로 그만큼 아래를 겨눕니다. 눈밭에 떨어지는 것은 그 높이에서 조금 더 날아갑니다
	ball.fling(null, from, from + (to - from) / 1.3 if floor_ else to + Vector2(0, Rules.SNOW.top), big, false, who.position + SnowKid.hand("hero_bare" if id == "hero" else id, "heave" if big else "throw", who.facing))
	_balls.append({"ball": ball, "then": then, "floor": floor_})
	Sound.play("snow_throw", -5.0 if big else -7.0, 0.1)


## id 가 화면의 at 에 눈뭉치를 맞았습니다. way 는 날아가던 쪽입니다.
func _hit(id: String, at: Vector2, way: Vector2, big: bool, mark := true) -> void:
	world.splash(at, way, 34 if big else 20, 1.0 if big else 0.75, SnowArt.BURST)
	if big:
		world.puff(at, 0.9, SnowArt.LOW)
	Sound.play("snow_hit_big" if big else "snow_hit_small", -2.0, 0.06)
	if mark:
		world.coat.lay(town.who(id), float(Rules.SNOW.big if big else Rules.SNOW.small) / Rules.SNOW.full)
	else:      # 뒤통수에 맞았습니다. 앞에서 보이는 가슴의 자국 대신 머리와 어깨에 쌓입니다
		world.coat.dust(id, 1.0)
	_flash[id] = 0.8
	world.freeze(0.075 if big else 0.045)
	world.shake(6.5 if big else 3.0)


func _landed() -> bool:
	return _balls.is_empty()


## 눈밭에 폭 떨어집니다.
func _plop(at: Vector2) -> void:
	world.splash(at, Vector2.ZERO, 8, 0.45, SnowArt.BURST)
	Sound.play("snow_hit_small", -14.0, 0.1)


## 퍽. 화면 밖에 선 리드가 던진 눈뭉치가 모루의 뒤통수에서 터집니다. 모루는 잠깐 그대로 있다가 천천히 돌아봅니다.
func _pelt(run: int) -> bool:
	var hero := world.hero
	var low := hero.staged == "pack"
	var at := hero.position + (LOW_NAPE if low else NAPE)
	_release("reed", at, false, func() -> void:
		_hit("hero", at, Vector2(-1, -0.2), false)
		hero.slide = Vector2.LEFT * SLIP * Actor.SLIDE_DRAG
		if not low:
			hold_frame("hero", "hurt", 0))
	if not await town.until(_landed, 2.0, run) or not await town.wait(0.2 if not low else 0.55, run, true):
		return false
	town.act_out("hero", "")
	if not await town.wait(0.35, run, true):
		return false
	hero.facing = Vector2.RIGHT
	return await town.wait(0.4, run, true)


## 이번에는 플레이어가 던집니다. 눈을 뭉쳐 쥐고 기다리다가, 공격 키를 누르면 던집니다. 누르고 있으면 판에서처럼 머리 위로 큰 것을 듭니다.
## 리드는 몸을 쏙 숙이고, 그 뒤에 서 있던 토비가 얼굴에 맞습니다.
func _throw(run: int) -> bool:
	world.dialog.close()
	var reed: Traveler = town.folk.reed
	town.act_out("reed", "")
	reed.facing = Vector2.LEFT
	town.act_out("hero", "pack")
	Sound.play("snow_pack", -6.0)
	if not await town.wait(0.5, run, true):
		return false
	mode = "toss"
	asking = true
	_pressed = false
	world.coach.ask("snowball")
	while not (_pressed and Input.is_action_pressed("attack")):
		if not await town._frame(run):
			return _put_down()
	asking = false
	var t := 0.0
	while Input.is_action_pressed("attack") or (t >= Rules.SNOW.tap and t < Rules.SNOW.grow):      # 크게 뭉치기 시작했으면 다 뭉쳐질 때까지 기다립니다
		t += town._tick()
		if t < Rules.SNOW.tap:
			hold_frame("hero", "throw", 0 if t < 0.05 else 1)
		elif t < Rules.SNOW.grow:
			hold_frame("hero", "heave", 0 if t < (Rules.SNOW.tap + Rules.SNOW.grow) * 0.5 else 1)
		else:
			hold_frame("hero", "heave", 2 if t < Rules.SNOW.grow + 0.06 else 3 + int(t * 6.0) % 2)
		if not await town._frame(run):
			return _put_down()
	mode = ""
	world.coach.ask("")
	world.coach.did("snowball")
	var big: bool = t >= Rules.SNOW.grow
	var toby: Traveler = town.folk.priest
	_pitch("hero", _spot("priest", TOBY), big, 0.0 if big else 0.12, func() -> void:
		_hit("priest", _spot("priest", TOBY), Vector2(1, -0.2), big)
		hold_frame("priest", "snowface", 0))
	var ducked := false
	while _balls.is_empty() or not _landed():
		if not _balls.is_empty() and not ducked:
			var ball: Snowball = _balls[0].ball
			if ball.position.x + (ball.to.x - ball.from.x) / ball.sec * DUCK >= reed.position.x:
				ducked = true
				_flow("reed", "dodge_sheathed", [3, 4, 5, 6, 6, 5, 4, 7], 0.07, town.act_out.bind("reed", ""))
		if not await town._frame(run):
			return false
		if toby.motion == "snowface":
			break
	return await town.wait(1.2, run, true)


## 도중에 맵을 처음부터 다시 열었습니다.
func _put_down() -> bool:
	mode = ""
	asking = false
	world.coach.ask("")
	return false


## 토비가 천천히 얼굴의 눈을 닦습니다. 눈이 떨어지는 장에서 부스러기가 집니다.
func _wipe(run: int) -> bool:
	world.dialog.close()
	for row: Array in WIPE:
		hold_frame("priest", "snowface", row[0])
		if row[0] in [3, 5, 6]:
			world.splash(_spot("priest", Vector2(3, -112)), Vector2.DOWN, 7, 0.35, SnowArt.BURST)
			Sound.play("snow_step_%d" % (row[0] % 5 + 1), -14.0, 0.1)
		if not await town.wait(row[1], run, true):
			return false
	return true


## 돌아서서 꼼지락거리더니, 제 머리만 한 눈덩이를 번쩍 들고 돌아섭니다.
func _behind(run: int) -> bool:
	var toby: Traveler = town.folk.priest
	town.act_out("priest", "")
	toby.facing = Vector2.UP
	toby.glee = 0.3
	for i in 3:
		Sound.play("snow_pack", -7.0 - i, 0.12)
		if not await town.wait(0.34, run, true):
			return false
	toby.glee = 0.0
	toby.facing = Vector2.LEFT
	_flow("priest", "heave", [0, 1, 2], 0.14, Callable(), [3, 4], 0.14)
	return await town.wait(0.6, run, true)


## 에일라가 활을 겨누듯 오래 겨누었다가 놓습니다. 막 일어서던 리드가 얼굴에 맞고 도로 넘어집니다.
func _loose(run: int) -> bool:
	var reed: Traveler = town.folk.reed
	_rise("reed")
	town.folk.elf.facing = (reed.position - town.folk.elf.position).normalized()
	_flow("elf", "throw", [0, 1, 2], 0.12)
	if not await town.wait(0.75, run, true):
		return false
	reed.facing = Vector2.LEFT
	if not await town.wait(0.2, run, true):
		return false
	_pitch("elf", _spot("reed", REED), false, 0.0, func() -> void:
		_hit("reed", _spot("reed", REED), Vector2.RIGHT, false)
		_knock_down("reed", Vector2.LEFT))
	return await town.until(func() -> bool: return _landed() and not reed.airborne(), 2.0, run) and await town.wait(0.4, run, true)


## 나무 밑을 지나던 리드의 머리 위로 가지의 눈이 푹 쏟아집니다. 바스락 소리에 올려다보다가 그대로 뒤집어쓰고, 눈을 인 채 가만히 앞을 봅니다.
func _dump(run: int) -> bool:
	var reed: Traveler = town.folk.reed
	if not await town.until(reed.idle, 4.0, run):
		return false
	_tree.shed()
	if not await town.wait(0.12, run, true):
		return false
	reed.facing = Vector2(-0.5, -1).normalized()
	if not await town.until(func() -> bool: return _tree.state == "bare", 2.0, run):
		return false
	reed.facing = Vector2(-0.5, 1).normalized()
	world.coat.dust("reed", CAP)
	world.shake(4.0)
	return await town.wait(1.5, run, true)


## 뜬 자리의 눈이 주르르 떨어지고, 돌로 깎은 화살표의 끝이 드러납니다. 에일라의 손이 멈춥니다. 먼 데를 보고 있는 셋의 등을 한 번 보고는, 쥐고 있던 눈으로 그 자리를 도로 덮고 꼭꼭 다독입니다.
## 아무 말도 표시도 하지 않습니다. 알아본 사람만 압니다.
func _find(run: int) -> bool:
	var elf: Traveler = town.folk.elf
	var at: Vector2 = _tip.get_parent().position + TIP_AT
	_flow("elf", "pack", [3], 0.1)
	_tip.visible = true
	world.splash(at, Vector2(0.4, 1), 18, 0.5, SnowArt.BURST)
	Sound.play("snow_hit_small", -13.0, 0.0)
	if not await town.wait(1.7, run, true):
		return false
	town.act_out("elf", "")
	elf.facing = Vector2(0.7, -1).normalized()
	if not await town.wait(1.1, run, true):
		return false
	elf.facing = DRIFTWARD
	_flow("elf", "pack", [3, 4, 5, 4, 5, 4], 0.15, Callable(), [4, 5, 6, 7], 0.12)
	for i in 2:
		if not await town.wait(0.3, run, true):
			return false
		_tip.visible = false
		world.splash(at, Vector2.DOWN, 6, 0.3, SnowArt.BURST)
		Sound.play("snow_step_%d" % (i + 3), -9.0, 0.05)
	if not await town.wait(0.7, run, true):
		return false
	Sound.play("snow_pack", -7.0)
	return await town.wait(1.0, run, true)


# --- 볼록한 눈 ---

## 눈더미를 걷어 낸 모습(bare)이나 덮인 모습으로 놓습니다.
func _uncover(id: String, bare: bool) -> void:
	_lay(_heaps[id].mound, not bare)
	_lay(_heaps[id].find, bare)


## 물건을 놓거나 치웁니다. 막는 자리가 있는 것은 길 찾기의 칸도 그 둘레만 다시 살핍니다.
func _lay(prop: Prop, on: bool) -> void:
	if prop == null or world.props.has(prop) == on:
		return
	prop.visible = on
	if on:
		world.props.append(prop)
	else:
		world.props.erase(prop)
	world._patched = false
	if prop.radius > 0.0:
		world.regrid(Rect2(prop.position, Vector2.ZERO).grow(prop.radius + 40.0))


## 주인공이 at 의 눈을 두어 번 쓸어 냅니다. 마지막에 id 의 눈 밑이 드러나고, 다 쓸면 then 을 부릅니다.
func _scoop(id: String, at: Vector2, then: Callable) -> void:
	world.hero.facing = (at - world.hero.position).normalized()
	_flow("hero", "pack", [0, 1], 0.14, func() -> void:
		_crumble(at)
		_flow("hero", "pack", [0, 1], 0.17, func() -> void:
			_crumble(at)
			_uncover(id, true)
			_flow("hero", "pack", [0, 0], 0.17, then)))


func _crumble(at: Vector2) -> void:
	world.splash(at + Vector2(0, -16), (at - world.hero.position).normalized() + Vector2(0, -0.4), 18, 0.6, SnowArt.BURST)
	Sound.play("snow_pack", -6.0, 0.15)


## 걷다가 볼록한 눈을 팝니다. 무엇이 나왔는지에 따라 말풍선으로 한마디씩 합니다.
func _dig(id: String) -> void:
	_digging = id
	var row: Dictionary = _rules.mounds[id]
	var at := Fight._point(row.at)
	var find: Prop = _heaps[id].find
	var near := world.hero.position.distance_to(at)
	if find and near < find.radius + 40.0:      # 눈 밑에서 나올 것을 밟고 서 있습니다. 한 걸음 물러나며 팝니다
		world.hero.slide = (world.hero.position - at).normalized() * (find.radius + 40.0 - near) * Actor.SLIDE_DRAG
	_scoop(id, at, func() -> void:
		_digging = ""
		world.hero.staged = ""
		town.mark(id)
		town.chat(row.say))


## 모루가 달려가 볼록한 자리를 쓸어 냅니다. 바위입니다. 쪼그린 채로 다음 말을 합니다.
func _sweep(run: int) -> bool:
	if not await town.until(func() -> bool: return town._road.is_empty(), 5.0, run):
		return false
	_scoop("bump", Fight._point(_rules.bump), hold_frame.bind("hero", "pack", 0))
	return await town.until(func() -> bool: return not _flows.has("hero"), 2.0, run)


# --- 판 ---

## 앞의 장면이 끝났고 아직 하지 않은 눈싸움 판이 있으면 시작합니다. 판이 끝나면 그 판의 id 가 끝난 것으로 적혀, 표의 장면이 이어집니다("after": "one").
## 그 앞의 장면이 나오는 동안에는 판에서 쓸 그림을 미리 읽어 둡니다.
func _mind_bouts() -> void:
	if world.snowfight == null:
		return
	var coming: Variant = BOUTS.find_key(town.playing)
	if coming != null:
		world.snowfight.prepare(coming)
	if _bout != "" or world.snowfight.on() or town.playing != "" or world.over or world.passage.busy or not world.hero.alive():
		return
	for id: String in BOUTS:
		if town.did(BOUTS[id]) and not town.did(id):
			_play(id)
			return


func _play(id: String) -> void:
	_bout = id
	town.target = {}
	var life := town._life
	var end: String = await world.snowfight.play(id)
	if life != town._life:      # 판 도중에 맵을 처음부터 다시 열었습니다
		return
	_bout = ""
	town.story().get_or_add("bouts", {})[id] = end
	town.mark(id)


## 판이 끝난 자리에서 저마다 meet 에 적힌 자리에 모여 섭니다. 멀리 있던 사람은 뛰어와, 모두 거의 함께 닿습니다.
func _gather(meet: Dictionary, run: int) -> bool:
	for id: String in meet:
		var to: Array = meet[id]
		var speed := clampf(town.who(id).position.distance_to(Fight._point(to)) / GATHER, 170.0, 430.0)
		town.send(id, Fight._point(to), Vector2(to[2], to[3]), speed)
		if id == "hero":
			town._stride = clampf(speed / Rules.HERO.speed, 0.5, 1.0)
	return await town.until(town.arrived, 5.0, run)


## 토비가 짐을 내려놓고 두 팔을 번쩍 듭니다(cheer 의 그림에는 짐이 없습니다).
func _put_pack_down() -> void:
	_pack.position = _spot("priest", Vector2(-62, -4))
	_pack.visible = true
	Sound.play("sack_drop", -6.0)
	world.splash(_pack.position, Vector2.ZERO, 12, 0.5, SnowArt.BURST)


func _take_pack_up() -> void:
	if not _pack.visible:
		return
	_pack.visible = false
	fade_out(town.folk.priest)
	town.act_out("priest", "")
	fade_in(town.folk.priest)
