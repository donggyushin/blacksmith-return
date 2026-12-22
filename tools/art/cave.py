"""동굴 안의 바닥과 벽을 그립니다. 바닥의 모양(ROOMS)에서 북쪽 벽은 바위 면으로 세우고, 나머지 바위는 어둠에 묻습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/cave.py <그림 폴더> <내보낼 폴더>

나오는 것: cave.png(땅과 벽. 어둠과 불빛은 게임이 입힘), cave_walk.png(걸을 자리), cave.json(물건, 불, 졸개의 자리).
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H = 1800, 1500
WALL = 235                                            # 북쪽 벽의 높이(화면 px)
# 바닥: 다각형들을 합친 모양입니다. 화면 자리로 적습니다
ROOMS = [
    [(330, 790), (420, 610), (640, 520), (930, 505), (1180, 560), (1350, 660), (1370, 850), (1220, 1000), (930, 1060), (600, 1060), (400, 960)],
    [(520, 980), (740, 980), (725, 1200), (735, 1560), (505, 1560), (530, 1200)],            # 남쪽: 입구에서 들어오는 길
    [(1150, 700), (1220, 520), (1290, 330), (1300, -60), (1500, -60), (1490, 360), (1400, 600), (1360, 760)],   # 북동쪽: 더 깊은 곳으로 가는 길
]
BRAZIERS = [[890, 600], [455, 905], [1300, 690]]
X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))


def noise(scale, seed):
    small = np.random.default_rng(seed).standard_normal((int(H / scale) + 4, int(W / scale) + 4)).astype(np.float32)
    big = cv2.resize(small, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)[:H, :W]
    return big / big.std()


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def tile(name, y, x):
    """그림을 뒤집어 이어 깔아 이음매가 보이지 않게 읽습니다."""
    a = np.array(Image.open(ART / "tiles" / f"{name}_0.png").convert("RGB")).astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mod(y.astype(np.int64), 2 * h), np.mod(x.astype(np.int64), 2 * w)
    return a[np.where(yy < h, yy, 2 * h - 1 - yy), np.where(xx < w, xx, 2 * w - 1 - xx)]


def scatter(name, y, x, seed, size=230):
    """그림에서 여러 조각을 떼어 울퉁불퉁한 경계로 이어 깝니다. 같은 무늬가 되풀이되거나 비쳐 보이지 않습니다."""
    a = np.array(Image.open(ART / "tiles" / f"{name}_0.png").convert("RGB")).astype(np.float32)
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
up = foot - Y
brow = WALL + (14 * noise(60, 4) + 6 * noise(18, 5))[0][None, :]
wall = ~floor & (up < brow)

# --- 겉면 ----------------------------------------------------------------------
dirt = scatter("dirt", Y, X, 40)
grey = dirt.mean(-1, keepdims=True)
ground = (dirt * 0.45 + grey * 0.55) * [0.98, 0.93, 1.0]
ground *= (1 + 0.07 * noise(150, 8) + 0.04 * noise(40, 9))[..., None]
ground *= (0.50 + 0.50 * smooth(inner, 0, 70))[..., None]                       # 벽 밑의 어둠
path = smooth(inner, 45, 120)[..., None]                                        # 많이 밟힌 한가운데는 조금 밝음
ground *= 0.92 + 0.14 * path
rock = tile("cliff", 1400 - up, X)
stone = rock.mean(-1, keepdims=True)
rock = rock * 0.45 + stone * 0.55 * [1.0, 0.95, 1.06]                           # 이끼와 햇빛의 색을 뺍니다
face = rock * ((0.55 + 0.45 * smooth(up, 0, 60)) * (1 - 0.80 * smooth(up, WALL * 0.45, WALL)))[..., None]
# 나머지 바위: 바닥 가까이만 윤곽이 보이고 곧 어둠에 묻힙니다
top = tile("cliff", Y * 1.3 + 300, X + 170)
top = top.mean(-1, keepdims=True) * [0.95, 0.90, 1.06]
over = np.where(up < 10 ** 5, np.minimum(np.maximum(up - brow, 0), -inner), -inner)
top = top * (0.34 * (1 - smooth(-inner, 4, 95)))[..., None]
rim = (~floor & ~wall & (inner > -7))[..., None]
top = np.where(rim, top * 1.9, top)
image = np.where(floor[..., None], ground, np.where(wall[..., None], face, top))
# 북동쪽 길은 안으로 들어갈수록 어둠에 잠깁니다
deep = (X > 1150) & (Y < 420)
image = np.where(deep[..., None], image * (0.10 + 0.90 * smooth(Y, 40, 300))[..., None], image)

# --- 걸을 자리 -------------------------------------------------------------------
walk = ((inner > 16) & (Y > 150) & (Y < H - 50)).astype(np.uint8)
walk &= cv2.erode(floor.astype(np.uint8), np.ones((9, 13), np.uint8))
PROPS = [["rock1", 1010, 850, False, 0.85], ["rock3", 1075, 885, True, 0.8], ["rock2", 380, 780, False, 0.8], ["rock4", 1180, 960, False, 0.8],
         ["rock3", 560, 1130, False, 0.7]]
FIGHTS = [{"name": "watch", "sneak": True, "enemies": [["sword", 770, 720, "N"]], "retry": [620, 1290]}]
Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(OUT / "cave.png", compress_level=6)
Image.fromarray((cv2.resize(walk, (W // 4, H // 4), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8) * 255).save(OUT / "cave_walk.png", optimize=True)
# lamps: 불꽃 없이 비추기만 하는 빛 [x, y, 폭, 세기, 색]. 굴 입구로 드는 저녁빛입니다
json.dump({"picture": "cave.png", "walk": "cave_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": [620, 1400], "zones": {},
           "braziers": BRAZIERS, "lamps": [[620, 1520, 900, 0.8, "e8b8c8"]], "music": ["drums_of_the_deep", -1.0, 8.0], "fights": FIGHTS, "items": [["potion", 400, 700]], "props": PROPS},
          open(OUT / "cave.json", "w"), ensure_ascii=False, separators=(",", ":"))
spots = {"start": (620, 1400), "foe": (770, 720), "exit": (1395, 200), "potion": (400, 700)}
print("걸을 자리", {k: int(walk[y, x]) for k, (x, y) in spots.items()})
