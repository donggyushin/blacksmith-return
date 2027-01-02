"""눈보라의 고개(blizzard_pass)의 이야기: 북쪽 길의 다섯째 날입니다. 땅의 표는 blizzard_pass.py 이고 이 파일을 불러 맵 json 에 넣습니다.

말이나 자리만 고쳤으면 `blizzard_pass.py x --tell game/assets/map` 으로 1초 만에 끝납니다.
표를 쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있고, 표로 적을 수 없는 일(숨 쉬는 눈보라, 날아가는 담요)은 game/scripts/world/blizzard_pass.gd 에 있습니다. do 에 적은 글이 그 일의 이름입니다.
곰이 나오는 장면(whale 부터 turn 까지)은 blizzard_pass_bear.py 에, 그 뒤의 저녁과 밤과 이튿날 새벽은 blizzard_pass_camp.py 에 있고, 여기서 이어 붙입니다. 언덕 둘레의 자리는 모두 blizzard_pass_bear.py 의 at(x, y) 로, 언덕의 발치(HOME)에서 잽니다.
대본은 그림 폴더의 round-2026-12-29-north/SCRIPT_day5.md 이고, 말은 글자를 바꾸지 않습니다. "지음" 은 대본에 없어 여기서 지은 말입니다.
"""
import blizzard_pass_bear as bear
import blizzard_pass_camp as camp

NAME = "blizzard_pass"
HOME, at = bear.HOME, bear.at

# 1. 하얀 벽. 모루와 리드가 벽 앞에 서고, 토비가 뒤에서 머릿수를 셉니다. 넷째 손가락은 어제 떠난 에일라의 것이라 갈 데가 없습니다
GATE = [6290, 5306]
WALL = [
    {"go": {"hero": [*GATE, 0, -1], "reed": [GATE[0] - 92, GATE[1] + 10, 0, -1], "priest": [GATE[0] + 34, GATE[1] + 98, 0, -1, 190]}, "view": [GATE[0], GATE[1] - 96, 1.0, 1.3], "still": True, "wait": 0.5},
    ["priest", "잃어버리면 큰일이니, 제가 세겠습니다. 하나, 둘, 셋…….", {"words": {"하나": {"do": "count 1"}, "둘": {"do": "count 2"}, "셋": {"do": "count 3"}}}, [0, -1]],
    {"do": "count 4", "wait": 0.9, "firm": True},
    {"face": {"hero": "priest", "reed": "priest"}, "wait": 0.8, "firm": True},
    ["priest", "……아. 셋이 맞지요.", {"motion": {"priest": ""}}],
    ["reed", "맞아. 딱 붙어."],
]

# 2. 숨을 쉬는 눈보라. 조작을 멈추지 않습니다. 첫 들숨은 마지막 말까지 이어집니다
BREATH = [
    ["reed", "바위 뒤로!", "gust"],
    ["hero", "어? 이번엔 잡아당기는데?", "inhale"],
    ["priest", "꼭, 눈보라가 숨을 쉬는 것 같습니다."],
    ["reed", "잘됐네. 들이쉴 때 뛰자.", "go"],
]

# 3. 여분 담요. 둘째 바위(지나쳤으면 그다음에 숨은 바위)의 뒤입니다. 자리는 바위에 맞춰 blizzard_pass.gd 의 _huddle 이 정합니다
SNEEZE = [
    {"do": "huddle"},
    {"do": "sniff", "bubble": ["hero", "에, 에……."], "wait": 0.85, "firm": True},      # 재채기의 소리말은 지음
    {"do": "achoo", "bubble": ["hero", "에취!"], "wait": 0.9},
    ["priest", "이럴 줄 알고 챙겼습니다. 여분 담요!", "fold"],
    {"do": "spread"},
    ["priest", "제 여분 담요가!"],
    ["hero", "저쪽이에요! 쫓아가요!", "chase", [-1, -0.25]],
]

# 바위가 하나도 없는 비탈. 조작을 멈추지 않습니다
OPEN = [
    ["hero", "숨을 데가 없어!"],
    ["priest", "모루 님! 제 짐 뒤로요! 이 짐은 눈보라도 막습니다!", "offer"],
]
SLIP = [
    ["reed", "밀리는데?"],
    ["priest", "안 밀립니다!", "steady"],
]

# 4. 여기만 봄. 눈보라 한가운데의 둥근 언덕입니다. 토비가 담요를 보고 달려가다가, 발밑이 따뜻한 것을 먼저 압니다
BUD = at(306, 84)                                      # 모루가 들여다보는 꽃봉오리(blizzard_pass.py 의 ice_bud_c)
SEAT = at(-140, 100)                                   # 토비가 부싯돌을 치는 자리. 돌 틈의 오른쪽입니다
TREE = at(-530, -70)                                   # 층을 세는 전나무(fir_a). 불 자리에서 보이는 것을 골랐습니다
ASIDE = {"reed": at(-446, -38, -1, -0.35), "hero": at(-366, -18, -1, -0.45)}      # 그 나무를 올려다보는 두 사람
WARM = [
    {"go": {"hero": at(404, 196, -1, -0.5), "reed": at(500, 232, -1, -0.5), "priest": at(470, 138, -1, -0.5, 190)}, "view": at(290, -30, 0.86, 1.6), "wait": 1.7},
    ["priest", "저기 있습니다! 제 담요!", {"motion": {"priest": "panic"}}, [-1, 0]],
    {"go": {"priest": at(140, 90, -1, 0, 250), "hero": at(272, 168, -1, -0.4, 150), "reed": at(374, 168, -1, -0.4, 150)}, "view": at(230, 50, 1.3, 1.5), "still": True},
    {"face": {"priest": [-1, 1]}, "view": at(232, 54, 1.55, 1.2), "wait": 0.8, "firm": True},      # 달려가다가 멈춰서 제 발밑을 봅니다
    ["priest", "……따뜻합니다. 땅이 따뜻해요!", {"do": "touch", "music": [*bear.BREW, 2.4], "hour": ["pale", 6.0]}, [-1, 1]],
    {"go": {"hero": [BUD[0] + 6, BUD[1] - 26, 0, 1]}, "stride": 1.0, "view": [BUD[0] - 20, BUD[1] - 40, 1.8, 1.1], "still": True},
    ["hero", "꽃봉오리예요! 이 눈 속에요!", {"do": "bud"}, [0, 1]],
    ["priest", "얼음새꽃입니다. 눈을 녹이고 올라오는 꽃이지요. 봄에 제일 먼저 핍니다.", {"do": "rise", "view": at(236, 20, 1.4, 1.2)}, "hero"],
    ["hero", "여기만 봄인가 봐요.", {"do": "unbend", "go": {"reed": at(30, 168, -0.2, -1, 220)}, "view": at(20, -70, 0.75, 3.0)}, "priest"],      # 눈보라 한가운데의 섬이 한눈에 보입니다
    {"wait": 1.6},
    ["reed", "쉬었다 가자. 담요는 바람 자면 내리고.", "", [-0.2, -1]],
    {"go": {"reed": ASIDE["reed"] + [220], "priest": SEAT + [-1, 1, 200]}, "view": at(-250, -10, 0.95, 2.2), "wait": 2.9},      # 둘이 저마다 갈 데로 갑니다. 어디로 가서 말을 걸지 보입니다
]
# 조작이 돌아오고, 두 사람과 이야기합니다. 차례는 없습니다
TIERS = [[187, 209], [167, 188], [146, 165], [126, 143], [107, 122], [90, 103], [74, 87], [59, 70], [45, 56], [31, 41], [21, 28], [10, 17]]      # fir_a 그림에서 아래부터 열두 층의 줄 [위, 아래]. 세는 동안 하나씩 빛납니다
ASK_FIRS = [
    {"go": ASIDE, "view": [TREE[0] + 60, TREE[1] - 66, 1.3, 1.0], "still": True},
    ["reed", "이 나무들, 다 동갑이네.", {"face": {"hero": [-1, -0.45]}}, [-1, -0.35]],
    ["hero", "어떻게 알아?", "", "reed"],
    ["reed", "전나무는 한 해에 가지를 한 층씩 내거든. 세어 봐.", {"words": {"세어": {"face": {"reed": [-1, -0.35], "hero": [-1, -0.45]}, "view": [TREE[0] + 56, TREE[1] - 62, 1.62, 1.1]}}}, "hero"],      # 이 말이 떠 있는 동안 나무 한 그루가 통째로 보입니다. 플레이어도 세어 볼 수 있습니다
    {"do": "tiers"},
    ["hero", "하나, 둘, 셋……. 열둘. 나보다 다섯 살 어리네.", {"words": {"나보다": {"face": {"hero": "reed"}}}}, [-1, -0.45]],
]
# 불의 자리는 곰이 나오는 장면과 함께 쓰는 돌 틈입니다
FIRE = bear.PLACES["fire"]
STOVE = {"at": FIRE, "tip": at(-256, 113), "stab": at(-401, 60), "kettle": at(-224, 102, 40), "pack": at(-74, 124), "beside": [at(-232, 36, 1, 0.5), at(-4, 146, -1, -0.3)]}      # 그 둘레의 자리(stove.gd). stab 은 대검을 꽂는 모루, pack 은 토비가 내려놓은 짐, beside 는 앉은 토비와 이야기하는 모루
STONES = [["rock_frost_c", *at(-228, 100), False], ["rock_frost_c", *at(-286, 139), True]]
HEARTH = at(-236, 40, 1.3)                             # 돌 틈과 셋
ASK_FLINT = [
    {"do": "beside", "view": at(-150, 46, 1.1, 0.9)},
    ["priest", "부싯돌이 다 젖었습니다……."],
    ["hero", "화덕 쓰면 돼요.", "", "priest"],
    {"go": {"reed": at(-250, 32, -0.4, 1)}, "view": [*HEARTH, 1.2], "do": "stab"},      # 모루가 돌 틈에 대검을 꽂습니다
    {"do": "light"},                                   # W 를 기다렸다가, 화르륵
    {"bare": True, "wait": 0.5, "firm": True},
    ["reed", "방금 네가 화덕이라고 했다.", {"face": {"priest": "reed"}}, "hero"],
    {"face": {"hero": [-1, 0.5]}, "wait": 0.9, "firm": True},
    ["hero", "……안 했어.", "", [-1, 0.5]],
]

SCENES = [
    {"id": "wall", "in": [5990, 5130, 6620, 5390], "talk": WALL},
    {"id": "breath", "after": "wall", "cue": "out", "spot": [6320, 4900], "how": "bubble", "whole": True, "start": [6290, 5240], "talk": BREATH},
    {"id": "sneeze", "after": "breath", "cue": "sneeze", "spot": [6090, 4350], "start": [6560, 4640], "talk": SNEEZE},
    {"id": "open", "after": "sneeze", "cue": "bare", "how": "bubble", "brief": True, "start": [4290, 3760], "talk": OPEN},
    {"id": "slip", "after": "open", "cue": "slip", "how": "bubble", "talk": SLIP},
    {"id": "slip_more", "after": "slip", "cue": "slip", "how": "bubble", "talk": [["priest", "……조금만 밀립니다!"]]},
    {"id": "warm", "after": "sneeze", "cue": "there", "spot": at(370, 150), "start": at(410, 180), "talk": WARM},
    {"id": "ask_firs", "with": "reed", "after": "warm", "start": at(-380, 40), "talk": ASK_FIRS},
    {"id": "ask_flint", "with": "priest", "after": "warm", "start": at(-60, 190), "talk": ASK_FLINT},
]

NUDGES = [      # 모두 지음
    {"until": "wall", "wait": 16, "say": [["reed", "오른쪽이야. 하얗게 서 있는 데. 저 속으로 가야 해."]]},
    {"after": "wall", "until": "breath", "wait": 14, "say": [["reed", "들어가자. 바위가 보일 거야."]]},
    {"after": "breath", "until": "sneeze", "wait": 14, "say": [["reed", "내쉴 때는 바위 뒤로. 들이쉴 때 뛰어."]]},
    {"after": "sneeze", "until": "warm", "wait": 20, "say": [["priest", "빨간 게 보입니다! 제 담요예요!"]]},
    {"after": "warm", "until": "ask_flint", "wait": 14, "say": [["priest", "모루 님……. 불이 안 붙습니다."]]},
    {"after": "ask_flint", "until": "ask_firs", "wait": 14, "say": [["reed", "모루. 이 나무 좀 봐."]]},
]

# 둘은 함께 걷다가, 언덕 밑에서는 저마다 자리를 잡습니다. 곰이 눈을 뜨면 다시 함께 움직입니다
FOLK = [
    {"id": "reed", "party": True, "until": "warm"}, {"id": "reed", "after": "warm", "until": "whale", "at": ASIDE["reed"][:2], "face": ASIDE["reed"][2:]}, {"id": "reed", "party": True, "after": "whale"},
    {"id": "priest", "party": True, "until": "warm"}, {"id": "priest", "after": "warm", "until": "ask_flint", "at": SEAT, "face": [-1, 1], "motion": "flint"},
    {"id": "priest", "after": "ask_flint", "until": "whale", "at": SEAT, "face": [-1, 1], "motion": "sit"}, {"id": "priest", "party": True, "after": "whale"},
]
# 이어 할 때의 하늘빛과 곡과 맨손. 곰이 나오는 장면의 것은 bear.STATES, 저녁부터의 것은 camp.STATES 입니다
STATES = [
    {"after": "warm", "until": "whale", "hour": ["pale", 0], "music": bear.BREW},
    {"after": "ask_flint", "until": "spring", "bare": True},
]

TOWN = {
    "chapter": NAME, "stove": STOVE, "fir": {"at": TREE, "rows": TIERS}, "camp": camp.CAMP,
    "clears": ["hill", "pass_drift"],      # 곰의 장면이 치우는 물건입니다. 시험이 그 자리에 서는 사람을 나무라지 않습니다
    "folk": FOLK + camp.FOLK,
    "looks": camp.LOOKS,
    "scenes": SCENES + bear.SCENES + camp.SCENES,
    "states": STATES + bear.STATES + camp.STATES,
    "bounds": [
        {"in": [0, 0, 7200, 5800], "say": [["priest", "그쪽은 눈싸움하던 언덕입니다."]]},      # 들어온 쪽(남쪽 끝). 지음
        {"after": "warm", "until": "whale", "ring": [HOME[0], HOME[1] - 98, 600], "say": [["reed", "바람 자면 가자니까."]]},      # 눈보라 속으로 도로 나가려 할 때. 지음
        *camp.BOUNDS,
    ],
    "nudges": NUDGES + camp.NUDGES,
}
