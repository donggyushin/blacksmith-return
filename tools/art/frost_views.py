"""서리 싸움터(frost_field)의 북쪽 벼랑 끝에서 보이는 지평선을 게임에 넣습니다. 게임에서 움직이는 것은 scripts/world/horizon.gd(표의 "frost")입니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/frost_views.py <재료 폴더(round-2026-12-29-north/frost)> game/assets

    map/frost_far.webp    하늘 아래의 눈 덮인 산과 얼어붙은 호수. 하늘은 비어 있습니다(때마다 다른 하늘을 게임이 그립니다)
    map/frost_near.webp   호숫가까지 이어지는 서리 평원. 둘 다 양옆을 뒤집어 이었습니다(pass_views.py 와 같은 방법)
    host/far.png          그 평원에 지평선까지 줄지어 선 갑옷들. 해가 떠 모두 무너진 뒤에는 게임이 감춥니다
    host/far.json         그 갑옷들의 투구의 자리 [x, y, 크기]. 밤에 푸른빛이 켜집니다

갑옷은 들판에 선 그림(still/)을 멀어질수록 작게 줄인 것이고, 자리는 SQUADS 에 적습니다. 길과 개울, 나무는 비웁니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

sys.path.insert(0, str(Path(__file__).parent))
from pass_views import DEEP, shrink, widen

SIDE = 950                                            # 양옆에 뒤집어 이은 만큼(줄이면 684 이고 horizon.gd 의 side 와 같아야 합니다). 이 맵은 벼랑 끝이 아주 길어 고갯마루의 것(500)으로는 모자랍니다
FAR_TALL, NEAR_TOP, NEAR_LOW = 470, 250, 1075         # 산과 호수는 여기까지만(그 아래는 앞의 평원에 가립니다), 평원은 여기부터 여기까지 담습니다(원래 그림의 px)
FAINT = np.array([176, 194, 216], np.float32)         # 멀수록 잠기는 빛깔
# 평원에 선 부대: (왼쪽 x, 오른쪽 x, 맨 뒷줄 y, 맨 앞줄 y). 모두 원래 그림(1920x1080)의 px. 한 벌의 키는 발의 줄이 정합니다(tall)
SQUADS = [(150, 330, 330, 352), (430, 640, 340, 366), (700, 860, 334, 350), (1000, 1080, 336, 350), (1230, 1330, 352, 380), (1480, 1600, 322, 346), (1690, 1840, 340, 372),
          (330, 480, 420, 470), (800, 1040, 440, 492), (1240, 1330, 440, 486), (1560, 1760, 452, 520), (590, 690, 416, 440),
          (640, 1060, 560, 640), (1290, 1400, 700, 760), (120, 330, 690, 760)]
# 앞에 선 나무와 깃발의 네모(왼쪽, 위, 오른쪽, 아래). 갑옷이 그 위에 겹쳐 그려지지 않게 비웁니다
AHEAD = [(62, 312, 333, 535), (685, 347, 792, 444), (1326, 378, 1674, 681), (1782, 326, 1882, 428), (1371, 326, 1424, 375), (700, 505, 825, 630), (358, 476, 451, 611), (1708, 444, 1896, 792)]


def tall(y):
    """발이 y 줄에 있는 갑옷의 키(원래 그림의 px). 지평선(290)에서는 한 점이고 내려올수록 커집니다."""
    return 7 + (y - 300) * 0.128


def host(near, still):
    """평원에 선 갑옷들을 그린 그림과 투구의 자리."""
    rng = np.random.default_rng(5)
    page = Image.new("RGBA", near.size)
    ground = np.array(near)
    kinds = {kind: [Image.open(still / f"{kind}_{way}.png").convert("RGBA") for way in ("north", "north", "north-east", "north-west")] for kind in ("shield", "spear", "bow")}
    heads = []
    rows = []
    for x0, x1, y0, y1 in SQUADS:
        kind, y = ("shield", "spear", "bow")[rng.integers(3)], float(y1)
        while y >= y0:
            size = tall(y)
            for x in np.arange(x0, x1, size * 0.78):
                if rng.random() < 0.93:
                    rows.append((y + rng.uniform(-0.06, 0.06) * size, x + rng.uniform(-0.08, 0.08) * size, size, kind, int(rng.integers(4))))
            y -= size * 0.42
    for y, x, size, kind, way in sorted(rows):
        px, py = int(np.clip(x, 0, near.width - 1)), int(np.clip(y, 0, near.height - 1))
        r, g, b, a = (int(v) for v in ground[py, px])
        if a < 200 or b - r > 34 or r - b > 74 or int(ground[max(py - int(size * 0.5), 0), px, :3].max()) < 92:      # 하늘, 언 개울, 흙길, 나무줄기
            continue
        one = kinds[kind][way]
        scale = size / one.height
        half = one.width * scale / 2
        if any(px + half > l and px - half < r and py > t and py - size < b for l, t, r, b in AHEAD):
            continue
        small = one.resize((max(2, round(one.width * scale)), max(3, round(one.height * scale))), Image.LANCZOS)
        c = np.array(small).astype(np.float32)
        far = float(np.clip(1 - (y - 300) / 420, 0, 1)) * 0.52
        c[..., :3] = c[..., :3] * (1 - far) + FAINT * far
        c[..., 3] = np.where(c[..., 3] > 110, 255, 0)
        shade = Image.new("RGBA", (small.width + 2, 3), (70, 84, 116, 90))
        page.alpha_composite(shade, (max(px - small.width // 2, 0), min(py - 1, near.height - 4)))
        page.alpha_composite(Image.fromarray(c.astype(np.uint8)), (max(px - small.width // 2, 0), max(py - small.height, 0)))
        heads.append([px, py - size * 0.88, size])
    return page, heads


def main():
    kit, out = Path(sys.argv[1]) / "kit", Path(sys.argv[2])
    far = Image.open(kit / "frost_far.png").convert("RGBA").crop((0, 0, 1920, FAR_TALL))
    far = shrink(np.array(widen(far, SIDE, 0, SIDE, 0)))
    Image.fromarray(far).save(out / "map/frost_far.webp", quality=93, method=4, alpha_quality=100)
    whole = Image.open(kit / "frost_near.png").convert("RGBA")
    page, heads = host(whole, Path(sys.argv[1]) / "still")
    near = shrink(np.array(widen(whole.crop((0, NEAR_TOP, 1920, NEAR_LOW)), SIDE, 0, SIDE, DEEP)))
    Image.fromarray(near).save(out / "map/frost_near.webp", quality=93, method=4, alpha_quality=100)
    lines = Image.new("RGBA", (1920, NEAR_LOW - NEAR_TOP + DEEP))      # 평원의 그림과 같은 크기. 안개를 입히는 재질을 함께 씁니다(horizon.gd)
    lines.paste(page.crop((0, NEAR_TOP, 1920, NEAR_LOW)), (0, 0))
    Image.fromarray(shrink(np.array(widen(lines, SIDE, 0, SIDE, 0)))).save(out / "host/far.png", optimize=True)
    k = far.shape[1] / (1920 + 2 * SIDE)
    spots = []
    for x, y, size in heads:                           # 양옆에 뒤집어 이은 자리의 것까지
        for px in (x + SIDE, SIDE - x, SIDE + 2 * 1920 - x):
            if 0 <= px < 1920 + 2 * SIDE:
                spots.append([round(px * k), round((y - NEAR_TOP) * k), round(size * k, 1)])
    (out / "host/far.json").write_text(json.dumps(spots, separators=(",", ":")))
    over = (far[..., 3] > 127).argmax(0)
    print("능선의 줄", int(over.min()), int(np.median(over)), int(over.max()), end=" ")
    print("산과 호수", far.shape, "평원", near.shape, "먼 갑옷", len(heads), "평원의 윤곽이 시작하는 줄", int((near[..., 3] > 127).any(1).argmax()))


if __name__ == "__main__":
    main()
