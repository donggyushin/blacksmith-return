class_name Hooks
extends Node2D
## 대장간 벽의 걸이 열두 개에 걸린 것들. 되찾은 칼이 걸리고, 그 칼을 녹인 살림살이가 다시 걸립니다(밤의 대장간과 셋째 날 아침이 함께 씁니다).
## 대장간의 그림(Prop)에 매달리므로, 지붕 뒤로 사람이 지나가 그림이 비치면 함께 비치고 하늘빛과 등불도 함께 받습니다. 자리는 맵 json 의 forge.hooks 이고 왼쪽부터 0~11 번째입니다.
##
##   var hooks := Hooks.new(); hooks.setup(world)
##   hooks.hang(0, "sword")      겁니다. 딸랑 흔들리고 소리가 납니다. "" 이면 벗깁니다
##   hooks.fill(["pot", ...])    소리 없이 한꺼번에(맵에 들어설 때, 이어 할 때). 모자라면 나머지는 빈 걸이입니다
##   hooks.stir(3.0)             걸린 것이 모두 조금 흔들립니다(망치질에 벽이 울릴 때)
##   hooks.glint(11)             칼날이 한 번 반짝입니다
##   hooks.spot(11)              그 걸이의 맵 자리(카메라나 걸어갈 자리를 정할 때)

const PICTURE := "res://assets/props/hang_%s.png"
## 걸 수 있는 것 → [걸이에 걸리는 점(그림 안의 자리), 거는 소리의 크기(dB)]
const THINGS := {"sword": [Vector2(12, 27), 0.0], "reed": [Vector2(12, 28), -1.0], "pot": [Vector2(13, 2), -4.0], "hoe": [Vector2(12, 2), -5.0], "pan": [Vector2(13, 4), -3.0], "ring": [Vector2(12, 2), -7.0], "chain": [Vector2(11, 3), -5.0], "kettle": [Vector2(16, 2), -5.0]}
## 칼 열한 자루를 녹여 만든 살림살이. 망치질 한 번(다섯 번)마다 한 묶음씩 걸립니다. 저울 접시는 프라이팬의 그림입니다.
const ROUNDS := [["pot", "hoe"], ["pan", "ring"], ["pot", "chain", "hoe"], ["kettle", "pan"], ["hoe", "pot"]]
const SWING := 7.0        # 걸 때 끝이 흔들리는 폭(점)
const CALM := 1.5         # 클수록 빨리 잦아듭니다
const SPARK := 0.55       # 반짝이는 시간

var world: Fight
var _at: Array[Vector2] = []      # 대장간의 발에서 잰 걸이의 자리
var _root := Vector2.ZERO
var _hung: Array[Dictionary] = []      # {what, amp, t}
var _spark := Node2D.new()
var _sparks := {}         # 걸이 → 반짝인 뒤 지난 시간
var _pictures := {}       # 그림은 붙잡아 둡니다. 놓치면 흰 네모로 그려집니다


## 그 밤이 지난 뒤의 벽. 마지막 걸이는 리드의 칼이 걸렸던 자리라 비어 있습니다.
static func household() -> Array:
	var out: Array = []
	for few: Array in ROUNDS:
		out.append_array(few)
	return out


## 미리 읽을 그림.
static func files() -> PackedStringArray:
	return PackedStringArray(THINGS.keys().map(func(what: String) -> String: return PICTURE % what))


func setup(world_: Fight) -> void:
	world = world_
	var forge: Dictionary = world._data.forge
	_root = Vector2(forge.smithy[0], forge.smithy[1])
	for at: Array in forge.hooks:
		_at.append(Vector2(at[0], at[1]) - _root)
		_hung.append({"what": "", "amp": 0.0, "t": 0.0})
	for prop in world.props:
		if prop.position == _root and prop.kind.begins_with("smithy"):
			prop.hang(self)
			break
	assert(get_parent() != null, "걸이를 매달 대장간이 없습니다")
	for what: String in THINGS:
		_pictures[what] = load(PICTURE % what)
	_spark.material = CanvasItemMaterial.new()
	_spark.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_spark.draw.connect(_paint_sparks)
	add_child(_spark)


func hang(i: int, what: String, loud := true) -> void:
	var one := _hung[i]
	if what != "" and loud:
		Sound.play("sword_hang", THINGS[what][1], 0.0 if what in ["sword", "reed"] else 0.12)
	one.what = what
	one.amp = SWING if loud else 0.0
	one.t = 0.0
	queue_redraw()


## 걸려 있던 것을 벗겨 그 이름을 돌려줍니다.
func take(i: int) -> String:
	var what: String = _hung[i].what
	hang(i, "", false)
	return what


func fill(things: Array) -> void:
	for i in _hung.size():
		hang(i, things[i] if i < things.size() else "", false)


## 지금 걸린 것들. 빈 걸이는 "" 입니다.
func things() -> Array:
	return _hung.map(func(one: Dictionary) -> String: return one.what)


## 처음으로 비어 있는 걸이. 없으면 -1 입니다.
func empty() -> int:
	return things().find("")


func spot(i: int) -> Vector2:
	return _root + _at[i]


## 그것의 그림(벽에서 내려 손에 든 모습을 그릴 때).
func picture(what: String) -> Texture2D:
	return _pictures[what]


func stir(much: float) -> void:
	for one in _hung:
		if _sway(one) < much:
			one.amp = much
			one.t = randf() * 0.2


func glint(i: int) -> void:
	_sparks[i] = 0.0


## 지금 흔들리는 폭.
func _sway(one: Dictionary) -> float:
	return one.amp * exp(-CALM * one.t)


func _process(dt: float) -> void:
	var moving := false
	for one in _hung:
		if one.amp > 0.0:
			one.t += dt
			moving = true
			if _sway(one) < 0.5:
				one.amp = 0.0
	if moving:
		queue_redraw()
	if not _sparks.is_empty():
		for i: int in _sparks.keys():
			_sparks[i] += dt
			if _sparks[i] > SPARK:
				_sparks.erase(i)
		_spark.queue_redraw()


func _draw() -> void:
	for i in _hung.size():
		var one := _hung[i]
		if one.what == "":
			continue
		var picture: Texture2D = _pictures[one.what]
		var hook: Vector2 = THINGS[one.what][0]
		var corner := _at[i] - hook
		var tall := picture.get_height()
		var sway := _sway(one) * sin(one.t * (10.5 - 0.045 * tall)) if one.amp > 0.0 else 0.0
		# 돌리지 않고 줄마다 옆으로 밀어, 흔들려도 도트가 뭉개지지 않습니다
		var from := 0
		while from < tall:
			var off := _slide(sway, from, hook.y, tall)
			var to := from + 1
			while to < tall and _slide(sway, to, hook.y, tall) == off:
				to += 1
			draw_texture_rect_region(picture, Rect2(corner + Vector2(off, from), Vector2(picture.get_width(), to - from)), Rect2(0, from, picture.get_width(), to - from))
			from = to


static func _slide(sway: float, y: int, hook: float, tall: int) -> float:
	return roundf(sway * (y - hook) / maxf(tall - hook, 1.0))


## 네 갈래로 뻗었다 사라지는 별빛. 2px 칸으로 그립니다.
func _paint_sparks() -> void:
	for i: int in _sparks:
		if _hung[i].what == "":
			continue
		var much := sin(_sparks[i] / SPARK * PI)
		var at := (_at[i] + Vector2(0, 26)).round()
		var arm := int(much * 6.0)
		_spark.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 1.0, 0.94, much))
		for k in range(1, arm + 1):
			var fade := Color(1.0, 0.96, 0.8, much * (1.0 - float(k) / (arm + 1)))
			for way: Vector2 in [Vector2(k, 0), Vector2(-k - 1, 0), Vector2(0, k), Vector2(0, -k - 1)]:
				_spark.draw_rect(Rect2(at + way * 2.0 + (Vector2(0, -1) if way.y == 0.0 else Vector2(-1, 0)), Vector2(2, 2)), fade)
