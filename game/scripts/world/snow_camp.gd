class_name SnowCamp
extends Node2D
## 셋이 맞는 첫 저녁과 이튿날 아침(북쪽 길의 넷째 날): 플레이어가 하나씩 놓는 그릇 네 개, 엎어 둔 그릇 위에 얹는 눈뭉치와 잎, 산이 고는 밤.
## 대사와 차례와 자리는 tools/art/first_snow_camp.py 의 표에 있고, 표의 일 "camp <이름>" 을 first_snow.gd 가 act 로 넘깁니다.

const TOUCH := 3                       # 그릇이 땅에 닿는 장(set_l, set_r)
const GRIP := [Vector2(10, -24), Vector2(26, -22), Vector2(40, -16), Vector2(46, -11)]      # 그 몸짓의 장마다 오른손에 쥔 눈뭉치의 가운데(무릎 꿇은 자리에서)
const KNOCKS := {"chop": [[3, 6], "chop", -10.0]}      # 모루의 동작 → [그 장이 보일 때, 나는 소리, dB]
const ROAR := 4.6                      # 산이 한 번 고는 시간. 소리 mountain_snore 의 길이입니다
const SWELL := Vector4(0.2, 1.6, 3.4, 4.2)      # 그 소리가 커지기 시작해서 [x, y], 잦아드는 [z, w] 때. 땅도 이만큼 떨립니다
const TREMBLE := 1.6
const SHED := {"near": 1.1, "far": 2.1}      # 눈가루가 흘러내리기 시작하는 때. 먼 데는 카메라가 거기 닿을 때쯤입니다
const STREAM := 1.3                    # 눈가루 한 줄기가 흘러내리는 시간
const ROOF := Rect2(2040, 930, 500, 280)      # 바위 밑. 여기 앉은 사람에게는 눈이 쌓이지 않습니다
const DAWN := 0.6                      # 아침 눈밭의 반짝임
const SQUALL := 0.9                    # 고개의 눈발. 떠난 뒤에는 고개(PASS)에 다가갈수록 이만큼 굵어집니다
const PASS := Vector2(660, 380)
const EMBERLIT := Color(1.5, 1.32, 1.2)      # 저녁에 불에서 가장 먼 리드를 밝히는 만큼. 그대로 두면 불빛을 받는 둘 곁에서 혼자 까맣게 묻힙니다
const MOONLIT := Color(1.9, 1.7, 1.35)      # 밤에 흘러내리는 눈가루를 밝히는 만큼. 그대로 두면 푸른 눈밭에 묻혀 보이지 않습니다
const FLAKE := [Color("ffffff"), Color("e6eefc"), Color("cfdcf4")]

var stage: Stage
var _rules := {}
var _things := {}                      # 이름 → 저녁의 물건 하나(Sprite2D)
var _ball := Sprite2D.new()            # 손에 쥔 눈뭉치
var _air := Node2D.new()               # 처마에서 흘러내리는 눈가루와, 그릇에 떨어지는 눈송이
var _bits: Array[Dictionary] = []      # {"at", "way", "low": 닿는 높이, "big", "tone", "sway"}
var _taps := 0
var _last := []                        # 모루의 바로 앞에 보인 [동작, 장]
var _roar := 0.0                       # 산이 고는 남은 시간
var _shed := "near"                    # 눈가루가 흘러내리는 데(표의 shed)
var _t := 0.0


func setup(of: Stage) -> void:
	stage = of
	_rules = of.world._data.town.camp
	of.world.coat.shelter = ROOF
	var layer := of.world.people_layer()
	layer.add_child(self)
	for id: String in _rules.things:
		var row: Array = _rules.things[id]
		var one := Sprite2D.new()
		one.texture = load(Prop.DIR % (row[0] + ".png"))
		one.centered = false
		one.position = Vector2(row[1], row[2])
		one.offset = -Vector2(row[3], row[4])
		one.visible = id == "blown"
		layer.add_child(one)
		if id != "blown":
			_things[id] = one
	_ball.texture = load(Prop.DIR % "snowball.png")
	_ball.region_enabled = true
	_ball.region_rect = Rect2(0, 0, 28, 28)
	_ball.z_index = 1
	_ball.visible = false
	layer.add_child(_ball)
	_air.z_index = 1
	_air.draw.connect(_paint)
	layer.add_child(_air)


## 맵에 들어섰을 때와, 처음부터 다시 하거나 이어 할 때. 끝난 장면(stage.town.did)만 보고 그때의 모습으로 놓습니다.
func enter() -> void:
	_bits.clear()
	_air.self_modulate = Color.WHITE
	_air.queue_redraw()
	_roar = 0.0
	_last = []
	_ball.visible = false
	_lay(["ears"] if stage.town.did("bowls") and not stage.town.did("leave") else [])
	stage.town.who("reed").figure.lift = Color.WHITE
	if stage.town.did("camp"):
		stage.world.breeze.glitter = DAWN if stage.town.did("leave") else 0.0


func act(what: String, run: int) -> bool:
	var town := stage.town
	match what.get_slice(" ", 0):
		"lay":
			_lay(what.split(" ").slice(1))
		"table":
			_lay(what.split(" ").slice(1))
			town.who("reed").figure.lift = EMBERLIT
			stage.world.breeze.let_snow(-1.0, 0.0)
		"dim":         # 해가 지며 눈밭의 반짝임과 눈발이 잦아듭니다
			stage.later().tween_property(stage.world.breeze, "glitter", 0.0, 6.0)
			stage.world.breeze.let_snow(-1.0, 16.0)
		"dawn":        # 눈이 그친 아침. 눈밭이 다시 반짝입니다
			_lay(["ears"])
			stage.world.breeze.glitter = DAWN
			stage.world.breeze.let_snow(-1.0, 0.0)
		"record":      # 플레이어가 한 대로 적은 전적. 판을 건너뛰고 시작했으면 대본의 것입니다
			var bouts: Dictionary = town.story().get("bouts", {})
			var ends := [bouts.get("one", "won"), bouts.get("two", "lost")]
			return await town.tell([_rules.record["%d-%d" % [ends.count("won"), ends.count("lost")]]], run)
		"bowls":
			return await _bowls(run)
		"uneasy":      # 책을 덮고 무릎에 두 손을 올립니다
			stage.hold_frame("priest", "ears", 0)
		"cover":
			return await _cover(run)
		"top":
			return await _top(run)
		"ears":
			return await _ears(run)
		"sleep":       # 리드와 토비는 누워 있습니다. 리드는 눈을 뜨고 있고, 토비는 감고 있습니다
			_lay(["ears"])
			stage.hold_frame("reed", "peek", 0)
			stage.hold_frame("priest", "peek", 0)
			stage.world.breeze.let_snow(-1.0, 0.0)
		"wake":
			stage.hold_frame("priest", "peek", 1)
		"rumble":
			_rumble(what.get_slice(" ", 1) if what.get_slice_count(" ") > 1 else "near")
		"rise":
			return await _rise(run)
		"pick":
			return await _pick(run)
		"hold":
			return await _hold(run)
		"squall":
			stage.world.breeze.let_snow(SQUALL, 3.0)
		"lull":
			stage.world.breeze.let_snow(0.06, 2.0)
		"stow":
			return await _stow(run)
	return true


func key(action: String) -> bool:
	if stage.mode != "bowls":
		return false
	if action == "attack":
		_taps = 1      # 말을 넘기던 손으로 여러 번 눌러도 하나씩 놓습니다
	return true


func step(dt: float) -> void:
	_t += dt
	_knock()
	if stage.town.playing == "" and stage.town.did("leave"):
		stage.world.breeze.let_snow(lerpf(SQUALL, 0.06, smoothstep(300.0, 1500.0, stage.world.hero.position.distance_to(PASS))), 3.0)
	if _roar > 0.0:
		_roar -= dt
		var gone := ROAR - _roar
		var loud := smoothstep(SWELL.x, SWELL.y, gone) * (1.0 - smoothstep(SWELL.z, SWELL.w, gone))
		stage.world.shake(TREMBLE * loud)
		var ears: Sprite2D = _things.ears
		ears.offset.x = -_rules.things.ears[3] + (1.0 if loud > 0.3 and int(_t * 22.0) % 3 == 0 else 0.0)      # 그릇 위의 눈뭉치도 잘게 떱니다
		var spots: Array = _rules.shed[_shed]
		for i in spots.size():      # 줄기마다 조금씩 늦게 흘러내리기 시작합니다
			var t: float = (gone - SHED[_shed] - 0.35 * i) / STREAM
			if t > 0.0 and t < 1.0:
				for k in 3:
					if randf() < dt * 60.0 * sin(PI * t):
						_drift(Vector2(spots[i][0] + randfn(0.0, 7.0), spots[i][1] + randf_range(-4, 8)), spots[i][2] + randf_range(-10, 14), randf_range(45, 85))
	if _bits.is_empty():
		return
	for bit: Dictionary in _bits:
		bit.way.y = minf(bit.way.y + bit.pull * dt, bit.top)
		bit.at += bit.way * dt + Vector2(sin(_t * 2.0 + bit.sway) * 9.0 * dt, 0.0)
	_bits = _bits.filter(func(bit: Dictionary) -> bool: return bit.at.y < bit.low)
	_air.queue_redraw()


func _lay(ids: Array) -> void:
	for id: String in _things:
		_things[id].visible = ids.has(id)


## 감자를 써는 칼질의 소리.
func _knock() -> void:
	var shown: Array = stage.world.hero.figure.shown
	var now := [shown[0], shown[2]]
	if now == _last:
		return
	_last = now
	var knock: Array = KNOCKS.get(now[0], [[], "", 0.0])
	if now[1] in knock[0]:
		Sound.play(knock[1], knock[2], 0.12)


# --- 눈가루 ---

## 눈가루 하나. low 까지 떨어지면 없어집니다.
func _drift(at: Vector2, low: float, fall: float) -> void:
	_bits.append({"at": at, "way": Vector2(randf_range(-8, 8), fall * 0.3), "pull": fall * 2.2, "top": fall * 3.0, "low": low, "big": 2.0 if randf() < 0.75 else 4.0, "tone": FLAKE.pick_random(), "sway": randf() * TAU})


func _paint() -> void:
	for bit: Dictionary in _bits:
		_air.draw_rect(Rect2((bit.at * 0.5).round() * 2.0, Vector2.ONE * bit.big), Color(bit.tone, 0.92))


# --- 그릇 네 개 ---

## 공격 키를 누를 때마다 그릇을 하나씩 놓습니다. 셋을 놓은 뒤에도 그릇은 하나 남아 있고 안내도 그대로여서, 손이 버릇대로 넷째를 놓습니다.
## 넷째가 닿는 순간 곡과 안내가 함께 멎습니다. 모루의 손은 그릇 위에서 멈춰 있습니다.
func _bowls(run: int) -> bool:
	var town := stage.town
	_taps = 0
	stage.mode = "bowls"
	town.world.coach.ask("bowls")
	for i in 4:
		while _taps == 0:
			if not await town._frame(run):
				return _give_up()
		_taps = 0
		var hand := "set_l" if i < 2 else "set_r"
		_things["stack%d" % (3 - i)].visible = false
		if not await stage.play_frames("hero", hand, range(0, TOUCH), 0.06, run):
			return _give_up()
		stage.hold_frame("hero", hand, TOUCH)
		_things["bowl%d" % i].visible = true
		Sound.play("bowl_down", -3.0, 0.05)
		if i < 3 and not await stage.play_frames("hero", hand, range(TOUCH, 8), 0.06, run):
			return _give_up()
	stage.mode = ""
	town.world.coach.ask("")
	town.world.coach.did("bowls")
	Sound.stop_music(0.05)
	var at: Vector2 = _things.bowl3.position
	for i in 5:      # 빈 그릇에 눈송이가 하나씩 내려앉습니다
		_bits.append({"at": at + Vector2(randf_range(-10, 12), -150 - i * 44), "way": Vector2(0, 74), "pull": 0.0, "top": 74.0, "low": at.y - 6.0, "big": 2.0, "tone": FLAKE[0], "sway": i * 1.3})
	return true


## 도중에 맵을 처음부터 다시 열었습니다.
func _give_up() -> bool:
	stage.mode = ""
	stage.town.world.coach.ask("")
	return false


## 리드가 말없이 넷째 그릇을 집어 눈 위에 엎습니다. 그릇까지 그려져 있는 그림이라 놓인 그릇은 감춥니다.
func _cover(run: int) -> bool:
	var town := stage.town
	if not await town.wait(0.55, run, true):
		return false
	stage.hold_frame("reed", "cover", 0)
	_things.bowl3.visible = false
	for i in 9:
		stage.hold_frame("reed", "cover", i)
		if i == 2:      # 모루가 손을 거둡니다
			_withdraw(run)
		if i == 6:
			Sound.play("bowl_down", -9.0, 0.0)
		if not await town.wait(0.14, run, true):
			return false
	return await town.wait(0.45, run, true)


func _withdraw(run: int) -> void:
	if await stage.play_frames("hero", "set_r", range(TOUCH, 8), 0.11, run):
		stage.town.act_out("hero", "knelt")


## 모루가 가방에서 눈뭉치를 꺼내, 엎어 둔 그릇 위에 가만히 얹습니다.
func _top(run: int) -> bool:
	var town := stage.town
	if not await town.wait(1.1, run, true):
		return false
	Sound.play("cloth_wipe", -8.0)
	if not await town.wait(0.8, run, true):
		return false
	_ball.visible = true
	for i in TOUCH + 1:
		stage.hold_frame("hero", "set_r", i)
		_ball.position = town.world.hero.position + GRIP[i]
		if not await town.wait(0.15, run, true):
			_ball.visible = false
			return false
	_ball.visible = false
	_lay(["bowl0", "bowl1", "bowl2", "ball"])
	Sound.play("snow_step_2", -13.0, 0.0)
	if not await town.wait(0.4, run, true) or not await stage.play_frames("hero", "set_r", range(TOUCH, 8), 0.1, run):
		return false
	town.act_out("hero", "knelt")
	return await town.wait(0.4, run, true)


## 토비가 한참 봅니다. 짐을 뒤적이더니 마른 잎 두 장을 꺼내, 눈뭉치의 양옆에 하나씩 꽂습니다.
func _ears(run: int) -> bool:
	var town := stage.town
	if not await town.wait(1.5, run, true):
		return false
	Sound.play("cloth_wipe", -7.0)
	for i in 9:
		stage.hold_frame("priest", "ears", i)
		if i == 6:
			_lay(["bowl0", "bowl1", "bowl2", "ears"])
			Sound.play("snow_step_4", -14.0, 0.0)
		if not await town.wait(0.55 if i == 2 else 0.17, run, true):
			return false
	return await town.wait(0.9, run, true)


# --- 산이 고는 밤 ---

func _rumble(where: String) -> void:
	_air.self_modulate = MOONLIT
	_roar = ROAR
	_shed = where
	Sound.play("mountain_snore" if Sound.has("mountain_snore") else "snore", -2.0, 0.0)
	Sound.play("snow_slide", -20.0, 0.05)


## 둘이 천천히 일어나 앉아 바위 너머를 돌아봅니다. 토비가 조금 늦습니다.
func _rise(run: int) -> bool:
	stage.world.dialog.close()
	for i in range(1, 11):
		stage.hold_frame("reed", "peek", mini(i, 8))
		stage.hold_frame("priest", "peek", clampi(i - 2, 1, 8))
		if not await stage.town.wait(0.16, run, true):
			return false
	return true


# --- 떠나는 아침 ---

## 모루가 잎 두 장을 먼저 뽑아 챙기고, 그릇 위의 눈뭉치를 듭니다.
func _pick(run: int) -> bool:
	var town := stage.town
	var hero := town.world.hero
	for left: String in ["ball", "over"]:
		if not await stage.play_frames("hero", "set_r", range(0, TOUCH), 0.12, run):
			return false
		stage.hold_frame("hero", "set_r", TOUCH)
		if not await town.wait(0.25, run, true):
			return false
		_lay([left])
		_ball.visible = left == "over"
		Sound.play("snow_step_4" if left == "ball" else "snow_step_2", -14.0, 0.0)
		for i: int in [3, 2, 1, 0]:
			stage.hold_frame("hero", "set_r", i)
			_ball.position = hero.position + GRIP[i]
			if not await town.wait(0.12, run, true):
				_ball.visible = false
				return false
		if left == "ball" and not await town.wait(0.3, run, true):
			return false
	return true


## 일어나서 두 손에 든 눈뭉치를 가까이 가져와 봅니다.
func _hold(run: int) -> bool:
	var hero := stage.town.world.hero
	_ball.visible = false
	stage.fade_out(hero)
	hero.facing = Vector2.DOWN      # 오른쪽을 보는 그림 하나뿐이라, 시트의 첫 줄에 있습니다
	stage.hold_frame("hero", "keep", 2)
	stage.fade_in(hero)
	return await stage.town.wait(0.5, run, true) and await stage.play_frames("hero", "keep", range(2, 9), 0.11, run) and await stage.town.wait(0.5, run, true)


## 눈뭉치를 가방에 넣고, 엎어 둔 그릇도 챙깁니다.
func _stow(run: int) -> bool:
	var town := stage.town
	Sound.play("cloth_wipe", -7.0)
	stage.fade_out(town.world.hero)
	town.act_out("hero", "")
	stage.fade_in(town.world.hero)
	_lay([])
	return await town.wait(0.6, run, true)
