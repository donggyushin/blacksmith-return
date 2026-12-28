"""뒷산 숯가마의 물건(가마, 통나무, 숯, 숯장이의 집)을 게임에 넣고 assets/props/props.json 에 더합니다. codex 가 그린 크기 그대로입니다.

    uv run --no-project --with pillow --with numpy python tools/art/kiln_props.py <재료 폴더(round-2026-12-29-village/kit)> game/assets/props

놓는 자리는 kiln.py 의 LANDMARKS 입니다. 그림을 다듬고 발의 자리를 찾는 방법과 표의 칸은 마을의 물건(village_props.py)과 같고, 마을에도 있는 통과 상자, 수레는 그 표의 것을 그대로 씁니다.
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import village_props


def dome(rx, ry, n=20):
    """둥근 가마의 밑자리. 발은 그 한가운데입니다."""
    return [(round(rx * np.cos(t)), round(ry * np.sin(t))) for t in np.linspace(0, 2 * np.pi, n, endpoint=False)]


# 가마의 그림(420x320)에서 땅에 닿는 돌 둘레의 가운데가 (210, 262)이고, 앞의 문 밑이 y 318 입니다
BASE = {"size": (420, 320), "foot": (210, 262), "block": dome(202, 54)}
KILN = {
    "kiln": BASE, "kiln_open": BASE,
    "burner_hut": {"size": (420, 400), "up": 12, "block": village_props.box(-196, 192, -150)},
    "log_pile": {"size": (320, 190), "up": 30, "block": dome(142, 30, 12)},
    "log_rope": {"size": (320, 190), "up": 30, "radius": 0},      # 끈을 베면 굴러 내려가 없어지므로, 막는 자리는 게임의 쪽에서 정합니다(scripts/world/logs.gd)
    "charcoal": {"size": (180, 100), "up": 22, "radius": 70},
}
# 앞의 맵들에서 이미 게임에 넣은 물건. 도적들이 소굴에서 들고 온 살림과, 벌목한 그루터기입니다. 그림과 발의 자리를 게임의 폴더에서 그대로 읽으므로, 재료 폴더의 끝에 game/assets/props 를 적습니다
GAME = Path(__file__).parents[2] / "game/assets/props"
_table = json.loads((GAME / "props.json").read_text())
OLD = {name: {"foot": tuple(_table[name]["foot"]), "radius": _table[name]["radius"]} for name in ("den_campfire", "den_log_seat", "den_banner", "den_weapon_rack", "firewood", "stump1", "stump2", "stump3", "stump4")}
village_props.PROPS.update(KILN | OLD)
PROPS = {name: village_props.PROPS[name] for name in [*KILN, *OLD, "barrel", "crates", "cart", "sack"]}
picture, row = village_props.picture, village_props.row
CHIMNEY = {"kiln": (0, -244), "burner_hut": (-72, -372)}      # 발에서 잰, 연기가 나오는 자리


def main():
    kit, to = [Path(one) for one in sys.argv[1].split(":")], Path(sys.argv[2])
    table = json.loads((to / "props.json").read_text())
    find = lambda name: next((k / f"{name}.png" for k in kit if (k / f"{name}.png").exists()), None)
    for name in KILN:
        image = picture(name, find)
        table[name] = row(name, image)
        image.save(to / f"{name}.png", optimize=True)
        print(name, image.size, table[name])
    (to / "props.json").write_text(json.dumps(table))


if __name__ == "__main__":
    main()
