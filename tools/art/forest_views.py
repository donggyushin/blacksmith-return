"""붉은 안개 숲의 벼랑 너머로 보이는 안개의 바다(assets/map/fog_sea.webp. 맵 json 의 vista).

    uv run --no-project --with pillow --with numpy --with opencv-python-headless python tools/art/forest_views.py game/assets

벼랑 아래의 숲이 안개에 잠겨 우듬지만 섬처럼 떠 있습니다. 위로 갈수록 멀어서 작고 옅습니다. 나무는 게임의 물건 그대로입니다(assets/props).
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import journey_ground
from journey_ground import smooth

W, H = 2700, 1400
FAR, NEAR = np.array([248, 229, 222], np.float32), np.array([214, 172, 164], np.float32)      # 안개의 빛깔: 멀리(위)와 가까이(아래)
# 겹마다 (우듬지가 솟는 자리 y, 나무의 크기, 나무의 빛깔이 남는 몫, 사이의 간격 px)
ROWS = [(150, 0.26, 0.10, 66), (240, 0.32, 0.14, 84), (350, 0.40, 0.19, 104), (480, 0.50, 0.25, 132), (640, 0.62, 0.32, 168), (830, 0.76, 0.40, 214), (1060, 0.92, 0.49, 270), (1300, 1.0, 0.58, 330)]
TREES = ["maple_a", "amber_a", "maple_b", "maple_a", "birch_a", "amber_b", "maple_b", "maple_c", "bare_a", "birch_b"]


def crown(folder, name, size, flip):
    """나무 하나를 줄인 것. 잎의 빛깔을 네모로 모아 줄이고, 가장자리는 또렷하게 끊습니다."""
    a = np.array(Image.open(folder / f"{name}.png").convert("RGBA")).astype(np.float32)
    a = a[:, ::-1] if flip else a
    a[..., :3] *= a[..., 3:] / 255
    small = cv2.resize(a, None, fx=size, fy=size, interpolation=cv2.INTER_AREA)
    return small[..., :3] / np.maximum(small[..., 3:] / 255, 0.01), small[..., 3] > 120


def main():
    game = Path(sys.argv[1])
    rng = np.random.default_rng(23)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    n = lambda s, k, squash=2.4: journey_ground.noise(x, y * squash, s, k)
    fog = FAR + (NEAR - FAR) * smooth(y, 0, H)[..., None]
    fog = fog + (np.round((9 * n(520, 1) + 6 * n(190, 2)) / 3) * 3)[..., None] * np.array([1.0, 0.9, 0.86], np.float32)      # 덩이져 흐르는 결. 세 단계씩 끊어 도트 그림과 어울리게 합니다
    image = fog.copy()
    for k, (top, size, much, stride) in enumerate(ROWS):
        at = -120 + rng.uniform(0, stride)
        while at < W + 120:
            color, solid = crown(game / "props", TREES[rng.integers(len(TREES))], size * rng.uniform(0.86, 1.12), rng.random() < 0.5)
            h, w = solid.shape
            x0, y0 = int(at - w / 2), int(top + 34 * np.sin(at / 210 + k * 1.7) + rng.uniform(-26, 26) * size * 1.6)
            sunk = 1 - smooth(np.arange(h) / h, 0.10, 0.62)[:, None]                             # 아래로 갈수록 안개에 잠깁니다
            u, v = max(-y0, 0), max(-x0, 0)
            cut = slice(u, max(min(h, H - y0), u)), slice(v, max(min(w, W - x0), v))
            where = slice(y0 + cut[0].start, y0 + cut[0].stop), slice(x0 + cut[1].start, x0 + cut[1].stop)
            part, mix = image[where], (solid * sunk * much)[cut][..., None]
            image[where] = part * (1 - mix) + color[cut] * mix
            at += stride * rng.uniform(0.55, 1.5)
        # 겹 사이를 흐르는 안개의 띠
        band = np.exp(-((y - (top + 210 * size + 40 * np.sin(x / 260 + k))) / (120 * size + 30)) ** 2) * (0.62 + 0.38 * np.clip(n(300, 10 + k, 3.2), -1, 1))
        image = image + (fog - image) * np.clip(band, 0, 0.9)[..., None]
    out = game / "map/fog_sea.webp"
    Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(out, quality=92, method=6)
    print("안개의 바다", out.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
