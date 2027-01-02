class_name Gale
extends Node2D
## 숨 쉬는 바람(world.gale. 다섯째 날 「눈보라의 고개」). 저절로 되풀이되는 눈보라의 날숨과 들숨(breathe), 한 번씩 부르는 바람(blow, inhale. 곰의 하품)이 모두 이 하나입니다. 값은 Rules.GALE 에만 적습니다.
##
## 사람을 미는 것은 이 파일이 합니다: 주인공과 동행이 바람에 밀리고, 맞바람을 안고는 느리게, 업고는 빠르게 걷습니다. 부르는 쪽은 blow 와 inhale 만 부르면 됩니다.
## 싸움의 판정(바람에 맞아 다치는지)과 시험의 봇은 shelter 와 pull 을 읽습니다.
## 바람을 막는 것: props.json 에 lee: [너비, 길이] 가 적힌 물건(바위)의 바람을 등진 쪽과, 짐을 돌리고 버티는 토비(world.party.braced)의 뒤.
## 힘(force)은 트인 데 가만히 선 사람이 1초에 밀리는 거리(바닥의 px)입니다. 주인공은 1초에 300 을 달립니다(Rules.HERO.speed).

var world: Fight


## 이야기의 눈보라를 켜고 끕니다. 켜져 있는 동안 날숨, 잠잠, 들숨, 잠잠이 저절로 되풀이됩니다(Rules.GALE 의 out, rest, in, hold).
func breathe(_on: bool) -> void:
	pass


## 한 번 내쉽니다. from 에서 way 쪽으로 퍼지는 spread 도의 부채꼴에 sec 초 동안 붑니다. 이야기의 눈보라가 켜져 있으면 그동안은 그것이 쉽니다.
func blow(_from: Vector2, _way: Vector2, _spread: float, _force: float, _sec: float) -> void:
	pass


## 한 번 들이쉽니다. 둘레의 사람이 모두 sec 초 동안 to 쪽으로 끌려갑니다.
func inhale(_to: Vector2, _force: float, _sec: float) -> void:
	pass


## 부르던 바람(blow, inhale)을 그 자리에서 그칩니다. 싸움이 끝나거나 다시 시작할 때 부릅니다. 이야기의 눈보라는 그대로입니다.
func hush() -> void:
	pass


## at 에 선 사람이 지금 부는 바람에서 얼마나 가려져 있는지. 0 그대로 맞음 ~ 1 다 막힘. 바람이 없으면 마지막으로 불던 쪽(처음에는 북쪽에서 남쪽)으로 셈합니다.
func shelter(_at: Vector2) -> float:
	return 0.0


## at 에 가만히 선 사람이 지금 밀리는 빠르기(화면의 px/초). 가려져 있으면 그만큼 줄고, 바람이 없으면 0 입니다.
func pull(_at: Vector2) -> Vector2:
	return Vector2.ZERO


func step(_dt: float) -> void:
	pass
