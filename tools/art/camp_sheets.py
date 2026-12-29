"""나루터의 새 이야기에 쓰는 자세(불가에 앉은 세 사람, 두 팔을 벌려 막아선 리드)를 PixelLab 에서 내려받은 장으로 게임 시트로 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/camp_sheets.py [--works] [--look <그림>]

줄은 S SE E NE N NW W SW, 칸 256·발 (128, 200) 입니다(주인공의 시트와 같은 규칙). 내려받기는 그림 폴더의 round-2026-12-28-camp/pixellab/pull.sh 이고, 인물의 id 는 그 폴더의 ids.txt 에 있습니다.
앉은 그림은 선 모습보다 크게 뽑히므로 머리의 너비가 같아지게 줄입니다. 엘프의 앉은 그림과, 주먹을 어금니에 대고 인사하는 오크(salute)는 journey_sheets.py 가 묶습니다.
앉아서 하는 일(칼 갈기, 장작 넣기, 칼 건네고 받기)은 WORKS 이고, 그림 폴더의 round-2026-12-29-north/pixellab 에서 받습니다. 앉은 그림(sit)과 자리와 크기가 같아서 그대로 바꿔 끼우면 이어집니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-28-camp/pixellab/raw"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
DIRS = "south south-east east north-east north north-west west south-west".split()
CELL, FOOT = 256, (128, 200)
# (인물, 동작, 뽑은 이름, 줄이는 배수, 못 쓸 방향을 맞은편을 뒤집어 대신하는 줄)
SHEETS = [
    ("hero_bare", "sit", "hero_sit", 0.93, {}),
    ("reed", "sit", "reed_sit", 0.82, {"west": "east", "north-west": "north-east"}),      # 서쪽이 남서쪽과 같게 나옴
    ("priest", "sit", "priest_sit", 0.84, {}),
    ("reed", "stop", "reed_stop", 1.0, {}),
]
NORTH = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/pixellab/raw"
# 앉아서 하는 일. (인물, 동작): 받은 폴더, 뽑은 동작, 자리를 맞출 앉은 그림, 줄이는 배수, {방향: 쓸 장}. 뽑지 않은 줄은 가장 가까운 방향의 그림으로 채웁니다
WORKS = {
    # 무릎에 칼을 얹고 갈기(되풀이): 숫돌이 칼끝까지 밀려갔다가(0~4) 손잡이 쪽으로 돌아옵니다(5~11)
    ("hero_bare", "hone"): ("hero_hone", "hone", "hero_sit", 0.93, {"south": range(1, 13), "south-east": range(1, 13), "south-west": range(1, 13)}),
    # 다 간 칼을 세워 불빛에 비춰 봄(마지막 장에서 멈춤)
    ("hero_bare", "hone_look"): ("hero_hone", "lift", "hero_sit", 0.93, {"south": [1, 2, 3, 4, 6, 8, 12], "south-east": [1, 2, 3, 4, 5, 8, 12], "south-west": [2, 3, 4, 5, 6, 8, 12]}),
    # 칼을 돌려 손잡이를 그림의 오른쪽에 앉은 사람에게 내밂(마지막 장에서 멈춤)
    ("hero_bare", "hone_give"): ("hero_hone", "handover_se", "hero_sit", 0.93, {"south-east": [1, 2, 3, 4, 6, 8, 12]}),
    # 곁의 장작을 집어(0~4) 앞으로 내밀고(5, 6. 6에서 손을 떠남) 바로 앉음(7, 8). 날아가는 장작은 게임이 그립니다
    ("reed", "sit_feed"): ("reed_sit", "feed", "reed_sit", 0.82, {"south-west": [2, 3, 5, 7, 8, 9, 10, 13, 14]}),
    # 그림의 왼쪽으로 손을 뻗고(0~3. 3에서 기다림), 받은 칼을 거두어 무릎에 얹음(4~8)
    ("reed", "sit_take"): ("reed_sit", "take", "reed_sit", 0.82, {"south-west": [1, 2, 3, 5, 9, 10, 11, 12, 14]}),
}
# 손을 떠난 장작을 지우는 네모
RUB = {("reed_sit", "feed", 13): (40, 184, 101, 216), ("reed_sit", "feed", 14): (40, 184, 99, 216)}
# 받아 든 칼의 손잡이가 있는 네모. 금빛 날밑과 붉은 손잡이로 나온 것을 리드의 다른 그림과 같은 쇠와 갈색으로 바꿉니다
HILT = {("reed_sit", "take", k): box for k, box in {9: (60, 95, 92, 136), 10: (60, 108, 100, 146), 11: (62, 118, 104, 153), 12: (62, 118, 110, 158), 14: (64, 124, 110, 158)}.items()}


def clean(image):
    """반투명한 테두리를 없애고 몸에서 떨어진 작은 점을 지웁니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if count > 1:
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
        for i, size in enumerate(sizes, 1):
            if size < 30:
                a[labels == i] = 0
    return a


def shrink(a, by):
    """by 배로 줄이고, 흐려진 가장자리는 또렷하게 자릅니다."""
    if by == 1.0:
        return a
    a = np.array(Image.fromarray(a).convert("RGBa").resize((round(a.shape[1] * by), round(a.shape[0] * by)), Image.LANCZOS).convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    return a


def anchor(root):
    """방향마다 몸통의 가운데(그림의 한가운데에서 잰 x)와, 여덟 방향이 함께 쓰는 땅의 높이. 앉은 사람은 발이 앞으로 나와 있어 발 대신 몸통으로 맞춥니다."""
    spots, lows = {}, []
    for d in DIRS:
        on = clean(Image.open(root / "rotations" / f"{d}.png"))[..., 3] > 0
        rows = np.where(on.any(1))[0]
        top, low = rows[0], rows[-1]
        body = on[top + int((low - top) * 0.35):top + int((low - top) * 0.6)]
        spots[d] = float(np.where(body)[1].mean()) - on.shape[1] / 2
        lows.append(low - on.shape[0] / 2)
    return spots, float(np.median(lows))


def steel(a, box):
    """네모 안의 금빛은 쇠로, 붉은 손잡이는 갈색으로, 붉은 기가 도는 칼날은 옅은 회색으로 바꿉니다."""
    c = a[..., :3].astype(float)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    light, on = c @ (0.30, 0.59, 0.11), a[..., 3] > 0
    x0, y0, x1, y1 = box
    here = np.zeros_like(on)
    here[y0:y1, x0:x1] = True
    parts, _ = ndimage.label(on & (r > 235) & (g > 205) & (b > 180), np.ones((3, 3)))      # 가장 길게 뻗은 밝은 덩어리가 칼날입니다(붕대와 옷깃은 짧음)
    spans = [sum(s.stop - s.start for s in where) for where in ndimage.find_objects(parts)]
    blade = ndimage.binary_dilation(parts == 1 + int(np.argmax(spans)), np.ones((3, 3)), 2) & on & (r > 140) & (b > 0.55 * r)
    gold = here & on & (r > 90) & (g > 0.62 * r) & (b < 0.42 * r)
    grip = here & on & (r > 60) & (g < 0.45 * r)
    for spot, hue, gain in ((blade, (0.97, 0.98, 1.03), 1.0), (gold, (0.95, 0.98, 1.06), 0.72), (grip, (1.55, 0.92, 0.72), 1.25)):
        a[spot, :3] = np.clip(light[spot][:, None] * gain * np.array(hue), 0, 250)
    return a


def work(who, motion, name, clip, seat, by, picks):
    """앉아서 하는 일 하나. 자리는 앉은 그림(seat)에서 정하고, 상태끼리는 그림의 가운데가 같으므로 모든 장에 그대로 씁니다."""
    spots, low = anchor(next((ART / seat).glob("*/rotations")).parent)
    folder = next(f for f in (NORTH / name).glob("*/animations/*") if f.name == clip)
    rows = {}
    for d, picked in picks.items():
        files, rows[d] = sorted((folder / d).glob("*.png")), []
        for k in picked:
            a = clean(Image.open(files[k]))
            if (name, clip, k) in RUB:
                x0, y0, x1, y1 = RUB[name, clip, k]
                a[y0:y1, x0:x1] = 0
            if (name, clip, k) in HILT:
                a = steel(a, HILT[name, clip, k])
            rows[d].append((shrink(a, by), spots[d]))
    sheet, cut = np.zeros((CELL * 8, CELL * max(map(len, rows.values())), 4), np.uint8), 0
    for j, d in enumerate(DIRS):
        near = min(rows, key=lambda one: min((DIRS.index(one) - j) % 8, (j - DIRS.index(one)) % 8))
        for i, (a, spot) in enumerate(rows[near]):
            h, w = a.shape[:2]
            x, y = round(FOOT[0] - spot * by - w / 2), round(FOOT[1] + 4 - low * by - h / 2)
            l, u, r, b = max(x, 0), max(y, 0), min(x + w, CELL), min(y + h, CELL)
            cut += int((a[..., 3] > 0).sum() - (a[u - y:b - y, l - x:r - x, 3] > 0).sum())
            sheet[j * CELL + u:j * CELL + b, i * CELL + l:i * CELL + r] = a[u - y:b - y, l - x:r - x]
    Image.fromarray(sheet).save(OUT / who / f"{motion}.png", optimize=True)
    print(f"{who}/{motion} 장 {len(rows[near])} 뽑은 방향 {list(rows)}" + (f"  칸 밖으로 잘린 점 {cut}" if cut else ""))
    return sheet


def pack(who, motion, name, by, swap):
    root = next((ART / name).glob("*/rotations")).parent
    folder = next((f for f in sorted((root / "animations").glob("*")) if f.name.lower().startswith(motion)), None) if (root / "animations").is_dir() else None
    spots, low = anchor(root)
    rows = []
    for d in DIRS:
        source = swap.get(d, d)
        files = sorted((folder / source).glob("*.png")) if folder and (folder / source).is_dir() else [root / "rotations" / f"{source}.png"]
        rows.append((files, -spots[source] if source != d else spots[source], source != d))
    most = max(len(files) for files, _, _ in rows)
    sheet, cut = np.zeros((CELL * 8, CELL * most, 4), np.uint8), 0
    for j, (files, spot, flip) in enumerate(rows):
        for i, file in enumerate(files):
            a = shrink(clean(Image.open(file)), by)
            if flip:
                a = a[:, ::-1]
            h, w = a.shape[:2]
            x, y = round(FOOT[0] - spot * by - w / 2), round(FOOT[1] + 4 - low * by - h / 2)
            l, u, r, b = max(x, 0), max(y, 0), min(x + w, CELL), min(y + h, CELL)
            cut += int((a[..., 3] > 0).sum() - (a[u - y:b - y, l - x:r - x, 3] > 0).sum())
            sheet[j * CELL + u:j * CELL + b, i * CELL + l:i * CELL + r] = a[u - y:b - y, l - x:r - x]
    Image.fromarray(sheet).save(OUT / who / f"{motion}.png", optimize=True)
    print(f"{who}/{motion} 장 {[len(files) for files, _, _ in rows]}" + (f"  칸 밖으로 잘린 점 {cut}" if cut else ""))
    return sheet


if __name__ == "__main__":
    works = {key: work(*key, *how) for key, how in WORKS.items() if (NORTH / how[0]).is_dir()}
    made = [pack(*row) for row in SHEETS if (ART / row[2]).is_dir()] if "--works" not in sys.argv else []      # --works 는 앉아서 하는 일만
    if "--look" in sys.argv and not made:      # 뽑은 방향의 장을 앉은 그림 뒤에 나란히
        rows = [(who, sheet, DIRS.index(d)) for ((who, motion), sheet) in works.items() for d in WORKS[who, motion][4]]
        out = Image.new("RGB", (CELL * (1 + max(sheet.shape[1] // CELL for _, sheet, _ in rows)), CELL * len(rows)), (96, 112, 84))
        for k, (who, sheet, j) in enumerate(rows):
            for x, page in ((0, Image.open(OUT / who / "sit.png").convert("RGBA").crop((0, 0, CELL, CELL * 8))), (CELL, Image.fromarray(sheet))):
                strip = page.crop((0, j * CELL, page.width, (j + 1) * CELL))
                out.paste(strip, (x, k * CELL), strip)
        out.save(sys.argv[sys.argv.index("--look") + 1])
    elif "--look" in sys.argv:      # 여덟 방향의 첫 장을 선 모습과 나란히
        out = Image.new("RGB", (CELL * 8, CELL * 2 * len(made)), (96, 112, 84))
        for k, (row, sheet) in enumerate(zip(SHEETS, made)):
            idle = Image.open(OUT / row[0] / "idle.png").convert("RGBA")
            for j in range(8):
                for up, page in ((0, idle), (1, Image.fromarray(sheet))):
                    cell = page.crop((0, j * CELL, CELL, (j + 1) * CELL))
                    out.paste(cell, (j * CELL, (k * 2 + up) * CELL), cell)
        out.save(sys.argv[sys.argv.index("--look") + 1])
