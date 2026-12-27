"""우두머리의 방의 소품 그림을 게임에 넣고 assets/props/props.json 에 더합니다. 놓는 자리는 lair.py 에 적습니다.

    uv run --no-project --with pillow --with numpy python tools/art/lair_props.py <그림 폴더> <게임의 props 폴더> <지도의 그림 폴더>

그림은 게임에 넣을 크기 그대로 그려져 있어 줄이거나 자르지 않습니다. 금고의 닫힌 그림과 열린 그림은 몸통이 같은 자리에 오도록 아래쪽 가운데를 맞춥니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ART, TO, MAP = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
# 이름: 밑동의 반지름. 발은 그림의 아래쪽 가운데이고, 넓은 물건일수록 앞쪽 밑변보다 안쪽(위)에 둡니다
ROW = {"lair_bed": 98, "lair_tub": 44, "lair_desk": 74, "lair_box": 50, "lair_box_open": 50, "lair_stolen": 84, "lair_sword": 0, "lair_map": 0}
ON_WALL = ["lair_map"]      # 벽에 걸린 것은 바닥에 그림자를 깔지 않습니다
table = json.loads((TO / "props.json").read_text())
for name, radius in ROW.items():
    a = np.array(Image.open((MAP if name in ON_WALL else ART) / f"{name}.png").convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)      # 반투명한 테두리는 어두운 굴에서 뿌옇게 보입니다
    a[a[..., 3] == 0] = 0
    solid = a[..., 3] > 0
    low = int(np.where(solid.any(1))[0].max())
    base = np.where(solid[int(low * 0.85):low + 1].any(0))[0]
    Image.fromarray(a).save(TO / f"{name}.png", optimize=True)
    table[name] = {"foot": [int((base.min() + base.max()) / 2), low - int(radius * 0.6 * 0.7) if radius else low], "radius": radius, "cover": False}
    if name in ON_WALL:
        table[name]["see"] = True
    print(name, a.shape[1::-1], table[name])
(TO / "props.json").write_text(json.dumps(table))
