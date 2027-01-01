"""첫눈 언덕(first_snow)의 이야기: 북쪽 길의 넷째 날입니다. 땅의 표는 first_snow.py 이고 이 파일을 불러 맵 json 에 넣습니다.

말이나 자리만 고쳤으면 `first_snow.py x --tell game/assets/map` 으로 1초 만에 끝납니다.
표를 쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있고, 표로 적을 수 없는 일(콧등의 눈송이, 볼록한 눈 파기, 오가는 눈뭉치, 눈싸움 판 부르기)은 game/scripts/world/first_snow.gd 에 있습니다.
대본은 그림 폴더의 round-2026-12-29-north/SCRIPT_day4.md 이고 모두 초안입니다. "지음" 은 대본에 없어 여기서 지은 말입니다.

이 날에는 괴물이 없어, 모루가 무기를 넣고 맨손으로 다닙니다(bare). 눈싸움 판은 장면 사이에 first_snow.gd 가 부릅니다(BOUTS).
"""

import first_snow_camp as camp
import first_snow_part as part
from first_snow_last import SCENE as LAST, STATES

NAME = "first_snow"

# --- 1. 첫눈 ----------------------------------------------------------------------
EDGE = {"hero": [1452, 5156, 1, -0.3], "reed": [1366, 5214, 1, -0.2], "elf": [1648, 5126, -0.2, 1], "priest": [1550, 5196, 1, 0.6]}      # 서리 앉은 풀이 끝나고 눈밭이 시작되는 자리
NEAR = [1516, 5108, 1.3]
FIRST = [
    {"go": {who: [*spot, 230] for who, spot in EDGE.items()}, "view": [*NEAR, 1.8], "soften": -12, "still": True},
    {"do": "flake"},                                   # 눈송이 하나가 하늘하늘 내려와 토비의 콧등에 앉습니다
    ["priest", "어? 방금 콧등에…….", "", [1, 0.6]],
    {"do": "snowfall", "soften": 0, "face": {"hero": [0.3, 1], "reed": [0.4, 1], "elf": [0, 1]}, "view": [1640, 4990, 0.78, 2.6], "wait": 3.0, "firm": True},      # 하나가 둘이 되고, 온 언덕에 내립니다
    ["hero", "눈이에요! 여름에 눈이 와요!", {"do": "hurray", "view": [*NEAR, 0.9]}, [0, 1]],
    ["priest", "여름에 눈을 내리는 활……. 이야기에 나오는 그대로입니다.", {"motion": {"hero": ""}}, [0.6, 1]],
    ["reed", "쇳물을 국처럼 마신 건 빼고.", "", "priest"],
]

# --- 2. 이정표를 찾으면요 ------------------------------------------------------------
SLOPE = {"hero": [2500, 4706, 1, -0.3], "priest": [2584, 4778, 1, -0.2], "reed": [2410, 4776, 1, -0.2], "elf": [2664, 4700, 1, -0.2]}
TALK = [2540, 4636, 1.28]
SIGNPOST = [
    {"go": {who: [*spot, 230] for who, spot in SLOPE.items()}, "view": [2090, 4880, 0.74, 2.0], "soften": -8, "wait": 3.8, "firm": True},      # 뒤로 네 줄의 발자국이 이어져 있습니다
    {"view": [*TALK, 1.9], "still": True, "wait": 1.2, "firm": True},
    ["hero", "길이 하나도 안 보여요.", "", [1, -0.4]],
    ["priest", "이 언덕 어딘가에 갈림길이 있을 겁니다. 돌로 된 이정표가 서 있다고 했는데요.", {"words": {"돌로": {"view": [2960, 4560, 0.86, 2.6]}}}, [1, -0.3]],
    ["reed", "눈에 다 묻혔네. 튀어나온 데는 다 파 봐야겠다.", "", [1, -0.2]],      # 언덕 여기저기 볼록한 눈
    ["elf", "저는 거기서부터 오른쪽이에요. 수도로 가는 길요.", {"view": [*TALK, 1.5], "wait": 1.0}, [1, 0.1]],
    {"soften": -30, "wait": 1.2, "firm": True},
    ["hero", "……그럼, 오늘이에요?", {"view": [2580, 4630, 1.5, 1.6]}, "elf"],
    ["elf", "이정표를 찾으면요.", "", "hero"],
    {"loop": {"wind": ["wind_hush", -7.0]}, "wait": 1.7, "firm": True},
    {"go": {"hero": [2724, 4640, 1, -0.3]}, "stride": 0.4, "view": [2660, 4590, 1.0, 2.8], "wait": 1.6, "firm": True},      # 모루가 먼저 걷기 시작합니다. 아까보다 느립니다
    {"face": {"elf": [1, -0.2], "priest": [1, -0.3], "reed": [1, -0.3]}, "loop": {"wind": ""}, "soften": 0, "still": True},
]

# 걷는 동안 파 볼 수 있는 볼록한 자리들(first_snow.py 가 놓은 눈더미). find 는 눈 밑에서 나오는 것이고, 적지 않으면 그냥 눈입니다. 말은 모두 지음
MOUNDS = {
    "dig_back_a": {"at": [2190, 4900], "say": [["reed", "지나온 데까지 파는 거야?"], ["hero", "혹시 모르잖아!"]]},
    "dig_back_b": {"at": [2195, 5108], "say": [["hero", "그냥 눈이네."]]},
    "dig_stump": {"at": [2730, 4980], "find": "snow_stump", "say": [["elf", "나이테가 예순 개예요. 아직 어리네요."], ["priest", "어, 어린 겁니까?"]]},
    "dig_bucket": {"at": [3130, 4500], "find": "snow_bucket", "say": [["hero", "어? 양동이다."], ["reed", "길을 가르쳐 주진 않겠네."]]},
    "dig_empty": {"at": [3097, 4363], "say": [["hero", "여기도 그냥 눈이야."], ["reed", "너 오늘따라 손이 느리다."]]},
    "dig_rock": {"at": [3449, 4660], "find": "snow_rock_c", "say": [["reed", "이정표다!"], ["hero", "어디?"], ["reed", "……를 닮은 돌이네."]]},
    "dig_last": {"at": [3870, 4981], "say": [["priest", "여기는 제가 밟아 봤습니다! 눈입니다!"]]},
}

# --- 3. 바람이 세네 -----------------------------------------------------------------
BUMP = [4466, 4352]                                    # 모루가 쓸어 내는 볼록한 자리
AWAY = {"hero": [4556, 4348, -1, 0], "reed": [5046, 4352, 1, 0.6, 310], "elf": [4806, 4490, 1, -0.3, 310], "priest": [5292, 4350, -1, 0, 310]}
DIG = [4440, 4284, 1.38]                               # 이때 리드는 화면의 오른쪽 밖에 있습니다
REED = [5176, 4270, 1.45]                              # 리드와, 그 뒤에서 어리둥절한 토비
ALL = [4740, 4350, 1.02]                               # 넷이 한 줄로 다 보이고, 아래쪽의 안내 창이 아무도 가리지 않습니다
WIND = [
    {"go": AWAY, "view": [*DIG, 2.0], "soften": -10, "do": "sweep"},
    ["hero", "이정표가 아니네. 다행이다. ……아니, 아쉽다.", {"wait": 0.3}, [-1, 0.2]],
    {"soften": -30, "do": "pelt"},                     # 퍽. 눈뭉치가 모루의 뒤통수에서 터집니다
    {"view": [*REED, 0.8], "do": "whistle", "wait": 2.0, "firm": True},      # 돌아보니 리드가 하늘을 보고 있습니다
    ["reed", "바람이 세네.", "", [0.6, 1]],
    {"view": [*DIG, 0.7], "wait": 0.7, "firm": True},
    {"face": {"hero": [-1, 0]}, "wait": 0.45, "firm": True},
    {"face": {"hero": [-0.6, -1]}, "bubble": ["hero", "바람……?"], "wait": 1.1, "firm": True},      # 모루가 하늘을 올려다봅니다. 지음
    {"do": "pelt"},
    {"view": [*REED, 0], "do": "whistle", "wait": 0.9, "firm": True},
    ["reed", "어이쿠. 또 부네.", "", [0.6, 1]],
    {"view": [*ALL, 1.0], "go": {"hero": [4542, 4348, 1, 0]}, "face": {"priest": [-1, 0], "elf": "hero"}, "wait": 0.9, "firm": True},
    {"do": "throw"},                                   # 플레이어가 직접 던집니다. 리드가 몸을 쏙 숙이고, 뒤에 서 있던 토비의 얼굴에 퍽
    ["hero", "죄, 죄송합니다!", {"do": "startle hero"}, [1, 0]],
    {"view": [5210, 4262, 1.45, 0.9], "do": "wipe"},   # 토비가 천천히 얼굴의 눈을 닦습니다
    ["priest", "괜찮습니다. 성직자는 복수하지 않습니다.", "", [0, 1]],
    {"wait": 0.5, "firm": True},
    {"view": [5150, 4250, 1.2, 0.6], "do": "behind"},  # 등 뒤에서 제 머리만 한 눈덩이를 꺼냅니다
    ["priest", "이건 가르침입니다!", {"music": ["village_fete", -12.0, 0.0, 0.3], "soften": [0, True], "words": {"가르침": {"do": "lesson"}}}, [-1, 0]],      # 리드가 정통으로 맞고 벌러덩 넘어집니다
    {"do": "settled", "view": [*ALL, 1.2], "wait": 0.6, "firm": True},
    {"face": {"elf": [1, -0.3]}, "wait": 0.45, "firm": True},      # 에일라가 셋을 번갈아 봅니다
    {"face": {"elf": [-1, -0.4]}, "wait": 0.45, "firm": True},
    {"face": {"elf": [1, -0.8]}, "wait": 0.45, "firm": True},
    ["elf", "왜 서로 던지는 거예요? 화나셨어요?", {"go": {"elf": [4672, 4432, -1, -0.5, 190]}, "view": [4640, 4290, 1.4, 1.4]}, "hero"],
    ["hero", "아뇨! 재미있어서요. 눈싸움 안 해 보셨어요?", "", "elf"],
    ["elf", "눈은 아주 많이 봤는데, 던지는 건 처음 봐요.", "", "hero"],
    ["hero", "이렇게 꼭꼭 눌러서, 던지면 돼요.", {"words": {"이렇게": {"do": "press"}, "던지면": {"do": "toss"}}}, [1, 0]],
    {"do": "copy"},                                    # 에일라가 눈을 두 손으로 떠서, 모루가 한 대로 꼭꼭 누릅니다
    ["elf", "놓는 건 잘해요.", "", [1, 0]],
    {"view": [4840, 4280, 1.18, 0.7], "do": "loose"},  # 휙. 막 일어서던 리드가 얼굴에 맞고 도로 넘어집니다
    {"motion": {"priest": "panic"}, "do": "startle hero", "wait": 1.5, "firm": True},
    {"motion": {"priest": ""}, "go": {"priest": [4410, 4500, 1, -0.2, 330]}, "view": [5040, 4286, 1.45, 0.9], "wait": 1.3, "firm": True},
    ["reed", "……쟤는 내 편."],
    ["elf", "제가 맞혔는데요?", {"go": {"elf": [4880, 4440, 1, -0.5, 190]}, "view": [5040, 4290, 1.25, 1.0], "wait": 1.15}, "reed"],
    ["reed", "그러니까."],
    {"do": "up", "view": [4700, 4320, 0.86, 1.1]},     # 그대로 첫째 판이 시작됩니다
]

# --- 4. 한 판만 더 (모루) -------------------------------------------------------------
MEET = {      # 판이 끝난 뒤에 모여 서는 자리
    "one": {"hero": [4556, 4396, 1, 0.2], "priest": [4434, 4466, 1, -0.1], "elf": [4690, 4470, -1, -0.2], "reed": [4802, 4392, -1, 0.1]},
    "two": {"hero": [2546, 2692, 1, 0.3], "priest": [2448, 2748, 1, -0.1], "elf": [2644, 2756, -1, -0.3], "reed": [2734, 2700, -1, 0.1]},
}
ROUND = [4620, 4332, 1.22]
GAP = [4960, 3740, 0.84]                               # 숲으로 올라가는 길목. 왼쪽에 울타리와 돌무더기, 오른쪽에 건초 수레가 보이고 그 사이가 트여 있습니다
ENDS = {"one": {
    "won": [
        ["priest", "이, 이겼습니다! 제가 이긴 편이라니!", {"do": "cheer"}, [0, 1]],
        ["reed", "봐준 거야.", "", "priest"],
        ["elf", "저는 안 봐줬어요.", "", "reed"],
    ],
    "lost": [
        ["reed", "진 쪽이 설거지다.", "", "hero"],
        ["hero", "그런 말 없었잖아!", "", "reed"],
        ["reed", "지금 했잖아.", "", "hero"],
    ],
    "draw": [                                          # 넷이 모두 눈사람이 되었을 때. 지음
        ["priest", "다, 다 같이 눈사람입니다!", "", [0, 1]],
        ["reed", "비긴 쪽이 설거지다.", "", "hero"],
        ["hero", "비긴 쪽이 어느 쪽인데!", "", "reed"],
    ],
}, "two": {
    "won": [
        {"do": "wall", "wait": 0.5, "firm": True},     # 판이 끝난 줄도 모르고 아직 막고 있습니다
        ["reed", "토비한테 지다니.", "", "priest"],
        ["elf", "짐한테 진 거예요.", "", "reed"],
    ],
    "lost": [
        {"do": "flat priest", "wait": 0.9, "firm": True},      # 짐 위에 벌렁 누워 버둥거립니다
        ["priest", "짐은 멀쩡한데, 제가 안 멀쩡합니다…….", "", [1, 0]],
        {"do": "up"},
    ],
    "draw": [                                          # 지음
        ["hero", "비기면 누가 다 이긴 거야?", "", "reed"],
        ["reed", "……그건 안 정했는데.", "", "hero"],
    ],
}}
MORE = [
    {"do": "gather one", "view": [*ROUND, 1.8]},
    {"do": "verdict one"},                             # 이겼는지 졌는지에 따라 다른 말(ENDS)
    {"do": "shoulder", "soften": -14, "wait": 0.5, "firm": True},
    {"blend": ["elf"], "motion": {"elf": "sit"}, "face": {"elf": [0, 1]}, "view": [4646, 4346, 1.5, 1.4], "wait": 0.9, "firm": True},
    {"do": "cheek"},                                   # 뺨에 묻은 눈을 만져 봅니다
    ["elf", "눈은 아주 많이 봤는데, 맞아 본 건 처음이에요.", "", [0, 1]],
    ["hero", "아프셨어요?", {"do": "lower"}, "elf"],
    ["elf", "아뇨. 하나도 안 추워요.", "", "hero"],
    {"blend": ["hero"], "motion": {"hero": "sit"}, "face": {"hero": [0.4, 1]}, "do": "flat reed", "view": [*ROUND, 1.4], "wait": 1.5, "firm": True},      # 모루도 앉고, 리드는 아예 눕습니다
    ["priest", "그럼, 이제 이정표를 찾으러 갈까요?", "", [1, 0]],
    {"soften": -30, "loop": {"wind": ["wind_hush", -9.0]}, "wait": 2.4, "firm": True},      # 아무도 일어나지 않습니다
    ["hero", "……한 판만 더 하고요!", {"loop": {"wind": ""}, "soften": 0, "motion": {"hero": ""}, "do": "startle hero"}, "priest"],
    {"motion": {"elf": ""}, "blend": ["elf"], "do": "up", "music": "map", "view": [4690, 4324, 1.04, 1.1], "wait": 0.7, "firm": True},      # 다들 일어섭니다. 우스개 뒤의 한 박자
    ["reed", "여긴 다 밟았잖아. 할 거면 저 숲 너머에서 해. 새 눈이 잔뜩일걸.", {"words": {"저 숲": {"view": [*GAP, 1.5], "face": {who: [0.5, -1] for who in MEET["one"]}}}}, "hero"],      # 지음. 다음 판은 여기가 아니라는 것과 갈 곳을 함께 일러 줍니다
    {"view": [*GAP, 0.7], "wait": 1.6, "firm": True},  # 대화 창이 걷힌 뒤에도 잠깐 길을 비춥니다. 말을 바로 넘긴 사람에게도 길목까지는 가서 보입니다
    {"view": [4590, 4322, 0.92, 1.3], "wait": 1.0},
]

# --- 5. 하나쯤 남겨 둬야 ---------------------------------------------------------------
TREE = [4262, 2850]                                    # 뒤따라오던 리드의 머리에 눈을 쏟는 나무. 그늘이 땅의 그림에 구워져 있어, 옮기면 땅을 다시 그립니다(first_snow.py)
PAIR = [4092, 2930, 1.36]
WOODS = [
    {"go": {"hero": [4048, 3004, -1, 0.1], "elf": [4140, 2966, -1, 0.1, 102], "reed": [4486, 2926, -1, 0, 102], "priest": [4588, 2990, -1, 0, 102]}, "stride": 0.34, "view": [*PAIR, 4.4], "soften": -8},      # 나란히 걸으며 말합니다
    ["hero", "에일라 님은 수도에 뭐 하러 가세요?"],
    ["elf", "음……. 그건 다음에 만나면 얘기해 드릴게요."],
    ["hero", "지금 하시면 안 돼요?", {"still": True}, "elf"],
    {"wait": 0.5, "firm": True},
    ["elf", "하나쯤 남겨 둬야, 다음이 있잖아요.", {"soften": -14}, "hero"],      # 갈림길에서 모루가 그대로 돌려주는 말
    {"soften": -30, "loop": {"wind": ["wind_hush", -9.0]}, "wait": 1.5, "firm": True},
    {"go": {"reed": [4266, 2918, -1, 0, 100], "priest": [4396, 2982, -1, 0, 104]}, "view": [4214, 2836, 0.98, 2.2], "face": {"hero": [-1, 0.1], "elf": [-1, 0.1]}, "wait": 1.4, "firm": True},      # 앞의 둘은 다시 앞을 보고, 뒤의 둘이 나무 밑으로 걸어 들어옵니다
    {"do": "dump"},                                    # 푹
    ["reed", "……나무도 던지네.", {"view": [4226, 2868, 1.2, 0.7], "soften": 0, "loop": {"wind": ""}}, [-0.3, 1]],      # 지음
    ["priest", "잔뜩 이고 있습니다. 밑을 지날 땐 조심하십시오!", {"words": {"밑을": {"view": [4420, 2790, 0.86, 1.6]}}}, "reed"],      # 지음. 둘레의 나무들도 눈을 잔뜩 이고 있습니다
]

# --- 6. 둘째 판 ---------------------------------------------------------------------


def duel(x, y):
    """모루(왼쪽)와 눈뭉치를 든 사람(오른쪽)이 마주 선 구도. 둘째 판 앞과 마지막 판 앞에서 같은 말을 주고받으므로, 자리와 크기를 똑같이 맞춥니다."""
    return [x - 66, y, 1, 0.1], [x + 66, y, -1, 0.1], [x, y - 74, 1.5]


MORU, ACROSS, FACING = duel(2768, 3104)                # 허물어진 돌담의 앞
FOLD = [
    {"go": {"hero": MORU, "reed": [*ACROSS, 250], "elf": [2944, 3062, -1, 0.1, 250], "priest": [3050, 3128, -1, 0, 250]}, "stride": 0.8, "view": [3040, 2950, 0.86, 1.9], "soften": -8, "wait": 1.7, "firm": True},
    {"view": [2270, 2990, 0.76, 2.6], "wait": 3.0, "firm": True},      # 허물어진 돌담과, 눈을 잔뜩 인 나무들
    {"view": [*FACING, 1.7], "do": "ball reed", "wait": 1.3, "firm": True},      # 리드가 벌써 눈을 뭉칩니다
    ["reed", "이번 판 이긴 편이 다 이긴 거다.", "", "hero"],
    ["hero", "그런 게 어딨어!", {"do": "startle hero"}, "reed"],
    ["reed", "여기 있지.", "", "hero"],
    {"go": {"reed": [2742, 3178, -1, 0.3, 340], "elf": [2810, 3212, -1, 0.2, 340]}, "music": ["village_fete", -12.0, 0.0, 0.3], "soften": [0, True], "wait": 0.34, "firm": True},      # 모루를 뚫고 지나가지 않게 앞으로 돌아 나갑니다
    {"go": {"reed": [2380, 3060, 1, 0, 340], "elf": [2330, 3250, 1, 0, 340], "priest": [*ACROSS, 210]}, "face": {"hero": "reed"}, "wait": 1.1, "firm": True},
    ["priest", "모루 님. 저는 못 던지지만, 맞는 건 자신 있습니다!", {"face": {"hero": "priest"}}, "hero"],
    ["hero", "네?", "", "priest"],
    ["priest", "이 짐은 눈뭉치 백 개도 막습니다! 부르시면 달려가겠습니다!", {"do": "wall"}, [1, 0]],      # 짐을 상대 쪽으로 돌려 대고 버팁니다
    {"view": [2520, 3050, 0.86, 1.1], "motion": {"priest": ""}, "face": {"priest": "hero", "hero": [-1, 0]}, "wait": 0.6, "firm": True},
]

# --- 7. 한 판만 더 (토비) -------------------------------------------------------------
CLUMP = [2592, 2620, 1.22]                             # 허물어진 우리 위쪽의 너른 눈밭
AHEAD = {"reed": [2890, 2548, 1, -0.3], "elf": [2812, 2514, 1, -0.3], "hero": [2736, 2582, 1, -0.3]}      # 위로 올라가는 비탈 쪽
RISE = [3620, 2200, 0.82]                              # 큰 나무의 빈터로 올라가는 비탈. 왼쪽 벼랑의 끝과 오른쪽 벼랑 사이가 트여 있고, 나무와 수도는 아직 보이지 않습니다
SIDES = [2806, 2580, 1.18]                             # 왼쪽에 남은 토비와, 가운데에서 등을 보이고 걷는 셋. 오른쪽은 토비의 초상화가 섭니다
MORE2 = [
    {"do": "decline"},                                 # 해가 기울어 그림자가 길게 눕습니다
    {"do": "gather two", "view": [*CLUMP, 1.8]},
    {"do": "verdict two"},
    {"motion": {"priest": ""}, "soften": -14, "wait": 0.5, "firm": True},
    ["reed", "자, 이제 진짜 이정표 찾자. 해 떨어지겠다.", "", [1, -0.5]],
    ["hero", "……응.", "", [1, -0.4]],
    {"go": {who: [*spot, 150] for who, spot in AHEAD.items()}, "stride": 0.5, "face": {"priest": [1, -0.5]}, "soften": -30, "loop": {"wind": ["wind_hush", -9.0]}, "view": [*SIDES, 2.4], "wait": 2.2, "firm": True},      # 토비만 걷지 않습니다
    ["priest", "저…….", {"face": {who: [1, -0.6] for who in AHEAD}}, [1, -0.4]],
    {"do": "turn", "wait": 1.0, "firm": True},         # 셋이 한꺼번에 돌아봅니다
    ["priest", "한 판만, 더 하면 안 되겠습니까?", {"motion": {"priest": "bless"}, "view": [2768, 2604, 1.3, 1.1]}, [1, -0.3]],
    ["reed", "네가 그 말을 할 줄은 몰랐다.", {"view": [2790, 2580, 1.34, 1.0]}, "priest"],
    ["priest", "딱 한 판만입니다!", {"motion": {"priest": ""}, "do": "startle priest", "view": [2806, 2584, 1.15, 0.8], "loop": {"wind": ""}, "music": "map", "soften": 0}, [1, -0.3]],
    {"go": {"priest": [2634, 2646, 1, -0.4, 300]}, "view": [2850, 2568, 1.02, 1.8], "wait": 0.85, "firm": True},      # 냉큼 따라붙습니다
    {"face": {who: [1, -0.5] for who in AHEAD}, "wait": 0.5, "firm": True},
    ["elf", "그럼, 저 위로 가요. 높은 데는 해가 늦게 지거든요.", {"words": {"저 위로": {"view": [*RISE, 1.7], "face": {"elf": [1, -0.6], "priest": [1, -0.5]}}}}, "priest"],      # 지음. 하루가 끝나지 않았으면 하는 사람이 여기도 있습니다
    {"view": [*RISE, 0.7], "wait": 1.6, "firm": True},
    {"view": [2780, 2530, 0.92, 1.3], "wait": 1.0},
]

# --- 8. 한 판만 더 (에일라) ------------------------------------------------------------
LEDGE = {"priest": [5238, 1212, 0, -1], "elf": [5330, 1226, 0, -1], "hero": [5424, 1202, 0, -1], "reed": [5516, 1216, 0, -1]}      # 벼랑 끝에 나란히. 에일라가 떠나면 셋 사이에 빈자리가 남습니다
FAR = [5400, 930, 0.86]                                # 넷의 등과 그 너머의 초록 평야, 수도
DRIFT = [5160, 1582, -0.7, -0.7]                       # 높은 눈더미(first_snow.py 의 셋째 판)의 오른쪽 앞. 파묻힌 화살표의 끝이 손 닿는 데에 있습니다
STILL = [5310, 1290, 1.0]                             # 에일라의 손과 셋의 등이 한 화면에 들어옵니다
LEFT, RIGHT, AGAIN = duel(5300, 1640)                  # 둘째 판 앞과 같은 구도
MORE3 = [
    {"go": {who: [*spot, 300] for who, spot in LEDGE.items()}, "stride": 1.0, "view": [4560, 1300, 0.78, 2.4], "soften": -10, "wait": 1.8, "firm": True},      # 숲을 나섭니다
    {"view": [4650, 880, 0.78, 2.0], "wait": 2.4, "firm": True},      # 산더미 같은 눈을 인 나무를 올려다봅니다
    {"view": [*FAR, 3.4], "soften": -16, "wait": 3.8, "firm": True},      # 그 너머로 초록 평야와 수도
    ["priest", "……수도입니다.", {"face": {who: [0, -1] for who in LEDGE}}, [0, -1]],
    ["hero", "생각보다, 가깝네요.", {"face": {"priest": [0, -1]}}, [0, -1]],
    {"soften": -30, "loop": {"wind": ["wind_hush", -9.0]}, "wait": 1.6, "firm": True},      # 아무도 대답하지 않습니다
    {"face": {"elf": [1, 0]}, "wait": 1.2, "firm": True},      # 에일라가 모루를 봅니다
    {"go": {"elf": [*DRIFT, 170]}, "view": [5430, 810, 0.86, 3.6], "wait": 2.6, "firm": True},      # 셋은 먼 데만 봅니다. 에일라가 화면 밖으로 걸어 나갑니다
    {"do": "scoop", "wait": 0.9, "firm": True},        # 눈을 뜨는 소리부터 들립니다
    {"view": [*STILL, 1.8], "wait": 2.0, "firm": True},
    {"do": "find"},                                    # 이정표를 먼저 찾고도, 말하지 않습니다
    ["elf", "한 판만 더 해요.", {"face": {who: [0, -1] for who in ("hero", "priest", "reed")}, "words": {"더": {"face": {who: "elf" for who in ("hero", "priest", "reed")}}}}, "hero"],
    ["hero", "네?", "", "elf"],
    {"go": {"elf": [*RIGHT, 210], "hero": LEFT, "reed": [5476, 1598, -1, 0.1, 250], "priest": [5158, 1604, 1, 0.2, 230]}, "stride": 0.85, "view": [*AGAIN, 1.8], "wait": 1.25, "firm": True},
    {"do": "hold elf", "wait": 0.75, "firm": True},
    ["elf", "이번 판 이긴 편이, 다 이긴 거예요.", "", [-1, 0.6]],
    ["hero", "그런 게 어딨어요!", {"do": "startle hero"}, "elf"],
    ["elf", "여기 있죠.", "", [-1, 0.6]],
    {"face": {"reed": [-1, 0.5]}, "wait": 0.5, "firm": True},
    {"motion": {"reed": "laugh"}, "view": [5450, 1540, 1.35, 0.8], "music": ["village_fete", -12.0, 0.0, 0.3], "soften": [0, True], "loop": {"wind": ""}, "wait": 2.3, "firm": True},      # 리드가 웃음을 터뜨립니다
    {"go": {"hero": [4700, 1700, 1, 0], "priest": [4680, 1850, 1, -0.1, 340]}, "stride": 1.0, "view": [5000, 1600, 0.84, 1.5], "wait": 1.9, "firm": True},
]


# --- 갈 곳을 모르고 서 있을 때 ---------------------------------------------------------
# 눈이 길을 다 덮어서, 첫 판 뒤에 어디로 갈지 몰라 멈춘 사람이 있었습니다(기획자, 2027-01-01). 이야기가 12초 동안 나아가지 않으면 그 자리에서 보이는 것으로 갈 쪽을 일러 줍니다.
# 자리마다 둘이 번갈아 나오니, 하나만 듣고도 갈 수 있게 적습니다. 그 자리 안의 어디에 서 있어도 맞는 말이어야 합니다("보이지?"는 구석에 서면 거짓이 됨)
# 시험(tests/first_snow.gd 의 stuck)이 말에 적힌 쪽(오른쪽, 왼쪽, 위, 올라가)과 수레만 믿고 걸어 봅니다. 말은 모두 지음
# 아래의 여덟 자리는 겹치지 않고, 걸을 수 있는 데를 빈틈없이 덮습니다. 지나온 데로 도로 내려간 사람도 그 자리의 말을 듣습니다
SLOPE = [0, 3650, 3700, 5600]                          # 들어선 데부터 하얀 비탈까지. 첫 판 뒤에 남은 눈을 파러 되돌아온 사람
FIELD = [3700, 3650, 7000, 5600]                       # 첫 판을 한 눈밭
PINES = [3580, 2700, 7000, 3650]                       # 숲길
DALE = [0, 1500, 3580, 3650]                           # 허물어진 양 우리와 비탈의 밑
CREST = [3580, 1500, 4300, 2700]                       # 비탈을 거의 다 오른 데
GLADE = [4300, 0, 7000, 2700]                          # 큰 나무의 빈터
BRINK = [1100, 0, 4300, 1500]                          # 벼랑을 따라 호수로 가는 길
NOTCH = [0, 0, 1100, 1500]                             # 그 끝의 고개


def hint(after, until, who, text, area=None, wait=12):
    """after 가 끝난 뒤 until 이 끝나기 전까지(없으면 줄곧), area 안에 서 있을 때의 귀띔 하나."""
    return {"wait": wait, "after": after} | ({"until": until} if until else {}) | ({"in": area} if area else {}) | {"say": [[who, text]]}


NUDGES = [
    hint("first", "signpost", "reed", "서 있으면 발 시려. 오른쪽 눈밭으로 가 보자."),
    hint("first", "signpost", "elf", "저기 오른쪽에, 아무도 안 밟은 눈이 있어요."),
    hint("signpost", "wind", "priest", "저 앞에도 볼록한 데가 있습니다! 오른쪽입니다!"),
    hint("signpost", "wind", "reed", "여긴 없나 보네. 오른쪽으로 더 가 보자."),
    hint("more1", None, "reed", "그쪽은 온 길이잖아. 오른쪽이야, 오른쪽.", SLOPE),
    hint("more1", "fork", "elf", "아까 눈싸움한 데로 가요. 오른쪽이에요.", SLOPE),
    hint("more1", None, "reed", "저 위, 울타리랑 건초 수레 사이로 올라가면 돼.", FIELD),
    hint("more1", "fork", "elf", "수레 왼쪽이 트여 있어요. 저 위로 올라가 봐요.", FIELD),
    hint("more1", "woods", "elf", "왼쪽 위로 숲길이 트여 있어요.", PINES),
    hint("more1", "woods", "reed", "왼쪽 위가 트였네. 저 나무들 사이로 가자.", PINES),
    hint("woods", "more2", "reed", "왼쪽으로 쭉 가자. 혼자 선 나무 있는 쪽.", PINES),
    hint("woods", "more2", "elf", "왼쪽으로 더 가면, 돌담이 나와요.", PINES),
    hint("more2", None, "reed", "비탈은 왼쪽 위야. 이 숲은 아까 지나왔잖아.", PINES),
    hint("more2", "fork", "elf", "오른쪽 비탈로 올라가요. 해가 지기 전에요.", DALE),
    hint("fork", None, "reed", "도로 내려왔네. 오른쪽 비탈로 올라가자.", DALE),
    hint("more2", "more3", "priest", "오른쪽 위 비탈입니다! 딱 한 판 하러 가시지요!", DALE),
    hint("more2", "more3", "elf", "이 비탈만 올라가면 돼요.", CREST),
]


def _person(name):
    """한 사람의 하루: 함께 걷다가, 저녁에는 불 둘레에 앉고, 아침에 다시 함께 걷습니다."""
    return [{"id": name, "party": True, "until": "camp"}, *camp.SEATS[name], {"id": name, "party": True, "after": "leave"}]


ELF = [{"id": "elf", "party": True, "until": "fork"}, part.GONE]      # 갈림길에서 떠납니다


TOWN = {
    "chapter": NAME, "stage": NAME, "bare": True,
    "mounds": MOUNDS, "bump": BUMP, "tree": TREE, "meet": MEET, "ends": ENDS,
    "folk": [*_person("reed"), *ELF, *_person("priest"), *part.SEATS],
    "states": [{"after": "wind", "until": "more1", "music": ["village_fete", -12.0, 0.0]}, {"after": "fold", "until": "more2", "music": ["village_fete", -12.0, 0.0]}, {"after": "more3", "until": "tree", "music": ["village_fete", -12.0, 0.0]}, *STATES, *part.STATES, *camp.STATES],      # 눈싸움의 곡은 판의 앞에서 시작해, 판이 끝나고 다시 걸을 때까지 흐릅니다
    "looks": [{"id": name, "at": row["at"], "do": "눈 파 보기", "up": 74, "reach": 104, "glint": True, "after": "signpost", "until": name, "talk": row["say"]} for name, row in MOUNDS.items()] + camp.LOOKS,
    "scenes": [
        {"id": "first", "in": [1240, 4700, 2200, 5480], "start": [1040, 5400], "talk": FIRST},
        {"id": "signpost", "in": [2300, 4200, 3400, 5340], "start": [2110, 4990], "talk": SIGNPOST},
        {"id": "wind", "in": [4200, 3650, 5560, 5160], "start": [3960, 4440], "sides": {"elf": "left"}, "talk": WIND},      # 오른쪽에는 리드가 넘어져 있습니다
        {"id": "more1", "open": True, "after": "one", "start": MEET["one"]["hero"][:2], "talk": MORE},
        {"id": "woods", "in": [3880, 2700, 4560, 3260], "after": "more1", "start": [4690, 3020], "talk": WOODS},
        {"id": "fold", "in": [2300, 2360, 3580, 3720], "after": "woods", "start": [3700, 3050], "talk": FOLD},      # 동쪽 벽에 붙어 곧장 비탈을 오르는 사람도 걸리게 넓습니다
        {"id": "more2", "open": True, "after": ["fold", "two"], "start": MEET["two"]["hero"][:2], "talk": MORE2},
        {"id": "more3", "in": [3600, 1100, 4700, 2420], "after": "more2", "start": [3500, 2320], "sides": {"priest": "left"}, "talk": MORE3},      # 비탈을 다 올라 빈터로 들어서자마자 시작합니다. 둘레로 돌아 북쪽 길로 가지 못하게 빈터의 서쪽 절반을 모두 덮습니다
        LAST, *part.FAREWELL, *camp.EVENING, *part.BEACON, *camp.NIGHT,
    ],
    "bounds": [{"in": [0, 0, 7000, 5540], "say": [["priest", "그쪽은…… 갑옷들이 있는 데입니다."]]}, *part.BOUNDS, *camp.BOUNDS],      # 처음 것은 들어온 쪽(남쪽 끝). 지은 말(초안)
    "nudges": NUDGES + part.NUDGES + camp.NUDGES,
}
if camp.CAMP:
    TOWN["camp"] = camp.CAMP
DATA = {"town": TOWN}
