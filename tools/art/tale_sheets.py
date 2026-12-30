"""붉은 안개 숲의 둘째 저녁에 쓰는 동작과 물건을 묶습니다: 밥을 짓는 주인공, 전설을 들려주는 토비, 장작에 꽂힌 대검과 그 날밑에 걸린 냄비.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/tale_sheets.py [--look <그림>] [--props <그림>]

게임의 시트에서 칸(256)을 그대로 잘라 PixelLab 에 주고 받은 것이라 서 있는 그림, 앉은 그림과 자리가 같고, 한 방향씩만 있습니다. 줄은 S SE E NE N NW W SW 이고, 장은 그림 폴더의 round-2026-12-29-north/pixellab/raw/tale/ 에 0.png(준 그림), 1.png, ... 로 있습니다.
국자를 젓는 동작(stew)은 막대의 끝이 화면에서 너무 크게 돌아, 막대를 지우고 끝이 냄비 안의 작은 원을 돌게 다시 그립니다. 주인공이 설 자리는 냄비 속 죽의 가운데에서 (-69, 40) 입니다.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
from loose_sheets import CELL, OUT, ROWS, bind, cell, save
from village_sheets import clean

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/pixellab/raw/tale"
PROPS = OUT.parent / "props"
# 인물/동작: (방향, 폴더, 쓸 장). "한 번"은 끝 장에서 멈추고 다음 동작으로 넘깁니다
SHEETS = {
    "priest/flint": ("SW", "flint", range(1, 13)),      # 돌 둘을 세 번 부딪고 들여다봄(되풀이). 맞부딪는 장은 2, 6, 9
    "priest/chat": ("S", "chat", range(8)),             # 숟가락을 흔들며 신나게 말함(되풀이)
    "priest/grace": ("S", "grace", range(1, 13)),       # 두 손을 모으고 고개를 숙인 뒤 다시 숟가락을 듦(한 번). 손을 모은 동안은 3~7
    "priest/spring": ("S", "spring", range(1, 5)),      # 벌떡 일어나 두 팔을 벌림(한 번). 거꾸로 틀지 않음
    "priest/loud": ("S", "loud", range(8)),             # 두 팔을 벌린 채 큰 소리로 말함(되풀이)
    "priest/cart": ("S", "cart", range(1, 13)),         # 두 팔로 왼쪽에서 오른쪽까지 훑음. 수레가 지나감(한 번)
    "priest/high": ("S", "high", range(1, 13)),         # 까치발로 두 손을 치켜듦. 집채만 한 키(한 번). 들고 있는 동안은 2~9
    "priest/slurp": ("S", "slurp", range(1, 17)),       # 그릇을 들어 후루룩 마시고 소매로 입을 닦음(한 번). 들이켜는 동안은 3~8
    "priest/sorry": ("S", "sorry", range(1, 17)),       # 숟가락을 떨어뜨리고, 그릇을 안고 꾸벅꾸벅 두 번 절함(한 번). 숟가락은 0~2 에 떨어지고, 3 부터는 물건(spoon)으로 놓음
    "priest/settle": ("S", "settle", range(3, 9)),      # 멋쩍게 도로 앉음(한 번)
    "priest/sink": ("S", "sink", range(1, 9)),          # 웃음이 걷히고 숟가락을 그릇에 내려놓음(한 번)
    "priest/hush": ("S", "hush", range(8)),             # 그릇을 내려다보며 조용히 앉아 있음(되풀이)
    "hero_bare/kneel": ("S", "kneel", range(1, 6)),     # 서 있다가 무릎을 꿇음(한 번)
    "hero_bare/knelt": ("S", "knelt", range(8)),        # 무릎 꿇고 있음(되풀이)
    "hero_bare/chop": ("S", "chop", range(8)),          # 도마 위의 감자를 썲(되풀이). 도마는 그림 안에 있음
    "hero_bare/set_l": ("S", "set_l", range(1, 9)),     # 장갑 낀 손으로 화면 왼쪽에 하나 내려놓음(한 번). 손이 땅에 닿는 장은 3. 그릇은 물건으로 놓음
    "hero_bare/set_r": ("S", "set_r", range(1, 9)),     # 맨손으로 화면 오른쪽에 하나 내려놓음(한 번). 닿는 장은 3
    "hero_bare/stew": ("SE", "stew", [0, 1, 2, 3, 10, 11]),      # 국자를 저음(되풀이)
    "hero_bare/paper": ("E", "paper", range(1, 13)),    # 품에서 찢어진 명령서를 꺼내 무릎에 펴고 내려다봄(한 번)
    "hero_bare/palm": ("E", "palm", range(1, 13)),      # 장갑 낀 손을 들어 내려다보다 쥠(한 번). 펴고 있는 동안은 4~10
}
BLUSH = {(254, 60, 60): (252, 168, 130), (224, 21, 26): (230, 118, 84), (190, 14, 16): (178, 78, 56)}      # 물감을 부은 듯 새빨간 얼굴을 발그레하게
SCOOP = (128 + 69, 200 - 40)      # 냄비 속 죽의 가운데(칸의 px)
TURN = ((0, 13), (40, 13), (90, 13), (150, 13), (210, 13), (280, 13))      # 장마다 막대의 끝이 도는 각도와 반지름. 세로는 SQUASH 배
SQUASH = 0.36
RIPPLE = (240, 234, 200, 255)


def blush(a):
    a = a.copy()
    on = a[..., 3] > 0
    for old, new in BLUSH.items():
        a[on & (np.abs(a[..., :3].astype(int) - old).sum(-1) < 40), :3] = new
    return a


def spoonless(a):
    """떨어지는 숟가락은 앞의 세 장에만 둡니다."""
    return clean(Image.fromarray(a), alone=True)


def stir(a, k):
    """주먹 밑으로 뻗은 막대를 지우고, 끝이 냄비 안의 작은 원을 돌게 다시 그립니다."""
    a = a.copy()
    on = a[..., 3] > 0
    last = max(y for y in range(130, 215) if on[y, 156:236].any())
    y = last
    while True:      # 끝에서 위로. 막대보다 넓어지는 줄이 주먹입니다
        xs = np.nonzero(on[y, 150:236])[0] + 150
        run = xs[np.r_[True, np.diff(xs) == 1].cumprod().astype(bool)] if len(xs) else xs
        if len(xs) and np.ptp(xs) > 10:
            break
        a[y, 150:236] = 0
        top, y = (float(xs.mean()) if len(xs) else top, y), y - 1
    start = np.array(top)
    angle, far = TURN[k]
    end = np.array([SCOOP[0] + far * math.cos(math.radians(angle)), SCOOP[1] + far * SQUASH * math.sin(math.radians(angle))])
    way = end - start; long = np.linalg.norm(way); way /= long; side = np.array([-way[1], way[0]])
    yy, xx = np.mgrid[0:CELL, 0:CELL]
    u, v = (xx - start[0]) * way[0] + (yy - start[1]) * way[1], (xx - start[0]) * side[0] + (yy - start[1]) * side[1]
    free = a[..., 3] == 0
    for wide, color in ((2.9, (10, 5, 8)), (1.7, (127, 63, 29))):
        a[free & (u >= -2) & (u <= long) & (np.abs(v) <= wide)] = (*color, 255)
    a[free & (u >= -2) & (u <= long) & (np.abs(v) <= 1.7) & (v < -0.4)] = (168, 96, 44, 255)
    # 죽에 잠긴 자리: 끝을 자르고 둘레에 옅은 물결을 두릅니다
    ring = ((xx - end[0]) / 6.0) ** 2 + ((yy - end[1] + 1.0) / 2.6) ** 2
    a[(yy > end[1] - 1) & (xx > 160)] = 0
    a[(ring <= 1) & (ring > 0.42) & (yy >= end[1] - 1)] = RIPPLE
    # 손목에 남은 가시 같은 점
    for _ in range(4):
        on = a[..., 3] > 0
        near = ndimage.convolve(on.astype(int), np.ones((3, 3), int)) - on
        thorn = on & (near <= 2)
        thorn[:, :154] = thorn[:, 174:] = thorn[:92] = thorn[126:] = False
        a[thorn] = 0
    return a


def turned(name, old, new):
    """이미 있는 시트의 한 줄을 뒤집어 비어 있는 줄에 더합니다."""
    path = OUT / f"{name}.png"
    sheet = np.array(Image.open(path).convert("RGBA"))
    j, k = ROWS.index(old), ROWS.index(new)
    for i in range(sheet.shape[1] // CELL):
        one = sheet[j * CELL:(j + 1) * CELL, i * CELL:(i + 1) * CELL]
        sheet[k * CELL:(k + 1) * CELL, i * CELL:(i + 1) * CELL] = one[:, ::-1]
    save(name, sheet)


def main():
    made = {}
    for name, (d, folder, picks) in SHEETS.items():
        pages = [cell(ART / folder / f"{k}.png") for k in picks]
        if name == "priest/sorry":
            pages = [blush(page if i < 3 else spoonless(page)) for i, page in enumerate(pages)]
        elif name == "hero_bare/stew":
            pages = [stir(page, k) for k, page in enumerate(pages)]
        elif name != "hero_bare/chop":
            pages = [spoonless(page) for page in pages]
        made[name] = bind({d: pages})
        save(name, made[name])
    turned("elf/eat", "SE", "SW")      # 둘째 저녁에는 에일라가 불의 오른쪽에 앉음(첫 저녁의 시트는 supper_sheets.py)
    if "--look" in sys.argv:
        page = Image.new("RGBA", (max(s.shape[1] for s in made.values()), 200 * len(made)), (96, 112, 84, 255))
        for k, (name, sheet) in enumerate(made.items()):
            j = ROWS.index(SHEETS[name][0])
            page.alpha_composite(Image.fromarray(sheet[j * CELL + 30:j * CELL + 230]), (0, k * 200))
        page.convert("RGB").save(sys.argv[sys.argv.index("--look") + 1])


if __name__ == "__main__":
    main()
