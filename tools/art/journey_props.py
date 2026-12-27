"""여정(나루터까지 가는 길, 나루터)의 물건을 게임에 넣고 assets/props/props.json 에 더합니다. codex 가 그린 크기 그대로입니다.

    uv run --no-project --with pillow --with numpy python -I tools/art/journey_props.py <재료 폴더> <게임의 props 폴더>

발(foot)은 땅에 닿는 점입니다: 가로는 밑동의 가운데, 세로는 그림의 아래 끝에서 조금 위. 반지름(radius)은 몸이 지나가지 못하는 자리이고
0 이면 막지 않습니다(꽃, 풀). 화면에 도장처럼 찍어 땅과 하나로 굽는 것은 frontier.py 가 고릅니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

# 이름: (반지름, 발의 높이(아래 끝에서 px)). 표에 없는 것은 넣지 않습니다
PROPS = {
    "shroom_teal_big": (92, 34), "shroom_coral_big": (84, 32), "shroom_teal_mid": (44, 18), "shroom_coral_mid": (42, 18),
    "shroom_small_a": (0, 14), "shroom_small_b": (0, 14), "shroom_small_c": (0, 14), "fern_a": (0, 10), "fern_b": (0, 10), "log_moss": (58, 18), "falls_small": (84, 26),
    "arch_root_l": (74, 30), "arch_root_r": (74, 30),
    "flower_pink_a": (0, 10), "flower_pink_b": (0, 10), "flower_lavender_a": (0, 10), "flower_lavender_b": (0, 10), "flower_white_a": (0, 10), "flower_yellow_a": (0, 10), "flower_blue_a": (0, 10), "flower_blue_b": (0, 10),
    "rock_a": (42, 16), "rock_b": (62, 20), "rock_c": (92, 28), "rock_d": (30, 14), "crystal_a": (24, 10), "crystal_b": (38, 14), "crystal_c": (16, 8), "bush_a": (0, 12), "bush_b": (0, 12),
    "pine_a": (32, 16), "pine_b": (26, 14), "pine_c": (18, 10), "pine_d": (10, 8), "oak_a": (38, 18), "oak_b": (28, 14), "cherry": (30, 16),
    "dragon_skull": (150, 34), "rib_l_1": (30, 16), "rib_r_1": (30, 16), "rib_l_2": (27, 14), "rib_r_2": (27, 14), "rib_l_3": (23, 12), "rib_r_3": (23, 12), "dragon_spine": (96, 20), "dragon_tail": (0, 30),
    "column_a": (34, 16), "column_b": (34, 16), "column_c": (60, 18), "ruin_arch": (0, 22), "ruin_wall": (96, 24), "ruin_stone": (38, 16), "giant_head": (128, 34), "giant_hand": (62, 24),
    "gate": (0, 20), "griffin_l": (44, 18), "griffin_r": (44, 18), "pedestal": (26, 12), "signpost": (12, 8), "camp": (0, 30), "stairs_cliff": (0, 4),
    "stele": (32, 14),                                # 나루터의 비석. 배와 그 위의 셋이 새겨져 있습니다
}
# 뒤에 선 사람을 가려도 비치지 않고 둥근 그림자도 깔지 않는 것(prop.gd 의 see). 납작하거나 틈으로 뒤가 보입니다
SEE = {"stairs_cliff", "camp", "dragon_tail", "gate", "dragon_spine"}


def cut(image):
    """반투명한 테두리를 없애고 가장자리를 꼭 맞게 자릅니다."""
    a = np.array(image.convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    a[a[..., 3] == 0] = 0
    image = Image.fromarray(a)
    return image.crop(image.getbbox())


def row(name, image):
    """props.json 의 한 줄."""
    radius, up = PROPS[name]
    a = np.array(image.getchannel("A")) > 0
    base = np.where(a[int(image.height * 0.90):].any(0))[0]
    out = {"foot": [int((base.min() + base.max()) / 2), image.height - up], "radius": radius, "cover": False}
    if name in SEE:
        out["see"] = True
    return out


def main():
    kit, to = Path(sys.argv[1]), Path(sys.argv[2])
    table, missing = json.loads((to / "props.json").read_text()), []
    for name in PROPS:
        if not (kit / f"{name}.png").exists():
            missing.append(name)
            continue
        image = cut(Image.open(kit / f"{name}.png"))
        image.save(to / f"{name}.png", optimize=True)
        table[name] = row(name, image)
    (to / "props.json").write_text(json.dumps(table))
    print("넣음", len(PROPS) - len(missing), "아직 없음", missing)


if __name__ == "__main__":
    main()
