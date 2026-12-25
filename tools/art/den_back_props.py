"""돌아온 공터(den.py 의 BACK)의 소품을 게임에 넣고 assets/props/props.json 에 더합니다: 떨어뜨린 대검, 타 버린 장갑, 녹은 집게.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/den_back_props.py <그림 폴더> <게임의 assets 폴더>

대검은 우두머리가 놓치는 시트(chief/drop.png)의 마지막 장에서 오립니다. 그래서 chief_sheets.py 다음에 돌립니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ART, TO = Path(sys.argv[1]), Path(sys.argv[2])
CELL, FOOT, ZOOM = 256, (128, 200), 2                 # chief.gd 의 값
FLOOR = 8                                             # 우두머리의 발에서 대검이 놓인 줄까지(시트의 px). den.py 의 SWORD 와 같은 자리
table = json.loads((TO / "props/props.json").read_text())


def put(name: str, image: Image.Image, foot: tuple[int, int]) -> None:
    image.save(TO / f"props/{name}.png", optimize=True)
    table[name] = {"foot": [int(foot[0]), int(foot[1])], "radius": 0, "cover": False, "see": True}      # see: 바닥에 누운 것이라 둥근 그림자를 깔지 않습니다
    print(name, image.size, table[name])


def sword() -> None:
    sheet = Image.open(TO / "characters/chief/drop.png").convert("RGBA")
    cell = sheet.crop((sheet.width - CELL, 0, sheet.width, CELL))
    # 대검의 둘레를 넉넉히 두른 다음, 그 안에 든 장화의 어두운 색을 뺍니다. 칼날의 안쪽은 어두운 색도 대검입니다
    ring = Image.new("1", cell.size)
    ImageDraw.Draw(ring).polygon([(70, 208), (84, 192), (96, 200), (103, 189), (105, 189), (105, 196), (109, 196), (110, 189), (112, 189), (115, 197), (140, 191), (141, 189), (145, 189), (147, 193), (153, 193), (162, 190),
                                  (169, 190), (169, 198), (151, 199), (151, 204), (146, 204), (143, 200), (120, 206), (90, 210), (70, 210)], fill=1)
    blade = Image.new("1", cell.size)
    ImageDraw.Draw(blade).polygon([(72, 207), (92, 201), (114, 198), (144, 192), (148, 199), (116, 206), (90, 209)], fill=1)
    a = np.array(cell)
    r, b = a[..., 0].astype(int), a[..., 2].astype(int)
    grip = np.zeros(r.shape, bool)
    grip[193:199, 146:170] = True
    grip[190:193, 160:170] = True
    keep = (a[..., 3] > 0) & np.array(ring) & (np.array(blade) | grip | ((r > 150) & (r - b > 70)))
    labels, _ = ndimage.label(keep, np.ones((3, 3)))
    keep = labels == np.bincount(labels[labels > 0]).argmax()
    hole = ndimage.binary_fill_holes(keep) & ~keep      # 불꽃 사이로 비치던 장화
    a[hole] = (250, 140, 40, 255)
    keep |= hole
    a[~keep] = 0
    image = Image.fromarray(a)
    left, top, right, bottom = image.getbbox()
    image = image.crop((left, top, right, bottom)).resize(((right - left) * ZOOM, (bottom - top) * ZOOM), Image.NEAREST)
    put("den_greatsword", image, ((FOOT[0] - left) * ZOOM, (FOOT[1] + FLOOR - top) * ZOOM))


def lay(name: str, source: str, turn: float, long: int, squash=0.62) -> None:
    """선 그림을 turn 도 돌리고 세로로 눌러 바닥에 눕힙니다. long 은 게임에서의 긴 쪽의 길이(px)입니다."""
    image = Image.open(ART / f"{source}.png").convert("RGBA")
    colors = image.convert("RGB").quantize(20)
    big = image.resize((image.width * 8, image.height * 8), Image.NEAREST).rotate(turn, expand=True)
    big = big.crop(big.getchannel("A").getbbox())
    k = long / max(big.width, big.height)
    small = big.resize((round(big.width * k), round(big.height * k * squash)), Image.BOX)
    a = np.array(small)
    solid = a[..., 3] > 120
    flat = np.array(small.convert("RGB").quantize(palette=colors, dither=0).convert("RGB"))
    out = np.dstack([flat, np.where(solid, 255, 0)]).astype(np.uint8)
    out[~solid] = 0
    # 흐려진 테두리를 한 겹 어둡게 하여 다른 소품과 같은 외곽선을 줍니다
    edge = solid & ~ndimage.binary_erosion(solid)
    out[edge, :3] = (out[edge, :3] * 0.45).astype(np.uint8)
    put(name, Image.fromarray(out), (out.shape[1] // 2, out.shape[0] - 5))


sword()
lay("den_glove", "glove_a", -35, 44)
lay("den_glove2", "glove_b", 75, 44)
lay("den_tongs", "tongs", -20, 86)
(TO / "props/props.json").write_text(json.dumps(table))
