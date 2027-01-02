"""눈보라의 고개(blizzard_pass)에서 셋이 잠든 곰의 등에 기대어 보내는 저녁과 밤입니다(대본의 11번, 12번). blizzard_pass_story.py 가 불러 표에 넣습니다.

대본은 기획자가 다 읽고 좋다고 한 것이라 글자 그대로 둡니다(2027-01-02). 표로 적을 수 없는 일("camp ...")은 game/scripts/world/pass_camp.gd 에 있습니다.
자리는 blizzard_pass_bear.py 와 같이 언덕의 발치(HOME)에서 잽니다. 이때의 곰은 HOME 의 위쪽에 옆으로 누워 있습니다: 그림이 x -284~+296, y -512~-162 를 차지하고, 코가 왼쪽입니다.
두 장면은 어둠을 사이에 두고 바로 이어집니다: 앞 장면이 {"dark": [1, 초]} 로 끝나고, 뒤 장면이 어둠 속에서 놓을 것을 다 놓은 뒤 {"dark": [0, 초]} 로 엽니다. 그래서 도중에 꺼도 그 장면의 처음부터 다시 시작합니다.
"""
import blizzard_pass_bear as bear

at = bear.at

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

# --- 때마다의 모습 -----------------------------------------------------------------
# 곡은 모두 제안입니다. gentle_brew 는 저녁마다 둘러앉을 때의 곡이고, night_lullaby 는 곰에게 깨우러 온다고 약속할 때의 곡입니다
SUPPER_TUNE = bear.BREW
NIGHT_TUNE = ["night_lullaby", -13.0, 9.0]
EVE = {"hour": ["blush", 0], "bare": True, "camp": {"gear": ["ring", "pot", "pack"], "fire": [0.66, 0]}, "loop": {"pot": ["stew_simmer", -15.0]}}
BED = {"hour": ["starry", 0], "bare": True, "camp": {"gear": ["ring", "pack"], "fire": [0.42, 0]}, "loop": {"pot": ""}}
STATES = [
    {**BED, "after": "supper", "until": "dawn", "music": ""},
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

SCENES = [
    {"id": "supper", "open": True, "after": "turn", "won": 1, "start": SEATS["hero"][:2], "talk": SUPPER},
    {"id": "night", "open": True, "after": "supper", "won": 1, "start": BEDS["hero"][:2], "talk": NIGHT, "to": "", "unmade": "(이 다음은 아직 만드는 중입니다)"},      # 임시: 새벽(dawn)이 생기면 to 와 unmade 를 뺍니다
]
