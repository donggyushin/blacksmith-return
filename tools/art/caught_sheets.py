"""붉은 안개 숲에서 붙잡힌 사람의 그림을 묶습니다: 늑대에게 발목을 물려 끌려가는 토비와 에일라(dragged), 거미줄에 감긴 네 사람(webbed).

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/caught_sheets.py [--look <그림>]

받은 장은 그림 폴더의 round-2026-12-29-north/pixellab/raw/caught/ 에 0.png(준 그림), 1.png, ... 로 있습니다. 칸은 256 이고 둘 다 되풀이하는 여덟 장입니다.
- webbed  남쪽 한 줄뿐입니다. 묶이면 누구나 앞을 봅니다. 발의 자리는 서 있는 그림과 같습니다.
- dragged 여덟 줄이고, 줄은 발이 향하는 쪽, 곧 늑대가 있는 쪽입니다. 왼쪽 세 줄은 오른쪽을 뒤집은 것입니다.
          물린 발목이 줄마다 늘 같은 자리(ANKLE)에 오게 맞춰 두었으므로, 그 자리를 늑대의 입에 놓으면 몸이 발목에 매달려 끌려갑니다.
늑대의 입이 있는 자리(끌고 가는 동작 tug 의 장마다)와 ANKLE 은 wolf/jaws.json 에 적습니다: {"tug": [줄 8개 → 장마다 [x, y]], "ankle": [줄 8개 → [x, y]]}. 모두 칸 안의 px 입니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from loose_sheets import CELL, OUT, ROWS, bind, save
from village_sheets import clean

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/pixellab/raw/caught"
FRAMES = range(1, 9)
WEBBED = {"hero_bare": "hero", "reed": "reed", "elf": "elf", "priest": "priest"}
CUT = (32, 16)      # 서 있는 칸에서 오려 준 자리의 왼쪽 위
MIRROR = {"NW": "NE", "W": "E", "SW": "SE"}
ANKLE = {"S": (128, 206), "SE": (212, 198), "E": (228, 170), "NE": (212, 104), "N": (128, 38)}
# 받은 장(1~8)마다 물린 발목의 자리. 눈으로 짚은 것입니다. 다른 발은 허공을 찹니다
BITTEN = {
    ("priest", "S"): [(133, 162), (139, 163), (140, 150), (129, 141), (126, 141), (107, 154), (134, 162), (124, 162)],
    ("priest", "SE"): [(184, 168), (181, 168), (172, 161), (194, 136), (198, 158), (192, 160), (190, 168), (190, 166)],
    ("priest", "E"): [(200, 145), (200, 133), (187, 112), (188, 118), (189, 106), (203, 136), (200, 143), (205, 138)],
    ("priest", "NE"): [(206, 100), (198, 91), (185, 80), (170, 73), (186, 84), (203, 100), (205, 100), (206, 100)],
    ("priest", "N"): [(114, 86), (107, 73), (103, 81), (98, 88), (101, 81), (108, 71), (111, 86), (131, 71)],
    ("elf", "S"): [(131, 166), (118, 166), (120, 148), (126, 136), (128, 140), (150, 164), (140, 167), (131, 166)],
    ("elf", "SE"): [(200, 153), (188, 156), (178, 151), (173, 135), (193, 133), (203, 153), (201, 155), (200, 155)],
    ("elf", "E"): [(225, 141), (223, 141), (210, 138), (203, 126), (218, 120), (223, 133), (223, 130), (221, 138)],
    ("elf", "NE"): [(189, 75), (183, 71), (196, 79), (200, 83), (200, 82), (200, 81), (200, 81), (200, 81)],
    ("elf", "N"): [(118, 48), (118, 48), (118, 48), (120, 48), (122, 48), (121, 47), (120, 48), (119, 48)],
}
JAWS = {
    "S": [(127, 200), (124, 197), (120, 198), (122, 199), (124, 199), (129, 200), (132, 200), (130, 197)],
    "SE": [(185, 187), (176, 188), (173, 187), (171, 183), (176, 183), (186, 188), (190, 192), (191, 190)],
    "E": [(208, 178), (203, 177), (203, 175), (208, 173), (216, 173), (218, 172), (221, 173), (216, 175)],
    "NE": [(190, 166), (184, 166), (184, 166), (190, 167), (196, 167), (203, 167), (201, 167), (200, 166)],
    "N": [(125, 130)] * 8,
}


def cell(name, i):
    """받은 장 하나. 둘레에 튄 점은 지웁니다."""
    return clean(Image.open(ART / name / f"{i}.png"), alone=True)


def moved(a, dx, dy):
    """칸 안의 그림을 옮깁니다. 칸을 벗어나는 점이 있으면 멈춥니다."""
    ys, xs = np.nonzero(a[..., 3])
    assert xs.min() + dx >= 0 and xs.max() + dx < CELL and ys.min() + dy >= 0 and ys.max() + dy < CELL, (xs.min() + dx, xs.max() + dx, ys.min() + dy, ys.max() + dy)
    out = np.zeros_like(a)
    out[ys + dy, xs + dx] = a[ys, xs]
    return out


def webbed(who):
    pages = []
    for i in FRAMES:
        page = Image.new("RGBA", (CELL, CELL))
        page.paste(Image.fromarray(cell(f"webbed/{who}", i)), CUT)
        pages.append(np.array(page))
    return bind({"S": pages})


def dragged(who):
    drawn = {}
    for d, spot in ANKLE.items():
        drawn[d] = [moved(cell(f"dragged/{who}_{d}", i), spot[0] - x, spot[1] - y) for i, (x, y) in zip(FRAMES, BITTEN[who, d])]
    for left, right in MIRROR.items():
        drawn[left] = [a[:, ::-1] for a in drawn[right]]
    return bind(drawn)


def turned(spots, d):
    """그 줄의 자리들. 왼쪽 줄은 오른쪽을 뒤집은 것입니다."""
    return [[CELL - 1 - x, y] for x, y in spots[MIRROR[d]]] if d in MIRROR else [list(spot) for spot in spots[d]]


def main():
    for who, folder in WEBBED.items():
        save(f"{who}/webbed", webbed(folder))
    for who in ("priest", "elf"):
        save(f"{who}/dragged", dragged(who))
    table = {"tug": [turned(JAWS, d) for d in ROWS], "ankle": [turned({k: [v] for k, v in ANKLE.items()}, d)[0] for d in ROWS]}
    (OUT / "wolf/jaws.json").write_text(json.dumps(table) + "\n")
    if "--look" in sys.argv:
        look(Path(sys.argv[sys.argv.index("--look") + 1]), table)


def look(path, table):
    """늑대의 입에 발목을 놓고 여덟 방향으로 겹쳐 봅니다. 늑대는 저마다 그 방향을 보고 뒷걸음칩니다."""
    foot, wolf = (128, 196), Image.open(OUT / "wolf/tug.png").convert("RGBA")
    for who in ("priest", "elf"):
        sheet, page = Image.open(OUT / f"{who}/dragged.png").convert("RGBA"), Image.new("RGB", (8 * 330, 8 * 300), (120, 150, 110))
        for j, d in enumerate(ROWS):
            back = (j + 4) % 8      # 늑대가 보는 쪽의 반대가 끌려가는 쪽
            for i in range(8):
                one = Image.new("RGBA", (330, 300))
                at = (165 - foot[0], 170 - foot[1] + 30)
                (mx, my), (ax, ay) = table["tug"][j][i], table["ankle"][back]
                big = Image.new("RGBA", (900, 900))
                big.alpha_composite(sheet.crop((i * CELL, back * CELL, (i + 1) * CELL, (back + 1) * CELL)), (300 + mx - ax, 300 + my - ay))
                big.alpha_composite(wolf.crop((i * CELL, j * CELL, (i + 1) * CELL, (j + 1) * CELL)), (300, 300))
                one = big.crop((300 - at[0] - (40 if "E" in d else -40 if "W" in d else 0) * -1, 300 - at[1], 300 - at[0] - (40 if "E" in d else -40 if "W" in d else 0) * -1 + 330, 300 - at[1] + 300))
                page.paste(one, (i * 330, j * 300), one)
        page.save(path.with_name(f"{path.stem}_{who}.png"))


if __name__ == "__main__":
    main()
