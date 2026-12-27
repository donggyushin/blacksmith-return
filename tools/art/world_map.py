"""세계의 지도 그림을 게임에 넣습니다. 펼치는 것과 그 위의 표시는 scripts/ui/world_map.gd, 곳과 길의 자리는 scripts/story/atlas.gd 가 맡습니다.

    uv run --no-project --with pillow --with numpy python tools/art/world_map.py <그림> <내보낼 파일>

그림은 양피지의 바깥이 투명한 1920x1080 입니다. 시안마다 양피지의 안쪽이 조금씩 비치고 바깥에 거의 보이지 않는 얼룩이 남아 있어,
안쪽은 꽉 채우고 바깥은 깨끗이 비웁니다. 그 사이의 찢어진 가장자리는 그대로 부드럽게 둡니다.
"""
import sys

import numpy as np
from PIL import Image

SIZE = (1920, 1080)
EMPTY, FULL = 16, 235      # 이보다 옅으면 바깥, 이보다 짙으면 안쪽입니다

image = Image.open(sys.argv[1]).convert("RGBA")
if image.size != SIZE:
    sys.exit(f"크기가 다릅니다: {image.size}. 곳의 자리는 {SIZE} 의 그림에 맞춰 적혀 있습니다")
a = np.array(image).astype(float)
a[..., 3] = np.clip((a[..., 3] - EMPTY) / (FULL - EMPTY), 0, 1) * 255
a[a[..., 3] == 0] = 0
if not (a[..., 3] == 0).any():
    sys.exit("양피지의 바깥이 투명하지 않습니다")
Image.fromarray(a.round().astype(np.uint8)).save(sys.argv[2], optimize=True)
