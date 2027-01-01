"""넷째 날의 갈림길과 셋이 맞는 첫 저녁에만 쓰는 몸짓을 묶습니다. 대본(그림 폴더의 round-2026-12-29-north/SCRIPT_day4.md)의 10~14 입니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/fork_sheets.py [인물/동작]... [--look <그림>]      물건은 props 라고 적습니다

장은 그림 폴더의 round-2026-12-29-north/pixellab/raw/fork/<이름>/ 에 0.png(준 그림)부터 있습니다. 게임의 시트에서 칸을 잘라 준 것이라 서 있는 그림과 자리가 같습니다(같은 폴더의 src9/cut.py).
한 자리에서 한 장면만 쓰는 것이라 줄이 하나뿐입니다(elf/accept 는 동쪽의 그림 하나). 한 줄뿐인 시트는 어느 쪽을 보든 그 줄이 나옵니다. 주인공만은 남쪽을 보게 한 뒤에 씁니다.
손에 든 눈뭉치는 분홍 공을 쥐여 뽑아, 그 자리에 게임에서 날아가는 것과 같은 눈뭉치를 그립니다(snow_sheets.py 와 같은 방법).

건네는 차례와 두 사람의 사이(발에서 발까지. 같은 높이에 섭니다):
    우산    토비(priest/gift, 서쪽)는 에일라(elf/accept, 동쪽)의 오른쪽 100. 에일라가 쥐는 장(accept 의 3)에 토비를 gift 의 0 으로 되돌립니다
            눈에 꽂아 둔 우산(물건 umbrella_gold)은 에일라의 발에서 (+43, -1). 펼 때(elf/parasol, 남쪽) 셋째 장까지 거기에 있고, 넷째 장에 치웁니다
    눈뭉치  에일라(elf/give, 서쪽)는 모루(hero_bare/take, 동쪽)의 오른쪽 102. 눈뭉치는 한 사람의 시트에만 그려져 있습니다:
            give 의 마지막 장과 take 의 마지막 장이 함께 쥔 모습이고, 놓는 순간 에일라를 let 으로, 모루를 keep 으로 같은 장에 바꿉니다
    그릇    리드(reed/cover, 남서쪽)는 그릇의 밑에서 (+57, -7), 토비(priest/ears, 남쪽)는 눈뭉치를 얹은 그릇의 밑에서 (0, -44)
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
from loose_sheets import OUT
from snow_sheets import ball, patch, rinse, wipe

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/pixellab"
RAW = ART / "raw/fork"
PROPS = OUT.parent / "props"
SMALL = ART / "src9/small"
BALL = 23                                              # 손에 든 눈뭉치의 지름. 장마다 같아야 숨 쉬듯 부풀어 보이지 않습니다

# 시트: (폴더, 오린 네모의 왼쪽 위가 칸의 어디였는지, 쓸 장, 그 밖의 손질)
#   hold 눈뭉치를 쥔 장    drop 눈뭉치를 지우기만 할 장    clear {장: [(왼쪽, 위, 오른쪽, 아래), ...]} 그 네모를 지움(떠 있는 우산, 건네는 사람의 팔)
#   cut {장: 다각형} 그 안을 지우고 잘린 손의 테두리를 닫음    cloth {장: (네모, 빛깔표)} 우산의 천을 겨자색으로    gear {장: (활과 칼이 밀린 만큼, 화살통이 밀린 만큼, 펼친 우산의 앞인지)} 뽑으면서 사라진 활과 화살통과 짧은 칼
#   fist {장: 자리} 우산에 가려 그려지지 않은 손을 쥔 주먹으로 그림
#   boots {장: 네모} 떨어뜨린 잎을 지우고 준 그림의 신발로 메움
#   rows [줄, ...] 여덟 방향의 시트로 묶어, 이 줄들에 같은 그림을 둠. 적지 않으면 한 줄짜리 시트입니다. 걷는 그림은 가는 쪽의 줄이 없으면 보이지 않습니다
CANOPY = (0, 0, 176, 116)
EASTWARD = (1, 2, 3)                                   # 남동, 동, 북동. 동쪽 길이 조금씩 오르내립니다
HERE = (0, 0)
SHEETS = {
    "priest/gift": ("gift2_w", (20, 26), [0, 1, 3, 4, 5, 6, 7, 8], {}),                               # 짐에서 겨자색 우산을 뽑아 두 손으로 내밂
    "elf/accept": ("accept_e", (44, 20), [0, 1, 2, 4, 5, 6, 7, 8], {
        "clear": {1: [(150, 0, 184, 216)], 2: [(137, 0, 184, 216)], 4: [(150, 0, 184, 216)]},
        "cloth": {4: ((110, 58, 150, 184), "shut"), **{i: ((96, 58, 134, 184), "shut") for i in (5, 6, 7, 8)}}}),      # 두 손으로 받아 가슴 앞에 세워 안음
    "elf/give": ("give_w", (28, 20), range(9), {"hold": range(9)}),                                   # 쪼그려 꼭꼭 누르던 눈뭉치를 들고 일어나 내밂
    "elf/let": ("let_w", (28, 20), range(9), {"drop": range(9), "clear": {0: [(40, 60, 50, 70)], 1: [(40, 60, 48, 69)]}}),      # 놓고 팔을 내림
    "elf/parasol": ("parasol_s", (40, -4), [0, 1, 2, 4, 5, 6, 7, 8], {
        "cut": {1: [(131, 92), (137, 92), (151, 186), (151, 216), (127, 216), (127, 196), (115, 193), (116, 182), (122, 158), (126, 134), (127, 118), (129, 104)],
                2: [(131, 92), (137, 92), (151, 186), (151, 216), (127, 216), (127, 197), (116, 193), (116, 182), (122, 158), (125, 134), (126, 118), (128, 104)]},
        "cloth": {4: ((60, 0, 106, 104), "shut"), 5: ((58, 0, 108, 106), "shut"), **{i: (CANOPY, "open") for i in (6, 7, 8)}},
        "fist": {2: (125, 116)},
        "gear": {1: ((9, 6), (4, 11), False), 2: ((13, 13), (9, 17), False), 4: (HERE, HERE, False), 5: (HERE, HERE, False), 6: (HERE, HERE, True), 7: (HERE, HERE, True), 8: (HERE, HERE, True)}}),      # 곁의 눈에 꽂아 둔 우산(물건 umbrella_gold)에 손을 뻗어, 뽑아 들고 폄
    "elf/sway": ("sway_s", (40, -4), range(9), {"cloth": {i: (CANOPY, "open") for i in range(9)}, "gear": {i: (HERE, HERE, True) for i in range(9)}}),      # 편 우산을 어깨에 얹고 웃음(되풀이)
    "elf_umbrella/walk": ("stroll_e", (40, -4), range(8), {"rows": EASTWARD, "cloth": {i: ((0, 0, 176, 64), "open") for i in range(8)}}),      # 우산을 쓰고 걷기. 갈아입혀서(dress) 걸려 보냅니다
    "elf_umbrella/idle": ("stroll_e", (40, -4), [0], {"rows": EASTWARD, "cloth": {0: ((0, 0, 176, 64), "open")}}),
    "hero_bare/take": ("take_e", (44, 20), range(5), {}),                                             # 두 손바닥을 내밂
    "hero_bare/keep": ("keep_e", (44, 20), range(9), {"hold": range(9)}),                             # 받은 눈뭉치를 가슴으로 가져와 들여다봄
    "hero_bare/lower": ("lower_n", (36, 20), range(7), {"rows": (4,), "hold": range(7)}),              # 벼랑 끝에서, 던지려고 들었던 눈뭉치를 천천히 내림(뒷모습)
    "hero_bare/laugh": ("laugh_s", (28, 20), [1, 3, 4, 5, 6, 7, 8], {}),                              # 웃음을 터뜨리고, 셋째 장부터 배를 잡고 웃음(되풀이)
    "reed/bonk": ("bonk_s", (36, 20), range(9), {}),                                                  # 뒤통수에 퍽
    "priest/sob": ("sob_s", (40, 20), range(9), {}),                                                  # 소매로 눈을 문지름(넷째 장부터 되풀이)
    "priest/note": ("note_s", (56, 50), range(9), {}),                                                # 앉아서 기도서에 적음(되풀이)
    "reed/cover": ("cover_sw", (28, 40), range(9), {}),                                               # 앉은 채 그릇을 집어 엎어 놓음. 그릇이 그림 안에 있습니다
    "priest/ears": ("ears_s", (28, 40), range(9), {"boots": {i: (80, 146, 120, 186) for i in (6, 7, 8)}}),      # 마른 잎 두 장을 꺼내 눈뭉치의 양옆에 꽂음. 여섯째 장에 물건 그릇을 잎 달린 것으로 바꿉니다
    "priest/peek": ("rise_priest", (28, 70), range(9), {}),                                           # 이부자리에서 일어나 앉아 뒤(북쪽)를 돌아봄
    "reed/peek": ("rise_reed", (28, 70), range(9), {}),
}
BED = ("hero_bare/bed", "bed_hero", (28, 118))         # 모루는 끝까지 잡니다. 한 장

# 겨자색 우산(umbrella_b)의 빛깔. 밝기의 문턱 → 빛깔. 뽑을 때마다 노랑이 조금씩 달라 하나로 맞춥니다
TONES = {
    "shut": [(0, "3a2212"), (44, "78421a"), (78, "b06c24"), (118, "e09a34"), (150, "f4be50"), (186, "fbd472")],
    "open": [(0, "5a3314"), (72, "8a541a"), (92, "a8661e"), (112, "c6842a"), (150, "f0b248"), (184, "fbd472")],      # 안쪽은 그늘집니다
}
LINE = (38, 20, 12, 255)
# 우산대를 쥔 주먹(넷째 장의 손과 같은 빛깔)
FIST = ["...ooooo...", "..owwppPo..", ".oswwwppPo.", ".oswwwrrro.", "osswwwppPo.", "osswwwrrro.", "oswwwwppPo.", ".oswwwrrro.", ".ossswpPPo.", "..ooooooo.."]
SKIN = {"o": (28, 12, 8), "w": (255, 250, 242), "s": (247, 207, 164), "p": (245, 220, 194), "P": (224, 160, 128), "r": (192, 80, 38)}


def area(shape, points):
    page = Image.new("1", (shape[1], shape[0]))
    ImageDraw.Draw(page).polygon(points, fill=1)
    return np.array(page)


def mustard(a, box, tones):
    """네모 안의 우산 천을 겨자색으로. 옷의 금빛 장식처럼 작은 조각은 그대로 둡니다."""
    c = a[..., :3].astype(int)
    high, low = c.max(-1), c.min(-1)
    hue = np.where(high > low, 60.0 * (c[..., 1] - low) / np.maximum(high - low, 1), 0)      # 붉은빛이 가장 센 점만 봅니다
    cloth = (a[..., 3] > 0) & (c[..., 0] == high) & (c[..., 2] == low) & (high - low > 48) & (high - low > high * 0.55) & (hue > (8 if tones == "shut" else 27)) & (hue < 56) & (high > (116 if tones == "shut" else 96))
    inside = np.zeros_like(cloth)
    inside[box[1]:box[3], box[0]:box[2]] = True
    cloth &= inside
    spots, count = ndimage.label(cloth, np.ones((3, 3)))
    sizes = ndimage.sum_labels(np.ones_like(spots), spots, range(1, count + 1))
    cloth = np.isin(spots, np.nonzero(sizes >= 30)[0] + 1)
    light = c @ np.array([0.30, 0.59, 0.11])
    for least, tone in TONES[tones]:
        a[cloth & (light >= least), :3] = [int(tone[i:i + 2], 16) for i in (0, 2, 4)]
    return cloth


def gear(a, shift, slid, over, cloth):
    """우산을 뽑으면서 사라진, 등에 멘 활과 화살통과 허리의 짧은 칼을 서 있는 그림에서 떼어 얹습니다. over 이면 펼친 우산의 천보다 앞에, 아니면 빈 데에만 그립니다."""
    was = np.array(Image.open(RAW / "parasol_s/0.png").convert("RGBA"))
    was[was[..., 3] < 128] = 0
    bow = [(57, 65), (65, 65), (65, 73), (71, 79), (71, 84), (67, 84), (65, 92), (67, 93), (70, 97), (69, 102), (66, 102), (60, 93), (59, 80), (61, 74), (57, 70)]
    arrows = [(106, 69), (113, 69), (118, 72), (118, 80), (115, 86), (112, 92), (110, 95), (107, 90), (106, 80)]
    blade = [(99, 118), (104, 118), (106, 126), (107, 129), (105, 132), (112, 165), (112, 172), (106, 172), (104, 160), (100, 134), (96, 129), (96, 126), (99, 125)]
    c = a[..., :3].astype(int)
    solid = a[..., 3] > 0
    free = ~solid
    if over:
        canopy = cloth | solid & (c.max(-1) < 112) & (c[..., 0] >= c[..., 2]) & (c[..., 0] >= c[..., 1]) & ndimage.binary_dilation(cloth, iterations=5)      # 천과 우산살
        body = solid & ~canopy & (c.max(-1) > 112)
        canopy &= ~ndimage.binary_dilation(body, np.ones((3, 3)))                           # 머리카락과 옷의 테두리
        shaft = area(a.shape, [(94, 99), (99, 99), (126, 48), (119, 46)])                  # 어깨에 얹은 우산대
        free |= canopy & ~shaft
    for points, (x, y), everywhere in ((bow, shift, False), (arrows, slid, False), (blade, shift, True)):
        on = np.roll(np.roll(area(was.shape, points) & (was[..., 3] > 0), y, 0), x, 1)
        moved = np.roll(np.roll(was, y, 0), x, 1)
        on &= True if everywhere else free
        a[on] = moved[on]


def clean(name, one, more):
    """받은 장 하나를 다듬은 그림."""
    a = np.array(Image.open(RAW / name / f"{one}.png").convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    if one in more.get("cut", {}):
        gone = area(a.shape, more["cut"][one]) & (a[..., 3] > 0)
        a[gone] = 0
        bare = (a[..., 3] > 0) & (a[..., :3].max(-1) > 90)
        a[gone & ndimage.binary_dilation(bare)] = LINE
    if one in more.get("boots", {}):
        left, top, right, low = more["boots"][one]
        was = np.array(Image.open(RAW / name / "0.png").convert("RGBA"))
        c = a[..., :3].astype(int)
        leaf = (a[..., 3] > 0) & (c[..., 0] - c[..., 1] > 84) & (c[..., 2] < 40) & (c[..., 0] < 215)
        skin = (a[..., 3] > 0) & (c[..., 1] > 130)
        box = np.zeros_like(leaf); box[top:low, left:right] = True
        leaf = ndimage.binary_dilation(leaf & box, np.ones((3, 3)), iterations=2) & box & ~ndimage.binary_dilation(skin)
        leaf |= box & (np.arange(a.shape[0])[:, None] >= 172)
        a[leaf] = was[leaf]
    for left, top, right, low in more.get("clear", {}).get(one, []):
        a[top:low, left:right] = 0
    cloth = mustard(a, *more["cloth"][one]) if one in more.get("cloth", {}) else np.zeros(a.shape[:2], bool)
    if one in more.get("gear", {}):
        gear(a, *more["gear"][one], cloth)
    if one in more.get("fist", {}):
        x, y = more["fist"][one]
        for dy, row in enumerate(FIST):
            for dx, tone in enumerate(row):
                if tone != ".":
                    a[y + dy, x + dx] = (*SKIN[tone], 255)
    held = one in more.get("hold", [])
    if not held and one not in more.get("drop", []):
        return a
    a, spot, gone = wipe(a, "elf", BALL if held else 0)
    out = Image.new("RGBA", (a.shape[1], a.shape[0]))
    if spot:
        out.alpha_composite(Image.fromarray(ball(BALL)), (max(0, round(spot[0] + 0.5 - BALL / 2)), max(0, round(spot[1] + 0.5 - BALL / 2))))
        print(f"  {name} {one}장: 눈뭉치 {spot[0]:.0f},{spot[1]:.0f} 본디 지름 {spot[2] * 2:.0f}")
    out.alpha_composite(Image.fromarray(a))
    out = np.array(out)
    patch(out, a, gone)
    rinse(out)
    return out


def cell(name, one, corner, more):
    a = clean(name, one, more)
    spots, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    sizes = ndimage.sum_labels(np.ones_like(spots), spots, range(1, count + 1))
    crumbs = np.isin(spots, np.nonzero(sizes < 24)[0] + 1)
    if crumbs.any():
        print(f"  {name} {one}장: 떨어진 점 {crumbs.sum()}개를 지움")
        a[crumbs] = 0
    page = Image.new("RGBA", (256, 256))
    x, y = corner
    page.alpha_composite(Image.fromarray(a[max(-y, 0):]), (x, max(y, 0)))
    return page


FEET = {"bowl_over": (15, 15), "bowl_over_ball": (20, 46), "bowl_over_ears": (20, 46), "umbrella_gold": (11, 99)}      # 물건마다 땅에 닿은 자리. 몸을 막지 않습니다


def props():
    """엎은 그릇 셋과 눈에 꽂아 둔 우산, 가방의 눈뭉치. src9/small.py 와 umbrella.py 가 만든 것입니다."""
    table = json.loads((PROPS / "props.json").read_text())
    for name, foot in FEET.items():
        Image.open(SMALL / f"{name}.png").convert("RGBA").save(PROPS / f"{name}.png", optimize=True)
        table[name] = {"foot": list(foot), "radius": 0, "cover": False, "see": True}
    (PROPS / "props.json").write_text(json.dumps(table))
    Image.open(SMALL / "icon_snowball.png").convert("RGBA").save(OUT.parent / "ui/icon_last_snowball.png", optimize=True)


def main():
    look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
    asked = [a for a in sys.argv[1:] if a != "--look" and a != look]
    strips = []
    for sheet, (name, corner, ones, more) in SHEETS.items():
        if asked and sheet not in asked:
            continue
        rows = more.get("rows", ())
        page = Image.new("RGBA", (256 * len(ones), 256 * (8 if rows else 1)))
        for i, one in enumerate(ones):
            for row in rows or (0,):
                page.paste(cell(name, one, corner, more), (i * 256, row * 256))
        (OUT / sheet).parent.mkdir(exist_ok=True)
        page.save(OUT / f"{sheet}.png", optimize=True)
        strips.append(page)
        print(sheet, len(ones))
    if not asked or BED[0] in asked:
        page = Image.new("RGBA", (256, 256))
        page.alpha_composite(Image.open(ART / f"src9/key/{BED[1]}.png").convert("RGBA"), BED[2])
        page.save(OUT / f"{BED[0]}.png", optimize=True)
        strips.append(page)
    if not asked or "props" in asked:
        props()
    if look:
        whole = Image.new("RGBA", (max(s.width for s in strips), sum(s.height for s in strips)), (118, 142, 178, 255))
        for i, strip in enumerate(strips):
            whole.alpha_composite(strip, (0, sum(s.height for s in strips[:i])))
        whole.save(look)


if __name__ == "__main__":
    main()
