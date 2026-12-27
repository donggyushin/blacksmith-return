"""굴의 소품 그림을 게임에 넣고 assets/props/props.json 에 더합니다.

    uv run --no-project --with pillow --with numpy python tools/art/cave_props.py <그림 폴더> <게임의 props 폴더> [cave|den|exit]

그림은 투명한 가장자리를 잘라 냅니다. 발(foot)은 아래쪽 밑동의 한가운데이고, 키(height)에 맞춰 줄입니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ART, TO = Path(sys.argv[1]), Path(sys.argv[2])
# 이름: (게임에서의 높이 px, 밑동의 반지름, 뒤에 숨을 수 있는지). 숨는 것의 반지름은 sneak_plan.py 의 RADIUS 와 같아야 합니다
CAVE = {
    "pillar1": (235, 58, True), "pillar2": (225, 58, True), "boulder1": (165, 84, True), "boulder2": (160, 84, True), "crates_big": (175, 84, True), "cart": (160, 90, True),
    "rock1": (88, 40, False), "rock2": (92, 40, False), "rock3": (84, 40, False), "rock4": (90, 40, False), "stalagmite1": (150, 26, False), "stalagmite2": (135, 26, False),
    "crates": (118, 52, False), "barrel": (92, 28, False), "bedroll": (72, 0, False),
}
DEN = {                                               # 큰 공터(den.py)의 소품. 모닥불은 게임의 화로와 같은 규칙으로 몸을 막습니다
    "campfire": (62, 0, False), "log_seat": (44, 0, False), "weapon_rack": (150, 50, False), "loot": (120, 60, False), "banner": (230, 14, False), "table": (95, 48, False),
}
# 나가는 길(cave.py 의 BACK)의 소품. 입구를 막은 더미와 타고 남은 숯은 밑변이 바닥 줄이고, 걸을 자리는 게임의 barricade.gd 가 막습니다.
# barrel_down 은 이미 넣은 통(cave_barrel)을 눕힌 것이라 그림 폴더에 없습니다
EXIT = {"barricade": (150, 0, False), "barricade_burnt": (70, 0, False), "barrel_down": (70, 34, False)}
# 우두머리의 철퇴에 맞으면 부서지는 나무 짐(prop.gd 의 breaks). 바위와 기둥은 부서지지 않습니다
BREAKS = {"cave_crates_big", "cave_crates", "cave_barrel", "cave_cart", "den_table"}
SEE = {"exit_barricade", "exit_barricade_burnt"}      # 뒤에 선 사람을 가려도 비치지 않고, 둥근 그림자를 깔지 않습니다(prop.gd 의 see)
SET = sys.argv[3] if len(sys.argv) > 3 else "cave"
table = json.loads((TO / "props.json").read_text())
for name, (tall, radius, cover) in {"cave": CAVE, "den": DEN, "exit": EXIT}[SET].items():
    key = f"{SET}_{name}"
    if name == "barrel_down":
        image = Image.open(TO / "cave_barrel.png").convert("RGBA").rotate(90, expand=True)
    else:
        image = Image.open(ART / f"{key if SET == 'exit' else name}.png").convert("RGBA")
    a = np.array(image)
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)      # 반투명한 테두리는 어두운 굴에서 뿌옇게 보입니다
    image = Image.fromarray(a)
    image = image.crop(image.getchannel("A").getbbox())
    if abs(image.height - tall) > tall * 0.12:
        image = image.resize((max(1, round(image.width * tall / image.height)), tall), Image.NEAREST)
    a = np.array(image.getchannel("A")) > 0
    base = np.where(a[int(image.height * 0.82):].any(0))[0]
    image.save(TO / f"{key}.png", optimize=True)
    table[key] = {"foot": [int((base.min() + base.max()) / 2), int(image.height - radius * 0.6 * 0.75 - 2) if radius else image.height - 4], "radius": radius, "cover": cover}
    if key in BREAKS:
        table[key]["breaks"] = True
    if key in SEE:
        table[key]["see"] = True
    print(key, image.size, table[key])
(TO / "props.json").write_text(json.dumps(table))
