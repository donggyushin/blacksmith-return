"""둘째 저녁(붉은 안개 숲의 야영지)의 물건을 게임에 넣고 assets/props/props.json 에 더합니다: 장작에 꽂힌 불의 대검, 그 날밑에 걸린 냄비, 나무 그릇, 떨어뜨린 숟가락, 감자 자루, 숲버섯.
전설을 들려줄 때 안개에 비치는 그림자(assets/shades/)도 함께 넣습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/tale_props.py [--look <그림>]

대검은 주인공이 든 대검과 같은 코드(그림 폴더의 round-2026-12-25-hero-greatsword/overlay2.py 의 sword)와 같은 여덟 색으로 그립니다. 그래서 달아오른 칼날의 셰이더(hot_blade.gdshader)를 그대로 입힐 수 있습니다. 손잡이와 칼끝의 자리는 돌릴 때 화면에 적어 줍니다.
자리는 모두 불의 자리(F. den_campfire 의 발)에서 잰 화면의 px 입니다. 물건마다의 발은 F 이므로, 넷 다 F 에 놓으면 제자리에 섭니다.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
from village_sheets import clean

HOME = Path.home() / "Documents/blacksmith-return-art"
RAW = HOME / "round-2026-12-29-north/pixellab/raw/tale"
BRUSH = HOME / "round-2026-12-25-hero-greatsword/overlay2.py"
SHADES = HOME / "round-2026-12-29-north/evening/codex"
TO = Path(__file__).resolve().parents[2] / "game/assets/props"

TIP, LEAN, LONG = np.array([52.0, -4.0]), 36.0, 118.0      # 칼끝이 박힌 자리, 기운 각도(왼쪽으로), 칼날의 길이
SUNK = 13.0            # 재와 장작에 파묻혀 보이지 않는 끝
STEW = {"potato": ((214, 160, 74), (240, 208, 122), (255, 236, 170)), "leaf": (120, 150, 84)}      # 솥의 당근을 감자로 바꾸는 빛깔
EARTHY = {(176, 94, 70): (226, 178, 104), (151, 78, 62): (204, 152, 86), (116, 53, 41): (158, 108, 62), (93, 45, 39): (126, 82, 52)}
SIZE = 512
MID = np.array([256.0, 300.0])


def brush():
    """overlay2.py 는 부르면 바로 그림을 만드는 도구라, 색의 표와 sword() 만 떼어 씁니다."""
    code = BRUSH.read_text()
    color, draw = code.index("OUTLINE, SHADE"), code.index("def sword(")
    made = {"np": np, "ndimage": ndimage, "WIDE": 19.0, "SIZE": SIZE}
    exec(code[color:code.index("SMEAR =")] + code[draw:code.index("\n\n\n", draw)], made)
    return made["sword"]


def planted():
    """비스듬히 꽂힌 대검과, 날밑의 낮은 쪽 끝(냄비가 걸리는 자리)."""
    back = np.array([-math.sin(math.radians(LEAN)), -math.cos(math.radians(LEAN))])      # 칼끝에서 손잡이 쪽
    tip = MID + TIP
    hilt = tip + back * LONG
    a = np.zeros((SIZE, SIZE, 4), np.uint8)
    brush()(a, hilt, tip)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    a[(xx - tip[0]) * back[0] + (yy - tip[1]) * back[1] < SUNK] = 0
    # 손이 쥐던 자리의 손잡이와 끝장식
    side, root = np.array([-back[1], back[0]]), hilt + back * 5
    u, v = (xx - root[0]) * back[0] + (yy - root[1]) * back[1], (xx - root[0]) * side[0] + (yy - root[1]) * side[1]
    core = (u >= 0) & (u <= 24) & (np.abs(v) <= 2.0)
    a[(u >= 0) & (u <= 25) & (np.abs(v) <= 3.2)] = (38, 22, 20, 255)
    a[core] = (112, 62, 40, 255)
    a[core & ((u.astype(int) // 3) % 2 == 0)] = (78, 42, 32, 255)
    a[core & (v > 1.0)] = (146, 88, 54, 255)
    end = root + back * 28
    for far, color in ((5.2, (92, 58, 30)), (3.9, (201, 138, 58))):
        a[np.hypot(xx - end[0], yy - end[1]) <= far] = (*color, 255)
    a[np.hypot(xx - end[0] + 1.3, yy - end[1] + 1.3) <= 1.6] = (246, 206, 120, 255)
    return a, hilt - MID, TIP, hilt + np.array([back[1], -back[0]]) * 15.0 - MID


def stewed():
    """냄비. 죽의 당근은 감자의 노란빛으로, 풀은 덜 튀게 바꿉니다."""
    a = clean(Image.open(RAW / "pot.png"))
    rgb = a[..., :3].astype(int)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    on = a[..., 3] > 0
    carrot = on & (r > 170) & (r - b > 110) & (g < 150)
    leaf = on & (g > r + 24) & (g > b + 24)
    chunk = ndimage.binary_dilation(carrot, np.ones((2, 2))) & on & (r > 120)
    low = np.roll(~chunk, -1, 0) & chunk
    a[chunk, :3] = STEW["potato"][1]
    a[low, :3] = STEW["potato"][0]
    a[chunk & np.roll(~chunk, 1, 0), :3] = STEW["potato"][2]
    a[leaf, :3] = STEW["leaf"]
    y0, x0, y1, x1 = *np.argwhere(on).min(0), *(np.argwhere(on).max(0) + 1)
    return a[y0:y1, x0:x1]


def emptied(pot):
    """다 먹은 냄비. 죽이 있던 자리를 그을린 안벽으로 바꾸고 바닥에 조금 남깁니다."""
    a = pot.copy()
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    soup = (a[..., 3] > 0) & (a[..., :3].astype(int).sum(-1) > 270) & (((xx - 31) / 27.5) ** 2 + ((yy - 31) / 11.5) ** 2 <= 1)
    a[soup, :3] = (44, 42, 46)
    a[soup & (yy > 35), :3] = (30, 28, 32)
    left = soup & (((xx - 30) / 15) ** 2 + ((yy - 36) / 4) ** 2 <= 1)
    a[left, :3] = (176, 170, 126)
    return a


def bowls():
    """나무 그릇 하나와, 죽을 담은 것."""
    a = clean(Image.open(RAW / "bowls.png"))
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
    row = [s for i, s in enumerate(ndimage.find_objects(labels)) if s[0].start > 160 and sizes[i] > 200]
    row.sort(key=lambda s: s[1].start)
    empty = a[row[0]].copy()
    full = empty.copy()
    rgb = full[..., :3].astype(int)
    yy, xx = np.mgrid[0:full.shape[0], 0:full.shape[1]]
    hollow = (full[..., 3] > 0) & (((xx - (full.shape[1] - 1) / 2) / (full.shape[1] * 0.37)) ** 2 + ((yy - 5.0) / 3.0) ** 2 <= 1)
    full[hollow, :3] = (226, 214, 168)
    full[hollow & (yy <= 3), :3] = (188, 170, 124)
    for x, y, color in ((9, 5, STEW["potato"][2]), (14, 6, (122, 78, 52)), (19, 5, STEW["potato"][1]), (16, 4, STEW["leaf"])):
        full[y:y + 2, x:x + 3][hollow[y:y + 2, x:x + 3], :3] = color
    return empty, full


def food(name, foot):
    """앉은 주인공 곁에 놓고 뽑은 저녁거리에서 물건만 오립니다. foot 보다 아래에 그어진 줄은 버립니다."""
    a = clean(Image.open(RAW / f"{name}.png"))
    a[:, :89] = a[foot:] = 0
    on = a[..., 3] > 0
    for old, new in EARTHY.items():      # 자루 속의 감자를 도마 위의 감자와 같은 빛깔로
        a[on & (np.abs(a[..., :3].astype(int) - old).sum(-1) < 12), :3] = new
    return trim(a)[0]


def spoon():
    a = clean(Image.open(RAW / "sorry/2.png"))
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
    s = ndimage.find_objects(labels)[int(np.argsort(sizes)[-2])]
    a = a[s] * (labels[s] == int(np.argsort(sizes)[-2]) + 1)[..., None]
    return np.array(Image.fromarray(a).rotate(62, Image.NEAREST, expand=True))


def shade():
    """안개에 비칠 그림자. 쓸 크기의 두 배로 그려져 있어 절반으로 줄입니다."""
    to = TO.parent / "shades"
    to.mkdir(exist_ok=True)
    sizes = {}
    for path in sorted(SHADES.glob("shade_*.png")):
        image = Image.open(path).convert("RGBA")
        image = image.convert("RGBa").resize((round(image.width / 2), round(image.height / 2)), Image.LANCZOS).convert("RGBA")
        name = path.stem.removeprefix("shade_")
        image.save(to / f"{name}.png", optimize=True)
        sizes[name] = image.size
    return sizes


def trim(a):
    at = np.argwhere(a[..., 3] > 0)
    (y0, x0), (y1, x1) = at.min(0), at.max(0) + 1
    return a[y0:y1, x0:x1], (int(x0), int(y0))


def main():
    sword, hilt, tip, hook = planted()
    pot = stewed()
    empty, full = bowls()
    table = json.loads((TO / "props.json").read_text())
    made = {}

    def put(name, a, foot, **more):
        Image.fromarray(a).save(TO / f"{name}.png", optimize=True)
        table[name] = {"foot": [round(v) for v in foot], "radius": 0, **more}
        made[name] = (a, table[name]["foot"])

    blade, corner = trim(sword)
    put("stuck_great", blade, MID - corner, see=True)
    corner = hook + np.array([-pot.shape[1] / 2, -3.0])      # 손잡이의 꼭대기가 날밑에 걸림
    put("hung_pot", pot, -corner, see=True)
    put("hung_pot_empty", emptied(pot), -corner, see=True)
    put("bowl_wood", empty, (empty.shape[1] / 2, empty.shape[0] - 3))
    put("bowl_stew", full, (full.shape[1] / 2, full.shape[0] - 3))
    sack, heap = food("food_sack", 142), food("food_mush", 160)
    put("sack_potato", sack, (sack.shape[1] / 2, sack.shape[0] - 6))
    put("mushroom_heap", heap, (heap.shape[1] / 2, heap.shape[0] - 8))
    small, _ = trim(spoon())
    put("spoon_down", small, (small.shape[1] / 2, small.shape[0] - 2))
    (TO / "props.json").write_text(json.dumps(table))
    print("대검의 손잡이", hilt.round(1), "칼끝", tip, "냄비가 걸린 자리", hook.round(1), "죽의 가운데", (corner + [pot.shape[1] / 2, 30.5]).round(1), "주인공이 저을 자리", (corner + [pot.shape[1] / 2 - 69, 30.5 + 40]).round(1))
    print({k: (v[0].shape[1], v[0].shape[0], v[1]) for k, v in made.items()})
    print("그림자", shade())
    if "--look" in sys.argv:
        page = Image.new("RGBA", (560, 330), (96, 112, 84, 255))
        F = np.array([210, 250])
        fire = Image.open(TO / "den_campfire.png").convert("RGBA")
        page.alpha_composite(fire, (int(F[0] - 60), int(F[1] - 58)))
        cook = Image.open(TO.parent / "characters/hero_bare/stew.png").convert("RGBA").crop((0, 256, 256, 512))
        at = F + (corner + [pot.shape[1] / 2 - 69, 30.5 + 40]).round().astype(int)
        for name in ("hung_pot", "stuck_great"):
            a, foot = made[name]
            page.alpha_composite(Image.fromarray(a), tuple(int(v) for v in F - foot))
            if name == "hung_pot":
                page.alpha_composite(cook, tuple(int(v) for v in at - [128, 200]))
        for k, name in enumerate(("hung_pot_empty", "bowl_wood", "bowl_stew", "spoon_down", "sack_potato", "mushroom_heap")):
            page.alpha_composite(Image.fromarray(made[name][0]), (220 + k * 50 + 14 * (k > 0), 262))
        page.resize((1680, 990), Image.NEAREST).convert("RGB").save(sys.argv[sys.argv.index("--look") + 1])


if __name__ == "__main__":
    main()
