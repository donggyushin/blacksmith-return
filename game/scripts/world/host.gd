class_name Host
extends Node
## 들판에 줄지어 선 빈 갑옷 수백 벌(맵 json 의 host. tools/art/frost_field.py 의 ARMY). 싸우는 적이 아니라 풍경이고, 밤에 걸어 나오는 갑옷은 여기서 하나를 데려갑니다(take).
## 낮에는 모두 북쪽을 보고 서 있습니다. 불이 켜지면 가까운 줄부터 차례로 불 쪽을 돌아보고(face), 투구 틈에 푸른빛이 켜집니다(kindle).
## 해가 뜨면 햇빛이 닿는 것부터 동쪽으로 돌아서서 두 손을 내밀고(greet), 하나씩(drop), 그리고 모두 무너집니다(fall). 이어 하는 아침에는 처음부터 무너져 있습니다(lie).
##
## 수백 벌이라 Prop 으로 두지 않습니다. 그러면 걸음마다 사람 수만큼 모든 물건을 살피는 코드(Fight._see_through, settle)가 느려집니다. 대신
##   그림은 한 장(assets/host/suits.png)에서 읽어 한꺼번에 그리고, 옆으로 나란히 선 한 줄이 노드 하나라 사람과 앞뒤로 정렬됩니다.
##   걷지 못하는 자리는 걸을 자리의 그림에서 이미 빠져 있고, 발밑의 그늘은 땅의 그림에 구워져 있습니다.
##   한 줄이 다 멎으면(busy) 다시 무슨 일이 생길 때까지 그 줄의 갑옷을 하나씩 살피지 않습니다. 벌마다의 값을 바꾸는 함수는 끝에 wake 를 부릅니다.
##
## 맵 json: "host": [[y, [[종류, x, y, 방향, 그늘], ...]], ...]. 한 묶음이 한 줄이고 앞의 y 가 앞뒤를 가르는 자리입니다. 종류와 방향은 KINDS, WAYS 의 차례이고, 그늘(0~1)은 없으면 적지 않습니다.

const SHEET := "res://assets/host/suits.png"
const TABLE := "res://assets/host/suits.json"
const KINDS := ["shield", "spear", "bow"]
const WAYS := ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]      # 이 차례로 한 칸씩 돕니다(tools/art/host_sheet.py)
const STEP := 0.13        # 한 칸 도는 데 걸리는 시간. 얼어붙은 갑옷이라 뚝뚝 끊기며 돕니다
const HALO := 74.0        # 투구 둘레로 번지는 푸른빛의 지름
const CLEAR := 0.34       # 사람을 가릴 때의 진하기(Prop.CLEAR)
const BEHIND := Vector2(62, 170)      # 갑옷이 사람을 가리는 자리: 발에서 좌우로, 그리고 뒤로 이만큼 안
const RING := 0.42        # 두드려진 갑옷이 떠는 시간
const BLUE := Color(0.42, 0.72, 1.0)
const SHADE := Color(0.62, 0.69, 0.84)      # 언덕 바로 너머의 그늘
const EAST := 2           # 동쪽(WAYS 의 차례)
# 해가 뜰 때의 장(suits.json 의 <종류>_dawn. host_sheet.py 의 DAWN): 0~2 무기를 내려놓고 두 손을 내밂, 3~5 손을 내리고 편히 섬, 6~9 무너짐
const REACH := 2
const SINK := 6
const LAIN := 9
const BEATS := [0.0, 0.20, 0.24, 0.0, 0.22, 0.26, 0.24, 0.09, 0.09, 0.11]      # 그 장이 나오기까지 앞의 장에 머무는 시간

const LONG := Transform2D(Vector2(0.80, 0.35), Vector2(1.30, -0.59), Vector2.ZERO)      # 막 뜬 해가 드리우는 긴 그림자: 그림의 오른쪽으로 1px 와 아래로 1px 가 땅에서 가는 거리
const DUSKY := Color(0.17, 0.14, 0.38)      # 그 그림자의 빛깔

static var _sheet: Texture2D
static var _table := {}
static var _soft: Texture2D

## 한 벌이 무너져 땅에 닿았습니다(화면에 보이는 것만).
signal sank(at: Vector2)

var world: Fight
## 지금 켜져 있는 푸른빛의 세기(지평선의 먼 갑옷들이 함께 봅니다. horizon.gd)와, 해가 떠 모두 무너졌는지.
var lit := 0.0
var fallen := false
var _want := 0.0
var _ranks: Array[Rank] = []
var _shades := Node2D.new()      # 해돋이의 긴 그림자. 땅 바로 위에 깔립니다
var _long := false


## 한 벌. at 은 발의 자리, way 는 보는 쪽(WAYS 의 차례), eyes 는 푸른빛의 세기.
class Suit:
	var kind := ""
	var at := Vector2.ZERO
	var way := 0
	var want := 0
	var wait := 0.0        # 돌아서기(와 다음 칸으로 넘어가기)까지 남은 시간
	var eyes := 0.0
	var glow := 0.0        # 켜지려는 세기
	var lag := 0.0         # 켜지기까지 남은 시간
	var clear := 1.0
	var gone := false      # 싸우러 나갔거나 무너져 자리에 없음
	var home := Vector2.INF      # 이야기가 데리고 나가 다른 데 서 있는 것(lend)이 본디 서 있던 자리. INF 면 줄에 서 있습니다
	var front := Vector2.ZERO    # 그것이 보는 쪽
	var beat := 0.0        # 빛이 저마다 다르게 일렁이게 하는 수
	var jolt := 0.0        # 두드려져 잘게 떠는 남은 시간
	var tone := Color.WHITE      # 언덕의 그늘에 선 것은 조금 어둡습니다
	var born := 0          # 낮에 보고 서 있던 쪽
	var act := -1          # 해가 뜰 때의 장. 음수면 그냥 서 있습니다
	var goal := -1         # 거기까지 넘어갑니다
	var rest := 0.0        # 다음 장까지 남은 시간
	var sun := INF         # 햇빛이 닿기까지 남은 시간
	var shade := 0.0       # 긴 그림자의 진하기 0~1

	## 지금 그릴 자리 [x, y, 너비, 높이, 발의 x, 발의 y].
	func cell() -> Array:
		return Host._table[kind][way].body if act < 0 else Host._table[kind + "_dawn"][act]


## 옆으로 나란히 선 한 줄.
class Rank:
	extends Node2D
	var suits: Array[Suit] = []
	var wide := Vector2(INF, -INF)      # 왼쪽 끝과 오른쪽 끝
	var deep := Vector2(INF, -INF)      # 맨 뒤와 맨 앞에 선 발의 y
	var busy := true       # 돌아서거나 떨거나 무너지거나 빛이 켜지는 도중인 것이 있음
	var faint := false     # 사람을 가려 옅어진 것이 있음
	var bright := false    # 푸른빛이 켜진 것이 있음
	var glow := Node2D.new()

	## 벌마다의 값이 바깥에서 바뀌었습니다. 다시 그리고, 다 멎을 때까지 살핍니다.
	func wake() -> void:
		busy = true
		queue_redraw()
		glow.queue_redraw()

	## 이 줄의 누군가가 뒤에 선 사람을 가릴 만큼 가까운지. 아니면 하나씩 묻지 않아도 됩니다.
	func veils(people: Array[Node2D]) -> bool:
		for one in people:
			if one.position.y < deep.y and one.position.y > deep.x - Host.BEHIND.y and one.position.x > wide.x - Host.BEHIND.x and one.position.x < wide.y + Host.BEHIND.x:
				return true
		return false

	func _draw() -> void:
		for suit in suits:
			if suit.gone or suit.home != Vector2.INF:
				continue
			var cell := suit.cell()
			var sway := Vector2(roundf(3.0 * sin(suit.jolt * 90.0) * suit.jolt / Host.RING), 0.0) if suit.jolt > 0.0 else Vector2.ZERO
			draw_texture_rect_region(Host._sheet, Rect2(suit.at + sway - position - Vector2(cell[4], cell[5]), Vector2(cell[2], cell[3])), Rect2(cell[0], cell[1], cell[2], cell[3]), Color(suit.tone, suit.clear))

	func shine() -> void:
		for suit in suits:
			var one: Dictionary = Host._table[suit.kind][suit.way]
			if suit.gone or suit.home != Vector2.INF or suit.eyes <= 0.01:
				continue
			var head := suit.at - position + Vector2(0, -156)
			if one.has("eyes"):
				var cell: Array = one.eyes
				var spot := Rect2(suit.at - position - Vector2(cell[4], cell[5]), Vector2(cell[2], cell[3]))
				glow.draw_texture_rect_region(Host._sheet, spot, Rect2(cell[0], cell[1], cell[2], cell[3]), Color(1, 1, 1, suit.eyes * suit.clear))
				head = spot.get_center()
			var wide_ := Host.HALO * (0.85 if one.has("eyes") else 0.6)
			glow.draw_texture_rect(Host._soft, Rect2(head - Vector2(wide_, wide_) * 0.5, Vector2(wide_, wide_)), false, Color(Host.BLUE, suit.eyes * suit.clear * (0.50 if one.has("eyes") else 0.26)))


## 이 맵에서 미리 읽어 둘 파일(ui/loading.gd).
static func files(data: Dictionary) -> PackedStringArray:
	return [SHEET] if data.has("host") else []


func setup(rows: Array, world_: Fight) -> void:
	world = world_
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
		_soft = _round()
	_sheet = load(SHEET)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for row: Array in rows:
		var rank := Rank.new()
		rank.position = Vector2(0, row[0])
		for one: Array in row[1]:
			var suit := Suit.new()
			suit.kind = KINDS[int(one[0])]
			suit.at = Vector2(one[1], one[2])
			suit.way = int(one[3])
			suit.want = suit.way
			suit.born = suit.way
			if one.size() > 4:
				suit.tone = Color.WHITE.lerp(SHADE, one[4])
			suit.beat = dice.randf() * TAU
			rank.suits.append(suit)
			rank.wide = Vector2(minf(rank.wide.x, suit.at.x), maxf(rank.wide.y, suit.at.x))
			rank.deep = Vector2(minf(rank.deep.x, suit.at.y), maxf(rank.deep.y, suit.at.y))
		rank.glow.material = CanvasItemMaterial.new()
		rank.glow.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		rank.glow.draw.connect(rank.shine)
		rank.glow.visible = false
		rank.add_child(rank.glow)
		world.people_layer().add_child(rank)
		_ranks.append(rank)
	_shades.draw.connect(_draw_shades)
	_shades.visible = false
	world.add_child(_shades)
	world.move_child(_shades, world.people_layer().get_index())


## 가운데가 밝고 가장자리로 사라지는 둥근 빛.
static func _round() -> Texture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.0)])
	var out := GradientTexture2D.new()
	out.gradient = fade
	out.fill = GradientTexture2D.FILL_RADIAL
	out.fill_from = Vector2(0.5, 0.5)
	out.fill_to = Vector2(1.0, 0.5)
	out.width = 64
	out.height = 64
	return out


## 모두 at 쪽으로 돌아섭니다. 가까운 것부터 1초에 pace(px)씩 번져 갑니다. pace 가 0 이면 바로 그렇게 서 있습니다.
func face(at: Vector2, pace := 0.0) -> void:
	for rank in _ranks:
		for suit in rank.suits:
			suit.want = way_to(at - suit.at)
			suit.wait = suit.at.distance_to(at) / pace + fmod(suit.beat, 0.35) if pace > 0.0 else 0.0
			if pace <= 0.0:
				suit.way = suit.want
		rank.wake()


## 투구 틈의 푸른빛을 power 로 켭니다(0 이면 끔). from 에서 가까운 것부터 번집니다.
func kindle(power: float, from := Vector2.ZERO, pace := 0.0) -> void:
	_want = power
	if pace <= 0.0:
		lit = power
	for rank in _ranks:
		for suit in rank.suits:
			suit.glow = power
			suit.lag = suit.at.distance_to(from) / pace + fmod(suit.beat * 3.0, 0.6) if pace > 0.0 else 0.0
			if pace <= 0.0:
				suit.eyes = power
		rank.wake()


## at 에서 가장 가까운(kind 를 적으면 그 종류만) 갑옷을 줄에서 빼고 [선 자리, 보는 쪽(길이 1 의 Vector2)] 을 돌려줍니다. 싸우러 걸어 나오는 갑옷이 거기서 그 모습 그대로 나타납니다. 없으면 [at, 위쪽] 입니다.
func take(at: Vector2, kind := "") -> Array[Vector2]:
	var best: Suit
	var home: Rank
	for rank in _ranks:
		for suit in rank.suits:
			if not suit.gone and (kind == "" or suit.kind == kind) and (best == null or suit.at.distance_squared_to(at) < best.at.distance_squared_to(at)):
				best = suit
				home = rank
	if best == null:
		return [at, Vector2.UP]
	best.gone = true
	home.wake()
	return [best.at, best.front if best.home != Vector2.INF else Vector2.from_angle(PI * 0.5 - best.way * TAU / 8.0)]


## at 에 가장 가까운 kind 의 갑옷을 이야기가 데리고 나가, to 에서 front 쪽을 보고 서 있습니다. 여기서는 그리지 않습니다(그리는 것은 actors/husk.gd).
## 싸움이 그 자리에서 갑옷을 부르면(take) 이것이 나오고, 돌려받은 것의 gone 이 켜집니다. 싸움을 다시 하면(restore) 도로 to 에 서 있습니다.
func lend(at: Vector2, kind: String, to: Vector2, front: Vector2) -> Suit:
	var best: Suit
	for rank in _ranks:
		for suit in rank.suits:
			if suit.kind == kind and (best == null or suit.at.distance_squared_to(at) < best.at.distance_squared_to(at)):
				best = suit
		rank.wake()
	if best.home == Vector2.INF:
		best.home = best.at
	best.at = to
	best.front = front
	return best


## 이야기가 데리고 나간 갑옷까지 모두 줄에 세우고, 낮에 서 있던 그 모습으로 되돌립니다(맵을 처음부터 다시 할 때).
func recall() -> void:
	fallen = false
	kindle(0.0)
	for rank in _ranks:
		for suit in rank.suits:
			if suit.home != Vector2.INF:
				suit.at = suit.home
				suit.home = Vector2.INF
			suit.way = suit.born
			suit.want = suit.born
			suit.act = -1
			suit.goal = -1
	cast(false)
	restore()


# --- 해돋이 ---

## 햇빛이 닿는 것부터 동쪽으로 돌아서서, 무기를 내려놓고 불을 쬐듯 두 손을 내밉니다. 푸른빛은 그때 꺼집니다. when(자리)는 햇빛이 거기에 닿기까지의 초입니다.
func greet(when: Callable) -> void:
	_want = 0.0
	for rank in _ranks:
		for suit in rank.suits:
			var delay: float = when.call(suit.at) + fmod(suit.beat, 0.30)
			suit.want = EAST
			suit.wait = delay
			suit.goal = REACH
			suit.rest = fmod(suit.beat * 5.0, 0.35) + (delay if suit.way == EAST else 0.2)
			suit.glow = 0.0
			suit.lag = delay + 0.4
			suit.sun = when.call(suit.at)
	cast(true)


## 햇빛이 닿은 것마다 긴 그림자를 드리웁니다(false 면 모두 거둠).
func cast(on: bool) -> void:
	_long = on
	_shades.visible = on
	for rank in _ranks:
		for suit in rank.suits:
			suit.shade = 0.0
			if not on:
				suit.sun = INF
		rank.wake()


## 긴 그림자는 지금 그린 장의 모양을 땅에 비스듬히 눕힌 것입니다. 무너지면 저절로 짧아집니다.
func _draw_shades() -> void:
	for rank in _ranks:
		if not rank.visible:
			continue
		for suit in rank.suits:
			if suit.shade <= 0.0 or suit.gone or suit.home != Vector2.INF:
				continue
			var cell := suit.cell()
			_shades.draw_set_transform_matrix(Transform2D(LONG.x, LONG.y, suit.at))
			_shades.draw_texture_rect_region(_sheet, Rect2(-Vector2(cell[4], cell[5]), Vector2(cell[2], cell[3])), Rect2(cell[0], cell[1], cell[2], cell[3]), Color(DUSKY.r, DUSKY.g, DUSKY.b, 0.34 * suit.shade))


## at 에서 가장 가까운 한 벌이 손을 내리고, 편히 섰다가 무너집니다. 그 자리를 돌려줍니다.
func drop(at: Vector2) -> Vector2:
	var best: Suit
	var home: Rank
	for rank in _ranks:
		for suit in rank.suits:
			if not suit.gone and suit.goal < LAIN and (best == null or suit.at.distance_squared_to(at) < best.at.distance_squared_to(at)):
				best = suit
				home = rank
	best.goal = LAIN
	best.rest = 0.0
	home.wake()
	return best.at


## 남은 것이 모두 무너집니다. when(자리)는 손을 내리기까지의 초입니다.
func fall(when: Callable) -> void:
	for rank in _ranks:
		for suit in rank.suits:
			if suit.goal < LAIN:
				suit.goal = LAIN
				suit.rest = maxf(0.0, when.call(suit.at) + fmod(suit.beat * 7.0, 0.30))
		rank.wake()


## 모두 이미 무너져 있습니다.
func lie() -> void:
	fallen = true
	kindle(0.0)
	for rank in _ranks:
		for suit in rank.suits:
			suit.act = LAIN
			suit.goal = LAIN
			suit.way = EAST
			suit.want = EAST
		rank.wake()


## 꺼낸 갑옷을 모두 제자리에 돌려놓습니다(싸움을 다시 시작할 때).
func restore() -> void:
	for rank in _ranks:
		for suit in rank.suits:
			suit.gone = false
		rank.wake()


## at 에서 가장 가까운 갑옷이 두드려져 잘게 떱니다.
func rap(at: Vector2) -> void:
	var best: Suit
	var home: Rank
	for rank in _ranks:
		for suit in rank.suits:
			if not suit.gone and suit.home == Vector2.INF and (best == null or suit.at.distance_squared_to(at) < best.at.distance_squared_to(at)):
				best = suit
				home = rank
	if best:
		best.jolt = RING
		home.wake()


## 벡터가 가리키는 쪽(WAYS 의 차례).
static func way_to(off: Vector2) -> int:
	return posmod(int(roundf((PI * 0.5 - Rules.ground(off).angle()) / (TAU / 8.0))), 8)


## 몇 벌이 서 있는지.
func count() -> int:
	return _ranks.reduce(func(sum: int, rank: Rank) -> int: return sum + rank.suits.filter(func(suit: Suit) -> bool: return not suit.gone).size(), 0)


func step(dt: float) -> void:
	lit = move_toward(lit, _want, dt * 0.4)
	var seen := world.shown().grow(220.0)
	var people: Array[Node2D] = [world.hero]
	people.append_array(world.party.mates)
	for rank in _ranks:
		var near := rank.position.y > seen.position.y and rank.position.y < seen.end.y + 60.0 and rank.wide.y > seen.position.x and rank.wide.x < seen.end.x
		if rank.busy or (near and (rank.faint or rank.veils(people))):
			_stir(rank, near, people, dt)
		rank.visible = near
		rank.glow.visible = rank.bright
	if _long:
		_shades.queue_redraw()


## 줄 하나의 갑옷을 모두 한 걸음 움직입니다: 돌아서기, 떨기, 무너지기, 긴 그림자, 푸른빛, 그리고 사람을 가리는 것은 옅어지기.
func _stir(rank: Rank, near: bool, people: Array[Node2D], dt: float) -> void:
	var drawn := false
	var shone := false
	rank.busy = false
	rank.faint = false
	rank.bright = false
	for suit in rank.suits:
		if suit.way != suit.want:
			suit.wait -= dt
			if suit.wait <= 0.0:
				suit.wait = STEP
				suit.way = posmod(suit.way + (1 if posmod(suit.want - suit.way, 8) <= 4 else -1), 8)
				drawn = true
		elif suit.act < suit.goal:
			suit.rest -= dt
			if suit.rest <= 0.0:
				suit.act += 1
				suit.rest = BEATS[mini(suit.act + 1, LAIN)]
				drawn = true
				if suit.act == SINK + 2 and near:
					sank.emit(suit.at)
		if suit.sun < INF and suit.shade < 1.0:
			suit.sun -= dt
			if suit.sun <= 0.0:
				suit.shade = minf(1.0, suit.shade + dt * 2.0)
		if suit.jolt > 0.0:
			suit.jolt = maxf(0.0, suit.jolt - dt)
			drawn = true
		if suit.eyes != suit.glow:
			suit.lag -= dt
			if suit.lag <= 0.0:
				suit.eyes = move_toward(suit.eyes, suit.glow, dt * 1.6)
				shone = true
		if near:
			var clear := CLEAR if _hides(suit, people) else 1.0
			if suit.clear != clear:
				suit.clear = move_toward(suit.clear, clear, dt * 4.0)
				drawn = true
		rank.bright = rank.bright or suit.eyes > 0.01
		rank.faint = rank.faint or suit.clear != 1.0
		rank.busy = rank.busy or suit.way != suit.want or suit.act < suit.goal or suit.jolt > 0.0 or suit.eyes != suit.glow or (suit.sun < INF and suit.shade < 1.0)
	if drawn and near:
		rank.queue_redraw()
	if (drawn or shone) and near:
		rank.glow.queue_redraw()


## 그 갑옷이 뒤에 선 사람을 가리는지. 무너진 것은 낮아서 가리지 않습니다.
func _hides(suit: Suit, people: Array[Node2D]) -> bool:
	if suit.act >= SINK:
		return false
	for one in people:
		var off := suit.at - one.position
		if off.y > 0.0 and off.y < BEHIND.y and absf(off.x) < BEHIND.x:
			return suit.home == Vector2.INF
	return false
