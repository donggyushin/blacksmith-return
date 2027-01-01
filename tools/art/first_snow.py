"""북쪽 길 넷째 날의 땅 「첫눈 언덕」(first_snow)의 표입니다(기획서 4.7.5). 땅을 그리는 방법은 journey_ground.py, 눈을 덮는 방법은 snow_cover.py, 물건은 snow_props.py 에 있습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/first_snow.py <재료 폴더들> game/assets/map [--plan <그림>]

남쪽 끝에서 북쪽을 보고 시작합니다. 여름의 첫눈이라 눈 밑에는 초록 풀과 들꽃이 그대로 있습니다. 온 땅이 북동쪽으로 완만하게 올라가고(rise), 북쪽의 높은 땅(brow) 끝은 수도가 보이는 벼랑입니다.
    서리 풀이 차츰 하얘지는 어귀(start) → 아무도 밟지 않은 하얀 비탈(slope) → 첫째 판의 눈밭(one) → 눈 쌓인 숲길(wood) → 양 우리, 둘째 판(two) → 비탈 → 큰 나무의 빈터, 마지막 판(three)
    갈림길: 오른쪽(동쪽)은 수도로 내려가는 길(east), 왼쪽은 벼랑을 따라 오르는 북쪽 길(edge) → 바위 밑의 야영지(camp) → 북쪽 끝(exit)
곁길 셋: 눈밭의 동쪽에 눈을 뚫고 핀 들꽃 무더기(flowers), 숲의 동쪽 구석에 누가 만들어 둔 작은 눈사람(doll), 양 우리의 서쪽에 살얼음 낀 샘과 토끼 발자국(spring)
좌표는 (x, 화면 y) 이고, 땅의 모양(TERRACES, SKY, RAMPS, LAKES)만 (x, v) 입니다: 화면의 y = v - 높이. 높이는 자리마다 달라서 lift 와 brow 가 셈해 줍니다.
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
import first_snow_story
import frost_field
import journey_ground
import snow_cover
import snow_props
from journey_ground import smooth

NAME = "first_snow"
W, H, VH = 7000, 5600, 6340
REACH = ["start"]
PROPS, PROPS_BY = snow_props.PROPS, snow_props

# --- 높이 --------------------------------------------------------------------
MID, TOP, PEAK = 160, 340, 660                         # 비탈을 다 오른 땅(첫째 판, 숲, 양 우리), 벼랑 위의 높은 땅(큰 나무), 북서쪽 구석의 산


def rise(x, v):
    """남서쪽 어귀(0)에서 북동쪽으로 완만하게 오르는 온 땅의 높이."""
    return MID * smooth((x - 1200) * 0.55 + (5750 - v) * 0.83, 150, 1900)


def brow(x):
    """벼랑 위의 높은 땅의 높이. 야영지가 있는 서쪽으로는 조금 오르고, 수도로 가는 동쪽으로는 내려갑니다."""
    return TOP + 70 * (1 - smooth(x, 2600, 3700)) - 150 * smooth(x, 5900, 7000)


def lift(x, y):
    """화면의 자리 (x, y) 가 비탈의 어느 높이인지."""
    high = 0.0
    for _ in range(24):
        high = float(rise(x, y + high))
    return round(high)


def high(points):
    """벼랑 위의 땅에서, (x, 화면 y, ...) 의 둘째 값 뒤에 높이를 끼워 넣습니다."""
    return [(x, y, round(float(brow(x))), *rest) for x, y, *rest in points]


def flat(points):
    """(x, 화면 y, 높이) 를 땅의 자리 (x, v) 로."""
    return [(x, y + up) for x, y, up in points]


# --- 배치 --------------------------------------------------------------------
# 자리: (x, 화면 y, 가로 반지름, 세로 반지름). 하나라도 고치면 흩뿌리는 나무와 바위가 온 맵에서 모두 새로 놓입니다(걸을 자리의 테두리를 따라 운을 뽑기 때문). 물건 하나 때문이라면 여기 말고 LANDMARKS 를 고칩니다
LOWER = {
    "start": (1000, 5430, 440, 170), "mouth": (1380, 5250, 460, 220), "slope_a": (1950, 5040, 640, 330), "slope_b": (2560, 4800, 780, 420), "slope_c": (3160, 4580, 620, 350),
    "one_w": (4250, 4400, 800, 740), "one_e": (5010, 4400, 800, 740), "flowers_in": (5950, 4560, 340, 150), "flowers": (6350, 4480, 360, 220),
    "one_n": (5000, 3700, 280, 200), "wood_a": (5180, 3380, 300, 170), "wood_b": (4760, 3060, 330, 150), "wood_c": (4200, 2960, 330, 150), "doll": (5950, 3200, 300, 150),
    "two_w": (2110, 3090, 780, 740), "two_e": (2900, 3090, 780, 740), "two_n": (2840, 2480, 330, 160), "spring": (840, 3290, 400, 190),
}
UPPER = {
    "gate": (3960, 1960, 330, 210), "three_w": (4300, 1610, 760, 740), "three_e": (5240, 1610, 780, 740), "brink": (5480, 1130, 620, 140), "east": (6250, 1640, 330, 150), "east_far": (6750, 1700, 330, 120),
    "edge_a": (3480, 1290, 330, 170), "edge_b": (2980, 1060, 360, 170), "camp": (2280, 1080, 640, 280), "camp_n": (2260, 880, 520, 130), "west": (1400, 980, 420, 170), "notch": (780, 860, 330, 190), "exit": (660, 380, 200, 330),
}
SPOTS = {name: (x, y, lift(x, y), rx, ry) for name, (x, y, rx, ry) in LOWER.items()} | {name: (x, y, round(float(brow(x))), rx, ry) for name, (x, y, rx, ry) in UPPER.items()}
# 북쪽 벼랑의 끝. 이 너머로 눈 덮인 비탈과 초록 평야와 수도가 보입니다
RIM = [(470, -900), (640, -420), (760, -120), (835, 80), (890, 230), (950, 380), (1030, 520), (1130, 630), (1400, 690), (1720, 700), (1860, 790), (2060, 800), (2200, 715), (2600, 745), (3000, 770), (3300, 850), (3600, 950), (3900, 1000), (4300, 1030), (4700, 995), (5100, 1035), (5500, 1005), (5850, 1080), (6200, 1215), (6600, 1345), (7400, 1500)]
# 높은 땅의 남쪽 끝(동쪽에서 서쪽으로). 이 밑으로 눈을 인 바위벽이 섭니다
LEDGE = [(7400, 2210), (6900, 2220), (6500, 2280), (6100, 2330), (5700, 2310), (5300, 2350), (4900, 2315), (4500, 2350), (4180, 2310), (3960, 2270), (3600, 2010), (3420, 1880), (3180, 1750), (2860, 1650), (2460, 1570), (2050, 1530), (1650, 1490), (1200, 1440), (700, 1410), (200, 1430), (-300, 1400)]
TERRACES = [
    (lambda land: rise(land.X, land.V).astype(np.float32), [(-400, 2050), (7500, 2050), (7500, 6800), (-400, 6800)]),
    (lambda land: brow(land.X).astype(np.float32), flat(high(RIM)) + flat(high(LEDGE)) + [(-300, -900)]),
    (PEAK, [(x, y + PEAK) for x, y in [(560, -1600), (545, -760), (500, -420), (430, -190), (330, 0), (210, 150), (90, 250), (-60, 320), (-300, 360), (-300, -1600)]]),
]
SKY = [(-900, -900), (7900, -900), (7900, 2100), (-900, 2100)]
CLIMB = [(3240, 2490, MID), (3500, 2310, 245), (3800, 2080, TOP)]      # 숲에서 빈터로 오르는 비탈
RAMPS = [("grass", 820, [(x, y + up, up) for x, y, up in [(3420, 2570, MID), (3690, 2400, 245), (3960, 2190, TOP - 6)]]), ("dirt", 340, [(x, y + up, up) for x, y, up in CLIMB])]
# 이어지는 길: (자리, 자리, 휨, 드러난 흙길의 너비 절반). 어귀에만 흙길이 조금 보이고, 그 뒤로는 눈에 다 묻혀 길이 보이지 않습니다
BARE = -40
TRAILS = [
    ((1000, 5800, 0), "start", 0, 54), ("start", "mouth", 0, 44), ("mouth", "slope_a", 0, BARE), ("slope_a", "slope_b", 0, BARE), ("slope_b", "slope_c", 0, BARE), ("slope_c", "one_w", 0, BARE), ("one_w", "one_e", 0, BARE),
    ("one_e", "flowers_in", 20, BARE), ("flowers_in", "flowers", 0, BARE), ("one_e", "one_n", 0, BARE), ("one_n", "wood_a", 30, BARE), ("wood_a", "wood_b", -20, BARE), ("wood_b", "wood_c", 20, BARE), ("wood_c", (3600, 3060, MID), 0, BARE), ((3600, 3060, MID), "two_e", 0, BARE),
    ("wood_a", "doll", 50, BARE), ("two_w", "spring", 20, BARE), ("two_e", "two_n", 0, BARE), ("two_n", CLIMB[0], 0, BARE),
    ((2030, 1112, round(float(brow(2030)))), (2370, 1104, round(float(brow(2370)))), 0, 46),
    (CLIMB[-1], "gate", 0, BARE), ("gate", "three_w", 0, BARE), ("three_w", "three_e", 0, BARE), ("three_e", "east", 0, BARE), ("east", "east_far", 0, BARE), ("east_far", (7100, 1740, 190), 0, BARE),
    ("three_w", "edge_a", 0, BARE), ("edge_a", "edge_b", 0, BARE), ("edge_b", "camp", 0, BARE), ("camp", "west", -60, BARE), ("west", "notch", 0, BARE), ("notch", "exit", 0, BARE), ("exit", (660, -40, 410), 0, BARE),
]
CREEKS, FORDS, FALLS = [], [], []
LAKES = [(820, 3060 + lift(820, 3060), 250, 92)]       # 살얼음 낀 샘
DIP = (16, 40)
pool, still = frost_field.pool, frost_field.still      # 물가에서부터 살얼음이 자라 나와, 한가운데에만 검푸른 물이 남아 있습니다
# 완만한 둔덕: (x, v, 가로 반지름, 세로 반지름, 높이). 걷는 데는 상관없고, 눈밭이 너울져 보입니다. 판 안에서는 낮게 둡니다
MOUNDS = [(x, y + lift(x, y), rx, ry, tall) for x, y, rx, ry, tall in [
    (2100, 4980, 620, 190, 18), (2900, 4600, 680, 210, 20), (1500, 4450, 720, 300, 44), (600, 4700, 620, 420, 52), (3500, 5380, 900, 230, 46), (5000, 5450, 980, 200, 50), (6300, 5150, 760, 320, 58),
    (4150, 4640, 620, 180, 14), (5150, 4180, 600, 170, 14), (4650, 4300, 520, 150, 10), (6050, 3950, 560, 260, 44), (3350, 3960, 460, 250, 40), (2300, 3000, 620, 180, 14), (1500, 3900, 800, 260, 44), (500, 3800, 600, 340, 52)]]

# --- 눈싸움 판 ----------------------------------------------------------------
# field 는 나가지 못하는 판 [x, y, 너비, 높이], ours 는 모루와 토비, theirs 는 리드와 에일라가 서는 자리, banks 는 눈더미 [x, y, 그림], trees 는 눈을 인 나무, giant 는 큰 나무의 발.
# 눈더미는 맞으면 부서졌다가 다음 판에 되살아나므로 맵의 물건으로 놓지 않습니다. 양편의 사이(판의 가운데 세로줄)는 가로 300px 쯤 비웁니다. 나무는 맵의 물건이기도 합니다
SNOWFIGHT = [
    {"id": "one", "field": [3760, 3880, 1740, 1040], "ours": [[4080, 4360], [3980, 4560]], "theirs": [[5180, 4320], [5280, 4520]],
     "banks": [[4330, 4180, "snow_bank_b"], [4210, 4450, "snow_bank_a"], [4350, 4720, "snow_bank_b"], [4950, 4200, "snow_bank_a"], [5080, 4480, "snow_bank_b"], [4930, 4730, "snow_bank_a"]]},
    {"id": "two", "field": [1620, 2580, 1780, 1050], "ours": [[3100, 3060], [3200, 3260]], "theirs": [[1980, 3000], [1880, 3220]],
     "banks": [[2780, 2860, "snow_bank_b"], [2900, 3340, "snow_bank_a"], [2200, 2820, "snow_bank_a"], [2260, 3380, "snow_bank_b"]],
     "trees": [[1790, 2800, "snow_pine_a"], [2060, 2900, "snow_pine_b"], [3010, 2890, "snow_pine_a"], [3330, 2900, "snow_pine_b"], [1730, 3430, "snow_pine_b"], [3270, 3520, "snow_pine_c"], [2430, 3200, "snow_pine_c"]]},      # 발이 이보다 위쪽이면 판의 카메라에서 가지가 화면 밖으로 나가, 눈이 쏟아지는 것이 보이지 않습니다
    {"id": "three", "field": [3720, 1100, 1900, 1060], "ours": [[4080, 1720], [3960, 1900]], "theirs": [[5260, 1720], [5380, 1900]],
     "banks": [[4260, 1620, "snow_bank_a"], [4200, 1960, "snow_bank_b"], [5040, 1560, "snow_drift"], [5080, 1930, "snow_bank_a"]], "giant": [4650, 1330]},
]
PITCHES = [one["field"] for one in SNOWFIGHT]
GIANT = SNOWFIGHT[2]["giant"]

# 들꽃의 자리: 바람이 바위를 돌아가느라 눈을 놓고 가지 못해, 여름의 들꽃이 그대로 피어 있습니다. (x, 화면 y, 가로 반지름, 세로 반지름)과 꽃
PATCH = (6440, 4490, 215, 84)
SUMMER = [("flower_white_a", 6234, 4472, False), ("flower_yellow_a", 6268, 4498, False), ("flower_white_a", 6302, 4468, True), ("flower_yellow_a", 6300, 4548, True),
          ("flower_lavender_a", 6392, 4458, False), ("flower_lavender_b", 6436, 4480, False), ("flower_lavender_a", 6362, 4502, True), ("flower_blue_b", 6478, 4450, True),
          ("flower_pink_a", 6548, 4464, False), ("flower_pink_b", 6590, 4488, False), ("flower_white_a", 6606, 4532, False), ("flower_pink_b", 6522, 4512, True),
          ("flower_blue_a", 6402, 4572, False), ("flower_blue_b", 6446, 4556, False), ("flower_yellow_a", 6484, 4588, False)]

LANDMARKS = [
    ("giant_snow", *GIANT, False), ("snow_shelter", 1900, 1150, False),
    # 첫째 판의 눈밭: 북쪽에 반쯤 묻힌 울타리와 바위, 북동쪽 구석에 건초 수레
    ("snow_fence_a", 3930, 3900, False), ("snow_fence_a", 4210, 3872, True), ("snow_fence_b", 4450, 3866, False), ("snow_rock_a", 4300, 3770, False), ("snow_rock_b", 4450, 3790, True), ("snow_bush_a", 4080, 3790, False),
    ("snow_hay", 5330, 4000, False), ("snow_fence_c", 5640, 4210, False), ("snow_bush_a", 5600, 3900, True), ("snow_pine_a", 3640, 3960, False), ("snow_pine_b", 3470, 4130, False), ("snow_pine_a", 5780, 4010, True), ("snow_pine_b", 5900, 4240, False),
    ("snow_bush_b", 3690, 4050, False), ("snow_pine_c", 3800, 5110, False), ("snow_bush_b", 4040, 5090, True), ("snow_bush_a", 4560, 5130, False), ("snow_rock_b", 4820, 5120, False), ("snow_pine_c", 5180, 5150, True), ("snow_bush_b", 5400, 5090, False), ("snow_pine_b", 5770, 5150, False),
    ("snow_bloom_a", 3900, 3990, False), ("snow_bloom_a", 4560, 3930, False), ("snow_bloom_b", 5530, 4330, False), ("snow_bloom_a", 3850, 4880, False), ("snow_bloom_d", 5130, 4950, False),
    # 어귀에서 첫 눈밭까지의 볼록한 자리 일곱. 이야기가 모두 파 볼 수 있게 하므로(first_snow_story.py), 자리를 옮기면 그쪽도 함께 고칩니다. 파 볼 수 없는 둔덕이 있으면 헷갈리니 다른 데에는 두지 않습니다
    ("snow_mound_a", 2190, 4900, False), ("snow_mound_b", 2195, 5108, False), ("snow_mound_b", 2730, 4980, False), ("snow_mound_b", 3097, 4363, False), ("snow_mound_a", 3130, 4500, True),
    ("snow_mound_b", 3449, 4660, False), ("snow_mound_b", 3870, 4981, False),
    # 눈밭의 동쪽: 들꽃을 눈에서 지켜 준 바위. 숲의 구석: 누가 먼저 만들어 둔 작은 눈사람. 눈밭에서는 하얀 것이 눈에 띄지 않아, 큰 나무의 밑동에 기대어 둡니다
    ("snow_rock_a", 6330, 4412, False), *SUMMER, ("snow_pine_a", 5980, 2936, False), ("snow_doll", 5986, 2970, False),
    # 숲길: 지나가던 리드의 머리에 눈을 쏟는 나무(first_snow_story.py 의 TREE)
    ("snow_pine_a", *first_snow_story.TREE, True),
    # 허물어진 양 우리
    ("snow_fold_a", 2400, 2950, False), ("snow_fold_b", 2740, 2985, True), ("snow_fold_c", 2230, 3300, False), ("snow_fold_b", 2560, 3420, False),
] + [(name, x, y, k % 2 == 1) for k, (x, y, name) in enumerate(SNOWFIGHT[1]["trees"])]

# --- 눈밭의 얼굴 ---------------------------------------------------------------
HANG, HAZE, BLANK = frost_field.HANG, (206, 214, 238), (214, 214, 238)
GREEN = ((139, 140, 142), (112, 146, 112))             # 서리 풀의 평균 빛깔과, 눈 밑에서 비치는 여름 풀의 평균 빛깔


def turf(land, at, spots, sy, x):
    """눈이 얇은 데서 비치는 풀. 어귀의 남서쪽 끝은 셋째 날의 은빛 풀이고, 눈에 가까울수록 녹은 자리마다 여름의 초록이 드러납니다."""
    silver = frost_field.turf(land, at, spots, sy, x) * 0.92
    green = frost_field.calm(journey_ground.scatter(frost_field.small("t_frost"), sy, x, 45, 260), GREEN, 0.74, 0.10)
    much = smooth((x - 1000) * 0.5 + (5760 - sy) * 0.9 + 70 * spots(110, 151) + 26 * spots(24, 152), 20, 330)
    return silver + (green - silver) * (np.round(much * 5) / 5)[..., None]


def depth(x, y):
    """눈이 쌓인 깊이. 어귀의 남서쪽 끝에서 0, 비탈에 들어서면 1 을 넉넉히 넘습니다."""
    return 1.6 * smooth((x - 1000) * 0.5 + (5760 - y) * 0.9, 120, 1180)


def snowy(x, y):
    """자리마다 눈이 쌓인 정도. 깊이가 얕은 어귀에서는 녹은 자리와 쌓인 자리가 얼룩덜룩 섞입니다."""
    deep = depth(x, y)
    x, y = x.astype(np.float32), y.astype(np.float32)
    return deep + 0.34 * journey_ground.noise(x, y * 1.5, 240, 153) * smooth(deep, 0.02, 0.35) * (1 - smooth(deep, 0.95, 1.5))


def ROUGH(land):
    """눈 덮인 벼랑 끝은 둥글고 부드럽습니다."""
    rim = np.interp(land.X[0], *zip(*sorted(RIM))) + brow(land.X[0])
    return 0.36 + 0.50 * smooth(land.V - rim[None, :], 120, 460)


# 눈이 닿지 않은 마른 자리: (x, 화면 y, 가로 반지름, 세로 반지름). 야영지의 바위 지붕 밑, 큰 나무의 뿌리 둘레, 들꽃의 자리
SHELTERED = [(2190, 1098, 330, 86), (GIANT[0] + 6, GIANT[1] - 8, 262, 66), PATCH]
SPECK = 60                                             # 이보다 작게(점의 수) 떨어져 나온 맨땅은 눈으로 덮습니다


def dirt(land, at, spots, sy, x):
    """눈이 얇은 데서 비치는 언 흙길은 셋째 날의 것입니다. 마른 자리에는 얼어붙은 웅덩이를 두지 않습니다. 눈 밖으로 드러난 데가 좁아, 웅덩이의 끄트머리만 잘려 남으면 유리 조각처럼 보입니다."""
    return frost_field.dirt(land, at, spots, sy, x, np.any([np.hypot((x - a) / (rx + 40), (sy - b) / (ry + 40)) < 1 for a, b, rx, ry in SHELTERED], axis=0))


def bare(X, V, a, b, rx, ry):
    """(a, b) 둘레의 마른 자리에서 그 가장자리까지의 거리(px). 안쪽이 양수입니다. 얼룩의 결은 비스듬히 돌려 둡니다. 가로세로로 나란하면 가장자리가 계단처럼 각집니다."""
    u, w = np.abs(X - a) / rx, np.abs(V - b) / ry
    r = np.maximum((u ** 2.5 + w ** 2.5) ** 0.4, 0.05)
    far = np.clip((1 - r) / np.maximum(np.hypot((u / r) ** 1.5 / rx, (w / r) ** 1.5 / ry), 1e-5), -160, 60)
    for k, (wide, much) in enumerate(((84, 12), (31, 5), (12, 4), (5, 2.5))):
        far = far + much * journey_ground.noise(0.8 * X + 0.9 * V + 6000, 1.2 * V - 0.6 * X + 6000, wide, 154 + k)
    return far


def sunny(land):
    """햇살의 얼룩은 지지 않습니다. 눈이 쌓인 정도(land.snow)와 너울(land.relief)을 여기서 정해 둡니다."""
    land.snow = snowy(land.X, land.V - np.maximum(land.L, 0)).astype(np.float32)
    land.soft = np.zeros(land.X.shape, bool)           # 눈이 끝나는 데의 두께를 얇고 옅게 그릴 자리(snow_cover.py)
    for a, b, rx, ry in SHELTERED:
        up = lift(a, b) if b > ledge(a) else float(brow(a))
        box = (slice(max(int((b + up - 2.4 * ry - 40) / land.q), 0), int((b + up + 2.4 * ry + 40) / land.q)), slice(max(int((a - 1.5 * rx - 60) / land.q), 0), int((a + 1.5 * rx + 60) / land.q)))
        far = bare(land.X[box], land.V[box], a, b + up, rx, ry)
        part, _ = ndimage.label(far > -5)              # 본디 자리에서 떨어져 나온 작은 맨땅은 눈밭에 뚫린 구멍처럼 보이므로 메웁니다
        main = part == np.bincount(part[part > 0]).argmax()
        far = np.where(ndimage.binary_dilation((part > 0) & ~main, iterations=max(12 // land.q, 1)) & ~main, -40, far)
        land.snow[box] = np.minimum(land.snow[box], np.interp(far, (-24, -9, 0, 14, 34), (9, 0.95, 0.50, 0.14, -1.0)))      # 가장자리로 갈수록 얇아지다가, 풀 위에 희끗희끗 앉기만 합니다
        land.soft[box] = True
        if land.q == 1:                                # 가장자리를 들쭉날쭉하게 하고 나면 한두 점만 드러난 맨땅이 남아, 눈밭에 떨어진 까만 점처럼 보입니다
            part, _ = ndimage.label(land.snow[box] + snow_cover.ragged(land.X[box], land.V[box]) <= 0.5)
            land.snow[box][(part > 0) & (np.bincount(part.ravel())[part] < SPECK)] = 1.2
    land.leaf = np.zeros(land.X.shape, np.float32)
    land.bank = land.along([(x, y + up) for x, y, up in CLIMB])[0] < 640      # 비탈의 옆은 바위가 드러나지 않는 눈 둔치입니다
    if land.q == 1:
        snow_cover.relief(land)
        journey_ground._sheets["t_cliff"] = snow_cover.snowed(journey_ground.sheet("t_cliff"))      # 바위벽의 턱마다 눈이 얹혀 있습니다
    return np.full(land.X.shape, 2.4, np.float32)


cover = snow_cover.cover


def ledge(x):
    """높은 땅의 남쪽 끝의 화면 y."""
    return float(np.interp(x, *zip(*sorted(LEDGE))))


def place(x, y, sun):
    """무엇이 자라는 자리인지: 판 안은 비우고(pitch), 어귀(mouth), 트인 비탈과 눈밭(slope), 눈 쌓인 숲(wood), 벼랑 위(top)."""
    if any(a - 70 < x < a + w + 70 and b - 40 < y < b + h + 60 for a, b, w, h in PITCHES):
        return "pitch"
    if y < ledge(x) + 20:
        return "top"
    if depth(x, y) < 1.1:
        return "mouth"
    return "wood" if y < (3760 if x > 3300 else 4060) else "slope"


# 흩뿌리는 것: (이름들, 한 칸의 px, 나올 확률, 길의 한가운데에서 떨어질 거리 - 40, 걸을 자리를 가려도 되는 정도, 자라는 곳)
GROWTH = [
    (["snow_pine_a", "snow_pine_b", "snow_pine_a", "snow_pine_b"], 205, 0.95, 110, 0.035, "wood"), (["snow_pine_b", "snow_pine_c", "snow_pine_c"], 165, 0.70, 80, 0.05, "wood"),
    (["snow_pine_a", "snow_pine_b"], 400, 0.48, 300, 0.02, "slope"), (["snow_pine_b", "snow_pine_c"], 300, 0.36, 240, 0.03, "slope"), (["snow_pine_b", "snow_pine_c", "snow_pine_c"], 340, 0.42, 260, 0.02, "top"),
    (["rime_b", "rime_c", "snow_pine_c", "rime_c"], 250, 0.62, 130, 0.04, "mouth"), (["rock_frost_b", "rock_frost_c"], 420, 0.45, 80, 0.3, "mouth"), (["grass_frost_a", "grass_frost_b", "grass_frost_c", "grass_frost_d"], 150, 0.50, 20, 1, "mouth"),
    (["snow_rock_a", "snow_rock_b", "snow_rock_b"], 560, 0.45, 110, 0.25, "slope wood top"), (["snow_bush_a", "snow_bush_b", "snow_bush_b"], 330, 0.45, 90, 0.25, "slope wood top"),
    (["snow_rock_c", "snow_bush_c", "snow_bloom_b"], 290, 0.42, 60, 1, "slope wood top"), (["snow_bloom_a", "snow_bloom_b", "snow_bloom_c", "snow_bloom_d"], 230, 0.34, 20, 1, "slope mouth"),
]
HEDGE = [(["snow_bush_b", "snow_bush_c", "snow_rock_c", "snow_bloom_c", "snow_bloom_a", "snow_rock_b", "snow_bush_c"], 170, 0.55, 0.5)]
SEAL = True


def bloom(walk):
    """여름의 들꽃은 눈이 닿지 않은 자리에만 피어 있어 손으로 심습니다(SUMMER). 눈을 뚫고 핀 것은 GROWTH 가 놓습니다."""
    return np.zeros(walk.shape, np.float32)


# --- 땅에 굽는 것 ---------------------------------------------------------------
CAST = (0.95, 0.27)                                    # 햇살이 왼쪽 위에서 낮게 들어, 키 1 만큼의 그늘이 땅에서 오른쪽과 아래로 뻗는 만큼
DIM = np.array([0.765, 0.800, 0.945], np.float32)      # 그늘진 눈의 빛깔(곱함)
TUFTS = ["grass_frost_a", "grass_frost_b", "grass_frost_c", "grass_frost_d"]


def shadows(image, garden):
    """나무와 바위와 울타리의 그림자가 눈밭에 길게 눕습니다. 물건의 그림을 눕혀 만들고, 겹친 데가 더 어두워지지 않게 한 장에 모아 한 번만 칠합니다.
    가장자리에 심은 것의 그림자도 이 함수로 만듭니다(hems.py 의 shade). 여기를 고치거나 땅을 다시 그렸으면 hems.py bind first_snow 를 돌립니다."""
    gloom = np.zeros((H, W), np.float32)
    for name, x, y, flip in garden.rows:
        a, foot, _ = journey_ground.flipped(name, flip)
        tall = int(foot[1])
        if tall < 44 or "bloom" in name or "grass" in name:
            continue
        solid = cv2.blur((a[:tall + 1, :, 3] > 127).astype(np.float32), (3, 7))
        w, h = int(a.shape[1] + tall * CAST[0]) + 8, int(tall * CAST[1]) + 12
        lay = cv2.warpAffine(solid, np.float32([[1, -CAST[0], tall * CAST[0]], [0, -CAST[1], tall * CAST[1] + 4]]), (w, h), flags=cv2.INTER_LINEAR)
        x0, y0 = x - int(foot[0]), y - 8
        l, t, r, b = max(x0, 0), max(y0, 0), min(x0 + w, W), min(y0 + h, H)
        if l >= r or t >= b:
            continue
        gy, gx = np.mgrid[t:b, l:r].astype(np.float32)
        n = journey_ground.noise
        part = lay[t - y0:b - y0, l - x0:r - x0] + 0.16 * n(gx, gy * 1.6, 17, 141) + 0.07 * n(gx, gy * 1.6, 5, 142)      # 잎 사이로 새는 볕의 얼룩
        dark = smooth(part, 0.34, 0.58) * (1 - 0.35 * (gy - y0) / h)
        gloom[t:b, l:r] = np.maximum(gloom[t:b, l:r], dark)
        wide = max(journey_ground.piece(name)[2] * 1.15, a.shape[1] * 0.20)      # 밑동 둘레의 짙은 그늘
        l, t, r, b = max(int(x - wide), 0), max(int(y - wide * 0.36), 0), min(int(x + wide * 1.3) + 1, W), min(int(y + wide * 0.36) + 1, H)
        if l < r and t < b:
            gy, gx = np.mgrid[t:b, l:r].astype(np.float32)
            d = np.hypot((gx - x - wide * 0.15) / (wide * 1.15), (gy - y) / (wide * 0.36))
            gloom[t:b, l:r] = np.maximum(gloom[t:b, l:r], 1.35 * smooth(1 - d, 0, 0.30))
    few, label, stats, _ = cv2.connectedComponentsWithStats((gloom > 0.25).astype(np.uint8))
    gloom[np.isin(label, 1 + np.where(stats[1:, cv2.CC_STAT_AREA] < 420)[0])] = 0      # 잎 끝에서 떨어져 나온 작은 얼룩은 눈밭의 때처럼 보입니다
    gloom *= garden.solid
    for y in range(0, H, 400):
        part = gloom[y:y + 400, :, None]
        image[y:y + 400] = (image[y:y + 400] * (1 - part * (1 - DIM))).astype(np.uint8)


HARE = [[(1330, 3560), (1215, 3455), (1130, 3395), (1010, 3330), (905, 3262), (842, 3222)], [(790, 3226), (700, 3272), (590, 3300), (505, 3372), (452, 3460), (330, 3520)]]      # 숲에서 나와 샘에서 물을 마시고 돌아간 토끼의 길
PAW = [(6.0, -5.5, 5.2, 2.5), (6.0, 5.5, 5.2, 2.5), (-7.0, 1.0, 2.9, 2.1), (-14.0, -1.0, 2.9, 2.1)]      # 깡충 한 번에 남는 발자국 넷 [앞뒤, 좌우, 앞뒤 반지름, 좌우 반지름]: 나란한 뒷발 둘이 앞에, 작은 앞발 둘이 뒤에 찍힙니다


def hare(image):
    """샘으로 난 토끼 발자국."""
    for line in HARE:
        line = np.array(line, np.float32)
        far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
        at = np.arange(20, far[-1], 58.0)
        for k, d in enumerate(at):
            x, y = (float(np.interp(d, far, line[:, i])) for i in (0, 1))
            x1, y1 = (float(np.interp(d + 20, far, line[:, i])) for i in (0, 1))
            x, y = x + 5 * np.sin(k * 2.1), y + 4 * np.sin(k * 1.3)
            way = np.arctan2((y1 - y) / 0.62, x1 - x)
            l, t = int(x) - 24, int(y) - 18
            gy, gx = np.mgrid[t:t + 36, l:l + 48].astype(np.float32)
            a, b = gx - x, (gy - y) / 0.62
            u, side = a * np.cos(way) + b * np.sin(way), -a * np.sin(way) + b * np.cos(way)
            into = np.maximum.reduce([1 - np.hypot((u - p) / (rp + 0.4), (side - q) / (rq + 0.4)) for p, q, rp, rq in PAW])
            hole = into > 0
            lit = ~hole & (np.roll(hole, (1, 1), (0, 1)))                       # 볕을 받는 오른쪽 아래의 벽
            deep_ = hole & ~np.roll(hole, (1, 1), (0, 1))                       # 그늘진 왼쪽 위의 벽
            part = image[t:t + 36, l:l + 48]
            for where, tone, much in ((hole, (176, 184, 228), 0.75), (deep_, (134, 145, 206), 0.85), (lit, (243, 240, 237), 0.7)):
                part[where] = (part[where] * (1 - much) + np.array(tone) * much).astype(np.uint8)


def sow(image, garden):
    """그림자와, 눈을 뚫고 나온 마른 풀 포기. 풀은 게임의 물건으로 두지 않아 화면을 느리게 하지 않습니다."""
    from PIL import Image
    shadows(image, garden)
    hare(image)
    rng, step = np.random.default_rng(31), 30
    cuts = {}
    for name in TUFTS:
        a = Image.fromarray(journey_ground.piece(name)[0])
        for k, size in enumerate((0.34, 0.44, 0.56)):
            one = np.array(a.resize((max(1, int(a.width * size)), max(1, int(a.height * size))), Image.LANCZOS))
            one[one[..., 3] < 120] = 0
            one[..., 3] = np.where(one[..., 3] > 0, 255, 0)
            cuts[name, k] = one
    gy, gx = np.mgrid[0:H:step, 0:W:step]
    y, x = np.clip((gy + rng.uniform(0, step, gy.shape)).astype(int), 0, H - 1), np.clip((gx + rng.uniform(0, step, gx.shape)).astype(int), 0, W - 1)
    roll, pick, big, flip = rng.random(gy.shape), rng.integers(0, 4, gy.shape), rng.integers(0, 3, gy.shape), rng.random(gy.shape) < 0.5
    n = journey_ground.noise
    thick = n(x.astype(np.float32), y.astype(np.float32) * 1.5, 240, 62) + 0.5 * n(x.astype(np.float32), y.astype(np.float32) * 1.5, 70, 63)
    thin = 1 - np.clip(snowy(x, y) / 1.6, 0, 1)        # 눈이 얇은 어귀일수록 풀이 많이 보입니다
    much = 0.34 * thin * smooth(thick, -0.8, 1.0) + 0.16 * smooth(thick, 0.9, 1.9)
    good = (roll < much) & garden.flat[y, x] & (garden.water[y, x] > 16)
    for i, j in np.argwhere(good):
        one = cuts[TUFTS[pick[i, j]], big[i, j]]
        px, py = x[i, j], y[i, j]
        journey_ground.puddle(image, px + 3, py, one.shape[1] * 0.45, 5, 0.18)
        journey_ground.stamp(image, one[:, ::-1] if flip[i, j] else one, px - one.shape[1] // 2, py - one.shape[0] + 3, 1.0)
    print("구운 풀 포기", int(good.sum()))


ROUTE = [[SPOTS[name][0], SPOTS[name][1]] for name in ("start", "mouth", "slope_a", "slope_b", "slope_c", "one_w", "one_e", "one_n", "wood_a", "wood_b", "wood_c", "two_e", "two_n")] + [[x, y] for x, y, _ in CLIMB[::2]] + [[SPOTS[name][0], SPOTS[name][1]] for name in ("gate", "three_w", "edge_a", "edge_b", "camp", "west", "notch", "exit")]
EXITS = [{"at": [x, 380], "near": 90, "to": "", "after": "leave", "unmade": "(다섯째 날의 길은 아직 만드는 중입니다)"} for x in (660, 545, 775)]      # after: 마지막으로 만든 장면. 이야기를 지나쳐 나갈 수 없습니다. 길의 너비를 셋이 나누어 막습니다(하나이면 길가로 올라간 사람이 문 옆을 지나, 아무 일도 없는 맵의 끝에 섬)
CAMPS = [[1000, 5420], [2560, 4800], [3900, 4700], [4760, 3060], [2980, 3200], [3960, 1960], [2280, 1080]]
VISTA = {"views": [{"in": [[0, 0, W, 1700]], "low": 1520, "north": {"set": "snow", "at": [5480, 1040], "look": [1050, 430]}}]}
# 하루의 때(world/daylight.gd): 눈 내리는 흰 아침 → 첫 눈밭에 드는 햇살 → 눈 쌓인 숲의 푸른 그늘 → 벼랑 위의 늦은 오후. 그 뒤는 이야기가 넘깁니다
HOURS = [["white", 0, []], ["clear", 10, [[2900, 3650, 4100, 1700]]], ["pines", 10, [[0, 2200, 3300, 1650]]], ["slant", 7, []], ["veil", 14, [[0, 0, W, 2160]]]]      # 늦은 오후의 금빛(honey)은 마지막 판의 눈이 쏟아진 뒤에 이야기가 켭니다(first_snow_last.py)
# 둘러보는 자리 [x, y, 너비, 높이, 옆으로, 아래로, 크기]. 눈싸움 판 안에는 두지 않습니다(싸우는 동안 카메라의 크기가 달라짐)
GAZE = [[2380, 4560, 560, 420, -330, 150, 0.9],       # 하얀 비탈의 위: 걸어온 네 줄의 발자국을 뒤돌아봅니다
        [5660, 1000, 1300, 420, 0, -250, 0.9],        # 동쪽 벼랑의 끝: 초록 평야와 수도, 에일라가 내려갈 길
        [2780, 700, 860, 420, 0, -230, 0.9],          # 빈터에서 야영지로 가는 벼랑
        [1760, 690, 1000, 170, 0, -350, 0.9],         # 야영지 뒤의 벼랑 끝: 비탈의 작은 빈터까지 보입니다. 밤에 혼자 켜지는 불의 자리입니다
        [1480, 860, 1300, 230, 40, -210, 0.9]]        # 야영지
# 살펴볼 자리: 곁길마다 하나씩(칸은 scripts/world/town.gd 의 looks). 이야기의 표(first_snow_story.py)가 town 에 넣습니다. 말은 모두 지은 것(초안)입니다.
# 말을 시작할 때 저마다 비켜서서(go) 살펴보는 것을 가리지 않습니다
LOOKS = [
    {"id": "flowers_look", "at": [PATCH[0], PATCH[1] - 10], "do": "들꽃 살펴보기", "talk": [
        ["hero", "여기만 눈이 없어요! 꽃도 그대로고요.", {"go": {"hero": [6346, 4512, 1, 0], "elf": [6568, 4546, -1, 0], "priest": [6446, 4640, 0, -1], "reed": [6240, 4604, 1, -0.4]}, "view": [6430, 4490, 1.25, 1.4]}],
        ["elf", "바람이 바위를 돌아가느라, 여기에는 눈을 못 놓고 갔나 봐요.", "", [-1, -0.5]],
        ["priest", "달력으로는 아직 여름이니까요. 여기는 여름 편입니다."],
        ["reed", "이쪽이 이겼으면 좋겠네.", "", [1, 0]]], "again": [["hero", "잘 있어. 꼭 이겨야 해!"]]},
    {"id": "doll_look", "at": [5986, 3000], "up": 128, "do": "눈사람 살펴보기", "glint": True, "talk": [
        {"go": {"elf": [6058, 3062, -1, -0.7], "hero": [5908, 3070, 1, -0.7], "priest": [5832, 3120, 1, -0.6], "reed": [6122, 3134, -1, -0.5]}, "view": [5982, 2990, 1.3, 1.4], "still": True},
        ["elf", "안녕하세요.", "", [-1, -0.8]],
        ["hero", "에일라 님, 눈사람이에요.", "", "elf"],
        ["elf", "알아요. 그래도 우리보다 먼저 와 있었잖아요.", "", "hero"],
        ["priest", "누가 만들었을까요? 우리 것 말고는 발자국이 하나도 없습니다."],
        ["reed", "눈이 덮었겠지. 어젯밤에 누가 놀다 갔나 보네."],
        ["hero", "그럼 여기서 논 사람, 우리가 처음이 아니구나!", "", "reed"]], "again": [["hero", "너도 한 판 할래?"]]},
    {"id": "spring_look", "at": [830, 3160], "do": "샘 들여다보기", "talk": [
        ["hero", "가장자리는 얼었는데, 가운데는 안 얼었어요.", {"go": {"hero": [838, 3218, 0, -1], "priest": [968, 3256, -1, 0.5], "elf": [742, 3300, 1, -0.5], "reed": [1058, 3330, -1, -0.4]}, "view": [880, 3220, 1.25, 1.4]}, [0, -1]],
        ["priest", "누가 물을 마시고 간 모양입니다. 여기 발자국이 있어요.", "", [-1, 0.6]],
        ["hero", "토끼예요! 토끼는 뒷발이 앞에 찍히거든요."],
        ["reed", "그럼 오늘 저녁은 토끼인가."],
        ["elf", "안 돼요."],
        ["priest", "안 됩니다!"],
        ["reed", "……농담이야. 다들 눈뭉치부터 내려놔."]], "again": [["hero", "토끼야, 얼음 조심해."]]},
]
LOOKS[-1]["after"] = "one"      # 첫 판을 마친 뒤의 길입니다. "다들 눈뭉치부터 내려놔"는 그 뒤에야 할 수 있는 말입니다
for name, row in first_snow_story.MOUNDS.items():
    assert any(kind.startswith("snow_mound") and [x, y] == row["at"] for kind, x, y, _ in LANDMARKS), f"{name} 의 자리에 눈더미가 없습니다"
TOWN = {**first_snow_story.TOWN, "looks": first_snow_story.TOWN["looks"] + LOOKS}
BREEZE = [{"kind": "snow", "in": [-200, -200, W + 400, H + 400], "much": {"white": 0.80, "clear": 0.08, "pines": 0.34, "slant": 0.10, "veil": 0.45, "honey": 0.05, "blush": 0.18, "dusk": 0.26, "morning": 0.06}}]      # 맵보다 넓게 덮습니다. 꼭 맞추면 밤에 맵 바깥의 반딧불이가 눈밭으로 날아듭니다
DATA = {"hours": HOURS, "vista": VISTA, "gaze": GAZE, "breeze": BREEZE, "tracks": "first_snow_deep.png", "breath": True, "exits": EXITS, "music": ["midvinter", -12.0, 8.0], "start": [1000, 5480], "face": [0, -1], "great": True, "party": ["reed", "elf", "priest"], "fights": [], "items": [], "camps": CAMPS, "route": ROUTE, "snowfight": SNOWFIGHT, "town": TOWN}


def deep(out):
    """발자국이 남을 만큼 눈이 쌓인 자리를 8px 마다 한 점으로 적은 그림(scripts/world/tracks.gd). 흰 곳이 눈입니다."""
    from PIL import Image
    land = journey_ground.Land(sys.modules[__name__], 8)
    see = land.view
    x, v = see.cols.astype(np.float32) * 8, see.pick.astype(np.float32) * 8
    snow = (see.at(land.snow) + snow_cover.ragged(x, v) > 0.5) & ~see.wall & ~see.open & (see.at(land.water) > 0)
    snow = ndimage.binary_closing(np.pad(snow, 4, mode="edge"), np.ones((5, 3)))[4:-4, 4:-4]      # 비탈에 한 줄씩 생기는 빈칸을 메웁니다. 두면 비탈에서 발자국이 드문드문 빠집니다
    Image.fromarray((snow * 255).astype(np.uint8)).save(Path(out) / "first_snow_deep.png", optimize=True)
    print("눈이 쌓인 자리", round(float(snow.mean()), 3))


def export(land, garden, image, out):
    deep(out)


def annotate(path):
    """자리의 그림에 걷는 길, 눈싸움 판, 카메라가 보는 네모를 얹습니다."""
    from PIL import Image, ImageDraw
    image = Image.open(path).convert("RGB")
    pen = ImageDraw.Draw(image, "RGBA")
    pen.line([(x / 4, y / 4) for x, y in ROUTE], fill=(255, 70, 40, 255), width=3)
    for one in SNOWFIGHT:
        x, y, w, h = one["field"]
        pen.rectangle((x / 4, y / 4, (x + w) / 4, (y + h) / 4), outline=(40, 90, 255, 255), width=3)
        for (a, b), tint in [(p, (30, 160, 60, 255)) for p in one["ours"]] + [(p, (200, 40, 160, 255)) for p in one["theirs"]]:
            pen.rectangle((a / 4 - 7, b / 4 - 38, a / 4 + 7, b / 4), fill=tint)
        for a, b, name in one["banks"]:
            wide = PROPS[name]["size"][0]
            pen.ellipse((a / 4 - wide / 8, b / 4 - 14, a / 4 + wide / 8, b / 4 + 4), fill=(255, 255, 255, 220), outline=(90, 110, 160, 255))
    for x, y, zoom, color in ((1380, 5250 - 76, 0.75, (255, 220, 0)), (4630, 4400, 0.75, (255, 220, 0)), (2510, 3100, 0.75, (255, 220, 0)), (4670, 1600, 0.75, (255, 220, 0)), (5500, 780, 0.69, (255, 60, 60)), (2260, 860, 8 / 9, (60, 200, 255))):
        w, h = 1280 / zoom / 4, 720 / zoom / 4
        pen.rectangle((x / 4 - w / 2, y / 4 - h / 2, x / 4 + w / 2, y / 4 + h / 2), outline=color + (255,), width=3)
    image.save(path)
    print("길의 길이", int(sum(np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(ROUTE, ROUTE[1:]))))


if __name__ == "__main__":
    journey_ground.run(sys.modules[__name__])
    if "--plan" in sys.argv:
        annotate(sys.argv[sys.argv.index("--plan") + 1])
    if "--deep" in sys.argv:
        deep(sys.argv[2])
