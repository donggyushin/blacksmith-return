"""게임의 시트에서 한 칸을 그대로 잘라 PixelLab 에 주고 받은 동작들을 시트로 묶습니다. 칸(256) 안의 자리가 처음부터 맞아 있어, 자리를 맞추는 일이 없습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/loose_sheets.py [이름/동작]... [--look <그림>]

줄은 S SE E NE N NW W SW 입니다(village_sheets.py 와 같은 규칙). 장은 그림 폴더의 round-2026-12-29-village/ 에 방향마다 한 폴더씩 0.png(준 그림), 1.png, ... 로 있습니다.
냄비를 쓴 졸개(porter_pot)는 자루를 멘 졸개(porter)의 장마다 머리를 찾아 게임의 냄비(pot_sheets.py)를 얹은 것입니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import pot_sheets
from village_sheets import clean

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-village"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
ROWS, CELL = "S SE E NE N NW W SW".split(), 256
SIDE = {"SE": "E", "NE": "E", "NW": "-E", "W": "-E", "SW": "-E"}      # 옆모습 하나로 비스듬한 쪽까지 채움. "-" 는 뒤집음
# 인물/동작: {방향: (폴더, 쓸 장)}. 적지 않은 줄은 비워 둡니다
SHEETS = {
    "hero_bare/stretch": {"S": ("hero_stretch/frames", range(17))},      # 자고 일어나 기지개를 켬
    "smith_apron/work": {"W": ("smith_work/work_W", [0, 1, 2, 3, 3, 4, 5, 7, 9, 11, 12, 13, 15])} | {d: "-W" if d in ("N", "NE", "E", "SE") else "W" for d in ROWS if d != "W"},      # 모루에 작은 망치질. 일곱째 장(6)에서 닿습니다
    "elf/swing": {"S": ("swing/small", range(1, 17))},      # 그네에 앉아 발을 흔듦. 앉은 자리는 칸의 (128, 140) 입니다. 머리와 몸통은 서 있는 그림의 것이라 크기가 같습니다
    "porter/idle": {"S": ("bandits/sack/idle_S", range(8)), "E": ("bandits/sack/idle_E", range(8)), "N": ("bandits/sack/idle_N", range(8))} | SIDE,      # 숯 자루를 멘 졸개
    "porter/walk": {"S": ("bandits/sack/walk_S", range(3, 15)), "E": ("bandits/sack/walk_E", range(1, 10)), "N": ("bandits/sack/walk_N", range(1, 14))} | SIDE,
}
POTS = ["idle", "walk"]


def cell(path):
    return clean(Image.open(path))


def rows_of(how):
    """줄마다의 장들. "-W" 처럼 적은 줄은 그 줄을 뒤집은 것입니다."""
    drawn = {d: [cell(ART / row[0] / f"{i}.png") for i in row[1]] for d, row in how.items() if not isinstance(row, str)}
    for d, row in how.items():
        if isinstance(row, str):
            drawn[d] = [a[:, ::-1] if row[0] == "-" else a for a in drawn[row.lstrip("-")]]
    return drawn


def bind(drawn):
    sheet = np.zeros((CELL * len(ROWS), CELL * max(map(len, drawn.values())), 4), np.uint8)
    for d, pages in drawn.items():
        for i, a in enumerate(pages):
            sheet[ROWS.index(d) * CELL:(ROWS.index(d) + 1) * CELL, i * CELL:(i + 1) * CELL] = a
    return sheet


def potted(sheet):
    """장마다 붉은 두건을 찾아 냄비를 씌웁니다."""
    pots = Image.open(OUT / "pot/pot.png").convert("RGBA")
    wide, high = pot_sheets.SIZE
    models = {way: pot_sheets.model(np.array(Image.open(ART / f"bandits/ref/sword_{way}.png").convert("RGBA")))[0] for way in "SEN"}
    out = Image.fromarray(sheet)
    for j, d in enumerate(ROWS):
        way, turned = (d, False) if d in "SN" else ("E", "W" in d)
        pot = pots.crop(("SEN".index(way) * wide, 0, ("SEN".index(way) + 1) * wide, high))
        for i in range(sheet.shape[1] // CELL):
            one = sheet[j * CELL:(j + 1) * CELL, i * CELL:(i + 1) * CELL]
            if not one[..., 3].any():
                continue
            if turned:
                one = one[:, ::-1]
            x, y, lean = pot_sheets.find(one, models[way], 15)
            page = Image.new("RGBA", (CELL, CELL))
            page.paste(pot, (x - pot_sheets.MIDDLE[0], y - pot_sheets.MIDDLE[1]))
            if lean:
                page = page.rotate(-lean, Image.NEAREST, center=(x, y))
            if turned:
                page = page.transpose(Image.FLIP_LEFT_RIGHT)
            out.alpha_composite(page, (i * CELL, j * CELL))
    return np.array(out)


def save(name, sheet):
    (OUT / name).parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(OUT / f"{name}.png", optimize=True)
    print(name, f"{sheet.shape[1]}x{sheet.shape[0]}", {d: int(sum(sheet[j * CELL:(j + 1) * CELL, i * CELL:(i + 1) * CELL, 3].any() for i in range(sheet.shape[1] // CELL))) for j, d in enumerate(ROWS)})


if __name__ == "__main__":
    look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
    given = [a for a in sys.argv[1:] if not a.startswith("--") and a != look]
    made = []
    for name, how in SHEETS.items():
        if given and name not in given:
            continue
        made.append((name, bind(rows_of(how))))
        if name.startswith("porter/") and name.split("/")[1] in POTS:
            made.append((name.replace("porter/", "porter_pot/"), potted(made[-1][1])))
    for name, sheet in made:
        save(name, sheet)
    if look:
        page = Image.new("RGBA", (max(s.shape[1] for _, s in made), CELL * len(ROWS) * len(made)), (96, 112, 84, 255))
        for k, (_, sheet) in enumerate(made):
            page.alpha_composite(Image.fromarray(sheet), (0, k * CELL * len(ROWS)))
        page.convert("RGB").save(look)
