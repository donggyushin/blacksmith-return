"""여정의 땅이 만들어지는 과정을 세로 화면으로 그립니다: 길을 그은 도면 → 코드가 빚은 맨땅 → 하나씩 심기는 버섯과 나무와 꽃.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/promo/plant.py <재료 폴더> <내보낼 폴더> <장 수>

frontier.py 의 표와 journey_ground.py 를 그대로 부르므로, 심는 자리와 개수는 게임의 것과 같습니다. 땅은 처음 한 번만 그려 <내보낼 폴더>/../plant_ground 에 둡니다(약 40초).
"""
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/art"))
import frontier
import journey_ground as ground

W, H = 1080, 1920
BOX = (2230, 272, 1872, 3328)                          # 맵에서 볼 자리 (x, y, 너비, 높이)
K = W / BOX[2]
KIT, OUT, COUNT = Path(sys.argv[1]), Path(sys.argv[2]), int(sys.argv[3])
KEEP = OUT.parent / "plant_ground"
# 언제 무엇이 나오는지(처음 0 ~ 끝 1)
LINES, RISE, SEED = (0.0, 0.16), (0.17, 0.33), (0.33, 0.93)
NAMES = {"ruins": "무너진 옛 성", "ribs": "용의 뼈", "meadow": "꽃 언덕", "arch": "나무뿌리 문", "lake": "호수", "glade": "버섯의 숲"}
FONT = str(ROOT / "game/assets/fonts/Hahmlet-Variable.ttf")


def survey():
    """맨땅과 심을 것들의 자리를 만들어 둡니다."""
    KEEP.mkdir(parents=True, exist_ok=True)
    ground.KIT = KIT
    land = ground.Land(frontier, 1)
    image, alpha, _ = ground.paint(land)
    walk = land.walk()
    garden = ground.Garden(land, walk)
    garden.grow()
    ground.prints(image, walk, frontier.PRINTS)
    for k, (x, v) in enumerate(frontier.STONES):
        a = ground.piece(["step_a", "step_b", "step_c"][k % 3])[0]
        ground.stamp(image, a, x - a.shape[1] // 2, int(v - land.L[int(v), x] - 8) - a.shape[0] // 2)
    for name, x, y in frontier.BAKED:
        a = ground.piece(name)[0]
        ground.stamp(image, a, x - a.shape[1] // 2, y - a.shape[0])
    x0, y0, w, h = BOX
    cut = slice(y0, y0 + h), slice(x0, x0 + w)
    Image.fromarray(image[cut]).resize((W, H), Image.LANCZOS).save(KEEP / "bare.png")
    see = land.view
    for name, mask in {"wall": see.wall, "water": see.at(land.wet), "road": see.at(land.road) > 6, "open": see.open}.items():
        small = cv2.resize(mask[cut].astype(np.uint8) * 255, (W, H), interpolation=cv2.INTER_AREA)
        Image.fromarray(small).save(KEEP / f"{name}.png")
    rows = []
    marks = {(n, x, y) for n, x, y, _ in frontier.LANDMARKS}
    for name, x, y, flip in garden.rows:
        a, foot, radius = ground.flipped(name, flip)
        if x - foot[0] < x0 + w and x - foot[0] + a.shape[1] > x0 and y - foot[1] < y0 + h and y - foot[1] + a.shape[0] > y0:
            rows.append([name, x, y, flip, (name, x, y) in marks])
    json.dump({"rows": rows, "all": len(garden.rows)}, open(KEEP / "rows.json", "w"))


def drafted(grow):
    """도면. grow(0~1)만큼 길이 그어집니다."""
    masks = {k: np.array(Image.open(KEEP / f"{k}.png")) > 127 for k in ("wall", "water", "road", "open")}
    out = np.zeros((H, W, 3), np.float32) + (44, 36, 40)
    out[::60] = out[:, ::60] = (56, 47, 50)
    out[masks["water"]] = (46, 78, 92)
    hatch = (np.add.outer(np.arange(H), np.arange(W)) % 14) < 2
    out[masks["wall"] & hatch] = (112, 96, 116)
    for key, color, thick in (("wall", (176, 156, 182), 2), ("water", (112, 190, 208), 2)):
        edge = cv2.morphologyEx(masks[key].astype(np.uint8), cv2.MORPH_GRADIENT, np.ones((thick + 1, thick + 1), np.uint8)) > 0
        out[edge] = color
    image = Image.fromarray(out.astype(np.uint8)).resize((W, H))
    big = image.resize((W * 2, H * 2), Image.BICUBIC)
    pen = ImageDraw.Draw(big)
    ways = [frontier.ROUTE, frontier.SIDE]
    at = {k: ((x - BOX[0]) * K * 2, (y - BOX[1]) * K * 2) for k, (x, y, *_r) in frontier.SPOTS.items()}
    for way in ways:
        points = [((x - BOX[0]) * K * 2, (y - BOX[1]) * K * 2) for x, y in way]
        span = [np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(points, points[1:])]
        left, gone = sum(span) * grow, 0.0
        for (a, b), far in zip(zip(points, points[1:]), span):
            s = -(gone % 44)
            while s < far:
                p, q = max(s, 0), min(s + 26, far, left - gone)
                if q > p:
                    pen.line([(a[0] + (b[0] - a[0]) * p / far, a[1] + (b[1] - a[1]) * p / far), (a[0] + (b[0] - a[0]) * q / far, a[1] + (b[1] - a[1]) * q / far)], fill=(255, 214, 132), width=11)
                s += 44
            gone += far
    face = ImageFont.truetype(FONT, 62)
    face.set_variation_by_axes([700])
    for k, (name, said) in enumerate(NAMES.items()):
        if grow * (len(NAMES) + 1) < len(NAMES) - k:      # 아래(남쪽)의 이름부터 나옵니다
            continue
        x, y = at[name]
        pen.ellipse((x - 16, y - 16, x + 16, y + 16), fill=(255, 236, 190), outline=(44, 36, 40), width=5)
        wide = pen.textlength(said, font=face)
        x = min(max(x, wide / 2 + 40), W * 2 - wide / 2 - 40)
        pen.text((x - wide / 2, y - 104), said, font=face, fill=(255, 244, 214), stroke_width=7, stroke_fill=(44, 36, 40))
    return big.resize((W, H), Image.LANCZOS)


_cuts, _bare, _rows = {}, None, None


def cut(name, flip, size=1.0):
    key = (name, flip, round(size * 24))
    if key not in _cuts:
        a, foot, radius = ground.flipped(name, flip)
        k = K * round(size * 24) / 24
        im = Image.fromarray(a).resize((max(round(a.shape[1] * k), 1), max(round(a.shape[0] * k), 1)), Image.LANCZOS)
        shade = max(radius * 1.35, a.shape[1] * 0.27) * k
        gy, gx = np.mgrid[-1:1:complex(0, max(int(shade * 0.8), 3)), -1:1:complex(0, max(int(shade * 2), 3))]
        dark = np.zeros(gx.shape + (4,), np.uint8)
        dark[..., :3] = (18, 20, 34)
        dark[..., 3] = 118 * ground.smooth(1 - np.hypot(gx, gy), 0, 0.5)
        _cuts[key] = im, (foot[0] * k, foot[1] * k), Image.fromarray(dark)
    return _cuts[key]


def when(row, k):
    """그 물건이 나오는 때(0~1). 큰 버섯과 유적이 먼저, 나무, 덤불, 꽃의 차례이고 아래(남쪽)에서 위로 번집니다."""
    name, x, y, _, mark = row
    tall = ground.piece(name)[0].shape[0]
    first = 0.0 if mark or name.startswith("shroom_") and "small" not in name else 0.20 if tall > 230 else 0.40 if "flower" not in name else 0.54
    north = 1 - (y - BOX[1]) / BOX[3]
    return first + 0.34 * north + 0.06 * ((k * 0.61803) % 1)


def bounce(t):
    """0 에서 1 로, 살짝 넘쳤다가 돌아옵니다."""
    return 1 + 2.4 * (t - 1) ** 3 + 1.4 * (t - 1) ** 2 if t < 1 else 1.0


def frame(i):
    global _bare, _rows
    ground.KIT = KIT
    if _bare is None:
        _bare = Image.open(KEEP / "bare.png").convert("RGBA")
        rows = json.load(open(KEEP / "rows.json"))["rows"]
        _rows = sorted(((r, when(r, k)) for k, r in enumerate(rows)), key=lambda p: p[0][2])
    at = i / (COUNT - 1)
    if at < RISE[1]:
        out = drafted(min(at / LINES[1], 1.0)).convert("RGBA")
        part = min(max((at - RISE[0]) / (RISE[1] - RISE[0]), 0), 1)
        if part > 0:                                       # 아래에서 위로 땅이 드러납니다
            y = round(H * (1 - part * part * (3 - 2 * part)))
            out.paste(_bare.crop((0, y, W, H)), (0, y))
            pen = ImageDraw.Draw(out, "RGBA")
            for tall, alpha in ((46, 36), (24, 74), (10, 190), (4, 255)):
                pen.rectangle((0, y - tall // 2, W, y + tall // 2), fill=(255, 236, 178, alpha))
    else:
        out = _bare.copy()
        t = (at - SEED[0]) / (SEED[1] - SEED[0])
        for (name, x, y, flip, mark), begin in _rows:
            age = (t - begin) * (SEED[1] - SEED[0]) * COUNT / 14      # 14장 동안 솟아오릅니다
            if age <= 0:
                continue
            im, foot, dark = cut(name, flip, max(bounce(age), 0.12))
            px, py = (x - BOX[0]) * K, (y - BOX[1]) * K
            for part, dx, dy in ((dark, dark.width / 2 - 2, dark.height / 2), (im, *foot)):
                l, t0 = round(px - dx), round(py - dy)
                if l < W and t0 < H and l + part.width > 0 and t0 + part.height > 0:
                    out.alpha_composite(part, (max(l, 0), max(t0, 0)), (max(-l, 0), max(-t0, 0)))
    out.convert("RGB").save(OUT / f"f{i:08d}.png", compress_level=1)
    return i


def main():
    if not (KEEP / "rows.json").exists():
        survey()
    OUT.mkdir(parents=True, exist_ok=True)
    kept = json.load(open(KEEP / "rows.json"))
    print("심은 것", len(kept["rows"]), "맵 전체", kept["all"])
    with ProcessPoolExecutor(6) as pool:
        list(pool.map(frame, range(COUNT), chunksize=8))


if __name__ == "__main__":
    main()
