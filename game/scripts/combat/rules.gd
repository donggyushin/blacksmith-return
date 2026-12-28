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
	{"motion": "atk4", "hit": 0.24, "next": 0.56, "end": 0.62, "lunge": 74.0, "reach": 126.0, "arc": 150.0, "damage": 28, "push": 250.0, "stop": 0.13, "shake": 11.0, "heavy": true, "tail": 4},
]
## 불의 대검(초안. 기획자가 해 보고 고칩니다). 칼은 빠르게 잇고, 대검은 느린 대신 넓게 쓸어 맞은 적을 모두 날립니다.
## step_at 내딛는 때(적지 않으면 누르자마자), seek 돌아설 적을 찾는 거리(적지 않으면 ASSIST.reach), fling 맞은 적이 날아가 눕는지,
## sound 벨 때의 소리, sound_at 그 소리를 내는 때(적지 않으면 hit. 바람 소리는 차츰 커지므로, 가장 큰 순간이 hit 에 오게 앞당겨 적습니다: 그림 폴더의 round-2026-12-27-great-sound/pick.py 의 PEAK),
## sound_hit 맞았을 때의 소리(적지 않으면 hit. 무거운 공격은 늘 hit_heavy), sound_land 땅을 내려친 소리, hop 무거운 공격에서 뛰는 세기(뛰는 모습이 그림 안에 있으면 0), crack 내려친 땅에 남는 금의 길이, tail 그림에서 베는 장부터 끝까지의 장 수(적지 않으면 3),
## fire 불타는 대검(HEAT)으로 벴을 때 바닥에 남는 불의 모양: arc 앞의 초승달, back 되돌려 벤 초승달, ring 둘레, line 앞으로 멀리 뻗는 한 줄.
const GREATSWORD: Array[Dictionary] = [
	{"motion": "sweep", "hit": 0.32, "next": 0.66, "end": 0.82, "step_at": 0.24, "lunge": 84.0, "reach": 180.0, "arc": 210.0, "damage": 34, "push": 250.0, "stop": 0.14, "shake": 13.0,
		"seek": 235.0, "fling": true, "sound": "great_sweep", "sound_at": 0.20, "sound_hit": "great_hit", "tail": 5, "fire": "arc"},
	# 되돌려 베기: 첫 공격이 끝난 자세에서 그대로 되돌아와, 젖히는 시간이 짧습니다
	{"motion": "sweep_back", "hit": 0.26, "next": 0.62, "end": 0.80, "step_at": 0.18, "lunge": 84.0, "reach": 180.0, "arc": 210.0, "damage": 34, "push": 250.0, "stop": 0.14, "shake": 13.0,
		"seek": 235.0, "fling": true, "sound": "great_back", "sound_at": 0.16, "sound_hit": "great_hit", "tail": 5, "fire": "back"},
	# 머리 위로 크게 휘돌려 베기: 몸은 앞을 본 채 검만 한 바퀴 돌고, 칼자국이 한 바퀴를 채우는 때에 둘레의 적이 모두 맞습니다. 두 발을 붙이고 있어 조금만 내딛습니다
	{"motion": "overhead", "hit": 0.40, "next": 0.70, "end": 0.88, "step_at": 0.12, "lunge": 24.0, "reach": 185.0, "arc": 360.0, "damage": 34, "push": 250.0, "stop": 0.15, "shake": 14.0,
		"seek": 235.0, "fling": true, "sound": "great_spin", "sound_at": 0.10, "sound_hit": "great_hit", "tail": 5, "fire": "ring"},
	# 뛰어 내려치기: 머리 위로 올라간 검을 그대로 내려찍습니다. 가장 느리고 가장 아픕니다. 계속 누르면 다시 첫 공격으로 이어집니다
	{"motion": "slam", "hit": 0.42, "next": 0.88, "end": 1.02, "step_at": 0.10, "lunge": 110.0, "reach": 195.0, "arc": 110.0, "damage": 62, "push": 320.0, "stop": 0.18, "shake": 18.0,
		"seek": 260.0, "heavy": true, "hop": 0.0, "crack": 75.0, "sound": "great_slam", "sound_at": 0.26, "sound_land": "great_land", "tail": 5, "fire": "line"},
]
## 대검의 열(기획서 14장 56번. 값은 초안). 벨 때마다 칼끝부터 달아오르고, 다 달아오르면 기술(W)로 불을 풀어 잠깐 동안 불타는 대검으로 싸웁니다.
const HEAT := {
	"start": 0.4,         # 싸움을 (다시) 시작할 때의 열. 바닥에서 막 집어 싸우는 싸움만 맵 json 의 heat 로 다 달아오른 채 시작합니다(den.py)
	"hit": 0.09, "heavy": 0.16,      # 한 명을 맞힐 때마다 오르는 열. heavy 는 내려치기. 우두머리와의 싸움에서 두세 번 풀 수 있는 빠르기입니다
	"most": 0.18,         # 한 번 휘둘러 여럿을 맞혀도 이보다 많이 오르지 않습니다
	"time": 8.0,          # 불타는 시간. 그동안에는 달아오르지 않고, 끝나면 식은 쇠로 돌아갑니다
	"raise": 0.18, "end": 0.48,      # 치켜들며 불이 터지는 때와, 다시 움직일 수 있는 때
	"safe": 0.5,          # 불을 푸는 동안에는 맞지 않습니다
	"reach": 190.0, "damage": 30, "push": 260.0,     # 터진 불에 둘레의 적이 데고 밀려납니다
	"stop": 0.1, "shake": 12.0,
}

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
## 두목 노릇을 하느라 냄비를 뒤집어쓴 졸개(actors/pot.gd). 나머지는 칼 든 졸개와 같습니다. 냄비가 머리를 막아 주지만, 손목을 맞고 베이면 다른 졸개와 똑같이 한 번에 칼을 놓칩니다.
const POT := {
	"hp": 90, "guard": 0.7,        # 한 대에 이만큼만 다칩니다. 부르지 않고 칼로만 이기려면 다른 졸개의 두 배쯤 걸립니다
	"speed": 205.0, "warn": 0.5,
}
const ARCHER := {
	"hp": 30, "speed": 130.0, "radius": 18.0,  # 약해서 파고들면 금방 쓰러집니다
	"near": 230.0, "far": 520.0,   # 이 사이에 서려고 합니다
	"warn": 0.95, "lock": 0.28,    # 쏘기 lock 초 전부터는 겨눔을 바꾸지 않아 옆으로 피할 수 있습니다
	"rest": 1.1, "arrow_speed": 720.0, "damage": 12, "stagger": 0.4,
}
## 도적 우두머리(기획서 4.7.1). "읽고 파고들기": 공격을 보고 피한 뒤, 대검이 땅에 박힌 틈에 벱니다.
## 맞아도 움찔하지 않습니다. 그래서 읽지 않고 베기만 하면 아픈 한 방을 그대로 맞습니다.
## 난이도는 체력과 피해보다 "다음에 무엇이 올지 모르는 것"으로 올립니다(기획자, 2026-12-23):
## 공격을 섞어 쓰고, 이어 치고, 맴돌고, 물러났다가 달려듭니다. 그래도 모든 공격은 예고와 바닥 표시가 있습니다.
const CHIEF := {
	"hp": 830, "speed": 170.0, "radius": 30.0,   # 주인공(300)의 절반 남짓한 빠르기. 걸어서 떼어 낼 수 있지만 멀어지면 달려듭니다
	# 가만히 서 있지 않습니다(기획자, 2026-12-23). 숨을 고르는 동안 ring 만큼 떨어져 주인공의 둘레를 prowl 배의 빠르기로 돌고,
	# 공격하기 전에 side 의 확률로 옆으로 훌쩍 비켜서(side_far) 다른 쪽에서 덤빕니다
	"ring": 180.0, "prowl": 1.25, "side": 0.38, "side_far": 190.0, "hot_side": 0.5,
	"gap": [0.5, 0.9],    # 공격과 공격 사이에 숨을 고르는 시간. 이 틈에도 벨 수 있습니다. 그동안 주인공의 둘레를 맴돕니다
	"pressed": 2.0,       # 베이고 있으면 숨 고르기가 이 배로 빨리 끝납니다. 붙어서 베기만 하면 공격이 잦아집니다
	"far": 360.0,         # 이보다 멀면 돌진 찌르기나 뛰어 내려찍기로 거리를 좁힙니다. 도망만 다니지 못하게 합니다
	"close": 125.0,       # 이보다 붙어 있으면 회전 베기나 뒷걸음질을 섞습니다. 붙어서 베기만 하지 못하게 합니다
	"chase": 1.5,         # 이만큼 걸어도 닿지 않으면 달려듭니다
	"first": ["sweep", "slam"],                          # 처음 두 번은 늘 같습니다. 쉬운 것부터 보여 줍니다
	"deck": ["sweep", "slam", "sweep", "late", "slam"],  # 그 뒤로는 이 묶음을 섞어 차례로 씁니다
	"spin": 0.3, "hop": 0.3, "leap": 0.35,              # 붙었을 때 회전 베기·뒷걸음질, 떨어졌을 때 뛰어 내려찍기를 고를 확률
	"hop_far": 170.0, "hop_time": 0.32,                  # 뒷걸음질의 거리와 시간. 물러난 뒤 바로 달려듭니다
	# 이어 치기: 가로 베기 뒤에 틈 없이(link) 되돌려 베기나 내려찍기로 잇습니다. 이은 공격의 예고는 quick 배로 짧습니다
	"chain": 0.35, "chains": 1, "link": 0.22, "quick": 0.7,
	# 체력이 half 아래가 되면 대검에 불이 붙습니다
	"half": 0.5, "ignite": 1.3,
	"burst": 280.0,       # 불이 붙는 순간 이 안의 주인공을 밀어냅니다(다치지 않음)
	"hot_gap": [0.3, 0.55],
	"hot_deck": ["slam", "sweep", "late", "slam", "sweep", "late"],
	"hot_chain": 0.55, "hot_chains": 2,
	"fork": 0.4, "fork_angle": 26.0,                     # 불붙은 내려찍기의 불길이 세 갈래로 갈라질 확률과 벌어지는 각도(도)
}
## 우두머리의 공격. warn 예고([가장 짧게, 가장 길게]면 그 사이에서 고름), lock 내려치기 이만큼 전부터는 방향을 바꾸지 않음,
## step 예고하는 동안 다가오는 빠르기(걷는 빠르기의 배수. 방향을 굳히면 멈춤), strike 휘두르는 시간, rest 그 뒤의 틈, start 이만큼 다가오면 시작, reach 닿는 거리, arc 각도(도)·wide 폭·radius 반지름,
## damage, push 주인공이 밀리는 거리.
const CHIEF_MOVES := {
	# 가로 베기: 다가오며 앞을 넓게 벱니다. 뒤로 물러나거나 품으로 굴러 피합니다. 틈이 짧고, 이어 칠 때가 있습니다
	"sweep": {"warn": 0.75, "lock": 0.25, "step": 0.6, "strike": 0.18, "rest": 0.7, "start": 150.0, "reach": 185.0, "arc": 150.0, "lunge": 30.0, "damage": 25, "push": 90.0},
	# 되돌려 베기: 가로 베기에 이어서만 나옵니다. 벤 쪽에서 되돌아옵니다
	"back": {"warn": 0.64, "lock": 0.15, "step": 0.6, "strike": 0.18, "rest": 0.8, "start": 9999.0, "reach": 185.0, "arc": 150.0, "lunge": 40.0, "damage": 24, "push": 90.0},
	# 회전 베기: 둘레를 모두 벱니다. 등 뒤로 굴러도 맞으므로 물러나거나 때를 맞춰 구릅니다
	"spin": {"warn": 0.7, "lock": 0.2, "step": 0.45, "strike": 0.3, "rest": 0.9, "start": 140.0, "reach": 172.0, "arc": 360.0, "lunge": 0.0, "damage": 26, "push": 120.0},
	# 내려찍기: 좁고 깁니다. 방향을 일찍 굳혀 옆으로 걸어도 피합니다. 대검이 땅에 박혀 가장 큰 틈이 생깁니다
	"slam": {"warn": 0.9, "lock": 0.35, "strike": 0.1, "rest": 1.5, "start": 175.0, "reach": 240.0, "wide": 84.0, "damage": 34, "push": 110.0},
	# 늦은 내려찍기: 대검을 천천히 올리고 한 박자 더 버팁니다. 버티는 길이가 매번 다르고 끝까지 따라 돌므로, 내려치는 순간에 맞춰 굴러야 합니다
	"late": {"warn": [1.3, 1.7], "lock": 0.1, "strike": 0.1, "rest": 1.5, "start": 175.0, "reach": 240.0, "wide": 96.0, "damage": 34, "push": 110.0, "raise": 0.6},
	# 돌진 찌르기: 멀리 있으면 over 만큼 지나치도록 달려듭니다(가장 멀리 reach). 옆으로 피합니다
	"thrust": {"warn": 0.7, "lock": 0.22, "strike": 0.26, "rest": 0.95, "start": 9999.0, "reach": 600.0, "over": 130.0, "wide": 96.0, "damage": 27, "push": 120.0},
	# 뛰어 내려찍기: 웅크렸다가(crouch) 뛰어올라 주인공이 선 자리에 떨어집니다. 떨어질 자리의 동그라미 밖으로 나갑니다
	"leap": {"warn": 0.95, "lock": 0.4, "crouch": 0.35, "strike": 0.1, "rest": 1.25, "start": 9999.0, "reach": 520.0, "radius": 118.0, "damage": 32, "push": 100.0},
}
## 불붙은 대검이 바닥에 남기는 불. 내려찍으면 from 에서 reach 까지 한 줄로 뻗고(speed), 가로로 베면 벤 자리(arc_at)에,
## 뛰어 내려찍으면 떨어진 자리의 둘레에 남습니다(ring_life). 불이 닿는 순간은 flare, 타는 불을 밟고 있으면 burn 만큼 뎁니다.
## 구르는 동안에는 지나갈 수 있습니다.
const CHIEF_FIRE := {
	"from": 120.0, "reach": 640.0, "speed": 1200.0, "every": 54.0, "radius": 38.0, "life": 2.8,
	"arc_at": 150.0, "arc_life": 2.2, "ring_life": 1.6,
	"flare": 18, "flare_time": 0.2, "burn": 9,
}
## 주인공이 불타는 대검(HEAT)으로 바닥에 남기는 불(초안). 이름은 CHIEF_FIRE 와 같고, 적만 뎁니다.
## flare 는 타고 있는 불을 밟은 순간이나 뻗어 가는 불길이 발밑에서 솟은 순간에 한 번 크게 다치는 피해입니다(대검으로 한 번 벤 만큼). again 초 넘게 벗어나 있다가 밟으면 다시 뎁니다.
## 밟고 서 있는 동안에는 tick 초마다 floor 씩 다칩니다. 불에서 벗어나거나 불타는 대검에 베이면 불이 cling 초 동안 몸에 붙어 tick 초마다 burn 씩 다칩니다.
## 불은 몸에 하나만 붙으므로, 불을 여러 겹 깔아도 더 빨리 다치지 않습니다.
const HERO_FIRE := {
	"from": 130.0, "reach": 640.0, "speed": 1200.0, "every": 54.0, "radius": 38.0, "life": 3.6,
	"arc_at": 150.0, "arc": 150.0, "arc_life": 2.2, "ring_life": 2.2,
	"flare": 34, "flare_time": 0.25, "again": 0.7, "floor": 10, "burn": 5, "tick": 0.4, "cling": 1.6,
}
## 줄 달린 긴 철퇴를 들고 돌아온 우두머리(기획서 4.7 의 5번, 14장 55번). 값은 초안이고, 기획자가 해 보고 고칩니다.
## 첫 싸움이 "물러나서 피하는" 싸움이라면 이번은 "뚫고 들어가는" 싸움입니다: 멀리서 넓게 때리고 빠르게 돌아다니는 대신,
## 쇠공이 땅에 박혀 있는 동안에는 공격하지 못하고, 크게 휘돌릴 때의 품 안은 안전합니다.
const FLAIL := {
	"hp": 1650, "speed": 250.0, "radius": 30.0,          # 무거운 대검이 없어 몸이 가볍습니다(대검을 들었을 때 170). 체력은 주인공의 불(HEAT)이 생긴 만큼 1250 에서 1500 으로, 바닥의 불이 아파진 만큼 1650 으로 올렸습니다
	# 숨을 고르는 동안 ring 만큼 떨어져 맴돕니다. 다가오는 주인공에게서 물러나는 빠르기는 shy 배로 줄여, 쫓아가면 따라잡힙니다
	"ring": 300.0, "prowl": 1.15, "shy": 0.6, "side": 0.6, "side_far": 240.0, "hot_side": 0.7, "hop_time": 0.32,
	"gap": [0.35, 0.65], "hot_gap": [0.2, 0.4], "pressed": 2.0,
	"far": 480.0,         # 이보다 멀면 사슬을 타고 날아듭니다
	"close": 150.0,       # 이보다 붙어 있으면 물러나며 쓸거나 사슬을 타고 빠져나갑니다
	"chase": 1.2,
	"first": ["throw", "whirl", "ride"],                 # 처음 세 번은 늘 같습니다. 하나씩 보여 줍니다
	"deck": ["throw", "whirl", "ride", "throw", "whirl", "throw", "ride"],
	"fend": 0.8,          # 품에 들어온 주인공을 쓸어 내며 물러날 확률
	# 이어 치기: 방금 한 공격 → 틈 없이 이을 공격. chain 은 그럴 확률, link 는 잇기까지의 틈, quick 은 이은 공격의 예고를 줄이는 배수.
	# 내던진 쇠공이 박히면 되당기는 대신 그 자리로 날아들 때도 있습니다(hook 의 확률)
	"next": {"fend": ["throw", "ride"], "whirl": ["throw"], "throw": ["throw", "whirl"]},
	"chain": 0.4, "chains": 1, "link": 0.18, "quick": 0.72, "hook": 0.4,
	# 사슬을 타고 빠져나가기: 붙어서 hits 번 베이면 쇠공을 far 만큼 떨어진 곳에 박고 그리로 갑니다. 다시 하기까지 every 초
	"slip": {"hits": 2, "every": 4.0, "far": 430.0, "near": 260.0, "cast": 0.2, "fly": 0.36},
	# 체력이 half 아래가 되면 더 자주 잇고 덜 쉽니다
	"half": 0.5, "hot_chain": 0.75, "hot_chains": 2,
	"twice": 0.55,        # 거세진 뒤에 사슬 타고 날아들기를 연달아 두 번 할 확률
	"ball": 26.0,         # 쇠공의 반지름
}
## 철퇴의 공격. warn, lock, rest, start, reach, arc, wide, radius, damage, push 의 뜻은 CHIEF_MOVES 와 같습니다.
const FLAIL_MOVES := {
	# 내던지기: strike 동안 곧장 날아가 박히고, stay 뒤에 yank 동안 되돌아오며 한 번 더 맞힙니다(back_damage). 옆으로 비키고, 돌아오는 길에서도 비켜 섭니다
	"throw": {"warn": [0.7, 1.05], "lock": 0.3, "strike": 0.26, "stay": 0.55, "yank": 0.3, "rest": 0.6, "start": 460.0, "reach": 480.0, "wide": 84.0, "damage": 26, "push": 130.0, "back_damage": 22},
	# 크게 휘돌리기: inner 와 reach 사이를 strike 동안 한 바퀴 쓸고 지나갑니다. 사슬이 머리 위로 지나는 inner 안은 안전합니다
	"whirl": {"warn": 0.9, "lock": 0.25, "strike": 0.62, "rest": 0.95, "start": 290.0, "reach": 330.0, "inner": 150.0, "damage": 30, "push": 150.0},
	# 사슬 타고 날아들기: lock 에 자리를 굳히며 쇠공을 던져 land 뒤에 박고, fly 동안 사슬을 타고 날아온 몸이 예고가 끝나는 순간 내려꽂힙니다.
	# 쇠공은 다치게 하지 않습니다. 먼저 살짝 맞으면 그 뒤의 무적 때문에 정작 몸에는 맞지 않게 됩니다
	"ride": {"warn": 1.1, "lock": 0.66, "land": 0.24, "fly": 0.4, "strike": 0.1, "rest": 1.2, "start": 600.0, "reach": 600.0, "radius": 125.0, "damage": 34, "push": 110.0},
	# 물러나며 쓸기: 뒤로 away 만큼 뛰며 앞을 쓸어 다시 거리를 벌립니다. 뛰는 순간에 맞춰 굴러 따라붙습니다
	"fend": {"warn": 0.55, "lock": 0.18, "strike": 0.26, "rest": 0.55, "start": 190.0, "reach": 240.0, "arc": 165.0, "away": 190.0, "damage": 24, "push": 110.0},
}
## 길에서 만나는 몬스터(기획서 4.7.3). 우두머리들보다 훨씬 쉬운, 여행길의 가벼운 싸움입니다. 무섭기보다 익살스럽습니다. 값은 초안입니다.
## 슬라임: 통통 튀어 다니다가 납작 웅크린 뒤 튀어 올라 덮칩니다. 떨어질 자리는 웅크릴 때부터 바닥에 보입니다.
## 칼에 쓰러지면 작은 둘로 갈라지고, 대검에 닿거나 불에 데면 체력과 상관없이 부풀었다가 터집니다(갈라지지 않음). 그래서 무기를 바꿔 드는 재미가 있습니다.
## hop 한 번에 튀는 거리, hop_time 떠 있는 시간, hop_high 뜨는 높이, pause 다음에 튀기까지([짧게, 길게]), stand 맴도는 거리,
## start 이만큼 가까우면 덮치려고 웅크림, warn 웅크리는 시간, lock 뛰기 이만큼 전부터는 떨어질 자리를 바꾸지 않음, fly 날아가는 시간, high 그 높이, land 덮치는 자리의 반지름, splat 떨어져 납작해진 틈.
const SLIME := {
	"big": {"hp": 20, "radius": 32.0, "hop": 104.0, "hop_time": 0.40, "hop_high": 50.0, "pause": [0.22, 0.55], "stand": 195.0,
		"start": 270.0, "warn": 0.75, "lock": 0.2, "fly": 0.52, "high": 150.0, "land": 62.0, "splat": 0.75, "damage": 10, "stagger": 0.38},
	"small": {"hp": 10, "radius": 20.0, "hop": 88.0, "hop_time": 0.32, "hop_high": 40.0, "pause": [0.12, 0.4], "stand": 150.0,
		"start": 215.0, "warn": 0.62, "lock": 0.18, "fly": 0.44, "high": 108.0, "land": 42.0, "splat": 0.6, "damage": 6, "stagger": 0.3},
}
const JELLY := {
	"together": 2,        # 한꺼번에 덮치는 수. 나머지는 둘레에서 통통 튀며 기다립니다
	"again": 1.2,         # 한 번 덮친 뒤 다시 웅크리기까지
	"apart": 0.42, "apart_far": 96.0, "apart_high": 74.0,      # 갈라진 둘이 양옆으로 튀어 나가는 시간, 거리, 높이. 그동안은 베이지 않습니다
	"swell": 0.3,         # 불에 데어 부풀다가 터지기까지
	"burst": 135.0,       # 불타며 터지면 이 안의 다른 슬라임도 잇달아 부풉니다. 식은 대검에 닿아 터진 것은 옮지 않습니다
}
## 고블린(녹슨 단검): 살금살금 맴돌다가 확 달려들어 금화를 낚아채고 달아납니다. 금화가 없으면 산딸기입니다.
## 때리면 훔친 것을 도로 쏟고, 끝까지 놓쳐도 자루째 흘리고 갑니다. 물건을 영영 잃는 일은 없습니다.
const GOBLIN_KNIFE := {
	"hp": 30, "speed": 265.0, "radius": 17.0,
	"creep": 92.0, "stand": 215.0,       # 차례가 아닐 때 살금살금 맴도는 빠르기와 거리
	"start": 175.0, "warn": 0.62, "lock": 0.18,        # 이만큼 다가와 웅크렸다가 달려듭니다. lock 부터는 방향을 바꾸지 않습니다
	"strike": 0.24, "dash": 190.0, "wide": 44.0,       # 달려드는 시간, 거리, 지나가는 길의 폭
	"rest": 0.85, "damage": 5, "stagger": 0.36,
	"gold": 0.3, "gold_least": 10, "berries": 3,       # 지닌 금화의 이만큼(적어도 gold_least 닢)이나, 산딸기 몇 알을 낚아챕니다
	"flee": 312.0,        # 달아나는 빠르기. 주인공(300)보다 조금 빨라 걸어서는 못 잡고, 구르면 따라붙습니다
	"safe": 370.0, "tease": 3.0, "startle": 245.0,     # 이만큼 떨어지면 돌아서서 놀리고, 이만큼 다가오면 다시 달아납니다. 놀리는 동안 동행이 맞은편에 자리를 잡습니다
	"tease_every": 1.5,   # 놀리고 나서 다시 놀리기까지. 모퉁이에서 붙잡을 틈입니다
	"give_up": 13.0,      # 이만큼 못 잡으면 자루를 흘리고 숲으로 달아납니다
	"panic": 340.0,       # 주인공이 이 안에서 쫓아오면 앞을 보지 못합니다. 쫓아오지 않을 때는 동행이 보이면 돌아서 갑니다
	"trip": 0.5, "trip_far": 112.0, "sprawl": 1.5,     # 동행의 발에 걸려 엎어지는 시간, 미끄러지는 거리, 엎어져 있는 시간. 엎어져 있는 동안에도 벨 수 있습니다
	"hop": 150.0, "hop_time": 0.34, "hop_high": 34.0, "hop_every": 2.6,      # 느리게 젖히는 대검을 보면 깡충 물러납니다. 다시 물러나기까지 hop_every 초
}
## 고블린(새총): 멀리서 돌멩이를 쏘고, 다가가면 깡충깡충 물러납니다.
const GOBLIN_SLING := {
	"hp": 20, "speed": 190.0, "radius": 17.0,
	"near": 200.0, "far": 460.0,
	"warn": 1.0, "lock": 0.28,           # 도적의 활(ARCHER)과 같은 뜻입니다
	"rest": 1.0, "damage": 6, "stagger": 0.42, "stone_speed": 560.0,
	"hop": 150.0, "hop_time": 0.36, "hop_high": 40.0, "hops": 2, "hop_every": 2.4,      # 한 번에 hops 번까지 깡충깡충 물러나고, 그 뒤에는 hop_every 초 동안 물러나지 못합니다
	"giggle": 0.8,        # 돌멩이가 맞으면 킥킥 웃느라 서 있는 시간
}
## 싸울 때의 동행(리드)의 몫. 주인공과 적 사이에 끼지 않고 비켜서서 지켜봅니다. 적은 동행을 노리지 않습니다.
## 고블린이 물건을 훔치면 그 달아날 길의 앞쪽으로 돌아가 기다립니다. 플레이어가 반대쪽에서 달려들어 몰면, 앞을 보지 못한 고블린이 동행의 발에 걸려 넘어집니다.
## 동행이 저 혼자 막아 주지는 않습니다: 쫓기지 않는 고블린은 동행을 피해 가고(GOBLIN_KNIFE.panic), 한 싸움에 trips 번까지만 겁니다.
const MATE := {
	"near": 150.0, "far": 280.0, "speed": 290.0,       # 주인공에게서 이 사이에 떨어져 섭니다
	"aside": 88.0,        # 주인공과 적을 잇는 줄에서 이만큼은 비켜섭니다
	"foe": 116.0,         # 적이 이만큼 다가오면 자리를 옮깁니다
	"ready": 1.1,         # 낚아챈 뒤 이만큼 지나야 발을 걸 채비를 합니다. 낚아채자마자 곁을 스쳐 달아나는 것은 막지 못합니다
	"settle": 0.4,        # 자리를 잡고 서서 고리가 다 차기까지. 다 차야 걸립니다
	"reach": 62.0,        # 이 안을 지나가면 겁니다. 바닥의 고리와 같은 값입니다
	"trips": 2,           # 한 싸움에 거는 횟수
	"ahead": 190.0, "hurry": 350.0,      # 훔친 고블린의 달아날 길을 이만큼 앞질러 섭니다. 그리로 달려가는 빠르기
	"clear": 125.0,       # 자리를 잡으러 가는 동안 고블린에게서 이만큼 떨어져 돌아갑니다
}
## 싸우다가 부르면(E) 동행이 달려들어, 칼을 뽑지 않고 칼집째로 적의 손목을 칩니다. 맵 json 의 싸움에 mate_strike 가 적힌 곳에서만 부를 수 있습니다.
## 손목을 맞은 적은 하던 공격을 놓치고 휘청입니다. 그때 베면 체력과 상관없이 무기가 손에서 튕겨 나가고, 두 손을 들고 물러나 앉습니다.
const CALL := {
	"again": 7.0,         # 다시 부르기까지
	"reach": 560.0,       # 주인공에게서 이만큼 안의 적에게 보냅니다. 화면에 보이는 적은 모두 듭니다
	"turn": 190.0,        # 보는 쪽에서 벗어난 각도(라디안)를 거리로 치는 값. 클수록 보는 쪽의 적을 먼저 고릅니다
	"speed": 720.0,       # 달려드는 빠르기
	"give_up": 1.5,       # 이만큼 달려도 닿지 못하면 그만두고, 다시 부르기까지의 시간을 돌려줍니다
	"near": 68.0,         # 적의 옆구리 쪽 이만큼에 멈추며 칩니다
	"lift": 90.0,         # 멈출 자리까지 이만큼 남으면 칼집을 치켜들며 내딛습니다
	"windup": 0.13, "hold": 0.2, "back": 0.18,      # 치켜들기, 친 뒤 버티기, 거두기
	"reel": 2.2,          # 손목을 맞은 적이 휘청이는 시간
	"push": 110.0,        # 치면서 밀어내는 거리
	"draw": 130.0,        # 공격이 휘청이는 적 쪽으로 이만큼 더 끌립니다(ASSIST 의 거리에서 뺌)
	"slow": 0.22, "slow_time": 0.42, "fly": 0.75,      # 무기가 튕겨 나가는 순간 느려지는 정도와 시간(초). 그동안 무기가 날아오르는 빠르기
	"shove": 130.0,       # 무기를 놓친 적이 물러나는 거리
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
## 맨손으로 들켰을 때 동행이 둘러댑니다. 통하는 횟수와 말은 맵 json 의 싸움의 excuses 이고, 다시 할 때 처음으로 돌아갑니다.
const EXCUSE := {
	"rush": 470.0,        # 동행이 주인공 곁으로 달려오는 빠르기
	"beside": 82.0,       # 주인공에게서 이만큼 떨어져 끼어듭니다
	"fooled": 2.6,        # 넘어간 무리가 주인공을 보아도 모르는 시간. 숨을 곳까지 갈 만큼만 줍니다
	"back": 1.0,          # 그 끝의 이만큼 동안 부채꼴이 서서히 돌아와, 곧 다시 본다는 것을 알립니다
}
## 넓은 길에서 무리마다 따로 사는 몬스터(맵 json 의 싸움의 wild).
const WILD := {
	"near": 400.0,        # 주인공이 이만큼 다가오고 사이가 트여 있으면 그 무리가 모두 덤빕니다
	"far": 950.0,         # 덤비던 적이 모두 이보다 멀어진 채
	"lose": 2.0,          # 이만큼 지나면 그만 쫓습니다. 지나가고 싶은 사람은 달아나면 됩니다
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


## 바닥에서 잰 벡터를 화면의 벡터로.
static func screen(v: Vector2) -> Vector2:
	return Vector2(v.x, v.y * SQUASH)


## from 에서 facing 쪽으로 near~far, 폭 wide 인 곧은 줄 안에 radius 크기의 몸이 닿는지.
static func in_lane(from: Vector2, facing: Vector2, at: Vector2, radius: float, near: float, far: float, wide: float) -> bool:
	var along := ground(facing).normalized()
	var to := ground(at - from)
	var ahead := to.dot(along)
	return ahead >= near - radius and ahead <= far + radius and absf(to.cross(along)) <= wide * 0.5 + radius
