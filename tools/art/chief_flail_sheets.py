"""철퇴를 들고 돌아온 우두머리의 그림을 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/chief_flail_sheets.py [확인용 그림을 넣을 폴더]

몸은 PixelLab 의 우두머리("chief test half size")에서 대검을 치우고 짧은 손잡이를 쥐게 한 자세들(그림 폴더의
round-2026-12-26-chief-flail/pixellab/raw)의 사이를 채워 뽑은 동작(clips/. fetch.py 가 내려받음)입니다. 자세의 손잡이 끝에 분홍 점을 찍어
(mark.py) 처음과 끝 그림으로 주었더니 사이의 장에도 점이 따라다닙니다. 여기서 그 점으로 사슬이 시작하는 자리를 읽고, 점은 쇠고리로 바꿉니다.
빠르게 휘두르는 장에서는 점이 길게 번지는데, 옅은 잔상으로 바꿉니다(점의 자리는 TIPS 에 눈으로 보고 적음).

대검을 든 시트(chief_sheets.py)처럼 절반 크기라 게임이 두 배로 키웁니다. 뽑은 칸은 256, 발 (128, 194) 이고, 시트의 칸은 사방을 잘라 192 입니다
(figure.gd 의 CELLS). 줄은 S SE E NE N NW W SW. 장 수는 줄마다 다를 수 있습니다. 무엇을 언제 쓰는지는 flail_chief.gd 의 _show 에 있습니다.

grip.json: spots 는 장마다 손잡이 끝의 자리 [x, y, 바닥에서 발보다 앞(화면 아래)으로 나간 거리(화면 px)], angles 는 도는 그림의 각도
(turn 과 spin 은 바닥의 각도, mill 은 화면에서 본 각도), orbits 는 손잡이 끝이 그리는 원의 [가운데 x, y, 반지름 x, y] 입니다. 쇠공과 사슬은 codex 가 그린 조각(codex3/)이고 게임이 이어 붙입니다(flail.gd).
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROUND = Path.home() / "Documents/blacksmith-return-art/round-2026-12-26-chief-flail"
RAW = ROUND / "pixellab/raw"
CLIPS = ROUND / "pixellab/clips"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/chief_flail"
DIRS = "south south-east east north-east north north-west west south-west".split()
SHORT = dict(zip("s se e ne n nw w sw".split(), DIRS))
WAY = [90, 45, 0, -45, -90, -135, 180, 135]      # 줄마다 보는 쪽(바닥의 각도, 화면 아래가 90)
SRC, CELL = 256, 192
EDGE = (SRC - CELL) // 2
FOOT = (128, 194)
SQUASH = 0.77                                    # rules.gd 의 SQUASH
SMEAR, HAZE = (230, 224, 240), 0.42              # 번진 자국의 빛깔과 짙기. flail.gd 가 그리는 쇠공의 자국과 같습니다

ALL = list(range(8))
# 동작마다, 줄마다 쓸 장. 숫자는 [묶음]의 장이고, "묶음:장" 은 다른 묶음에서 가져온 것입니다
PICK = {
    # 숨쉬기, 머리 위로 휘돌리기, 몸 곁에서 휘돌리기(북동은 다시 뽑은 것), 온몸을 돌리기(다음 방향까지 세 장)
    "idle": ("breathe", [ALL] * 8),
    "spin": ("spin", [ALL] * 8),
    "mill": ("mill", [ALL, ALL, ALL, [f"mill_b:{i}" for i in ALL], ALL, ALL, ALL, ALL]),
    "turn": ("turn", [[0, 1, 2]] * 8),
    # 내던지기: 뒤로 끌어당기기 → 휘둘러 뻗기. 뒤에서 본 둘은 몸이 돌아가지 않게 따로 뽑은 것(wind)과 lob 의 장을 씁니다
    "wind": ("throw", [[2, 3, 4, 5, 7, 9], [3, 4, 5, 6, 7, 9], [3, 4, 5, 6, 8, 10], [f"wind:{i}" for i in (1, 2, 3, 4, 5, 7)],
                       [f"wind:{i}" for i in (1, 2, 3, 4, 5, 7)], [6, 7, 8, 9, 10, 12], [4, 5, 6, 7, 9, 12], [5, 6, 7, 8, 9, 13]]),
    "hurl": ("throw", [[10, 11, 12, 16], [10, 11, 12, 16], [11, 12, 13, 16], ["lob:7", 13, 14, 16], ["lob:7", 13, 14, 16], [13, 14, 15, 16], [13, 14, 15, 16], [14, 15, 16, 16]]),
    # 되당기기: 처음 두 장은 버티며 팽팽해지는 것
    "yank": ("yank", [[1, 2, 3, 4, 5, 6, 8], [1, 2, 4, 4, 5, 6, 8], [0, 0, 1, 2, 3, 5, 8], [1, 1, 2, 6, 7, 8], [1, 2, 3, 4, 5, 6, 8], [1, 2, 3, 4, 5, 6, 8], [1, 1, 2, 3, 4, 5, 8], [1, 2, 3, 4, 5, 6, 8]]),
    "rest": ("recover", [[1, 2, 3, 4, 5, 6, 7, 8]] * 8),
    # 사슬 타고 날아들기: 던지기 → 뛰어오르기 → 내려앉기 → 일어서기
    "lob": ("lob", [[1, 2, 3, 4, 8], [3, 4, 5, 6, 8], [4, 5, 5, 6, 8], ["wind:4", 7, 8], ["wind:4", 7, 8], [5, 5, 7, 8], [5, 6, 7, 8], [5, 6, 7, 8]]),
    "leap": ("leap", [[5, 6, 8], [5, 6, 7, 8], [5, 6, 7, 8], [2, 3, 4, 8], [6, 7, 8], [5, 7, 8], [5, 6, 7, 8], [5, 6, 7, 8]]),
    "land": ("drop", [[1, 2, 3, 4], [2, 3, 4], [2, 3, 4], [2, 3, 4], [2, 3, 4], [1, 3, 4], [2, 3, 4], [1, 2, 3, 4]]),
    "rise": ("rise", [list(range(1, 13))] * 8),
    "hop": ("hop", [[1, 2, 3, 4, 5, 6, 7]] * 8),
    "kneel": ("kneel", [[1, 2, 3, 4, 5, 6, 7, 8]] * 8),
}
# 점이 번졌거나 가린 장의 손잡이 끝. 자리가 None 이면 몸에 가려 보이지 않는 것(앞뒤 장 사이로 잇거나 HIDDEN 의 자리)
TIPS = {
    "throw:s:10": (110, 158), "throw:se:10": (190, 154), "throw:e:11": (134, 61), "throw:nw:7": (187, 95), "throw:nw:8": (203, 136),
    "throw:nw:13": (206, 131), "throw:nw:14": (69, 92), "throw:w:13": (170, 89), "throw:w:14": (52, 121), "throw:sw:14": (155, 82), "throw:sw:15": (58, 143),
    "lob:s:3": (113, 162), "lob:se:6": (189, 154), "lob:ne:7": (196, 88), "lob:n:7": (187, 116), "lob:nw:7": (70, 94),
    "yank:e:1": (149, 131), "yank:e:2": (82, 143), "yank:n:3": (195, 150), "yank:nw:3": (192, 126), "yank:nw:4": (179, 130), "yank:w:2": (86, 129), "yank:w:3": (204, 121),
    "wind:n:3": (191, 135), "drop:n:3": (164, 162), "drop:nw:3": (88, 180), "mill:w:7": (146, 169), "recover:n:6": (151, 153), "rise:n:9": (168, 159), "rise:n:10": (166, 153), "kneel:n:4": (166, 151),
}
HIDDEN = {"north": (128, 158), "north-west": (128, 140)}      # 뒤에서 본 서 있는 자세. 손잡이가 몸 앞에 있어 보이지 않습니다
LANDED = {"north-west": (92, 178)}                            # 내려앉은 자세에서 가린 것
# 번진 자국을 검게 그린 장: 이 꺾은선(y, x)보다 오른쪽은 모두 자국입니다
BLACK = {"yank:n:3": [(60, 136), (68, 138), (82, 149), (100, 159), (115, 170), (128, 180), (146, 191)]}
# 손잡이 끝이 보는 쪽으로 나간 거리(바닥 px): 동작의 처음과 끝. 사슬이 몸의 앞인지 뒤인지를 정합니다. ground 는 땅에 닿아 있는 것입니다
REACH = {"idle": (26, 26), "walk": (26, 26), "wind": (6, -50), "hurl": (20, 74), "yank": (74, -22), "rest": (-22, 26), "lob": (-22, 74), "leap": (74, 100),
         "land": (100, "ground"), "rise": ("ground", 26), "hop": (26, 26), "kneel": (26, "ground")}
TURN_REACH, TURN_UP = 128.0, 122.0      # 온몸을 돌릴 때 손잡이 끝이 나간 거리와 높이(화면 px)
MILL_FAR = [24, 14, 20, 14, -10, -14, -20, -14]      # 몸 곁에서 돌릴 때 손잡이 끝이 발보다 화면 아래로 나간 거리(화면 px). 오른손이 몸의 앞인지 뒤인지

# 걷는 한 바퀴: [뽑은 묶음, 처음 장, 장 수]. 뒤에서 본 둘은 따로 뽑았습니다(처음 것은 손에 없는 쇠공을 그려 넣음). 점을 찍기 전에 뽑은 것입니다
STEPS = [("stride", 6, 8), ("stride", 7, 9), ("stride", 1, 11), ("stride", 1, 9), ("stride_back", 2, 10), ("stride_back", 3, 13), ("stride", 3, 10), ("stride", 2, 11)]
STAND = [(125, 178), (146, 174), (161, 176), (176, 163), (128, 158), (128, 140), (87, 160), (81, 167)]
# 다리와 겹쳐 따라가지 못하는 앞쪽 세 방향은 눈으로 보고 적었습니다. 나머지는 track 이 찾습니다(뒤에서 본 둘은 가려서 늘 같은 자리)
WALK_GRIP = {
    0: [(123, 172), (120, 172), (119, 173), (123, 173), (130, 174), (132, 172), (131, 174), (127, 176)],
    1: [(129, 179), (133, 179), (142, 176), (153, 172), (159, 167), (162, 166), (154, 172), (141, 176), (133, 176)],
    2: [(174, 172), (182, 168), (185, 163), (179, 164), (168, 167), (159, 173), (149, 177), (144, 180), (147, 181), (155, 180), (163, 176)],
}


def load(path):
    return np.asarray(Image.open(path).convert("RGBA")).copy()


def pink(a):
    r, g, b = (a[..., i].astype(int) for i in range(3))
    return (a[..., 3] > 0) & (r - g > 60) & (b - g > 60)


def solid(a, tip):
    """반투명한 점과 몸에서 떨어진 부스러기를 지웁니다. 손잡이 끝 가까이의 것은 남깁니다."""
    a = a.copy()
    hard = a[..., 3] > 127
    a[~hard] = 0
    a[hard, 3] = 255
    parts, n = ndimage.label(hard, np.ones((3, 3)))
    if n > 1:
        sizes = ndimage.sum(hard, parts, range(1, n + 1))
        body = 1 + int(np.argmax(sizes))
        for i in range(1, n + 1):
            if i == body:
                continue
            ys, xs = np.where(parts == i)
            near = tip is not None and np.hypot(xs - tip[0], ys - tip[1]).min() < 7
            if not near:
                a[parts == i] = 0
    return a


def ring(a, tip):
    """손잡이 끝에 쇠고리를 그립니다."""
    y, x = np.mgrid[:SRC, :SRC]
    d = np.hypot(x - tip[0], y - tip[1])
    a[d < 3.7] = (50, 40, 44, 255)
    a[d < 2.9] = (140, 130, 130, 255)
    a[(d < 2.9) & (x + y < tip[0] + tip[1] - 1)] = (188, 180, 176, 255)
    a[d < 1.3] = (44, 34, 38, 255)


def frame(clip, d, i):
    """(그림, 손잡이 끝이나 None)."""
    name = f"{clip}:{[k for k, v in SHORT.items() if v == d][0]}:{i}"
    a = load(CLIPS / clip / d / f"{i:02d}.png")
    mark = pink(a)
    parts, n = ndimage.label(mark, np.ones((3, 3)))
    sizes = ndimage.sum(mark, parts, range(1, n + 1)) if n else []
    dots = [k + 1 for k in range(n) if 14 <= sizes[k] <= 62]
    tip = TIPS.get(name)
    smear = np.zeros_like(mark)
    if tip is None and dots:
        tip = tuple(reversed(ndimage.center_of_mass(mark, parts, dots[0])))
    y, x = np.mgrid[:SRC, :SRC]
    away = np.hypot(x - tip[0], y - tip[1]) if tip is not None else np.full(mark.shape, 999.0)
    if name in TIPS:      # 번진 자국: 분홍과 그 안의 흰 줄, 또는 검게 그린 것
        smear = mark.copy()
        white = (a[..., :3].min(2) > 225) & (a[..., 3] > 0)
        smear |= white & ndimage.binary_dilation(mark, np.ones((3, 3)), 4)
        if name in BLACK:
            ys, xs = zip(*BLACK[name])
            smear |= (a[..., 3] > 0) & (y >= ys[0]) & (y < ys[-1]) & (x >= np.interp(y, ys, xs))
        parts, n = ndimage.label(smear, np.ones((3, 3)))
        for k in range(1, n + 1):      # 따로 떨어진 자잘한 자국은 지웁니다
            if (parts == k).sum() < 45:
                a[parts == k] = 0
                smear[parts == k] = False
    r, g, b = (a[..., k].astype(int) for k in range(3))
    odd = (a[..., 3] > 0) & ((g - r > 50) & (g - b > 50))      # 엉뚱한 초록 자국
    a[odd] = 0
    if smear.any():
        a[smear] = 0
        after = CLIPS / clip / d / f"{i + 1:02d}.png"
        if after.exists():      # 자국에 가린 몸은 다음 장에서 빌려 채웁니다
            c = load(after)
            fill = smear & (c[..., 3] > 127) & ~pink(c) & ndimage.binary_dilation(a[..., 3] > 127, np.ones((3, 3)), 9)
            a[fill] = c[fill]
    else:
        a[mark] = 0
    a = solid(a, tip)
    if tip is not None:
        light = (away < 6) & (a[..., :3].min(2) > 170) & (a[..., 3] > 0)      # 고리에 섞인 흰 점
        a[light, :3] = (150, 138, 136)
        ring(a, tip)
    if smear.any():
        on = smear & (away >= 3.7)
        body = on & (a[..., 3] > 0)
        a[body, :3] = (a[body, :3] * (1 - HAZE) + np.array(SMEAR) * HAZE).astype(np.uint8)
        clear = on & (a[..., 3] == 0)
        a[clear] = (*SMEAR, round(255 * HAZE))
    return a, tip


def settle(a, tip, floor):
    """뛰어오른 장을 발이 바닥에 닿게 내립니다. 뜨는 높이는 게임이 더합니다."""
    down = floor - int(np.where((a[..., 3] > 127).any(1))[0].max())
    out = np.zeros_like(a)
    if down >= 0:
        out[down:] = a[:SRC - down]
    else:
        out[:down] = a[-down:]
    return out, None if tip is None else (tip[0], tip[1] + down)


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


def walk(row):
    group, first, count = STEPS[row]
    files = sorted((RAW / "Flail_A/animations" / group / DIRS[row]).glob("*.png"))[:first + count]
    frames = []
    for f in files:
        a = solid(load(f), STAND[row])
        y, x = np.mgrid[:SRC, :SRC]
        light = (np.hypot(x - STAND[row][0], y - STAND[row][1]) < 10) & (a[..., :3].min(2) > 200) & (a[..., 3] > 0)
        a[light, :3] = (150, 138, 136)
        frames.append(a)
    tips = [STAND[row]] * count if row in (4, 5) else WALK_GRIP.get(row) or track(frames, STAND[row])[first:]
    return frames[first:], tips


def bridge(tips, rest):
    """가려서 모르는 자리를 앞뒤 장 사이로 잇습니다. 끝까지 가려 있으면 rest 로 갑니다."""
    known = [i for i, t in enumerate(tips) if t is not None]
    if not known:
        return [rest] * len(tips)
    if tips[-1] is None:
        tips = tips[:-1] + [rest]
        known.append(len(tips) - 1)
    if tips[0] is None:
        tips = [rest] + tips[1:]
        known.insert(0, 0)
    out = list(tips)
    for i, t in enumerate(tips):
        if t is None:
            a, b = max(k for k in known if k < i), min(k for k in known if k > i)
            out[i] = tuple(tips[a][k] + (tips[b][k] - tips[a][k]) * (i - a) / (b - a) for k in (0, 1))
    return out


def ahead(motion, row, i, n, tip):
    """손잡이 끝이 발보다 화면 아래로 나간 거리(화면 px)."""
    def at(reach):
        return 2.0 * (tip[1] - FOOT[1]) + 6.0 if reach == "ground" else math.sin(math.radians(WAY[row])) * reach * SQUASH
    first, last = REACH[motion]
    x = i / max(1, n - 1)
    return at(first) * (1 - x) + at(last) * x


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    rows, spots, angles, orbits = {}, {}, {}, {}
    for motion, (clip, picks) in PICK.items():
        rows[motion], spots[motion] = [], []
        for row, d in enumerate(DIRS):
            line = []
            for p in picks[row]:
                name, i = p.split(":") if isinstance(p, str) else (clip, p)
                line.append(frame(name, d, int(i)))
            if motion == "hop":
                stand, _ = frame("hop", d, 0)
                floor = int(np.where((stand[..., 3] > 127).any(1))[0].max())
                line = [settle(a, tip, floor) for a, tip in line]
            hidden = LANDED.get(d) if motion in ("land", "rise") and d in LANDED else HIDDEN.get(d, (128, 160))
            tips = bridge([tip for _, tip in line], hidden)
            if motion == "rise" and d in LANDED:      # 내려앉은 자리에서 서 있는 자리로 천천히
                tips = [tuple(LANDED[d][k] + (HIDDEN[d][k] - LANDED[d][k]) * max(0.0, (i - 6) / 5) for k in (0, 1)) for i in range(len(line))]
            rows[motion].append([a for a, _ in line])
            spots[motion].append([list(t) for t in tips])
    rows["walk"], spots["walk"] = map(list, zip(*(walk(r) for r in range(8))))
    spots["walk"] = [[list(t) for t in line] for line in spots["walk"]]

    # 도는 그림의 각도
    for motion in ("spin", "mill", "turn"):
        angles[motion], orbits[motion] = [], []
        for row, line in enumerate(spots[motion]):
            xs, ys = [t[0] for t in line], [t[1] for t in line]
            cx, cy, a, b = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2
            if motion == "spin":
                turn = [math.atan2((y - cy) / b, (x - cx) / a) for x, y in zip(xs, ys)]
                far = [math.sin(t) * a * 2 * SQUASH for t in turn]
            elif motion == "mill":
                turn = [math.atan2(cy - y, x - cx) for x, y in zip(xs, ys)]
                far = [MILL_FAR[row]] * len(line)
            else:
                turn = [math.atan2((2 * (y - FOOT[1]) + TURN_UP) / SQUASH, 2 * (x - FOOT[0])) for x, y in zip(xs, ys)]
                far = [math.sin(t) * TURN_REACH * SQUASH for t in turn]
            angles[motion].append([round(t, 3) for t in turn])
            orbits[motion].append([round(v, 1) for v in (cx, cy, a, b)])
            for t, f in zip(line, far):
                t.append(f)
    for motion in REACH:
        for row, line in enumerate(spots[motion]):
            for i, t in enumerate(line):
                t.append(ahead(motion, row, i, len(line), t))

    over = 0
    for name, lines in rows.items():
        wide = max(len(line) for line in lines)
        sheet = Image.new("RGBA", (wide * CELL, len(DIRS) * CELL))
        for r, line in enumerate(lines):
            for c, a in enumerate(line):
                cut = a[EDGE:SRC - EDGE, EDGE:SRC - EDGE]
                lost = int((a[..., 3] > 127).sum() - (cut[..., 3] > 127).sum())
                if lost:
                    over += lost
                    print("칸을 벗어남", name, DIRS[r], c, lost)
                sheet.paste(Image.fromarray(cut), (c * CELL, r * CELL))
        sheet.save(OUT / f"{name}.png", optimize=True)
        print(name, [len(line) for line in lines], f"{(OUT / f'{name}.png').stat().st_size // 1024}KB")
    for old in ("raise", "cast", "coil"):      # 자세마다 한 장이던 임시 그림
        for tail in (".png", ".png.import"):
            (OUT / f"{old}{tail}").unlink(missing_ok=True)
    for part in ("ball", "ball_sunk", "links"):
        Image.open(ROUND / "codex3" / f"{part}.png").convert("RGBA").save(OUT / f"{part}.png", optimize=True)
    spots = {m: [[[round(v, 1) for v in t] for t in line] for line in lines] for m, lines in spots.items()}
    json.dump({"spots": spots, "angles": angles, "orbits": orbits}, open(OUT / "grip.json", "w"), separators=(",", ":"))
    if len(sys.argv) > 1:
        look(rows, spots, Path(sys.argv[1]))


def look(rows, spots, folder):
    """고리의 자리를 눈으로 확인하는 그림. 동작마다 한 장입니다."""
    folder.mkdir(parents=True, exist_ok=True)
    side = CELL
    for name, lines in rows.items():
        wide = max(len(line) for line in lines)
        im = Image.new("RGB", (wide * side, 8 * side), (110, 106, 100))
        pen = ImageDraw.Draw(im)
        for r, line in enumerate(lines):
            for c, a in enumerate(line):
                part = Image.fromarray(a[EDGE:SRC - EDGE, EDGE:SRC - EDGE])
                im.paste(part, (c * side, r * side), part)
                px, py = c * side + spots[name][r][c][0] - EDGE, r * side + spots[name][r][c][1] - EDGE
                pen.line((px - 7, py, px - 4, py), fill=(0, 255, 255))
                pen.line((px + 4, py, px + 7, py), fill=(0, 255, 255))
        im.save(folder / f"{name}.png")


main()
