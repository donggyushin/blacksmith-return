class_name LastThrow
extends Node2D
## 마지막 한 판의 끝(북쪽 길의 넷째 날): 모루와 에일라만 남아 마주 섭니다. 플레이어가 누르고 있는 동안 두 사람의 눈뭉치가 자꾸 커지고, 손을 떼면 함께 놓아 공중에서 부딪혀 터집니다.
## 그 소리에 큰 나무가 이고 있던 눈이 통째로 무너집니다(avalanche.gd).
## 대사와 차례는 tools/art/first_snow_last.py 의 표에 있고, 표의 일 "last <이름>" 을 first_snow.gd 가 act 로 넘깁니다:
##   face      리드와 토비가 눈사람인 채로 남습니다
##   throw     플레이어가 마지막 눈뭉치를 뭉쳐 놓습니다. 터진 눈가루가 다 가라앉을 무렵 끝납니다
##   creak, fall, bury, clear, pop <누구>, laugh, hush    나무와 눈더미와 네 머리
##   out       눈더미에서 나와 섭니다. 화면에 보이지 않는 동안에 부릅니다
##   shine     구름이 갈라져, 낮은 햇살이 나무 위에서부터 빈터로 쓸고 내려옵니다. 지나간 자리의 눈이 반짝입니다

const GROW := [0.0, 0.5, 1.2, 2.0]      # 누르고 있으면 이때마다 눈뭉치가 커집니다. 처음은 배에 안고 드는 동안입니다
const WIDE := [74, 92, 114, 138]        # 그때의 지름(tools/art/snow_sheets.py 의 HOIST 와 같음)
const HOLD := [[0, 0], [1, 2], [3, 4], [5, 6]]      # 그때 되풀이하는 hoist 의 장
const ART := preload("res://assets/props/snowball_huge.png")      # 구르는 여덟 장이 지름마다 한 줄씩
const SIDE := 144.0
const FLY := 0.46                       # 손을 떠나 가운데에서 부딪히기까지(느려지지 않았을 때)
const SLOW := [0.22, 0.26]              # 이만큼 날아간 뒤부터 세상이 이만큼의 빠르기로 흐릅니다
const RISE := 40.0                      # 날아가는 길의 가운데가 솟는 높이
const MEET := 168.0                     # 부딪히는 높이(발에서)
const DRIFT := 2.6                      # 터진 눈가루가 반짝이며 내려앉는 시간
const WAY := Vector2(0.42, 0.91)        # 햇살의 앞이 가는 쪽
const EDGE := 520.0                     # 그 앞이 흐린 폭
const SWEEP := [-1300.0, 2100.0, 5.8]   # 햇살의 앞이 나무의 발에서 잰 어디서 어디까지 가는지와, 걸리는 초. 내려온 카메라가 멎을 무렵 이정표 앞의 사람들에게 닿습니다
const PUFF := 1.05                      # 눈가루의 구름이 부풀었다가 흩어지는 시간
const SHARDS := preload("res://assets/props/snow_shards.png")     # 터져서 튀는 눈덩이 여덟. 큰 것부터
const SHARD := Vector2(36, 28)
const LUMP := preload("res://assets/props/snow_lump_a.png")

var stage: Stage
var avalanche := Avalanche.new()
## 눈뭉치를 들고 있는 동안, 이번에 새로 누른 것인지.
var pressed := false
var _size := 0
var _t := -1.0                          # 눈뭉치 둘이 날아가는 중이면 그 길의 얼마인지(0~1)
var _from := {}                         # 사람 → 손을 떠난 자리
var _floor := 0.0                       # 두 사람이 선 높이
var _cloud := ColorRect.new()
var _puff := -1.0                       # 눈가루의 구름이 터진 뒤의 시간
var _shards: Array[Dictionary] = []
var _specks: Array[Dictionary] = []
var _swept := -INF                      # 햇살의 앞이 지금 있는 자리
var _lumps := {}                        # 눈사람인 채로 남은 사람 → 눈덩이


func setup(of: Stage) -> void:
	stage = of
	z_index = 1
	visible = false
	of.world.people_layer().add_child(self)
	var powder := ShaderMaterial.new()
	powder.shader = load("res://assets/shaders/powder.gdshader")
	for tone: Array in [["lit", SnowArt.LIT], ["mid", SnowArt.MID], ["low", SnowArt.LOW]]:
		powder.set_shader_parameter(tone[0], tone[1])
	_cloud.material = powder
	_cloud.size = powder.get_shader_parameter("size") if powder.get_shader_parameter("size") else Vector2(560, 460)
	_cloud.visible = false
	add_child(_cloud)
	of.world.glows.also(_cast)
	avalanche.world = of.world
	of.add_child(avalanche)
	avalanche.setup(of.world.props[of.world.props.find_custom(func(prop: Prop) -> bool: return prop.kind == "giant_snow")])
	for id: String in ["reed", "priest"]:
		var lump := Sprite2D.new()
		lump.texture = LUMP
		lump.centered = false
		lump.offset = Vector2(-LUMP.get_width() * 0.5, -LUMP.get_height() + 6.0)      # actors/snow_kid.gd 의 눈사람과 같은 자리
		lump.visible = false
		of.town.folk[id].add_child(lump)
		_lumps[id] = lump


## 장면 없이 그때의 모습으로. done 이면 눈이 다 무너지고 이정표가 선 뒤입니다.
func enter(done: bool) -> void:
	pressed = false
	visible = false
	_t = -1.0
	_puff = -1.0
	_swept = -INF
	_cloud.visible = false
	_shards.clear()
	_specks.clear()
	for id: String in _lumps:
		_lumps[id].visible = false
	avalanche.reset(done)
	stage.world.breeze.glitter = 1.0 if done else 0.0


func act(what: String, run: int) -> bool:
	var town := stage.town
	match what.get_slice(" ", 0):
		"face":
			stage.world.snowfight.melt()      # 판에서 눈사람이 된 그대로 이어받습니다. 눈을 씌운 뒤에 걷으면 씌운 눈까지 떨어집니다
			for id: String in _lumps:
				_lumps[id].visible = true
				stage.world.coat.lay(town.who(id), 1.0)
		"throw":
			return await _throw(run)
		"creak":
			avalanche.creak()
		"fall":
			avalanche.fall()
			return await town.until(avalanche.white, 4.0, run)
		"bury":
			for id: String in _lumps:
				_lumps[id].visible = false
			avalanche.bury({"hero": stage.world.hero, "reed": town.who("reed"), "elf": town.who("elf"), "priest": town.who("priest")})
		"clear":
			avalanche.clear(1.1)
		"pop":
			avalanche.pop(what.get_slice(" ", 1))
		"laugh":
			avalanche.laugh(true)
		"hush":
			avalanche.laugh(false)
		"out":
			avalanche.dig_out()
			stage.world.coat.clear()
			for id: String in ["hero", "reed", "elf", "priest"]:      # 모두 머리와 어깨에 눈을 이고 있습니다
				stage.world.coat.dust(id, 1.7)
		"shine":
			_swept = SWEEP[0]
			var move := stage.later().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)      # 그리기 전에 움직여야, 빛을 하늘빛으로 넘기는 순간에 한 장이 번쩍이지 않습니다
			move.tween_property(self, "_swept", SWEEP[1], SWEEP[2])
			move.parallel().tween_property(stage.world.breeze, "glitter", 1.0, SWEEP[2] * 0.6).set_delay(SWEEP[2] * 0.4)
			move.tween_callback(func() -> void:
				_swept = -INF
				stage.world.daylight.turn("honey"))
	return true


func step(dt: float) -> void:
	avalanche.step(dt)
	if _t >= 0.0:
		_t += dt / FLY * (1.0 if _t < SLOW[0] else SLOW[1])
		if _t >= 1.0:
			_clash()
	if _puff >= 0.0 and not stage.world.halted():      # 맞부딪혀 멈춘 동안에는 구름도 멈춰 있습니다
		_puff += dt
		(_cloud.material as ShaderMaterial).set_shader_parameter("t", _puff / PUFF)
		_cloud.visible = _puff < PUFF
		if _puff >= PUFF:
			_puff = -1.0
	for one: Dictionary in _shards.duplicate():
		one.way.y += 1300.0 * dt
		one.at += one.way * dt
		one.lean += one.way.x * 0.006 * dt
		if one.at.y > one.floor and one.way.y > 0.0:
			_shards.erase(one)
			stage.world.splash(one.at + position, Vector2.ZERO, 5, 0.4, SnowArt.BURST)
	for one: Dictionary in _specks.duplicate():
		one.life -= dt
		one.way = one.way * maxf(0.0, 1.0 - 2.6 * dt) + Vector2(sin(one.life * 3.0 + one.seed) * 16.0, 64.0) * dt
		one.at += one.way * dt
		if one.life <= 0.0:
			_specks.erase(one)
	visible = _t >= 0.0 or _puff >= 0.0 or not _shards.is_empty() or not _specks.is_empty()
	if visible:
		queue_redraw()


## 땅과 사람에게 드는 햇살. 둘레를 비추는 다른 빛과 같은 셈으로 그립니다(glows.gd). 하늘빛이 그때의 것(honey)이 되도록 모자란 만큼만 더합니다.
func _cast(on: Node2D) -> void:
	if _swept == -INF:
		return
	var sky := stage.world.sky.color
	var sun: Color = Daylight.HOURS.honey[0]
	var light := Color(maxf(sun.r - sky.r, 0.0), maxf(sun.g - sky.g, 0.0), maxf(sun.b - sky.b, 0.0))
	var way := WAY.normalized()
	var side := way.orthogonal() * 4000.0
	var head: Vector2 = avalanche.home() + way * _swept
	var edge := head - way * EDGE
	var back := head - way * 6000.0
	on.draw_polygon([back - side, back + side, edge + side, edge - side], [light, light, light, light])
	on.draw_polygon([edge - side, edge + side, head + side, head - side], [light, light, Color.BLACK, Color.BLACK])


# --- 눈뭉치 ---

## 둘이 함께 눈을 뭉쳐 머리 위로 듭니다. 누르고 있으면 자꾸 커지다가, 손을 떼면 함께 던집니다.
func _throw(run: int) -> bool:
	var town := stage.town
	var world := stage.world
	world.dialog.close()
	for id: String in ["hero", "elf"]:
		town.act_out(id, "pack")
	Sound.play("snow_pack", -6.0)
	if not await town.wait(0.55, run, true):
		return false
	stage.mode = "toss"
	stage.asking = true
	pressed = false
	world.coach.ask("snow_last")
	while not (pressed and Input.is_action_pressed("attack")):
		if not await town._frame(run):
			return _put_down()
	stage.asking = false
	_size = 0
	var t := 0.0
	while Input.is_action_pressed("attack") or t < GROW[1] + 0.25:      # 톡 눌러도 머리 위로 드는 데까지는 갑니다
		t += town._tick()
		var now := GROW.rfind_custom(func(at: float) -> bool: return t >= at)
		if now != _size:
			_size = now
			_swell()
		_bear("hero", t)
		_bear("elf", t + 0.09)
		if not await town._frame(run):
			return _put_down()
	stage.mode = ""
	world.coach.ask("")
	world.coach.did("snow_last")
	_floor = (world.hero.position.y + town.who("elf").position.y) * 0.5 + 1.0
	position = Vector2(0.0, _floor)
	for id: String in ["hero", "elf"]:
		var who := town.who(id)
		who.figure.position = Vector2.ZERO
		who.facing = Vector2.RIGHT if id == "hero" else Vector2.LEFT
		_from[id] = who.position + SnowKid.hand("hero_bare" if id == "hero" else id, "heave", who.facing) + Vector2(0.0, -(WIDE[_size] - WIDE[0]) * 0.46)
		stage._flow(id, "heave", [5, 6, 7], 0.3, Callable(), [7])      # 던진 몸 그대로 굳어서, 느리게 날아가는 눈뭉치를 봅니다
	_t = 0.0
	Sound.play("snow_throw", -2.0, 0.0)
	town.look(_middle() + Vector2(0.0, 40.0), 0.55, 1.3)
	return await town.until(func() -> bool: return _t < 0.0, 4.0, run) and await town.wait(DRIFT - 0.5, run, true)


func _put_down() -> bool:
	stage.mode = ""
	stage.asking = false
	stage.world.coach.ask("")
	stage.world.hero.figure.position.x = 0.0
	return false


## 눈뭉치가 한 번에 훌쩍 커집니다.
func _swell() -> void:
	Sound.play("snow_pack", -5.0 + _size, 0.0)
	for id: String in ["hero", "elf"]:
		var at := stage.town.who(id).position + Vector2(-44.0 if id == "hero" else 44.0, -170.0 - 12.0 * _size)
		stage.world.splash(at, Vector2.DOWN, 10 + 6 * _size, 0.5 + 0.15 * _size, SnowArt.BURST)
	stage.world.shake(1.5 * _size)


## 눈뭉치를 들고 버팁니다. 커질수록 더 후들거립니다.
func _bear(id: String, t: float) -> void:
	if id == "hero":
		stage.world.hero.facing = Vector2.DOWN      # hoist 는 한 줄뿐입니다. 그림 속의 모루는 오른쪽을 봅니다
	stage.hold_frame(id, "hoist", HOLD[_size][int(t * (3.0 + 2.0 * _size)) % 2])
	if id == "hero":      # 표의 사람(Traveler)의 그림 자리는 틀이 다시 놓습니다
		stage.world.hero.figure.position.x = roundf(sin(t * (9.0 + 5.0 * _size)) * (_size - 1.0)) if _size > 1 else 0.0


## 두 눈뭉치가 만나는 자리.
func _middle() -> Vector2:
	return Vector2((_from.hero.x + _from.elf.x) * 0.5, _floor - MEET)


## id 의 눈뭉치가 지금 있는 자리. 부딪히는 순간 두 눈뭉치의 겉이 맞닿습니다.
func _ball(id: String) -> Vector2:
	var to := _middle() + Vector2(WIDE[_size] * (-0.42 if id == "hero" else 0.42), 0.0)
	return (_from[id] as Vector2).lerp(to, _t) + Vector2(0.0, -RISE * 4.0 * _t * (1.0 - _t))


## 퍽. 곡이 뚝 그치고, 터진 눈가루가 반짝이며 내려앉습니다. 던진 두 사람은 움찔했다가 바로 섭니다.
func _clash() -> void:
	var world := stage.world
	var at := _middle()
	_t = -1.0
	Sound.stop_music(0.05)
	Sound.play("snow_clash", 1.0, 0.0)
	world.freeze(0.12)
	world.shake(13.0)
	for way: Vector2 in [Vector2.UP, Vector2(-1.0, -0.2), Vector2(1.0, -0.2), Vector2.ZERO]:
		world.splash(at, way, 20 + 12 * _size, 1.2 + 0.2 * _size, SnowArt.BURST)
	_puff = 0.0
	_cloud.visible = true
	_cloud.position = at - position - _cloud.size * 0.5
	(_cloud.material as ShaderMaterial).set_shader_parameter("t", 0.0)
	(_cloud.material as ShaderMaterial).set_shader_parameter("reach", 84.0 + WIDE[_size] * 0.72)
	for id: String in ["hero", "elf"]:
		stage._flow(id, "hurt" if id == "hero" else "flop", [0], 0.42, stage.town.act_out.bind(id, ""))      # 에일라의 hurt 에는 활이 들려 있습니다
	var many := 12 + 8 * _size
	for i in many:
		var way := Vector2.from_angle(TAU * (i + randf()) / many) * Vector2(1.0, 0.8)
		_shards.append({"at": at - position + way * 30.0, "way": way * randf_range(200.0, 620.0) + Vector2(0.0, -280.0), "kind": int(randf() * randf() * 8.0), "lean": randf() * TAU, "floor": randf_range(-50.0, 70.0)})
	for i in 30 + 30 * _size:
		var way := Vector2.from_angle(randf() * TAU) * Vector2(1.0, 0.62)
		_specks.append({"at": at - position + way * randf_range(10.0, 60.0), "way": way * randf_range(60.0, 560.0), "life": randf_range(0.5, 1.0) * DRIFT, "seed": randf() * 9.0})


func _draw() -> void:
	if _t >= 0.0:
		for id: String in _from:
			var at := _ball(id) - position
			var far := clampf(-at.y / 260.0, 0.0, 1.0)
			draw_set_transform(Vector2(at.x, 0.0), 0.0, Vector2(1.0, 0.42))
			draw_circle(Vector2.ZERO, WIDE[_size] * lerpf(0.46, 0.36, far), Color(0.20, 0.26, 0.46, lerpf(0.26, 0.15, far)))
			draw_set_transform(Vector2.ZERO)
		for id: String in _from:
			var roll := posmod(int(_t * 9.0) * (1 if id == "hero" else -1), 8)
			draw_texture_rect_region(ART, Rect2((_ball(id) - position - Vector2.ONE * SIDE * 0.5).round(), Vector2.ONE * SIDE), Rect2(Vector2(roll, _size - 1) * SIDE, Vector2.ONE * SIDE))
	for one: Dictionary in _shards:
		draw_set_transform((one.at as Vector2).round(), one.lean)
		draw_texture_rect_region(SHARDS, Rect2(-SHARD * 0.5, SHARD), Rect2(Vector2(one.kind, 0) * SHARD, SHARD))
	draw_set_transform(Vector2.ZERO)
	for one: Dictionary in _specks:
		var at := ((one.at as Vector2) / 2.0).round() * 2.0
		var blink := sin(one.life * 11.0 + one.seed)
		var deep := clampf(one.life * 2.0, 0.0, 1.0)
		draw_rect(Rect2(at, Vector2(2, 2)), Color(SnowArt.LIT if blink > -0.2 else SnowArt.LOW, deep))
		if blink > 0.82:      # 햇빛을 받아 반짝
			draw_rect(Rect2(at - Vector2(2, 0), Vector2(6, 2)), Color(1, 1, 1, deep))
			draw_rect(Rect2(at - Vector2(0, 2), Vector2(2, 6)), Color(1, 1, 1, deep))
