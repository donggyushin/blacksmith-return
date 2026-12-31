extends Stage
## 서리 싸움터(맵 frost_field)에만 있는 일입니다: 북쪽 길의 셋째 날. 차례로 엎드리는 넷, 텅 빈 투구를 두드리는 리드, 마침내 붙는 토비의 불입니다.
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
const SHEETS := {"drop": ["priest/prone", "hero_bare/prone", "elf/prone", "reed/prone"], "knock": ["reed/knock"], "hush_flint": ["priest/flint"], "cheer": ["priest/cheer"]}

var _blade: Prop                       # 바닥에 누운 대검


func setup() -> void:
	_blade = Prop.new()
	_blade.setup("great_flat", Vector2.ZERO, false)
	_blade.visible = false
	world.people_layer().add_child(_blade)


func enter() -> void:
	halt()
	_blade.visible = false


func act(what: String, run: int) -> bool:
	match what:
		"drop": return await _drop(run)
		"knock": return await _knock(run)
		"up": return await _up(run)
		"hush_flint": hold_frame("priest", "flint", 0)
		"flint": return await _flint(run)
		"cheer": _cheer()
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
