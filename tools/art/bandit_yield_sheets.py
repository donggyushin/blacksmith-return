"""무기를 놓친 졸개의 시트(yield.png), 손목을 맞아 휘청이는 시트(reel.png), 손에서 튕겨 나간 무기의 낱장(loose.png)을 묶습니다.
  uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/bandit_yield_sheets.py
칸 256, 발 (128, 200), 줄 S E N(왼쪽은 게임이 뒤집음). 차례는 STEP(두 손을 들고 물러나기) 여섯 장, DROP(털썩 주저앉기) 두 장, SIT(앉아서 떨기) 네 장이고,
scripts/actors/bandit.gd 의 YIELD 와 같습니다.

그림은 졸개의 선 그림에서 무기를 지우고 두 손을 들게 고친 것을(PixelLab edit_image_pixen) 첫 장으로 주어 이어 뽑은 것입니다(animate_image_pixminimax 16장).
앉은 자세를 따로 그리면 몸이 커져서, 선 자세에서 이어지게 했습니다. 휘청이는 동작은 맞은 그림(hurt)을 첫 장으로 준 것이고, 여덟 장이 되풀이됩니다. 재료와 뽑은 일의 번호는 그림 폴더의 round-2026-12-29-village/bandits/ 에 있습니다.
무기의 낱장은 PixelLab 이 그린 한 장을 돌린 것입니다: 칸 96, 한 바퀴 SPIN 장, 첫 장은 칼끝(활은 위 끝)이 바로 아래를 봅니다.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-village/bandits/raw"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
CELL, FOOT = 256, (128, 200)
# 졸개마다, 방향마다 [물러나기 6, 주저앉기 2, 떨기 4]. 떨기는 되풀이합니다
PICK = {
    "sword": {"S": [0, 2, 3, 5, 6, 8, 9, 10, 11, 13, 14, 16], "E": [0, 1, 2, 3, 4, 6, 9, 10, 11, 12, 13, 15], "N": [0, 1, 2, 3, 4, 6, 7, 8, 9, 11, 13, 15]},
    "bow": {"S": [0, 1, 3, 4, 5, 7, 8, 9, 11, 13, 14, 16], "E": [0, 1, 2, 3, 4, 6, 8, 9, 10, 12, 13, 15], "N": [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 13, 15]},
}
# 휘청이는 여덟 장. 첫 장이 맞은 그림과 이어지고, 끝 장에서 첫 장으로 되풀이합니다. 활 든 졸개는 시위가 당겨진 장을 뺐습니다
REEL = {
    "sword": {"S": [0, 1, 2, 3, 4, 5, 6, 7], "E": [0, 1, 2, 3, 4, 5, 6, 7], "N": [0, 1, 2, 3, 4, 5, 6, 7]},
    "bow": {"S": [9, 10, 11, 12, 13, 14, 15, 16], "E": [0, 1, 2, 3, 4, 5, 6, 7], "N": [0, 2, 4, 6, 8, 10, 12, 14]},
}
SITTING = 7                                           # 이 차례부터는 앉은 그림이라, 몸의 가운데를 다른 데서 찾습니다
SPIN, LOOSE = 16, 96
WEAPONS = {"sword": ("sabre", 34.0), "bow": ("bow", 0.0)}      # 낱장과, 끝이 바로 아래를 보게 하려고 돌리는 각도(도, 시계 방향)


def clean(image: Image.Image) -> np.ndarray:
    """반투명한 테두리를 없애고 몸에서 떨어진 작은 점을 지웁니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    for i, size in enumerate(ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1)), 1):
        if size < 14:
            a[labels == i] = 0
    return a


def middle(a: np.ndarray, seated: bool) -> float:
    """몸의 가운데 x. 선 그림은 온몸의 무게 중심, 앉은 그림은 다리를 뻗고 있어 윗몸만 봅니다."""
    solid = a[..., 3] > 0
    if seated:
        rows = np.where(solid.any(1))[0]
        solid[int(rows[0] + (rows[-1] - rows[0]) * 0.62):] = False
    return float(np.where(solid)[1].mean())


def build(who: str) -> None:
    sheet = Image.new("RGBA", (CELL * 12, CELL * 3))
    for row, way in enumerate("SEN"):
        for column, shot in enumerate(PICK[who][way]):
            a = clean(Image.open(ART / f"yield_{who}_{way}" / f"{shot:02d}.png"))
            bottom = int(np.where((a[..., 3] > 0).any(1))[0][-1]) + 1
            at = (round(FOOT[0] - middle(a, column >= SITTING)), FOOT[1] - bottom)
            cell = Image.new("RGBA", (CELL, CELL))
            cell.paste(Image.fromarray(a), at)
            sheet.paste(cell, (column * CELL, row * CELL))
    sheet.save(OUT / who / "yield.png", optimize=True)
    print(who, sheet.size)


def reel(who: str) -> None:
    """넣은 칸(224, 발 (112, 204))을 그대로 옮깁니다. 발이 같은 자리에 있어, 장마다 따로 맞추면 오히려 흔들립니다."""
    sheet = Image.new("RGBA", (CELL * 8, CELL * 3))
    for row, way in enumerate("SEN"):
        for column, shot in enumerate(REEL[who][way]):
            a = clean(Image.open(ART / f"reel_{who}_{way}" / f"{shot:02d}.png"))
            sheet.paste(Image.fromarray(a), (column * CELL + FOOT[0] - 112, row * CELL + FOOT[1] - 204))
    sheet.save(OUT / who / "reel.png", optimize=True)
    print(who, "reel", sheet.size)


def spin(who: str) -> None:
    """한 장을 여덟 배로 키워 돌린 뒤 도로 줄여, 도트가 뭉개지지 않게 합니다."""
    name, lean = WEAPONS[who]
    a = clean(Image.open(ART / "keys" / f"{name}.png"))
    one = Image.fromarray(a)
    box = one.getbbox()
    one = one.crop(box)
    big = Image.new("RGBA", (LOOSE, LOOSE))
    big.paste(one, ((LOOSE - one.width) // 2, (LOOSE - one.height) // 2))
    big = big.resize((LOOSE * 8, LOOSE * 8), Image.NEAREST)
    strip = Image.new("RGBA", (LOOSE * SPIN, LOOSE))
    for i in range(SPIN):
        turned = np.array(big.rotate(-(180.0 + lean + 360.0 * i / SPIN), Image.NEAREST))
        strip.paste(Image.fromarray(turned[4::8, 4::8]), (i * LOOSE, 0))
    strip.save(OUT / who / "loose.png", optimize=True)
    print(who, "loose", strip.size)


for one in PICK:
    build(one)
    reel(one)
    spin(one)
