"""들꽃 고개의 첫 저녁(pass_story.py)에 쓰는 동작을 시트로 묶습니다: 냄비를 젓고 꿀단지를 끌어안는 토비, 그릇을 들고 먹는 세 사람, 칼을 갈다 말고 고개를 드는 주인공.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/supper_sheets.py [--look <그림>]

게임의 시트에서 앉은 칸(256)을 그대로 잘라 PixelLab 에 주고 받은 것이라 앉은 그림(sit)과 자리가 같고, 한 방향씩만 있습니다. 줄은 S SE E NE N NW W SW 이고, 장은 그림 폴더의 round-2026-12-29-north/pixellab/raw/supper/ 에 0.png(준 그림), 1.png, ... 로 있습니다.
젓는 동작은 국자의 끝을 지우고 손잡이를 늘여, 앞뒤 두 장으로 나눈 냄비(pass_props.py 의 camp_pot 과 camp_pot_front) 사이에서 죽에 잠긴 것처럼 보이게 합니다. 토비가 앉을 자리는 냄비의 자리에서 (76, -32) 입니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from loose_sheets import CELL, ROWS, bind, cell, clean, save

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/pixellab/raw/supper"
# 인물/동작: (방향, 폴더, 쓸 장)
SHEETS = {
    "priest/stir": ("SW", "stir", range(16)),                       # 냄비를 저음(되풀이)
    "priest/hug": ("SW", "hug", range(12)),                         # 천으로 덮은 꿀단지를 끌어안고 눈치를 봄(되풀이)
    "priest/gulp": ("SW", "gulp", range(1, 25)),                    # 천을 걷고 단지째 들이켠 뒤 내림(한 번)
    "priest/empty": ("SW", "empty", [0, 5, 6, 7, 8, 9, 10, 11]),    # 입가에 꿀을 묻힌 채 빈 단지를 안고 있음(되풀이)
    "hero_bare/eat": ("E", "eat_hero", range(5, 16)),               # 한 술 떠서 맛있게 먹음(되풀이)
    "reed/eat": ("W", "eat_reed", range(6, 16)),                    # 한 술 떠서 미심쩍게 들여다봄(되풀이)
    "elf/eat": ("SE", "eat_elf", range(5, 16)),                     # 조용히 먹음(되풀이)
    "hero_bare/hone_rest": ("SE", "rest_hero", range(1, 13)),       # 칼을 갈던 손을 멈추고, 고개를 들어 오른쪽에 앉은 사람을 봄(한 번. 0 은 hone 의 첫 장)
}
SCOOP = (34, 30)          # 국자의 끝을 지우는 너비와 높이
HEM = 182                 # 옷자락의 아래. 여기부터는 국자가 신발을 가리기도 해서 첫 장의 신발로 채웁니다
LONGER = 20               # 손잡이를 아래로 늘이는 줄
WOOD = np.array([[188, 118, 48], [206, 135, 56], [168, 100, 46], [150, 83, 33]])      # 손잡이의 밝은 쪽
STICK = [(13, 6, 10), (188, 118, 48), (188, 118, 48), (150, 83, 33), (96, 44, 26), (84, 36, 23), (13, 6, 10)]      # 손잡이를 가로로 자른 빛깔


def line(a, x, y):
    """국자의 목(x, y)에서 손까지 곧게 뻗은 손잡이의 기울기와 어긋난 만큼. 밝은 쪽과 어두운 쪽이 나란히 놓인 줄을 찾습니다."""
    best = (-1, 0.0, 0.0)
    for s in np.arange(0.7, 1.31, 0.02):
        for off in np.arange(-5, 5.1, 0.5):
            hit = 0
            for row in range(y - 26, y - 1):
                at = round(x + off + s * (y - row))
                if 0 <= at < CELL - 6 and a[row, at + 1, 3] > 0 and a[row, at + 5, 3] > 0:
                    light, middle, dark = (a[row, at + k, :3].astype(int) for k in (1, 3, 5))
                    hit += int(np.abs(WOOD - light).sum(1).min() < 30) + int(dark.sum() < 190 and middle.sum() < 330)
            best = max(best, (hit, s, off))
    if best[0] < 40:
        raise SystemExit("국자의 손잡이를 찾지 못했습니다")
    return best[1:]


def dip(a, whole):
    """국자의 끝을 지우고 손잡이를 늘입니다. whole 은 국자가 신발을 가리지 않는 첫 장입니다."""
    on = a[..., 3] > 0
    left = int(np.where(on[170:206, :70].any(0))[0][0])
    top = min(int(np.where(on[165:210, x])[0][0]) + 165 for x in range(left + 6, left + 20))
    x, y = left + 26, top + 2
    s, off = line(a, x, y)
    a = a.copy()
    a[top - 4:HEM, left - 1:x + 1] = 0
    a[HEM:top - 4 + SCOOP[1], left - 1:left - 1 + SCOOP[0]] = 0
    a[HEM:top - 4 + SCOOP[1], 80:left - 1 + SCOOP[0]] = whole[HEM:top - 4 + SCOOP[1], 80:left - 1 + SCOOP[0]]
    for row in range(top - 6, y + LONGER):
        at = round(x + off + s * (y - row))
        for k, color in enumerate(STICK):
            a[row, at + k] = (*color, 255)
    return clean(Image.fromarray(a))      # 떨어져 남은 점을 지웁니다


def main():
    made = {}
    for name, (d, folder, picks) in SHEETS.items():
        pages = [cell(ART / folder / f"{k}.png") for k in picks]
        if name == "priest/stir":
            pages = [dip(page, pages[0]) for page in pages]
        made[name] = bind({d: pages})
        save(name, made[name])
    if "--look" in sys.argv:
        page = Image.new("RGBA", (max(s.shape[1] for s in made.values()), CELL * len(made)), (96, 112, 84, 255))
        for k, (name, sheet) in enumerate(made.items()):
            j = ROWS.index(SHEETS[name][0])
            page.alpha_composite(Image.fromarray(sheet[j * CELL:(j + 1) * CELL]), (0, k * CELL))
        page.convert("RGB").save(sys.argv[sys.argv.index("--look") + 1])


if __name__ == "__main__":
    main()
