"""마을 뒷산의 숯가마(kiln)의 표입니다(기획서 4.7.4, 퀘스트 「열두 번째 칼」의 싸움). 땅을 그리는 방법은 journey_ground.py, 물건은 kiln_props.py 에 있습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/kiln.py <마을의 재료 폴더:여정의 재료 폴더:game/assets/props> game/assets/map [--plan <그림>] [--table]

남서쪽에서 올라와 지그재그로 세 층을 오릅니다. 층마다 숯가마와 싸움이 하나씩 있습니다.
    아랫마당(yard_a, 높이 0) → 동쪽 비탈 → 가운데 마당(yard_b, 150) → 서쪽 비탈(통나무가 굴러 내려가는 길) → 윗마당(yard_c, 300)
서쪽은 절벽이고, 그 너머로 해가 지는 골짜기와 마을의 불빛이 보입니다. 자리나 길을 고치면 --plan 부터 봅니다(몇 초).
싸움이나 대사만 고쳤으면 --table 로, 그려 둔 땅과 물건은 그대로 두고 kiln.json 만 다시 적습니다(1초).
좌표는 (x, 화면 y) 이고, 땅의 모양(TERRACES, SKY, RAMPS)만 (x, v) 입니다: 화면의 y = v - 높이.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import journey_ground
import kiln_props
from journey_ground import smooth

NAME = "kiln"
W, H, VH = 4100, 3120, 3700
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
    "start": (1330, 2940, 0, 270, 140), "low_w": (1680, 2780, 0, 290, 190), "yard_a": (2280, 2630, 0, 680, 330), "low_e": (2950, 2570, 0, 310, 210),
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
SKY = [(-300, -300), (1420, -300), (1395, 700), (1345, 1150), (1325, 1500), (1330, 2190), (1220, 2350), (1130, 2590), (1070, 2870), (1010, 3130), (940, 3370), (900, 3900), (-300, 3900)]
RAMPS = [("dirt", 270, [(3060, 2520, 0), (3060, 2020, 150)]), ("dirt", 290, [(1565, 1880, 150), (1565, 1285, 300)])]
TRAILS = [
    ((1180, 3260, 0), "start", 0), ("start", "low_w", 20), ("low_w", "yard_a", 20), ("yard_a", "low_e", 0), ("low_e", (3060, 2520, 0), 0),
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
    ("den_campfire", 2270, 2680, False), ("den_log_seat", 2110, 2705, False), ("den_log_seat", 2440, 2690, True), ("den_banner", 2620, 650, False), ("den_weapon_rack", 2090, 700, False), ("firewood", 2540, 2460, False),
    ("stump1", 1560, 2650, False), ("stump3", 2010, 2890, True), ("stump2", 2760, 2830, False), ("stump4", 1480, 1960, False), ("stump1", 2420, 2010, True), ("stump2", 3190, 1900, False), ("stump3", 1930, 1070, False), ("stump4", 2700, 1090, True), ("stump1", 3060, 1000, False),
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
START = {"start": [1330, 2945], "face": [1, -0.5], "guest": ["reed", 1240, 2990]}
FIGHTS = []
DATA = START | {
    "vista": {"at": [1500, 1600], "look": [1760, 1050]}, "breeze": [{"kind": "pollen", "in": [0, 0, W, H]}], "sky": "f0ae84", "great": True,
    "fights": FIGHTS, "items": [], "exits": [{"at": [1210, 3095], "near": 60, "to": "village_night"}], "music": ["skye_cuillin", -10.0, 8.0],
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


if __name__ == "__main__":
    if "--table" in sys.argv:
        table(sys.argv[2])
        sys.exit()
    if "--plan" not in sys.argv:
        journey_ground.KIT = [Path(one) for one in sys.argv[1].split(":")]
        ashen()
    journey_ground.run(sys.modules[__name__])
