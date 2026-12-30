"""길에 흘린 감자 세 가지. 빛깔은 토비의 감자 자루(props/sack_potato.png)에 든 감자보다 조금 짙어 흙길에서 또렷합니다.  uv run --no-project --with pillow python tools/art/potatoes.py game/assets/props

한 칸은 16x12 이고 밑변의 가운데가 땅에 닿습니다. 고블린이 달아난 길에 놓는 것은 게임의 scripts/world/sack.gd 이고, 자리는 red_fights.py 의 GONE 의 trail 입니다.
"""
import sys
from pathlib import Path

from PIL import Image

INK = {"o": (12, 7, 9), "h": (242, 206, 142), "L": (224, 180, 110), "M": (192, 144, 86), "D": (148, 106, 66), "e": (98, 42, 38)}
SHAPES = ["""
.....ooooooo....
...oohhhLLLLoo..
..ohhLLLLeLLLMo.
.ohLLLLLLLLLLMMo
.oLLeLLLLLLLMMMo
oLLLLLLLLLLLMMDo
oLLLLLLLeLLMMMDo
oMLLLLLLLLMMMDDo
.oMMLeLLMMMMDDo.
..oDMMMMMMDDDo..
...oooooooooo...
................""", """
................
...ooooooooo....
.oohhhhLLLLLoo..
ohhLLLLLLLeLLMo.
oLLLeLLLLLLLLMMo
oLLLLLLLLLLLLMDo
oMLLLLLLeLLLMMDo
.oMMLLLLLLMMDDo.
..ooDMMMMDDDoo..
....oooooooo....
................
................""", """
.........oooo...
.......oohhLLo..
.....oohhLLLLMo.
....ohLLLLeLLMo.
...ohLLLLLLLLMDo
..ohLLeLLLLLMMDo
..oLLLLLLLLMMDo.
..oMLLLLeLMMDDo.
...oMMLLMMMDoo..
....oDDDDDoo....
.....ooooo......
................"""]

strip = Image.new("RGBA", (16 * len(SHAPES), 12))
for k, shape in enumerate(SHAPES):
    for y, row in enumerate(shape.strip().split("\n")):
        assert len(row) == 16, (k, y, len(row))
        for x, one in enumerate(row):
            if one != ".":
                strip.putpixel((k * 16 + x, y), INK[one] + (255,))
strip.save(Path(sys.argv[1]) / "potatoes.png")
