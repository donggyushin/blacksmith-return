class_name Parting
extends Node2D
## 갈림길의 작별(북쪽 길의 넷째 날). 대사와 차례는 tools/art/first_snow_part.py 의 표에 있고, 표의 일 "part <이름>" 을 first_snow.gd 가 act 로 넘깁니다.

var stage: Stage


func setup(of: Stage) -> void:
	stage = of
	of.world.people_layer().add_child(self)


## 맵에 들어섰을 때와, 처음부터 다시 하거나 이어 할 때. 끝난 장면(stage.town.did)만 보고 그때의 모습으로 놓습니다.
func enter() -> void:
	pass


func act(_what: String, _run: int) -> bool:
	return true


func key(_action: String) -> bool:
	return false


func step(_dt: float) -> void:
	pass
