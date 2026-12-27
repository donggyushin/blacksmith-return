class_name Remarks
extends Node
## 걷다가 저절로 나누는 짧은 말(맵 json 의 remarks). 걸음을 멈추지 않고 말풍선으로 나오며, 하나씩 한 번만 합니다.
## 맵 json: "remarks": [{"at": [x, y], "near": 거리, "say": [["guest", "말"], ["hero", "말"], ...]}, ...]
##   after 를 적으면 그 차례의 싸움을 이긴 뒤에만 합니다(0 이 첫 싸움. 넓은 길에서는 무리의 번호). at 이 없고 after 만 있으면 이기자마자 합니다.
## 싸우는 동안과 장면이 나오는 동안에는 말하지 않습니다. 나누던 말이 싸움에 끊기면 남은 말은 버립니다.
##   cue 를 적으면 걷다가 나누는 말이 아니라, 그 일이 처음 벌어진 순간에 외치는 말입니다. 싸우는 중에도 바로 나옵니다:
##   split(칼에 벤 슬라임이 둘로 갈라짐), burst(대검이나 불에 슬라임이 터짐), snatch(고블린이 물건을 낚아챔). 부르는 쪽은 cue(이름)입니다.

const PAUSE := 0.2          # 말과 말 사이

var world: Fight
var said := {}
var _list: Array = []
var _queue: Array = []
var _wait := 0.0


func setup(list: Array) -> void:
	_list = list


func step(dt: float) -> void:
	if _list.is_empty():
		return
	if world.fighting:
		_queue.clear()
		_wait = 0.8
		return
	if world.over or world.cinema.busy or world.passage.busy or world.dialog.open or not world.hero.alive():
		return
	_wait -= dt
	if _wait > 0.0:
		return
	if _queue.is_empty():
		_next()
	if not _queue.is_empty():
		var line: Array = _queue.pop_front()
		var stay := Speech.reading(line[1])
		world.speech.say(world.hero if line[0] == "hero" else world.guest, line[1], 0.0, stay)
		_wait = stay + PAUSE


## name_ 의 일이 막 벌어졌습니다. 그에 맞는 말이 있고 아직 하지 않았으면 그 자리에서 외칩니다.
func cue(name_: String) -> void:
	for i in _list.size():
		if _list[i].get("cue", "") != name_ or said.has(i) or world.over or not world.hero.alive():
			continue
		said[i] = true
		var line: Array = _list[i].say[0]
		world.speech.say(world.hero if line[0] == "hero" else world.guest, line[1], 0.35, Speech.reading(line[1]) + 0.4)
		return


func _next() -> void:
	for i in _list.size():
		var talk: Dictionary = _list[i]
		if talk.has("cue") or said.has(i) or not world.won(talk.get("after", -1)):
			continue
		if talk.has("at") and Rules.span(world.hero.position - Fight._point(talk.at)) > talk.near:
			continue
		said[i] = true
		_queue = talk.say.duplicate()
		return
