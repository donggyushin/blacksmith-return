"""대검을 든 주인공의 장을 게임 시트로 묶습니다.
  uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/hero_great_sheets.py
대검을 덧그린 장은 그림 폴더의 round-2026-12-25-hero-greatsword/ 에서 만듭니다(크기 1.9배, 기획자가 고름):
  python -I build2.py 1.9 19 fierce  (가로 베기. 쓸 장과 칼 자리는 sweep2.json 이고 mk2.py 가 적음)
  python -I build2.py 1.9 19 back sweep3.json  (되돌려 베기. mk3.py 가 적음. 첫 공격의 끝 자세에서 이어짐)
  python -I build2.py 1.9 19 overhead sweep6.json  (머리 위로 크게 휘돌려 베기. mk6.py 가 적음)
  python -I build2.py 1.9 19 slam sweep5.json  (뛰어 내려치기. mk4.py 가 적음)
  남·북·북동·북서는 mk7.py 가 네 json 의 해당 방향을 새로 뽑은 장으로 바꿈(mk2~mk6 을 다시 돌렸으면 mk7 도 다시)
  python -I carry.py 1.9 19 carry19  (서 있기, 달리기)
대검이 길어 칸이 448 입니다(다른 인물은 256). 발은 칸의 (224, 296) 이고, 줄은 S SE E NE N NW W SW 입니다. figure.gd 의 CELLS 와 같은 값이어야 합니다.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-25-hero-greatsword"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/hero_great"
DIRS = "south south-east east north-east north north-west west south-west".split()
CELL = 448
PAD = 128      # 덧그린 장은 256 칸의 둘레에 128 씩 자리를 더한 512 칸입니다
DOWN = -7      # hero_sheets.py 와 같습니다
# 방향: (한 바퀴의 시작 장, 장 수, 첫 칸에 둘 장). 첫 칸은 칼 든 달리기(hero/run.png)와 같은 발이 나간 때입니다(legs.py 로 고름)
RUN = {
    "south": (5, 8, 5), "south-east": (3, 9, 9), "east": (3, 10, 11), "north-east": (3, 9, 10),
    "north": (4, 8, 6), "north-west": (3, 9, 6), "west": (2, 11, 8), "south-west": (3, 12, 9),
}


def head_x(state: str, direction: str) -> float:
    a = np.array(Image.open(ART / state / "rotations" / f"{direction}.png").convert("RGBA")).astype(int)
    # 어깨에 걸친 칼이 머리 옆에 있으므로 은색은 빼고 잽니다
    grey = (a[..., :3].max(-1) - a[..., :3].min(-1) < 46) & (a[..., :3].max(-1) > 118)
    return float(np.where((a[:85, :, 3] > 128) & ~grey[:85])[1].mean())


def build(name: str, state: str, rows: dict, flip: dict = {}) -> None:
    """flip 은 {방향: 맞은편 방향}. rows 에 적은 맞은편의 장을 좌우로 뒤집어 씁니다."""
    sheet = Image.new("RGBA", (max(map(len, rows.values())) * CELL, len(DIRS) * CELL))
    for j, d in enumerate(DIRS):
        dx = round(128 - head_x(state, flip.get(d, d)))
        for i, path in enumerate(rows[d]):
            frame = Image.open(ART / path)
            assert frame.size == (256 + PAD * 2,) * 2
            edge = (CELL - 256) // 2 - PAD
            cell = Image.new("RGBA", (CELL, CELL))
            cell.paste(frame, (edge + dx, edge + DOWN))
            if d in flip:
                cell = cell.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            rim = np.array(cell)[..., 3]
            if rim[0].any() or rim[-1].any() or rim[:, 0].any() or rim[:, -1].any():
                raise SystemExit(f"{name} {d} {i} 의 그림이 칸 밖으로 잘립니다. CELL 을 키우십시오")
            sheet.paste(cell, (i * CELL, j * CELL))
    sheet.save(OUT / f"{name}.png", optimize=True)
    print(name, sheet.size)


OUT.mkdir(exist_ok=True)
SHOULDER, SWORD = "shoulder/Sword_on_shoulder", "raw/Longsword"
build("idle", SHOULDER, {d: [f"carry19/idle_shoulder_{d}_{i:02d}.png" for i in range(8)] for d in DIRS})
build("run", SHOULDER, {d: [f"carry19/run_shoulder{'_east_b' if d == 'east' else ''}_{d}_{a + (first - a + i) % n:02d}.png" for i in range(n)]
                        for d, (a, n, first) in RUN.items()})
# PixelLab 이 몸을 엉뚱한 쪽으로 돌려 그린 방향은 맞은편을 뒤집어 씁니다
def turned(folder: str, count: int, flip: dict) -> dict:
    return {d: [f"{folder}/{flip.get(d, d)}_{i}.png" for i in range(count)] for d in DIRS}


# 뒤집으면 휘두르는 쪽도 바뀌므로, 뒤집은 가로 베기에는 되돌려 베기를, 되돌려 베기에는 가로 베기를 씁니다
SIDES = {"south-west": "south-east", "north-east": "north-west"}
own, back = turned("fierce", 9, SIDES), turned("back", 9, SIDES)
build("sweep", SWORD, {d: (back if d in SIDES else own)[d] for d in DIRS}, SIDES)
build("sweep_back", SWORD, {d: (own if d in SIDES else back)[d] for d in DIRS}, SIDES)
build("overhead", SWORD, turned("overhead", 12, {}))
DROPS = {"south-west": "south-east", "north-west": "north-east"}
build("slam", SWORD, turned("slam", 10, DROPS), DROPS)
