"""밤의 대장간(맵 village_night)에만 쓰는 작은 그림들을 만듭니다: 걸이에 걸린 리드의 칼(칼집째), 발판을 밟은 풀무, 박자의 막대에 찍히는 망치 표시.

    uv run --no-project --with pillow --with numpy python -I tools/art/night_props.py <재료 폴더(round-2026-12-29-village/kit)> game/assets

리드의 칼은 리드의 그림(reed/unbelt.png)의 칼과 같은 빛깔, 같은 길이로 찍었습니다. 망치 표시는 metal_marks.py 의 도장과 같은 모양이고, 게임(ui/beat_bar.gd)이 빛깔을 입힙니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from metal_marks import STAMP

DARK, GRIP, COPPER = (30, 18, 20), (44, 34, 38), ((240, 176, 128), (196, 108, 62), (124, 58, 36))      # 테두리, 자루, 구리(밝은 쪽부터)
HIDE, SILVER = ((132, 80, 56), (96, 54, 42), (60, 34, 32)), ((226, 216, 208), (160, 146, 140), (112, 98, 96))
W, H, MID = 26, 104, 13


def sword():
    """칼집에 든 얇고 긴 칼. 날밑(걸이에 걸리는 자리)은 위에서 27번째 줄입니다."""
    a = np.zeros((H, W, 4), np.uint8)

    def band(top, bottom, half, shades):
        """가운데에서 좌우로 half 만큼, 왼쪽이 밝은 세로 띠. 둘레에는 한 줄의 테두리."""
        for y in range(top, bottom):
            wide = half(y) if callable(half) else half
            for x in range(MID - wide - 1, MID + wide + 1):
                edge = x in (MID - wide - 1, MID + wide)
                part = (x - (MID - wide)) / max(2 * wide - 1, 1)
                a[y, x] = (*(DARK if edge else shades[0] if part < 0.34 else shades[1] if part < 0.72 else shades[2]), 255)

    band(1, 8, lambda y: [2, 3, 3, 3, 3, 3, 2][y - 1], COPPER)
    a[0, MID - 2:MID + 2] = a[8, MID - 2:MID + 2] = (*DARK, 255)
    band(9, 25, 2, [tuple(c + 26 for c in GRIP), GRIP, DARK])
    for y in range(10, 25, 4):      # 자루에 감은 끈
        a[y, MID - 2:MID + 1] = (92, 74, 74, 255)
    a[24:30, 1:W - 1] = (*DARK, 255)
    for y, shade in ((25, COPPER[0]), (26, COPPER[1]), (27, COPPER[1]), (28, COPPER[2])):
        a[y, 2:W - 2] = (*shade, 255)
    a[24, 1] = a[24, W - 2] = a[29, 1] = a[29, W - 2] = 0
    band(30, 40, 4, SILVER)
    band(40, 94, lambda y: 4 if y < 72 else 3, HIDE)
    a[44:90, MID + 1] = (118, 42, 36, 255)      # 칼집을 따라 난 붉은 줄
    band(94, 101, lambda y: 3 if y < 97 else 2 if y < 100 else 1, SILVER)
    a[101, MID - 1:MID + 1] = (*DARK, 255)
    return Image.fromarray(a)


def stamp():
    """눌린 바닥은 검게, 도드라진 망치는 희게. 빛깔은 게임에서 곱합니다."""
    wide = max(map(len, STAMP))
    a = np.zeros((len(STAMP), wide, 4), np.uint8)
    for y, row in enumerate(STAMP):
        for x, dot in enumerate(row):
            if dot != ".":
                a[y, x] = (255, 255, 255, 255) if dot == "#" else (0, 0, 0, 255)
    return Image.fromarray(a)


def main():
    kit, to = Path(sys.argv[1]), Path(sys.argv[2])
    sword().save(to / "props/hang_reed.png", optimize=True)
    down = np.array(Image.open(kit / "bellows_down.png").convert("RGBA"))
    down[..., 3] = np.where(down[..., 3] > 127, 255, 0)
    down[down[..., 3] == 0] = 0
    Image.fromarray(down).save(to / "props/bellows_down.png", optimize=True)
    stamp().save(to / "ui/stamp.png", optimize=True)


if __name__ == "__main__":
    main()
