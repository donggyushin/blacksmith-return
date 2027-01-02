class_name Horizon
extends Node2D
## 고갯마루에서 본 북쪽: 하늘, 눈 덮인 산과 그 사이에서 푸르게 빛나는 얼음 호수, 그 앞에 겹겹이 놓인 붉은 언덕. vista.gd 가 띄우고, 땅의 그림에서 비워 둔 곳으로만 보입니다.
## 지평선까지 트인 풍경이라 거의 화면에 붙어 있고, 카메라가 움직여도 조금만 따라 움직입니다. 벼랑의 끝으로 다가갈수록(카메라가 북쪽으로 갈수록) 하늘이 넓게 열립니다.
## 하루의 때(daylight.gd)마다 하늘이 바뀌고, 산과 언덕은 볕을 받는 쪽과 그늘이 따로 물듭니다. 이 풍경에는 하늘빛(CanvasModulate)을 곱하지 않습니다. 곱하면 해 질 녘에 푸른 하늘이 잿빛이 됩니다.
## 벼랑 바로 아래는 안개에 잠겨 있어, 그림의 가까운 나무가 벼랑 끝의 땅과 크기가 어긋나 보이지 않습니다.
## 셋째 날의 벼랑 끝에서는 같은 하늘 아래에 다른 땅이 보입니다: 훨씬 가까워진 호수와, 갑옷들이 지평선까지 줄지어 선 서리 평원(SETS 의 "frost").
## 넷째 날의 첫눈 언덕에서는 동쪽이 보입니다: 눈 덮인 비탈 아래의 초록 평야와 수도(SETS 의 "snow"). 밤에는 수도의 창문이 켜지고(city), 비탈의 작은 모닥불(fire)과 길을 걸어 내려가는 사람(walk)은 이야기가 보입니다.
## 다섯째 날의 고갯마루에서는 바다처럼 넓은 얼어붙은 호수가 보입니다(SETS 의 "lake"). 앞의 땅이 따로 없고, 얼음 위의 마을에 켜지는 불빛(lamps)과 아침 해의 금빛은 lake.gd 가 그립니다.
## 그림(north_far, north_near, north_clouds)은 tools/art/pass_views.py 가, 서리 평원(frost_far, frost_near, frost_host)은 frost_views.py 가, 눈 덮인 비탈(snow_far, snow_near)은 snow_views.py 가, 호수(lake_far)는 lake_views.py 가 만듭니다.
##
## 맵 json 의 vista 의 views 에 "north": {"at": [x, y], "look": [x, y]} 로 적습니다. 카메라의 가운데가 at 에 있을 때 그림의 look 이 화면의 가운데에 옵니다(그림의 px. 뒤집어 이은 양옆은 세지 않음).
## 고갯마루가 아닌 풍경이면 "set": "frost" 처럼 SETS 의 이름을 더 적습니다.

const DIR := "res://assets/map/%s"
const CLOUD := "res://assets/map/north_clouds.png"
const PAINT := preload("res://assets/shaders/north.gdshader")
const SKY := preload("res://assets/shaders/north_sky.gdshader")
## 풍경마다 다른 것. far 와 near 는 그림, side 는 그 양옆에 뒤집어 이은 만큼(그림을 만드는 도구의 SIDE 에 SHRINK 를 곱한 것), near_top 은 앞의 땅이 시작하는 줄, fog 는 앞의 땅의 그림에서 안개가 시작하는 줄과 가장 짙어지는 줄, ridge 는 먼 산의 능선이 있는 줄,
## solid 는 산의 그림에 빈 점이 없어지는 줄(하늘은 여기까지만 그립니다: 별과 은하수는 점마다 셈하는 것이 많아, 산과 땅에 가린 데까지 그리면 큰 창에서 한 장에 7ms 가 더 걸립니다),
## lake 와 beam 은 얼음 호수와 그 위로 솟는 빛기둥이 있는 자리, host 는 앞의 땅에 줄지어 선 갑옷들의 그림(투구의 자리는 같은 이름의 json). city 는 밤에 켜질 먼 도시의 창문들 [[x, y, 크기], ...](뒤집어 이은 양옆까지 센 그림의 점),
## homes 는 먼 풍경 위의 마을(lake.gd)이 있는지, mist 는 안개 덩이가 흐르는 줄 [[먼 것이 놓이는 줄의 처음과 끝, 납작한 정도], [가까운 것 ...]]. near 를 적지 않으면 앞의 땅이 없는 풍경이고, 그때 fog 는 먼 그림의 줄입니다.
## hearth 는 앞의 땅에서 작은 모닥불이 보일 자리, road 는 앞의 땅을 걸어 내려가는 길 [x, y, 그 자리에서의 사람의 키]. 이것들은 적지 않아도 됩니다.
const SETS := {
	"pass": {"far": "north_far.webp", "near": "north_near.webp", "side": 360.0, "near_top": 198.0, "fog": Vector2(230, 426), "ridge": 80.0, "solid": 88.0, "lake": Rect2(709, 162, 220, 58), "beam": Rect2(792, 76, 66, 88)},
	"frost": {"far": "frost_far.webp", "near": "frost_near.webp", "side": 684.0, "near_top": 180.0, "fog": Vector2(250, 500), "ridge": 108.0, "solid": 122.0, "lake": Rect2(636, 164, 479, 57), "beam": Rect2(805, 40, 140, 126), "host": "res://assets/host/far.png"},
	"snow": {"far": "snow_far.webp", "near": "snow_near.webp", "side": 480.0, "near_top": 390.0, "fog": Vector2(330, 640), "ridge": 124.0, "solid": 136.0, "city": "res://assets/props/snow_lights.json", "hearth": Vector2(760, 560),
		"road": [[1912, 1010, 46], [1830, 880, 34], [1740, 790, 27], [1600, 722, 21], [1420, 690, 18], [1318, 664, 16], [1350, 634, 14], [1480, 606, 12], [1514, 590, 11], [1400, 574, 10], [1200, 568, 9], [1152, 556, 8], [1200, 532, 8], [1340, 508, 7], [1376, 492, 6], [1310, 470, 5], [1220, 452, 4], [1206, 440, 4]]},
	"lake": {"far": "lake_far.webp", "side": 480.0, "fog": Vector2(470, 700), "ridge": 150.0, "solid": 156.0, "homes": true, "mist": [[166, 182, 0.30], [560, 650, 0.70]]},
}
const MIST := [[196, 214, 0.6], [290, 440, 0.95]]
const WALKER := "res://assets/map/snow_walker.png"      # 양산을 쓰고 걸어가는 사람의 뒷모습 여덟 칸
const TINY := 11.0         # 이보다 작아지면 점으로 그립니다
const SILK := Color("f5a524")
const DUSKY := Color("4a3a24")
const PANE := Color("ffd98e")
const SLIDE := [0.05, 0.07]                  # 카메라가 옆으로 간 만큼에 대한, 산과 언덕이 따라 움직이는 몫
const OPEN := 0.14         # 카메라가 북쪽으로 간 만큼 풍경이 아래로 내려가는 몫
const SHUT := -26.0        # 남쪽으로 물러날 때 풍경이 올라가는 한도
const CLOUDS := [Rect2(0, 0, 138, 62), Rect2(0, 64, 121, 43), Rect2(0, 109, 94, 36), Rect2(0, 147, 115, 26), Rect2(0, 175, 120, 46), Rect2(0, 223, 120, 46), Rect2(0, 271, 167, 45), Rect2(0, 318, 70, 17), Rect2(0, 337, 61, 22)]
const BANKS := [6, 0, 3, 5, 1, 4, 2, 5]      # 능선 바로 위에 누운 구름과, 그 위에 뜬 옅은 구름(CLOUDS 의 차례)
const WISPS := [7, 8, 3, 7, 8]
const ROUND := 2300.0      # 구름과 안개가 한 바퀴 도는 너비

## 때 → 빛깔들. 하늘(위, 가운데, 지평선), 해의 둘레, 산의 볕과 그늘, 언덕의 볕과 그늘, 안개, 구름의 볕과 그늘, [해의 자리(그림의 px. 가장 높은 봉우리의 서쪽 어깨 너머로 지고, 동쪽 능선에서 뜸), 해의 높이(그림의 줄), 별, 호수가 스스로 빛나는 정도, 해가 얼음에 비친 정도(lake.gd 의 gold. 적지 않으면 0)]
const HOURS := {
	"morning": ["5aa9f0", "9fd1f7", "ffeccb", "fff0c800", "fffaf2", "eef2ff", "fffaf0", "f0ecff", "f4ecec", "ffffff", "e6e4f4", [1130.0, -160.0, 0.0, 0.3]],
	"noon": ["3f9cf2", "74bdf9", "b9e2fd", "ffffff00", "ffffff", "ffffff", "ffffff", "ffffff", "dfeaf3", "ffffff", "dbe8f6", [700.0, -260.0, 0.0, 0.2]],
	"pale": ["7fb2e8", "a9cdee", "dcebf6", "ffffff00", "ffffff", "e6eefc", "ffffff", "e4ecfa", "e4edf6", "ffffff", "d4e0f0", [700.0, -260.0, 0.0, 0.35]],
	"slant": ["6d9dd8", "b4cbe2", "ffe9c6", "ffe6b04a", "fff2dc", "d2d8f2", "fff0d8", "d2d2ea", "f2e6d8", "fff4de", "dccfc8", [300.0, -150.0, 0.0, 0.5]],
	"gold": ["5593da", "a3c6e6", "ffe0a8", "ffe2a066", "fff0d2", "d8d6f4", "ffeecb", "dccbe0", "f8e0c2", "fff2d4", "e6c8b2", [300.0, -150.0, 0.0, 0.45]],
	"honey": ["5f9fe0", "a9cdea", "ffe9c2", "ffe2a04a", "fff6e2", "dcdcf6", "fff2dc", "dadcf6", "f4e8da", "fff6e4", "e0d2cc", [150.0, -40.0, 0.0, 0.0]],      # 첫눈 언덕의 늦은 오후
	"blush": ["5a68b8", "d59abc", "ffc490", "ff9a6acc", "ffd6c0", "a89adc", "ffcfc0", "a892cc", "eab4b4", "ffccae", "bc86a8", [150.0, 70.0, 0.0, 0.0]],      # 첫눈 언덕의 노을
	"starry": ["0a1030", "16224e", "2e4080", "00000000", "6678b8", "34427c", "3e4b80", "222c5c", "36467c", "33417c", "18214a", [1130.0, 400.0, 1.0, 0.0]],      # 그 밤. 비탈은 캄캄하고, 눈만 별빛에 희미합니다
	"flare": ["080d28", "111b40", "253468", "00000000", "4e5c90", "283464", "323d6a", "1c254c", "2a3866", "28346a", "121a3c", [1130.0, 400.0, 1.0, 0.0]],      # 불길이 솟아 눈이 부신 동안(daylight.gd)
	"sunset": ["4a58ac", "c486b0", "ffb878", "ff9a55cc", "ffcfae", "a290d6", "ffc090", "9c7ab4", "e6a6a6", "ffc08c", "b06f98", [243.0, 66.0, 0.0, 0.8]],
	"dusk": ["242a62", "5f4f98", "e0929a", "ff8a6a66", "b69cd2", "6660aa", "9670a4", "504a88", "8672a8", "c0809e", "4c4280", [243.0, 130.0, 0.55, 1.0]],
	"night": ["0a1030", "16224e", "2e4080", "00000000", "7a90ce", "425290", "424c84", "262e5a", "36467c", "33417c", "18214a", [1130.0, 400.0, 1.0, 1.0]],
	"frost": ["0a1030", "16224e", "2e4080", "00000000", "7a90ce", "425290", "424c84", "262e5a", "36467c", "33417c", "18214a", [1130.0, 400.0, 1.0, 1.0]],
	"deep": ["070c26", "111b42", "253668", "00000000", "687cbc", "384884", "363f72", "1e264c", "2c3a6a", "2a366c", "141c40", [1130.0, 400.0, 1.0, 1.0]],
	"first": ["16244f", "4b4a86", "d98a7a", "ff9a5a55", "a79ac8", "5a5a9e", "8f84b8", "4f4c86", "9a86ac", "c98f98", "574f8c", [1446.0, 182.0, 0.25, 0.8]],      # 서리 싸움터의 여명. 해는 아직 산등성이 뒤에 있습니다
	"flood": ["4f7fc8", "c9a2c4", "ffb56e", "ffd07ac0", "ffd9b0", "8f8cc8", "ffcf9c", "9a90c0", "f0c0a0", "ffd9a8", "c08fb0", [1446.0, 78.0, 0.0, 0.6]],
	"rise": ["4f7fc8", "c9a2c4", "ffb56e", "ffd07ac0", "ffd9b0", "8f8cc8", "ffcf9c", "9a90c0", "f0c0a0", "ffd9a8", "c08fb0", [1446.0, 78.0, 0.0, 0.6]],
	"hush": ["4f7fc8", "c9a2c4", "ffb56e", "ffd07ac0", "ffd9b0", "8f8cc8", "ffcf9c", "9a90c0", "f0c0a0", "ffd9a8", "c08fb0", [1446.0, 78.0, 0.0, 0.6]],
	# 얼어붙은 호수의 아침: 해가 뜨기 전의 푸른 새벽 → 동쪽 하늘이 진줏빛으로 밝아 옴 → 산등성이 위로 해가 고개를 내밂
	"blue": ["13235a", "35549c", "9fb0da", "ff9f8048", "8fb0ea", "4f6cb8", "8fb0ea", "4f6cb8", "7088c4", "93a6dc", "4c62ac", [1793.0, 200.0, 0.42, 0.0]],
	"pearl": ["3d64ae", "8fa9da", "f2cfd0", "ffb08a88", "c8d6fa", "8ea2e2", "c8d6fa", "8ea2e2", "b4c0e6", "f3cfd6", "a692cc", [1793.0, 176.0, 0.05, 0.0]],
	"brink": ["4f86d4", "a8c4ea", "ffdcb0", "ffc878c8", "fff6f2", "c2ccf6", "fff6f2", "c2ccf6", "dbe0f4", "ffe2c6", "cdaacb", [1793.0, 116.0, 0.0, 0.0, 1.0]],
	"sunup": ["4f86d4", "a8c4ea", "ffdcb0", "ffc878c8", "fff6f2", "c2ccf6", "fff6f2", "c2ccf6", "dbe0f4", "ffe2c6", "cdaacb", [1793.0, 116.0, 0.0, 0.0, 1.0]],
	"dawn": ["7fa8dc", "d6cde2", "ffdcb0", "ffe0a855", "fff0e0", "d6d4f2", "fff0dc", "d4cae4", "f6e2dc", "fff0dc", "dcc6d2", [1130.0, 46.0, 0.0, 0.5]],
}

var world: Fight
## 하늘을 올려다본 만큼(px). 산과 호수가 그만큼 내려가고 하늘이 넓게 열립니다(vista.gd 의 tilt).
var tilt := 0.0
var _at := Vector2.ZERO
var _look := Vector2.ZERO
var _sky := Node2D.new()
var _far := Sprite2D.new()
var _near := Sprite2D.new()
var _spark := Node2D.new()
var _clouds: Array[Sprite2D] = []
var _puffs: Array[Sprite2D] = []
var _hour := ""
var _was: Array = []
var _now: Array = []
var _part := 1.0
var _t := 0.0
var _room := Vector2.ZERO
var _set: Dictionary = SETS["pass"]
var _crowd: Sprite2D       # 앞의 땅에 선 갑옷들과, 그 투구의 푸른빛
var _eyes := Node2D.new()
var _heads: Array = []
var _lamps := Node2D.new() # 먼 도시의 창문과, 비탈의 불과 사람
var _panes: Array = []
## 비탈의 작은 모닥불이 타는 정도 0~1.
var fire := 0.0
## 길을 걸어 내려가는 사람이 간 만큼 0~1. 음수면 아무도 없습니다.
var walk := -1.0
## 호수 위의 마을에 켜진 불빛의 수와, 얼음 위의 길을 걸어간 시간(lake.gd).
var lamps := 0
var trek := -1.0
var _lake: Lake


## 이 풍경의 그림들. rules 는 맵 json 의 north 입니다.
static func files(rules: Dictionary) -> PackedStringArray:
	var one: Dictionary = SETS[rules.get("set", "pass")]
	var out: PackedStringArray = [DIR % one.far, CLOUD]
	if one.has("near"):
		out.append(DIR % one.near)
	if one.has("homes"):
		out.append_array(Lake.files())
	if one.has("host"):
		out.append(one.host)
	if one.has("road"):
		out.append(WALKER)
	return out


func setup(rules: Dictionary, world_: Fight) -> void:
	world = world_
	_at = Vector2(rules.at[0], rules.at[1])
	_look = Vector2(rules.look[0], rules.look[1])
	_set = SETS[rules.get("set", "pass")]
	_sky.material = ShaderMaterial.new()
	_sky.material.shader = SKY
	_sky.draw.connect(func() -> void: _sky.draw_rect(Rect2(Vector2.ZERO, _room), Color.WHITE))
	add_child(_sky)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var paint := _paint(Vector2(0.80, 0.99))
	for row: Array in [[WISPS, _set.ridge - 62.0, 1.6], [BANKS, _set.ridge + 4.0, 3.0]]:
		for k: int in row[0].size():
			var cloud := Sprite2D.new()
			cloud.texture = load(CLOUD)
			cloud.region_enabled = true
			cloud.region_rect = CLOUDS[row[0][k]]
			cloud.centered = false
			cloud.material = paint
			cloud.offset.y = -cloud.region_rect.size.y      # 구름의 밑이 그 줄에 놓입니다
			cloud.set_meta("seat", Vector2((k + dice.randf_range(-0.2, 0.2)) / row[0].size() * ROUND, row[1] + dice.randf_range(-7.0, 7.0)))
			cloud.set_meta("pace", row[2] + dice.randf_range(-0.5, 0.5))
			_clouds.append(cloud)
			add_child(cloud)
	for row: Array in [[_far, "far"], [_near, "near"]]:
		var layer: Sprite2D = row[0]
		if _set.has(row[1]):
			layer.texture = load(DIR % _set[row[1]])
		layer.centered = false
		layer.material = _paint(Vector2(0.45, 0.92))
		add_child(layer)
	if _set.has("lake"):
		_far.material.set_shader_parameter("lake", _corners(_set.lake))
		_far.material.set_shader_parameter("beam", _corners(_set.beam))
	var ground := _near if _set.has("near") else _far      # 벼랑 밑의 안개에 잠기는 그림
	ground.material.set_shader_parameter("fog", _set.fog / ground.texture.get_height())
	if _set.has("homes"):
		_lake = Lake.new()
		_lake.setup(_paint(Vector2(0.45, 0.92)))
		_far.add_child(_lake)
		_far.material.set_shader_parameter("shore", Vector2(_set.ridge, _set.ridge + 130.0))
	if _set.has("host"):
		_crowd = Sprite2D.new()
		_crowd.texture = load(_set.host)
		_crowd.centered = false
		_crowd.material = _near.material
		_near.add_child(_crowd)
		_heads = JSON.parse_string(FileAccess.get_file_as_string(_set.host.replace(".png", ".json")))
		_eyes.material = CanvasItemMaterial.new()
		_eyes.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_eyes.draw.connect(_kindle)
		_near.add_child(_eyes)
	if _set.has("city"):
		_panes = JSON.parse_string(FileAccess.get_file_as_string(_set.city))
	_lamps.material = CanvasItemMaterial.new()
	_lamps.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_lamps.draw.connect(_light_up)
	_near.add_child(_lamps)
	_spark.material = CanvasItemMaterial.new()
	_spark.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_spark.draw.connect(_twinkle if _set.has("lake") else _city)      # 둘 다 없는 풍경에서는 아무것도 그리지 않습니다
	_far.add_child(_spark)
	for k in 9:      # 산 아래와 골짜기를 흐르는 안개
		var low := k >= 3
		var bank: Array = _set.get("mist", MIST)[int(low)]
		var puff := Sprite2D.new()
		puff.texture = load("res://assets/map/mist_%s.png" % ["a", "b", "c"][k % 3])
		puff.material = CanvasItemMaterial.new()
		puff.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		puff.set_meta("seat", Vector2((k % 3 + 0.5 * int(k >= 6) + dice.randf_range(0.0, 0.5)) / 3.0 * ROUND, dice.randf_range(bank[0], bank[1])))
		puff.set_meta("pace", dice.randf_range(4.0, 9.0))
		puff.set_meta("thick", dice.randf_range(0.26, 0.44))
		puff.scale = Vector2(dice.randf_range(1.5, 2.2), bank[2])
		_puffs.append(puff)
		add_child(puff)
		if not low:
			move_child(puff, _near.get_index())


func _paint(edge: Vector2) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PAINT
	mat.set_shader_parameter("edge", edge)
	return mat


func _corners(spot: Rect2) -> Vector4:
	return Vector4(spot.position.x + _set.side, spot.position.y, spot.end.x + _set.side, spot.end.y)


## seen 은 지금 화면에 보이는 맵의 자리입니다.
func step(dt: float, seen: Rect2) -> void:
	_t += dt
	_turn()
	position = seen.position.round()
	var gone := seen.get_center() - _at
	var spot := seen.size * 0.5 - _look + Vector2(0, maxf(SHUT, -gone.y * OPEN) + tilt)
	var room := Vector2(ceilf(seen.size.x) + 1.0, clampf(ceilf(spot.y + _set.solid), 0.0, ceilf(seen.size.y) + 1.0))
	if _room != room:
		_room = room
		_sky.queue_redraw()
	_far.position = (spot - Vector2(_set.side + gone.x * SLIDE[0], 0)).round()
	if _set.has("near"):
		_near.position = (spot - Vector2(_set.side + gone.x * SLIDE[1], -_set.near_top)).round()
	if _lake:
		_lake.lamps = lamps
		_lake.trek = trek
		_lake.step(dt)
	for one: Sprite2D in _clouds + _puffs:
		var seat: Vector2 = one.get_meta("seat")
		one.position = Vector2(fposmod(seat.x + one.get_meta("pace") * _t, ROUND) + _far.position.x - 100.0, seat.y + spot.y).round()
	for puff in _puffs:
		puff.modulate = Color(_now[8], puff.get_meta("thick"))
	var ink: ShaderMaterial = _sky.material
	ink.set_shader_parameter("low_at", _set.ridge + spot.y)
	ink.set_shader_parameter("slide", -_far.position.x)
	ink.set_shader_parameter("sun", _far.position + Vector2(_set.side + _now[11][0], _now[11][1]))
	_spark.queue_redraw()
	if _set.has("road"):
		_lamps.queue_redraw()
	if _crowd:
		_crowd.modulate.a = 1.0 if world.host == null or not world.host.fallen else move_toward(_crowd.modulate.a, 0.0, dt * 0.6)      # 온 들판이 무너질 때 저 멀리의 것도 차츰 스러집니다
		_crowd.visible = _crowd.modulate.a > 0.0
		_eyes.visible = _crowd.visible and world.host != null and world.host.lit > 0.01
		_eyes.queue_redraw()


## 해가 있는 맵의 자리.
func sun() -> Vector2:
	return position + _far.position + Vector2(_set.side + _now[11][0], _now[11][1]) if not _now.is_empty() else position


## 길을 걸어 내려가는 사람(vista.gd 의 walk)의 발이 있는 맵의 자리.
func walker() -> Vector2:
	return position + _near.position + _stride()[0]


## 때가 바뀌는 동안 빛깔을 섞습니다. 얼마나 넘어갔는지는 daylight.gd 가 정합니다.
func _turn() -> void:
	var hour := world.daylight.hour if world.daylight.hour in HOURS else "noon"
	var part := world.daylight.part()
	if hour == _hour and part == _part:
		return
	if hour != _hour or part < _part:
		_was = _now if not _now.is_empty() else _colors(hour)
		_hour = hour
	_part = part
	var to := _colors(hour)
	_now = range(to.size()).map(func(i: int) -> Variant: return _was[i].lerp(to[i], part) if to[i] is Color else range(5).map(func(k: int) -> float: return lerpf(_was[i][k], to[i][k], part)))
	var ink: ShaderMaterial = _sky.material
	for i in 4:
		ink.set_shader_parameter(["top", "mid", "low", "glow"][i], _now[i])
	ink.set_shader_parameter("stars", _now[11][2])
	var rows := [[_far, 4, 0.0 if _set.has("near") else 0.94], [_near, 6, 0.94], [_clouds[0], 9, 0.0]]
	if _lake:
		rows.append([_lake.sunny, 4, 0.0])
		_lake.gold = _now[11][4]
		_lake.reek = _now[9]
		_lake.tone = _now[4]
		_far.material.set_shader_parameter("sheen", Color(_now[2], 0.55))      # 지평선의 하늘빛이 먼 얼음에 비칩니다
	for row: Array in rows:
		var mat: ShaderMaterial = row[0].material
		mat.set_shader_parameter("lit", _now[row[1]])
		mat.set_shader_parameter("dim", _now[row[1] + 1])
		mat.set_shader_parameter("haze", _now[8])
		mat.set_shader_parameter("thick", row[2])
	_far.material.set_shader_parameter("ice", _now[11][3])
	if _set.has("city"):
		for one: Sprite2D in [_far, _near]:
			one.material.set_shader_parameter("night", 0.62 * _now[11][2])


func _colors(hour: String) -> Array:
	return HOURS[hour].map(func(one: Variant) -> Variant: return Color(one) if one is String else one if one.size() > 4 else one + [0.0])


## 얼음 호수에서 이따금 번쩍이는 빛과, 어두울수록 또렷해지는 빛기둥.
func _twinkle() -> void:
	if _now.is_empty():      # 맵을 연 첫 장에는 아직 때를 모릅니다
		return
	var lake: Rect2 = _set.lake
	var beam: Rect2 = _set.beam
	var big := beam.size.x / 66.0
	var power: float = 0.35 + 0.65 * _now[11][3]
	for k in 5:      # 빛기둥: 가는 빛줄기 다섯이 저마다 천천히 밝아졌다 어두워집니다
		var glow := maxf(_now[11][3] - 0.35, 0.0) * (0.20 + 0.14 * sin(_t * (0.5 + 0.13 * k) + k * 1.7))
		var x: float = _set.side + beam.position.x + (9.0 + k * 12.0) * big
		var wide := (5.0 + 2.0 * (k % 3)) * big
		_spark.draw_polygon([Vector2(x, beam.position.y - 30.0), Vector2(x + wide, beam.position.y - 30.0), Vector2(x + wide, beam.end.y + 16.0), Vector2(x, beam.end.y + 16.0)],
			[Color(0.45, 0.96, 1.0, 0.0), Color(0.45, 0.96, 1.0, 0.0), Color(0.70, 1.0, 1.0, glow), Color(0.70, 1.0, 1.0, glow)])
	for k in 8:
		var beat := _t * (0.31 + 0.05 * (k % 3)) + k * 0.37
		var turn := floorf(beat)
		var much := pow(maxf(sin((beat - turn) * PI), 0.0), 5.0) * power
		if much < 0.04:
			continue
		var off := Vector2.from_angle(turn * 2.4 + k * 1.9) * sqrt(fposmod(turn * 0.37 + k * 0.29, 1.0)) * 0.40
		var at := (lake.get_center() + Vector2(_set.side, 0) + off * lake.size).round()
		var arm := roundf(2.0 + 4.0 * much)
		_spark.draw_rect(Rect2(at - Vector2(arm, 0), Vector2(arm * 2.0 + 2.0, 2)), Color(0.86, 0.98, 1.0, much * 0.55))
		_spark.draw_rect(Rect2(at - Vector2(0, arm), Vector2(2, arm * 2.0 + 2.0)), Color(0.86, 0.98, 1.0, much * 0.55))
		_spark.draw_rect(Rect2(at, Vector2(2, 2)), Color(1, 1, 1, much))


## 먼 평원에 선 갑옷들의 투구마다 켜지는 푸른빛. 지평선까지 이어집니다.
func _kindle() -> void:
	var power: float = world.host.lit
	for i in _heads.size():
		var head: Array = _heads[i]
		var big := maxf(1.0, roundf(head[2] / 11.0))
		var much := power * (0.62 + 0.38 * sin(_t * (1.1 + 0.07 * (i % 9)) + i * 1.7))
		_eyes.draw_rect(Rect2(head[0] - big, head[1] - big, big * 3.0, big * 3.0), Color(0.30, 0.62, 1.0, much * 0.34))
		_eyes.draw_rect(Rect2(head[0], head[1], big, big), Color(0.80, 0.95, 1.0, much))


## 먼 도시의 창문. 어두워질수록 하나둘 켜지고, 저마다 천천히 깜박입니다.
func _city() -> void:
	if _now.is_empty() or _panes.is_empty() or _now[11][2] <= 0.0:
		return
	for i in _panes.size():
		var pane: Array = _panes[i]
		var luck := fposmod(i * 0.618034, 1.0)
		var much := smoothstep(luck * 0.6, luck * 0.6 + 0.25, _now[11][2]) * (0.80 + 0.20 * sin(_t * (0.5 + luck) + i * 1.7))
		if much <= 0.0:
			continue
		for ring: Array in ([[4, 0.10], [2, 0.20]] if int(pane[2]) > 1 else [[3, 0.07], [1, 0.16]]):      # 창마다 번지는 불빛이 겹쳐, 도시 위가 온통 불그스름합니다
			_spark.draw_rect(Rect2(pane[0] - ring[0], pane[1] - ring[0], pane[2] + ring[0] * 2, pane[2] + ring[0] * 2), Color(1.0, 0.70, 0.34, much * ring[1]))
		_spark.draw_rect(Rect2(pane[0], pane[1], pane[2], pane[2]), Color(PANE, much))


## 비탈의 작은 모닥불과, 길을 걸어 내려가는 사람.
func _light_up() -> void:
	if not _set.has("near"):
		return
	var off := Vector2(_set.side, -_set.near_top)
	if fire > 0.0:
		var at: Vector2 = (_set.hearth + off).round()
		var beat := 0.84 + 0.10 * sin(_t * 7.3) + 0.06 * sin(_t * 12.1 + 1.0)
		for ring: Array in [[58, 0.06], [40, 0.09], [25, 0.14], [13, 0.24]]:      # 눈밭에 번지는 불빛
			_pool(at + Vector2(0, -2), ring[0], Color(1.0, 0.62, 0.28, minf(ring[1] * beat * fire, 1.0)))
		var on := minf(fire, 1.0)
		var tip := 2.0 * int(beat > 0.84) + 2.0 * int(beat > 0.95)
		_lamps.draw_rect(Rect2(at + Vector2(-5, 0), Vector2(11, 2)), Color(0.20, 0.11, 0.08, on))      # 장작
		for part: Array in [[-3, -4, 7, 4, "f07a22"], [-2, -7, 5, 4, "f8a034"], [-1, -10.0 - tip, 3, 4.0 + tip, "f8a034"], [-1, -6, 3, 5, "fff0b4"]]:
			_lamps.draw_rect(Rect2(at + Vector2(part[0], part[1]), Vector2(part[2], part[3])), Color(Color(part[4]), on))
	if walk < 0.0 or walk >= 1.0:
		return
	var now := _stride()
	var spot: Vector2 = now[0]
	var tall: float = now[1]
	if tall < TINY:      # 그림을 이보다 줄이면 양산의 빛깔이 뭉개집니다. 노란 점과 그 밑의 어두운 점으로 그립니다
		var wide := maxf(roundf(tall * 0.9), 4.0)
		var cap := maxf(roundf(tall * 0.45), 2.0)
		var dim: Color = _now[6] if not _now.is_empty() else Color.WHITE
		_lamps.draw_rect(Rect2((spot - Vector2(1, tall - cap)).round(), Vector2(2, tall - cap)), DUSKY * dim)
		_lamps.draw_rect(Rect2((spot - Vector2(wide * 0.5, tall - 1.0)).round(), Vector2(wide, cap - 1.0)), SILK * dim)
		_lamps.draw_rect(Rect2((spot - Vector2(wide * 0.5 - 1.0, tall)).round(), Vector2(wide - 2.0, cap - 1.0)), SILK.lightened(0.25) * dim)
		return
	var sheet: Texture2D = load(WALKER)
	var cell := Vector2(sheet.get_width() / 8.0, sheet.get_height())
	var size := (cell * tall / cell.y).round().max(Vector2(2, 3))
	_lamps.draw_rect(Rect2(spot.round() + Vector2(0, -1), Vector2(maxf(size.x * 0.9, 2), maxf(size.y * 0.10, 1))), Color(0.30, 0.34, 0.62, 0.45))
	_lamps.draw_texture_rect_region(sheet, Rect2((spot - Vector2(size.x * 0.5, size.y)).round(), size), Rect2(Vector2(int(_t * 5.0) % 8 * cell.x, 0), cell), _now[6] if not _now.is_empty() else Color.WHITE)


## 바닥에 번지는 납작하고 둥근 빛. 2px 줄로 쌓아 도트에 맞춥니다.
func _pool(at: Vector2, wide: float, color: Color) -> void:
	var tall := roundf(wide * 0.25) * 2.0
	for k in int(tall):
		var y := k * 2.0 + 1.0 - tall
		var half := roundf(wide * sqrt(1.0 - y * y / (tall * tall)) * 0.5) * 2.0
		_lamps.draw_rect(Rect2(at + Vector2(-half, y - 1.0), Vector2(half * 2.0, 2)), color)


## 그 사람의 발의 자리와 키. 멀어질수록 작아지고 느려집니다. 길의 토막마다 걸리는 시간이 그 자리의 키에 반비례합니다.
func _stride() -> Array:
	var road: Array = _set.road
	var costs: Array = range(road.size() - 1).map(func(i: int) -> float: return Vector2(road[i][0] - road[i + 1][0], (road[i][1] - road[i + 1][1]) * 2.0).length() / (road[i][2] + road[i + 1][2]))
	var left: float = clampf(walk, 0.0, 1.0) * costs.reduce(func(a: float, b: float) -> float: return a + b)
	var k := 0
	while k < costs.size() - 1 and left > costs[k]:
		left -= costs[k]
		k += 1
	var part: float = clampf(left / costs[k], 0.0, 1.0)
	var spot := Vector2(road[k][0], road[k][1]).lerp(Vector2(road[k + 1][0], road[k + 1][1]), part) + Vector2(_set.side, -_set.near_top)
	return [spot, lerpf(road[k][2], road[k + 1][2], part)]
