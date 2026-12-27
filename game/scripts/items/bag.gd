class_name Bag
extends RefCounted
## 가방. 칸마다 아이템 한 가지와 개수가 들어갑니다. quick 은 싸우면서 바로 쓰는 단축 칸입니다.

signal changed

const SIZE := 12
const MOST := 99

## 칸마다 {} 또는 {"id": 이름, "count": 개수}.
var cells: Array[Dictionary] = []
## 단축 칸에 넣은 아이템의 이름. 비었으면 "". 순서는 Controls 의 slot_1, slot_2 와 같습니다.
var quick: Array[String] = ["", ""]
## 주머니의 금화. 칸을 차지하지 않습니다.
var gold := 0


func _init() -> void:
	for i in SIZE:
		cells.append({})


## 처음의 짐으로 되돌립니다.
func reset() -> void:
	for i in SIZE:
		cells[i] = {}
	quick = ["", ""]
	gold = 0
	for id: String in Items.START:
		add(id, Items.START[id])


func count(id: String) -> int:
	var total := 0
	for cell in cells:
		if cell.get("id", "") == id:
			total += cell.count
	return total


func earn(amount: int) -> void:
	gold += amount
	changed.emit()


## 넣으면 true. 자리가 없으면 false. 처음 얻은 아이템은 쓸 수 있는 것이면 빈 단축 칸에 저절로 들어갑니다.
func add(id: String, amount := 1) -> bool:
	var spot := -1
	for i in SIZE:
		if cells[i].get("id", "") == id and cells[i].count + amount <= MOST:
			spot = i
			break
		if spot < 0 and cells[i].is_empty():
			spot = i
	if spot < 0:
		return false
	cells[spot] = {"id": id, "count": cells[spot].get("count", 0) + amount}
	if Items.usable(id) and not quick.has(id) and quick.has(""):
		quick[quick.find("")] = id
	changed.emit()
	return true


func take(id: String) -> bool:
	for i in SIZE:
		if cells[i].get("id", "") == id:
			cells[i].count -= 1
			if cells[i].count <= 0:
				cells[i] = {}
			changed.emit()
			return true
	return false


## 단축 칸에 넣습니다. 다른 단축 칸에 있던 것이면 서로 바꿉니다.
func assign(slot: int, id: String) -> void:
	var from := quick.find(id)
	if from >= 0:
		quick[from] = quick[slot]
	quick[slot] = id
	changed.emit()
