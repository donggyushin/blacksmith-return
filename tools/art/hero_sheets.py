"""PixelLab 에서 내려받은 주인공의 장을 게임 시트로 묶습니다.
  uv run --no-project --with pillow --with numpy --with scipy python tools/art/hero_sheets.py
칸 256, 발 (128, 200), 줄은 S SE E NE N NW W SW. 방향마다 장 수가 다를 수 있고, 남는 칸은 비워 둡니다.
달리기의 첫 장은 모든 방향에서 왼발이 앞에 나간 때입니다(도는 순간에 발이 바뀌지 않게).
"""
import glob
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-22-hero-pixellab/raw/s7/Longsword"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/hero"
DIRS = "south south-east east north-east north north-west west south-west".split()
CELL = 256
DOWN = -7  # 두 발 사이의 땅을 발 자리(y 200)에 맞춥니다
# 방향: (동작 폴더, 시작 장, 한 바퀴의 장 수). 고른 과정은 그림 폴더의 loops.py
RUN = {
    "south": ("south_c", 4, 8), "south-east": ("run_long", 2, 8), "east": ("run_long", 2, 12),
    "north-east": ("run_back_a", 0, 6), "north": ("run_low", 0, 6), "north-west": ("run_long", 2, 8),
    "west": ("run_low", 1, 6), "south-west": ("run_long", 7, 6),
}


def clean(image: Image.Image) -> Image.Image:
    """몸에서 떨어진 작은 점을 지웁니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if count > 1:
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
        for i, size in enumerate(sizes, 1):
            if size < 14:
                a[labels == i] = 0
    return Image.fromarray(a)


def silver(image: Image.Image) -> Image.Image:
    """몇 방향에서 파랗게 나온 칼자국을 다른 방향과 같은 은색으로 맞춥니다."""
    a = np.array(image).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    blue = (b > r + 34) & (b > 110)
    grey = (r * 0.25 + g * 0.35 + b * 0.40)
    for c, k in enumerate((0.96, 1.0, 1.06)):
        a[..., c] = np.where(blue, np.clip(grey * k, 0, 255), a[..., c])
    return Image.fromarray(a.astype(np.uint8))


def head_x(direction: str) -> float:
    a = np.array(Image.open(ART / "rotations" / f"{direction}.png").convert("RGBA"))
    return float(np.where(a[:85, :, 3] > 128)[1].mean())


def build(name: str, rows: dict) -> None:
    columns = max(n for _, _, n in rows.values())
    sheet = Image.new("RGBA", (columns * CELL, len(DIRS) * CELL))
    for j, d in enumerate(DIRS):
        folder, start, count = rows[d]
        files = sorted(glob.glob(str(ART / "animations" / folder / d / "*.png")))
        for i in range(count):
            frame = clean(Image.open(files[start + i]))
            assert frame.size == (CELL, CELL)
            cell = Image.new("RGBA", (CELL, CELL))
            cell.paste(frame, (round(128 - head_x(d)), DOWN))
            sheet.paste(cell, (i * CELL, j * CELL))
    sheet.save(OUT / f"{name}.png", optimize=True)
    print(name, sheet.size)


def bloodless(image: Image.Image) -> Image.Image:
    """맞는 동작에 섞여 나온 새빨간 얼룩을 지웁니다."""
    a = np.array(image)
    a[(a[..., 0] > 200) & (a[..., 1] < 60) & (a[..., 2] < 60)] = 0
    return Image.fromarray(a)


def body(image: Image.Image) -> tuple[float, int]:
    """칼을 뺀 몸의 가로 가운데와 맨 아래."""
    a = np.array(image).astype(int)
    r, b = a[..., 0], a[..., 2]
    mask = (a[..., 3] > 0) & ((r > b + 20) | (r + a[..., 1] + b < 150))
    rows = np.where(mask.sum(1) >= 5)[0]
    return float(np.where(mask)[1].mean()), int(rows.max())


def pick(name: str, rows: dict, ground: bool = False, flips: dict = {}) -> None:
    """방향마다 고른 장을 그 순서대로 묶습니다. 장은 번호, 또는 (다른 동작, 번호).
    ground 이면 장마다 몸을 가운데에 두고 땅에 붙입니다(구르기가 공중에 떠서 나오므로).
    flips 에 있는 방향은 적힌 방향의 줄을 뒤집어 씁니다."""
    columns = max(len(frames) for _, frames in rows.values())
    sheet = Image.new("RGBA", (columns * CELL, len(DIRS) * CELL))
    for j, row in enumerate(DIRS):
        d = flips.get(row, row)
        folder, frames = rows[d]
        for i, frame in enumerate(frames):
            source, n = frame if isinstance(frame, tuple) else (folder, frame)
            image = silver(clean(bloodless(Image.open(ART / "animations" / source / d / f"frame_{n:03d}.png").convert("RGBA"))))
            cell = Image.new("RGBA", (CELL, CELL))
            at = (round(128 - head_x(d)), DOWN)
            if ground:
                x, low = body(image)
                at = (round(128 - x), 206 - low)
            cell.paste(image, at)
            if d != row:
                cell = cell.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            sheet.paste(cell, (i * CELL, j * CELL))
    sheet.save(OUT / f"{name}.png", optimize=True)
    print(name, sheet.size)


# 공격. 가벼운 단은 끝에서 셋째 장, 내려치기는 끝에서 넷째 장이 베는 순간입니다(hero.gd 의 _attack_frame).
SLASH_1 = {
    "south": ("slash_down", [3, 4, 5, 6, 7, 8]), "south-east": ("slash_down", [3, 4, 6, 7, 8, 9]),
    "east": ("slash_down", [1, 2, 3, 4, 5, 6]), "north-east": ("slash_down_back", [5, 6, 7, 8, 9, 10]),
    "north": ("slash_down_back", [5, 7, 8, 9, 10, 11]), "north-west": ("slash_down_back", [5, 6, 7, 8, 9, 10]),
    "west": ("slash_down", [3, 5, 6, 7, 8, 9]), "south-west": ("slash_down", [3, 4, 5, 6, 7, 8]),
}
SLASH_2 = {
    "south": ("slash_back", [5, 7, 8, 9, 10, 11]), "south-east": ("slash_back", [6, 8, 10, 11, 12, 12]),
    "east": ("slash_back", [5, 6, 7, 8, 9, 10]), "north-east": ("slash_back", [4, 5, 6, 7, 8, 9]),
    "north": ("slash_back", [6, 8, 9, 10, 11, 12]), "north-west": ("slash_back", [6, 8, 9, 10, 11, 12]),
    "west": ("slash_back", [6, 8, 9, 10, 11, 12]), "south-west": ("slash_back", [4, 5, 6, 7, 8, 9]),
}
# 돌려 베기의 끝은 칼자국이 남은 장뿐이라, 1단의 낮게 버틴 자세로 마칩니다
SPIN = {
    "south": ("spin", [3, 4, 5, 10, 11, 12, ("slash_down", 9)]), "south-east": ("spin", [4, 5, 8, 9, 10, 11, ("slash_down", 9)]),
    "east": ("spin", [4, 5, 7, 10, 11, 12, ("slash_down", 7)]), "north-east": ("spin", [4, 5, 6, 10, 11, 12, ("slash_down_back", 11)]),
    "north": ("spin", [4, 7, 9, 10, 11, 12, ("slash_down_back", 11)]), "north-west": ("spin", [4, 5, 7, 9, 10, 11, 12]),
    "west": ("spin", [4, 5, 8, 10, 11, 12, ("slash_down", 9)]), "south-west": ("spin", [2, 3, 5, 9, 11, 12, ("slash_down", 9)]),
}
pick("atk1", SLASH_1)
pick("atk2", SLASH_2)
pick("atk3", SPIN)
# S 의 8번 장은 몸이 뭉개져 쓰지 않습니다
CHOP = {
    "south": ("chop", [3, 4, 5, 7, 9, 10, 11, 12]), "south-east": ("chop", [2, 3, 4, 7, 8, 9, 10, 12]),
    "east": ("chop", [2, 4, 6, 7, 8, 9, 10, 12]), "north-east": ("chop", [3, 5, 7, 8, 9, 10, 11, 12]),
    "north": ("chop", [3, 6, 7, 8, 9, 10, 11, 12]), "north-west": ("chop", [3, 5, 7, 8, 9, 10, 11, 12]),
    "west": ("chop", [3, 5, 7, 9, 10, 11, 12, 12]), "south-west": ("chop", [1, 2, 4, 7, 9, 10, 11, 12]),
}
pick("atk4", CHOP)
ROLL = {
    "south": ("roll", [4, 5, 6, 7, 8, 9, 10, 11]), "south-east": ("roll", [2, 3, 4, 5, 7, 8, 10, 12]),
    "east": ("roll", [2, 3, 4, 5, 6, 7, 8, 10]), "north-east": ("roll", [2, 3, 5, 6, 7, 8, 9, 11]),
    "north": ("roll", [2, 4, 5, 6, 7, 8, 9, 11]), "north-west": ("roll", [2, 3, 5, 6, 7, 8, 9, 11]),
    "west": ("roll_b", [3, 5, 6, 7, 8, 9, 10, 12]), "south-west": ("roll_b", [4, 5, 6, 7, 8, 9, 10, 12]),
}
pick("roll", ROLL, ground=True)
# 서와 남서의 원본은 맞을 때 몸이 오른쪽을 봐서, 동과 남동을 뒤집어 씁니다(hero_great_sheets.py 의 FALLS 와 같음)
FALLS = {"west": "east", "south-west": "south-east"}
HURT = {"south": 5, "south-east": 6, "east": 4, "north-east": 4, "north": 4, "north-west": 4}
pick("hurt", {d: ("fall", [n]) for d, n in HURT.items()}, flips=FALLS)
DOWN_FRAMES = {"south": [4, 8, 9, 10, 12], "south-east": [6, 8, 9, 10, 12], "east": [4, 6, 7, 8, 12]}
pick("down", {d: ("fall", DOWN_FRAMES.get(d, [4, 7, 8, 9, 12])) for d in DIRS}, flips=FALLS)
build("idle", {d: ("idle_sword", 0, 8) for d in DIRS})
build("run", RUN)
