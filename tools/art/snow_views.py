"""첫눈 언덕(first_snow)의 벼랑 너머로 보이는 풍경을 게임에 넣습니다. 게임에서 움직이는 것은 scripts/world/horizon.gd(표의 "snow")입니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/snow_views.py <재료 폴더(round-2026-12-29-north/snow/kit)> game/assets

    map/snow_far.webp     하늘 아래의 산줄기와 초록 평야, 그 한가운데의 수도와 강. 하늘은 비어 있습니다(때마다 다른 하늘을 게임이 그립니다)
    map/snow_near.webp    그 앞의 눈 덮인 비탈과, 수도 쪽으로 구불구불 내려가는 길
    props/snow_lights.json  밤에 켜질 수도의 창문 [x, y, 크기](far 의 점)
    map/snow_walker.png   그 길을 걸어 내려가는 사람의 뒷모습 여덟 칸(28x34)

서리 평원(frost_views.py)과 달리 줄이지 않습니다(1px 이 화면의 1px). 양옆은 SIDE 만큼 뒤집어 이었는데, 오른쪽은 수도가 비치지 않는 데까지만입니다.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from pass_views import widen

SIDE = 480                                            # horizon.gd 의 side 와 같아야 합니다
FAR_TALL, NEAR_TOP = 480, 390                         # 평야는 여기까지만(그 아래는 앞의 비탈에 가립니다), 비탈은 여기부터 담습니다
DEEP = 120                                            # 비탈의 아래에 뒤집어 이은 만큼
CITY = (1118, 92, 1352, 166)                          # 수도의 집들이 있는 네모(왼쪽, 위, 오른쪽, 아래)
# 원본에서 바람에 쓰러진 것처럼 납작하게 기울어 그려진 먼 나무들. 수도로 내려가는 길 바로 곁이라 눈에 띄므로 지우고, 같은 그림의 바로 선 나무(FIRS)를 작게 줄여 세웁니다
FIRS = {"wide": (272, 527, 320, 559), "low": (237, 532, 270, 551), "tall": (1800, 539, 1842, 565), "slim": (1838, 464, 1864, 484)}
# (지울 네모, [(나무, 밑동 x, y, 키), ...])
LEANING = [((1300, 438, 1374, 460), [("tall", 1317, 456, 13), ("low", 1331, 454, 9), ("slim", 1351, 452, 13)]), ((1514, 425, 1576, 439), [("slim", 1530, 437, 9), ("low", 1543, 436, 7), ("tall", 1559, 434, 10)]),
           ((1562, 444, 1622, 459), [("low", 1577, 457, 10), ("slim", 1606, 453, 12)]), ((1598, 444, 1668, 472), [("wide", 1618, 470, 17), ("low", 1635, 467, 11), ("tall", 1652, 463, 18)]),
           ((1210, 488, 1250, 507), [("tall", 1224, 505, 14), ("slim", 1238, 502, 11)]), ((1526, 502, 1620, 532), [("low", 1544, 530, 16), ("wide", 1569, 526, 25), ("slim", 1601, 522, 17)]),
           ((1034, 462, 1068, 482), [("slim", 1041, 480, 11), ("tall", 1054, 476, 14)]), ((977, 486, 1014, 503), [("tall", 985, 501, 13), ("low", 998, 499, 9), ("slim", 1009, 497, 12)]), ((1782, 426, 1834, 439), [])]


def stand_up(near):
    """기운 나무의 어두운 점과 거기 얹힌 밝은 눈을 둘레의 눈으로 메우고, 그 자리에 바로 선 나무를 세웁니다."""
    a = np.array(near)
    sheet = a[..., :3].copy()
    holes = np.zeros(a.shape[:2], np.uint8)
    for (l, t, r, b), _ in LEANING:
        light = sheet[t:b, l:r].astype(np.float32) @ np.array([0.299, 0.587, 0.114], np.float32)
        dark = cv2.morphologyEx((light < 172).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
        white = (light > cv2.blur(light, (25, 9)) + 14).astype(np.uint8) & cv2.dilate(dark, np.ones((11, 21), np.uint8))
        holes[t:b, l:r] |= cv2.dilate(dark, np.ones((5, 5), np.uint8)) | cv2.dilate(white, np.ones((3, 3), np.uint8))
    art = cv2.inpaint(sheet, holes, 4, cv2.INPAINT_TELEA).astype(np.float32)
    for name, x, y, tall in sorted((fir for _, firs in LEANING for fir in firs), key=lambda fir: fir[2]):
        l, t, r, b = FIRS[name]
        h, w = b - t, r - l
        cone = np.zeros((h * 4, w * 4), np.float32)      # 나무의 윤곽은 세모꼴입니다. 둘레의 눈은 오려 내지 않습니다
        cv2.fillPoly(cone, [(np.array([(0.46, 0.0), (0.54, 0.0), (1.0, 0.86), (0.72, 1.0), (0.28, 1.0), (0.0, 0.86)]) * (w * 4, h * 4)).astype(np.int32)], 1.0)
        size = (max(round(w * tall / h), 3), tall)
        cone = cv2.resize(cone, (w, h), interpolation=cv2.INTER_AREA)[..., None]
        solid = cv2.resize(cone, size, interpolation=cv2.INTER_AREA)[..., None]
        fir = cv2.resize(sheet[t:b, l:r] * cone, size, interpolation=cv2.INTER_AREA) / np.maximum(solid, 1e-3)
        left, top = x - size[0] // 2, y - tall
        shade = np.zeros(art.shape[:2], np.float32)      # 밑동과 그 오른쪽에 눕는 옅은 그늘
        cv2.ellipse(shade, (x + tall // 5, y - 1), (size[0] // 2 + tall // 5, max(tall // 8, 1)), 0, 0, 360, 1.0, -1)
        art *= 1 - cv2.GaussianBlur(shade, (0, 0), 0.8)[..., None] * (0.13, 0.11, 0.03)
        box = (slice(top, y), slice(left, left + size[0]))
        art[box] += (fir - art[box]) * solid
    a[..., :3] = np.where(a[..., 3:] > 0, np.clip(art, 0, 255), a[..., :3]).astype(np.uint8)
    return Image.fromarray(a)


def lead_on(near):
    """뒤집어 이은 데에서 내려가는 길도 뒤집혀, 오른쪽 끝에서 V 자로 만납니다. 뒤집힌 길은 곁의 눈을 옮겨 덮고, 본디의 길은 가던 쪽으로 그림의 끝까지 이어 그립니다."""
    a = np.array(near)
    art = a[..., :3].copy()
    tone = art.astype(np.int32)
    edge, floor, last = SIDE + 1920, 1080 - NEAR_TOP, 996 - NEAR_TOP      # 뒤집은 오른쪽과 아래가 시작하는 데, 본디의 길을 남기는 마지막 줄
    way = ((tone[..., 1] - tone[..., 0] > 10) & (tone[..., 1] > 205) & (tone[..., 2] > 225)).astype(np.uint8)
    way[:680 - NEAR_TOP] = 0
    way[:, :SIDE + 1560] = 0
    _, lumps, sizes, _ = cv2.connectedComponentsWithStats(cv2.dilate(way, np.ones((5, 5), np.uint8)))
    way &= np.isin(lumps, [n for n in range(1, len(sizes)) if sizes[n][4] > 800]).astype(np.uint8)      # 나무에 얹힌 눈의 작은 점들은 길이 아닙니다
    # 뒤집힌 길을 덮습니다
    extra = way.copy()
    extra[:last, :edge] = 0
    mask = cv2.dilate(extra, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (31, 31))) * 255
    mask[:last, :edge] = 0
    mask[:2], mask[-2:], mask[:, -2:] = 0, 0, 0
    rows, cols = np.mgrid[:a.shape[0], :a.shape[1]].astype(np.float32)
    aside = np.where(cols >= edge, 1.0, -1.0) * np.clip((a.shape[1] - 60 - np.abs(cols - edge) - edge) / 260, 0, 1) * 66
    down = np.where(rows < floor, 52.0, -52.0)
    snow = cv2.remap(art, (cols + aside).astype(np.float32), (rows + down).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    ys, xs = np.where(mask > 0)
    art = cv2.seamlessClone(snow, art, mask, (int(xs.min() + xs.max()) // 2, int(ys.min() + ys.max()) // 2), cv2.NORMAL_CLONE)
    # 본디의 길을 이어 그립니다: 끝에서부터 거슬러 오르며 한 줄씩 옮겨, 결이 끊기지 않게 합니다
    seen = [y for y in range(last + 1) if way[y, :edge].any()]
    line = np.interp(np.arange(last + 1), seen, [np.median(np.where(way[y, :edge])[0]) for y in seen])      # 줄마다 길의 한가운데
    line = np.convolve(np.pad(line, 9, mode="reflect", reflect_type="odd"), np.ones(19) / 19, mode="valid")
    out = art.astype(np.float32)
    for y in range(last, a.shape[0]):
        past = y - last
        middle, source = line[last] + past * 0.52, line[last - past]
        x = np.arange(int(middle) - 34, min(int(middle) + 35, a.shape[1]))
        weight = np.clip((29 - np.abs(x - middle)) / 11, 0, 1)[:, None]
        out[y, x] += (a[last - past, np.clip(np.round(x - middle + source).astype(int), 0, a.shape[1] - 1), :3] - out[y, x]) * weight
    a[..., :3] = np.clip(out, 0, 255).astype(np.uint8)
    return Image.fromarray(a)


def main():
    kit, out = Path(sys.argv[1]), Path(sys.argv[2])
    far = Image.open(kit / "snow_far.png").convert("RGBA").crop((0, 0, 1920, FAR_TALL))
    near = stand_up(Image.open(kit / "snow_near.png").convert("RGBA")).crop((0, NEAR_TOP, 1920, 1080))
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
    wide = (1920 + SIDE * 2, near.height + DEEP)
    lead_on(widen(near, SIDE, 0, SIDE + 40, DEEP + 40)).crop((0, 0) + wide).save(out / "map/snow_near.webp", quality=93, method=4, alpha_quality=100)
    solid = a[..., 3] > 127
    over = solid.argmax(0)
    holes = np.where((~solid).any(1))[0].max()
    n = np.array(near)[..., 3] > 127
    print("하늘과 맞닿은 줄", int(over.min()), int(np.median(over)), int(over.max()), "빈 점이 없어지는 줄", int(holes) + 1, "비탈의 윤곽이 시작하는 줄", int(n.any(1).argmax()) + NEAR_TOP, "다 차는 줄", int(np.where((~n).any(1))[0].max()) + NEAR_TOP + 1, "창문", len(spots))


if __name__ == "__main__":
    main()
