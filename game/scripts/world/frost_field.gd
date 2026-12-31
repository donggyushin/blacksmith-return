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
	"bow": ["hero_bare/bow"], "shoot": ["armour_spear/refit"], "refit": ["armour_spear/walk_askew"], "pass": ["armour_spear/warm"], "warm": ["armour_spear/puzzled"], "aghast": ["priest/sorry"]}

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

## 손으로 하는 놀이가 나오는 동안 그 이름: "bow" 활. 아니면 "" 입니다.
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
var _puzzled := -1.0                   # 제 손과 꺼진 불을 번갈아 보기 시작한 뒤의 시간. 음수면 아닙니다


func setup() -> void:
	_rules = world._data.town.night
	_blade = Prop.new()
	_blade.setup("great_flat", Vector2.ZERO, false)
	_blade.visible = false
	world.people_layer().add_child(_blade)
	_guest = Husk.new()
	_guest.visible = false
	world.people_layer().add_child(_guest)
	_guest.setup(world, "armour_spear")
	_ring.draw.connect(_draw_ring)
	_ring.visible = false
	world.add_child(_ring)


func enter() -> void:
	halt()
	mode = ""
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
	return false


func step(dt: float) -> void:
	_fly(dt)
	if _suit and _guest.visible == _suit.gone:      # 싸움이 불러냈거나, 그 싸움을 다시 합니다
		_guest.visible = not _suit.gone
	if _guest.visible:
		_guest.step(dt)
	if _puzzled >= 0.0:
		_puzzled += dt
		_guest.pose("puzzled", int(_puzzled / PUZZLE) % 8)


func act(what: String, run: int) -> bool:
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
	town.camp.turn({"gear": ["ring", "pack"], "fire": [0.14, 0.25]})      # 작은 불씨가 하나 앉습니다
	if not await town.wait(1.15, run, true):
		return false
	Sound.play("fire_rush", -5.0, 0.0)
	town.camp.turn({"gear": ["ring", "pack"], "fire": [1.25, 0.14]})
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
