"""리드가 장부에 그려 둔 펜 그림 네 개. codex 가 흰 바탕에 2x2 로 그린 한 장을 나누고, 바탕을 비워 assets/ui/ledger_<이름>.png 로 적습니다.

    uv run --no-project --with pillow --with numpy python -I tools/art/ledger_sketches.py <그림 폴더>/round-2026-12-29-village/kit game/assets/ui
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

NAMES = ["bell", "comb", "horse", "swords"]
INK = (92, 54, 34)
WIDE = 236        # 긴 쪽의 길이
STEPS = 4         # 잉크의 짙기를 이만큼의 단으로 나눠 도트처럼 또렷하게 둡니다

if __name__ == "__main__":
    kit, to = Path(sys.argv[1]), Path(sys.argv[2])
    page = np.array(Image.open(kit / "ledger_sketches.png").convert("L")).astype(float)
    ink = np.clip((250 - page) / (250 - page.min()), 0, 1)
    half = page.shape[0] // 2
    for i, name in enumerate(NAMES):
        one = ink[i // 2 * half:(i // 2 + 1) * half, i % 2 * half:(i % 2 + 1) * half]
        ys, xs = np.where(one > 0.4)
        one = Image.fromarray((one[ys.min():ys.max() + 1, xs.min():xs.max() + 1] * 255).astype(np.uint8))
        k = WIDE / max(one.size)
        small = np.array(one.resize((round(one.width * k), round(one.height * k)), Image.BOX)).astype(float) / 255
        small = np.clip(small * 1.7, 0, 1)      # 줄이며 옅어진 가는 선을 되살립니다
        out = np.zeros((*small.shape, 4), np.uint8)
        out[..., :3] = INK
        out[..., 3] = np.round(small * STEPS) / STEPS * 235
        out[out[..., 3] == 0] = 0
        Image.fromarray(out).save(to / f"ledger_{name}.png", optimize=True)
        print(name, small.shape[::-1])
