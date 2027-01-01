"""첫 마을(village)의 표입니다(기획서 4.7.4, 퀘스트 「열두 번째 칼」). 땅을 그리는 방법은 journey_ground.py, 물건은 village_props.py 에 있습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/village.py <재료 폴더:여정의 재료 폴더> game/assets/map [--plan <그림>]

이야기의 표(village_story.py, village_night.py, village_morning.py)만 고쳤으면 땅을 다시 그리지 않고 1초 만에 끝냅니다:

    uv run --no-project --with numpy --with opencv-python-headless --with scipy --with pillow python tools/art/village.py --tell game/assets/map

땅은 하나이고 맵 json 은 때마다 하나씩 넷입니다(ALSO): 첫날 늦은 오후 village, 이튿날 낮 village_day, 그날 밤 village_night, 셋째 날 아침 village_morning.
서쪽 길(나루터에서 옴) → 밀밭 → 둥근 돌다리 → 큰 나무 광장. 다리를 건너 남쪽으로 내려가면 개울이 감싸고 도는 자리에 대장간이 있습니다. 북쪽 언덕에 풍차, 남동쪽 끝이 뒷산, 북동쪽 끝이 얼어붙은 호수로 가는 길입니다.
자리나 길을 고치면 --plan 부터 봅니다(몇 초). 좌표는 (x, 화면 y) 입니다.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import journey_ground
import village_homes
import village_props
from journey_ground import smooth
from village_morning import MORNING
from village_story import ARRIVAL, DAY, FOLK
try:
    from village_night import NIGHT
except ImportError:
    NIGHT = {}

NAME = "village"
W, H, VH = 6200, 3400, 3760
REACH = ["start"]
PROPS, PROPS_BY = village_props.PROPS, village_props


def oval(x, y, rx, ry, lift=0, n=48):
    """둥근 자리를 이루는 점들."""
    return [(x + rx * np.cos(t), y + ry * np.sin(t), lift) for t in np.linspace(0, 2 * np.pi, n, endpoint=False)]


# --- 배치 --------------------------------------------------------------------
# 자리: (x, 화면 y, 높이, 가로 반지름, 세로 반지름). 풀밭은 거의 다 걸을 수 있게 넓은 자리를 겹쳐 둡니다
SPOTS = {
    "start": (260, 1760, 0, 320, 150), "bridge_w": (1090, 1770, 0, 280, 250), "bridge_e": (2070, 1720, 0, 330, 230), "lane": (1960, 2230, 0, 210, 460), "yard": (2480, 2700, 0, 570, 250),
    "farm": (930, 2660, 0, 480, 200), "falls": (1640, 1120, 0, 370, 190), "north_green": (2060, 1400, 0, 330, 300), "street": (2700, 1700, 0, 620, 210), "inn": (3480, 1650, 0, 520, 200),
    "plaza": (4150, 2100, 0, 1020, 560), "green": (4350, 2620, 0, 820, 240), "south": (3850, 2620, 0, 230, 330), "east": (5350, 2190, 0, 460, 210),
    "stairs": (4630, 1440, 0, 330, 210), "mill": (4400, 790, 170, 610, 160), "brow": (3790, 760, 170, 270, 130), "ne": (5300, 1440, 0, 300, 330), "north": (5420, 860, 0, 250, 260),
    "se": (5450, 2700, 0, 460, 240), "kiln": (5980, 2930, 0, 300, 170),
}
TERRACES = [
    (230, [(-200, -200), (-200, 800), (300, 830), (700, 800), (1000, 790), (1250, 760), (1450, 640), (1560, 400), (1600, -200)]),
    (170, [(3570, -200), (3530, 500), (3590, 900), (3790, 1060), (4100, 1110), (4450, 1120), (4800, 1110), (5000, 1010), (5080, 800), (5060, 300), (5110, -200)]),
]
SKY = [(-900, -900), (-800, -900), (-800, -800)]      # 절벽 너머로 빈 곳은 없습니다
RAMPS = [("stone", 200, [(4630, 1290, 0), (4630, 1118, 170)])]
TRAILS = [
    ((-160, 1760, 0), "start", 0), ("start", "bridge_w", 50), ("bridge_w", "bridge_e", 0), ("bridge_e", "street", -20), ("street", (3480, 1690, 0), 20), ((3480, 1690, 0), (3900, 1860, 0), 20),
    ("bridge_e", (1960, 2300, 0), 0), ((1960, 2300, 0), (2160, 2640, 0), 60), ((2160, 2640, 0), (2860, 2640, 0), 20), ("bridge_w", (1260, 2200, 0), 20), ((1260, 2200, 0), "farm", 110), ("bridge_e", (1880, 1340, 0), 0), ((1880, 1340, 0), "falls", 20),
    ("plaza", "east", 20), ((4650, 1800, 0), "stairs", 0), ("stairs", (4630, 1290, 0), 0), ((4700, 1830, 0), "ne", -60), ("ne", "north", 0), ("north", (5500, 360, 0), 0),
    ("plaza", "green", 0), ("green", "se", 0), ("se", "kiln", 10), ("kiln", (6360, 2960, 0), 0), ((4630, 900, 170), "mill", 0), ("mill", "brow", 20),
]
# 개울: 북서의 폭포에서 내려와 다리 밑을 지나고, 대장간의 앞마당을 감싸고 돌아 남쪽으로 흘러갑니다
CREEKS = [
    (40, [(1090, 200), (1070, 500), (1060, 770)]), (92, [(1060, 880), (1120, 1040), (1290, 1210), (1440, 1400), (1530, 1580)]), (124, [(1530, 1580), (1560, 1720), (1570, 1900)]),
    (98, [(1570, 1900), (1600, 2150), (1690, 2420), (1860, 2720), (2100, 2940), (2420, 3030), (2700, 2970), (2900, 2820), (3060, 2710), (3270, 2700), (3440, 2810), (3530, 3020), (3560, 3300), (3540, 3900)]),
]
LAKES, FORDS = [(1060, 870, 180, 74)], []
FALLS = [(1060, 50, 560, 850)]
BRIDGE = (1560, 1602)                                 # 다리 그림(720x380)의 위쪽 가운데. 걷는 바닥은 y 1700~1766 이고, 위아래로는 난간에 막힙니다
DECKS = [(1190, 1700, 1930, 1766)]
BLOCKS = [[(1206, 1664), (1914, 1664), (1914, 1698), (1206, 1698)], [(1206, 1768), (1914, 1768), (1914, 1846), (1206, 1846)]]
SEAL = True                                           # 북쪽 계단 옆의 벼랑 밑과 밀밭의 수레 곁은, 비집고 들어가면 동행이 나올 길을 찾지 못합니다

# 대장간. 그림의 왼쪽 위가 (2150, 1814) 이고, 벽 밑의 줄(사람이 그 앞에 섬)이 y 2500, 두 기둥의 밑이 y 2564 입니다. 그 사이가 처마 밑이고, 남쪽으로 앞마당이 이어집니다
SMITHY = (2640, 2500)
HOOKS = [(2150 + x, 1814 + 542) for x in (179, 208, 237, 266, 309, 339, 367, 396, 444, 474, 503, 532)]      # 벽의 칼걸이 열두 개. 걸린 것이 매달리는 점
FORGE = {"smithy": SMITHY, "hearth": (2830, 2440), "mouth": (2830, 2504), "lantern": (2191, 2318), "chimney": (2925, 1830), "hooks": HOOKS,
         "anvil": (2690, 2632), "stool": (2430, 2640), "spoons": (2506, 2664), "bellows": (3020, 2616), "quench": (2560, 2546), "workbench": (2236, 2850), "wheel": (3196, 2736)}
OAK = (4150, 2130)
LANDMARKS = [
    ("smithy", *SMITHY, False), ("smithy_posts", SMITHY[0], SMITHY[1] + 64, False), ("bridge", BRIDGE[0], BRIDGE[1] + 92, False), ("bridge_front", BRIDGE[0], BRIDGE[1] + 200, False),
    ("waterwheel", *FORGE["wheel"], False), ("anvil", *FORGE["anvil"], False), ("stool", *FORGE["stool"], False), ("spoons_heap", *FORGE["spoons"], False),
    ("bellows", *FORGE["bellows"], False), ("workbench", 2130, 2590, False), ("quench", *FORGE["quench"], False),
    ("bakery", 2540, 1490, False), ("inn_house", 3480, 1500, False),      # 다리에서 광장까지의 큰길 북쪽
    ("house_a", 1000, 1450, False), ("house_c", 900, 2430, False), ("house_b", 5390, 2060, False), ("house_a", 4180, 3200, True), ("house_b", 4960, 3140, True), ("house_c", 5880, 1520, True), ("windmill_tower", 4400, 740, False),
    ("oak_big", *OAK, False), ("swing_broken", 3850, 2060, False), ("well", 4640, 2000, False), ("stall_bread", 3590, 2410, False), ("stall_herb", 4130, 2560, False), ("stall_goods", 4690, 2430, False),
    ("hearth_out", 3200, 1600, False), ("lamp_post", 3560, 1900, False), ("lamp_post", 4850, 1900, False), ("lamp_post", 3870, 2600, False), ("lamp_post", 2240, 1610, False), ("lamp_post", 3000, 1590, False), ("bench", 3950, 1790, False), ("bench", 4400, 1800, True),
    ("laundry", 1990, 1230, False), ("cart", 640, 2560, False), ("hay", 1010, 2490, False), ("scarecrow", 420, 1500, False), ("barrel", 2870, 1500, False), ("crates", 2190, 1500, False),
]
# 심은 뒤에 옮기는 물건(journey_ground.py 의 write). 작업대는 처음에 다리에서 대장간으로 드는 길목을 가로막고 있어, 못 들어가는 데인 줄 알게 했습니다(기획자, 2027-01-01). 물가로 옮겨 길목을 비웁니다
SHIFTS = {("workbench", 2130, 2590): FORGE["workbench"]}
# 울타리: (왼쪽 끝 x, 화면 y, 칸 수)
for x, y, n in ((40, 1610, 4), (40, 1925, 4), (3640, 2830, 2), (5190, 2380, 2)):
    LANDMARKS += [("fence", x + 90 + 180 * k, y, False) for k in range(n)]

PATCHES = {
    "t_cobble": [[(2244, 2480), (3000, 2480), (3006, 2560), (2960, 2592), (2290, 2592), (2240, 2560)], oval(4150, 2140, 820, 500), [(3060, 1510), (3900, 1510), (3960, 1800), (3700, 1960), (3420, 1790), (3080, 1760)]],
    "t_wheat": [[(-100, 1230), (700, 1210), (740, 1400), (720, 1590), (-100, 1590)], [(-100, 1950), (600, 1950), (620, 2150), (580, 2440), (-100, 2460)], [(3610, 380, 170), (4050, 360, 170), (4070, 560, 170), (3630, 580, 170)], [(4750, 380, 170), (5010, 400, 170), (5010, 640, 170), (4750, 620, 170)]],
    "t_garden": [[(480, 2700), (690, 2690), (700, 2860), (480, 2870)], [(5700, 1580), (5830, 1580), (5830, 1700), (5700, 1700)]],
}
# 집과 등의 이름: 그 물건이 놓인 자리, 처음에 켜진 불(0~1). 게임의 homes.gd 가 이 이름으로 창과 문, 불, 연기를 다룹니다
HOMES = {"inn": (3480, 1500), "bakery": (2540, 1490), "smithy": SMITHY, "mill": (4400, 740), "west": (1000, 1450), "field": (900, 2430), "east": (5390, 2060), "hill": (5880, 1520), "south": (4180, 3200), "corner": (4960, 3140),
         "lamp_inn": (3560, 1900), "lamp_well": (4850, 1900), "lamp_green": (3870, 2600), "lamp_bridge": (2240, 1610), "lamp_street": (3000, 1590)}


def lit(much, **others):
    """맵 json 의 homes. 집의 창은 much, 이름을 적은 것은 그 값, 길의 등불과 대장간의 등은 꺼 둡니다(등불은 daylight.gd 가 켭니다)."""
    return {name: [*at, others.get(name, 0.0 if name.startswith("lamp") or name == "smithy" else much)] for name, at in HOMES.items()}


def chimneys():
    """맵 json 의 smoke. 집마다 굴뚝의 자리(village_homes.py 의 VENTS)를 맵의 자리로 옮깁니다."""
    table = json.loads((Path(__file__).parents[2] / "game/assets/props/props.json").read_text())
    out = [[*FORGE["chimney"], 1.5, "smithy"]]
    for name, at in HOMES.items():
        kind, _, _, flip = next(row for row in LANDMARKS if tuple(row[1:3]) == tuple(at))
        for x, y in village_homes.VENTS.get(kind, []):
            fx, fy = table[kind]["foot"]
            out.append([at[0] + (fx - x if flip else x - fx), at[1] + y - fy, 1.25 if name == "bakery" else 1.0, name])
    return out


SEEN = [(700, 0, 5600, 3400), (0, 0, 6200, 3400, 1)]      # 셋째 날 아침, 카메라가 물러나며 온 마을을 비춥니다
ALWAYS = tuple(PROPS)                                 # 마을의 물건은 멀리 있는 집까지 모두 게임의 물건입니다(창에 불을 켜야 하므로)
BANK = [(["rock_d", "rock_a", "rock_d", "bush_b"], 74, 0.62), (["flower_lavender_a", "flower_white_a", "fern_a", "flower_blue_a"], 60, 0.5)]
HEDGE = [(["oak_b", "cherry", "oak_b"], 320, 0.6, 0.12), (["bush_a", "bush_b", "rock_a", "rock_b", "bush_a"], 120, 0.75, 0.4), (["flower_white_a", "flower_pink_b", "flower_yellow_a", "flower_lavender_a"], 64, 0.6, 1)]
GROWTH = [
    (["pine_a", "pine_b", "oak_a"], 230, 0.95, 200, 0.03, "forest"), (["pine_b", "pine_c", "oak_b"], 170, 0.7, 170, 0.03, "forest"), (["cherry", "oak_b", "oak_a"], 460, 0.5, 190, 0.05, "meadow"),
    (["rock_a", "rock_b", "rock_d"], 380, 0.45, 60, 0.3, "forest meadow"), (["bush_a", "bush_b"], 260, 0.5, 60, 0.35, "forest meadow"),
]
DATA = {
    "start": [260, 1760], "face": [1, 0], "great": True, "guest": ["reed", 170, 1780], "fights": [], "items": [], "exits": [],
    "music": ["echoes_of_home", -6.5, 5.6], "breeze": [{"kind": "pollen", "in": [0, 0, W, H]}], "forge": FORGE,
    "hour": "gold", "homes": lit(0.6), "smoke": chimneys(), "cold": ["smithy"],      # 대장간의 굴뚝에서만 연기가 나지 않습니다(셋째 날 아침까지)
} | ARRIVAL
# 때마다 다른 것. 낮의 이야기는 village_story.py, 밤의 장면은 village_night.py 의 NIGHT, 셋째 날 아침은 village_morning.py 에 적습니다. 첫날의 이야기(town)는 다른 때에 따라가지 않습니다
INN = {"start": [3480, 1580], "face": [0, 1], "guest": ["reed", 3390, 1600], "town": None}
ALSO = {
    "village_day": INN | {"exits": [], "music": ["", 0.0, 0.0], "hour": "morning", "homes": lit(0.0)} | DAY,
    "village_night": {"exits": [], "music": FOLK, "hour": "night", "homes": lit(0.0), "start": [2960, 1750], "face": [-1, 0], "guest": ["reed", 3050, 1770], "town": None} | NIGHT,
    "village_morning": INN | {"exits": [], "music": FOLK, "hour": "dawn", "homes": lit(0.0), "cold": []} | MORNING,
}
BAKED = [("stairs_cliff", 4630, 1306)]


def sunny(land):
    """마을은 온통 햇살 받은 풀밭이고, 둘레의 숲만 0 입니다."""
    return np.ones(land.X.shape, np.float32)


def bloom(walk):
    """꽃이 피는 정도. 걸어 다니는 풀밭의 한가운데는 비우고 가장자리에 모아 피웁니다."""
    inside = cv2.distanceTransform(walk.astype(np.uint8), cv2.DIST_L2, 5)
    return 1 - 0.86 * smooth(inside, 30, 110)


def place(x, y, sun):
    """그 자리에 무엇이 자라는지."""
    if y < 700 and not 3500 < x < 5110 or x < 300 and y > 2560 or y > 3060 and x < 3300 or x > 5950 and y < 2600 or y > 3250 and x > 5200:
        return "forest"
    return "meadow"


if __name__ == "__main__":
    journey_ground.run(sys.modules[__name__])
