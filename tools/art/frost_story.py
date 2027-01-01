"""서리 싸움터(frost_field)의 이야기: 북쪽 길의 셋째 날입니다. 땅의 표는 frost_field.py 이고 이 파일을 불러 맵 json 에 넣습니다.

말이나 자리만 고쳤으면 `frost_field.py x --tell game/assets/map` 으로 1초 만에 끝납니다.
표를 쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있고, 표로 적을 수 없는 일(두드리는 투구, 부싯돌, 활, 걸어오는 갑옷, 화로)은 game/scripts/world/frost_field.gd 에 있습니다.
대본은 그림 폴더의 round-2026-12-29-north/SCRIPT_day3.md 입니다. 낮에 나누는 말(1~4장)은 초안이고, 밤의 말(5~11장)은 기획자가 보고 그대로 만들어 달라고 한 것입니다. 말의 글자는 대본 그대로입니다.
"""

NAME = "frost_field"

# --- 1. 서리 어귀 (걸으며) -----------------------------------------------------------
REMARKS = [
    {"at": [1120, 5290], "near": 240, "say": [["priest", "입에서 김이 납니다. 지금 여름 맞지요?"], ["hero", "풀이 바삭바삭해요! 과자 밟는 것 같아요."], ["reed", "호수가 가까워졌다는 소리야."], ["elf", "들꽃이 얼음 속에 그대로 피어 있어요."]]},
    {"at": [5060, 4900], "near": 330, "say": [["reed", "갈림길이네. 왼쪽 위로 가자. 다리가 그쪽이야."]]},      # 언덕에서 들판으로 내려서는 목. 누구나 이 둥근 자리를 밟고 지나갑니다. 오던 쪽(오른쪽)으로 계속 가면 막다른 폭포라 여기서 일러 줍니다. 지음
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
HEARTH = [3500, 2130]                                  # 예배당의 화로(frost_field.py 의 HX, HY)


def at(dx, dy, *rest):
    """모닥불에서 잰 자리. 뒤에 보는 쪽이나 카메라의 크기를 이어 적습니다."""
    return [FIRE[0] + dx, FIRE[1] + dy, *rest]


def by(dx, dy, *rest):
    """화로에서 잰 자리."""
    return [HEARTH[0] + dx, HEARTH[1] + dy, *rest]


PACK = by(350, 60)                                     # 물결 사이의 틈에 토비가 짐을 내려놓는 자리
CAMP = {"fire": FIRE, "gear": {
    "ring": [["yard_fire", *at(0, -2)]],               # 불을 두른 돌. 마당의 땅에는 구워져 있지 않습니다
    "wood": [["firewood", *at(104, 82)]],
    "pack": [["bigpack", *at(-268, 34)]],              # 토비의 짐. 짐을 지지 않은 그림으로 앉아 있는 동안에만 놓습니다
    "haul": [["bigpack", *PACK]],                      # 예배당 안에 내려놓은 같은 짐
    "stow": [["bigpack", *by(-250, -92)]],             # 넷이 붙어 앉은 새벽에는 리드의 곁에
    "stow_dawn": [["bigpack", *by(250, -116)]],        # 해가 뜬 뒤에는 에일라의 곁에. 리드의 곁에는 대장이 누워 있습니다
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

# --- 6. 불을 켜 둘까 -----------------------------------------------------------------
STOKE = by(-105, 84)                                   # 모루가 대검의 불을 옮겨 붙이는 자리(북동쪽을 봄). 내려친 날이 돌 테를 넘어 꼭 장작에 닿습니다
ROUND = by(10, -58, 1.2)                               # 화로를 둘러선 넷을 담는 카메라
MARCH = [1800, 2180, 0.7]                              # 서쪽 틈의 바깥에서 갑옷들이 몰려오는 데
INSIDE = [
    {"dark": [1, 0.2], "wait": 0.25, "firm": True},
    {"put": {"reed": [3366, 2452, 0.2, 1], "hero": [3462, 2436, 0, 1], "elf": [3558, 2446, 0, 1], "priest": [3654, 2424, -0.2, 1]}, "view": [3500, 2440, 1.2, 0], "do": "bar", "wait": 0.7, "firm": True},      # 그 어둠에서 쾅. 큰 문이 닫힙니다
    {"dark": [0, 0.3], "wait": 1.3, "firm": True},
    {"go": {"reed": by(-44, -140, 0.2, 1, 200), "elf": by(92, -128, -0.4, 1, 200), "priest": by(186, 6, -1, 0, 230)}, "do": "kindle"},      # 플레이어가 W 를 눌러 화로에 불을 붙입니다
    {"view": by(0, -60, 0.8, 1.8), "wait": 2.6, "firm": True},      # 방이 환해집니다
    {"loop": {"march": ["armour_march", -17.0]}, "view": [*ROUND, 1.6], "wait": 1.4, "firm": True},      # 밖에서 쇠 발소리가 몰려옵니다
    {"face": {"hero": [-1, -0.1], "reed": [-1, 0.2], "elf": [-1, 0.3], "priest": [-1, 0]}, "loop": {"march": ["armour_march", -9.0]}, "wait": 0.9, "firm": True},
    ["priest", "부, 불을 끄면 안 옵니까?", {"motion": {"priest": "panic"}}, [-1, 0.2]],
    ["elf", "네. 따뜻한 데만 찾아오니까요.", "", "priest"],
    ["reed", "대신 아침엔 우리도 저기 나란히 서 있겠지.", {"words": {"저기": {"do": "march", "view": [*MARCH, 0]}}}, [-1, 0.1]],
    {"wait": 0.8, "firm": True},
    {"motion": {"priest": ""}, "face": {"priest": [-1, 0.2]}, "view": [*ROUND, 0], "wait": 1.2, "firm": True},
    ["priest", "……켜 둡시다.", "", [-1, 0.2]],
    ["hero", "해 뜰 때까지만 지키면 되죠?", "", "priest"],
    ["priest", "장작은 저한테 맡겨 주십시오. 이 불만은 안 꺼뜨리겠습니다.", {"leap": ["priest"]}, "hero"],
    {"loop": {"march": ""}},
]

# --- 7. 첫째 틈: 태울 것 --------------------------------------------------------------
NOOK = by(244, -30, 1.3)                               # 화로의 오른쪽, 토비가 짐을 뒤집는 자리를 담는 카메라
REST = by(180, 38)                                     # 화로 곁에 앉은 리드
COMING = [2330, 2190, 0.8]                             # 서쪽 틈으로 다시 몰려오는 갑옷들
READY = {"hero": by(-70, 150, 0, 1), "reed": by(90, 140, 0, 1), "elf": by(-170, 50, -1, 0), "priest": by(190, 10, -1, 0)}      # 다음 물결을 맞는 자리
GAP1 = [
    {"dark": [1, 0.3], "wait": 0.35, "firm": True},
    {"put": {"reed": [*REST, 0, 1], "priest": by(350, 14, 0, 1), "hero": by(-156, 92, -1, 0.2), "elf": by(-106, -98, -0.4, -1)}, "camp": {**COLD, "gear": [*COLD["gear"], "haul"]}, "view": [*NOOK, 0], "do": "rummage", "wait": 0.3, "firm": True},      # 토비가 짐을 뒤집어 태울 것을 찾습니다. 살림이 하나씩 날아 나옵니다
    {"dark": [0, 0.35], "wait": 2.5, "firm": True},
    {"do": "pick"},                                    # 곁에 와 꽂힌 우산을 리드가 뽑아 봅니다
    ["reed", "우산은 태워도 되겠다. 둘이나 있네.", {"words": {"둘이나": {"do": "second"}}}],
    ["priest", "안 됩니다! 비가 오면 어쩝니까!", {"do": "pop"}],
    {"do": "swap"},                                    # 우산을 도로 꽂아 두고, 이번에는 종이 뭉치를 집어 듭니다
    ["reed", "이 종이 뭉치는? 잘 타겠는데.", {"words": {"잘 타": {"do": "offer"}}}],
    ["priest", "그건 안 됩니다!", {"do": "snatch"}],      # 토비가 리드를 뛰어넘어 뭉치를 낚아챕니다
    {"face": {"hero": "priest", "elf": "priest"}, "soften": [-40, True], "view": by(210, -36, 1.38, 2.4), "wait": 1.8, "firm": True},      # 처음 듣는 큰 소리에 셋이 돌아봅니다. 불 소리만 납니다
    ["priest", "……죄송합니다. 편지입니다. 얼음 마을에서 온.", {"do": "ashamed", "words": {"얼음": {"do": "lift"}}}],
    {"wait": 0.9, "firm": True},                       # 곡은 다음 싸움이 시작될 때 돌아옵니다
    {"do": "near", "loop": {"march": ["armour_march", -9.0]}, "view": [*COMING, 0], "wait": 0.5, "firm": True},      # 다시 쇠 발소리
    {"do": "tidy", "motion": {"reed": "", "priest": ""}, "camp": COLD, "put": READY, "wait": 1.3, "firm": True},
    {"loop": {"march": ""}},
]

# --- 8. 둘째 틈: 올해는 여름이 오게 ------------------------------------------------------
NORTH = [4070, 1230, 0.8]                              # 북쪽 틈으로 몰려오는 갑옷들
GAP2 = [
    {"dark": [1, 0.3], "wait": 0.35, "firm": True},
    {"bare": True},
    {"put": {"priest": by(-164, 26, 1, 0), "hero": by(168, 50, -1, 0), "reed": by(126, -84, -1, 1), "elf": by(-104, -100, 0.6, 1)}, "motion": {"hero": "sit", "reed": "sit"}, "view": by(0, -64, 1.25, 0), "wait": 0.3, "firm": True},
    {"dark": [0, 0.5], "wait": 0.6, "firm": True},
    {"do": "stoke", "wait": 0.7, "firm": True},        # 토비가 부서진 의자 조각을 불에 던져 넣습니다
    ["hero", "아까 그 편지, 누가 보낸 거예요?", "", "priest"],
    ["priest", "모릅니다. 이름이 없거든요. 해마다 한 통씩 신전에 옵니다.", "", "hero"],
    ["priest", "\"올해는 여름이 오게 빌어 주세요.\"", {"view": by(14, -60, 1.4, 2.4), "wait": 0.5}, [1, 0.8]],      # 불을 보며 외웁니다
    ["priest", "그걸 제가 맡았습니다. 여섯 해 동안 하루도 안 빼고 빌었습니다.", "", [1, 0.8]],
    ["hero", "그래서요?", "", "priest"],
    {"do": "point", "wait": 0.8, "firm": True},        # 무너진 벽 너머의 하얀 벌판을 가리킵니다
    {"view": [4010, 900, 0.64, 2.8], "wait": 3.3, "firm": True},
    ["priest", "보시는 대로입니다.", "", [1, 0]],
    ["reed", "솜씨가 별로네.", "", [1, -1]],
    {"motion": {"priest": ""}, "face": {"priest": [1, 0.8], "hero": [-1, -0.1], "reed": [-1, 1], "elf": [-0.4, 1]}, "view": by(10, -62, 1.35, 0), "wait": 0.7, "firm": True},
    ["priest", "네. 제 기도는 한 번도 이루어진 적이 없습니다. 신전에서 유명합니다.", "", "reed"],
    {"wait": 0.9, "firm": True},
    {"do": "north", "loop": {"march": ["armour_march", -9.0]}, "view": [*NORTH, 0], "wait": 0.5, "firm": True},      # 이번에는 북쪽에서
    {"do": "tidy", "motion": {"reed": "", "hero": ""}, "bare": False, "put": READY, "wait": 1.3, "firm": True},
    {"loop": {"march": ""}},
]

# --- 9. 셋째 틈: 고마웠어요, 10. 기도 -----------------------------------------------------
CLOSE = by(0, -58, 1.5)                                # 화로 뒤에 붙어 앉은 넷
DOOR = [3500, 2590, 1.2]                               # 큰 문
FACED = [3500, 2404, 0.93]                             # 문으로 들어서는 대장과, 불 앞에 선 넷
CROWN = [3500, 2606, 1.12]                             # 이쪽으로 돌아선 대장과, 문밖에 늘어선 갑옷들
GLASS = [4330, 1540, 1.0]                              # 동쪽 벽의 캄캄한 색유리
GAP3 = [
    {"dark": [1, 0.6], "soften": -9, "wait": 0.9, "firm": True},
    {"bare": True},
    {"put": {"reed": by(-138, -100, 0, 1), "priest": by(-46, -96, 0, 1), "hero": by(46, -98, 0, 1), "elf": by(136, -102, 0, 1)}, "motion": {"reed": "sit", "hero": "sit", "elf": "sit"}, "camp": {**COLD, "gear": [*COLD["gear"], "stow"]}, "do": "palm", "view": [*CLOSE, 0], "wait": 0.7, "firm": True},      # 의자도 다 탔습니다. 불이 손바닥만 해졌습니다
    {"dark": [0, 1.2], "wait": 2.2, "firm": True},
    {"do": "unfold"},                                  # 토비가 마지막 편지를 폅니다
    ["priest", "올해 편지는 짧았습니다.", "", [0, 1]],
    ["priest", "\"이제 안 빌어 주셔도 돼요. 그동안 고마웠어요.\"", "", [0, 1]],
    {"soften": -40, "wait": 2.6, "firm": True},        # 불 소리만 납니다
    ["hero", "……화내는 게 아니네요.", "", "priest"],
    ["priest", "차라리 화를 내셨으면 죄송하다고 썼을 겁니다.", "", [0, 1]],
    ["priest", "그런데 고맙다는 말에는, 뭐라고 답해야 할지 모르겠더군요. 해 드린 게 하나도 없는데.", "", [0, 1]],
    ["priest", "그래서 직접 여쭤보러 갑니다. 대체 뭐가 고마우셨냐고요.", "", [0, 1]],
    ["reed", "그거 하나 물어보러 여기까지 왔다고?", "", "priest"],
    ["priest", "네.", "", [0, 1]],
    {"face": {"reed": [0, 1]}, "wait": 0.9, "firm": True},
    ["reed", "겁쟁이치고는 멀리도 왔네.", "", [0, 1]],
    {"do": "fold", "wait": 0.8, "firm": True},
    ["hero", "토비 님, 지금 한번 빌어 봐요. 해가 빨리 뜨게요.", "", "priest"],
    ["priest", "제 기도는 안 이루어진다니까요.", "", [0, 1]],
    ["hero", "그래도요. 저도 같이 할게요.", "", "priest"],
    {"do": "pray"},                                    # 토비가, 모루가, 에일라가 손을 모읍니다. 리드는 딴 데를 보다가 눈만 감습니다
    ["priest", "……해가, 조금만 빨리 뜨게 해 주십시오.", "", [0, 1]],
    {"loop": {"wind": ["wind_hush", -9.0]}, "view": [*GLASS, 3.4], "wait": 4.8, "firm": True},      # 바람 소리. 아무 일도 일어나지 않습니다
    {"do": "amen", "view": [*CLOSE, 0], "wait": 1.0, "firm": True},
    ["priest", "……역시.", "", [0, 1]],
    {"wait": 0.7, "firm": True},
    {"do": "bang", "loop": {"wind": ""}, "view": [*DOOR, 0], "wait": 1.2, "firm": True},      # 쾅. 큰 문이 흔들립니다
    {"bare": False, "motion": {"reed": "", "hero": "", "elf": "", "priest": ""}, "camp": COLD, "put": {"hero": by(-58, 146, 0, 1), "reed": by(84, 140, 0, 1), "elf": by(-184, 104, 0.3, 1), "priest": by(204, 92, -0.3, 1)}, "do": "breach", "view": [*FACED, 0], "wait": 2.7, "firm": True},      # 쾅. 문이 부서지고, 깃발을 멘 대장이 들어섭니다
    {"view": [*CROWN, 0.9], "do": "summon"},           # 이쪽으로 돌아서서 자루를 찍으면, 문밖에 늘어선 갑옷들의 눈이 한꺼번에 켜집니다. 싸움에서도 이 몸짓으로 갑옷들을 다시 일으킵니다
    {"view": [*FACED, 0.8], "wait": 0.9, "firm": True},
    ["reed", "빨리 오긴 왔네. 해 말고.", "", [0, 1]],
]

# --- 11. 해돋이 ----------------------------------------------------------------------
# 곡 「Home Was You」의 큰 자리에 맞춥니다: 19.8초에 해가 솟고, 31.8초에 온 들판이 무너지고, 41.2초에 대장이 눕습니다. "beat 19.8" 은 곡의 그 자리까지 기다리는 것입니다
SONG = ["home_was_you", -5.0, 62.0]                    # 되풀이될 때는 62초로 돌아갑니다
KNEES = by(-268, -34)                                  # 대장이 무릎을 꿇는 자리. 바닥에 눕는 색유리의 해가 꼭 그 앞에 놓입니다
PLAIN = [4500, 985, 0.55]                              # 색유리 창 너머로 온 들판과 동쪽 산등성이가 보이는 카메라
FRONT = [[5129, 1206], [5252, 1207]]                   # 하나, 둘. 맨 앞줄에 선 창 갑옷들
NEARBY = [5196, 1118, 1.12]                            # 그 둘을 담는 카메라
SUNRISE = [
    {"dark": [1, 0.35], "music": "", "wait": 0.5, "firm": True},
    {"bare": False, "camp": COLD, "motion": {"reed": "", "elf": "", "priest": ""}, "put": {"hero": by(150, 66, -1, -0.2), "reed": by(46, 176, -1, -0.6), "elf": by(292, -92, -1, 0), "priest": by(222, 146, -1, -0.4)}, "hour": ["frost", 0], "do": "beaten", "loop": {"march": ["armour_march", -15.0], "wind": ["wind_hush", -15.0]}, "view": by(-40, -84, 1.08, 0), "wait": 0.4, "firm": True},      # 에일라는 모루가 어깨에 멘 대검의 끝에서 떨어져 섭니다
    {"dark": [0, 0.5], "wait": 1.1, "firm": True},
    {"wait": 1.0, "firm": True},                       # 대장은 싸움의 끝에서 꿇은 그대로입니다. 그래도 갑옷들은 멈추지 않고 불로 걸어옵니다
    {"view": by(-40, -56, 0.8, 3.0), "wait": 3.0, "firm": True},      # 물러나면, 벽의 틈마다 갑옷들이 아직도 걸어 들어오고 있습니다
    {"music": [*SONG, 0.05], "do": "song", "hour": ["first", 6.0], "loop": {"march": ["armour_march", -24.0]}, "view": [*GLASS, 0]},      # 캄캄한 색유리
    {"do": "beat 2.2"},
    {"do": "glass"},                                   # 위에서부터 환해집니다
    {"do": "beat 6.4"},
    {"do": "spill", "loop": {"march": ["armour_march", -15.0]}, "view": by(40, -76, 1.1, 4.8)},      # 바닥에 색색의 긴 빛이 눕습니다
    {"do": "beat 11.8"},
    {"do": "hush", "view": by(4, -50, 0.86, 3.6)},     # 갑옷들이 모두 멈춥니다
    {"loop": {"march": ""}},
    {"do": "beat 12.7"},
    {"do": "greet"},                                   # 동쪽으로 돌아서서, 불을 쬐듯 두 손을 내밉니다. 대장도 천천히 손을 듭니다
    {"do": "beat 16.3"},
    {"view": [4540, 1010, 0.64, 3.5]},                 # 온 들판으로 물러납니다
    {"do": "beat 19.7"},
    {"do": "rise", "view": [*PLAIN, 6.0]},
    {"do": "beat 25.9"},
    {"view": [*NEARBY, 0]},
    {"do": "beat 27.0"},
    {"do": "one"},                                     # 하나
    {"do": "beat 29.4"},
    {"do": "two"},                                     # 둘
    {"do": "beat 31.2"},
    {"view": [*PLAIN, 0]},
    {"do": "beat 31.7"},
    {"do": "all"},                                     # 그리고 온 들판이 와르르
    {"do": "beat 38.4"},
    {"hour": ["hush", 0], "do": "gone", "face": {"hero": [-1, -0.3], "reed": [-1, -0.6], "elf": [-1, 0], "priest": [-1, -0.3]}, "view": by(66, -84, 1.16, 0)},
    {"do": "beat 39.6"},
    {"do": "lay"},                                     # 마지막으로 대장이 고개를 들었다가 내려앉습니다
    {"do": "beat 44.6"},
    ["elf", "이제 안 춥대요.", "", [-1, 0]],
    {"soften": -30, "wait": 1.6, "firm": True},
    {"dark": [1, 0.9], "wait": 1.6, "firm": True},
    {"bare": True, "music": "", "soften": 0},
    {"put": {"reed": by(-138, -100, 0, 1), "priest": by(-46, -96, 0, 1), "hero": by(46, -98, 0, 1), "elf": by(136, -102, 0, 1)}, "motion": {"reed": "sit", "hero": "sit", "elf": "sit"}, "camp": {**COLD, "gear": [*COLD["gear"], "stow_dawn"]}, "do": "together", "loop": {"wind": "", "birds": ["morning_birds", -17.0]}, "view": [*CLOSE, 0], "wait": 0.6, "firm": True},      # 조용해진 예배당. 화로에는 아직 작은 불이 남아 있습니다
    {"dark": [0, 1.4], "wait": 2.6, "firm": True},
    ["priest", "……역시 안 들어주셨습니다.", "", [0, 1]],
    ["hero", "네? 떴잖아요, 해!", "", "priest"],
    ["priest", "저건 제시간에 뜬 겁니다. 하나도 안 빨랐어요.", "", [0, 1]],
    ["hero", "그래도 저는 밤이 하나도 안 길었어요. 토비 님이 같이 기다려 줘서.", "", "priest"],
    {"wait": 1.2, "firm": True},                       # 토비가 멈춥니다
    {"do": "reread", "wait": 0.7, "firm": True},       # 편지를 다시 펴 봅니다
    ["priest", "\"그동안…… 고마웠어요.\"", "", [0, 1]],
    {"music": [*SONG[:1], -7.0, 62.0, 1.0, 220.6], "wait": 1.5, "firm": True},      # 같은 곡의 끝에 나오는 피아노 독주
    ["priest", "아.", "", [0, 1]],
    {"wait": 1.0, "firm": True},
    ["reed", "뭐가 고마웠는지 알겠어?", "", "priest"],
    {"do": "wipe"},                                    # 소매로 얼굴을 문지릅니다
    ["priest", "저 지금 우는 거 아닙니다. 눈에 해가 들어가서요.", {"do": "dab"}, [0, 1]],
    ["reed", "그럼 안 가도 되겠네. 물어볼 게 없어졌으니까.", "", "priest"],
    {"do": "beam"},
    ["priest", "아닙니다. 이제야 답장할 말이 생겼는걸요.", "", [0, 1]],
    {"wait": 1.8, "firm": True},
]

# --- 12. 떠나며 ----------------------------------------------------------------------
OUTSIDE = {"hero": [4120, 1136, 0.6, -1], "reed": [4026, 1180, 0.6, -1], "elf": [4166, 1206, 0.6, -1], "priest": [4084, 1262, 0.6, -1]}      # 무너진 북쪽 벽의 밖
LEAVE = [
    {"dark": [1, 0.7], "wait": 0.9, "firm": True},
    {"bare": False, "motion": {"reed": "", "elf": "", "priest": ""}, "camp": COLD, "put": {"hero": by(122, -96, -1, 0.8), "priest": by(212, -40, -1, 0.5), "elf": by(236, -148, -1, 0.6), "reed": by(34, -158, 0.3, 1)}, "do": "settled", "loop": {"birds": ["morning_birds", -17.0]}, "view": by(110, -84, 1.25, 0), "wait": 0.3, "firm": True},
    {"dark": [0, 0.8], "wait": 1.1, "firm": True},
    ["hero", "불은요? 끄고 갈까요?", "", [-1, 0.8]],
    ["priest", "그냥 두고 갑시다. 또 추운 분이 오실지도 모르니까요.", "", "hero"],
    {"go": {"reed": [4030, 1140, 0, -1, 200], "elf": [4120, 1170, 0, -1, 200], "hero": [4056, 1206, 0, -1, 200], "priest": [4096, 1262, 0, -1, 200]}, "wait": 0.9, "firm": True},      # 넷이 북쪽으로 나섭니다
    {"view": [3800, 1800, 0.7, 5.6], "wait": 6.8, "firm": True},      # 빈 예배당에 색색의 빛이 누워 있고, 화로에 작은 불이 타고 있습니다
    {"dark": [1, 1.1], "wait": 1.3, "firm": True},
    {"put": {"hero": [4078, 1420, 0.3, -1], "reed": [4010, 1500, 0.3, -1], "elf": [4140, 1500, 0.3, -1], "priest": [4076, 1580, 0.3, -1]}, "hour": ["morning", 0], "loop": {"birds": ""}, "music": [*SONG[:1], -10.0, 62.0, 2.5, 62.0], "view": [4330, 1000, 0.6, 0], "wait": 0.4, "firm": True},
    {"dark": [0, 1.2], "go": {who: [*spot, 150] for who, spot in OUTSIDE.items()}, "still": True, "wait": 1.4, "firm": True},      # 무너진 갑옷들 위로 아침 해가 비칩니다
]

NIGHT = {
    "knees": KNEES[:2], "first": FRONT,
    "throne": [3500, 2640],                            # 들어선 대장이 멈춰 서는 자리. 싸움의 대장도 여기서 시작합니다(북쪽을 봄)
    "pack": PACK, "rest": REST, "stoke": STOKE, "hearth": HEARTH, "march": MARCH,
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
        {"id": "inside", "open": True, "won": 1, "after": "guest", "start": [3462, 2436], "talk": INSIDE},
        {"id": "gap1", "open": True, "won": 2, "after": "inside", "start": by(-70, 150), "talk": GAP1},
        {"id": "gap2", "open": True, "won": 3, "after": "gap1", "start": by(-70, 150), "talk": GAP2},
        {"id": "gap3", "open": True, "won": 4, "after": "gap2", "start": by(-70, 150), "talk": GAP3},
        {"id": "sunrise", "open": True, "won": 5, "after": "gap3", "start": by(150, 66), "talk": SUNRISE},
        {"id": "leave", "open": True, "won": 5, "after": "sunrise", "start": by(118, -92), "talk": LEAVE},
    ],
    # 마당으로 가지 않고 예배당의 서쪽으로 돌아가면, 문이 닫힌 북쪽 끝까지 아무 말 없이 걷게 됩니다. 지음
    "bounds": [{"in": [0, 2880, 7000, 5600], "until": "yard", "say": [["reed", "해 떨어지겠다. 바람 막을 벽부터 찾자."], ["elf", "저쪽에 벽이 보여요."]]},
               # 들어온 쪽(남쪽 끝)과, 걸을 수는 있는데 이어지는 데가 없는 서쪽 들판의 끝. 둘 다 초안
               {"in": [0, 0, 7000, 5540], "say": [["elf", "그쪽 숲은 어제 다 봤어요."]]}, {"in": [110, 0, 7000, 5600], "say": [["reed", "그쪽은 끝까지 갑옷뿐이야."]]}],
    "states": [
        {"dark": [1, 0], "after": "yard", "until": "bow"},
        {**DINNER, "bare": True, "after": "bow", "until": "guest"},
        {"hour": ["frost", 0], "camp": COLD, "after": "guest", "until": "sunrise"},
        {"hour": ["hush", 0], "camp": COLD, "music": [*SONG[:1], -7.0, 62.0, 1.0, 220.6], "after": "sunrise", "until": "leave"},
        {"hour": ["morning", 0], "camp": COLD, "music": [*SONG[:1], -10.0, 62.0, 2.5, 62.0], "after": "leave"},
    ],
    # 걷다가 갈 곳을 몰라 헤맬 때. 곧장 걸으면 듣지 않습니다. 네모(in) 안의 어디에서 들어도 맞는 쪽이라, 땅을 옮기면 함께 봅니다(시험 --kiln --part=hints). 모두 지음
    "nudges": [
        {"wait": 12, "after": "anyone", "until": "yard", "in": [500, 4950, 4600, 5600], "say": [["reed", "들판으로 내려가는 길은 오른쪽이야."]]},
        {"wait": 12, "after": "anyone", "until": "yard", "in": [2700, 3600, 6600, 4750], "say": [["elf", "다리는 왼쪽이에요. 아까 언덕에서 봤어요."]]},
        {"wait": 12, "after": "leave", "in": [2500, 700, 4700, 1700], "say": [["reed", "해도 떴겠다, 가자. 오른쪽 위로."]]},
        {"wait": 12, "after": "leave", "in": [4700, 560, 5900, 1000], "say": [["priest", "오른쪽으로 쭉 갑시다! 오늘은 걷기 좋은 날입니다!"]]},
    ],
}
DATA = {"town": TOWN, "remarks": REMARKS}
