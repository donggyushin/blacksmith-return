"""첫 마을의 물건(집, 대장간, 다리, 큰 나무, 좌판)을 게임에 넣고 assets/props/props.json 에 더합니다. codex 가 그린 크기 그대로입니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/village_props.py <재료 폴더(round-2026-12-29-village/kit)> game/assets/props

놓는 자리는 village.py 의 LANDMARKS 입니다. 아직 그려지지 않은 물건은 적어 둔 크기의 네모로 대신하고, 그림이 오면 다시 돌리기만 하면 됩니다.

표의 칸
  size    그림의 크기(네모로 대신할 때 씀)
  foot    땅에 닿는 점(그림 안의 x, y). 사람과 앞뒤를 가르는 줄입니다. 적지 않으면 그림의 아래 끝에서 up 만큼 위, 밑변의 가운데
  radius  몸이 지나가지 못하는 둥근 반지름(0 이면 막지 않음)
  block   집처럼 네모난 밑자리(발에서 잰 점들). 걸을 자리의 그림에서 빠집니다(journey_ground.py 의 blocks)
  see     뒤에 사람이 있어도 비치지 않고, 둥근 그림자도 깔지 않는 것
  house   둥근 그림자 대신 땅에 구운 그림자를 쓰는 것(block 이 있으면 저절로)
  lit     창과 등에 불이 켜진 그림(<이름>_lit.png, 켜진 자리만 그려짐)을 함께 만듭니다. 켜고 끄는 것은 게임의 Prop.shine 입니다
  part    다른 그림에서 오려 온 조각: (그림, [(왼쪽, 위, 오른쪽, 아래) 나 점들, ...]). 기둥이나 난간처럼 사람 앞에 따로 그릴 것
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
import journey_props
import village_homes


def box(left, right, back, front=0):
    """발에서 잰 네모난 밑자리."""
    return [(left, back), (right, back), (right, front), (left, front)]


# 대장간의 그림(980x760) 안의 자리: 벽 밑의 줄이 y 686, 기둥 밑이 y 750. 그 사이가 사람이 서는 처마 밑입니다
WALL, POSTS = (490, 686), (490, 750)
LEFT_POST, RIGHT_POST = [(46, 432, 124, 692), (56, 690, 138, 760)], [(776, 432, 852, 694), (774, 690, 852, 760)]
# 다리의 그림(720x380) 안의 자리: 위쪽 난간의 밑이 y 92, 걷는 바닥이 y 92~165, 그 아래가 사람 앞에 그려질 난간입니다(가운데는 둥글게 솟음)
RAIL = [(0, 110), (39, 110), (39, 152), (217, 152), (217, 110), (257, 110), (257, 166), (290, 140), (325, 118), (360, 110), (395, 118), (430, 140), (459, 166),
        (459, 110), (499, 110), (499, 152), (683, 152), (683, 110), (720, 110), (720, 380), (0, 380)]

PROPS = {
    # 대장간
    "smithy": {"size": (980, 760), "foot": WALL, "block": [(-430, -190), (470, -190), (470, 60), (362, 60), (362, 70), (284, 70), (284, 6), (-430, 6)], "lit": True},
    "smithy_awake": {"size": (980, 760), "foot": WALL, "block": [(-430, -190), (470, -190), (470, 60), (362, 60), (362, 70), (284, 70), (284, 6), (-430, 6)], "lit": True},
    "smithy_posts": {"part": ("smithy", LEFT_POST + RIGHT_POST), "foot": POSTS, "see": True, "block": box(-432, -354, -34, 6)},
    "smithy_awake_posts": {"part": ("smithy_awake", LEFT_POST + RIGHT_POST), "foot": POSTS, "see": True, "block": box(-432, -354, -34, 6)},
    "waterwheel": {"size": (250, 300), "up": 30, "see": True}, "waterwheel_clean": {"size": (250, 300), "up": 30, "see": True},
    "anvil": {"size": (130, 120), "up": 22, "radius": 44}, "anvil_clean": {"size": (130, 120), "up": 22, "radius": 44},
    "stool": {"size": (70, 60), "up": 14, "radius": 22}, "spoons_heap": {"size": (100, 60), "up": 20, "radius": 0, "see": True},
    "bellows": {"size": (170, 130), "up": 26, "radius": 58}, "workbench": {"size": (220, 130), "up": 20, "block": box(-100, 100, -40)}, "quench": {"size": (90, 90), "up": 18, "radius": 34},
    # 다리: 길보다 뒤에 그릴 것(위쪽 난간과 바닥)과 사람 앞에 그릴 것(아래쪽 난간)
    "bridge": {"size": (720, 380), "foot": (360, 92), "see": True}, "bridge_front": {"part": ("bridge", [RAIL]), "foot": (360, 200), "see": True},
    # 집
    "house_a": {"size": (470, 480), "up": 12, "block": box(-212, 212, -180), "lit": True}, "house_b": {"size": (470, 480), "up": 12, "block": box(-212, 212, -180), "lit": True},
    "house_c": {"size": (470, 480), "up": 12, "block": box(-212, 212, -180), "lit": True}, "inn_house": {"size": (800, 680), "up": 14, "block": box(-370, 370, -230), "lit": True},
    "bakery": {"size": (540, 520), "up": 12, "block": box(-245, 245, -190), "lit": True}, "windmill_tower": {"size": (360, 560), "up": 26, "block": box(-140, 140, -110), "lit": True},
    # 큰 나무 광장과 시장
    "oak_big": {"size": (820, 860), "up": 54, "block": box(-150, 150, -90, 30)}, "well": {"size": (190, 220), "up": 34, "radius": 84},
    "swing_broken": {"size": (170, 260), "up": 12, "radius": 0, "see": True}, "swing": {"size": (170, 260), "up": 12, "radius": 0, "see": True},
    "stall_bread": {"size": (320, 280), "up": 14, "block": box(-140, 140, -54)}, "stall_herb": {"size": (320, 280), "up": 14, "block": box(-140, 140, -54)}, "stall_goods": {"size": (320, 280), "up": 14, "block": box(-140, 140, -54)},
    "lamp_post": {"size": (80, 210), "up": 12, "radius": 16, "lit": True}, "bench": {"size": (160, 80), "up": 16, "radius": 0, "block": box(-72, 72, -26)}, "cart": {"size": (270, 180), "up": 24, "radius": 90},
    "hearth_out": {"size": (150, 130), "up": 26, "radius": 58}, "barrel": {"size": (80, 100), "up": 14, "radius": 30}, "crates": {"size": (140, 120), "up": 18, "radius": 52}, "sack": {"size": (80, 80), "up": 14, "radius": 28},
    "hay": {"size": (180, 130), "up": 24, "radius": 70}, "laundry": {"size": (270, 180), "up": 12, "radius": 0, "see": True}, "flowerpot": {"size": (60, 70), "up": 10, "radius": 18}, "scarecrow": {"size": (120, 180), "up": 12, "radius": 14},
    "fence": {"size": (180, 75), "up": 10, "block": box(-90, 90, -14, 6)}, "fence_post": {"size": (34, 75), "up": 10, "radius": 12}, "wheat_a": {"size": (130, 120), "up": 12, "radius": 0}, "wheat_b": {"size": (130, 120), "up": 12, "radius": 0},
}
# 자리에 놓는 물건이 아니라, 다른 물건에 붙여 그리는 그림(world/village_day.gd): 모루에 기대 놓은 망치(머리가 바닥에 닿게 위아래를 뒤집음), 여관 앞 화덕의 주전자
ON_TOP = {"hammer_rest": ("hammer_big", True), "tea_kettle": ("kettle", False)}
LANTERN = [[(14, 37), (27, 37), (28, 58), (18, 58)], [(32, 38), (51, 38), (49, 58), (35, 58)], [(55, 37), (68, 37), (63, 58), (53, 58)]]      # 길의 등불의 유리 세 칸(잿빛이라 색으로 찾지 못함)
GLASS = [(24, 24, 50), (62, 78, 128)]       # 불이 꺼진 창 유리의 짙은 남색(빛깔마다 가장 어두운 값과 밝은 값)
HUNG = ["sword", "pot", "hoe", "pan", "ring", "chain", "kettle"]      # 대장간의 걸이에 거는 것들(hang_<이름>.png). 거는 것은 게임의 world/hooks.gd 입니다

BELL = 38                                   # 처마에 거는 종의 키
LOW_LAMP, RAISE = [(87, 539), (95, 539), (97, 548), (106, 561), (106, 612), (97, 623), (86, 623), (76, 612), (76, 561), (85, 548)], 46      # 큰 나무에서 그네 바로 위에 매달린 등불. 그네가 높이 오를 때 앉은 사람의 얼굴을 가려 이만큼 올려 답니다


def stand_in(name):
    """아직 그려지지 않은 물건을 대신할 네모. 이름을 적어 둡니다."""
    w, h = PROPS[name]["size"]
    image = Image.new("RGBA", (w, h))
    pen = ImageDraw.Draw(image)
    if name == "bridge":
        for top, bottom, shade in ((40, 92, 150), (92, 165, 186), (165, 243, 150)):
            pen.rectangle((0, top, w - 1, bottom), fill=(shade, shade - 8, shade - 26, 255), outline=(40, 34, 40, 255), width=4)
        return image
    tint = [(176, 92, 74), (150, 120, 88), (112, 132, 96), (120, 110, 140)][sum(name.encode()) % 4]
    pen.rectangle((0, 0, w - 1, h - 1), fill=(*tint, 255), outline=(40, 24, 24, 255), width=max(3, w // 90))
    if h > 200:
        pen.rectangle((0, 0, w - 1, h * 0.45), fill=tuple(int(c * 0.72) for c in tint) + (255,), outline=(40, 24, 24, 255), width=max(3, w // 90))
        for x in (0.22, 0.66):
            pen.rectangle((w * x, h * 0.58, w * (x + 0.12), h * 0.76), fill=(36, 50, 78, 255), outline=(40, 24, 24, 255), width=3)
    pen.text((8, 8), name, fill=(255, 255, 255, 255))
    return image


def clean(image):
    """가장자리에 남은 배경의 붉은 점을 지웁니다(마젠타 바탕에서 오려 낼 때 남은 것)."""
    a = np.array(image.convert("RGBA"))
    c = a.astype(int)
    solid = c[..., 3] > 127
    rim = np.zeros(solid.shape, bool)
    gone = ~solid
    for _ in range(4):
        grown = gone.copy()
        grown[1:] |= gone[:-1]; grown[:-1] |= gone[1:]; grown[:, 1:] |= gone[:, :-1]; grown[:, :-1] |= gone[:, 1:]
        ring = grown & ~gone
        stain = ring & (c[..., 0] > 120) & (c[..., 1] < 46) & (c[..., 2] < 60)
        rim |= stain
        gone = gone | stain
    a[rim | ~solid] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    return Image.fromarray(a)


def lined_up(awake, cold):
    """불이 붙은 대장간의 그림을 꺼진 그림과 같은 자리에 겹치게 맞춥니다. 걸이와 화덕, 두 기둥이 오른쪽으로 갈수록 조금씩 밀려 그려졌습니다."""
    a = np.array(awake)
    x = np.clip(np.round(np.arange(cold.width) * 1.0084 + 1.2).astype(int), 0, a.shape[1] - 1)
    return Image.fromarray(a[:, x])


def hung_higher(image):
    """그네 바로 위의 등불만 오려 내 잎 쪽으로 올려 답니다."""
    keep, lamp, higher = Image.new("1", image.size), Image.new("RGBA", image.size), Image.new("RGBA", image.size)
    ImageDraw.Draw(keep).polygon(LOW_LAMP, fill=1)
    lamp.paste(image, (0, 0), keep)
    higher.paste(lamp, (0, -RAISE))
    image.paste((0, 0, 0, 0), (0, 0), keep)
    image.alpha_composite(higher)
    return image


def picture(name, find):
    """게임에 넣을 그림. find(이름) 은 재료 그림의 파일을 찾아 주는 함수입니다(없으면 None)."""
    one = PROPS[name]
    if "part" in one:
        whole, boxes = picture(one["part"][0], find), one["part"][1]
        a, keep = np.array(whole), Image.new("1", whole.size)
        for shape in boxes:
            pen = ImageDraw.Draw(keep)
            pen.rectangle((shape[0], shape[1], shape[2] - 1, shape[3] - 1), fill=1) if len(shape) == 4 and not isinstance(shape[0], tuple) else pen.polygon(shape, fill=1)
        a[~np.array(keep)] = 0
        return Image.fromarray(a)
    path = find(name)
    if path is None:
        return stand_in(name)
    image = clean(Image.open(path))
    if name == "smithy_awake" and find("smithy"):
        image = lined_up(image, Image.open(find("smithy")))
    if name == "oak_big":
        image = hung_higher(image)
    return image if "foot" in one else journey_props.cut(image)


def shining(name, image):
    """불이 켜진 자리만 그린 그림. 창의 짙은 남색 유리를 따뜻한 불빛으로 바꿉니다. 대장간은 처마 끝의 등불 하나입니다."""
    a = np.array(image).astype(int)
    if name.startswith("smithy"):
        lamp = np.zeros(a.shape[:2], bool)
        lamp[466:536, 18:66] = True
        return lamp & (a[..., 0] > 150) & (a[..., 0] - a[..., 2] > 60) & (a[..., 3] > 0)
    if name == "lamp_post":
        keep = Image.new("1", image.size)
        for shape in LANTERN:
            ImageDraw.Draw(keep).polygon(shape, fill=1)
        return np.array(keep) & (a[..., :3].max(2) < 100)
    low, high = GLASS
    glass = np.all([(a[..., k] >= low[k]) & (a[..., k] <= high[k]) for k in range(3)], 0) & (a[..., 3] > 0) & (a[..., 2] - a[..., 0] > 18)
    if name not in village_homes.DOORS:
        return glass
    # 집에는 라벤더의 그늘과 통의 쇠테도 이런 빛깔이라, 유리처럼 네모를 채운 것만 남깁니다
    from scipy import ndimage
    marked, _ = ndimage.label(glass)
    for i, spot in enumerate(ndimage.find_objects(marked)):
        one = marked[spot] == i + 1
        if one.sum() < 90 or one.mean() < 0.5:
            glass[spot][one] = False
    return glass


def lights(name, image):
    """(불이 꺼진 그림, 켜진 자리만 그린 그림)."""
    glass = shining(name, image)
    off, on = np.array(image), np.zeros((image.height, image.width, 4), np.uint8)
    if name.startswith("smithy"):
        on[glass] = off[glass]
        off[glass, :3] = (off[glass, :3] * np.array([0.26, 0.32, 0.58])).astype(np.uint8)
        return Image.fromarray(off), Image.fromarray(on)
    rows = np.where(glass.any(1))[0]
    shade = np.array(image).astype(float)[..., :3].mean(2)
    warm = np.array([255, 206, 104]) + (shade[..., None] - 46) * np.array([0.5, 1.1, 1.5])
    if name == "lamp_post":      # 가운데의 심지가 가장 밝습니다
        Y, X = np.mgrid[0:image.height, 0:image.width]
        far = np.clip(np.hypot((X - 41) / 27, (Y - 49) / 13), 0, 1)[..., None]
        warm = (np.array([255, 246, 200]) * (1 - far) + np.array([255, 176, 74]) * far) // 14 * 14
    on[glass, :3] = np.clip(warm[glass], 0, 255).astype(np.uint8)
    on[glass, 3] = 255
    return image, Image.fromarray(on) if len(rows) else None


def row(name, image):
    """props.json 의 한 줄."""
    one = PROPS[name]
    if "foot" in one:
        foot = list(one["foot"])
    else:
        a = np.array(image.getchannel("A")) > 0
        base = np.where(a[int(image.height * 0.90):].any(0))[0]
        foot = [int((base.min() + base.max()) / 2), image.height - one.get("up", 0)]
    out = {"foot": foot, "radius": one.get("radius", 0), "cover": False}
    if one.get("see"):
        out["see"] = True
    if one.get("flat"):
        out["flat"] = True
    if one.get("hung"):
        out["hung"] = True
    if one.get("house") or one.get("block") and not one.get("see"):
        out["house"] = True
    if one.get("lit"):
        out["lit"] = True
    return out


def furnish(find, to, table):
    """집마다 닫힌 덧문과 열린 문의 그림을 만들고, 그 자리를 props.json 의 home 에 적습니다. 풍차와 물레방아는 도는 그림을 굽습니다."""
    borrow = [np.array(picture(name, find)) for name in (village_homes.INNER[0], village_homes.WALL)]
    for name, (door, _, _) in village_homes.DOORS.items():
        image = picture(name, find)
        assert image.size == Image.open(find(name)).size, f"{name}: 잰 자리가 어긋납니다"      # village_homes.py 의 자리는 재료 그림에서 잰 것입니다
        shutters, panes = village_homes.shut(name, image, shining(name, image), borrow)
        shutters.save(to / f"{name}_shut.png", optimize=True)
        village_homes.ajar(name, image).save(to / f"{name}_open.png", optimize=True)
        table[name]["home"] = {"panes": panes, "door": [door[0], door[1], door[2] - door[0] + 1, door[3] - door[1] + 1], "vents": village_homes.VENTS.get(name, [])}
    table["windmill_tower"]["home"]["sails"] = village_homes.HUB
    village_homes.sails(clean(Image.open(find("windmill_sails"))))[0].save(to / "sails.png", optimize=True)
    village_homes.wheel(picture("waterwheel_clean", find)).save(to / "wheel.png", optimize=True)
    village_homes.puffs().save(to.parent / "map/puff.png", optimize=True)


def main():
    kit, to = [Path(one) for one in sys.argv[1].split(":")], Path(sys.argv[2])
    table = json.loads((to / "props.json").read_text())
    find = lambda name: next((k / f"{name}.png" for k in kit if (k / f"{name}.png").exists()), None)
    for name in PROPS:
        image, line = picture(name, find), None
        line = row(name, image)
        if line.get("lit"):
            image, on = lights(name, image)
            if on is None:
                line.pop("lit")
            else:
                on.save(to / f"{name}_lit.png", optimize=True)
        image.save(to / f"{name}.png", optimize=True)
        table[name] = line
    for name in HUNG:
        clean(Image.open(find(f"hang_{name}"))).save(to / f"hang_{name}.png", optimize=True)
    bell = clean(Image.open(find("bell")))      # 여관 처마의 빈 고리에 다시 거는 저녁 종(world/village_morning.gd). 고리와 간판 사이에 들어가게 줄입니다
    clean(bell.resize((round(bell.width * BELL / bell.height), BELL), Image.LANCZOS)).save(to / "bell.png", optimize=True)
    furnish(find, to, table)
    for name, (art, over) in ON_TOP.items():
        image = clean(Image.open(find(art)))
        (image.transpose(Image.Transpose.FLIP_TOP_BOTTOM) if over else image).save(to / f"{name}.png", optimize=True)
    (to / "props.json").write_text(json.dumps(table))
    print("넣음", len(PROPS), "아직 네모인 것", [name for name in PROPS if "part" not in PROPS[name] and find(name) is None])


if __name__ == "__main__":
    main()
