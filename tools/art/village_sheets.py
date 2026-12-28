"""첫 마을의 사람들과, 그 이야기에 쓰는 후치와 리드의 동작을 PixelLab 에서 내려받은 장으로 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/village_sheets.py [이름[/동작]...] [--look <그림>]

줄은 S SE E NE N NW W SW, 칸 256·발 (128, 200) 입니다(주인공의 시트와 같은 규칙). 내려받기는 그림 폴더의 round-2026-12-29-village/pixellab/pull.sh 이고,
뽑은 이름과 PixelLab 의 id 는 그 폴더의 ids.txt 에 있습니다. 아직 뽑지 않은 줄은 건너뜁니다. --look 은 선 모습과 새 동작의 장을 방향마다 나란히 놓아 보여 줍니다.

자리를 맞추는 방법은 둘입니다. 이미 게임에 있는 사람(LIKE)은 그 사람의 선 그림에 새 그림을 대어 가장 잘 겹치는 자리를 찾습니다. 그래서 무기나 짐이 발 옆에 있어도
서 있다가 동작으로 바뀔 때 몸이 튀지 않습니다. 새 사람은 두 발의 가운데로 맞춥니다.
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage, signal

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-village/pixellab/raw"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
DIRS = "south south-east east north-east north north-west west south-west".split()
CELL, FOOT = 256, (128, 200)
# 리드의 기준 그림은 비스듬히 서 있어 PixelLab 의 방향 이름이 한 칸씩 밀려 있습니다(reed_sheets.py 의 TURN). 게임의 방향: PixelLab 의 방향
TURNED = {DIRS[i]: DIRS[i - 1] for i in range(8)}
# 게임의 (인물, 동작): 뽑은 이름, 뽑은 동작의 첫 낱말, 그 밖의 것
#   like  자리를 맞출 게임의 시트 [인물, 동작]
#   turn  방향 이름을 바로잡는 표
#   pick  방향마다 쓸 장(게임의 방향 이름으로 적음). "all" 은 모든 방향에 같은 장
#   swap  못 쓸 방향을 다른 방향을 뒤집어 대신함 {방향: 가져올 방향}
#   only  이 방향들만 채우고 나머지 줄은 비워 둠
#   alone 몸에 붙은 것만 남김(PixelLab 이 멋대로 그린 불티와 연기를 지움)
#   scale 줄이는 배수
SHEETS = {
    # 칼집째로 손목 치기. 여덟 장: 들어 올리기 셋(0~2), 치기(3), 친 뒤(4, 5), 거두기(6, 7)
    ("reed", "strike"): {"from": "reed_strike", "clip": "strike", "like": ("reed", "idle"), "turn": TURNED, "pick": {
        "south-east": [3, 4, 6, 7, 8, 9, 12, 14], "east": [1, 2, 3, 4, 5, 6, 10, 14], "north-east": [2, 3, 4, 5, 6, 7, 10, 14], "north": [2, 3, 4, 5, 6, 7, 10, 14],
        "north-west": [2, 3, 5, 7, 8, 9, 12, 14], "west": [2, 3, 5, 6, 7, 9, 11, 14], "south-west": [2, 3, 4, 5, 6, 7, 10, 13], "south": [1, 2, 3, 4, 5, 6, 10, 13]}},
    # 칼 꾸러미를 안고 걷기. 방향마다 두 걸음(한 바퀴)이고, 이음매가 고운 자리는 그림 폴더의 pixellab/loop.py 로 찾았습니다
    ("hero_bare", "carry"): {"from": "hero_carry", "clip": "walk", "like": ("hero_bare", "idle"), "pick": {
        "south": range(2, 11), "south-east": range(2, 14), "east": range(4, 15), "north-east": range(7, 16), "north": range(1, 12), "north-west": range(1, 14),
        "west": range(1, 14), "south-west": range(3, 13)}},
    # 큰 망치로 모루 치기. 열한 장: 0 준비, 1~3 들어 올리기, 4 머리 위에서 기다리기, 5 내려오기, 6 치는 장, 7~8 튀어 오르기, 9~10 거두기.
    # 서쪽을 보는 그림이 가장 좋아 동쪽은 그것을 뒤집고, 모루 옆에 서는 두 방향만 씁니다. 치는 순간의 불티는 몸에서 떨어져 있어 지우고, 불티는 게임이 날립니다
    ("hero_bare", "hammer"): {"from": "hero_hammer", "clip": "hammer", "like": ("hero_bare", "idle"), "alone": True, "swap": {"east": "west"}, "only": ["west", "east"],
        "pick": {"west": [0, 1, 2, 3, 5, 6, 7, 8, 10, 12, 14]}},
    # 마을 사람들. 서 있기(idle)와 걷기(walk), 막내는 뛰기(run). 모두 여덟 장이 한 바퀴입니다
    ("smith", "idle"): {"from": "smith", "clip": "idle"},
    ("smith", "walk"): {"from": "smith", "clip": "walk"},
    ("innkeeper", "idle"): {"from": "innkeeper", "clip": "idle"},
    ("innkeeper", "walk"): {"from": "innkeeper", "clip": "walk", "swap": {"north-east": "north-west"}},      # 북동쪽은 없던 지팡이를 짚고 있음
    ("granny", "idle"): {"from": "granny", "clip": "idle"},
    ("granny", "walk"): {"from": "granny", "clip": "walk"},
    ("kid", "idle"): {"from": "kid", "clip": "idle"},
    ("kid", "run"): {"from": "kid", "clip": "run"},
    **{(who, motion): {"from": who, "clip": motion} for who in ("baker", "herbalist", "merchant", "villager_a", "villager_b", "smith_apron", "kid_horse") for motion in ("idle", "walk")},
    # 칼을 걸이에 걸어 둔 동안의 리드
    ("reed_bare", "idle"): {"from": "reed_bare", "clip": "idle", "like": ("reed", "idle"), "turn": TURNED},
    ("reed_bare", "walk"): {"from": "reed_bare", "clip": "walk", "like": ("reed", "idle"), "turn": TURNED},
}


def clean(image, alone=False):
    """반투명한 테두리를 없애고 몸에서 떨어진 작은 점을 지웁니다. alone 이면 가장 큰 덩어리만 남깁니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if count > 1:
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
        for i, size in enumerate(sizes, 1):
            if size < (sizes.max() if alone else 14):
                a[labels == i] = 0
    a[a[..., 3] == 0] = 0
    return a


def shrink(a, by):
    """by 배로 줄이고, 흐려진 가장자리는 또렷하게 자릅니다."""
    if by == 1.0:
        return a
    a = np.array(Image.fromarray(a).convert("RGBa").resize((round(a.shape[1] * by), round(a.shape[0] * by)), Image.LANCZOS).convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    return a


def feet(images):
    """방향마다 두 발의 가운데를 칸의 발 자리에 놓을 왼쪽 위의 자리. 발의 높이는 여덟 방향의 가운데 값을 함께 써서 돌아설 때 오르내리지 않습니다."""
    spots, lows = {}, []
    for d, a in images.items():
        on = a[..., 3] > 0
        wide = on.sum(1)
        low = int(max(y for y in np.where(on.any(1))[0] if wide[y] >= 10))
        xs = np.where(on[low - 9:low + 1].any(0))[0]
        spots[d] = (xs.min() + xs.max()) / 2
        lows.append(low)
    low = float(np.median(lows))
    return {d: (round(FOOT[0] - x), round(FOOT[1] + 4 - low)) for d, x in spots.items()}


def onto(stand, a):
    """이미 있는 선 그림(칸 하나)에 새 그림을 대어, 빛깔이 가장 잘 겹치는 왼쪽 위의 자리."""
    best = np.zeros((CELL + a.shape[0] - 1, CELL + a.shape[1] - 1))
    for k in range(4):
        one, two = stand[..., k].astype(float) / 255 * (stand[..., 3] > 0), a[..., k].astype(float) / 255 * (a[..., 3] > 0)
        best = best + signal.fftconvolve(one, two[::-1, ::-1], mode="full") * (2.0 if k == 3 else 1.0)
    y, x = np.unravel_index(int(np.argmax(best)), best.shape)
    return int(x - a.shape[1] + 1), int(y - a.shape[0] + 1)


def root_of(name):
    return next((ART / name).glob("*/rotations")).parent


def folder_of(root, clip):
    """뽑은 동작의 폴더. PixelLab 이 이름 뒤에 번호를 붙이므로 첫 낱말로 찾습니다."""
    for folder in sorted((root / "animations").glob("*")) if (root / "animations").is_dir() else []:
        if re.split(r"[-_ ]", folder.name.lower())[0] == clip:
            return folder
    return None


def pack(who, motion, how):
    root = root_of(how["from"])
    folder = folder_of(root, how["clip"]) if how.get("clip") else None
    if how.get("clip") and folder is None:
        print(f"{who}/{motion} 아직 뽑지 않음")
        return None
    by, turn, swap = how.get("scale", 1.0), how.get("turn", {}), how.get("swap", {})
    stands = {d: shrink(clean(Image.open(root / "rotations" / f"{turn.get(d, d)}.png")), by) for d in DIRS}
    if "like" in how:
        page = np.array(Image.open(OUT / how["like"][0] / f"{how['like'][1]}.png").convert("RGBA"))
        spots = {d: onto(page[j * CELL:(j + 1) * CELL, :CELL], stands[d]) for j, d in enumerate(DIRS)}
    else:
        spots = feet(stands)
    rows = []
    for d in DIRS:
        source = swap.get(d, d)
        files = sorted((folder / turn.get(source, source)).glob("*.png")) if folder and d in how.get("only", DIRS) and (folder / turn.get(source, source)).is_dir() else []
        picks = how.get("pick", {}).get(source, how.get("pick", {}).get("all"))
        rows.append(([files[k] for k in picks] if files and picks else files, source))
    most = max(1, max(len(files) for files, _ in rows))
    sheet, cut = np.zeros((CELL * 8, CELL * most, 4), np.uint8), 0
    for j, (d, (files, source)) in enumerate(zip(DIRS, rows)):
        pages = [shrink(clean(Image.open(f), how.get("alone", False)), by) for f in files] or ([] if "only" in how else [stands[d]] * most)
        x0, y0 = spots[source]
        for i, a in enumerate(pages):
            h, w = a.shape[:2]
            x, y = x0, y0
            if files and source != d:      # 맞은편을 뒤집음: 발의 자리를 가운데에 두고 뒤집습니다
                a, x = a[:, ::-1], 2 * FOOT[0] - x0 - w
            l, u, r, b = max(x, 0), max(y, 0), min(x + w, CELL), min(y + h, CELL)
            cut += int((a[..., 3] > 0).sum() - (a[u - y:b - y, l - x:r - x, 3] > 0).sum())
            sheet[j * CELL + u:j * CELL + b, i * CELL + l:i * CELL + r] = a[u - y:b - y, l - x:r - x]
    (OUT / who).mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(OUT / who / f"{motion}.png", optimize=True)
    print(f"{who}/{motion} {sheet.shape[1]}x{sheet.shape[0]} 장 {[len(files) for files, _ in rows]}" + (f"  칸 밖으로 잘린 점 {cut}" if cut else ""))
    return sheet


if __name__ == "__main__":
    look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
    given = [a for a in sys.argv[1:] if not a.startswith("--") and a != look]
    made = []
    for (who, motion), how in SHEETS.items():
        if (not given or who in given or f"{who}/{motion}" in given) and (ART / how["from"]).is_dir():
            sheet = pack(who, motion, how)
            if sheet is not None:
                made.append((who, motion, sheet))
    if look and made:
        most = max(s.shape[1] for _, _, s in made) // CELL + 1
        out = Image.new("RGB", (CELL * most, CELL * 8 * len(made)), (96, 112, 84))
        for k, (who, motion, sheet) in enumerate(made):
            stand = OUT / who / "idle.png"
            if stand.is_file():
                first = Image.open(stand).convert("RGBA").crop((0, 0, CELL, CELL * 8))
                out.paste(first, (0, k * CELL * 8), first)
            page = Image.fromarray(sheet)
            out.paste(page, (CELL, k * CELL * 8), page)
        out.save(look)
