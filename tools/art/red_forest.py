"""북쪽 길 둘째 날의 땅 「붉은 안개 숲」(red_forest)의 표입니다(기획서 4.7.5). 땅을 그리는 방법은 journey_ground.py, 물건은 forest_props.py 에 있습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/red_forest.py <재료 폴더들> game/assets/map [--plan <그림>]

남쪽 끝에서 북쪽을 보고 시작해, 이번에는 서쪽으로 먼저 굽습니다. 이튿날 아침에 들어서서 해 질 녘에 야영지에 닿습니다.
    붉은 어귀(start, gate. 뒤는 어제의 초록) → 첫 빈터(glade. 늑대 떼) → 턱(rim)에 올라 안개가 고인 골짜기를 내려다봄 → 늑대굴의 골짜기(valley. 바위턱 ledge)
    → 거울 못(north 는 나무가 비치는 북쪽 물가, south 는 쉼터가 있는 남쪽 물가. 어느 쪽으로 돌아도 됨) → 거미의 숲(grove) → 안개의 골을 끼고 도는 길(lane5, lane6) → 야영지(camp) → 북쪽 끝(exit)
곁길 셋: 어귀 동쪽의 버섯 고리(dell), 첫 빈터 남서쪽의 저녁거리 버섯이 자라는 우묵한 자리(hollow), 못 동쪽의 사슴뿔(antler)
옛 길의 돌기둥(waystone)이 큰길을 따라 서 있어, 안개 속에서도 어디로 가야 하는지 알 수 있습니다.
좌표는 (x, 화면 y) 이고, 땅의 모양(TERRACES, SKY, RAMPS, LAKES)만 (x, v) 입니다: 화면의 y = v - 높이. up 이 바꿔 줍니다.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import forest_props
import forest_story
import journey_ground
import red_fights
from journey_ground import smooth

NAME = "red_forest"
W, H, VH = 7000, 5600, 6260
REACH = ["start"]
PROPS, PROPS_BY = forest_props.PROPS, forest_props


def up(level, points):
    """화면의 자리들을 그 높이의 땅의 자리(x, v)로 바꿉니다."""
    return [(x, y + level) for x, y in points]


# --- 배치 --------------------------------------------------------------------
FIRE = tuple(forest_story.FIRE)                        # 둘째 저녁의 모닥불. 둘러앉는 자리와 그림자가 비칠 안개의 벽은 여기서 잽니다(맵 json 의 later.camp)
RIM, HIGH, NORTH, BACK = 160, 200, 380, 520            # 골짜기를 내려다보는 턱, 골짜기의 북쪽과 못의 땅, 거미의 숲과 야영지, 그 뒤의 높은 숲
# 자리: (x, 화면 y, 높이, 가로 반지름, 세로 반지름)
SPOTS = {
    "start": (5300, 5370, 0, 470, 210), "gate": (5180, 5060, 0, 430, 210), "lane1": (4800, 4840, 0, 420, 230),
    "glade": (3900, 4540, 0, 980, 540), "glade_e": (4300, 4540, 0, 640, 510), "glade_w": (3480, 4540, 0, 640, 510),
    "dell_in": (5830, 4960, 0, 320, 160), "dell": (6330, 4800, 0, 390, 230),
    "hollow_in": (2760, 4930, 0, 380, 190), "hollow_mid": (2080, 5080, 0, 420, 190), "hollow": (1340, 5110, 0, 480, 220),
    "rim": (2230, 4260, RIM, 400, 210), "brink": (1840, 4180, RIM, 400, 180),
    "valley": (1640, 3380, 0, 960, 550), "valley_w": (1240, 3380, 0, 580, 490), "valley_e": (2060, 3420, 0, 540, 450),
    "ledge": (2175, 2975, HIGH, 200, 86), "ledge_up": (2420, 2840, HIGH, 280, 130),
    "lane3": (2860, 2900, HIGH, 380, 220), "lane3b": (3260, 3010, HIGH, 390, 250),
    "north_w": (3740, 2720, HIGH, 380, 150), "north": (4450, 2640, HIGH, 700, 120), "north_e": (5200, 2700, HIGH, 420, 150),
    "south_w": (3680, 3330, HIGH, 390, 210), "south": (4450, 3450, HIGH, 800, 175), "south_e": (5270, 3350, HIGH, 420, 210),
    "east": (5760, 3010, HIGH, 340, 370), "lane4": (5860, 2640, HIGH, 340, 210), "antler_in": (6150, 3330, HIGH, 270, 170), "antler": (6480, 3270, HIGH, 300, 220),
    "grove_in": (5780, 1810, NORTH, 370, 230), "grove": (4950, 1500, NORTH, 880, 520), "grove_e": (5320, 1500, NORTH, 550, 480), "grove_w": (4580, 1500, NORTH, 550, 480),
    "lane5": (3800, 1710, NORTH, 450, 220), "lane6": (3200, 1750, NORTH, 430, 190),
    "camp": (2620, 1530, NORTH, 640, 330), "camp_w": (2060, 1640, NORTH, 420, 200), "turn": (1470, 1530, NORTH, 330, 230), "north1": (1240, 1060, NORTH, 270, 360), "exit": (1210, 460, NORTH, 250, 420),
}
# 높은 땅: (높이, 가장자리 (x, v)). 안개의 골에 선 가장자리는 남쪽으로 갈수록 골 쪽으로 나오게 적습니다. 그러지 않으면 가장 튀어나온 데서 아래로 떨어지는 바위벽이 자로 그은 듯 곧게 보입니다
TERRACES = [
    (RIM, up(RIM, [(-200, 3990), (500, 3980), (900, 3990), (1300, 3975), (1560, 3960), (2050, 3955), (2400, 3990), (2620, 3920), (2800, 3700), (3060, 3560), (3240, 3640), (3310, 3800), (3170, 3990), (2900, 4130), (2760, 4330), (2620, 4560), (2350, 4670), (2000, 4650), (1700, 4710), (1400, 4730), (1000, 4710), (600, 4750), (-200, 4730)])),
    (HIGH, up(HIGH, [(-200, 4060), (380, 4020), (520, 3800), (600, 3500), (570, 3200), (620, 2950), (760, 2740), (1000, 2640), (1400, 2620), (1780, 2660), (1930, 2780), (1965, 2950), (2040, 3030), (2310, 3030), (2400, 2960), (2520, 2980), (2860, 3080), (2960, 3260), (2990, 3480), (3120, 3640), (3500, 3720), (4000, 3700), (4500, 3730), (5000, 3710), (5500, 3740), (6000, 3700), (6500, 3730), (7200, 3700), (7200, 1700), (-200, 1700)])),
    (NORTH, up(NORTH, [(900, -300), (920, 300), (880, 700), (900, 1100), (940, 1480), (1160, 1730), (1560, 1880), (2100, 1950), (2700, 1970), (3200, 2030), (3700, 2060), (4100, 2120), (4500, 2160), (5000, 2180), (5500, 2170), (6050, 2120), (6300, 1960), (6380, 1500), (6400, 900), (6400, -300),
                        (4140, -300), (4105, 260), (4125, 480), (4070, 640), (4095, 800), (4030, 910), (4050, 1040), (3985, 1130), (4005, 1250), (3930, 1330), (3880, 1420), (3600, 1460), (3380, 1440), (3240, 1480), (3150, 1420), (3110, 1310), (3000, 1240), (2820, 1262), (2600, 1236), (2380, 1258), (2180, 1200), (2060, 1060), (1900, 960), (1745, 905), (1690, 800), (1610, 745), (1625, 660), (1545, 590), (1570, 480), (1500, 400), (1530, 290), (1465, 200), (1490, 90), (1420, 0), (1445, -120), (1400, -300)])),
    (BACK, up(BACK, [(4130, -300), (4170, 400), (4230, 740), (4480, 820), (4950, 850), (5420, 825), (5820, 800), (6040, 900), (6120, 1200), (6230, 1650), (6400, 1900), (7200, 1950), (7200, -300)])),
    (BACK, up(BACK, [(-200, -300), (950, -300), (970, 300), (930, 700), (950, 1100), (930, 1330), (980, 1540), (760, 1700), (400, 1760), (-200, 1780)])),
]
# 안개의 골: 이 안에서 높은 땅이 아닌 곳은 비어 있고, 그 너머로 안개의 바다가 보입니다. 야영지의 북쪽과 동쪽입니다
SKY = [(1300, -900), (4300, -900), (4300, 1700), (3950, 1950), (2800, 1950), (1700, 1600), (1300, 1200)]
RAMPS = [
    ("dirt", 300, [(2980, 4510, 0), (2690, 4490, 84), (2420, 4440, RIM)]),
    ("dirt", 340, [(1820, 4220, RIM), (1790, 3990, 84), (1720, 3740, 0)]),
    ("dirt", 290, [(2370, 3580, 0), (2560, 3410, 100), (2700, 3210, HIGH)]),
    ("dirt", 330, [(5880, 2740, HIGH), (5870, 2540, 290), (5800, 2330, NORTH)]),
]
# 이어지는 길: (자리, 자리, 휨, 흙길의 너비 절반). 오래 사람이 다니지 않아, 숲이 깊어질수록 낙엽에 묻혀 좁아집니다
TRAILS = [
    ((5310, 5760, 0), "start", 0, 62), ("start", "gate", 10, 60), ("gate", "lane1", 0, 56), ("lane1", "glade_e", 0, 52), ("glade_e", "glade", 20, 46), ("glade", "glade_w", -10, 46), ("glade_w", (2990, 4510, 0), 0, 50),
    ((2430, 4285, RIM), "rim", 0, 50), ("rim", "brink", 0, 50), ("brink", (1820, 4060, RIM), 0, 50), ((1720, 3740, 0), "valley", 20, 40), ("valley", "valley_e", 10, 40), ("valley_e", (2370, 3580, 0), 0, 44), ((2700, 3010, HIGH), "lane3", 0, 48), ("lane3", "lane3b", 10, 48),
    ("lane3b", "north_w", 10, 44), ("north_w", "north", 0, 44), ("north", "north_e", 0, 44), ("north_e", "lane4", 20, 44), ("lane3b", "south_w", 10, 44), ("south_w", "south", 10, 40), ("south", "south_e", 10, 40), ("south_e", "east", 20, 44), ("east", "lane4", 0, 48), ("lane4", (5880, 2540, HIGH), 0, 48),
    ((5800, 1950, NORTH), "grove_in", 0, 46), ("grove_in", "grove_e", 0, 36), ("grove_e", "grove", 0, 30), ("grove", "grove_w", 0, 30), ("grove_w", "lane5", 0, 38), ("lane5", "lane6", 10, 44), ("lane6", (2700, 1690, NORTH), 0, 42), ((2700, 1690, NORTH), "camp_w", 0, 40), ("camp_w", "turn", 0, 40), ("turn", (1330, 1280, NORTH), 30, 40), ((1330, 1280, NORTH), "north1", 0, 40), ("north1", (1305, 850, NORTH), 0, 38), ((1305, 850, NORTH), (1180, 650, NORTH), 0, 36), ((1180, 650, NORTH), "exit", 0, 36), ("exit", (1285, 260, NORTH), 0, 36), ((1285, 260, NORTH), (1190, 60, NORTH), 0, 34), ((1190, 60, NORTH), (1200, -120, NORTH), 0, 34),
    ("gate", "dell_in", 10, 36), ("dell_in", "dell", 10, 32), ("glade_w", "hollow_in", 0, 36), ("hollow_in", "hollow_mid", 10, 34), ("hollow_mid", "hollow", 10, 30), ("ledge_up", "ledge", 0, 30), ("lane3", "ledge_up", 0, 34), ("east", "antler_in", 20, 34), ("antler_in", "antler", 0, 30),
]
CREEKS, FORDS, FALLS = [], [], []
# 거울 못: 동그란 못이 되지 않게 셋을 이어 하나로 팝니다. 남쪽 물가의 가운데(쉼터)에 서면 못이 한 화면에 다 들어옵니다
POND = [(4120, 3010, 390, 165), (4520, 3035, 560, 232), (4940, 2995, 370, 178)]
LAKES = [[(x, y + HIGH, rx, ry) for x, y, rx, ry in POND]]
DIP = (15, 78)                                         # 못가를 완만하게 깎아, 북쪽 둔치에 바위 조각이 이빨처럼 드러나지 않게 합니다
MOUNDS = []

# 손으로 놓는 물건: (이름, x, 화면 y, 뒤집기)
LANDMARKS = [
    # 붉은 어귀: 두 그루가 문처럼 선 사이로 들어갑니다
    ("maple_a", 4890, 5300, False), ("maple_a", 5610, 5250, True), ("waystone", 5400, 5130, False), ("birch_a", 5030, 5420, False), ("amber_a", 5790, 5420, True),
    # 첫 빈터의 둘레에 기둥처럼 선 나무
    ("birch_a", 3060, 4320, False), ("birch_b", 3130, 5010, True), ("maple_b", 4760, 4330, True), ("birch_a", 4690, 4180, False), ("bare_a", 4870, 4560, False), ("maple_b", 2700, 4830, False), ("birch_a", 3960, 5170, True), ("waystone", 3080, 4640, True),
    # 골짜기를 내려다보는 턱
    ("waystone", 2140, 4110, False), ("birch_a", 2500, 4330, False), ("bare_a", 1500, 4240, True),
    # 늑대굴의 골짜기: 둘레에 솟은 바위와 죽은 나무
    ("den_rock", 1390, 2915, False), ("spire_a", 790, 3200, False), ("spire_b", 890, 3060, True), ("spire_b", 760, 3560, False), ("spire_a", 960, 3790, True), ("spire_b", 1130, 3850, False), ("bare_a", 1810, 2990, True), ("spire_b", 2290, 3310, True), ("spire_a", 2190, 3850, False), ("spire_b", 2050, 3880, True), ("rock_c", 1020, 3000, True),
    ("antler", 1650, 3060, False), ("log_hollow", 1190, 3730, False),
    # 거울 못: 북쪽 물가의 나무들이 물에 거꾸로 비칩니다. 물가에 바투 선 자작나무는 줄기가 가늘어 길을 가리지 않습니다
    ("maple_b", 3640, 2560, False), ("maple_a", 3900, 2520, True), ("amber_a", 4160, 2500, False), ("maple_b", 4400, 2530, True), ("maple_a", 4660, 2500, False), ("amber_a", 4910, 2525, True), ("maple_b", 5150, 2500, False), ("maple_a", 5400, 2470, True),
    ("birch_b", 3990, 2790, False), ("birch_a", 4330, 2765, True), ("birch_b", 4800, 2770, False), ("birch_a", 5130, 2775, False), ("maple_d", 4590, 2768, False), ("maple_d", 3860, 2830, True), ("amber_c", 5230, 2830, False),
    ("waystone", 3420, 2830, False), ("birch_a", 3560, 3420, False), ("birch_b", 5400, 3440, True), ("log_seat_a", 4390, 3400, False), ("maple_d", 5010, 3640, False), ("maple_d", 3990, 3650, True), ("amber_c", 4700, 3670, False),
    # 거미의 숲: 북쪽의 굵은 가지 셋(LATER 의 boughs)과, 둘레에 거미줄 친 나무
    ("web_tree", 4400, 1110, False), ("maple_a", 5000, 1060, False), ("web_tree", 5620, 1130, True), ("bare_a", 4120, 1290, True), ("web_tree", 5930, 1420, False), ("bare_a", 4730, 1030, False), ("bare_a", 5310, 1050, True), ("birch_a", 4210, 1960, False), ("bare_a", 5420, 2090, False),
    ("web_big", 4700, 1090, False), ("web_mid", 5330, 1090, False), ("web_torn", 5770, 1230, True), ("web_mid", 4260, 1200, True), ("web_torn", 4030, 1440, False),
    ("waystone", 5990, 1830, False), ("waystone", 3850, 1560, True),
    # 야영지: 바람을 막는 바위. 오른쪽 끝이 불의 330 왼쪽입니다
    ("shelter_rock", FIRE[0] - 640, FIRE[1] - 40, True), ("drywood", FIRE[0] - 480, FIRE[1] - 6, False), ("waystone", 1560, 1330, False),
    # 북쪽 끝
    ("birch_a", 1420, 830, False), ("bare_a", 1030, 700, False), ("birch_b", 1040, 1160, True), ("frost_a", 1330, 640, False), ("frost_b", 1110, 480, True), ("frost_a", 1370, 330, True), ("frost_b", 1290, 180, False), ("frost_a", 1080, 260, False),
    # 곁길: 버섯 고리와 그루터기, 저녁거리 버섯이 자라는 자리, 사슴이 떨군 뿔
    ("stump_ring", 6340, 4790, False), ("log_hollow", 6620, 4850, True),
    ("forage_shroom", 1180, 5080, False), ("forage_shroom", 1330, 5040, True), ("forage_shroom", 1470, 5110, False), ("forage_shroom", 1250, 5180, True), ("log_moss", 1330, 4990, False),
    ("antler", 6540, 3240, True), ("waystone", 6660, 3190, False), ("log_hollow", 6330, 3200, False),
]
# 버섯 고리: 그루터기를 둘러싼 동그라미. 두 자리가 비어 있어 안으로 들어설 수 있습니다
RING = [("shroom_small_" + "abc"[k % 3], int(6340 + 205 * np.cos(a)), int(4775 + 118 * np.sin(a)), k % 2 == 1) for k, a in enumerate(np.linspace(0, 2 * np.pi, 22, endpoint=False)) if k not in (5, 6)]
LANDMARKS += RING
# 땅과 한 몸인 것: (이름, x, 그림의 아래 끝 y). 바위턱은 물건으로 두면 위에 앉은 고블린을 가리고, 바닥의 거미줄은 밟고 선 사람의 발을 가립니다
BAKED = [("ledge_rock", 2170, 3200), ("web_floor", 4330, 1330), ("web_floor", 5640, 1420), ("web_floor", 4180, 1720), ("web_floor", 5700, 1930),
    ("den_campfire", FIRE[0], FIRE[1] + 27)]
# 싸움터와 이야기의 자리(화면). 게임은 읽지 않고, 싸움과 저녁의 표가 씁니다(맵 json 의 later).
#   in 걸을 수 있는 네모 [왼쪽, 위, 너비, 높이], door 들어서는 자리, next 이긴 뒤 나가는 자리
#   ledge 고블린이 올라앉는 바위턱 [x, y, 가로 반지름, 세로 반지름](골짜기보다 200 높음), climb 거기로 올라가는 비탈의 밑과 위, den 늑대굴의 입구
#   boughs 고치를 매달 굵은 가지 [매달린 밑의 땅 x, y, 실이 잎 속으로 들어가는 높이(땅에서 위로)]
LATER = {
    "wolves": {"in": [3150, 4120, 1500, 860], "door": [4800, 4840], "next": [2960, 4510]},
    "den": {"in": [900, 3020, 1440, 760], "door": [1720, 3740], "next": [2370, 3580], "ledge": [2175, 2975, 190, 84], "climb": [[2370, 3580], [2700, 3010]], "den": [1370, 2950]},
    "spider": {"in": [4260, 1100, 1400, 800], "door": [5780, 1810], "next": [3800, 1710], "boughs": [[4480, 1150, 330], [5060, 1100, 330], [5560, 1170, 330]]},
    "camp": {"fire": list(FIRE), "fog": [FIRE[0] - 500, FIRE[1] - 520, 1000, 320]},
}

# --- 숲의 얼굴 -----------------------------------------------------------------
GREEN = 5270                                           # 이 자리(화면 y)보다 남쪽은 어제 걷던 초록 숲입니다
COLD = (1220, 380, 640, 860)                           # 북쪽 끝: 잎이 듬성해지고 서리가 앉는 자리 (x, y, 가로, 세로)
SPIDERS = (4950, 1500, 1180, 800)                      # 거미의 숲과 그 둘레
SHORE = (4500, 3040, 1180, 520)                        # 거울 못과 그 둘레
VALE = (1600, 3340, 1150, 720)                         # 늑대굴의 골짜기와 그 둘레
# 비워 둘 자리(가운데 x, y, 반지름 둘): 싸움터 셋과 야영지. 나무가 자라지 않고, 바닥도 덜 붉어 붉은 예고가 눈에 띕니다
CLEAR = [(3900, 4540, 900, 480), (1660, 3390, 860, 470), (4950, 1500, 800, 460), (FIRE[0], FIRE[1] + 20, 420, 270)]
STRAND = (4500, 3520, 1000, 300)                       # 못의 남쪽 물가. 못이 한눈에 들어오게 큰 나무를 심지 않습니다
SEAT_VIEW = (4440, 3250, 330, 130)                     # 통나무에 앉아 못을 바라보는 앞. 덤불도 심지 않습니다


def near(spot, x, y):
    """둥근 자리의 한가운데가 0, 가장자리가 1."""
    return np.hypot((x - spot[0]) / spot[2], (y - spot[1]) / spot[3])


def field(x, y):
    """싸움터의 안이 1, 밖이 0. 붉은 예고가 묻히지 않게 이 안은 이끼와 흙이 바탕이고, 붉은 잎은 가장자리로 밀려나 있습니다."""
    return np.maximum.reduce([1 - smooth(near(spot, x, y), 0.86, 1.14) for spot in CLEAR])


def sunny(land):
    """빈터와 길은 햇살이 들어 1, 우거진 숲은 0. 이끼가 덮인 정도(land.moss)와 흙이 드러난 정도(land.soil)도 여기서 정해 둡니다."""
    X, Y = land.X, land.V - np.maximum(land.L, 0)
    arena = field(X, Y)
    moss = 0.34 + 0.16 * (1 - smooth(near(SHORE, X, Y), 0.75, 1.15)) + 0.12 * (1 - smooth(near(VALE, X, Y), 0.7, 1.0)) - 0.10 * (1 - smooth(near(SPIDERS, X, Y), 0.7, 1.0))
    moss = moss * (1 - arena) + 0.56 * arena
    land.moss = (moss + 0.22 * land.noise(260, 51) + 0.10 * land.noise(90, 52)).astype(np.float32)
    land.soil = (arena * 0.74 + 0.24 * land.noise(210, 77) + 0.12 * land.noise(70, 78)).astype(np.float32)
    land.green = smooth(Y, GREEN - 190, GREEN + 90).astype(np.float32)
    return smooth(land.trail, -190, -40)


def calm(a, mean, flat, grey):
    """무늬를 가라앉힙니다: 평균 빛깔(mean) 쪽으로 모아 얼룩을 줄이고, 빛깔을 조금 뺍니다. 그래야 그 위에 선 사람과 붉은 예고가 눈에 띕니다."""
    was, want = np.array(mean[0], np.float32), np.array(mean[1], np.float32)
    a = want + (a - was) * want.mean() / was.mean() * flat
    return a * (1 - grey) + (a @ np.array([0.30, 0.55, 0.15], np.float32))[..., None] * grey


def small(name):
    """무늬를 절반으로 줄인 것의 이름. 그려진 잎이 40px 가 넘어, 흩날리는 낱장(22px)과 같은 크기로 줄여 씁니다."""
    key = name + "_small"
    if key not in journey_ground._sheets:
        a = journey_ground.sheet(name)
        journey_ground._sheets[key] = a.reshape(a.shape[0] // 2, 2, a.shape[1] // 2, 2, 3).mean((1, 3))
    return key


# 무늬마다 (본디의 평균 빛깔, 깔고 싶은 평균 빛깔)
LEAF, RUST, MOSS = ((89, 27, 17), (138, 62, 46)), ((89, 27, 17), (152, 90, 50)), ((19, 75, 13), (86, 102, 52))


def turf(land, at, spots, sy, x):
    """낙엽이 덮인 바닥과 이끼가 섞이고, 남쪽 끝은 아직 초록입니다. 낙엽은 자리마다 붉은 단풍과 누런 단풍의 몫이 다릅니다."""
    litter = journey_ground.scatter(small("t_leaves"), sy, x, 45)
    amber = smooth(spots(420, 64) + 0.35 * spots(90, 65), -0.2, 1.3)[..., None]
    leaves = calm(litter, LEAF, 0.56, 0.12) * (1 - amber) + calm(litter, RUST, 0.56, 0.12) * amber
    moss = calm(journey_ground.scatter(small("t_moss"), sy, x, 40), MOSS, 0.52, 0.12)
    ragged = 0.10 * spots(34, 53) + 0.06 * spots(11, 54) + 0.03 * spots(4, 55)
    edge, bare = at(land.moss) + ragged, at(land.soil) + ragged
    image = np.where((bare > 0.5)[..., None], journey_ground.scatter("t_path", sy, x, 50) * DAMP, leaves)
    image = np.where((edge > 0.5)[..., None], moss, image)
    image = np.where(((np.abs(edge - 0.5) < 0.02) | (np.abs(bare - 0.5) < 0.02) & (edge < 0.5))[..., None], image * 0.88, image)
    south = at(land.green)
    green = (south + 0.16 * spots(110, 56) + 0.09 * spots(30, 57) + 0.05 * spots(8, 58) > 0.5) & (south > 0.02)
    return np.where(green[..., None], journey_ground.scatter("t_glade", sy, x, 43), image)


DAMP = np.array([0.62, 0.57, 0.54], np.float32)      # 안개에 젖은 흙의 빛깔


def dirt(land, at, spots, sy, x):
    """옛 길의 흙. 안개에 젖어 짙은 갈색입니다. 남쪽 끝은 어제의 밝은 흙길이 이어집니다."""
    earth = journey_ground.scatter("t_path", sy, x, 50)
    damp = 1 - smooth(at(land.green) + 0.12 * spots(60, 59), 0.35, 0.85)[..., None]
    return earth * (1 - damp * (1 - DAMP))


HANG = ("t_moss", (4.0, 1.25, 3.2))
HAZE = (232, 206, 198)
WET = False                                            # 거울 못은 물결이 흐르지 않습니다. 비친 그림자를 일렁이게 하는 것은 게임의 world/mirror.gd 입니다


def pool(land, at, spots, sy, x, deep, tone):
    """거울 같은 물낯. 북쪽은 숲의 그늘이 비쳐 짙고, 남쪽으로 올수록 안개 낀 하늘이 비쳐 밝습니다. 붉은 숲과 맞서는 푸르스름한 물빛입니다. 나무의 그림자는 reflect 가 거꾸로 얹습니다."""
    top, low = min(y - ry for _, y, _, ry in POND), max(y + ry for _, y, _, ry in POND)
    down = np.clip((sy - top) / (low - top) + 0.05 * spots(170, 60) + 0.02 * spots(40, 61), 0, 1)
    tint = np.stack([np.interp(down, [0, 0.35, 0.7, 1], one) for one in ((42, 62, 104, 164), (62, 96, 156, 208), (92, 132, 194, 232))], -1)
    shore = smooth(deep + 5 * spots(26, 62), 26, 2)[..., None]      # 얕은 물가는 바닥이 비쳐 갈색이 돕니다
    image = tint * (1 - 0.42 * shore) + np.array([112, 86, 58], np.float32) * 0.42 * shore
    return np.where(((deep < 2.0) & (spots(30, 63) > -0.3))[..., None], image * 0.55 + np.array([236, 240, 226], np.float32) * 0.45, image)


def finish(land, image, at, spots, shade, grown):
    """숲이 깊을수록 어둡고, 북쪽 끝으로 갈수록 서늘해집니다."""
    deep = smooth(-at(land.trail), 60, 420)[..., None] * (1 - 0.7 * at(land.green)[..., None])
    image = image * (1 - deep * np.array([0.34, 0.40, 0.30], np.float32))
    # 나무 사이로 드는 빛의 얼룩. 도트 그림답게 세 층으로 끊습니다
    glint = spots(150, 66) + 0.45 * spots(46, 67) + 0.20 * spots(13, 68) + 0.08 * spots(4, 69)
    step = (0.5 * (glint > 0.55) + 0.5 * (glint > 0.95) - 0.55 * (glint < -0.75))[..., None] * (grown | (at(land.road) > 6))[..., None]
    image = image * (1 + step * np.array([0.26, 0.22, 0.10], np.float32))
    Y = at(land.V) - np.maximum(at(land.L), 0)
    cold = (1 - smooth(near(COLD, at(land.X), Y), 0.55, 1.15))[..., None]
    grey = (image @ np.array([0.30, 0.55, 0.15], np.float32))[..., None]
    image = image * (1 - 0.34 * cold) + (grey * np.array([0.98, 1.0, 1.10], np.float32)) * 0.34 * cold
    # 서리: 잎의 도드라진 결마다 하얗게 앉습니다. 결은 바닥의 무늬에서 둘레보다 밝은 점입니다
    bright = image.mean(-1)
    vein = smooth(bright - cv2.GaussianBlur(bright, (0, 0), 5), 4, 26) * smooth(0.55 * spots(60, 75) + 0.35 * spots(18, 74) + 2.6 * cold[..., 0], 0.9, 2.3) * grown
    vein = (np.round(vein * 3) / 3)[..., None]
    return image * (1 - 0.62 * vein) + np.array([222, 236, 248], np.float32) * 0.62 * vein


# 흩뿌리는 것: (이름들, 한 칸의 px, 나올 확률, 흙길에서 떨어질 거리, 걸을 자리를 가려도 되는 정도, 자라는 곳).
# 자라는 곳은 초록 숲 "green", 붉은 숲 "woods", 못가 "shore", 거미의 숲 "web", 북쪽 끝 "cold", 싸움터의 가장자리 "rim"
BIG = ["maple_a", "maple_b", "amber_a", "maple_b", "maple_c", "amber_b"]
GROWTH = [
    (["pine_a", "pine_b", "oak_a", "pine_a"], 215, 0.95, 150, 0.03, "green"), (["pine_b", "pine_c", "oak_b"], 170, 0.75, 110, 0.05, "green"),
    (BIG, 210, 0.95, 170, 0.03, "woods shore"), (["birch_a", "birch_b", "birch_a"], 300, 0.62, 150, 0.08, "woods shore"), (["maple_c", "amber_b", "birch_b", "maple_b"], 170, 0.75, 120, 0.04, "woods shore"),
    (["bare_a", "maple_b", "maple_a"], 260, 0.85, 170, 0.03, "web"), (["maple_c", "bare_a", "birch_b"], 190, 0.65, 130, 0.05, "web"),
    (["bare_a", "birch_a", "birch_b"], 260, 0.80, 150, 0.06, "cold"), (["birch_b", "bare_a", "amber_b"], 210, 0.45, 120, 0.06, "cold"),
    (["birch_a", "birch_b", "birch_a", "maple_c"], 430, 0.62, 120, 0.95, "woods"), (["birch_b", "bare_a"], 520, 0.55, 120, 0.95, "cold"),      # 걸을 자리 안에 기둥처럼 선 나무
    (["maple_d", "amber_c"], 210, 0.48, 70, 0.20, "woods shore web"),
    (["rock_a", "rock_b", "rock_d", "rock_d"], 330, 0.45, 70, 0.3, "green woods shore cold"), (["bush_red_a", "bush_red_b"], 175, 0.42, 60, 0.5, "woods shore strand web"), (["fern_gold_a", "fern_gold_b", "fern_gold_a"], 140, 0.42, 26, 1, "woods shore strand web cold"),
    (["fern_a", "fern_b", "bush_a"], 120, 0.55, 26, 1, "green"), (["leafpile_a", "leafpile_b", "leafpile_c", "leafpile_c"], 210, 0.45, 14, 1, "woods shore strand web rim cold"),
    (["log_hollow", "stump_ring", "log_moss"], 620, 0.40, 90, 0.4, "woods"), (["reed_red_a", "reed_red_b"], 100, 0.34, 40, 1, "shore strand"),
]
HEDGE = [(["bush_red_a", "bush_red_b", "fern_gold_a", "rock_d", "leafpile_a"], 150, 0.62, 0.5)]
SEAL = True


def bloom(walk):
    """들꽃은 피지 않습니다."""
    return np.zeros(walk.shape, np.float32)


def place(x, y, sun):
    if any(near(spot, x, y) < 1 for spot in CLEAR):
        return "clear"
    if any(near(spot, x, y) < 1.22 for spot in CLEAR):
        return "rim"
    if near(SEAT_VIEW, x, y) < 1:
        return "clear"
    if near(STRAND, x, y) < 1:
        return "strand"
    if y > GREEN + 60 * np.sin(x / 210.0):
        return "green"
    for spot, name in ((COLD, "cold"), (SPIDERS, "web"), (SHORE, "shore")):
        if near(spot, x, y) < 1:
            return name
    return "woods"


LEAVES = [f"leaf_{k:02d}" for k in range(1, 11)]


def sow(image, garden):
    """바닥에 낱장의 낙엽을 흩뿌리고, 거울 못에 둘레의 나무를 거꾸로 비춥니다. 땅의 그림에 굽는 것이라 게임을 느리게 하지 않습니다."""
    rng, step = np.random.default_rng(31), 24
    gy, gx = np.mgrid[0:H:step, 0:W:step]
    y, x = np.clip((gy + rng.uniform(0, step, gy.shape)).astype(int), 0, H - 1), np.clip((gx + rng.uniform(0, step, gx.shape)).astype(int), 0, W - 1)
    roll, pick, flip = rng.random(gy.shape), rng.integers(0, 10, gy.shape), rng.random(gy.shape) < 0.5
    n = journey_ground.noise
    thick = n(x.astype(np.float32), y.astype(np.float32) * 1.5, 150, 62) + 0.4 * n(x.astype(np.float32), y.astype(np.float32) * 1.5, 40, 63)
    much = 0.10 + 0.26 * smooth(thick, 0.0, 1.3) + 0.10 * (garden.road[y, x] > 0)
    much *= 1 - 0.80 * smooth(y.astype(np.float32), GREEN - 60, GREEN + 260) - 0.45 * (1 - smooth(near(COLD, x, y), 0.6, 1.1))
    much *= 1 - 0.72 * field(x, y)
    good = (roll < much) & garden.solid[y, x] & (garden.water[y, x] > 10)
    for i, j in np.argwhere(good):
        one = journey_ground.piece(LEAVES[pick[i, j]])[0]
        journey_ground.stamp(image, one[:, ::-1] if flip[i, j] else one, x[i, j] - one.shape[1] // 2, y[i, j] - one.shape[0] // 2, 0.80 + 0.35 * float(roll[i, j] / 0.46))
    print("낱장의 낙엽", int(good.sum()))
    reflect(image, garden)


SINK = 40                                              # 물낯이 둘레의 땅보다 낮아, 비친 그림이 이만큼 아래에서 시작합니다


def reflect(image, garden):
    """못의 북쪽에 선 나무들을 물낯에 거꾸로 비춥니다."""
    wet = garden.water < -3
    garden.afloat = np.zeros((H, W), bool)
    if not wet.any():
        return
    ys, xs = np.where(wet)
    t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    layer = np.zeros((b - t, r - l, 4), np.uint8)
    for name, x, y, flip in garden.rows:
        a, foot, _ = journey_ground.flipped(name, flip)
        top = y + SINK - (a.shape[0] - 1 - foot[1])
        if top + a.shape[0] < t or top > b or x + a.shape[1] < l or x - a.shape[1] > r or garden.water[min(max(y, 0), H - 1), min(max(x, 0), W - 1)] < 0:
            continue
        turned, x0, y0 = a[::-1], x - foot[0] - l, top - t
        u, v = max(-y0, 0), max(-x0, 0)
        cut = turned[u:max(layer.shape[0] - y0, u), v:max(layer.shape[1] - x0, v)]
        part = layer[y0 + u:y0 + u + cut.shape[0], x0 + v:x0 + v + cut.shape[1]]
        part[cut[..., 3] > 127] = cut[cut[..., 3] > 127]
    part = image[t:b, l:r].astype(np.float32)
    rows = np.arange(b - t)
    slide = np.round(1.6 * np.sin(rows // 2 * 0.62) + 1.1 * np.sin(rows // 2 * 0.23 + 1.0)).astype(int)
    waved = np.stack([np.roll(layer[k], slide[k], 0) for k in rows])
    glass = waved[..., :3].astype(np.float32) * np.array([0.74, 0.66, 0.72], np.float32) + np.array([26, 16, 20], np.float32)
    mix = (0.86 - 0.24 * (rows / max(b - t, 1)))[:, None, None]
    out = np.where((waved[..., 3:] > 0) & wet[t:b, l:r][..., None] & (garden.water[t:b, l:r] < -5)[..., None], part * (1 - mix) + glass * mix, part)
    image[t:b, l:r] = np.clip(out, 0, 255).astype(np.uint8)
    # 물에 내려앉은 잎. 바람이 북서쪽에서 불어 남쪽과 동쪽 물가에 몰려 있고, 비친 숲이 가려지지 않게 못의 가운데에는 거의 없습니다. 이 잎들은 물낯과 함께 일렁이지 않습니다(export 가 만드는 그림에서 뺌)
    rng = np.random.default_rng(37)
    cx, cy = (l + r) / 2, (t + b) / 2
    count = 0
    for _ in range(5200):
        x, y = int(rng.uniform(l, r)), int(rng.uniform(t, b))
        deep = -garden.water[y, x]
        lee = 0.5 + 0.35 * (x - cx) / (r - cx) + 0.65 * (y - cy) / (b - cy)
        drift = float(journey_ground.noise(np.array([[x]], np.float32), np.array([[y * 2.2]], np.float32), 120, 38)[0, 0])
        if deep < 6 or rng.random() > np.clip(lee, 0, 1) * 2.4 * np.exp(-deep / 15) * (0.25 + 1.5 * smooth(drift, -0.2, 1.2)) + 0.0012:
            continue
        one = journey_ground.piece(LEAVES[rng.integers(10)])[0]
        one = one[:, ::-1] if rng.random() < 0.5 else one
        px, py = x - one.shape[1] // 2, y - one.shape[0] // 2
        journey_ground.stamp(image, one * np.array([0, 0, 0, 1], np.uint8), px + 1, py + 3, 0.2)      # 물에 비친 그늘
        journey_ground.stamp(image, one, px, py, 0.86 + 0.24 * rng.random())
        garden.afloat[py:py + one.shape[0], px:px + one.shape[1]] |= one[..., 3] > 127
        count += 1
    print("물에 뜬 잎", count)


def export(land, garden, image, out):
    """땅과 함께 쓰는 그림 둘: 물낯이 일렁일 자리(world/mirror.gd)와 안개가 고이는 자리(world/mist.gd)."""
    from PIL import Image
    x, y, w, h = POOL
    water = np.clip(-garden.water[y:y + h, x:x + w] / 22.0, 0, 1) * ~garden.afloat[y:y + h, x:x + w]
    Image.fromarray((cv2.resize(water.astype(np.float32), (w // 2, h // 2), interpolation=cv2.INTER_AREA) * 255).astype(np.uint8)).save(out / f"{NAME}_mirror.png", optimize=True)
    haze(land).save(out / f"{NAME}_lie.png", optimize=True)


# 안개가 고이는 자리 (x, y, 가로, 세로, 회색 0~1). 뒤에 적은 것이 앞의 것을 덮고, 0.5 가 맵에 적은 짙기 그대로입니다
HAZE_SPOTS = [
    (5300, 5400, 1500, 520, 0.16), (3900, 4540, 1500, 620, 0.55), (1340, 5110, 900, 330, 0.42), (6330, 4800, 620, 380, 0.40), (2050, 4220, 800, 260, 0.62),      # 어귀는 맑고, 턱에 서면 골짜기의 안개가 내려다보입니다
    (1600, 3380, 1300, 700, 0.80), (4500, 3060, 1500, 620, 0.02), (6400, 3260, 700, 420, 0.46),                                                                   # 골짜기에 짙게 고이고, 거울 못에서는 걷힙니다
    (4950, 1500, 1300, 760, 0.66), (3500, 1720, 700, 300, 0.56), (2500, 1520, 900, 420, 0.42), (1230, 500, 520, 900, 0.22),                                        # 거미의 숲에서 다시 짙어지고, 북쪽 끝은 차고 맑습니다
]


VOID = 0.52                                            # 벼랑 너머. 안개의 바다가 비쳐 보일 만큼만 덮습니다. 더 짙게 하면 떠 있는 우듬지가 사라집니다


def haze(land):
    """안개가 고이는 자리를 8분의 1로 그린 회색 그림. 절벽 너머의 골은 늘 하얗게 차 있습니다."""
    from PIL import Image
    y, x = np.mgrid[0:H:8, 0:W:8].astype(np.float32)
    much = np.full(x.shape, 0.5, np.float32)
    for spot in HAZE_SPOTS:
        k = 1 - smooth(near(spot, x, y) + 0.10 * journey_ground.noise(x, y * 1.4, 300, 91), 0.55, 1.15)
        much = much * (1 - k) + spot[4] * k
    void = cv2.resize(land.view.open.astype(np.float32), (W // 8, H // 8), interpolation=cv2.INTER_AREA)
    void = cv2.GaussianBlur(void, (0, 0), 5)
    much = much * (1 - void) + VOID * void
    return Image.fromarray((np.clip(cv2.GaussianBlur(much, (0, 0), 4), 0, 1) * 255).astype(np.uint8))


# --- 맵 json 에 적는 것 ---------------------------------------------------------
# 시험이 걷는 길(화면)과 곁길. 곁길은 버섯 고리, 저녁거리 버섯, 바위턱의 위, 못의 북쪽 물가, 사슴뿔을 지납니다
ROUTE = [[5300, 5370], [5180, 5060], [4800, 4840], [4300, 4540], [3900, 4540], [3480, 4540], [2990, 4510], [2690, 4406], [2420, 4280], [2230, 4260], [1840, 4180], [1820, 4060], [1790, 3906], [1720, 3740], [1640, 3380], [2060, 3420], [2370, 3580], [2560, 3310], [2700, 3010], [2860, 2900], [3260, 3010],
         [3680, 3330], [4450, 3450], [5270, 3350], [5760, 3010], [5860, 2640], [5880, 2540], [5870, 2250], [5800, 1950], [5780, 1810], [5320, 1500], [4950, 1500], [4580, 1500], [3800, 1710], [3200, 1750], [2700, 1690], [2060, 1640], [1470, 1530], [1240, 1060], [1210, 460], [1200, 200]]
_at = ROUTE.index
SIDE = ROUTE[:2] + [[5830, 4960], [6340, 4880], [6340, 4830], [6340, 4880], [5830, 4960], [5180, 5060]] + ROUTE[2:_at([3480, 4540]) + 1] + [[2760, 4930], [2080, 5080], [1340, 5130], [2080, 5080], [2760, 4930], [3480, 4540]] + ROUTE[_at([2990, 4510]):_at([2860, 2900]) + 1] \
    + [[2420, 2840], [2175, 2975], [2420, 2840], [2860, 2900], [3260, 3010], [3740, 2720], [4450, 2640], [5200, 2700], [5860, 2640], [5760, 3010], [6150, 3330], [6480, 3300], [6150, 3330], [5760, 3010]] + ROUTE[_at([5860, 2640]):]
# 이어 할 때 서는 자리. 싸움터의 앞과 뒤, 못가의 쉼터, 야영지입니다
CAMPS = [[5300, 5370], [4800, 4840], [2990, 4510], [1840, 4180], [2700, 3010], [4450, 3450], [5860, 2640], [5780, 1810], [3800, 1710], [2060, 1640]]
# 아침에 들어서서, 숲이 깊어지면 뿌연 한낮이 되고, 거울 못에서 금빛이 들고, 거미의 숲에서는 해가 들지 않아 서늘하고, 거기서 나오면 해 질 녘입니다
HOURS = [["morning", 0, []], ["noon", 30, [[900, 3000, 3900, 2010]]], ["gold", 34, [[2600, 2250, 4400, 1500]]], ["shade", 24, [[4100, 0, 2900, 2250]]], ["ember", 30, [[0, 0, 4100, 2000]]]]
# 야영지의 북쪽과 동쪽: 안개의 바다에 붉은 우듬지가 섬처럼 떠 있습니다(forest_views.py)
VISTA = {"views": [{"in": [[0, 0, W, H]], "picture": "fog_sea", "at": [2640, 1180], "look": [1330, 760], "far": [0.24, 0.14], "mist": 0.8, "dry": True}]}
# 거미가 쓰러진 뒤 햇살이 드는 차례대로, 닿는 바닥의 자리와 너비. 첫 줄기는 고블린들이 자루를 내미는 자리입니다. 햇살은 오른쪽 위에서 비스듬히 오므로, 이야기하는 넷의 몸은 비켜 갑니다
SUN = [[4716, 1506, 150], [5250, 1290, 120], [4540, 1330, 110], [5480, 1530, 130], [4310, 1570, 90], [5050, 1760, 120]]
BREEZE = [{"kind": "leaf", "in": [0, 0, W, H]}, {"kind": "shine", "in": [3500, 2300, 2000, 1500]}, {"kind": "snag", "in": [4000, 820, 1960, 1200], "sun": SUN}, {"kind": "sky", "in": [1600, 0, 2340, 1240]}]
# 카메라가 비켜 보는 자리(fight.gd 의 _look_around): 골짜기를 내려다보는 턱, 못의 남쪽 물가와 북쪽 물가, 야영지
GAZE = [[1620, 4060, 1000, 330, -40, -250, 0.86], [3640, 3230, 1750, 420, 0, -290, 0.86], [3560, 2520, 1900, 330, 0, 130, 0.92], [2150, 1250, 1100, 520, 0, -130, 0.94]]
EXITS = [{"at": [1200, 140], "near": 200, "to": "frost_field", "after": "morning"}]      # near 는 길의 너비를 다 덮습니다. 좁으면 가장자리로 걷는 사람이 문을 지나쳐 맵 끝에 섭니다
POOL = [3680, 2760, 1680, 560]                         # 거울 못을 담는 네모(짝수로)
DATA = {"vista": VISTA, "hours": HOURS, "breeze": BREEZE, "music": ["midvinter", -12.0, 8.0], "start": [5300, 5420], "face": [0, -1], "great": True, "party": ["reed", "elf", "priest"], "route": ROUTE, "side": SIDE, "gaze": GAZE, "fights": [], "items": [], "camps": CAMPS, "exits": EXITS,
        "mirror": {"in": POOL, "mask": f"{NAME}_mirror.png", "rafts": 3}, "mist": {"thick": 0.42, "lie": f"{NAME}_lie.png"}, "later": LATER}
DATA |= red_fights.DATA | forest_story.DATA


if __name__ == "__main__":
    journey_ground.run(sys.modules[__name__])
