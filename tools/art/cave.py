"""동굴 안의 바닥과 벽을 그립니다. 바닥의 모양(ROOMS)에서 북쪽 벽은 바위 면으로 세우고, 나머지 바위는 어둠에 묻습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/cave.py <그림 폴더> <내보낼 폴더> [--plan]

땅과 벽은 cave_ground.py 가 그립니다. --plan 은 배치 그림(cave_plan.png)과 난이도를 함께 냅니다.

들키지 않고 지나갈 길이 있는지도 여기서 찾습니다(sneak_plan.py 의 ghost). 없으면 오류로 끝나므로, 보초나 장애물을 옮긴 뒤에는 늘 다시 돌립니다.
나오는 것: cave.png(땅과 벽. 어둠과 불빛은 게임이 입힘), cave_walk.png(걸을 자리), cave.json(물건, 불, 졸개의 자리).
우두머리를 가둔 뒤 이 방을 거꾸로 지나 나가는 길(아래의 BACK)도 여기서 만듭니다: cave_back_walk.png, cave_back.json. 땅 그림은 cave.png 를 함께 씁니다.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from cave_ground import paint, smooth  # noqa: E402
from sneak_plan import RADIUS, STEP, Plan, save_half  # noqa: E402

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H = 3000, 2300
# 바닥: 다각형들을 합친 모양입니다. 화면 자리로 적습니다
ROOMS = [
    [(330, 1950), (560, 1950), (575, 2140), (570, 2360), (320, 2360), (335, 2140)],                      # 입구에서 들어오는 길
    [(130, 1650), (260, 1440), (520, 1340), (820, 1330), (1060, 1420), (1130, 1620), (1060, 1850), (820, 1990), (420, 2010), (200, 1880)],   # 첫 굴
    [(1000, 1500), (1400, 1480), (1400, 1720), (1000, 1740)],
    [(1300, 1420), (1480, 1300), (1850, 1270), (2260, 1300), (2500, 1450), (2560, 1680), (2430, 1900), (2050, 1990), (1620, 1960), (1370, 1820)],   # 가운데 굴
    [(2120, 1360), (2130, 900), (2380, 900), (2370, 1360)],
    [(960, 560), (1200, 470), (1700, 440), (2250, 460), (2560, 560), (2640, 760), (2500, 940), (2100, 1000), (1500, 990), (1100, 930), (930, 760)],   # 안쪽 굴
    [(900, 760), (860, 560), (840, 300), (850, -60), (1070, -60), (1070, 300), (1120, 640)],             # 더 깊은 곳으로 가는 길
]
BRAZIERS = [[640, 1430], [250, 1800], [1720, 1370], [2440, 1620], [1500, 1850], [2380, 620], [1650, 530], [1130, 620]]
# 보초: [종류, x, y, 무리, 두리번거리는 차례 [[볼 쪽(도. 0 오른쪽, 90 아래, 180 왼쪽, 270 위), 머무는 초], ...]]
GUARDS = [
    ["sword", 640, 1610, 0, [[180, 1.6], [90, 1.8], [0, 1.4], [90, 1.0]]],
    ["sword", 980, 1650, 0, [[180, 2.0], [270, 1.4], [180, 1.2], [90, 1.4]]],
    ["sword", 1700, 1480, 1, [[180, 1.8], [90, 1.8], [0, 1.4], [90, 1.2]]],
    ["sword", 2060, 1760, 1, [[180, 1.8], [270, 1.8], [0, 1.4], [270, 1.2]]],
    ["sword", 2250, 1420, 1, [[90, 1.8], [180, 2.0], [90, 1.0], [0, 1.2]]],
    ["sword", 2220, 720, 2, [[90, 2.0], [0, 1.4], [90, 1.2], [180, 1.6]]],
    ["sword", 1760, 780, 2, [[0, 1.8], [270, 1.6], [180, 1.6], [90, 1.6]]],
    ["sword", 1260, 700, 2, [[0, 2.0], [90, 1.6], [0, 1.2], [270, 1.4]]],
]
CAMPS = [[450, 2150], [1210, 1610], [2250, 1150]]
# 뒤에 숨을 수 있는 큰 물건 [그림, x, y, 뒤집기, 밝기]. 시야를 막습니다
COVERS = [
    ["boulder1", 480, 1760, False, 1], ["pillar1", 610, 1870, False, 1], ["crates_big", 900, 1800, False, 1], ["pillar2", 850, 1530, True, 1], ["cart", 400, 1560, False, 1],
    ["pillar1", 1430, 1620, False, 1], ["crates_big", 1560, 1740, True, 1], ["boulder2", 1830, 1690, False, 1], ["pillar2", 1960, 1560, False, 1],
    ["cart", 1900, 1890, True, 1], ["boulder1", 2290, 1530, True, 1], ["pillar1", 2030, 1400, True, 1],
    ["pillar2", 2370, 860, False, 1], ["boulder2", 2010, 870, True, 1], ["crates_big", 2000, 610, False, 1], ["pillar1", 1880, 930, False, 1], ["cart", 1620, 690, False, 1],
    ["boulder1", 1520, 880, False, 1], ["pillar2", 1440, 590, True, 1], ["crates_big", 1180, 850, True, 1],
]
X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
image, walk = paint(ART, (W, H), ROOMS)
# 북동쪽 길은 안으로 들어갈수록 어둠에 잠깁니다
deep = (X < 1250) & (Y < 400)
image = np.where(deep[..., None], image * (0.10 + 0.90 * smooth(Y, 40, 330))[..., None], image)

PROPS = COVERS + [["rock1", 300, 1690, False, 1], ["rock3", 1010, 1720, True, 1], ["rock2", 1350, 1780, False, 1], ["rock4", 2480, 1760, False, 1], ["rock3", 2180, 1930, False, 1],
                  ["rock1", 1560, 1420, True, 1], ["rock2", 2560, 720, False, 1], ["rock4", 1060, 870, True, 1], ["stalagmite1", 210, 1610, False, 1], ["stalagmite2", 1085, 1520, False, 1],
                  ["stalagmite1", 2520, 1560, True, 1], ["stalagmite2", 2470, 850, True, 1], ["stalagmite1", 1330, 540, False, 1], ["barrel", 830, 1430, False, 1], ["crates", 720, 1390, False, 1],
                  ["bedroll", 1840, 1350, False, 1], ["barrel", 2300, 540, True, 1], ["bedroll", 1800, 520, True, 1], ["crates", 2120, 520, False, 1]]
ITEMS = [["potion", 230, 1720], ["potion", 2470, 1500], ["potion", 2540, 640]]
EXITS = [{"at": [950, 162], "near": 40, "to": "den"}]      # 가장 깊은 곳의 큰 공터(den.py)
# 말하며 막는 자리(fight.gd 의 _mind_edges). 산속에서 들어온 남쪽 끝은 바닥이 그대로 이어져 보여, 말없이 멈추면 걸을 수 있는 길과 구별되지 않습니다.
# edge 는 넘지 못하는 원 [x, y, 반지름]. 길을 가로지르는 곧은 줄이 되게 아주 크게 적었고, 길의 끝보다 2px 바깥이라 걸을 자리는 그대로입니다. alone 은 혼자일 때의 혼잣말입니다(초안)
BARRED = [{"edge": [440, 4250, 2000], "alone": "(여기까지 와서 돌아갈 순 없지.)"}]
FIGHTS = [{"name": "watch", "sneak": True, "enemies": GUARDS, "retry": CAMPS[0]}]

# --- 들키지 않고 지나갈 길(sneak_plan.py) -----------------------------------------
GOAL = (950, 210)
plan = Plan(walk, COVERS, BRAZIERS, PROPS[len(COVERS):], GUARDS)
rush = plan.ghost((450, 2170), GOAL, blind=True)[0]
route, stuck = plan.ghost((450, 2170), GOAL)
if "--plan" in sys.argv:                               # 배치를 고칠 때 보는 그림
    save_half(plan.picture(route, stuck), OUT / "cave_plan.png")
if route is None:
    sys.exit("들키지 않고 지나갈 길이 없습니다. 보초나 장애물을 옮기십시오")
print(f"들키지 않는 길: {len(route) * STEP:.1f}초")
if "--plan" in sys.argv:                               # 난이도: 굴마다
    for name, a, b in [("첫 굴", (450, 2170), (1210, 1610)), ("가운데 굴", (1210, 1610), (2250, 1150)), ("안쪽 굴", (2250, 1150), GOAL)]:
        plan.measure(name, a, b)
Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(OUT / "cave.png", compress_level=6)
Image.fromarray((cv2.resize(walk, (W // 4, H // 4), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8) * 255).save(OUT / "cave_walk.png", optimize=True)
# lamps: 불꽃 없이 비추기만 하는 빛 [x, y, 폭, 세기, 색]. 굴 입구로 드는 저녁빛입니다
json.dump({"picture": "cave.png", "walk": "cave_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": [450, 2170], "zones": {},
           "braziers": BRAZIERS, "lamps": [[450, 2320, 900, 0.8, "e8b8c8"]], "music": ["drums_of_the_deep", -1.0, 8.0], "exits": EXITS, "barred": BARRED, "camps": CAMPS, "ghost": route, "rush": rush, "fights": FIGHTS, "items": ITEMS, "props": [["cave_" + row[0], *row[1:]] for row in PROPS]},
          open(OUT / "cave.json", "w"), ensure_ascii=False, separators=(",", ":"))
spots = {"start": (450, 2170), "goal": GOAL, **{f"guard{i}": g[1:3] for i, g in enumerate(GUARDS)}, **{f"item{i}": g[1:3] for i, g in enumerate(ITEMS)}}
print("걸을 자리", {k: int(walk[y, x]) for k, (x, y) in spots.items()})

# --- 나가는 길(cave_back) ---------------------------------------------------------
# 우두머리를 가둔 뒤 두 사람이 북쪽 길로 들어와 입구로 나갑니다(기획서 4.7). 졸개들은 모두 달아났고, 쫓아오지 못하게 굴 입구를 나무로 막아 놓았습니다.
# 바위와 기둥은 그대로 있고, 짐수레와 큰 상자 더미는 입구를 막는 데 썼으므로 이 방에 없습니다
ROCKS = [p for p in PROPS if p[0].rstrip("0123456789") in ("boulder", "pillar", "rock", "stalagmite")]
BACK = {
    "start": [950, 250], "reed": [1010, 222],
    # 곧장 달려 나가는 길 [x, y]. 시험(game/tests/way_out.gd)이 이 길을 달려 걸리는 시간을 잽니다
    "route": [[950, 250], [985, 640], [1240, 760], [1700, 770], [2110, 790], [2250, 930], [2250, 1330], [2120, 1480], [1900, 1480], [1600, 1535], [1430, 1540], [1100, 1625], [935, 1655], [760, 1900], [610, 1935], [470, 1960], [452, 2040]],
    "braziers": [BRAZIERS[i] for i in (0, 1, 2, 3, 4, 5, 7)],
    # 황급히 달아난 흔적: 쓰러진 통, 버리고 간 궤짝과 이부자리, 먹다 만 상, 더미를 쌓고 남은 통나무
    "traces": [
        ["cave_bedroll", 1015, 470, False, 1], ["den_loot", 1330, 690, False, 1], ["exit_barrel_down", 1180, 850, False, 1], ["cave_bedroll", 1700, 560, True, 1], ["cave_barrel", 2300, 540, True, 1],
        ["exit_barrel_down", 2170, 640, True, 1], ["cave_crates", 2120, 520, False, 1], ["cave_crates", 2330, 1140, True, 1], ["exit_barrel_down", 2160, 1230, False, 1],
        ["cave_bedroll", 1840, 1372, False, 1], ["den_table", 2270, 1735, False, 1], ["den_log_seat", 2160, 1765, False, 1], ["den_log_seat", 2385, 1700, True, 1], ["den_weapon_rack", 2040, 1850, False, 1],
        ["cave_bedroll", 1560, 1700, False, 1], ["exit_barrel_down", 730, 1425, True, 1], ["cave_crates", 960, 1845, True, 1], ["den_log_seat", 640, 1560, False, 1],
        ["den_log_seat", 770, 1975, False, 1], ["den_log_seat", 400, 1905, True, 1], ["exit_barrel_down", 350, 1830, False, 1],
    ],
    # 입구를 막은 더미(scripts/world/barricade.gd). at 은 밑변의 가운데, wide·deep 은 막는 자리의 너비와 북쪽으로의 깊이, gap 은 타고 난 뒤 트이는 너비입니다.
    # sight 는 더미를 처음 보고 나누는 말, hint 는 불 없이 베기만 할 때 동행이 귀띔하는 말(모두 초안)이고, light 는 무너진 뒤 바깥에서 드는 빛 [x, y, 폭, 세기, 색](동트기 전의 푸른 빛. 제안)입니다
    "barricade": {
        "at": [452, 2150], "wide": 260, "deep": 80, "gap": 110, "whole": "exit_barricade", "burnt": "exit_barricade_burnt",
        "sight": [["reed", "부하들이 도망가면서 입구를 막아 놨네."], ["hero", "우리가 쫓아갈까 봐?"], ["reed", "아니, 그 양반이 쫓아올까 봐."]],
        "hint": "그걸 다 베려면 해 뜨겠다. 태우는 게 빠르지 않아?", "light": [450, 2330, 1700, 1.6, "cddcff"],
        "music": ["world_op2", -12.0, 8.0]},      # 무너지는 순간부터 시작 화면의 주제곡이 돌아옵니다
}
# 트인 입구. 길의 너비를 덮게 늘어놓습니다. to 에 다음 맵의 이름을 적으면 이어지고, 비어 있으면 만드는 중이라는 한 줄이 나옵니다(passage.gd)
OUT_TO = "mountain_back"
GATES = [{"at": [x, 2228], "near": 42, "to": OUT_TO} for x in (380, 420, 460, 500, 540)]

back = walk.copy()
back[(X < 1250) & (Y < 200)] = 0                       # 공터로는 돌아가지 않습니다
pile = BACK["barricade"]
shut, burnt = back.copy(), back.copy()                 # 더미가 막은 동안과, 타고 난 뒤의 걸을 자리
box = (abs(X - pile["at"][0]) <= pile["wide"] / 2) & (Y > pile["at"][1] - pile["deep"]) & (Y <= pile["at"][1])
shut[box] = 0
burnt[box & (abs(X - pile["at"][0]) > pile["gap"] / 2 - 14)] = 0


def joined(ground, a, b):
    marks = cv2.connectedComponents((ground > 0).astype(np.uint8))[1]
    return marks[a[1], a[0]] == marks[b[1], b[0]] != 0


big = [p for p in ROCKS if p[0] in RADIUS]
small = [p for p in ROCKS if p not in big] + [p for p in BACK["traces"] if p[0] not in ("cave_bedroll", "den_log_seat")]      # 이부자리와 통나무는 넘어갑니다
plan = Plan(back, big, BACK["braziers"], small, [], margin=12)
wrong = [f"나가는 길의 {name} {BACK[name]} 이 {hit} 에 닿습니다" for name in ("start", "reed") if (hit := plan.touches(BACK[name]))]
wrong += [w.replace("리드의", "나가는") for w in plan.trip(BACK["route"])]
if joined(shut, BACK["start"], GATES[2]["at"]):
    wrong.append("더미 옆으로 새는 길이 있습니다. barricade 의 wide 나 at 을 고치십시오")
if not joined(burnt, BACK["start"], GATES[2]["at"]):
    wrong.append("더미가 타도 나갈 수 없습니다")
if wrong:
    sys.exit("\n".join(wrong))
print(f"나가는 길: 곧장 달리면 {sum(np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(BACK['route'], BACK['route'][1:])) / 300:.1f}초")
Image.fromarray((cv2.resize(back, (W // 4, H // 4), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8) * 255).save(OUT / "cave_back_walk.png", optimize=True)
# 더미가 무너지기 전까지는 이 방의 곡을 낮춰 틉니다
json.dump({"picture": "cave.png", "walk": "cave_back_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": BACK["start"], "zones": {}, "great": True, "guest": ["reed", *BACK["reed"]],
           "braziers": BACK["braziers"], "music": ["drums_of_the_deep", -9.0, 8.0], "route": BACK["route"], "barricade": pile, "exits": GATES, "fights": [], "items": [],
           "props": [["cave_" + p[0], *p[1:]] for p in ROCKS] + BACK["traces"]},
          open(OUT / "cave_back.json", "w"), ensure_ascii=False, separators=(",", ":"))
