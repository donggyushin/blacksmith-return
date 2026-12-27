"""절벽 아래로 까마득히 내려다보이는 골짜기(굽이치는 강, 숲, 강가의 작은 밭)를 넣습니다. 나루터까지 가는 길과 나루터가 함께 쓰고, 게임에서는 땅보다 천천히 움직입니다(scripts/world/vista.gd).

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/valley.py <그림 폴더의 round-2026-12-28-journey/ferry/valley_paint.png> game/assets/map

valley.webp 는 codex 가 그린 그림을 두 배로 키운 것, valley_river.png 는 그 강물(흰 곳. 볕에 반짝이는 점이 흐름), mist_a~c.png 는 그 위를 흐르는 안개입니다.
그림이 맵보다 좁아 모자란 양옆과 아래는 뒤집어 잇습니다. 절벽에 거의 가려지는 자리입니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
from journey_ground import noise

W, H = 3600, 2100
CLEAR = 1.35                                          # 그림에 낀 안개를 걷어 내는 정도
HAZE, AIR = (128, 176, 190), (112, 156, 158)          # 그림의 안개 빛깔과, 걷어 낸 뒤의 가운데 빛깔


def mist(seed):
    """옅은 안개 한 덩이. 게임에서 두 배로 키워 쓰고, 가장자리는 네 단계로 끊어 도트에 맞춥니다."""
    X, Y = np.meshgrid(np.arange(420, dtype=np.float32), np.arange(170, dtype=np.float32))
    body = 1 - np.hypot((X - 210) / 205, (Y - 85) / 80)
    thick = body * 1.5 + 0.34 * noise(X, Y * 1.8, 62, seed) + 0.20 * noise(X, Y * 1.8, 24, seed + 1) + 0.10 * noise(X, Y * 1.8, 9, seed + 2) - 0.34
    thick = np.where(body < 0.02, 0, thick)
    alpha = np.select([thick > 0.95, thick > 0.62, thick > 0.34, thick > 0.10], [205, 150, 96, 46], 0)
    return Image.fromarray(np.dstack([np.full(X.shape, v) for v in (240, 247, 250)] + [alpha]).astype(np.uint8))


def main():
    out = Path(sys.argv[2])
    for k, seed in zip("abc", (70, 80, 90)):
        mist(seed).save(out / f"mist_{k}.png", optimize=True)
    a = np.array(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32)
    a = np.clip((a - np.array(HAZE)) * CLEAR + np.array(AIR), 0, 255).astype(np.uint8)
    big = Image.fromarray(a).resize((a.shape[1] * 2, a.shape[0] * 2), Image.NEAREST)
    side, back = (W - big.width) // 2, ImageOps.mirror(big)
    wide = Image.new("RGB", (W, H))
    wide.paste(back.crop((big.width - side, 0, big.width, big.height)), (0, 0))
    wide.paste(big, (side, 0))
    wide.paste(back.crop((0, 0, side, big.height)), (side + big.width, 0))
    wide.paste(ImageOps.flip(wide.crop((0, 2 * big.height - H, W, big.height))), (0, big.height))
    wide.save(out / "valley.webp", quality=90, method=4)
    b = np.array(wide).astype(int)[::2, ::2]
    blue = ndimage.binary_closing((b[..., 2] - b[..., 0] > 64) & (b[..., 2] > b[..., 1] + 8), iterations=3)
    part, count = ndimage.label(ndimage.binary_opening(blue, iterations=3))
    river = part == 1 + np.argmax(ndimage.sum(part > 0, part, range(1, count + 1)))      # 숲의 푸른 점은 버리고 큰 강만
    Image.fromarray((river * 255).astype(np.uint8)).save(out / "valley_river.png", optimize=True)
    print("골짜기", wide.size, f"강 {river.mean() * 100:.1f}%")


main()
