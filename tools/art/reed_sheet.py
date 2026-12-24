"""동행 리드의 서 있는 그림 한 장을 인물 시트의 칸(256, 발 (128,200))에 놓습니다. 여덟 방향 도트를 뽑기 전까지 씁니다.

    uv run --no-project --with pillow --with numpy python tools/art/reed_sheet.py <시안 PNG> <게임의 characters 폴더>
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

picture, to = Path(sys.argv[1]), Path(sys.argv[2]) / "reed"
image = Image.open(picture).convert("RGBA")
image = image.crop(image.getchannel("A").getbbox())
solid = np.array(image.getchannel("A")) > 127
feet = np.where(solid[-14:].any(0))[0]                # 두 발 사이가 칸의 발 자리에 옵니다
cell = Image.new("RGBA", (256, 256))
cell.paste(image, (128 - int((feet.min() + feet.max()) / 2), 200 - image.height + 3))
to.mkdir(exist_ok=True)
cell.save(to / "idle.png")
print("reed", image.size, "발", int((feet.min() + feet.max()) / 2))
