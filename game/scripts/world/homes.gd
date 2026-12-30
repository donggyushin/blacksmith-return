class_name Homes
extends Node2D
## 마을의 집들: 창마다 닫히는 덧문, 열리는 문, 창과 등의 불, 굴뚝 연기, 도는 풍차와 물레방아.
##
## 맵 json 의 "homes": {"이름": [x, 화면 y, 처음에 켜진 불 0~1], ...} 가 그 자리의 물건(props)에 이름을 붙입니다. 집마다 창과 문, 굴뚝의 자리는 props.json 의 home 이고, 그림은 tools/art/village_homes.py 가 만듭니다.
##   light(이름, 0~1, 초)     창과 처마 등의 불. 문이 열려 있으면 그 안도 함께 밝아집니다
##   shut(이름, 닫는지, 창)   덧문. 창을 적지 않으면 모든 창. 소리는 부르는 쪽에서 냅니다
##   door(이름, 여는지)       문
##   smoke(이름, 0~1)         굴뚝 연기(world/smoke.gd)
## 이름에 "*" 을 적으면 모든 집입니다. 처음 모습은 문도 덧문도 그림 그대로(창은 열리고 문은 닫힘)이고, 때마다 켜는 등은 daylight.gd 가 부릅니다.

const PICTURE := "res://assets/props/%s.png"
const WARM := Color("ffc478")
const JOLT := 0.16            # 덧문이 닫히며 집이 떨리는 시간
const LIGHTS := 9             # 한꺼번에 켜는 빛의 수. 땅은 한 장의 그림이라 빛이 16개를 넘으면 일부가 비추지 않습니다
const MILL_TURN := 21.0       # 풍차가 한 바퀴 도는 시간
const WHEEL_TURN := 11.0
const SAIL := {"cell": 312, "cols": 9, "frames": 36}
const WHEEL := {"cell": Vector2(250, 300), "cols": 5, "frames": 15}

var world: Fight
## 풍차가 도는 빠르기(1 이 보통). 삐걱거릴 때 멈칫하게 바꿉니다.
var mill_pace := 1.0
## 물레방아가 도는 빠르기. 0 이면 서 있습니다.
var wheel_pace := 0.0

var _homes := {}              # 이름 → {prop, panes: [덧문 Sprite2D], door, glow(문 안의 불빛), lamp, lit, want, pace}
var _sails: Array[Sprite2D] = []
var _wheel: Prop
var _wheel_sheet: AtlasTexture
var _turned := 0.0
var _rolled := 0.0
var _jolts := {}
var _halo := Node2D.new()
var _pool: Texture2D
var _t := 0.0


## 이 맵의 집들이 쓰는 그림. 로딩 화면이 미리 읽습니다.
static func files(data: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	if data.has("smoke"):
		out.append(Smoke.PUFF)
	for id: String in data.get("homes", {}):
		for row: Array in data.props:
			if row[1] == data.homes[id][0] and row[2] == data.homes[id][1]:
				for part: String in ["_shut", "_open", "_lit"]:
					if ResourceLoader.exists(PICTURE % (row[0] + part)) and not out.has(PICTURE % (row[0] + part)):
						out.append(PICTURE % (row[0] + part))
	if not out.is_empty() and data.has("homes"):
		out.append_array([PICTURE % "sails", PICTURE % "wheel"])
	return out


func setup(names: Dictionary) -> void:
	_pool = Flame.light(64.0, 1.0, WARM).texture
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_halo.material = glow
	_halo.draw.connect(_paint_halos)
	add_child(_halo)
	for id: String in names:
		var at := Vector2(names[id][0], names[id][1])
		var found: Array = world.props.filter(func(prop: Prop) -> bool: return prop.position == at)
		assert(not found.is_empty(), "집 %s 의 자리에 물건이 없습니다" % id)
		_furnish(id, found[0])
		_homes[id].first = names[id][2] if names[id].size() > 2 else 0.0
	for prop in world.props:
		if prop.kind == "waterwheel_clean":
			_wheel = prop


func _furnish(id: String, prop: Prop) -> void:
	var plan: Dictionary = prop.row().get("home", {})
	var one := {"prop": prop, "panes": [], "door": null, "glow": null, "lamp": null, "lit": 0.0, "want": 0.0, "pace": 0.0, "spots": []}
	if plan.has("panes"):
		var shutters: Texture2D = load(PICTURE % (prop.kind + "_shut"))
		for row: Array in plan.panes:
			var rect := Rect2(row[0], row[1], row[2], row[3])
			var pane := prop.patch(shutters, rect)
			pane.visible = false
			one.panes.append(pane)
			one.spots.append(prop.spot(rect.get_center()))
	if plan.has("door"):
		var rect := Rect2(plan.door[0], plan.door[1], plan.door[2], plan.door[3])
		var ajar: Texture2D = load(PICTURE % (prop.kind + "_open"))
		one.door = prop.patch(ajar, rect)
		one.door.visible = false
		one.glow = Sprite2D.new()      # 불을 켜면 문 안쪽은 하늘빛에 물들지 않고 밝습니다
		one.glow.texture = ajar
		one.glow.region_enabled = true
		one.glow.region_rect = rect
		one.glow.centered = false
		one.glow.flip_h = prop.flip
		one.glow.material = CanvasItemMaterial.new()
		one.glow.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		one.glow.modulate.a = 0.0
		one.door.add_child(one.glow)
	if prop.row().get("lit", false):
		one.lamp = world.glows.lamp(620.0 if plan.has("door") else 420.0, 0.0, WARM)
		one.lamp.position = prop.position + Vector2(0, 6)
		one.lamp.enabled = false
		add_child(one.lamp)
	if plan.has("sails"):
		for k in 4:
			var sail := Sprite2D.new()
			sail.texture = load("res://assets/props/sails.png")
			sail.region_enabled = true
			sail.centered = false
			sail.offset = Vector2(-SAIL.cell, -SAIL.cell)
			sail.rotation = PI * 0.5 * k
			sail.position = prop.spot(Vector2(plan.sails[0], plan.sails[1])) - prop.position
			prop.hang(sail)
			_sails.append(sail)
	_homes[id] = one


## 처음 모습으로.
func reset() -> void:
	for id: String in _homes:
		shut(id, false)
		door(id, false)
		light(id, _homes[id].first)
	mill_pace = 1.0
	wheel_pace = 1.0 if _wheel else 0.0


func names() -> Array:
	return _homes.keys()


func light(id: String, much: float, sec := 0.0) -> void:
	for one: Dictionary in _pick(id):
		one.want = much
		one.pace = absf(much - one.lit) / sec if sec > 0.0 else INF


## 그 집의 창에 켜진 불의 세기(시험이 봅니다).
func lit(id: String) -> float:
	return _homes[id].lit


func shut(id: String, on: bool, window := -1) -> void:
	for one: Dictionary in _pick(id):
		for i: int in one.panes.size():
			if (window < 0 or i == window) and one.panes[i].visible != on:
				one.panes[i].visible = on
				_jolts[one.prop] = JOLT


func door(id: String, open: bool) -> void:
	for one: Dictionary in _pick(id):
		if one.door and one.door.visible != open:
			one.door.visible = open
			if not open:
				_jolts[one.prop] = JOLT


## 집마다 [켤 불의 세기, 문이 열렸는지, 창마다 덧문이 닫혔는지]. 껐다 켜도 마을의 모습이 같은지 시험이 견줍니다.
func looks() -> Dictionary:
	var out := {}
	for id: String in _homes:
		var one: Dictionary = _homes[id]
		out[id] = [one.want, one.door != null and one.door.visible, one.panes.map(func(pane: Sprite2D) -> bool: return pane.visible)]
	return out


func smoke(id: String, much: float, now := false) -> void:
	if world.smoke:
		for one: String in (_homes.keys() if id == "*" else [id]):
			world.smoke.power(one, much, now)


func _pick(id: String) -> Array:
	return _homes.values() if id == "*" else [_homes[id]] if _homes.has(id) else []


func step(dt: float) -> void:
	_t += dt
	for one: Dictionary in _homes.values():
		if one.lit != one.want:
			one.lit = one.want if one.pace == INF else move_toward(one.lit, one.want, one.pace * dt)
			one.prop.shine(one.lit)
			if one.glow:
				one.glow.modulate.a = one.lit
	_burn_lamps()
	for prop: Prop in _jolts.keys():
		_jolts[prop] -= dt
		var much: float = maxf(_jolts[prop] / JOLT, 0.0)
		prop.nudge(Vector2(roundf(sin(much * PI * 3.0) * 2.0 * much), 0.0))
		if much <= 0.0:
			_jolts.erase(prop)
	if not _sails.is_empty():
		_turned = fposmod(_turned + dt * mill_pace / MILL_TURN * 4.0, 1.0)      # 네 갈래가 같으므로 4분의 1바퀴마다 처음 그림입니다
		var i := int(_turned * SAIL.frames) % int(SAIL.frames)
		for sail in _sails:
			sail.region_rect = Rect2(i % int(SAIL.cols) * SAIL.cell, i / int(SAIL.cols) * SAIL.cell, SAIL.cell, SAIL.cell)
	if _wheel:
		_rolled = fposmod(_rolled + dt * wheel_pace / WHEEL_TURN * 8.0, 1.0)
		var i := int(_rolled * WHEEL.frames) % int(WHEEL.frames)
		if _wheel_sheet == null:
			_wheel_sheet = AtlasTexture.new()
			_wheel_sheet.atlas = load("res://assets/props/wheel.png")
			_wheel.wear_picture(_wheel_sheet)
		_wheel_sheet.region = Rect2(Vector2(i % int(WHEEL.cols), i / int(WHEEL.cols)) * WHEEL.cell, WHEEL.cell)
	_halo.queue_redraw()


## 카메라에서 가까운 집과 등부터 LIGHTS 개까지만 땅과 사람을 비춥니다.
func _burn_lamps() -> void:
	var eye := world.eye()
	var burning: Array = _homes.values().filter(func(one: Dictionary) -> bool: return one.lamp != null and one.lit > 0.0)
	burning.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.prop.position.distance_squared_to(eye) < b.prop.position.distance_squared_to(eye))
	for one: Dictionary in _homes.values():
		if one.lamp:
			one.lamp.enabled = false
	for i in mini(burning.size(), LIGHTS):
		var dark := 1.0 - world.sky.color.get_luminance()
		burning[i].lamp.enabled = true
		burning[i].lamp.energy = burning[i].lit * clampf(dark * 1.7, 0.05, 1.1) * (1.0 + 0.03 * sin(_t * 5.3 + i))


## 어두울 때 창과 등 둘레에 번지는 빛.
func _paint_halos() -> void:
	var dark := clampf((1.0 - world.sky.color.get_luminance()) * 1.6, 0.0, 1.0)
	if dark <= 0.02:
		return
	var eye := world.eye()
	for one: Dictionary in _homes.values():
		if one.lit <= 0.0 or absf(one.prop.position.x - eye.x) > 1500.0 or absf(one.prop.position.y - eye.y) > 1300.0:
			continue
		for i: int in one.panes.size():
			if not one.panes[i].visible:
				_halo.draw_texture_rect(_pool, Rect2(one.spots[i] - Vector2(110, 100), Vector2(220, 200)), false, Color(WARM, 0.30 * one.lit * dark))
		if one.panes.is_empty():      # 등불
			var top: Vector2 = one.prop.frame().position + Vector2(one.prop.frame().size.x * 0.5, 34.0)
			_halo.draw_texture_rect(_pool, Rect2(top - Vector2(130, 120), Vector2(260, 240)), false, Color(WARM, 0.42 * one.lit * dark))
