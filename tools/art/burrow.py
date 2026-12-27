"""감옥에서 공터로 가는 짧은 굴을 그립니다(기획서 4.7 의 4번). 주인공은 맨손으로 숨어 가고, 리드는 보초 앞을 태연히 앞장서 걷습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/burrow.py <굴의 그림 폴더> <내보낼 폴더> [--plan]

땅과 벽은 cave_ground.py 가 그리고, 길 찾기와 난이도는 첫 방(cave.py)과 같이 sneak_plan.py 가 맡습니다. --plan 은 배치 그림(burrow_plan.png)과 난이도를 함께 냅니다.
동쪽 어귀로 들어와 서쪽 끝으로 나갑니다. 자리는 모두 이 파일의 표에서 고칩니다. 들키지 않는 길이 없거나, 시작하는 자리가 보초에게 보이거나,
리드의 길(LEAD)이 무엇에 닿으면 오류로 끝나고 아무것도 내보내지 않습니다.
나오는 것: burrow.png, burrow_walk.png, burrow.json.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from cave_ground import paint, smooth  # noqa: E402
from sneak_plan import SQUASH, STEP, Plan, save_half  # noqa: E402

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H = 2400, 1500
ROOMS = [
    [(2460, 390), (2460, 610), (2150, 625), (2110, 700), (2125, 960), (1880, 960), (1870, 560), (1960, 420), (2140, 385)],     # 동쪽 어귀에서 꺾여 내려가는 길
    [(1290, 980), (1420, 890), (1700, 860), (2080, 890), (2170, 1050), (2110, 1260), (1880, 1370), (1540, 1375), (1330, 1270)],   # 아래 방
    [(1080, 700), (1390, 700), (1430, 960), (1480, 1130), (1310, 1200), (1190, 1090), (1110, 960)],                                          # 두 방을 잇는 비탈
    [(400, 520), (540, 390), (860, 345), (1190, 380), (1360, 520), (1350, 740), (1100, 810), (700, 800), (450, 760)],             # 위 방
    [(330, 700), (600, 720), (600, 1000), (520, 1210), (260, 1260), (-60, 1260), (-60, 1060), (250, 1045), (325, 960)],           # 서쪽 끝으로 내려가는 길
]
START = [2240, 505]                                   # 주인공이 나타나는 자리. 들켜서 다시 할 때도 여기입니다
REED = [2130, 510]                                    # 앞에 선 리드
GOAL = (150, 1150)                                    # 서쪽 끝. T자 굴의 동쪽 팔로 이어집니다
EXITS = [{"at": [105, y], "near": 42, "to": "fork"} for y in (1075, 1125, 1175, 1225)]     # 길의 폭을 덮게 세로로 늘어놓음. T자 굴은 fork.py
REST = (1270, 1030)                                   # 두 방 사이의 비탈. 아무도 보지 않아 난이도를 여기서 나눠 잽니다
BRAZIERS = [[2060, 960], [1510, 925], [1000, 400], [500, 540]]
# 보초: [종류, x, y, 무리, 두리번거리는 차례 [[볼 쪽(도. 0 오른쪽, 90 아래, 180 왼쪽, 270 위), 머무는 초], ...]]
GUARDS = [
    ["sword", 1840, 1080, 0, [[290, 2.0], [180, 1.6], [290, 1.2], [0, 1.4]]],
    ["sword", 1440, 1150, 0, [[0, 2.0], [90, 1.4], [0, 1.2], [290, 1.6]]],
    ["sword", 1080, 560, 1, [[60, 2.0], [180, 1.6], [90, 1.2], [0, 1.4]]],
    ["sword", 640, 640, 1, [[0, 2.0], [90, 1.6], [0, 1.2], [270, 1.4]]],
]
# 뒤에 숨을 수 있는 큰 물건 [그림, x, y, 뒤집기, 밝기]. 시야를 막습니다
COVERS = [
    ["pillar1", 1950, 760, False, 1], ["crates_big", 1990, 1180, False, 1], ["boulder1", 1680, 1230, False, 1], ["pillar2", 1620, 1060, True, 1],
    ["boulder2", 1345, 890, True, 1], ["pillar1", 1240, 620, True, 1], ["cart", 880, 690, False, 1], ["pillar2", 840, 500, False, 1], ["crates_big", 430, 800, True, 1],
]
# 그 밖의 소품 [그림, x, y, 뒤집기, 밝기]
OTHERS = [
    ["cave_rock1", 2070, 425, False, 1], ["cave_stalagmite1", 1920, 500, False, 1], ["cave_barrel", 1690, 910, False, 1], ["cave_crates", 1800, 910, True, 1],
    ["cave_rock3", 1560, 1330, False, 1], ["cave_stalagmite2", 2110, 1080, True, 1], ["den_weapon_rack", 680, 440, False, 1], ["cave_bedroll", 1215, 415, False, 1],
    ["cave_rock2", 700, 780, True, 1], ["cave_stalagmite1", 400, 1000, True, 1], ["cave_rock4", 330, 1220, False, 1],
]
# 리드가 앞장서 걷는 길 [x, y, 멈춤]. 멈춤이 1 이면 주인공이 가까이 올 때까지 기다립니다. 점과 점 사이는 곧은 선입니다
LEAD = [[2030, 590, 0], [2030, 860, 1], [1915, 1000, 0], [1915, 1090, 0], [1885, 1190, 0], [1830, 1290, 1], [1780, 1130, 0], [1540, 1130, 0], [1400, 1050, 0], [1280, 1010, 1],
        [1200, 890, 0], [1160, 720, 0], [1152, 560, 0], [1130, 490, 0], [1040, 475, 1], [940, 560, 0], [710, 565, 0], [600, 555, 0], [565, 690, 0], [550, 880, 1], [440, 1120, 0], [210, 1150, 1]]

# 들켰을 때 리드가 둘러대는 말. 한 묶음이 한 번이고, 묶음의 수가 통하는 횟수입니다. [누가(guard 보초, guest 리드), 말, 초]
# 문장과 횟수는 초안입니다(기획서 4.7 의 4번). 갈수록 궁색해집니다
EXCUSES = [
    [["guard", "거기, 그놈! 갇혀 있던 놈 아니냐?", 1.6], ["guest", "우두머리가 불러서 제가 옮기는 중입니다.", 2.0], ["guard", "……그래? 얼른 데려가.", 1.4]],
    [["guard", "어이, 그놈이 왜 여기 있어?", 1.5], ["guest", "그게…… 길을 잃었습니다. 둘이서요.", 2.0], ["guard", "……길치가 둘이군. 빨리 꺼져.", 1.5]],
]
BUSTED = "너 아까도 그랬잖아!"                          # 변명이 바닥난 뒤에 들키면 보초가 하는 말

image, walk = paint(ART, (W, H), ROOMS)
X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
# 두 끝은 안으로 들어갈수록 어둠에 잠깁니다. 서쪽 끝은 T자 굴로 이어집니다
west, east = (X < 330) & (Y > 780), X > W - 160
image = np.where(west[..., None], image * (0.06 + 0.94 * smooth(X, 40, 320))[..., None], image)
image = np.where(east[..., None], image * (0.06 + 0.94 * smooth(W - X, 10, 160))[..., None], image)
walk[(X < 100) | (X > W - 70)] = 0

plan = Plan(walk, COVERS, BRAZIERS, OTHERS, GUARDS, margin=12)      # 벽에 붙어 걷다 턱에 걸리지 않게 물립니다
rush = plan.ghost(START, GOAL, blind=True)[0]
route, stuck = plan.ghost(START, GOAL)
if "--plan" in sys.argv:                               # 배치를 고칠 때 보는 그림. 파란 바닥은 아무도 보지 않는 자리, 하늘색은 리드의 길, 큰 동그라미는 리드가 기다리는 자리입니다
    see = plan.picture(route, stuck)
    calm = plan.free & ~np.logical_or.reduce(plan.swept())
    calm = cv2.resize(calm.astype(np.uint8), (W, H), interpolation=cv2.INTER_NEAREST)[..., None] > 0
    see = np.where(calm & (see == 90).all(-1, keepdims=True), np.uint8([50, 80, 150]), see).copy()
    for _, x, y, *_ in OTHERS:
        cv2.circle(see, (x, y), 22, (120, 120, 150), -1)
    for x, y in BRAZIERS:
        cv2.circle(see, (x, y), 30, (255, 140, 40), -1)
    cv2.polylines(see, [np.array([REED] + [p[:2] for p in LEAD], np.int32)], False, (90, 200, 255), 4)
    for x, y, wait in LEAD:
        cv2.circle(see, (x, y), 20 if wait else 7, (90, 200, 255), 4)
    cv2.circle(see, START, 20, (255, 255, 255), 4)
    save_half(see, OUT / "burrow_plan.png")

# --- 검사 ----------------------------------------------------------------------
wrong = []
if route is None or rush is None:
    wrong.append("들키지 않고 지나갈 길이 없습니다. 보초나 장애물을 옮기십시오")
for name, spot in [("START", START), ("REED", REED), ("GOAL", GOAL)]:
    if plan.touches(spot):
        wrong.append(f"{name} {spot} 이 {plan.touches(spot)} 에 닿습니다")
for turn in np.radians(np.arange(0, 360, 45)):          # 나타난 자리에서 조금 움직여도 보이지 않아야 합니다
    seen = plan.watched((START[0] + 60 * np.cos(turn), START[1] + 46 * np.sin(turn)))
    if seen:
        wrong.append(f"시작하는 자리가 보초 {seen} 에게 보입니다")
        break
wrong += plan.trip([REED] + LEAD)
for y in np.where(walk[:, 101])[0]:                     # 위아래 어느 벽에 붙어 걸어도 넘어가야 합니다
    if all(np.hypot(101 - e["at"][0], (y - e["at"][1]) / SQUASH) >= e["near"] for e in EXITS):
        wrong.append(f"서쪽 끝의 y {y} 에서는 다음 굴로 넘어가지 못합니다")
        break
if wrong:
    sys.exit("\n".join(wrong))

print(f"들키지 않는 길: {len(route) * STEP:.1f}초, 그냥 뛰면 {len(rush) * STEP:.1f}초")
if "--plan" in sys.argv:
    plan.measure("굴 전체", START, GOAL)
    plan.measure("아래 방", START, REST)
    plan.measure("위 방", REST, GOAL)
Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(OUT / "burrow.png", compress_level=6)
Image.fromarray((cv2.resize(walk, (W // 4, H // 4), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8) * 255).save(OUT / "burrow_walk.png", optimize=True)
json.dump({"picture": "burrow.png", "walk": "burrow_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": START, "face": [-1, 0], "zones": {},
           "braziers": BRAZIERS, "lamps": [],
           # 곡은 기획자가 아직 고르지 않았습니다. 굴의 곡을 낮춰 임시로 씁니다
           "music": ["drums_of_the_deep", -4.0, 8.0], "unarmed": True, "guest": ["reed", *REED], "lead": LEAD, "exits": EXITS, "ghost": route, "rush": rush,
           "fights": [{"name": "burrow", "sneak": True, "caught": True, "enemies": GUARDS, "retry": START, "excuses": EXCUSES, "busted": BUSTED}],
           "items": [], "props": [["cave_" + row[0], *row[1:]] for row in COVERS] + OTHERS},
          open(OUT / "burrow.json", "w"), ensure_ascii=False, separators=(",", ":"))
