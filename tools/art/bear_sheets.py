"""다섯째 날의 곰(북쪽 길)의 자세 그림을 게임 시트로 묶습니다.
  uv run --no-project --with pillow --with numpy python -I tools/art/bear_sheets.py [동작 ...] [--look <그림.png>]
  동작을 적지 않으면 나와 있는 것을 모두 묶습니다. 아직 그려지지 않은 자세는 건너뜁니다.

원본은 그림 폴더의 round-2026-12-29-north/bear/pose/ 에 있고(주문서는 그 위의 BRIEF_BEAR3.md), 절반 크기라 게임이 두 배로 키웁니다.
- 싸우는 동작은 칸이 256 이고 네 발이 딛은 네모의 한가운데가 (128, 214) 입니다(bear.gd 의 FOOT). 여덟 줄이고, 왼쪽을 보는 줄은 오른쪽을 뒤집은 것입니다. 그리지 않은 방향은 가까운 방향으로 채웁니다(NEAR).
- 누운 모습(LAID)은 그림이 커서 칸이 320 이고(figure.gd 의 CELLS) 앞모습 한 줄뿐입니다. 이야기의 장면(bear_scene.gd)만 씁니다.
- 등에 걸린 빨간 담요는 그림에 없고 게임이 얹습니다(actors/bear_drape.gd). 담요만의 그림은 drape(선 곰의 여덟 방향)와 drape_low(언덕, 엎드린 곰)이고, 얹을 자리를 back.json 에 적습니다: {동작: [줄마다 [장마다 [x, y]]]}(칸 안의 점). 등의 한가운데에서 가장 높은 털이고, 뒷모습에서는 어깨 밑, 얼굴이 보이는 쪽에서는 어깨입니다(ASIDE).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/bear/pose"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/bear"
CELL, FOOT = 256, (128, 214)
WIDE = 320      # 누운 모습의 칸. 발의 자리는 사방으로 똑같이 넓힌 만큼 옮겨집니다

# 동작마다 장의 차례. 장의 이름 뒤에 방향이 붙습니다
ACTS = {
    "stand": ["stand"], "crouch": ["crouch"], "run": ["run_a", "run_b"], "skid": ["skid"], "daze": ["daze"], "slam": ["slam_a", "slam_b"], "swipe": ["swipe_a", "swipe_b"],
    "yawn": ["yawn_a", "yawn_b"], "nod": ["nod"], "warm": ["warm"],
    "drape": ["drape", "drape_run"],      # 담요만의 그림. 선 곰 위에 그대로 겹치고, 둘째 장은 자락이 펄럭입니다
}
# 방향이 없는 동작. 왼쪽을 보는 줄만 뒤집습니다
ROUND = {"roll": ["roll_a", "roll_b", "roll_c", "roll_d"], "flail": ["flail_a", "flail_b"]}
# 이야기에서만 쓰는 앞모습
SCENES = {"stretch": ["stretch"], "dig": ["dig_a", "dig_b"], "empty": ["empty"], "sniff": ["sniff_a", "sniff_b"], "found": ["found"], "sit": ["sit", "sit_up"]}
# 누운 모습: 장마다 그림에서 땅에 닿는 한가운데. cloth 는 코에 덮는 담요이고 lie 와 side 위에 그대로 겹칩니다
HILL, LIE, SIDE = (150, 184), (150, 174), (150, 160)
LAID = {
    "hill": {"hill_0": HILL, "hill_1": HILL, "hill_2": HILL}, "lie": {"lie_0": LIE, "lie_1": LIE, "lie_2": LIE, "lie_lick": LIE, "lie_3": LIE},
    "side": {"side_0": SIDE, "side_1": SIDE}, "cloth": {"lie_cloth": LIE, "side_cloth": SIDE}, "drape_low": {"drape_hill": HILL, "drape_lie": LIE},
}

# 땅에 깔리는 것: 열두 해를 엎드려 있던 자리의 새싹과, 일어서며 쏟은 눈. 게임의 크기 그대로입니다
FLOORS = {"bear_print": "print", "bear_bed": "bed_snow"}

ROWS = ["s", "se", "e", "ne", "n"]                          # 오른쪽을 보는 줄. 그 아래 셋(NW, W, SW)은 ne, e, se 를 뒤집습니다
NEAR = {"s": ["s"], "se": ["se", "e", "s"], "e": ["e", "se", "s"], "ne": ["ne", "e", "n", "s"], "n": ["n", "ne", "e", "s"]}


def read(name: str) -> np.ndarray | None:
    path = ART / f"{name}.png"
    if not path.is_file():
        return None
    a = np.array(Image.open(path).convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[a[..., 3] > 0, 3] = 255
    return a


def place(a: np.ndarray, size: int, by: tuple[int, int]) -> np.ndarray:
    """그림의 (0, 0) 이 칸의 by 에 오게 놓습니다."""
    out = np.zeros((size, size, 4), np.uint8)
    h, w = a.shape[:2]
    x, y = by
    l, u, r, b = max(x, 0), max(y, 0), min(x + w, size), min(y + h, size)
    out[u:b, l:r] = a[u - y:b - y, l - x:r - x]
    lost = int((a[..., 3] > 0).sum() - (out[..., 3] > 0).sum())
    if lost:
        print(f"  칸 밖으로 잘린 점 {lost}")
    return out


def rows_of(frames: list[str], turned: bool) -> list[list[np.ndarray]] | None:
    """여덟 줄. 한 장도 없으면 None."""
    right = []
    for way in ROWS:
        row = []
        for frame in frames:
            art = next((a for a in (read(f"{frame}_{near}") for near in NEAR[way]) if a is not None), None) if turned else read(frame)
            if art is None:
                return None
            row.append(place(art, CELL, ((CELL - art.shape[1]) // 2, CELL - art.shape[0])))
        right.append(row)
    mirror = [[np.roll(a[:, ::-1], 2 * FOOT[0] - CELL + 0, 1) for a in right[ROWS.index(way)]] for way in ("ne", "e", "se")]
    return right + mirror


# 줄마다 담요가 걸리는 점이 몸의 가운데에서 비켜난 만큼(절반 크기의 px). 앞모습에서는 머리가 등을 가리므로 어깨에 걸치고, 비스듬한 앞모습에서는 머리의 반대쪽입니다
ASIDE = {0: 66, 1: -36, 7: 36}
# 팔을 치켜들거나 머리를 감싸 쥐어 가장 높은 데가 등이 아닌 자세는 손으로 적습니다: 동작 → (줄, 장) → 점. 왼쪽을 보는 줄은 뒤집어 씁니다
HAND = {
    "slam": {(0, 0): (176, 88), (1, 0): (87, 78), (2, 0): (118, 66), (3, 0): (141, 88)},
    "daze": {(1, 0): (88, 90), (2, 0): (121, 78), (3, 0): (145, 104)},
}


def back(a: np.ndarray, rear: bool, aside: int = 0) -> list[int]:
    """담요가 걸리는 등의 점."""
    ys, xs = np.nonzero(a[..., 3])
    mid = int(round(xs.mean())) + aside
    near = np.abs(xs - mid) <= (8 if aside else 36)
    top = int(ys[near].min())
    x = int(round(xs[near][ys[near] <= top + 3].mean()))
    return [x, top + (34 if rear else 6)]


def save(motion: str, rows: list[list[np.ndarray]]) -> np.ndarray:
    sheet = np.concatenate([np.concatenate(row, 1) for row in rows], 0)
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(OUT / f"{motion}.png", optimize=True)
    print(f"bear/{motion} {sheet.shape[1]}x{sheet.shape[0]}")
    return sheet


def main() -> None:
    look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
    given = [a for a in sys.argv[1:] if not a.startswith("--") and a != look]
    made, missing = [], []
    note = OUT / "back.json"
    backs = json.loads(note.read_text()) if note.is_file() else {}
    for motion, frames in {**ACTS, **ROUND, **SCENES, **{k: list(v) for k, v in LAID.items()}}.items():
        if given and motion not in given:
            continue
        if motion in LAID:
            mid = tuple(v + (WIDE - CELL) // 2 for v in FOOT)
            arts = [read(frame) for frame in frames]
            rows = None if any(a is None for a in arts) else [[place(a, WIDE, (mid[0] - LAID[motion][f][0], mid[1] - LAID[motion][f][1])) for a, f in zip(arts, frames)]]
        elif motion in SCENES:
            arts = [read(frame) for frame in frames]
            rows = None if any(a is None for a in arts) else [[place(a, CELL, (0, 0)) for a in arts]]
        else:
            rows = rows_of(frames, motion in ACTS)
        if rows is None:
            missing.append(motion)
            continue
        made.append(save(motion, rows))
        if motion not in ("cloth", "drape", "drape_low"):
            backs[motion] = [[back(a, len(rows) == 8 and way in (3, 4, 5), 0 if motion in LAID else ASIDE.get(way, 0)) for a in row] for way, row in enumerate(rows)]
            for (way, k), (x, y) in HAND.get(motion, {}).items():
                backs[motion][way][k] = [x, y]
                if way:
                    backs[motion][8 - way][k] = [CELL - 1 - x, y]
    note.write_text(json.dumps(backs))
    props = OUT.parents[1] / "props"
    table = json.loads((props / "props.json").read_text())
    for name, art in {} if given else FLOORS.items():
        a = read(art)
        if a is None:
            missing.append(name)
            continue
        Image.fromarray(a).save(props / f"{name}.png", optimize=True)
        table[name] = {"foot": [a.shape[1] // 2, a.shape[0] // 2], "radius": 0, "see": True, "flat": True}
        print(f"props/{name} {a.shape[1]}x{a.shape[0]}")
    (props / "props.json").write_text(json.dumps(table))
    if missing:
        print("아직 그림이 없는 것:", " ".join(missing))
    if look and made:
        page = Image.new("RGB", (max(s.shape[1] for s in made), sum(s.shape[0] for s in made)), (186, 194, 226))
        y = 0
        for sheet in made:
            art = Image.fromarray(sheet)
            page.paste(art, (0, y), art)
            y += sheet.shape[0]
        page.save(look)


if __name__ == "__main__":
    main()
