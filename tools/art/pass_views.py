"""들꽃 고개(flower_pass)에서 멀리 보이는 두 풍경을 게임에 넣습니다. 게임에서 움직이는 것은 scripts/world/vista.gd(떠나온 마을)와 horizon.gd(북쪽)입니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/pass_views.py <재료 폴더(round-2026-12-29-north/land/kit)> game/assets

    vale_home.webp    돌아보는 언덕에서 내려다본 마을. vale_home_river.png 는 볕에 반짝일 강물(흰 곳, 절반 크기)
    vale_away.webp    한참 올라온 뒤(버섯이 자라는 벼랑)에 다시 내려다본 마을. 0.6배로 작아지고 안개가 짙습니다. vale_away_river.png
    vale_home_sails.png, vale_away_sails.png   멀리 있는 풍차에서 도는 날개. 진짜 풍차의 날개(props/sails.png)를 줄인 것
    north_far.webp    고갯마루에서 본 하늘 아래의 눈 덮인 산과 얼음 호수. 하늘은 능선을 따라 비웁니다(때마다 다른 하늘을 게임이 그립니다)
    north_near.webp   그 앞의 겹겹의 붉은 언덕. 위쪽은 비어 있습니다. 둘 다 카메라가 멀리 물러나도 모자라지 않게 양옆을 뒤집어 이었고, SIDE 만큼 밀려 있습니다
    north_clouds.png  그 하늘에서 떼어 낸 구름들. 자리는 화면에 적어 주는 대로 horizon.gd 의 CLOUDS 에 옮깁니다

마을은 codex 가 그린 크기 그대로(1px 이 화면의 1px)이고, 북쪽은 호수와 가장 높은 봉우리와 붉은 언덕이 벼랑 너머에 함께 들어오도록 SHRINK 배로 줄입니다. 모자란 둘레는 땅에 가려지는 자리라 뒤집어 잇습니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage

TOP, RIGHT, LOW = 160, 700, 100                       # vale_home 의 위, 오른쪽, 아래에 뒤집어 이은 만큼
AWAY, ROOM, LEFT = 0.6, (2000, 1300), 500             # vale_away 의 배율과 크기, 왼쪽에 뒤집어 이은 만큼. 카메라가 가장 멀 때(fight.gd 의 FARTHEST) 화면의 너비가 1920 입니다
HAZE = np.array([146, 186, 200], np.float32)          # 멀리 있는 땅을 덮는 옅은 안개의 빛깔
SHRINK = 0.72                                         # 북쪽 풍경을 줄이는 배율
SIDE = 500                                            # 북쪽 풍경의 양옆에 뒤집어 이은 만큼(원래 그림의 px. 줄이면 360 이고 horizon.gd 의 SIDE 와 같아야 합니다)
DEEP = 250                                            # 앞의 언덕의 아래에 뒤집어 이은 만큼. 안개에 잠기는 자리라 보이지 않지만, 카메라가 멀리 물러나면 여기까지 화면에 들어옵니다
FAR_TALL, NEAR_TOP, NEAR_LOW = 450, 275, 1075         # 산은 여기까지만(그 아래는 앞의 언덕에 가립니다), 앞의 언덕은 여기부터 여기까지 담습니다(줄이면 198 부터. horizon.gd 의 NEAR_TOP)
# 하늘과 맞닿은 능선을 눈으로 짚은 점들. crest 가 그 둘레에서 경계가 가장 뚜렷한 자리로 다듬습니다
CREST = [(0, 118), (18, 115), (30, 110), (45, 113), (55, 108), (70, 108), (82, 100), (91, 95), (100, 101), (112, 108), (122, 113), (135, 104), (150, 103), (165, 95), (175, 90), (185, 97), (195, 97), (205, 88), (217, 82), (230, 92), (240, 98), (250, 98), (262, 106), (275, 107), (282, 104), (290, 100), (302, 94), (312, 101), (325, 104), (337, 108), (352, 110), (365, 109), (372, 102), (380, 95), (390, 85),
         (400, 75), (410, 68), (419, 61), (430, 66), (438, 75), (449, 71), (457, 78), (466, 81), (472, 75), (480, 68), (487, 57), (493, 55), (500, 62), (507, 55), (515, 45), (522, 33), (530, 32), (540, 20), (548, 16), (556, 12), (563, 6), (570, 2), (578, 8), (586, 17), (596, 19), (603, 30), (612, 41), (618, 41), (625, 50), (633, 62), (640, 53), (650, 47), (660, 42), (668, 37), (674, 36), (682, 41), (690, 50), (700, 55), (708, 65), (714, 68), (722, 64), (728, 61), (735, 70),
         (742, 80), (748, 78), (753, 88), (760, 96), (768, 101), (775, 104), (785, 102), (795, 98), (805, 104), (815, 105), (825, 100), (833, 92), (841, 85), (850, 91), (860, 88), (870, 82), (881, 78), (892, 85), (905, 90), (915, 98), (925, 105), (935, 107), (945, 103), (952, 102), (960, 107), (968, 102), (975, 98), (985, 103), (995, 108), (1004, 105), (1015, 108), (1025, 104), (1036, 102), (1045, 108), (1055, 106), (1062, 104), (1070, 107), (1080, 102), (1090, 98),
         (1098, 100), (1108, 100), (1120, 92), (1130, 100), (1140, 104), (1155, 107), (1168, 104), (1180, 108), (1190, 105), (1200, 104), (1212, 100), (1225, 98), (1235, 92), (1245, 86), (1252, 86), (1258, 90), (1266, 84), (1276, 78), (1282, 82), (1290, 86), (1301, 81), (1310, 88), (1322, 93), (1338, 93), (1350, 99), (1365, 105), (1380, 104), (1396, 101), (1410, 104), (1425, 108), (1440, 106), (1457, 103), (1470, 107), (1485, 104), (1500, 100), (1512, 103), (1525, 108),
         (1535, 103), (1545, 97), (1553, 98), (1565, 97), (1576, 92), (1588, 98), (1600, 103), (1610, 102), (1620, 97), (1632, 93), (1640, 98), (1650, 95), (1657, 89), (1664, 86), (1672, 93), (1682, 99), (1692, 103), (1701, 99), (1710, 105), (1722, 110), (1735, 108), (1745, 106), (1755, 108), (1768, 103), (1780, 108), (1795, 106), (1810, 103), (1825, 108), (1838, 110), (1850, 104), (1864, 102), (1880, 109), (1895, 112), (1908, 107), (1919, 110)]
CLOUDS = [(0, 14, 192, 100), (236, 32, 404, 92), (386, 14, 516, 64), (846, 48, 1006, 84), (1346, 38, 1512, 102), (1528, 34, 1694, 98), (1688, 40, 1920, 102), (225, 18, 322, 42), (345, 16, 430, 46)]      # 떼어 낼 구름의 네모
CELL, CLOTH = 312, np.array([238, 224, 198], np.float32)      # 진짜 날개 한 칸의 크기와, 멀리서 보이는 날개 천의 빛깔


def widen(image, left, top, right, low):
    """둘레를 뒤집어 이어 넓힙니다."""
    a = np.array(image)
    return Image.fromarray(np.pad(a, ((top, low), (left, right)) + ((0, 0),) * (a.ndim - 2), mode="symmetric"))


def clear(image, spot, reach, much):
    """그림에 낀 푸른 안개를 걷습니다. much 는 (멀리, 마을 둘레)에서 걷는 정도. 숲이 바다처럼 보이지 않고, 마을은 손에 잡힐 듯 또렷합니다."""
    a = np.array(image).astype(np.float32)
    y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32)
    near = np.clip(1.6 - np.hypot((x - spot[0]) / reach[0], (y - spot[1]) / reach[1]), 0, 1)
    k = (much[0] + (much[1] - much[0]) * near * near * (3 - 2 * near))[..., None]
    a = (a - np.array([136, 178, 200], np.float32) * k) / (1 - k) * np.array([1.07, 1.05, 0.90], np.float32)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def river(image, out):
    """큰 강만 흰 그림. 게임이 두 배로 키워 그 위에 반짝이는 점을 흘립니다."""
    b = np.array(image.convert("RGB")).astype(int)[::2, ::2]
    blue = ndimage.binary_closing((b[..., 2] - b[..., 0] > 92) & (b[..., 2] > b[..., 1] + 34), iterations=2)
    part, count = ndimage.label(blue, np.ones((3, 3)))
    size = ndimage.sum(blue, part, range(1, count + 1))
    keep = np.isin(part, 1 + np.where(size > max(200, size.max() * 0.10))[0])
    Image.fromarray((keep * 255).astype(np.uint8)).save(out, optimize=True)
    return keep.mean()


def away(image):
    """멀어진 마을. 줄인 그림의 위쪽을 뒤집어 이어 채우고, 위로 갈수록(멀수록) 안개에 잠깁니다."""
    small = image.resize((round(image.width * AWAY), round(image.height * AWAY)), Image.LANCZOS)
    strip = small.crop((0, 0, small.width, round(250 * AWAY)))      # 마을이 없는 위쪽 띠. 여러 번 뒤집어 이어도 마을이 되풀이되지 않습니다
    tall = Image.new("RGB", (small.width, ROOM[1]))
    y, turn = ROOM[1] - small.height, 0
    tall.paste(small, (0, y))
    while y > 0:
        turn += 1
        y -= strip.height
        tall.paste(ImageOps.flip(strip) if turn % 2 else strip, (0, y))
    wide = widen(tall, LEFT, 0, ROOM[0] - LEFT - small.width, 0)
    a = np.array(wide).astype(np.float32)
    k = 0.10 + 0.42 * np.clip(1 - np.arange(ROOM[1]) / (ROOM[1] * 0.75), 0, 1)[:, None, None]
    return Image.fromarray((a * (1 - k) + HAZE * k).astype(np.uint8))


def sails(sheet, size, out):
    """진짜 풍차의 날개를 한 칸씩 size 로 줄이고 멀리 있는 만큼 흐린 빛깔로."""
    cols, rows = sheet.width // CELL, sheet.height // CELL
    small = Image.new("RGBA", (cols * size, rows * size))
    for k in range(cols * rows):
        box = (k % cols * CELL, k // cols * CELL)
        whole = Image.new("RGBA", (CELL * 2, CELL * 2))      # 한 칸에는 날개가 하나뿐이고 축이 오른쪽 아래 끝에 있습니다. 네 번 돌려 네 갈래를 만듭니다
        blade = Image.new("RGBA", whole.size)
        blade.paste(sheet.crop((*box, box[0] + CELL, box[1] + CELL)), (0, 0))
        for turn in range(4):
            whole.alpha_composite(blade.rotate(90 * turn))
        one = np.array(whole.resize((size, size), Image.BOX)).astype(np.float32)
        solid = one[..., 3] > 52
        one[..., :3] = one[..., :3] * 0.52 + CLOTH * 0.30 + HAZE * 0.18
        one[..., 3] = solid * 255
        small.paste(Image.fromarray(one.astype(np.uint8)), (k % cols * size, k // cols * size))
    small.save(out, optimize=True)


def crest(a):
    """세로줄마다 산이 시작하는 줄. CREST 의 둘레 8px 안에서, 옆줄과 매끄럽게 이어지면서 경계가 가장 뚜렷한 길을 찾습니다."""
    wide, reach = a.shape[1], 8
    line = np.interp(np.arange(wide), *zip(*CREST))
    soft = ndimage.gaussian_filter(a[:200].astype(np.float32), (0.7, 0.7, 0))
    edge = np.abs(np.roll(soft, 2, 0) - np.roll(soft, -1, 0)).sum(-1)
    rows = np.clip(np.round(line)[None].astype(int) + np.arange(-reach, reach + 1)[:, None], 1, 197)
    cost = -np.minimum(edge[rows, np.arange(wide)], 160) + 2.2 * np.abs(rows - line[None])
    best, back = cost.copy(), np.zeros(cost.shape, int)
    for x in range(1, wide):
        step = np.abs(rows[:, x][:, None] - rows[:, x - 1][None])
        way = best[:, x - 1][None] + np.where(step > 5, 400, 0) + 9.0 * step
        back[:, x] = way.argmin(1)
        best[:, x] = cost[:, x] + way.min(1)
    k = int(best[:, -1].argmin())
    out = np.zeros(wide, int)
    for x in range(wide - 1, -1, -1):
        out[x] = rows[k, x]
        k = back[k, x]
    return out


def shrink(a):
    """SHRINK 배로 줄입니다. 비치는 자리의 빛깔이 가장자리에 번지지 않게 진하기를 곱해서 줄입니다."""
    a = a.astype(np.float32)
    k = a[..., 3:] / 255
    size = (round(a.shape[1] * SHRINK), round(a.shape[0] * SHRINK))
    small = np.dstack([np.array(Image.fromarray(c).resize(size, Image.LANCZOS)) for c in np.moveaxis(np.dstack([a[..., :3] * k, a[..., 3]]), -1, 0)])
    alpha = small[..., 3:].clip(0, 255)
    alpha = np.where(alpha < 6, 0, alpha)
    return np.dstack([np.where(alpha > 0, small[..., :3] * 255 / np.maximum(alpha, 1), 0).clip(0, 255), alpha]).round().astype(np.uint8)


def mend(a):
    """언덕의 윤곽에 세로로 난 가는 틈을 옆의 숲으로 메웁니다(배경을 지울 때 함께 지워진 자리)."""
    from scipy.signal import medfilt
    top = (a[..., 3] > 127).argmax(0)
    level = medfilt(top.astype(np.float32), 15).astype(int)
    gap = top - level > 5
    for x in np.where(gap)[0]:
        near = next(k for d in range(1, 40) for k in (x - d, x + d) if 0 <= k < a.shape[1] and not gap[k])
        a[level[x]:top[x] + 3, x] = a[level[x]:top[x] + 3, near]
    print("메운 틈", int(gap.sum()), "줄")
    return a


def clouds(a, line, out):
    """하늘에 그려진 구름을 떼어 냅니다. 하늘보다 붉은 기가 많은 만큼이 구름의 진하기입니다."""
    y = np.arange(a.shape[0])[:, None]
    a = a.astype(np.float32)
    open_ = y < line[None] - 2
    row = np.array([np.percentile(a[k][open_[k]], 12, axis=0) if open_[k].any() else (120, 190, 250) for k in range(130)], np.float32)
    row = ndimage.gaussian_filter1d(row, 6, axis=0)
    parts, spots, top = [], [], 0
    for l, t, r, b in CLOUDS:
        part, sky = a[t:b, l:r], row[t:b][:, None]
        k = np.clip((part[..., 0] - sky[..., 0] - 10) / (236 - sky[..., 0]), 0, 1) * open_[t:b, l:r]
        k = k * np.clip((b - t - np.arange(b - t)) / 12, 0, 1)[:, None] * np.clip(np.arange(b - t) / 4, 0, 1)[:, None] * np.clip(np.minimum(np.arange(r - l), r - l - 1 - np.arange(r - l)) / 6, 0, 1)[None]
        body = np.where(k[..., None] > 0.02, (part - sky * (1 - k[..., None])) / np.maximum(k[..., None], 0.02), 255)
        one = shrink(np.dstack([body.clip(0, 255), k * 255]))
        parts.append(one)
        spots.append([0, top, one.shape[1], one.shape[0]])
        top += one.shape[0] + 2
    sheet = np.zeros((top, max(p.shape[1] for p in parts), 4), np.uint8)
    for (x, y0, w, h), one in zip(spots, parts):
        sheet[y0:y0 + h, x:x + w] = one
    Image.fromarray(sheet).save(out, optimize=True)
    print("구름의 자리(horizon.gd 의 CLOUDS)", spots)


def main():
    kit, assets = Path(sys.argv[1]), Path(sys.argv[2])
    out = assets / "map"
    home = Image.open(kit / "vale_home.png").convert("RGB")
    whole = widen(home, 0, TOP, RIGHT, LOW)
    print(f"강 {river(whole, out / 'vale_home_river.png') * 100:.1f}%")
    whole = clear(whole, (750, 660), (270, 170), (0.26, 0.40))
    whole.save(out / "vale_home.webp", quality=91, method=4)
    print("마을", whole.size)
    far = away(home)
    print(f"멀어진 강 {river(far, out / 'vale_away_river.png') * 100:.1f}%")
    far = clear(far, (LEFT + 450, 986), (170, 110), (0.14, 0.30))
    far.save(out / "vale_away.webp", quality=91, method=4)
    print("멀어진 마을", far.size)
    blades = Image.open(assets / "props/sails.png").convert("RGBA")
    sails(blades, 52, out / "vale_home_sails.png")
    sails(blades, 32, out / "vale_away_sails.png")
    far = np.array(Image.open(kit / "north_far.png").convert("RGB"))
    line = crest(far)
    clouds(far, line, out / "north_clouds.png")
    over = np.where(np.arange(FAR_TALL)[:, None] >= line[None], 255, 0)
    peaks = widen(Image.fromarray(np.dstack([far[:FAR_TALL], over]).astype(np.uint8)), SIDE, 0, SIDE, 0)
    peaks = shrink(np.array(peaks))
    Image.fromarray(peaks).save(out / "north_far.webp", quality=93, method=4, alpha_quality=100)
    near = mend(np.array(Image.open(kit / "north_near.png").convert("RGBA")))[NEAR_TOP:NEAR_LOW]
    near = shrink(np.array(widen(Image.fromarray(near), SIDE, 0, SIDE, DEEP)))
    Image.fromarray(near).save(out / "north_near.webp", quality=93, method=4, alpha_quality=100)
    print("산", peaks.shape, "앞의 언덕", near.shape, "언덕의 윤곽이 시작하는 줄", int((near[..., 3] > 127).any(1).argmax()))


if __name__ == "__main__":
    main()
