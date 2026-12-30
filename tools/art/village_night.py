"""첫 마을의 그날 밤(기획서 4.7.4, 대본 7과 8). 되찾은 칼을 안고 대장간에 가서, 꺼진 화덕에 불을 붙이고, 대장장이와 번갈아 망치를 칩니다.
쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있고, 표로 적을 수 없는 일(칼 걸기, 불 붙이기, 박자의 놀이)은 game/scripts/world/village_night.gd 에 있습니다.

고친 뒤에는 땅을 다시 그리지 않고 표만 다시 씁니다: village.py 의 --tell
대본의 말은 글자 그대로 둡니다. 대본에 없어 지은 짧은 말은 "지음" 이라고 적었습니다.
"""

NOBODY = "nobody"      # 끝나지 않는 때. 장면이 세울 때만 보이는 사람입니다

# 박자마다 치는 때(초). 갈수록 길고 빨라지고, 마지막은 셋잇단으로 구릅니다
BEATS = [
    [0, 0.8],
    [0, 0.7, 1.4],
    [0, 0.66, 0.99, 1.65],
    [0, 0.31, 0.93, 1.24, 1.86],
    [0, 0.58, 0.87, 1.45, 2.03, 2.32, 2.9],
]
# 한 박자가 끝날 때마다 깨어나는 마을(village_night.gd 의 _wake).
#   nod 친 직후 대장장이의 말    views [x, y, 크기, 가는 초, 불이 켜질 집들] 차례로 비추기    out 문밖에 나와 선 사람들 {id: [x, y, 볼 쪽 x, y]}    doors 열리는 문
#   walk [x, y, 크기, 초] 천천히 훑기    quiet 곡까지 잦아들고 망치 소리만 울리는 초    say [누가, 말, 말풍선이 뜰 자리 x, y, 초]    talk 돌아온 뒤 나누는 말
WAKE = [
    {"nod": "……그렇지.", "views": [[4400, 560, 0.95, 2.4, ["mill"]]], "say": [["granny", "……이 소리.", 4400, 560, 1.9]]},
    {"views": [[3480, 1330, 0.95, 2.2, ["inn"]]], "say": [["innkeeper", "들려요?", 3385, 1330, 1.5], ["herbalist", "들려.", 3570, 1330, 1.5]],
     "talk": [["reed", "영감님, 다리가…….", {"view": [2850, 2546, 1.14, 0.9], "wait": 0.6}, "smith"], ["smith", "밟아라.", "", "reed"]]},      # 지음. 풀무 곁의 리드가 초상화에 가리지 않게 카메라가 비켜섭니다
    {"views": [[2540, 1350, 0.95, 2.0, ["bakery"]]], "say": [["kid", "엄마, 깡깡 소리 나!", 2540, 1340, 1.9]]},
    {"views": [[3150, 1545, 0.3, 2.6, ["*"]]], "doors": ["inn", "bakery"],
     "out": {"baker": [2610, 1600, -0.2, 1], "kid": [2668, 1622, -0.3, 1], "merchant": [2860, 1640, -0.4, 1], "innkeeper": [3420, 1608, -0.6, 1], "herbalist": [3560, 1604, -0.6, 1],
             "priest": [3318, 1676, -0.6, 1], "elf": [3246, 1650, -0.6, 1], "villager_a": [2766, 1668, -0.2, 1], "villager_b": [3064, 1668, -0.5, 1], "granny": [3700, 1700, -0.8, 1]},
     "walk": [[3560, 1610, 0.92, 2.4], [2660, 1610, 0.92, 8.0]]},
    {"nod": "……그렇지.", "views": [[3150, 1545, 0.262, 3.0]], "quiet": 6.0},
]
TUNES = {"hang": ["the_long_way_home", -7.0, 8.0], "fire": ["with_these_hands", -7.0, 4.6]}      # 제안. 기획자가 아직 듣지 않았습니다
WORDS = {"early": "급하다.", "late": "늦다.", "broke": ["reed", "숟가락 값은 제가 낼게요. 얘 빈털터리예요.", "", "smith"]}      # 뒤의 것은 지음(금화가 하나도 없을 때만)
HOMES = ["south", "field", "west", "corner", "east", "hill"]      # 대장간에서 가까운 집부터

TWELFTH = [
    {"go": {"hero": [2486, 2722, 1, -0.5, 150], "reed": [2350, 2712, 1, -0.3, 150]}, "view": [2500, 2590, 1.35, 1.6], "do": "caught"},
    ["smith", "……문 닫았다.", "", [0, -1]],
    {"do": "set_down"},
    ["hero", "되찾아 왔어요.", "", "smith"],
    {"do": "hang"},
    ["smith", "아홉, 열, 열하나……. 하나가 비는군.", "", [0, -1]],
    {"do": "empty"},
    ["reed", "……여기요.", "", "smith"],
    ["hero", "어? 그 칼…….", {"go": {"hero": [2616, 2690, 0.5, -1, 130]}}, "reed"],
    ["reed", "소굴에서 한 자루씩 나눠 줬어. ……장부 마지막 장, 빈 장 아니야.", "", "hero"],
    {"do": "draw"},
    ["smith", "……만든 날 그대로구먼. 한 번도 안 뽑았어.", "", [0, 1]],
    ["reed", "뽑으면 갈아야 하잖아요. 귀찮아서.", "", "smith"],
    {"do": "wall"},
    ["smith", "나머지 열한 자루에 운 사람이 몇인데. 다 만든 놈 잘못이야.", "", [0, -1]],
    ["hero", "저희 아버지도 대장장이였어요. 아버지가 만든 검도 나쁜 사람들이 가져갔고요.", "", "smith"],
    ["hero", "그럼…… 저희 아버지도 잘못한 거예요?", {"view": [2700, 2500, 1.62, 1.8], "wait": 0.9, "firm": True}, "smith"],
    ["smith", "…….", {"face": {"smith": [-0.6, 1]}, "wait": 0.6, "firm": True}, "hero"],
    {"wait": 1.1, "firm": True},
    ["smith", "아니다. 네 아버지 잘못이 아니야.", "", "hero"],
    {"do": "hands"},
    ["smith", "……그 칼 이리 줘 봐라. 날이 엉망이구나.", {"motion": {"smith": ""}, "view": [2690, 2505, 1.5, 1.2], "wait": 0.9}, "hero"],
    ["hero", "……네!", {"motion": {"hero": "offer"}, "wait": 0.6}, "smith"],
    {"do": "dim"},
]
FIRE = [
    {"do": "apron"},
    ["smith", "……불씨가 없군. 세 해를 꺼 뒀으니.", "", [0, -1]],
    {"do": "great"},
    ["hero", "불은 있어요.", "", "smith"],
    {"do": "light"},
    ["smith", "……그건 누가 만든 거냐.", {"view": [2790, 2560, 1.3, 1.2]}, "hero"],
    ["hero", "저희 아버지요.", "", "smith"],
    {"wait": 1.0, "firm": True},
    ["smith", "……좋은 대장장이였구나.", "", "hero"],
    ["hero", "……네.", "", "smith"],
    {"do": "offer"},
    ["smith", "들 수 있겠냐.", "", "hero"],
    ["hero", "네! ……윽. 네!", "sledge", "smith"],
    ["smith", "이름이 뭐냐.", "", "hero"],
    ["hero", "모루요!", "", "smith"],
    {"do": "anvil"},
    ["smith", "모루. 내가 작은 망치로 짚으면, 너는 그 자리를 쳐라.", "", "hero"],
    ["reed", "저는 구경할게요. 담이 결려서.", "", "smith"],
    ["smith", "풀무 밟아라.", "", "reed"],
    ["reed", "……네.", "", "smith"],
    {"do": "melt"},
    ["smith", "열한 자루는 녹인다. 이 마을엔 냄비가 더 급해.", "", [0, -1]],
]
LAST = [
    {"do": "back"},
    ["reed", "그것도 녹이세요. 원래 여기 거니까.", "", "smith"],
    {"do": "return"},
    ["smith", "이건 지키라고 만든 칼이다. 그렇게 쓴 놈은 너뿐이야.", "", "reed"],
    ["reed", "……한 번도 안 뽑았다니까요.", "", "smith"],
    ["smith", "그러니까 말이다.", "", "reed"],
    {"do": "belt"},
    {"read": "swords"},
    {"do": "strike"},
    {"read": ""},
    ["hero", "빈 장이라며.", "", "reed"],
    ["reed", "이제 비었어.", {"motion": {"reed": ""}}, "hero"],
    {"do": "honed"},
    ["smith", "다 됐다. 숟가락 값만 내라.", "", "hero"],
    {"do": "pay"},
    ["hero", "우아, 이제 빵도 썰리겠다!", "", "reed"],
    {"do": "leave"},
]

NIGHT = {"music": ["", 0.0, 0.0], "night": {"beats": BEATS, "wake": WAKE, "tunes": TUNES, "words": WORDS, "homes": HOMES}, "town": {
    "chapter": "village", "bare": True, "stage": "village_night",
    "states": [
        {"after": "twelfth", "hour": ["deep"]},
        {"after": "twelfth", "until": "fire", "music": [*TUNES["hang"], 1.5]},      # 불을 붙이는 장면부터 이어 할 때. 그냥 하면 칼을 걸 때의 곡이 이어지고 있습니다
        {"after": "fire", "music": [*TUNES["fire"], 1.5]},
    ],
    "folk": [
        {"id": "reed", "follow": 0, "until": "twelfth"},
        {"id": "reed", "who": "reed_bare", "at": [2806, 2716], "face": [-1, -0.5], "after": "twelfth"},
        {"id": "smith", "at": [2430, 2640], "face": [0, 1], "motion": "wipe", "still": True, "reach": 150, "until": "twelfth"},
        {"id": "smith", "who": "smith_apron", "at": [2830, 2556], "face": [0, -1], "still": True, "after": "twelfth"},
    ] + [{"id": one, "at": [3480, 1700], "after": NOBODY} for one in ("granny", "innkeeper", "herbalist", "baker", "kid", "merchant", "villager_a", "villager_b", "elf", "priest")],
    "scenes": [
        {"id": "asleep", "open": True, "how": "bubble", "talk": [["hero", "……다들 자나 봐."], ["reed", "살살 걸어. 밤중에 칼 열한 자루 안고 다니면 도둑인 줄 안다."]]},      # 지음
        {"id": "lamp", "in": [1500, 1500, 2300, 2480], "how": "bubble", "talk": [["hero", "대장간에 불이 켜져 있어."]]},                                                        # 지음
        {"id": "twelfth", "in": [2130, 2480, 3000, 2960], "talk": TWELFTH},
        {"id": "fire", "open": True, "after": "twelfth", "talk": FIRE},
        {"id": "hammer", "open": True, "after": "fire", "talk": [{"do": "beat"}]},
        {"id": "home", "open": True, "after": "hammer", "talk": LAST},
    ],
    "bounds": [
        {"in": [1700, 1480, 3700, 3000], "until": "twelfth", "say": [["reed", "어디 가. 대장간은 저 아래야."]]},                                                              # 지음
    ],
    "nudges": [
        {"wait": 18, "until": "twelfth", "say": [["reed", "팔 빠지겠다. 얼른 가자."]]},                                                                                      # 지음
    ],
}}
