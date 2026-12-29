"""로딩 화면의 그림을 게임에 넣습니다.

    uv run --no-project --with pillow --with numpy python tools/art/loading_art.py [로딩 라운드의 폴더]

- <폴더>/codex2/<이름>.png → game/assets/loading/<이름>.webp (1920x1080). 이름은 scripts/story/places.gd 의 art 입니다. 여정의 그림은 round-2026-12-28-journey/loading/ 과 round-2026-12-28-camp/loading/(야영의 밤), round-2026-12-29-village/loading/(첫 마을), round-2026-12-29-north/loading/(북쪽 길)에 있습니다.
- <폴더>/codex/sword.png → game/assets/loading/sword.png. 게임 속의 대검처럼 칼끝부터 달아오르므로, 칼끝이 왼쪽에 오게 뒤집습니다.
그림마다 평균 밝기를 적어 줍니다. 이 게임은 밝은 쪽으로 만듭니다(기획자, 2026-12-27): 바깥은 125 이상, 굴 안과 밤은 95 이상.
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ART = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / "Documents/blacksmith-return-art/round-2026-12-27-loading"
OUT = ROOT / "game/assets/loading"
WIDE = 1200      # 대검은 화면에서 작으므로 줄여 넣습니다

OUT.mkdir(parents=True, exist_ok=True)
sword = Image.open(ART / "codex/sword.png").convert("RGBA").transpose(Image.Transpose.FLIP_LEFT_RIGHT)
sword.resize((WIDE, round(sword.height * WIDE / sword.width)), Image.LANCZOS).save(OUT / "sword.png")
wanted = re.findall(r'"([a-z_]+)"', " ".join(re.findall(r'"art": \[([^\]]*)\]', (ROOT / "game/scripts/story/places.gd").read_text())))
for name in wanted:
    at = next((p for p in (ART / "codex2" / f"{name}.png", *(ART.parent / f"round-2026-12-{part}/loading/{name}.png" for part in ("28-journey", "28-camp", "29-village", "29-north"))) if p.exists()), None)
    if at is None:
        print(f"없음      {name}")
        continue
    image = Image.open(at).convert("RGB")
    if image.size != (1920, 1080):
        sys.exit(f"{name} 의 크기가 1920x1080 이 아닙니다: {image.size}")
    image.save(OUT / f"{name}.webp", quality=92, method=6)
    print(f"밝기 {np.asarray(image.convert('L')).mean():4.0f}  {name}  {(OUT / f'{name}.webp').stat().st_size // 1024} KB")
