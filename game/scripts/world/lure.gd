class_name Lure
extends RefCounted
## 동행이 보초들에게 말을 걸어 등을 돌려 놓는 놀이. 맵 json 의 싸움의 lure 를 읽습니다(돌아온 공터는 tools/art/den.py 의 LURE).
## 동행이 앞장서는 길(lead)의 첫 자리에서 beckon 을 말하고 떠나, 길의 끝에 서면 보초마다 두리번거리는 차례가 watch 로 바뀝니다.
## 그때부터 chat 의 말([때, 누가(guest 또는 보초의 차례), 말, 보이는 초])이 흐르고, again([되돌아갈 때, 끝나는 때])로 되풀이합니다.
## 주인공이 goal([x, y, 반지름])에 들어서면 닿은 것입니다.

const DONE := 4.5      # 닿은 뒤 다시 할 때까지. 대검을 집는 장면이 생기면 그 장면이 대신합니다

var world: Fight
var _rules := {}
var _told := false         # 처음 한 번만 말합니다. 잡혀서 다시 할 때는 되풀이하지 않습니다
## 보초들이 동행을 보고 있는지.
var on := false
var reached := false
var _clock := 0.0
var _done := 0.0


func reset(world_: Fight, rules: Dictionary) -> void:
	world = world_
	_rules = rules
	on = false
	reached = false
	_clock = 0.0
	_done = 0.0


func step(dt: float) -> void:
	if _rules.is_empty() or world.cinema.busy:
		return
	if reached:
		_done += dt
		if _done > DONE:
			world._retry()
		return
	if world.over or not world.hero.alive():
		return
	var guest := world.guest
	if not _told and guest._next > 0:
		_told = true
		world.speech.say(guest, _rules.beckon, 0.0, 2.6)
	if not on and guest.arrived() and not guest.dashing():
		on = true
		for foe in world.foes:
			foe.turn_to(_rules.watch[foe.number])
	if on and not guest.dashing():
		_talk(dt)
	var off := world.hero.position - Vector2(_rules.goal[0], _rules.goal[1])
	if off.length() < _rules.goal[2]:
		_reach()


func _talk(dt: float) -> void:
	var before := _clock
	_clock += dt
	for row: Array in _rules.chat:
		if before <= row[0] and row[0] < _clock:
			world.speech.say(world.guest if row[1] is String else world.foes[int(row[1])], row[2], 0.0, row[3])
	if _clock >= _rules.again[1]:
		_clock = _rules.again[0]


## 대검에 닿았습니다. 집는 장면을 만들기 전까지의 임시 끝입니다.
func _reach() -> void:
	reached = true
	world.over = true
	world.speech.clear()
	for foe in world.foes:
		foe.fool(INF)
	world.hud.title("들키지 않고 대검에 닿았습니다\n(집는 장면은 다음에 이어집니다)", 0.55)
