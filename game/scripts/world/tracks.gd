class_name Tracks
extends MultiMeshInstance2D
## 눈 위에 남는 자국과 뽀득거리는 발소리(맵 json 의 tracks. 첫눈 언덕). 눈밭을 걷는 모두(주인공, 동행, 이야기 속의 사람)의 발자국이 저절로 남고, 오래된 것부터 메워집니다. 눈이 내리는 동안에는 더 빨리 메워집니다.
## 구르면 길게 쓸린 자국이 남습니다. 넘어진 몸자국은 싸움이나 이야기가 fall 로 남깁니다. 장식이라 놀이에는 닿지 않습니다.
##
## 맵 json: "tracks": "first_snow_deep.png". 눈이 쌓인 자리를 한 점에 GRAIN px 로 적은 그림이고(흰 곳이 눈), 땅을 그리는 도구가 함께 만듭니다. 눈이 얇은 어귀나 바위 밑의 흙바닥에는 남지 않습니다.
## 수천 개를 한 번에 그립니다(MultiMesh). 메워지는 정도는 셰이더가 셈하므로, 자국이 많아도 느려지지 않습니다. 그림(tracks.png)은 tools/art/snow_props.py 가 만듭니다.

const MANY := 2600          # 한꺼번에 남아 있는 자국. 넷이 쉬지 않고 뛰어도 1분 반은 남습니다
const GRAIN := 8.0
const LAST := 150.0         # 눈이 그친 날씨에 자국이 다 메워지기까지의 시간(초). 셰이더의 시계(ROUND)보다 짧아야 합니다
const SNOWY := 3.0          # 눈이 한창 내릴 때 더 빨리 메워지는 만큼(배)
const ROUND := 256.0
const CELLS := {"foot": [Vector2(38, 30), 0.0], "roll": [Vector2(54, 38), 30.0], "body": [Vector2(124, 84), 68.0]}      # 한 칸의 크기와 그림에서 시작하는 줄(snow_props.py 의 TRACKS)
const ART := preload("res://assets/map/tracks.png")
const SHADER := preload("res://assets/shaders/tracks.gdshader")
const WIDE := 8.0           # 두 발 사이의 절반
const STRIDE := [26.0, 62.0]      # 발자국 사이: 천천히 걸을 때와 뛸 때. 뛸 때는 실제로 딛는 것보다 촘촘해야 지나온 길이 한 줄로 이어져 보입니다
const PACE := [26.0, 106.0]       # 발소리 사이. 달리는 그림의 한 바퀴(두 걸음)가 205~215 라, 발이 땅에 닿는 빠르기와 맞습니다
const STEPS := 5                  # 뽀득 소리의 가짓수(snow_step_1 ~ 5)
const LOUD := [-16.0, -25.0]      # 그 크기(dB): 주인공과 나머지 사람
const HEARD := 620.0              # 주인공에게서 이보다 먼 발소리는 들리지 않습니다
const JUMP := 220.0         # 한 번에 이보다 멀리 옮겨 갔으면 걸은 것이 아니라 장면이 옮겨 놓은 것입니다
const DASH := 430.0         # 1초에 이보다 빠르면 뛰는 것이 아니라 구르거나 미끄러지는 것입니다
const CRUMBS := [Color("ffffff"), Color("a9bfe6"), Color("dfe9fa")]

var world: Fight
## 저절로 살피는 사람들(주인공, 동행, 이야기 속의 사람) 말고도 발자국을 남길 사람. 그 맵에만 있는 적 따위를 더합니다.
var others: Array[Node2D] = []
var _deep: Image
var _people := {}           # 사람 → {"at": 마지막 자국의 자리, "was": 앞 장의 자리, "left": 왼발 차례인지, "gone": 마지막 발소리부터 온 길이}
var _next := 0
var _heard := 0
var _clock := 0.0
var _born := PackedFloat64Array()      # 자국마다 생긴 때. 다 메워진 것은 INF


func setup(world_: Fight, deep: String) -> void:
	world = world_
	_deep = (load("res://assets/map/%s" % deep) as Texture2D).get_image()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_custom_data = true
	multimesh.mesh = Flurry.square()
	multimesh.instance_count = MANY
	multimesh.custom_aabb = AABB(Vector3.ZERO, Vector3(world.map_size.x, world.map_size.y, 1.0))      # 자국을 더할 때마다 엔진이 모두 훑지 않게 합니다
	texture = ART
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("round_", ROUND)
	clear()


## 자국을 모두 지웁니다.
func clear() -> void:
	_born.resize(MANY)
	_born.fill(INF)
	_people.clear()
	for i in MANY:
		multimesh.set_instance_transform_2d(i, Transform2D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(0, 0, 0, 0))


## 그 자리에 발자국이 남을 만큼 눈이 쌓였는지.
func snowy(at: Vector2) -> bool:
	var spot := Vector2i(at / GRAIN)
	return Rect2i(Vector2i.ZERO, _deep.get_size()).has_point(spot) and _deep.get_pixelv(spot).r > 0.5


## 자국 하나를 남깁니다. kind 는 CELLS 의 이름, way 는 향한 쪽입니다. 눈이 없는 자리면 남기지 않습니다.
func press(kind: String, at: Vector2, way: Vector2, last := LAST) -> void:
	if not snowy(at):
		return
	var size: Vector2 = CELLS[kind][0]
	var turn := posmod(roundi(Vector2(way.x, way.y / 0.62).angle() / (PI / 8.0)), 16)
	multimesh.set_instance_transform_2d(_next, Transform2D(Vector2(size.x, 0), Vector2(0, size.y), (at - size * 0.5).round()))
	multimesh.set_instance_custom_data(_next, Color(turn * size.x, CELLS[kind][1], fposmod(_clock, ROUND), last))
	_born[_next] = _clock
	_next = (_next + 1) % MANY


## 눈밭에 넘어졌습니다. way 는 머리가 향한 쪽입니다. 몸자국은 발자국보다 오래 남습니다.
func fall(at: Vector2, way := Vector2.RIGHT) -> void:
	press("body", at, way, LAST * 1.4)
	if snowy(at):
		world.splash(at + Vector2(0, -6), way, 16, 0.5, CRUMBS)


## 뽀득. 같은 소리가 잇달아 나지 않게 고릅니다.
func _crunch(who: Node2D) -> void:
	if not snowy(who.position):
		return
	var far := who.position.distance_to(world.hero.position)
	if far > HEARD:
		return
	_heard = (_heard + randi_range(1, STEPS - 1)) % STEPS
	Sound.play("snow_step_%d" % (_heard + 1), (LOUD[0] if who == world.hero else LOUD[1]) - 8.0 * far / HEARD, 0.10)


func step(dt: float) -> void:
	_clock += dt * (1.0 + (SNOWY - 1.0) * (world.breeze.snowfall if world.breeze else 0.0))
	material.set_shader_parameter("now", fposmod(_clock, ROUND))
	# 다 메워진 것은 시계가 한 바퀴 돌아 다시 보이기 전에 치웁니다. 가장 오래된 것은 다음에 쓸 칸의 것입니다
	for k in 8:
		var old := (_next + k) % MANY
		if _born[old] != INF and _clock - _born[old] > LAST * 1.4:
			_born[old] = INF
			multimesh.set_instance_custom_data(old, Color(0, 0, 0, 0))
	if dt <= 0.0:
		return
	for who: Node2D in world.coat.crowd() + others.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one.visible):
		if not _people.has(who):
			_people[who] = {"at": who.position, "was": who.position, "left": false, "gone": 0.0}
			continue
		var one: Dictionary = _people[who]
		var moved: float = who.position.distance_to(one.was)
		var fast := moved / dt
		one.was = who.position
		one.gone += moved
		var gone: Vector2 = who.position - one.at
		var far := gone.length()
		if far > JUMP or world.snowfight and world.snowfight.aloft(who):
			one.at = who.position
			one.gone = 0.0
		elif who.get("state") == "roll" or fast > DASH:
			if far >= 13.0:
				press("roll", who.position + Vector2(randf_range(-1.6, 1.6), randf_range(-1.2, 1.2)), gone)
				if randf() < 0.5 and snowy(who.position):
					world.splash(who.position, gone / far, 2, 0.35, CRUMBS)
				one.at = who.position
			one.gone = 0.0
			continue
		if one.gone >= clampf(fast * 0.36, PACE[0], PACE[1]):
			one.gone = 0.0
			_crunch(who)
		if far >= clampf(fast * 0.21, STRIDE[0], STRIDE[1]):
			var way := gone / far
			var side := Vector2(-way.y, way.x * 0.62) * WIDE * (-1.0 if one.left else 1.0)
			press("foot", who.position + side, way)
			one.left = not one.left
			one.at = who.position
