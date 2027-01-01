"""눈싸움에서 토비가 던지는 시트(priest/throw)를 만듭니다. 토비는 약병을 던지는 그림(priest/toss)이 이미 있어, 앞 세 장의 손에 든 병을 눈뭉치로 바꿔 그리기만 합니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/snow_toby.py [--look <그림>]

토비를 부르는 E 칸의 그림(ui/icon_pack)도 여기서 만듭니다. 뒤에서 본 토비의 등짐을 그대로 오려 줄인 것입니다. --icon 을 붙이면 이것만 만듭니다.

장의 짜임은 다른 세 사람의 throw 와 같습니다(snow_sheets.py): 0~1 젖힘, 2 놓기 바로 앞, 3 손을 떠남, 4~7 다시 섬. 공이 떠나는 자리는 hand.json 에 적습니다.
넣은 뒤에는 --import, pack_sheets.py, --import 의 차례로 돌립니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
from kit_icons import shrink
from loose_sheets import OUT, ROWS
from snow_sheets import ball, note_hand

CELL, FOOT, WIDE = 256, (128, 200), 26
# 방향마다 앞 세 장의 병의 한가운데(칸 안의 자리)
AT = {
    "S": [(113, 111), (92, 74), (86, 69)], "SE": [(104, 117), (77, 72), (83, 72)], "E": [(101, 107), (82, 82), (77, 81)], "NE": [(165, 94), (140, 95), (187, 76)],
    "N": [(164, 88), (171, 94), (186, 71)], "NW": [(98, 99), (159, 62), (175, 58)], "W": [(134, 106), (172, 77), (88, 63)], "SW": [(95, 70), (140, 51), (153, 56)],
}


# 뒤에서 본 토비(priest/idle 의 N 첫 장)에서 등짐의 자리 [왼, 위, 오른, 아래]: 둘둘 만 이불, 상자, 양옆의 주머니
PACK = [(95, 72, 162, 94), (106, 88, 152, 144), (93, 113, 108, 139), (150, 113, 167, 139)]


def icon():
    row = ROWS.index("N") * CELL
    body = Image.open(OUT / "priest/idle.png").convert("RGBA").crop((0, row, CELL, row + CELL))
    made = Image.new("RGBA", (CELL, CELL))
    for box in PACK:
        made.paste(body.crop(box), box[:2])
    made = shrink(made, 34)
    made.save(OUT.parent / "ui/icon_pack.png", optimize=True)
    print("icon_pack", made.size)


def main():
    if "--look" not in sys.argv:
        icon()
    if "--icon" in sys.argv:
        return
    sheet = Image.open(OUT / "priest/toss.png").convert("RGBA")
    made = ball(WIDE)
    hand = {}
    for row, way in enumerate(ROWS):
        for frame, (x, y) in enumerate(AT[way]):
            box = (frame * CELL, row * CELL, (frame + 1) * CELL, (row + 1) * CELL)
            a = np.array(sheet.crop(box))
            c = a[..., :3].astype(int)
            yy, xx = np.mgrid[0:CELL, 0:CELL]
            near = np.hypot(xx - x, yy - y) < 24
            glass = near & (a[..., 3] > 0) & (c[..., 1] > c[..., 0] + 14) & (c[..., 1] > c[..., 2] - 12)      # 눈뭉치 밖으로 삐져나온 병의 풀빛
            a[glass] = 0
            outside = np.hypot(xx + 0.5 - x, yy + 0.5 - y) > WIDE / 2
            spots, count = ndimage.label((a[..., 3] > 0) & outside, np.ones((3, 3)))
            for i in range(1, count + 1):      # 눈뭉치 둘레에 동떨어져 남은 병의 테두리
                if (spots == i).sum() <= 16:
                    a[spots == i] = 0
            one = Image.fromarray(a)
            one.alpha_composite(Image.fromarray(made), (x - WIDE // 2, y - WIDE // 2))
            sheet.paste(one, box[:2])
        hand[way] = [AT[way][2][0] - FOOT[0], AT[way][2][1] - FOOT[1]]
    if "--look" in sys.argv:
        page = Image.new("RGBA", (3 * 200, 8 * 200), (150, 165, 195, 255))
        for row in range(8):
            for frame in range(3):
                x, y = AT[ROWS[row]][frame]
                left, top = frame * CELL + x - 33, row * CELL + y - 33
                page.alpha_composite(sheet.crop((left, top, left + 66, top + 66)).resize((200, 200), Image.NEAREST), (frame * 200, row * 200))
        page.convert("RGB").save(sys.argv[sys.argv.index("--look") + 1])
        return
    sheet.save(OUT / "priest/throw.png")
    note_hand("priest", {"throw": hand})
    print("priest/throw", sheet.size, hand)


if __name__ == "__main__":
    main()
