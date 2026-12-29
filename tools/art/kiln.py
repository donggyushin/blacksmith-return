"""마을 뒷산의 숯가마(kiln)의 표입니다(기획서 4.7.4, 퀘스트 「열두 번째 칼」의 싸움). 땅을 그리는 방법은 journey_ground.py, 물건은 kiln_props.py 에 있습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/kiln.py <마을의 재료 폴더:여정의 재료 폴더:game/assets/props> game/assets/map [--plan <그림>] [--table]

마을에서 동쪽으로 걸어 나온 그대로, 왼쪽(서쪽) 끝으로 들어와 오른쪽으로 갑니다. 세 마당은 차례로 더 오른쪽 위에 놓인 계단 모양이고, 마당마다 왼쪽에서 들어가 오른쪽으로 나갑니다. 층마다 숯가마와 싸움이 하나씩 있습니다.
    숲길(start → low_w. 리드와 말을 나누며 걷는 길) → 아랫마당(yard_a, 높이 0) → 비탈(x 3460) → 가운데 마당(yard_b, 150) → 통나무 비탈(x 4955. 통나무가 굴러 내려가는 길) → 윗마당(yard_c, 300)
    이긴 뒤에는 윗마당에서 왼쪽으로 뻗은 산등성이 길(BACK. 가운데 마당을 두른 바위벽의 위)로 서쪽의 마을을 보며 내려갑니다.
해가 지는 서쪽(왼쪽 위)은 어디서나 절벽이고, 그 너머로 골짜기와 마을의 불빛이 보입니다. 자리나 길을 고치면 --plan 부터 봅니다(몇 초).
싸움이나 대사만 고쳤으면 --table 로, 그려 둔 땅과 물건은 그대로 두고 kiln.json 만 다시 적습니다(1초).
물건 사이의 틈이 빠듯한 구석은 걸을 자리에서 저절로 빠집니다(seal). 어디를 뺐는지 적어 주므로, 지나다닐 길이면 물건을 벌려 놓습니다.
좌표는 (x, 화면 y) 이고, 땅의 모양(TERRACES, SKY, RAMPS)만 (x, v) 입니다: 화면의 y = v - 높이.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import journey_ground
import kiln_props
from journey_ground import smooth

NAME = "kiln"
W, H, VH = 7200, 3480, 4050
REACH = ["start"]
# 두 비탈의 양옆을 곧게 다듬습니다. 들쭉날쭉하면 위와 옆을 함께 누르고 오를 때 걸립니다
BLOCKS = [[(3600, 2024), (3720, 2024), (3720, 2500), (3600, 2500)], [(3240, 2008), (3322, 2008), (3322, 2420), (3240, 2420)], [(5100, 1124), (5240, 1124), (5240, 1704), (5100, 1704)], [(4740, 1132), (4808, 1132), (4808, 1440), (4740, 1440)]]
PROPS, PROPS_BY = kiln_props.PROPS, kiln_props


def blot(x, y, rx, ry, lift=0, n=72):
    """검댕이 번진 자리. 가장자리가 들쭉날쭉한 둥근 자리를 이루는 점들입니다."""
    turn = np.linspace(0, 2 * np.pi, n, endpoint=False)
    rng = np.random.default_rng(int(x) + int(y))
    out = 1 + sum(rng.uniform(0.35, 1) * 0.17 / k ** 0.6 * np.sin(k * turn + rng.uniform(0, 6.3)) for k in (2, 3, 5, 7, 11))
    return [(x + rx * r * np.cos(t), y + ry * r * np.sin(t), lift) for t, r in zip(turn, out)]


# --- 배치 --------------------------------------------------------------------
# 자리: (x, 화면 y, 높이, 가로 반지름, 세로 반지름)
SPOTS = {
    "start": (200, 3070, 0, 240, 120), "bend": (900, 3000, 0, 260, 120), "edge": (1500, 2930, 0, 300, 130), "low_w": (2080, 2780, 0, 290, 190), "yard_a": (2680, 2630, 0, 680, 330), "low_e": (3350, 2570, 0, 310, 210),
    "mid_w": (3510, 1810, 150, 340, 210), "yard_b": (4210, 1740, 150, 800, 370), "mid_e": (4920, 1800, 150, 280, 260),
    "top_w": (5070, 950, 300, 300, 170), "yard_c": (5770, 860, 300, 760, 350),
}
# 산등성이 길: (x, 화면 y). 윗마당의 왼쪽에서 서쪽으로 내려가다가, 가운데 마당을 다 지나면 왼쪽 아래로 꺾여 아랫마당 뒤의 전나무 숲으로 사라집니다. 높이는 slope 가 정합니다
BACK = [(4900, 1000), (4620, 1032), (4250, 1070), (3900, 1108), (3560, 1140), (3300, 1180), (3080, 1285), (2900, 1445), (2770, 1640), (2660, 1830)]


def slope(land):
    """산등성이의 높이. 윗마당(300)에서 왼쪽으로 갈수록 낮아집니다. land 는 땅이거나 x 하나입니다."""
    return np.interp(getattr(land, "X", land), [2680, 3240, 4740], [150, 208, 300]).astype(np.float32)


# 높은 땅: (높이, 가장자리 (x, v)). v 가 작은 쪽(북쪽)이 높습니다. 왼쪽과 위쪽의 가장자리는 그대로 골짜기의 벼랑입니다
TERRACES = [
    (150, [(1730, 2190), (1900, 2235), (2300, 2262), (2700, 2245), (3100, 2272), (3370, 2250), (3820, 2272), (4220, 2245), (4620, 2262), (5020, 2235), (5190, 2225), (5600, 2250), (6200, 2220), (7500, 2190), (7500, -200), (4810, -200), (4800, 900), (4700, 1320),
           (3300, 1380), (3232, 1480), (3222, 1600), (3236, 1750), (3215, 1880), (3130, 1950), (2900, 1935), (2500, 1965), (2100, 1945), (1810, 1985), (1728, 2070)]),
    (slope, [(3240, 1500), (3500, 1524), (3900, 1506), (4300, 1530), (4640, 1505), (4775, 1475), (4785, 1290), (4900, 1240), (4850, 1100), (4735, 1175), (4500, 1172), (4250, 1194), (3900, 1214), (3560, 1222), (3300, 1240), (3010, 1318), (2790, 1480), (2640, 1690), (2520, 1880),
             (2560, 2040), (2860, 2040), (2905, 1900), (3020, 1735), (3140, 1590)]),
    (300, [(4735, 1255), (4890, 1270), (5010, 1330), (5020, 1500), (5390, 1530), (5790, 1512), (6190, 1535), (6690, 1500), (7500, 1480), (7500, -200), (4790, -200), (4780, 700)]),
    (440, [(4790, 790), (5090, 780), (5390, 760), (5790, 772), (6190, 755), (6570, 800), (6680, 1000), (6740, 1290), (7500, 1310), (7500, -200), (4790, -200)]),
]
# 절벽 너머: 이 안에서 높은 땅이 아닌 곳은 비어 있고, 그리로 해 지는 골짜기가 보입니다
SKY = [(-300, -300), (4800, -300), (4800, 1100), (4700, 1350), (3330, 1420), (3300, 1900), (3180, 2060), (1850, 2080), (1790, 2150), (1760, 2330), (1720, 2520), (1620, 2720), (1420, 2800), (1080, 2810), (820, 2760), (640, 2600), (420, 2500), (-300, 2470)]
RAMPS = [("dirt", 270, [(3460, 2520, 0), (3460, 2020, 150)]), ("dirt", 290, [(4955, 1880, 150), (4955, 1285, 300)])]
TRAILS = [
    ((-80, 3080, 0), "start", 0), ("start", "bend", 30), ("bend", "edge", -20), ("edge", "low_w", 20), ("low_w", "yard_a", 20), ("yard_a", "low_e", 0), ("low_e", (3460, 2520, 0), 0),
    ((3460, 1870, 150), "mid_w", 0), ("mid_w", "yard_b", 60), ("yard_b", "mid_e", 60), ("mid_e", (4955, 1730, 150), 0), ((4955, 985, 300), "top_w", 0), ("top_w", "yard_c", 0),
] + [((*a, float(slope(a[0]))), (*b, float(slope(b[0]))), 0) for a, b in zip(BACK, BACK[1:])]
CREEKS, LAKES, FORDS, FALLS = [], [], [], []

LANDMARKS = [
    # 아랫마당
    ("kiln", 2760, 2370, False), ("log_pile", 2330, 2400, False), ("log_pile", 3140, 2385, True), ("charcoal", 3020, 2450, False), ("cart", 2170, 2540, False), ("sack", 2500, 2440, False), ("barrel", 3300, 2420, False),
    # 가운데 마당: 가마 둘이 한가운데에 있어, 활 든 졸개가 그 뒤로 돌아다닙니다
    ("kiln_open", 4530, 1690, False), ("kiln", 3860, 1665, True), ("log_pile", 4200, 1460, True), ("charcoal", 3730, 1745, True), ("crates", 3590, 1560, True), ("barrel", 3490, 1580, False), ("log_pile", 4730, 1480, False),
    # 윗마당
    ("burner_hut", 6270, 740, False), ("kiln", 5720, 700, False), ("log_pile", 5350, 640, False), ("charcoal", 5980, 750, False), ("crates", 6500, 800, False),
    ("log_rope", 4955, 870, False),
    # 도적들이 소굴에서 들고 온 살림과, 숯을 굽느라 베어 낸 그루터기
    ("den_campfire", 2670, 2680, False), ("den_log_seat", 2510, 2705, False), ("den_log_seat", 2840, 2690, True), ("den_log_seat", 2608, 2570, False), ("den_banner", 6010, 650, False), ("den_weapon_rack", 5480, 700, False), ("firewood", 2940, 2460, False),
    ("stump1", 1960, 2650, False), ("stump3", 2410, 2890, True), ("stump2", 3160, 2830, False), ("stump4", 5040, 1960, True), ("stump1", 4100, 2010, False), ("stump2", 3330, 1900, True), ("stump3", 5320, 1070, False), ("stump4", 6090, 1090, True), ("stump1", 6450, 1000, False),
    # 산등성이 길이 끝나는 전나무 숲
    ("pine_a", 2560, 1880, False), ("pine_b", 2690, 1950, True), ("pine_a", 2440, 1850, True), ("pine_b", 2590, 1985, False), ("pine_c", 2800, 1900, False),
    # 올라오는 숲길
    ("stump2", 330, 2930, False), ("log_pile", 560, 2890, True), ("firewood", 800, 2870, False), ("stump1", 1180, 3130, True), ("stump4", 1740, 3140, False), ("stump3", 640, 3190, False),
]
# 검댕이 깔린 마당. 가마 앞에 크게, 그 둘레에 작게 번져 있습니다
SOOT = [(2750, 2490, 400, 130, 0), (2280, 2560, 90, 34, 0), (3200, 2520, 120, 40, 0), (4530, 1765, 310, 92, 150), (3850, 1745, 300, 96, 150), (4190, 1800, 90, 30, 150), (5730, 790, 370, 112, 300), (6250, 812, 220, 56, 300), (5340, 720, 120, 36, 300)]
PATCHES = {"t_soot": [blot(*one) for one in SOOT]}
# 카메라가 보는 곳: 걸을 자리에서 가로 848, 세로 592 px 까지(주인공의 발에서 화면 끝까지의 거리. 배율이 0.8 이 되어도 모자라지 않습니다)
SEEN = [(0, 1790, 4530, H), (2320, 860, 6080, 2710), (1800, 400, 7200, 1840), (4000, 0, 7200, 1300)]
ALWAYS = ()
HEDGE = [(["bush_a", "bush_b", "rock_a", "rock_b", "bush_a"], 130, 0.7, 0.35), (["rock_d", "fern_a", "fern_b", "rock_d"], 90, 0.55, 0.8)]
# 저녁의 산이라 전나무가 빽빽하고, 벌목한 자리(마당 둘레)는 그루터기와 풀뿐입니다
GROWTH = [
    (["pine_a", "pine_b", "pine_a", "oak_a"], 220, 0.97, 210, 0.02, "forest"), (["pine_b", "pine_c", "pine_b"], 160, 0.8, 170, 0.03, "forest"), (["pine_c", "pine_d", "oak_b"], 260, 0.5, 150, 0.04, "meadow"),
    (["rock_a", "rock_b", "rock_d"], 330, 0.45, 60, 0.3, "forest meadow"), (["bush_a", "bush_b"], 220, 0.5, 60, 0.35, "forest meadow"), (["fern_a", "fern_b"], 150, 0.5, 26, 1, "forest"),
]
START = {"start": [210, 3070], "face": [1, 0], "guest": ["reed", 120, 3100]}

# --- 싸움과 장면 ---------------------------------------------------------------
# 칼 든 졸개는 모두 열하나입니다(되찾는 칼이 열한 자루. world/kiln.gd 와 ui/tally.gd). 활 든 졸개가 넷이고, 아무도 죽지 않습니다(mate_strike).
# 층마다 어려운 까닭이 다릅니다: 1 셋이 둘러쌈, 2 양쪽에서 함께 덤비고(pincer) 활은 가마 뒤를 옮겨 다님(cover), 3 앞의 넷과 싸우는데 자던 셋이 뒤에서 올라옴(통나무를 굴려 막음)
# 그리고 층마다, 덤비는 차례와 상관없이 하나가 이따금 떨어진 자리에서 달려듭니다(rush. 그 사이의 초)
# 봇으로 잰 값(칼로 80판씩, 2026-12-29. tests/kiln.gd 의 measure): 세 싸움에서 잃는 체력은 예고를 다 읽는 봇이 0 이나 1, 셋에 하나를 놓치는 봇(--slip=0.35)이 혼자 57, 리드를 부르면 38,
# 열에 일곱을 놓치는 봇(0.7)이 혼자 92, 리드를 부르면 60 입니다. 대검으로는 19 와 18(0.35). 같은 봇이 큰 공터의 첫 싸움에서는 6(0.35)과 16(0.7), 돌아온 공터의 보초 넷에게는 0 을 잃습니다
# 길을 동쪽으로 바꾸기 전에는 칼로 58, 38, 100, 61, 대검으로 24, 22 였습니다. 봇은 화살을 늘 한쪽으로만 굴러 피하므로, 마당의 좌우를 뒤집으면 땅이 똑같아도 값이 몇 점 달라집니다
MATE = {"mate_strike": True}
TOUGH = {"hp": 78}
SEATS = [(2510, 2711), (2840, 2696), (2608, 2576)]
HEAR = {
    "act": "hear", "from": SEATS[0], "near": 430, "sit": [[1, 0], [-1, 0], [0, 1]],
    "pot": [2738, 2590], "look": [2540, 2640], "front": [2580, 2630], "hero": [2385, 2742], "mate": [2293, 2716], "out": [3460, 2280],
    # [누가, 말, 말하기 전에 일어나는 일(step 앞으로 나섬, up 모두 일어남, you 리드가 그 졸개를 봄)]
    "talk": [
        ["a", "두목이 없으니까 참 편하다. 그치?"], ["b", "밥도 없잖아."], ["a", "숯은 많아."], ["b", "숯을 먹냐?"],
        ["pot", "조용! 오늘은 내가 두목이야! 어제는 너였고!"], ["pot", "내일 저 마을을 한 번 더 턴다. 칼은 아직 잘 드니까."],
        ["hero", "그 칼, 돌려줘.", "step"], ["b", "으악! 대검 꼬마다!", "up"], ["a", "리, 리드? 네가 왜 그쪽에 서 있어!"], ["reed", "퇴직했어.", "you"], ["a", "……그게 돼?!"],
    ],
    "flee": "막아! 두목은 원래 맨 뒤에 있는 거야!",      # 초안. 대본에 없던 말입니다
}
# 가운데(from)를 아주 멀리 위에 두어, 닿는 자리가 비탈의 꼭대기를 가로지르는 선(y 1131)이 됩니다. 벽에 붙어 오르거나 왼쪽의 산등성이로 돌아도 장면을 지나치지 않습니다. 셋째 싸움의 retry 는 그 아래에 둡니다
TRAP = {
    "act": "trap", "from": [4955, -3000], "near": 5367, "hero": [5092, 948], "mate": [5190, 992], "boss": [5530, 850], "den": [4560, 1690], "look": [5090, 930],
    "shout": "지금이다! 뒤에서 덮쳐!", "wake": ["하나!", "둘!", "……셋. 졸려."], "nudge": "저 끈만 끊으면…….",
}
FIGHTS = [
    MATE | {"name": "camp", "enemies": [["sword", *at, TOUGH] for at in SEATS], "wake_near": 400, "retry": [2040, 2806], "pincer": 0.3, "rush": 2.8, "scene": HEAR, "music": ["juggernaut", -9.0, 6.0]},
    MATE | {
        "name": "yard", "wake_near": 480, "retry": [3460, 1890], "pincer": 0.5, "rush": 2.4, "music": ["juggernaut", -9.0, 6.0],
        "enemies": [
            ["sword", 4000, 1836, TOUGH], ["sword", 4120, 1866, TOUGH], ["sword", 4258, 1880, TOUGH],
            ["bow", 4185, 1760, {"cover": [[4190, 1570], [4185, 1760], [4110, 1830], [3620, 1660], [4270, 1630]]}],
            ["bow", 4660, 1830, {"cover": [[4800, 1650], [4520, 1830], [4820, 1880], [4270, 1630], [4660, 1830]]}],
        ],
        "lines": [[0, "두목이 막으랬어!", 0.1], [3, "오늘 두목이 누군데?", 1.7]],
    },
    MATE | {
        "name": "top", "wake_y": 1040, "retry": [4955, 1150], "pincer": 0.5, "rush": 2.4, "scene": TRAP, "music": ["juggernaut", -9.0, 6.0],
        "enemies": [
            ["sword", 5800, 842, {"pot": True}], ["sword", 5950, 866, TOUGH],
            ["bow", 6110, 862, {"cover": [[6110, 862], [6030, 1030], [6340, 922], [5720, 1040]]}], ["bow", 5450, 782, {"cover": [[5450, 782], [5350, 980], [5720, 1040], [6030, 1030]]}],
            ["sword", 4530, 1772, TOUGH | {"nap": True}], ["sword", 4490, 1776, TOUGH | {"nap": True}], ["sword", 4570, 1776, TOUGH | {"nap": True}],
        ],
    },
]
# 항복한 열다섯이 앉는 자리. 맨 앞이 냄비를 쓴 두목이고, 그다음이 첫 싸움의 셋입니다
BOWED = [[5720, 914]] + [[x, 866] for x in (5536, 5658, 5782, 5904)] + [[x, 818] for x in (5474, 5597, 5720, 5843, 5966)] + [[x, 772] for x in (5412, 5536, 5658, 5782, 5890)]
WON = {
    "seats": BOWED, "hero": [5604, 1016], "mate": [5838, 1016], "bundle": [5720, 988], "pot": [74, 24],
    # [누가, 말, 말하기 전에 일어나는 일(doff 냄비를 벗음, hug 꾸러미를 안고 세어 봄, aside 리드가 눈길을 돌림, go 먼저 내려감)]
    "talk": [
        ["pot", "항복! 두목 그만할래! 내일 할 녀석도 그만한대!", "doff"], ["reed", "잘됐네. 저 마을에 숯 굽는 사람이 없다던데."], ["bandit", "……우리 숯 굽는 법 모르는데?"],
        ["reed", "나도 장부 쓰는 법 몰랐어. 배우면 돼."], ["hero", "열한 자루네. 열두 자루라고 하셨는데.", "hug"], ["reed", "……열한 자루면 많이 찾았지. 한 자루쯤 빌 수도 있어.", "aside"], ["reed", "어두워진다. 가자.", "go"],
    ],
    # 산등성이 길로 서쪽을 보며 내려갑니다. 리드는 1 이 적힌 자리에서 기다립니다
    "path": [[5110, 965, 0], [4830, 1006, 1], [4250, 1070, 0], [3560, 1140, 1], [3080, 1285, 0], [2725, 1715, 1]], "away": 5380,
    "chatter": [["b", "저 통나무, 우리가 온종일 쌓은 건데……."], ["pot", "다시 쌓으면 되지. 숯 구우려면."]],      # 초안. 통나무를 굴렸을 때만 등 뒤에서 들립니다
}
# 저녁 햇살이 넘어오는 서쪽 벼랑의 끝(x, 화면 y). 위에서 아래로, 맵의 위와 아래로 넉넉히 벗어나게 적습니다. 벼랑을 옮기면 함께 고칩니다(scripts/world/kiln.gd 의 _shafts)
RIM = [[4735, -1500], [4735, 860], [4500, 888], [3900, 966], [3300, 1028], [3010, 1125], [2790, 1310], [2640, 1540], [2520, 1730], [2100, 1795], [1760, 1890], [1735, 2330], [1620, 2690], [1080, 2780], [0, 2480], [-300, 2480], [-300, 4200]]
KILN = {
    "logs": {"pile": "log_rope", "down": [4955, 2062]}, "den": [4530, 1738], "snore": "드르렁…….", "mumble": "으응……. 오 분만…….",
    "lanes": [[[4830, 1778], [4890, 1735], [4888, 972]], [[4855, 1792], [4955, 1715], [4955, 958]], [[4875, 1806], [5020, 1735], [5020, 965]]],
    "nag": "끈! 저 끈을 베!", "foul": "그건 반칙이지!", "gain": "한 번에 %s! 남는 장사네.",
    "sky": [["f7c79c", 0.0, 0.8], ["f5b78e", 0.08, 1.0], ["efa588", 0.2, 0.9], ["d9949c", 0.34, 0.45], ["8a7cba", 1.0, 0.0]],      # 싸움이 넘어갈 때마다의 하늘빛, 밤이 된 정도, 서쪽에서 드는 햇살. 끝의 것은 길을 다 내려갔을 때입니다
    "after": WON, "rim": RIM,
}
# 길에서 나누는 말. 차례의 번호가 저장되므로 새 말은 늘 맨 끝에 더합니다
REMARKS = [
    {"at": [210, 3070], "near": 700, "say": [["hero", "리드도 도적이었는데, 도적이랑 싸워도 괜찮아?"], ["guest", "퇴직금 받으러 가는 거야."]]},
    {"after": 0, "say": [["hero", "왜 칼은 안 뽑아?"], ["guest", "뽑으면 갈아야 하잖아. 귀찮게."]]},
    {"at": [4530, 1800], "near": 330, "after": 1, "say": [["hero", "……이 가마, 코를 고는데?"], ["guest", "숯이 피곤한가 보지. 가자."]]},      # 초안
]
SMOKE = "8d8796"


def vent(name, x, y, flip, size):
    dx, dy = kiln_props.CHIMNEY[name]
    return [x + (-dx if flip else dx), y + dy, size, name, SMOKE]


DATA = START | {
    # 골짜기는 산등성이 길을 내려가는 내내 불빛이 많은 마을들이 보이는 자리에 둡니다. 맵이 넓어, 다른 맵보다 더 천천히 움직입니다(far)
    "vista": {"at": [4000, 1050], "look": [1850, 1250], "far": 0.3}, "breeze": [{"kind": "pollen", "in": [0, 0, W, H]}], "sky": KILN["sky"][0][0], "great": True,
    "fights": FIGHTS, "kiln": KILN, "remarks": REMARKS, "campfires": [[2670, 2684, 0.4]],
    "smoke": [vent("kiln", 2760, 2370, False, 1.9), vent("kiln", 3860, 1665, True, 1.9), vent("kiln", 5720, 700, False, 1.9), vent("burner_hut", 6270, 740, False, 1.1)],
    "items": [["potion", 3290, 2560], ["potion", 3390, 1690], ["potion", 5050, 1840]],
    # 산등성이 길의 끝과, 올라온 비탈로 되돌아 내려가는 사람을 위한 비탈 밑입니다
    "exits": [{"at": [2790, 1610], "near": 90, "to": "village_night"}, {"at": [4955, 1850], "near": 90, "to": "village_night"}], "music": ["skye_cuillin", -10.0, 8.0],
}


def sunny(land):
    """벌목한 마당 둘레는 저녁볕이 드는 풀밭, 그 밖은 전나무 숲의 이끼입니다."""
    return smooth(land.trail, -190, -90)


def bloom(walk):
    """꽃은 마당의 가장자리에만 드문드문 핍니다."""
    inside = cv2.distanceTransform(walk.astype(np.uint8), cv2.DIST_L2, 5)
    return 0.55 * (1 - 0.95 * smooth(inside, 10, 70))


def place(x, y, sun):
    """그 자리에 무엇이 자라는지."""
    return "meadow" if sun > 0.5 else "forest"


def ashen(name="t_soot"):
    """검댕 바닥은 붉은 흙빛으로 그려져 있어, 저녁빛을 받으면 핏빛으로 보입니다. 재와 숯의 잿빛으로 바꿉니다."""
    raw = journey_ground.sheet(name)
    gray = raw @ np.array([0.45, 0.40, 0.15], np.float32)
    journey_ground._sheets[name] = 0.86 * (gray[..., None] * np.array([1.05, 0.98, 0.92], np.float32) + 5) + 0.14 * raw


def table(folder):
    """땅과 물건은 그려 둔 것을 그대로 두고, 표에 적은 것(싸움, 대사, 하늘빛)만 다시 적습니다."""
    path = Path(folder) / f"{NAME}.json"
    old = json.loads(path.read_text())
    walk = cv2.resize(cv2.imread(str(path.with_name(f"{NAME}_walk.png")), cv2.IMREAD_GRAYSCALE), (W, H), interpolation=cv2.INTER_NEAREST) > 0
    new = {k: old[k] for k in ("picture", "walk", "water", "sky", "size", "zones")} | DATA | {"props": old["props"]}
    journey_ground.check(new, walk)
    path.write_text(json.dumps(new, ensure_ascii=False, separators=(",", ":")))


def seal(folder):
    """사람 하나가 넉넉히 지나가지 못하는 틈 너머의 구석을 걸을 자리에서 뺍니다.
    그런 틈은 억지로 비집고 들어갈 수는 있는데 길 찾기의 칸(fight.gd 의 _make_grid)으로는 막혀 있어, 들어간 동행이나 졸개가 나올 길을 찾지 못합니다. 칸의 크기와 몸의 너비는 게임과 같습니다."""
    folder, cell, body, flat = Path(folder), 20, 14, 0.6
    table = json.loads((Path(__file__).parents[2] / "game/assets/props/props.json").read_text())
    path = folder / f"{NAME}_walk.png"
    walk = cv2.imread(str(path), cv2.IMREAD_GRAYSCALE) > 0
    one = W / walk.shape[1]
    x, y = np.meshgrid(np.arange(W // cell) * cell + cell / 2, np.arange(H // cell) * cell + cell / 2)
    free = walk[(y / one).astype(int), (x / one).astype(int)]
    for name, px, py, *_ in json.loads((folder / f"{NAME}.json").read_text())["props"]:
        need = table[name].get("radius", 0) + body
        if need > body:
            free &= need - np.hypot(x - px, (y - py) / flat) <= 1
    many, label = cv2.connectedComponents(free.astype(np.uint8), connectivity=4)
    size = np.bincount(label.ravel())
    size[0] = 0
    for i in range(1, many):
        if i != size.argmax():
            at = np.argwhere(label == i).mean(0) * cell + cell / 2
            print(f"빠듯한 틈 너머의 구석 {size[i]}칸을 막음: ({at[1]:.0f}, {at[0]:.0f})")
    # 걸을 자리의 점마다 가장 가까운 빈 칸이 구석의 것이면 뺍니다
    near = cv2.resize(label.astype(np.float32), (walk.shape[1], walk.shape[0]), interpolation=cv2.INTER_NEAREST).astype(np.int32)
    _, zone = cv2.distanceTransformWithLabels((near == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    owner = np.zeros(zone.max() + 1, np.int32)
    owner[zone[near > 0]] = near[near > 0]
    walk &= owner[zone] == size.argmax()
    Image.fromarray(walk.astype(np.uint8) * 255).save(path, optimize=True)


if __name__ == "__main__":
    if "--seal" in sys.argv:
        seal(sys.argv[2])
        sys.exit()
    if "--table" in sys.argv:
        table(sys.argv[2])
        sys.exit()
    if "--plan" not in sys.argv:
        journey_ground.KIT = [Path(one) for one in sys.argv[1].split(":")]
        ashen()
    journey_ground.run(sys.modules[__name__])
    if "--plan" not in sys.argv:
        seal(sys.argv[2])
