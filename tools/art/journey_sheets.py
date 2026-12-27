"""여정에서 만나는 인물(엘프, 성직자, 몬스터 오크 넷)을 PixelLab 에서 내려받은 장으로 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/journey_sheets.py [이름...] [--look <그림>]

줄은 S SE E NE N NW W SW(주인공의 시트와 같은 규칙), 칸 256·발 (128, 200) 입니다. 덩치가 큰 오크 셋은 칸이 더 크고 발의 자리도 그만큼 옮겨집니다(figure.gd 의 CELLS).
내려받기는 그림 폴더의 round-2026-12-28-journey/pixellab/pull.sh 이고, 인물의 id 는 그 폴더의 ids.txt 에 있습니다. 아직 뽑지 않은 동작은 건너뜁니다.
오크는 처음의 가족 시안을 버리고 진짜 몬스터로 다시 그린 것입니다(기획자, 2026-12-28. 기준 그림은 그 라운드의 orcs/try2/). 같은 오크의 다른 모습:
  orc_boss_bare 가마솥을 내려놓고 국자를 든 대장, orc_runt_pot 냄비를 머리 위로 치켜든 졸개, orc_runt_hug 뚜껑 덮은 냄비를 끌어안은 졸개.
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-28-journey/pixellab/raw"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
DIRS = "south south-east east north-east north north-west west south-west".split()
# 이름: 칸의 크기
CELL = {"elf": 256, "priest": 256, "orc_boss": 352, "orc_boss_bare": 352, "orc_axe": 352, "orc_club": 320, "orc_runt": 256, "orc_runt_pot": 256, "orc_runt_hug": 256}
# 몇 장만 골라 쓰는 동작: (이름, 동작): 장의 차례
PICK = {}
# 그림에 멋대로 들어간 불빛을 지울 동작. 몸에는 이런 주황이 없습니다
EMBERS = {("orc_boss_bare", "stir")}
# 머리 위로 든 냄비의 윗변이 PixelLab 의 칸 위쪽에 닿아 테두리가 잘린 그림. 테두리 한 줄을 덧그립니다
LID = {"orc_runt_pot"}
INK = (24, 20, 26, 255)


def clean(image, embers=False, lid=False):
    """반투명한 테두리를 없애고 몸에서 떨어진 작은 점을 지웁니다."""
    a = np.array(image.convert("RGBA"))
    if embers:
        r, g, b = (a[..., k].astype(int) for k in range(3))
        hot = (r > 190) & (g < 150) & (b < 90) & (r - g > 70) & (np.arange(a.shape[0])[:, None] > a.shape[0] * 0.72)
        a[ndimage.binary_dilation(hot, iterations=1) & (r - b > 60) & (np.arange(a.shape[0])[:, None] > a.shape[0] * 0.72)] = 0
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if count > 1:
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
        for i, size in enumerate(sizes, 1):
            if size < (60 if lid else 14):
                a[labels == i] = 0
    if lid:
        a = np.pad(a, ((2, 2), (0, 0), (0, 0)))
        on = a[..., 3] > 0
        top = int(np.where(on.any(1))[0][0])
        for x in np.where(on[top:top + 26].any(0))[0]:
            y = top + int(np.argmax(on[top:top + 26, x]))
            if a[y, x, :3].max() > 62:
                a[y - 1, x] = INK
    return a


def anchor(root):
    """방향마다 두 발의 가운데(그림의 한가운데에서 잰 거리). 발의 높이는 여덟 방향의 가운데 값을 함께 써서 돌아설 때 오르내리지 않습니다."""
    spots, lows = {}, []
    for d in DIRS:
        a = clean(Image.open(root / "rotations" / f"{d}.png"))[..., 3] > 0
        wide = a.sum(1)
        low = int(max(y for y in np.where(a.any(1))[0] if wide[y] >= 10))
        xs = np.where(a[low - 9:low + 1].any(0))[0]
        spots[d] = (xs.min() + xs.max()) / 2 - a.shape[1] / 2
        lows.append(low - a.shape[0] / 2)
    return spots, float(np.median(lows))


def build(name):
    root = next((ART / name).glob("*/rotations")).parent
    cell = CELL[name]
    foot = (cell // 2, 200 + (cell - 256) // 2)
    spots, low = anchor(root)
    sources = {}
    for folder in sorted((root / "animations").glob("*")) if (root / "animations").is_dir() else []:
        sources.setdefault(re.split(r"[-_ ]", folder.name.lower())[0], folder)
    if "idle" not in sources:      # 숨쉬기를 뽑기 전에는 서 있는 그림 한 장
        sources["idle"] = None
    for motion, folder in sources.items():
        rows = []
        for d in DIRS:
            files = [root / "rotations" / f"{d}.png"] if folder is None else sorted((folder / d).glob("*.png")) if (folder / d).is_dir() else []
            if files and (name, motion) in PICK:
                files = [files[k] for k in PICK[name, motion]]
            rows.append(files)
        sheet = np.zeros((cell * len(DIRS), cell * max(len(r) for r in rows), 4), np.uint8)
        cut = 0
        for j, (d, files) in enumerate(zip(DIRS, rows)):
            for i, file in enumerate(files):
                a = clean(Image.open(file), (name, motion) in EMBERS, name in LID)
                h, w = a.shape[:2]
                x, y = round(foot[0] - spots[d] - w / 2), round(foot[1] + 4 - low - h / 2)
                l, u, r, b = max(x, 0), max(y, 0), min(x + w, cell), min(y + h, cell)
                cut += int((a[..., 3] > 0).sum() - (a[u - y:b - y, l - x:r - x, 3] > 0).sum())
                sheet[j * cell + u:j * cell + b, i * cell + l:i * cell + r] = a[u - y:b - y, l - x:r - x]
        (OUT / name).mkdir(parents=True, exist_ok=True)
        Image.fromarray(sheet).save(OUT / name / f"{motion}.png", optimize=True)
        print(f"{name}/{motion} {sheet.shape[1]}x{sheet.shape[0]} 장 {[len(r) for r in rows]}" + (f"  칸 밖으로 잘린 점 {cut}" if cut else ""))
    top = min(np.where(clean(Image.open(root / "rotations" / f"{d}.png"))[..., 3].any(1))[0][0] - Image.open(root / "rotations" / f"{d}.png").height / 2 for d in DIRS)
    print(f"{name} 키 {round(low - top)}  발의 가운데 {[round(v) for v in spots.values()]}")


if __name__ == "__main__":
    given = [a for a in sys.argv[1:] if not a.startswith("--")]
    for who in given or CELL:
        if (ART / who).is_dir():
            build(who)
