"""나루터의 새 이야기에 쓰는 자세(불가에 앉은 세 사람, 두 팔을 벌려 막아선 리드)를 PixelLab 에서 내려받은 장으로 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/camp_sheets.py [--look <그림>]

줄은 S SE E NE N NW W SW, 칸 256·발 (128, 200) 입니다(주인공의 시트와 같은 규칙). 내려받기는 그림 폴더의 round-2026-12-28-camp/pixellab/pull.sh 이고, 인물의 id 는 그 폴더의 ids.txt 에 있습니다.
앉은 그림은 선 모습보다 크게 뽑히므로 머리의 너비가 같아지게 줄입니다. 엘프의 앉은 그림과, 주먹을 어금니에 대고 인사하는 오크(salute)는 journey_sheets.py 가 묶습니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-28-camp/pixellab/raw"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
DIRS = "south south-east east north-east north north-west west south-west".split()
CELL, FOOT = 256, (128, 200)
# (인물, 동작, 뽑은 이름, 줄이는 배수, 못 쓸 방향을 맞은편을 뒤집어 대신하는 줄)
SHEETS = [
    ("hero_bare", "sit", "hero_sit", 0.93, {}),
    ("reed", "sit", "reed_sit", 0.82, {"west": "east", "north-west": "north-east"}),      # 서쪽이 남서쪽과 같게 나옴
    ("priest", "sit", "priest_sit", 0.84, {}),
    ("reed", "stop", "reed_stop", 1.0, {}),
]


def clean(image):
    """반투명한 테두리를 없애고 몸에서 떨어진 작은 점을 지웁니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if count > 1:
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
        for i, size in enumerate(sizes, 1):
            if size < 30:
                a[labels == i] = 0
    return a


def shrink(a, by):
    """by 배로 줄이고, 흐려진 가장자리는 또렷하게 자릅니다."""
    if by == 1.0:
        return a
    a = np.array(Image.fromarray(a).convert("RGBa").resize((round(a.shape[1] * by), round(a.shape[0] * by)), Image.LANCZOS).convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    return a


def anchor(root):
    """방향마다 몸통의 가운데(그림의 한가운데에서 잰 x)와, 여덟 방향이 함께 쓰는 땅의 높이. 앉은 사람은 발이 앞으로 나와 있어 발 대신 몸통으로 맞춥니다."""
    spots, lows = {}, []
    for d in DIRS:
        on = clean(Image.open(root / "rotations" / f"{d}.png"))[..., 3] > 0
        rows = np.where(on.any(1))[0]
        top, low = rows[0], rows[-1]
        body = on[top + int((low - top) * 0.35):top + int((low - top) * 0.6)]
        spots[d] = float(np.where(body)[1].mean()) - on.shape[1] / 2
        lows.append(low - on.shape[0] / 2)
    return spots, float(np.median(lows))


def pack(who, motion, name, by, swap):
    root = next((ART / name).glob("*/rotations")).parent
    folder = next((f for f in sorted((root / "animations").glob("*")) if f.name.lower().startswith(motion)), None) if (root / "animations").is_dir() else None
    spots, low = anchor(root)
    rows = []
    for d in DIRS:
        source = swap.get(d, d)
        files = sorted((folder / source).glob("*.png")) if folder and (folder / source).is_dir() else [root / "rotations" / f"{source}.png"]
        rows.append((files, -spots[source] if source != d else spots[source], source != d))
    most = max(len(files) for files, _, _ in rows)
    sheet, cut = np.zeros((CELL * 8, CELL * most, 4), np.uint8), 0
    for j, (files, spot, flip) in enumerate(rows):
        for i, file in enumerate(files):
            a = shrink(clean(Image.open(file)), by)
            if flip:
                a = a[:, ::-1]
            h, w = a.shape[:2]
            x, y = round(FOOT[0] - spot * by - w / 2), round(FOOT[1] + 4 - low * by - h / 2)
            l, u, r, b = max(x, 0), max(y, 0), min(x + w, CELL), min(y + h, CELL)
            cut += int((a[..., 3] > 0).sum() - (a[u - y:b - y, l - x:r - x, 3] > 0).sum())
            sheet[j * CELL + u:j * CELL + b, i * CELL + l:i * CELL + r] = a[u - y:b - y, l - x:r - x]
    Image.fromarray(sheet).save(OUT / who / f"{motion}.png", optimize=True)
    print(f"{who}/{motion} 장 {[len(files) for files, _, _ in rows]}" + (f"  칸 밖으로 잘린 점 {cut}" if cut else ""))
    return sheet


if __name__ == "__main__":
    made = [pack(*row) for row in SHEETS if (ART / row[2]).is_dir()]
    if "--look" in sys.argv:      # 여덟 방향의 첫 장을 선 모습과 나란히
        out = Image.new("RGB", (CELL * 8, CELL * 2 * len(made)), (96, 112, 84))
        for k, (row, sheet) in enumerate(zip(SHEETS, made)):
            idle = Image.open(OUT / row[0] / "idle.png").convert("RGBA")
            for j in range(8):
                for up, page in ((0, idle), (1, Image.fromarray(sheet))):
                    cell = page.crop((0, j * CELL, CELL, (j + 1) * CELL))
                    out.paste(cell, (j * CELL, (k * 2 + up) * CELL), cell)
        out.save(sys.argv[sys.argv.index("--look") + 1])
