class_name Breeze
extends Node2D
## 바람에 실려 떠다니는 것들(맵 json 의 breeze)과, 그 위로 지나가는 구름 그림자·햇살. 여행길을 살아 있게 하는 장식이고 놀이에는 닿지 않습니다.
##
## 맵 json: "breeze": [{"kind": "spore", "in": [x, y, 너비, 높이]}, ...]. 뒤에 적은 자리가 앞의 것을 덮습니다. 종류:
##   spore 버섯에서 피어오르는 빛나는 홀씨, petal 꽃잎, pollen 볕에 반짝이는 꽃가루.
## 나비는 petal 과 pollen 의 자리에, 비스듬한 햇살은 spore 의 자리(숲)에만 있습니다. 카메라 둘레의 것만 그리므로 맵이 넓어도 가볍습니다.
## 밤에는(night) 모두 쉬고 반딧불이가 날아다니며, 이른 아침에는(dawn) 어디에나 비스듬한 햇살이 들고 옅은 안개가 낍니다(world/camp.gd).

const TILE := Vector2(1500, 900)      # 떠다니는 것들의 무늬가 되풀이되는 넓이
const MOTES := 62
const WINGS := 7
const SHADE := 3          # 구름 그림자의 수
const SHADOW := 0.17      # 구름 그림자의 진하기
const FLIES := 46         # 반딧불이
const GLOW := Color("d9ff86")
const HAZE := 6           # 아침 안개
const SPORE := [Color("ffdf9a"), Color("a6f2e4"), Color("ffc9b0")]
const PETAL := [Color("ffd3e0"), Color("ffb7cd"), Color("fff3f6")]
const POLLEN := [Color("fff2b8"), Color("ffffff")]
const COATS := [[Color("ffb347"), Color("fff0c9")], [Color("8fd3ff"), Color("eaf8ff")], [Color("ffffff"), Color("ffe6f0")], [Color("f58fb1"), Color("ffe0ea")]]

var _zones: Array = []
var _motes: Array[Dictionary] = []
var _wings: Array[Dictionary] = []
var _clouds: Array[Sprite2D] = []
var _beams := Node2D.new()
## 밤이 된 정도와 아침 안개가 낀 정도 0~1.
var night := 0.0
var dawn := 0.0
var _flies: Array[Dictionary] = []
var _glows := Node2D.new()
var _haze: Array[Sprite2D] = []
var _eye := Vector2.ZERO
var _t := 0.0


func setup(zones: Array) -> void:
	_zones = zones
	var dice := RandomNumberGenerator.new()
	dice.seed = 23
	for i in MOTES:
		_motes.append({"seat": Vector2(dice.randf(), dice.randf()) * TILE, "pace": dice.randf_range(0.7, 1.4), "turn": dice.randf() * TAU, "tint": dice.randi()})
	for i in WINGS:
		_wings.append({"seat": Vector2(dice.randf(), dice.randf()) * TILE, "pace": dice.randf_range(0.8, 1.2), "turn": dice.randf() * TAU, "coat": COATS[i % COATS.size()]})
	for i in SHADE:
		var cloud := Sprite2D.new()
		cloud.texture = load("res://assets/map/mist_%s.png" % ["a", "b", "c"][i % 3])
		cloud.scale = Vector2(4.0, 3.4)
		cloud.modulate = Color(0.04, 0.10, 0.26, SHADOW)
		cloud.set_meta("seat", Vector2(dice.randf() * 4200.0, 700.0 * i + dice.randf() * 200.0))
		_clouds.append(cloud)
		add_child(cloud)
	var bright := CanvasItemMaterial.new()
	bright.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beams.material = bright
	_beams.draw.connect(_sunbeams)
	add_child(_beams)
	for i in FLIES:
		_flies.append({"seat": Vector2(dice.randf(), dice.randf()) * TILE, "pace": dice.randf_range(0.6, 1.3), "turn": dice.randf() * TAU, "big": dice.randf() < 0.4})
	_glows.material = CanvasItemMaterial.new()
	_glows.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glows.draw.connect(_fireflies)
	add_child(_glows)
	for i in HAZE:
		var puff := Sprite2D.new()
		puff.texture = load("res://assets/map/mist_%s.png" % ["b", "c", "a"][i % 3])
		puff.scale = Vector2(4.0, 2.1)
		puff.flip_h = i % 2 == 1
		puff.set_meta("seat", Vector2(dice.randf() * 2600.0, 260.0 * i + dice.randf() * 120.0))
		_haze.append(puff)
		add_child(puff)


## eye 는 지금 카메라의 가운데(맵의 자리).
func step(dt: float, eye: Vector2) -> void:
	_t += dt
	_eye = eye
	for cloud in _clouds:
		var seat: Vector2 = cloud.get_meta("seat") + Vector2(26.0, 7.0) * _t - eye
		cloud.position = (eye + Vector2(fposmod(seat.x, 4200.0) - 2100.0, fposmod(seat.y, 2300.0) - 1150.0)).round()
		cloud.modulate.a = SHADOW * (1.0 - night) * (1.0 - 0.7 * dawn)
	for puff in _haze:
		puff.visible = dawn > 0.0
		var seat: Vector2 = puff.get_meta("seat") + Vector2(15.0, 0.0) * _t - eye
		puff.position = (eye + Vector2(fposmod(seat.x, 2600.0) - 1300.0, fposmod(seat.y, 1560.0) - 780.0)).round()
		puff.modulate = Color(1.0, 0.97, 0.90, 0.92 * dawn)
	self_modulate.a = 1.0 - night      # 꽃잎과 나비
	queue_redraw()
	_beams.queue_redraw()
	_glows.queue_redraw()


## 그 자리에 무엇이 떠다니는지. 아무것도 없으면 "" 입니다.
func kind_at(at: Vector2) -> String:
	for k in range(_zones.size() - 1, -1, -1):
		var box: Array = _zones[k]["in"]
		if Rect2(box[0], box[1], box[2], box[3]).has_point(at):
			return _zones[k].kind
	return ""


## 무늬 안의 자리를 카메라 둘레의 맵의 자리로 옮깁니다.
func _around(seat: Vector2) -> Vector2:
	var off := seat - _eye
	return _eye + Vector2(fposmod(off.x, TILE.x), fposmod(off.y, TILE.y)) - TILE * 0.5


func _draw() -> void:
	for mote in _motes:
		var sway := sin(_t * 0.9 * mote.pace + mote.turn)
		match kind_at(_around(mote.seat)):
			"spore":
				var at := _around(mote.seat + Vector2(sway * 22.0, -13.0 * _t * mote.pace)).round()
				var glow: Color = SPORE[mote.tint % SPORE.size()]
				var beat := 0.55 + 0.45 * sin(_t * 1.7 * mote.pace + mote.turn * 2.0)
				for ring: Array in [[8, 0.10], [6, 0.14], [4, 0.24]]:      # 모서리를 깎은 네모를 겹쳐 둥근 빛처럼 보이게 합니다
					var r: int = ring[0]
					draw_rect(Rect2(at - Vector2(r, r - 2), Vector2(r * 2 + 2, r * 2 - 2)), Color(glow, ring[1] * beat))
					draw_rect(Rect2(at - Vector2(r - 2, r), Vector2(r * 2 - 2, r * 2 + 2)), Color(glow, ring[1] * beat))
				draw_rect(Rect2(at - Vector2(1, 1), Vector2(4, 4)), Color(glow.lightened(0.5), 0.45 + 0.55 * beat))
			"petal":
				var at := _around(mote.seat + Vector2(38.0 * _t * mote.pace + sway * 20.0, 24.0 * _t * mote.pace)).round()
				var skin: Color = PETAL[mote.tint % PETAL.size()]
				var side := int(fposmod(_t * 3.0 * mote.pace + mote.turn, 3.0))      # 팔랑이며 도는 세 모습
				draw_rect(Rect2(at, [Vector2(6, 2), Vector2(4, 4), Vector2(2, 6)][side]), skin)
				draw_rect(Rect2(at, Vector2(2, 2)), skin.darkened(0.14))
			"pollen":
				var at := _around(mote.seat + Vector2(16.0 * _t * mote.pace, sway * 16.0 - 4.0 * _t)).round()
				var beat := 0.5 + 0.5 * sin(_t * 2.3 * mote.pace + mote.turn)
				draw_rect(Rect2(at, Vector2(2, 2)), Color(POLLEN[mote.tint % POLLEN.size()], 0.25 + 0.6 * beat))
	for wing in _wings:
		var way := Vector2(sin(_t * 0.42 * wing.pace + wing.turn) * 90.0 + sin(_t * 1.7 + wing.turn) * 16.0, cos(_t * 0.55 * wing.pace + wing.turn) * 48.0 + sin(_t * 3.1 * wing.pace) * 9.0)
		var at := _around(wing.seat + way).round()
		if kind_at(at) in ["petal", "pollen"]:
			_butterfly(at, wing.coat, fposmod(_t * 9.0 * wing.pace + wing.turn, 2.0) < 1.0)


## 천천히 떠다니며 저마다 켜졌다 꺼지는 반딧불이.
func _fireflies() -> void:
	if night <= 0.0:
		return
	for fly in _flies:
		var way := Vector2(sin(_t * 0.23 * fly.pace + fly.turn) * 120.0 + sin(_t * 0.71 + fly.turn * 2.0) * 26.0, cos(_t * 0.31 * fly.pace + fly.turn) * 58.0 + sin(_t * 0.93 * fly.pace) * 14.0)
		var at := _around(fly.seat + way).round()
		var beat := pow(maxf(0.0, sin(_t * 1.15 * fly.pace + fly.turn * 3.0)), 1.6) * night
		if beat < 0.03:
			continue
		for ring: Array in ([[11, 0.06], [7, 0.12], [4, 0.24]] if fly.big else [[7, 0.08], [4, 0.18]]):
			var r: int = ring[0]
			_glows.draw_rect(Rect2(at - Vector2(r, r - 2), Vector2(r * 2 + 2, r * 2 - 2)), Color(GLOW, ring[1] * beat))
			_glows.draw_rect(Rect2(at - Vector2(r - 2, r), Vector2(r * 2 - 2, r * 2 + 2)), Color(GLOW, ring[1] * beat))
		_glows.draw_rect(Rect2(at - Vector2(1, 1), Vector2(4, 4) if fly.big else Vector2(2, 2)), Color(GLOW.lightened(0.55), beat))


func _butterfly(at: Vector2, coat: Array, open: bool) -> void:
	draw_rect(Rect2(at + Vector2(-2, 30), Vector2(6, 2)), Color(0.05, 0.1, 0.1, 0.22))
	draw_rect(Rect2(at, Vector2(2, 6)), Color("4a3428"))
	if open:
		for side in [-1.0, 1.0]:
			draw_rect(Rect2(at + Vector2(-4.0 if side < 0.0 else 2.0, -2), Vector2(4, 6)), coat[0])
			draw_rect(Rect2(at + Vector2(-6.0 if side < 0.0 else 6.0, -4), Vector2(2, 6)), coat[0])
			draw_rect(Rect2(at + Vector2(-4.0 if side < 0.0 else 4.0, 0), Vector2(2, 2)), coat[1])
	else:
		draw_rect(Rect2(at + Vector2(-2, -4), Vector2(2, 8)), coat[0])
		draw_rect(Rect2(at + Vector2(2, -4), Vector2(2, 8)), coat[0].darkened(0.12))


## 숲에 비스듬히 드는 햇살. 낮에는 그늘진 숲에만 있고, 이른 아침에는 어디에나 듭니다.
func _sunbeams() -> void:
	for k in range(floori((_eye.x - 900.0) / 330.0), ceili((_eye.x + 1300.0) / 330.0)):
		var luck := fposmod(sin(k * 91.7) * 437.5, 1.0)
		var x := k * 330.0 + luck * 190.0
		var top := Vector2(x, _eye.y - 380.0)
		var woods := kind_at(Vector2(clampf(x - 200.0, 0.0, INF), _eye.y)) == "spore"
		if luck < 0.28 or not (woods or dawn > 0.0):
			continue
		var power := ((0.5 + 0.5 * sin(_t * 0.35 + k * 1.9)) * 0.075 + 0.05) * (1.0 - night if woods else 1.5 * dawn)
		var wide := 60.0 + 70.0 * luck
		for ring in [1.0, 0.66, 0.34]:
			var half: float = wide * ring * 0.5
			var tint := Color(1.0, 0.90, 0.58, power)
			_beams.draw_polygon(PackedVector2Array([top + Vector2(-half, 0), top + Vector2(half, 0), top + Vector2(half * 1.7 - 330.0, 640), top + Vector2(-half * 1.7 - 330.0, 640)]), PackedColorArray([tint, tint, Color(tint, 0.0), Color(tint, 0.0)]))
