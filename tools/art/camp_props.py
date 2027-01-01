"""나루터의 하룻밤에 쓰는 야영 물건(천막, 주전자, 통나무, 장작, 등짐)을 게임에 넣고 assets/props/props.json 에 더합니다. codex 가 그린 크기 그대로입니다.

    uv run --no-project --with pillow --with numpy python -I tools/art/camp_props.py <그린 폴더(round-2026-12-28-camp/kit)> <게임의 props 폴더>

놓는 자리는 ferry_camp.py 의 GEAR 이고, 밤에만 나타나므로 맵 json 의 props 에는 들어가지 않습니다(scripts/world/camp.gd).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

# 이름: (몸이 지나가지 못하는 반지름, 발의 높이(그림의 아래 끝에서 px)). 천막은 깊이가 있어 발을 바닥의 가운데로 올려 잡습니다. 주전자는 모닥불 위에 걸리므로, 불꽃이 앞에서 타오르게 발을 불보다 뒤로 잡습니다
PROPS = {
    "tent_a": (82, 34), "tent_b": (82, 34), "tent_c": (82, 34), "kettle": (56, 18),
    "log_seat_a": (72, 20), "log_seat_b": (54, 20), "firewood": (42, 14), "bigpack": (34, 14),
    "cup": (0, 3), "cup_down": (0, 3),      # 더운물을 담은 나무 컵과, 놀라서 엎지른 컵. 그림 폴더의 round-2026-12-28-camp/cups.py 가 그립니다
}


def main():
    kit, to = Path(sys.argv[1]), Path(sys.argv[2])
    table = json.loads((to / "props.json").read_text())
    for name, (radius, up) in PROPS.items():
        a = np.array(Image.open(kit / f"{name}.png").convert("RGBA"))
        a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
        a[a[..., 3] == 0] = 0
        image = Image.fromarray(a)
        image = image.crop(image.getbbox())
        image.save(to / f"{name}.png", optimize=True)
        table[name] = {"foot": [image.width // 2, image.height - up], "radius": radius, "cover": False}
    (to / "props.json").write_text(json.dumps(table))
    print("넣음", {name: (Image.open(to / f"{name}.png").size, table[name]["foot"]) for name in PROPS})


if __name__ == "__main__":
    main()
