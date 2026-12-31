"""서리 싸움터에 서 있는 갑옷의 그림(세 가지 x 여덟 방향)과 투구 틈의 푸른빛, 해가 뜰 때 동쪽을 보고 두 손을 내밀었다가 무너지는 장들을 한 장으로 묶습니다: assets/host/suits.png 와 suits.json.
몇백 벌을 한꺼번에 그리므로, 그림을 바꿔 가며 그리느라 느려지지 않게 한 장에 모읍니다(world/host.gd).

    uv run --no-project --with pillow --with numpy python tools/art/host_sheet.py <그림 폴더(round-2026-12-29-north/frost/still)> game/assets/host

어디에 어느 갑옷이 서는지는 frost_field.py 의 ARMY 입니다.
손을 내밀고 무너지는 장은 걸어 다니는 갑옷의 시트(assets/characters/armour_*. armour_sheets.py)의 동쪽 줄에서 오리므로, 그 시트를 다시 묶으면 이것도 다시 묶습니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

KINDS = ["shield", "spear", "bow"]
WAYS = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]      # 게임에서 도는 차례
WIDE = 2048
BODIES = Path(__file__).resolve().parents[2] / "game/assets/characters"
CELL = {"shield": (272, 136, 220)}                     # 그 시트의 한 칸의 크기와 발의 자리. 적지 않은 것은 (256, 128, 212) 입니다
EAST = 2                                               # 시트에서 동쪽의 줄
DAWN = [("warm", k) for k in range(3)] + [("crumble", k) for k in range(1, 8)]      # 무기를 내려놓고 손을 내미는 세 장, 손을 내리고 편히 섰다가 무너지는 일곱 장(host.gd 의 REACH, LAIN)


def main():
    still, out = Path(sys.argv[1]), Path(sys.argv[2])
    at = json.loads((still / "still.json").read_text())
    table, cells = {kind: [] for kind in KINDS}, []
    for kind in KINDS:
        for way in WAYS:
            body = Image.open(still / f"{kind}_{way}.png").convert("RGBA")
            a = np.array(body)
            a[a[..., 3] < 128] = 0
            a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
            cells.append([kind, way, "body", Image.fromarray(a), at[f"{kind}_{way}"]["at"]])
            if at[f"{kind}_{way}"]["eyes"]:      # 빛만 있는 작은 조각이라 네모를 바짝 오립니다
                eyes = Image.open(still / f"{kind}_{way}_eyes.png").convert("RGBA")
                box = eyes.getchannel("A").getbbox()
                foot = at[f"{kind}_{way}"]["at"]
                cells.append([kind, way, "eyes", eyes.crop(box), [foot[0] - box[0], foot[1] - box[1]]])
        side, fx, fy = CELL.get(kind, (256, 128, 212))
        for k, (motion, frame) in enumerate(DAWN):
            one = Image.open(BODIES / f"armour_{kind}/{motion}.png").convert("RGBA").crop((frame * side, EAST * side, (frame + 1) * side, (EAST + 1) * side))
            box = one.getchannel("A").getbbox()
            cells.append([kind, "dawn", k, one.crop(box), [fx - box[0], fy - box[1]]])
    spots, x, y, tall = {}, 2, 2, 0
    for kind, way, part, image, foot in sorted(cells, key=lambda cell: -cell[3].height):
        if x + image.width + 2 > WIDE:
            x, y, tall = 2, y + tall + 4, 0
        spots[kind, way, part] = [x, y, image.width, image.height, *foot]
        x, tall = x + image.width + 4, max(tall, image.height)
    sheet = Image.new("RGBA", (WIDE, y + tall + 2))
    for kind, way, part, image, _ in cells:
        sheet.paste(image, tuple(spots[kind, way, part][:2]))
    for kind in KINDS:
        table[kind] = [{"body": spots[kind, way, "body"]} | ({"eyes": spots[kind, way, "eyes"]} if (kind, way, "eyes") in spots else {}) for way in WAYS]
        table[kind + "_dawn"] = [spots[kind, "dawn", k] for k in range(len(DAWN))]
    sheet.save(out / "suits.png", optimize=True)
    (out / "suits.json").write_text(json.dumps(table, separators=(",", ":")))
    print("갑옷 한 장", sheet.size, "칸", len(cells))


if __name__ == "__main__":
    main()
