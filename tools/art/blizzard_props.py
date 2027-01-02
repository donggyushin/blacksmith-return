"""눈보라의 고개(blizzard_pass)의 물건을 게임에 넣고 assets/props/props.json 에 더합니다. 표의 칸은 마을의 물건(village_props.py)과 같고, 하나가 더 있습니다.

    lee     바람을 등진 쪽에 생기는 빈 자리 [너비, 길이](바닥의 px). 이 안에는 눈발이 지나가지 않습니다(scripts/world/gale.gd). 길이는 언덕에서 멀어지는 쪽으로 잽니다

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/blizzard_props.py <재료 폴더들> game/assets/props

재료는 그림 폴더의 round-2026-12-29-north/pass/kit 이고, 언덕만 bear/pose 에 있습니다. 놓는 자리는 blizzard_pass.py 의 LANDMARKS 와 GROWTH 입니다. 아직 그려지지 않은 물건은 적어 둔 크기의 네모로 놓입니다.
바람막이 바위와 마른 큰 나무(FELLED)의 그림은 부서지는 모습까지 bear_props.py 가 넣습니다. 여기서는 바람 그늘(lee)만 적습니다.
빨간 담요와 눈사람이 되어 구르는 모루(LOOSE)는 자리에 놓는 물건이 아니라, 그림 그대로(담요는 장이 옆으로 이어짐) 두고 게임이 움직입니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
import snow_props
import village_props

NEW = {
    # 눈을 등에 인 둥근 언덕. 절반 크기로 그린 것을 두 배로 키웁니다(KIT 의 둘째 칸). 발의 자리는 밑동의 한가운데라, 앞뒤로 도톰한 타원만큼 막습니다.
    # 그림의 (300, 368) 이 언덕이 땅에 닿는 앞쪽의 한가운데이고, 맵의 표의 HOME 이 거기에 옵니다
    "hill": {"size": (600, 420), "foot": (300, 270), "radius": 262},
    # 언덕의 온기로 자란 동갑 전나무 셋. 셋 다 가지가 꼭 열두 층입니다
    "fir_a": {"size": (150, 235), "foot": (75, 226), "radius": 20}, "fir_b": {"size": (150, 235), "foot": (75, 226), "radius": 20}, "fir_c": {"size": (150, 235), "foot": (75, 226), "radius": 20},
    # 바람에 휘어 자란 늙은 나무. 가지가 모두 오른쪽 아래로 누워 있습니다(바람이 왼쪽 위에서 부니 뒤집지 않음. blizzard_pass.py 의 LEAN)
    "bent_a": {"size": (300, 340), "foot": (68, 322), "radius": 34}, "bent_b": {"size": (220, 250), "foot": (50, 238), "radius": 26}, "bent_c": {"size": (140, 160), "foot": (30, 152), "radius": 17},
    "creep_a": {"size": (210, 85), "foot": (105, 74), "radius": 72}, "creep_b": {"size": (140, 65), "foot": (70, 56), "radius": 50}, "creep_c": {"size": (90, 45), "foot": (45, 38), "radius": 32},
    # 어귀의 두 돌기둥, 길손들이 쌓은 돌탑, 낮은 바위 턱, 고갯길을 막은 높은 눈
    "gate_rock_a": {"size": (260, 420), "foot": (130, 384), "radius": 108}, "gate_rock_b": {"size": (230, 360), "foot": (115, 328), "radius": 94},
    "cairn_snow_a": {"size": (100, 150), "foot": (50, 138), "radius": 34}, "cairn_snow_b": {"size": (100, 80), "foot": (50, 68), "radius": 34},
    "ledge_a": {"size": (420, 160), "foot": (210, 128), "radius": 176}, "ledge_b": {"size": (300, 130), "foot": (150, 102), "radius": 124},
    "pass_drift": {"size": (540, 240), "foot": (270, 196), "radius": 226},
    # 마른 풀과 얼음새꽃
    "hay_a": {"size": (101, 62), "foot": (46, 56), "radius": 0}, "hay_b": {"size": (96, 45), "foot": (44, 40), "radius": 0}, "hay_c": {"size": (110, 70), "foot": (50, 63), "radius": 0}, "hay_d": {"size": (88, 46), "foot": (40, 41), "radius": 0},
    "ice_bud_a": {"size": (46, 30), "foot": (23, 24), "radius": 0}, "ice_bud_b": {"size": (46, 32), "foot": (23, 26), "radius": 0}, "ice_bud_c": {"size": (46, 34), "foot": (23, 28), "radius": 0},
    "ice_bloom_a": {"size": (46, 36), "foot": (23, 30), "radius": 0}, "ice_bloom_b": {"size": (46, 38), "foot": (23, 32), "radius": 0}, "ice_bloom_c": {"size": (46, 40), "foot": (23, 34), "radius": 0},
}
KIT = {"hill": ("hill_0", 2)} | {f"ice_{one}_{k}": (f"{one}_{k}", 1) for one in ("bud", "bloom") for k in "abc"}      # 게임의 이름: (재료의 이름, 키우는 배율). 적지 않은 것은 이름이 같습니다
# 부서지는 것들(bear_props.py 가 넣음): 크기, 발, 반지름, 재료의 이름
FELLED = {
    "wind_rock_a": {"size": (330, 330), "foot": (165, 264), "radius": 136, "lee": [250, 330]}, "wind_rock_b": {"size": (260, 280), "foot": (130, 226), "radius": 110, "lee": [210, 290]}, "wind_rock_c": {"size": (200, 210), "foot": (100, 170), "radius": 84, "lee": [170, 250]},
    "snag_a": {"size": (270, 450), "foot": (120, 416), "radius": 62}, "snag_b": {"size": (220, 370), "foot": (93, 342), "radius": 48},
}
RIMMED = ["snowball_moru"]      # 하얀 눈 위에서도 보이게 짙은 테두리(2px)를 두르는 것
LOOSE = ["blanket_fly", "blanket_hung", "blanket_limp", "blanket_drop", "blanket_laid", "snowball_moru"]
# 저녁에 모루가 눈 위에 내려놓는 눈뭉치(pass_camp.gd). 넷째 날 저녁에 엎은 그릇 위에 얹었던 그림(fork_sheets.py)에서 그릇만 뺀 것입니다: 게임의 이름 → 그 그림
SET_DOWN = {"snowball_bare": "bowl_over_ball", "snowball_ears": "bowl_over_ears"}
BALL_END = 33                  # 그 그림에서 그릇이 시작하는 줄
SNOW = [(8, 35, (198, 212, 240)), (6, 33, (226, 235, 250)), (9, 30, (246, 249, 255))]      # 눈뭉치가 살짝 파묻힌 눈. 아래에서부터 한 줄씩 [왼쪽, 오른쪽, 빛깔]
OLD = dict(snow_props.PROPS)
village_props.PROPS.update(NEW | FELLED | OLD)
PROPS = NEW | FELLED | OLD
row = village_props.row


def source(name, find):
    """재료의 파일. 첫눈 언덕의 재료에 이름이 같은 것(bloom_a)이 있어, 늘 이 고개의 폴더에서 찾습니다."""
    kit = find("t_wind")
    name = f"{name}_0" if name in FELLED else KIT.get(name, (name,))[0]
    path = kit.parent / f"{name}.png" if kit else None
    return path if path and path.exists() else find(name) if name == "hill_0" else None


def hard(path, size=1):
    """비치는 점이 없게 다듬고 size 배로 키운 그림."""
    a = np.array(Image.open(path).convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    a[a[..., 3] == 0] = 0
    return Image.fromarray(a.repeat(size, 0).repeat(size, 1))


def picture(name, find):
    """게임에 넣을 그림. 땅을 그리는 도구(journey_ground.py)도 같은 것을 씁니다."""
    if name in OLD:
        return snow_props.picture(name, find)
    path = source(name, find)
    return village_props.stand_in(name) if path is None else hard(path, KIT.get(name, (name, 1))[1])


def rimmed(image):
    """그림을 2px 씩 넓히고 둘레에 짙은 남빛 테두리를 두릅니다."""
    wide = Image.new("RGBA", (image.width + 4, image.height + 4))
    wide.paste(image, (2, 2))
    solid = np.asarray(wide)[..., 3] > 127
    edge = ndimage.binary_dilation(solid, np.ones((3, 3)), iterations=2) & ~solid
    out = np.asarray(wide).copy()
    out[edge] = (58, 66, 118, 255)
    return Image.fromarray(out)


def set_down(image):
    """엎은 그릇 위의 눈뭉치에서 그릇을 빼고, 밑을 눈에 살짝 묻습니다. 땅에 닿는 점은 (20, 34) 입니다."""
    a = np.asarray(image.convert("RGBA"))[:BALL_END + len(SNOW)].copy()
    a[BALL_END:] = 0
    for k, (left, right, tint) in enumerate(SNOW):
        a[len(a) - 1 - k, left:right] = (*tint, 255)
    return Image.fromarray(a)


def main():
    kit, to = [Path(one) for one in sys.argv[1].split(":")], Path(sys.argv[2])
    table = json.loads((to / "props.json").read_text())
    find = lambda name: next((k / f"{name}.png" for k in kit if (k / f"{name}.png").exists()), None)
    for name, one in NEW.items():
        image = picture(name, find)
        assert image.size == one["size"], f"{name}: 그림의 크기가 {image.size} 라 발의 자리가 어긋납니다"
        table[name] = row(name, image) | {"house": True}      # 그늘은 땅의 그림에 길게 구워 둡니다(blizzard_pass.py 의 shadows)
        image.save(to / f"{name}.png", optimize=True)
    for name, one in FELLED.items():
        for each in (name, f"{name}_1") if "lee" in one else ():
            if each in table:                          # 금이 간 바위도 그대로 바람을 막습니다
                table[each]["lee"] = one["lee"]
    for name in LOOSE:
        if source(name, find):
            image = hard(source(name, find))
            (rimmed(image) if name in RIMMED else image).save(to / f"{name}.png", optimize=True)
    for name, old in SET_DOWN.items():
        set_down(Image.open(to / f"{old}.png")).save(to / f"{name}.png", optimize=True)
        table[name] = {"foot": [20, 34], "radius": 0, "cover": False, "see": True}
    (to / "props.json").write_text(json.dumps(table))
    print("넣음", len(NEW), "아직 네모인 것", [name for name in NEW if source(name, find) is None], "아직 없는 그림", [name for name in LOOSE if source(name, find) is None], "그늘을 적지 못한 바위", [name for name in FELLED if "lee" in FELLED[name] and name not in table])


if __name__ == "__main__":
    main()
