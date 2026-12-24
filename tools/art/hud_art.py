"""화면 틀과 아이콘을 게임 크기의 조각으로 만듭니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/hud_art.py <그림 폴더> <내보낼 폴더>

그림 폴더의 raw/ 에는 PixelLab 이 그린 원본이 있습니다. 여기서는 오려 내고, 체력을 채울 그림만 틀의 홈 모양에 맞춰 그립니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

SRC, OUT = Path(sys.argv[1]) / "raw", Path(sys.argv[2])
PICK = {"attack": 0, "roll": 3, "potion": 14, "bag": 9}


def load(name):
    return Image.open(SRC / f"{name}.png").convert("RGBA")


def hollow(image, at):
    """at 에서 이어진 같은 빛깔의 빈 자리."""
    a = np.array(image).astype(int)
    same = (abs(a[..., :3] - a[at[1], at[0], :3]).max(-1) < 14) & (a[..., 3] > 200)
    label, _ = ndimage.label(same)
    return label == label[at[1], at[0]]


def health():
    frame = load("barA_0")
    box = frame.getbbox()
    slot = hollow(frame, (200, 80))
    frame.crop(box).save(OUT / "health_frame.png")
    ys, xs = np.where(slot)
    top, tall = ys.min(), ys.max() - ys.min() + 1
    # 위쪽은 틀의 그늘, 그 아래는 빛을 받은 자리, 아래로 갈수록 어두운 붉은 유리
    rows = ["4a1016", "7d1c1f", "f6a274", "ee7a55", "e5593f", "dc4a38", "d04034", "c43730", "b72f2c", "a92829", "982226", "861d23", "731820", "5f141c"]
    ramp = np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in rows])
    rng = np.random.default_rng(3)
    wave = ndimage.gaussian_filter(rng.standard_normal(slot.shape), (1.6, 9), mode="wrap")
    wave /= wave.std()
    art = np.zeros((*slot.shape, 4), np.uint8)
    for y, x in zip(ys, xs):
        step = (y - top) / (tall - 1) * (len(rows) - 1)
        if step > 2.5:
            step = max(2.5, step + 0.8 * wave[y // 2 * 2, x // 2 * 2])
        art[y, x] = [*ramp[int(np.clip(round(step), 0, len(rows) - 1))], 255]
    Image.fromarray(art).crop(box).save(OUT / "health_fill.png")
    lag = np.zeros_like(art)
    lag[slot] = [243, 217, 176, 255]
    Image.fromarray(lag).crop(box).save(OUT / "health_lag.png")
    hole = hollow(frame, (75, 83))
    hy, hx = np.where(hole)
    print("health", frame.crop(box).size, "홈", (xs.min() - box[0], top - box[1], xs.max() - xs.min() + 1, tall), "가운데", ((hx.min() + hx.max()) // 2 - box[0], (hy.min() + hy.max()) // 2 - box[1]))


def emblem():
    """테두리를 뺀 안쪽만 둥글게 오립니다. 틀에 이미 테두리가 있습니다."""
    a = np.array(load("emblem_3"))
    b = load("emblem_3").getbbox()
    cx, cy = (b[0] + b[2] - 1) / 2, (b[1] + b[3] - 1) / 2
    y, x = np.mgrid[:a.shape[0], :a.shape[1]]
    a[np.hypot(x - cx, y - cy) > 26.5] = 0
    image = Image.fromarray(a)
    image.crop(image.getbbox()).save(OUT / "icon_emblem.png")


CHARS = Path.home() / "Documents/blacksmith-return-art"
# 초상화: (게임의 인물 그림, 둥근 자리의 한가운데에 올 그림의 자리, 바깥 지름, 테의 밝은 색과 어두운 색, 바탕의 어두운 색과 밝은 색)
PLATES = {
    "hero": (CHARS / "round-2026-12-22-hero-pixellab/raw/s7/Longsword/rotations/south-east.png", (131, 77), 50,
             (236, 200, 128), (150, 104, 52), (40, 26, 34), (150, 78, 38)),
    "reed": (CHARS / "round-2026-12-24-companion/pixellab/raw/Idle/rotations/south.png", (134, 65), 42,
             (160, 204, 216), (76, 120, 138), (26, 32, 42), (62, 96, 110)),
}


def plate(name):
    """체력 칸의 초상화. 게임의 인물 그림의 머리와 어깨를 크기 그대로 둥글게 오려 얇은 테를 두릅니다.
    테는 바깥의 어두운 선 1px, 빛깔 2px(위가 밝고 아래가 어두움), 안쪽의 어두운 선 1px 입니다."""
    source, at, size, light, dark, low, high = PLATES[name]
    body = Image.open(source).convert("RGBA")
    c = (size - 1) / 2
    y, x = np.mgrid[:size, :size]
    far = np.hypot(x - c, y - c)
    glow = np.round(np.clip(1.0 - np.hypot(x - c, y - size * 0.78) / (size * 0.75), 0.0, 1.0) * 5) / 5      # 층이 지게 해서 도트 그림처럼
    back = np.array(low) + glow[..., None] * (np.array(high) - np.array(low))
    image = Image.fromarray(np.dstack([back, np.full((size, size), 255.0)]).astype(np.uint8))
    half = size // 2
    image.alpha_composite(body.crop((at[0] - half, at[1] - half, at[0] - half + size, at[1] - half + size)))
    a = np.array(image)
    r = size / 2
    ink = [26, 18, 22, 255]
    a[far > r - 4.5] = ink
    ring = (far > r - 3.5) & (far <= r - 1.5)
    tone = np.clip((y - c) / r * 0.9 + (x - c) / r * 0.35, -1, 1)[..., None]       # 왼쪽 위에서 빛이 듭니다
    shade = np.where(tone < -0.3, np.array(light), np.where(tone > 0.45, np.array(dark), (np.array(light) * 0.55 + np.array(dark) * 0.45)))
    a[ring, :3] = shade[ring].astype(np.uint8)
    a[far > r - 0.5] = 0
    Image.fromarray(a).save(OUT / f"plate_{name}.png")
    print(f"plate_{name}", (size, size))


def plaque():
    """안내 창. 위아래의 마름모는 늘어나지 않게 따로 떼어 냅니다."""
    image = load("plaque_0")
    a = np.array(image.crop(image.getbbox()))
    mid = a.shape[1] // 2
    edge = np.where(a[:, 60, 3] > 0)[0]
    a_cut = a[edge.min():edge.max() + 1]
    gem = a[: 2 * edge.min() + 16, mid - 16:mid + 16].copy()
    for x in range(mid - 20, mid + 20):
        a[:, x] = a[:, mid - 24]
    plain = Image.fromarray(a).crop((0, 0, a.shape[1], a.shape[0]))
    plain = plain.crop(plain.getbbox())
    plain.save(OUT / "plaque.png")
    # 마름모 밖의 판과 테두리는 지웁니다
    h, w = gem.shape[:2]
    ys = np.where(np.any(gem[:, w // 2 - 1:w // 2 + 1, 3] > 0, axis=1))[0]
    top = ys.min()
    yy, xx = np.mgrid[:h, :w]
    gem[np.abs(xx - (w - 1) / 2) + np.abs(yy - (top + 11.5)) > 12.5] = 0
    g = Image.fromarray(gem)
    g.crop(g.getbbox()).save(OUT / "plaque_gem.png")
    print("plaque", plain.size, "gem", g.getbbox(), a_cut.shape)


def crop(name, out):
    image = load(name)
    image = image.crop(image.getbbox())
    image.save(OUT / f"{out}.png")
    print(out, image.size)


OUT.mkdir(parents=True, exist_ok=True)
health()
emblem()
for who in PLATES:
    plate(who)
plaque()
crop("ring_0", "button_big")
crop("slot_1", "button_small")
crop("cell_5", "cell")
crop("cap_9", "key")
crop("key_0", "key_small")
for name, n in PICK.items():
    crop(f"{name}_{n}", f"icon_{name}")
