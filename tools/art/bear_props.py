"""곰이 들이받는 것들(바람막이 바위 셋, 마른 큰 나무 둘)의 성한 모습과 부서지는 모습을 게임에 넣고 assets/props/props.json 에 더합니다.

    uv run --no-project --with pillow --with numpy python tools/art/bear_props.py <재료 폴더(round-2026-12-29-north/pass/kit)> game/assets/props

- 바위: 성한 것 <이름>, 금이 간 것 <이름>_1, 무너져 밟고 다니는 돌무더기 <이름>_2. 나무: 선 것 <이름>, 부러져 누운 것 <이름>_1.
- 같은 물건의 모습들은 foot(땅에 닿는 점)이 같은 자리라, 게임이 그 자리에서 순간에 바꿔 끼웁니다(scripts/world/romp.gd).
- 부서지는 것이라 그늘을 땅의 그림에 굽지 않고 둥근 그림자를 깝니다(house 를 적지 않음). 바위는 밑동이 넓어 여느 물건처럼 셈하면 그림자가 너무 커지므로 너비를 적습니다(shadow).
- 바람을 막는 자리 lee 는 땅을 만드는 쪽이 적습니다. 이 도구는 이미 적힌 lee 를 지우지 않습니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

# 이름: [재료의 이름, 땅에 닿는 점의 가로 자리, 그 점이 그림의 아래 끝에서 올라온 만큼, 막는 반지름]. see 는 사람이 뒤에 서도 비치지 않는 낮은 것, flat 은 밟고 다니는 것입니다
SHADOW = 1.06      # 바위의 그림자의 반지름이 막는 반지름의 몇 배인지
PROPS = {
    "wind_rock_a": ("wind_rock_a_0", 165, 66, 136), "wind_rock_a_1": ("wind_rock_a_1", 165, 66, 136), "wind_rock_a_2": ("wind_rock_a_2", 165, 40, 0, "see", "flat"),
    "wind_rock_b": ("wind_rock_b_0", 130, 54, 110), "wind_rock_b_1": ("wind_rock_b_1", 130, 54, 110), "wind_rock_b_2": ("wind_rock_b_2", 130, 33, 0, "see", "flat"),
    "wind_rock_c": ("wind_rock_c_0", 100, 40, 84), "wind_rock_c_1": ("wind_rock_c_1", 100, 40, 84), "wind_rock_c_2": ("wind_rock_c_2", 100, 26, 0, "see", "flat"),
    "snag_a": ("snag_a_0", 120, 34, 62), "snag_a_1": ("snag_a_1", 88, 34, 40, "see"),
    "snag_b": ("snag_b_0", 93, 28, 48), "snag_b_1": ("snag_b_1", 57, 26, 30, "see"),
}


def main():
    kit, to = Path(sys.argv[1]), Path(sys.argv[2])
    table = json.loads((to / "props.json").read_text())
    for name, (source, x, up, radius, *marks) in PROPS.items():
        a = np.array(Image.open(kit / f"{source}.png").convert("RGBA"))
        a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
        a[a[..., 3] == 0] = 0
        row = {"foot": [x, a.shape[0] - up], "radius": radius, "cover": False} | {mark: True for mark in marks}
        if name.startswith("wind_rock") and radius:
            row["shadow"] = round(radius * SHADOW)
        if "lee" in table.get(name, {}):
            row["lee"] = table[name]["lee"]
        table[name] = row
        Image.fromarray(a).save(to / f"{name}.png", optimize=True)
    (to / "props.json").write_text(json.dumps(table))
    print("넣음", len(PROPS))


if __name__ == "__main__":
    main()
