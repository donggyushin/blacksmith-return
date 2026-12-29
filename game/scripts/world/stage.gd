class_name Stage
extends Node
## 한 맵에만 있는 일(물건 꺼내기, 문 닫기, 불 켜기, 가게)을 맡는 스크립트의 바탕입니다. 맵 json 의 town.stage 에 이름을 적으면 scripts/world/<이름>.gd 를 틀(town.gd)이 붙입니다.
## 필요한 것만 고쳐 씁니다. 사람과 대사와 장면의 차례는 표에 두고, 여기에는 표로 적을 수 없는 것만 둡니다.
##
## 시간이 걸리는 일은 받은 run 을 그대로 town.wait 나 town.until 에 넘기고, false 가 오면 바로 false 로 돌아갑니다. 그 사이에 맵을 처음부터 다시 연 것입니다.
##   func act(what: String, run: int) -> bool:
##       match what:
##           "shut":
##               Sound.play("door_shut")
##               return await town.wait(0.4, run)
##       return true
##
## 여기서 직접 시키는 몸짓(motion, dress, staged)은 표에 없어 틀이 미리 알지 못합니다. 일의 이름마다 처음 쓰는 시트를 SHEETS 로 적어 두면, 쓰기 조금 전에 뒤에서 읽어 둡니다(rehearsal.gd).
##   const SHEETS := {"hang": ["smith/look", "smith/hang"]}

var town: Town
var world: Fight


## 맵이 열릴 때 한 번. 물건과 빛을 만들어 둡니다.
func setup() -> void:
	pass


## 맵에 들어섰을 때와, 처음부터 다시 하거나 이어 할 때마다. 무엇까지 끝났는지(town.did)를 보고 그때의 모습으로 놓습니다.
func enter() -> void:
	pass


## 대사의 셋째 칸이나 do 에 글로 적은 일을 합니다. 끝까지 했으면 true 입니다.
func act(_what: String, _run: int) -> bool:
	return true


## 공격 키로 id 에게 말을 걸거나 id 를 살펴봤습니다. 여기서 다 맡았으면 true 이고, 표에 적은 말은 나오지 않습니다(가게).
func press(_id: String) -> bool:
	return false


## 공격("attack")이나 W("skill_1")를 눌렀습니다. 장면 도중에도 옵니다. 여기서 다 맡았으면 true 이고, 말을 걸거나 장면을 빨리 넘기는 일은 하지 않습니다(손으로 하는 놀이).
func key(_action: String) -> bool:
	return false


## 장면이나 이야기 id 가 끝났습니다. 다음 줄로 옮길 사람은 이미 걷기 시작했습니다.
func finished(_id: String) -> void:
	pass


func step(_dt: float) -> void:
	pass
