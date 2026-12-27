"""PixelLab 에서 내려받은 리드의 장을 게임 시트로 묶습니다.
  uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/reed_sheets.py
칸 256, 발 (128, 200), 줄은 S SE E NE N NW W SW (주인공의 시트와 같은 규칙).

그림은 PixelLab 인물 "companion R4"(id 4401f339-605a-45c1-b0b4-8dfaf1412176)입니다. 기획자가 고른 시안
(그림 폴더의 round-2026-12-24-companion/codex2/R4_straight.png)을 기준 그림으로 넣어 여덟 방향을 뽑았습니다.
시안이 정면이 아니라 비스듬히(남동쪽) 서 있어서, PixelLab 이 붙인 방향 이름은 모두 한 칸씩 밀려 있습니다
("south" 라고 나온 것이 실제로는 남동쪽). 아래의 TURN 이 그것을 바로잡습니다.
내려받기와 모아 보기: 그림 폴더의 round-2026-12-24-companion/pixellab/pull.sh, look.sh
"""
import glob
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-24-companion/pixellab/raw"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/reed"
DIRS = "south south-east east north-east north north-west west south-west".split()
# 게임의 방향: PixelLab 이 붙인 이름
TURN = {DIRS[i]: DIRS[i - 1] for i in range(8)}
CELL = 256
FOOT = (128, 200)
# 동작: (PixelLab 의 동작 이름, 방향마다 (시작 장, 장 수) 또는 쓸 장의 목록. 없으면 처음부터 모두)
# 발 걸기(trip)는 달아나는 고블린의 앞에 다리를 쭉 뻗는 그림입니다. 차례는 companion.gd 의 _show 와 같습니다: 내밀기 하나, 뻗고 있기 셋(되풀이), 거두기 둘.
# 북서쪽과 북동쪽은 다리를 너무 높이 차올린 장이 많아, 낮게 뻗은 장(5 와 13, 3 과 12)만 씁니다
MOTIONS = {
    "idle": ("idle", {}), "run": ("run", {}), "walk": ("walk_a", {"south": (15, 9)}),
    "trip": ("trip", {
        "south": [2, 4, 7, 10, 13, 14], "south-east": [2, 4, 7, 10, 14, 15], "east": [2, 4, 7, 10, 13, 14], "north-east": [2, 3, 12, 3, 13, 14],
        "north": [2, 5, 8, 11, 14, 15], "north-west": [4, 5, 13, 5, 4, 14], "west": [2, 5, 8, 11, 15, 2], "south-west": [3, 5, 8, 11, 14, 15]}),
}
# 몇 방향만 뽑은 동작. 나머지 줄은 비워 둡니다. 걷기는 주인공과 나란히 걸으며 말하는 장면에 쓰고, 왼발을 앞에 디딘 장부터
# 두 걸음(아홉 장)입니다. 남쪽으로 걸을 때 디딘 발은 화면에서 한 바퀴에 약 52px 뒤로 갑니다(장마다 약 6px)
ONLY = {"walk": ["south"]}


def clean(image: Image.Image) -> Image.Image:
    """반투명한 테두리를 없애고 몸에서 떨어진 작은 점을 지웁니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if count > 1:
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
        for i, size in enumerate(sizes, 1):
            if size < 14:
                a[labels == i] = 0
    return Image.fromarray(a)


def state() -> Path:
    return next(p for p in ART.iterdir() if (p / "rotations").is_dir())


def shift(direction: str) -> tuple[int, int]:
    """그 방향의 선 그림에서 머리의 가운데와 두 발 사이의 땅을 찾아, 칸의 발 자리에 오게 옮길 거리를 냅니다."""
    a = np.array(Image.open(state() / "rotations" / f"{direction}.png").convert("RGBA"))[..., 3] > 128
    rows = np.where(a.any(1))[0]
    head = float(np.where(a[rows[0]:rows[0] + 44])[1].mean())
    wide = a.sum(1)
    low = int(max(y for y in rows if wide[y] >= 12))      # 장화의 밑(칼끝은 가늘어서 세지 않습니다)
    return round(FOOT[0] - head), FOOT[1] - (low - 4)


def build(name: str) -> None:
    source, picks = MOTIONS[name]
    rows = {}
    for d in ONLY.get(name, DIRS):
        files = sorted(glob.glob(str(state() / "animations" / source / TURN[d] / "*.png")))
        pick = picks.get(d, (0, len(files)))
        chosen = pick if isinstance(pick, list) else [(pick[0] + i) % len(files) for i in range(pick[1])]
        rows[d] = [files[i] for i in chosen]
    sheet = Image.new("RGBA", (max(len(r) for r in rows.values()) * CELL, len(DIRS) * CELL))
    for j, d in enumerate(DIRS):
        if d not in rows:
            continue
        dx, dy = shift(TURN[d])
        for i, file in enumerate(rows[d]):
            frame = clean(Image.open(file))
            assert frame.size == (CELL, CELL), frame.size
            sheet.alpha_composite(frame.crop((max(-dx, 0), max(-dy, 0), CELL - max(dx, 0), CELL - max(dy, 0))), (i * CELL + max(dx, 0), j * CELL + max(dy, 0)))
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT / f"{name}.png", optimize=True)
    print(name, sheet.size, [len(rows.get(d, [])) for d in DIRS])


for motion in MOTIONS:
    build(motion)
