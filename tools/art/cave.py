"""동굴 안의 바닥과 벽을 그립니다. 바닥의 모양(ROOMS)에서 북쪽 벽은 바위 면으로 세우고, 나머지 바위는 어둠에 묻습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/cave.py <그림 폴더> <내보낼 폴더> [--plan]

그림 폴더에 floor.png 와 wall.png 가 있으면 그것을, 없으면 산속 맵의 흙과 절벽(tiles/)을 임시로 씁니다. --plan 은 배치 그림(cave_plan.png)과 난이도를 함께 냅니다.

들키지 않고 지나갈 길이 있는지도 여기서 찾습니다(ghost). 없으면 오류로 끝나므로, 보초나 장애물을 옮긴 뒤에는 늘 다시 돌립니다.
나오는 것: cave.png(땅과 벽. 어둠과 불빛은 게임이 입힘), cave_walk.png(걸을 자리), cave.json(물건, 불, 졸개의 자리).
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
NEW = (ART / "floor.png").exists()
FLOOR, CLIFF = ("floor", "wall") if NEW else ("dirt", "cliff")
W, H = 3000, 2300
WALL = 235                                            # 북쪽 벽의 높이(화면 px)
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
RADIUS = {"pillar1": 58, "pillar2": 58, "boulder1": 84, "boulder2": 84, "crates_big": 84, "cart": 90}   # cave_props.py 와 같은 값
X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))


def noise(scale, seed):
    small = np.random.default_rng(seed).standard_normal((int(H / scale) + 4, int(W / scale) + 4)).astype(np.float32)
    big = cv2.resize(small, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)[:H, :W]
    return big / big.std()


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def picture(name):
    return ART / f"{name}.png" if NEW else ART / "tiles" / f"{name}_0.png"


def tile(name, y, x):
    """그림을 뒤집어 이어 깔아 이음매가 보이지 않게 읽습니다."""
    a = np.array(Image.open(picture(name)).convert("RGB")).astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mod(y.astype(np.int64), 2 * h), np.mod(x.astype(np.int64), 2 * w)
    return a[np.where(yy < h, yy, 2 * h - 1 - yy), np.where(xx < w, xx, 2 * w - 1 - xx)]


def scatter(name, y, x, seed, size=230):
    """그림에서 여러 조각을 떼어 울퉁불퉁한 경계로 이어 깝니다. 같은 무늬가 되풀이되거나 비쳐 보이지 않습니다."""
    a = np.array(Image.open(picture(name)).convert("RGB")).astype(np.float32)
    r = np.random.default_rng(seed)
    ny, nx = H // size + 3, W // size + 3
    jy, jx = r.uniform(0.15, 0.85, (2, ny, nx)) * size
    oy, ox = r.integers(0, a.shape[0], (ny, nx)), r.integers(0, a.shape[1], (ny, nx))
    wy, wx = noise(24, seed + 1) * 15 + noise(6, seed + 2) * 5, noise(24, seed + 3) * 15 + noise(6, seed + 4) * 5
    cy, cx = (y // size).astype(np.int32), (x // size).astype(np.int32)
    best, ty, tx = np.full(y.shape, 1e9, np.float32), np.zeros(y.shape, np.int32), np.zeros(y.shape, np.int32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            gy, gx = np.clip(cy + dy, 0, ny - 1), np.clip(cx + dx, 0, nx - 1)
            d = np.hypot(gy * size + jy[gy, gx] - y - wy, gx * size + jx[gy, gx] - x - wx)
            near = d < best
            best = np.where(near, d, best)
            ty, tx = np.where(near, y + oy[gy, gx], ty), np.where(near, x + ox[gy, gx], tx)
    return a[ty.astype(np.int64) % a.shape[0], tx.astype(np.int64) % a.shape[1]]


# --- 바닥의 모양 ---------------------------------------------------------------
mask = np.zeros((H, W), np.uint8)
for room in ROOMS:
    cv2.fillPoly(mask, [np.array(room, np.int32)], 1)
inner = cv2.distanceTransform(np.pad(mask, 200, mode="edge"), cv2.DIST_L2, 5) - cv2.distanceTransform(1 - np.pad(mask, 200, mode="edge"), cv2.DIST_L2, 5)
inner = inner[200:-200, 200:-200] + 11 * noise(70, 1) + 5 * noise(24, 2) + 1.6 * noise(8, 3)
floor = inner > 0
# 북쪽 벽: 바닥의 위쪽 끝에서 WALL 만큼 올라간 자리. foot 은 그 벽이 바닥에 닿는 줄입니다
foot = np.full((H, W), 10 ** 6, np.float32)
below = np.full(W, 10 ** 6, np.float32)
for y in range(H - 1, -1, -1):
    below = np.where(floor[y], y, below)
    foot[y] = below
up = np.where(foot > 10 ** 5, 10 ** 6, foot - Y)
brow = WALL + (14 * noise(60, 4) + 6 * noise(18, 5))[0][None, :]
wall = ~floor & (up < brow)

# --- 겉면 ----------------------------------------------------------------------
dirt = scatter(FLOOR, Y, X, 40)
grey = dirt.mean(-1, keepdims=True)
ground = (dirt * 0.45 + grey * 0.55) * [0.98, 0.93, 1.0]
ground *= (1 + 0.07 * noise(150, 8) + 0.04 * noise(40, 9))[..., None]
ground *= (0.50 + 0.50 * smooth(inner, 0, 70))[..., None]                       # 벽 밑의 어둠
path = smooth(inner, 45, 120)[..., None]                                        # 많이 밟힌 한가운데는 조금 밝음
ground *= 0.92 + 0.14 * path
rock = tile(CLIFF, Image.open(picture(CLIFF)).height - 1 - np.clip(up, 0, WALL * 2) if NEW else 1400 - up, X)
stone = rock.mean(-1, keepdims=True)
rock = rock * 0.45 + stone * 0.55 * [1.0, 0.95, 1.06]                           # 이끼와 햇빛의 색을 뺍니다
face = rock * ((0.55 + 0.45 * smooth(up, 0, 60)) * (1 - 0.80 * smooth(up, WALL * 0.45, WALL)))[..., None]
# 나머지 바위: 바닥 가까이만 윤곽이 보이고 곧 어둠에 묻힙니다
top = tile(CLIFF, Y * 1.3 + 300, X + 170)
top = top.mean(-1, keepdims=True) * [0.95, 0.90, 1.06]
over = np.where(up < 10 ** 5, np.minimum(np.maximum(up - brow, 0), -inner), -inner)
top = top * (0.34 * (1 - smooth(-inner, 4, 95)))[..., None]
rim = (~floor & ~wall & (inner > -7))[..., None]
top = np.where(rim, top * 1.9, top)
image = np.where(floor[..., None], ground, np.where(wall[..., None], face, top))
# 북동쪽 길은 안으로 들어갈수록 어둠에 잠깁니다
deep = (X < 1250) & (Y < 400)
image = np.where(deep[..., None], image * (0.10 + 0.90 * smooth(Y, 40, 330))[..., None], image)

# --- 걸을 자리 -------------------------------------------------------------------
walk = ((inner > 16) & (Y > 150) & (Y < H - 50)).astype(np.uint8)
walk &= cv2.erode(floor.astype(np.uint8), np.ones((9, 13), np.uint8))
PROPS = COVERS + [["rock1", 300, 1690, False, 1], ["rock3", 1010, 1720, True, 1], ["rock2", 1350, 1780, False, 1], ["rock4", 2480, 1760, False, 1], ["rock3", 2180, 1930, False, 1],
                  ["rock1", 1560, 1420, True, 1], ["rock2", 2560, 720, False, 1], ["rock4", 1060, 870, True, 1], ["stalagmite1", 210, 1610, False, 1], ["stalagmite2", 1085, 1520, False, 1],
                  ["stalagmite1", 2520, 1560, True, 1], ["stalagmite2", 2470, 850, True, 1], ["stalagmite1", 1330, 540, False, 1], ["barrel", 830, 1430, False, 1], ["crates", 720, 1390, False, 1],
                  ["bedroll", 1840, 1350, False, 1], ["barrel", 2300, 540, True, 1], ["bedroll", 1800, 520, True, 1], ["crates", 2120, 520, False, 1]]
ITEMS = [["potion", 230, 1720], ["potion", 2470, 1500], ["potion", 2540, 640]]
FIGHTS = [{"name": "watch", "sneak": True, "enemies": GUARDS, "retry": CAMPS[0]}]

# --- 들키지 않고 지나갈 길 ---------------------------------------------------------
# 게임(rules.gd 의 SIGHT, bandit.gd 의 gaze_at)과 같은 값입니다. 사람이 할 수 있게 여유를 둡니다: 시야를 조금 크게 보고, 조금 느리게 걷습니다
REACH, ARC, TURN, NOTICE, SQUASH, FLAT = 440.0, 84.0, 90.0, 0.45, 0.77, 0.6
CELL, STEP = 20, 0.1                                  # 0.1초에 한 칸이면 초속 200(비스듬히 283). 주인공은 300 입니다


def gap(a, b):
    return (b - a + 180) % 360 - 180


def gaze_at(watch, time):
    turns = [gap(a[0], b[0]) for a, b in zip(watch, watch[1:] + watch[:1])]
    left = time % sum(w[1] + abs(t) / TURN for w, t in zip(watch, turns))
    for (angle, hold), turn in zip(watch, turns):
        if left < hold:
            return angle
        left -= hold
        if left < abs(turn) / TURN:
            return angle + np.sign(turn) * left * TURN
        left -= abs(turn) / TURN
    return watch[0][0]


def ghost(start, goal, most=700, phase=0.0, blind=False):
    gy, gx = np.mgrid[CELL // 2:H:CELL, CELL // 2:W:CELL].astype(np.float32)
    open_ = walk[gy.astype(int), gx.astype(int)] > 0
    free = open_.copy()
    clear = open_.copy()
    for kind, x, y, *_ in COVERS:
        r = np.hypot(gx - x, (gy - y) / FLAT)
        free &= r > RADIUS[kind] + 26
        clear &= r > RADIUS[kind]
    for x, y in BRAZIERS:
        free &= np.hypot(gx - x, (gy - y) / SQUASH) > 58
    for kind, x, y, *_ in PROPS[len(COVERS):]:
        free &= np.hypot(gx - x, (gy - y) / FLAT) > 72
    eyes = []
    for _, x, y, _, watch in GUARDS:
        free &= np.hypot(gx - x, gy - y) > 60
        d, angle = np.hypot(gx - x, (gy - y) / SQUASH), np.degrees(np.arctan2((gy - y) / SQUASH, gx - x))
        sight = d < REACH + 25
        for t in np.linspace(0.08, 0.96, 34):           # 벽이나 큰 물건에 막힌 자리는 보이지 않습니다
            px, py = x + (gx - x) * t, y + (gy - y) * t
            sight &= clear[np.clip(py // CELL, 0, clear.shape[0] - 1).astype(int), np.clip(px // CELL, 0, clear.shape[1] - 1).astype(int)] | (d * t < 45)
        sight = cv2.dilate(sight.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
        eyes.append((sight, angle, watch))
    cell = lambda p: (int(p[1] // CELL), int(p[0] // CELL))
    now = np.zeros(free.shape, np.uint8)
    now[cell(start)] = 1
    past = [now]
    for i in range(1, most):
        now = cv2.dilate(now, np.ones((3, 3), np.uint8)) & free
        for sight, angle, watch in ([] if blind else eyes):
            for ahead in (-0.15, 0.0, 0.15):
                now &= ~(sight & (np.abs(gap(gaze_at(watch, max(phase + i * STEP + ahead, 0)), angle)) < ARC / 2 + 5))
        past.append(now)
        if now[cell(goal)]:
            break
    else:
        seen = np.maximum.reduce(past) > 0
        return None, seen, eyes
    at = cell(goal)
    route = [at]
    for was in past[-2::-1]:
        y, x = at
        # 될 수 있으면 제자리에 머물러, 필요 없이 서성이지 않습니다
        at = next((y + dy, x + dx) for dy, dx in [(0, 0), (0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)]
                  if 0 <= y + dy < was.shape[0] and 0 <= x + dx < was.shape[1] and was[y + dy, x + dx])
        route.append(at)
    return [[int(x * CELL + CELL // 2), int(y * CELL + CELL // 2)] for y, x in route[::-1]], None, eyes


GOAL = (950, 210)
rush = ghost((450, 2170), GOAL, blind=True)[0]
route, stuck, eyes = ghost((450, 2170), GOAL)
if "--plan" in sys.argv:                               # 배치를 고칠 때 보는 그림
    see = np.dstack([walk * 90] * 3).astype(np.uint8).copy()
    for kind, x, y, *_ in COVERS:
        cv2.ellipse(see, (x, y), (RADIUS[kind], int(RADIUS[kind] * FLAT)), 0, 0, 360, (170, 130, 80), -1)
    for _, x, y, group, watch in GUARDS:
        for angle, _hold in watch:
            cv2.ellipse(see, (x, y), (int(REACH), int(REACH * SQUASH)), 0, angle - ARC / 2, angle + ARC / 2, (230, 200, 60), 2)
        cv2.circle(see, (x, y), 18, (230, 60, 50), -1)
    if route:
        cv2.polylines(see, [np.array(route, np.int32)], False, (90, 230, 120), 5)
    else:
        reached = cv2.resize(stuck.astype(np.uint8), (W, H), interpolation=cv2.INTER_NEAREST)[..., None]
        see = np.where(reached > 0, (see * 0.6 + np.array([20, 90, 40])).astype(np.uint8), see)
    Image.fromarray(see).resize((W // 2, H // 2)).save(OUT / "cave_plan.png")
if route is None:
    sys.exit("들키지 않고 지나갈 길이 없습니다. 보초나 장애물을 옮기십시오")
print(f"들키지 않는 길: {len(route) * STEP:.1f}초")
if "--plan" in sys.argv:                               # 난이도: 굴마다, 언제 들어서도 길이 있는지와 그냥 뛰어가면 들키는지
    for name, a, b in [("첫 굴", (450, 2170), (1210, 1610)), ("가운데 굴", (1210, 1610), (2250, 1150)), ("안쪽 굴", (2250, 1150), GOAL)]:
        dash = ghost(a, b, blind=True)[0]
        caught, times = 0, []
        for phase in np.arange(0, 12, 1.0):
            found = ghost(a, b, phase=phase, most=450)[0]
            times.append(len(found) * STEP if found else 0)
            for sight, angle, watch in eyes:
                run = 0.0
                for i, (x, y) in enumerate(dash):
                    c = (y // CELL, x // CELL)
                    run = run + STEP if sight[c] and abs(gap(gaze_at(watch, phase + i * STEP), angle[c])) < ARC / 2 else 0.0
                    if run >= NOTICE:
                        break
                if run >= NOTICE:
                    caught += 1
                    break
        print(f"{name}: 그냥 뛰면 {len(dash) * STEP:.1f}초, 12번 가운데 {caught}번 들킴. 숨어 가면", " ".join(f"{t:.0f}" if t else "없음" for t in times))
Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(OUT / "cave.png", compress_level=6)
Image.fromarray((cv2.resize(walk, (W // 4, H // 4), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8) * 255).save(OUT / "cave_walk.png", optimize=True)
# lamps: 불꽃 없이 비추기만 하는 빛 [x, y, 폭, 세기, 색]. 굴 입구로 드는 저녁빛입니다
json.dump({"picture": "cave.png", "walk": "cave_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": [450, 2170], "zones": {},
           "braziers": BRAZIERS, "lamps": [[450, 2320, 900, 0.8, "e8b8c8"]], "music": ["drums_of_the_deep", -1.0, 8.0], "camps": CAMPS, "ghost": route, "rush": rush, "fights": FIGHTS, "items": ITEMS, "props": [["cave_" + row[0], *row[1:]] for row in PROPS]},
          open(OUT / "cave.json", "w"), ensure_ascii=False, separators=(",", ":"))
spots = {"start": (450, 2170), "goal": GOAL, **{f"guard{i}": g[1:3] for i, g in enumerate(GUARDS)}, **{f"item{i}": g[1:3] for i, g in enumerate(ITEMS)}}
print("걸을 자리", {k: int(walk[y, x]) for k, (x, y) in spots.items()})
