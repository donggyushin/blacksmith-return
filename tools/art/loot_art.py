"""바닥에 쏟아지는 것의 그림(assets/props/loot_*.png)을 만듭니다. 칸은 높이와 같은 정사각형이고, 가로로 이어진 칸이 장입니다(loot.gd 의 Piece).
  uv run --no-project --with pillow --with numpy python -I tools/art/loot_art.py
- coin: 도는 금화 여섯 장. 게임의 도트에 맞춰 손으로 찍은 점입니다(테두리·빛·그늘 다섯 빛깔).
- sack: 놓친 고블린이 흘리는 돈자루. 가방 창의 금화 그림(icon_gold.png)에서 흩어진 동전을 뺀 것입니다.
- berry: 산딸기. 가방의 그림(icon_berry.png)과 같습니다.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2] / "game/assets"
EDGE, DARK, GOLD, LIGHT, SHINE = (92, 48, 16), (196, 122, 24), (244, 178, 44), (255, 222, 98), (255, 250, 214)


def coin(half: int) -> Image.Image:
    """가로 반지름이 half 인 동전 한 장. 도는 동안 좁아집니다."""
    im = Image.new("RGBA", (18, 18))
    d = ImageDraw.Draw(im)
    x0, x1 = 9 - half, 8 + half
    if half <= 2:                                   # 옆에서 본 동전은 얇은 막대입니다
        d.rectangle((x0, 2, x1, 15), EDGE)
        d.rectangle((x0 + 1, 3, x1 - 1, 14), GOLD)
        d.line((x0 + 1, 3, x0 + 1, 11), LIGHT)
        return im
    d.ellipse((x0, 1, x1, 16), EDGE)
    d.ellipse((x0 + 1, 2, x1 - 1, 15), DARK)
    d.ellipse((x0 + 1, 2, x1 - 2, 14), GOLD)
    if half >= 5:                                   # 안쪽의 둥근 테와 가운데의 무늬
        d.ellipse((x0 + 3, 4, x1 - 3, 13), DARK)
        d.ellipse((x0 + 4, 5, x1 - 3, 13), GOLD)
        d.rectangle((8, 7, 9, 10), DARK)
    d.arc((x0 + 1, 2, x1 - 2, 14), 150, 280, LIGHT)
    d.point([(x0 + 3, 4), (x0 + 4, 3), (x0 + 4, 4)] if half >= 5 else [(x0 + 2, 5), (x0 + 2, 6)], SHINE)
    return im


def main() -> None:
    frames = [coin(h) for h in (8, 6, 4, 2, 4, 6)]
    for i in (4, 5):                                # 돌아서는 반 바퀴는 빛이 반대쪽에 맺힙니다
        frames[i] = frames[i].transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    sheet = Image.new("RGBA", (18 * len(frames), 18))
    for i, f in enumerate(frames):
        sheet.alpha_composite(f, (i * 18, 0))
    sheet.save(ROOT / "props/loot_coin.png", optimize=True)

    gold = np.array(Image.open(ROOT / "ui/icon_gold.png").convert("RGBA"))
    # 자루에 기댄 동전 하나만 남기고, 그 아래와 왼쪽에 흩어진 동전은 뺍니다
    bag = gold.copy()
    bag[29:, :] = 0
    bag[26:, :6] = 0
    box = Image.fromarray(bag).getbbox()
    cut = Image.fromarray(bag).crop(box)
    side = max(cut.size)
    out = Image.new("RGBA", (side, side))
    out.alpha_composite(cut, ((side - cut.width) // 2, side - cut.height))
    out.save(ROOT / "props/loot_sack.png", optimize=True)

    berry = ROOT / "ui/icon_berry.png"
    if berry.exists():
        im = Image.open(berry).convert("RGBA")
        side = max(im.size)
        out = Image.new("RGBA", (side, side))
        out.alpha_composite(im, ((side - im.width) // 2, side - im.height))
        out.save(ROOT / "props/loot_berry.png", optimize=True)
    for name in ("coin", "sack", "berry"):
        at = ROOT / f"props/loot_{name}.png"
        print(name, Image.open(at).size if at.exists() else "없음")


main()
