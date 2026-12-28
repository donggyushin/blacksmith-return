"""첫 마을에서 벌어지는 낮의 이야기(기획서 4.7.4, 대본은 그림 폴더의 round-2026-12-29-village/SCRIPT.md). 쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있습니다.

첫날 늦은 오후 ARRIVAL, 이튿날 낮 DAY, 셋째 날 아침 MORNING. 고친 뒤에는 땅을 다시 그리지 않고 표만 다시 씁니다: village.py 의 --tell
대본의 ★ 는 글자 그대로 둡니다.
"""

# --- 첫날, 늦은 오후 ----------------------------------------------------------
HOUSES = ("bakery", "inn", "mill", "west", "field", "east", "hill", "south", "corner")      # 사람이 사는 집들
CLOSED = [["*", "shut", True], ["*", "light", 0]]                   # 마을이 문을 닫은 모습
# 알아봄: 저녁을 알리던 마을이, 붉은 천을 보고 하나씩 문을 닫습니다
MEET = [
    {"go": {"hero": [3230, 1706, 1, -0.3, 190], "elf": [3140, 1640, 1, 0, 190], "priest": [3128, 1764, 1, -0.2, 190], "reed": [3022, 1720, 1, 0, 150]}, "view": [3330, 1650, 1, 1.0], "wait": 0.9},
    ["innkeeper", "저녁이에요! 식기 전에들 와요!", "", [0, 1]],
    ["innkeeper", "어머, 손님이다! 네 분이요? 방 있어요. 침대도 푹신하고…….", {"motion": {"innkeeper": ""}, "leap": ["innkeeper"], "face": {"granny": "hero"}}, "hero"],
    ["granny", "……그 붉은 천.", {"music": "", "view": [3030, 1628, 1.9, 0], "face": {"hero": "granny"}}, "reed"],
    ["granny", "그날 밤, 우리 집에 들어온 놈들이 다 그걸 두르고 있었어.", {"view": [3390, 1662, 1.45, 0]}, "reed"],
    {"wait": 0.35},
    {"view": [3480, 1200, 1.15, 0], "wait": 0.16},                  # 탁
    {"homes": [["inn", "shut", True, 1]], "sound": "shutter_close", "wait": 0.46},
    {"view": [5390, 1800, 1.0, 0], "wait": 0.14},                   # 탁
    {"homes": [["east", "shut", True]], "sound": "shutter_close", "wait": 0.46},
    {"homes": [["bakery", "door", True]], "dress": {"baker": "baker_kid"}, "hide": ["kid"], "put": {"baker": [2606, 1586, -0.7, -1]}, "go": {"baker": [2544, 1512, 0, -1, 200]}, "view": [2560, 1470, 1.3, 0], "wait": 0.52},
    {"hide": ["baker"], "homes": [["bakery", "door", False], ["bakery", "light", 0]], "sound": "door_shut", "wait": 0.5},      # 탁
    {"homes": [[name, *row] for name in ("bakery", "east", "west", "field", "hill", "south", "corner", "mill") for row in (["shut", True], ["light", 0])] + [["inn", "door", False], ["inn", "shut", True, 2], ["inn", "shut", True, 3], ["inn", "shut", True, 4]],
     "hide": ["villager_a", "villager_b"], "view": [3290, 1590, 0.72, 0], "wait": 0.5},
    {"homes": CLOSED, "sound": ["shutter_close", -7], "go": {"innkeeper": [3488, 1562, -0.6, 1, 80]}, "wait": 1.3, "firm": True},      # 넷만 남았습니다
    ["priest", "저, 저기, 뭔가 오해가…….", {"view": [3270, 1652, 1, 0.8]}, "granny"],
    ["reed", "오해 아니야.", "", "priest"],
    {"go": {"reed": [3318, 1752, 1, -0.1, 150]}, "still": True},
    ["reed", "……맞아요. 저도 그날 여기 있었어요. 이 집 저 집 물건, 제가 들고 나갔어요.", {"motion": {"reed": "bow"}, "wait": 0.6}, "granny"],
    {"wait": 1.4, "firm": True},                                    # 아무도 대답하지 않습니다
    ["reed", "들었지? 난 밖에서 잘게. 별 보면서.", {"motion": {"reed": "-bow"}, "wait": 0.95}, "hero"],
    {"go": {"reed": [2640, 1762, -1, 0, 165]}, "loop": {"wind": ["wind_hush", -11]}, "face": {"hero": [-1, 0.1], "elf": [-1, 0.2], "priest": [-1, 0]}, "view": [2990, 1690, 1, 3.0], "wait": 2.9},
]
# 장부를 소리 내어 읽자, 빵집 막내가 문을 박차고 나옵니다. 그 뒤에 창이 하나씩 다시 열립니다
THUNDER = [
    {"read": "bell"}, {"read": "comb"}, {"read": "horse"},
    {"read": "", "put": {"hero": [2790, 1702, -1, 0], "elf": [2872, 1640, -1, 0.1], "priest": [2930, 1758, -1, -0.1], "reed": [2262, 1722, -1, 0], "kid": [2542, 1516, 0, 1]},
     "homes": [["bakery", "door", True]], "sound": ["door_shut", 3], "shake": 5, "view": [2510, 1640, 0.9, 0], "wait": 0.3},
    ["kid", "번개! 번개 거기 있어요?", {"go": {"kid": [2334, 1736, -1, 0, 340]}}, [-1, 0.2]],
    ["reed", "……야. 그걸 왜 소리 내서 읽어.", {"still": True}, "hero"],
    ["hero", "이거, 훔친 사람이 쓴 장부가 아니잖아.", {"go": {"hero": [2462, 1700, -1, 0, 180], "elf": [2546, 1636, -1, 0.1, 180], "priest": [2612, 1752, -1, -0.1, 180]}, "view": [2400, 1650, 1, 1.4]}, "reed"],
    ["hero", "돌려줄 사람이 쓴 거지.", {"still": True}, "reed"],
    {"face": {"reed": [-0.6, 1]}, "view": [2304, 1660, 1.6, 1.4], "wait": 1.5, "firm": True},      # 한참 말이 없습니다
    ["reed", "…….", {"face": {"reed": [1, 0]}, "motion": {"reed": "give"}, "sound": ["cloth_wipe", -8], "wait": 1.5}, "kid"],
    ["hero", "배달은 안 한다며?", "", "reed"],
    ["reed", "……가벼워서 넣은 거야. 가벼워서.", "", [1, 0]],
    ["kid", "왼쪽 귀가 없어! 번개 맞아요!", {"dress": {"kid": "kid_horse"}, "motion": {"reed": ""}, "leap": ["kid"]}, "reed"],
    ["reed", "귀는 원래 없었다. 나 아니야.", "", "kid"],
    ["kid", "알아요. 제가 물었어요.", "", "reed"],
    {"view": [2540, 1270, 1.15, 0], "wait": 0.4},
    {"homes": [["bakery", "shut", False, 1], ["bakery", "light", 0.9, 0.4]], "sound": "shutter_open", "wait": 0.75},      # 창 하나가 다시 열립니다
    {"view": [3480, 1250, 0.95, 0], "wait": 0.2},
    {"homes": [["inn", "shut", False, 1], ["inn", "light", 0.9, 0.4]], "sound": "shutter_open", "wait": 0.28},
    {"homes": [["inn", "shut", False, 4]], "sound": "shutter_open", "wait": 0.45},
    {"homes": [["*", "shut", False]] + [[name, "light", 0.85, 1.6] for name in HOUSES] + [["inn", "door", True]], "sound": ["door_shut", -8],
     "music": ["amberlight", -5.0, 4.8, 3.5], "loop": {"wind": ""}, "dress": {"baker": "baker"},
     "put": {"innkeeper": [3480, 1548, 0, 1], "granny": [3400, 1640, -1, 0.3], "villager_a": [3560, 1660, -1, 0], "villager_b": [3650, 1740, -1, 0], "baker": [2552, 1530, 0, 1]},
     "go": {"innkeeper": [3400, 1600, -1, 0.4, 120], "granny": [3230, 1700, -1, 0, 100], "villager_a": [3380, 1720, -1, 0, 110], "villager_b": [3480, 1780, -1, 0, 110]}, "view": [3270, 1610, 0.85, 0], "wait": 1.9},
    {"put": {"hero": [2384, 1688, -1, 0], "elf": [2474, 1628, -1, 0.2], "priest": [2548, 1748, -1, -0.1], "reed": [2270, 1712, 1, 0], "kid": [2172, 1770, 0, 1], "granny": [2640, 1790, -1, 0], "villager_a": [2770, 1690, -1, 0], "villager_b": [2880, 1760, -1, 0], "baker": [2590, 1580, -1, 0.4], "innkeeper": [3080, 1640, -1, 0.3]},
     "go": {"granny": [2340, 1792, -1, -0.8, 125], "villager_a": [2662, 1668, -1, 0, 90], "villager_b": [2752, 1752, -1, 0, 90]}, "motion": {"kid": "play"}, "view": [2470, 1650, 1, 0]},
    ["reed", "나머지는 산속 소굴에 다 있어요. 꼬리표도 달아 놨고요. 이제 아무도 없으니까…… 찾으러 가시면 돼요.", "", "baker"],
    ["granny", "내 빗을, 그렇게 적어 뒀구나.", {"still": True, "motion": {"granny": "clasp"}, "wait": 0.5}, "reed"],
    ["reed", "……꼭 쥐고 계시길래요.", "", "granny"],
    ["hero", "어, 마지막 장이 또 있네. \"대장…….\"", {"sound": "page_turn", "face": {"hero": [-0.4, 1]}}, [-0.4, 1]],
    ["reed", "거긴 빈 장이야.", {"leap": ["reed"], "sound": ["door_shut", -9], "face": {"hero": "reed"}}, "hero"],      # 얼른 덮습니다
    ["innkeeper", "뭣들 하고 서 있어요! 저녁 다 식겠네!", {"put": {"innkeeper": [2850, 1640, -1, 0.7]}, "motion": {"innkeeper": "bang"}, "sound": "lid_bang", "view": [2560, 1640, 0.95, 0.6], "wait": 0.7}, [-1, 0.7]],
    ["innkeeper", "종 들고 간 사람은 방값이 두 배예요.", {"motion": {"innkeeper": ""}}, "reed"],
    ["reed", "……얼만데요?", "", "innkeeper"],
    ["innkeeper", "오늘은 공짜예요. 그러니까 두 배로 먹어요.", "", "reed"],
    # 저녁이 되고, 창마다 불이 하나씩 켜집니다
    {"hour": ["dusk", 3.4], "lose": ["ledger"], "hide": ["kid", "granny"], "dress": {"baker": "baker_kid"},
     "put": {"innkeeper": [3420, 1592, 1, -1], "villager_a": [3300, 1662, 1, -1], "villager_b": [3205, 1722, 1, 0], "baker": [3110, 1692, 1, 0]},
     "go": {who: [3480, 1540, 0, -1, 130] for who in ("innkeeper", "villager_a", "villager_b", "baker")}, "view": [3130, 1500, 0.62, 0], "wait": 0.75},
    {"hide": ["innkeeper"], "homes": [["bakery", "light", 1.3, 0.3]], "wait": 0.45}, {"homes": [["west", "light", 1.3, 0.3], ["mill", "light", 1.3, 0.3]], "wait": 0.45},
    {"hide": ["villager_a"], "homes": [["inn", "light", 1.3, 0.3]], "wait": 0.45}, {"homes": [[name, "light", 1.3, 0.5] for name in ("field", "east", "hill", "south", "corner")], "wait": 0.55},
    {"hide": ["villager_b"], "homes": [["bakery", "door", False]], "sound": ["door_shut", -14], "wait": 0.55}, {"hide": ["baker"], "wait": 0.7},
]
ARRIVAL = {"exits": [{"at": [3480, 1542], "near": 46, "to": "inn", "after": "thunder"}], "town": {
    "chapter": "village", "bare": True,
    "states": [
        {"until": "thunder", "gain": ["ledger"]},
        {"until": "meet", "homes": [["inn", "door", True]]},
        {"after": "meet", "until": "thunder", "music": "", "loop": {"wind": ["wind_hush", -11]}, "homes": CLOSED},
        {"after": "thunder", "hour": ["dusk"], "homes": [[name, "light", 1.3] for name in HOUSES] + [["inn", "door", True]], "music": ["amberlight", -5.0, 4.8]},
    ],
    "folk": [
        {"id": "elf", "follow": 0},
        {"id": "priest", "follow": 70},
        {"id": "reed", "follow": 140},
        {"id": "reed", "follow": 260, "after": "roofs"},                                             # 마을이 가까워질수록 뒤처집니다
        {"id": "reed", "at": [2262, 1722], "face": [-1, 0], "after": "meet", "still": True},
        {"id": "reed", "follow": 140, "after": "thunder"},
        {"id": "innkeeper", "at": [3470, 1600], "face": [0, 1], "until": "meet", "motion": "bang", "noise": ["bang", [2, 8], "lid_bang", -8]},
        {"id": "granny", "at": [3428, 1734], "face": [0.2, -1], "until": "meet"},
        {"id": "villager_a", "at": [3650, 1690], "face": [-1, -0.5], "until": "meet"},
        {"id": "villager_b", "at": [3738, 1764], "face": [-1, -0.4], "until": "meet"},
        {"id": "baker", "at": [2622, 1590], "face": [0.3, 1], "until": "meet", "again": "오늘 빵은 다 팔렸어요."},
        {"id": "kid", "at": [2700, 1618], "face": [-1, 0.3], "until": "meet"},
    ],
    "scenes": [
        {"id": "smoke", "in": [400, 1400, 1100, 2100], "how": "bubble", "talk": [["elf", "굴뚝마다 연기가 나요. 하나, 둘, 셋……. 저기 하나만 빼고요."]]},
        {"id": "roofs", "in": [860, 1500, 1500, 2000], "how": "bubble", "talk": [["priest", "지붕입니다! 지붕이 있어요! 침대도 있겠지요?"], ["hero", "침대! 저도 침대는 오랜만이에요!"]]},
        {"id": "behind", "in": [1330, 1600, 2100, 1900], "how": "bubble", "talk": [["hero", "리드, 왜 그렇게 뒤에서 와?"], ["reed", "……별이 좋네. 난 오늘도 밖에서 잘까 봐."], ["hero", "별 아직 안 떴는데?"]]},
        {"id": "meet", "in": [3085, 1400, 4200, 2100], "after": "behind", "patient": True, "talk": MEET},
        {"id": "thought", "open": True, "after": "meet", "until": "thunder", "how": "bubble", "talk": [["hero", "(……장부. 내 가방에 있는데.)"]]},
        {"id": "thunder", "item": "ledger", "after": "meet", "talk": THUNDER},
        {"id": "beds", "open": True, "after": "thunder", "how": "bubble", "talk": [["elf", "토비 님, 침대래요."], ["priest", "저 지금 우는 거 아닙니다. 눈에 지붕이 들어가서요."]]},
    ],
    "bounds": [
        {"in": [0, 0, 3390, 9999], "until": "meet"},                                                 # 앞의 말이 끝날 때까지 여관 주인을 지나치지 않게
        {"in": [0, 1300, 9999, 1990], "until": "meet", "say": [["elf", "사람들 목소리는 저쪽에서 나요."]]},
        {"in": [2700, 0, 9999, 9999], "after": "meet", "until": "thunder", "say": [["hero", "(……장부. 내 가방에 있는데.)"]]},
        {"in": [0, 1480, 3760, 1980], "after": "meet", "until": "thunder", "say": [["elf", "리드 님은 저쪽으로 가셨어요."]]},
        {"in": [2080, 1480, 4300, 2300], "after": "thunder", "say": [["elf", "저녁이 식겠어요. 여관은 저쪽이에요."]]},
    ],
    "nudges": [
        {"wait": 14, "after": "meet", "until": "thunder", "say": [["hero", "(……장부. 내 가방에 있는데.)"]]},
        {"wait": 25, "after": "thunder", "say": [["priest", "후치 님! 스튜 냄새가 납니다! 여관 문이 열려 있습니다!"]]},
    ],
}}

# --- 이튿날 -------------------------------------------------------------------
DAY = {"town": {
    "chapter": "village", "bare": True,
    "folk": [
        {"id": "reed", "follow": 0},
        {"id": "villager_well", "who": "villager_a", "at": [4610, 2090], "face": [-1, 0], "again": "살살 올리면 돼요. 살살.", "talk": [
            ["hero", "두레박 고리에도 있네. 어, 끈으로 묶어 놨어요?"],
            ["villager_well", "고리가 닳아서요. 살살 올리면 돼요."],
            ["hero", "고쳐 달라고 하시죠. 대장장이 계시잖아요."],
            ["villager_well", "그 영감님한테요? ……아유, 못 해요. 미안해서."]]},
        {"id": "elf", "at": [3830, 2090], "face": [0, 1], "motion": "sit", "again": "가만히 앉아 있으면, 이것도 그네예요."},
        {"id": "kid", "at": [3930, 2110], "face": [-1, 0], "again": "할아버지 속상하면 안 돼요.", "talk": [
            ["kid", "이 그네도 대장장이 할아버지가 만들어 줬어요. 근데 사슬이 끊어져서 못 타요."],
            ["elf", "저는 탈 수 있어요. 가만히 앉아 있으면요."],
            ["hero", "그건 그냥 앉아 있는 거잖아요."],
            ["kid", "고쳐 달라고 하면 안 된대요. 할아버지 속상하다고."]]},
        {"id": "innkeeper", "at": [3290, 1620], "face": [-1, 0.3], "again": "차 한잔하고 가요.", "talk": [
            ["innkeeper", "이거요? 나 혼인할 때 그 양반이 만들어 준 거예요. 스물두 해 됐나."],
            ["hero", "물이 새도 계속 쓰시네요."],
            ["innkeeper", "새 걸 사면, 그 양반이 볼 거 아니에요."],
            ["innkeeper", "……그래서 숟가락만 사요. 벌써 한 통이에요."]]},
    ],
    "scenes": [
        {"id": "creak", "open": True, "after": ["villager_well", "kid", "innkeeper"], "how": "bubble", "talk": [["reed", "저 풍차, 소리가 왜 저래?", {"sound": "windmill_creak"}]]},
    ],
    "nudges": [
        {"wait": 30, "say": [["reed", "우물 쪽은 봤어?"]], "until": "villager_well"},
        {"wait": 30, "say": [["reed", "큰 나무 밑에 그네가 있던데."]], "until": "kid"},
        {"wait": 30, "say": [["reed", "여관 앞에서 찻물 끓이던데. 그 주전자 말이야."]], "until": "innkeeper"},
    ],
}}

# --- 셋째 날 아침 ---------------------------------------------------------------
MORNING = {}
