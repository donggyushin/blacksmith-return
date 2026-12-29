"""들꽃 고개(flower_pass)의 물건을 게임에 넣고 assets/props/props.json 에 더합니다. 표의 칸과 그림을 다듬는 방법은 마을의 물건(village_props.py)과 같습니다.

    uv run --no-project --with pillow --with numpy python tools/art/pass_props.py <재료 폴더(round-2026-12-29-north/land/kit)> game/assets/props

놓는 자리는 flower_pass.py 의 LANDMARKS 입니다. 아직 그려지지 않은 물건은 적어 둔 크기의 네모로 놓이고, 그림이 오면 이 파일과 flower_pass.py 를 다시 돌리기만 하면 됩니다.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import village_props

NEW = {
    # 들꽃 초원
    "lone_tree": {"size": (720, 780), "up": 46, "radius": 64}, "hornet_nest": {"size": (130, 180), "foot": (70, 284), "radius": 0, "see": True}, "hornet_nest_down": {"size": (190, 120), "up": 24, "radius": 60},
    # 부러진 숲
    "snapped_a": {"size": (190, 270), "up": 24, "radius": 46}, "snapped_b": {"size": (170, 190), "up": 22, "radius": 44}, "snapped_c": {"size": (260, 210), "up": 24, "radius": 48},
    "fallen_a": {"size": (480, 190), "up": 40, "block": village_props.box(-215, 215, -34, 16)}, "fallen_b": {"size": (360, 260), "up": 40, "block": [(-160, -150), (-90, -170), (160, -10), (120, 20), (60, 10)]},
    "clawed_tree": {"size": (260, 350), "up": 30, "radius": 62}, "clawed_rock": {"size": (270, 210), "up": 34, "radius": 104},
    # 개울
    "log_bridge": {"size": (260, 380), "up": 0, "see": True},
    # 고갯마루와 야영지
    "camp_tree": {"size": (640, 680), "up": 44, "radius": 62}, "spring": {"size": (260, 190), "up": 44, "block": village_props.box(-110, 110, -70, 0)},
    "wall_a": {"size": (320, 140), "up": 20, "block": village_props.box(-150, 150, -30, 6)}, "wall_b": {"size": (240, 110), "up": 18, "block": village_props.box(-110, 110, -28, 6)}, "wall_c": {"size": (170, 170), "up": 20, "block": village_props.box(-72, 72, -44, 6)},
    "cairn": {"size": (120, 170), "up": 20, "radius": 44}, "helm_nest": {"size": (100, 90), "up": 14, "radius": 26},
    # 저녁의 재료
    "berry_bush": {"size": (150, 120), "up": 16, "radius": 0}, "forage_shroom": {"size": (110, 80), "up": 14, "radius": 0, "see": True}, "herb_tuft": {"size": (100, 90), "up": 12, "radius": 0},
    # 서늘해지는 기미
    "frost_a": {"size": (90, 60), "up": 10, "radius": 0}, "frost_b": {"size": (90, 60), "up": 10, "radius": 0},
    # 바람에 눕는 긴 풀
    "tall_a": {"size": (110, 95), "up": 12, "radius": 0}, "tall_b": {"size": (110, 95), "up": 12, "radius": 0},
}
# 앞의 맵들에서 이미 게임에 넣은 물건. 그림과 발의 자리를 게임의 폴더에서 그대로 읽습니다(재료 폴더의 끝에 game/assets/props 를 적습니다)
GAME = Path(__file__).parents[2] / "game/assets/props"
_table = json.loads((GAME / "props.json").read_text())
OLD = {name: {"foot": tuple(_table[name]["foot"]), "radius": _table[name]["radius"]} for name in ("log_seat_a", "log_seat_b", "stump1", "stump2", "stump3", "stump4")}
village_props.PROPS.update(NEW | OLD)
PROPS = NEW | OLD
picture, row = village_props.picture, village_props.row


def main():
    kit, to = [Path(one) for one in sys.argv[1].split(":")], Path(sys.argv[2])
    table = json.loads((to / "props.json").read_text())
    find = lambda name: next((k / f"{name}.png" for k in kit if (k / f"{name}.png").exists()), None)
    for name in NEW:
        image = picture(name, find)
        table[name] = row(name, image)
        image.save(to / f"{name}.png", optimize=True)
    (to / "props.json").write_text(json.dumps(table))
    print("넣음", len(NEW), "아직 네모인 것", [name for name in NEW if find(name) is None])


if __name__ == "__main__":
    main()
