class_name SnowTree
extends Node2D
## 눈싸움의 눈을 잔뜩 인 나무 하나. 밑에 선 사람이 눈뭉치에 맞거나, 사람이 밑에 있을 때 줄기나 가지에 눈뭉치가 맞거나, 구르던 사람이 줄기에 부딪히면 잠깐 떨다가 밑에 있는 사람 모두에게 눈을 쏟습니다. 누구 편이든 맞고, 한 판에 한 번입니다.
## 밑에 아무도 없으면 맞아도 가루만 날립니다. 빗나간 눈뭉치가 아무도 없는 나무를 다 털어 버리면 정작 쓸 나무가 남지 않습니다.
## 나무는 맵의 물건(prop.gd) 그대로이고, 여기서는 떨림과 쏟아지는 눈, 쏟은 뒤의 그림(<이름>_bare)만 맡습니다. 쏟아질 자리는 땅의 그늘로 보입니다(snowfight.gd 의 _paint_floor).
## 판이 열릴 때마다 다시 눈을 이고, 끝나면 쏟은 채로 남습니다.

const ART := "res://assets/props/%s.png"
const CLUMP := preload("res://assets/props/snowball_big.png")
## 그림마다 [눈이 쏟아지는 반지름(바닥에서 잰 것), 줄기의 반지름, 눈을 인 가지의 높이(아래, 위), 땅에 남는 눈의 그림과 그 밑변의 가운데]
const KINDS := {
	"snow_pine_a": [152.0, 34.0, 120.0, 330.0, "snow_bank_a_2", Vector2(135, 104)],
	"snow_pine_b": [124.0, 28.0, 90.0, 250.0, "snow_bank_b_2", Vector2(85, 90)],
	"snow_pine_c": [98.0, 16.0, 60.0, 150.0, "snow_bank_b_2", Vector2(85, 90)],
}
const SHAKE := 0.32       # 떠는 시간. 이때 벗어나야 합니다
const DROP := 0.24        # 쏟아진 눈이 땅에 닿기까지
const CLUMPS := 22

var field: Snowfight
var prop: Prop
var state := "full"       # full 눈을 이고 있음, shake 떠는 중, drop 쏟아지는 중, bare 쏟은 뒤
var t := 0.0
var _shiver := 0.0        # 가루만 날리며 흔들리는 남은 시간
## 떠는 것을 보고 비킬지를 이미 정한 사람들(snow_mind.gd).
var judged := {}
var _whole: Texture2D
var _bare: Texture2D
var _heap := Sprite2D.new()
var _clumps: Array[Dictionary] = []


func setup(field_: Snowfight, prop_: Prop) -> void:
	field = field_
	prop = prop_
	_whole = load(ART % prop.kind)
	_bare = load(ART % (prop.kind + "_bare"))
	position = prop.position + Vector2(0, reach() * Rules.SQUASH + 2.0)      # 쏟아지는 눈이 밑에 선 사람을 덮습니다
	field.world.people_layer().add_child(self)
	_heap.texture = load(ART % KINDS[prop.kind][4])
	_heap.centered = false
	_heap.offset = -KINDS[prop.kind][5]
	_heap.position = prop.position + Vector2(0, 30)
	_heap.visible = false
	field.world.floor_layer().add_child(_heap)


## 눈이 쏟아지는 반지름(바닥에서 잰 것).
func reach() -> float:
	return KINDS[prop.kind][0]


func trunk() -> float:
	return KINDS[prop.kind][1]


## at 이 눈이 쏟아질 자리 안인지.
func under(at: Vector2, part := 1.0) -> bool:
	return Rules.span(at - prop.position) < reach() * part


func full() -> bool:
	return state == "full"


## 높이 high 로 at 을 지나는 눈뭉치가 눈을 인 가지에 걸리는지.
func catches(at: Vector2, high: float) -> bool:
	return full() and high > float(KINDS[prop.kind][2]) and high < float(KINDS[prop.kind][3]) and under(at, 0.7)


## 곧 눈이 쏟아질지. 0(아직)에서 1(지금)까지입니다.
func near() -> float:
	return clampf(((t if state == "shake" else SHAKE + t) / (SHAKE + DROP)), 0.0, 1.0) if state in ["shake", "drop"] else 0.0


## 눈뭉치나 사람이 부딪혔습니다.
func rattle() -> void:
	if not full():
		return
	if not field.kids.any(func(kid: SnowKid) -> bool: return under(kid.who.position)):
		if _shiver <= 0.0:
			_shiver = 0.25
			field.world.splash(_branch(), Vector2.DOWN, 7, 0.35, SnowArt.BURST)
			Sound.play("branch_shake", -15.0, 0.1)
		return
	shed()


## 밑에 누가 있든 없든 떨기 시작합니다. 판이 아닌 장면에서도 씁니다: setup(world.snowfight, 나무) 한 뒤 shed() 를 부르고, 장면이 흐르는 동안 step(dt) 를 돌리면 떨다가 쏟고 state 가 "bare" 가 됩니다. 되돌리는 것은 load_up(), 이미 쏟은 나무로 놓는 것은 spend() 입니다.
func shed() -> void:
	_enter("shake")
	judged.clear()
	Sound.play("branch_shake", -6.0, 0.06)


## 눈을 다시 입니다(판이 열릴 때).
func load_up() -> void:
	_enter("full")
	_clumps.clear()
	prop.wear_picture(_whole)
	prop.nudge(Vector2.ZERO)
	prop.swell(0.0)
	_heap.visible = false
	queue_redraw()


## 떨거나 쏟지 않고 이미 쏟은 모습으로 놓습니다(이어 할 때).
func spend() -> void:
	load_up()
	_enter("bare")
	t = 9.0
	prop.wear_picture(_bare)
	_heap.visible = true


func step(dt: float) -> void:
	t += dt
	match state:
		"full":
			if _shiver > 0.0:
				_shiver = maxf(0.0, _shiver - dt)
				prop.nudge(Vector2(roundf(sin(_shiver * 80.0) * 9.0 * _shiver), 0.0))
		"shake":
			prop.nudge(Vector2(roundf(sin(t * 74.0) * lerpf(2.0, 5.0, t / SHAKE)), 0.0))
			if randf() < dt * 46.0:
				field.world.splash(_branch(), Vector2.DOWN, 2, 0.3, SnowArt.BURST)
			if t >= SHAKE:
				_enter("drop")
				_let_go()
		"drop":
			if t >= DROP:
				_enter("bare")
				_clumps.clear()
				_land()
			queue_redraw()
		"bare":
			var on := exp(-t * 4.2)      # 가벼워진 가지가 튀어 올랐다가 멎습니다
			prop.swell(0.055 * on * sin(t * 21.0) if on > 0.02 else 0.0)


func _enter(next: String) -> void:
	state = next
	t = 0.0


## 눈을 인 가지의 아무 자리. 위로 갈수록 좁습니다.
func _branch() -> Vector2:
	var high := randf_range(KINDS[prop.kind][2], KINDS[prop.kind][3])
	var wide := reach() * 0.9 * (1.0 - 0.62 * inverse_lerp(KINDS[prop.kind][2], KINDS[prop.kind][3], high))
	return prop.position + Vector2(randf_range(-wide, wide), -high)


func _let_go() -> void:
	prop.nudge(Vector2.ZERO)
	prop.wear_picture(_bare)
	for i in CLUMPS:
		var from := _branch()
		var out := Rules.screen(Vector2.from_angle(randf() * TAU) * reach() * 0.86 * sqrt(randf()))
		_clumps.append({"from": from, "to": prop.position + Vector2(lerpf(out.x, from.x - prop.position.x, 0.55), out.y), "late": randf_range(0.0, 0.35), "size": randf_range(0.45, 1.0), "turn": randi() % 8})
	for i in 5:
		field.world.splash(_branch(), Vector2.DOWN, 8, 0.45, SnowArt.BURST)
	Sound.play("snow_slide", -2.0, 0.05)


func _land() -> void:
	for i in 9:
		var out := Rules.screen(Vector2.from_angle(TAU * i / 9.0 + randf()) * reach() * randf_range(0.25, 0.85))
		field.burst(prop.position + out, 10.0, out.normalized(), 9, 0.75)
	for x: float in [-0.5, 0.0, 0.5]:
		field.world.puff(prop.position + Vector2(x * reach(), -14.0 + absf(x) * 20.0), 1.1, SnowArt.LOW)
	_heap.visible = true
	field.avalanche(self)
	queue_redraw()


func _draw() -> void:
	for clump in _clumps:
		var x := clampf((t / DROP - clump.late) / (1.0 - clump.late), 0.0, 1.0)
		var at: Vector2 = (clump.from as Vector2).lerp(clump.to, x * x) - position
		var wide: float = roundf(80.0 * clump.size / 4.0) * 4.0
		draw_texture_rect_region(CLUMP, Rect2(((at - Vector2.ONE * wide * 0.5) / 2.0).round() * 2.0, Vector2.ONE * wide), Rect2((clump.turn + int(t * 22.0)) % 8 * 80, 0, 80, 80), Color(0.95, 0.97, 1.0))
