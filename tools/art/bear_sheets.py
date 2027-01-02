"""다섯째 날의 곰(북쪽 길)의 자세 그림을 게임 시트로 묶습니다.
  uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/bear_sheets.py [동작 ...] [--look <그림.png>]
  동작을 적지 않으면 나와 있는 것을 모두 묶습니다. 아직 그려지지 않은 자세는 건너뜁니다.

자세의 원본은 그림 폴더의 round-2026-12-29-north/bear/pose/ 에 있고(주문서는 그 위의 BRIEF_BEAR3.md), 절반 크기라 게임이 두 배로 키웁니다.
- 움직이는 동작(MOVES)은 그 자세를 첫 그림과 끝 그림으로 주고 PixelLab 에서 뽑은 장입니다: round-2026-12-29-north/pixellab/raw/bear/<이름>_<방향>/<장>.png(발바닥의 빛깔을 고친 장은 raw/bear_fixed 의 것을 먼저 씀). 뽑은 방법과 도구는 그 곁의 src10/ 과 NOTES.md 에 있습니다.
- 숨쉬기(stand)와 엉덩이 씰룩(crouch)은 뽑지 않고, 자세 그림의 점을 한두 점씩 옮겨 만듭니다(breathe, wiggle).
- 어느 때에 어느 장을 보이는지는 BEATS 에 적고 beats.json 으로 내보냅니다(bear.gd 가 읽음). 목록이 하나면 한 칸에 0.1초로 되풀이하고, 셋이면 벼르기, 치기, 쉬기를 그 단계의 길이에 맞춰 나눕니다. nod 의 둘째 목록은 잠든 뒤의 모습입니다.
- 싸우는 동작은 칸이 256 이고 네 발이 딛은 네모의 한가운데가 (128, 214) 입니다(bear.gd 의 FOOT). 여덟 줄이고, 왼쪽을 보는 줄은 오른쪽을 뒤집은 것입니다. 그리지 않은 방향은 가까운 방향으로 채웁니다(NEAR).
- 누운 모습(LAID)은 그림이 커서 칸이 320 이고(figure.gd 의 CELLS) 앞모습 한 줄뿐입니다. 이야기의 장면(bear_scene.gd)만 씁니다.
- 등에 걸린 빨간 담요는 그림에 없고 게임이 얹습니다(actors/bear_drape.gd). 담요만의 그림은 drape(선 곰의 여덟 방향)와 drape_low(언덕, 엎드린 곰)이고, 얹을 자리를 back.json 에 적습니다: {동작: [줄마다 [장마다 [x, y]]]}(칸 안의 점). 등의 한가운데에서 가장 높은 털이고, 뒷모습에서는 어깨 밑, 얼굴이 보이는 쪽에서는 어깨입니다(ASIDE).
"""
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/bear/pose"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/bear"
CELL, FOOT = 256, (128, 214)
WIDE = 320      # 누운 모습의 칸. 발의 자리는 사방으로 똑같이 넓힌 만큼 옮겨집니다

CLIPS = ART.parents[1] / "pixellab"      # 뽑은 장

# 자세 한 장으로 된 동작. 장의 이름 뒤에 방향이 붙습니다
ACTS = {
    "skid": ["skid"],
    "drape": ["drape", "drape_run"],      # 담요만의 그림. 선 곰 위에 그대로 겹치고, 둘째 장은 자락이 펄럭입니다
}


def shots(name: str, *numbers: int) -> list[str]:
    return [f"{name}:{k}" for k in numbers]


# 뽑은 장으로 된 동작: 장의 차례 "이름:장"(쌍점이 없으면 자세 그림). 달리기의 첫 장은 앞발이 땅에 닿는 장입니다(발소리). 방향마다 다르면 {방향: 차례} 로 적습니다
GALLOP = shots("run", 5, 6, 7, 0, 1, 2, 3, 4)
BREATHE_OUT = {"n": shots("yawn_in", 1, 2, 3, 4, 3, 2) + ["yawn_b", "yawn_b"]}      # 뒷모습은 숨을 내쉬는 장을 뽑지 않아, 들이쉬던 장을 거꾸로 씁니다
MOVES = {
    "run": {"": shots("run_ba", 1, 2, 3) + shots("run_ab", 0, 1, 2, 3, 4), "s": GALLOP, "n": GALLOP},
    "walk": {"": shots("walk", *range(8))}, "daze": {"": shots("daze", *range(8))}, "nod": {"": shots("nod", *range(8))}, "warm": {"": shots("warm", *range(8))},
    "slam": {"": shots("slam_up", *range(5))},                                          # 내리치기는 이것을 거꾸로 봅니다
    "swipe": {"": shots("swipe_up", 1, 2, 3) + shots("swipe", 0, 1, 2, 3)},
    "yawn": {"": shots("yawn_in", 1, 2, 3, 4) + shots("yawn_out", 1, 2, 3, 4), **BREATHE_OUT},
}
# 방향이 없는 동작. 왼쪽을 보는 줄만 뒤집습니다
ROUND = {"roll": ["roll_a", "roll_b", "roll_c", "roll_d"], "flail": shots("flail_ab", *range(5))}
# 자세 한 장에서 만드는 동작
WARPED = {"stand": 3, "crouch": 4}

# 어느 때에 어느 장을 보이는지(beats.json)
BEATS = {
    "stand": [[0] * 8 + [1] * 3 + [2] * 9 + [1] * 3],
    "crouch": [[0, 1, 2, 3]],
    "daze": [[k // 2 for k in range(16)]],
    "warm": [[k // 2 for k in range(16)]],
    "nod": [[0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 6, 6, 7, 7], [3]],
    "flail": [[0, 1, 2, 3, 4, 3, 2, 1]],
    "slam": [[0, 1, 2, 3, 4, 4, 4, 4], [2, 0], [0]],
    "swipe": [[0, 1, 2, 3, 3, 3, 3, 3], [4, 5, 6], [6]],
    "yawn": [[0, 1, 2] + [3] * 9, [4, 5, 6] + [7] * 11, []],
}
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


def shot(name: str, number: str) -> np.ndarray | None:
    """뽑은 장 하나를 256 칸에 놓은 것. 떨어져 나온 부스러기는 지웁니다."""
    path = next((p for p in (CLIPS / kind / name / f"{number}.png" for kind in ("raw/bear_fixed", "raw/bear")) if p.is_file()), None)
    if path is None:
        return None
    a = np.array(Image.open(path).convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[a[..., 3] > 0, 3] = 255
    lab, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if n > 1:
        size = np.bincount(lab.ravel())
        size[0] = 0
        loose = (lab > 0) & (size[lab] < 60)
        if loose.any():
            print(f"  {name} {number}: 떨어진 점 {int(loose.sum())} 지움")
            a[loose] = 0
    return place(a, CELL, tuple(json.loads((CLIPS / "src10/box.json").read_text())[name][:2]))


def art_of(frame: str, way: str) -> np.ndarray | None:
    """frame 은 자세의 이름이거나 "뽑은 이름:장". way 가 비면 방향이 없는 그림입니다."""
    name, _, number = frame.partition(":")
    name += f"_{way}" if way else ""
    return shot(name, number) if number else read(name)


def breathe(a: np.ndarray, rise: int) -> np.ndarray:
    """들이쉰 숨에 등이 rise 점 솟습니다. 발은 그대로입니다."""
    ys = np.arange(CELL)
    top, floor = np.nonzero(a[..., 3].any(1))[0][[0, -1]]
    high = np.clip((floor - 26 - ys) / (floor - 26 - top), 0, 1)
    return a[np.clip(ys + np.rint(rise * np.minimum(high * 1.35, 1)).astype(int), 0, CELL - 1)]


# 달려들기 앞에 치켜든 엉덩이의 한가운데와 반지름(칸 안의 점), 네 장마다 옮겨 가는 점 [옆, 위아래]
RUMP = {"s": ((128, 96), (110, 84)), "se": ((88, 104), (92, 84)), "e": ((70, 104), (90, 84)), "ne": ((74, 112), (92, 84)), "n": ((128, 140), (100, 84))}
SIDEWAYS, UPWARD = [(0, 0), (5, -1), (0, 0), (-5, -1)], [(0, 0), (-3, -4), (0, 0), (3, 1)]      # 앞뒤에서 본 것, 옆에서 본 것


def sway(way: str, k: int, floor: int) -> tuple[np.ndarray, np.ndarray]:
    """씰룩이는 k 째 장에서 점마다 옮겨 가는 [옆, 위아래]."""
    (cx, cy), (rx, ry) = RUMP[way]
    dx, dy = (SIDEWAYS if way in ("s", "n") else UPWARD)[k]
    ys, xs = np.mgrid[:CELL, :CELL]
    much = np.sqrt(np.clip(1 - ((xs - cx) / rx) ** 2 - ((ys - cy) / ry) ** 2, 0, 1)) * np.clip((floor - 20 - ys) / 50, 0, 1)
    return np.rint(dx * much).astype(int), np.rint(dy * much).astype(int)


def wiggle(a: np.ndarray, way: str, k: int) -> np.ndarray:
    dx, dy = sway(way, k, np.nonzero(a[..., 3].any(1))[0][-1])
    ys, xs = np.mgrid[:CELL, :CELL]
    return a[np.clip(ys - dy, 0, CELL - 1), np.clip(xs - dx, 0, CELL - 1)]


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


def rows_of(motion: str) -> list[list[np.ndarray]] | None:
    """여덟 줄. 한 장도 없으면 None."""
    right = []
    for way in ROWS:
        row = []
        for near in [""] if motion in ROUND else NEAR[way]:
            if motion in WARPED:
                art = read(f"{motion}_{near}")
                row = [] if art is None else [breathe(art, k) if motion == "stand" else wiggle(art, near, k) for k in range(WARPED[motion])]
            else:
                table = {"": ROUND.get(motion) or ACTS.get(motion)} if motion not in MOVES else MOVES[motion]
                row = [art_of(frame, near) for frame in table.get(near, table[""])]
            if row and all(a is not None for a in row):
                break
        if not row or any(a is None for a in row):
            return None
        right.append([place(a, CELL, ((CELL - a.shape[1]) // 2, CELL - a.shape[0])) for a in row])
    mirror = [[np.roll(a[:, ::-1], 2 * FOOT[0] - CELL + 0, 1) for a in right[ROWS.index(way)]] for way in ("ne", "e", "se")]
    return right + mirror


# 줄마다 담요가 걸리는 점이 몸의 가운데에서 비켜난 만큼(절반 크기의 px). 앞모습에서는 머리가 등을 가리므로 어깨에 걸치고, 비스듬한 앞모습에서는 머리의 반대쪽입니다
ASIDE = {0: 66, 1: -36, 7: 36}
# 뽑은 장의 점은 셈하지 않고 적어 둔 것을 씁니다(그림 폴더의 src10/track.py 가 털이 옮겨 간 만큼 따라간 것): {동작: {방향: [장마다 [x, y]]}}. 왼쪽을 보는 줄은 뒤집어 씁니다
TRACKED = json.loads((CLIPS / "src10/drape.json").read_text()) if (CLIPS / "src10/drape.json").is_file() else {}


def back(a: np.ndarray, rear: bool, aside: int = 0) -> list[int]:
    """담요가 걸리는 등의 점."""
    ys, xs = np.nonzero(a[..., 3])
    mid = int(round(xs.mean())) + aside
    near = np.abs(xs - mid) <= (8 if aside else 36)
    top = int(ys[near].min())
    x = int(round(xs[near][ys[near] <= top + 3].mean()))
    return [x, top + (34 if rear else 6)]


def save(motion: str, rows: list[list[np.ndarray]]) -> None:
    sheet = np.concatenate([np.concatenate(row, 1) for row in rows], 0)
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(OUT / f"{motion}.png", optimize=True)
    print(f"bear/{motion} {sheet.shape[1]}x{sheet.shape[0]}")


def hung(motion: str, rows: list[list[np.ndarray]]) -> list[list[list[int]]]:
    """줄마다, 장마다 담요가 걸리는 점."""
    spots = [[back(a, len(rows) == 8 and way in (3, 4, 5), 0 if motion in LAID else ASIDE.get(way, 0)) for a in row] for way, row in enumerate(rows)]
    for row, way in enumerate(ROWS) if motion in TRACKED or motion in WARPED else []:
        if motion in WARPED:      # 자세의 점이 그림과 함께 옮겨 갑니다
            x, y = TRACKED.get(motion, {}).get(way, spots[row])[0]
            points = []
            for k in range(WARPED[motion]):
                dx, dy = (0, -k) if motion == "stand" else (int(v[y, x]) for v in sway(way, k, FOOT[1] + 17))
                points.append([x + dx, y + dy])
        else:
            points = TRACKED[motion][way]
        spots[row] = points
        if row in (1, 2, 3):
            spots[8 - row] = [[CELL - 1 - x, y] for x, y in points]
    return spots


def build(motion: str) -> tuple[str, list[list[list[int]]] | None]:
    """한 동작을 묶어 저장하고 담요가 걸리는 점들을 돌려줍니다. 그림이 없으면 None."""
    if motion in LAID:
        mid = tuple(v + (WIDE - CELL) // 2 for v in FOOT)
        arts = [(read(frame), at) for frame, at in LAID[motion].items()]
        rows = None if any(a is None for a, _ in arts) else [[place(a, WIDE, (mid[0] - at[0], mid[1] - at[1])) for a, at in arts]]
    elif motion in SCENES:
        arts = [read(frame) for frame in SCENES[motion]]
        rows = None if any(a is None for a in arts) else [[place(a, CELL, (0, 0)) for a in arts]]
    else:
        rows = rows_of(motion)
    if rows is None:
        return motion, None
    save(motion, rows)
    return motion, [] if motion in ("cloth", "drape", "drape_low") else hung(motion, rows)      # 담요만의 그림에는 걸리는 점이 없습니다


def main() -> None:
    look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
    given = [a for a in sys.argv[1:] if not a.startswith("--") and a != look]
    made, missing = [], []
    note = OUT / "back.json"
    backs = json.loads(note.read_text()) if note.is_file() else {}
    with ProcessPoolExecutor(5) as pool:
        for motion, spots in pool.map(build, [m for m in [*WARPED, *MOVES, *ACTS, *ROUND, *SCENES, *LAID] if not given or m in given]):
            if spots is None:
                missing.append(motion)
                continue
            made.append(motion)
            if spots:
                backs[motion] = spots
    note.write_text(json.dumps(backs))
    (OUT / "beats.json").write_text(json.dumps(BEATS))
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
        sheets = [Image.open(OUT / f"{motion}.png").convert("RGBA") for motion in made]
        page = Image.new("RGB", (max(s.width for s in sheets), sum(s.height for s in sheets)), (186, 194, 226))
        y = 0
        for sheet in sheets:
            page.paste(sheet, (0, y), sheet)
            y += sheet.height
        page.save(look)


if __name__ == "__main__":
    main()
