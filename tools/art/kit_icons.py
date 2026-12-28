"""codex 가 64px 로 그린 아이콘을 화면의 칸에 맞는 크기(40px)로 줄여 assets/ui 에 넣습니다.

    uv run --no-project --with pillow --with numpy python tools/art/kit_icons.py <그림 폴더>/round-2026-12-29-village/kit game/assets/ui icon_reed icon_spoon sword_mark:38

이름 뒤에 ":크기" 를 적으면 긴 쪽을 그 크기로 줄입니다.

화면의 작은 칸(button_small)은 안쪽이 34px 라, 64px 그대로 넣으면 틀을 넘고 게임에서 줄이면 뭉개집니다. 줄인 뒤 색을 다시 모으고 어두운 테두리를 한 줄 둘러 다른 아이콘과 맞춥니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SIDE = 40
INK = (24, 14, 20, 255)


def shrink(image, side=SIDE):
    """긴 쪽을 side 로 줄인 그림. 바깥에 어두운 테두리 한 줄이 더 붙습니다."""
    image = image.crop(image.getbbox())
    k = side / max(image.size)
    w, h = round(image.width * k), round(image.height * k)
    a = np.array(image).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    small = np.array(Image.fromarray(a.astype(np.uint8)).resize((w, h), Image.LANCZOS)).astype(float)
    solid = small[..., 3] > 120
    rgb = np.clip((small[..., :3] / np.maximum(small[..., 3:], 1) * 255 - 128) * 1.12 + 132, 0, 255)      # 줄이며 흐려진 만큼 또렷하게
    rgb[~solid] = 0
    rgb = np.array(Image.fromarray(rgb.astype(np.uint8)).quantize(28, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
    out = np.zeros((h + 2, w + 2, 4), np.uint8)
    out[1:-1, 1:-1][solid] = np.dstack([rgb, np.full((h, w), 255, np.uint8)])[solid]
    inside = np.pad(solid, 1)
    rim = np.zeros_like(inside)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        rim |= np.roll(inside, (dy, dx), (0, 1))
    out[rim & ~inside] = INK
    return Image.fromarray(out)


if __name__ == "__main__":
    kit, to = Path(sys.argv[1]), Path(sys.argv[2])
    for name in sys.argv[3:]:
        name, _, side = name.partition(":")
        image = shrink(Image.open(kit / f"{name}.png").convert("RGBA"), int(side or SIDE))
        image.save(to / f"{name}.png", optimize=True)
        print(name, image.size)
