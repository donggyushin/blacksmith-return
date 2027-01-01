class_name Remarks
extends Node
## 걷다가 저절로 나누는 짧은 말(맵 json 의 remarks). 걸음을 멈추지 않고 말풍선으로 나오며, 하나씩 한 번만 합니다.
## 맵 json: "remarks": [{"at": [x, y], "near": 거리, "say": [["guest", "말"], ["hero", "말"], ...]}, ...]
##   누가: hero, guest(따라다니는 동행), 또는 함께 걷는 사람의 이름(party.gd 의 reed, elf, priest). 말풍선은 그 사람의 머리 위에 뜹니다.
##   셋째 칸을 적으면 그 말을 꺼내는 순간에 벌어지는 일의 이름입니다. told(이름) 을 알리고, 그 뒤로는 past(이름) 이 참입니다(뚝 그치는 새소리).
##   after 를 적으면 그 차례의 싸움을 이긴 뒤에만 합니다(0 이 첫 싸움. 넓은 길에서는 무리의 번호). at 이 없고 after 만 있으면 이기자마자 합니다.
##   when 을 적으면 이야기가 그 일을 알려 준 뒤에만(due) 합니다: potatoes(토비가 셋째 감자를 주움. sack.gd).
## 싸우는 동안과 장면이 나오는 동안, 새 맵이 아직 어두운 동안에는 말하지 않습니다. 나누던 말이 싸움에 끊기면, 싸움이 끝난 뒤에 처음부터 한 번 더 합니다(그새 멀리 갔으면 버림).
##   cue 를 적으면 걷다가 나누는 말이 아니라, 그 일이 처음 벌어진 순간에 외치는 말입니다. 싸우는 중에도 바로 나옵니다:
##   split(칼에 벤 슬라임이 둘로 갈라짐), pack0·pack1·…(넓은 길에서 그 번호의 무리가 처음 덤빔). 부르는 쪽은 cue(이름)입니다.

const PAUSE := 0.2          # 말과 말 사이
const AWAY := 900.0         # 끊긴 말의 자리에서 이보다 멀어졌으면 다시 하지 않습니다

signal told(what: String)

var world: Fight
var said := {}
var _list: Array = []
var _queue: Array = []
var _wait := 0.0
var _now := -1              # 지금 나누는 말의 차례
var _cut := -1              # 싸움에 끊겨, 끝난 뒤에 다시 할 말의 차례
var _due := {}              # 이야기가 알려 준 일들(when)


func setup(list: Array) -> void:
	_list = list


## 맵을 처음부터 다시 할 때.
func reset() -> void:
	said.clear()
	_queue.clear()
	_wait = 0.0
	_now = -1
	_cut = -1
	_due.clear()


## 길의 도중부터 해 볼 때(--from). 지나온 길의 말은 모두 한 것으로 칩니다.
func skip() -> void:
	for i in _list.size():
		said[i] = true
	_queue.clear()
	world.speech.clear()


func step(dt: float) -> void:
	if _list.is_empty():
		return
	if world.fighting:
		if not _queue.is_empty() and _now != _cut:      # 한 말은 한 번만 되풀이합니다
			_cut = _now
			_queue.clear()
			said.erase(_cut)
		_queue.clear()
		_wait = 0.8
		return
	if world.over or world.cinema.busy or world.passage.busy or world.dialog.open or not world.hero.alive():
		return
	if world.passage.dark():      # 맵이 어둠에서 열리면, 다 밝아진 뒤에 첫말을 꺼냅니다
		_wait = 0.4
		return
	_wait -= dt
	if _wait > 0.0:
		return
	if _queue.is_empty():
		_next()
	if not _queue.is_empty():
		var line: Array = _queue.pop_front()
		var stay := Speech.reading(line[1])
		world.speech.say(_who(line[0]), line[1], 0.0, stay)
		_wait = stay + PAUSE
		if line.size() > 2:
			told.emit(line[2])


## 지금 말을 나누고 있는지. 마지막 말의 말풍선이 떠 있는 동안도 칩니다.
func talking() -> bool:
	return not _queue.is_empty() or _wait > 0.0


func _who(id: String) -> Node2D:
	return world.hero if id == "hero" else world.guest if id == "guest" else world.party.mate_of(id)


## 끝까지 나눈 말의 차례. 저장(core/save.gd)이 적습니다. 나누다 만 말은 빠지므로, 이어하면 처음부터 다시 합니다.
func heard() -> Array:
	return said.keys().filter(func(i: int) -> bool: return i != _now or _queue.is_empty())


## 그 이름의 일이 딸린 말을 이미 꺼냈는지. 이어 한 뒤에도 맞습니다.
func past(what: String) -> bool:
	var marks := func(line: Array) -> bool: return line.size() > 2 and line[2] == what
	return said.keys().any(func(i: int) -> bool: return _list[i].say.any(marks) and not (i == _now and _queue.any(marks)))


## name_ 의 일이 막 벌어졌습니다. 그에 맞는 말이 있고 아직 하지 않았으면 그 자리에서 외칩니다.
func cue(name_: String) -> void:
	for i in _list.size():
		if _list[i].get("cue", "") != name_ or said.has(i) or world.over or not world.hero.alive():
			continue
		said[i] = true
		var line: Array = _list[i].say[0]
		world.speech.say(_who(line[0]), line[1], 0.35, Speech.reading(line[1]) + 0.4)
		return


## name_ 의 일이 벌어졌습니다. 그것을 기다리던 말(when)을 이제 할 수 있습니다. 외치는 말(cue)과 달리, 장면과 싸움이 끝나고 걷는 동안에 나옵니다.
func due(name_: String) -> void:
	_due[name_] = true


## 나누던 말에서 아직 하지 않은 줄들을 장면에 넘겨줍니다. 장면의 앞에서 마저 하므로 여기서는 다시 하지 않습니다.
func hand_over() -> Array:
	var rest := _queue.duplicate()
	_queue.clear()
	return rest


func _next() -> void:
	if _cut >= 0 and not said.has(_cut):
		said[_cut] = true
		var talk: Dictionary = _list[_cut]
		if not talk.has("at") or Rules.span(world.hero.position - Fight._point(talk.at)) < AWAY:
			_now = _cut
			_queue = talk.say.duplicate()
			return
	for i in _list.size():
		var talk: Dictionary = _list[i]
		if talk.has("cue") or said.has(i) or not world.won(talk.get("after", -1)) or (talk.has("when") and not _due.has(talk.when)):
			continue
		if talk.has("at") and Rules.span(world.hero.position - Fight._point(talk.at)) > talk.near:
			continue
		said[i] = true
		_now = i
		_queue = talk.say.duplicate()
		return
