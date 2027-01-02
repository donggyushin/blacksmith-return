"""눈보라의 고개(blizzard_pass)에서 곰이 나오는 장면 다섯입니다(대본의 5, 6, 8, 9, 10번). blizzard_pass_story.py 가 불러 표에 넣습니다.

대본은 기획자가 다 읽고 좋다고 한 것이라 글자 그대로 둡니다(2027-01-02). "지음"이라고 적은 줄만 대본에 없던 것입니다.
표로 적을 수 없는 일("bear ...")은 game/scripts/world/bear_scene.gd 에 있습니다.
자리는 모두 언덕(엎드린 곰)이 땅에 닿는 한가운데(HOME)에서 잰 것이라, 언덕을 옮기면 함께 옮겨집니다.
"""
import blizzard_pass_fight

HOME = [1950, 2600]                                    # blizzard_pass.py 의 언덕과 같은 자리


def at(x: float, y: float, *rest: float) -> list[float]:
    return [HOME[0] + x, HOME[1] + y, *rest]


# 곡의 자리는 PLAY 말고는 모두 제안입니다: [이름, 크기 dB, 되돌아갈 초]
BREW = ["gentle_brew", -12.0, 8.8617]                  # 꿀물을 마실 때와, 곰을 재우는 설교. 앞의 open 에서 이미 흐르고 있으면 그대로 이어집니다
PLAY = blizzard_pass_fight.PLAY                        # 곰이 놀자고 할 때. 싸움도 같은 곡이라 끊기지 않습니다
LULLABY = ["night_lullaby", -11.0, 9.0]                # 콧등을 쓸어 재울 때
SPROUT = ["echoes_of_home", -6.5, 5.6]                 # 길이 열리고, 깔고 자던 봄이 드러날 때

# --- 5. 섬인 줄 알았더니 -----------------------------------------------------------------
# 언덕 한가운데 밑은 곰의 얼굴이 드러날 자리라 앉는 사람도 선 사람도 비켜 있습니다
POUR = {"priest": at(-176, 158, -1, -0.2), "hero": at(-52, 172, -1, 0), "reed": at(48, 182, -1, 0)}
SEATS = {"hero": at(-132, 64, 0, 1), "reed": at(-32, 70, 0, 1)}
TELLER = at(132, 96, -1, -0.15)
NEAR = at(-60, 84, 1.45)                               # 단지를 든 토비와 불
CIRCLE = at(4, -14, 1.06)                              # 꼭대기의 담요부터, 언덕에 기댄 둘과 그 앞의 토비까지
BACK_OFF = {"hero": at(-62, 208), "reed": at(34, 222)}  # 토비를 지나 뒷걸음질한 자리. 이제 토비의 등 뒤가 언덕입니다
THREE = at(24, 56, 0.93)                               # 언덕의 꼭대기부터 셋의 발까지
WHOLE = at(10, 20, 0.8)                                # 일어선 곰을 통째로. 아래의 대화 창이 셋의 발을 가리지 않습니다
REACH = at(10, -30, 0.77)                              # 기지개를 켜느라 번쩍 든 앞발까지

WHALE = [
    {"dark": [1, 0.5], "wait": 0.7, "firm": True},
    {"bare": True, "put": POUR, "do": "bear pour", "music": [*BREW, 1.2], "view": [*NEAR, 0], "wait": 0.2, "firm": True},      # 빈 꿀단지에 더운물을 붓습니다
    {"dark": [0, 0.6], "wait": 1.5, "firm": True},
    ["hero", "그 단지를 아직도 갖고 계셨어요?", "", "priest"],
    ["priest", "아까워서요. 더운물을 부으면 꿀물이 됩니다.", "", "hero"],
    ["reed", "바닥까지 핥아 놓고.", "", "priest"],
    ["priest", "……옆에는 조금 남았습니다.", "", "reed"],
    {"dark": [1, 0.35], "wait": 0.45, "firm": True},
    {"put": {**SEATS, "priest": TELLER}, "do": "bear cups", "view": [*CIRCLE, 0], "wait": 0.25, "firm": True},      # 둘이 컵을 들고 언덕에 등을 기댑니다. 달콤한 김이 언덕을 타고 오릅니다
    {"dark": [0, 0.6], "wait": 1.7, "firm": True},
    ["priest", "이러고 있으니 생각나는 이야기가 있습니다.", "", [-1, -0.15]],
    ["priest", "옛날에 뱃사람들이 바다 한가운데서 섬을 만났답니다. 따뜻하고, 풀도 나 있고, 꼭 이런 데였겠지요.", "", [-1, -0.15]],
    ["hero", "우와, 좋았겠어요!", "", [0, 1]],
    ["priest", "좋아서 불을 피우고 물을 끓였지요. 그런데 그 섬이, 움직인 겁니다!", "", [-1, -0.15]],
    ["hero", "섬이요?", "", [0, 1]],
    ["priest", "섬이 아니었던 거지요. 고래의 등이었답니다!", "", [-1, -0.15]],
    {"do": "bear tilt", "music": ""},                               # 컵 속의 꿀물이 천천히 기울었다가 돌아옵니다. 모루의 웃음이 멎습니다
    ["reed", "……토비.", "", [0, 1]],
    ["priest", "네?", "", [-1, -0.15]],
    ["reed", "그 얘기를 왜 지금 해.", "", [0, 1]],
    {"do": "bear hush"},                               # 바람 소리가 뚝 그칩니다. 떠 있던 눈이 내려앉고, 하늘이 파랗게 열립니다
    {"do": "bear sneak", "view": [*THREE, 2.6]},       # 모루와 리드가 슬그머니 등을 떼고 토비를 지나 뒷걸음질합니다
    {"face": {"priest": [-0.1, 1]}, "wait": 0.7, "firm": True},
    {"do": "bear eye"},                                # 마른 풀 사이로 커다란 눈이 하나 열립니다
    {"view": [*THREE, 0.9], "wait": 1.0, "firm": True},
    ["reed", "토비. 뒤에 곰이다.", "", "priest"],
    ["priest", "하하! 이제 안 속습니다!", "", [0, 1]],
    ["hero", "토비 님……. 진짜예요.", "", "priest"],
    ["priest", "모루 님까지 왜 그러십니까. 제가 두 번이나 속을 줄…….", "", [0, 1]],
    {"do": "bear puff"},                               # 훅. 더운 바람에 토비의 곱슬머리가 앞으로 쏠립니다
    ["priest", "……바람이 세네요.", "", [0, 1]],
    ["reed", "바람 아니야.", "", "priest"],
    {"do": "bear rise", "view": [*WHOLE, 2.4]},        # 언덕이 일어섭니다
    ["priest", "제, 제 담요가 일어났습니다!", "", [0, -1]],
]

# --- 6. 봄인 줄 알았나 봐 ------------------------------------------------------------------
STAND = {"hero": at(-118, 206), "reed": at(-8, 222), "priest": at(112, 202)}      # 튕겨 올랐다가 떨어진 자리
TALK = at(10, 32, 0.83)                                # 선 곰의 머리부터 셋의 발까지. 아래의 대화 창이 발을 가리지 않습니다
TO_FIRE = [-1, -0.5]
SPRING = [
    {"bare": True, "do": "bear stretch", "view": [*REACH, 1.2]},     # 늘어지게 기지개를 켭니다
    {"do": "bear glad"},                               # 꽃을 보고, 불을 보고, 신이 나서 앞발로 땅을 철썩. 셋이 떴다가 떨어집니다
    {"view": [*TALK, 1.0], "music": [*PLAY, 0.4], "soften": [-7.0, True], "wait": 0.5},
    ["hero", "왜 깬 거야?!", "", "reed"],
    ["priest", "곰은 봄이 오면 깹니다! 갑자기 따뜻해지니까, 봄이 온 줄 알고…….", "", "hero"],
    {"face": {"priest": TO_FIRE, "reed": TO_FIRE}, "view": at(-50, 98, 1.2, 1.0), "wait": 1.3, "firm": True},      # 두 사람이 모루의 대검을 봅니다
    ["hero", "……나 때문이야?", {"face": {"reed": TO_FIRE, "priest": TO_FIRE}}, TO_FIRE],
    ["reed", "화덕 때문이지.", {"face": {"priest": TO_FIRE}}, "hero"],
    {"do": "bear dig", "view": [*TALK, 1.0]},  # 눈을 파헤칩니다. 아무것도 없습니다. 배에서 천둥 같은 소리가 납니다
    ["hero", "그냥 깨 있으면 안 돼?", "", "reed"],
    ["reed", "먹을 게 없잖아. 온 산이 눈인데. 이대로 깨어 있으면 며칠도 못 버텨.", "", "hero"],
    ["hero", "그럼 어떻게 해?", "", "reed"],
    ["reed", "도로 재워야지. 애들이랑 똑같아. 실컷 뛰게 하면 자.", "", "hero"],
    ["hero", "칼로 쳐도 돼? 다치면 어떡해.", "", "reed"],
    ["reed", "저 털에 칼이 들어가기나 하겠어? 안마라고 생각해.", "", "hero"],
    {"do": "bear unbelt"},                             # 그러면서 리드는 칼을 칼집째로 빼 듭니다. 모루가 빤히 봅니다
    ["reed", "……뭐. 난 안마가 서툴러서 그래.", "", "hero"],
    {"do": "bear sniff", "view": at(56, 40, 0.93, 1.4)},      # 킁킁. 곰의 코가 눈 위를 더듬더니 토비 앞에서 멎습니다. 침이 뚝
    ["priest", "……왜 저를 보십니까?", "", [-0.3, -1]],
    {"do": "bear pot"},                                # 두 사람이 토비의 품을 봅니다. 꿀단지를 꼭 끌어안고 있습니다
    ["reed", "토비.", {"face": {"hero": "priest"}}, "priest"],
    ["priest", "네.", {"face": {"hero": "priest"}}, "reed"],
    ["reed", "뛰어.", {"face": {"hero": "priest"}}, "priest"],
    {"do": "bear chase", "soften": 0.0, "view": at(220, 52, 0.8, 1.0)},      # 쿵. 쿵. 쿵. 쿵.
    ["priest", "왜 저만 쫓아옵니까아!"],
    {"do": "bear begin"},                              # 모루가 대검을 뽑아 듭니다. 여기서 싸움으로 이어집니다
]

# --- 8. 제일 장, 인내에 관하여 ---------------------------------------------------------------
AROUND = {"hero": at(-142, 188, 0.3, -1), "reed": at(-42, 204, 0.1, -1), "priest": at(112, 190, -0.2, -1)}
GATHER = at(14, 22, 0.84)                              # 앉은 곰의 머리부터 셋의 발까지
BOWL = at(14, 52, 1.1)                                 # 엎드린 곰과 셋
ASIDE = at(186, 120, -1, -0.4)                         # 단지를 내려놓고 물러난 자리
PULPIT = at(196, 92)                                   # 설교하는 자리. 곰의 얼굴 옆
SERMON = [
    {"do": "bear home", "music": [*BREW, 2.2], "soften": 0.0, "view": [*GATHER, 2.4]},       # 비틀비틀 제가 누워 있던 자리로 돌아가 주저앉습니다. 셋도 따라옵니다
    {"do": "bear doze"},                               # 눈이 반쯤 감깁니다. 고개를 떨구다가, 번쩍 듭니다. 킁킁
    ["hero", "다 됐는데……. 안 자.", "", "reed"],
    ["reed", "배고파서 못 자는 거야.", "", "hero"],
    {"do": "bear offer", "view": at(24, 0, 0.94, 1.6)},      # 토비가 단지를 내려다보다가, 후들후들 떨면서 혼자 걸어가 그 앞에 내려놓습니다
    ["priest", "……드십시오. 옆에는 조금 남았습니다.", "", [-0.2, -1]],
    {"go": {"priest": [*ASIDE, 170]}, "do": "bear lick", "view": [*BOWL, 1.2]},      # 옆까지, 바닥까지, 바깥까지 핥습니다
    ["reed", "너보다 잘 핥네.", "", "priest"],
    {"do": "bear heavy", "view": [*GATHER, 2.6]},      # 눈꺼풀이 스르르 내려오다가, 또 번쩍
    ["hero", "그래도 안 자.", "", "reed"],
    ["reed", "자기 싫은 거야. 이제 막 일어났는데.", "", "hero"],
    ["reed", "토비. 설교 한번 해 봐.", "", "priest"],
    ["priest", "설교는 재우려고 하는 게 아닙니다!", "", "reed"],
    ["reed", "해 봐.", "", "priest"],
    {"go": {"priest": [*PULPIT, 0, 1, 130]}, "view": at(30, 12, 0.9, 1.4), "wait": 0.9, "firm": True},
    {"do": "bear cough"},                              # 기도서를 펴고 헛기침을 합니다
    ["priest", "……제일 장. 인내에 관하여.", "", [0, 1]],
    ["priest", "인내란 무엇인가. 인내란 참는 것이다. 그렇다면 참는다는 것은, 또 무엇인가…….", "", [0, 1]],
    {"do": "bear yawns"},                              # 곰의 눈꺼풀이 내려옵니다. 모루가 하품합니다. 리드도 하품합니다
    ["priest", "무릇 참는다는 것은, 참지 않는 것의 반대로서…….", "", [0, 1]],
    {"do": "bear thud"},                               # 쿠웅. 곰의 턱이 땅에 내려앉습니다
    ["priest", "아직 일 장인데요?!", "", [-0.4, 1]],
    ["reed", "신전에서도 이랬어?", "", "priest"],
    ["priest", "다들 눈을 감고 들으셨습니다. 마음에 새기시는 줄 알았는데…….", {"do": "bear shut"}, "reed"],
]

# --- 9. 깨우러 올게 ----------------------------------------------------------------------
NOSE = at(-56, 42, 1, 0)                               # 곰의 앞발 앞에 쪼그려 앉은 모루. 오른손이 콧등에 닿습니다
CLOSE = at(-10, -6, 1.75)
PICK_UP = at(128, 124, -0.2, 1)                        # 담요가 떨어진 자리의 바로 뒤. 담요를 밟지 않습니다
LAY = at(90, 74, -1, 0)                                # 코 옆에서 까치발을 한 토비
WATCH = at(-214, 150, 1, -0.25)                        # 모루가 곰을 재우는 동안 조금 떨어져 지켜보는 리드
AFTER = {"hero": at(72, 172, 1, 0), "reed": at(-112, 196, 1, -0.2), "priest": at(206, 150, -0.6, 0.6)}      # 담요를 덮어 준 뒤에 셋이 나란히 선 자리
PROMISE = [
    {"bare": True, "do": "bear peep", "view": at(6, 30, 1.5, 1.6), "wait": 1.9, "firm": True},      # 한쪽 눈이 아직 가늘게 떠 있습니다
    {"go": {"hero": NOSE, "reed": [*WATCH, 110]}, "music": [*LULLABY, 2.0], "stride": 0.42, "view": [*CLOSE, 2.2], "wait": 2.3, "firm": True},
    {"do": "bear squat"},                              # 쪼그려 앉습니다. 커다란 눈동자에 모루가 비칩니다
    ["hero", "미안. 아직 봄이 아니야.", "", [1, 0]],
    {"do": "bear stroke"},                             # Q 를 누를 때마다 콧등을 쓸어 줍니다. 눈꺼풀이 조금씩 내려옵니다
    ["hero", "더 자. 봄이 오면, 내가 깨우러 올게.", "", [1, 0]],
    {"do": "bear sigh"},                               # 길게 숨을 내쉬고, 눈이 다 감깁니다. 등의 담요가 미끄러져 토비의 발치에 떨어집니다
    {"go": {"priest": [*PICK_UP, 110]}, "view": at(50, 50, 1.45, 1.2), "wait": 1.1, "firm": True},
    {"do": "bear fold"},                               # 주워서 한참 봅니다
    {"go": {"priest": [*LAY, 90]}, "wait": 1.2, "firm": True},
    {"do": "bear cover"},                              # 곰의 코 위에 덮어 줍니다
    ["reed", "여분은 이럴 때 쓰는 거였네.", "", "priest"],
    ["priest", "이불은 덮고 자야지요.", "", "reed"],
    {"go": {"priest": [*AFTER["priest"], 100], "hero": AFTER["hero"], "reed": [*AFTER["reed"], 90]}, "stride": 0.4, "view": at(94, 84, 1.4, 1.4), "wait": 1.5, "firm": True},      # 토비가 돌아서다가 멈춥니다
    ["priest", "모루 님. 방금 '아직'이라고 하셨습니다.", "", "hero"],
    ["hero", "네?", "", "priest"],
    ["priest", "안 온다고 하지 않으시고요. ……좋은 말입니다. 적어 두겠습니다.", "", "hero"],
]

# --- 10. 돌아누우면 ------------------------------------------------------------------------
LEAF = at(4, 44, 1.0)                                  # 곰 모양 새싹과 그 앞의 셋
OPENED = at(690, -520, 0.8)                            # 눈 둔덕이 무너진 고갯길의 어귀. 왼쪽에는 돌아누운 곰의 등이 보입니다
RIDGE = at(1420, -1090, 0.8)                           # 저 위의 마루. 어귀에서부터 길을 따라 올라가며 비춥니다
LETTER = at(94, 92, 1.3)                               # 편지를 든 토비와 둘
TURN = [
    {"bare": True, "do": "bear snore", "music": "", "view": at(24, 46, 1.02, 1.2), "wait": 0.6, "firm": True},      # 드르르르……. 눈보라가 다시 입니다. 셋이 팔로 얼굴을 가립니다
    ["hero", "이 소리……!", "", [0, -1]],
    ["priest", "눈보라가 아니라, 코골이였습니까?!", "", [0, -1]],
    ["reed", "내가 그랬지. 산이 곤다고.", "", [0, -1]],
    {"do": "bear over", "view": at(4, -24, 0.72, 0.9)},      # 쿠우우웅. 옆으로 돌아눕습니다. 셋이 나란히 엉덩방아를 찧습니다. 바람도 멎습니다
    ["hero", "……멎었다.", "", [0, -1]],
    ["reed", "옆으로 누우면 안 골거든.", {"view": at(4, 18, 0.95, 1.1)}, "hero"],
    ["hero", "리드도 그래.", "", "reed"],
    ["reed", "나 코 안 골아.", "", "hero"],
    {"do": "bear open", "hour": ["honey", 6.0], "music": [*SPROUT, 1.6], "view": [*OPENED, 2.8]},      # 구름이 걷히고 저녁 햇살이 듭니다. 길을 막고 있던 눈 둔덕이 무너집니다
    {"view": [*RIDGE, 4.0], "wait": 4.3},              # 고갯길이 저 위까지 드러납니다
    {"do": "bear up", "view": [*LEAF, 2.6], "wait": 2.8, "firm": True},      # 곰 모양 그대로 깔린 파란 새싹
    ["hero", "풀이다!", "", [0, -1]],
    ["reed", "열두 해 동안 봄을 깔고 잤네, 이 녀석.", "", [0, -1]],
    {"do": "bear letter", "view": [*LETTER, 1.6]},     # 토비가 고갯길을 보다가, 품에서 편지를 꺼냅니다
    ["priest", "……그래서 한 통이었군요."],
    ["hero", "네?", "", "priest"],
    ["priest", "편지 말입니다. 해마다 딱 한 통이었거든요. 곰이 돌아눕는 날에만 길이 열렸던 거겠지요. 한 해에, 하루쯤."],
    ["priest", "……그 하루에 보내신 게, 고맙다는 말이었네요."],
    {"do": "bear pat"},                                # 리드가 토비의 등을 툭 칩니다
    ["reed", "그럼 답장 늦으면 안 되겠네.", "", "priest"],
    ["priest", "네. 이번에는 제가 들고 갑니다.", "", "reed"],
]

# 곰의 스크립트(bear_scene.gd)가 읽는 자리
PLACES = {
    "home": HOME,
    "around": AROUND,
    "fire": at(-250, 120),                             # 모루가 대검을 꽂아 둔 돌 틈
    "off": BACK_OFF, "land": STAND,
    "stand": {                                         # 그 장면까지 보고 껐다가 이어 할 때 셋이 서 있는 자리
        "whale": {**BACK_OFF, "priest": TELLER},
        "sermon": {**AROUND, "priest": at(196, 92, -1, 0.2)},
        "promise": AFTER,
    },
    "eye": at(48, -32),                                # 언덕에서 열리는 눈. 얼굴이 드러나면 오른쪽 눈입니다
    "nose": at(112, 62),                               # 코를 킁킁거리며 토비 앞까지 온 자리. 침이 토비의 머리에 떨어집니다
    "jar": at(8, 50),                                  # 토비가 내려놓는 꿀단지. 누운 곰의 혀가 닿습니다
    "fallen": at(120, 172),                            # 등에서 미끄러진 담요가 떨어지는 토비의 발치
    "side": at(0, -206),                               # 옆으로 돌아누운 자리. 누워 있던 자리의 새싹이 드러납니다
}

# 맵에 들어서거나 이어 할 때의 하늘빛. 눈과 바람과 길을 막은 눈 둔덕은 bear_scene.gd 의 enter 가 놓습니다
STATES = [
    {"after": "whale", "until": "turn", "hour": ["clear", 0]},
    {"after": "whale", "until": "spring", "music": ""},
    {"after": "sermon", "until": "promise", "bare": True, "music": BREW},      # 대검은 돌 틈에 도로 꽂혀 있습니다(bear_scene.gd 의 _lay_sword). 새벽에 뽑습니다
    {"after": "promise", "until": "turn", "bare": True, "music": LULLABY},
    {"after": "turn", "until": "supper", "bare": True, "hour": ["honey", 0], "music": SPROUT},
]

SCENES = [
    {"id": "whale", "open": True, "after": ["ask_firs", "ask_flint"], "start": at(-52, 172), "talk": WHALE},
    {"id": "spring", "open": True, "after": "whale", "start": BACK_OFF["hero"][:2], "talk": SPRING},
    {"id": "sermon", "open": True, "after": "spring", "won": 1, "start": at(-118, 236), "talk": SERMON},
    {"id": "promise", "open": True, "after": "sermon", "won": 1, "start": AROUND["hero"][:2], "talk": PROMISE},
    {"id": "turn", "open": True, "after": "promise", "won": 1, "start": AFTER["hero"][:2], "talk": TURN},
]
