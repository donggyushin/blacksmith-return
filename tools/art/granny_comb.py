"""은빗을 꽂은 방앗간 할머니의 시트. 할머니의 시트(assets/characters/granny)에 작은 은빗을 그려 넣어 granny_comb 로 적습니다.

    uv run --no-project --with pillow --with numpy python tools/art/granny_comb.py game/assets/characters [--look 그림]

빗은 쪽머리의 앞쪽 밑동에 꽂혀 있습니다. 그래서 앞에서는 다 보이고, 뒤에서는 쪽 위로 둥근 등만 보입니다. 머리가 희어서 푸른 기가 도는 은빛에 짙은 테두리를 두르고, 한 바퀴에 한 번 반짝입니다.
숨을 쉬거나 걸을 때 머리가 움직인 만큼 빗도 함께 움직입니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

CELL = 256
INK, DARK, MID, LIGHT, GLINT = (30, 28, 42), (88, 98, 126), (160, 174, 200), (226, 234, 246), (255, 255, 255)
TONE = {"o": INK, "d": DARK, "m": MID, "l": LIGHT, "w": GLINT}
FRONT = [
    "...ooooooo...",
    "..olllllllo..",
    ".olmmlmlmmlo.",
    "olmdomodomdlo",
    "omo.o.o.o.omo",
    ".o.........o.",
]
SLANT = [      # 오른쪽 앞에서 본 것. 왼쪽 앞은 뒤집습니다
    "...oooooo..",
    "..olllllmo.",
    ".olmlmlmmdo",
    "olmdomodmdo",
    "omo.o.o.odo",
    ".o.......o.",
]
SIDE = [
    "..ooo..",
    ".olllo.",
    ".olmmo.",
    "olmmdo.",
    "olmdo..",
    "omdo...",
    ".oo....",
]
BACK = [      # 쪽 위로 보이는 둥근 등
    "...ooooooo...",
    "..olllllllo..",
    ".olmmmmmmmdo.",
]
BACK_SLANT = [
    "..oooooo..",
    ".ollllmdo.",
    "olmmmmmddo",
]
# 줄마다 [그림, 뒤집는지, 쪽의 가운데(가로), 머리 꼭대기에서 내려온 만큼]. 가로는 그 줄 첫 장의 두 끝의 가운데를 0 으로 봅니다
AT = [[FRONT, False, 1, 5], [SLANT, False, -2, 4], [SIDE, False, -1, 4], [BACK_SLANT, False, -4, -2], [BACK, False, 0, -2], [BACK_SLANT, True, 5, -2], [SIDE, True, 3, 4], [SLANT, True, 3, 4]]


def stamp(cell, art, flip, x, y):
    """cell 의 (x, y) 를 위쪽 가운데로 삼아 그립니다."""
    rows = [row[::-1] for row in art] if flip else art
    left = x - len(rows[0]) // 2
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != ".":
                cell[y + j, left + i] = (*TONE[c], 255)


def sparkle(cell, x, y, big):
    for dx, dy in [(0, 0)] + ([(1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2), (0, -2)] if big else [(1, 0), (-1, 0), (0, 1), (0, -1)]):
        cell[y + dy, x + dx] = (*GLINT, 255)


def moved(first, cell):
    """첫 장의 머리가 이 장에서 옮겨 간 만큼 (x, y)."""
    a = first[..., :3].astype(int) * (first[..., 3:] > 0)
    top = int(np.where((first[..., 3] > 0).any(1))[0][0])
    xs = np.where((first[top:top + 30, :, 3] > 0).any(0))[0]
    box = (slice(top, top + 28), slice(xs[0], xs[-1] + 1))
    best, at = None, (0, 0)
    for dy in range(-6, 7):
        for dx in range(-6, 7):
            b = np.roll(cell, (-dy, -dx), (0, 1))
            off = np.abs(a[box] - b[box][..., :3].astype(int) * (b[box][..., 3:] > 0)).sum()
            if best is None or off < best:
                best, at = off, (dx, dy)
    return at


def dress(sheet):
    a = np.array(sheet.convert("RGBA"))
    for r in range(8):
        frames = [a[r * CELL:(r + 1) * CELL, f * CELL:(f + 1) * CELL] for f in range(a.shape[1] // CELL)]
        frames = [f for f in frames if f[..., 3].any()]
        if not frames:
            continue
        first = frames[0].copy()
        ys, xs = np.where(first[..., 3] > 0)
        art, flip, aside, down = AT[r]
        x, y = (int(xs.min()) + int(xs.max())) // 2 + aside, int(ys.min()) + down
        spots = [moved(first, f) for f in frames]
        for i, (cell, (dx, dy)) in enumerate(zip(frames, spots)):
            stamp(cell, art, flip, x + dx, y + dy)
            if i in (1, 2, 3):
                sparkle(cell, x + dx + (4 if flip else -4), y + dy + 1, i == 2)
    return Image.fromarray(a)


if __name__ == "__main__":
    root = Path(sys.argv[1])
    (root / "granny_comb").mkdir(exist_ok=True)
    made = {}
    for path in sorted((root / "granny").glob("*.png")):
        made[path.stem] = dress(Image.open(path))
        made[path.stem].save(root / "granny_comb" / path.name, optimize=True)
        print(path.stem, made[path.stem].size)
    if "--look" in sys.argv:
        look = Image.new("RGBA", (8 * 230, 3 * 250), (95, 112, 85, 255))
        for j, (motion, f) in enumerate((("idle", 0), ("idle", 2), ("walk", 3))):
            for r in range(8):
                c = made[motion].crop((f * CELL, r * CELL, (f + 1) * CELL, (r + 1) * CELL))
                b = c.getbbox()
                look.alpha_composite(c.crop(((b[0] + b[2]) // 2 - 28, b[1] - 3, (b[0] + b[2]) // 2 + 28, b[1] + 57)).resize((224, 240), Image.NEAREST), (r * 230, j * 250))
        look.save(sys.argv[sys.argv.index("--look") + 1])
