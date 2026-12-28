"""숯가마의 두목 노릇을 하는 졸개가 뒤집어쓴 냄비를 게임에 넣습니다. 냄비는 칼 든 졸개의 그림에 덧그리지 않고 따로 얹어, 맞으면 들썩이고 벗을 수도 있습니다(scripts/actors/pot.gd).

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/pot_sheets.py <그림 폴더(round-2026-12-29-village/bandits)> game/assets/characters

pot/pot.png     냄비 세 장(앞·옆·뒤. 칸 160x80, 머리의 가운데가 (80, 46))
pot/heads.json  {동작: [줄마다 [칸마다 [x, y, 기울기(도)]]]}  칼 든 졸개의 시트에서 머리가 놓인 자리. 칸 256 안의 자리이고, 기울기는 시계 방향입니다

냄비를 쓴 졸개는 PixelLab 으로 칼 든 졸개의 서 있는 그림(ref/)에 냄비만 씌운 것(raw/keys/pot3_*.png)이고, 거기서 냄비만 오립니다.
머리의 자리는 붉은 두건의 둥근 윗부분을 본으로 삼아 칸마다 찾습니다. 본이 맞지 않는 칸(넘어지고 누운 것)은 HAND 에 손으로 적었습니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.signal import fftconvolve

RIM = {"S": 74, "E": 72, "N": 75}      # 그림(224)에서 냄비의 테두리가 끝나는 높이
CELL, SIZE, MIDDLE = 256, (160, 80), (80, 46)
MOTIONS = {"idle": 15, "walk": 15, "atk": 15, "hurt": 60, "reel": 60, "yield": 15, "down": 60}      # 동작마다 머리가 기울 수 있는 각도
HAND = {("down", 0, 0): [126, 67, 0], ("down", 0, 1): [129, 91, 0], ("down", 1, 1): [66, 170, -90], ("down", 2, 1): [125, 176, 180]}


def red(a):
    r, g, b = (a[..., i].astype(int) for i in range(3))
    return (a[..., 3] > 128) & (r > 95) & (r - g > 60) & (r - b > 50) & (g < 90)


def biggest(mask, link=None):
    lab, n = ndimage.label(mask, link)
    return lab == 1 + np.argmax(ndimage.sum(mask, lab, range(1, n + 1)))


def cut(art):
    """냄비만 오립니다. 색이 없는 쇠라서, 붉은 두건과 살빛과는 채도로 갈립니다."""
    c = art[..., :3].astype(int)
    mask = (art[..., 3] > 128) & (c.max(-1) - c.min(-1) < 34)
    return biggest(mask, np.ones((3, 3)))


def model(ref):
    """머리를 찾을 본: 두건의 둥근 윗부분은 1, 그 바로 바깥의 빈 곳은 -1. 본의 가운데와 함께 돌려줍니다."""
    cloth = red(ref)
    cloth[95:] = False
    dome = ndimage.binary_dilation(biggest(ndimage.binary_opening(cloth, np.ones((5, 5))))) & cloth
    ys, xs = np.where(biggest(ndimage.binary_opening(cloth, np.ones((5, 5)))))
    x, y = round((xs.min() + xs.max() + 1) / 2), round((ys.min() + ys.max() + 1) / 2 + 3)
    air = ndimage.binary_dilation(dome, iterations=5) & (ref[..., 3] <= 128) & (np.arange(ref.shape[0])[:, None] < y + 4)
    return (dome * 1.0 - air * 1.0)[y - 30:y + 31, x - 30:x + 31], (x, y)


def find(cell, kernel, most):
    """칸에서 머리의 [x, y, 기울기]."""
    cloth, solid, best = red(cell).astype(np.float32), (cell[..., 3] > 128).astype(np.float32), (-9,)
    for turn in range(-most, most + 1, 5):
        k = ndimage.rotate(kernel, -turn, reshape=False, order=1)
        inside, outside = np.maximum(k, 0), np.maximum(-k, 0)
        score = fftconvolve(cloth, inside[::-1, ::-1], mode="same") / inside.sum() - 0.55 * fftconvolve(solid, outside[::-1, ::-1], mode="same") / max(outside.sum(), 1) - abs(turn) * 0.0012
        score[150:] = -9      # 허리띠도 붉습니다
        y, x = np.unravel_index(np.argmax(score), score.shape)
        if score[y, x] > best[0]:
            best = (score[y, x], int(x), int(y), turn)
    return list(best[1:])


if __name__ == "__main__":
    art, to = Path(sys.argv[1]), Path(sys.argv[2])
    sheet, kernels = Image.new("RGBA", (SIZE[0] * 3, SIZE[1])), {}
    for i, way in enumerate("SEN"):
        ref, worn = (np.array(Image.open(art / p).convert("RGBA")) for p in (f"ref/sword_{way}.png", f"raw/keys/pot3_{way}.png"))
        kernels[way], (x, y) = model(ref)
        worn[RIM[way]:] = 0
        worn[~cut(worn)] = 0
        sheet.paste(Image.fromarray(worn).crop((x - MIDDLE[0], y - MIDDLE[1], x - MIDDLE[0] + SIZE[0], y - MIDDLE[1] + SIZE[1])), (i * SIZE[0], 0))
    (to / "pot").mkdir(exist_ok=True)
    sheet.save(to / "pot/pot.png", optimize=True)
    heads = {}
    for motion, most in MOTIONS.items():
        drawn = np.array(Image.open(to / f"sword/{motion}.png").convert("RGBA"))
        heads[motion] = [[HAND.get((motion, row, col)) or find(drawn[row * CELL:row * CELL + CELL, col * CELL:col * CELL + CELL], kernels[way], most) for col in range(drawn.shape[1] // CELL)] for row, way in enumerate("SEN")]
    (to / "pot/heads.json").write_text(json.dumps(heads, separators=(",", ":")))
    print("냄비", sheet.size, {k: len(v[0]) for k, v in heads.items()})
