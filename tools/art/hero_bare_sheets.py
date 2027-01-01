"""칼을 들지 않은 주인공의 장을 게임 시트로 묶습니다(감옥에서 칼을 빼앗긴 뒤).
  uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/hero_bare_sheets.py
칸 256, 발 (128, 200), 줄은 S SE E NE N NW W SW. 칼 든 주인공(hero_sheets.py)과 같은 규칙이고 같은 자리에 섭니다.
그림은 PixelLab 인물 "young swordsman bare C" 의 첫 상태(192 칸. 칼 든 "Longsword" 상태의 바탕이 된 원본)로 뽑은 것입니다.
동작의 장은 192 보다 큰 칸(236 또는 240)으로 나오므로 칸의 크기를 보고 가운데를 맞춥니다.
내려받기와 모아 보기: 그림 폴더의 round-2026-12-24-hero-bare/pull.sh, look.sh. 달리기의 한 바퀴는 loops.py 로 골랐습니다.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-24-hero-bare/raw/bare/Idle"
GRASP = Path.home() / "Documents/blacksmith-return-art/round-2026-12-26-grasp/pixellab/raw/Idle"      # 대검을 쥐는 장면에서 뽑은 것
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/hero_bare"
DIRS = "south south-east east north-east north north-west west south-west".split()
CELL = 256
WIDE = 32   # 칼 든 주인공은 같은 몸을 256 칸에 그린 것입니다(192 칸의 둘레에 32 씩)
DOWN = -7   # 두 발 사이의 땅을 발 자리(y 200)에 맞춥니다. hero_sheets.py 와 같은 값


def clean(image: Image.Image) -> Image.Image:
    """몸에서 떨어진 작은 조각을 지웁니다. 서쪽 달리기의 발 둘레에 섞여 나온 밝은 획(24px 까지)도 여기서 지워집니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if count > 1:
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
        for i, size in enumerate(sizes, 1):
            if size < 30:
                a[labels == i] = 0
    return Image.fromarray(a)


def bloodless(image: Image.Image) -> Image.Image:
    """맞는 동작에 섞여 나온 새빨간 얼룩을 지웁니다."""
    a = np.array(image)
    a[(a[..., 0] > 200) & (a[..., 1] < 60) & (a[..., 2] < 60)] = 0
    return Image.fromarray(a)


# 몸에 붙어 있어 clean 이 지우지 못하는 밝은 획: (동작 폴더, 방향, 장) → 원본에서 지울 네모(x0, y0, x1, y1)
SPARKS = {("run_bare_long", "west", 10): (167, 188, 172, 192)}


def brown(image: Image.Image) -> Image.Image:
    """몇 방향에서 검붉게 나온 장갑을 다른 방향과 같은 가죽 갈색으로 맞춥니다."""
    a = np.array(image).astype(int)
    r, g = a[..., 0], a[..., 1]
    red = (a[..., 3] > 0) & (r > 60) & (g < r * 0.25)
    for c, k in enumerate((0.85, 0.42, 0.27)):
        a[..., c] = np.where(red, np.clip(r * k, 0, 255), a[..., c])
    return Image.fromarray(a.astype(np.uint8))


def head_x(direction: str) -> float:
    a = np.array(Image.open(ART / "rotations" / f"{direction}.png").convert("RGBA"))
    return float(np.where(a[:85 - WIDE, :, 3] > 128)[1].mean()) + WIDE


def frame(folder: str, direction: str, n: int) -> Image.Image:
    image = Image.open((GRASP if folder in ("look_glove_a", "reach_down_a") else ART) / "animations" / folder / direction / f"frame_{n:03d}.png").convert("RGBA")
    if (folder, direction, n) in SPARKS:
        a = np.array(image)
        x0, y0, x1, y1 = SPARKS[folder, direction, n]
        a[y0:y1, x0:x1] = np.where(a[y0:y1, x0:x1, :1] > 100, 0, a[y0:y1, x0:x1])      # 밝은 획만. 장화의 짙은 선은 남깁니다
        image = Image.fromarray(a)
    return brown(clean(bloodless(image)))


def body(image: Image.Image) -> tuple[float, int]:
    """몸의 가로 가운데와 맨 아래."""
    a = np.array(image.getchannel("A")) > 0
    rows = np.where(a.sum(1) >= 5)[0]
    return float(np.where(a)[1].mean()), int(rows.max())


def pick(name: str, rows: dict, ground: bool = False, flips: dict = {}) -> None:
    """방향마다 고른 장을 그 순서대로 묶습니다. rows 는 방향: (동작 폴더, [장 번호…]). 장은 번호, 또는 (다른 동작, 번호).
    ground 이면 장마다 몸을 가운데에 두고 땅에 붙입니다(구르기가 공중에 떠서 나오므로). flips 는 다른 방향을 뒤집어 쓸 방향입니다."""
    columns = max(len(frames) for _, frames in rows.values())
    sheet = Image.new("RGBA", (columns * CELL, len(DIRS) * CELL))
    for j, way in enumerate(DIRS):
        d = flips.get(way, way)
        if d not in rows:       # 아직 뽑지 않은 방향의 줄은 비워 둡니다
            continue
        folder, frames = rows[d]
        for i, n in enumerate(frames):
            source, n = n if isinstance(n, tuple) else (folder, n)
            image = frame(source, d, n)
            pad = (CELL - image.width) // 2
            at = (round(128 - head_x(d)) + pad, DOWN + pad)
            if ground:
                x, low = body(image)
                at = (round(128 - x), 206 - low)
            cell = Image.new("RGBA", (CELL, CELL))
            cell.paste(image, at)
            sheet.paste(cell.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if way in flips else cell, (i * CELL, j * CELL))
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT / f"{name}.png", optimize=True)
    print(name, sheet.size)


def loop(folder: str, start: int, count: int) -> tuple:
    return folder, list(range(start, start + count))


# 숨쉬기: 여덟 장이 한 바퀴
IDLE = {d: loop("idle_bare", 0, 8) for d in DIRS}
# 달리기: 방향마다 (시작 장, 한 바퀴의 장 수). 첫 장은 칼 든 주인공의 달리기 첫 장(왼발이 앞)과 다리가 가장 닮은 장입니다
RUN = {
    "south": loop("run_bare_long", 3, 6), "south-east": loop("run_bare_long", 4, 8), "east": loop("run_bare_long", 7, 6),
    "north-east": loop("run_bare_long", 4, 8), "north": loop("run_bare_long", 3, 6), "north-west": loop("run_bare_long", 4, 8),
    "west": loop("run_bare_long", 6, 8), "south-west": loop("run_bare_long", 10, 6),
}
# 걷기: 리드와 나란히 걸으며 말하는 장면에 씁니다. 아직 남쪽만 있습니다. 왼발을 앞에 디딘 장부터 두 걸음(열한 장)이고,
# 남쪽으로 걸을 때 디딘 발은 화면에서 한 바퀴에 약 45px 뒤로 갑니다(장마다 약 4px. 이만큼 나아가면 발이 미끄러지지 않습니다)
WALK = {"south": loop("walk_b", 21, 11)}
# 대검을 쥐는 장면(남쪽만): 장갑 낀 손을 펴 들고 내려다보다 주먹을 쥠, 한쪽 무릎을 꿇고 바닥의 자루로 손을 뻗음
GLOVE = {"south": ("look_glove_a", [1, 2, 3, 4, 5, 12, 13, 14, 15, 16])}
REACH = {"south": ("reach_down_a", [3, 4, 5, 6, 7, 8])}
# 쓰러지기(down): 맞고 비틀거림 → 넘어감 → 누움. 마지막 장은 바닥에 누워 가만히 있는 모습이고,
# 감옥에서는 이 장으로 누워 있다가 거꾸로 넘겨 일어납니다. 피나 칼자국이 섞여 나온 앞쪽 장은 쓰지 않습니다.
# E 는 누운 장의 가슴에 피 얼룩이 남아 다시 뽑은 것(fall_bare_b)을 씁니다.
DOWN_FRAMES = {
    "south": ("fall_bare", [1, 2, 3, 4, 12]), "south-east": ("fall_bare", [4, 5, 6, 7, 12]), "east": ("fall_bare_b", [4, 5, 6, 7, 12]),
    "north-east": ("fall_bare", [3, 4, 5, 6, 12]), "north": ("fall_bare", [2, 3, 4, 5, 12]), "north-west": ("fall_bare", [3, 5, 6, 7, 12]),
    "west": ("fall_bare", [5, 6, 7, 8, 12]), "south-west": ("fall_bare", [4, 5, 6, 7, 12]),
}
# 맞기(hurt): 쓰러지기의 움찔하는 한 장. 서와 남서의 원본은 오른쪽을 보고 있어 동과 남동을 뒤집습니다(hero_sheets.py 와 같음)
HURT = {"south": 1, "south-east": 4, "east": 4, "north-east": 3, "north": 3, "north-west": 3}
FALLS = {"west": "east", "south-west": "south-east"}
# 구르기: 웅크림 → 구름 → 일어섬의 여덟 장
ROLL = {
    "south": ("roll_bare", [2, 3, 4, 5, 6, 7, 8, 9]), "south-east": ("roll_bare", [2, 3, 4, 5, 6, 7, 9, 10]),
    "east": ("roll_bare", [2, 3, 4, 5, 6, 7, 9, 10]), "north-east": ("roll_bare", [2, 3, 4, 5, 6, 7, 8, 9]),
    "north": ("roll_bare", [2, 3, 4, 5, 6, 7, 8, 9]), "north-west": ("roll_bare", [2, 3, 4, 5, 6, 7, 8, 9]),
    "west": ("roll_bare", [2, 3, 4, 6, 7, 8, 9, 10]), "south-west": ("roll_bare", [2, 3, 4, 5, 6, 7, 8, 9]),
}

if __name__ == "__main__":
    pick("idle", IDLE)
    pick("run", RUN)
    pick("walk", WALK)
    pick("glove", GLOVE)
    pick("reach", REACH)
    pick("down", DOWN_FRAMES)
    pick("hurt", {d: ("fall_bare", [n]) for d, n in HURT.items()}, flips=FALLS)
    pick("roll", ROLL, ground=True)
    # 서 있는 한 장(still.png). 칼 든 주인공의 still 과 같은 쓰임
    still = clean(Image.open(ART / "rotations" / "south.png").convert("RGBA"))
    still.crop(still.getbbox()).save(OUT / "still.png", optimize=True)
