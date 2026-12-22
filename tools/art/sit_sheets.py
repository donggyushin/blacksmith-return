"""앉아서 노닥거리는 졸개의 시트를 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/sit_sheets.py <라운드 폴더> <게임의 characters 폴더>

칸 256, 발 (128,200), 줄 S E N. 앉은 그림은 앞(S)과 옆(E)뿐이라 없는 줄은 있는 줄로 채웁니다.
sit/raw/<이름>/NN.png(192 칸, PixelLab 으로 뽑은 움직임)이 있으면 PICK 의 장을, 없으면 codex 의 한 장을 씁니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART, TO = Path(sys.argv[1]), Path(sys.argv[2])
CUT = (32, 20)                                        # 192 칸을 256 칸에 놓는 자리
BOOT = 160                                            # 192 칸에서 이 아래(장화)는 첫 장의 것으로 고정합니다
WHO = {"sword": {"S": "sit_sword_S", "E": "sit_sword_E"}, "bow": {"S": "sit_bow_E", "E": "sit_bow_E"}}
PICK: dict[str, list[int]] = {}


def clean(image):
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[a[..., 3] > 0, 3] = 255
    lab, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    for k in range(1, count + 1):                     # 떨어져 나온 부스러기를 지웁니다
        if (lab == k).sum() < 14:
            a[lab == k] = 0
    return a


def row(name):
    still = clean(Image.open(ART / "sit" / "ref" / f"{name}.png"))
    raw = sorted((ART / "sit" / "raw" / name).glob("*.png"))
    if not raw:
        return [still]
    out = []
    for i in PICK.get(name, range(len(raw) - 1)):
        a = clean(Image.open(raw[i]))
        a[BOOT:] = still[BOOT:]
        out.append(a)
    return out


for who, rows in WHO.items():
    made = {key: row(name) for key, name in rows.items()}
    made["N"] = made["S"]
    wide = max(len(r) for r in made.values())
    sheet = Image.new("RGBA", (256 * wide, 768))
    for y, key in enumerate("SEN"):
        for x in range(wide):
            sheet.paste(Image.fromarray(made[key][x % len(made[key])]), (x * 256 + CUT[0], y * 256 + CUT[1]))
    sheet.save(TO / who / "sit.png", optimize=True)
    print(who, sheet.size)
