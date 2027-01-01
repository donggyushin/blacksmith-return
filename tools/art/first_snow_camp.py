"""첫눈 언덕(first_snow)에서 셋이 맞는 첫 저녁과 이튿날 아침입니다(대본의 11번, 13번, 14번). first_snow_story.py 가 불러 표에 넣습니다.

대본은 기획자가 보고 좋다고 한 것이라 글자 그대로 둡니다(2027-01-01). 표로 적을 수 없는 일("camp ...")은 game/scripts/world/snow_camp.gd 에 있습니다.
장면마다 첫 줄이 모두를 제자리에 다시 놓으므로, 도중에 꺼도 그 장면의 처음부터 다시 시작합니다. 밤은 세 장면(bowls, beacon, rumble)과 아침(leave)이 어둠을 사이에 두고 바로 이어집니다:
앞 장면이 {"dark": [1, 초]} 로 끝나고, 뒤 장면이 어둠 속에서 놓을 것을 다 놓은 뒤 {"dark": [0, 초]} 로 엽니다.
"""

# --- 자리 -------------------------------------------------------------------------
# 쓸 만한 마른 땅은 x 2070~2520, y 1020~1190 입니다. 왼쪽은 바위의 기둥이 가립니다. 바위의 앞턱(돌)은 y 1150 에서 그려져, 이보다 위에 선 사람의 발은 돌에 가립니다
BOWL = (2330, 1198)                                    # 네 번째 그릇. 마른 땅이 끝나고 눈이 들이친 자리입니다. 아래의 셋은 여기서 잰 것이라, 옮기려면 이것만 고칩니다
BOARD = [BOWL[0] - 46, BOWL[1] - 14]                   # 모루가 무릎 꿇고 그릇을 놓는 자리. 오른손이 넷째 그릇에 닿습니다
FLIP = [BOWL[0] + 57, BOWL[1] - 7]                     # 리드가 그 그릇을 집어 엎는 자리
LEAF = [BOWL[0], BOWL[1] - 52]                         # 토비가 그 위에 잎을 꽂는 자리. 저녁 내내 여기에 앉아 있습니다. 더 가까우면 꽂은 잎이 신발에 묻힙니다
FIRE = [2170, 1112]
ROCK = [2080, 1124]                                    # 리드가 바위의 기둥에 기대앉는 자리
ACROSS = [2262, 1136]                                  # 불을 사이에 두고 리드를 마주 보는 자리
BESIDE = [2246, 1172]                                  # 토비의 곁
BEDS = {"reed": [2290, 1085], "priest": [2470, 1105], "hero": [2380, 1165]}      # 리드와 토비는 머리를 맞대고, 모루는 엎어 둔 그릇을 머리맡에 둡니다

CAMP = {
    "fire": FIRE,
    "gear": {
        "ring": [["yard_fire", FIRE[0], FIRE[1] - 2]],                                                                # 그을린 돌. 떠난 뒤에도 남습니다
        "pot": [["camp_pot", FIRE[0], FIRE[1] - 40], ["camp_pot_front", FIRE[0], FIRE[1] - 2]],                       # 걸어 둔 냄비. 불보다 뒤에 오는 것과 앞에 오는 것을 겹칩니다
        "pack": [["bigpack", LEAF[0] + 8, LEAF[1] - 30]],                                                             # 저녁: 토비가 기대앉은 짐
        "night": [["bigpack", 2060, 1096]],                                                                           # 밤: 잠자리를 펴느라 기둥 곁으로 치운 짐
    },
    # 여기부터는 snow_camp.gd 가 읽습니다. 이름 → [그림, 놓는 자리 x, y, 그림 안에서 그 자리에 오는 점 x, y]. 몸이 부딪히지 않는 그림입니다. 꺼내고 치우는 것은 "camp lay 이름 이름 ..." 이고, 적지 않은 것은 치웁니다
    "things": {
        **{f"bowl{i}": ["bowl_wood", BOARD[0] + x, BOARD[1] + 14, 15, 15] for i, x in enumerate((-47, -16, 15, 46))},
        **{f"stack{i}": ["bowl_wood", BOARD[0] - 100, BOARD[1] + 13 + i * 0.1, 15, 15 + i * 6] for i in range(4)},
        # 바위 밑으로 들이친 눈. 늘 놓여 있습니다. 앉은 사람들의 뒤에 그려지게, 놓는 자리는 돌(1150)의 바로 앞이고 그림만 아래로 내립니다
        "blown": ["snow_mound_a", BOWL[0] - 2, 1151, 65, -1],
        "over": ["bowl_over", *BOWL, 15, 15], "ball": ["bowl_over_ball", *BOWL, 20, 46], "ears": ["bowl_over_ears", *BOWL, 20, 46],
    },
    # 바위가 울릴 때 눈가루가 줄줄이 흘러내리는 자리 [x, 처마의 높이, 닿는 땅]. near 는 잠자리 위의 처마, far 는 고갯길 곁의 바위산입니다
    "shed": {"near": [[2150, 914, 1040], [2262, 922, 1052], [2336, 918, 1166], [2452, 926, 1074]], "far": [[70, 250, 496], [165, 186, 430], [266, 126, 350], [322, 46, 284]]},
    # 모루와 토비가 이긴 판과 진 판의 수 → 토비의 말. 마지막 판은 늘 비기므로 여섯뿐입니다
    "record": {score: ["priest", f"오늘의 전적입니다. {text}. 다음에 만나면 바로 이어서 할 수 있게요.", "", [0, 1]] for score, text in {
        "1-1": "일승 일패 일무", "2-0": "이승 일무", "0-2": "이패 일무", "1-0": "일승 이무", "0-1": "일패 이무", "0-0": "삼무"}.items()},
}

# 저녁에 앉아 있는 두 사람(folk 의 줄)
SEATS = {
    "reed": [{"id": "reed", "at": ROCK, "face": [1, 0], "motion": "sit", "after": "camp", "until": "leave"}],
    "priest": [{"id": "priest", "at": LEAF, "face": [0, 1], "motion": "note", "still": True, "noise": ["note", [2], "pen_stroke", -16.0], "after": "camp", "until": "leave"}],
}

# --- 때마다의 모습 -----------------------------------------------------------------
# 곡은 모두 제안입니다. gentle_brew 는 둘째 날 저녁에 넷이 둘러앉았을 때의 곡입니다
SUPPER = ["gentle_brew", -12.0, 8.8617]
SIMMER = {"pot": ["stew_simmer", -14.0]}
EVE = {"hour": ["blush", 0], "camp": {"gear": ["ring", "pot", "pack"], "fire": [0.6, 0]}, "loop": SIMMER, "music": SUPPER}
TABLE = {**EVE, "hour": ["dusk", 0], "camp": {"gear": ["ring", "pot", "pack"], "fire": [0.72, 0]}}
BED = {"hour": ["starry", 0], "camp": {"gear": ["ring", "night"], "fire": [0.42, 0]}, "loop": {"pot": ""}, "music": ""}
DAWN = {"hour": ["morning", 0], "camp": {"gear": ["ring"], "fire": [0, 0], "smoke": True}}
STATES = [
    {**EVE, "after": "camp", "until": "bowls"},
    {"hour": ["starry", 0], "camp": {"gear": ["ring", "night"], "fire": [0.42, 0]}, "after": "bowls", "until": "leave"},
    {**DAWN, "after": "leave"},
]

# --- 11. 셋이 맞는 첫 저녁 -----------------------------------------------------------
ARRIVE = [      # 말이 없습니다
    {"go": {"hero": [2292, 1206, -1, -0.3], "reed": [2166, 1188, 1, -0.2, 102], "priest": [2424, 1222, -1, -0.3, 102]}, "stride": 0.34, "view": [2330, 1050, 0.96, 4.0], "hour": ["blush", 9], "soften": -8, "do": "camp dim", "still": True},
    {"face": {"hero": [1, -0.1]}, "wait": 1.4, "firm": True},      # 온 길을 한 번 돌아봅니다
    {"dark": [1, 0.5], "wait": 0.8, "firm": True},
    {**EVE, "soften": 0, "put": {"hero": [2250, 1164, 0, 1], "reed": [*ROCK, 1, 0], "priest": [*LEAF, 0, 1]}, "motion": {"hero": "chop", "reed": "sit", "priest": "note"}, "do": "camp lay", "view": [2214, 1092, 1.6, 0], "wait": 0.5, "firm": True},
    {"dark": [0, 0.7], "wait": 2.2},
    {"view": [2220, 1064, 1.0, 2.4], "wait": 2.3},     # 저마다 제 일을 하는 셋
    {"blend": ["hero"], "motion": {"hero": ""}, "wait": 0.6},
]
ASK_REED = [
    {"go": {"hero": [*ACROSS, -1, 0]}, "view": [2166, 1066, 1.5, 1.2], "still": True},
    {"blend": ["hero"], "motion": {"hero": "sit"}, "wait": 0.5},
    ["hero", "리드. 아까 왜 던졌어? 맨 처음에.", "", "reed"],
    ["reed", "바람이었다니까.", "", [1, 0]],
    {"face": {"reed": [1, 0.6]}, "view": [2166, 1066, 1.62, 2.6], "soften": -6, "wait": 2.4, "firm": True},      # 모루가 빤히 봅니다. 리드는 불만 봅니다
    ["reed", "……이정표 찾는 얼굴이 하도 죽을상이라.", "", [1, 0.6]],
    {"wait": 0.9, "firm": True},
    {"blend": ["hero"], "motion": {"hero": ""}, "soften": 0, "wait": 0.3},
]
ASK_PRIEST = [
    {"go": {"hero": [*BESIDE, 1, -0.2]}, "view": [2294, 1078, 1.5, 1.1], "still": True},
    ["hero", "뭐 적으세요?", "", "priest"],
    {"do": "camp record"},
    ["hero", "그거 기도서 아니에요?", "", "priest"],
    ["priest", "네. 제 기도보다 이쪽이 먼저 이루어질 것 같아서요.", "", [0, 1]],
    {"wait": 1.0, "firm": True},
]
BOWLS = [
    {"dark": [1, 0.5], "wait": 0.8, "firm": True},
    {**TABLE, "put": {"hero": [*BOARD, 0, 1], "reed": [*FLIP, -1, 1], "priest": [*LEAF, 0, 1]}, "motion": {"hero": "knelt", "reed": "sit", "priest": "note"}, "do": "camp table stack0 stack1 stack2 stack3", "view": [2296, 1126, 2.0, 0], "wait": 0.3, "firm": True},
    {"dark": [0, 0.7], "wait": 0.9},
    {"do": "camp bowls"},                              # 플레이어가 하나씩 놓습니다. 넷째가 닿는 순간 곡과 안내가 함께 멎고, 모루의 손이 그릇 위에 멈춥니다
    {"view": [2312, 1136, 2.3, 2.6], "wait": 2.1, "firm": True},
    {"blend": ["priest"], "do": "camp uneasy", "wait": 0.5, "firm": True},
    ["priest", "치, 치울까요?", {"face": {"reed": [-1, 1]}}, [0, 1]],
    {"do": "camp cover"},                              # 리드가 그 그릇을 집어 눈 위에 엎습니다
    ["reed", "눈 들어간다.", "", [-1, 1]],
    {"lose": ["last_snowball"], "do": "camp top"},     # 모루가 그 위에 눈뭉치를 얹습니다
    {"do": "camp ears"},                               # 한참 보던 토비가 짐에서 마른 잎 두 장을 꺼내 양옆에 꽂습니다
    ["priest", "……이러면 넷입니다.", {"face": {"reed": [-1, 1]}}, [0, 1]],
    {"view": [BOWL[0], BOWL[1] - 26, 3.375, 1.8], "wait": 1.5, "firm": True},
    ["reed", "닮았네.", "", [-1, 1]],
    {"music": [*SUPPER[:1], -18.0, SUPPER[2], 1.2], "wait": 1.8, "firm": True},
    {"dark": [1, 0.4], "wait": 0.6, "firm": True},
    {**TABLE, "music": [*SUPPER[:1], -14.0, SUPPER[2], 0.6], "put": {"hero": [BOWL[0] - 92, BOWL[1] - 8, 1, 0], "reed": [*FLIP, -1, 0], "priest": [*LEAF, 0, 1]}, "motion": {"hero": "eat", "reed": "eat", "priest": "hush"}, "do": "camp table ears", "view": [2318, 1112, 1.62, 0], "wait": 0.3, "firm": True},
    {"dark": [0, 0.5], "wait": 1.6},
    ["reed", "그래서, 설거지는 누가 해. 비겼는데.", "", "hero"],
    ["hero", "그것도 남겨 둘까?", "", "reed"],
    ["reed", "그래. 다음에 만나면 시키자.", "", "hero"],
    ["priest", "그때까지 안 씻을 겁니까?!", {"motion": {"priest": "spring"}, "view": [2318, 1096, 1.5, 0.3]}, [0, 1]],
    {"motion": {"priest": "loud"}, "wait": 1.2, "firm": True},
    {"dark": [1, 0.9], "wait": 1.3, "firm": True},
]

# --- 13. 산이 고나 보지 --------------------------------------------------------------
PASS = [530, 330, 1.42]                                # 고갯길과 그 곁의 바위산을 비추는 카메라. 밤에 산이 고는 소리도, 아침에 갈 길목도 같은 자리에서 봅니다
RUMBLE = [
    {"dark": [1, 0], **BED, "put": {"hero": [*BEDS["hero"], 0, 1], "reed": [*BEDS["reed"], 0, 1], "priest": [*BEDS["priest"], 0, 1]}, "motion": {"hero": "bed"}, "do": "camp sleep", "view": [2356, 1080, 1.5, 0], "wait": 0.7, "firm": True},
    {"dark": [0, 1.2], "wait": 2.6, "firm": True},
    {"do": "camp rumble", "wait": 4.9, "firm": True},  # 드르르르…….
    {"do": "camp wake priest", "wait": 0.8, "firm": True},
    ["priest", "리드 님. 코 고십니까?", "", [0, 1]],
    ["reed", "나 코 안 골아. ……그리고 나 안 자는데.", "", [0, 1]],
    {"do": "camp rise", "wait": 0.4, "firm": True},    # 둘이 천천히 일어나 앉아 바위 너머를 봅니다
    {"view": PASS + [5.0], "wait": 1.5, "firm": True},
    {"do": "camp rumble far", "wait": 4.9, "firm": True},      # 드르르르……. 카메라가 닿은 바위산에서도 눈가루가 흘러내립니다
    ["reed", "……산이 고나 보지.", "", [0, 1]],
    {"dark": [1, 1.4], "wait": 1.9, "firm": True},
]

# --- 14. 떠나며 --------------------------------------------------------------------
LEAVE = [
    {"dark": [1, 0], **DAWN, "loop": {"pot": ""}, "music": "map", "rest": True, "put": {"hero": [*BOARD, 0, 1], "reed": [2072, 1226, 1, 0], "priest": [1968, 1252, 1, 0]}, "motion": {"hero": "knelt", "reed": "", "priest": ""}, "do": "camp dawn", "view": [BOWL[0] - 20, BOWL[1] - 44, 3.375, 0], "wait": 0.7, "firm": True},
    {"dark": [0, 1.0], "wait": 2.2, "firm": True},     # 엎어 둔 그릇 위의 눈뭉치가 그대로 있습니다
    {"do": "camp pick"},                               # 잎 두 장을 먼저 챙기고, 눈뭉치를 듭니다
    {"view": [2226, 1106, 1.5, 1.9], "wait": 0.8, "firm": True},
    {"do": "camp hold"},                               # 일어나 들여다봅니다. 떠날 채비를 마친 둘이 기다리고 있습니다
    ["hero", "안 녹았어.", "", [0, 1]],
    {"gain": ["last_snowball"], "do": "camp stow"},
    ["reed", "가자. 저 위는 눈보라다.", "", "hero"],
    ["priest", "셋이서……. 아니, 갑시다!", "", "hero"],
    {"go": {"hero": [2120, 1236, -1, -0.5], "reed": [1930, 1262, -1, -0.5, 102], "priest": [1850, 1290, -1, -0.5, 102]}, "stride": 0.34, "view": PASS + [4.4], "do": "camp squall", "wait": 4.8, "firm": True},      # 셋이 북쪽으로 나섭니다. 갈 길목(고개)에는 눈발이 날립니다
    {"wait": 1.4, "firm": True},
    {"view": [2020, 1160, 0.96, 1.8], "do": "camp lull", "wait": 1.5},
]

EVENING = [
    {"id": "camp", "in": [0, 0, 2760, 1480], "after": "edge", "start": [2900, 1180], "talk": ARRIVE},      # 벼랑 위의 길을 다 덮어 지나칠 수 없습니다
    {"id": "ask_reed", "with": "reed", "after": "camp", "start": [2230, 1210], "sides": {"hero": "right", "reed": "left"}, "talk": ASK_REED},
    {"id": "ask_priest", "with": "priest", "after": "camp", "start": [2230, 1210], "talk": ASK_PRIEST},
    {"id": "bowls", "open": True, "after": ["ask_reed", "ask_priest"], "start": BOARD, "talk": BOWLS},
]
NIGHT = [
    {"id": "rumble", "open": True, "after": "beacon", "start": BEDS["hero"], "talk": RUMBLE},
    {"id": "leave", "open": True, "after": "rumble", "start": BOARD, "sides": {"hero": "right"}, "talk": LEAVE},
]
LOOKS = []
BOUNDS = [
    {"in": [2046, 1040, 2600, 1290], "after": "camp", "until": "bowls", "say": [["reed", "어디 가. 밥 다 돼 간다."]]},      # 지음
]


# --- 갈 곳을 모르고 서 있을 때 ---------------------------------------------------------
# 자리와 지키는 것은 first_snow_story.py 의 NUDGES 에 적혀 있습니다. 말은 모두 지음. 에일라는 없습니다
CREST = [3580, 1500, 4300, 2700]
GLADE = [4300, 0, 7000, 2700]
BRINK = [1100, 0, 4300, 1500]
NOTCH = [0, 0, 1100, 1500]


def hint(after, until, who, text, area=None, wait=12):
    return {"wait": wait, "after": after} | ({"until": until} if until else {}) | ({"in": area} if area else {}) | {"say": [[who, text]]}


NUDGES = [
    hint("edge", "camp", "reed", "해 진다. 나무 왼쪽 위로 가서 쉴 데부터 찾자.", GLADE),
    hint("edge", None, "priest", "호수는 왼쪽 위입니다! 벼랑을 따라가면 됩니다!", GLADE),
    hint("edge", None, "reed", "위로 쭉 올라가자. 벼랑길은 저 위야.", CREST),
    hint("edge", "camp", "priest", "바람 막을 데를 찾아야겠습니다. 왼쪽으로 더 가 보시지요!", BRINK),
    hint("edge", None, "reed", "벼랑만 따라가면 돼. 계속 왼쪽.", BRINK),
    hint("camp", "ask_priest", "priest", "어디 보자……. 첫 판이…….", wait=10),      # 무언가를 열심히 적습니다. 말을 걸어 보라는 뜻입니다
    hint("camp", "ask_reed", "reed", "서 있지 말고 이리 와서 불 쬐.", wait=10),
    hint("leave", None, "reed", "저 위로 고갯길이 났네. 올라가자.", NOTCH),
    hint("leave", None, "priest", "위쪽입니다! 벼랑 왼쪽으로 길이 나 있습니다!", NOTCH),
]
