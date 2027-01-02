"""눈보라의 고개(blizzard_pass)의 고갯마루에서 보이는 얼어붙은 호수를 게임에 넣습니다. 게임에서 움직이는 것은 scripts/world/horizon.gd(표의 "lake")입니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/lake_views.py <재료 폴더(round-2026-12-29-north/pass/kit)> game/assets

    map/lake_far.webp       지평선까지 언 호수와, 그 한가운데의 마을. 하늘은 비어 있고(때마다 다른 하늘을 게임이 그립니다), 마을의 창문은 모두 꺼져 있습니다
    map/lake_sun.webp       해가 솟을 때 그 위에 겹치는 그림: 얼음에 길게 누운 금빛과, 볕을 받은 산. 자리는 화면에 적어 주는 대로 horizon.gd 의 SETS 에 옮깁니다
    map/lake_lit.png        창문에 켜지는 불(far 에서 VILLAGE 의 네모). 집마다 따로 켭니다
    map/lake_glow.png       그 불빛이 둘레에 번진 것: 창문 둘레의 빛무리, 집 앞의 눈에 깔린 빛, 얼음에 길게 비친 빛. 집마다 한 칸씩 모아 담습니다
    props/lake_lights.json  집마다 {"lit": [창문의 불이 놓이는 네모], "glow": [둘레의 빛이 놓이는 네모], "cell": [lake_glow.png 에서 그 칸의 왼쪽 위], "shore": 그 밑에서 얼음이 시작하는 줄, "flue": [굴뚝의 끝](없는 집도 있음), "big": 크기}.
                            적은 차례가 불이 켜지는 차례이고, 자리는 모두 lake_far 의 점입니다
    map/lake_walkers.png    얼음 위의 길을 걸어가는 조그만 셋의 뒷모습(토비, 리드, 모루가 한 줄씩, 여덟 칸). 게임에 들어 있는 그 사람의 시트에서 북서쪽을 보는 줄을 줄인 것이라, 시트를 다시 묶으면 이것도 다시 만듭니다

재료의 lake_far.png 는 같은 집 스무 채가 흩어져 있을 뿐이라, 같이 받은 시안 concept_lake.png 를 씁니다. 해가 동쪽에서 뜨도록 좌우를 뒤집고, 거기 그려진 해와 금빛과 창문의 불을 떼어 내 따로 담습니다.
시안의 집은 여덟 채입니다. 작은 집들을 오려 작게 줄여 길을 따라 더 세웁니다. 집마다 바닥에 썰매의 날이 있습니다(얼음 위에서 사는 마을. GAME_DESIGN.md 4.7.5).
줄이지 않습니다(1px 이 화면의 1px).
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
from pass_views import widen

W, H = 1920, 1080
HORIZON = 154                                         # 지평선이 있는 줄
SIDE = 480                                            # 양옆에 뒤집어 이은 만큼. horizon.gd 의 side 와 같아야 합니다
VILLAGE = (620, 300, 1300, 440)                       # 마을이 있는 네모
GLOW = (1130, 120, W + SIDE, 620)                     # 금빛이 있는 네모. 오른쪽은 뒤집어 이은 데까지 이어집니다
SUN = 1793                                            # 해가 뜨는 칸. horizon.gd 의 HOURS 의 blue, pearl, sunup 과 같습니다
# 시안의 작은 집들: (집의 윤곽, 벽의 윤곽, 발의 자리). 윤곽의 첫 점이 굴뚝입니다
SHAPES = {
    "mid": ([(994, 364.5), (997, 364.5), (1009, 365.5), (1012, 367), (1020.5, 377), (1020, 388), (1006, 391), (986, 386.5), (985, 377)], [(985, 379.5), (1000, 380), (1021, 379.5), (1020.5, 389), (1006, 392), (985, 387.5)], (1004, 390)),
    "low": ([(1038.5, 380), (1043, 380), (1052, 382.5), (1059.5, 393.5), (1058.5, 400.5), (1047, 402.5), (1030.5, 399.5), (1030, 392), (1036, 385)], [(1030, 393), (1046, 394.5), (1052, 388), (1059, 394), (1058.5, 401), (1046, 403), (1030, 400)], (1046, 401)),
    "front": ([(960.5, 386.5), (963, 386.5), (966, 388.5), (977.5, 388), (984.5, 401), (983.5, 408), (968, 412), (953, 405.5), (952.5, 399)], [(952, 398.5), (966, 401.5), (975, 393), (984, 401), (983.5, 409), (968, 412.5), (952, 406)], (969, 410)),
    "hut": ([(834.5, 365.5), (838, 365.5), (849, 376), (849, 385.5), (834, 387), (821, 387), (825, 376), (828, 370)], [(827, 377), (835, 380), (844, 374), (848.5, 379), (848.5, 386), (834, 387), (827, 385)], (837, 386)),
    "small": ([(844, 389.5), (847, 389.5), (854, 397), (857.5, 404), (843, 407.5), (829, 404), (829, 402), (836, 398.5), (840, 395)], [(834, 398), (843, 400.5), (851, 397.5), (857, 402), (856, 405.5), (843, 407), (834, 404)], (844, 406)),
}
BIG = [(870, 381), (905, 385), (922, 367), (936, 383), (935, 400.5), (907, 403), (870, 396)]      # 마을의 큰 집 둘과 천막의 벽
BACK = [(929, 366), (941, 353), (954, 367), (977.5, 366), (978, 378), (955, 381), (929, 376)]
TENT = [(808, 390), (821, 388.5), (821, 396.5), (808, 396.5)]
# 더 세우는 집: (집, 발의 자리 x, y, 크기, 뒤집을지)
MORE = [("front", 842, 342, 0.62, 1), ("low", 1012, 339, 0.60, 1), ("mid", 1064, 351, 0.66, 1), ("mid", 712, 352, 0.68, 0), ("front", 744, 371, 0.76, 1), ("hut", 1120, 366, 0.78, 1), ("low", 1154, 386, 0.88, 1), ("small", 664, 389, 0.92, 1), ("hut", 1250, 342, 0.68, 0)]
SHORE = [(773, 400), (813, 415), (860, 422), (927, 426), (977, 425), (1033, 417), (1073, 415), (1107, 407)]      # 마을이 앉은 눈밭의 아래쪽 끝. 이 밑의 얼음에 불빛이 비칩니다
MIRROR = [(895, 424, 977, 516), (838, 418, 850, 434), (1040, 422, 1058, 436)]      # 시안에서 창문의 불빛이 얼음에 비쳐 있던 자리
WALL = 0.55                                           # 불이 켜졌을 때 벽이 물드는 정도
# 불이 켜지는 차례: (벽의 윤곽, 굴뚝의 끝). 더 세운 집은 MORE 의 번호로 적습니다. 처음의 둘은 모루가 혼자 보는 불빛이라 서로 떨어져 있습니다
ORDER = [(BIG, (918, 361)), (SHAPES["low"][1], (1039, 380)), (SHAPES["hut"][1], None), (BACK, (946, 346)), 6, (SHAPES["front"][1], (961, 386)), 4, (SHAPES["mid"][1], (995, 364)), 2, (SHAPES["small"][1], None), 0, 5, (TENT, None), 3, 1, 7, 8]

# 얼음 위의 길을 걸어가는 셋: (시트, 칸의 크기). 리드와 대검을 멘 모루는 걷는 그림에 뒷모습이 없어 달리는 그림을 씁니다. 이만큼 작으면 달라 보이지 않습니다
WALKERS = [("priest/walk", 256), ("reed/run", 256), ("hero_great/run", 448)]
CELL = 32


def light(a):
    return a @ np.array([0.299, 0.587, 0.114], np.float32)


def fill(points, size, fine=1):
    """윤곽의 안을 채운 그림. fine 을 크게 적으면 그만큼 잘게 채운 뒤 줄여 가장자리가 부드럽습니다."""
    mask = np.zeros((size[1] * fine, size[0] * fine), np.float32)
    cv2.fillPoly(mask, [np.round(np.array(points) * fine).astype(np.int32)], 1.0)
    return cv2.resize(mask, size, interpolation=cv2.INTER_AREA) if fine > 1 else mask


def settle(a, source):
    """작은 집들을 길을 따라 더 세웁니다. 발치에는 눈이 납작하게 깔리고, 해의 반대쪽(왼쪽)에 그늘이 눕습니다. 집마다의 벽의 윤곽과 굴뚝의 끝, 그 밑의 얼음이 시작하는 줄을 돌려줍니다."""
    spots = []
    dice = np.random.default_rng(5)
    grain = []
    for sx, sy in ((5, 1.1), (2.4, 0.6)):
        one = cv2.GaussianBlur(dice.normal(size=a.shape[:2]).astype(np.float32), (0, 0), sigmaX=sx, sigmaY=sy)
        grain.append(one / one.std())
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32)
    for name, x, y, size, flip in MORE:      # 서로 겹치지 않는 자리라, 적은 차례대로 놓아도 됩니다
        points, wall, (fx, fy) = SHAPES[name]
        far = np.hypot((xx - x - 3 * size) / (33 * size), (yy - y - size) / (7.5 * size)) + 0.13 * grain[0]
        bed = np.clip((1.0 - far) / 0.22, 0, 1)[..., None]
        a += (np.array([240, 214, 228], np.float32) + grain[1][..., None] * np.array([9, 8, 5], np.float32) - a) * bed * 0.92
        shade = np.clip((1.0 - np.hypot((xx - x + 15 * size) / (17 * size), (yy - y + 0.5) / (3.6 * size)) - 0.1 * grain[0]) / 0.3, 0, 1)[..., None]
        a += (np.array([136, 152, 232], np.float32) - a) * shade * 0.7
        l, t = int(min(p[0] for p in points)) - 3, int(min(p[1] for p in points)) - 3
        r, b = int(max(p[0] for p in points)) + 4, int(max(p[1] for p in points)) + 4
        mask = fill([(px - l, py - t) for px, py in points], (r - l, b - t), 8)
        cut = source[t:b, l:r]
        if flip:
            cut, mask = cut[:, ::-1], mask[:, ::-1]
        put = lambda px: (r - px if flip else px - l) * size
        box = (round((r - l) * size), round((b - t) * size))
        solid = cv2.resize(mask.copy(), box, interpolation=cv2.INTER_AREA)[..., None]
        art = cv2.resize(cut * mask[..., None], box, interpolation=cv2.INTER_AREA) / np.maximum(solid, 1e-3)
        x0, y0 = round(x - put(fx)), round(y - (fy - t) * size)
        a[y0:y0 + box[1], x0:x0 + box[0]] += (art - a[y0:y0 + box[1], x0:x0 + box[0]]) * np.clip(solid * 1.25 - 0.1, 0, 1)
        spots.append(([(x0 + put(px), y0 + (py - t) * size) for px, py in wall], (x0 + put(points[0][0] + 1.5), y0 + 3 * size), y + 7 * size))
    return spots


def skyline(a):
    """칸마다 하늘이 끝나는 줄. 지평선 둘레의 하늘은 살구빛이고 땅은 푸릅니다."""
    sky = (a[..., 0] > a[..., 2]) & (a[..., 1] >= 188)
    out = np.full(W, HORIZON)
    for x in range(W):
        best, run = 0, 0
        for y in range(118, 158):
            run = run + 1 if sky[y, x] else 0
            if run > 0 and run >= best:
                best, out[x] = run, y + 1
    return np.minimum(ndimage.median_filter(out, 7), HORIZON)


def dim(a, points):
    """집 하나의 불을 끕니다. 창문은 어두운 유리가 되고, 볕과 불빛을 받던 벽은 어둑한 나무가 됩니다. 달라진 점들과, 그 가운데 창문인 점들을 돌려줍니다."""
    tone = light(a)
    wall = (fill(points, (W, H)) > 0) & (((a[..., 0] - a[..., 2] > 46) & (tone < 222)) | (tone < 150))
    wall = ndimage.binary_fill_holes(wall)            # 한가운데가 희게 빛나는 창문까지
    many = tone[wall]
    pane = wall & (tone >= min(210.0, max(float(np.percentile(many, 82)), 120.0)))
    wood = (np.minimum(tone, 170.0) * 0.34 + 16.0)[..., None] * np.array([1.12, 0.92, 0.92], np.float32)
    a[wall] = wood[wall]
    a[pane] = (30, 34, 58)
    return wall, pane


def cool(a):
    """얼음에 비친 금빛과 창문의 불빛을 걷어 냅니다. 깨끗한 얼음에서 밝기마다의 빛깔을 배워, 금빛이 낀 자리를 그 빛깔로 다시 칠합니다. 금 간 자리와 눈의 결은 그대로 남습니다."""
    tone = light(a)
    step = tone.astype(int).clip(0, 255)
    clean = np.zeros((H, W), bool)
    clean[175:500, 60:640] = True
    many = ndimage.gaussian_filter1d(np.bincount(step[clean], minlength=256).astype(np.float32), 3)
    known = np.where(many > 2)[0]
    table = np.zeros((256, 3), np.float32)
    for k in range(3):
        total = ndimage.gaussian_filter1d(np.bincount(step[clean], weights=a[..., k][clean], minlength=256), 3)
        table[:, k] = np.interp(np.arange(256), known, (total / np.maximum(many, 1e-3))[known])
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    usual = np.array([tone[max(y - 5, 156):max(y + 6, 166), 120:620].mean() if y < 600 else 0 for y in range(H)], np.float32)[:, None]      # 그 줄의 얼음의 여느 밝기
    warm = a[..., 0] - a[..., 2] - (table[step][..., 0] - table[step][..., 2])
    beside = ndimage.grey_dilation(cv2.GaussianBlur(warm, (0, 0), 1.6), size=(9, 15))
    warm = np.where(tone > 205, np.maximum(warm, beside), warm)      # 희게 타 버린 반짝임은 빛깔이 없으니, 둘레에 낀 금빛으로 알아봅니다
    mirror = np.zeros((H, W), np.float32)
    for l, t, r, b in MIRROR:
        mirror[t:b, l:r] = 1.0
    mirror = np.minimum(cv2.GaussianBlur(mirror, (0, 0), sigmaX=4, sigmaY=1.2), (yy > 424).astype(np.float32))
    near = np.array([np.median(tone[y, 760:880]) if 400 < y < 540 else 0 for y in range(H)], np.float32)
    usual = usual + (ndimage.gaussian_filter1d(near, 3)[:, None] - usual) * (mirror > 0)      # 마을 앞의 얼음은 바로 옆의 얼음만큼 어둡게
    gold = np.clip((cv2.GaussianBlur(warm, (0, 0), 7) - 62) / 50, 0, 1)      # 해가 바로 비친 자리. 반짝임의 모양까지 지웁니다
    gold = np.maximum(gold, mirror * np.clip((cv2.GaussianBlur(warm, (0, 0), 2.5) - 8) / 30, 0, 1))
    grain = tone - cv2.GaussianBlur(tone, (0, 0), sigmaX=26, sigmaY=5)
    want = usual + grain * 0.95 * (1.0 - gold) + np.clip(grain, -26, 22) * 0.45 * gold
    where = np.maximum(np.clip((xx - 1080) / 240, 0, 1) * np.clip((590 - yy) / 70, 0, 1), mirror)
    much = cv2.GaussianBlur(np.clip((warm - 6) / 34, 0, 1), (0, 0), 1.2) * where
    return a + (table[want.clip(0, 255).astype(int)] - a) * much[..., None]


def shine(plain, pane, shore, size, rank):
    """집 하나의 불빛이 둘레에 번진 모습과 그 네모. 얼음은 거울이라 창문이 그 모양대로 세로로 길게 늘어지고, 눈이 덮이거나 금이 간 자리에는 비치지 않습니다. 멀어질수록 가로로 끊깁니다."""
    ys, xs = np.where(pane)
    l, r = int(max(xs.min() - 40 * size - 12, 0)), int(min(xs.max() + 40 * size + 12, W))
    t, b = int(ys.min() - 30 * size - 8), int(shore + 34 + 84 * size)
    tone = light(plain[t:b, l:r])
    snow = np.clip((cv2.GaussianBlur(tone, (0, 0), 1.0) - 128) / 60, 0, 1)
    mine = pane[t:b, l:r].astype(np.float32)
    row = np.arange(t, b, dtype=np.float32)[:, None]
    col = np.arange(l, r, dtype=np.float32)[None]
    # 창문 둘레의 빛무리와, 집 앞의 눈에 깔린 빛
    halo = 1.1 * cv2.GaussianBlur(mine, (0, 0), 2.2 * size) + 2.6 * cv2.GaussianBlur(mine, (0, 0), 7 * size) * (0.45 + 0.55 * snow)
    foot = ys.max() + 4.0 * size
    pool = np.exp(-((col - xs.mean()) / (25 * size)) ** 2 - ((row - foot - 3 * size) / (8 * size)) ** 2) * snow * (row > ys.mean()) * 0.62
    # 얼음에 비친 빛. 파란 얼음과 반씩 섞으면 잿빛이 되므로, 멀어질수록 옅어지는 대신 빛의 조각이 드문드문해집니다
    deep = np.maximum(row - shore, 0)
    line = np.minimum(mine.sum(0), 3.0) / 3.0
    band = np.zeros_like(tone)
    for k in range(band.shape[0]):
        if deep[k, 0] > 0:
            band[k] = ndimage.gaussian_filter1d(line, 0.8 + 0.022 * deep[k, 0])
    reach = 26 + 30 * size
    much = np.clip(band * 1.15, 0, 1) * np.exp(-((deep / reach) ** 1.25)) * (1 - 0.95 * snow) * np.clip(deep / 2, 0, 1)
    mirror = np.clip((much * 1.12 - rank[t:b, l:r]) / 0.22, 0, 1) * (0.58 + 0.34 * much)
    wash = ndimage.gaussian_filter1d(band, 6 * size, axis=1) * np.exp(-deep / (reach * 0.7)) * (1 - 0.8 * snow) * 0.26      # 그 둘레에 옅게 번진 빛
    alpha = 1 - (1 - halo.clip(0, 0.62)) * (1 - pool.clip(0, 1)) * (1 - mirror.clip(0, 0.96)) * (1 - wash.clip(0, 0.4))
    edge = np.minimum(np.minimum(col - l, r - 1 - col), np.minimum(row - t, b - 1 - row))
    alpha *= np.clip(edge / 8, 0, 1)
    hot = np.clip(much * 1.1 * (mirror > 0) + 0.30 * halo, 0, 1)[..., None]
    low, high = np.array([255, 148, 58], np.float32), np.array([255, 222, 146], np.float32)
    tint = low + (high - low) * hot
    return np.dstack([tint, alpha * 255]).clip(0, 255).astype(np.uint8), (l, t)


def pack(tiles, wide=900):
    """조각들을 한 장에 담습니다. 담은 그림과 조각마다의 자리를 돌려줍니다."""
    spots, x, y, tall = [None] * len(tiles), 0, 0, 0
    for i in sorted(range(len(tiles)), key=lambda i: -tiles[i].shape[0]):
        h, w = tiles[i].shape[:2]
        if x + w > wide:
            x, y, tall = 0, y + tall + 2, 0
        spots[i], x, tall = (x, y), x + w + 2, max(tall, h)
    sheet = np.zeros((y + tall, wide, 4), np.uint8)
    for tile, (px, py) in zip(tiles, spots):
        sheet[py:py + tile.shape[0], px:px + tile.shape[1]] = tile
    return sheet, spots


def walkers(people):
    """셋의 걸음을 한 장에 담습니다. 한 사람이 한 줄, 줄마다 여덟 칸(CELL x CELL). 키는 CELL 의 0.785 배이고 발은 칸의 한가운데, 아래에서 2px 위에 놓입니다."""
    sheet = Image.new("RGBA", (CELL * 8, CELL * len(WALKERS)))
    for k, (name, side) in enumerate(WALKERS):
        whole = Image.open(people / f"{name}.png").convert("RGBA")
        row = [whole.crop((x, 5 * side, x + side, 6 * side)) for x in range(0, whole.width, side)]      # 다섯째 줄이 북서쪽
        row = [one for one in row if one.getbbox()]
        for i in range(8):
            edge = (side - 256) // 2                  # 발은 어느 시트에서나 가운데 256 칸의 (128, 200)
            one = np.array(row[i * len(row) // 8].crop((edge + 28, edge + 12, edge + 228, edge + 212))).astype(np.float32)
            one[..., :3] *= one[..., 3:] / 255        # 빈 점의 검은빛이 가장자리에 섞이지 않게
            one = cv2.resize(one, (CELL, CELL), interpolation=cv2.INTER_AREA)
            solid = one[..., 3:]
            one[..., :3] = one[..., :3] * 255 / np.maximum(solid, 1)
            one[..., 3:] = np.clip(solid * 1.5 - 40, 0, 255)      # 줄이면 흐려지는 윤곽을 도로 세웁니다
            sheet.paste(Image.fromarray(one.clip(0, 255).astype(np.uint8)), (i * CELL, k * CELL))
    return sheet


def main():
    kit, out = Path(sys.argv[1]), Path(sys.argv[2])
    walkers(out / "characters").save(out / "map/lake_walkers.png", optimize=True)
    drawn = np.array(Image.open(kit / "concept_lake.png").convert("RGB"))[:, ::-1].astype(np.float32).copy()
    ridge = skyline(drawn)
    plain, bright = cool(drawn), drawn.copy()         # 해가 뜨기 전의 호수와, 해가 뜨고 불이 다 켜진 호수
    more = settle(plain, drawn)
    settle(bright, drawn)
    lit, rows, tiles = np.zeros((H, W), np.float32), [], []      # lit 는 집마다 켜질 점들. 창문은 다, 벽은 반쯤
    homes = []
    for one in ORDER:
        wall, tip, shore = more[one] if isinstance(one, int) else one + (None,)
        homes.append(dim(plain, wall) + (tip, shore))
    dice = np.random.default_rng(8)
    grain = cv2.GaussianBlur(dice.normal(size=(H, W)).astype(np.float32), (0, 0), sigmaX=3.4, sigmaY=0.7)
    rank = grain.ravel().argsort().argsort().reshape(H, W).astype(np.float32) / (H * W)      # 점마다 0~1. 이보다 비친 빛이 세면 그 점이 빛납니다
    for whole, pane, tip, shore in homes:
        lit[whole] = WALL
        lit[pane] = 1.0
        ys, xs = np.where(pane)
        size = float(np.clip(np.sqrt(pane.sum() / 90), 0.42, 1.35))
        shore = float(np.interp(xs.mean(), *zip(*SHORE))) if shore is None else shore
        tile, (l, t) = shine(plain, pane, shore, size, rank)
        tiles.append(tile)
        ys, xs = np.where(whole)
        rows.append({"lit": [int(xs.min()) + SIDE, int(ys.min()), int(np.ptp(xs)) + 1, int(np.ptp(ys)) + 1], "glow": [l + SIDE, t, tile.shape[1], tile.shape[0]], "shore": round(shore), "big": round(size, 2)} | ({"flue": [round(tip[0]) + SIDE, round(tip[1])]} if tip else {}))
        print("집", rows[-1], "창문의 점", int(pane.sum()), "벽", int(whole.sum()))
    sheet, spots = pack(tiles)
    Image.fromarray(sheet).save(out / "map/lake_glow.png", optimize=True)
    for row, spot in zip(rows, spots):
        row["cell"] = list(spot)
    (out / "props/lake_lights.json").write_text(json.dumps(rows, separators=(",", ":")))
    l, t, r, b = VILLAGE
    Image.fromarray(np.dstack([bright, lit * 255])[t:b, l:r].clip(0, 255).astype(np.uint8)).save(out / "map/lake_lit.png", optimize=True)
    solid = (np.arange(H)[:, None] >= ridge[None]).astype(np.float32) * 255
    far = Image.fromarray(np.dstack([plain, solid]).clip(0, 255).astype(np.uint8))
    widen(far, SIDE, 0, SIDE, 0).save(out / "map/lake_far.webp", quality=93, method=4, alpha_quality=100)
    # 금빛: 걷어 내기 전의 그림에서, 달라진 데만. 그림은 해의 오른쪽으로 얼마 못 가 끝나는데, 뒤집어 이으면 금빛 길이 둘이 됩니다. 그래서 그 너머는 식은 얼음에, 해의 왼쪽으로 같은 거리에 번져 있는 빛만 옮겨 얹습니다
    cold = np.array(widen(far, 0, 0, SIDE, 0)).astype(np.float32)
    wash = cv2.GaussianBlur(bright - plain, (0, 0), sigmaX=26, sigmaY=9)
    beyond = np.arange(W, W + SIDE)
    warm = np.concatenate([bright, cold[:, W:, :3] + wash[:, 2 * SUN - beyond]], axis=1)
    for x in range(W - 60, W):                        # 이은 자리는 60칸에 걸쳐 섞습니다
        part = (x - W + 60) / 60
        warm[:, x] += (plain[:, x] + wash[:, 2 * SUN - x] - warm[:, x]) * part
    xx = np.arange(W + SIDE, dtype=np.float32)[None]
    change = cv2.GaussianBlur(np.clip(np.abs(warm - cold[..., :3]).max(2) / 10, 0, 1), (0, 0), 1.0) * np.clip((xx - 1140) / 160, 0, 1)
    gold = np.dstack([warm, np.minimum(change * 255, cold[..., 3])]).clip(0, 255).astype(np.uint8)
    l, t, r, b = GLOW
    Image.fromarray(gold[t:b, l:r]).save(out / "map/lake_sun.webp", quality=92, method=4, alpha_quality=100)
    print("능선의 줄", int(ridge.min()), int(np.median(ridge)), "빈 점이 없어지는 줄", int(ridge.max()) + 1, "금빛의 자리", (l, t), "불빛", len(rows))


if __name__ == "__main__":
    main()
