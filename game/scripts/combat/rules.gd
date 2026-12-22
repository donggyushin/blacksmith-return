class_name Rules
extends RefCounted
## 싸움의 값은 모두 여기 있습니다. 값마다 이유를 적습니다. 시간은 초, 거리는 맵 px 입니다.

## 비스듬히 내려다보므로 화면의 세로 거리는 실제보다 짧게 보입니다(50도의 sin). 거리를 잴 때 되돌립니다.
const SQUASH := 0.77

## 주인공
const HERO := {
	"hp": 100,
	"speed": 300.0,       # 서너 명 사이를 빠져나갈 수 있는 빠르기
	"radius": 20.0,
	"buffer": 0.22,       # 이만큼 일찍 누른 공격·구르기도 받아 줍니다
	"combo_grace": 0.3,   # 한 단이 끝난 뒤 이 안에 누르면 다음 단으로 이어집니다
	"hurt": 0.28,
	"hurt_safe": 0.7,     # 맞은 뒤 다시 맞지 않는 시간. 여럿에게 한꺼번에 녹지 않게 합니다
}
## 공격을 누르면 가까운 적 쪽으로 돌아섭니다(동유의 AimAssist 에서 옮김).
## 방향키나 마우스로 쪽을 정했으면 그 뜻을 먼저 따르고, 정하지 않았으면 뒤에 있는 적에게도 돌아섭니다.
const ASSIST := {
	"reach": 170.0,       # 내딛어 닿는 거리(42 + 104)에 적의 몸(20)을 더한 만큼. 더 길면 돌아서서 헛칩니다
	"limit": 100.0,       # 정한 쪽에서 이 각도(도)보다 벗어난 적은 고르지 않습니다
	"firm": 110.0,        # 정한 쪽에서 1라디안 벗어날 때마다 거리에 더하는 px. 크면 가까운 적보다 가리킨 적을 고릅니다
	"loose": 35.0,        # 정하지 않았을 때. 작으면 보던 쪽보다 가까운 적을 고릅니다
}
const ROLL := {"time": 0.36, "distance": 235.0, "safe": 0.27, "every": 0.5}

## 평범한 칼. 단마다: hit 맞는 때, next 다음 단으로 이을 수 있는 때, end 끝나는 때, lunge 내딛는 거리,
## reach 닿는 거리, arc 각도(도), damage, push 미는 거리, stop 맞았을 때 화면이 멈추는 시간, shake 흔들림.
## 1~3 단은 빠르게 잇고 마지막 단만 무겁습니다. 단을 더하거나 빼면 단수가 바뀝니다.
const SWORD: Array[Dictionary] = [
	{"motion": "atk1", "hit": 0.07, "next": 0.20, "end": 0.34, "lunge": 42.0, "reach": 104.0, "arc": 130.0, "damage": 10, "push": 26.0, "stop": 0.035, "shake": 2.0},
	{"motion": "atk2", "hit": 0.07, "next": 0.20, "end": 0.34, "lunge": 42.0, "reach": 104.0, "arc": 130.0, "damage": 10, "push": 26.0, "stop": 0.035, "shake": 2.0},
	{"motion": "atk3", "hit": 0.10, "next": 0.27, "end": 0.40, "lunge": 48.0, "reach": 112.0, "arc": 360.0, "damage": 10, "push": 34.0, "stop": 0.045, "shake": 3.0},
	{"motion": "atk4", "hit": 0.24, "next": 0.56, "end": 0.62, "lunge": 74.0, "reach": 126.0, "arc": 150.0, "damage": 28, "push": 250.0, "stop": 0.13, "shake": 11.0, "heavy": true},
]

## 무거운 한 방에 날아간 적이 다른 적에 부딪히면 그 적도 넘어집니다. 누구에게 마지막 단을 맞힐지 고르는 재미입니다.
const DOMINO := {"damage": 12, "push": 120.0}
const DOWN_TIME := 0.75  # 날아가 누웠다가 일어나는 시간

## 도적. 4단을 모두 맞혀도(58) 한 번은 일어나고, 날려서 부딪히게 하면 더 빨리 쓰러집니다.
const SWORDSMAN := {
	"hp": 66, "speed": 185.0, "radius": 20.0,
	"stand": 165.0,       # 차례가 아닐 때 서는 거리
	"start": 88.0,        # 이만큼 다가오면 휘두르기 시작합니다
	"warn": 0.55,         # 예고. 난이도는 이 값으로 맞춥니다
	"poise": 0.35,        # 예고가 이만큼 차면 가벼운 공격에 끊기지 않습니다. 구르거나 마지막 단으로 날려야 합니다
	"strike": 0.12, "rest": 0.75, "lunge": 34.0,
	"reach": 112.0, "arc": 100.0, "damage": 14, "stagger": 0.32,
}
const ARCHER := {
	"hp": 30, "speed": 130.0, "radius": 18.0,  # 약해서 파고들면 금방 쓰러집니다
	"near": 230.0, "far": 520.0,   # 이 사이에 서려고 합니다
	"warn": 0.95, "lock": 0.28,    # 쏘기 lock 초 전부터는 겨눔을 바꾸지 않아 옆으로 피할 수 있습니다
	"rest": 1.1, "arrow_speed": 720.0, "damage": 12, "stagger": 0.4,
}
## 값을 바꾸면 tools/art/cave.py 의 같은 값도 바꾸고 다시 돌립니다. 숨어 갈 길이 남는지와 난이도(--plan)를 거기서 잽니다.
## 눈치채지 못한 적의 시야. 바닥의 노란 부채꼴과 판정이 같은 값을 읽습니다. 벽 너머는 보지 못합니다.
const SIGHT := {
	"reach": 440.0, "arc": 84.0,
	"notice": 0.45,       # 이만큼 머물면 들킵니다. 가장자리를 스치면 괜찮습니다
	"forget": 0.3,        # 나오면 이만큼 만에 잊습니다
	"show": 900.0,        # 이보다 가까이 가면 부채꼴이 보입니다. 화면 안의 보초는 모두 보여, 멈춰서 길을 고를 수 있습니다
	"turn": 90.0,         # 두리번거릴 때 1초에 도는 각도
	"startle": 0.7,       # 들킨 뒤 첫 공격까지의 틈
}
## 눈치채지 못한 적은 한 번에 쓰러집니다. 그때의 미는 거리, 멈춤, 흔들림.
const AMBUSH := {"push": 170.0, "stop": 0.16, "shake": 9.0}
## 칼 든 도적은 한 번에 한 명씩 덤빕니다. 나머지는 둘러서서 기다립니다. 앞사람의 공격이 끝나고 다음 사람이 나서기까지의 틈(초).
const TURN_GAP := 0.25


## 비스듬한 화면을 되돌린 실제 거리.
static func span(offset: Vector2) -> float:
	return Vector2(offset.x, offset.y / SQUASH).length()


## from 에서 facing 쪽으로 reach·arc 의 부채꼴 안에 radius 크기의 몸이 닿는지.
static func in_arc(from: Vector2, facing: Vector2, at: Vector2, radius: float, reach: float, arc: float) -> bool:
	var d := span(at - from)
	if d > reach + radius:
		return false
	if arc >= 360.0 or d < radius:
		return true
	var a := absf(ground(facing).angle_to(ground(at - from)))
	return a <= deg_to_rad(arc * 0.5) + asin(clampf(radius / maxf(d, radius), 0.0, 1.0))


static func ground(v: Vector2) -> Vector2:
	return Vector2(v.x, v.y / SQUASH)
