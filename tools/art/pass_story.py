"""들꽃 고개(flower_pass)의 이야기: 걸으며 나누는 말과 첫 저녁의 야영입니다. 땅의 표는 flower_pass.py 이고 이 파일을 불러 맵 json 에 넣습니다. 싸움은 pass_fights.py 입니다.

말이나 자리만 고쳤으면 `flower_pass.py x y --tell game/assets/map` 으로 1초 만에 끝납니다. 불과 천막의 자리(FIRE, TENTS)를 옮기면 그 둘레의 꽃을 비우느라 땅도 다시 그려야 합니다.
표를 쓰는 방법은 game/scripts/world/town.gd 와 remarks.gd 의 맨 위에 있고, 표로 적을 수 없는 일(칼을 가는 박자, 던져 넣는 장작, 건네는 칼, 별하늘)은 game/scripts/world/flower_pass.gd 에 있습니다.
대본은 그림 폴더의 round-2026-12-29-north/SCRIPT.md 입니다. ★ 은 기획자가 보고 정한 줄이라 글자 그대로 둡니다. "지음" 은 대본에 없어 여기서 지은 말입니다.
"""

# --- 야영지의 자리 ---------------------------------------------------------------
FIRE = [5090, 1560]
TENTS = {"tent_c": [4757, 1500], "tent_a": [4834, 1700], "tent_b": [5327, 1697]}      # 토비의 삐뚤어진 천막, 모루의 천막, 리드의 천막
CLEARING = [(5090, 1545, 310, 165)] + [(x, y - 28, 140, 78) for x, y in TENTS.values()]      # 꽃과 바위와 큰 풀을 비우는 둥근 자리 (x, y, 가로, 세로)
# 냄비는 뒤와 앞의 두 장을 겹친 것이고, 그 사이에 토비가 앉아 국자를 담급니다(supper_sheets.py)
CAMP = {"fire": FIRE, "gear": {
    "tents": [[kind, *at] for kind, at in TENTS.items()] + [["bigpack", 4712, 1587]],
    "pot": [["camp_pot", FIRE[0], FIRE[1] - 40], ["camp_pot_front", FIRE[0], FIRE[1] - 2]],      # 발의 자리가 38px 다른 두 장이라 겹치면 한 그림이 됩니다
    "wood": [["firewood", 5215, 1492]],
}}
SEATS = {"hero": [4960, 1560, 1, 0], "reed": [5225, 1565, -1, 0], "elf": [5020, 1470, 1, 1], "priest": [5160, 1465, -1, 1]}      # 밥 먹는 자리와 보는 쪽
WALL = [4722, 1206]                                    # 에일라가 별을 보러 올라앉는 돌담
MET = ["reed", "elf", "priest"]                        # 밥이 되기 전에 셋과 나누는 이야기. 차례는 자유입니다

# --- 걸으며 나누는 말 --------------------------------------------------------------
# 셋째 칸은 그 말과 함께 벌어지는 일입니다: hammer 멀리서 들리는 망치 소리, hush 뚝 그치는 새소리
REMARKS = [
    {"at": [2400, 5110], "near": 260, "say": [["elf", "여기는 예전에 호수였어요."], ["hero", "예전이면 언제요?"], ["elf", "음…… 토비 님의 할아버지의 할아버지가 아기였을 때요."]]},
    {"at": [1130, 4440], "near": 280, "say": [["hero", "저기 봐요. 마을이 손바닥만 해요."], ["elf", "망치 소리는 여기까지 와요.", "hammer"], ["hero", "……진짜네요."]]},
    {"at": [3700, 4060], "near": 700, "after": 0, "say": [["priest", "……에일라 님은 대체 몇 살이세요?"], ["elf", "세다가 그만뒀어요."]]},
    {"at": [5080, 3420], "near": 110, "say": [["hero", "나무가…… 다 꺾였어요."], ["reed", "도끼 자국이 아니야. 그냥 밀고 지나간 거야.", "hush"]]},
    {"at": [3300, 2262], "near": 900, "after": 1, "say": [["priest", "저…… 조금만, 천천히요……."], ["reed", "그 안에 대체 뭐가 들었어."], ["priest", "냄비랑, 담요랑, 여분 담요랑, 우산 둘이요."], ["reed", "우산은 왜 둘이야."], ["priest", "하나는…… 혹시 몰라서요."]]},
]

# --- 첫 저녁 ----------------------------------------------------------------------
TUNES = {"supper": ["gentle_brew", -12.0, 8.8617], "night": ["childhood", -8.0, 6.0]}      # 밥의 곡은 기획자가 정한 것(2026-12-30), 밤의 곡은 제안
EVENING = {"hour": ["dusk", 0], "camp": {"gear": ["tents", "pot"], "fire": [0.4, 0]}, "bare": True, "music": TUNES["supper"], "loop": {"night": ["night_crickets", -8.0]}}

# 야영지에 닿음. 모두 지음
ARRIVE = [
    {"go": {"hero": [5010, 1480, 1, -0.4, 210], "reed": [5190, 1500, -1, -0.2, 210], "elf": [5120, 1370, -1, 0.2, 210], "priest": [4880, 1470, 1, 0.5, 170]}, "view": [5040, 1410, 1.05, 1.6], "still": True},
    ["priest", "헉, 헉……. 저, 다 온 거예요……?", {"motion": {"priest": "down"}, "sound": ["sack_drop", -8.0], "wait": 0.8}, "reed"],
    ["reed", "오늘은 여기까지. 더 가면 토비가 쓰러져.", "", "hero"],
    ["elf", "벌써 쓰러졌는데요.", "", "priest"],
    ["hero", "이 나무, 엄청 오래됐겠어요.", {"view": [5060, 1240, 1.0, 1.4]}, [0, -1]],
    ["elf", "저보다는 어려요.", "", [0, -1]],
    ["hero", "여기 봐. 누가 불을 피웠던 자리도 있어.", {"view": [5080, 1460, 1.15, 1.2]}, [1, 0.8]],
    ["reed", "먼저 지나간 사람들이 있었나 보지.", "", [-1, 0.6]],
    ["priest", "저녁은 제가 할게요! 드디어 냄비를 쓸 때가 왔네요!", {"motion": {"priest": "rise"}, "wait": 0.7}, "reed"],
    ["reed", "……갑자기 멀쩡해졌네.", "", "priest"],
    ["hero", "그럼 이 꿀도 넣어 주세요.", {"lose": ["honey"]}, "priest"],
    ["priest", "꿀……! 아, 네! 저, 저는 안 먹을 거지만요!", {"leap": ["priest"]}, "hero"],
    {"dark": [1, 0.8], "wait": 1.0, "firm": True},
    {"do": "pitch"},
    {**EVENING, "put": {"hero": [4990, 1640, 1, -0.3], "reed": [5334, 1556, -1, 0], "elf": [4735, 1244, 0, -1], "priest": [5166, 1528, -1, 1]}, "motion": {"reed": "inspect", "priest": "stir"}, "view": [5010, 1400, 0.86, 0]},
    {"dark": [0, 1.6], "view": [5060, 1500, 1.0, 3.6], "wait": 3.4},
]
# 밥이 되기를 기다리며 셋과 나누는 말. 모두 지음(토비의 꿀단지만 기획)
REED = [
    ["reed", "토비한테 냄비를 맡겨도 되는 거야?", "", [-1, 0]],
    ["hero", "신나 보이던데.", "", [-1, 0]],
    ["reed", "신난 요리사가 제일 무서운 법이야.", "", "hero"],
]
ELF = [
    ["elf", "저기 보세요. 호수에 불이 켜졌어요.", {"view": [4730, 1000, 1.0, 1.8]}, [0, -1]],
    ["hero", "얼음이 빛나네요……. 여름인데.", "", [0, -1]],
    ["elf", "예쁘죠? 그런데 조금, 추워 보여요.", "", [0, -1]],
    ["elf", "오늘 밤에는 여기 앉아서 별을 볼래요. 잘 보일 것 같아요.", {"view": [4735, 1150, 1.15, 1.2]}, "hero"],
]
PRIEST = [
    ["hero", "잘 돼 가요? 꿀은 넣으셨고요?"],
    ["priest", "꿀이요? 무, 무슨 꿀이요……?", {"motion": {"priest": "hug"}, "view": [5130, 1500, 1.4, 0.7], "wait": 0.6}],
    ["hero", "안 드신다면서요."],
    ["priest", "……한 방울만요."],
    {"motion": {"priest": "gulp"}, "wait": 2.7, "firm": True},
    {"motion": {"priest": "empty"}, "wait": 1.1, "firm": True},
]
# 밥(대본 6의 앞)
SUPPER = [
    {"go": {"hero": SEATS["hero"][:4] + [170]}, "view": [5090, 1470, 1.1, 1.2], "still": True},
    {"motion": {"hero": "sit"}, "wait": 0.5},
    {"dark": [1, 0.5], "wait": 0.8, "firm": True},
    {"put": SEATS, "motion": {"hero": "eat", "reed": "eat", "elf": "eat", "priest": "sit"}, "view": [5090, 1480, 1.25, 0]},
    {"dark": [0, 0.9], "wait": 2.2},
    ["reed", "……이거, 뭐로 만든 거야.", "", "priest"],
    ["priest", "신전에서 배운 죽이에요. 몸에 좋은 건 다 넣었어요.", "", "reed"],
    ["elf", "벌 받을 때 먹는 건가요?", "", "priest"],
    ["hero", "맛있는데요? 스승님 밥보다 훨씬 나아요.", "", "priest"],
    ["reed", "네 스승은 대체 뭘 먹인 거야.", {"wait": 0.4}, "hero"],
    {"wait": 1.3},
]
FLAME = [-1, 1]                                        # 리드가 불을 보는 쪽. 옛일은 불을 보며 말하고, 모루에게 하는 말만 모루를 보고 합니다
# 밤(대본 6의 뒤). 첫 줄이 모두를 제자리에 다시 놓으므로, 도중에 꺼도 여기서부터 다시 시작합니다
NIGHT = [
    {"dark": [1, 1.2], "soften": -24.0, "wait": 1.5, "firm": True},                          # 경쾌한 밥의 곡이 밤의 곡과 섞이지 않게, 어두워지는 동안 먼저 잦아듭니다
    {"put": {"hero": [5040, 1470, 1, 1], "reed": [5140, 1470, -1, 1], "elf": [*WALL, 0, -1], "priest": [*TENTS["tent_c"], 1, 0]}, "face": {"elf": [0, -1]}, "motion": {"hero": "", "reed": "sit", "elf": "sit", "priest": ""}, "do": "bed",
     "hour": ["night", 0], "camp": {"gear": ["tents", "wood"], "fire": [1.0, 0]}, "bare": True, "music": [*TUNES["night"], 3.0], "soften": 0.0, "loop": {"night": ["night_crickets", 0.0]}, "view": [4960, 1366, 0.9, 0]},
    {"do": "hone"},
    {"wait": 1.5, "firm": True},
    {"dark": [0, 2.6], "wait": 3.6, "firm": True},
    {"view": [5090, 1452, 1.22, 6.0], "wait": 3.4, "firm": True},
    ["hero", "할아버지가 그러셨어. 리드도 언젠가 뽑을 거라고. 그때 갈아 주라고.", "", "reed"],
    ["reed", "……별걸 다 아시네.", {"wait": 0.9}, FLAME],
    ["hero", "왜 여태 안 뽑았어? 귀찮아서 말고.", {"wait": 1.1, "firm": True}, "reed"],                       # ★
    {"do": "feed"},
    {"wait": 0.8, "firm": True},
    ["reed", "소굴에서 칼을 뽑으면, 그건 남의 걸 뺏는 거잖아. 그 짓은 하기 싫었어.", "", FLAME],                # ★
    ["hero", "숯가마에서도 안 뽑았잖아.", {"wait": 0.5}, "reed"],                                              # ★
    {"soften": -12.0, "view": [5090, 1450, 1.4, 5.0], "wait": 1.4, "firm": True},
    ["reed", "……어릴 때 우리 집에 도적이 들었거든. 벽에 걸린 칼을 뽑아 들고 나섰지. 그 나이엔 다 이길 것 같잖아.", "", FLAME],      # ★
    {"do": "rest"},
    {"wait": 1.2, "firm": True},
    ["reed", "근데 그놈 칼 앞에 서 있는 게, 어느새 내가 아니더라. 우리 엄마랑 아빠였어.", "", FLAME],            # ★
    {"wait": 1.4, "firm": True},
    ["reed", "내가 칼을 뽑으면 누가 내 앞에 서. 그래서 안 뽑은 거야.", "", FLAME],                              # ★
    ["hero", "……오늘은?", {"wait": 1.0, "firm": True}, "reed"],                                              # ★
    {"wait": 1.3, "firm": True},
    ["reed", "토비가 서 있더라. 그 겁쟁이가, 네 앞에.", "", "hero"],                                            # ★
    ["reed", "그래서 이번엔 내가 먼저 섰지. ……해 보니까, 이쪽이 낫더라.", {"wait": 0.5, "firm": True}, "hero"],      # ★
    {"wait": 1.1, "firm": True},
    {"do": "look"},
    ["hero", "다 됐어. 내일 또 뽑아도 돼. 또 갈아 줄게.", {"do": "give"}, "reed"],                               # ★
    {"do": "take"},
    ["reed", "……귀찮게 됐네.", {"soften": 0.0, "wait": 0.6, "firm": True}, FLAME],                           # ★
    {"wait": 1.8, "firm": True},
    {"view": [4950, 1366, 0.9, 1.8], "do": "sob"},
    ["reed", "토비. 안 자냐.", "", "priest"],
    {"do": "jolt"},
    ["priest", "자, 자고 있어요……! 훌쩍. 저, 겁쟁이 맞아요……."],
    ["elf", "토비 님은 자면서 울 줄도 아네요.", {"wait": 0.4}, [0, -1]],
    {"do": "pop"},
    {"do": "stars"},
]
# 아침. 모두 지음
MORNING = [
    {"put": {"hero": [4965, 1610, 1, -0.2], "reed": [5300, 1560, -1, 0.2], "elf": [5075, 1660, 1, -0.4], "priest": [5195, 1600, -1, 0.6]}, "motion": {"hero": ""}, "do": "wake",
     "hour": ["dawn", 0], "camp": {"gear": [], "fire": [0, 0], "smoke": True}, "bare": False, "rest": True, "music": "map", "loop": {"night": ""}, "view": [5120, 1540, 1.1, 0]},
    {"dark": [1, 0], "wait": 0.8, "firm": True},
    {"dark": [0, 2.2], "hour": ["morning", 14], "wait": 2.2},
    ["elf", "토비 님, 눈이 퉁퉁 부었어요.", "", "priest"],
    ["priest", "이, 이건…… 벌이요! 어제 벌에 쏘인 거예요!", "", "elf"],
    ["reed", "그래그래, 벌이 독했지. ……가자. 오늘은 저 빨간 숲까지야.", "", "priest"],
]


def _person(name, waiting, **more):
    """한 사람의 하루: 함께 걷다가, 저녁을 기다리고, 불 둘레에 앉고, 아침에 다시 함께 걷습니다."""
    seat = SEATS[name]
    return [
        {"id": name, "party": True, "until": "arrive"},
        {"id": name, "at": waiting[:2], "face": waiting[2:], "after": "arrive", "until": MET, **more},
        {"id": name, "at": seat[:2], "face": seat[2:], "motion": "sit", "after": MET, "until": "morning"},
        {"id": name, "party": True, "after": "morning"},
    ]


TOWN = {
    "chapter": "flower_pass", "stage": "flower_pass", "camp": CAMP,
    "folk": _person("reed", [5334, 1556, -1, 0], motion="inspect", talk=REED, again="……생각보다 많이 나갔네.")
        + _person("elf", [4735, 1244, 0, -1], talk=ELF, again="아직 하나밖에 안 떴어요. 저기, 첫 별이요.")
        + _person("priest", [5166, 1528, -1, 1], motion="stir", still=True, talk=PRIEST)
        + [{"id": "priest", "at": [5166, 1528], "face": [-1, 1], "motion": "empty", "after": ["arrive", "priest"], "until": MET, "still": True, "again": "……한 방울이, 생각보다 크더라고요."}],
    "looks": [
        {"id": "spring", "at": [5330, 1268], "do": "샘 살펴보기", "talk": [["hero", "으, 차가워! ……여름인데, 얼음물이네."]], "again": [["hero", "이가 다 시려……."]]},      # 지음
        {"id": "seat", "at": SEATS["hero"][:2], "do": "앉기", "up": 70, "glint": True, "after": MET, "until": "supper"},
    ],
    "scenes": [
        {"id": "arrive", "in": [4860, 1100, 5660, 1830], "start": [4760, 1350], "talk": ARRIVE},
        {"id": "call", "open": True, "how": "bubble", "after": MET, "until": "supper", "talk": [["priest", "다 됐어요! 다들 오세요!"]]},      # 지음
        {"id": "supper", "with": "seat", "start": [4990, 1640], "after": MET, "talk": SUPPER},
        {"id": "night", "open": True, "after": "supper", "start": [4960, 1600], "talk": NIGHT},
        {"id": "morning", "open": True, "after": "night", "start": [4965, 1610], "talk": MORNING},
    ],
    "bounds": [{"in": [4560, 1080, 5540, 1800], "after": "arrive", "until": "morning", "say": [["reed", "밥 먹고 자야지, 어딜 가."]]},      # 지음
               {"in": [0, 0, 6700, 5290], "say": [["priest", "돌아가는 겁니까? 저, 저는 찬성입니다만……."]]}],      # 초안. 들어온 쪽(남쪽 끝)으로 되돌아가려 할 때
    "nudges": [
        {"wait": 26, "after": "arrive", "until": MET, "say": [["priest", "조금만 더 끓이면 돼요. 다들 뭐 하는지 보고 오세요!"]]},      # 지음
        {"wait": 18, "after": MET, "until": "supper", "say": [["priest", "식기 전에 얼른 앉으세요!"]]},
        # 걷다가 갈 곳을 몰라 헤맬 때. 곧장 걸으면 듣지 않습니다. 네모(in) 안의 어디에서 들어도 맞는 쪽이라, 땅을 옮기면 함께 봅니다(시험 --kiln --part=hints). 모두 지음
        {"wait": 12, "after": "honey", "until": "won", "in": [2000, 3400, 4700, 4560], "say": [["elf", "통나무 다리는 오른쪽이에요."]]},
        {"wait": 12, "after": "honey", "until": "won", "in": [4560, 2350, 5900, 3480], "say": [["reed", "길은 왼쪽 위야. 하필 나무가 꺾인 쪽이네."]]},
        {"wait": 12, "after": "won", "until": "arrive", "in": [2500, 1650, 4560, 2900], "say": [["elf", "고갯마루는 왼쪽으로 돌아 올라가면 돼요."]]},
        {"wait": 12, "after": "won", "until": "arrive", "in": [2050, 850, 4700, 1420], "say": [["priest", "오른쪽으로 조금만 더 가서…… 쉬어요, 네?"]]},
    ],
    "states": [
        {**EVENING, "after": "arrive", "until": "supper"},
        {"dark": [1, 0], "after": "supper", "until": "morning"},
        {"hour": ["morning", 0], "camp": {"gear": [], "fire": [0, 0], "smoke": True}, "after": "morning"},
    ],
}
PARTY = ["reed", "elf", "priest"]
EXITS = [{"at": [5655, 150], "near": 140, "to": "red_forest", "after": "morning"}]      # near 는 길의 너비를 다 덮습니다. 좁으면 가장자리로 걷는 사람이 문을 지나쳐 맵 끝에 섭니다
