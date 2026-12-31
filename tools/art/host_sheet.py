"""서리 싸움터에 서 있는 갑옷의 그림(세 가지 x 여덟 방향)과 투구 틈의 푸른빛을 한 장으로 묶습니다: assets/host/suits.png 와 suits.json.
몇백 벌을 한꺼번에 그리므로, 그림을 바꿔 가며 그리느라 느려지지 않게 한 장에 모읍니다(world/host.gd).

    uv run --no-project --with pillow --with numpy python tools/art/host_sheet.py <그림 폴더(round-2026-12-29-north/frost/still)> game/assets/host

어디에 어느 갑옷이 서는지는 frost_field.py 의 ARMY 입니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

KINDS = ["shield", "spear", "bow"]
WAYS = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]      # 게임에서 도는 차례
WIDE = 2048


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
    sheet.save(out / "suits.png", optimize=True)
    (out / "suits.json").write_text(json.dumps(table, separators=(",", ":")))
    print("갑옷 한 장", sheet.size, "칸", len(cells))


if __name__ == "__main__":
    main()
