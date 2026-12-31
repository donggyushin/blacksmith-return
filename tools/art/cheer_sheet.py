"""불을 붙이고 두 손을 치켜드는 토비(priest/cheer. 셋째 날의 마당).  uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/cheer_sheet.py

새로 뽑은 그림이 아닙니다. 둘째 저녁의 이야기꾼(priest/high)이 들고 있던 숟가락과 그릇을 지운 것입니다: 숟가락은 주먹만 남기고, 그릇을 든 손은 숟가락을 쥔 주먹을 뒤집어 얹습니다.
아홉 장입니다: 두 팔을 벌림, 올림, 치켜들고 웃음 일곱 장. priest/high 를 다시 만들면 이것도 다시 돌립니다.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

DIR = Path(__file__).resolve().parents[2] / "game/assets/characters/priest"
CELL = 256
# 장마다: 주먹의 네모(손목까지), 그릇을 든 쪽에서 지울 네모, 뒤집은 주먹을 얹을 때 왼쪽과 오른쪽 손목의 가운데 x 를 더한 값과 y 의 어긋남, 숟가락 가운데 주먹의 네모에 걸친 자리
SPREAD = {"fist": (60, 95, 77, 111), "bowl": (179, 90, 212, 113), "sum": 253, "down": 0, "spoon": (38, 80, 61, 100)}
LIFT = {"fist": (68, 63, 83, 82), "bowl": (171, 56, 202, 82), "sum": 252, "down": 0, "spoon": (58, 46, 73, 66)}


def skin(a):
    return (a[..., 3] > 0) & (a[..., 0] > 225) & (a[..., 1] > 150) & (a[..., 2] > 95)


def held_up(a):
    """치켜든 장은 손이 한두 px 씩 다릅니다. 두 손목을 찾아 맞춥니다."""
    left = np.argwhere(skin(a)[42:47, 92:118])[:, 1] + 92
    right = np.argwhere(skin(a)[43:47, 138:162])[:, 1] + 138
    top = int(np.argwhere(skin(a)[20:46, 92:118])[:, 0].min()) + 20
    return {"fist": (97, top - 2, 114, 48), "bowl": (134, 18, 170, 48), "sum": round(left.mean() + right.mean()), "down": 0, "spoon": (108, 8, 126, top + 2)}


def cheer(a, at):
    out = a.copy()
    x0, y0, x1, y1 = at["fist"]
    fist = a[y0:y1, x0:x1].copy()
    sx0, sy0, sx1, sy1 = at["spoon"]
    out[sy0:sy1, sx0:sx1] = 0                          # 숟가락
    bx0, by0, bx1, by1 = at["bowl"]
    out[by0:by1, bx0:bx1] = np.where((a[by0:by1, bx0:bx1, 3:4] > 0) & keep(a[by0:by1, bx0:bx1]), a[by0:by1, bx0:bx1], 0)      # 그릇과 그것을 든 손. 옷소매는 남깁니다
    kept = out[y0:y1, x0:x1]
    fist = np.where(kept[..., 3:4] > 0, kept, 0)
    for y in range(fist.shape[0]):
        for x in range(fist.shape[1]):
            if fist[y, x, 3]:
                tx, ty = at["sum"] - (x0 + x), y0 + y + at["down"]
                if not out[ty, tx, 3]:
                    out[ty, tx] = fist[y, x]
    parts, many = ndimage.label(out[..., 3] > 0, np.ones((3, 3)))
    sizes = ndimage.sum(out[..., 3] > 0, parts, range(1, many + 1))
    out[~np.isin(parts, 1 + np.flatnonzero(np.array(sizes) > 200))] = 0      # 지우고 남은 점들
    return out


def keep(a):
    """옷소매의 흰빛과 잿빛, 금빛 단."""
    r, g, b = (a[..., i].astype(int) for i in range(3))
    white = (r > 200) & (g > 190) & (b > 180)
    grey = (abs(r - g) < 40) & (abs(g - b) < 34) & (r > 90)
    return (white | grey)[..., None]


if __name__ == "__main__":
    sheet = np.array(Image.open(DIR / "high.png").convert("RGBA"))
    cells = [sheet[:CELL, f * CELL:(f + 1) * CELL] for f in range(9)]
    done = [cheer(cells[0], SPREAD), cheer(cells[1], LIFT)] + [cheer(one, held_up(one)) for one in cells[2:]]
    out = np.concatenate(done, 1)
    Image.fromarray(out).save(DIR / "cheer.png", optimize=True)
    print("priest/cheer", len(done))
