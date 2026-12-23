"""PixelLab 에서 내려받은 우두머리의 장을 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/chief_sheets.py [half|full]

칸 256, 줄은 S SE E NE N NW W SW.
- half(기본): 절반 크기로 그린 것. 게임이 두 배로 키워 그립니다(chief.gd 의 ZOOM 2, FOOT (128, 194)).
  256 칸 안에서 큰 대검을 크게 휘두를 수 있습니다.
- full: 원래 크기(키 200px)로 그린 것(ZOOM 1, FOOT (128, 244)). 그림은 또렷하지만 대검을 휘두를 자리가 없어 동작이 작습니다.

시트:
- idle: 서 있는 한 장(대검을 어깨에 걸침).
- walk: 여덟 장.
- sweep(가로 베기), slam(내려찍기), thrust(돌진 찌르기): 칸의 뜻은 [젖히기 1, 2, 3(버티는 자세), 치기 1, 2, 친 뒤 1, 2] 이고,
  방향마다 쓸 장을 표에서 고릅니다. PixelLab 이 몇 방향에서는 끝에 몸을 엉뚱한 쪽으로 돌리거나 빛을 덧그려서
  (그리지 말라고 적으면 더 그립니다), 그런 장은 빼고 앞의 장을 되풀이하거나, 맞은편 방향을 좌우로 뒤집어 씁니다("flip").
- back(되돌려 베기): 따로 뽑지 않고 가로 베기를 좌우로 뒤집어 만듭니다(반대쪽에서 베는 모습).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROUND = Path.home() / "Documents/blacksmith-return-art/round-2026-12-23-chief-redesign"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/chief"
DIRS = "south south-east east north-east north north-west west south-west".split()
CELL = 256
P = "sweep_plain"                                     # full 에서 빛을 그리지 말라고 적어 다시 뽑은 것. 숫자만 적으면 sweep 의 장입니다
MIRROR = {"south": "south", "south-east": "south-west", "east": "west", "north-east": "north-west", "north": "north",
          "north-west": "north-east", "west": "east", "south-west": "south-east"}
SETS = {
    "half": {
        "art": ROUND / "lowres/raw_chief/Idle", "folder": {"sweep": "sweep_test"},
        "sweep": {
            "south": [4, 5, 6, 7, 7, 7, 7], "south-east": [2, 3, 3, 4, 7, 7, 7], "east": [2, 3, 3, 4, 5, 6, 6],
            "north-east": [3, 4, 6, 7, 8, 8, 8], "north": [3, 4, 6, 7, 7, 7, 7], "north-west": "flip", "west": "flip",
            "south-west": [2, 3, 5, 8, 8, 8, 8],
        },
        "slam": {
            "south": [2, 3, 4, 5, 6, 7, 8], "south-east": [2, 3, 4, 5, 6, 7, 8], "east": [2, 3, 4, 8, 8, 8, 8],
            "north-east": [3, 4, 5, 6, 6, 7, 8], "north": [2, 3, 4, 5, 6, 7, 8], "north-west": "flip", "west": [2, 3, 4, 6, 7, 8, 8],
            "south-west": "flip",
        },
        "thrust": {
            "south": [5, 6, 7, 8, 8, 8, 8], "south-east": [4, 5, 7, 8, 8, 8, 8], "east": [4, 5, 6, 7, 8, 8, 8],
            "north-east": [3, 5, 7, 8, 8, 8, 8], "north": [4, 5, 7, 8, 8, 8, 8], "north-west": "flip", "west": "flip",
            "south-west": "flip",
        },
    },
    "full": {
        "art": ROUND / "pixellab/raw_chief/Idle", "folder": {},
        "sweep": {
            "south": [5, 6, 7, 8, 8, 8, 8], "south-east": [4, 5, 5, 8, 8, 8, 8], "east": [4, 5, 5, 6, 7, 8, 8],
            "north-east": [3, 4, 5, 6, 6, 6, 6], "north": [3, 4, 4, (P, 8), (P, 8), (P, 8), (P, 8)],
            "north-west": [4, 5, 6, 6, 6, 6, 6], "west": [2, 3, 4, 5, 6, 6, 6], "south-west": [3, 4, 5, 6, 7, 7, 7],
        },
    },
}
SET = SETS[sys.argv[1] if len(sys.argv) > 1 else "half"]
ART: Path = SET["art"]


def clean(image: Image.Image) -> Image.Image:
    """반투명을 없애고, 몸에서 떨어진 작은 점을 지웁니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[a[..., 3] > 0, 3] = 255
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    for k in range(1, count + 1):
        if (labels == k).sum() < 14:
            a[labels == k] = 0
    return Image.fromarray(a)


def build(name: str, rows: list[list[Image.Image]]) -> None:
    sheet = Image.new("RGBA", (max(len(r) for r in rows) * CELL, len(DIRS) * CELL))
    for j, row in enumerate(rows):
        for i, frame in enumerate(row):
            sheet.paste(clean(frame), (i * CELL, j * CELL))
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT / f"{name}.png")
    print(name, sheet.size)


def frames(motion: str, direction: str) -> list[Image.Image]:
    return [Image.open(f) for f in sorted((ART / "animations" / motion / direction).glob("*.png"))]


def row(motion: str, direction: str) -> list[Image.Image]:
    """그 공격의 그 방향에 쓸 일곱 장."""
    picks = SET[motion][direction]
    if picks == "flip":
        return [f.transpose(Image.Transpose.FLIP_LEFT_RIGHT) for f in row(motion, MIRROR[direction])]
    folder = SET["folder"].get(motion, motion)
    return [frames(i[0], direction)[i[1]] if isinstance(i, tuple) else frames(folder, direction)[i] for i in picks]


build("idle", [[Image.open(ART / "rotations" / f"{d}.png")] for d in DIRS])
build("walk", [frames("walk", d) for d in DIRS])
for motion in ("sweep", "slam", "thrust"):
    if motion in SET:
        build(motion, [row(motion, d) for d in DIRS])
build("back", [[f.transpose(Image.Transpose.FLIP_LEFT_RIGHT) for f in row("sweep", MIRROR[d])] for d in DIRS])
print("set:", sys.argv[1] if len(sys.argv) > 1 else "half")
