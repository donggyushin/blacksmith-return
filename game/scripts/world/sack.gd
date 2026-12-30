class_name Sack
extends Drama
## 붉은 안개 숲(red_forest)에서 고블린에게 감자 자루를 빼앗기고 늑대 떼를 만나는 장면(기획서 4.7.5 의 둘째 날). 자리와 대사는 tools/art/red_fights.py 에 적습니다(맵 json 의 sack).
## snatch 첫 빈터의 어귀: 토비가 저녁거리라며 감자 자루를 들어 보입니다. 뒤에서 살금살금 다가온 고블린이 낚아채 달아나고, 넷이 빈터 한가운데까지 쫓아갑니다.
##        낄낄대던 고블린 셋이 얼어붙습니다. 안개 속에 눈이 하나씩 켜집니다. 고블린들은 토비의 뒤에 숨고 넷은 등을 맞댑니다. 늙은 늑대가 울면, 그 자리에서 사방의 늑대와 싸웁니다.
## gone   이긴 뒤: 돌아보니 고블린도 자루도 없습니다. 흘리고 간 감자가 서쪽으로 이어져 있습니다. 감자는 그 뒤로도 남아 길을 알려 줍니다.
## 고블린은 싸우는 적이 아니라(Rascal) 벨 수 없습니다. 싸움이 벌어진 틈에 저희끼리 빠져나갑니다.
## 걷고, 말하고, 카메라를 옮기는 것은 바탕(drama.gd)에 있습니다.

const LANE := "sack"            # 되풀이하는 바람 소리의 갈래(Sound.loop)
const TENSE := ["drums_of_the_deep", -3.0, 8.0]      # 눈이 켜질 때부터 싸움이 시작될 때까지의 곡
const GANG := {"thief": "goblin_knife", "sling_a": "goblin_sling", "sling_b": "goblin_sling"}
const HASTE := 345.0            # 고블린이 자루를 들고 달리는 빠르기
const COWER := 3.4              # 싸움이 시작된 뒤 토비의 뒤에 웅크리고 있는 시간. 그 뒤에 SLIP 초마다 하나씩 빠져나갑니다
const SLIP := 0.34
const AFAR := 1500.0            # 이긴 뒤의 장면은 빈터에서 이만큼 안에 있을 때만 나옵니다
const ARMS := {"priest": Vector2(-17, -66), "goblin_knife": Vector2(-27, -90)}      # 왼쪽(고블린은 오른쪽)을 볼 때, 자루의 밑이 놓이는 자리. 토비는 가슴에 안고, 고블린은 등짐 위에 얹습니다(머리 뒤로 그림)
const POTATO := preload("res://assets/props/potatoes.png")      # 한 칸 16x12
const SHEETS := [["goblin_knife", "sneak"], ["goblin_knife", "snatch"], ["priest", "panic"], ["goblin_knife", "run"], ["goblin_knife", "tease"], ["goblin_sling", "laugh"], ["goblin_sling", "hurt"], ["goblin_knife", "hurt"],
	["goblin_sling", "run"], ["wolf", "idle"], ["reed", "draw"], ["reed", "ready"], ["elf", "ready"], ["wolf", "howl"], ["wolf", "prowl"]]      # 처음 쓰는 순간에 멈칫하지 않게 미리 읽어 둘 그림

var _gang := {}                 # 고블린 셋(GANG 의 이름 → Rascal)
var _sack := Sprite2D.new()     # 감자 자루와, 지금 그것을 든 사람. 없으면 보이지 않습니다
var _holder: Node2D
var _giggle := -1.0             # 다음 낄낄 소리까지. 음수면 웃지 않습니다
var _slipping := -1.0           # 싸움이 시작된 뒤의 시간. 음수면 고블린이 곁에 없습니다
var _trail := Node2D.new()      # 고블린이 흘리고 간 감자
var _wail := -1.0               # 늙은 늑대가 운 시간. 음수면 울지 않습니다


## 이야기 속의 고블린. 연출이 정해 주는 동작(staged)이 있으면 그것을 그리고, 없으면 나루터의 사람들처럼 걷고 섭니다.
class Rascal extends Traveler:
	var staged := ""
	var staged_frame := 0

	func step(dt: float) -> void:
		if staged == "":
			super(dt)
			return
		_age += dt
		_speed = 0.0
		figure.show_frame(staged, staged_frame, facing)
		head = tall - figure.position.y + 14.0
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
	_sack.texture = load("res://assets/props/sack_potato.png")
	_sack.centered = false
	_sack.offset = Vector2(-28, -46)
	_sack.visible = false
	world.people_layer().add_child(_sack)
	_trail.visible = false
	_trail.draw.connect(_draw_trail)
	world.floor_layer().add_child(_trail)
	_warming = SHEETS.duplicate()


func stop() -> void:
	super()
	_giggle = -1.0
	_hush_old()
	_leave()
	Sound.stop_loop(0.0, LANE)


func _exit_tree() -> void:
	Sound.stop_loop(0.0, LANE)      # 되풀이하는 소리는 맵이 바뀌어도 흐릅니다


func _open(_act: String) -> void:
	_snatch()


func _after() -> void:
	if world.fight != 1 or not world._seen.has(0) or did("gone"):
		return
	if world.hero.position.distance_to(_at(_rules.middle)) < AFAR:
		_gone()
	else:      # 이 장면이 생기기 전의 기록으로 이어 해서 벌써 한참 앞에 있는 사람을 빈터로 되부르지 않습니다
		_mark("gone")
		_trail.visible = true


## 늑대는 장면을 보기 전에는 눈을 감고 숨어 있습니다(Wolf.shut).
func _lay() -> void:
	_leave()
	_trail.visible = did("gone")
	if world.fight == 0:
		for foe in world.foes:
			if foe is Wolf:
				foe.facing = (_at(_rules.middle) - foe.position).normalized()
				(foe as Wolf).shut = not world._seen.has(0)


func _mind(dt: float) -> void:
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
		one.visible = false
		if world.mist:
			world.mist.lamp(one, 0.0)
	_slipping = -1.0
	_carry(null)


func _carry(who: Node2D) -> void:
	_holder = who
	_sack.visible = who != null
	if who != null and _sack.get_parent() != who:
		_sack.reparent(who, false)
		_sack.show_behind_parent = who is Rascal


func _mind_sack() -> void:
	if _holder == null:
		return
	var figure: Figure = _holder.get("figure")
	var thief := _holder is Rascal
	var at: Vector2 = ARMS[figure.who]
	var way: Vector2 = _holder.get("facing")
	var side := (1.0 if way.x >= 0.0 else -1.0) if thief else (-1.0 if way.x > 0.0 else 1.0)
	var hop := absf(sin(world.clock * 11.0)) * 4.0 if thief and (_holder as Rascal).staged == "" and not (_holder as Rascal).idle() else 0.0
	_sack.position = (Vector2(at.x * side, at.y - hop) + figure.position).round()
	_sack.flip_h = side < 0.0
	_sack.modulate = Color.WHITE.lerp(Color(Mist.PALE, 0.0), 1.0 - world.mist.seen(_holder.position)) if world.mist and thief else Color.WHITE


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
	_near_by(world.hero, _at(at.stand.hero), 430.0)      # 멀리서 이겼으면, 화면 밖에서 가까이 옮겨 와 걸어 들어옵니다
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
	_mark("gone")
	_close()


## 길에 하나씩 떨어진 감자(tools/art/potatoes.py).
func _draw_trail() -> void:
	var kinds := POTATO.get_width() / 16
	for i in (_rules.gone.trail as Array).size():
		var at := _at(_rules.gone.trail[i])
		_trail.draw_rect(Rect2(at + Vector2(-6, -2), Vector2(14, 4)), Color(0.08, 0.03, 0.03, 0.4))
		_trail.draw_texture_rect_region(POTATO, Rect2(at + Vector2(-8, -11), Vector2(16, 12)), Rect2(i * 2 % kinds * 16, 0, 16, 12))
