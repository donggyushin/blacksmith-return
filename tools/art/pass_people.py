"""다섯째 날(눈보라의 고개)의 장면에서만 쓰는 사람들의 몸짓과, 손에 들거나 땅에 놓는 작은 물건을 게임에 넣습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/pass_people.py [인물/동작 또는 물건]...

원본은 그림 폴더의 round-2026-12-29-north/people/pose/ 에 codex 가 그린 것이고, 주문서는 그 위의 BRIEF_PEOPLE.md 입니다. 한 장이 게임의 한 칸(256)이고 발의 자리도 같아, 옮겨 담기만 합니다.
앞모습뿐인 몸짓은 한 줄, 옆모습이 있는 것은 여덟 줄이고 그린 방향만 채웁니다. 옆모습을 한쪽만 그린 것은 반대쪽을 뒤집어 채웁니다(모루는 장갑이 오른손에만 있어 뒤집지 않음).
마지막 그림에서 동쪽으로 느긋하게 걷는 걸음(hike), 곁의 꽃을 보는 토비(glance), 눈뭉치를 두 손으로 쥔 모루(hold)는 새로 그린 것이 아니라 게임에 있는 시트로 만듭니다.
꿀단지를 안고 달리는 토비(priest/jar_run)는 달리는 그림에 단지를 얹어 만듭니다(hug). priest/run 을 다시 묶으면 이것도 다시 만듭니다.
아직 그려지지 않은 것은 건너뜁니다. 넣은 뒤에는 --import 를 두 번 돌리고 그 사이에 tools/art/pack_sheets.py 를 돌립니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/people/pose"
GAME = Path(__file__).resolve().parents[2] / "game/assets"
CELL, FOOT = 256, (128, 200)
ROWS = ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]

SHEETS = {      # 인물/동작: {보는 쪽: 장들}
    "hero_bare/cup": {"S": ["hero_cup_0", "hero_cup_1"]},                     # 언덕에 등을 기대고 컵을 든 모루. 1 은 컵 속을 보다 웃음이 굳음
    "reed/cup": {"S": ["reed_cup_0", "reed_cup_1"]},
    "priest/jar": {"S": ["priest_jar_0", "priest_jar_1"], "E": ["priest_jar_2", "priest_jar_3"]},      # 꿀단지를 안은 토비. 앞의 장은 신나서, 뒤의 장은 겁먹어서
    "priest/gust": {"S": ["priest_gust_0", "priest_gust_1"]},                 # 등 뒤에서 불어온 더운 바람
    "priest/read": {"S": ["priest_read_0", "priest_read_1", "priest_read_2", "priest_read_3"]},      # 헛기침, 점잖게, 도취해서, 깜짝
    "reed/yawn": {"S": ["reed_yawn_0", "reed_yawn_1", "reed_yawn_2"]},
    "hero_bare/stroke": {"E": ["hero_stroke_0", "hero_stroke_1", "hero_stroke_2"]},      # 콧등을 쓸어내림
    "priest/fold": {"S": ["priest_fold_0"]},
    "priest/mail": {"S": ["priest_mail_0", "priest_mail_1", "priest_mail_2"]},      # 짐을 멘 채 품에서 편지를 꺼내 읽음. 2 는 고개를 들고 웃음
    "priest/lay": {"W": ["priest_lay_0", "priest_lay_1"]},                    # 곰의 코에 담요를 덮어 주고 토닥임
    "priest/spread": {"S": ["priest_spread_0", "priest_spread_1", "priest_spread_2"]},
    "hero_bare/lean": {"S": ["hero_lean_0", "hero_lean_1", "hero_lean_2"]},   # 곰의 등에 기대어 자는 밤
    "reed/lean": {"S": ["reed_lean_0", "reed_lean_1", "reed_lean_2", "reed_lean_3", "reed_lean_4"]},
    "priest/lean": {"S": ["priest_lean_0", "priest_lean_1"]},
    "priest/pick": {"S": ["priest_pick_0", "priest_pick_1"]},
}
SHIFT = {"hero_bare/stroke": (17, 4)}      # 칸 안에서 옮기는 점. 그냥 앉은 모습(sit)과 엉덩이의 자리가 맞게 합니다. 바꾸면 입김의 자리(breath.gd 의 LIPS)도 함께 옮깁니다
# 거센 바람에 맞선 세 사람. 한 장(576x384)에 함께 그려져 있습니다: 칸 192, 윗줄은 바람을 등진 앞모습, 아랫줄은 바람을 안고 나아가는 뒷모습, 왼쪽부터 모루와 리드와 토비
BRACE = ("brace_sheet.png", ["hero_bare", "reed", "priest"])
BRACE_FOOT = [[(97, 178), (96, 180), (97, 180)], [(94, 166), (96, 172), (95, 166)]]      # 줄마다 사람마다 두 발의 한가운데
BRACE_ROWS = {"S": 0, "SE": 0, "SW": 0, "N": 1, "NE": 1, "NW": 1}      # 보는 쪽마다 쓸 줄. 바람을 안고 왼쪽으로 가는 NW 는 뒤집습니다
MARKS = ["mark_cup_0", "mark_cup_1", "mark_cup_2", "mark_eye_0", "mark_eye_1", "mark_eye_2", "mark_eye_3"]      # 둥근 확대 그림(closeup.gd). 곰의 눈은 곰의 폴더에서 eye_0~3 으로 나옵니다
PROPS = {      # 물건: [땅에 닿는 점이 아래 끝에서 올라온 만큼, 납작한 것인지]
    "small/jar_down_0": (4, False), "small/jar_down_1": (4, False), "small/jar_down_2": (4, False),      # 품에 안은 것과 크기를 맞춰 줄인 것(people/small_jar.py)
    "blanket_down": (22, True),
    "lean_blanket": (21, False),      # 곰의 등에 기댄 셋이 함께 덮는 털담요(people/quilt 의 둘째 안). 셋이 105px 씩 떨어져 앉고, 담요는 가운데 사람의 발보다 2px 앞에 놓습니다
}
# 새벽에 모루가 먼저 일어난 뒤 둘만 덮은 담요(lean_blanket_two). 같은 그림에서 모루의 무릎이 있던 칸(TWO 의 앞부터 뒤까지)을 들어내고 끝자락을 이어 붙입니다. 셋째 수는 두 조각이 겹치는 폭의 반입니다
TWO = (41, 159, 11)
# 대검을 멘 모루의 걸음(hero_great/hike): 맨손으로 서쪽으로 걷는 그림(hero_bare/amble)을 뒤집어 다리를 쓰고, 대검을 메고 선 그림(hero_great/idle 의 동쪽)의 윗몸을 얹습니다.
# 걷는 그림에서는 팔과 장갑이 바지를 가려, 장마다 바지의 뒤 끝과 앞 끝을 재어 두고(줄 120, 130, 140, 150 에서) 그 안을 둘레의 바지 빛깔로 메웁니다
TROUSERS = [
    ([110, 109, 110, 111], [138, 138, 139, 138]), ([110, 110, 109, 109], [138, 139, 141, 143]), ([109, 108, 108, 106], [138, 140, 143, 145]), ([109, 109, 110, 112], [138, 139, 140, 141]),
    ([110, 111, 113, 118], [138, 138, 138, 141]), ([110, 110, 111, 111], [138, 139, 141, 144]), ([110, 109, 107, 105], [138, 139, 141, 145]), ([110, 108, 105, 101], [138, 139, 142, 145]),
    ([110, 108, 106, 103], [138, 139, 141, 143]), ([110, 110, 110, 110], [138, 138, 139, 140]), ([110, 111, 113, 115], [138, 138, 138, 137]),
]
# 곁에 핀 꽃을 보는 토비(priest/glance): 0 놀람, 1 웃음. 앉은 그림(priest/wipe 의 첫 장)에서 두 눈동자를 꽃이 있는 오른쪽으로 두 점 옮기고, 웃는 장은 입가를 한 점 올립니다
EYES = [(120, 125), (132, 136)]                        # 두 눈의 왼쪽 끝과 오른쪽 끝
EYE_ROWS = range(104, 110)                             # 첫 줄은 속눈썹입니다
MOUTH = (125, 131, 116)                                # 입의 왼쪽 끝과 오른쪽 끝, 줄
# 눈뭉치를 두 손으로 감싸 쥐고 무릎 꿇은 모루(hero_bare/hold): 두 손을 무릎 위에 모은 그림(hero_bare/kneel 의 끝 장)에서, 손의 뒤와 허리띠의 앞에 눈뭉치(props/snowball)를 끼웁니다
LAP = (128, 170)                                       # 눈뭉치의 한가운데
HANDS = {                                              # 눈뭉치를 가리는 손의 점. 줄: (장갑 낀 손의 왼쪽 끝과 오른쪽 끝, 맨손의 왼쪽 끝과 오른쪽 끝)
    172: (1, 0, 138, 148), 173: (1, 0, 136, 148), 174: (114, 121, 134, 147), 175: (114, 121, 133, 147), 176: (113, 122, 131, 146), 177: (112, 124, 130, 146), 178: (111, 125, 129, 145), 179: (111, 127, 129, 145),
    180: (111, 128, 129, 145), 181: (111, 128, 129, 144), 182: (112, 128, 129, 143), 183: (113, 128, 129, 142), 184: (114, 128, 129, 141), 185: (115, 128, 129, 140),
}
GREAT = 448                                            # 대검을 든 시트의 칸. 256칸의 (x, y) 는 여기서 (x + 96, y + 96) 입니다
HIP, WAIST, KNEE = -7, 116, 152                        # 윗몸을 옮길 만큼, 다리로 쓸 첫 줄, 팔이 바지를 가리는 마지막 줄
HEAD = 42                                              # 걷는 그림에서 머리가 가장 높은 장의 머리끝. 윗몸이 걸음을 따라 이만큼에서부터 내려앉습니다

# 꿀단지를 안고 달리는 토비: 장마다 단지의 한가운데. 몸이 들썩이는 만큼 단지도 들썩입니다. 등을 보이는 세 방향은 몸에 가려 만들지 않고, 게임은 그 줄이 비어 있으면 run 을 씁니다
HUG = {
    "S": [(137, 106), (135, 104), (131, 97), (129, 97), (129, 107), (131, 105), (136, 97), (137, 97)],
    "SE": [(147, 103), (147, 105), (149, 101), (151, 98), (152, 101), (151, 104), (149, 101), (147, 99)],
    "E": [(154, 102), (152, 102), (150, 99), (149, 98), (149, 102), (150, 102), (152, 99), (154, 98)],
    "W": [(104, 103), (104, 107), (104, 102), (103, 99), (103, 103), (103, 107), (103, 102), (104, 99)],
    "SW": [(103, 104), (105, 104), (107, 101), (108, 99), (110, 104), (107, 104), (106, 101), (104, 99)],
}
# 단지 앞에 다시 그릴 것은 손입니다. 살빛으로 찾습니다(grip). 찾지 못하는 것만 모양을 적습니다: 오른쪽을 볼 때는 가까운 팔이 통째로 앞에 오고(오른쪽 가장자리를 위에서 아래로 적음), SW 의 첫 장은 먼 손의 빛이 옅습니다
ARM = [
    [(143, 80), (145, 88), (147, 92), (151, 93), (154, 97), (154, 103), (156, 111), (156, 119), (153, 124)],
    [(143, 80), (144, 90), (147, 93), (149, 97), (150, 101), (150, 106), (148, 109), (148, 118), (147, 124)],
    [(130, 80), (136, 86), (140, 95), (142, 95), (147, 98), (147, 104), (145, 108), (140, 109), (138, 113), (135, 124)],
    [(127, 80), (131, 85), (134, 96), (138, 95), (141, 99), (141, 106), (138, 109), (132, 110), (128, 111), (126, 124)],
    [(122, 80), (130, 86), (135, 99), (139, 99), (140, 106), (139, 111), (134, 113), (128, 114), (126, 119), (123, 124)],
    [(127, 80), (134, 88), (138, 99), (142, 100), (143, 107), (141, 111), (136, 113), (131, 114), (129, 124)],
    [(130, 80), (138, 90), (141, 95), (145, 94), (148, 98), (148, 104), (145, 108), (141, 109), (139, 120), (136, 124)],
    [(140, 80), (143, 87), (147, 88), (151, 93), (152, 99), (153, 104), (153, 113), (151, 118), (148, 121), (146, 124)],
]
PALE = {("SW", 0): [(94, 93), (102, 93), (102, 103), (99, 105), (95, 107), (92, 106), (92, 100)]}


def read(path: Path) -> np.ndarray:
    a = np.array(Image.open(path).convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    a[a[..., 3] == 0] = 0
    return a


def pack(name: str, ways: dict[str, list[str]]) -> bool:
    if not all((ART / f"{frame}.png").is_file() for frames in ways.values() for frame in frames):
        return False
    many = max(len(frames) for frames in ways.values())
    rows = ROWS if set(ways) != {"S"} else ["S"]
    sheet = np.zeros((CELL * len(rows), CELL * many, 4), np.uint8)
    for way, frames in ways.items():
        for k, frame in enumerate(frames):
            a = read(ART / f"{frame}.png")
            assert a.shape[:2] == (CELL, CELL), f"{frame}: {a.shape[1]}x{a.shape[0]}"
            a = np.roll(a, SHIFT.get(name, (0, 0))[::-1], (0, 1))
            sheet[ROWS.index(way) * CELL:(ROWS.index(way) + 1) * CELL, k * CELL:(k + 1) * CELL] = a
            if way == "E" and not name.startswith("hero"):
                sheet[ROWS.index("W") * CELL:(ROWS.index("W") + 1) * CELL, k * CELL:(k + 1) * CELL] = a[:, ::-1]
    Image.fromarray(sheet).save(GAME / "characters" / f"{name}.png", optimize=True)
    print(f"{name} {sheet.shape[1]}x{sheet.shape[0]}")
    return True


def join(a: np.ndarray, cut: tuple[int, int, int]) -> np.ndarray:
    """그림에서 i 칸부터 j 칸까지를 들어내고 양쪽을 붙입니다. 겹치는 데서 두 그림의 빛깔이 가장 비슷한 길을 따라 잘라 이음매가 보이지 않습니다."""
    i, j, half = cut
    sides = [a[:, x - half:x + half].astype(int) for x in (i, j)]
    cost = np.abs(sides[0] - sides[1]).sum(2)
    back = np.zeros_like(cost)
    for y in range(1, len(cost)):
        for x in range(2 * half):
            near = range(max(0, x - 1), min(2 * half, x + 2))
            back[y, x] = min(near, key=lambda k: cost[y - 1, k])
            cost[y, x] += cost[y - 1, back[y, x]]
    out = np.concatenate([a[:, :i], a[:, j:]], axis=1)
    x = int(np.argmin(cost[-1]))
    for y in range(len(cost) - 1, -1, -1):
        out[y, i - half:i + half] = np.concatenate([a[y, i - half:i - half + x], a[y, j - half + x:j + half]])
        x = back[y, x]
    return out


def brace() -> bool:
    path = ART.parents[1] / "pass/kit" / BRACE[0]
    if not path.is_file():
        return False
    whole = read(path)
    for x, who in enumerate(BRACE[1]):
        sheet = np.zeros((CELL * len(ROWS), CELL, 4), np.uint8)
        for way, y in BRACE_ROWS.items():
            foot = BRACE_FOOT[y][x]
            cell = np.zeros((CELL, CELL, 4), np.uint8)
            left, top = FOOT[0] - foot[0], FOOT[1] - foot[1]
            cell[top:top + 192, left:left + 192] = whole[y * 192:(y + 1) * 192, x * 192:(x + 1) * 192]
            sheet[ROWS.index(way) * CELL:(ROWS.index(way) + 1) * CELL] = cell[:, ::-1] if way == "NW" else cell
        Image.fromarray(sheet).save(GAME / "characters" / f"{who}/brace.png", optimize=True)
        print(f"{who}/brace {CELL}x{CELL * len(ROWS)}")
    return True


def legs(a: np.ndarray, back: list[int], front: list[int]) -> np.ndarray:
    """걷는 그림 한 칸에서 다리만. 바지를 가린 팔과 장갑을 걷어 내고 메웁니다."""
    from scipy import ndimage
    r, g, b = (a[..., k].astype(int) for k in range(3))
    y, x = np.mgrid[0:CELL, 0:CELL]
    on, high = a[..., 3] > 0, (y >= WAIST) & (y < KNEE)
    arm = on & (y < KNEE) & ((r > 150) | ((r > 62) & (r - g > 34) & (r - b > 34)))      # 살갗과 소매와 붉은 장갑
    near = ndimage.binary_dilation(arm, np.ones((3, 3)))
    back, front = (np.interp(np.arange(CELL), [120, 130, 140, 150], line).round()[:, None] for line in (back, front))
    inside = (x >= back) & (x <= front) & high
    good = (inside & (y >= WAIST + 5) | (y >= KNEE) & (y < KNEE + 8)) & ~near & (a[..., 3] == 255) & (r >= b) & (r < 125)
    iy, ix = ndimage.distance_transform_edt(~good, sampling=(0.6, 1.0), return_indices=True)[1]
    out = a.copy()
    fill = inside & (near | (a[..., 3] < 255) | (y < WAIST + 5))
    out[fill] = a[iy[fill], ix[fill]]
    out[high & ((x == back) | (x == front))] = (20, 13, 17, 255)
    out[(y < WAIST) | high & ~inside] = 0
    return out


def hike() -> None:
    """동쪽으로 느긋하게 걷는 모루(대검을 멤)와 리드. 여덟 줄 가운데 동쪽 줄만 채웁니다. 리드는 서쪽으로 걷는 그림(reed/amble)을 뒤집습니다."""
    from scipy import ndimage
    cell = lambda who, motion, way, k, side: np.array(Image.open(GAME / "characters" / who / f"{motion}.png").convert("RGBA").crop((k * side, ROWS.index(way) * side, (k + 1) * side, (ROWS.index(way) + 1) * side)))
    top = cell("hero_great", "idle", "E", 0, GREAT)
    y = np.mgrid[0:GREAT, 0:GREAT][0] - 96
    belly = (top[..., 3] > 0) & (top[..., 0] > 170) & (top[..., 1] > 100) & (y >= 110) & (y < 130)      # 셔츠 밑으로 드러난 살과 뒤쪽 손은 허리띠보다 아래까지 내려옵니다
    top[~((y < 120) | ndimage.binary_dilation(belly, np.ones((3, 3))) & (y < 130))] = 0
    made = {"hero_great": [], "reed": []}
    for k, (back, front) in enumerate(TROUSERS):
        walk = cell("hero_bare", "amble", "W", k, CELL)[:, ::-1]
        page = np.zeros((GREAT, GREAT, 4), np.uint8)
        page[96:96 + CELL, 96:96 + CELL] = legs(walk, back, front)
        body = np.roll(top, (int(np.nonzero(walk[..., 3])[0].min()) - HEAD, HIP), (0, 1))
        page[body[..., 3] > 0] = body[body[..., 3] > 0]
        made["hero_great"].append(page)
    for k in range(Image.open(GAME / "characters/reed/amble.png").width // CELL):
        made["reed"].append(cell("reed", "amble", "W", k, CELL)[:, ::-1])
    for who, pages in made.items():
        side = len(pages[0])
        sheet = np.zeros((side * len(ROWS), side * len(pages), 4), np.uint8)
        sheet[ROWS.index("E") * side:(ROWS.index("E") + 1) * side] = np.concatenate(pages, axis=1)
        Image.fromarray(sheet).save(GAME / "characters" / who / "hike.png", optimize=True)
        print(f"{who}/hike {sheet.shape[1]}x{sheet.shape[0]}")


def glance() -> None:
    people = GAME / "characters/priest"
    plain = np.array(Image.open(people / "wipe.png").convert("RGBA").crop((0, 0, 256, 256)))
    shy = plain.copy()
    for left, right in EYES:
        for y in EYE_ROWS:
            shy[y, left + 2:right + 1] = plain[y, left:right - 1]
            shy[y, left:left + 2] = (0, 0, 0, 255) if y == EYE_ROWS[0] else (255, 255, 254, 255)
    glad = shy.copy()
    left, right, y = MOUTH
    glad[y - 1, [left, right]] = (91, 62, 63, 255)
    glad[y, left + 1:right] = (0, 0, 0, 255)
    Image.fromarray(np.hstack([shy, glad])).save(people / "glance.png", optimize=True)
    print("priest/glance 2장")


def hold() -> None:
    people = GAME / "characters/hero_bare"
    kneel = Image.open(people / "kneel.png").convert("RGBA")
    plain = np.array(kneel.crop((kneel.width - CELL, 0, kneel.width, CELL)))
    ball = np.array(Image.open(GAME / "props/snowball.png").convert("RGBA").crop((0, 0, 28, 28)))
    out = plain.copy()
    at = out[LAP[1] - 14:LAP[1] + 14, LAP[0] - 14:LAP[0] + 14]
    at[ball[..., 3] > 0] = ball[ball[..., 3] > 0]
    for y, (left, right, left_2, right_2) in HANDS.items():
        for a, b in ((left, right), (left_2, right_2)):
            out[y, a:b + 1] = plain[y, a:b + 1]
    Image.fromarray(out).save(people / "hold.png", optimize=True)
    print("hero_bare/hold 1장")


def inside(points: list) -> np.ndarray:
    m = Image.new("L", (CELL, CELL))
    ImageDraw.Draw(m).polygon(points, fill=255)
    return np.array(m) > 0


def grip(cell: np.ndarray, way: str, k: int) -> np.ndarray:
    """단지 앞에 오는 손(과 팔). 단지의 왼쪽과 오른쪽에서 가장 큰 살빛 하나씩이고, 둘레의 짙은 선까지입니다."""
    if way == "E":
        return inside([(118, 80), *ARM[k], (118, 124)]) & (cell[..., 3] > 0)
    r, g, b, a = (cell[..., i].astype(int) for i in range(4))
    skin = (a > 0) & (r > 205) & (g > 130) & (g < 222) & (b > 80) & (b < 190) & (r - b > 48) & (r - b < 150) & (r - g > 18)
    skin[:90] = skin[116:] = False
    lab, many = ndimage.label(skin, np.ones((3, 3)))
    hand = inside(PALE[way, k]) if (way, k) in PALE else np.zeros_like(skin)
    for side in [1] if way == "W" else [-1, 1]:      # 왼쪽을 볼 때 먼 손은 단지 뒤에 있습니다
        near = [lab == i for i in range(1, many + 1) if 5 <= (np.nonzero(lab == i)[1].mean() - HUG[way][k][0]) * side <= 19]
        if near:
            hand |= max(near, key=np.sum)
    hand = ndimage.binary_closing(hand, np.ones((3, 3)), iterations=2)
    line = ndimage.binary_dilation(hand, np.ones((3, 3))) & (cell[..., :3].astype(int).sum(2) < 330)
    return hand | line


def hug() -> bool:
    path = ART / "small/jar_hug.png"
    if not path.is_file():
        return False
    run, jar = read(GAME / "characters/priest/run.png"), read(path)
    sheet = np.zeros_like(run)
    for way, mids in HUG.items():
        for k, (x, y) in enumerate(mids):
            at = (slice(ROWS.index(way) * CELL, (ROWS.index(way) + 1) * CELL), slice(k * CELL, (k + 1) * CELL))
            cell, left, top = run[at].copy(), x - jar.shape[1] // 2, y - jar.shape[0] // 2
            held, over = cell.copy(), grip(cell, way, k)
            spot = held[top:top + jar.shape[0], left:left + jar.shape[1]]
            spot[jar[..., 3] > 0] = jar[jar[..., 3] > 0]
            held[over] = cell[over]
            sheet[at] = held
    Image.fromarray(sheet).save(GAME / "characters/priest/jar_run.png", optimize=True)
    print(f"priest/jar_run {sheet.shape[1]}x{sheet.shape[0]}")
    return True


def main() -> None:
    given = sys.argv[1:]
    missing = [name for name, ways in SHEETS.items() if (not given or name in given) and not pack(name, ways)]
    if not given or "hike" in given:
        hike()
    if not given or "glance" in given:
        glance()
    if not given or "hold" in given:
        hold()
    if (not given or "priest/jar_run" in given) and not hug():
        missing.append("priest/jar_run")
    if not given and not brace():
        missing.append("brace")
    for mark in [] if given else MARKS:
        path = ART / f"{mark}.png" if "eye" not in mark else ART.parents[1] / "bear/pose" / f"{mark.removeprefix('mark_')}.png"
        if path.is_file():
            Image.open(path).convert("RGBA").save(GAME / "ui" / f"{mark}.png", optimize=True)
        else:
            missing.append(mark)
    table = json.loads((GAME / "props/props.json").read_text())
    for prop, (up, flat) in PROPS.items():
        if given and prop not in given:
            continue
        if not (ART / f"{prop}.png").is_file():
            missing.append(prop)
            continue
        a = read(ART / f"{prop}.png")
        ys, xs = np.nonzero(a[..., 3])
        a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        prop = prop.removeprefix("small/")
        table[prop] = {"foot": [a.shape[1] // 2, a.shape[0] - up], "radius": 0, "see": True} | ({"flat": True} if flat else {})
        Image.fromarray(a).save(GAME / "props" / f"{prop}.png", optimize=True)
        print(f"props/{prop} {a.shape[1]}x{a.shape[0]}")
        if prop == "lean_blanket":
            Image.fromarray(join(a, TWO)).save(GAME / "props" / f"{prop}_two.png", optimize=True)
            table[f"{prop}_two"] = {**table[prop], "foot": [a.shape[1] // 2 - TWO[1] + TWO[0], a.shape[0] - up]}
    (GAME / "props/props.json").write_text(json.dumps(table))
    if missing:
        print("아직 그림이 없는 것:", " ".join(missing))


if __name__ == "__main__":
    main()
