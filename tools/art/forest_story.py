"""붉은 안개 숲(red_forest)의 이야기: 둘째 날 저녁과 이튿날 아침입니다. 땅의 표는 red_forest.py 이고 이 파일을 불러 맵 json 에 넣습니다. 싸움은 red_fights.py 입니다.

말이나 자리만 고쳤으면 `red_forest.py x y --tell game/assets/map` 으로 1초 만에 끝납니다. 불의 자리(FIRE)를 옮기면 그을린 돌이 땅에 그려져 있어 땅도 다시 그려야 합니다.
표를 쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있고, 표로 적을 수 없는 일(장작에 내려꽂는 대검, 도마 소리, 하나씩 놓는 그릇, 멎는 국자, 떨어지는 숟가락)은 game/scripts/world/red_forest.gd 에,
안개에 비치는 그림자 인형극(shade_ 로 시작하는 일)은 game/scripts/world/shade_play.gd 에 있습니다.
대본은 그림 폴더의 round-2026-12-29-north/SCRIPT_day2.md 입니다. 저녁의 47줄은 기획자가 전체를 보고 좋다고 한 것이라 글자 그대로 둡니다(2026-12-30). 아침(MORNING)의 말만 대본에 없어 여기서 지었습니다("지음").
자리는 모두 불에서 잽니다(at). 그림마다 보는 쪽이 하나로 정해져 있어(tale_sheets.py) 자리와 쪽을 따로 옮기지 않습니다.
"""

NAME = "red_forest"
FIRE = [2640, 1500]


def at(dx, dy, *rest):
    """불에서 잰 자리. 뒤에 보는 쪽이나 카메라의 크기를 이어 적습니다."""
    return [FIRE[0] + dx, FIRE[1] + dy, *rest]


# --- 자리 -------------------------------------------------------------------------
SEATS = {"hero": at(-130, 0, 1, 0), "reed": at(140, 12, -1, 0), "elf": at(112, -78, -1, 1), "priest": at(0, -125, 0, 1)}      # 밥 먹는 자리와 보는 쪽
GUESTS = {who: SEATS[who] for who in ("reed", "elf", "priest")}
STAB = at(-93, -57, 1, 0)                              # 대검을 장작에 내려꽂는 자리. 칼끝이 꼭 장작에 닿습니다
FLINT = at(76, -32, -1, 1)                             # 부싯돌을 치는 토비
BOARD = at(-140, 95, 0, 1)                             # 감자를 썰고 그릇을 놓는 모루
LADLE = at(-98, -23, 1, 1)                             # 국자를 젓는 모루. 국자의 끝이 냄비에 잠깁니다
CAMP = {"fire": FIRE, "gear": {
    "pack": [["bigpack", *at(-402, 22)]],
    "tents": [["tent_a", *at(-706, 176)], ["tent_b", *at(-452, 214)], ["tent_c", *at(470, 150)]],      # 모루의 천막, 리드의 천막, 토비의 삐뚤어진 천막
}}
# 저녁의 물건들: 이름 → [그림, 놓는 자리 x, y, 그림 안에서 그 자리에 오는 점 x, y]. 꺼내고 치우는 것은 {"do": "lay 이름 이름 ..."} 입니다(적지 않은 것은 치움).
# 물건(Prop)이 아니라 그림만 있는 것이라 몸이 부딪히지 않습니다. 걸린 냄비는 젓는 모루보다 뒤, 꽂힌 대검은 불보다 앞에 그려지게 y 만 조금씩 다릅니다
THINGS = {
    "sword": ["stuck_great", *at(0, 1), 41, 132],
    "pot": ["hung_pot", *at(0, -24), 61, 70], "pot_new": ["hung_pot_empty", *at(0, -24), 61, 70],      # 끓는 냄비, 비어 있는 냄비(밥하기 전과 다 먹은 뒤)
    "pot_down": ["hung_pot_empty", *at(14, 86), 31, 60],
    "sack": ["sack_potato", *at(-212, 84), 28, 44], "mushrooms": ["mushroom_heap", *at(-72, 92), 34, 24],
    "empty0": ["bowl_wood", *at(190, 22), 15, 15], "empty1": ["bowl_wood", *at(190, 22.1), 15, 21],      # 리드가 비운 두 그릇(지금 먹는 것이 세 그릇째)
    "spoon": ["spoon_down", *at(-60, -123), 12, 25],
    **{f"bowl{i}": ["bowl_wood", BOARD[0] + x, BOARD[1] + 14, 15, 15] for i, x in enumerate((-47, -16, 15, 46))},      # 무릎 앞에 하나씩 놓을 자리
    **{f"stack{i}": ["bowl_wood", BOARD[0] - 100, BOARD[1] + 13 + i * 0.1, 15, 15 + i * 6] for i in range(4)},           # 놓기 전에 포개 둔 그릇
}
EVENING_RULES = {"things": THINGS, "stab": STAB[:2], "blade": [24, 32, 93, 127], "steam": at(-18, -96)}      # blade 는 꽂힌 대검의 그림 안에서 손잡이와 칼끝이 놓인 자리

# --- 소리 -------------------------------------------------------------------------
# 자리는 모두 제안입니다. 전설의 곡은 이 저녁에 처음 나옵니다
TUNES = {"supper": ["gentle_brew", -12.0, 8.8617], "tale": ["there_was_a_time", -6.0, 6.0], "father": ["world_op2_box", -8.0, 0.0], "hearth": ["with_these_hands", -5.0, 4.6]}
SIMMER = {"pot": ["stew_simmer", -13.0], "night": ["night_crickets", -10.0]}

# --- 때마다의 모습 -----------------------------------------------------------------
# 장면마다 첫 줄이 모두를 제자리에 다시 놓으므로, 도중에 꺼도 그 장면의 처음부터 다시 시작합니다
MIST = 0.42                                            # 야영지의 안개. 이보다 짙으면 안개에 비친 그림자가 흐려집니다
DUSK = {"hour": ["dusk", 0], "mist": [MIST, 0], "camp": {"gear": ["pack", "tents"], "fire": [0.85, 0]}, "bare": True}
NIGHT = {**DUSK, "hour": ["night", 0], "camp": {"gear": ["pack", "tents"], "fire": [1.0, 0]}, "loop": SIMMER}
TABLE = at(0, -92, 1.25)                               # 넷이 둘러앉은 모습이 다 보이는 카메라. 뒤에 옮기는 초를 이어 적습니다
FOG = at(30, -260, 0.9)                                # 안개에 비친 그림자까지 보이는 카메라. 이보다 낮거나 가까우면 그림자의 머리가 위의 검은 띠에 걸립니다

# --- 1. 밥 당번 -------------------------------------------------------------------
ARRIVE = [
    {"go": {"hero": at(-150, 10, 1, -0.1, 210), "reed": at(190, 20, -1, -0.1, 210), "elf": at(120, -80, -1, 0.5, 210), "priest": at(66, 62, -1, 0.4, 170)}, "view": at(10, -60, 1.1, 1.8), "hour": ["dusk", 14], "mist": [MIST, 4], "still": True},
    {"do": "unpack"},
    ["priest", "그럼 오늘도 제가 솜씨를…….", "", "reed"],
    ["reed", "아니.", "", "priest"],
    ["hero", "제가 할게요! 제가 하고 싶어요!", "hop", "priest"],
    {"wait": 0.4},
    {"dark": [1, 0.35], "wait": 0.5, "firm": True},
    {"put": {"hero": at(-214, -10, 1, 0), "reed": at(206, 34, -1, 0), "elf": at(96, -146, -0.6, 0.8), "priest": FLINT}, "motion": {"hero": "", "reed": "sit", "elf": "sit", "priest": "flint"}, "hour": ["dusk", 0], "mist": [MIST, 0],
     "camp": {"gear": ["pack", "tents"], "fire": [0, 0], "smoke": True}, "do": "lay pot_down sack mushrooms", "view": at(76, -50, 1.5, 0), "wait": 0.5, "firm": True},      # 놀란 토비가 뒤로 뛸 자리를 비워 두고 앉습니다
    {"dark": [0, 0.5], "wait": 3.2},
    {"do": "light"},
    ["priest", "그, 그 무서운 걸로 밥을 짓습니까?!", "", "hero"],
    ["hero", "젖은 장작엔 이게 제일이에요.", "", "priest"],
    {"wait": 0.4},
    {"dark": [1, 0.35], "wait": 0.5, "firm": True},
    {**DUSK, "put": {**GUESTS, "hero": BOARD}, "motion": {"hero": "chop", "reed": "sit", "elf": "sit", "priest": "hush"}, "do": "lay sword pot_new sack mushrooms", "view": at(-140, 62, 1.9, 0), "wait": 0.4, "firm": True},
    {"dark": [0, 0.3], "wait": 1.3},
    {"view": at(-10, -40, 1.2, 2.4), "wait": 2.2},
    ["reed", "넌 칼질을 밥할 때 제일 잘한다.", "", "hero"],
    ["hero", "스승님 밥만 먹고는 클 수가 없었거든.", "", "reed"],
    {"wait": 0.9},
]
# --- 2. 그릇 네 개 -----------------------------------------------------------------
BOWLS = [
    {"dark": [1, 0.4], "wait": 0.8, "firm": True},
    {**DUSK, "put": {**GUESTS, "hero": BOARD}, "motion": {"hero": "knelt", "reed": "sit", "elf": "sit", "priest": "hush"}, "do": "lay sword pot stack0 stack1 stack2 stack3", "loop": SIMMER, "music": TUNES["supper"], "view": at(-152, 66, 2.0, 0)},
    {"dark": [0, 0.7], "wait": 0.8},
    {"do": "bowls"},                                    # 플레이어가 하나씩 놓습니다. 넷째에서 모든 소리가 끊기고, 화덕 앞의 식탁이 0.5초 스칩니다
    ["reed", "왜. 모자라?", {"view": at(-30, 6, 1.5, 1.2), "wait": 0.5}, "hero"],
    ["hero", "……아니. 네 개 맞아.", {"wait": 0.9, "firm": True}, "reed"],
    {"wait": 1.0},
]
# --- 3. 밥 먹기 전의 인사 ------------------------------------------------------------
GRACE = [
    {"dark": [1, 0.7], "wait": 1.1, "firm": True},
    {**NIGHT, "put": {**GUESTS, "hero": LADLE}, "motion": {"hero": "stew", "priest": "chat"}, "do": "lay sword pot", "music": TUNES["supper"], "view": [*TABLE, 0]},
    {"do": "serve"},
    {"dark": [0, 1.0], "wait": 1.8},
    {"do": "pray"},
    ["priest", "신께 감사드리고, 일마르 님께 감사드리고. 잘 먹겠습니다!", {"words": {"일마르": {"do": "still_ladle", "soften": [-16, True]}}}, [0, 1]],
    {"do": "amen", "view": at(-64, -84, 1.5, 1.2), "wait": 1.0, "firm": True},
    ["elf", "일마르는 어느 신인가요?", {"view": [*TABLE, 1.0]}, "priest"],
    ["priest", "신은 아니고, 대장장이입니다. 그분 덕분에 저희 아버지가 전쟁에서 살아 돌아오셨거든요. 저희 집은 꼭 이렇게 먹습니다.", "", "elf"],
    ["reed", "토비. 식는다. 먹기나 해.", "", "priest"],
    ["hero", "괜찮아, 리드.", {"wait": 0.7, "firm": True}, "reed"],
    ["hero", "……그 얘기, 더 해 주세요. 저는 들어 본 적이 없어서요.", {"motion": {"hero": ""}, "wait": 0.3}, [1, 0]],
    {"wait": 0.4},
]
# --- 4. 전설 ---------------------------------------------------------------------
LEGEND = [
    {**NIGHT, "blend": ["hero"], "put": SEATS, "motion": {"hero": "", "priest": "chat"}, "do": "lay sword pot", "view": [*TABLE, 1.0]},
    {"do": "serve"},
    {"dark": [0, 0.8], "wait": 0.9},
    {"motion": {"priest": "spring"}, "do": "shade_rise", "music": [*TUNES["tale"], 0.8], "soften": [0, True], "view": [*FOG, 1.5], "wait": 1.4, "firm": True},
    ["priest", "다 지던 전쟁이었습니다. 그런데 대장장이 하나가, 수레를 끌고 성문 앞에 나타난 겁니다!", {"motion": {"priest": "loud"}, "words": {"대장장이": {"do": "shade_cart", "motion": {"priest": "cart"}}}}, [0, 1]],
    {"wait": 1.6},
    ["priest", "수레에는 일곱 자루! 불을 뿜는 검! 여름에 눈을 내리는 활! 왕이 맨발로 뛰어나왔답니다!", {"motion": {"priest": "loud"}, "do": "shade_arms"}, [0, 1]],
    {"wait": 1.6},
    ["priest", "키는 집채만 하고, 쇳물을 국처럼 후루룩 마셨고요!", {"motion": {"priest": "high"}, "do": "shade_tall"}, [0, 1]],      # 다 크면 저절로 쇳물을 들이켭니다(shade_drink)
    {"wait": 1.8},
    ["hero", "……국도 뜨거운 건 못 드셨는데.", {"do": "shade_freeze", "music": "", "view": at(6, -84, 1.5, 1.0), "wait": 0.9, "firm": True}, [1, 0]],
    ["priest", "네?", "huh", "hero"],
    ["hero", "맨날 다 식은 다음에 드셨어요. ……어? 저 이게 왜 기억나죠?", "", "priest"],
    ["elf", "누가요?", {"wait": 0.3}, "hero"],
    ["hero", "저희 아버지요. 저, 모루 일마르예요.", {"wait": 0.5}, "elf"],
    {"do": "hush", "wait": 1.4, "firm": True},           # 아무 소리도 없습니다
    {"do": "spoon", "view": [*TABLE, 0.8]},              # 숟가락이 떨어지고, 모닥불이 톡 튑니다
    ["priest", "죄, 죄송합니다! 제가 집채만 하다고!", "sorry", "hero"],
    ["hero", "저한테도 집채만 했어요. 다섯 살이었거든요.", {"view": at(6, -84, 1.5, 1.2)}, "priest"],
    {"do": "shade_child", "music": [*TUNES["father"], 1.6], "view": [*FOG, 2.6], "wait": 6.0, "firm": True},      # 이 저녁에서 가장 오래 머무는 자리
    {"do": "shade_gone", "wait": 3.0, "firm": True},
]
# --- 5. 그날 밤 --------------------------------------------------------------------
THAT_NIGHT = [
    {**NIGHT, "blend": ["hero", "reed", "elf"], "put": SEATS, "motion": {"hero": "sit", "reed": "sit", "elf": "sit", "priest": "settle"}, "do": "lay sword pot", "music": [*TUNES["father"], 1.0], "view": [*TABLE, 2.0]},
    {"dark": [0, 0.8], "wait": 1.8},
    ["priest", "그런데 그 이야기는, 끝이……. 대장간에 불이 나서, 다 사라졌다고만…….", {"motion": {"priest": "hush"}}, "hero"],
    ["hero", "불이 난 게 아니에요. 지른 거예요.", {"wait": 0.7, "firm": True}, [1, 0]],
    {"view": at(-96, -56, 1.7, 1.6), "motion": {"hero": "paper"}, "sound": ["page_turn", -8.0], "wait": 1.5, "firm": True},
    ["reed", "왕이 상을 내리고, 일곱 자루까지 맡겼거든. 그 꼴을 못 본 귀족들이 있었어.", {"view": at(6, -76, 1.35, 1.2), "wait": 1.0}, "priest"],      # 카메라가 물러난 뒤에 말합니다. 바로 말하면 제 초상화가 리드를 가립니다
    ["hero", "눈을 떴더니 벽이 텅 비어 있었어요. 아버지는…….", {"view": at(-70, -60, 1.55, 1.6), "wait": 0.5}, [1, 0]],
    {"view": at(-112, -56, 2.0, 1.6), "do": "palm", "wait": 0.6, "firm": True},
    ["hero", "……이거 하나 들고 나왔어요.", "", [1, 0]],
    {"do": "quiet", "loop": {"night": ""}, "view": [*TABLE, 3.0]},      # 곡이 사라지고 스튜 끓는 소리만 남습니다
    ["priest", "……이야기에는 이런 것도 나옵니다. 일마르 님은 자기 집 화덕을 녹여서, 불의 검을 만드셨다고.",
     {"blend": ["hero"], "motion": {"hero": "sit"}, "words": {"화덕을": {"do": "kindle", "music": [*TUNES["hearth"], 0.5], "view": at(12, -62, 1.9, 3.6)}}}, "hero"],
    {"wait": 2.4, "firm": True},                         # 모두 장작에 꽂힌 대검을 봅니다
    ["elf", "그럼 저 검도, 원래는 누군가의 저녁이었네요.", "", [-1, 1]],
    {"wait": 1.6, "firm": True},
]
# --- 6. 식은 스튜 ------------------------------------------------------------------
COLD = [
    {**NIGHT, "blend": ["hero", "reed", "elf", "priest"], "put": SEATS, "motion": {"hero": "", "priest": "chat"}, "do": "lay sword pot", "music": TUNES["hearth"], "view": [*TABLE, 1.6]},
    {"do": "serve"},
    {"dark": [0, 0.8], "wait": 1.0},
    ["priest", "앗, 다 식었습니다! 다시 데울까요?", "", "hero"],
    ["hero", "아뇨. 지금이 딱 좋아요.", "", "priest"],
    {"do": "pray"},
    ["priest", "신께 감사드리고, 일마르 님께 감사드리고.", "", [0, 1]],
    ["reed", "……잘 먹겠습니다.", {"wait": 0.5, "firm": True}, [-1, 0]],
    ["hero", "잘 먹을게요, 아버지.", {"view": at(-60, -70, 1.5, 1.6), "wait": 0.9, "firm": True}, [1, 0]],
    {"do": "amen", "motion": {"hero": "eat", "reed": "eat", "elf": "eat"}, "view": at(0, -100, 1.1, 3.4), "wait": 3.6},
]
# --- 7. 그다음 --------------------------------------------------------------------
LOWER = -4.0                                           # 곡이 이 무렵 저절로 커져, 그대로 두면 이 저녁에서 가장 조용한 대화가 가장 시끄럽습니다
LAST = [
    {"dark": [1, 0.9], "wait": 1.4, "firm": True},
    {**NIGHT, "hour": ["deep", 0], "camp": {"gear": ["pack", "tents"], "fire": [0.7, 0]}, "put": {**SEATS, "priest": at(-420, 0, 1, 0)}, "motion": {"hero": "sit", "reed": "eat", "elf": "sit"},
     "loop": {"pot": "", "night": ["night_crickets", -4.0]}, "do": "lay sword pot_new empty0 empty1", "music": TUNES["hearth"], "soften": LOWER, "view": at(0, -76, 1.3, 0)},
    {"hide": ["priest"], "dark": [0, 1.6], "wait": 2.4},
    ["elf", "일곱 자루를 다 찾으면, 어떻게 할 거예요?", "", "hero"],
    ["hero", "부술 거예요. 전부요.", {"wait": 0.4}, "elf"],
    ["elf", "그다음엔 뭘 만들어요?", {"wait": 0.4}, "hero"],
    ["hero", "……제가요?", {"wait": 0.4}, "elf"],
    ["elf", "그날 밤 망치 소리, 둘이었잖아요. 하나는 모루 님이었고요.", "", "hero"],
    {"do": "kindle", "view": at(-50, -66, 1.6, 2.4), "wait": 3.4, "firm": True},      # 장작 속의 대검을 한참 봅니다
    ["hero", "……생각 안 해 봤어요.", "", [1, 0]],
    ["reed", "내일 아침밥.", {"view": at(10, -70, 1.4, 1.0), "wait": 0.5}, "hero"],
    ["hero", "응?", "", "reed"],
    ["reed", "그다음에 만들 거. 토비가 나서기 전에 네가 해.", "", "hero"],
    ["priest", "다 들립니다!", {"do": "startle", "view": at(-150, -70, 0.9, 0.7)}],      # 화면 밖, 바위 앞의 짐 뒤에서. 더 왼쪽이나 가까이로 가면 토비의 초상화가 리드를 가립니다
    {"wait": 1.6},
    {"view": at(0, -200, 0.95, 4.0), "wait": 2.6},
]
# --- 이튿날 아침 -------------------------------------------------------------------
# 대본에 없어 모두 지음. 간밤의 농담(내일 아침밥, 세 그릇째)과 첫날의 짐(여분 담요)을 돌려받고, 셋째 날의 서리를 미리 일러 줍니다
MORNING = [
    {"dark": [1, 1.2], "soften": LOWER, "wait": 1.8, "firm": True},
    {**DUSK, "hour": ["dawn", 0], "rest": True, "camp": {"gear": ["tents"], "fire": [0.6, 0]}, "put": {**SEATS, "hero": LADLE, "elf": at(150, -128, 0, -1), "priest": at(-330, 40, 1, 0)}, "motion": {"hero": "stew", "reed": "eat", "elf": "", "priest": ""},
     "loop": {"pot": SIMMER["pot"], "night": ["morning_birds", -8.0]}, "do": "lay sword pot", "music": "map", "soften": [0, True], "view": at(-10, -80, 1.2, 0)},
    {"dark": [0, 2.2], "hour": ["morning", 16], "wait": 2.4},
    {"go": {"priest": at(-206, 34, 1, -0.4, 230)}, "still": True},
    ["priest", "앗! 오늘이야말로 제가 하려고 했는데요!", {"leap": ["priest"]}, "hero"],
    ["hero", "오늘은 제가 먼저 일어났어요.", "", "priest"],
    ["reed", "한 그릇 더.", "", "hero"],
    ["priest", "벌써 드시고 계셨습니까?!", "", "reed"],
    ["elf", "오늘은 담요를 꺼내 두세요. 저 너머에는 서리가 내렸어요.", {"wait": 0.4, "face": {"elf": [0, -1]}}, "priest"],
    ["hero", "서리요? 여름인데요?", {"motion": {"hero": ""}}, "elf"],
    ["priest", "담요라면 맡겨 주세요! 여분까지 있습니다!", {"leap": ["priest"]}, "elf"],
    ["reed", "……그 짐이 고마운 날이 다 오네.", "", "priest"],
    {"wait": 0.6},
    {"dark": [1, 0.6], "wait": 0.9, "firm": True},
    {"put": {"hero": at(-130, 40, -1, 0.1), "reed": at(-20, 70, -1, 0), "elf": at(40, -60, -1, 0.2), "priest": at(90, 40, -1, 0)}, "motion": {"hero": "", "reed": ""}, "camp": {"gear": [], "fire": [0, 0], "smoke": True}, "loop": {"pot": "", "night": ""}, "do": "take_sword", "view": at(-60, -20, 1.0, 0)},
    {"dark": [0, 0.9], "mist": [-1, 3], "wait": 0.9},
]


def _person(name, motion="sit"):
    """한 사람의 하루: 함께 걷다가, 저녁에는 불 둘레에 앉고, 아침에 다시 함께 걷습니다. 앉은 줄은 장면과 장면 사이에만 보입니다."""
    seat = SEATS[name]
    return [
        {"id": name, "party": True, "until": "arrive"},
        {"id": name, "at": seat[:2], "face": seat[2:], "motion": motion, "after": "arrive", "until": "morning"},
        {"id": name, "party": True, "after": "morning"},
    ]


def _next(name, before, talk, **more):
    """앞 장면이 끝나면 바로 이어지는 장면. start 는 여기부터 해 볼 때(--from) 주인공이 설 자리입니다."""
    return {"id": name, "open": True, "after": before, "start": SEATS["hero"][:2], "profile": True, "talk": talk, **more}


TOWN = {
    "chapter": NAME, "stage": NAME, "camp": CAMP,
    "folk": _person("reed") + _person("elf") + _person("priest", "hush"),
    "scenes": [
        {"id": "arrive", "in": [2200, 1230, 3060, 1980], "start": [3180, 1740], "profile": True, "talk": ARRIVE},
        _next("bowls", "arrive", BOWLS, cut="table"),
        _next("grace", "bowls", GRACE),
        _next("legend", "grace", LEGEND),
        _next("that_night", "legend", THAT_NIGHT),
        _next("cold", "that_night", COLD),
        _next("last", "cold", LAST),                    # 로딩 그림이 이 이름을 봅니다(places.gd)
        _next("morning", "last", MORNING),
    ],
    "states": [
        {"dark": [1, 0], "music": "", "bare": True, "after": "arrive", "until": "morning"},      # 이어 하면 그 장면이 모두를 제자리에 놓을 때까지 어둡게 둡니다
        {"hour": ["morning", 0], "camp": {"gear": [], "fire": [0, 0], "smoke": True}, "after": "morning"},
    ],
    "bounds": [{"in": [0, 0, 7000, 5490], "say": [["reed", "그쪽은 어제 넘은 고개야."]]}],      # 초안. 들어온 쪽(남쪽 끝)으로 되돌아가려 할 때
    # 걷다가 갈 곳을 몰라 헤맬 때. 곧장 걸으면 듣지 않습니다. 네모(in) 안의 어디에서 들어도 맞는 쪽이라, 땅을 옮기면 함께 봅니다(시험 --kiln --part=hints). 못가는 구경하며 머물 만한 데라 늦게 말합니다. 모두 지음
    "nudges": [
        {"wait": 20, "after": "pond", "until": "fair", "in": [2860, 2420, 5400, 3750], "say": [["elf", "웃음소리가 끊긴 데는 못의 오른쪽이에요."]]},
        {"wait": 12, "after": "pond", "until": "fair", "in": [5450, 2000, 6150, 3750], "say": [["reed", "위쪽 숲이 제일 조용해. 그러니까 저기야."]]},
        {"wait": 12, "after": "fair", "until": "arrive", "in": [3060, 850, 6150, 1940], "say": [["reed", "해 넘어가겠다. 왼쪽 길로 가서 쉴 데를 찾자."]]},
        {"wait": 12, "after": "fair", "until": "arrive", "in": [3060, 850, 6150, 1940], "say": [["priest", "감자도 돌아왔으니 저녁을 해야지요! 왼쪽으로 갑시다!"]]},
        {"wait": 12, "after": "morning", "in": [1500, 1150, 6000, 2000], "say": [["elf", "찬 바람이 왼쪽 길에서 와요. 그쪽으로 가요."]]},
        {"wait": 12, "after": "morning", "in": [900, 0, 1500, 1750], "say": [["reed", "이제 위로 쭉 올라가기만 하면 돼."]]},
    ],
}
DATA = {"town": TOWN, "evening": EVENING_RULES}
