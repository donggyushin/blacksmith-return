"""마을 뒷산의 숯가마(kiln)의 표입니다(기획서 4.7.4, 퀘스트 「열두 번째 칼」의 싸움). 땅을 그리는 방법은 journey_ground.py, 물건은 kiln_props.py 에 있습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/kiln.py <마을의 재료 폴더:여정의 재료 폴더:game/assets/props> game/assets/map [--plan <그림>] [--table]

남동쪽의 숲길로 들어와 서쪽 절벽을 따라 돌아 오르고, 거기서부터 지그재그로 세 층을 오릅니다. 층마다 숯가마와 싸움이 하나씩 있습니다.
    숲길(start → turn. 리드와 말을 나누며 걷는 길) → 아랫마당(yard_a, 높이 0) → 동쪽 비탈 → 가운데 마당(yard_b, 150) → 서쪽 비탈(통나무가 굴러 내려가는 길) → 윗마당(yard_c, 300)
서쪽은 절벽이고, 그 너머로 해가 지는 골짜기와 마을의 불빛이 보입니다. 자리나 길을 고치면 --plan 부터 봅니다(몇 초).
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
W, H, VH = 4100, 3720, 4300
REACH = ["start"]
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
    "start": (2560, 3480, 0, 230, 120), "turn": (1340, 3400, 0, 270, 160), "edge": (1330, 2940, 0, 270, 140), "low_w": (1680, 2780, 0, 290, 190), "yard_a": (2280, 2630, 0, 680, 330), "low_e": (2950, 2570, 0, 310, 210),
    "mid_e": (3010, 1810, 150, 340, 210), "yard_b": (2310, 1740, 150, 800, 370), "mid_w": (1600, 1800, 150, 280, 260),
    "top_w": (1680, 950, 300, 300, 170), "yard_c": (2380, 860, 300, 760, 350),
}
# 높은 땅: (높이, 가장자리 (x, v)). v 가 작은 쪽(북쪽)이 높습니다
TERRACES = [
    (150, [(1330, 2190), (1500, 2235), (1900, 2262), (2300, 2245), (2700, 2272), (3150, 2250), (3450, 2220), (4400, 2190), (4400, -200), (1340, -200), (1345, 900), (1325, 1500)]),
    (300, [(1345, 1255), (1500, 1270), (1700, 1280), (1735, 1490), (2000, 1530), (2400, 1512), (2800, 1535), (3300, 1500), (4400, 1480), (4400, -200), (1400, -200), (1390, 700)]),
    (440, [(1400, 790), (1700, 780), (2000, 760), (2400, 772), (2800, 755), (3180, 800), (3290, 1000), (3350, 1290), (4400, 1310), (4400, -200), (1400, -200)]),
]
# 절벽 너머: 이 안에서 높은 땅이 아닌 곳은 비어 있고, 그리로 해 지는 골짜기가 보입니다
SKY = [(-300, -300), (1420, -300), (1395, 700), (1345, 1150), (1325, 1500), (1330, 2190), (1220, 2350), (1130, 2590), (1070, 2870), (1010, 3130), (940, 3370), (925, 3700), (950, 4400), (-300, 4400)]
RAMPS = [("dirt", 270, [(3060, 2520, 0), (3060, 2020, 150)]), ("dirt", 290, [(1565, 1880, 150), (1565, 1285, 300)])]
TRAILS = [
    ((2960, 3560, 0), "start", 0), ("start", (1950, 3500, 0), 40), ((1950, 3500, 0), "turn", -40), ("turn", "edge", -30), ("edge", "low_w", 20), ("low_w", "yard_a", 20), ("yard_a", "low_e", 0), ("low_e", (3060, 2520, 0), 0),
    ((3060, 1870, 150), "mid_e", 0), ("mid_e", "yard_b", 60), ("yard_b", "mid_w", 60), ("mid_w", (1565, 1730, 150), 0), ((1565, 985, 300), "top_w", 0), ("top_w", "yard_c", 0),
]
CREEKS, LAKES, FORDS, FALLS = [], [], [], []

LANDMARKS = [
    # 아랫마당
    ("kiln", 2360, 2370, False), ("log_pile", 1930, 2400, False), ("log_pile", 2740, 2385, True), ("charcoal", 2620, 2450, False), ("cart", 1770, 2540, False), ("sack", 2100, 2440, False), ("barrel", 2900, 2420, False),
    # 가운데 마당: 가마 둘이 한가운데에 있어, 활 든 졸개가 그 뒤로 돌아다닙니다
    ("kiln_open", 1990, 1690, False), ("kiln", 2660, 1665, True), ("log_pile", 2320, 1460, False), ("charcoal", 2790, 1745, False), ("crates", 2930, 1560, False), ("barrel", 3030, 1580, False), ("log_pile", 1790, 1480, True),
    # 윗마당
    ("burner_hut", 2880, 740, False), ("kiln", 2330, 700, False), ("log_pile", 1960, 640, False), ("charcoal", 2590, 750, False), ("crates", 3110, 800, False),
    ("log_rope", 1565, 870, False),
    # 도적들이 소굴에서 들고 온 살림과, 숯을 굽느라 베어 낸 그루터기
    ("den_campfire", 2270, 2680, False), ("den_log_seat", 2110, 2705, False), ("den_log_seat", 2440, 2690, True), ("den_log_seat", 2208, 2570, False), ("den_banner", 2620, 650, False), ("den_weapon_rack", 2090, 700, False), ("firewood", 2540, 2460, False),
    ("stump1", 1560, 2650, False), ("stump3", 2010, 2890, True), ("stump2", 2760, 2830, False), ("stump4", 1480, 1960, False), ("stump1", 2420, 2010, True), ("stump2", 3190, 1900, False), ("stump3", 1930, 1070, False), ("stump4", 2700, 1090, True), ("stump1", 3060, 1000, False),
    # 올라오는 숲길
    ("stump2", 2240, 3350, False), ("stump1", 1700, 3260, True), ("stump4", 1180, 3200, False), ("firewood", 2090, 3370, False), ("log_pile", 1830, 3330, True), ("stump3", 2700, 3330, False),
]
# 검댕이 깔린 마당. 가마 앞에 크게, 그 둘레에 작게 번져 있습니다
SOOT = [(2350, 2490, 400, 130, 0), (1880, 2560, 90, 34, 0), (2800, 2520, 120, 40, 0), (1990, 1765, 310, 92, 150), (2670, 1745, 300, 96, 150), (2330, 1800, 90, 30, 150), (2340, 790, 370, 112, 300), (2860, 812, 220, 56, 300), (1950, 720, 120, 36, 300)]
PATCHES = {"t_soot": [blot(*one) for one in SOOT]}
SEEN = []
ALWAYS = ()
HEDGE = [(["bush_a", "bush_b", "rock_a", "rock_b", "bush_a"], 130, 0.7, 0.35), (["rock_d", "fern_a", "fern_b", "rock_d"], 90, 0.55, 0.8)]
# 저녁의 산이라 전나무가 빽빽하고, 벌목한 자리(마당 둘레)는 그루터기와 풀뿐입니다
GROWTH = [
    (["pine_a", "pine_b", "pine_a", "oak_a"], 220, 0.97, 210, 0.02, "forest"), (["pine_b", "pine_c", "pine_b"], 160, 0.8, 170, 0.03, "forest"), (["pine_c", "pine_d", "oak_b"], 260, 0.5, 150, 0.04, "meadow"),
    (["rock_a", "rock_b", "rock_d"], 330, 0.45, 60, 0.3, "forest meadow"), (["bush_a", "bush_b"], 220, 0.5, 60, 0.35, "forest meadow"), (["fern_a", "fern_b"], 150, 0.5, 26, 1, "forest"),
]
START = {"start": [2600, 3490], "face": [-1, 0], "guest": ["reed", 2690, 3520]}

# --- 싸움과 장면 ---------------------------------------------------------------
# 칼 든 졸개는 모두 열하나입니다(되찾는 칼이 열한 자루. world/kiln.gd 와 ui/tally.gd). 활 든 졸개가 넷이고, 아무도 죽지 않습니다(mate_strike).
# 층마다 어려운 까닭이 다릅니다: 1 셋이 둘러쌈, 2 양쪽에서 함께 덤비고(pincer) 활은 가마 뒤를 옮겨 다님(cover), 3 앞의 넷과 싸우는데 자던 셋이 뒤에서 올라옴(통나무를 굴려 막음)
# 그리고 층마다, 덤비는 차례와 상관없이 하나가 이따금 떨어진 자리에서 달려듭니다(rush. 그 사이의 초)
# 봇으로 잰 값(칼로 40판씩, 2026-12-29. tests/kiln.gd 의 measure): 세 싸움에서 잃는 체력은 예고를 다 읽는 봇이 0 이나 1, 셋에 하나를 놓치는 봇(--slip=0.35)이 혼자 61, 리드를 부르면 40,
# 열에 일곱을 놓치는 봇(0.7)이 혼자 105, 리드를 부르면 61 입니다. 대검으로는 24 와 22(0.35). 같은 봇이 큰 공터의 첫 싸움에서는 6(0.35)과 16(0.7), 돌아온 공터의 보초 넷에게는 0 을 잃습니다
MATE = {"mate_strike": True}
TOUGH = {"hp": 78}
SEATS = [(2110, 2711), (2440, 2696), (2208, 2576)]
HEAR = {
    "act": "hear", "from": SEATS[0], "near": 430, "sit": [[1, 0], [-1, 0], [0, 1]],
    "pot": [2338, 2590], "look": [2140, 2640], "front": [2180, 2630], "hero": [1985, 2742], "mate": [1893, 2716], "out": [3060, 2280],
    # [누가, 말, 말하기 전에 일어나는 일(step 앞으로 나섬, up 모두 일어남, you 리드가 그 졸개를 봄)]
    "talk": [
        ["a", "두목이 없으니까 참 편하다. 그치?"], ["b", "밥도 없잖아."], ["a", "숯은 많아."], ["b", "숯을 먹냐?"],
        ["pot", "조용! 오늘은 내가 두목이야! 어제는 너였고!"], ["pot", "내일 저 마을을 한 번 더 턴다. 칼은 아직 잘 드니까."],
        ["hero", "그 칼, 돌려줘.", "step"], ["b", "으악! 대검 꼬마다!", "up"], ["a", "리, 리드? 네가 왜 그쪽에 서 있어!"], ["reed", "퇴직했어.", "you"], ["a", "……그게 돼?!"],
    ],
    "flee": "막아! 두목은 원래 맨 뒤에 있는 거야!",      # 초안. 대본에 없던 말입니다
}
TRAP = {
    "act": "trap", "from": [1565, 985], "near": 150, "hero": [1702, 948], "mate": [1800, 992], "boss": [2140, 850], "den": [1960, 1690], "look": [1700, 930],
    "shout": "지금이다! 뒤에서 덮쳐!", "wake": ["하나!", "둘!", "……셋. 졸려."], "nudge": "저 끈만 끊으면…….",
}
FIGHTS = [
    MATE | {"name": "camp", "enemies": [["sword", *at, TOUGH] for at in SEATS], "wake_near": 400, "retry": [1640, 2806], "pincer": 0.3, "rush": 2.8, "scene": HEAR, "music": ["juggernaut", -9.0, 6.0]},
    MATE | {
        "name": "yard", "wake_near": 480, "retry": [3060, 1890], "pincer": 0.5, "rush": 2.4, "music": ["juggernaut", -9.0, 6.0],
        "enemies": [
            ["sword", 2520, 1836, TOUGH], ["sword", 2400, 1866, TOUGH], ["sword", 2262, 1880, TOUGH],
            ["bow", 2335, 1760, {"cover": [[2330, 1570], [2335, 1760], [2410, 1830], [2900, 1660], [2250, 1630]]}],
            ["bow", 1860, 1830, {"cover": [[1720, 1650], [2000, 1830], [1700, 1880], [2250, 1630], [1860, 1830]]}],
        ],
        "lines": [[0, "두목이 막으랬어!", 0.1], [3, "오늘 두목이 누군데?", 1.7]],
    },
    MATE | {
        "name": "top", "wake_y": 1040, "retry": [1565, 1136], "pincer": 0.5, "rush": 2.4, "scene": TRAP, "music": ["juggernaut", -9.0, 6.0],
        "enemies": [
            ["sword", 2410, 842, {"pot": True}], ["sword", 2560, 866, TOUGH],
            ["bow", 2720, 862, {"cover": [[2720, 862], [2640, 1030], [2950, 922], [2330, 1040]]}], ["bow", 2060, 782, {"cover": [[2060, 782], [1960, 980], [2330, 1040], [2640, 1030]]}],
            ["sword", 1990, 1772, TOUGH | {"nap": True}], ["sword", 1950, 1776, TOUGH | {"nap": True}], ["sword", 2030, 1776, TOUGH | {"nap": True}],
        ],
    },
]
# 항복한 열다섯이 앉는 자리. 맨 앞이 냄비를 쓴 두목이고, 그다음이 첫 싸움의 셋입니다
BOWED = [[2330, 914]] + [[x, 866] for x in (2146, 2268, 2392, 2514)] + [[x, 818] for x in (2084, 2207, 2330, 2453, 2576)] + [[x, 772] for x in (2022, 2146, 2268, 2392, 2500)]
WON = {
    "seats": BOWED, "hero": [2214, 1016], "mate": [2448, 1016], "bundle": [2330, 988], "pot": [74, 24],
    # [누가, 말, 말하기 전에 일어나는 일(doff 냄비를 벗음, hug 꾸러미를 안고 세어 봄, aside 리드가 눈길을 돌림, go 먼저 내려감)]
    "talk": [
        ["pot", "항복! 두목 그만할래! 내일 할 녀석도 그만한대!", "doff"], ["reed", "잘됐네. 저 마을에 숯 굽는 사람이 없다던데."], ["bandit", "……우리 숯 굽는 법 모르는데?"],
        ["reed", "나도 장부 쓰는 법 몰랐어. 배우면 돼."], ["hero", "열한 자루네. 열두 자루라고 하셨는데.", "hug"], ["reed", "……열한 자루면 많이 찾았지. 한 자루쯤 빌 수도 있어.", "aside"], ["reed", "어두워진다. 가자.", "go"],
    ],
    "path": [[1720, 965, 0], [1540, 1010, 1], [1535, 1690, 0], [1545, 1846, 1]], "away": 1990,
    "chatter": [["b", "저 통나무, 우리가 온종일 쌓은 건데……."], ["pot", "다시 쌓으면 되지. 숯 구우려면."]],      # 초안. 통나무를 굴렸을 때만 등 뒤에서 들립니다
}
KILN = {
    "logs": {"pile": "log_rope", "down": [1565, 2062]}, "den": [1990, 1738], "snore": "드르렁…….", "mumble": "으응……. 오 분만…….",
    "lanes": [[[1645, 1806], [1500, 1735], [1500, 965]], [[1665, 1792], [1565, 1715], [1565, 958]], [[1690, 1778], [1630, 1735], [1632, 972]]],
    "nag": "끈! 저 끈을 베!", "foul": "그건 반칙이지!", "gain": "한 번에 %s! 남는 장사네.",
    "sky": [["f7c79c", 0.0, 0.8], ["f5b78e", 0.08, 1.0], ["efa588", 0.2, 0.9], ["d9949c", 0.34, 0.45], ["8a7cba", 1.0, 0.0]],      # 싸움이 넘어갈 때마다의 하늘빛, 밤이 된 정도, 서쪽에서 드는 햇살. 끝의 것은 비탈을 다 내려갔을 때입니다
    "after": WON,
}
# 길에서 나누는 말. 차례의 번호가 저장되므로 새 말은 늘 맨 끝에 더합니다
REMARKS = [
    {"at": [2600, 3490], "near": 700, "say": [["hero", "리드도 도적이었는데, 도적이랑 싸워도 괜찮아?"], ["guest", "퇴직금 받으러 가는 거야."]]},
    {"after": 0, "say": [["hero", "왜 칼은 안 뽑아?"], ["guest", "뽑으면 갈아야 하잖아. 귀찮게."]]},
    {"at": [1990, 1800], "near": 330, "after": 1, "say": [["hero", "……이 가마, 코를 고는데?"], ["guest", "숯이 피곤한가 보지. 가자."]]},      # 초안
]
SMOKE = "8d8796"


def vent(name, x, y, flip, size):
    dx, dy = kiln_props.CHIMNEY[name]
    return [x + (-dx if flip else dx), y + dy, size, name, SMOKE]


DATA = START | {
    "vista": {"at": [1500, 1850], "look": [1760, 1050]}, "breeze": [{"kind": "pollen", "in": [0, 0, W, H]}], "sky": KILN["sky"][0][0], "great": True,
    "fights": FIGHTS, "kiln": KILN, "remarks": REMARKS, "campfires": [[2270, 2684, 0.4]],
    "smoke": [vent("kiln", 2360, 2370, False, 1.9), vent("kiln", 2660, 1665, True, 1.9), vent("kiln", 2330, 700, False, 1.9), vent("burner_hut", 2880, 740, False, 1.1)],
    "items": [["potion", 2890, 2560], ["potion", 3130, 1690], ["potion", 1470, 1840]],
    "exits": [{"at": [1565, 1850], "near": 90, "to": "village_night"}], "music": ["skye_cuillin", -10.0, 8.0],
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
