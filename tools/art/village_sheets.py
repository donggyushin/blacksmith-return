"""첫 마을의 사람들과, 그 이야기에 쓰는 주인공과 리드의 동작을 PixelLab 에서 내려받은 장으로 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/village_sheets.py [이름[/동작]...] [--look <그림>]

줄은 S SE E NE N NW W SW, 칸 256·발 (128, 200) 입니다(주인공의 시트와 같은 규칙). 내려받기는 그림 폴더의 round-2026-12-29-village/pixellab/pull.sh 이고,
뽑은 이름과 PixelLab 의 id 는 그 폴더의 ids.txt 에 있습니다. 아직 뽑지 않은 줄은 건너뜁니다. --look 은 선 모습과 새 동작의 장을 방향마다 나란히 놓아 보여 줍니다.

자리를 맞추는 방법은 둘입니다. 이미 게임에 있는 사람(LIKE)은 그 사람의 선 그림에 새 그림을 대어 가장 잘 겹치는 자리를 찾습니다. 그래서 무기나 짐이 발 옆에 있어도
서 있다가 동작으로 바뀔 때 몸이 튀지 않습니다. 새 사람은 두 발의 가운데로 맞춥니다.
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage, signal

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-village/pixellab/raw"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
DIRS = "south south-east east north-east north north-west west south-west".split()
CELL, FOOT = 256, (128, 200)
# 리드의 기준 그림은 비스듬히 서 있어 PixelLab 의 방향 이름이 한 칸씩 밀려 있습니다(reed_sheets.py 의 TURN). 게임의 방향: PixelLab 의 방향
TURNED = {DIRS[i]: DIRS[i - 1] for i in range(8)}
# 게임의 (인물, 동작): 뽑은 이름, 뽑은 동작의 첫 낱말, 그 밖의 것
#   like  자리를 맞출 게임의 시트 [인물, 동작]
#   turn  방향 이름을 바로잡는 표
#   pick  방향마다 쓸 장(게임의 방향 이름으로 적음). "all" 은 모든 방향에 같은 장
#   swap  못 쓸 방향을 다른 방향을 뒤집어 대신함 {방향: 가져올 방향}
#   only  이 방향들만 채우고 나머지 줄은 비워 둠
#   alone 몸에 붙은 것만 남김(PixelLab 이 멋대로 그린 불티와 연기를 지움)
#   scale 줄이는 배수
#   at    앉은 사람: 방향마다 걸상의 다리 한가운데가 놓인 자리(뽑은 그림 안의 점). 이 점이 발의 자리에 와서, 돌아앉아도 걸상이 움직이지 않습니다
STOOL = {"south": (128, 205), "south-east": (111, 205), "east": (102, 205), "north-east": (110, 207), "north": (129, 205), "north-west": (144, 207), "west": (154, 205), "south-west": (145, 205)}
SEATED = ["south", "south-east", "south-west"]
SHEETS = {
    # 칼집째로 손목 치기. 여덟 장: 들어 올리기 셋(0~2), 치기(3), 친 뒤(4, 5), 거두기(6, 7)
    ("reed", "strike"): {"from": "reed_strike", "clip": "strike", "like": ("reed", "idle"), "turn": TURNED, "pick": {
        "south-east": [3, 4, 6, 7, 8, 9, 12, 14], "east": [1, 2, 3, 4, 5, 6, 10, 14], "north-east": [2, 3, 4, 5, 6, 7, 10, 14], "north": [2, 3, 4, 5, 6, 7, 10, 14],
        "north-west": [2, 3, 5, 7, 8, 9, 12, 14], "west": [2, 3, 5, 6, 7, 9, 11, 14], "south-west": [2, 3, 4, 5, 6, 7, 10, 13], "south": [1, 2, 3, 4, 5, 6, 10, 13]}},
    # 칼 꾸러미를 안고 걷기. 방향마다 두 걸음(한 바퀴)이고, 이음매가 고운 자리는 그림 폴더의 pixellab/loop.py 로 찾았습니다
    ("hero_bare", "carry"): {"from": "hero_carry", "clip": "walk", "like": ("hero_bare", "idle"), "pick": {
        "south": range(2, 11), "south-east": range(2, 14), "east": range(4, 15), "north-east": range(7, 16), "north": range(1, 12), "north-west": range(1, 14),
        "west": range(1, 14), "south-west": range(3, 13)}},
    # 큰 망치로 모루 치기. 열한 장: 0 준비, 1~3 들어 올리기, 4 머리 위에서 기다리기, 5 내려오기, 6 치는 장, 7~8 튀어 오르기, 9~10 거두기.
    # 서쪽을 보는 그림이 가장 좋아 동쪽은 그것을 뒤집고, 모루 옆에 서는 두 방향만 씁니다. 치는 순간의 불티는 몸에서 떨어져 있어 지우고, 불티는 게임이 날립니다
    ("hero_bare", "hammer"): {"from": "hero_hammer", "clip": "hammer", "like": ("hero_bare", "idle"), "alone": True, "swap": {"east": "west"}, "only": ["west", "east"],
        "pick": {"west": [0, 1, 2, 3, 5, 6, 7, 8, 10, 12, 14]}},
    # 마을 사람들. 서 있기(idle)와 걷기(walk), 막내는 뛰기(run). 모두 여덟 장이 한 바퀴입니다
    ("smith", "idle"): {"from": "smith", "clip": "idle"},
    ("smith", "walk"): {"from": "smith", "clip": "walk"},
    ("innkeeper", "idle"): {"from": "innkeeper", "clip": "idle"},
    ("innkeeper", "walk"): {"from": "innkeeper", "clip": "walk", "swap": {"north-east": "north-west"}},      # 북동쪽은 없던 지팡이를 짚고 있음
    ("granny", "idle"): {"from": "granny", "clip": "idle"},
    ("granny", "walk"): {"from": "granny", "clip": "walk"},
    ("kid", "idle"): {"from": "kid", "clip": "idle"},
    ("kid", "run"): {"from": "kid", "clip": "run"},
    **{(who, motion): {"from": who, "clip": motion} for who in ("baker", "herbalist", "merchant", "villager_a", "villager_b", "smith_apron", "kid_horse") for motion in ("idle", "walk")},
    # 대장장이의 연기. 걸상은 그림 안에 있습니다. 깎기(carve)와 닦기(wipe)는 되풀이하고, 나머지는 마지막 장에서 멈춰 둡니다
    ("smith", "carve"): {"from": "smith_sit", "clip": "carve", "at": STOOL, "swap": {"south-west": "south-east"}, "only": SEATED},
    ("smith", "stop"): {"from": "smith_sit", "clip": "stop", "at": STOOL, "swap": {"south-west": "south-east"}, "only": SEATED},      # 깎던 손을 멈추고 고개를 듦
    ("smith", "wipe"): {"from": "smith_wipe", "clip": "wipe", "at": STOOL, "swap": {"south-west": "south-east"}, "only": SEATED},      # 망치를 닦음
    ("smith", "sit"): {"from": "smith_wipe", "at": STOOL},      # 앉은 모습 한 장. 뒤로 돌면 망치가 가려집니다
    ("smith", "hang"): {"from": "smith_sword", "clip": "hang", "like": ("smith", "idle"), "only": ["north"]},      # 벽에 걸기. 칼은 6~8장에 걸리고 9장부터 빈손
    ("smith", "look"): {"from": "smith_sword", "clip": "look", "like": ("smith", "idle")},      # 칼을 두 손에 들고 들여다봄
    ("smith", "hands"): {"from": "smith_hands", "clip": "hands", "like": ("smith", "idle")},      # 제 두 손을 내려다봄
    ("smith_apron", "tap"): {"from": "smith_tap", "clip": "tap", "like": ("smith_apron", "idle"), "only": ["east", "west"]},      # 작은 망치로 한 번 짚기
    ("smith_apron", "forge"): {"from": "smith_tap", "clip": "forge", "like": ("smith_apron", "idle"), "only": ["north"]},      # 집게를 화덕에 넣음
    ("smith_apron", "give"): {"from": "smith_give", "clip": "give", "like": ("smith_apron", "idle")},      # 칼을 두 손으로 건넴
    # 리드의 연기
    ("reed", "give"): {"from": "reed_idle", "clip": "give", "like": ("reed", "idle"), "turn": TURNED},      # 외투에서 나무 말을 꺼내 내밂
    ("reed", "unbelt"): {"from": "reed_idle", "clip": "unbelt", "like": ("reed", "idle"), "turn": TURNED, "only": ["north"]},      # 허리의 칼을 풀어 벽에 거는 높이까지 듦
    ("reed", "write"): {"from": "reed_write", "clip": "write", "like": ("reed", "idle"), "turn": TURNED},      # 장부에 줄을 그음
    ("reed_bare", "pedal"): {"from": "reed_bare", "clip": "pedal", "like": ("reed", "idle"), "turn": TURNED},      # 풀무 밟기
    # 주인공의 연기
    ("hero_bare", "brush"): {"from": "hero_bare_state", "clip": "brush", "like": ("hero_bare", "idle"), "alone": True, "only": ["west", "east"]},      # 모루의 먼지를 쓸어 봄
    ("hero_bare", "offer"): {"from": "hero_offer", "clip": "offer", "like": ("hero_bare", "idle")},      # 칼을 두 손으로 내밂
    ("hero_bare", "stagger"): {"from": "hero_hammer", "clip": "stagger", "like": ("hero_bare", "idle"), "only": ["west", "east"]},      # 큰 망치를 받다가 휘청
    ("reed", "bow"): {"from": "reed_idle", "clip": "bow", "like": ("reed", "idle"), "turn": TURNED},      # 고개를 깊이 숙임
    # 꿈속의 그림자(scripts/world/inn.gd). 북동쪽을 보는 줄만 씁니다
    ("smith_apron", "dream"): {"from": "smith_tap", "clip": "strike", "like": ("smith_apron", "idle"), "only": ["north-east"]},      # 큰 망치질. 여섯째 장에서 닿음
    ("kid_sit", "swing"): {"from": "kid_sit", "clip": "swing", "at": {"north": (80, 144), "north-east": (80, 144), "north-west": (88, 144)}, "only": ["north-east"]},      # 걸상에 앉아 다리를 흔듦
    # 마을 사람들의 연기
    ("granny", "clasp"): {"from": "granny", "clip": "clasp", "like": ("granny", "idle")},      # 두 손으로 상대의 손을 잡음
    ("kid_horse", "play"): {"from": "kid_horse", "clip": "play"},      # 나무 말을 달리게 함
    ("kid_horse", "run"): {"from": "kid_horse", "clip": "run"},      # 나무 말을 안고 뜀
    ("innkeeper", "hide"): {"from": "innkeeper_hide", "clip": "hide", "like": ("innkeeper", "idle")},      # 등 뒤에 주전자를 숨김
    ("innkeeper", "offer"): {"from": "innkeeper_offer", "clip": "offer", "like": ("innkeeper", "idle")},      # 주전자를 내밂
    ("innkeeper", "bang"): {"from": "innkeeper_lid", "clip": "bang", "like": ("innkeeper", "idle"), "swap": {"south-west": "south-east"}},      # 냄비 뚜껑을 숟가락으로 두드림
    # 막내를 한 팔로 안고 집으로 들어가는 빵집 주인
    ("baker_kid", "idle"): {"from": "baker_kid", "clip": "idle", "like": ("baker", "idle")},
    ("baker_kid", "walk"): {"from": "baker_kid", "clip": "walk", "like": ("baker", "idle")},
    # 셋째 날 아침, 고칠 것을 등 뒤에 숨기고 줄 선 이웃들. 빵집 주인은 쇠판, 장수는 저울, 마을 사람(villager_b)은 냄비입니다
    ("baker", "hide"): {"from": "baker_hide", "clip": "hide", "like": ("baker", "idle")},
    ("merchant", "hide"): {"from": "merchant_hide2", "clip": "hide", "like": ("merchant", "idle")},      # 처음 뽑은 merchant_hide 는 콧수염이 없어져 버림
    ("villager_b", "hide"): {"from": "villager_hide", "clip": "hide", "like": ("villager_b", "idle")},
    ("smith_apron", "big"): {"from": "smith_big", "clip": "big", "like": ("smith_apron", "idle")},      # 큰 망치를 두 손에 들고 내밂
    # 칼을 걸이에 걸어 둔 동안의 리드
    ("reed_bare", "idle"): {"from": "reed_bare", "clip": "idle", "like": ("reed", "idle"), "turn": TURNED},
    ("reed_bare", "walk"): {"from": "reed_bare", "clip": "walk", "like": ("reed", "idle"), "turn": TURNED},
}


# 옷빛만 바꾼 다른 사람 {이름: (본디 사람, [(빛깔의 각도 범위, 짙기 범위, 밝기 범위, 칸 안의 높이 범위, 곱할 값), ...])}. 여럿이 함께 나오는 자리에서 같은 사람이 둘로 보이지 않게 합니다
TINTED = {
    "villager_c": ("villager_b", [
        ((0, 360), (0, 0.45), (0.55, 1), (76, 170), (0.60, 0.72, 0.80)),            # 셔츠: 바랜 푸른빛
        ((22, 56), (0.58, 1), (0.55, 1), (0, 80), (0.66, 0.56, 0.50)),              # 밀짚모자: 짙은 밤빛(살빛은 이보다 옅어 그대로 남음)
        ((0, 26), (0.45, 1), (0, 0.62), (118, 256), (0.72, 0.98, 0.86))]),          # 바지와 장화: 풀빛
}


def tint(page, rules):
    out, on = page.copy(), page[..., 3] > 0
    c = page[..., :3].astype(float) / 255
    high, low = c.max(-1), c.min(-1)
    wide = np.where(high > low, high - low, 1)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    hue = np.where(high == low, 0, np.where(high == r, (g - b) / wide % 6, np.where(high == g, (b - r) / wide + 2, (r - g) / wide + 4)) * 60)
    deep = np.where(high > 0, (high - low) / np.maximum(high, 1e-6), 0)
    tall = np.broadcast_to(np.arange(page.shape[0])[:, None] % CELL, on.shape)
    for hues, deeps, lights, talls, by in rules:
        spot = on & (hue >= hues[0]) & (hue <= hues[1]) & (deep >= deeps[0]) & (deep < deeps[1]) & (high >= lights[0]) & (high <= lights[1]) & (tall >= talls[0]) & (tall < talls[1])
        out[spot, :3] = np.clip(page[spot, :3] * np.array(by), 0, 255)
    return out


def clean(image, alone=False):
    """반투명한 테두리를 없애고 몸에서 떨어진 작은 점을 지웁니다. alone 이면 가장 큰 덩어리만 남깁니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if count > 1:
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
        for i, size in enumerate(sizes, 1):
            if size < (sizes.max() if alone else 14):
                a[labels == i] = 0
    a[a[..., 3] == 0] = 0
    return a


def shrink(a, by):
    """by 배로 줄이고, 흐려진 가장자리는 또렷하게 자릅니다."""
    if by == 1.0:
        return a
    a = np.array(Image.fromarray(a).convert("RGBa").resize((round(a.shape[1] * by), round(a.shape[0] * by)), Image.LANCZOS).convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    return a


def feet(images):
    """방향마다 두 발의 가운데를 칸의 발 자리에 놓을 왼쪽 위의 자리. 발의 높이는 여덟 방향의 가운데 값을 함께 써서 돌아설 때 오르내리지 않습니다."""
    spots, lows = {}, []
    for d, a in images.items():
        on = a[..., 3] > 0
        wide = on.sum(1)
        low = int(max(y for y in np.where(on.any(1))[0] if wide[y] >= 10))
        xs = np.where(on[low - 9:low + 1].any(0))[0]
        spots[d] = (xs.min() + xs.max()) / 2
        lows.append(low)
    low = float(np.median(lows))
    return {d: (round(FOOT[0] - x), round(FOOT[1] + 4 - low)) for d, x in spots.items()}


def onto(stand, a):
    """이미 있는 선 그림(칸 하나)에 새 그림을 대어, 빛깔이 가장 잘 겹치는 왼쪽 위의 자리."""
    best = np.zeros((CELL + a.shape[0] - 1, CELL + a.shape[1] - 1))
    for k in range(4):
        one, two = stand[..., k].astype(float) / 255 * (stand[..., 3] > 0), a[..., k].astype(float) / 255 * (a[..., 3] > 0)
        best = best + signal.fftconvolve(one, two[::-1, ::-1], mode="full") * (2.0 if k == 3 else 1.0)
    y, x = np.unravel_index(int(np.argmax(best)), best.shape)
    return int(x - a.shape[1] + 1), int(y - a.shape[0] + 1)


def opened(f, patch):
    """장 하나. patch 가 (x0, y0, x1, y1, 다른 장의 번호)이면 그 네모를 같은 방향의 다른 장에서 옮겨 와, 이 장에만 있는 것(몸에 겹친 채 날아가는 약병)을 지웁니다."""
    image = Image.open(f).convert("RGBA")
    if patch:
        image.paste(Image.open(f.with_name(f"frame_{patch[4]:03d}.png")).convert("RGBA").crop(patch[:4]), patch[:2])
    return image


def root_of(name):
    return next((ART / name).glob("*/rotations")).parent


def folders_of(root, clip):
    """뽑은 동작의 {방향: 폴더}. PixelLab 이 이름 뒤에 번호를 붙이므로 첫 낱말로 찾습니다. 끝 그림을 정해 방향마다 따로 뽑은 것은 폴더도 따로입니다."""
    out = {}
    for folder in sorted((root / "animations").glob("*")) if (root / "animations").is_dir() else []:
        if re.split(r"[-_ ]", folder.name.lower())[0] == clip:
            for one in folder.iterdir():
                if one.is_dir() and one.name in DIRS:
                    out[one.name] = one
    return out


def pack(who, motion, how):
    root = root_of(how["from"])
    clips = folders_of(root, how["clip"]) if how.get("clip") else {}
    if how.get("clip") and not clips:
        print(f"{who}/{motion} 아직 뽑지 않음")
        return None
    by, turn, swap = how.get("scale", 1.0), how.get("turn", {}), how.get("swap", {})
    stands = {d: shrink(clean(Image.open(root / "rotations" / f"{turn.get(d, d)}.png")), by) for d in DIRS}
    if "at" in how:
        spots = {d: (FOOT[0] - round(x * by), FOOT[1] - round(y * by)) for d, (x, y) in how["at"].items()}
    elif "like" in how:
        page = np.array(Image.open(OUT / how["like"][0] / f"{how['like'][1]}.png").convert("RGBA"))
        spots = {d: onto(page[j * CELL:(j + 1) * CELL, :CELL], stands[d]) for j, d in enumerate(DIRS)}
    else:
        spots = feet(stands)
    rows = []
    for d in DIRS:
        source = swap.get(d, d)
        folder = clips.get(turn.get(source, source))
        files = sorted(folder.glob("*.png")) if folder and d in how.get("only", DIRS) else []
        picks = how.get("pick", {}).get(source, how.get("pick", {}).get("all"))
        rows.append(([files[k] for k in picks] if files and picks else files, source))
    most = max(1, max(len(files) for files, _ in rows))
    sheet, cut = np.zeros((CELL * 8, CELL * most, 4), np.uint8), 0
    for j, (d, (files, source)) in enumerate(zip(DIRS, rows)):
        patch = {k: box for (one, k), box in how.get("patch", {}).items() if one == source}
        pages = [shrink(clean(opened(f, patch.get(int(f.stem[-3:]))), how.get("alone", False)), by) for f in files] or ([] if "only" in how else [stands[d]] * most)
        x0, y0 = spots.get(source, (0, 0))
        high, wide = stands[source].shape[:2]
        for i, a in enumerate(pages):
            h, w = a.shape[:2]
            x, y = x0 - (w - wide) // 2, y0 - (h - high) // 2      # 동작의 장은 선 그림보다 여백이 넓을 때가 있고, 가운데가 같습니다
            if files and source != d:      # 맞은편을 뒤집음: 발의 자리를 가운데에 두고 뒤집습니다
                a, x = a[:, ::-1], 2 * FOOT[0] - x - w
            l, u, r, b = max(x, 0), max(y, 0), min(x + w, CELL), min(y + h, CELL)
            cut += int((a[..., 3] > 0).sum() - (a[u - y:b - y, l - x:r - x, 3] > 0).sum())
            sheet[j * CELL + u:j * CELL + b, i * CELL + l:i * CELL + r] = a[u - y:b - y, l - x:r - x]
    (OUT / who).mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(OUT / who / f"{motion}.png", optimize=True)
    print(f"{who}/{motion} {sheet.shape[1]}x{sheet.shape[0]} 장 {[len(files) for files, _ in rows]}" + (f"  칸 밖으로 잘린 점 {cut}" if cut else ""))
    return sheet


if __name__ == "__main__":
    look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
    given = [a for a in sys.argv[1:] if not a.startswith("--") and a != look]
    made = []
    for (who, motion), how in SHEETS.items():
        if (not given or who in given or f"{who}/{motion}" in given) and (ART / how["from"]).is_dir():
            sheet = pack(who, motion, how)
            if sheet is not None:
                made.append((who, motion, sheet))
    for who, (plain, rules) in TINTED.items():
        if not given or who in given:
            (OUT / who).mkdir(parents=True, exist_ok=True)
            for motion in ("idle", "walk"):
                sheet = tint(np.array(Image.open(OUT / plain / f"{motion}.png").convert("RGBA")), rules)
                Image.fromarray(sheet).save(OUT / who / f"{motion}.png", optimize=True)
                made.append((who, motion, sheet))
    if look and made:
        most = max(s.shape[1] for _, _, s in made) // CELL + 1
        out = Image.new("RGB", (CELL * most, CELL * 8 * len(made)), (96, 112, 84))
        for k, (who, motion, sheet) in enumerate(made):
            stand = OUT / who / "idle.png"
            if stand.is_file():
                first = Image.open(stand).convert("RGBA").crop((0, 0, CELL, CELL * 8))
                out.paste(first, (0, k * CELL * 8), first)
            page = Image.fromarray(sheet)
            out.paste(page, (CELL, k * CELL * 8), page)
        out.save(look)
