extends Stage
## 붉은 안개 숲(맵 red_forest)에만 있는 일입니다: 둘째 날의 저녁. 젖은 장작에 내려꽂는 대검, 다다다닥 이어지는 도마 소리, 하나씩 놓는 그릇과 스치는 식탁,
## "일마르"에서 멎는 국자, 떨어지는 숟가락, 안개에 비치는 그림자 인형극(shade_play.gd. shade_ 로 시작하는 일)입니다.
## 대사와 사람의 자리와 차례, 저녁의 물건들(맵 json 의 evening)은 tools/art/forest_story.py 의 표에 있고, 여기에는 표로 적을 수 없는 것만 둡니다.

## 그 장이 보이는 순간에 나는 소리: 동작 → [장들, 소리, dB]. 부싯돌은 불티도 튑니다.
const KNOCKS := {"flint": [[2, 6, 9], "pebbles", -5.0], "chop": [[3, 6], "chop", -8.0], "slurp": [[3], "slurp", -5.0]}
const STRIKE := Vector2(-14, -66)      # 부싯돌이 부딪는 자리(토비의 발에서)
const HIGH := 10                       # 대검을 머리 위로 치켜든 장(hero_great/overhead)
const DOWN := [1, 5, 10]               # 내려꽂는 장(hero_great/slam): 처음, 장작에 닿는 장, 끝
const START := Vector2(44, -6)         # 놀란 토비가 뒤로 펄쩍 뛰는 거리
const TOUCH := 3                       # 그릇이 땅에 닿는 장(set_l, set_r)
const GULP := 5                        # 쇳물을 들이켜다 굳는 장(priest/slurp)
const TALL := 1.6                      # 두 손을 치켜들고 있다가 들이켜는 시늉으로 바꾸기까지. 그림자(shade_play.gd 의 tall)와 맞춘 값입니다
const GLOW := [0.55, 0.0]              # 냄비를 데우는 대검의 [달아오른 정도, 불꽃]
const LOW_FIRE := -34.0                # 스튜 끓는 소리만 남기는 동안의 모닥불 소리
const LOW_POT := [-13.0, -5.0]         # 스튜 끓는 소리: 여느 때, 그것만 남았을 때
## 여기서 직접 시키는 몸짓. 틀이 쓰기 조금 전에 뒤에서 읽어 둡니다(rehearsal.gd). 나머지는 표에서 저절로 찾습니다.
const SHEETS := {
	"unpack": ["priest/down", "priest/rise"], "light": ["hero_great/run", "hero_great/overhead", "hero_great/slam"], "bowls": ["hero_bare/set_l", "hero_bare/set_r"],
	"serve": ["hero_bare/eat", "reed/eat", "elf/eat"], "pray": ["priest/grace"], "amen": ["priest/chat"], "shade_tall": ["priest/slurp"], "spoon": ["priest/sorry"], "palm": ["hero_bare/palm"],
}

## 무엇을 누르기를 기다리는지: "light" 불을 푸는 W, "bowls" 그릇을 놓는 공격 키. 시험(tests/town.gd)도 이것을 봅니다.
var mode := ""
var shades := ShadePlay.new()
var _rules := {}
var _things := {}                      # 이름 → 저녁의 물건 하나(Sprite2D)
var _blade := Sprite2D.new()           # 꽂힌 대검의 달아오른 쇠와 불꽃. 대검의 그림 위에 겹칩니다
var _steam := Node2D.new()
var _heat := 0.0
var _fire := 0.0
var _glowing: Tween
var _clock := 0.0
var _lit := false
var _taps := 0
var _last := {}                        # 사람 → 바로 앞에 보인 [동작, 장]
var _jolt := -1.0                      # 짐이 흠칫한 뒤로 흐른 시간
var _only_pot := 0.0                   # 스튜 끓는 소리만 남긴 정도(_mix)


func setup() -> void:
	_rules = world._data.evening
	for id: String in _rules.things:
		var row: Array = _rules.things[id]
		var one := Sprite2D.new()
		one.texture = load(Prop.DIR % (row[0] + ".png"))
		one.centered = false
		one.position = Vector2(row[1], row[2])
		one.offset = -Vector2(row[3], row[4])
		one.visible = false
		world.people_layer().add_child(one)
		_things[id] = one
	var sword: Sprite2D = _things.sword
	var size := sword.texture.get_size()
	_blade.texture = sword.texture
	_blade.centered = false
	_blade.offset = sword.offset
	_blade.material = ShaderMaterial.new()
	_blade.material.shader = preload("res://assets/shaders/hot_blade.gdshader")
	for part: Array in [["noise", Flame.noise()], ["cell", Vector4(0, 0, size.x, size.y)], ["hilt", Vector2(_rules.blade[0], _rules.blade[1])], ["tip", Vector2(_rules.blade[2], _rules.blade[3])]]:
		_blade.material.set_shader_parameter(part[0], part[1])
	sword.add_child(_blade)
	_steam.position = Fight._point(_rules.steam)
	_steam.z_index = 1
	_steam.draw.connect(_paint_steam)
	world.people_layer().add_child(_steam)
	shades.setup(world, town.camp.position)
	shades.teller = town.folk.priest


func enter() -> void:
	halt()
	mode = ""
	_last.clear()
	_jolt = -1.0
	_only_pot = 0.0
	_lay([])
	shades.cue("clear")
	Sound.still(false)


func _exit_tree() -> void:
	Sound.still(false)


func key(action: String) -> bool:
	match mode:
		"light":
			_lit = _lit or action == "skill_1"
			return true
		"bowls":
			if action == "attack":      # 놓는 동안 미리 누른 것 하나까지 받아 둡니다
				_taps = 1
			return true
	return false


func act(what: String, run: int) -> bool:
	var parts := what.split(" ")
	if what.begins_with("shade_"):
		_shade(what.trim_prefix("shade_"))
		return true
	match parts[0]:
		"lay": _lay(parts.slice(1))
		"unpack": return await _unpack(run)
		"hop": world.hero.air_speed = 300.0
		"light": return await _light(run)
		"bowls": return await _bowls(run)
		"serve": _serve()
		"pray": return await _pray(run)
		"still_ladle": hold_frame("hero", "stew", world.hero.figure.shown[2])
		"amen": return await _amen(run)
		"huh": hold_frame("priest", "slurp", GULP + 4)      # 그릇에서 입을 뗀 채 멍합니다
		"hush": _hush()
		"spoon": return await _spoon(run)
		"sorry": _sorry()
		"palm": return await _palm(run)
		"quiet": return await _quiet(run)
		"kindle": _kindle()
		"startle": _startle()
		"take_sword": _take_sword()
		_: push_error("붉은 안개 숲에 없는 일: " + what)
	return true


func step(dt: float) -> void:
	_mind_hands()
	if _things.sword.visible:
		_clock += dt
		for part: Array in [["heat", _heat], ["fire", _fire], ["clock", _clock]]:
			_blade.material.set_shader_parameter(part[0], part[1])
	_steam.visible = _things.pot.visible
	if _steam.visible:
		_steam.queue_redraw()
	if _jolt >= 0.0:
		_jolt += dt
		var pack := town.camp.prop("bigpack")
		if pack:
			pack.swell(0.15 * exp(-6.0 * _jolt) * sin(28.0 * _jolt))
		if _jolt > 1.2:
			_jolt = -1.0


## 부싯돌과 도마와 국그릇: 그 장이 막 보인 순간에 소리를 냅니다.
func _mind_hands() -> void:
	for id: String in ["hero", "priest"]:
		var one := town.who(id)
		var now: Array = [one.figure.shown[0], one.figure.shown[2]]
		if now == _last.get(id, []):
			continue
		_last[id] = now
		var knock: Array = KNOCKS.get(now[0], [])
		if knock.is_empty() or not one.visible or not now[1] in knock[0]:
			continue
		Sound.play(knock[1], knock[2], 0.12)
		if now[0] == "flint":
			world.sparks(one.position + STRIKE, Vector2(-0.6, 1), 7, 0.6)


# --- 저녁의 물건 ---

## 적은 것만 놓고 나머지는 치웁니다. 대검은 냄비를 데우는 만큼 달아오른 모습으로 돌아갑니다.
func _lay(ids: Array) -> void:
	for id: String in _things:
		_things[id].visible = ids.has(id)
	_glow(GLOW[0], GLOW[1])


## 꽂힌 대검이 달아오른 정도와 불꽃을 sec 초에 걸쳐 바꿉니다.
func _glow(heat: float, fire: float, sec := 0.0) -> void:
	if _glowing:
		_glowing.kill()
	if sec <= 0.0:
		_heat = heat
		_fire = fire
		return
	_glowing = later().set_parallel()
	_glowing.tween_property(self, "_heat", heat, sec)
	_glowing.tween_property(self, "_fire", fire, sec)


## 끓는 냄비에서 오르는 김.
func _paint_steam() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in 9:
		var x := fposmod(t * 0.34 + i / 9.0, 1.0)
		var at := Vector2(-14.0 + 28.0 * fposmod(i * 0.618, 1.0) + 7.0 * sin(t * 1.3 + i * 2.1) * x, -74.0 * x)
		_steam.draw_circle((at * 0.5).round() * 2.0, 3.0 + 9.0 * x, Color(1.0, 0.98, 0.94, 0.20 * sin(PI * minf(x * 1.15 + 0.05, 1.0))))


# --- 1. 밥 당번 ---

## 토비가 무릎을 꿇고 짐에서 냄비를 꺼내 놓습니다.
func _unpack(run: int) -> bool:
	town.act_out("priest", "down")
	if not await town.wait(0.75, run, true):
		return false
	_things.pot_down.visible = true
	Sound.play("pot_clang", -8.0)
	if not await town.wait(0.35, run, true):
		return false
	town.act_out("priest", "rise")
	return await town.wait(0.65, run, true)


## 모루가 대검을 들고 장작 앞에 섭니다. 플레이어가 불을 풀면(W) 머리 위로 치켜들었다가 장작에 내려꽂고, 젖은 장작이 화르륵 타오릅니다.
func _light(run: int) -> bool:
	var hero := world.hero
	if hero.held != "great":
		fade_out(hero)
		hero.wield("great")
		fade_in(hero)
	town.send("hero", Fight._point(_rules.stab), Vector2.RIGHT)
	town.look(town.camp.position + Vector2(76, -74), 1.3, 1.5)      # 놀란 토비가 말할 때, 불 건너편의 리드가 그 초상화에 가리지 않는 자리
	if not await town.until(town.arrived, 3.0, run):
		return false
	hero.warm(1.0)
	_lit = false
	mode = "light"
	world.coach.ask("release")
	while not _lit:
		if not await town._frame(run):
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
			_blaze_up()
		if not await town.wait(0.055, run, true):
			return false
	if not await town.wait(0.45, run, true):
		return false
	# 불길이 솟은 사이에 대검을 꽂아 둔 채 손을 놓습니다. 그림이 맨손의 모루와 꽂힌 대검으로 갈립니다
	fade_out(hero)
	hero.sheathe()
	hero.cool()
	hero.staged = ""
	_things.sword.visible = true
	_glow(1.0, 1.0)
	_glow(GLOW[0], GLOW[1], 3.2)
	fade_in(hero)
	return await town.wait(0.8, run, true)


## 화르륵. 불길이 둘레의 안개를 걷어 내고, 토비가 펄쩍 뜁니다.
func _blaze_up() -> void:
	var camp := town.camp
	Sound.play("fire_burst", 0.0, 0.0)
	Sound.play("great_land", -6.0)
	world.shake(12.0)
	world.mist.open(camp.position, 900.0, 4.0)
	world.ending.burst(camp.position, 0.55)
	camp.turn({"fire": [1.8, 0.08]})
	later(camp).tween_callback(camp.burn.bind(0.85, 2.6)).set_delay(0.7)
	for i in 44:
		world.ember(camp.position + Vector2(randf_range(-34, 34), randf_range(-30, 4)), Vector2(randf_range(-240, 240), randf_range(-420, -60)))
	# 등에 짐을 멘 그림(panic, down)밖에 없어, 돌을 쥐고 앉은 채로 뛰었다가 떱니다
	var toby: Traveler = town.folk.priest
	var from := toby.position
	var to := from + START
	hold_frame("priest", "flint", 0)
	var jump := later()
	jump.tween_method(func(x: float) -> void:
		toby.position = from.lerp(to, x)
		toby._air = 150.0 * x * (1.0 - x), 0.0, 1.0, 0.34)
	jump.tween_callback(func() -> void: toby._squash = 1.0)
	jump.tween_method(func(x: float) -> void: toby.position.x = to.x + roundf(2.0 * sin(x * 70.0) * (1.0 - x)), 0.0, 1.0, 1.3)


# --- 2. 그릇 네 개 ---

## 누를 때마다 그릇을 하나씩 나란히 놓습니다. 왼쪽 둘은 왼손의 그림, 오른쪽 둘은 오른손의 그림입니다.
func _bowls(run: int) -> bool:
	_taps = 0
	mode = "bowls"
	world.coach.ask("bowls")
	for i in 4:
		while _taps == 0:
			if not await town._frame(run):
				world.coach.ask("")
				return false
		_taps = 0
		world.coach.ask("")
		world.coach.did("bowls")
		var hand := "set_l" if i < 2 else "set_r"
		_things["stack%d" % (3 - i)].visible = false
		if not await play_frames("hero", hand, range(0, TOUCH), 0.06, run):
			return false
		hold_frame("hero", hand, TOUCH)
		_things["bowl%d" % i].visible = true
		Sound.play("bowl_down", -3.0, 0.05)
		if i < 3 and not await play_frames("hero", hand, range(TOUCH, 8), 0.06, run):
			return false
	mode = ""
	return await _remember(run)


## 넷째 그릇에서 손이 멎습니다. 둘레의 소리가 뚝 끊기고, 화덕 불빛이 비친 식탁이 아주 짧게 스칩니다.
func _remember(run: int) -> bool:
	if not await town.wait(0.5, run, true):
		return false
	Sound.still(true)
	if not await town.wait(0.6, run, true):
		return false
	Sound.play("supper_far", 0.0, 0.0)
	world.ending.glimpse("table", 0.5)
	if not await town.wait(1.5, run, true):
		return false
	Sound.still(false)
	if not await play_frames("hero", "set_r", range(TOUCH, 8), 0.11, run):
		return false
	town.act_out("hero", "knelt")
	return true


# --- 3. 인사 ---

## 저마다 그릇을 듭니다. 국자를 젓는 중인 모루는 그대로 둡니다.
func _serve() -> void:
	for id: String in ["reed", "elf"] + (["hero"] if town._pose == "" else []):
		hold_frame(id, "eat", 0)


## 토비가 눈을 감고 두 손을 모읍니다. 그대로 말합니다.
func _pray(run: int) -> bool:
	world.dialog.close()
	return await play_frames("priest", "grace", range(0, 5), 0.1, run)


## 두 손을 풀고 숟가락을 듭니다.
func _amen(run: int) -> bool:
	world.dialog.close()
	if not await play_frames("priest", "grace", [8, 9, 10, 11], 0.12, run):
		return false
	town.act_out("priest", "chat")
	return true


# --- 4. 전설 ---

## 그림자 인형극의 한 대목. 이야기꾼의 몸짓이 그림자와 함께 가야 하는 것만 여기서 맞춥니다.
func _shade(what: String) -> void:
	shades.cue(what)
	match what:
		"tall":
			later().tween_callback(town.act_out.bind("priest", "slurp")).set_delay(TALL)
		"freeze":
			halt()
			hold_frame("priest", "slurp", GULP)


## 바람도 불도 스튜도 그 순간에 멎습니다.
func _hush() -> void:
	world.dialog.close()
	Sound.still(true)


## 고요한 가운데 토비의 숟가락이 떨어지고, 모닥불이 톡 튀면서 소리가 돌아옵니다.
func _spoon(run: int) -> bool:
	if not await play_frames("priest", "sorry", [0, 1], 0.09, run):
		return false
	hold_frame("priest", "sorry", 2)
	Sound.play("spoon_drop", 0.0, 0.0)
	if not await town.wait(0.8, run, true):
		return false
	Sound.play("fire_pop", -2.0, 0.0)
	Sound.still(false)
	for i in 9:
		world.ember(town.camp.position + Vector2(randf_range(-8, 8), -26), Vector2(randf_range(-70, 70), randf_range(-190, -70)))
	return await town.wait(0.4, run, true)


## 떨어진 숟가락을 두고 두 번 거푸 절합니다. 말하는 동안 이어집니다.
func _sorry() -> void:
	_things.spoon.visible = true
	later().tween_method(func(frame: float) -> void: hold_frame("priest", "sorry", int(frame)), 3.0, 15.0, 1.9)


# --- 5. 그날 밤 ---

## 장갑 낀 손을 펴서 내려다봅니다.
func _palm(run: int) -> bool:
	world.dialog.close()
	return await play_frames("hero", "palm", range(0, 7), 0.14, run)


## 곡이 사라지고 모닥불도 잦아들어, 스튜 끓는 소리만 남습니다. 편 손을 천천히 쥡니다.
func _quiet(run: int) -> bool:
	world.dialog.close()
	Sound.stop_music(1.6)
	later().tween_method(_mix, 0.0, 1.0, 1.2)
	return await town.wait(2.0, run, true) and await play_frames("hero", "palm", [8, 9, 10, 11], 0.18, run)


## 모닥불과 스튜의 소리. 0 이면 여느 때, 1 이면 스튜만 들립니다.
func _mix(only_pot: float) -> void:
	_only_pot = only_pot
	Sound.level("fire", lerpf(Campsite._loud(town.camp.size), LOW_FIRE, only_pot))
	Sound.level("pot", lerpf(LOW_POT[0], LOW_POT[1], only_pot))


## 장작 속의 대검이 조금 더 따뜻하게 밝아집니다. 스튜 소리만 남아 있었으면 잦아든 소리도 돌아옵니다.
func _kindle() -> void:
	_glow(1.0, 0.34, 2.8)
	if _only_pot > 0.0:
		later().tween_method(_mix, _only_pot, 0.0, 2.0)


# --- 7. 그다음과 이튿날 아침 ---

## 바위 앞의 짐이 흠칫합니다. 토비는 그 뒤에 있습니다.
func _startle() -> void:
	Sound.play("cloth_wipe", -5.0)
	_jolt = 0.0


## 꽂아 둔 대검을 도로 듭니다. 냄비를 거두느라 다른 물건도 모두 치웁니다.
func _take_sword() -> void:
	_lay([])
	world.hero.wield_great()
