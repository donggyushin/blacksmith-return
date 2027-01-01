"""산속 숲길의 땅을 3D 높이로 만들어 게임과 같은 각도로 그립니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/terrain.py <그림 폴더> <내보낼 폴더>

좌표: x 는 맵의 가로, v 는 땅의 앞뒤(카메라가 비스듬해 눌린 값), L 은 높이를 화면에서 올라가는 px 로 잰 값입니다.
높이 L 인 점 (x, v) 는 화면의 (x, v - L) 에 보입니다. 게임의 맵 좌표가 바로 이 화면 자리입니다.
나오는 것: mountain.png(땅), mountain_walk.png(걸을 자리), mountain_water.png(물결이 움직일 자리), mountain.json(물건의 자리, 걸어 볼 길).
굴을 나온 아침(아래의 BACK)도 여기서 만듭니다: mountain_back.json. 땅과 물건은 위의 것을 함께 쓰고, 빛만 게임이 아침으로 바꿉니다.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H, VH = 3200, 2400, 2720
rng = np.random.default_rng(12)
X, V = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(VH, dtype=np.float32))


# --- 배치 --------------------------------------------------------------------
# 자리: (x, 화면 y, 높이, 가로 반지름, 세로 반지름)
SPOTS = {
    "start": (420, 2060, 0, 300, 150), "woods": (1230, 2090, 0, 270, 130),
    "hill": (1180, 1500, 150, 300, 135), "lookout": (430, 1330, 150, 240, 140),
    "creek": (1920, 1760, -30, 230, 135), "clearing": (2780, 1830, 50, 290, 165),
    "crag": (2770, 1130, 290, 270, 130), "ledge": (1980, 950, 290, 260, 100),
    "cave": (1560, 500, 420, 280, 110),
}
# 높은 땅: (높이, 가장자리 (x, v)). v 가 작은 쪽(북쪽)이 높습니다.
TERRACES = [
    (150, [(-200, 1745), (180, 1740), (420, 1690), (700, 1770), (980, 1835), (1220, 1815), (1420, 1800), (1500, 1720), (1530, 1560), (1600, 1430), (1700, 1300), (1700, -100), (-200, -100)]),
    (50, [(2560, 1760), (2700, 1660), (3400, 1640), (3400, 2160), (3080, 2150), (2700, 2110), (2520, 2010), (2500, 1880)]),
    (290, [(-200, 1130), (500, 1120), (900, 1170), (1250, 1130), (1500, 1190), (1660, 1330), (1950, 1372), (2300, 1380), (2440, 1430), (2560, 1560), (2800, 1590), (3400, 1570), (3400, -100), (-200, -100)]),
    (420, [(-200, 900), (700, 930), (1100, 1010), (1320, 1055), (1640, 1062), (1860, 1010), (2050, 900), (2500, 880), (3400, 1010), (3400, -100), (-200, -100)]),
    (980, [(1080, -100), (1120, 640), (1270, 770), (1560, 800), (1850, 780), (2080, 720), (2260, 600), (2300, -100)]),
]
# 오르내리는 길: (모양, 너비, [(x, v, 높이), ...])
RAMPS = [
    ("log", 170, [(1235, 1975, 0), (1215, 1790, 150)]),
    ("dirt", 190, [(1400, 1672, 150), (1560, 1700, 80), (1740, 1735, -30)]),
    ("dirt", 190, [(2570, 1815, 50), (2647, 1662, 130)]),
    ("stone", 150, [(2647, 1657, 130), (2761, 1503, 290)]),
    ("stone", 165, [(1795, 1233, 290), (1705, 1010, 420)]),
    ("dirt", 120, [(1330, 1560, 150), (1480, 1450, 195), (1640, 1330, 250), (1790, 1255, 290)]),
    ("dirt", 110, [(2100, 1750, -10), (2170, 1768, 0), (2510, 1834, 0), (2640, 1862, 50)]),
]
# 이어지는 길: (자리, 자리, 가운데를 앞뒤로 휘는 정도)
TRAILS = [("start", "woods", 40), ("hill", "lookout", 30), ("crag", "ledge", -46)]
MOUTH = (1560, 398)                                  # 동굴 입구의 바닥(화면)
CREEK = [(2345, 1395), (2330, 1520), (2300, 1650), (2338, 1800), (2390, 1950), (2360, 2130), (2310, 2330), (2330, 2760)]
BRIDGE = (2338, 1800)
# 계단 그림: (그림, 맨 아랫단 앞의 가운데, 그 점이 놓일 화면 자리). 위의 RAMPS 의 log, stone 과 짝이 맞아야 합니다
STAIRS = [("stairs1", (143, 452), (2647, 1527)), ("stairs2", (260, 398), (1795, 943)), ("stairs3", (150, 392), (1235, 1992))]
WATER = -72.0


# --- 도구 --------------------------------------------------------------------
def noise(scale, seed):
    """scale px 크기의 얼룩. 평균 0, 표준편차 1."""
    r = np.random.default_rng(seed)
    small = r.standard_normal((int(VH / scale) + 4, int(W / scale) + 4)).astype(np.float32)
    big = cv2.resize(small, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)[:VH, :W]
    return big / big.std()


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def inside(points):
    """다각형 안쪽으로 양수인 거리."""
    mask = np.zeros((VH, W), np.uint8)
    cv2.fillPoly(mask, [np.array(points, np.int32)], 1)
    return cv2.distanceTransform(mask, cv2.DIST_L2, 5) - cv2.distanceTransform(1 - mask, cv2.DIST_L2, 5)


def along(points):
    """꺾은선까지의 거리와, 가장 가까운 자리의 값(점의 셋째 값부터)."""
    best = np.full((VH, W), 1e9, np.float32)
    value = np.zeros((VH, W), np.float32)
    for a, b in zip(points, points[1:]):
        dx, dv = b[0] - a[0], b[1] - a[1]
        t = np.clip(((X - a[0]) * dx + (V - a[1]) * dv) / (dx * dx + dv * dv), 0, 1)
        d = np.hypot(X - a[0] - t * dx, V - a[1] - t * dv)
        near = d < best
        best = np.where(near, d, best)
        if len(a) > 2:
            value = np.where(near, a[2] + (b[2] - a[2]) * t, value)
    return best, value


def shift(a, dv, dx=0):
    """a 를 (v+dv, x+dx) 자리의 값으로 읽습니다. 밖은 가장자리 값."""
    return a[np.clip(np.arange(VH) + dv, 0, VH - 1)][:, np.clip(np.arange(W) + dx, 0, W - 1)]


def scatter(name, y, x, seed, size=250):
    """그림에서 여러 조각을 떼어 울퉁불퉁한 경계로 이어 깝니다. 같은 무늬가 되풀이되지 않습니다."""
    a = np.array(Image.open(ART / "tiles" / f"{name}_0.png").convert("RGB")).astype(np.float32)
    r = np.random.default_rng(seed)
    ny, nx = VH // size + 3, W // size + 3
    jy, jx = r.uniform(0.15, 0.85, (2, ny, nx)) * size
    oy, ox = r.integers(0, a.shape[0], (ny, nx)), r.integers(0, a.shape[1], (ny, nx))
    wy, wx = (noise(24, seed + 1) * 15 + noise(6, seed + 2) * 5)[:H], (noise(24, seed + 3) * 15 + noise(6, seed + 4) * 5)[:H]
    cy, cx = (y // size).astype(np.int32), (x // size).astype(np.int32)
    best, ty, tx = np.full(y.shape, 1e9, np.float32), np.zeros(y.shape, np.int32), np.zeros(y.shape, np.int32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            gy, gx_ = np.clip(cy + dy, 0, ny - 1), np.clip(cx + dx, 0, nx - 1)
            d = np.hypot(gy * size + jy[gy, gx_] - y - wy, gx_ * size + jx[gy, gx_] - x - wx)
            near = d < best
            best = np.where(near, d, best)
            ty, tx = np.where(near, y + oy[gy, gx_], ty), np.where(near, x + ox[gy, gx_], tx)
    return a[ty.astype(np.int64) % a.shape[0], tx.astype(np.int64) % a.shape[1]]


def tile(name, y, x):
    """그림을 뒤집어 이어 깔아 이음매가 보이지 않게 읽습니다."""
    a = np.array(Image.open(ART / "tiles" / f"{name}_0.png").convert("RGB")).astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mod(y.astype(np.int64), 2 * h), np.mod(x.astype(np.int64), 2 * w)
    return a[np.where(yy < h, yy, 2 * h - 1 - yy), np.where(xx < w, xx, 2 * w - 1 - xx)]


# --- 높이 --------------------------------------------------------------------
rough = cv2.GaussianBlur(24 * noise(130, 1) + 11 * noise(46, 2) + 2.5 * noise(16, 3), (0, 0), 3)
L = np.zeros((VH, W), np.float32)
for level, edge in TERRACES:
    # 절벽의 아래는 조금 비스듬하고 위는 곧습니다
    d = inside(edge) + rough
    L = np.maximum(L, level * np.maximum(smooth(d, -5, 7), 0.16 * smooth(d, -46, -4)))
spot = {k: (x, sy + lift, lift, rx, rv) for k, (x, sy, lift, rx, rv) in SPOTS.items()}
field = {k: 1 - np.hypot((X - x) / rx, (V - v) / rv) for k, (x, v, _, rx, rv) in spot.items()}
x, v, lift, rx, rv = spot["creek"]
L += lift * smooth(field["creek"] + 0.12 * noise(60, 4), -0.45, 0.1) * (L < 30)

trail = np.full((VH, W), -1e9, np.float32)          # 길의 한가운데로 갈수록 큰 값(px)
for f, (x, v, _, rx, rv) in ((field[k], spot[k]) for k in SPOTS):
    trail = np.maximum(trail, f * min(rx, rv) * 1.15 - 22)
for a, b, bend in TRAILS:
    d, _ = along([spot[a][:2], ((spot[a][0] + spot[b][0]) / 2, (spot[a][1] + spot[b][1]) / 2 + bend), spot[b][:2]])
    trail = np.maximum(trail, 78 - d)
d, _ = along([spot["cave"][:2], (MOUTH[0], MOUTH[1] + 425)])
trail = np.maximum(trail, 70 - d)
bumps = 7 * noise(150, 5) + 5 * noise(52, 6) + 2.0 * noise(20, 7)
calm = smooth(trail, -30, 30)
L += bumps * (1 - 0.72 * calm) - 5 * calm          # 다져진 길은 둘레보다 조금 낮고 덜 울퉁불퉁합니다
steps = np.zeros((VH, W), np.float32)               # 계단 그림을 얹는 자리
for kind, width, points in RAMPS:
    d, target = along(points)
    wide = d + 7 * noise(30, 8)
    mix = 1 - smooth(wide, width * 0.5 - 6, width * 0.5 + (9 if kind != "dirt" else 34))
    if kind == "stone":
        mix = np.where(V > points[0][1] + 2, 0, mix)     # 맨 아랫단보다 앞쪽은 이어지는 흙길에 맡깁니다
    near = smooth(np.minimum(np.hypot(X - points[0][0], V - points[0][1]), np.hypot(X - points[-1][0], V - points[-1][1])), 0, 60)
    target = target + (bumps * 0.2 if kind == "dirt" else 0) * near
    L = L * (1 - mix) + target * mix
    steps = np.where(wide < width * 0.5 - 4, kind != "dirt", steps)
    trail = np.maximum(trail, width * 0.5 - 12 - d)
d, _ = along(CREEK)
bed = smooth(d + 10 * noise(46, 9) + 5 * noise(14, 10), 62, 104)
L = np.where(L < 120, L * bed + (-104 + 6 * noise(24, 11)) * (1 - bed) * 1.0, L)
water = L < WATER
L = np.maximum(L, WATER)

# --- 보이는 면 찾기: 앞(남쪽)에서부터 가려진 곳을 뺍니다 ------------------------
top = V - L
seen = np.minimum.accumulate(top[::-1], axis=0)[::-1]
pick = np.empty((H, W), np.int32)
rows = np.arange(H) + 0.5
for c in range(W):
    pick[:, c] = np.searchsorted(seen[:, c], rows, side="right") - 1
pick = np.clip(pick, 0, VH - 1)
cols = np.broadcast_to(np.arange(W), (H, W))
sy = np.arange(H, dtype=np.float32)[:, None]
lift = pick - sy                                    # 이 화면 점의 높이


def at(a):
    return a[pick, cols]


steep = np.maximum(shift(L, -3) - shift(L, 3), 0)
wall = (at(L) - lift > 3.0) | (at(steep) > 9.0)
ledge_top, foot = at(shift(L, -16)), at(shift(L, 18))
wall &= (ledge_top - foot) > 11
tall = ledge_top - foot

# --- 빛 ----------------------------------------------------------------------
soft = cv2.GaussianBlur(L, (0, 0), 3)
gx, gv = cv2.Sobel(soft, cv2.CV_32F, 1, 0, ksize=3) / 8, cv2.Sobel(soft, cv2.CV_32F, 0, 1, ksize=3) / 8
lit = np.clip(gx * 1.5 - gv * 0.35, -0.9, 0.9)      # 해는 왼쪽(서쪽)에 낮게 있습니다
shade = np.zeros((VH, W), np.float32)
for k in range(6, 430, 7):
    shade = np.maximum(shade, shift(L, int(k * 0.30), -int(k * 0.95)) - L - k * 0.62)
shade = cv2.GaussianBlur(smooth(shade, 0, 26), (0, 0), 2.2)
near = cv2.GaussianBlur(L, (0, 0), 20)
crook = smooth(near - L, 4, 75)                     # 절벽 아래 구석의 어둠
deep = smooth(-trail, 40, 330)                      # 길에서 멀수록 어두운 숲
glade = smooth(noise(170, 14) + 0.5 * noise(60, 15), 0.25, 0.9)

# --- 겉면 ---------------------------------------------------------------------
moss = scatter("moss", pick, cols, 40)
dirt = scatter("dirt", pick, cols, 50)
edge = at(trail) + 15 * at(noise(44, 16)) + 9 * at(noise(11, 17)) + 3.5 * at(noise(4, 18))
# 밟히지 않은 자리에는 풀이 섬처럼 남습니다
tuft = at(noise(64, 19)) + 0.35 * at(noise(12, 17)) + 0.12 * at(noise(4, 18))
edge = np.minimum(edge, 34 - 40 * smooth(tuft, 1.05, 1.5))
image = np.where((edge > 6)[..., None], dirt * [0.90, 0.88, 0.90], moss)
rim = (edge <= 6) & (edge > -9)
image = np.where(rim[..., None], moss * [1.02, 0.93, 0.86], image)
dark_line = (edge > 6) & (edge < 13)
image = np.where(dark_line[..., None], image * 0.80, image)

light = 1.0 + 0.50 * at(lit)
light *= 1 - 0.50 * at(crook)
light *= 1 - 0.26 * at(deep)
gold = at(glade) * (1 - at(shade)) * (1 - 0.7 * at(deep)) * np.where(edge > 6, 0.45, 1.0)
day = np.dstack([light * (1.0 + 0.24 * gold), light * (0.985 + 0.10 * gold), light * (0.96 - 0.12 * gold)])
night = np.dstack([0.60 * light, 0.58 * light, 0.80 * light])
s = at(shade)[..., None] * 0.85
tone = day * (1 - s) + night * s

# 절벽: 바위 그림을 높이에 맞춰 붙이고, 위에는 이끼가 늘어집니다
rock = tile("cliff", 2000 - lift + 60, cols + (at(L) > 200) * 230)
up, down = np.maximum(lift - foot, 0), np.maximum(ledge_top - lift, 0)
face = 0.98 - 0.46 * at(np.clip(cv2.GaussianBlur(gx, (0, 0), 9) * -3.0, -0.75, 0.75))
face *= 0.50 + 0.50 * smooth(up, 0, 62)
face = np.where(tall < 40, face * 0.82, face)
rock = rock * np.dstack([face * 1.06, face * 0.99, face * 0.98])
earth = dirt * np.dstack([face * 0.72, face * 0.66, face * 0.68])
rock = np.where((tall < 46)[..., None], earth, rock)
hang = 7 + 7 * noise(26, 20)[0][None, :] + 6 * noise(7, 21)[0][None, :] + 4 * noise(3, 22)[0][None, :]
hang = np.clip(hang, 2, 30) * np.where(tall < 46, 0.45, 1.0)
fringe = wall & (down < hang)
moss_hang = scatter("moss", np.broadcast_to(sy, (H, W)), cols, 70) * (1.16 - 0.62 * np.clip(down / np.maximum(hang, 1), 0, 1))[..., None] * [1.10, 1.0, 0.78]

image = image * tone
image = np.where(wall[..., None], rock * (1 - 0.35 * at(shade))[..., None], image)
image = np.where(fringe[..., None], moss_hang * (1 - 0.35 * at(shade))[..., None], image)

# 절벽 끝의 밝은 풀
brink = (~wall) & (at(shift(L, 9)) < at(L) - 26)
image = np.where((brink & (edge <= 6))[..., None], image * [1.22, 1.14, 0.90], image)

# 개울
wet = at(water.astype(np.float32)) > 0.5
wet &= ~wall
flow = cv2.GaussianBlur(np.random.default_rng(5).standard_normal((H, W)).astype(np.float32), (0, 0), sigmaX=2.2, sigmaY=9)
flow = np.round(flow / flow.std() * 1.4) / 1.4
bank = cv2.distanceTransform(wet.astype(np.uint8), cv2.DIST_L2, 5)
shallow = np.round(smooth(44 - bank + 9 * noise(18, 27)[:H], 0, 44) * 4) / 4
blue = np.array([38, 66, 98], np.float32) + flow[..., None] * np.array([8, 12, 15]) + shallow[..., None] * np.array([20, 30, 22])
blue = np.where(((bank < 4) & (bank > 0))[..., None], np.array([150, 176, 190]) * (0.8 + 0.12 * flow[..., None]), blue)
blue = np.where((flow > 2.0)[..., None], np.array([126, 160, 186]), blue)
image = np.where(wet[..., None], blue * (0.62 + 0.38 * tone), image)
# 물이 나오는 바위틈
gap = wall & (at(V) > 1300) & (np.hypot((cols - CREEK[0][0]) / 52, (up - 6) / 74) < 1 + 0.10 * noise(9, 25)[:H])
image = np.where(gap[..., None], image * 0.16, image)

image = np.clip(image, 0, 255)


# --- 그림 얹기 -----------------------------------------------------------------
def paste(name, x, y, fade_right=0, glow=1.0):
    a = np.array(Image.open(ART / "tiles" / f"{name}_0.png").convert("RGBA"))
    ys, xs = np.where(a[..., 3] > 0)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h, w = a.shape[:2]
    x, y = int(x - w / 2), int(y - h)
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, W), min(y + h, H)
    a = a[y0 - y:y1 - y, x0 - x:x1 - x]
    on = a[..., 3] > 128
    if fade_right:
        left = (x + w) - cols[y0:y1, x0:x1]
        on &= left > fade_right * (0.6 + 0.40 * noise(30, 30)[y0:y1, x0:x1] + 0.08 * noise(8, 31)[y0:y1, x0:x1])
    image[y0:y1, x0:x1] = np.where(on[..., None], a[..., :3] * glow, image[y0:y1, x0:x1])


paste("cave", MOUTH[0] + 10, MOUTH[1] + 12, fade_right=80)
bx, by = BRIDGE
under = np.hypot((cols - bx) / 175, (sy - (by + 62 + (cols - bx) * 0.19)) / 40) < 1
image = np.where((under & (wet | wall))[..., None], image * 0.55, image)
for name, foot_at, spot_at in STAIRS:
    a = np.array(Image.open(ART / "tiles" / f"{name}_0.png").convert("RGBA"))
    ys, xs = np.where(a[..., 3] > 128)
    near = np.minimum(np.minimum(np.arange(a.shape[1]) - xs.min(), xs.max() - np.arange(a.shape[1]))[None, :], (ys.max() - np.arange(a.shape[0]))[:, None])
    on = (a[..., 3] > 128) & ((a[..., 1] <= a[..., 0].astype(int) + 2) | (near > 5 + 4 * noise(6, 33)[:a.shape[0], :a.shape[1]]))   # 그림 끝에서 잘린 풀
    x, y = spot_at[0] - foot_at[0], spot_at[1] - foot_at[1]
    part = image[y:y + a.shape[0], x:x + a.shape[1]]
    under = cv2.GaussianBlur(np.roll(on.astype(np.float32), (10, 8), (0, 1)), (0, 0), 7)[..., None]
    part[:] = np.where(on[..., None], a[..., :3] * 0.96, part * (1 - 0.5 * under))
before = image.copy()
paste("bridge", bx, by + 84)
# 게임에서 물결을 움직일 자리(다리에 덮인 곳은 뺌)
Image.fromarray(((wet & (np.abs(image - before).max(-1) < 1)) * 255).astype(np.uint8)).save(OUT / "mountain_water.png", optimize=True)

# --- 걸을 자리 -----------------------------------------------------------------
free = trail > -34
free &= shift(cv2.erode(1 - (steep > 24).astype(np.uint8), np.ones((9, 13), np.uint8)), 0).astype(bool) | (steps > 0)
free &= ~cv2.dilate(water.astype(np.uint8), np.ones((15, 21), np.uint8)).astype(bool)
walk = at(free) & ~wall | (at(steps) > 0)
walk = cv2.morphologyEx(walk.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((25, 25), np.uint8))
cv2.line(walk, (bx - 175, by - 33), (bx + 175, by + 33), 1, 62)
walk[:MOUTH[1] + 8] = 0
walk = cv2.erode(walk, np.ones((9, 13), np.uint8))
parts, label = cv2.connectedComponents(walk)
home = label[SPOTS["start"][1], SPOTS["start"][0]]
walk = (label == home).astype(np.uint8)
print("걸을 자리", {k: int(walk[s[1], s[0]]) for k, s in SPOTS.items()}, f"{walk.mean():.2f}")

# --- 나무와 바위 ----------------------------------------------------------------
flat = (~wall) & (~wet) & (at(cv2.dilate((np.abs(gx) + np.abs(gv) > 0.55).astype(np.uint8), np.ones((9, 25), np.uint8))) == 0)
to_walk = cv2.distanceTransform(1 - walk, cv2.DIST_L2, 5)
wood = cv2.dilate(wet.astype(np.uint8), np.ones((41, 41), np.uint8)) > 0
props, taken = [], []
TREES = ["pine1", "pine2", "pine3", "spruce1", "spruce2", "pine4", "pine5"]
ODDS = [0.21, 0.19, 0.13, 0.20, 0.14, 0.03, 0.10]


def clear_of(x, y, room):
    return all(abs(x - a) > room or abs(y - b) * 1.5 > room or np.hypot(x - a, (y - b) * 1.5) > max(room, r) for a, b, r in taken)


def put(kind, x, y, room, tone_=1.0):
    taken.append((x, y, room))
    props.append([kind, int(x), int(y), bool(rng.random() < 0.5), round(float(tone_), 2)])


# 길가와 길 안에 손으로 놓는 것. 뒤로 돌아갈 수 있는 자리입니다
for kind, x, y in [("pine1", 640, 2150), ("spruce1", 1010, 2010), ("pine2", 1440, 2185), ("stump1", 300, 2010), ("rock1", 1340, 1985),
                   ("pine3", 1010, 1570), ("rock3", 1330, 1600), ("spruce2", 820, 1445), ("pine4", 330, 1290), ("stump3", 560, 1390),
                   ("pine1", 1830, 1860), ("rock2", 2040, 1690), ("bush1", 1760, 1700), ("pine2", 2660, 1950), ("spruce1", 2950, 1800),
                   ("stump2", 2850, 1920), ("rock4", 2620, 1820), ("pine3", 2900, 1190), ("rock1", 2600, 1100), ("pine4", 2150, 990),
                   ("rock2", 1880, 900), ("bush3", 2030, 1010), ("pine5", 1400, 560), ("rock3", 1770, 520)]:
    put(kind, x, y, 90)
TALL = {"pine1": (250, 560), "pine2": (270, 600), "pine3": (220, 440), "spruce1": (180, 430), "spruce2": (150, 410), "pine4": (150, 500), "pine5": (80, 230)}
sum_walk, sum_wall = cv2.integral(walk), cv2.integral((wall & (tall > 60)).astype(np.uint8))


def covers(total, x, y, kind):
    """나무의 잎이 덮는 화면에서 길(또는 절벽)이 차지하는 몫."""
    wide, high = TALL[kind]
    x0, x1 = np.clip([x - wide * 0.4, x + wide * 0.4], 0, W).astype(int)
    y0, y1 = np.clip([y - high, y - 60], 0, H).astype(int)
    return (total[y1, x1] - total[y0, x1] - total[y1, x0] + total[y0, x0]) / max((x1 - x0) * (y1 - y0), 1)


for turn in range(2):                                  # 먼저 큰 나무, 다음에 남은 자리를 어린 나무로
    for _ in range(26000):
        x, y = rng.uniform(-60, W + 60), rng.uniform(40, H + 330)
        ix, iy = int(np.clip(x, 0, W - 1)), int(np.clip(y, 0, H - 1))
        far = to_walk[iy, ix] + max(0, y - H + 1)
        if y < H and (not flat[iy, ix] or wood[iy, ix]) or far < 26:
            continue
        if 1290 < x < 1840 and y < 470:                # 동굴 입구를 가리지 않습니다
            continue
        kind_ = "pine5" if turn else TREES[rng.choice(6, p=np.array(ODDS[:6]) / sum(ODDS[:6]))]
        if covers(sum_walk, x, y, kind_) > (0.10 if turn else 0.045) or covers(sum_wall, x, y, kind_) > (0.40 if turn else 0.16):
            continue
        room = 74 if turn else 112
        if clear_of(x, y, room):
            put(kind_, x, y, room, 1.0 - 0.30 * np.clip((far - 80) / 330, 0, 1))
for _ in range(9000):                                 # 길섶과 빈 숲 바닥의 덤불, 바위, 그루터기
    x, y = rng.uniform(20, W - 20), rng.uniform(420, H - 6)
    far = to_walk[int(y), int(x)]
    if flat[int(y), int(x)] and far > 4 and not wood[int(y), int(x)] and clear_of(x, y, 64 if far < 60 else 92):
        put(str(rng.choice(["bush1", "bush2", "bush3", "bush4", "rock1", "rock2", "rock3", "rock4", "stump1", "stump3"], p=[0.19, 0.16, 0.16, 0.19, 0.06, 0.06, 0.06, 0.06, 0.03, 0.03])), x, y, 60, 0.95)
# 걸을 자리의 안쪽에 난 덤불은 몸을 막지 않는데 막는 것처럼 보여 뺍니다(hems.py 의 약속)
deep = cv2.distanceTransform(walk.astype(np.uint8), cv2.DIST_L2, 5)
props = [p for p in props if not (p[0].startswith("bush") and 0 <= p[2] < H and 0 <= p[1] < W and deep[int(p[2]), int(p[1])] > 24)]
print("물건", len(props), {k: sum(1 for p in props if p[0].startswith(k)) for k in ("pine", "spruce", "bush", "rock", "stump")})

# 땅에 놓인 회복약. 갈림길 끝까지 가 본 사람이 얻습니다
ITEMS = [["potion", 350, 1335], ["potion", 2920, 1130], ["potion", 2930, 1890]]
ROUTE = [(700, 2060), (1230, 2070), (1215, 1880), (1210, 1560), (760, 1430), (430, 1340), (760, 1430), (1210, 1540), (1500, 1590), (1900, 1780),
         (2170, 1768), (2500, 1832), (2650, 1790), (2700, 1500), (2745, 1190), (2370, 1080), (1960, 960), (1770, 880), (1700, 600), (1580, 470)]
# 지름길과 회복약의 자리. 시험이 차례로 찾아갑니다
SIDE = [(350, 1335), (1180, 1500), (1640, 1080), (1980, 950), (2920, 1130), (2700, 1500), (2930, 1890), (1920, 1760), (1230, 2090)]
# 동굴 입구의 보초 두 명. wake_y 를 넘으면 덤비고, 쓰러지면 retry(돌계단 아래)에서 다시 합니다.
# lines: 주인공을 처음 알아차렸을 때의 외침 [몇 번째 보초, 말, 몇 초 뒤]
# scene: 주인공이 from 에 near 만큼 처음 다가가면 카메라가 look 을 비추고 돌아옵니다. 돌계단 아래 갈림길은 어느 길로 와도 지납니다
FIGHTS = [{"name": "cave", "wake_y": 620, "enemies": [["sword", 1475, 455], ["sword", 1690, 455]],
           "lines": [[1, "누구냐!", 0.0], [0, "침입자다! 잡아라!", 1.0]], "retry": [1860, 950], "scene": {"from": [1790, 920], "near": 210, "look": [1582, 370]}}]
# 보초를 이긴 뒤 다가가면 다음 맵이 열리는 자리
EXITS = [{"at": [MOUTH[0], MOUTH[1] + 14], "near": 42, "to": "cave"}]
# 굴을 나온 아침. 우두머리를 가두고 막힌 입구를 태운 두 사람이 동굴에서 걸어 나와, 지도를 펴고 갈 길을 고릅니다(scripts/world/plan.gd). 문장은 모두 초안입니다.
# hero, mate 는 걸어 나와 서는 자리, to 는 길을 정한 뒤 넘어갈 맵(비어 있으면 만드는 중이라는 한 줄)입니다.
# talk 는 [누가, 말, 말하며 일어나는 일]: open(지도를 펼침), here(지금 있는 곳), lake·village(호수와 마을에 표시), detour(협곡을 돌아가는 점선), ferry(배로 다가감), woods(배까지 가는 숲이 보이게 물러남), go(돌아가는 점선을 지우고 곧은 점선을 찍음)
BACK = {
    "start": [1564, 424], "reed": [1586, 414],
    "plan": {
        "hero": [1530, 592], "mate": [1636, 574], "to": "frontier",
        "talk": [
            ["hero", "바깥이다! 공기 맛있다!"],
            ["hero", "……그래서, 여기가 어디쯤이야?", "open"],
            ["reed", "여기. 우리가 방금 나온 산.", "here"],
            ["reed", "다음 무기는 저 위, 얼어붙은 호수에 있어.", "lake"],
            ["reed", "그 전에 이 마을부터 들러야 해.", "village"],
            ["hero", "왜? 바로 가면 안 돼?"],
            ["reed", "밥도 없고, 돈 쓸 데도 없고, 네 신발은 구멍 났어."],
            ["hero", "마을로 가자. 어떻게 가?"],
            ["reed", "협곡을 남쪽으로 빙 돌면 돼. 일주일쯤 걸려.", "detour"],
            ["hero", "일주일? 여기 배가 그려져 있는데? 협곡 한가운데에. 똑바로 가면 금방이잖아.", "ferry"],
            ["reed", "……하늘 나룻배. 아직도 뜨려나. 그 근처는 좀 위험해. 슬라임에 고블린에, 오크까지 나온다고.", "woods"],
            ["hero", "우리 먹을 거 뭐 남았어?"],
            ["reed", "육포 반 조각. 나머지는 녀석들이 싸 들고 도망갔지."],
            ["hero", "그럼 정해졌네. 여기로 가자!", "go"],
            ["reed", "……위험한 것보다 배고픈 게 무섭다 이거지. 좋아, 가자."],
        ]},
}
if wrong := [name for name, (x, y) in {"start": BACK["start"], "reed": BACK["reed"], "hero": BACK["plan"]["hero"], "mate": BACK["plan"]["mate"]}.items() if not walk[y, x]]:
    sys.exit(f"걸을 수 없는 자리: {wrong}")
Image.fromarray(image.astype(np.uint8)).save(OUT / "mountain.png", compress_level=6)
Image.fromarray((cv2.resize(walk, (W // 4, H // 4), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8) * 255).save(OUT / "mountain_walk.png", optimize=True)
json.dump({"picture": "mountain.png", "walk": "mountain_walk.png", "water": "mountain_water.png", "sky": "f2e8f0", "music": ["skye_cuillin", -7.5, 8.0], "size": [W, H], "start": [330, 2090], "zones": {},
           "route": ROUTE, "side": SIDE, "fights": FIGHTS, "items": ITEMS, "exits": EXITS, "props": props}, open(OUT / "mountain.json", "w"), ensure_ascii=False, separators=(",", ":"))
# 곡은 막힌 입구가 무너질 때부터 흐르던 것(cave.py)이라 끊기지 않고 이어집니다
json.dump({"picture": "mountain.png", "walk": "mountain_walk.png", "water": "mountain_water.png", "sky": "ffffff", "music": ["world_op2", -10.0, 8.0], "size": [W, H], "start": BACK["start"], "zones": {},
           "great": True, "guest": ["reed", *BACK["reed"]], "plan": BACK["plan"], "fights": [], "items": [], "exits": [], "props": props}, open(OUT / "mountain_back.json", "w"), ensure_ascii=False, separators=(",", ":"))

# 눈에 보이는 것의 지도(tools/art/seen/mountain.png). 막힌 데와 걸을 수 있는 데가 똑같아 보이는 자리를 찾는 hems.py 가 읽습니다
from journey_ground import SHOWN, keep_seen

small = lambda a: cv2.resize(np.ascontiguousarray(a).astype(np.float32), (W // 4, H // 4), interpolation=cv2.INTER_AREA)
see = np.zeros((H // 4, W // 4), np.uint8)
see[small(edge) > 6] = SHOWN["길"]
see[small(wall & (tall > 30)) > 0.5] = SHOWN["절벽"]
see[small(wet) > 0.5] = SHOWN["물"]
keep_seen(see, "mountain")
