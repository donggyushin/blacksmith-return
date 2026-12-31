"""북쪽 길 셋째 날 밤의 얼어붙은 갑옷들의 장을 게임 시트로 묶습니다.
  uv run -q --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python -I tools/art/armour_sheets.py [이름[/동작]...]
  적지 않으면 모두. armour_shield, armour_spear, armour_bow, armour_chief.

- 줄은 S SE E NE N NW W SW 여덟이고 뒤집지 않습니다. 방패, 창, 활을 드는 손이 정해져 있습니다.
- 발은 PixelLab 의 칸(256)의 (128,212), 대장은 (128,200) 이 땅에 닿는 자리입니다(armour.gd 의 FOOT). 창 찌르기처럼 멀리 뻗는 동작은 칸을 사방으로 똑같이 넓힙니다
  (figure.gd 의 CELLS 에 "<이름>/<동작>" 으로 적음. 아래 CELL 과 같아야 합니다).
- 원본은 그림 폴더의 round-2026-12-29-north/pixellab/raw/ 이고, 작은 칸에서 뽑은 것은 옮긴 만큼이 src3/<폴더>/shift.json 에 있습니다.
- 투구 속의 푸른빛은 장마다 희게 바래기도 해서, 투구의 틈을 따라가며 같은 푸른색으로 다시 칠합니다. 틈의 자리는 glow.json 에 적어 게임이 그 위에 빛을 얹습니다.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/pixellab"
RAW, SRC = ART / "raw", ART / "src3"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
WAYS = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
S, SE, E, NE, N, NW, W, SW = WAYS
FOOT = {"armour_shield": (128, 212), "armour_spear": (128, 212), "armour_bow": (128, 212), "armour_chief": (128, 200)}
CELL = {"armour_shield": 272, "armour_spear": 256, "armour_spear/thrust": 336, "armour_bow": 256, "armour_chief": 256}
EVEN = lambda *picks: {way: list(picks) for way in WAYS}

# 동작마다 [원본의 자리, 옮긴 만큼이 적힌 폴더, 방향마다 쓸 장]. 원본의 자리의 %s 는 방향입니다.
# 치는 동작은 쳐들기, 치는 순간, 거두기의 차례이고 저마다의 장 수는 armour.gd 의 ACTS 와 같아야 합니다.
MOTIONS = {
    "armour_shield": {
        "still": ["armour_shield/Idle/rotations", None, EVEN(0)],
        "walk": ["armour_shield/Idle/animations/walk/%s", None, EVEN(*range(8))],
        # 쳐들기 5, 치기 3, 거두기 4
        "strike": ["armour_shield/Idle/animations/strike/%s", None, {
            S: [1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 14, 15], SE: [1, 2, 3, 4, 4, 5, 6, 7, 9, 12, 14, 15], E: [1, 2, 3, 4, 7, 9, 10, 11, 12, 14, 15, 16],
            NE: [1, 2, 3, 4, 6, 7, 8, 9, 10, 13, 15, 16], N: [1, 2, 3, 5, 8, 10, 11, 12, 13, 14, 15, 16], NW: [1, 2, 3, 4, 6, 7, 8, 9, 10, 13, 14, 15],
            W: [1, 2, 3, 4, 8, 9, 10, 11, 12, 14, 15, 16], SW: [1, 2, 3, 4, 7, 9, 10, 11, 12, 14, 15, 16]}],
        # 당기기 3, 밀치기 3, 거두기 2. 남쪽의 3 에는 방패에 흰 줄이 덮여 있어 쓰지 않습니다
        "bash": ["shield_bash_%s", "shield_bash", {
            S: [1, 2, 2, 4, 5, 6, 7, 8], SE: [1, 2, 3, 4, 5, 6, 7, 8], E: [1, 2, 2, 3, 4, 5, 7, 8], NE: [1, 2, 3, 4, 5, 6, 7, 8],
            N: [1, 1, 2, 3, 4, 5, 7, 8], NW: [1, 2, 3, 4, 5, 6, 7, 8], W: [1, 2, 3, 4, 5, 6, 7, 8], SW: [1, 2, 3, 4, 5, 6, 7, 8]}],
        "fall": ["shield_fall_%s", "shield_fall", EVEN(*range(1, 9))],
        "warm": ["shield_warm_%s", "shield_fall", EVEN(*range(1, 9))],
    },
    "armour_spear": {
        "still": ["armour_spear/Idle/rotations", None, EVEN(0)],
        "walk": ["armour_spear/Idle/animations/walk/%s", None, EVEN(*range(8))],
        # 겨누기 4, 찌르기 3, 거두기 4
        "thrust": ["spear_thrust_%s", "spear_thrust", {
            S: [1, 2, 3, 5, 7, 8, 9, 12, 13, 14, 15], SE: [1, 2, 3, 4, 6, 7, 8, 11, 13, 14, 15], E: [1, 2, 4, 5, 6, 7, 8, 11, 13, 14, 15],
            NE: [1, 2, 4, 6, 8, 9, 10, 12, 13, 14, 15], N: [2, 3, 5, 6, 7, 8, 9, 11, 13, 14, 15], NW: [1, 2, 4, 6, 7, 8, 9, 11, 12, 13, 14],
            W: [1, 2, 4, 6, 8, 9, 10, 12, 13, 14, 15], SW: [1, 2, 4, 5, 7, 8, 9, 12, 13, 14, 15]}],
        "fall": ["spear_fall_%s", "spear_fall", EVEN(*range(1, 9))],
        "warm": ["spear_warm_%s", "spear_fall", EVEN(*range(1, 9))],
    },
    "armour_bow": {
        "still": ["armour_bow/Idle/rotations", None, EVEN(0)],
        "walk": ["armour_bow/Idle/animations/walk/%s", None, EVEN(*range(8))],
        # 당기기 5, 놓기 2, 내리기 2. 날아가는 화살이 그려진 장은 쓰지 않습니다. 화살은 게임이 날립니다
        "shoot": ["bow_shoot_%s", "bow_shoot", {
            S: [1, 2, 4, 5, 7, 11, 11, 12, 0], SE: [1, 2, 3, 5, 8, 10, 11, 12, 0], E: [2, 3, 4, 6, 8, 10, 11, 12, 0], NE: [2, 3, 4, 6, 8, 10, 11, 12, 0],
            N: [2, 3, 4, 6, 8, 10, 11, 12, 0], NW: [1, 2, 3, 5, 8, 10, 11, 12, 0], W: [1, 2, 3, 5, 8, 10, 11, 12, 0], SW: [1, 2, 3, 5, 8, 10, 11, 12, 0]}],
        "fall": ["bow_fall_%s", "bow_fall", EVEN(*range(1, 9))],
        "warm": ["bow_warm_%s", "bow_fall", EVEN(*range(1, 9))],
    },
}
# 따로 다시 뽑은 방향의 자리
ELSE = {("armour_spear", "walk", E): "armour_spear/Idle/animations/walkeast/%s"}
# 서 있는 그림(칸 256)에서 투구의 틈이 보이는 네모 [왼쪽, 위, 오른쪽, 아래]. 적지 않은 방향은 등이 보이거나 틈이 두세 점뿐이라 빛이 없습니다.
VISOR = {
    "armour_shield": {S: (115, 62, 143, 85), SE: (125, 62, 146, 86), E: (136, 62, 153, 81), W: (111, 63, 130, 83), SW: (112, 63, 134, 86)},
    "armour_spear": {S: (115, 60, 143, 84), SE: (126, 61, 147, 85), E: (144, 63, 151, 76), W: (106, 60, 121, 79), SW: (112, 62, 134, 85)},
    "armour_bow": {S: (115, 58, 143, 80), SE: (128, 60, 146, 81), E: (137, 62, 150, 78), NW: (110, 60, 122, 76), W: (112, 62, 130, 81), SW: (115, 59, 136, 79)},
}
MARGIN = 7                      # 투구의 틈을 찾을 때 함께 보는 둘레
# 스스로 찾지 못해 눈으로 보고 적은 자리. (이름, 동작, 방향): {원본의 장: 칸 256 에서 틈의 가운데(뒤에 너비와 높이를 더 적을 수 있음) 또는 None(가려져 보이지 않음)}
HELD = {
    ("armour_shield", "strike", SE): {3: None, 4: None}, ("armour_shield", "strike", E): {5: None, 6: None, 7: None, 8: None},      # 쳐든 팔이 얼굴을 가림
    ("armour_shield", "warm", E): {3: (158, 86)}, ("armour_shield", "warm", SE): {3: (155, 97)},
    ("armour_spear", "walk", SE): {4: (137, 68), 5: (139, 69), 6: (139, 72), 7: (138, 70)},
    ("armour_spear", "walk", E): {0: (143, 66), 1: (146, 68), 2: (143, 68), 3: (142, 67)},
    ("armour_spear", "warm", E): {3: (145, 87, 15, 19)}, ("armour_spear", "thrust", SE): {6: (175, 115)},
}
# 방패를 돌리는 순간 앞면이 회색으로 바랜 장. 테 안쪽의 네모(칸 256)를 다른 장과 같은 남색으로 다시 칠합니다.
PALE = {("armour_shield", "bash", SE): {
    1: [(131, 91), (155, 82), (178, 92), (173, 119), (155, 154), (137, 122)], 2: [(131, 91), (152, 83), (177, 91), (171, 119), (152, 153), (135, 122)],
    3: [(132, 92), (157, 83), (180, 92), (174, 121), (157, 155), (139, 124)]}}
TELL = "--tell" in sys.argv
GLOW = np.array([(10, 58, 82), (24, 128, 156), (70, 200, 220), (168, 240, 246), (232, 254, 255)], float)      # 어두운 데서 밝은 데로


def clean(image: Image.Image, least: int) -> np.ndarray:
    """반투명한 테두리를 없애고, 몸에서 떨어진 작은 조각(least 점보다 작은 것)을 지웁니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if count > 1:
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
        for i, size in enumerate(sizes, 1):
            if size < least:
                a[labels == i] = 0
    return a


def place(a: np.ndarray, shift: tuple[int, int], foot: tuple[int, int], cell: int) -> np.ndarray:
    """본디 칸(256)의 foot 이 새 칸의 발 자리에 오게 놓습니다. shift 는 원본을 뽑을 때 옮긴 만큼입니다."""
    pad = (cell - 256) // 2
    dx, dy = pad - shift[0], pad - shift[1]
    out = np.zeros((cell, cell, 4), np.uint8)
    ys, xs = np.where(a[..., 3] > 0)
    if not len(ys):
        return out
    keep = (ys + dy >= 0) & (ys + dy < cell) & (xs + dx >= 0) & (xs + dx < cell)
    if (~keep).any():
        print(f"  칸을 넘음 {(~keep).sum()}점: 왼 {xs.min() + dx} 위 {ys.min() + dy} 오른 {xs.max() + dx - cell + 1} 아래 {ys.max() + dy - cell + 1}")
    out[ys[keep] + dy, xs[keep] + dx] = a[ys[keep], xs[keep]]
    return out


# --- 투구 속의 푸른빛 ---

def grey(a: np.ndarray) -> np.ndarray:
    """맞대어 볼 그림. 빈 자리는 중간 밝기로 두어 윤곽이 덜 끼어들게 합니다."""
    g = cv2.cvtColor(a[..., :3], cv2.COLOR_RGB2GRAY).astype(np.float32)
    return np.where(a[..., 3] > 0, g, 96.0).astype(np.float32)


def follow(known: list[np.ndarray], at: tuple[int, int, int, int], now: np.ndarray, reach: tuple[int, int]) -> tuple[tuple[int, int, int, int], float]:
    """투구의 틈이 at 의 둘레 reach(가로, 세로) 안에서 어디로 갔는지. known 은 앞에서 본 투구의 조각들입니다. [새 네모, 닮은 정도]"""
    l, t, r, b = at
    size = now.shape[0]
    pl, pt = l - MARGIN, t - MARGIN
    wide, high = r - l + 2 * MARGIN, b - t + 2 * MARGIN
    field = np.pad(grey(now), size // 2, constant_values=96.0)      # 칸의 가장자리에서도 찾습니다
    stripes = np.pad(teeth(now, (0, 0, size, size)).astype(np.float32), size // 2)
    ox, oy = pl + size // 2, pt + size // 2
    part = field[oy - reach[1]:oy + high + reach[1], ox - reach[0]:ox + wide + reach[0]]
    best = None
    for patch in known:
        score = cv2.matchTemplate(part, patch, cv2.TM_CCOEFF_NORMED)
        best = score if best is None else np.maximum(best, score)
    # 틈에는 밝은 살이 촘촘히 서 있습니다. 그만큼을 닮은 정도에 보탭니다
    dense = cv2.boxFilter(stripes, -1, (r - l, b - t), normalize=True)
    cy, cx = oy + high // 2, ox + wide // 2
    best = best + 0.55 * dense[cy - reach[1]:cy + reach[1] + 1, cx - reach[0]:cx + reach[0] + 1]
    ys, xs = np.mgrid[-reach[1]:reach[1] + 1, -reach[0]:reach[0] + 1]
    best = best - 0.0035 * np.hypot(xs, ys)      # 가까운 자리를 조금 더 믿습니다
    y, x = np.unravel_index(int(np.argmax(best)), best.shape)
    dx, dy = int(x) - reach[0], int(y) - reach[1]
    return (l + dx, t + dy, r + dx, b + dy), float(best[y, x])


def around(a: np.ndarray, at: tuple[int, int, int, int]) -> np.ndarray:
    """투구의 틈과 그 둘레의 조각."""
    size = a.shape[0]
    field = np.pad(grey(a), size // 2, constant_values=96.0)
    l, t, r, b = (v + size // 2 for v in at)
    return field[t - MARGIN:b + MARGIN, l - MARGIN:r + MARGIN]


def teeth(a: np.ndarray, box: tuple[int, int, int, int]) -> np.ndarray:
    """네모 안에서 빛나야 할 점: 어두운 틈 사이에 세로로 선 밝은 살(얼음)과, 이미 푸른 점."""
    l, t, r, b = box
    size = a.shape[0]
    l, t, r, b = max(l, 0), max(t, 0), min(r, size), min(b, size)
    mask = np.zeros(a.shape[:2], bool)
    part = a[t:b, l:r].astype(int)
    if part.size == 0:
        return mask
    v = part[..., :3].max(-1)
    cyan = (part[..., 2] - part[..., 0] > 38) & (part[..., 1] - part[..., 0] > 26) & (v > 70)
    dark = v < 62
    # 좌우 4점 안에 어두운 틈이 둘 다 있는 밝은 점만. 투구의 쇠는 넓어서 걸리지 않습니다
    near_l = np.zeros_like(dark)
    near_r = np.zeros_like(dark)
    for k in range(1, 6):
        near_l[:, k:] |= dark[:, :-k]
        near_r[:, :-k] |= dark[:, k:]
    stripe = (v > 96) & near_l & near_r
    warm = part[..., 0] > part[..., 2] + 8      # 활대와 가죽
    got = (cyan | stripe) & (part[..., 3] > 0) & ~warm
    labels, count = ndimage.label(got, np.ones((3, 3)))
    for i in range(1, count + 1):
        ys, xs = np.where(labels == i)
        if len(ys) < 3 or (xs.max() - xs.min() > 12 and ys.max() - ys.min() < 3):      # 가로로 긴 것은 투구의 모서리
            got[labels == i] = False
    mask[t:b, l:r] = got
    return mask


def lit(a: np.ndarray, mask: np.ndarray) -> np.ndarray:
    """mask 의 점을 밝기는 그대로 두고 푸른빛으로 칠합니다."""
    if not mask.any():
        return a
    out = a.copy()
    v = a[mask][:, :3].max(-1).astype(float)
    x = np.clip((v - 60.0) / 195.0, 0, 1) * (len(GLOW) - 1)
    low = np.clip(np.floor(x).astype(int), 0, len(GLOW) - 2)
    out[mask, :3] = (GLOW[low] + (GLOW[low + 1] - GLOW[low]) * (x - low)[:, None]).round()
    return out


def navy(a: np.ndarray, corners: list[tuple[int, int]], pad: int) -> np.ndarray:
    """바랜 방패의 앞면을 남색으로. 흰 왕관은 조금 누그러뜨리고 검은 윤곽은 그대로 둡니다."""
    board = Image.new("1", (a.shape[1], a.shape[0]))
    ImageDraw.Draw(board).polygon([(x + pad, y + pad) for x, y in corners], fill=1)
    v = a[..., :3].max(-1).astype(float)
    inside = np.array(board) & (a[..., 3] > 0)
    out = a.copy()
    face = inside & (v > 78) & (v < 214)
    x = np.clip((v[face] - 96) / 90, 0, 1)[:, None]
    out[face, :3] = (np.array([38, 45, 71]) * (1 - x) + np.array([70, 80, 116]) * x).round()
    out[inside & (v >= 214), :3] = (212, 214, 219)
    return out


# --- 묶기 ---

def source(name: str, motion: str, way: str, index: int) -> Path:
    where = ELSE.get((name, motion, way), MOTIONS[name][motion][0])
    if motion == "still":
        return RAW / where / f"{way}.png"
    return RAW / (where % way) / f"frame_{index:03d}.png"


def build(name: str, motion: str) -> list[list]:
    _, moved, picks = MOTIONS[name][motion]
    cell = CELL.get(f"{name}/{motion}", CELL[name])
    pad = (cell - 256) // 2
    shift = json.loads((SRC / moved / "shift.json").read_text()) if moved else {}
    rows, glow = [], []
    for way in WAYS:
        by = tuple(shift.get(way, (0, 0)))
        load = lambda i: place(clean(Image.open(source(name, motion, way, i)), 200 if motion == "shoot" else 14), by, FOOT[name], cell)
        box = VISOR.get(name, {}).get(way)
        pale = PALE.get((name, motion, way), {})
        if pale:
            plain = load
            load = lambda i: navy(plain(i), pale[i], pad) if i in pale else plain(i)
        spots, frames = [], []
        if box is None:
            frames, spots = [load(i) for i in picks[way]], [None] * len(picks[way])
        else:
            box = tuple(v + pad for v in box)
            stand = place(clean(Image.open(RAW / name / "Idle/rotations" / f"{way}.png"), 14), (0, 0), FOOT[name], cell)
            known, where, sure = [around(stand, box)], {}, box
            held = HELD.get((name, motion, way), {})
            for i in range(0, max(picks[way]) + 1):      # 쓰지 않는 장도 거쳐 가며 따라가야 놓치지 않습니다
                if not source(name, motion, way, i).exists():
                    continue
                now = load(i)
                if i in held:      # 눈으로 보고 적은 자리
                    if held[i] is None:
                        where[i] = False      # 정말로 안 보이는 장
                        continue
                    x, y = held[i][0] + pad, held[i][1] + pad
                    w, h = held[i][2:] or (box[2] - box[0], box[3] - box[1])
                    found, score = (x - w // 2, y - h // 2, x - w // 2 + w, y - h // 2 + h), 1.0
                else:
                    found, score = follow(known, sure, now, (16, 16))
                    if score < 0.62:      # 크게 움직였습니다
                        found, score = follow(known, sure, now, (46, 52))
                good = score > 0.46 and not (motion == "fall" and i >= 2)      # 무너질 때는 투구가 벗겨지는 순간 꺼집니다
                where[i] = found if good else None
                if good:
                    same = found[2] - found[0] == sure[2] - sure[0] and found[3] - found[1] == sure[3] - sure[1]
                    sure = found
                    known = (known[:1] + known[-3:] if same else []) + [around(now, found)]
                if TELL:
                    print("   ", way, i, "있음" if good else "없음", f"{score:.2f}", found)
            for i in picks[way]:
                a, at = load(i), where.get(i)
                if at is None and motion != "fall":      # 활대나 창대에 잠깐 가려진 장. 곁의 장의 자리를 그대로 씁니다
                    near = [k for k in where if where[k] and abs(k - i) <= 2]
                    at = where[min(near, key=lambda k: abs(k - i))] if near else None
                if not at:
                    frames.append(a)
                    spots.append(None)
                    continue
                mask = teeth(a, at)
                frames.append(lit(a, mask))
                spots.append([round((at[0] + at[2]) / 2), round((at[1] + at[3]) / 2)])
        rows.append(frames)
        glow.append(spots)
    sheet = np.zeros((len(rows) * cell, max(len(r) for r in rows) * cell, 4), np.uint8)
    for j, row in enumerate(rows):
        for i, a in enumerate(row):
            sheet[j * cell:(j + 1) * cell, i * cell:(i + 1) * cell] = a
    (OUT / name).mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(OUT / name / f"{motion}.png", optimize=True)
    print(name, motion, sheet.shape[1::-1], [len(r) for r in rows], "빛", [sum(s is not None for s in g) for g in glow])
    return glow


def main() -> None:
    wanted = [a for a in sys.argv[1:] if a[0] != "-"] or list(MOTIONS)
    for one in wanted:
        name, _, motion = one.partition("/")
        note = OUT / name / "glow.json"
        glow = json.loads(note.read_text()) if note.exists() else {}
        for m in [motion] if motion else MOTIONS[name]:
            glow[m] = build(name, m)
        (OUT / name).mkdir(parents=True, exist_ok=True)
        note.write_text(json.dumps(glow, separators=(",", ":")) + "\n")


main()
