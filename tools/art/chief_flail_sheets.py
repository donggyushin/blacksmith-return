"""철퇴를 들고 돌아온 우두머리의 그림을 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/chief_flail_sheets.py [확인용 그림.png]

몸은 PixelLab 의 우두머리("chief test half size")에서 대검을 치우고 짧은 손잡이를 쥐게 한 상태들입니다(그림 폴더의
round-2026-12-26-chief-flail/pixellab/pull.sh 가 raw/ 에 내려받음). 대검을 든 시트(chief_sheets.py)처럼 절반 크기라 게임이 두 배로 키웁니다:
칸 256, 발 (128, 194), 줄은 S SE E NE N NW W SW.
- idle, raise(팔을 머리 위로), cast(팔을 앞으로 뻗음), coil(웅크려 뒤로 당김): 방향마다 한 장. 공격 동작을 뽑기 전까지의 임시 자세입니다.
- walk: 방향마다 한 바퀴(STEPS). 장 수가 방향마다 다릅니다.
쇠공과 사슬은 codex 가 조각으로 그린 것(codex3/)이고 게임이 이어 붙여 그립니다(scripts/actors/flail.gd): ball, ball_sunk, links.
grip.json 은 그림마다 손잡이 끝의 고리가 놓인 칸 안의 자리입니다. 사슬이 거기서 시작합니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROUND = Path.home() / "Documents/blacksmith-return-art/round-2026-12-26-chief-flail"
RAW = ROUND / "pixellab/raw"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/chief_flail"
DIRS = "south south-east east north-east north north-west west south-west".split()
CELL = 256
POSES = {"idle": "Flail_A", "raise": "Flail_raise", "cast": "Flail_cast", "coil": "Flail_coil"}
# 손잡이 끝의 고리. 눈으로 보고 적은 자리이고, 줄은 DIRS 의 차례입니다. 북쪽 둘의 idle 은 몸에 가려 보이지 않는 자리입니다
GRIP = {
    "idle": [(125, 178), (146, 174), (161, 176), (176, 163), (128, 158), (128, 140), (87, 160), (81, 167)],
    "raise": [(102, 68), (116, 71), (139, 71), (156, 65), (154, 64), (139, 63), (106, 64), (98, 64)],
    "cast": [(109, 155), (185, 150), (208, 129), (201, 95), (146, 74), (69, 96), (51, 125), (58, 145)],
    "coil": [(100, 162), (114, 162), (122, 165), (179, 160), (191, 135), (180, 128), (171, 126), (69, 148)],
}
# 걷는 한 바퀴: [뽑은 묶음, 처음 장, 장 수]. 뒤에서 본 둘은 따로 뽑았습니다(처음 것은 손에 없는 쇠공을 그려 넣음)
STEPS = [("stride", 6, 8), ("stride", 7, 9), ("stride", 1, 11), ("stride", 1, 9), ("stride_back", 2, 10), ("stride_back", 3, 13), ("stride", 3, 10), ("stride", 2, 11)]
HIDDEN = {4, 5}      # 걷는 그림에서 손잡이가 몸에 가린 줄
# 다리와 겹쳐 따라가지 못하는 앞쪽 세 방향은 눈으로 보고 적었습니다. 나머지는 track 이 찾습니다
WALK_GRIP = {
    0: [(123, 172), (120, 172), (119, 173), (123, 173), (130, 174), (132, 172), (131, 174), (127, 176)],
    1: [(129, 179), (133, 179), (142, 176), (153, 172), (159, 167), (162, 166), (154, 172), (141, 176), (133, 176)],
    2: [(174, 172), (182, 168), (185, 163), (179, 164), (168, 167), (159, 173), (149, 177), (144, 180), (147, 181), (155, 180), (163, 176)],
}


def clean(path, tip):
    """몸에서 떨어진 부스러기를 지우고, 고리에 섞인 흰 점을 쇳빛으로 바꿉니다."""
    a = np.asarray(Image.open(path).convert("RGBA")).copy()
    solid = a[..., 3] > 127
    a[~solid] = 0
    a[solid, 3] = 255
    parts, n = ndimage.label(solid, np.ones((3, 3)))
    sizes = ndimage.sum(solid, parts, range(1, n + 1))
    for i, size in enumerate(sizes):
        if size < 12:
            a[parts == i + 1] = 0
    y, x = np.mgrid[:CELL, :CELL]
    white = (np.hypot(x - tip[0], y - tip[1]) < 10) & (a[..., :3].min(2) > 200) & (a[..., 3] > 0)
    a[white, :3] = (150, 138, 136)
    return a


def track(frames, tip):
    """첫 장의 고리 둘레를 다음 장에서 찾아 따라갑니다."""
    size, out = 6, [tip]
    for before, after in zip(frames, frames[1:]):
        x, y = out[-1]
        patch = before[y - size:y + size + 1, x - size:x + size + 1].astype(np.float32)
        best = None
        for dy in range(-9, 10):
            for dx in range(-9, 10):
                there = after[y + dy - size:y + dy + size + 1, x + dx - size:x + dx + size + 1].astype(np.float32)
                cost = float(np.abs(there - patch).mean()) + 0.12 * np.hypot(dx, dy)
                if best is None or cost < best[0]:
                    best = (cost, x + dx, y + dy)
        out.append(best[1:])
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    grip, rows = {}, {}
    for pose, state in POSES.items():
        rows[pose] = [[clean(RAW / state / "rotations" / f"{d}.png", GRIP[pose][i])] for i, d in enumerate(DIRS)]
        grip[pose] = [[list(tip)] for tip in GRIP[pose]]
    rows["walk"], grip["walk"] = [], []
    for i, (d, (group, first, count)) in enumerate(zip(DIRS, STEPS)):
        files = sorted((RAW / "Flail_A/animations" / group / d).glob("*.png"))
        frames = [clean(f, GRIP["idle"][i]) for f in files[:first + count]]
        tips = [GRIP["idle"][i]] * count if i in HIDDEN else WALK_GRIP.get(i) or track(frames, GRIP["idle"][i])[first:]
        rows["walk"].append(frames[first:])
        grip["walk"].append([[int(x), int(y)] for x, y in tips])
    for name, lines in rows.items():
        wide = max(len(line) for line in lines)
        sheet = Image.new("RGBA", (wide * CELL, len(DIRS) * CELL))
        for r, line in enumerate(lines):
            for c, a in enumerate(line):
                sheet.paste(Image.fromarray(a), (c * CELL, r * CELL))
        sheet.save(OUT / f"{name}.png", optimize=True)
        print(name, [len(line) for line in lines])
    for part in ("ball", "ball_sunk", "links"):
        Image.open(ROUND / "codex3" / f"{part}.png").convert("RGBA").save(OUT / f"{part}.png", optimize=True)
    json.dump(grip, open(OUT / "grip.json", "w"), separators=(",", ":"))
    if len(sys.argv) > 1:      # 고리의 자리를 눈으로 확인하는 그림
        box = (40, 50, 216, 214)
        wide = max(4, *(len(line) for line in rows["walk"]))
        look = Image.new("RGB", (wide * (box[2] - box[0]), 16 * (box[3] - box[1])), (110, 106, 100))
        draw = ImageDraw.Draw(look)
        for r in range(8):
            for c, name in enumerate(POSES):
                _spot(look, draw, rows[name][r][0], grip[name][r][0], c, r, box)
            for f in range(len(rows["walk"][r])):
                _spot(look, draw, rows["walk"][r][f], grip["walk"][r][f], f, 8 + r, box)
        look.save(sys.argv[1])


def _spot(look, draw, a, tip, c, r, box):
    im = Image.fromarray(a).crop(box)
    x, y = c * (box[2] - box[0]), r * (box[3] - box[1])
    look.paste(im, (x, y), im)
    px, py = x + tip[0] - box[0], y + tip[1] - box[1]
    draw.line((px - 5, py, px + 5, py), fill=(0, 255, 255))
    draw.line((px, py - 5, px, py + 5), fill=(0, 255, 255))


main()
