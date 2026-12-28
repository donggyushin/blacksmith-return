"""나루터의 하룻밤에만 쓰는 자세를 게임 시트로 묶습니다: 떠나는 오크들에게, 등을 보이고 손을 흔드는 성직자(북쪽만).

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/wave_sheet.py

칸과 발의 자리는 여정의 인물(journey_sheets.py)과 같습니다. 뽑은 장은 그림 폴더의 round-2026-12-28-camp/pixellab/raw/priest_wave 에 있습니다(PixelLab 인물 "journey priest"의 "wave goodbye").
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from journey_sheets import DIRS, OUT, anchor, clean  # noqa: E402

ROOT = Path.home() / "Documents/blacksmith-return-art/round-2026-12-28-camp/pixellab/raw/priest_wave/Idle"
CELL, FOOT = 256, (128, 200)
# 게임에서 넘길 차례: (뽑은 이름, 장). 선 자세, 팔을 반쯤 든 장(두 번째로 뽑은 것), 그 뒤로 두 번 크게 흔듦. 셋째 장부터 되풀이합니다(traveler.gd 의 LOOP)
WAVE = [("wave_goodbye", 0), ("wave_goodbye_b", 1)] + [("wave_goodbye", i) for i in range(1, 17)]


def main():
    spots, low = anchor(ROOT)
    sheet = np.zeros((CELL * len(DIRS), CELL * len(WAVE), 4), np.uint8)
    row = DIRS.index("north") * CELL
    for i, (clip, frame) in enumerate(WAVE):
        a = clean(Image.open(sorted((ROOT / "animations" / clip / "north").glob("*.png"))[frame]))
        h, w = a.shape[:2]
        x, y = round(FOOT[0] - spots["north"] - w / 2), round(FOOT[1] + 4 - low - h / 2)
        u, b = max(y, 0), min(y + h, CELL)
        l, r = max(x, 0), min(x + w, CELL)
        lost = int((a[..., 3] > 0).sum() - (a[u - y:b - y, l - x:r - x, 3] > 0).sum())
        if lost:
            sys.exit(f"{clip} {frame} 장이 칸 밖으로 {lost}점 잘림")
        sheet[row + u:row + b, i * CELL + l:i * CELL + r] = a[u - y:b - y, l - x:r - x]
    Image.fromarray(sheet).save(OUT / "priest" / "wave.png", optimize=True)
    print("priest/wave", sheet.shape[1], "x", sheet.shape[0])


if __name__ == "__main__":
    main()
