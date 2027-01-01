"""대검을 든 주인공의 장을 게임 시트로 묶습니다.
  uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/hero_great_sheets.py
대검을 덧그린 장은 그림 폴더의 round-2026-12-25-hero-greatsword/ 에서 만듭니다(크기 1.9배, 기획자가 고름):
  python -I build2.py 1.9 19 fierce  (가로 베기. 쓸 장과 칼 자리는 sweep2.json 이고 mk2.py 가 적음)
  python -I build2.py 1.9 19 back sweep3.json  (되돌려 베기. mk3.py 가 적음. 첫 공격의 끝 자세에서 이어짐)
  python -I build2.py 1.9 19 overhead sweep6.json  (머리 위로 크게 휘돌려 베기. mk6.py 가 적음)
  python -I build2.py 1.9 19 slam sweep5.json  (뛰어 내려치기. mk4.py 가 적음)
  남·북·북동·북서는 mk7.py 가 네 json 의 해당 방향을 새로 뽑은 장으로 바꿈(mk2~mk6 을 다시 돌렸으면 mk7 도 다시)
  남쪽의 네 공격은 mk9.py 가 다시 바꿈(mk7 뒤에 돌림)
  python -I mk8.py body  (구르기, 맞기, 쓰러지기. 칼 든 그림과 같은 장에 칼만 바꿔 그림)
  python -I carry.py 1.9 19 carry19  (서 있기, 달리기)
  python -I help.py 1.9 19 carry19  (쓰러진 동료에게 손을 내밀기)
  python -I mk10.py && python -I build2.py 1.9 19 hail hail.json  (하늘로 곧게 치켜들기. 북쪽만)
대검이 길어 칸이 448 입니다(다른 인물은 256). 발은 칸의 (224, 296) 이고, 줄은 S SE E NE N NW W SW 입니다. figure.gd 의 CELLS 와 같은 값이어야 합니다.
칸마다 손잡이와 칼끝이 놓인 자리는 blade.json 에 적습니다([손잡이 x, y, 칼끝 x, y]. hot_blade.gd 가 달아오른 칼날과 불티를 그릴 때 씀).
대검의 색(BLADE, GUARD)은 assets/shaders/hot_blade.gdshader 가 칼날을 알아보는 값이라, 바꾸면 그 파일도 함께 고칩니다.
"""
import json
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


def build(name: str, state: str, rows: dict, flip: dict = {}, at: dict = {}) -> None:
    """flip 은 {방향: 맞은편 방향}. rows 에 적은 맞은편의 장을 좌우로 뒤집어 씁니다.
    at 은 {장: [몸의 가로 가운데, 맨 아래]}. 적혀 있으면 장마다 몸을 가운데에 두고 땅에 붙입니다(구르기가 공중에 떠서 나오므로)."""
    sheet = Image.new("RGBA", (max(map(len, rows.values())) * CELL, len(DIRS) * CELL))
    for j, d in enumerate(DIRS):
        dx = round(128 - head_x(state, flip.get(d, d)))
        for i, path in enumerate(rows[d]):
            frame = Image.open(ART / path)
            assert frame.size == (256 + PAD * 2,) * 2
            edge = (CELL - 256) // 2 - PAD
            cell = Image.new("RGBA", (CELL, CELL))
            x, low = at.get(Path(path).stem, (128 - dx, 206 - DOWN))
            cell.paste(frame, (edge + round(128 - x), edge + 206 - low))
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
# 여섯 장: 허리를 굽히며 왼손을 내밂(0, 1), 붙잡고 기다림(2, 3, 되풀이), 일으켜 세움(4, 5). 칼 든 그림은 party_sheets.py 의 hero/help 이고 장의 차례가 같습니다
build("help", SHOULDER, {d: [f"carry19/helpup_{d}_{i:02d}.png" for i in (2, 3, 5, 7, 10, 11)] for d in DIRS})
# PixelLab 이 몸을 엉뚱한 쪽으로 돌려 그린 방향은 맞은편을 뒤집어 씁니다
def turned(folder: str, count: int, flip: dict) -> dict:
    return {d: [f"{folder}/{flip.get(d, d)}_{i}.png" for i in range(count)] for d in DIRS}


# 뒤집으면 휘두르는 쪽도 바뀌므로, 남서와 북동의 가로 베기에는 맞은편의 되돌려 베기를, 되돌려 베기에는 가로 베기를 씁니다.
# 북서는 북동과 거울처럼 같게 합니다(기획자가 북동을 좋다고 하고 북서를 어색하다고 함, 2026-12-26)
SIDES, CROSS = {"south-west": "south-east", "north-east": "north-west"}, ("south-west", "north-east", "north-west")
own, back = turned("fierce", 9, SIDES), turned("back", 9, SIDES)
build("sweep", SWORD, {d: (back if d in CROSS else own)[d] for d in DIRS}, SIDES)
build("sweep_back", SWORD, {d: (own if d in CROSS else back)[d] for d in DIRS}, SIDES)
RING = {"north-west": "north-east"}
build("overhead", SWORD, turned("overhead", 12, RING), RING)
DROPS = {"south-west": "south-east", "north-west": "north-east"}
build("slam", SWORD, turned("slam", 10, DROPS), DROPS)
# 먼 데로 불빛을 보내며 하늘로 치켜듦(넷째 날 밤). 북쪽만 있습니다
build("hail", SWORD, {d: [f"hail/north_{i}.png" for i in range(4)] if d == "north" else [] for d in DIRS})
# 쓸 장은 칼 든 그림(hero_sheets.py 의 ROLL, HURT, DOWN_FRAMES)과 같습니다. 맞고 쓰러지는 서와 남서는 원본이 오른쪽을 보고 있어 동과 남동을 뒤집습니다
ROLL = {
    "south": [4, 5, 6, 7, 8, 9, 10, 11], "south-east": [2, 3, 4, 5, 7, 8, 10, 12], "east": [2, 3, 4, 5, 6, 7, 8, 10], "north-east": [2, 3, 5, 6, 7, 8, 9, 11],
    "north": [2, 4, 5, 6, 7, 8, 9, 11], "north-west": [2, 3, 5, 6, 7, 8, 9, 11], "west": [3, 5, 6, 7, 8, 9, 10, 12], "south-west": [4, 5, 6, 7, 8, 9, 10, 12],
}
HURT = {"south": 5, "south-east": 6, "east": 4, "north-east": 4, "north": 4, "north-west": 4}
DOWN_FRAMES = {"south": [4, 8, 9, 10, 12], "south-east": [6, 8, 9, 10, 12], "east": [4, 6, 7, 8, 12]}
FALLS = {"west": "east", "south-west": "south-east"}
build("roll", SWORD, {d: [f"body/roll_{d}_{n:02d}.png" for n in ROLL[d]] for d in DIRS}, {}, json.loads((ART / "body/at.json").read_text()))
build("hurt", SWORD, {d: [f"body/fall_{FALLS.get(d, d)}_{HURT[FALLS.get(d, d)]:02d}.png"] for d in DIRS}, FALLS)
build("down", SWORD, {d: [f"body/fall_{FALLS.get(d, d)}_{n:02d}.png" for n in DOWN_FRAMES.get(FALLS.get(d, d), [4, 7, 8, 9, 12])] for d in DIRS}, FALLS)


BLADE = [(169, 96, 66), (55, 39, 43), (78, 54, 60), (177, 140, 140), (42, 28, 32)]
GUARD = [(201, 138, 58), (92, 58, 30)]


def colored(a: np.ndarray, colors: list) -> np.ndarray:
    """colors 로 그려진 점들의 자리 [[x, y], ...]."""
    ys, xs = np.nonzero(np.any([(a[..., :3] == c).all(-1) for c in colors], axis=0) & (a[..., 3] > 0))
    return np.stack([xs, ys], 1).astype(float)


def ends(a: np.ndarray) -> list:
    """한 칸의 [손잡이 x, y, 칼끝 x, y]. 칼날이 보이지 않으면 []. 몸에 가린 칸은 보이는 데까지입니다."""
    blade, guard = colored(a, BLADE), colored(a, GUARD)
    if len(blade) < 30:
        return []
    middle = blade.mean(0)
    axis = np.linalg.svd(blade - middle, full_matrices=False)[2][0]
    along = (blade - middle) @ axis
    pair = [middle + axis * along.min(), middle + axis * along.max()]
    # 날밑에 가까운 쪽이 손잡이입니다. 날밑이 가렸으면 몸에 가까운 쪽입니다
    near = guard.mean(0) if len(guard) > 4 else np.array([CELL / 2, 210.0])
    pair.sort(key=lambda p: np.hypot(*(p - near)))
    return [round(float(v)) for p in pair for v in p]


spots = {}
for path in sorted(OUT.glob("*.png")):
    sheet = np.array(Image.open(path).convert("RGBA"))
    spots[path.stem] = [[ends(sheet[j * CELL:(j + 1) * CELL, i * CELL:(i + 1) * CELL]) for i in range(sheet.shape[1] // CELL)] for j in range(len(DIRS))]
(OUT / "blade.json").write_text(json.dumps(spots, separators=(",", ":")) + "\n")
print("blade.json", {name: sum(bool(c) for row in rows for c in row) for name, rows in spots.items()})
