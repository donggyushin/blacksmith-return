"""마을의 집에서 움직이는 것들의 그림: 창마다 닫힌 덧문(<이름>_shut.png), 활짝 열린 문(<이름>_open.png), 도는 풍차 날개(sails.png)와 물레방아(wheel.png).

village_props.py 가 집의 그림을 넣을 때 함께 부릅니다. codex 가 그린 집 그림의 덧문과 문을 그대로 옮기고 오므려 만들므로 그림체와 빛이 같습니다.
자리는 모두 재료 그림(kit/<이름>.png) 안의 (왼쪽, 위, 오른쪽, 아래) 이고 양 끝을 포함합니다. 그림이 바뀌면 다시 재어 적습니다.
게임에서 켜고 끄는 것은 scripts/world/homes.gd 입니다.
"""
import numpy as np
from PIL import Image

INNER = ("inn_house", (191, 227, 219, 313))      # 바깥 덧문이 없는 창은 이 덧문을 줄여 안쪽에서 닫습니다
WALL = "house_b"    # 덧문을 걷은 자리의 벽은 이 집에서 베낍니다. 가리지 않은 벽이 가장 넓습니다
# 창: 왼쪽 덧문, 오른쪽 덧문. 창 유리의 자리는 색으로 찾습니다. 덧문이 없는 창은 적지 않아도 안쪽 덧문으로 닫힙니다
LEAVES = {
    "inn_house": [((190, 226, 219, 314), (285, 226, 312, 314)), ((327, 226, 356, 314), (424, 226, 452, 314)), ((470, 226, 499, 314), (565, 226, 593, 314))],
    "house_a": [((71, 262, 96, 349), (154, 262, 181, 349)), ((341, 262, 366, 349), (423, 262, 449, 349))],
    "house_b": [((87, 192, 118, 262), (191, 192, 223, 262)), ((255, 192, 287, 262), (354, 192, 387, 262))],
    "house_c": [((51, 317, 75, 396), (125, 317, 147, 396)), ((121, 172, 145, 240), (195, 172, 218, 240))],
}
SMALL = 30          # 이보다 작은 창(다락의 창)은 덧문을 닫지 않고 불만 끕니다
# 문: (왼쪽, 위, 오른쪽, 아래), 위의 둥근 데가 끝나고 곧아지는 높이, 문짝의 수
DOORS = {
    "inn_house": ((298, 420, 484, 658), 478, 2), "bakery": ((218, 350, 322, 498), 400, 2), "house_a": ((220, 228, 304, 437), 272, 1),
    "house_b": ((182, 339, 292, 508), 383, 1), "house_c": ((175, 302, 245, 468), 339, 1), "windmill_tower": ((141, 434, 220, 556), 469, 1),
}
VENTS = {"inn_house": [(190, 34), (590, 34)], "bakery": [(401, 6)], "house_a": [(154, 5)], "house_b": [(199, 5)], "house_c": [(150, 5)]}      # 굴뚝의 구멍. 연기가 오르는 자리
HUB = (180, 137)    # 풍차 몸통의 그림에서 날개의 축이 꽂힌 자리
TURNS = 36          # 날개가 4분의 1바퀴 도는 동안의 장


def cells(mask, gap=14):
    """창 유리의 테두리. 창살로 나뉜 유리는 하나로 묶습니다."""
    from scipy import ndimage
    marked, many = ndimage.label(mask, structure=np.ones((3, 3)))
    boxes = []
    for i, (rows, cols) in enumerate(ndimage.find_objects(marked)):
        if (marked[rows, cols] == i + 1).sum() > 24:
            boxes.append([cols.start, rows.start, cols.stop - 1, rows.stop - 1])
    joined = True
    while joined:
        joined = False
        for i in range(len(boxes)):
            for k in range(i + 1, len(boxes)):
                m, n = boxes[i], boxes[k]
                if max(m[0], n[0]) - min(m[2], n[2]) <= gap and max(m[1], n[1]) - min(m[3], n[3]) <= gap:
                    boxes[i] = [min(m[0], n[0]), min(m[1], n[1]), max(m[2], n[2]), max(m[3], n[3])]
                    boxes.pop(k)
                    joined = True
                    break
            if joined:
                break
    return sorted(tuple(box) for box in boxes)


def plants(a):
    """창 앞의 화분에 핀 꽃과 잎, 그리고 그 둘레의 검은 선. 덧문보다 앞에 있어야 합니다. 벽의 점 같은 작은 것은 세지 않습니다."""
    from scipy.ndimage import binary_dilation, label
    r, g, b = [a[..., k].astype(int) for k in range(3)]
    pink = (r > 150) & (b > 96) & (r - g > 44) & (b > g)
    green = (g > b * 1.8) & (g >= r * 0.90) & (g > 60)
    pale = (r > 205) & (b > 190) & binary_dilation(pink, iterations=4)
    marked, _ = label(pink | green | pale, structure=np.ones((3, 3)))
    solid = binary_dilation((np.bincount(marked.ravel()) > 120)[marked] & (marked > 0), iterations=1)
    return solid | (binary_dilation(solid, iterations=2) & ((r + g + b) < 150))


def plaster(a):
    """그 집에서 아무것도 가리지 않은 가장 넓은 회벽. 걷은 덧문의 뒤를 메울 때 베낍니다."""
    from scipy.ndimage import uniform_filter
    r, g, b = [a[..., k].astype(int) for k in range(3)]
    wall = ((r > 172) & (g > 112) & (b > 70) & (r - b < 128) & (a[..., 3] > 0)).astype(float)
    pale = ((r > 225) & (g > 205) & (b > 190)).astype(float)      # 돌이 아니라 회벽이려면 거의 다 희어야 합니다
    best = None
    for h in range(20, 71, 5):
        for w in range(20, 71, 5):
            full = uniform_filter(wall, (h, w), mode="constant") * (uniform_filter(pale, (h, w), mode="constant") > 0.6)
            y, x = np.unravel_index(full.argmax(), full.shape)
            if full[y, x] > 0.985 and (best is None or h * w > best[0]):
                best = (h * w, a[y - h // 2:y - h // 2 + h, x - w // 2:x - w // 2 + w])
    return best[1]


def tile(patch, h, w, shift):
    """patch 를 거울처럼 이어 붙여 h x w 를 채웁니다. 이음매가 보이지 않습니다."""
    folds = [np.abs((np.arange(n) + shift * 7) % (2 * m) - m + 0.5).astype(int).clip(0, m - 1) for n, m in ((h, patch.shape[0]), (w, patch.shape[1]))]
    return patch[folds[0]][:, folds[1]]


def reach(rect, wall):
    """rect 안에서 위쪽부터 화분에 닿기 전까지의 자리."""
    x0, y0, x1, y1 = rect
    open_ = ~wall[y0:y1 + 1, x0:x1 + 1]
    return np.minimum.accumulate(open_, axis=0)


def fit(leaf, w, h):
    """덧문을 너비 w, 높이 h 에 맞춥니다. 위아래의 가로대는 그대로 두고 가운데의 나뭇결만 줄이거나 늘입니다."""
    H, W = leaf.shape[:2]
    cols = np.clip((np.arange(w) + 0.5) * W / w, 0, W - 1).astype(int)
    top = min(24, h // 2)
    end = min(24, h - top)
    middle = np.linspace(24, H - 25, max(h - top - end, 0)).astype(int)
    rows = np.concatenate([np.arange(top), middle, np.arange(H - end, H)])
    return leaf[rows][:, cols]


def shut(name, image, glass, borrow):
    """창마다 덧문이 닫힌 그림(바뀐 자리만)과, 창의 자리들 [[x, y, 너비, 높이], ...]. borrow 는 [안쪽 덧문을 빌려 올 그림, 벽을 베껴 올 그림]입니다."""
    a = np.array(image)
    front, out = plants(a), np.zeros_like(a)
    spare = borrow[0][INNER[1][1]:INNER[1][3] + 1, INNER[1][0]:INNER[1][2] + 1]
    wall = plaster(borrow[1])
    panes = []
    for x0, y0, x1, y1 in cells(glass):
        if x1 - x0 < SMALL:
            panes.append([x0 - 4, y0 - 4, x1 - x0 + 9, y1 - y0 + 9])
            out[y0:y1 + 1, x0:x1 + 1][glass[y0:y1 + 1, x0:x1 + 1]] = (*(np.array([36, 50, 78]) * 0.62).astype(int), 255)
            continue
        row = next((r for r in LEAVES.get(name, []) if r[0][2] < x0 and x1 < r[1][0] and r[0][1] < y1 and y0 < r[0][3]), None)
        left, right = [a[r[1]:r[3] + 1, r[0]:r[2] + 1] for r in row[:2]] if row else (spare, spare)
        if row:      # 열려 있던 덧문을 걷고, 그 자리와 덧문이 벽에 드리운 그늘을 회벽으로 메웁니다
            for k, (l, t, r, d) in enumerate(row[:2]):
                left_, right_ = (8, 0) if k == 0 else (0, 8)
                l, r, d, t = l - left_, r + right_, d + 8, t - 2
                was = a[t:d + 1, l:r + 1].astype(int)
                keep = reach((l, t, r, d), front)
                edge = np.zeros(keep.shape, bool)      # 덧문의 검은 테두리(2px) 바깥은 벽의 그늘만 메웁니다
                edge[-6:] = True
                edge[:, :max(left_ - 2, 0)] = True
                edge[:, keep.shape[1] - max(right_ - 2, 0):] = True
                keep &= ~edge | ((was.max(2) - was.min(2) < 80) & (was.min(2) > 60))
                out[t:d + 1, l:r + 1][keep] = tile(wall, d - t + 1, r - l + 1, x0 + k * 5)[keep]
        hole = (row[0][2] + 1, row[0][1], row[1][0] - 1, row[0][3]) if row else (x0 - 3, y0 - 3, x1 + 3, y1 + 6)
        middle = (hole[0] + hole[2]) // 2
        for leaf, l, r in ((left, hole[0], middle), (right, middle + 1, hole[2])):
            spot = (l, hole[1], r, hole[3])
            keep = reach(spot, front)
            if not row:      # 창틀 안쪽에만 보입니다
                keep &= np.arange(hole[3] - hole[1] + 1)[:, None] <= y1 - hole[1] + 2
            out[hole[1]:hole[3] + 1, l:r + 1][keep] = fit(leaf, r - l + 1, hole[3] - hole[1] + 1)[keep]
        wide = (row[0][0] - 8, row[1][2] + 8, hole[1] - 2, hole[3] + 8) if row else (hole[0], hole[2], hole[1], hole[3])
        panes.append([wide[0], wide[2], wide[1] - wide[0] + 1, wide[3] - wide[2] + 1])
    out[..., 3] = np.where(out[..., 3] > 0, 255, 0)
    return Image.fromarray(out), panes


def ajar(name, image):
    """문이 활짝 열린 그림(문 자리만). 문짝은 안쪽으로 접히고, 안에서 따뜻한 불빛이 비칩니다."""
    (x0, y0, x1, y1), bend, many = DOORS[name]
    a = np.array(image)
    w, h = x1 - x0 + 1, y1 - y0 + 1
    X, Y = np.meshgrid(np.arange(w), np.arange(h))
    arch = ((X - (w - 1) / 2) / (w / 2)) ** 2 + ((bend - y0 - Y) / (bend - y0)) ** 2 <= 1
    inside = np.where(Y < bend - y0, arch, True)
    down = Y / h
    # 안쪽: 위는 어둡고, 바닥 가까이와 가운데가 불빛에 물듭니다
    glow = np.exp(-(((X - w * 0.5) / (w * 0.42)) ** 2 + ((down - 0.78) / 0.42) ** 2))
    room = np.array([34, 20, 20]) + glow[..., None] * np.array([190, 108, 36])
    board = down > 1 - 0.16
    room[board] = room[board] * 0.72 + np.array([44, 24, 8])
    room[(Y == int(h * 0.84))] *= 0.6
    room = (room // 12 * 12)      # 도트 그림답게 빛깔을 몇 단계로만 씁니다
    door = a[y0:y1 + 1, x0:x1 + 1, :3].astype(float)
    leaf = int(w * (0.17 if many == 2 else 0.24))
    halves = [(slice(0, w // 2), slice(0, leaf), 0.66), (slice(w - w // 2, w), slice(w - leaf, w), 0.84)] if many == 2 else [(slice(0, w), slice(0, leaf), 0.72)]
    for source, spot, dim in halves:
        wood = door[:, source]
        cols = ((np.arange(leaf) + 0.5) * wood.shape[1] / leaf).astype(int)
        shade = np.linspace(1.0, 0.72, leaf) if spot.start == 0 else np.linspace(0.72, 1.0, leaf)
        room[:, spot] = wood[:, cols] * dim * shade[None, :, None]
        edge = spot.stop - 1 if spot.start == 0 else spot.start
        room[:, edge] = (30, 16, 14)
    rim = inside & ~(np.pad(inside, 2, constant_values=False)[2:-2, :-4] & np.pad(inside, 2, constant_values=False)[2:-2, 4:] & np.pad(inside, 2, constant_values=False)[:-4, 2:-2])
    room[rim] = room[rim] * 0.35
    out = np.zeros_like(a)
    out[y0:y1 + 1, x0:x1 + 1, :3] = np.clip(room, 0, 255).astype(np.uint8)
    out[y0:y1 + 1, x0:x1 + 1, 3] = inside * 255
    return Image.fromarray(out)


def sails(image):
    """풍차 날개가 4분의 1바퀴를 도는 장들을 9칸씩 이어 붙인 그림. 네 갈래가 같으므로 장마다 왼쪽 위의 4분의 1만 담고, 게임에서 네 번 돌려 붙입니다(homes.gd).

    네 배로 키워 돌린 뒤 줄이고, 처음의 빛깔로만 다시 칠해 도트가 흐려지지 않습니다. 돌려주는 값은 (그림, 한 칸의 너비)입니다."""
    a = np.array(image.convert("RGBA"))
    ys, xs = np.where(a[..., 3] > 127)
    half = int(np.ceil(np.hypot(xs - a.shape[1] / 2, ys - a.shape[0] / 2).max())) + 2
    base = Image.new("RGBA", (half * 2, half * 2))
    base.paste(Image.fromarray(a), (half - a.shape[1] // 2, half - a.shape[0] // 2))
    solid = a[a[..., 3] > 127][:, :3]
    palette = np.unique(np.array(Image.fromarray(solid[None]).quantize(48, method=Image.Quantize.MEDIANCUT, dither=0).convert("RGB"))[0], axis=0).astype(int)
    big = base.resize((half * 8, half * 8), Image.NEAREST)
    sheet = Image.new("RGBA", (half * 9, half * ((TURNS + 8) // 9)))
    for i in range(TURNS):
        frame = np.array(big.rotate(-90.0 * i / TURNS, Image.BILINEAR).crop((0, 0, half * 4, half * 4)).resize((half, half), Image.BOX))
        keep = frame[..., 3] > 118
        tint = frame[keep][:, :3].astype(int)
        near = ((tint[:, None] - palette[None]) ** 2).sum(2).argmin(1)
        out = np.zeros_like(frame)
        out[keep] = np.concatenate([palette[near], np.full((len(tint), 1), 255)], 1).astype(np.uint8)
        sheet.paste(Image.fromarray(out), (i % 9 * half, i // 9 * half))
    return sheet, half


# 물레방아의 앞면: 가운데, 가로와 세로의 반지름, 뒤로 물러난 만큼(물받이 판이 보이는 쪽), 돌지 않는 굴대의 두 부분(가운데와 반지름)
WHEEL = {"at": (138.0, 157.0), "wide": 110.0, "tall": 140.0, "back": (-25.0, -13.0), "hub": ((141.0, 158.0, 32.0, 39.5), (159.5, 163.0, 20.5, 24.0))}
BLADES = 24         # 물받이 판의 수. 바큇살(8)의 배수라야 45도마다 같은 그림이 됩니다
TILE = (166, 185)   # 무늬를 베낄 판 하나의 각도(왼쪽이 180도, 위가 270도)
STEPS = 15          # 45도를 도는 동안의 장


def wheel(image):
    """물레방아가 45도를 도는 장들을 5칸씩 이어 붙인 그림. 물레방아는 왼쪽에서 물을 받아 시계 반대쪽으로 돕니다."""
    a = np.array(image.convert("RGBA"))
    h, w = a.shape[:2]
    (cx, cy), wide, tall, (bx, by), hub = WHEEL["at"], WHEEL["wide"], WHEEL["tall"], WHEEL["back"], WHEEL["hub"]
    n = 4
    Y, X = np.mgrid[0:h * n, 0:w * n]
    X, Y = (X + 0.5) / n, (Y + 0.5) / n
    u, v = (X - cx) / wide, (Y - cy) / tall
    r = np.hypot(u, v)
    face = r <= 1.0
    # 물받이 판: 앞면의 타원을 뒤로 t 만큼 민 것 가운데 그 점에 처음 닿는 것을 찾아 (각도, 깊이)로 바꿉니다
    p, q = bx / wide, by / tall
    A, B, C = p * p + q * q, -2 * (u * p + v * q), u * u + v * v - 1
    root = np.sqrt(np.maximum(B * B - 4 * A * C, 0))
    t = (-B - root) / (2 * A)
    rim = ~face & (B * B - 4 * A * C >= 0) & (t >= 0) & (t <= 1)
    angle = np.degrees(np.arctan2(v - q * t, u - p * t)) % 360
    def seen(x, y):
        inside = (x >= 0) & (x < w) & (y >= 0) & (y < h)
        out = a[np.clip(y, 0, h - 1).astype(int), np.clip(x, 0, w - 1).astype(int)].copy()
        out[~inside] = 0
        return out
    solid = a[a[..., 3] > 127][:, :3]
    palette = np.unique(np.array(Image.fromarray(solid[None]).quantize(56, method=Image.Quantize.MEDIANCUT, dither=0).convert("RGB"))[0], axis=0).astype(int)
    still = np.any([((X - x) / a_) ** 2 + ((Y - y) / b_) ** 2 <= 1 for x, y, a_, b_ in hub], 0)
    base = seen(X, Y)
    pitch = 360 / BLADES
    sheet = Image.new("RGBA", (w * 5, h * ((STEPS + 4) // 5)))
    for i in range(STEPS):
        turn = np.radians(45.0 * i / STEPS)
        c, s = np.cos(turn), np.sin(turn)
        big = seen(cx + (u * c - v * s) * wide, cy + (u * s + v * c) * tall)
        big[~face] = 0
        phase = ((angle + 45.0 * i / STEPS) % pitch) / pitch
        at = np.radians(TILE[0] + phase * (TILE[1] - TILE[0]))
        blade = seen(cx + bx * t + np.cos(at) * wide, cy + by * t + np.sin(at) * tall).astype(float)
        sun = np.interp(angle, [90, 130, 180, 225, 270, 300], [0.42, 0.62, 1.0, 1.12, 1.18, 1.0])
        blade[..., :3] = np.clip(blade[..., :3] * sun[..., None], 0, 255)
        big[rim] = blade[rim].astype(np.uint8)
        big[still] = base[still]
        small = np.array(Image.fromarray(big, "RGBA").resize((w, h), Image.BOX))
        keep = small[..., 3] > 118
        tint = small[keep][:, :3].astype(int)
        near = ((tint[:, None] - palette[None]) ** 2).sum(2).argmin(1)
        frame = np.zeros((h, w, 4), np.uint8)
        frame[keep] = np.concatenate([palette[near], np.full((len(tint), 1), 255)], 1).astype(np.uint8)
        # 옆모습의 테두리를 검게 두릅니다
        empty = np.pad(~keep, 1, constant_values=True)
        edge = keep & (empty[:-2, 1:-1] | empty[2:, 1:-1] | empty[1:-1, :-2] | empty[1:-1, 2:])
        frame[edge, :3] = (22, 12, 10)
        sheet.paste(Image.fromarray(frame), (i % 5 * w, i // 5 * h))
    return sheet


PUFF = {"cell": 80, "stages": 14, "kinds": 3}      # 연기 한 덩이. 자랄수록 오른쪽 칸을 씁니다(scripts/world/smoke.gd 의 값과 같아야 합니다)


def puffs():
    """굴뚝 연기의 덩이들. 왼쪽 위에서 볕을 받는 뭉게구름이 작은 데서 큰 데로 자라며 구릅니다."""
    cell, stages, kinds = PUFF["cell"], PUFF["stages"], PUFF["kinds"]
    tones = np.array([(150, 140, 168), (188, 180, 202), (222, 216, 228), (244, 240, 242), (255, 253, 247)])
    out = np.zeros((cell * kinds, cell * stages, 4), np.uint8)
    Y, X = np.mgrid[0:cell, 0:cell] + 0.5 - cell / 2
    for kind in range(kinds):
        dice = np.random.default_rng(31 + kind)
        lumps = [(a + dice.uniform(-0.3, 0.3), dice.uniform(0.40, 0.56), dice.uniform(0.44, 0.60)) for a in np.linspace(0, 2 * np.pi, 6, endpoint=False)]
        for stage in range(stages):
            big = 5.5 + 2.35 * stage
            light = np.full(X.shape, -9.0)
            for turn, far, size in [(0, 0, 0.72)] + lumps:
                a = turn + stage * 0.16
                x, y, r = np.cos(a) * far * big, np.sin(a) * far * big * 0.86, size * big
                d = ((X - x) ** 2 + (Y - y) ** 2) / (r * r)
                up = np.sqrt(np.maximum(1 - d, 0))
                lit = np.where(d < 1, (-(X - x) * 0.46 - (Y - y) * 0.72) / r * 0.62 + up * 0.52, -9.0)
                light = np.maximum(light, lit)
            solid = light > -9
            # 덩이 전체의 볕: 왼쪽 위가 밝고 오른쪽 아래가 그늘집니다
            light = light + (-X * 0.45 - Y * 0.75) / big * 0.36
            tone = np.digitize(light, [-0.12, 0.16, 0.44, 0.74])
            block = out[kind * cell:(kind + 1) * cell, stage * cell:(stage + 1) * cell]
            block[solid, :3] = tones[tone][solid]
            block[solid, 3] = 255
    return Image.fromarray(out)
