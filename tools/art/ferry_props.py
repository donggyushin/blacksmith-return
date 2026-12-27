"""하늘 나룻배의 물건(배, 등불, 선착장, 솥, 그릇)을 게임에 넣습니다. codex 가 그린 크기 그대로입니다(그림 폴더의 round-2026-12-28-journey/BRIEF_FERRY.md).

    uv run --no-project --with pillow --with numpy python -I tools/art/ferry_props.py <그린 폴더(round-2026-12-28-journey/ferry)> game/assets/ferry

배의 그림을 바꾸면 scripts/world/skyboat.gd 위쪽의 자리도 맞춥니다. 성직자가 땅에 그은 금(chalk)은 여기서 그립니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
SAME = {"boat": "boat", "boat_front": "boat_front", "lamp_on": "lamp_on", "lamp_off": "lamp_off", "post_chain": "post_chain", "cauldron": "cauldron", "cauldron_open": "cauldron_open", "bowl_stew": "bowl"}
BOARDS = 133              # 선착장 그림에서 판자가 끝나고 들보가 시작하는 줄
DEEP = 172                # 게임에서 판자가 앞뒤로 덮어야 하는 길이(ferry.py 의 DECK, BEAM)
CHALK = [(4, 8), (150, 34), (330, 60), (500, 40), (504, 70)]      # 금이 꺾이는 점들과 그림의 크기


def lay(deck):
    """판자는 위아래로 뻗은 결이라, 줄을 고르게 되풀이해 늘려도 티가 나지 않습니다."""
    a = np.array(deck)
    rows = np.linspace(0, BOARDS - 1, DEEP).round().astype(int)
    return Image.fromarray(np.concatenate([a[rows], a[BOARDS:]]))


def draw_chalk():
    """성직자가 땅에 그은 금. 우리와 오크의 자리를 가릅니다."""
    chalk = Image.new("L", CHALK[-1])
    ImageDraw.Draw(chalk).line(CHALK[:-1], fill=255, width=5, joint="curve")
    w, h = chalk.size
    dust = (np.array(chalk) > 0) & (np.random.default_rng(11).random((h // 2 + 1, w // 2 + 1)).repeat(2, 0).repeat(2, 1)[:h, :w] > 0.16)
    return Image.fromarray(np.dstack([np.full((h, w), 244), np.full((h, w), 240), np.full((h, w), 226), dust * 255]).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    for source, name in SAME.items():
        Image.open(ART / f"{source}.png").convert("RGBA").save(OUT / f"{name}.png", optimize=True)
    lay(Image.open(ART / "deck.png").convert("RGBA")).save(OUT / "deck.png", optimize=True)
    draw_chalk().save(OUT / "chalk.png", optimize=True)
    print("넣었습니다", {name: Image.open(OUT / f"{name}.png").size for name in [*SAME.values(), "deck", "chalk"]})
