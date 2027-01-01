"""첫 마을에서 벌어지는 낮의 이야기(기획서 4.7.4, 대본은 그림 폴더의 round-2026-12-29-village/SCRIPT.md). 쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있습니다.

첫날 늦은 오후 ARRIVAL, 이튿날 낮 DAY 입니다. 셋째 날 아침은 village_morning.py 에 있습니다. 고친 뒤에는 땅을 다시 그리지 않고 표만 다시 씁니다: village.py 의 --tell
대본의 ★ 는 글자 그대로 둡니다.
"""

# --- 첫날, 늦은 오후 ----------------------------------------------------------
HOUSES = ("bakery", "inn", "mill", "west", "field", "east", "hill", "south", "corner")      # 사람이 사는 집들
CLOSED = [["*", "shut", True], ["*", "light", 0]]                   # 마을이 문을 닫은 모습
# 알아봄: 할머니가 리드의 얼굴을 알아보자, 저녁을 알리던 마을이 하나씩 문을 닫습니다. 두른 천이 아니라 사람을 알아보는 것입니다(기획자, 2026-12-29)
MEET = [
    {"go": {"hero": [3230, 1706, 1, -0.3, 190], "elf": [3140, 1640, 1, 0, 190], "priest": [3128, 1764, 1, -0.2, 190], "reed": [3022, 1720, 1, 0, 150]}, "view": [3330, 1650, 1, 1.0], "wait": 0.9},
    ["innkeeper", "저녁이에요! 식기 전에들 와요!", "", [0, 1]],
    ["innkeeper", "어머, 손님이다! 네 분이요? 방 있어요. 침대도 푹신하고…….", {"motion": {"innkeeper": ""}, "leap": ["innkeeper"], "face": {"granny": "hero"}}, "hero"],
    ["granny", "……너로구나.", {"music": "", "view": [3030, 1628, 1.9, 0], "face": {"hero": "granny"}}, "reed"],
    ["granny", "그날 밤, 내 손에서 빗을 가져간 게. 그 얼굴을 내가 어떻게 잊어.", {"view": [3390, 1662, 1.45, 0]}, "reed"],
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
     "homes": [["bakery", "door", True]], "sound": ["door_shut", -1], "shake": 5, "view": [2640, 1640, 0.9, 0], "wait": 0.3},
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
        {"in": [140, 0, 9999, 9999], "until": "meet", "say": [["reed", "거긴 우리가 온 길이잖아."]]},                 # 이튿날의 말을 함께 씁니다
        {"in": [0, 1300, 9999, 1990], "until": "meet", "say": [["elf", "사람들 목소리는 저쪽에서 나요."]]},
        {"in": [2700, 0, 9999, 9999], "after": "meet", "until": "thunder", "say": [["hero", "(……장부. 내 가방에 있는데.)"]]},
        {"in": [0, 1480, 3760, 1980], "after": "meet", "until": "thunder", "say": [["elf", "리드 님은 저쪽으로 가셨어요."]]},
        {"in": [2080, 1480, 4300, 2300], "after": "thunder", "say": [["elf", "저녁이 식겠어요. 여관은 저쪽이에요."]]},
    ],
    "nudges": [
        {"wait": 14, "after": "meet", "until": "thunder", "say": [["hero", "(……장부. 내 가방에 있는데.)"]]},
        {"wait": 25, "after": "thunder", "say": [["priest", "모루 님! 스튜 냄새가 납니다! 여관 문이 열려 있습니다!"]]},
    ],
}}

# --- 이튿날, 낮 ---------------------------------------------------------------
# 이튿날은 새소리뿐인 조용한 아침으로 열립니다. 장을 보러 나설 때 FETE 가 들어오고, 식은 대장간을 나설 때 FOLK 로 바뀝니다. 셋째 날 아침도 FOLK 로 엽니다(village.py)
FETE = ["village_fete", -12.0, 0.0]
FOLK = ["overworld_folk", -13.5, 23.0975]


# 가게(scripts/world/village_day.gd). 열쇠는 그 가게의 장면의 id. 말을 잘 들으면 상인마다 약한 데가 보입니다
def turn_away(hero, reed):
    """둘이 돌아서서 두 걸음 갑니다. 도로 오는 것은 come_back."""
    return {"go": {"hero": [hero[0], hero[1] + 58, 0, 1, 120], "reed": [reed[0], reed[1] + 58, 0, 1, 120]}, "face": {"hero": [0, 1], "reed": [0, 1]}, "wait": 0.8}


def come_back(hero, reed):
    return {"go": {"hero": [*hero, 0, -1, 170], "reed": [*reed, 0, -1, 170]}, "wait": 0.3}


def gather(hero, reed, view, mark):
    """둘이 살펴볼 물건을 가리지 않는 자리에 서고, 그 표시를 크게 봅니다."""
    return [{"go": {"hero": [*hero, 190], "reed": [*reed, 190]}, "view": [*view, 0.8], "still": True, "wait": 0.2}, {"mark": mark, "wait": 0.7}]


BREAD, HERBS, GOODS = [(3560, 2478), (3652, 2494)], [(4238, 2624), (4142, 2640)], [(4660, 2498), (4752, 2514)]      # 가게마다 주인공과 리드가 서는 자리
SHOPS = {
    "bread": {"title": "빵집", "label": "빵 다섯 개", "goods": [["bread", 5]], "price": 10, "soft": "praise", "calls": {"반만": 5}, "ways": {
        "praise": [["hero", "우아, 진짜 맛있어요! 제가 먹어 본 빵 중에 제일요!", "", "baker"], ["baker", "그, 그래요? 하하! 에이, 반만 받지 뭐!", {"leap": ["baker"]}, "hero"]],
        "plea": [["hero", "저희가 며칠을 굶었거든요…….", "", "baker"], ["baker", "어제 여관에서 네 그릇 먹었다던데요?", "", "hero"],
                 ["reed", "그건 저 사람이고요.", {"leap": ["priest"], "face": {"priest": "reed"}}, "priest"]],
        "leave": [turn_away(*BREAD), ["baker", "네, 또 와요!", "", [0, 1]], ["hero", "……안 잡네?", "", "reed"], come_back(*BREAD)]}},
    "herbs": {"title": "약초 가게", "label": "회복약 세 병", "goods": [["potion", 3]], "price": 18, "soft": "plea", "calls": {"반만": 9}, "ways": {
        "praise": [["hero", "약병이 참 예쁘네요!", "", "herbalist"], ["herbalist", "응? 병은 빌려주는 거야. 다 먹으면 갖다줘.", "", "hero"]],
        "plea": [["hero", "그저께는 절벽에서 잤어요.", "", "herbalist"], ["herbalist", "절벽에서! 아이고, 가져가, 가져가. 반만 내.", "", "hero"],
                 ["reed", "……너 재능 있다.", "", "hero"], ["hero", "진짜로 절벽에서 잤잖아.", "", "reed"]],
        "leave": [turn_away(*HERBS), ["herbalist", "그래, 안 아프면 안 사는 게 제일이지.", "", "hero"], ["hero", "……맞는 말씀인데?", "", "reed"], come_back(*HERBS)]}},
    "goods": {"title": "잡화점", "label": "털담요 네 장과 신발", "goods": [["blanket", 4], ["shoes", 1]], "price": 34, "soft": "leave", "calls": {"서른!": 30, "스물!": 20, "열일곱!": 17}, "ways": {
        "praise": [["hero", "담요가 폭신폭신하네요!", "", "merchant"], ["merchant", "그렇죠? 그래서 비싼 겁니다.", "", "hero"]],
        "plea": [["hero", "돈이 조금 모자라서요…….", "", "merchant"], ["merchant", "저도요.", "", "hero"]],
        "leave": [turn_away(*GOODS), ["merchant", "아, 아니, 손님! 서른! 스물! ……열일곱! 양말도 드릴게요!", {"leap": ["merchant"]}, [0, 1]], come_back(*GOODS)]}},
}


def shopping(id, who, spots, view, hello, bye=()):
    """가게의 장면. 앞에 서서 인사(hello)를 듣고 창을 펴고, 사고 나면 bye 를 합니다. 그냥 나갔다가 다시 온 손님에게는 인사 없이 창을 폅니다."""
    way = (1, -0.4) if who == "herbalist" else (0, -1)
    front = {name: [*at, *way, 190] for name, at in zip(("hero", "reed"), spots)}
    come, trade = {"go": front, "view": [*view, 1, 0.8], "wait": 0.5}, [{"do": "shop"}, {"hour": ["noon", 16]}, *bye]      # 하나를 사고 나면 해가 천천히 높아집니다
    return {"id": id, "with": who, "talk": [come, *hello, *trade], "back": [come, *trade]}


WAKE = [
    # 서쪽 다리로 마을 사람 둘이 빈 수레를 끌고 나갑니다(소굴에 남은 제 물건을 찾으러)
    {"put": {"villager_b": [1690, 1734, -1, 0], "villager_c": [1950, 1742, -1, 0], "hero": [3480, 1580, 0, 1], "reed": [3586, 1606, -1, 0.3]}, "do": "cart", "view": [1480, 1650, 1, 0],
     "go": {"villager_b": [1180, 1736, -1, 0, 96], "villager_c": [1440, 1744, -1, 0, 96]}, "wait": 2.3},
    {"do": "cart_gone", "hide": ["villager_b", "villager_c"], "view": [3490, 1600, 1.3, 0], "motion": {"hero": "stretch"}, "wait": 1.5},
    ["hero", "잘 잤다! 진짜 조용하네.", "", [0, 1]],
    ["reed", "장부터 보자. 얼어붙은 호수까지 가려면 빵에, 약에, 담요에…….", {"motion": {"hero": ""}, "music": [*FETE, 1.5]}, [-0.4, 1]],
    ["reed", "신발도. 발가락 나왔어.", "", "hero"],
    ["hero", "시원하고 좋은데?", "", [0, 1]],
    ["reed", "얼음 위에서도 그 소리 하나 보자. 깎는 건 내가 가르쳐 줄게. 상인마다 약한 데가 있거든. 말을 잘 들어 봐."],
]
# 셋을 다 산 뒤, 잡화점의 저울에서 망치 표시를 봅니다
SCALE = [
    {"go": {"hero": [4714, 2498, 0.3, -1, 150], "reed": [4806, 2520, -0.3, -1, 150]}, "view": [4742, 2370, 1.4, 0.9], "mark": "scale", "wait": 0.5},
    ["hero", "어? 이 망치 표시, 여관 주전자에도 있었는데.", "", [0.3, -1]],
    ["merchant", "……아, 그거요. 이 마을 쇠붙이엔 다 있어요. 대장장이 영감님 표시거든요.", "", "hero"],
    ["hero", "대장간이 있어요?", {"mark": ""}, "merchant"],
    ["merchant", "있죠. ……있기는 하죠. 다리 곁에, 연기 안 나는 집이요.", {"view": [2640, 2240, 0.85, 0]}, "hero"],
    ["hero", "잘됐다! 리드, 칼 갈러 가자. 이가 세 군데나 나갔어.", {"view": [4742, 2420, 1.1, 0], "motion": {"hero": "offer"}, "sound": ["sheath_rap", -7]}, "reed"],
    {"face": {"reed": [0, 1]}, "wait": 0.6},                        # 제 허리를 슬쩍 내려다봅니다
    ["reed", "……굳이? 큰 거 있잖아.", "", "hero"],
    ["hero", "대검으로 빵을 썰면 다 타잖아.", {"motion": {"hero": ""}}, "reed"],
    ["reed", "……그래. 가자, 가."],
]
# 식은 대장간. 주인공이 모루의 먼지를 쓸자, 숟가락을 깎던 손이 처음으로 멈춥니다
SMITHY = [
    {"go": {"hero": [2538, 2712, -1, -0.6, 190], "reed": [2352, 2738, 1, -0.6, 190]}, "view": [2520, 2600, 1.15, 0.9], "soften": -9, "still": True, "wait": 0.2},
    ["hero", "계세요? 칼 좀 갈 수 있을까요?", "", "smith"],
    ["smith", "숟가락이면 있다."],
    ["hero", "아뇨, 칼이요. 여기 대장간 맞죠?", "", "smith"],
    ["smith", "대장간이었지. 지금은 숟가락 가게다."],
    {"go": {"reed": [2292, 2748, -1, 0.4, 90]}, "wait": 0.7},      # 옆걸음으로 서서 허리를 가립니다
    ["reed", "들었지? 아쉽게 됐네. 가자, 후배.", "", [-1, 0.4]],
    ["hero", "……왜 그렇게 서 있어?", "", "reed"],
    ["reed", "담이 결려서.", "", [-1, 0.4]],
    {"go": {"hero": [2602, 2642, 1, 0, 120]}, "face": {"reed": [-1, 0.4]}, "view": [2480, 2600, 1.25, 1.2], "still": True, "wait": 0.25},
    {"motion": {"hero": "brush"}, "wait": 0.55, "sound": ["cloth_wipe", -6]},
    {"do": "dust", "wait": 0.9},
    ["hero", "……우리 집에도 이런 거 있었는데.", "", [1, 0]],                                   # ★
    {"motion": {"smith": "stop"}, "view": [2520, 2600, 1.5, 1.6], "soften": -40, "wait": 2.9, "firm": True},      # 깎는 소리가 그칩니다
    {"motion": {"smith": "-stop"}, "wait": 1.0},
    ["smith", "……손 더러워진다. 가라.", {"motion": {"smith": "carve"}}],
    {"motion": {"hero": ""}, "music": [*FOLK, 4.0], "wait": 0.2},      # 장터의 곡은 여기까지입니다
]
# 대장간을 나와 걷다가, 무엇을 찾으러 다닐지 정합니다. 카메라가 세 자리를 차례로 짚고, 화면 위에 "망치 표시 0 / 3"이 뜹니다.
# 이 장면이 없을 때는 여기서 다음에 무엇을 할지 알기 어려웠습니다(기획자, 2027-01-01). 말은 모두 지음
SEEK = [
    {"view": ["hero", 1.15, 0.7], "wait": 0.3},
    ["hero", "잡화점에서 그랬지. 이 마을 쇠붙이엔 다 그 할아버지 망치 표시가 있다고.", "", "reed"],
    ["hero", "뭘 만드시던 분인지 찾아보고 갈래.", "", "reed"],
    {"face": {"reed": [0, 1]}, "wait": 0.6},
    ["reed", "……여관 앞의 주전자.", {"view": [3190, 1620, 0.95, 1.2], "glint": [3204, 1556], "wait": 1.2}],
    ["reed", "큰 나무 밑의 그네.", {"view": [3900, 2020, 0.95, 0.9], "glint": [3904, 1940], "wait": 0.9}],
    ["reed", "우물의 두레박.", {"view": [4600, 2030, 0.95, 0.9], "glint": [4642, 1950], "wait": 0.9}],
    ["hero", "언제 다 봐 뒀어?", {"view": ["hero", 1.15, 0], "glint": []}, "reed"],
    ["reed", "도적은 마을에 들어서면 쇠붙이부터 세거든. 버릇이야.", "", "hero"],
    ["hero", "잘됐다! 오늘은 구경만 하자.", {"leap": ["hero"]}, "reed"],
    {"do": "count"},
]
# 언덕 위의 풍차. 마을이 왜 고쳐 달라는 말을 하지 못하는지
MILL = [
    {"go": {"hero": [4382, 836, 1, -0.2, 190], "reed": [4286, 822, 1, 0, 190]}, "view": [4410, 640, 0.9, 1.0], "do": "smoke", "soften": -8, "still": True, "wait": 0.2},
    ["granny", "저 축도 그 사람 솜씨야. 삐걱거려도, 서른 해를 돌았지.", "", [-0.3, -1]],
    ["hero", "왜 다들 고쳐 달란 말을 못 하세요?", {"view": [4420, 760, 1.25, 1.2]}, "granny"],
    ["granny", "……칼을 만들어 달라고 조른 게, 우리거든.", {"motion": {"granny": "clasp"}}, "hero"],
    ["granny", "평생 냄비랑 호미만 만들던 사람이야. 도적이 무섭다고, 온 마을이 찾아가 빌었어.", "", "hero"],
    ["granny", "열두 자루를 다 만든 날 밤에, 도적들이 먼저 와서 통째로 가져갔지.", "", "hero"],
    ["granny", "그러고는 그 칼을 들고 다시 왔어. 우리 마을로.", "", "hero"],
    {"do": "creak", "soften": -40, "view": [4410, 470, 1, 1.5], "wait": 2.8, "firm": True},      # 삐걱. 삐걱. 풍차 도는 소리만
    {"view": [4420, 760, 1.25, 1.0], "wait": 0.8},
    ["granny", "그날부터 망치 소리가 끊겼어. ……미안하단 말도, 아직 못 했네.", "", [-1, 0.6]],
    {"face": {"reed": [0.2, -1]}, "wait": 0.5},
    ["reed", "……먼지가 많네. 여기.", "", [0.2, -1]],
    {"motion": {"granny": ""}, "put": {"kid": [4640, 1130, 0, -1]}, "go": {"kid": [4530, 868, -1, -0.1, 330]}, "soften": -4, "still": True},
    ["kid", "형! 뒷산 숯가마에서 연기가 나요! 숯 굽는 아저씨는 작년에 이사 갔는데!", {"leap": ["kid"]}, "hero"],
    {"view": [5460, 2600, 1, 0], "put": {"priest": [4530, 1446, 1, -0.3]}, "wait": 0.15},      # 남동쪽 뒷산의 연기. 그 사이 토비가 돌계단 밑까지 옵니다
    {"view": [5708, 2420, 1.3, 1.5], "wait": 2.2},
    ["reed", "……소굴에서 달아난 녀석들이네. 갈 데가 없었겠지.", {"view": [4410, 740, 1.15, 0]}, [1, 0.5]],
    ["hero", "그럼 그 칼들도 거기 있는 거야?", "", "reed"],
    ["reed", "되찾아서 어쩌게. 그 아저씨, 반가워할 것 같아?", "", "hero"],
    ["hero", "몰라. 그래도 나쁜 사람들 손에 있는 것보단 낫잖아.", "", "reed"],
    ["reed", "……그건 그렇지. 가자.", "", "hero"],
]
BOUGHT = ["bread", "herbs", "goods"]
MARKS = ["villager_well", "kid", "innkeeper"]       # 우물, 그네, 주전자의 망치 표시(village_day.gd 의 MARKS 와 같음)
DAY = {"exits": [{"at": [6130, 2930], "near": 250, "to": "kiln", "after": "mill"}], "town": {      # 길의 끝에 두고, 위아래의 풀밭까지 다 덮습니다. 좁으면 가장자리로 걷는 사람이 문을 지나쳐 맵 끝에 섭니다
    "chapter": "village", "stage": "village_day", "bare": True, "shops": SHOPS,
    "states": [
        {"props": {"stool": False}, "loop": {"birds": ["morning_birds", -9]}},      # 대장장이의 그림에 걸상이 들어 있습니다
        *[{"after": one, "hour": ["noon"]} for one in BOUGHT],
        {"after": "wake", "until": "smithy", "music": FETE}, {"after": "smithy", "music": FOLK},
    ],
    "folk": [
        {"id": "reed", "follow": 0},
        {"id": "villager_b", "at": [1690, 1734], "until": "wake"}, {"id": "villager_c", "at": [1950, 1742], "until": "wake"},
        # 광장의 좌판. 빵집 주인과 잡화 상인은 좌판 뒤에, 약초 할아버지는 좌판 곁에 섭니다(말린 약초에 얼굴이 가려서)
        {"id": "baker", "at": [3590, 2386], "face": [0, 1], "reach": 200, "do": "빵 사기", "until": "bread"},
        {"id": "baker", "at": [3590, 2386], "face": [0, 1], "reach": 200, "after": "bread", "again": "또 와요! 저녁 빵은 더 기가 막힐 거예요!"},
        {"id": "herbalist", "at": [4336, 2572], "face": [-0.4, 1], "reach": 150, "do": "약 사기", "until": "herbs"},
        {"id": "herbalist", "at": [4336, 2572], "face": [-0.4, 1], "after": "herbs", "again": "밥은 꼭 챙겨 먹고 다녀."},
        {"id": "merchant", "at": [4690, 2406], "face": [0, 1], "reach": 200, "do": "담요와 신발 사기", "until": "goods"},
        {"id": "merchant", "at": [4690, 2406], "face": [0, 1], "reach": 200, "after": "goods", "again": "손님! 또 오세요! 꼭이요!"},
        {"id": "priest", "at": [3806, 2446], "face": [-1, -0.2], "again": "빵 냄새는 공짜라고 합니다!", "until": "mill"},
        {"id": "priest", "at": [4530, 1446], "face": [1, -0.3], "again": "걱정 마십시오! 빵은 제가 지킵니다!", "after": "mill"},      # 돌계단 밑까지 배웅을 나옵니다
        # 망치 표시가 있는 셋. 대장간을 나와 걸으며 하던 말이 끝나면 하나씩 반짝입니다
        {"id": "villager_well", "who": "villager_a", "at": [4610, 2090], "face": [-1, 0], "again": "물맛이 좋아요. 한 모금 하고 가요.", "until": "outside"},
        {"id": "villager_well", "who": "villager_a", "at": [4610, 2090], "face": [-1, 0], "glint": [4642, 1950], "after": "outside", "again": "살살 올리면 돼요. 살살.", "talk": [
            *gather((4526, 2066, 1, -0.3), (4452, 2122, 1, -0.3), (4580, 2040, 1.3), "well"),
            ["hero", "두레박 고리에도 있네. 어, 끈으로 묶어 놨어요?"],
            ["villager_well", "고리가 닳아서요. 살살 올리면 돼요."],
            ["hero", "고쳐 달라고 하시죠. 대장장이 계시잖아요.", {"mark": ""}],
            ["villager_well", "그 영감님한테요? ……아유, 못 해요. 미안해서."]]},
        {"id": "elf", "at": [3830, 2090], "face": [0, 1], "motion": "sit", "again": "이 나무는 이 마을보다 나이가 많아요.", "until": "kid"},
        {"id": "elf", "at": [3830, 2090], "face": [0, 1], "motion": "sit", "again": "가만히 앉아 있으면, 이것도 그네예요.", "after": "kid"},
        {"id": "kid", "who": "kid_horse", "like": "kid", "at": [3930, 2110], "face": [-1, 0], "again": "번개도 그네 타고 싶대요.", "until": "outside"},
        {"id": "kid", "who": "kid_horse", "like": "kid", "at": [3930, 2110], "face": [-1, 0], "glint": [3904, 1940], "after": "outside", "until": "mill", "again": "할아버지 속상하면 안 돼요.", "talk": [
            *gather((3998, 2196, -0.8, -0.6), (3742, 2190, 0.9, -0.5), (3872, 2080, 1.3), "swing"),
            ["kid", "이 그네도 대장장이 할아버지가 만들어 줬어요. 근데 사슬이 끊어져서 못 타요."],
            ["elf", "저는 탈 수 있어요. 가만히 앉아 있으면요.", {"mark": ""}],
            ["hero", "그건 그냥 앉아 있는 거잖아요."],
            ["kid", "고쳐 달라고 하면 안 된대요. 할아버지 속상하다고."]]},
        {"id": "kid", "who": "kid_horse", "like": "kid", "at": [4530, 868], "face": [-1, -0.1], "after": "mill", "again": "뒷산은 동쪽 길로 쭉 가면 돼요!"},      # 풍차 곁에 남습니다
        {"id": "innkeeper", "at": [3290, 1620], "face": [-1, 0.3], "again": "빵은 광장에 나와 있어요. 얼른 가요, 금방 동나요.", "until": "outside"},
        {"id": "innkeeper", "at": [3290, 1620], "face": [-1, 0.3], "glint": [3204, 1556], "after": "outside", "again": "차 한잔하고 가요.", "talk": [
            *gather((3114, 1642, 1, -0.3), (3034, 1672, 1, -0.3), (3190, 1600, 1.35), "kettle"),
            ["innkeeper", "이거요? 나 혼인할 때 그 양반이 만들어 준 거예요. 스물두 해 됐나."],
            ["hero", "물이 새도 계속 쓰시네요."],
            ["innkeeper", "새 걸 사면, 그 양반이 볼 거 아니에요.", {"mark": ""}],
            ["innkeeper", "……그래서 숟가락만 사요. 벌써 한 통이에요."]]},
        {"id": "smith", "at": [2430, 2640], "face": [1, 1], "motion": "carve", "noise": ["carve", [2, 13], "carve", -13], "still": True, "reach": 130, "until": "smithy"},
        {"id": "smith", "at": [2430, 2640], "face": [1, 1], "motion": "carve", "noise": ["carve", [2, 13], "carve", -13], "still": True, "reach": 130, "after": "smithy", "again": "숟가락이면 있다."},
        {"id": "granny", "at": [4486, 806], "face": [-1, 0.6], "again": "바람 쐬러 왔나. 천천히 있다 가.", "until": "creak"},
        {"id": "granny", "at": [4486, 806], "face": [-1, 0.6], "again": "조심해서 다녀와.", "after": "creak"},
    ],
    "scenes": [
        {"id": "wake", "open": True, "talk": WAKE},
        shopping("bread", "baker", BREAD, (3900, 2370), [["baker", "어서 와요! 오늘 빵은 내가 봐도 기가 막혀요. 냄새 좀 맡아 봐요!", "", "hero"]]),
        shopping("herbs", "herbalist", HERBS, (4440, 2520), [["herbalist", "아이고, 젊은 사람들이 어디를 그렇게 다쳐서……. 밥은 먹고 다녀?", "", "hero"]]),
        shopping("goods", "merchant", GOODS, (5000, 2390), [
            ["merchant", "손님! 가지 마세요! 아직 아무것도 안 보셨잖아요!", "", "hero"], ["hero", "……지금 왔는데요.", "", "merchant"]], [
            {"motion": {"hero": "reach"}, "face": {"hero": [0, 1]}, "view": [4700, 2420, 1.2, 0.7], "wait": 1.2},      # 그 자리에서 신발을 갈아 신습니다
            ["hero", "우아, 발가락이 안 보여!", {"motion": {"hero": ""}}, [0, 1]]]),
        {"id": "scale", "in": [4440, 2400, 4960, 2640], "after": BOUGHT, "talk": SCALE},      # 잡화점에서 마지막으로 샀으면 바로 이어집니다
        {"id": "gleam", "open": True, "after": BOUGHT, "until": "scale", "how": "bubble", "talk": [["hero", "(어? 잡화점 저울에서 뭐가 반짝였는데.)"]]},
        {"id": "smithy", "with": "smith", "after": "scale", "talk": SMITHY},
        {"id": "outside", "away": [2598, 2640, 210], "after": "smithy", "how": "bubble", "whole": True, "talk": [
            ["reed", "칼 가는 데가 여기뿐이냐. 다음 마을에서 갈면 돼."], ["hero", "리드. 거기 있던 거, 다 먼지투성이였잖아."], ["hero", "근데 망치만 반짝거렸어."], ["reed", "……그래서?"],
            ["hero", "우리 아버지도 그랬거든."], ["hero", "쉬는 날에도 망치는 닦으셨어. 그거 하나는 기억나."], ["hero", "그만두고 싶은 사람은, 망치 안 닦아."]]},
        {"id": "seek", "open": True, "after": "outside", "until": MARKS, "talk": SEEK},
        {"id": "creak", "open": True, "after": MARKS, "talk": [
            {"view": [4400, 520, 0.9, 0], "do": "creak", "wait": 2.5}, ["reed", "저 풍차, 소리가 왜 저래?", {"view": ["hero", 1.1, 0]}, [0.2, -1]]]},
        {"id": "mill", "with": "granny", "after": "creak", "talk": MILL},
        {"id": "guard", "in": [4500, 1090, 4760, 1760], "after": "mill", "how": "bubble", "talk": [["priest", "저는 이 마을의 빵을 지키고 있겠습니다."], ["reed", "……가자. 뒷산은 동쪽 길 끝이야."]]},
    ],
    "looks": [{"id": "scale_spot", "at": [4756, 2300], "up": 0, "glint": True, "after": BOUGHT, "until": "scale", "talk": []}],
    "bounds": [
        {"edge": [2480, 2690, 540], "until": "scale", "say": [["reed", "그쪽엔 볼 거 없어. 장은 광장에서 봐."]]},
        {"edge": [5980, 2930, 400], "until": "mill", "say": [["reed", "거긴 뒷산이야. 볼일 없어."]]},
        {"edge": [5500, 420, 330], "say": [["reed", "거긴 내일 갈 길이야."]]},
        {"edge": [200, 1760, 330], "say": [["reed", "거긴 우리가 온 길이잖아."]]},
    ],
    "nudges": [
        {"wait": 30, "until": "bread", "say": [["reed", "빵은 저기, 붉은 천막이야."]]},
        {"wait": 30, "until": "herbs", "say": [["reed", "약도 사야지. 초록 천막."]]},
        {"wait": 30, "until": "goods", "say": [["reed", "담요랑 네 신발. 파란 천막이 잡화점이야."]]},
        {"wait": 30, "after": "gleam", "until": "scale", "say": [["hero", "(잡화점 저울에서 뭐가 반짝였는데…….)"]]},
        {"wait": 30, "after": "scale", "until": "smithy", "say": [["hero", "다리 곁에, 연기 안 나는 집이랬지?"]]},
        {"wait": 16, "after": "smithy", "until": "outside", "say": [["reed", "……나가서 얘기하자."]]},
        {"wait": 18, "after": "seek", "until": "innkeeper", "say": [["reed", "주전자는 여관 앞 화덕이야. 큰길 쪽."]]},
        {"wait": 18, "after": "seek", "until": "kid", "say": [["reed", "그네는 광장의 큰 나무 밑이고."]]},
        {"wait": 18, "after": "seek", "until": "villager_well", "say": [["reed", "우물은 파란 천막 뒤쪽이야."]]},
        {"wait": 30, "after": "creak", "until": "mill", "say": [["hero", "언덕 위 풍차 말이야. 가까이 가 보자."]]},
        {"wait": 25, "after": "mill", "say": [["reed", "뒷산은 동쪽 길 끝이야. 연기 보이지?"]]},
    ],
}}
