"""세계의 지도 그림을 게임에 넣습니다. 펼치는 것과 그 위의 표시는 scripts/ui/world_map.gd, 곳과 길의 자리는 scripts/story/atlas.gd 가 맡습니다.

    uv run --no-project --with pillow --with numpy python tools/art/world_map.py <그림> <내보낼 파일> <연기를 내보낼 파일>

그림은 양피지의 바깥이 투명한 1920x1080 입니다. 시안마다 양피지의 안쪽이 조금씩 비치고 바깥에 거의 보이지 않는 얼룩이 남아 있어,
안쪽은 꽉 채우고 바깥은 깨끗이 비웁니다. 그 사이의 찢어진 가장자리는 그대로 부드럽게 둡니다.

첫 마을에는 연기가 오르는 집 둘과 오르지 않는 집이 있습니다. 오르는 집의 연기를 오려 두었다가, 대장장이가 다시 망치를 든 뒤에 대장간의 굴뚝에 얹습니다(Atlas.SMOKE).
"""
import sys

import numpy as np
from PIL import Image

SIZE = (1920, 1080)
EMPTY, FULL = 16, 235      # 이보다 옅으면 바깥, 이보다 짙으면 안쪽입니다
PUFF = (1000, 572, 1092, 652)      # 오려 낼 연기의 네모. 왼쪽 아래의 (9, 79) 가 굴뚝의 끝입니다

image = Image.open(sys.argv[1]).convert("RGBA")
if image.size != SIZE:
    sys.exit(f"크기가 다릅니다: {image.size}. 곳의 자리는 {SIZE} 의 그림에 맞춰 적혀 있습니다")
a = np.array(image).astype(float)
a[..., 3] = np.clip((a[..., 3] - EMPTY) / (FULL - EMPTY), 0, 1) * 255
a[a[..., 3] == 0] = 0
if not (a[..., 3] == 0).any():
    sys.exit("양피지의 바깥이 투명하지 않습니다")
Image.fromarray(a.round().astype(np.uint8)).save(sys.argv[2], optimize=True)

x0, y0, x1, y1 = PUFF
c = a[y0:y1, x0:x1, :3]
r, g, b = c[..., 0], c[..., 1], c[..., 2]
white = np.clip((b - 128) / 60, 0, 1) * np.clip((c.min(2) - 110) / 50, 0, 1)      # 풀밭은 노랗고 연기는 흽니다
line = np.clip((r - g - 8) / 20, 0, 1) * np.clip((b - 105) / 40, 0, 1)             # 연기를 그린 옅은 갈색 선
y, x = np.mgrid[0:c.shape[0], 0:c.shape[1]]
up = np.clip((79 - y) / 79, 0, 1)
off = x - (9 + 70 * up ** 1.05)
inside = (off > -9 - 14 * up - 6 * np.sin(np.pi * up)) & (off < 5 + 12 * up + 6 * np.sin(np.pi * up))
puff = np.dstack([c, np.maximum(white, line * 0.8) * inside * 255])
puff[puff[..., 3] < 8] = 0
Image.fromarray(puff.round().astype(np.uint8)).save(sys.argv[3], optimize=True)
