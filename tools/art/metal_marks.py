"""마을의 쇠붙이를 들여다볼 때 화면에 뜨는 둥근 그림 넷(저울, 두레박, 그네, 주전자)을 만듭니다. 네 그림 모두에 같은 망치 표시를 찍습니다.

    uv run --no-project --with pillow --with numpy python -I tools/art/metal_marks.py <재료 폴더(round-2026-12-29-village/kit)> game/assets/ui

재료 marks.png 는 한 장에 둥근 창 넷을 2x2 로 그린 것이고, 창의 한가운데는 표시를 찍으려고 비워 두었습니다.
표시는 대장장이가 쇠에 찍는 도장입니다: 둥글게 눌린 자리 안에 망치가 도드라집니다. 빛깔은 그 자리의 쇠빛에서 밝기만 바꾼 것이라 놋쇠, 무쇠, 구리에 저마다 어울립니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

NAMES = ["scale", "well", "swing", "kettle"]      # 왼쪽 위, 오른쪽 위, 왼쪽 아래, 오른쪽 아래
WINDOW = 480        # 재료에서 둥근 창의 지름. 칸(512)의 한가운데에 있습니다
DOTS, DOT = 100, 2      # 도트의 수와 크기. 게임에서는 200x200 입니다
# 도장(도트 하나가 글자 하나): o 눌린 바닥, # 도드라진 망치
STAMP = """
..........ooooooooooo..........
.......ooooooooooooooooo.......
.....ooooooooooooooooooooo.....
....ooooooooooooooooooooooo....
...ooooooooooooooooooooooooo...
..ooooooooooooooooooooooooooo..
..oooooo##oooooooooooooooooooo.
.ooooooo##############oooooooo.
.oooooo#################oooooo.
ooooooo###################ooooo
ooooooo####################oooo
ooooooo###################ooooo
ooooooo#################ooooooo
oooooooo##############oooooooo.
.ooooooo##ooo#####oooooooooooo.
.oooooooooooo#####oooooooooooo.
.oooooooooooo#####oooooooooooo.
..ooooooooooo#####ooooooooooo..
..ooooooooooo#####ooooooooooo..
...oooooooooo#####oooooooooo...
....ooooooooo#####ooooooooo....
.....oooooooo#####oooooooo.....
......ooooooo#####ooooooo......
.......oooooo#####oooooo.......
.........oooo#####oooo.........
............ooooooo............
""".split()


def stamp(a):
    """한가운데에 도장을 찍습니다. 빛은 왼쪽 위에서 옵니다."""
    high, wide = len(STAMP), max(map(len, STAMP))
    rows = np.array([list(row.ljust(wide, ".")) for row in STAMP])
    top, left = (DOTS - high) // 2, (DOTS - wide) // 2
    base = a[top:top + high, left:left + wide, :3].reshape(-1, 3).mean(0)
    dent, bump = rows != ".", rows == "#"
    pad = lambda m, dy, dx: np.pad(m, 1)[1 + dy:1 + dy + high, 1 + dx:1 + dx + wide]
    much = np.ones(rows.shape)
    much[dent] = 0.60
    much[dent & ~(pad(dent, -1, 0) & pad(dent, 0, -1))] = 0.34      # 눌린 자리의 위쪽 안은 그늘
    much[dent & ~bump & (pad(bump, -1, 0) | pad(bump, 0, -1) | pad(bump, -1, -1))] = 0.36      # 망치가 드리운 그늘
    much[bump] = 1.10
    much[bump & ~(pad(bump, -1, 0) & pad(bump, 0, -1))] = 1.45      # 망치의 왼쪽 위 모서리
    out = a.astype(float)
    spot = out[top:top + high, left:left + wide, :3]
    spot[dent] = (base * much[..., None])[dent]
    rim = ~dent & (pad(dent, -1, 0) | pad(dent, 0, -1))      # 눌린 자리의 오른쪽 아래 테두리는 빛을 받음
    spot[rim] = np.minimum(spot[rim] * 1.35, 255)
    return np.clip(out, 0, 255).astype(np.uint8)


def main(source, to):
    sheet = Image.open(Path(source) / "marks.png").convert("RGB")
    cell = sheet.width // 2
    y, x = np.mgrid[:DOTS, :DOTS] - (DOTS - 1) / 2
    for i, name in enumerate(NAMES):
        left, top = i % 2 * cell + (cell - WINDOW) // 2, i // 2 * cell + (cell - WINDOW) // 2
        small = sheet.crop((left, top, left + WINDOW, top + WINDOW)).resize((DOTS, DOTS), Image.LANCZOS)
        a = np.dstack([stamp(np.array(small)), np.where(np.hypot(x, y) < DOTS / 2 - 0.3, 255, 0).astype(np.uint8)])
        a[a[..., 3] == 0] = 0
        Image.fromarray(a).resize((DOTS * DOT, DOTS * DOT), Image.NEAREST).save(Path(to) / f"mark_{name}.png", optimize=True)


if __name__ == "__main__":
    main(*sys.argv[1:3])
