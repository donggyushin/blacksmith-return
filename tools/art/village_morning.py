"""첫 마을의 셋째 날 아침(기획서 4.7.4, 대본 10). 밤새 망치 소리가 난 다음 날입니다. 쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있고, 표로 적을 수 없는 일은 game/scripts/world/village_morning.gd 에 있습니다.

고친 뒤에는 땅을 다시 그리지 않고 표만 다시 씁니다: village.py 의 --tell
대본의 말은 글자 그대로 둡니다. 대본에 없어 지은 짧은 말은 "지음" 이라고 적었습니다.
"""

# 그날 아침에 달라져 있는 물건들. 화덕에는 불이 있고, 물레방아는 돌고, 모루는 닦여 있고, 그네의 사슬은 이어져 있고, 숟가락 더미는 치웠습니다
TRADE = {"smithy": "smithy_awake", "smithy_posts": "smithy_awake_posts", "waterwheel": "waterwheel_clean", "anvil": "anvil_clean", "swing_broken": "swing", "spoons_heap": None}

SMITH = [2756, 2616]                    # 모루(2690, 2632)의 동쪽. 여기서 서쪽을 보고 치면 망치가 모루에 닿습니다
LINE = {"innkeeper": [2594, 2664], "baker": [2500, 2694], "merchant": [2404, 2714], "villager_line": [2308, 2712], "bandit_line": [2206, 2698], "pot_line": [2100, 2680]}      # 앞에서부터 줄 선 차례
WALL = [2682, 2536]                     # 빈 걸이(열두 번째) 앞
SWING = [3850, 2080]                    # 그네(3850, 2060)에 앉은 자리. 몸은 village_morning.gd 가 널에 맞춰 띄웁니다
NORTH = [5500, 400]
GATE = {"elf": [5418, 752], "priest": [5566, 790]}      # 북쪽 길목에서 기다리는 자리

# 줄의 맨 앞. 물이 새는 주전자를 세 해 만에 꺼냅니다
KETTLE = [
    {"go": {"hero": [2560, 2766, 0.5, -1, 180], "reed": [2462, 2790, 0.6, -1, 180]}, "view": [2630, 2552, 1.06, 1.1], "hour": ["morning", 1.5], "wait": 1.2},
    {"motion": {"smith": ""}, "wait": 0.5},
    ["innkeeper", "……저기, 이거. 물이 좀 새는데.", {"motion": {"innkeeper": "offer"}, "sound": ["cloth_wipe", -10], "wait": 1.0}, "smith"],
    ["smith", "언제부터.", "", "innkeeper"],
    ["innkeeper", "세 해 됐지.", "", "smith"],
    {"wait": 1.1, "firm": True},
    ["smith", "……왜 이제 가져왔어.", "", "innkeeper"],
    ["innkeeper", "숟가락 사느라 바빴지 뭐.", "", "smith"],
    {"face": {"smith": [0.8, -1]}, "wait": 1.3, "firm": True},      # 고개를 돌립니다
    ["smith", "……숟가락은 이제 그만 사도 돼.", "", [0.8, -1]],
    {"face": {"smith": [-1, 0]}, "motion": {"smith": "work", "innkeeper": ""}, "wait": 2.9, "firm": True},      # 깡, 깡
]
EAR = [
    ["kid", "할아버지, 번개 귀도 고칠 수 있어요?", {"motion": {"kid": "", "smith": ""}, "view": [2730, 2610, 1.2, 0.8]}, "smith"],
    ["smith", "쇠로 하면 무거울 텐데.", "", "kid"],
    ["kid", "번개는 힘세요!", {"leap": ["kid"]}, "smith"],
    {"do": "ear"},                      # 땅.
    {"leap": ["kid"], "wait": 0.5},
]
ASH = [
    ["bandit_line", "숯…… 배달이요.", {"view": [2440, 2600, 1, 0.8]}, "smith"],
    {"motion": {"smith": ""}, "wait": 0.9, "firm": True},
    ["smith", "……이건 재다.", "", "bandit_line"],
    {"motion": {"smith": "work"}, "wait": 0.9, "firm": True},
    ["pot_line", "……내일 다시 올게요.", "", "bandit_line"],
]
# 숫돌을 받습니다. 들꽃 고개의 첫 저녁에 모루가 리드의 칼을 가는 데로 이어지고(대본 round-2026-12-29-north/SCRIPT.md 의 6), 대장장이가 귓속말로 무엇이라 했는지는 그때 나옵니다. 숫돌을 준 것은 기획자가 정했고, 말은 지음
LAST = [
    {"motion": {"smith": ""}, "go": {"hero": [2826, 2636, -1, -0.2, 170]}, "view": [2726, 2596, 1.25, 1.0], "still": True},      # 줄 선 사람들에게 가리지 않게 대장장이의 곁으로
    {"wait": 0.4},
    ["smith", "가는 거냐.", "", "hero"],
    ["hero", "네. 북쪽으로요.", "", "smith"],
    {"do": "stone"},
    ["smith", "숫돌이다. 가져가.", "", "hero"],
    ["hero", "어…… 제 칼은 어젯밤에 갈아 주셨잖아요.", "", "smith"],
    {"wait": 0.5},
    {"bubble": ["smith", "(소곤소곤)"], "wait": 1.7, "firm": True},
    {"face": {"hero": "reed"}, "wait": 0.9, "firm": True},
    ["reed", "……뭐라셔?", "", "hero"],
    ["hero", "비밀이래.", "", "reed"],
    {"face": {"hero": "smith"}, "wait": 0.8, "firm": True},
    ["smith", "시끄러웠냐.", "", "hero"],
    ["hero", "아뇨. 하나도요.", "", "smith"],
    {"wait": 1.2, "firm": True},
    {"face": {"smith": [-1, 0]}, "motion": {"smith": "work"}, "wait": 2.75, "firm": True},      # 깡. 깡.
    {"go": {"elf": [*GATE["elf"], 0.3, 1, 230], "priest": [*GATE["priest"], -0.3, 1, 230]}, "view": [3150, 1545, 0.262, 10.5], "hour": ["noon", 8.0], "music": ["echoes_of_home", -6.5, 5.6, 4.0], "wait": 10.5, "firm": True},      # 연기 오르는 굴뚝들과 온 마을. 언덕의 풍차까지 들어오는 가장 먼 크기입니다. 그동안 에일라와 토비가 북쪽 길목으로 갑니다
    {"wait": 3.2},
]
# 북쪽 길목에서 넷이 모여 떠납니다(지음). 말을 마치면 에일라와 토비가 먼저 길을 오르고, 주인공은 뒤따라 나갑니다
AHEAD = {"elf": [[5452, 560], [5450, 372, 9999]], "priest": [[5520, 560], [5556, 384, 9999]]}
START = [
    {"go": {"hero": [5486, 888, 0, -1, 170], "reed": [5362, 890, 0.7, -1, 170]}, "view": [5474, 800, 1.2, 1.0], "wait": 0.7},
    ["priest", "이번엔 제가 먼저 왔어요!", {"leap": ["priest"]}, "hero"],
    ["elf", "제가 깨웠어요.", "", "hero"],
    ["priest", "……에일라 님.", "", "elf"],
    ["reed", "다 모였네. 가자.", "", "hero"],
    ["hero", "응. 호수까지!", "", [0, -1]],
]
GONE = [[*LINE["bandit_line"], 0.4], [1980, 2420], [1990, 1800], [2700, 1700], [3700, 1800], [4400, 2500], [5450, 2700, 9999]]      # 재를 도로 지고 숯가마로 돌아가는 길

MORNING = {"trade": TRADE, "exits": [{"at": NORTH, "near": 140, "to": "flower_pass", "after": "gate"}], "town": {
    "chapter": "village", "bare": True, "stage": "village_morning",
    "states": [{"after": "chimney", "hour": ["morning"]}, {"after": "kettle", "hour": ["morning"]}, {"after": "last", "hour": ["noon"], "music": ["echoes_of_home", -6.5, 5.6]}],
    "folk": [
        {"id": "reed", "follow": 0},
        {"id": "reed", "at": WALL, "face": [0, -1], "after": "kettle", "until": "hook"},
        {"id": "reed", "follow": 0, "after": "last"},
        {"id": "smith", "who": "smith_apron", "at": SMITH, "face": [-1, 0], "motion": "work", "still": True, "reach": 150, "again": "줄 서라."},                      # 지음
        {"id": "smith", "who": "smith_apron", "at": SMITH, "face": [-1, 0], "motion": "work", "still": True, "reach": 150, "after": "last", "again": "……조심히 가라."},      # 지음
        {"id": "innkeeper", "at": LINE["innkeeper"], "face": [1, -0.2], "motion": "hide"},
        {"id": "innkeeper", "at": LINE["innkeeper"], "face": [1, -0.2], "after": "kettle", "again": "숟가락이 벌써 한 통인데. 저걸 다 어쩐담."},                       # 지음
        {"id": "baker", "at": LINE["baker"], "face": [1, -0.2], "motion": "hide", "again": "쉿. 저 영감님, 깜짝 놀랄 거예요."},                                      # 지음
        {"id": "merchant", "at": LINE["merchant"], "face": [1, 0], "motion": "hide", "again": "저울이 요즘 너무 후해서요. 제가 손해예요."},                         # 지음
        {"id": "villager_line", "who": "villager_b", "at": LINE["villager_line"], "face": [1, 0], "motion": "hide", "again": "이 냄비요? 바닥이…… 조금 없어요."},      # 지음
        {"id": "bandit_line", "who": "porter", "at": LINE["bandit_line"], "face": [1, 0], "again": "저희도 줄 서도 된대요."},                                      # 지음
        {"id": "bandit_line", "who": "porter", "stroll": GONE, "pace": 88, "after": "ash", "again": "이번엔 진짜 숯일 거예요."},                                  # 지음
        {"id": "pot_line", "who": "porter_pot", "at": LINE["pot_line"], "face": [1, 0], "again": "쉿. 지금 착하게 서 있는 중이다."},                                # 지음
        {"id": "pot_line", "who": "porter_pot", "stroll": [[*LINE["pot_line"], 0.0]] + GONE[1:-1] + [[5350, 2740, 9999]], "pace": 88, "after": "ash", "again": "……내일 다시 올게요."},
        {"id": "kid", "who": "kid_horse", "at": [2806, 2724], "face": [-1, -0.6], "motion": "play", "again": "번개도 줄 섰어요!"},                                  # 지음
        {"id": "kid", "who": "kid_horse", "at": [2806, 2724], "face": [-1, 0], "motion": "play", "after": "ear", "again": "번개, 이제 제 말 다 들려요!"},            # 지음
        {"id": "granny", "who": "granny_comb", "at": [2010, 2500], "face": [1, 0.3], "again": "시끄러워서 좋네."},
        {"id": "elf", "at": SWING, "face": [0, 1], "motion": "swing", "still": True, "reach": 140, "again": "다시 움직여요. 그냥 앉아 있는 것보다 훨씬 좋네요."},
        {"id": "elf", "at": GATE["elf"], "face": [0.3, 1], "after": "last"},
        {"id": "elf", "stroll": [[*GATE["elf"], 0.1]] + AHEAD["elf"], "pace": 150, "after": "gate", "again": "북쪽은 이쪽이에요."},                                    # 지음
        {"id": "priest", "at": [3372, 1632], "face": [0.4, 1], "again": "침대가…… 저를 놓아주지 않았습니다."},
        {"id": "priest", "at": GATE["priest"], "face": [-0.3, 1], "after": "last"},
        {"id": "priest", "stroll": [[*GATE["priest"], 0.5]] + AHEAD["priest"], "pace": 150, "after": "gate", "again": "저…… 정말 걸어서 가는 거죠?"},                 # 지음
        {"id": "villager_well", "who": "villager_a", "at": [4610, 2090], "face": [-1, 0], "again": "고리, 새로 달았어요. 이제 막 올려도 돼요!"},                    # 지음
    ],
    "scenes": [
        {"id": "chimney", "in": [2300, 1500, 3200, 2000], "how": "bubble", "talk": [["hero", "리드, 저기 봐! 굴뚝!", {"hour": ["morning", 6.0]}], ["reed", "귀로도 들려. 어젯밤부터 쭉."]]},      # 지음
        {"id": "kettle", "in": [2400, 2480, 3060, 2950], "talk": KETTLE},
        {"id": "ear", "with": "kid", "after": "kettle", "talk": EAR},
        {"id": "ash", "with": "bandit_line", "after": "kettle", "talk": ASH},
        {"id": "hook", "with": "reed", "after": "kettle", "until": "last", "talk": [
            {"go": {"reed": [*WALL, 0, -1, 200]}, "view": [2640, 2462, 1.35, 0.9], "still": True},
            ["reed", "저기 하나 비었네. ……보기 좋다.", "", [0, -1]]]},
        {"id": "last", "with": "smith", "after": ["kettle", "ear"], "talk": LAST},
        {"id": "gate", "in": [5230, 700, 5760, 960], "after": "last", "talk": START},
    ],
    "bounds": [
        {"edge": [5480, 640, 330], "until": "last", "say": [["reed", "영감님한테 인사는 하고 가야지."]]},                                                          # 지음
        {"edge": [200, 1760, 330], "say": [["reed", "거긴 우리가 온 길이잖아."]]},                                                                            # 이 줄과 다음 줄은 이튿날의 말을 함께 씁니다
        {"edge": [5980, 2930, 400], "say": [["reed", "거긴 뒷산이야. 볼일 없어."]]},
    ],
    "nudges": [
        {"wait": 22, "until": "kettle", "say": [["reed", "대장간 쪽이 시끌시끌한데. 가 보자."]]},                                                                 # 지음
        {"wait": 26, "after": "kettle", "until": "ear", "say": [["kid", "할아버지! 번개 차례는 언제 와요?"]]},                                                    # 지음
        {"wait": 26, "after": ["kettle", "ear"], "until": "last", "say": [["reed", "영감님한테 인사는 하고 가자."]]},                                             # 지음
        {"wait": 26, "after": "last", "say": [["reed", "얼어붙은 호수는 북쪽 길이랬지."]]},                                                                    # 지음
    ],
}}
