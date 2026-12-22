"""굴의 바닥과 벽을 그립니다. cave.py(첫 방)와 den.py(큰 공터)가 함께 씁니다.

바닥의 모양(다각형들)에서 북쪽 벽은 바위 면으로 세우고, 나머지 바위는 어둠에 묻습니다. 어둠과 불빛은 게임이 입힙니다.
그림 폴더에 floor.png 와 wall.png 가 있으면 그것을, 없으면 산속 맵의 흙과 절벽(tiles/)을 임시로 씁니다.
"""
import cv2
import numpy as np
from PIL import Image

WALL = 235                                            # 북쪽 벽의 높이(화면 px)


def noise(shape, scale, seed):
    h, w = shape
    small = np.random.default_rng(seed).standard_normal((int(h / scale) + 4, int(w / scale) + 4)).astype(np.float32)
    big = cv2.resize(small, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)[:h, :w]
    return big / big.std()


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def picture(art, name):
    new = art / f"{name}.png"
    return new if new.exists() else art / "tiles" / f"{name}_0.png"


def tile(art, name, y, x):
    """그림을 뒤집어 이어 깔아 이음매가 보이지 않게 읽습니다."""
    a = np.array(Image.open(picture(art, name)).convert("RGB")).astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mod(y.astype(np.int64), 2 * h), np.mod(x.astype(np.int64), 2 * w)
    return a[np.where(yy < h, yy, 2 * h - 1 - yy), np.where(xx < w, xx, 2 * w - 1 - xx)]


def scatter(art, name, y, x, seed, size=230):
    """그림에서 여러 조각을 떼어 울퉁불퉁한 경계로 이어 깝니다. 같은 무늬가 되풀이되거나 비쳐 보이지 않습니다."""
    a = np.array(Image.open(picture(art, name)).convert("RGB")).astype(np.float32)
    r = np.random.default_rng(seed)
    ny, nx = y.shape[0] // size + 3, y.shape[1] // size + 3
    jy, jx = r.uniform(0.15, 0.85, (2, ny, nx)) * size
    oy, ox = r.integers(0, a.shape[0], (ny, nx)), r.integers(0, a.shape[1], (ny, nx))
    wy, wx = noise(y.shape, 24, seed + 1) * 15 + noise(y.shape, 6, seed + 2) * 5, noise(y.shape, 24, seed + 3) * 15 + noise(y.shape, 6, seed + 4) * 5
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


def paint(art, size, rooms):
    """(땅 그림, 걸을 자리)를 돌려줍니다. 그림은 아직 자르지 않은 실수라, 부른 쪽에서 더 어둡게 할 수 있습니다."""
    W, H = size
    new = (art / "floor.png").exists()
    FLOOR, CLIFF = ("floor", "wall") if new else ("dirt", "cliff")
    X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
    mask = np.zeros((H, W), np.uint8)
    for room in rooms:
        cv2.fillPoly(mask, [np.array(room, np.int32)], 1)
    inner = cv2.distanceTransform(np.pad(mask, 200, mode="edge"), cv2.DIST_L2, 5) - cv2.distanceTransform(1 - np.pad(mask, 200, mode="edge"), cv2.DIST_L2, 5)
    inner = inner[200:-200, 200:-200] + 11 * noise((H, W), 70, 1) + 5 * noise((H, W), 24, 2) + 1.6 * noise((H, W), 8, 3)
    floor = inner > 0
    # 북쪽 벽: 바닥의 위쪽 끝에서 WALL 만큼 올라간 자리. foot 은 그 벽이 바닥에 닿는 줄입니다
    foot = np.full((H, W), 10 ** 6, np.float32)
    below = np.full(W, 10 ** 6, np.float32)
    for y in range(H - 1, -1, -1):
        below = np.where(floor[y], y, below)
        foot[y] = below
    up = np.where(foot > 10 ** 5, 10 ** 6, foot - Y)
    brow = WALL + (14 * noise((H, W), 60, 4) + 6 * noise((H, W), 18, 5))[0][None, :]
    wall = ~floor & (up < brow)

    # --- 겉면 ----------------------------------------------------------------------
    dirt = scatter(art, FLOOR, Y, X, 40)
    grey = dirt.mean(-1, keepdims=True)
    ground = (dirt * 0.45 + grey * 0.55) * [0.98, 0.93, 1.0]
    ground *= (1 + 0.07 * noise((H, W), 150, 8) + 0.04 * noise((H, W), 40, 9))[..., None]
    ground *= (0.50 + 0.50 * smooth(inner, 0, 70))[..., None]                       # 벽 밑의 어둠
    path = smooth(inner, 45, 120)[..., None]                                        # 많이 밟힌 한가운데는 조금 밝음
    ground *= 0.92 + 0.14 * path
    rock = tile(art, CLIFF, Image.open(picture(art, CLIFF)).height - 1 - np.clip(up, 0, WALL * 2) if new else 1400 - up, X)
    stone = rock.mean(-1, keepdims=True)
    rock = rock * 0.45 + stone * 0.55 * [1.0, 0.95, 1.06]                           # 이끼와 햇빛의 색을 뺍니다
    face = rock * ((0.55 + 0.45 * smooth(up, 0, 60)) * (1 - 0.80 * smooth(up, WALL * 0.45, WALL)))[..., None]
    # 나머지 바위: 바닥 가까이만 윤곽이 보이고 곧 어둠에 묻힙니다
    top = tile(art, CLIFF, Y * 1.3 + 300, X + 170)
    top = top.mean(-1, keepdims=True) * [0.95, 0.90, 1.06]
    over = np.where(up < 10 ** 5, np.minimum(np.maximum(up - brow, 0), -inner), -inner)
    top = top * (0.34 * (1 - smooth(-inner, 4, 95)))[..., None]
    rim = (~floor & ~wall & (inner > -7))[..., None]
    top = np.where(rim, top * 1.9, top)
    image = np.where(floor[..., None], ground, np.where(wall[..., None], face, top))
    walk = ((inner > 16) & (Y > 150) & (Y < H - 50)).astype(np.uint8)
    walk &= cv2.erode(floor.astype(np.uint8), np.ones((9, 13), np.uint8))
    return image, walk
