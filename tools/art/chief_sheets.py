"""PixelLab 에서 내려받은 우두머리의 장을 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/chief_sheets.py [half|full]

칸 256, 줄은 S SE E NE N NW W SW.
- half(기본): 절반 크기로 그린 것. 게임이 두 배로 키워 그립니다(chief.gd 의 ZOOM 2, FOOT (128, 194)).
  256 칸 안에서 큰 대검을 크게 휘두를 수 있습니다.
- full: 원래 크기(키 200px)로 그린 것(ZOOM 1, FOOT (128, 244)). 그림은 또렷하지만 대검을 휘두를 자리가 없어 동작이 작습니다.

시트:
- idle: 서 있는 한 장(대검을 어깨에 걸침).
- walk: 여덟 장.
- sweep(가로 베기), slam(내려찍기), thrust(돌진 찌르기): 칸의 뜻은 [젖히기 1, 2, 3(버티는 자세), 치는 장들, 친 뒤 1, 2] 이고
  (치는 장의 수는 시트마다 달라도 됩니다. 게임은 칸 수에서 5를 빼 셉니다),
  방향마다 쓸 장을 표에서 고릅니다. PixelLab 이 몇 방향에서는 끝에 몸을 엉뚱한 쪽으로 돌리거나 빛을 덧그려서
  (그리지 말라고 적으면 더 그립니다), 그런 장은 빼고 앞의 장을 되풀이하거나, 맞은편 방향을 좌우로 뒤집어 씁니다("flip").
- back(되돌려 베기): 따로 뽑지 않고 가로 베기를 좌우로 뒤집어 만듭니다(반대쪽에서 베는 모습).
- drop(대검을 놓침): 열여섯 장, 남쪽만. 불을 모두 푼 대검이 너무 뜨거워 떨어뜨리고 덴 손을 들어 봅니다(ending.gd 의 overpower).
- kneel(무릎 꿇기): 여덟 장. 마지막 장에서 멈춥니다. 쓰러질 때는 늘 불이 붙어 있으므로 불붙은 모습으로만 뽑았습니다.
- <이름>_hot: 불이 붙은 뒤의 시트. 같은 인물의 "Burning" 상태(PixelLab 의 create_character_state: 달아올라 불타는 대검)로
  같은 동작을 다시 뽑은 것이고, 칸의 뜻은 같습니다. 방향마다 쓸 장은 HOT 표에 따로 적습니다.
"""
import json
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
B = "sweep_back_view"
SETS = {
    "half": {
        "art": ROUND / "lowres/raw_chief/Idle", "folder": {"sweep": "sweep_full", "slam": "slam_full", "thrust": "thrust_full"},
        # 주인공과 같은 방법으로 뽑은 것입니다: pixminimax, 16장, 방향마다 따로 적은 주문 글(direction_prompts), "벨 때 옅은 회색 잔상 하나".
        # 줄마다 아홉 장: 젖히는 석 장, 치는 넉 장, 친 뒤 두 장. 잔상이 그림 안에 있어 게임은 궤적을 따로 그리지 않습니다.
        # 북쪽 세 방향의 가로 베기는 "뒤에서 본 모습"이라고 적어 따로 뽑은 것(sweep_back_view)입니다
        "sweep": {
            "south": [2, 4, 8, 9, 10, 11, 12, 14, 16], "south-east": [3, 5, 7, 8, 9, 10, 11, 13, 16],
            "east": [5, 7, 9, 10, 11, 12, 13, 14, 16], "north-east": [(B, i) for i in [2, 4, 6, 7, 8, 9, 10, 12, 16]],
            "north": [(B, i) for i in [3, 6, 10, 11, 12, 13, 14, 15, 16]], "north-west": [(B, i) for i in [5, 7, 8, 9, 10, 11, 12, 14, 16]],
            "west": [4, 7, 10, 11, 12, 13, 14, 15, 16], "south-west": [2, 4, 7, 8, 9, 10, 11, 13, 16],
        },
        "slam": {
            "south": [2, 4, 5, 6, 7, 8, 9, 10, 16], "south-east": [2, 3, 4, 5, 6, 7, 8, 9, 16],
            "east": [3, 5, 6, 7, 8, 9, 10, 11, 16], "north-east": [3, 5, 6, 7, 8, 9, 10, 11, 16],
            "north": [2, 3, 6, 10, 11, 12, 13, 14, 16], "north-west": [7, 8, 9, 10, 11, 12, 13, 14, 16],
            "west": [3, 5, 7, 8, 9, 10, 11, 12, 16], "south-west": [3, 6, 8, 10, 11, 12, 13, 14, 16],
        },
        # 북동쪽은 웅크릴 때 몸이 앞으로 돌아가서 북서쪽을 뒤집어 씁니다
        "thrust": {
            "south": [3, 5, 8, 10, 11, 12, 13, 14, 16], "south-east": [5, 7, 9, 10, 11, 12, 13, 14, 16],
            "east": [6, 8, 11, 12, 13, 14, 15, 15, 16], "north-east": "flip",
            "north": [3, 5, 8, 9, 10, 11, 12, 14, 16], "north-west": [3, 5, 8, 9, 10, 11, 12, 14, 16],
            "west": [4, 7, 11, 12, 13, 14, 15, 15, 16], "south-west": [4, 6, 9, 10, 11, 12, 13, 14, 16],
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
# 불이 붙은 뒤(half 만). 폴더 이름은 보통 모습과 같고, 자리는 lowres/raw_chief/Burning 입니다
HOT = {
    "sweep": {
        "south": [5, 6, 8, 9, 10, 11, 12, 13, 16], "south-east": [3, 5, 6, 7, 8, 9, 10, 12, 16],
        "east": [5, 7, 8, 9, 10, 11, 12, 14, 16], "north-east": [4, 6, 8, 9, 10, 11, 12, 14, 16],
        "north": [5, 7, 9, 10, 11, 12, 13, 14, 16], "north-west": [4, 8, 10, 11, 12, 13, 14, 15, 16],
        "west": [5, 7, 8, 9, 10, 11, 12, 13, 14], "south-west": [4, 6, 8, 10, 11, 12, 13, 14, 16],
    },
    "slam": {
        "south": [2, 3, 4, 5, 6, 7, 8, 9, 16], "south-east": [2, 4, 6, 7, 8, 9, 10, 11, 16],
        "east": [4, 5, 6, 7, 8, 9, 10, 11, 16], "north-east": [3, 5, 6, 7, 8, 9, 10, 11, 16],
        "north": [5, 6, 7, 8, 9, 10, 11, 12, 16], "north-west": [5, 6, 7, 8, 9, 10, 11, 12, 16],
        "west": [2, 3, 4, 6, 7, 8, 9, 10, 16], "south-west": [5, 6, 8, 9, 10, 11, 12, 13, 16],
    },
    "thrust": {
        "south": [4, 6, 8, 9, 10, 11, 12, 14, 16], "south-east": [4, 6, 9, 10, 11, 12, 13, 14, 16],
        "east": [6, 7, 9, 10, 11, 12, 13, 14, 16], "north-east": [3, 6, 10, 12, 13, 14, 15, 15, 16],
        "north": [4, 6, 8, 9, 10, 11, 12, 14, 16], "north-west": [3, 7, 12, 13, 14, 15, 16, 16, 16],
        "west": [3, 7, 11, 12, 13, 14, 15, 15, 16], "south-west": [4, 6, 9, 10, 11, 12, 13, 14, 16],
    },
    "kneel": {
        "south": [1, 2, 3, 5, 6, 7, 8, 12], "south-east": [1, 3, 4, 5, 6, 7, 8, 12], "east": [1, 3, 4, 5, 6, 7, 8, 12],
        "north-east": [1, 2, 3, 5, 6, 7, 8, 12], "north": [1, 2, 3, 6, 8, 9, 10, 12], "north-west": [1, 2, 3, 4, 5, 6, 7, 12],
        "west": [1, 2, 3, 4, 5, 6, 7, 12], "south-west": [1, 2, 3, 4, 5, 6, 7, 12],
    },
}
## 대검을 놓치는 동작(drop)에 쓸 장: 대검을 쥔 손(왼손. 화면에서는 오른쪽)부터 달아오르며 쳐들고 버팀(0~5) → 놓침(6) → 바닥에 떨어짐(7) → 그 손을 들어 봄(8~15).
## 처음 뽑은 것은 쥔 손과 덴 손의 좌우가 달라 다시 뽑았습니다(기획자, 2026-12-23).
DROP = list(range(1, 17))
NAME = sys.argv[1] if len(sys.argv) > 1 else "half"
SET = SETS[NAME]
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


def frames(art: Path, motion: str, direction: str) -> list[Image.Image]:
    return [Image.open(f) for f in sorted((art / "animations" / motion / direction).glob("*.png"))]


def row(art: Path, table: dict, motion: str, direction: str) -> list[Image.Image]:
    """그 공격의 그 방향에 쓸 장들."""
    picks = table[motion][direction]
    if picks == "flip":
        return [f.transpose(Image.Transpose.FLIP_LEFT_RIGHT) for f in row(art, table, motion, MIRROR[direction])]
    folder = SET["folder"].get(motion, motion)
    return [frames(art, i[0], direction)[i[1]] if isinstance(i, tuple) else frames(art, folder, direction)[i] for i in picks]


def pack(art: Path, table: dict, tag: str) -> None:
    build("idle" + tag, [[Image.open(art / "rotations" / f"{d}.png")] for d in DIRS])
    build("walk" + tag, [frames(art, "walk", d) for d in DIRS])
    for motion in ("sweep", "slam", "thrust"):
        if motion in table:
            build(motion + tag, [row(art, table, motion, d) for d in DIRS])
    build("back" + tag, [[f.transpose(Image.Transpose.FLIP_LEFT_RIGHT) for f in row(art, table, "sweep", MIRROR[d])] for d in DIRS])


def blade_points(name: str) -> list:
    """시트의 칸마다 달아오른 칼날 위의 점 몇 개(칸 안의 자리). 게임이 그 자리에서 불티를 날립니다."""
    a = np.array(Image.open(OUT / f"{name}.png").convert("RGBA")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    hot = (a[..., 3] > 128) & (r > 228) & (g > 130) & (b < 150) & (r - b > 100)
    rows = []
    for j in range(a.shape[0] // CELL):
        cells = []
        for i in range(a.shape[1] // CELL):
            ys, xs = np.nonzero(hot[j * CELL:(j + 1) * CELL, i * CELL:(i + 1) * CELL])
            if len(xs) < 12:
                cells.append([])
                continue
            pts = np.stack([xs, ys], 1).astype(float)
            along = (pts - pts.mean(0)) @ np.linalg.svd(pts - pts.mean(0), full_matrices=False)[2][0]
            order = np.argsort(along)
            cells.append([[int(v) for v in pts[order[int(q * (len(order) - 1))]]] for q in (0.08, 0.3, 0.5, 0.7, 0.92)])
        rows.append(cells)
    return rows


pack(ART, SET, "")
if NAME == "half":
    hot = ROUND / "lowres/raw_chief/Burning"
    pack(hot, HOT, "_hot")
    build("kneel", [row(hot, HOT, "kneel", d) for d in DIRS])
    # 대검을 놓치는 동작은 남쪽(화면 앞)만 뽑았습니다. 연출에서 늘 주인공을 내려다보며 서기 때문입니다. 다른 줄에도 같은 장을 넣습니다.
    build("drop", [[frames(hot, "drop", "south")[i] for i in DROP]] * len(DIRS))
    names = sorted(p.stem for p in OUT.glob("*_hot.png")) + ["kneel", "drop"]
    (OUT / "blade.json").write_text(json.dumps({n: blade_points(n) for n in names}, separators=(",", ":")))
    print("blade.json", names)
print("set:", NAME)
