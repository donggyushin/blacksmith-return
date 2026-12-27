"""절벽 아래로 멀리 내려다보이는 계곡(숲과 굽이치는 강)을 그립니다. 나루터까지 가는 길과 나루터가 함께 쓰고, 게임에서는 땅보다 천천히 움직입니다(scripts/world/vista.gd).

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/valley.py <재료 폴더> <내보낼 폴더>

valley.webp 는 그림, valley_river.png 는 강물(흰 곳), mist_a~c.png 는 그 위를 흐르는 안개입니다. 가까운 땅에 쓴 나무와 풀을 작게 줄여 심으므로 그림체가 이어지고,
멀수록 푸르스름하게 잠기게 하여 가까운 땅과 헷갈리지 않습니다.
"""
import sys
import time
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import journey_ground as g
from journey_ground import noise, smooth

W, H = 3600, 2100
HAZE = np.array([136, 178, 196], np.float32)
# 강: (x, y, 너비의 절반). 북쪽(위)에서 남쪽으로 흐릅니다. 곁가지는 본류로 들어옵니다
RIVER = [(1980, -80, 60), (1890, 180, 64), (1640, 400, 74), (1560, 640, 70), (1760, 860, 80), (2040, 1040, 92), (2010, 1290, 88), (1740, 1470, 96), (1610, 1720, 104), (1760, 1960, 112), (1900, 2200, 120)]
BROOKS = [[(-60, 90, 22), (260, 190, 26), (520, 300, 28), (800, 420, 32), (1100, 470, 36), (1400, 560, 40), (1580, 640, 44)], [(3680, 300, 24), (3400, 400, 26), (3100, 560, 30), (2820, 700, 34), (2560, 860, 38), (2260, 980, 42), (2050, 1060, 46)], [(-60, 1830, 24), (320, 1800, 28), (700, 1720, 32), (1000, 1620, 36), (1330, 1640, 40), (1600, 1700, 46)]]


def course(points, X, Y):
    """물길의 가장자리까지의 거리. 안쪽이 음수."""
    best = np.full(X.shape, 1e9, np.float32)
    for (ax, ay, aw), (bx, by, bw) in zip(points, points[1:]):
        dx, dy = bx - ax, by - ay
        t = np.clip(((X - ax) * dx + (Y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
        best = np.minimum(best, np.hypot(X - ax - t * dx, (Y - ay - t * dy) * 1.25) - (aw + (bw - aw) * t))
    return best


def curve(points, n=14):
    """꺾은선을 부드럽게 휩니다."""
    p = np.array([points[0]] + list(points) + [points[-1]], np.float32)
    out = []
    for k in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = p[k - 1:k + 3]
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out + [tuple(p[-1])]


def mist(seed):
    """옅은 안개 한 덩이. 게임에서 두 배로 키워 쓰고, 가장자리는 네 단계로 끊어 도트에 맞춥니다."""
    X, Y = np.meshgrid(np.arange(420, dtype=np.float32), np.arange(170, dtype=np.float32))
    body = 1 - np.hypot((X - 210) / 205, (Y - 85) / 80)
    thick = body * 1.5 + 0.34 * noise(X, Y * 1.8, 62, seed) + 0.20 * noise(X, Y * 1.8, 24, seed + 1) + 0.10 * noise(X, Y * 1.8, 9, seed + 2) - 0.34
    thick = np.where(body < 0.02, 0, thick)
    alpha = np.select([thick > 0.95, thick > 0.62, thick > 0.34, thick > 0.10], [205, 150, 96, 46], 0)
    return Image.fromarray(np.dstack([np.full(X.shape, v) for v in (240, 247, 250)] + [alpha]).astype(np.uint8))


def main():
    for k, seed in zip("abc", (70, 80, 90)):
        mist(seed).save(Path(sys.argv[2]) / f"mist_{k}.png", optimize=True)
    if "--mist" in sys.argv:
        return
    g.KIT, out, begun = Path(sys.argv[1]), Path(sys.argv[2]), time.time()
    X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
    wobble = 16 * noise(X, Y, 90, 1) + 7 * noise(X, Y, 30, 2) + 2.5 * noise(X, Y, 9, 3)
    water = np.minimum(course(curve(RIVER), X, Y) + wobble, np.minimum.reduce([course(curve(p), X, Y) for p in BROOKS]) + wobble * 0.55)
    # 땅: 작게 줄인 풀 그림. 물가는 밝은 자갈밭
    small = {k: cv2.resize(g.sheet(k), None, fx=0.30, fy=0.24, interpolation=cv2.INTER_AREA) for k in ("t_meadow", "t_glade", "t_path")}

    def lay(name):
        a = small[name]
        h, w = a.shape[:2]
        yy, xx = np.mod(Y.astype(int), 2 * h), np.mod(X.astype(int), 2 * w)
        return a[np.where(yy < h, yy, 2 * h - 1 - yy), np.where(xx < w, xx, 2 * w - 1 - xx)]
    thick = noise(X, Y, 260, 7) + 0.5 * noise(X, Y, 90, 8) + 0.9 * smooth(water, 30, 330) - 0.55      # 숲이 우거진 정도. 물가에서 멀수록 우거집니다
    image = np.where((thick > -0.1)[..., None], lay("t_glade") * [0.86, 0.90, 0.80], lay("t_meadow") * [0.98, 0.96, 0.90])
    bank = water + 5 * noise(X, Y, 14, 9)
    image = np.where((bank < 20)[..., None], lay("t_path") * [0.98, 1.0, 1.0], image)
    hill = noise(X, Y, 420, 10) + 0.4 * noise(X, Y, 150, 11)      # 완만한 언덕의 볕과 그늘
    lit = cv2.Sobel(cv2.GaussianBlur(hill, (0, 0), 14), cv2.CV_32F, 1, 0, ksize=3) + 0.5 * cv2.Sobel(cv2.GaussianBlur(hill, (0, 0), 14), cv2.CV_32F, 0, 1, ksize=3)
    image = image * (1 + np.clip(lit * 9, -0.20, 0.22))[..., None]
    # 강물
    deep = -water
    tile = cv2.resize(g.sheet("t_water"), None, fx=0.45, fy=0.36, interpolation=cv2.INTER_AREA)
    h, w = tile.shape[:2]
    yy, xx = np.mod(Y.astype(int), 2 * h), np.mod(X.astype(int), 2 * w)
    pool = tile[np.where(yy < h, yy, 2 * h - 1 - yy), np.where(xx < w, xx, 2 * w - 1 - xx)]
    shore = smooth(26 - deep, 0, 26)[..., None]
    pool = pool * (1 - 0.40 * shore) + np.array([176, 226, 214]) * 0.40 * shore
    pool = np.where(((deep > 0) & (deep < 2.4))[..., None], np.array([222, 242, 238]), pool)
    foam = noise(X, Y * 0.55, 9, 13) + 0.7 * noise(X, Y * 0.55, 4, 14) - 2.05 - 0.9 * smooth(np.abs(noise(X, Y, 700, 15)), 0.0, 0.9)
    pool = np.where((foam > 0)[..., None], np.array([226, 244, 244]), pool)
    image = np.where((deep > 0)[..., None], pool, image)
    # 나무: 가까운 땅의 나무를 1/5 쯤으로 줄여 북쪽부터 심습니다
    trees = []
    for name, tall in (("pine_a", 42), ("pine_b", 38), ("pine_c", 34), ("oak_a", 33), ("oak_b", 30), ("pine_a", 36)):
        a = g.piece(name)[0]
        k = tall / a.shape[0]
        flat = a.astype(np.float32)
        flat[..., :3] *= flat[..., 3:] / 255
        s = cv2.resize(flat, (max(1, round(a.shape[1] * k)), tall), interpolation=cv2.INTER_AREA)
        s[..., :3] /= np.maximum(s[..., 3:], 1) / 255
        s[..., 3] = np.where(s[..., 3] > 110, 255, 0)
        trees += [s, s[:, ::-1]]
    rng = np.random.default_rng(5)
    spots = []
    for y in range(-6, H + 50, 13):
        for x in range(-10, W + 10, 19):
            px, py = x + rng.uniform(0, 19), y + rng.uniform(0, 13)
            ix, iy = int(np.clip(px, 0, W - 1)), int(np.clip(py, 0, H - 1))
            if water[iy, ix] > 30 and rng.random() < smooth(thick[iy, ix], -0.25, 0.5) * 0.92 + 0.012:
                spots.append((py, px))
    spots.sort()
    shade = np.ones((H, W), np.float32)
    for py, px in spots:                                # 나무 아래의 그늘(오른쪽 아래로)
        cv2.ellipse(shade, (int(px + 9), int(py - 1)), (14, 6), 0, 0, 360, 0.66, -1)
    image = image * np.where(deep > 0, 1, cv2.GaussianBlur(shade, (0, 0), 1.2))[..., None]
    tint = noise(X, Y, 130, 21)
    for py, px in spots:
        ix, iy = int(np.clip(px, 0, W - 1)), int(np.clip(py, 0, H - 1))
        conifer = tint[iy, ix] + rng.normal(0, 0.5) > -0.35
        t = trees[int(rng.choice([0, 1, 2, 3, 4, 5, 10, 11]) if conifer else rng.choice([6, 7, 8, 9]))]
        h, w = t.shape[:2]
        x0, y0 = int(px - w / 2), int(py - h + 3)
        l, u, r, b = max(x0, 0), max(y0, 0), min(x0 + w, W), min(y0 + h, H)
        if l >= r or u >= b:
            continue
        part = t[u - y0:b - y0, l - x0:r - x0]
        bright = 0.98 + 0.16 * float(np.clip(tint[iy, ix], -1, 1)) + float(np.clip(lit[iy, ix] * 7, -0.18, 0.2)) + rng.uniform(-0.07, 0.07)
        image[u:b, l:r] = np.where(part[..., 3:] > 0, part[..., :3] * bright, image[u:b, l:r])
    # 멀리 있는 땅이라 푸르스름하게 잠깁니다. 물은 조금 더 또렷합니다
    veil = 0.40 + 0.10 * smooth(noise(X, Y, 500, 31) + 0.4 * noise(X, Y, 180, 32), 0.2, 1.4) - 0.10 * (deep > 0)
    image = np.clip(image, 0, 255)
    image = (image - 118) * 0.86 + 118
    image = image * (1 - veil[..., None]) + HAZE * veil[..., None]
    Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(out / "valley.webp", quality=90, method=4)
    Image.fromarray(((deep > 1) * 255).astype(np.uint8)).resize((W // 2, H // 2), Image.NEAREST).save(out / "valley_river.png", optimize=True)
    print(f"나무 {len(spots)}그루, {time.time() - begun:.0f}초")


if __name__ == "__main__":
    main()
