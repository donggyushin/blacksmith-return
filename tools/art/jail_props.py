"""감옥의 철창 그림을 게임에 넣고 assets/props/props.json 에 더합니다.

    uv run --no-project --with pillow --with numpy python tools/art/jail_props.py <그림 폴더> <게임의 props 폴더> [가방의 그림 폴더]

가방의 그림 폴더를 주면, 가방을 뺀 이불(jail_bedroll)과 주울 수 있는 가방(pack)도 넣습니다(굴의 이불 cave_bedroll 에서 가방을 따로 뗀 것).

굴의 소품(cave_props.py)과 달리 그림의 가장자리를 잘라 내지 않습니다. 고정 창살과 문 세 장은 폭이 정해져 있어
(160 + 150 + 160) 나란히 놓으면 한 줄이 되고, 자르면 이음매가 어긋납니다. 놓는 자리는 jail.py 의 BARRED, DOOR 입니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ART, TO = Path(sys.argv[1]), Path(sys.argv[2])
# 이름: 그림의 크기. 발(foot)은 밑변의 한가운데입니다
ROW = {"jail_bars_l": (160, 210), "jail_door": (150, 210), "jail_bars_r": (160, 210)}
GROUND = 2                                            # 발은 밑변에서 이만큼 위(창살의 밑동이 땅에 닿는 줄)


def load(name: str) -> Image.Image:
    a = np.array(Image.open(ART / f"{name}.png").convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)      # 반투명한 테두리는 어두운 굴에서 뿌옇게 보입니다
    a[a[..., 3] == 0] = 0
    return Image.fromarray(a)


def hinge(image: Image.Image) -> list[int]:
    """열린 문의 경첩 기둥의 밑동. 기둥은 그림의 왼쪽 끝에 곧게 서 있고, 문짝은 거기서 오른쪽 아래로 뻗습니다."""
    a = np.array(image.getchannel("A")) > 0
    # 기둥: 왼쪽에서 처음 만나는, 위에서 아래까지 꽉 찬 열들의 한 묶음(그 오른쪽의 꽉 찬 열은 문짝의 창살입니다)
    tall = a.sum(0)
    full = tall >= tall[:24].max() * 0.9
    first = int(np.argmax(full))
    post = [first]
    while full[post[-1] + 1]:
        post.append(post[-1] + 1)
    low = max(int(np.where(a[:, x])[0].max()) for x in post)
    return [int(round((post[0] + post[-1]) / 2)), low + 1 - GROUND]


table = json.loads((TO / "props.json").read_text())
for name, size in ROW.items():
    image = load(name)
    assert image.size == size, f"{name}: {image.size}, {size} 이어야 세 장이 한 줄로 이어집니다"
    image.save(TO / f"{name}.png", optimize=True)
    # see: 창살 사이로 뒤가 보이는 소품. 사람이 뒤에 있어도 반투명하게 하지 않고 둥근 그림자도 깔지 않습니다(prop.gd)
    table[name] = {"foot": [size[0] // 2, size[1] - GROUND], "radius": 0, "cover": False, "see": True}
    print(name, image.size, table[name])
image = load("jail_door_open")
image.save(TO / "jail_door_open.png", optimize=True)
table["jail_door_open"] = {"foot": hinge(image), "radius": 0, "cover": False, "see": True}
print("jail_door_open", image.size, table["jail_door_open"])
if len(sys.argv) > 3:
    PACK = Path(sys.argv[3])
    bed = Image.open(PACK / "bedroll_bare.png").convert("RGBA")
    assert bed.size == (150, 70), "굴의 이불(cave_bedroll)과 같은 크기여야 같은 자리에 놓입니다"
    bed.save(TO / "jail_bedroll.png", optimize=True)
    table["jail_bedroll"] = dict(table["cave_bedroll"])
    pack = Image.open(PACK / "pack.png").convert("RGBA")
    pack = pack.crop(pack.getbbox())
    pack.save(TO / "pack.png", optimize=True)
    print("jail_bedroll", bed.size, table["jail_bedroll"], "pack", pack.size)
(TO / "props.json").write_text(json.dumps(table))
