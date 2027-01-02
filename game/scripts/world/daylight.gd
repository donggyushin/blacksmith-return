class_name Daylight
extends Node
## 하루의 때: 늦은 오후의 금빛, 저녁, 밤, 아침 안개. 맵 json 의 "hour" 가 처음의 때이고, 이야기가 turn("때", 초) 로 넘깁니다. json 에 hour 가 없으면 아무 일도 하지 않습니다.
## 하늘빛, 물빛, 떠다니는 것(breeze.gd 의 night 와 dawn)을 한 번에 바꿉니다. 창의 불은 집마다 켜는 차례가 이야기라서 여기서 켜지 않고 homes.gd 로 켭니다. 다만 lamps 가 1 인 때에는 길의 등불이 켜집니다.
##
## 걷는 자리를 따라 하루가 흐르는 맵은 hour 대신 "hours": [["때", 초, [[x, y, 너비, 높이], ...]], ...] 를 적습니다. 적은 차례가 하루의 차례이고, 첫 줄이 처음의 때입니다.
## 주인공이 그 자리에 들어서면 그 초에 걸쳐 넘어가고, 되돌아 나와도 거꾸로 흐르지 않습니다. 맵을 열 때는 선 자리의 때로 바로 시작하고, 이어 할 때는 끄기 전에 닿았던 때(reached)로 시작합니다. 이어 하는 자리는 마지막 쉼터라, 선 자리만 보면 하늘이 앞의 때로 되돌아가기 때문입니다. 이야기가 turn 을 부르면 그때부터는 걷는 자리를 보지 않습니다.

## 때 → [하늘빛, 밤의 정도, 아침 안개, 길의 등불]
const HOURS := {
	"noon": [Color("ffffff"), 0.0, 0.0, 0.0],
	"gold": [Color("ffe7c0"), 0.0, 0.0, 0.0],
	"sunset": [Color("ffb98a"), 0.12, 0.0, 0.6],
	"shade": [Color("d6cade"), 0.0, 0.0, 0.0],      # 해가 들지 않는 깊은 숲. 온통 붉은 숲에서 붉은 예고가 눈에 띄게 서늘합니다
	"ember": [Color("ffd0ab"), 0.08, 0.0, 0.4],      # 붉은 숲의 해 질 녘. sunset 은 붉은 땅을 온통 주황으로 물들입니다
	"pale": [Color("eef3ff"), 0.0, 0.0, 0.0],      # 서리 싸움터의 낮. 볕은 있어도 데우지 않습니다
	"slant": [Color("ffe9cf"), 0.0, 0.0, 0.0],      # 서리 싸움터의 늦은 오후. 하얀 들판에 볕이 길게 눕습니다
	# 첫눈 언덕. 땅이 온통 하얘서 빛깔이 그대로 드러납니다: 눈 내리는 흰 아침, 햇살이 든 눈밭, 침엽수 숲의 푸른 그늘, 벼랑 위의 늦은 오후
	"white": [Color("bfcae6"), 0.0, 0.0, 0.0],
	"clear": [Color("fffdf6"), 0.0, 0.0, 0.0],
	"pines": [Color("c8d4f2"), 0.0, 0.0, 0.0],
	"veil": [Color("c4cbe4"), 0.0, 0.0, 0.0],      # 갈림길의 빈터: 구름이 다시 덮인 늦은 오후. 마지막 판이 끝나고 해가 들 때(last_throw.gd 의 _cast) 확 밝아지게 눌러 둡니다
	"honey": [Color("ffeed8"), 0.0, 0.0, 0.0],
	"blush": [Color("ffcfc6"), 0.12, 0.0, 0.6],      # 눈밭의 노을. sunset 은 하얀 땅을 모래처럼 누렇게 물들입니다. 볕은 분홍, 그늘은 연보라가 됩니다
	"starry": [Color(0.35, 0.43, 0.66), 1.0, 0.0, 1.0],      # 눈밭의 밤. night 는 하얀 땅을 새파랗게 물들입니다
	"flare": [Color(0.27, 0.29, 0.44), 1.0, 0.0, 1.0],       # 그 밤에 눈앞에서 큰 불길이 솟은 동안. 눈이 부셔 둘레가 더 캄캄해지고, 불빛을 받은 눈이 하얗게 날아가지 않고 주황빛으로 물듭니다
	"dusk": [Color("a48bc4"), 0.55, 0.0, 1.0],
	"night": [Color(0.36, 0.43, 0.80), 1.0, 0.0, 1.0],
	"deep": [Color(0.29, 0.37, 0.76), 1.0, 0.0, 1.0],
	"frost": [Color(0.38, 0.49, 0.76), 1.0, 0.0, 1.0],      # 서리 싸움터의 밤. 하얀 땅에서는 night 가 보랏빛으로 보여, 달빛처럼 더 차갑습니다
	# 서리 싸움터의 해돋이(sunrise.gd): 여명 → 해가 산등성이로 솟은 순간(땅은 아직 여명의 빛이고, 햇빛의 선이 쓸고 지나가며 밝힙니다) → 다 쓸고 간 뒤. hush 는 그 아침의 예배당 안입니다. 그늘이라야 바닥에 누운 색유리의 빛이 제 빛깔로 보입니다
	"first": [Color(0.44, 0.50, 0.78), 0.55, 0.0, 0.5],
	"flood": [Color(0.44, 0.50, 0.78), 0.0, 0.0, 0.0],
	"rise": [Color(1.0, 0.93, 0.87), 0.0, 0.0, 0.0],
	"hush": [Color(0.60, 0.62, 0.80), 0.0, 0.0, 0.0],
	# 눈보라의 고개의 아침: 해가 뜨기 전의 푸른 새벽 → 동쪽이 진줏빛으로 밝아 옴 → 얼어붙은 호수 너머로 해가 고개를 내민 순간(brink. 땅은 아직 앞의 빛이고, 햇빛의 선이 쓸고 지나가며 밝힙니다. first_light.gd) → 다 쓸고 간 뒤
	"blue": [Color(0.50, 0.61, 0.90), 0.35, 0.0, 0.0],
	"pearl": [Color(0.74, 0.79, 0.99), 0.05, 0.0, 0.0],
	"brink": [Color(0.74, 0.79, 0.99), 0.0, 0.0, 0.0],
	"sunup": [Color(1.02, 0.965, 0.945), 0.0, 0.0, 0.0],
	"dawn": [Color(1.0, 0.93, 0.80), 0.0, 1.0, 0.0],
	"morning": [Color(1.0, 0.96, 0.87), 0.0, 0.12, 0.0],      # 해가 들어 안개가 거의 걷힌 뒤
}
## 그때에 우리 편 사람들만 더 밝게 보이는 만큼. 눈밭의 밤에는 땅이 사람보다 밝아서, 그대로 두면 싸우는 넷이 푸른 갑옷들 사이에 까맣게 묻힙니다. 화로의 불빛이 닿는 데서는 거둡니다(_unlit).
const LIFT := {"frost": Color(1.62, 1.42, 1.22), "starry": Color(1.62, 1.46, 1.26), "blue": Color(1.30, 1.22, 1.10)}

var world: Fight
var hour := ""
var _from: Array = []
var _to: Array = []
var _gone := 1.0
var _sec := 0.0
var _told := false      # 이야기가 때를 정했는지
var _open := false      # 맵이 열린 뒤에 걷는 자리의 때를 칠했는지
var _lift := Color.WHITE      # 지금 사람들을 밝히는 만큼(LIFT)
## 걸어서 닿은 때의 차례(맵 json 의 hours). 되돌아가지 않습니다. 저장에도 적혀서, 앞의 쉼터에서 이어 해도 그때의 하늘빛으로 시작합니다(core/save.gd).
var reached := 0


## 걷는 자리를 따라 흐르던 하루를 처음부터 다시 봅니다(맵을 처음부터 다시 할 때).
func reset() -> void:
	_told = false
	_open = false
	reached = 0


## 그 때로 sec 초에 걸쳐 넘어갑니다.
func turn(to: String, sec := 0.0) -> void:
	_told = true
	_begin(to, sec)


## 걷는 자리를 따라 흐르는 하루(hours)를 이야기가 to 까지 넘깁니다. turn 과 달리 그 뒤로도 걷는 자리를 따라 흐르고, 저장에도 닿은 때로 적힙니다. 자리를 비워 둔 줄은 이것으로만 닿습니다.
func advance(to: String, sec := 0.0) -> void:
	var hours: Array = world._data.hours
	var at := hours.find_custom(func(row: Array) -> bool: return row[0] == to)
	if at > reached:
		reached = at
		_begin(to, sec)


func _begin(to: String, sec: float) -> void:
	_from = _now()
	_to = HOURS[to]
	hour = to
	_sec = sec
	_gone = 0.0
	if sec <= 0.0:
		_raise(1.0)
		step(0.0)


## 아직 넘어가는 중인지.
func turning() -> bool:
	return hour != "" and _gone < 1.0


## 지금의 때로 얼마나 넘어왔는지 0~1(horizon.gd).
func part() -> float:
	return _gone


## 주인공이 선 자리의 때. 이미 지난 때로는 돌아가지 않습니다.
func _walk() -> void:
	var hours: Array = world._data.get("hours", [])
	if hours.is_empty():
		return
	var to := reached
	for i in range(reached + 1, hours.size()):
		if hours[i][2].any(func(area: Array) -> bool: return Rect2(area[0], area[1], area[2], area[3]).has_point(world.hero.position)):
			to = i
	var first := not _open
	if first or to > reached:
		_open = true
		reached = to
		_begin(hours[to][0], 0.0 if first else hours[to][1])


func step(dt: float) -> void:
	if not _told:
		_walk()
	_raise(1.0 - exp(-1.4 * dt))
	if hour == "" or _gone >= 1.0:
		return
	_gone = minf(_gone + dt / _sec, 1.0) if _sec > 0.0 else 1.0
	_paint(_now())


## 우리 편 사람들의 밝기를 그때의 것으로 much(0~1)만큼 옮깁니다.
func _raise(much: float) -> void:
	var want: Color = LIFT.get(hour, Color.WHITE)
	if _lift == want and want == Color.WHITE:
		return
	_lift = want if much >= 1.0 or _lift.is_equal_approx(want) else _lift.lerp(want, much)
	var ours: Array = [world.hero]
	ours.append_array(world.party.mates)
	ours.append_array(world.town.folk.values())
	for one: Node2D in ours:
		one.figure.lift = Color.WHITE.lerp(_lift, _unlit(one.position))


## 화로의 불빛이 at 에 닿지 않는 만큼(0~1). 불이 붙지 않았거나 화로가 없으면 1 입니다.
func _unlit(at: Vector2) -> float:
	if world.hearth == null or not world.hearth.lit:
		return 1.0
	var reach := world.hearth.reach()
	return smoothstep(reach * 0.75, reach * 1.35 + 1.0, Rules.span(at - world.hearth.at))


func _now() -> Array:
	if hour == "":
		return [world.sky.color, 0.0, 0.0, 0.0]
	return range(4).map(func(i: int) -> Variant: return lerp(_from[i], _to[i], _gone))


func _paint(now: Array) -> void:
	world.sky.color = now[0]
	world.dusk = now[0]      # 연출이 끝나면 하늘빛을 이것으로 되돌립니다(ending.gd)
	if world.breeze:
		world.breeze.night = now[1]
		world.breeze.dawn = now[2]
	var bright := world.sky.color.get_luminance()
	world.wet(smoothstep(0.80, 0.955, bright) if _open else 1.0 if bright > 0.97 else 0.0)
	if world.homes:
		for id: String in world.homes.names():
			if id.begins_with("lamp"):
				world.homes.light(id, now[3])
