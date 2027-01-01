"""첫눈 언덕(first_snow)의 벼랑 너머로 보이는 풍경을 게임에 넣습니다. 게임에서 움직이는 것은 scripts/world/horizon.gd(표의 "snow")입니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/snow_views.py <재료 폴더(round-2026-12-29-north/snow/kit)> game/assets

    map/snow_far.webp     하늘 아래의 산줄기와 초록 평야, 그 한가운데의 수도와 강. 하늘은 비어 있습니다(때마다 다른 하늘을 게임이 그립니다)
    map/snow_near.webp    그 앞의 눈 덮인 비탈과, 수도 쪽으로 구불구불 내려가는 길
    props/snow_lights.json  밤에 켜질 수도의 창문 [x, y, 크기](far 의 점)
    map/snow_walker.png   그 길을 걸어 내려가는 사람의 뒷모습 여덟 칸(28x34)

서리 평원(frost_views.py)과 달리 줄이지 않습니다(1px 이 화면의 1px). 양옆은 SIDE 만큼 뒤집어 이었는데, 오른쪽은 수도가 비치지 않는 데까지만입니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from pass_views import widen

SIDE = 480                                            # horizon.gd 의 side 와 같아야 합니다
FAR_TALL, NEAR_TOP = 480, 390                         # 평야는 여기까지만(그 아래는 앞의 비탈에 가립니다), 비탈은 여기부터 담습니다
DEEP = 120                                            # 비탈의 아래에 뒤집어 이은 만큼
CITY = (1118, 92, 1352, 166)                          # 수도의 집들이 있는 네모(왼쪽, 위, 오른쪽, 아래)


def main():
    kit, out = Path(sys.argv[1]), Path(sys.argv[2])
    far = Image.open(kit / "snow_far.png").convert("RGBA").crop((0, 0, 1920, FAR_TALL))
    near = Image.open(kit / "snow_near.png").convert("RGBA").crop((0, NEAR_TOP, 1920, 1080))
    a = np.array(far)
    # 수도의 창문: 밝은 벽 가운데에서 조금 어두운 점들. 탑에는 드문드문, 집이 모인 데에는 촘촘히
    rng, spots = np.random.default_rng(9), []
    light = a[..., :3].astype(np.float32).mean(2)
    l, t, r, b = CITY
    for y in range(t, b, 3):
        for x in range(l, r, 3):
            red, green, blue, solid = (int(v) for v in a[y, x])
            if solid > 200 and light[y, x] > 128 and red > green - 4 and rng.random() < (0.34 if y > 128 else 0.20):
                spots.append([x + SIDE, y, 2 if rng.random() < 0.28 else 1])
    (out / "props/snow_lights.json").write_text(json.dumps(spots, separators=(",", ":")))
    walker = np.array(Image.open(kit / "far_umbrella.png").convert("RGBA"))
    walker[walker[..., 3] < 128] = 0
    Image.fromarray(walker).save(out / "map/snow_walker.png", optimize=True)
    widen(far, SIDE, 0, SIDE, 0).save(out / "map/snow_far.webp", quality=93, method=4, alpha_quality=100)
    widen(near, SIDE, 0, SIDE, DEEP).save(out / "map/snow_near.webp", quality=93, method=4, alpha_quality=100)
    solid = a[..., 3] > 127
    over = solid.argmax(0)
    holes = np.where((~solid).any(1))[0].max()
    n = np.array(near)[..., 3] > 127
    print("하늘과 맞닿은 줄", int(over.min()), int(np.median(over)), int(over.max()), "빈 점이 없어지는 줄", int(holes) + 1, "비탈의 윤곽이 시작하는 줄", int(n.any(1).argmax()) + NEAR_TOP, "다 차는 줄", int(np.where((~n).any(1))[0].max()) + NEAR_TOP + 1, "창문", len(spots))


if __name__ == "__main__":
    main()
