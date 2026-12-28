extends Stage
## 이튿날의 마을에만 있는 일: 가게에서 사고 깎기, 빈 수레, 모루의 먼지와 그 곁에서 혼자 반짝이는 망치, 화덕의 새는 주전자, 삐걱거리는 풍차, 뒷산 숯가마의 연기.
## 가게의 값과 말은 맵 json 의 town.shops(tools/art/village_story.py 의 SHOPS)이고, 열쇠는 그 가게의 장면(scenes)의 id 입니다.
##   title, label, goods [[물건, 개수], ...], price 처음의 값, soft 통하는 방법, ways {방법: [대사]}, calls {말: 값} 그 말이 나오는 순간에 고쳐 적는 값
## 깎아 둔 값은 Passage.tale 의 deals 에 남아, 그냥 나갔다가 다시 와도 그대로입니다.

const WAYS := [["praise", "칭찬한다"], ["plea", "사정을 말한다"], ["leave", "돌아선다"]]
const PURSE := [["reed", "……모자라? 하아. 이건 내 비상금인데."]]
const GOLD := 50                    # 이 맵부터 바로 열어 볼 때 지닌 금화(소굴의 금고에서 얻은 만큼)
const MARKS := ["villager_well", "kid", "innkeeper"]      # 망치 표시를 살펴보는 세 이야기
const PROP := "res://assets/props/%s.png"
const CART := Vector2(6, -3)        # 끄는 사람에게서 잰 수레의 자리(끌채의 끝)
const MOTE := 2.0                   # 먼지 한 알이 떠 있는 시간
const KILN := [[6016, 2566, 2.0, "", "8d8796"], [6040, 2552, 2.0, "", "9a94a2"], [6058, 2568, 1.8, "", "8d8796"]]      # 뒷산에서 오르는 숯가마의 짙은 연기(smoke.gd 의 줄)
const WOOD := 2690.0                # 이보다 남쪽에 선 나무는 그 연기를 가립니다. 숲 뒤에서 오르는 것처럼 보입니다
const DRIP := 1.7                   # 주전자에서 물이 한 방울 떨어지는 사이
const GLEAM := 2.6                  # 망치가 반짝이는 사이
const CREAKS := 9.0                 # 셋을 다 본 뒤로 풍차가 이만큼마다 삐걱거립니다

var shop := Shop.new()
var _cart: Prop
var _dust := Node2D.new()
var _motes: Array[Dictionary] = []
var _hammer: Sprite2D
var _kettle: Sprite2D
var _kiln := Smoke.new()
var _calls := {}                    # 지금 깎는 말에서 값을 고쳐 적을 자리
var _t := 0.0
var _creak_in := CREAKS
var _groan: Tween


func setup() -> void:
	add_child(shop)
	_dust.z_index = 2
	_dust.draw.connect(_paint_dust)
	world.people_layer().add_child(_dust)
	world.people_layer().add_child(_kiln)
	_kiln.position.y = WOOD
	_kiln.setup(KILN.map(func(row: Array) -> Array: return [row[0], row[1] - WOOD] + row.slice(2)))
	_hammer = _lay("anvil", "hammer_rest", Vector2(34, -64))
	_hammer.draw.connect(_paint_gleam)
	_kettle = _lay("hearth_out", "tea_kettle", Vector2(-28, -66))
	_kettle.draw.connect(_paint_drip)


func enter() -> void:
	if world.passage.brought.is_empty() and Save.opened.is_empty() and world.hero.bag.gold == 0:
		world.hero.bag.earn(GOLD)
	shop.close(true)
	_calls = {}
	_motes.clear()
	_kiln.power("", 1.0 if town.did("mill") else 0.0, true)
	_creak_in = CREAKS
	if _groan:
		_groan.kill()
	world.homes.mill_pace = 1.0
	if _cart:
		_cart.queue_free()
		_cart = null


## 맵의 물건 kind 위에 그림을 얹습니다. at 은 그 물건이 땅에 닿은 점에서 잰, 그림의 왼쪽 위입니다.
func _lay(kind: String, art: String, at: Vector2) -> Sprite2D:
	var out := Sprite2D.new()
	out.texture = load(PROP % art)
	out.centered = false
	out.position = at
	for prop in world.props:
		if prop.kind == kind:
			prop.hang(out)
			break
	return out


func act(what: String, run: int) -> bool:
	match what:
		"shop":
			return await _trade(run)
		"cart":
			_cart = Prop.new()
			_cart.setup("cart", town.folk.villager_b.position + CART, false)
			world.people_layer().add_child(_cart)
		"cart_gone":
			if _cart:
				_cart.queue_free()
				_cart = null
		"dust":
			_puff(Vector2(2664, 2546))
		"creak":
			_creak()
		"smoke":
			_kiln.power("", 1.0)
	return true


func finished(id: String) -> void:
	var rules: Dictionary = town._rules.shops.get(id, {})
	for goods: Array in rules.get("goods", []):
		world.hud.toast(goods[0], goods[1])
	if MARKS.has(id):
		world.hud.notice("icon_hammer", "망치 표시 %d / %d" % [MARKS.filter(town.did).size(), MARKS.size()])


func step(dt: float) -> void:
	_t += dt
	_kiln.step(dt, world.eye() - _kiln.position)
	if _cart:
		_cart.position = town.folk.villager_b.position + CART + Vector2(0, roundf(sin(_t * 13.0)))
	for word: String in _calls.keys():      # 상인이 그 값을 말하는 순간에 고쳐 적습니다
		var at := world.dialog.showing().find(word)
		if at >= 0 and world.dialog.said() >= at + word.length():
			shop.cut(_calls[word])
			_calls.erase(word)
	if not _motes.is_empty():
		for mote: Dictionary in _motes:
			mote.t += dt
			mote.at += mote.go * dt
			mote.go = mote.go.lerp(Vector2(6, 9), 1.0 - exp(-1.9 * dt))
		_motes.assign(_motes.filter(func(mote: Dictionary) -> bool: return mote.t < MOTE))
		_dust.queue_redraw()
	_kettle.queue_redraw()
	_hammer.queue_redraw()
	if town.did("creak") and not world.over:
		_creak_in -= dt
		if _creak_in <= 0.0:
			_creak_in = CREAKS
			_creak()


# --- 가게 ---

## 지금 말을 건 가게에서 사거나 그냥 나올 때까지.
func _trade(run: int) -> bool:
	var id := town.playing
	var row: Dictionary = town._rules.shops[id]
	var deals: Dictionary = town.story().get_or_add("deals", {})
	shop.open(row, deals.get(id, row.price), world.hero.bag.gold)
	while true:
		var lines := [["buy", "산다"], ["haggle", "깎아 본다"], ["quit", "그만둔다"]]
		if shop.price() < int(row.price):      # 한 번 깎은 값은 더 깎이지 않습니다
			lines.remove_at(1)
		match await _choose(lines, run):
			"buy":
				if not await _pay(row, run):
					return false
				shop.close()
				return true
			"quit":
				shop.close()
				town.drop()
				return true
			"haggle":
				var way := await _choose(WAYS, run)
				if way == "":
					return false
				_calls = row.calls.duplicate() if way == row.soft else {}
				if not await town.tell(row.ways[way], run):
					return false
				if way == row.soft:
					for word: String in _calls:
						shop.cut(_calls[word])
					_calls = {}
					deals[id] = shop.price()
				elif not shop.tried.has(way):
					shop.tried.append(way)
			_:
				return false
	return false


## 창에 고를 일을 내밀고, 고른 것의 이름을 돌려줍니다. 그 사이 맵이 처음으로 돌아갔으면 "" 입니다.
func _choose(lines: Array, run: int) -> String:
	shop.ask(lines)
	while shop.asking:
		if not await town._frame(run):
			return ""
	return shop.answer


## 값을 치르고 물건을 챙깁니다. 모자라면 리드가 나머지를 냅니다.
func _pay(row: Dictionary, run: int) -> bool:
	var bag := world.hero.bag
	var cost := shop.price()
	var mine := mini(bag.gold, cost)
	if mine > 0:
		Sound.play("coins", -4.0)
		shop.pay(bag.gold - mine)
		if not await town.wait(0.55, run):
			return false
	if mine < cost:
		shop.fall_short()
		if not await town.tell(PURSE, run):
			return false
		Sound.play("coins", -2.0)
		if not await town.wait(0.35, run):
			return false
	bag.earn(-mine)
	for goods: Array in row.goods:
		bag.add(goods[0], goods[1])
	return true


# --- 보이는 것 ---

## 모루에서 쓸린 먼지가 at 둘레로 풀썩 일어납니다.
func _puff(at: Vector2) -> void:
	_dust.position = Vector2(at.x, 2640)      # 모루보다 앞에 그려집니다
	for i in 60:
		_motes.append({"at": at - _dust.position + Vector2(randf_range(-26, 40), randf_range(-6, 4)), "go": Vector2(randf_range(-26, 60), randf_range(-74, -16)), "t": randf_range(-0.5, 0.0), "big": [2, 3, 4][i % 3]})


func _paint_dust() -> void:
	for mote: Dictionary in _motes:
		if mote.t >= 0.0:
			_dust.draw_rect(Rect2(mote.at.round(), Vector2.ONE * mote.big), Color(1.0, 0.95, 0.84, 0.95 * (1.0 - pow(mote.t / MOTE, 2.0))))


## 모두 먼지투성이인 대장간에서 망치만 닦여 있어, 이따금 반짝입니다.
func _paint_gleam() -> void:
	var x := fposmod(_t, GLEAM) / 0.55
	if x > 1.0:
		return
	var big := roundf(11.0 * sin(x * PI))
	for row: Array in [[big, 1.0, Color(1.0, 0.92, 0.7, 0.95)], [roundf(big * 0.5), 2.0, Color(1.0, 0.98, 0.9)]]:
		_hammer.draw_rect(Rect2(Vector2(46, 58) - Vector2(row[0], row[1]), Vector2(row[0], row[1]) * 2.0), row[2])
		_hammer.draw_rect(Rect2(Vector2(46, 58) - Vector2(row[1], row[0]), Vector2(row[1], row[0]) * 2.0), row[2])


## 새는 주전자: 밑동에 맺힌 물이 이따금 한 방울씩 떨어집니다.
func _paint_drip() -> void:
	var x := fposmod(_t, DRIP) / DRIP
	var from := Vector2(26, 57)
	if x < 0.62:
		_kettle.draw_rect(Rect2(from, Vector2(2, 2.0 + roundf(2.0 * x / 0.62))), Color("a9d8ee"))
	elif x < 0.86:
		_kettle.draw_rect(Rect2((from + Vector2(0, 34.0 * pow((x - 0.62) / 0.24, 2.0))).round(), Vector2(2, 4)), Color("a9d8ee"))
	else:
		for side in [-1, 1]:
			_kettle.draw_rect(Rect2((from + Vector2(side * 26.0 * (x - 0.86) / 0.14 * 0.35, 34.0 - 10.0 * sin((x - 0.86) / 0.14 * PI))).round(), Vector2(2, 2)), Color("a9d8ee"))


## 풍차가 힘겹게 멈칫거리며 삐걱댑니다. 멀면 작게 들립니다.
func _creak() -> void:
	var far: float = town.folk.granny.position.distance_to(world.eye())
	if far < 2200.0:
		Sound.play("windmill_creak", lerpf(1.0, -22.0, clampf((far - 300.0) / 1900.0, 0.0, 1.0)), 0.03)
	if _groan:
		_groan.kill()
	_groan = create_tween()
	for row: Array in [[0.1, 0.25], [1.7, 0.45], [0.06, 0.3], [1.0, 0.7]]:
		_groan.tween_property(world.homes, "mill_pace", row[0], row[1]).set_trans(Tween.TRANS_SINE)
