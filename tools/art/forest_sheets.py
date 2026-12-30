"""붉은 안개 숲(북쪽 길의 둘째 날)의 늑대와 거미를 PixelLab 에서 내려받은 장으로 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/forest_sheets.py [이름[/동작]...] [--look <그림>]

줄은 S SE E NE N NW W SW 이고, 왼쪽 세 줄은 오른쪽을 뒤집은 것입니다(뽑은 것은 다섯 방향). 칸과 발의 자리는 CELLS 에 있습니다(scripts/actors/figure.gd 의 CELLS 와 같아야 함).
늑대는 그린 크기 그대로, 거미는 절반 크기라 게임에서 두 배로 키워 씁니다(새끼 거미는 그대로).
내려받기는 그림 폴더의 round-2026-12-29-north/pixellab/pull.sh 이고, PixelLab 의 id 는 그 폴더의 ids.txt, 뽑은 방법은 NOTES.md 에 있습니다.
장마다의 뜻(웅크림, 뛰어오름, 무는 순간)은 아래 SHEETS 의 주석과 그림 폴더의 PLAN_day2.md 6장에 있고, 코드의 표와 맞아야 합니다.

늑대의 눈이 있는 자리는 wolf/eyes.json 에 적습니다({"동작": [줄 8개 → 칸마다 [[x, y], [x, y]]]}. 눈이 보이지 않으면 빈 목록). 안개 속에서 눈빛만 떠 있게 하는 데 씁니다.
"""
import json
import sys
from functools import cache
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/pixellab/raw"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
DIRS = "south south-east east north-east north north-west west south-west".split()
DRAWN = DIRS[:5]
MIRROR = {"north-west": "north-east", "west": "east", "south-west": "south-east"}
FACING = {right: left for left, right in MIRROR.items()}
CELLS = {"wolf": (256, (128, 196)), "spider": (192, (96, 116))}
CENTERS = {"wolf": (128, 147), "spider": (96, 104)}      # 뽑은 그림의 가운데가 칸의 어디에 오는지. 발들의 한가운데가 발의 자리에 옵니다


def same(*frames):
    return dict.fromkeys(DRAWN, list(frames))


STAB = {"south": [1, 2, 4, 9, 11, 13, 15, 16], "south-east": [1, 3, 6, 9, 11, 13, 15, 16], "east": [1, 3, 6, 8, 10, 12, 15, 16], "north-east": [1, 3, 6, 9, 11, 13, 15, 16],
        "north": [1, 2, 6, 10, 11, 13, 15, 16], "north-west": [1, 3, 6, 8, 10, 12, 15, 16], "west": [1, 3, 6, 9, 11, 13, 15, 16], "south-west": [1, 3, 6, 9, 11, 13, 15, 16]}
# 표의 칸: clip 뽑은 동작의 이름, pick 방향마다 쓸 장. 숫자는 clip 의 장, "pounce:3" 은 다른 동작의 장, "stand" 는 선 그림
#   level  떠 있는 장 {차례: 칸 안의 높이}. 몸의 맨 아래가 그 높이보다 위에 있으면 내려 둡니다(뛰는 높이는 게임이 정함)
#   other  맞은편 방향을 뒤집어 씀. 같은 동작을 반대쪽 다리로 하는 시트가 됩니다
#   walk   양쪽 다리를 반 바퀴 어긋나게 다시 짜맞춤(아래의 Walk)
SHEETS = {
    # 늑대. 숨쉬기 여덟 장, 노려보며 걷기 여덟 장, 달리기 여덟 장(모두 되풀이)
    ("wolf", "idle"): {"clip": "idle", "pick": same(*range(8))},
    ("wolf", "prowl"): {"clip": "prowl", "pick": same(*range(8))},
    ("wolf", "run"): {"clip": "run", "pick": same(*range(8))},
    # 덮치기의 예고: 웅크림(0, 1), 웅크린 채 떪(2, 3. 되풀이)
    ("wolf", "aim"): {"clip": "leap", "pick": {
        "south": [1, 2, 5, 7], "south-east": [1, 2, 5, 7], "east": [2, 3, 5, 6], "north-east": [2, 3, 5, 6], "north": [2, 4, 6, 8]}},
    # 덮치기: 땅을 박참(0, 1), 떠 있음(2, 3), 물며 내려앉음(4), 미끄러짐(5)
    ("wolf", "leap"): {"clip": "leap", "level": {2: 200, 3: 200}, "pick": {
        "south": ["pounce:1", "pounce:1", "pounce:3", "pounce:5", "pounce:7", "pounce:8"], "south-east": [9, 10, 11, 12, 14, 15], "east": [8, 9, 11, 13, 14, 15],
        "north-east": [8, 9, 10, 12, 13, 14], "north": ["bound:1", "bound:2", "bound:3", "bound:5", "bound:6", "bound:7"]}},
    # 물기: 머리를 뒤로 당김(0, 1), 묾(2), 문 채 버팀(3), 거둠(4, 5)
    ("wolf", "snap"): {"clip": "snap", "pick": {
        "south": [1, 2, 3, 5, 7, 8], "south-east": [1, 2, 3, 4, 6, 8], "east": [2, 3, 4, 5, 7, 8], "north-east": [1, 2, 3, 4, 6, 8], "north": [2, 3, 5, 6, 7, 8]}},
    # 물고 늘어져 뒤로 끌기 여덟 장(되풀이)
    ("wolf", "tug"): {"clip": "drag", "pick": same(*range(1, 9))},
    # 울부짖기: 고개를 듦(0~2), 길게 욺(3~6. 되풀이), 고개를 내림(7)
    ("wolf", "howl"): {"clip": "howl", "pick": same("stand", 1, 2, 4, 5, 6, 7, 1)},
    # 맞음: 움찔(0), 버팀(1), 고쳐 섬(2, 3)
    ("wolf", "hurt"): {"clip": "fall", "pick": {
        "south": ["hurt:3", "hurt:4", "hurt:6", "hurt:8"], "south-east": [1, 2, 4, 5], "east": [1, 2, 4, 5], "north-east": [1, 2, 4, 6], "north": [5, 6, 7, 8]}},
    # 쓰러짐: 다리가 꺾여 무너짐(0~6), 엎드려 누움(7). 거꾸로 돌리면 일어납니다
    ("wolf", "fall"): {"clip": "fall", "pick": {
        "south": [6, 7, 8, 9, 10, 11, 12, 16], "south-east": [5, 6, 7, 8, 9, 10, 11, 16], "east": [6, 7, 8, 9, 10, 11, 12, 16], "north-east": [8, 9, 10, 11, 12, 13, 14, 16],
        "north": [8, 9, 10, 11, 12, 13, 14, 16]}},
    # 거미. 숨쉬기 여덟 장, 기어가기 여덟 장, 휘청임 여덟 장(모두 되풀이)
    ("spider", "idle"): {"clip": "idle", "pick": same(*range(1, 9))},
    ("spider", "walk"): {"clip": "gait", "pick": same(*range(8)), "walk": True},
    ("spider", "reel"): {"clip": "reel", "pick": same(*range(1, 9))},
    # 앞다리로 내리찍기: 다리를 치켜듦(0, 1), 든 채 멈춤(2), 찍음(3), 땅에 박혀 있음(4, 5), 뽑음(6, 7). stab2 는 반대쪽 앞다리
    ("spider", "stab"): {"clip": "pierce", "pick": STAB},
    ("spider", "stab2"): {"clip": "pierce", "pick": STAB, "other": True},
    # 거미줄 뿜기: 배를 머리 위로 말아 올림(0~2), 겨눔(3), 뿜음(4), 배를 내림(5~7)
    ("spider", "spit"): {"clip": "spit", "pick": {
        "south": [1, 2, 3, 4, 5, 6, 7, 8], "south-east": [1, 2, 3, 4, 6, 2, 1, "stand"], "east": [1, 2, 3, 4, 5, 2, 1, "stand"], "north-east": [1, 2, 3, 4, 6, 2, 1, "stand"],
        "north": [1, 2, 3, 4, 6, 2, 1, "stand"]}},
    # 앞다리를 들고 으름: 일어섬(0~2), 으름(3~6. 되풀이), 내려섬(7)
    ("spider", "rear"): {"clip": "rear", "pick": same(1, 2, 3, 4, 5, 6, 7, 1)},
    # 실에 매달림 여덟 장(되풀이). 앞모습 하나뿐이라 모든 줄이 같습니다
    ("spider", "hang"): {"clip": "hang", "pick": dict.fromkeys(DIRS, [f"hang/south:{k}" for k in (2, 3, 4, 6, 8, 9, 10, 12)])},
    # 내려앉음: 떨어짐(0, 1), 땅에 닿아 납작 눌림(2, 3), 몸을 일으킴(4, 5)
    ("spider", "land"): {"clip": "land", "pick": {
        "south": [1, 2, 6, 7, 8, 10], "south-east": [1, 2, 6, 7, 8, 10], "east": [1, 3, 6, 7, 8, 10], "north-east": [1, 3, 7, 8, 9, 10], "north": [1, 2, 6, 7, 8, 10]}},
    # 뒤집힘: 구름(0, 1), 누워서 버둥거림(2~7. 되풀이). 거꾸로 돌리면 도로 일어섭니다
    ("spider", "flip"): {"clip": "flip", "pick": same(1, 2, 3, 5, 7, 8, 10, 12)},
    # 쓰러짐: 주저앉음(0~3), 다리를 오므림(4~7), 멈춤(8)
    ("spider", "fall"): {"clip": "fall", "pick": {
        "south": [2, 4, 5, 6, 7, 8, 9, 11, 16], "south-east": [4, 8, 9, 10, 11, 12, 13, 14, 16], "east": [2, 5, 6, 7, 8, 9, 10, 12, 16], "north-east": [2, 5, 6, 7, 8, 9, 10, 12, 16],
        "north": [2, 6, 7, 8, 9, 10, 11, 12, 16]}},
}


def biggest(mask):
    parts, count = ndimage.label(mask, np.ones((3, 3)))
    return parts == 1 + int(np.argmax(ndimage.sum_labels(mask, parts, range(1, count + 1)))) if count else mask


def clean(a):
    """반투명한 테두리와 몸에서 떨어진 것(PixelLab 이 덧그린 핏방울, 돌, 바람 줄)을 지웁니다."""
    a = a.copy()
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    a[~biggest(a[..., 3] > 0)] = 0
    return a


def scratch(a):
    """땅에 박은 발끝에 붙어 있는 검은 긁힌 자국(빛깔 있는 점에서 두 점 넘게 떨어진 검은 점)을 지웁니다. 위쪽의 검은 점은 등 너머로 넘어간 다리라 그대로 둡니다."""
    dark = (a[..., 3] > 0) & (a[..., :3].max(-1) < 46)
    near = ndimage.binary_dilation((a[..., 3] > 0) & ~dark, np.ones((3, 3)), 2)
    near[:55] = True
    a = a.copy()
    a[dark & ~near] = 0
    return clean(a)


@cache
def frame(who, clip, d, k):
    root = next(p.parent for p in (ART / who).glob("*/rotations"))
    path = root / "rotations" / f"{d}.png" if clip == "stand" else sorted((root / "animations" / clip / d).glob("*.png"))[k]
    return clean(np.array(Image.open(path).convert("RGBA")))


class Walk:
    """PixelLab 은 거미의 양쪽 다리를 한꺼번에 저어 헤엄치듯 그립니다. 한쪽 다리만 반 바퀴(네 장) 뒤의 장에서 가져와 번갈아 기어가게 합니다.

    몸통은 걸음마다 조금 오르내리므로 등의 주황 잎으로 자리를 찾고, 다리는 몸통을 뺀 덩어리마다 어느 쪽인지 봅니다. 덩어리가 두 쪽에 걸치면 머리에서 뻗은 두 금으로 나눕니다."""
    LINE = {"south": (0, 1), "south-east": (1, 0.62)}      # 몸통의 가운데를 지나는 금
    RAYS = {"east": ((100, 83), 45, 240), "north-east": ((98, 60), -14, 130), "north": ((86, 60), -104, 90)}      # 머리의 자리와 한쪽 다리들이 있는 각도(오른쪽 0, 아래 90)

    def __init__(self, who, clip, d):
        self.d, self.frames = d, [frame(who, clip, d, k) for k in range(8)]
        spots = [ndimage.center_of_mass(self.leaves(a)) for a in self.frames]
        self.off = [(round(y - spots[0][0]), round(x - spots[0][1])) for y, x in spots]
        y, x = np.mgrid[-7:8, -7:8]
        self.trunk = biggest(ndimage.binary_opening(self.frames[0][..., 3] > 0, x * x + y * y <= 50))
        self.parts = [self.split(k) for k in range(8)]

    @staticmethod
    def leaves(a):
        c = a[..., :3].astype(int)
        return (a[..., 3] > 0) & (c[..., 0] > 190) & (c[..., 1] > 70) & (c[..., 1] < 140) & (c[..., 2] < 70)

    def split(self, k):
        on, (dy, dx) = self.frames[k][..., 3] > 0, self.off[k]
        trunk = np.roll(self.trunk, (dy, dx), (0, 1)) & on
        yy, xx = np.mgrid[:on.shape[0], :on.shape[1]]
        if self.d in self.RAYS:
            (hx, hy), low, high = self.RAYS[self.d]
            side = (np.degrees(np.arctan2(yy - hy - dy, xx - hx - dx)) - low) % 360 < high - low
        else:
            (lx, ly), (cy, cx) = self.LINE[self.d], ndimage.center_of_mass(trunk)
            side = (yy - cy) * lx - (xx - cx) * ly > 0
        parts, count = ndimage.label(on & ~trunk, np.ones((3, 3)))
        ours = np.zeros_like(on)
        for i in range(1, count + 1):
            leg = parts == i
            share = side[leg].mean()
            ours |= leg if share > 0.75 else leg & side if share > 0.25 else np.zeros_like(on)
        return trunk | ours, on & ~trunk & ~ours

    def step(self, k):
        j = (k + 4) % 8
        move = tuple(a - b for a, b in zip(self.off[k], self.off[j]))
        legs, page = np.roll(self.parts[j][1], move, (0, 1)), np.roll(self.frames[j], move, (0, 1))
        out = np.zeros_like(page)
        out[legs] = page[legs]
        out[self.parts[k][0]] = self.frames[k][self.parts[k][0]]
        return clean(out)


def eyes(a):
    """창백한 푸른 눈이 있는 자리 [[x, y], ...]. 많아야 둘이고, 둘째는 첫째와 나란히 있을 때만 눈으로 봅니다(발톱 하나가 푸르게 그려진 장이 있음)."""
    c = a[..., :3].astype(int)
    blue = (a[..., 3] > 0) & (c[..., 2] - c[..., 0] > 28) & (c[..., 2] > 84)
    parts, count = ndimage.label(ndimage.binary_dilation(blue), np.ones((3, 3)))
    found = []
    for i in range(1, count + 1):
        spot = blue & (parts == i)
        y, x = ndimage.center_of_mass(spot)
        found.append((int(c[spot].sum()), round(float(x)), round(float(y))))
    found.sort(reverse=True)
    pair = found[:1] + [f for f in found[1:] if abs(f[2] - found[0][2]) <= 9 and 4 <= abs(f[1] - found[0][1]) <= 30][:1]
    return sorted([x, y] for _, x, y in pair)


def pack(who, motion, how):
    (cell, foot), mid = CELLS[who], CENTERS[who]
    walks = {d: Walk(who, how["clip"], d) for d in DRAWN} if how.get("walk") else {}

    def one(d, ref):
        if walks:
            return walks[d].step(ref)
        if ref == "stand":
            return frame(who, "stand", d, 0)
        clip, _, k = str(ref).rpartition(":")
        clip, _, only = clip.partition("/")
        a = frame(who, clip or how["clip"], only or d, int(k))
        return scratch(a) if how["clip"] == "pierce" else a

    most = max(len(row) for row in how["pick"].values())
    sheet, spots, cut = np.zeros((cell * 8, cell * most, 4), np.uint8), [], 0
    for j, d in enumerate(DIRS):
        source = MIRROR.get(d, d)
        flip = d != source and how["clip"] != "hang"
        if how.get("other"):      # 맞은편을 뒤집은 것이라 반대쪽 다리가 나옵니다
            source, flip = FACING.get(d, d), d not in MIRROR
        row = []
        for i, ref in enumerate(how["pick"][source]):
            a = one(source, ref)
            h, w = a.shape[:2]
            x, y = mid[0] - w // 2, mid[1] - h // 2
            if i in how.get("level", {}):
                y += max(0, how["level"][i] - y - int(np.where(a[..., 3].any(1))[0].max()))
            page = np.zeros((cell, cell, 4), np.uint8)
            l, u, r, b = max(x, 0), max(y, 0), min(x + w, cell), min(y + h, cell)
            page[u:b, l:r] = a[u - y:b - y, l - x:r - x]
            cut += int((a[..., 3] > 0).sum() - (page[..., 3] > 0).sum())
            if flip:      # 발의 자리를 축으로 뒤집음
                page = np.roll(page[:, ::-1], 2 * foot[0] - cell + 1, 1)
            sheet[j * cell:(j + 1) * cell, i * cell:(i + 1) * cell] = page
            row.append(eyes(page) if who == "wolf" else [])
        spots.append(row)
    folder = OUT / who
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(folder / f"{motion}.png", optimize=True)
    print(f"{who}/{motion} {sheet.shape[1]}x{sheet.shape[0]} 장 {most}" + (f"  칸 밖으로 잘린 점 {cut}" if cut else ""))
    return sheet, spots


if __name__ == "__main__":
    look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
    given = [a for a in sys.argv[1:] if not a.startswith("--") and a != look]
    made, seen = [], {}
    for (who, motion), how in SHEETS.items():
        if not given or who in given or f"{who}/{motion}" in given:
            sheet, spots = pack(who, motion, how)
            made.append(sheet)
            if who == "wolf":
                seen[motion] = spots
    if seen:
        path = OUT / "wolf/eyes.json"
        table = json.loads(path.read_text()) if path.is_file() else {}
        path.write_text(json.dumps({**table, **seen}, separators=(",", ":")) + "\n")
    if look and made:
        out = Image.new("RGB", (max(s.shape[1] for s in made), sum(s.shape[0] for s in made)), (118, 114, 128))
        y = 0
        for sheet in made:
            page = Image.fromarray(sheet)
            out.paste(page, (0, y), page)
            y += sheet.shape[0]
        out.save(look)
