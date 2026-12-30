"""붉은 안개 숲(red_forest)의 물건을 게임에 넣고 assets/props/props.json 에 더합니다. 표의 칸은 마을의 물건(village_props.py)과 같습니다.
그림을 다듬는 방법만 다릅니다: 마을의 것은 가장자리에 남은 붉은 점을 배경으로 여겨 지우는데, 여기서는 그것이 단풍잎이라 그대로 둡니다.

    uv run --no-project --with pillow --with numpy python tools/art/forest_props.py <재료 폴더(round-2026-12-29-north/forest/kit)> game/assets/props

놓는 자리는 red_forest.py 의 LANDMARKS 와 GROWTH 입니다. 나무마다 뿌리가 그림의 가운데에 있지 않아, 줄기가 땅에 닿는 점(foot)을 그림에서 재어 적었습니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import pass_props
import village_props

box = village_props.box
NEW = {
    # 나무. 줄기가 길어 사람 키만큼은 줄기만 보입니다
    "maple_a": {"size": (430, 560), "foot": (220, 522), "radius": 62}, "maple_b": {"size": (360, 500), "foot": (172, 464), "radius": 48}, "maple_c": {"size": (300, 420), "foot": (143, 393), "radius": 34}, "maple_d": {"size": (189, 230), "foot": (100, 214), "radius": 22},
    "amber_a": {"size": (400, 520), "foot": (204, 484), "radius": 56}, "amber_b": {"size": (300, 430), "foot": (168, 404), "radius": 32}, "amber_c": {"size": (160, 200), "foot": (74, 187), "radius": 18},
    "birch_a": {"size": (210, 560), "foot": (100, 540), "radius": 24}, "birch_b": {"size": (170, 450), "foot": (86, 434), "radius": 18}, "bare_a": {"size": (320, 480), "foot": (140, 440), "radius": 58},
    # 숲 바닥에 놓이는 것
    "bush_red_a": {"size": (170, 130), "foot": (87, 114), "radius": 0}, "bush_red_b": {"size": (130, 100), "foot": (52, 88), "radius": 0}, "fern_gold_a": {"size": (120, 95), "foot": (42, 84), "radius": 0}, "fern_gold_b": {"size": (95, 75), "foot": (44, 66), "radius": 0},
    "leafpile_a": {"size": (190, 100), "foot": (76, 74), "radius": 0, "see": True}, "leafpile_b": {"size": (140, 75), "foot": (56, 56), "radius": 0, "see": True}, "leafpile_c": {"size": (95, 50), "foot": (38, 38), "radius": 0, "see": True},
    "log_hollow": {"size": (300, 150), "foot": (150, 116), "block": [(-146, -66), (-110, -84), (30, -52), (142, -8), (130, 22), (40, 22), (-120, -20)]}, "stump_ring": {"size": (170, 130), "foot": (85, 100), "radius": 70},
    # 늑대굴이 있는 골짜기
    "den_rock": {"size": (560, 400), "foot": (280, 366), "block": box(-272, 274, -120, 16)}, "ledge_rock": {"size": (460, 330), "foot": (230, 300), "see": True}, "ledge_step": {"size": (200, 150), "foot": (100, 110), "radius": 84},
    "spire_a": {"size": (200, 340), "foot": (102, 300), "radius": 88}, "spire_b": {"size": (150, 250), "foot": (74, 222), "radius": 66}, "antler": {"size": (130, 90), "foot": (62, 72), "radius": 0, "see": True},
    # 거미의 숲. 거미줄은 뒤가 비치지만 실이 촘촘해, 그대로 두면 뒤에 선 사람이 묻힙니다(hung: 사람이 뒤에 들어서면 옅어짐). 고치의 발은 매달린 밑의 땅입니다
    "web_big": {"size": (460, 400), "foot": (230, 386), "radius": 0, "hung": True}, "web_mid": {"size": (277, 249), "foot": (141, 300), "radius": 0, "hung": True}, "web_torn": {"size": (259, 230), "foot": (120, 300), "radius": 0, "hung": True},
    "web_floor": {"size": (258, 149), "foot": (126, 80), "radius": 0, "see": True}, "web_tree": {"size": (420, 540), "foot": (207, 500), "radius": 58},
    "cocoon_a": {"size": (90, 190), "foot": (45, 300), "radius": 0, "hung": True}, "cocoon_b": {"size": (110, 220), "foot": (53, 330), "radius": 0, "hung": True}, "cocoon_open": {"size": (100, 200), "foot": (50, 310), "radius": 0, "hung": True},
    # 볼거리와 야영지
    "waystone": {"size": (120, 210), "foot": (60, 180), "radius": 52}, "reed_red_a": {"size": (110, 130), "foot": (54, 118), "radius": 0}, "reed_red_b": {"size": (110, 130), "foot": (44, 118), "radius": 0},
    "shelter_rock": {"size": (620, 380), "foot": (310, 336), "block": [(-306, -50), (-150, -64), (90, -64), (150, -120), (300, -96), (306, 24), (120, 36), (100, -14), (-190, -14), (-200, 36), (-306, 30)]},
    "drywood": {"size": (130, 80), "foot": (64, 62), "radius": 46},
}
# 앞의 맵들에서 이미 게임에 넣은 물건
OLD = pass_props.OLD | {name: {"foot": tuple(pass_props._table[name]["foot"]), "radius": pass_props._table[name]["radius"], **({"see": True} if pass_props._table[name].get("see") else {})}
                        for name in ("forage_shroom", "herb_tuft", "berry_bush", "frost_a", "frost_b", "tall_a", "tall_b", "cairn", "den_campfire", "hornet_nest_down")}
village_props.PROPS.update(NEW | OLD)
PROPS = NEW | OLD
SOFT = {"web_big", "web_mid", "web_torn", "web_floor"}      # 실이 가늘어 반투명하게 그려진 것
row = village_props.row


def picture(name, find):
    """게임에 넣을 그림. 땅을 그리는 도구(journey_ground.py)도 같은 것을 씁니다."""
    path = find(name)
    if name not in NEW or path is None:
        return village_props.picture(name, find)
    a = np.array(Image.open(path).convert("RGBA"))
    a[a[..., 3] < (26 if name in SOFT else 128)] = 0
    if name not in SOFT:
        a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    return Image.fromarray(a)


TUMBLE, SIDE, FALL = 8, 24, ["leaf_01", "leaf_04", "leaf_06", "leaf_08", "leaf_05", "leaf_10"]      # 흩날리는 잎: 한 바퀴 뒤집히는 장 수, 한 칸의 크기, 잎의 종류(줄)


def tumble(leaf, turn, k):
    """팔랑이며 뒤집히는 잎의 k 번째 장. 8배로 키워 돌리고 눌러 줄인 뒤, 본디 잎에 있던 빛깔로만 다시 칠합니다."""
    a = np.array(leaf)
    solid = a[..., 3] > 127
    colors = np.unique(a[solid][:, :3], axis=0).astype(np.float32)
    big = Image.fromarray(np.where(solid[..., None], a, 0).astype(np.uint8)).resize((leaf.width * 8, leaf.height * 8), Image.NEAREST)
    page = Image.new("RGBA", (SIDE * 8, SIDE * 8))
    page.paste(big, ((page.width - big.width) // 2, (page.height - big.height) // 2))
    phase = 2 * np.pi * k / TUMBLE
    flat = max(abs(np.cos(phase)), 0.16) * 0.80                                       # 옆으로 서면 가는 줄로 보입니다
    lean = np.radians(turn + 26 * np.sin(phase))
    c, s = np.cos(lean), np.sin(lean)
    m = np.array([[c / 0.80, s / 0.80], [-s / flat, c / flat]])                        # 화면의 점에서 그림의 점으로
    middle = page.width / 2
    page = page.transform(page.size, Image.AFFINE, (m[0, 0], m[0, 1], middle - m[0, 0] * middle - m[0, 1] * middle, m[1, 0], m[1, 1], middle - m[1, 0] * middle - m[1, 1] * middle), Image.NEAREST)
    small = np.array(page).reshape(SIDE, 8, SIDE, 8, 4).astype(np.float32)
    much = (small[..., 3] > 127).mean((1, 3))
    tint = (small[..., :3] * (small[..., 3:] > 127)).sum((1, 3)) / np.maximum((small[..., 3] > 127).sum((1, 3)), 1)[..., None]
    tint = colors[np.abs(tint[:, :, None] - colors[None, None]).sum(-1).argmin(-1)] * (0.80 if np.cos(phase) < -0.1 else 1.0)      # 뒷면은 어둡습니다
    return np.dstack([np.where((much > 0.42)[..., None], tint, 0), np.where(much > 0.42, 255, 0)]).astype(np.uint8)


def leaves(find, out):
    """흩날리는 잎의 시트(assets/map/leaves.png). 줄은 잎의 종류, 칸은 뒤집히는 차례입니다(world/breeze.gd)."""
    rows = [np.concatenate([tumble(Image.open(find(name)).convert("RGBA"), 40 * i, k) for k in range(TUMBLE)], 1) for i, name in enumerate(FALL)]
    Image.fromarray(np.concatenate(rows, 0)).save(out, optimize=True)


def main():
    kit, to = [Path(one) for one in sys.argv[1].split(":")], Path(sys.argv[2])
    table = json.loads((to / "props.json").read_text())
    find = lambda name: next((k / f"{name}.png" for k in kit if (k / f"{name}.png").exists()), None)
    for name in NEW:
        image = picture(name, find)
        assert find(name) is None or image.size == NEW[name]["size"], f"{name}: 그림의 크기가 {image.size} 라 발의 자리가 어긋납니다"
        table[name] = row(name, image)
        image.save(to / f"{name}.png", optimize=True)
    (to / "props.json").write_text(json.dumps(table))
    leaves(find, to.parent / "map/leaves.png")
    for name in ("leafraft_a", "leafraft_b"):           # 거울 못에 떠가는 낙엽 뗏목(world/mirror.gd)
        Image.open(find(name)).convert("RGBA").save(to.parent / f"map/{name}.png", optimize=True)
    print("넣음", len(NEW), "아직 네모인 것", [name for name in NEW if find(name) is None])


if __name__ == "__main__":
    main()
