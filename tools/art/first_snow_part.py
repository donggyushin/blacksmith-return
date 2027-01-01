"""첫눈 언덕(first_snow)의 작별과, 그 밤의 불빛 하나입니다(대본의 10번 "갈림길"과 12번 "혼자 켜진 불빛"). first_snow_story.py 가 불러 표에 넣습니다.

대본은 기획자가 보고 좋다고 한 것이라 글자 그대로 둡니다(2027-01-01). "지음"이라고 적은 줄만 대본에 없던 것입니다.
표로 적을 수 없는 일("part ...")은 game/scripts/world/parting.gd 에 있습니다.
"""
from first_snow_last import OUT

# --- 10. 갈림길: 돌 이정표 앞 ------------------------------------------------------------
# 건네고 받는 그림들은 서로 맞대어 그린 것이라(fork_sheets.py), 두 사람이 선 자리의 사이를 바꾸면 물건이 손에서 떨어집니다
# 우산: 토비가 에일라의 오른쪽 100px. 눈뭉치: 에일라가 모루의 오른쪽 102px
MORU = [4880, 1776]
HERE = [OUT["elf"][0], OUT["elf"][1]]                  # 에일라가 우산을 받아 눈에 꽂아 두는 자리. 마지막에 여기서 펴고, 걸어 나갑니다
FACING = [MORU[0] + 102, MORU[1]]                      # 모루 앞에 마주 선 자리
TOBY = [HERE[0] + 100, HERE[1]]
STEP_BACK = [5262, 1648]                               # 우산을 건네고 물러난 자리. 에일라의 초상화와 펼친 우산에 가리지 않습니다
TURNED = [4700, 1640]                                  # 등을 돌리고 선 리드
NORTH = [-1, -0.5]
SEND = [[5270, 1796], [5720, 1690], [6250, 1650], [6990, 1700]]      # 에일라가 걸어 나가는 동쪽 길. 토비의 앞을 비켜 갑니다
LOOKOUT = [5238, 1212]                                 # 먼저 달려가 벼랑 끝에 선 토비(first_snow_story.py 의 LEDGE)
CHILDHOOD = ["childhood", -8.0, 6.0]                   # 곡의 자리는 제안

FORK = [
    {"go": {"hero": [*MORU, 1, 0], "elf": [*HERE, -1, 0, 110]}, "stride": 0.45, "view": [4980, 1690, 1.5, 1.9], "soften": -6, "wait": 2.1, "firm": True},
    ["elf", "찾았네요.", "", [-1, 0]],
    ["hero", "……네. 찾았네요.", "", "elf"],
    {"go": {"priest": [*TOBY, -1, 0, 110], "reed": [*TURNED, *NORTH, 120]}, "face": {"elf": [1, 0], "hero": [1, 0]}, "view": [5090, 1690, 1.5, 1.2], "wait": 1.0, "firm": True},
    {"do": "part gift"},                               # 짐을 뒤져 겨자색 우산을 꺼내 내밉니다
    ["elf", "우산이요?", "", "priest"],
    ["priest", "하나는 혹시 몰라서 챙겼다고 했지요. 그 혹시가, 오늘이었나 봅니다.", "", "elf"],
    {"do": "part accept"},                             # 두 손으로 받아, 잠깐 보다가 곁의 눈에 꽂아 둡니다
    {"view": [4840, 1680, 1.5, 1.0], "go": {"priest": [*STEP_BACK, -1, 0.2, 90]}, "wait": 1.1, "firm": True},      # 리드는 돌아서 있습니다
    ["reed", "난 인사 안 한다. 또 볼 거니까.", {"face": {"elf": "reed", "priest": "reed"}}, NORTH],
    ["elf", "네. 또 봐요, 리드 님.", {"view": [4912, 1684, 1.5, 0.5], "face": {"reed": NORTH}}, "reed"],
    {"go": {"elf": [*FACING, -1, 0, 84]}, "face": {"hero": [1, 0], "priest": [-1, 0.2], "reed": NORTH}, "view": [4946, 1690, 1.5, 1.2], "wait": 1.5, "firm": True},      # 모루 앞에 섭니다
    ["elf", "마지막 한 판은, 다음에 만나면요.", "", "hero"],
    ["hero", "……네. 하나쯤 남겨 둬야, 다음이 있으니까요.", "", "elf"],
    {"do": "part press", "music": [*CHILDHOOD, 2.0], "soften": [0, True]},      # 눈을 한 움큼 떠서 꼭꼭 누릅니다
    {"do": "part give"},                               # 두 손으로 내밉니다
    ["elf", "그때까지 맡아 주세요.", "", "hero"],
    ["reed", "그거 녹는다.", {"face": {"elf": [-1, 0]}}, NORTH],      # 등을 돌린 채로
    ["hero", "북쪽으로 가니까 안 녹아!", {"face": {"reed": NORTH, "elf": [-1, 0]}}, "reed"],
    ["elf", "녹으면 여름이 온 거잖아요. 그것도 좋아요.", {"face": {"reed": NORTH}}, "hero"],
    {"do": "part take"},                               # 모루가 두 손으로 받습니다. 에일라의 손이 떨어지지 않습니다
    ["hero", "……에일라 님. 놓으셔야 받죠.", {"face": {"reed": NORTH}}, "elf"],
    ["elf", "아.", {"face": {"reed": NORTH}}, "hero"],
    ["elf", "어려운 건 놓는 거라고, 제가 그랬죠.", {"face": {"reed": NORTH}, "wait": 0.5}, "hero"],
    {"do": "part let"},                                # 웃으며 손을 놓습니다
    {"do": "part snow", "view": [4990, 1560, 1.0, 3.2], "wait": 3.4, "firm": True},      # 햇살 속에 눈이 다시 내립니다
    {"go": {"elf": [*HERE, 0, 1, 84]}, "view": [5000, 1690, 1.5, 2.0], "wait": 1.6, "firm": True},
    {"do": "part parasol"},                            # 우산을 폅니다
    ["elf", "앞으로 눈이 오면, 오늘이 생각날 거예요.", {"face": {"hero": "elf", "priest": "elf", "reed": NORTH}}, [0, 1]],
    ["elf", "눈은 아주 많이 올 테니까, 아주 많이요.", {"face": {"reed": NORTH}}, [0, 1]],
    {"do": "part leave", "view": [5190, 1640, 1.1, 3.4], "wait": 2.2, "firm": True},      # 동쪽 길로 걸어갑니다
    {"face": {"hero": [1, 0], "priest": [1, 0.1]}, "wait": 0.9, "firm": True},
    {"face": {"reed": [1, -0.1]}, "wait": 1.3, "firm": True},      # 아무도 보지 않을 때에야 리드가 돌아봅니다
]

# --- 벼랑 끝 -------------------------------------------------------------------------------
ROW = {"priest": [*LOOKOUT, 0, -1], "hero": [5424, 1202, 0, -1], "reed": [5516, 1216, 0, -1]}      # 낮에 넷이 나란히 섰던 그대로(LEDGE). 에일라가 섰던 자리는 비어 있습니다
FAR = [5400, 930, 0.86]
SLOPE = [5885, 870, 0.86]                              # 셋은 화면의 왼쪽 아래, 비탈을 내려가는 길은 오른쪽 아래. 여기서만 그 길이 벼랑에 가리지 않고 끝까지 보입니다
BACKS = [5410, 1118, 1.45]
AWAY = {"reed": [0, -1], "priest": [0, -1]}            # 말하는 사람을 돌아보지 않고 비탈만 봅니다
EDGE = [
    {"go": {who: [*spot, 260] for who, spot in ROW.items()}, "stride": 0.8, "view": [*FAR, 2.4], "wait": 2.7, "firm": True},
    {"do": "part far", "view": [*SLOPE, 2.8], "wait": 3.4, "firm": True},      # 하얀 비탈을 내려가는 작은 노란 우산
    {"do": "part raise"},                              # Q 를 누르면 눈뭉치를 든 팔을 들었다가,
    {"do": "part lower", "view": [*BACKS, 1.5]},       # 천천히 내립니다
    ["hero", "……이건, 다음에.", {"face": AWAY}, [0, -1]],
    {"do": "part watch", "face": AWAY, "wait": 2.2, "firm": True},      # 셋이 나란히 서서 봅니다
    {"view": [*SLOPE, 3.0], "wait": 4.2, "firm": True},                 # 노란 점이 콩알만 해졌습니다
    {"face": {"reed": [1, 0]}, "wait": 0.16, "firm": True},
    {"face": {"reed": [0.6, 1]}, "wait": 0.5, "firm": True},
    {"do": "part whistle"},                            # 리드가 돌아서는데, 휘이이이익. 퍽
    {"view": [5440, 1130, 1.5, 0.45], "wait": 1.1, "firm": True},
    ["reed", "…….", {"face": {"hero": "reed", "priest": "reed"}}, [0, 1]],
    ["reed", "……저 거리에서?", {"motion": {"reed": ""}, "wait": 0.3}, [0.2, -1]],
    {"motion": {"hero": "laugh"}, "face": {"hero": [0, 1], "reed": "hero"}, "music": [*CHILDHOOD, 0.4], "wait": 1.5, "firm": True},      # 모루가 웃음을 터뜨립니다. 그 그림은 남쪽 한 줄뿐입니다
    {"motion": {"priest": "sob"}, "view": [5400, 1130, 1.5, 0.8], "wait": 1.2, "firm": True},      # 토비는 소매로 얼굴을 문지릅니다
    ["priest", "저 지금 우는 거 아닙니다. 눈에 눈이 들어가서요.", "", [0, 1]],
    ["reed", "이번엔 말이 되네.", "", "priest"],
    {"motion": {"hero": "", "priest": ""}, "wait": 0.4, "firm": True},
    ["reed", "해 떨어지기 전에 자리부터 잡자. 벼랑 따라 왼쪽이야.", "", [-1, 0.1]],      # 지음. 갈 곳을 말하고, 보여 줍니다
    {"face": {"hero": [-1, 0], "priest": [-1, 0], "reed": [-1, 0]}, "view": [3480, 1060, 0.86, 3.0], "wait": 3.8, "firm": True},
]

FAREWELL = [
    {"id": "fork", "open": True, "after": "tree", "start": OUT["hero"][:2], "sides": {"reed": "left"}, "talk": FORK},
    {"id": "edge", "in": [5040, 1000, 5900, 1420], "after": "fork", "start": [5300, 1740], "talk": EDGE},
    {"id": "see_off", "open": True, "how": "bubble", "after": "fork", "until": "edge", "talk": [["priest", "저 위에서는 보일 겁니다!"]]},      # 지음. 달려가며 외칩니다. 조작이 돌아오자마자 갈 곳을 압니다
]

SEATS = [{"id": "priest", "at": LOOKOUT, "face": [0, -1], "pace": 300, "after": "fork", "until": "edge"}]
GONE = {"id": "elf", "gone": True, "after": "fork", "off": SEND, "pace": 118}

BOUNDS = [      # 말은 모두 지음
    {"edge": [6200, 1650, 540], "after": "fork", "say": [["reed", "거기서부턴 에일라 길이야."]]},
    {"in": [4300, 900, 7000, 2600], "after": "fork", "until": "edge", "say": [["reed", "안 봐? 저 위에서 보인다는데."]]},
]
NUDGES = [
    {"wait": 9, "after": "fork", "until": "edge", "say": [["priest", "여기입니다! 여기 벼랑 끝에서 보입니다!"]]},
    {"wait": 9, "after": "fork", "until": "edge", "say": [["reed", "토비 있는 데로 가 보자. 오른쪽 위야."]]},
]
STATES = [{"after": "fork", "until": "camp", "music": CHILDHOOD}]

# --- 12. 혼자 켜진 불빛 ----------------------------------------------------------------
# 바위의 왼쪽 기둥을 돌아 나온 벼랑 끝입니다. 혼자 켜진 불은 모루와 리드의 사이로 보입니다
WATCH = {"priest": [1386, 838, 0, -1], "hero": [1484, 826, 0, -1], "reed": [1668, 838, 0, -1]}
STARS = [1640, 352, 1.15]                              # 별과 지평선의 수도, 그 앞의 비탈에 혼자 켜진 불. 땅은 보이지 않습니다
CLIFF = [1550, 480, 0.86]                              # 셋의 등이 아래에 들어옵니다
ALONE = [1552, 452, 1.02]                              # 먼 불과 셋의 머리
REPLY = [1550, 466, 1.25]                              # 그 불의 대답을 볼 때
LULLABY = ["night_lullaby", -11.0, 9.0]                # 나루터의 밤에 에일라와 친구가 되던 곡. 자리는 제안
NIGHT = [
    {"dark": [1, 0], "hour": ["starry", 0], "put": WATCH, "motion": {"hero": "", "reed": "", "priest": ""}, "do": "part night", "music": LULLABY, "view": [*STARS, 0], "wait": 0.8, "firm": True},
    {"dark": [0, 2.0], "wait": 3.6, "firm": True},     # 지평선에 모인 수도의 불빛. 그 앞의 캄캄한 비탈에, 작은 불 하나가 혼자 켜져 있습니다
    {"do": "part back", "view": [*CLIFF, 3.2], "wait": 3.5, "firm": True},
    ["hero", "저기 봐. 수도 말고, 그 앞에. 혼자 있는 거.", {"face": AWAY}, [0, -1]],
    {"view": [*ALONE, 2.0], "wait": 2.2, "firm": True},
    ["hero", "에일라 님이 그랬거든. 하나하나가 다 누군가의 저녁이래.", {"face": AWAY}, [0, -1]],
    {"wait": 1.0, "firm": True},
    {"do": "part beacon"},                             # 불의 대검을 꺼내고, 플레이어가 W 를 누르면 불길이 밤하늘로 솟습니다
    {"view": [*REPLY, 3.0], "soften": [-40, True]},     # 조용합니다
    {"do": "part answer"},                             # 멀리서 작은 불이 꺼집니다. 다시 켜집니다. 한 번 더
    {"view": [1560, 640, 1.3, 1.6], "wait": 1.2, "firm": True},
    ["reed", "뭐래?", {"face": {"priest": [0, -1]}}, "hero"],
    ["hero", "한 판만 더, 래.", {"face": {"priest": [1, 0]}}, "reed"],
    {"face": {"hero": [0, -1], "reed": [0, -1], "priest": [0, -1]}, "view": [*CLIFF, 3.0], "wait": 2.4, "firm": True},
    {"dark": [1, 1.6], "wait": 2.0, "firm": True},
    {"do": "part asleep", "music": ""},
]
BEACON = [{"id": "beacon", "open": True, "after": "bowls", "start": WATCH["hero"][:2], "talk": NIGHT}]
