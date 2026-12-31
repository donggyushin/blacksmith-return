"""서리 싸움터(frost_field)의 물건을 게임에 넣고 assets/props/props.json 에 더합니다. 표의 칸은 마을의 물건(village_props.py)과 같고, 그림을 다듬는 방법은 숲의 것(forest_props.py)과 같습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/frost_props.py <재료 폴더들(round-2026-12-29-north 의 frost/kit:forest/kit:frost/captain)> game/assets/props

놓는 자리는 frost_field.py 의 LANDMARKS 와 GROWTH, 예배당의 짜임은 그 파일의 WALLS 입니다. 아직 그려지지 않은 물건은 적어 둔 크기의 네모로 놓입니다.
비스듬한 벽은 그림 한 장을 세로로 잘라(SLICES) 여러 물건으로 놓습니다. 한 장으로 두면 앞뒤를 가르는 줄이 하나뿐이라, 벽을 따라 걷는 사람이 벽을 뚫고 보이거나 벽 뒤로 사라집니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import forest_props
import frost_glass
import village_props

box = village_props.box
NEW = {
    # 나무와 바위와 얼음
    "rime_a": {"size": (330, 460), "foot": (170, 424), "radius": 54}, "rime_b": {"size": (260, 380), "foot": (130, 352), "radius": 42}, "rime_c": {"size": (170, 230), "foot": (50, 212), "radius": 24},
    "iced_maple_a": {"size": (360, 470), "foot": (184, 430), "radius": 58}, "iced_maple_b": {"size": (240, 320), "foot": (106, 292), "radius": 34},
    "rock_frost_a": {"size": (240, 180), "foot": (120, 146), "radius": 96}, "rock_frost_b": {"size": (150, 110), "foot": (75, 90), "radius": 60}, "rock_frost_c": {"size": (80, 60), "foot": (40, 48), "radius": 28},
    "icicle_a": {"size": (200, 260), "foot": (106, 232), "radius": 74}, "icicle_b": {"size": (130, 180), "foot": (66, 160), "radius": 48},
    "grass_frost_a": {"up": 8, "radius": 0}, "grass_frost_b": {"up": 8, "radius": 0}, "grass_frost_c": {"up": 8, "radius": 0}, "grass_frost_d": {"up": 8, "radius": 0}, "flower_ice_a": {"up": 10, "radius": 0}, "flower_ice_b": {"up": 10, "radius": 0},
    # 군대가 두고 간 것
    "banner_a": {"size": (120, 299), "foot": (60, 292), "radius": 14}, "banner_b": {"size": (110, 260), "foot": (36, 252), "radius": 14}, "banner_c": {"size": (150, 199), "foot": (8, 190), "radius": 14},
    "army_tent_a": {"size": (380, 270), "foot": (190, 214), "block": [(-150, -40), (-20, -66), (120, -40), (140, 6), (60, 34), (-150, 34)]}, "army_tent_b": {"size": (300, 200), "foot": (150, 166), "block": [(-110, -30), (60, -44), (120, -10), (120, 18), (-110, 18)]},
    "wagon": {"size": (360, 240), "foot": (190, 196), "block": [(-120, -60), (60, -76), (150, -30), (140, 22), (-90, 26)]}, "barrels": {"size": (170, 130), "foot": (85, 112), "radius": 74},
    "rack": {"size": (220, 170), "foot": (110, 156), "block": box(-104, 104, -16, 10)}, "drum": {"size": (100, 90), "foot": (50, 72), "radius": 42},
    "boots_a": {"up": 8, "radius": 0, "see": True}, "boots_b": {"up": 8, "radius": 0, "see": True}, "gloves": {"up": 6, "radius": 0, "see": True}, "helm": {"up": 8, "radius": 0, "see": True}, "shield_flat": {"up": 12, "radius": 0, "see": True},
    "pot_frozen": {"size": (150, 140), "foot": (75, 116), "radius": 58}, "stakes": {"size": (260, 130), "foot": (130, 104), "block": box(-122, 122, -26, 10)},
    "ice_heap": {"size": (560, 360), "foot": (280, 320), "block": box(-240, 240, -70, 20)}, "ice_heap_melt": {"size": (560, 200), "foot": (280, 160), "radius": 0, "see": True},
    # 예배당의 물건
    "hearth_stone": {"size": (230, 150), "foot": (115, 104), "radius": 104}, "altar": {"size": (320, 150), "foot": (160, 128), "block": box(-154, 154, -50, 14)}, "pulpit": {"size": (170, 230), "foot": (85, 200), "radius": 76},
    "pew_a": {"size": (260, 110), "foot": (130, 92), "block": box(-122, 122, -24, 10)}, "pew_b": {"size": (200, 120), "foot": (100, 98), "radius": 78}, "pew_heap": {"size": (280, 190), "foot": (140, 150), "radius": 112},
    "rubble_a": {"size": (300, 150), "foot": (150, 116), "block": [(-136, -20), (-60, -46), (70, -46), (138, -14), (110, 16), (-110, 16)]}, "rubble_b": {"size": (200, 110), "foot": (100, 88), "radius": 82}, "rubble_c": {"size": (110, 70), "foot": (55, 54), "radius": 42},
    # 예배당의 벽과 문. 걷지 못하는 자리와 그늘은 frost_field.py 의 WALLS 가 벽마다 하나로 셉니다
    "wall_north": {"size": (1120, 520), "foot": (0, 518), "house": True}, "wall_glass": {"size": (420, 653), "foot": (0, 443), "house": True}, "wall_west": {"size": (400, 591), "foot": (400, 389), "house": True},
    "side_a": {"size": (115, 430), "foot": (57, 420), "house": True}, "side_b": {"size": (115, 320), "foot": (57, 310), "house": True}, "side_c": {"size": (115, 210), "foot": (57, 200), "house": True},
    "low_a": {"size": (420, 130), "foot": (210, 118), "house": True}, "low_b": {"size": (300, 120), "foot": (150, 108), "house": True}, "low_c": {"size": (190, 100), "foot": (95, 90), "house": True},
    "gate_post_a": {"size": (120, 300), "foot": (60, 284), "house": True}, "gate_post_b": {"size": (120, 300), "foot": (60, 284), "house": True},
    "gate_door": {"size": (260, 240), "foot": (130, 232), "house": True}, "gate_open": {"size": (300, 330), "foot": (150, 320), "see": True}, "gate_broken": {"size": (360, 200), "foot": (180, 190), "see": True, "flat": True},
    "yard_wall_a": {"size": (360, 110), "foot": (180, 96), "block": box(-172, 172, -26, 8)}, "yard_wall_b": {"size": (220, 100), "foot": (110, 86), "block": box(-104, 104, -26, 8)}, "yard_wall_c": {"size": (90, 320), "foot": (45, 308), "block": box(-40, 40, -290, 6)},
    "waystone_rime": {"size": (120, 210), "foot": (60, 180), "radius": 52},      # 서리를 뒤집어쓴 이정표. 붉은 숲의 것(waystone)을 hoar 가 얼립니다
    "yard_fire": {"size": (130, 62), "foot": (60, 29), "radius": 0, "see": True},      # 마당에 새로 두른 불자리(den_campfire). 불꽃보다 뒤에 그려지게 발을 위로 올려 적습니다
    "great_flat": {"size": (89, 92), "foot": (6, 84), "radius": 0, "see": True},      # 엎드린 모루의 곁에 누운 대검(stuck_great 를 눕힌 것). 발은 자루의 끝입니다
    # 얼음 대장의 것: 땅에서 솟는 얼음 깃발(actors/ice_banner.gd)과 내려찍은 자리에서 한 줄로 솟는 가시(world/spikes.gd). 맵에는 놓지 않고 싸움이 꺼내 씁니다
    "ice_banner": {"size": (110, 190), "foot": (55, 182), "radius": 26, "see": True},
    "spike_a": {"size": (40, 60), "foot": (20, 57), "radius": 0, "see": True}, "spike_b": {"size": (48, 80), "foot": (24, 77), "radius": 0, "see": True}, "spike_c": {"size": (56, 100), "foot": (28, 97), "radius": 0, "see": True}, "spike_d": {"size": (64, 120), "foot": (32, 117), "radius": 0, "see": True},
    "bridge_stone": {"size": (460, 600), "foot": (230, 590), "see": True}, "fall_frozen": {"size": (440, 480), "foot": (220, 440), "radius": 0, "see": True},
}
KIT = {"army_tent_a": "tent_a", "army_tent_b": "tent_b"}      # 게임의 이름과 재료의 이름이 다른 것. tent_a 와 tent_b 는 나루터의 천막이 쓰고 있습니다
SLICES = {}                                                   # 벽을 자른 조각: 이름 → (본디 그림, 왼쪽, 오른쪽, 땅에 닿는 y). frost_field.py 의 WALLS 가 채웁니다
GAME = Path(__file__).resolve().parents[2] / "game/assets/props"
OLD = {name: one for name, one in forest_props.PROPS.items()}
village_props.PROPS.update(NEW | OLD)
PROPS = NEW | OLD
_whole = {}


def cut(parent, name, x0, x1, base):
    """그림 parent 의 세로 조각을 물건 하나로 적어 둡니다. base 는 그 조각이 땅에 닿는 줄(본디 그림의 y)입니다."""
    SLICES[name] = (parent, x0, x1, base)
    PROPS[name] = village_props.PROPS[name] = {"size": (x1 - x0, NEW[parent]["size"][1]), "foot": ((x1 - x0) // 2, base), "house": True, "lit": parent == "wall_glass"}      # 해가 뜨면 색유리가 환해집니다


def hoar(image, leaves=0.86, stone=0.34, cap=7):
    """물건에 서리를 입힙니다: 짙은 빛깔(잎)은 하얗게 얼리고, 돌은 조금만 서늘하게 하고, 위를 보는 자리에는 cap 줄만큼 눈처럼 쌓습니다."""
    a = np.array(image).astype(np.float32)
    c, solid = a[..., :3], a[..., 3] > 0
    light = c @ np.array([0.30, 0.59, 0.11], np.float32)
    rich = np.clip((c.max(-1) - c.min(-1) - 40) / 90, 0, 1)
    ice = np.array([196, 214, 236], np.float32) * (0.34 + 0.86 * light / 255)[..., None] + np.array([26, 30, 34], np.float32) * rich[..., None]
    c = c + (ice - c) * (stone + (leaves - stone) * rich)[..., None]
    bare = np.zeros(solid.shape, np.float32)           # 바로 위가 비어 있는 만큼
    for k in range(1, cap + 1):
        above = np.zeros_like(solid)
        above[k:] = solid[:-k]
        bare = np.maximum(bare, (solid & ~above) * (1 - (k - 1) / cap))
    c = c + (np.array([246, 250, 255], np.float32) - c) * (0.84 * bare)[..., None]
    return Image.fromarray(np.dstack([c.clip(0, 255), a[..., 3]]).round().astype(np.uint8))


def picture(name, find):
    """게임에 넣을 그림. 땅을 그리는 도구(journey_ground.py)도 같은 것을 씁니다."""
    if name in SLICES:
        parent, x0, x1, _ = SLICES[name]
        if parent not in _whole:
            _whole[parent] = picture(parent, find)
        return _whole[parent].crop((x0, 0, x1, _whole[parent].height))
    if name == "yard_fire":
        return Image.open(GAME / "den_campfire.png").convert("RGBA")
    if name == "great_flat":
        blade = Image.open(GAME / "stuck_great.png").convert("RGBA").transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        return blade.resize((blade.width, 92), Image.NEAREST)
    if name == "waystone_rime":
        return hoar(forest_props.picture("waystone", find))
    if name not in NEW:
        return forest_props.picture(name, find)
    path = find(KIT.get(name, name))
    if path is None:
        return village_props.stand_in(name)
    a = np.array(Image.open(path).convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    return Image.fromarray(a)


row = village_props.row


def main():
    import frost_field      # noqa: F401  벽을 자르는 자리(SLICES)를 이 파일이 적어 줍니다
    kit, to = [Path(one) for one in sys.argv[1].split(":")], Path(sys.argv[2])
    table = json.loads((to / "props.json").read_text())
    find = lambda name: next((k / f"{name}.png" for k in kit if (k / f"{name}.png").exists()), None)
    names = [name for name in NEW if name not in {row[0] for row in SLICES.values()}] + list(SLICES)
    for name in names:
        image = picture(name, find)
        size = PROPS[name].get("size")
        assert size is None or image.size == size, f"{name}: 그림의 크기가 {image.size} 라 발의 자리가 어긋납니다"
        table[name] = row(name, image)
        image.save(to / f"{name}.png", optimize=True)
        if table[name].get("lit"):
            parent, x0, x1, _ = SLICES[name]
            if "pane" not in _whole:
                _whole["pane"] = frost_glass.shining(picture(parent, find), Image.open(find("glass_light")).convert("RGBA"))
            _whole["pane"].crop((x0, 0, x1, image.height)).save(to / f"{name}_lit.png", optimize=True)
    (to / "props.json").write_text(json.dumps(table))
    print("넣음", len(names), "아직 네모인 것", [name for name in NEW if name not in ("waystone_rime", "yard_fire", "great_flat") and find(KIT.get(name, name)) is None])


if __name__ == "__main__":
    import frost_props      # 벽을 자른 자리(SLICES)는 frost_field.py 가 이 이름으로 부른 모듈에 적힙니다
    frost_props.main()
