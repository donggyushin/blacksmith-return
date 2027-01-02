"""눈보라의 고개(blizzard_pass)에서 셋이 잠든 곰의 등에 기대어 보내는 저녁과 밤, 그 이튿날 새벽에 고갯마루에서 얼어붙은 호수를 내려다보는 데까지입니다(대본의 11번부터 14번). blizzard_pass_story.py 가 불러 표에 넣습니다.

대본은 기획자가 다 읽고 좋다고 한 것이라 글자 그대로 둡니다(2027-01-02). "지음"이라고 적은 것만 대본에 없던 말과 몸짓입니다. 표로 적을 수 없는 일("camp ...")은 game/scripts/world/pass_camp.gd 에 있습니다.
자리는 blizzard_pass_bear.py 와 같이 언덕의 발치(HOME)에서 잽니다. 이때의 곰은 HOME 의 위쪽에 옆으로 누워 있습니다: 그림이 x -284~+296, y -512~-162 를 차지하고, 코가 왼쪽입니다.
저녁과 밤과 새벽은 어둠을 사이에 두고 바로 이어집니다: 앞 장면이 {"dark": [1, 초]} 로 끝나고, 뒤 장면이 어둠 속에서 놓을 것을 다 놓은 뒤 {"dark": [0, 초]} 로 엽니다. 그래서 도중에 꺼도 그 장면의 처음부터 다시 시작합니다.
새벽(dawn)이 끝나면 조작이 돌아옵니다. 혼자 고갯마루에 오르면 불빛이 켜지고(glimmer), 내려와 Q 로 둘을 깨우고(wake), 셋이 함께 올라가면(lake) 북쪽 길이 끝납니다.
호수의 그림은 tools/art/lake_views.py, 켜지는 불빛은 game/scripts/world/lake.gd 에 있습니다.
"""
import blizzard_pass_bear as bear

at = bear.at
END = "(얼어붙은 호수로 가는 길은 아직 만드는 중입니다)"      # 북쪽 문(blizzard_pass.py 의 EXITS)과 같은 한 줄

# --- 자리 -------------------------------------------------------------------------
SEATS = {"hero": at(-120, -124, 0, 1), "reed": at(0, -124, 0, 1), "priest": at(125, -116, 0, 1)}      # 저녁: 컵을 들고 곰의 등에 기대앉은 셋
BEDS = {"hero": at(-105, -136, 0, 1), "reed": at(0, -136, 0, 1), "priest": at(105, -136, 0, 1)}       # 밤: 담요 하나를 함께 덮은 셋. 사이가 105px 여야 담요의 그림과 맞습니다
FIRE = at(430, 262)                                    # 곰을 또 깨우지 않게 저만치 눈밭에 피운 불
BALL = at(-560, 300)                                   # 눈뭉치를 내려놓는 눈 위. 불에서도 곰에서도 멉니다
KNEEL = [BALL[0] - 46, BALL[1] - 4]                    # 모루가 무릎 꿇는 자리. 오른손이 눈뭉치에 닿습니다

CAMP = {
    "fire": FIRE,
    "folds": True,                                     # 곰과 뛰어다니던 눈밭이라, 불을 피우기 전에는 그 자리를 밟고 지나갈 수 있어야 합니다
    "gear": {
        "ring": [["yard_fire", FIRE[0], FIRE[1] - 2]],                                                   # 그을린 돌
        "pot": [["camp_pot", FIRE[0], FIRE[1] - 40], ["camp_pot_front", FIRE[0], FIRE[1] - 2]],          # 걸어 둔 냄비. 불보다 뒤에 오는 것과 앞에 오는 것을 겹칩니다
        "pack": [["bigpack", FIRE[0] + 104, FIRE[1] - 26]],                                              # 토비의 짐
    },
    # 여기부터는 pass_camp.gd 가 읽습니다
    "ball": BALL, "kneel": KNEEL, "cup": at(-164, -112),      # 모루가 일어서며 내려놓은 컵
    "sky": [*at(0, -392), 102],                        # 밤하늘. 놓는 자리(이보다 북쪽에 선 것은 하늘에 가립니다)와, 거기서 눈밭의 끝까지의 거리
}

# 새벽부터
FLOWER = at(226, -112)                                 # 토비의 곁에 핀 꽃
PICK = at(215, -108, 0, 1)                             # 짐을 멘 토비가 쪼그려 그 꽃을 따는 자리(그림의 손끝이 꽃에 닿음)
JAR = at(-264, -136)                                   # 곰의 코 앞에 두고 가는 꿀단지
WAKER = at(-112, -66, 1, -0.5)                         # 둘을 깨우는 모루
SLEEPERS = at(52, -136)                                # 자는 둘의 한가운데. 여기서 Q 를 누릅니다
CAMP |= {"flower": FLOWER, "jar": JAR, "bed": at(0, -134)}      # bed 는 담요가 놓이는 자리
CAMP["walls"] = {                                      # 새벽에 걸어 다니는 동안 보이지 않게 막는 자리들 [x, y, 반지름]
    "bear": [at(0, -316, 262), at(-215, -245, 80), at(225, -235, 80)],      # 누운 곰의 몸
    "nest": [at(x, -128, 38) for x in (-48, 0, 48, 96, 144)] + [[*FLOWER, 20]],      # 담요를 덮고 자는 둘과, 그 곁의 꽃
    "jar": [[*JAR, 24]],                                                    # 두고 온 꿀단지
}
CAMP |= {"trees": [["bent_c", 3383, 991]]}             # 땅의 그림에 구워져 있어 물건으로는 없는 벼랑 끝의 나무. 첫 햇살에 그림자가 눕습니다
RIM = {"hero": [3640, 1040, 0, -1], "reed": [3530, 1046, 0, -1], "priest": [3750, 1046, 0, -1]}      # 벼랑 끝에 나란히 선 셋
TOP = [2000, 900, 5900, 1560]                          # 고갯마루. 여기 올라서면 걸음은 저절로 벼랑 끝까지 이어지고, 호수가 드러납니다

# --- 때마다의 모습 -----------------------------------------------------------------
# 곡은 모두 제안입니다. gentle_brew 는 저녁마다 둘러앉을 때의 곡이고, night_lullaby 는 곰에게 깨우러 온다고 약속할 때의 곡입니다
SUPPER_TUNE = bear.BREW
NIGHT_TUNE = ["night_lullaby", -13.0, 9.0]
EVE = {"hour": ["blush", 0], "bare": True, "camp": {"gear": ["ring", "pot", "pack"], "fire": [0.66, 0]}, "loop": {"pot": ["stew_simmer", -15.0]}}
BED = {"hour": ["starry", 0], "bare": True, "camp": {"gear": ["ring", "pack"], "fire": [0.42, 0]}, "loop": {"pot": ""}}
BLUE = {"hour": ["blue", 0], "bare": True, "camp": {"gear": ["ring", "pack"], "fire": [0, 0], "smoke": True}, "loop": {"pot": ""}}      # 해가 뜨기 전. 불은 꺼져 연기만 오릅니다
PACKED = {"gear": ["ring"], "fire": [0, 0], "smoke": True}
DAY_TUNE = ["with_these_hands", -8.0, 4.6]             # 밤새 핀 꽃부터 북쪽 길의 끝까지. 첫 마을의 밤에 온 마을의 창이 하나씩 켜질 때 흐르던 곡입니다(자리는 제안)
STATES = [
    {**BED, "after": "supper", "until": "dawn", "music": ""},
    {**BLUE, "after": "dawn", "until": "wake", "music": ""},
    {**BLUE, "after": "wake", "bare": False, "camp": PACKED, "music": DAY_TUNE},
]

# --- 카메라 -----------------------------------------------------------------------
TRIO = at(0, -186, 1.42)                               # 셋
SPREAD = at(104, -112, 0.74)                           # 곰을 통째로, 그 등의 셋과 저만치의 불까지
PAIR = at(-52, -190, 1.62)                             # 모루와 리드
FIR = at(92, -242, 1.0)                                # 곰과, 그 둘레에 선 전나무들
LONELY = at(-214, 52, 1.06)                            # 가까이에 눈뭉치, 저편에 곰과 셋
STARS = at(0, -856, 1.0)                               # 별뿐인 하늘. 곰의 뒤에 선 전나무의 끝만 살짝 보입니다
SHIP = at(0, -290, 0.8)                                # 별 아래의 곰과 셋
UNDER = at(0, -240, 1.3)                               # 담요 속의 셋
NEAR = at(-50, -218, 1.62)                             # 담요 속의 모루와 리드

# --- 11. 열두 살 겨울 ---------------------------------------------------------------
SUPPER = [
    {"dark": [1, 0.9], "wait": 1.3, "firm": True},
    {**EVE, "put": SEATS, "motion": {"priest": "sit"}, "do": "camp eat", "music": [*SUPPER_TUNE, 2.0], "view": [FIRE[0] - 4, FIRE[1] - 66, 1.6, 0], "wait": 0.5, "firm": True},
    {"dark": [0, 1.0], "wait": 1.8},
    {"view": [*SPREAD, 3.6], "do": "camp afar", "wait": 3.7},      # 불은 저만치 눈밭에, 셋은 곰의 곁에 있습니다
    {"view": [*TRIO, 2.0], "wait": 1.6},
    ["priest", "모루 님. 그런데 그 눈뭉치는요? 여기는 따뜻한데요.", "", "hero"],
    {"do": "camp ball", "stride": 1.0},                # 모루가 벌떡 일어나 달려가서, 눈 위에 눈뭉치를 내려놓고 잎 두 장을 꽂습니다
    {"lose": ["last_snowball"], "view": [BALL[0], BALL[1] - 20, 3.2, 0.9], "wait": 1.5, "firm": True},
    {"go": {"hero": SEATS["hero"]}, "stride": 1.0, "view": [*LONELY, 1.7], "still": True},      # 긴 귀가 이쪽을 보고 있습니다
    {"do": "camp back", "wait": 0.5},
    {"view": [*TRIO, 1.3], "wait": 1.0},
    ["hero", "휴.", "", [0, 1]],
    {"do": "camp pose hero lean 0", "view": [*FIR, 2.0], "wait": 1.5},      # 모루가 곰 곁에 선 전나무를 올려다봅니다
    ["hero", "나무가 열두 살이면, 얘도 열두 해를 잔 거네.", "", [0, 1]],
    ["priest", "곰은 봄이 오면 깨는데요. 그럼 여기는 열두 해 동안…….", {"hour": ["dusk", 22.0], "view": [*TRIO, 2.6]}, "hero"],
    {"do": "camp pose hero cup 1", "wait": 0.7},
    ["hero", "봄이 한 번도 안 온 거예요.", "", [0, 1]],
    {"view": [*SPREAD, 2.8], "soften": -7.0, "wait": 2.3, "firm": True},
    {"do": "camp crack", "wait": 1.5, "firm": True},   # 저만치서 장작이 탁, 튑니다
    ["reed", "열두 해 전이면.", {"do": "camp pose reed cup 1", "view": [*PAIR, 2.2]}, [0, 1]],
    {"wait": 0.9, "firm": True},
    ["hero", "……우리 집 벽에서 활이 없어진 해야.", "", [0, 1]],
    {"view": [*TRIO, 1.6], "wait": 1.3, "firm": True},
    ["priest", "여름에 눈을 내리는 활…….", "", [0, 1]],
    ["hero", "그럼 활을 찾으면, 봄도 와요?", "camp pose hero lean 1", [0, 1]],
    ["priest", "모르겠습니다. 저는 여섯 해를 빌어도 여름을 못 불러왔으니까요.", "", "hero"],
    ["reed", "가 보면 알겠지.", "camp pose reed cup 0", [0, 1]],
    ["hero", "응. 가자. 깨우러 온다고 했으니까.", {"do": "camp pose hero cup 0", "soften": 0.0}, [0, 1]],
    {"view": [*SPREAD, 3.6], "wait": 4.2, "firm": True},
    {"dark": [1, 1.6], "wait": 2.0, "firm": True},
]

# --- 12. 아침에 내가 깨우마 -----------------------------------------------------------
NIGHT = [
    {"dark": [1, 0], **BED, "put": BEDS, "do": "camp stars", "music": [*NIGHT_TUNE, 3.0], "view": [*STARS, 0], "wait": 0.8, "firm": True},
    {"dark": [0, 2.0], "wait": 2.6, "firm": True},
    {"view": [*SHIP, 6.4], "wait": 7.6},               # 별에서 천천히 내려오면, 곰의 등과 거기에 기댄 셋이 숨을 따라 오르내립니다
    ["priest", "배를 탄 것 같습니다.", "", [0, 1]],
    ["reed", "진짜로 고래 등이네.", "", [0, 1]],
    {"view": [*UNDER, 5.0], "wait": 3.6, "firm": True},      # 조용합니다
    ["reed", "근데 왜 하필 그 약속이야. 깨우러 온다니.", "", [0, 1]],
    ["hero", "스승님이 나한테 그러셨거든.", "", [0, 1]],
    ["hero", "스승님 집에 간 첫날에, 잠을 못 잤어. 자고 일어나면 또 다 없어져 있을까 봐.", {"view": [*NEAR, 5.0]}, [0, 1]],
    {"do": "camp pose reed lean 1", "wait": 1.8, "firm": True},      # 리드가 모루를 봅니다. 모루는 별을 보고 있습니다
    ["hero", "그랬더니 스승님이 그러셨어. \"자라. 아침에 내가 깨우마.\"", "", [0, 1]],
    ["reed", "……그래서, 잤어?", "", [0, 1]],
    ["hero", "응. 푹.", "camp pose hero lean 1", [0, 1]],
    ["hero", "아침에 진짜로 깨워 주셨어. 밥은 다 타 있었고.", "", [0, 1]],
    {"do": "camp pose reed lean 2", "wait": 1.2, "firm": True},      # 리드가 피식 웃습니다
    ["priest", "그럼 내일은, 저도 좀…….", {"do": "camp pose hero lean 0", "view": at(34, -224, 1.5, 2.0)}, [0, 1]],
    {"do": "camp pose priest lean 1", "wait": 1.9, "firm": True},    # 말을 맺지 못하고 잠들어 있습니다
    ["reed", "빠르네.", "", [0, 1]],
    ["hero", "리드도 자. 내가 깨울게.", {"do": "camp pose hero lean 1 reed lean 1", "view": [*NEAR, 1.8]}, [0, 1]],
    {"do": "camp glasses", "wait": 1.3, "firm": True},               # 리드가 안경을 벗어 접습니다
    ["reed", "……그래. 밥은 태우지 말고.", "", [0, 1]],
    {"do": "camp pose reed lean 4 hero lean 0", "wait": 1.6, "firm": True},      # 리드가 두 눈을 감습니다
    {"do": "camp hush", "view": [*SHIP, 7.0], "wait": 8.6},          # 곡이 잦아들고, 곰의 숨소리만 남습니다
    {"do": "camp pose hero lean 2", "wait": 4.6},                    # 마지막에 모루도 눈을 감습니다
    {"dark": [1, 2.6], "wait": 4.4, "firm": True},
]

# --- 13. 일어나요 ------------------------------------------------------------------
GLANCE = at(-20, -196, 1.5)                            # 눈을 뜬 모루와, 아직 자는 둘
BALL_NEAR = [BALL[0] + 14, BALL[1] - 46, 2.3]          # 눈밭에 내려놓았던 눈뭉치
DAWN = [
    {"dark": [1, 0], **BLUE, "put": BEDS, "do": "camp dawn", "music": "", "view": [*SHIP, 0], "wait": 1.0, "firm": True},
    {"dark": [0, 2.6], "view": [*GLANCE, 7.0], "wait": 4.6, "firm": True},
    {"do": "camp pose hero lean 0", "wait": 1.5},      # 모루가 먼저 눈을 뜹니다
    {"do": "camp pose hero lean 1", "wait": 1.1},
    ["hero", "(둘 다 푹 자네.)", "", [0, 1]],            # 지음. 지난밤의 "응. 푹."을 받습니다
    {"do": "camp pose hero lean 0", "view": [*bear.RIDGE, 3.6], "wait": 3.7},      # 고갯길이 저 위까지 푸르게 드러나 있습니다
    ["hero", "(깨우기 전에, 저 위만 얼른 보고 오자.)", "", [0, 1]],      # 지음. 갈 데와, 혼자 가는 까닭과, 돌아온다는 것
    {"dark": [1, 0.4], "wait": 0.5, "firm": True},
    {"put": {"hero": [*KNEEL, 0, 1]}, "do": "camp slip", "view": [*BALL_NEAR, 0], "wait": 0.2, "firm": True},      # 어두운 동안 모루가 담요에서 빠져나와 눈뭉치 앞에 앉습니다
    {"dark": [0, 0.5], "wait": 0.8, "firm": True},
    {"do": "camp keep", "gain": ["last_snowball"]},    # 말없이 눈뭉치를 도로 챙깁니다. 에일라와 남겨 둔 마지막 판이라 두고 가지 않습니다(지음)
    {"face": {"hero": [1, -0.45]}, "view": [KNEEL[0] + 250, KNEEL[1] - 130, 0.9, 1.4], "wait": 1.0},
]

# 고갯마루. 산이 끝나고, 얼어붙은 호수가 드러납니다. 대본에서는 13번의 가운데라 이야기의 이름만 따로 지었습니다
SHORE = [3630, 752, 0.75]                              # 호수를 넓게. 셋은 아래쪽에 작게 섭니다
WORDS = [3630, 846, 0.75]                              # 말하는 동안. 대화 창이 셋의 몸을 가리지 않게 조금 내려옵니다
GLIMMER = [
    {"go": {"hero": RIM["hero"]}, "stride": 0.52, "view": [*SHORE, 5.2], "do": "camp bloom", "still": True},
    {"wait": 2.0, "firm": True},                       # 아무 불빛도 없는 파란 얼음
    {"do": "camp lamps 1 0", "wait": 2.8, "firm": True},      # 그 한가운데에 작은 불빛이 하나 켜집니다
    {"do": "camp lamps 2 0", "wait": 2.4, "firm": True},      # 또 하나 켜집니다
    {"view": [*WORDS, 1.6], "wait": 0.6},
    ["hero", "……호수 위에?", "", [0, -1]],
    {"wait": 0.5, "firm": True},
    {"face": {"hero": [-0.7, 1]}, "view": [RIM["hero"][0] - 90, RIM["hero"][1] + 30, 0.95, 1.5], "wait": 1.5},
    ["hero", "(리드랑 토비 님한테도 보여 줘야지!)", "", [-0.7, 1]],      # 지음
]

# 돌아가서 Q 로 두 사람을 깨웁니다
WAKING = at(4, -178, 1.42)
TOBY = at(112, -184, 1.62)                             # 눈을 비비는 토비와 그 곁의 꽃
BLOOM = at(206, -160, 2.6)                             # 꽃과, 그것을 보는 토비의 얼굴
GATHERED = at(150, -150, 1.5)                          # 일어나 짐을 멘 둘과 꽃
STIRRED = {"hero": at(-14, -66, 1, 0), "reed": at(96, -124, 0, 1), "priest": PICK}
READY = {"hero": at(452, -62, 1, -0.5), "reed": at(352, -34, 1, -0.3), "priest": at(300, 42, 1, -0.3)}      # 떠날 채비를 한 셋
KEPT = at(-296, -226, 1.75)                            # 곰의 코에 덮인 담요와, 그 앞의 꿀단지
WAKE = [
    {"go": {"hero": WAKER}, "view": [*WAKING, 1.0], "still": True, "wait": 0.3},
    ["hero", "리드! 토비 님! 일어나요!", {"leap": ["hero"]}, [1, -0.5]],
    {"do": "camp pose reed lean 3", "wait": 0.9, "firm": True},
    ["reed", "……봄이야?", "", [0, 1]],
    ["hero", "아침이야!", "", [1, -0.5]],
    ["reed", "봄 되면 깨워.", "", [0, 1]],
    {"do": "camp tuck", "wait": 1.0, "firm": True},    # 리드가 담요를 끌어 올리며 도로 눕습니다
    ["hero", "빨리! 보여 줄 게 있단 말이야!", {"leap": ["hero"]}, [1, -0.5]],
    {"do": "camp rub", "view": [*TOBY, 1.6]},          # 토비가 눈을 비비다가
    {"do": "camp pose priest glance 0", "view": [*BLOOM, 1.8], "music": [*DAY_TUNE, 3.0], "wait": 3.0, "firm": True},      # 제 곁을 봅니다. 봉오리가 벌어져, 노란 꽃이 피어 있습니다
    ["priest", "……피었네요.", "camp pose priest glance 1", [0, 1]],
    {"view": [*TOBY, 1.6], "wait": 0.9},
    {"dark": [1, 0.45], "wait": 0.55, "firm": True},
    {"put": STIRRED, "camp": PACKED, "do": "camp rise", "view": [*GATHERED, 0], "wait": 0.3, "firm": True},
    {"dark": [0, 0.6], "wait": 1.5, "firm": True},
    {"do": "camp pluck", "wait": 1.0, "firm": True},   # 토비가 한 송이를 따서 편지 사이에 끼웁니다
    ["priest", "빈손으로 가기는 좀 그랬거든요.", "", [0, 1]],
    {"do": "camp letter", "wait": 1.1, "firm": True},
    {"dark": [1, 0.4], "wait": 0.5, "firm": True},
    {"put": READY, "bare": False, "do": "camp leave", "view": [*KEPT, 0], "wait": 0.2, "firm": True},      # 꿀단지와 담요는 곰에게 두고 갑니다
    {"dark": [0, 0.6], "sound": ["bowl_down", -12.0], "wait": 2.8, "firm": True},
    {"view": at(560, -130, 0.9, 1.9), "wait": 1.7},
    ["hero", "저 위예요! 얼른요!", {"leap": ["hero"], "view": at(700, -250, 0.7, 2.0)}, [1, -0.5]],      # 지음. 말하는 동안 카메라가 물러나, 셋과 고갯길이 한눈에 들어옵니다(더 오른쪽으로 가면 초상화가 셋을 가림)
    {"view": at(520, -130, 0.9, 1.1), "wait": 0.8},
]

# --- 14. 얼음 위의 불빛 -------------------------------------------------------------
DAWNS = 168.7                                          # with_these_hands 가 크게 들어오는 때(초). 해가 산등성이 위로 나오는 순간과 맞춥니다
FAREWELL = [4900, 850, 0.62]                           # 마지막 그림. 벼랑이 호수 쪽으로 기울어 내려가는 데입니다. 카메라가 여기까지 갈수록 느리게 물러나, 이야기가 끝날 때에야 멎습니다
AHEAD = {"priest": [4394, 1092, 1, 0.1], "reed": [4254, 1102, 1, 0.1]}      # 앞서 내려간 둘이 모루를 기다리는 자리. 마지막 그림도 여기서 이어집니다
STROLL = 96                                            # 마지막 그림에서 셋이 걷는 빠르기(1초에). 걷는 그림의 두 걸음이 1초쯤에 한 바퀴 돕니다. 느긋하게 걷는 그림은 동쪽뿐이라 모루도 곧은 줄로 걷습니다(straight)
LAKE = [
    {"go": {"hero": RIM["hero"], "reed": [*RIM["reed"], 190], "priest": [*RIM["priest"], 190]}, "stride": 0.52, "view": [*SHORE, 4.8], "still": True},
    {"do": "camp lamps 5 2.8", "wait": 3.6, "firm": True},      # 얼음 한가운데에서 불빛이 하나씩, 하나씩 켜집니다
    ["priest", "마을입니다. 얼음 위에 마을이 있습니다!", {"do": "camp lamps 8 3.2", "view": [*WORDS, 1.4], "leap": ["priest"]}, [0, -1]],
    ["hero", "다들 일어나나 봐요.", "camp lamps 12 4.2", [0, -1]],
    {"view": [*SHORE, 2.4], "wait": 3.0, "firm": True},
    ["priest", "……저기서 보내신 거군요. 편지를.", {"view": [*WORDS, 1.6]}, [0, -1]],
    {"do": "camp lamps 13 0", "hour": ["pearl", 18.0], "view": [*SHORE, 2.0], "wait": 2.6, "firm": True},      # 불빛이 또 하나 켜집니다
    {"do": "camp shoulder", "view": [*WORDS, 1.2], "wait": 0.5, "firm": True},         # 토비가 짐을 고쳐 멥니다
    ["priest", "갑시다.", "", "hero"],
    ["reed", "오. 이번엔 네가 먼저네.", "", "priest"],
    {"go": {"priest": [*AHEAD["priest"], 150]}, "wait": 0.9},      # 토비가 앞장서서 내려갑니다
    {"go": {"reed": [*AHEAD["reed"], 150]}, "wait": 1.3},
    {"go": {"hero": [3770, 1060, 1, 0]}, "stride": 0.36, "still": True},
    {"face": {"hero": [-0.8, 1]}, "view": [3680, 980, 0.9, 1.6], "wait": 1.5, "firm": True},      # 모루가 뒤를 돌아봅니다
    {"view": at(-90, -226, 0.92, 4.2), "wait": 5.4, "firm": True},      # 하얀 고개에, 코에 빨간 담요를 덮은 언덕이 하나 있습니다
    ["hero", "봄에 봐.", "", [-0.8, 1]],
    {"do": "camp answer", "wait": 2.4, "firm": True},  # 곰이 길게 숨을 내쉽니다(지음)
    {"dark": [1, 0.7], "wait": 0.8, "firm": True},
    {"put": {**AHEAD, "hero": [4100, 1094, 1, 0.1]}, "do": "camp hike", "hour": ["pearl", 0], "view": [4320, 920, 0.92, 0], "wait": 0.2, "firm": True},
    {"dark": [0, 1.2], "go": {"priest": [4940, 1076, 1, 0.1, STROLL], "reed": [4800, 1086, 1, 0.1, STROLL], "hero": [4646, 1078, 1, 0.1]}, "stride": STROLL / 300, "straight": True, "view": [*FAREWELL, 20.0, 1], "music": [*DAY_TUNE, 1.0, DAWNS - 5.2], "wait": 0.6, "firm": True},      # 셋이 벼랑을 따라 내려갑니다. 카메라가 천천히 물러나며, 하얀 고개와 새파란 호수와 작은 불빛들을 한눈에 담습니다
    {"do": "camp lamps 17 4.0", "wait": 3.7, "firm": True},
    {"do": "camp sunrise", "go": {"priest": [5840, 1312, 1, 0.1, STROLL], "reed": [5700, 1290, 1, 0.1, STROLL], "hero": [5560, 1262, 1, 0.1]}, "stride": STROLL / 300, "straight": True, "wait": 9.0, "firm": True},      # 곡이 크게 들어오는 때에 맞춰 해가 고개를 내밀고, 첫 햇살이 호수를 건너와 눈밭을 쓸고 지나갑니다
    {"do": "camp onto 4.5", "wait": 5.0, "firm": True},      # 한참 뒤. 셋은 어느새 얼음 위의 길을 조그맣게 걸어갑니다
    {"wait": 5.0},
]

SCENES = [
    {"id": "supper", "open": True, "after": "turn", "won": 1, "start": SEATS["hero"][:2], "talk": SUPPER},
    {"id": "night", "open": True, "after": "supper", "won": 1, "start": BEDS["hero"][:2], "talk": NIGHT},
    {"id": "dawn", "open": True, "after": "night", "won": 1, "start": BEDS["hero"][:2], "talk": DAWN},
    {"id": "glimmer", "in": TOP, "after": "dawn", "won": 1, "start": [3250, 1740], "talk": GLIMMER},
    {"id": "wake", "with": "sleepers", "after": "glimmer", "won": 1, "start": at(40, -60), "talk": WAKE},
    {"id": "lake", "in": TOP, "after": "wake", "won": 1, "start": [3250, 1740], "talk": LAKE, "to": "", "unmade": END},      # 북쪽 길의 끝. 길을 걸어 나가지 않고 이 그림에서 어두워집니다
]

# 새벽의 사람과, 살펴볼 것과, 넘지 못하는 자리와, 귀띔. blizzard_pass_story.py 의 표 뒤에 이어 붙습니다(말은 모두 지음)
ASLEEP = {"after": "dawn", "until": "wake", "won": 1, "still": True, "motion": "lean", "face": [0, 1], "reach": 140}      # 둘레를 막아 두어(CAMP 의 walls 의 nest) 곁에 설 수 없습니다
FOLK = [{"id": "reed", "at": BEDS["reed"][:2], **ASLEEP}, {"id": "priest", "at": BEDS["priest"][:2], **ASLEEP}]
LOOKS = [
    {"id": "sleepers", "at": SLEEPERS, "up": 128, "after": "dawn", "until": "glimmer", "won": 1, "do": "깨우기", "again": "(조금만 더 재우자.)"},
    {"id": "sleepers", "at": SLEEPERS, "up": 128, "after": "glimmer", "until": "wake", "won": 1, "do": "깨우기", "glint": True, "reach": 140},
]
NEARBY = [0, 0, 4700, 3400]                            # 새벽에 다닐 수 있는 데: 곰의 둘레와 고갯마루
BOUNDS = [
    {"in": NEARBY, "after": "dawn", "until": "glimmer", "won": 1, "say": [["hero", "(멀리 가지는 말자. 저 위만 보고 오는 거야.)"]]},
    {"in": NEARBY, "after": "glimmer", "until": "wake", "won": 1, "say": [["hero", "(혼자 갈 수는 없지. 둘을 깨우러 가자.)"]]},
    {"in": NEARBY, "after": "wake", "until": "lake", "won": 1, "say": [["reed", "어디 가. 저 위라며."]]},
]
NUDGES = [
    {"after": "dawn", "until": "glimmer", "won": 1, "wait": 14, "say": [["hero", "(고갯길은 저기 동쪽이야. 둘이 깨기 전에 얼른.)"]]},
    {"after": "glimmer", "until": "wake", "won": 1, "wait": 14, "say": [["hero", "(리드랑 토비 님은 저 아래, 곰한테 기대서 자고 있어.)"]]},
    {"after": "wake", "until": "lake", "won": 1, "wait": 14, "say": [["reed", "앞장서. 눈은 가면서 뜰게."]]},
]
