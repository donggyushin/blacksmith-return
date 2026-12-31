"""서리 싸움터(frost_field)의 이야기: 북쪽 길의 셋째 날입니다. 땅의 표는 frost_field.py 이고 이 파일을 불러 맵 json 에 넣습니다.

말이나 자리만 고쳤으면 `frost_field.py x --tell game/assets/map` 으로 1초 만에 끝납니다.
표를 쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있고, 표로 적을 수 없는 일(두드리는 투구, 부싯돌, 활, 걸어오는 갑옷)은 game/scripts/world/frost_field.gd 에 있습니다.
대본은 그림 폴더의 round-2026-12-29-north/SCRIPT_day3.md 입니다. 낮에 나누는 말(1~4장)은 초안이고, 밤의 말(5~11장)은 기획자가 보고 그대로 만들어 달라고 한 것입니다. 말의 글자는 대본 그대로입니다.
"""

NAME = "frost_field"

# --- 1. 서리 어귀 (걸으며) -----------------------------------------------------------
REMARKS = [
    {"at": [1120, 5290], "near": 240, "say": [["priest", "입에서 김이 납니다. 지금 여름 맞지요?"], ["hero", "풀이 바삭바삭해요! 과자 밟는 것 같아요."], ["reed", "호수가 가까워졌다는 소리야."], ["elf", "들꽃이 얼음 속에 그대로 피어 있어요."]]},
]

# --- 2. 계세요? -------------------------------------------------------------------
HUSK = [3700, 5078]                                    # 언덕마루에 선 창 갑옷(frost_field.py 의 LONE). 리드가 이 투구를 두드립니다
RAP = [HUSK[0] - 79, HUSK[1] + 12, 1, 0]               # 두드리는 자리. 주먹(reed/knock)이 꼭 투구에 닿습니다
ROW = {"priest": [3206, 5146, 0, -1], "hero": [3318, 5118, 0, -1], "elf": [3440, 5150, 0, -1], "reed": [3530, 5116, 0, -1]}      # 언덕마루의 끝에 나란히. 여기에 그대로 엎드립니다
FIELD = [3400, 4700, 0.56]                             # 들판이 통째로 보이는 카메라
EDGE = [3380, 5010, 1.02]                              # 나란히 엎드린 넷
WIND = {"wind": ["wind_hush", -6.0]}
ANYONE = [
    {"go": {who: [*spot, 210] for who, spot in ROW.items()}, "view": [*FIELD, 2.8], "loop": WIND, "soften": -30, "still": True},
    {"wait": 1.3, "firm": True},                       # 갑옷 수백 벌이 북쪽을 보고 서 있습니다
    ["priest", "구, 군대입니다! 엎드리십시오!", {"view": [*EDGE, 0.7], "leap": ["priest"]}, [0, -1]],
    {"do": "drop"},                                    # 토비부터 차례로 납작 엎드립니다. 리드가 마지못해 맨 끝입니다
    {"view": [3400, 4760, 0.62, 2.4], "wait": 3.4, "firm": True},      # 바람 소리만 납니다
    ["hero", "……안 움직이는데요.", {"view": [*EDGE, 1.0], "wait": 0.5}, [0, -1]],
    {"motion": {"reed": "-prone"}, "wait": 0.9, "firm": True},
    {"go": {"reed": [*RAP, 140]}, "view": [3560, 5010, 1.24, 1.8], "still": True},
    {"do": "knock"},
    ["reed", "계세요?", {"wait": 0.2}, [1, 0]],
    {"wait": 1.7, "firm": True},
    ["reed", "빈집이야.", "", [-1, 0.2]],
    {"do": "up", "face": {"reed": [-1, 0.2]}},         # 모루와 에일라가 일어납니다. 토비는 아직입니다
    ["hero", "입고 있던 사람들은?", {"view": [3410, 5010, 1.12, 1.0], "wait": 0.6}, "reed"],
    {"face": {"reed": [-1, 1], "hero": [-1, 1], "elf": [-1, 1]}, "view": [2960, 5215, 1.0, 2.4], "wait": 3.0},      # 벗어 던진 장화와 장갑이 온 길을 거슬러 줄줄이 떨어져 있습니다
    ["reed", "쇠는 사람보다 먼저 얼거든. 다 벗어 놓고 뛴 거지. 맨발로.", {"view": [3130, 5140, 1.0, 5.0]}, [-1, 1]],
    ["priest", "그럼 다들 무사합니까?", {"view": [3440, 5010, 1.12, 1.3], "wait": 1.0}, [0, -1]],      # 엎드린 채로 묻습니다
    ["reed", "살긴 살았겠지. 좀 창피했겠지만.", "", "priest"],
    {"motion": {"priest": "-prone"}, "wait": 1.0},
    ["elf", "놓을 줄 아는 사람들이었네요.", {"face": {"elf": [0, -1]}, "wait": 0.4}, [0, -1]],
    {"view": [3400, 4760, 0.62, 2.6], "loop": {"wind": ""}, "soften": 0, "wait": 2.8},
]

# --- 4. 예배당의 마당 ---------------------------------------------------------------
TARGET = [4090, 2880]                                  # 마당에 선 창 갑옷(LONE)
FIRE = [4050, 3150]                                    # 토비가 피우는 모닥불


def at(dx, dy, *rest):
    """모닥불에서 잰 자리. 뒤에 보는 쪽이나 카메라의 크기를 이어 적습니다."""
    return [FIRE[0] + dx, FIRE[1] + dy, *rest]


CAMP = {"fire": FIRE, "gear": {
    "ring": [["yard_fire", *at(0, -2)]],               # 불을 두른 돌. 마당의 땅에는 구워져 있지 않습니다
    "wood": [["firewood", *at(104, 82)]],
    "pack": [["bigpack", *at(-268, 34)]],              # 토비의 짐. 짐을 지지 않은 그림으로 앉아 있는 동안에만 놓습니다
    "pot": [["camp_pot", *at(0, -40)], ["camp_pot_front", *at(0, -2)]],      # 발의 자리가 38px 다른 두 장이라 겹치면 한 그림이 됩니다
}}
FLINT = at(76, -32, -1, 1)                             # 부싯돌을 치는 토비
SEATS = {"hero": at(-108, -62, 1, 0.6), "reed": at(-164, 26, 1, 0), "elf": at(-20, -132, 0.1, 1), "priest": FLINT}
YARD = [
    {"go": {"priest": [3470, 3010, 0.2, -1, 250], "hero": [3350, 3080, 0.2, -1, 200], "reed": [3250, 3124, 0.3, -1, 190], "elf": [3400, 3170, 0.1, -1, 190]}, "view": [3480, 2900, 0.95, 1.8], "still": True},
    ["priest", "예배당입니다! 지붕이…….", {"leap": ["priest"], "words": {"지붕이": {"view": [3500, 1880, 0.6, 2.4]}}}, [0, -1]],
    {"wait": 2.6, "firm": True},                       # 벽뿐이고 위가 훤히 트여 있습니다
    ["priest", "……없네요.", "", [0, -1]],
    ["reed", "벽은 있네. 해 지기 전에 자리 펴자.", {"view": [3400, 2990, 1.05, 1.3], "wait": 1.0}, "priest"],
    ["priest", "불은 제가 피우겠습니다! 오늘은 꼭!", {"leap": ["priest"]}, "reed"],
    {"dark": [1, 0.5], "wait": 0.7, "firm": True},
    {"bare": True},
    {"put": SEATS, "motion": {"hero": "sit", "reed": "sit", "elf": "sit", "priest": "flint"}, "hour": ["slant", 0], "camp": {"gear": ["ring", "wood", "pack"], "fire": [0, 0]}, "do": "hush_flint", "view": at(-10, -70, 1.5, 0)},
    {"dark": [0, 0.6], "wait": 1.0, "firm": True},
    {"do": "flint"},                                   # 딱. 딱. 화르륵
    ["priest", "붙었습니다! 보셨습니까? 제가 붙였습니다!", {"do": "cheer", "view": at(6, -84, 1.3, 0.8)}, [0, 1]],
    {"wait": 1.8},
    {"dark": [1, 0.5], "wait": 0.7, "firm": True},     # 그 어둠에서 활 연습이 이어집니다
]

# --- 5. 활 연습 ---------------------------------------------------------------------
DINNER = {"hour": ["gold", 0], "camp": {"gear": ["ring", "wood", "pack", "pot"], "fire": [0.85, 0]}, "loop": {"pot": ["stew_simmer", -12.0]}}      # 토비가 냄비를 젓는 저녁
RANGE = {"hero": [3500, 2880, 1, 0], "elf": [3396, 2904, 1, 0]}      # 활을 쏘는 자리. 에일라가 곁에서 봅니다
BOW = [
    {"dark": [1, 0]},
    {"bare": True},
    {**DINNER, "put": SEATS, "motion": {"hero": "sit", "reed": "sit", "elf": "sit", "priest": "stir"}, "view": at(-10, -96, 1.4, 0), "wait": 0.3, "firm": True},
    {"dark": [0, 0.6], "wait": 1.2, "firm": True},
    ["elf", "모루 님. 밥이 되는 동안 활 쏴 보실래요?", "", "hero"],
    ["hero", "제가요? 저는 검밖에 안 잡아 봤는데요.", "", "elf"],
    {"dark": [1, 0.35], "wait": 0.45, "firm": True},
    {"put": RANGE, "face": {"hero": [1, 0]}, "motion": {"elf": ""}, "do": "bow", "view": [3800, 2860, 1.0, 0]},
    {"dark": [0, 0.45], "wait": 0.7, "firm": True},
    ["elf", "당기는 건 누구나 금방 해요. 어려운 건 놓는 거예요.", "", [1, 0]],
    {"do": "shoot"},                                   # 플레이어가 직접 쏩니다. 맞힐 때까지 하고, 빗나갈 때마다 쉬워집니다
    {"view": [3650, 2856, 1.06, 0.9], "wait": 0.9, "firm": True},
    ["hero", "맞았다! 에일라 님, 보셨어요?", {"words": {"에일라": {"motion": {"hero": ""}, "face": {"hero": "elf"}, "blend": ["hero"]}}}, [1, 0]],
    ["elf", "봤어요. 아주 잘 보내셨어요.", "", "hero"],
    {"wait": 0.6},
]

# --- 추운 손님 -----------------------------------------------------------------------
COLD = {"gear": ["ring", "wood", "pot"], "fire": [0, 0], "smoke": True}      # 꺼진 모닥불과, 짐을 도로 멘 토비
GUEST = [
    {"go": {"hero": [3978, 2952, 1, -0.5, 230], "elf": [3846, 2984, 1, -0.4, 180]}, "hour": ["sunset", 3.4], "view": [4030, 2846, 1.3, 2.4], "still": True},      # 투구를 씌워 주러 갑니다. 그 사이에 해가 집니다
    {"face": {"reed": [0.7, -1]}, "soften": -30, "wait": 0.4, "firm": True},
    {"hour": ["dusk", 7.0], "do": "refit"},            # 머리 없는 갑옷이 삐걱, 투구를 더듬어 주워 씁니다. 조금 비뚤어졌습니다
    ["hero", "……죄, 죄송합니다.", "", [1, -0.6]],
    {"do": "pass"},                                    # 모루를 그냥 지나쳐 모닥불로
    {"do": "warm"},                                    # 불을 쬡니다. 푸쉬. 꺼집니다
    ["priest", "제, 제 불이……!", {"face": {"hero": [0.5, 1], "elf": [1, 0.4]}, "do": "aghast"}, [0, 1]],
    ["elf", "추운가 봐요.", {"view": at(-40, -170, 1.25, 1.0)}, [1, 0.4]],
    {"do": "wake", "hour": ["frost", 5.0], "view": [3500, 940, 0.56, 5.6], "wait": 7.6, "firm": True},      # 들판 끝까지, 투구마다 푸른빛이 하나둘 켜집니다
    ["reed", "……다 추운가 본데.", "", [0, -1]],
    {"wait": 0.4},
    {"bare": False, "put": {"hero": [3896, 2996, 1, 0.3], "reed": [3806, 3062, 1, 0], "elf": [3742, 2966, 1, 0.1], "priest": [3676, 3040, 1, 0]}, "motion": {"reed": "", "priest": ""}, "camp": COLD, "view": [3900, 2950, 0.92, 0], "wait": 0.5, "firm": True},      # 마당. 무기를 들고 한데 붙어 섭니다
]
NIGHT = {
    "target": TARGET, "miss": [["elf", "손을 펴는 게 아니에요. 그냥, 보내 주는 거예요.", "", "hero"]],
    "warm": at(-20, -94), "watch": at(0, -140, 1.3),   # 갑옷이 불을 쬐는 자리와, 그때의 카메라
}


def _person(name, seat, motion):
    """한 사람의 하루: 줄곧 함께 걷고 싸우고, 마당의 저녁에만 모닥불 곁에 앉습니다."""
    return [{"id": name, "party": True}, {"id": name, "after": "yard", "until": "guest", "at": seat[:2], "face": seat[2:], "motion": motion}]


TOWN = {
    "chapter": NAME, "stage": NAME, "camp": CAMP, "night": NIGHT,
    "folk": _person("reed", SEATS["reed"], "sit") + _person("elf", RANGE["elf"], "") + _person("priest", SEATS["priest"], "stir"),
    "scenes": [
        {"id": "anyone", "in": [3060, 4980, 3960, 5400], "start": [2860, 5230], "talk": ANYONE},
        {"id": "yard", "in": [2960, 2860, 3800, 3420], "start": [2560, 3170], "profile": True, "talk": YARD},
        {"id": "bow", "open": True, "after": "yard", "start": RANGE["hero"][:2], "profile": True, "talk": BOW},
        {"id": "guest", "open": True, "after": "bow", "start": RANGE["hero"][:2], "profile": True, "talk": GUEST},
    ],
    "states": [
        {"dark": [1, 0], "after": "yard", "until": "bow"},
        {**DINNER, "bare": True, "after": "bow", "until": "guest"},
        {"hour": ["frost", 0], "camp": COLD, "after": "guest"},
    ],
}
DATA = {"town": TOWN, "remarks": REMARKS}
