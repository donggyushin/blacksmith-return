"""토비의 짐에서 나온 우산과 편지 뭉치를 그리고, 그것을 든 리드와 토비의 시트를 만듭니다(서리 싸움터의 밤, 첫째 틈: 태울 것 찾기).
  uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/frost_kit.py

새로 뽑은 그림은 없습니다. 이미 있는 시트에서 손에 든 것만 바꿔 그립니다:
  reed/umbrella   앉아서 칼을 집어 드는 그림(sit_take)의 칼 → 접은 우산
  reed/letters    통나무를 불에 넣는 그림(sit_feed)의 통나무 → 편지 뭉치
  priest/letters  그릇을 안은 그림(sorry)의 그릇 → 편지 뭉치. 첫 두 장은 외치고, 그다음은 눈을 감고 고개를 숙이며, 끝 장은 고개를 듭니다
  priest/umbrella 같은 그림의 그릇 → 둘째 우산. 두 장은 외치고, 끝 장은 입을 다뭅니다
그 시트들을 다시 만들면 이것도 다시 돌립니다. 물건은 props 의 umbrella_a(바닥에 꽂힌 첫째 우산), umbrella_b(바닥에 누운 둘째 우산), letters(바닥에 놓인 편지 뭉치)입니다.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

GAME = Path(__file__).resolve().parents[2] / "game/assets"
CELL = 256
INK = (44, 26, 22)
WOOD = [(196, 124, 66), (148, 84, 42), (96, 50, 30)]
BRASS = [(246, 206, 110), (206, 146, 56)]
STEEL = [(214, 220, 232), (138, 146, 166)]
CLOTH = {"a": [(98, 186, 178), (48, 138, 140), (28, 92, 104), (18, 60, 76)], "b": [(250, 206, 104), (226, 158, 52), (176, 106, 34), (120, 68, 28)]}      # 청록 우산, 겨자색 우산. 밝은 데부터 어두운 데까지
PAPER = [(255, 246, 222), (240, 220, 180), (206, 176, 130), (156, 122, 84)]
STRING = [(136, 184, 224), (76, 122, 178)]             # 얼음 마을에서 묶어 보낸 푸른 끈
SEAL = [(222, 74, 62), (156, 38, 40)]
LONG = 94.0                                            # 우산의 길이. 손잡이의 끝부터 쇠끝까지


def umbrella(u, v, cloth):
    """우산을 눕혀 놓고 본 색. u 는 손잡이의 끝에서 잰 길이, v 는 축에서 벗어난 만큼(위가 음수)입니다."""
    hook = np.hypot(u - 5.5, v + 4.5)
    if u < 5.5 and abs(hook - 4.5) < 1.7:
        return WOOD[0] if hook > 4.7 and v < -2 else WOOD[1]
    if 5.5 <= u < 9.5 and abs(v + 9.0) < 1.7:
        return WOOD[1]
    if 5.5 <= u < 27 and abs(v) < 1.7:
        return WOOD[0] if v < -0.4 else WOOD[2]
    if 25 <= u < 28 and abs(v) < 3.2:
        return BRASS[0] if v < 0.4 else BRASS[1]
    if 28 <= u < 85:
        half = np.interp(u, [28, 36, 50, 58, 64, 85], [3.0, 5.6, 6.0, 4.6, 5.0, 2.0])
        if abs(v) < half:
            if 56.5 <= u < 60:                         # 감아 묶은 띠와 단추
                return BRASS[0] if abs(v) < 1.6 else CLOTH[cloth][3]
            fold = v / half + 0.30 * np.sin(u * 0.10)
            return CLOTH[cloth][0 if fold < -0.52 else 3 if fold < -0.34 else 1 if fold < 0.16 else 3 if fold < 0.34 else 2]
    if 85 <= u < LONG and abs(v) < 1.3:
        return STEEL[0] if v < 0 else STEEL[1]
    return None


def letters(u, v, long=30.0, wide=13.0, thick=6.0):
    """편지 뭉치. 가운데가 (0, 0) 이고, 위쪽이 맨 위 봉투의 얼굴, 아래쪽이 겹겹이 쌓인 종이의 옆입니다."""
    u, v = u + long / 2, v + (wide + thick) / 2
    if not (0 <= u < long and 0 <= v < wide + thick):
        return None
    if min(u, long - u) < 1 and (v < 1 or v > wide + thick - 1):
        return None
    if any(abs(u - long * at) < 1.15 for at in (0.24, 0.76)):
        return STRING[0] if v < wide else STRING[1]
    if v >= wide:
        return PAPER[[2, 0, 3, 1, 2, 1][int(v - wide) % 6]]
    seal = np.hypot(u - long / 2, (v - wide * 0.56))
    if seal < 2.7:
        return SEAL[0] if v < wide * 0.56 else SEAL[1]
    flap = wide * 0.56 * (1 - abs(u - long / 2) / (long / 2))
    if abs(v - flap) < 0.75:
        return PAPER[2]
    return PAPER[0] if v < flap else PAPER[1]


def paint(size, paint_at, origin, angle, ink=True):
    """paint_at(u, v) 를 origin 에서 angle(라디안. 화면의 아래가 +)만큼 돌려 그립니다. 점마다 열여섯 번 보아 가장 많은 색으로 칠하고, 둘레에 짙은 선을 두릅니다."""
    w, h = size
    out = np.zeros((h, w, 4), np.uint8)
    c, s = np.cos(angle), np.sin(angle)
    for y in range(h):
        for x in range(w):
            dx, dy = x + 0.5 - origin[0], y + 0.5 - origin[1]
            if abs(-dx * s + dy * c) > 15 or not -24 < dx * c + dy * s < LONG + 6:      # 물건이 닿지 않는 데
                continue
            seen = {}
            for i in range(16):
                dx, dy = x + (i % 4 + 0.5) / 4 - origin[0], y + (i // 4 + 0.5) / 4 - origin[1]
                color = paint_at(dx * c + dy * s, -dx * s + dy * c)
                seen[color] = seen.get(color, 0) + 1
            color = max(seen, key=lambda one: seen[one])
            if color is not None:
                out[y, x] = (*color, 255)
    if ink:
        body = out[..., 3] > 0
        rim = ndimage.binary_dilation(body) & ~body
        out[rim] = (*INK, 255)
    return out


def over(base, top, keep=None):
    """top 의 칠한 점을 base 위에 얹습니다. keep 인 점은 그대로 둡니다."""
    put = top[..., 3] > 0
    if keep is not None:
        put &= ~keep
    base[put] = top[put]


def skin(a):
    """살빛의 점."""
    r, g, b = (a[..., i].astype(int) for i in range(3))
    return (a[..., 3] > 0) & (r > 205) & (g > 120) & (b > 70) & (r - b > 58) & (r - g < 100) & (g - b < 110)


def refill(a, gone, wide):
    """gone 의 점을 지웁니다. 양옆에 몸이 있던 자리는 곁의 색으로 메우고, 몸 밖은 비웁니다. wide 는 메울 수 있는 틈의 절반입니다."""
    solid = (a[..., 3] > 0) & ~gone
    inside = np.pad(ndimage.binary_closing(np.pad(solid, 24), np.ones((3, 3)), iterations=wide), 0)[24:-24, 24:-24] & gone
    near = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    a[gone] = 0
    a[inside] = np.array(a[tuple(near[:, inside])])


def cut(name):
    """시트를 칸으로 나눕니다: {(줄, 칸): 그림}, 줄의 수."""
    sheet = np.array(Image.open(GAME / "characters" / f"{name}.png").convert("RGBA"))
    rows, cols = sheet.shape[0] // CELL, sheet.shape[1] // CELL
    return {(r, c): sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL].copy() for r in range(rows) for c in range(cols)}, rows


def bind(name, frames, rows, picks):
    """고른 칸들을 본디 있던 줄에 묶습니다. 빈 줄은 비워 둡니다."""
    out = np.zeros((rows * CELL, len(picks) * CELL, 4), np.uint8)
    for r in range(rows):
        for i, c in enumerate(picks):
            out[r * CELL:(r + 1) * CELL, i * CELL:(i + 1) * CELL] = frames[r, c]
    path = GAME / "characters" / f"{name}.png"
    Image.fromarray(out).save(path, optimize=True)
    print(name, f"{len(picks)}장")


# --- 우산을 집어 드는 리드 ---------------------------------------------------------
# 칼이 있는 장: 자루의 끝, 날밑, 칼끝의 자리
SWORD = {4: [(82, 122), (85, 147), (85.5, 224)], 5: [(78, 133), (92.7, 154), (146.5, 224)], 6: [(79, 143), (98.3, 158.7), (173.5, 212)], 7: [(80.7, 150.5), (103, 160.7), (192, 200.5)], 8: [(80.7, 150.5), (103, 160.7), (192, 200.5)]}


def unarm(a, pommel, guard, tip):
    """칼의 점을 지웁니다. 몸 위에 있던 자리는 곁의 색으로 메우고, 몸 밖은 비웁니다. 손은 그대로 둡니다."""
    ys, xs = np.mgrid[0:CELL, 0:CELL] + 0.5
    ax, ay = tip[0] - guard[0], tip[1] - guard[1]
    far = np.hypot(ax, ay)
    ax, ay = ax / far, ay / far
    along, side = (xs - guard[0]) * ax + (ys - guard[1]) * ay, -(xs - guard[0]) * ay + (ys - guard[1]) * ax
    grip = np.hypot(pommel[0] - guard[0], pommel[1] - guard[1])
    hand = skin(a) & (along < 1)
    hand = ndimage.binary_dilation(hand) & (along < -2.5)
    sword = (((along > -1) & (along < far + 3) & (abs(side) < 5.0)) | ((abs(along) < 4.2) & (abs(side) < 13)) | ((along > -grip - 4) & (along <= 0) & (abs(side) < 5.2))) & ~hand & (a[..., 3] > 0)
    refill(a, sword, 6)
    return hand


def reed_umbrella():
    frames, rows = cut("reed/sit_take")
    for (_, c), a in frames.items():
        if c not in SWORD or not a[..., 3].any():
            continue
        pommel, guard, tip = SWORD[c]
        hand = unarm(a, pommel, guard, tip)
        angle = np.arctan2(tip[1] - guard[1], tip[0] - guard[0])
        flip = -1 if c == 4 else 1                     # 세워 들었을 때 고리가 몸의 바깥쪽을 봅니다
        top = paint((CELL, CELL), lambda u, v: umbrella(u + 3.0, v * flip, "a"), pommel, angle)
        over(a, top, hand)
    bind("reed/umbrella", frames, rows, [0, 1, 2, 3, 4, 5, 6, 8])


# --- 편지 뭉치를 불에 내미는 리드 ----------------------------------------------------
# 통나무가 있는 장: 가까운 끝의 가운데와 손 쪽 끝
LOG = {0: [(163, 207), (185, 189)], 1: [(162, 207), (185, 189.5)], 2: [(162.7, 207), (182, 191)], 3: [(136.5, 191), (158, 181)], 4: [(109.5, 177), (133, 176)], 5: [(91.5, 178), (116.5, 176.5)], 6: [(77, 188), (101, 186.5)]}


def reed_letters():
    frames, rows = cut("reed/sit_feed")
    for (_, c), a in frames.items():
        if c not in LOG or not a[..., 3].any():
            continue
        (nx, ny), (hx, hy) = LOG[c]
        angle = np.arctan2(hy - ny, hx - nx)
        ys, xs = np.mgrid[0:CELL, 0:CELL] + 0.5
        along = (xs - nx) * np.cos(angle) + (ys - ny) * np.sin(angle)
        side = -(xs - nx) * np.sin(angle) + (ys - ny) * np.cos(angle)
        far = np.hypot(hx - nx, hy - ny)
        hand = np.zeros((CELL, CELL), bool)
        if c >= 2:                                     # 손은 뭉치의 앞에 있습니다
            hand = skin(a) & (along > far - 9)
            hand = ndimage.binary_dilation(ndimage.binary_opening(hand, iterations=1) | (hand & (along > far - 5)))
        log = (along > -9) & (along < far + (9 if c < 2 else 3)) & (abs(side) < 11.5) & (a[..., 3] > 0) & ~hand
        refill(a, log, 13)
        middle = (nx + (hx - nx) * 0.36, ny + (hy - ny) * 0.36)
        over(a, paint((CELL, CELL), letters, middle, angle), hand)
    bind("reed/letters", frames, rows, [0, 1, 2, 3, 4, 5, 6, 7, 8])


# --- 편지 뭉치나 우산을 끌어안은 토비 -------------------------------------------------
BOWL = {1: (127.3, 102), 2: (127.3, 102), 3: (127.5, 109), 7: (128, 113), 8: (128, 105.5), 9: (128.5, 109.7), 13: (128, 114), 14: (128, 108), 15: (128, 103.5)}      # 그릇의 가운데


def hug(name, picks, thing):
    """그릇을 안은 토비의 그릇을 다른 것으로 바꿔 그립니다. thing(그릇의 자리) 은 그 위에 얹을 그림을 냅니다."""
    frames, rows = cut("priest/sorry")
    chest = cut("priest/cheer")[0][0, 0]
    for (_, c), a in frames.items():
        if c not in BOWL or not a[..., 3].any():
            continue
        x, y = BOWL[c]
        ys, xs = np.mgrid[0:CELL, 0:CELL] + 0.5
        a[(abs(xs - x) > 36) & (ys > y) & (ys < y + 60) & (xs < x)] = 0      # 날아가던 숟가락
        hand = skin(a) & (xs > x - 8) & (xs < x + 14) & (ys > y + 1) & (ys < y + 17)
        labels, count = ndimage.label(hand)
        if count:
            hand = labels == 1 + int(np.argmax(ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))))
        hand = ndimage.binary_dilation(hand)
        face = (ys < y - 8) & (a[..., 3] > 0) & (abs(xs - x) < 26) & (c not in (1, 2, 15))      # 숙인 얼굴과 머리는 안은 것의 앞입니다
        bowl = (abs(xs - x) < 14.5) & (abs(ys - y) < 9) & ~hand & ~face
        a[bowl] = np.roll(chest, -4 if c != 15 else -3, 0)[bowl]      # 그릇이 있던 자리는 두 팔을 벌린 그림의 가슴으로 메웁니다
        over(a, thing(x, y), hand | face)
    bind(name, frames, rows, picks)


def priest_letters():
    hug("priest/letters", [1, 2, 3, 7, 3, 8, 9, 14, 15], lambda x, y: paint((CELL, CELL), lambda u, v: letters(u, v, 31.0, 14.0, 6.0), (x - 1.0, y + 1.0), -0.12))


def priest_umbrella():
    """어깨에서 무릎께로 비스듬히. 손이 쥔 데가 우산의 가운데보다 조금 위입니다."""
    angle = 1.18
    grip = 38.0
    hug("priest/umbrella", [1, 2, 15], lambda x, y: paint((CELL, CELL), lambda u, v: umbrella(u, -v, "b"), (x + 1 - np.cos(angle) * grip, y + 8 - np.sin(angle) * grip), angle))


# --- 바닥에 놓이는 것 --------------------------------------------------------------
def prop(name, a, foot, **more):
    """그림을 props 에 넣습니다. foot 은 땅에 닿는 자리입니다."""
    ys, xs = np.where(a[..., 3] > 0)
    box = [int(v) for v in (xs.min() - 1, ys.min() - 1, xs.max() + 2, ys.max() + 2)]
    Image.fromarray(a).crop(tuple(box)).save(GAME / "props" / f"{name}.png", optimize=True)
    table = GAME / "props/props.json"
    data = json.loads(table.read_text())
    data[name] = {"foot": [int(round(foot[0] - box[0])), int(round(foot[1] - box[1]))], "radius": 0, "cover": False, "see": True, **more}
    table.write_text(json.dumps(data))
    print("props", name, box[2] - box[0], box[3] - box[1])


def things():
    prop("umbrella_a", paint((CELL, CELL), lambda u, v: umbrella(u + 3.0, -v, "a") if u < LONG - 6 else None, (100, 60), np.pi / 2 + 0.10), (100 - np.sin(0.10) * 84, 60 + 84))      # 쇠끝이 땅에 박혀 비스듬히 서 있습니다
    prop("umbrella_b", paint((CELL, CELL), lambda u, v: umbrella(u, v, "b"), (60, 100), 0.16), (106, 112))
    angle = np.arctan2(-18, 22)
    prop("letters", paint((CELL, CELL), letters, (128 + 42.9, 200.5), angle), (128 + 42.9, 208))      # reed/letters 의 첫 장과 같은 모습


if __name__ == "__main__":
    reed_umbrella()
    reed_letters()
    priest_letters()
    priest_umbrella()
    things()
