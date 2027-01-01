"""눈싸움의 동작을 묶습니다: 눈을 퍼서 뭉치기(pack), 던지기(throw), 머리만 한 눈뭉치를 두 손으로 내던지기(heave). 주인공, 리드, 에일라의 여덟 방향.
네 사람이 큰 눈뭉치에 맞아 벌러덩 넘어지기(flop), 토비의 heave(서쪽과 그것을 뒤집은 동쪽), 장면에서만 쓰는 한 방향짜리 몸짓 넷(시치미를 떼는 리드 whistle, 웃음을 터뜨리는 리드 laugh, 얼굴의 눈을 닦는 토비 snowface, 뺨의 눈을 만져 보는 에일라 cheek)도 여기서 묶습니다.

    uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/snow_sheets.py [인물/동작]... [--look <그림>]      날아가는 눈뭉치만은 props/snowball_huge 처럼 적습니다

장은 그림 폴더의 round-2026-12-29-north/pixellab/raw/<인물>_<동작>_<방향>/ 에 frame_000.png(준 그림)부터 있습니다. 게임의 시트에서 칸을 잘라 준 것이라(같은 폴더의 src5/cut.py) 서 있는 그림과 자리가 같습니다.
터져서 튀는 눈덩이(props/snow_shards)는 codex 가 그린 부서진 눈사람(snow/kit/lump_burst.png)에서 떨어져 있는 조각들을 오린 것입니다.
손에 든 눈뭉치는 방향마다 크기와 모양이 달라, 찾아서 지우고 그 자리에 게임에서 날아가는 것과 같은 눈뭉치(ball)를 몸 뒤에 다시 그립니다. 리드와 에일라는 흰 머리와 소매에 섞이지 않게 분홍 공을 쥐여 뽑았습니다.

동작마다 여덟 장입니다.
    pack   0~3 몸을 숙여 눈을 퍼서 가슴 앞으로 가져옴(한 번), 4~7 꼭꼭 누름(되풀이)
    throw  0~1 뒤로 젖힘, 2 팔이 넘어옴, 3 손을 떠남(이 장이 시작되는 순간), 4~5 따라 나간 몸, 6~7 다시 섬
    heave  0~1 배에 안고 듦, 2~4 머리 위(3~4 는 기다리는 동안 되풀이), 5 손을 떠남(이 장이 시작되는 순간), 6~7 비틀거리다 섬
    flop   0~2 뒤로 넘어감, 3~5 등이 땅에 닿고 다리가 들렸다 내려옴, 6~7 큰대자로 누움(토비는 5~7 이 짐 위에서 버둥거리는 되풀이). 보는 쪽은 눈뭉치가 날아온 쪽이고 그 반대쪽으로 넘어집니다
    whistle 0~1 손을 뒤로 모음, 2~7 하늘을 보며 발끝을 까딱임(되풀이)
    laugh  0~1 고개를 젖혀 터뜨림, 2~7 배를 잡고 들썩임(되풀이)
    snowface 열세 장. 0~1 얼굴이 눈에 파묻혀 굳음, 2~8 소매로 훔쳐 냄(떨어지는 눈은 게임이 그림), 9~12 팔을 내리고 눈을 감은 채 섬
    cheek  열세 장. 앉은 채로 0~4 눈이 묻은 뺨에 손을 가져감, 5~9 손을 댄 채 웃음, 10~12 손을 내림
    hoist  마지막 한 판에서 자꾸 커지는 눈뭉치(모루는 동쪽, 에일라는 서쪽만). heave 의 몸에 눈뭉치만 더 크게 그린 것이고, 장마다의 지름은 HOIST 에 있습니다
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
from loose_sheets import OUT, ROWS

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/pixellab"
PROPS = OUT.parent / "props"
SHIFT = json.loads((ART / "src5/shift.json").read_text())      # 동작: [너비, 높이, 가로, 세로]. 받은 장의 자리 = 칸의 자리 + 옮긴 만큼
LATE = {way: spot for src in ("src6", "src7", "src8") for way, spot in json.loads((ART / src / "shift.json").read_text()).items()}      # 장면을 쓰면서 나중에 뽑은 것. 인물_동작_방향마다 따로입니다
CELL = {"pack": 256, "throw": 256, "heave": 288}      # 머리 위로 든 눈뭉치가 잘리지 않게 heave 만 큽니다. figure.gd 의 CELLS 와 같아야 합니다
FLOP = 320      # 누우면 옆으로 길어서 더 큽니다
HOIST = [(0, 74), (2, 92), (3, 92), (3, 114), (4, 114), (3, 138), (4, 138)]      # hoist 의 장마다 [heave 의 칸, 눈뭉치의 지름]
TOWER = 400      # hoist 의 칸. 머리 위로 지름만큼 더 솟습니다
WIDE = {"pack": 22, "throw": 24, "heave": 74}      # 손에 든 눈뭉치의 지름. 지운 자리가 더 크면 그만큼 키웁니다
HELD = {"pack": range(1, 8), "throw": range(3), "heave": range(5)}      # 눈뭉치를 쥐고 있는 장. 나머지 장에서는 지우기만 합니다
PICK = {      # 인물/동작: {방향: 쓸 장}. 적지 않은 방향은 차례대로(1~8)
    "hero/throw": {"S": [1, 3, 4, 6, 6, 7, 8, 8], "SE": [1, 1, 2, 4, 5, 6, 7, 8]},
    "hero/heave": {"S": [1, 2, 3, 4, 5, 8, 8, 8], "E": [1, 2, 3, 4, 5, 7, 7, 8], "SW": [1, 3, 4, 5, 6, 7, 7, 8], "W": [1, 3, 4, 5, 6, 7, 7, 8], "N": [1, 2, 3, 4, 5, 7, 7, 8], "NE": [1, 3, 4, 5, 6, 8, 8, 8], "NW": [1, 2, 3, 4, 5, 7, 7, 8]},
    "reed/throw": {"S": [1, 2, 3, 5, 5, 6, 7, 8], "SE": [2, 3, 3, 5, 5, 6, 7, 8], "SW": [1, 1, 2, 4, 5, 6, 7, 8], "E": [2, 3, 4, 5, 6, 7, 8, 8], "W": [2, 3, 4, 6, 6, 7, 7, 8], "N": [1, 2, 4, 5, 6, 7, 8, 8], "NE": [2, 3, 4, 5, 6, 7, 8, 8], "NW": [2, 4, 5, 7, 7, 7, 8, 8]},
    "reed/pack": {"S": [1, 3, 3, 4, 5, 6, 7, 8], "E": [1, 2, 4, 5, 6, 7, 8, 7]},
    "elf/throw": {"S": [2, 2, 3, 4, 5, 6, 7, 8], "E": [1, 3, 4, 5, 6, 7, 8, 8], "SW": [2, 3, 4, 5, 6, 7, 7, 8], "W": [1, 3, 4, 5, 6, 6, 7, 8], "N": [1, 3, 4, 5, 6, 7, 8, 8], "NW": [2, 4, 5, 6, 7, 7, 8, 8]},
    "priest/heave": {"W": [1, 2, 4, 5, 6, 8, 8, 0]},
    "reed/heave": {"S": [1, 2, 3, 4, 5, 7, 7, 8], "E": [1, 1, 2, 3, 4, 5, 6, 8], "NW": [1, 2, 3, 4, 5, 7, 7, 8], "W": [1, 2, 3, 4, 5, 7, 7, 8], "SW": [1, 3, 4, 5, 6, 7, 7, 8]},
    "elf/heave": {"S": [1, 2, 3, 3, 4, 7, 7, 8], "E": [1, 3, 4, 4, 5, 7, 7, 8], "NE": [1, 2, 3, 3, 4, 6, 7, 8], "N": [1, 3, 4, 5, 6, 7, 8, 8], "NW": [1, 2, 3, 4, 5, 7, 7, 8], "W": [1, 2, 4, 4, 5, 7, 7, 8], "SW": [1, 3, 4, 5, 6, 7, 7, 8]},
}
STAINED = {      # (인물, 동작, 방향, 장): 살갗이 주황으로 물든 자리들
    ("elf", "heave", "S", 3): [(78, 66, 102, 82)], ("elf", "heave", "S", 4): [(78, 70, 98, 81)],
    ("elf", "heave", "SE", 6): [(146, 152, 164, 174)], ("elf", "heave", "SE", 7): [(143, 152, 160, 170)],
    ("elf", "heave", "E", 7): [(148, 146, 163, 166)], ("elf", "heave", "E", 8): [(134, 136, 148, 153)],
    ("elf", "heave", "NE", 6): [(128, 143, 144, 164)], ("elf", "heave", "NE", 7): [(122, 138, 139, 157)], ("elf", "heave", "NE", 8): [(109, 129, 125, 149)],
    ("elf", "heave", "NW", 7): [(26, 142, 44, 157)], ("elf", "heave", "NW", 8): [(39, 138, 54, 158)],
    ("elf", "heave", "W", 7): [(18, 145, 34, 164), (39, 102, 49, 112)], ("elf", "heave", "W", 8): [(44, 131, 58, 150)],
    ("elf", "heave", "SW", 7): [(18, 142, 46, 162)],
    ("elf", "pack", "NE", 2): [(102, 183, 120, 195)], ("elf", "pack", "NE", 3): [(104, 184, 120, 195)],
    ("elf", "pack", "NW", 2): [(63, 182, 81, 197)], ("elf", "pack", "NW", 3): [(69, 187, 80, 200)], ("elf", "pack", "W", 1): [(52, 169, 66, 187)],
    ("elf", "throw", "NE", 1): [(56, 59, 74, 83)], ("elf", "throw", "NE", 2): [(52, 60, 70, 83)], ("elf", "throw", "NE", 3): [(51, 57, 70, 82)],
}
HIDDEN = {
    ("hero", "heave", "N", 1): [93.0, 122.0, 36.0], ("reed", "heave", "N", 1): [92.0, 95.0, 22.0],
    ("elf", "heave", "N", 1): [92.0, 146.0, 26.0], ("elf", "heave", "N", 3): [92.0, 146.0, 26.0],
}      # 몸에 거의 가려 찾을 수 없는 눈뭉치의 자리(가로, 세로, 반지름)
NAMES = {"hero": "hero_bare", "reed": "reed", "elf": "elf"}
FALLEN = {"hero": {"E": "E", "W": "W"}, "reed": {"E": "E"}, "elf": {"E": "E"}, "priest": {"E": "E"}}      # 뽑은 쪽. 주인공은 장갑이 오른손에만 있어 두 쪽을 따로 뽑았고, 나머지는 동쪽을 뒤집습니다
ONCE = {"reed/whistle": ("SE", range(1, 9)), "reed/laugh": ("SW", range(1, 9)), "priest/snowface": ("S", range(13)), "elf/cheek": ("S", range(13))}      # 한 방향만 뽑은 것: 방향과 쓸 장. 시치미 떼는 휘파람, 터뜨리는 웃음, 얼굴에 붙은 눈을 닦기, 앉아서 뺨의 눈을 만져 보기
AMBLE = {"hero_bare/amble": [*range(11, 18), *range(7, 11)], "reed/amble": [16, 17, 18, *range(3, 16)]}      # 서쪽으로 느긋하게 걷기(숲길). 두 걸음이 한 바퀴이고, 선 모습에서 이어지게 두 발이 모인 장부터입니다. 여덟 줄 가운데 서쪽 줄만 채웁니다
BALLS = [("snowball", [WIDE["throw"]], 28), ("snowball_big", [WIDE["heave"]], 80), ("snowball_huge", sorted({wide for _, wide in HOIST[1:]}), 144)]      # 날아가며 구르는 여덟 장 [이름, 줄마다의 지름, 칸]
SIDE = {"S": "E", "SE": "E", "E": "E", "NE": "E", "N": "W", "NW": "W", "W": "W", "SW": "W"}
LIT, MID, LOW, RIM = (251, 251, 255), (223, 233, 250), (172, 193, 228), (122, 146, 198)      # 몸에 쌓이는 눈(snow.gdshaderinc)과 같은 빛깔


def ball(wide, turn=0.0, seed=5):
    """눈뭉치 하나. turn 은 굴러간 각도(라디안)이고, 해는 왼쪽 위에 있습니다. 손으로 눌린 자국이 초승달처럼 팬 데입니다."""
    r = wide / 2.0
    y, x = np.mgrid[0:wide, 0:wide] + 0.5 - r
    dice = np.random.default_rng(seed)
    c, s = np.cos(turn), np.sin(turn)
    angle = np.arctan2(y, x)
    edge = r - 0.4 - min(0.9, 0.014 * r) * (1.0 + np.sin(7 * (angle - turn) + 1.0) * np.sin(3 * (angle - turn)))      # 꼭 동그랗지는 않습니다
    far = np.hypot(x, y)
    z = np.sqrt(np.maximum(1.0 - (far / r) ** 2, 0.0))
    at = np.stack([x / r, y / r, z], -1)
    rolled = np.stack([at[..., 0] * c + at[..., 2] * s, at[..., 1], at[..., 2] * c - at[..., 0] * s], -1)
    rough = np.sin(9.0 * rolled[..., 0] + 2.0) * np.sin(8.0 * rolled[..., 1] + 1.0) + np.sin(11.0 * rolled[..., 2] + 5.0 * rolled[..., 0])
    light = at @ np.array([-0.52, -0.60, 0.61]) + 0.055 * rough      # 해는 그대로이고, 울퉁불퉁한 데만 눈뭉치와 함께 구릅니다
    out = np.zeros((wide, wide, 4), np.uint8)
    for on, color in [(light > -9, LOW), (light > 0.10, MID), (light > 0.46, LIT)]:
        out[on, :3] = color
    if wide >= 40:
        spots = dice.normal(size=(90, 3)); spots /= np.linalg.norm(spots, axis=1)[:, None]
        kept = []
        for p in spots:      # 서로 떨어진 자국만
            if all(p @ q < 0.86 for q in kept):
                kept.append(p)
        for p, size in zip(kept, dice.uniform(0.09, 0.19, len(kept))):
            q = np.array([p[0] * c - p[2] * s, p[1], p[0] * s + p[2] * c])      # 자국은 눈뭉치와 함께 구르고 해는 그대로입니다
            if q[2] < 0.12:
                continue
            near = np.arccos(np.clip(at @ q, -1, 1))
            shift = np.arccos(np.clip(at @ ((q + np.array([-0.060, -0.070, 0.0])) / np.linalg.norm(q + np.array([-0.060, -0.070, 0.0]))), -1, 1))
            dent = (near < size) & (shift >= size)
            out[dent & (light > 0.46), :3] = MID
            out[dent & (light <= 0.46), :3] = LOW if size > 0.13 else MID
    else:
        for k in range(3):      # 작은 것은 점 두셋이면 됩니다
            way = turn + k * 2.1 + 0.6
            px, py = np.cos(way) * r * 0.45, np.sin(way) * r * 0.45
            dent = (np.abs(x - px) < 1.6) & (np.abs(y - py) < 1.0)
            out[dent & (light > 0.46), :3] = MID
    out[far > edge - (1.1 if wide < 40 else 1.5), :3] = RIM
    out[far <= edge, 3] = 255
    out[far > edge] = 0
    return out


def snowy(a, who):
    """손에 든 눈뭉치의 점들. 주인공은 흰빛과 푸른빛, 리드와 에일라는 분홍입니다."""
    on = a[..., 3] > 0
    c = a[..., :3].astype(float); r, g, b = c[..., 0], c[..., 1], c[..., 2]
    top, low = c.max(-1), c.min(-1)
    if who != "hero":
        return on & (r > 90) & (b > 70) & (g < 0.5 * np.minimum(r, b))
    snow = on & (((top > 205) & ((top - low) < 0.15 * top)) | ((b >= r + 18) & (b >= g) & (b > 92)))
    spots, count = ndimage.label(snow, np.ones((3, 3)))      # 눈의 흰자, 이, 머리카락의 윤기는 몸에 둘러싸인 작은 점입니다. 눈뭉치는 크거나 바깥에 닿아 있습니다
    air = ndimage.binary_dilation(~on, np.ones((3, 3)))
    for i in range(1, count + 1):
        one = spots == i
        if one.sum() < 60 and (one & air).sum() < 0.3 * one.sum():
            snow &= ~one
    return snow


def circle(mask, low, high):
    """[가로, 세로, 반지름]. 손에 가려진 쪽은 빼고, 둥근 테두리에 가장 많이 얹히는 원을 찾습니다. 반지름은 low 와 high 사이입니다."""
    rim = mask & ~ndimage.binary_erosion(mask)
    ys, xs = np.nonzero(rim)
    if len(xs) < 8:
        ys, xs = np.nonzero(mask)
        return [xs.mean(), ys.mean(), max(np.ptp(xs), np.ptp(ys)) / 2.0 + 0.5]
    dice, best, top = np.random.default_rng(1), None, -1.0
    span = max(np.ptp(xs), np.ptp(ys)) + 1.0
    for _ in range(900):
        i, j, k = dice.choice(len(xs), 3, replace=False)
        m = np.array([[xs[j] - xs[i], ys[j] - ys[i]], [xs[k] - xs[i], ys[k] - ys[i]]], float)
        if abs(np.linalg.det(m)) < 4.0:
            continue
        cx, cy = np.linalg.solve(m, 0.5 * np.array([xs[j] ** 2 + ys[j] ** 2 - xs[i] ** 2 - ys[i] ** 2, xs[k] ** 2 + ys[k] ** 2 - xs[i] ** 2 - ys[i] ** 2]))
        r = np.hypot(xs[i] - cx, ys[i] - cy)
        if r < max(low, span * 0.42) or r > min(high, max(low + 1.0, span * 0.75)):
            continue
        good = (np.abs(np.hypot(xs - cx, ys - cy) - r) < 0.9).sum() - 2.0 * (np.hypot(xs - cx, ys - cy) > r + 1.5).sum()
        if good > top:
            best, top = [cx, cy, r + 0.5], good
    if best:
        return best
    r = min(high, max(low, high * 0.88))      # 꼬리를 끄는 공: 같은 크기의 동그라미가 가장 꽉 차는 자리
    n = int(np.ceil(r)) * 2 + 1
    disc = np.hypot(*(np.mgrid[0:n, 0:n] - n // 2)) <= r
    full = ndimage.convolve(np.where(mask, 1.0, -0.6), disc.astype(float), mode="constant", cval=-0.6)
    cy, cx = np.unravel_index(full.argmax(), full.shape)
    return [float(cx), float(cy), r]


def skin(a, box):
    """분홍 공에 물들어 주황이 된 살갗을 그 밝기의 살빛으로 되돌립니다."""
    part = a[box[1]:box[3], box[0]:box[2]]
    c = part[..., :3].astype(float); top, low = c.max(-1), c.min(-1)
    stained = (part[..., 3] > 0) & (c[..., 0] == top) & (top - low > 0.42 * top) & (top > 130) & (c[..., 1] - c[..., 2] < 0.55 * (top - low))
    for level, color in [(0, (150, 122, 115)), (150, (195, 171, 158)), (185, (223, 196, 178)), (225, (248, 224, 197))]:
        part[stained & (top > level), :3] = color


def wipe(a, who, wide, told=None):
    """눈뭉치를 지운 그림, 쥐고 있었으면 그 자리, 지운 자리. wide 는 쥔 눈뭉치의 지름(쥐지 않았으면 0), told 는 몸에 가려 찾을 수 없어 손으로 적은 자리입니다."""
    was = a[..., 3] > 0
    a = a.copy()
    snow = snowy(a, who)
    spots, count = ndimage.label(snow, np.ones((3, 3)))
    sizes = ndimage.sum_labels(np.ones_like(spots), spots, range(1, count + 1)) if count else np.zeros(0)
    y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    c = a[..., :3].astype(int)
    spot, gone = None, snow
    if wide:
        parts, count = ndimage.label(was & ~snow, np.ones((3, 3)))
        weight = ndimage.sum_labels(np.ones_like(parts), parts, range(1, count + 1))
        body = ndimage.binary_dilation(np.isin(parts, np.nonzero(weight > 0.3 * weight.max())[0] + 1), iterations=3)
        near = [i for i in np.argsort(-sizes) + 1 if sizes[i - 1] >= 24 and (body & (spots == i)).any()]      # 손을 떠나 혼자 떠 있는 것은 쥔 것이 아닙니다
        if near:
            one = spots == near[0]
            for i in near[1:]:      # 손가락에 갈라진 조각
                if np.hypot(*(np.array(ndimage.center_of_mass(spots == i)) - ndimage.center_of_mass(one))) < np.sqrt(sizes[near[0] - 1]) * 0.9:
                    one |= spots == i
            spot = told or circle(one, wide * 0.27, wide * (0.58 if wide > 40 else 0.7))
            far = np.hypot(x - spot[0], y - spot[1])
            shine = was & (c.min(-1) > 200) & (far < spot[2] * (0.7 if who == "elf" else 0.95))      # 공의 반짝이는 점
            gone = snow | shine & ndimage.binary_dilation(snow, iterations=3)
    dark = was & (c.max(-1) < 74) | was & (c[..., 2] > c[..., 0] + 20)
    edge = ndimage.binary_dilation(gone, np.ones((3, 3)), iterations=2) & dark      # 공의 테두리. 손가락의 테두리는 남깁니다
    edge &= (np.hypot(x - spot[0], y - spot[1]) > spot[2] - 1.2) if spot else ~ndimage.binary_dilation(was & ~gone & ~dark)
    edge &= ndimage.binary_dilation(~was, np.ones((3, 3)), iterations=2)
    if spot:      # 공이 드리운 두꺼운 그늘. 몸의 테두리는 살과 옷에서 두 점 안에 있습니다
        edge |= dark & (ndimage.distance_transform_edt(~(was & ~gone & ~dark)) > 2.3) & (np.hypot(x - spot[0], y - spot[1]) < spot[2] + 5) & ndimage.binary_dilation(gone | edge, np.ones((3, 3)), iterations=5)
    a[gone | edge] = 0
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
    a[np.isin(labels, np.nonzero(sizes < 0.045 * sizes.max())[0] + 1)] = 0      # 튀는 알갱이와 남은 테두리
    return a, spot, was & (a[..., 3] == 0)


def patch(out, body, gone):
    """지운 자리 가운데 눈뭉치가 덮지 못했고 몸에 둘러싸인 점은 가까운 몸의 빛깔로 메웁니다."""
    hole = gone & (out[..., 3] == 0)
    if not hole.any():
        return
    open_air, _ = ndimage.label(out[..., 3] == 0)
    outside = open_air == open_air[0, 0]
    hole &= ~outside
    if hole.any():
        at = ndimage.distance_transform_edt(body[..., 3] == 0, return_distances=False, return_indices=True)
        out[hole] = body[at[0][hole], at[1][hole]]


def rinse(out):
    """공의 자홍색이 테두리에 밴 점을, 밝기는 그대로 두고 가까운 몸의 빛깔로 바꿉니다."""
    c = out[..., :3].astype(int)
    pink = (out[..., 3] > 0) & (c[..., 0] - c[..., 1] > 26) & (c[..., 2] - c[..., 1] > 8) & (c[..., 2] > c[..., 0] * 0.42)
    clean = (out[..., 3] > 0) & ~pink & ~(c.min(-1) > 150)      # 눈뭉치의 흰빛은 빌리지 않습니다
    if not pink.any():
        return
    at = ndimage.distance_transform_edt(~clean, return_distances=False, return_indices=True)
    near = c[at[0][pink], at[1][pink]]
    bright = c[pink] @ [0.30, 0.59, 0.11] / np.maximum(near @ [0.30, 0.59, 0.11], 1.0)
    out[pink, :3] = np.clip(near * np.clip(bright, 0.35, 1.25)[:, None], 0, 255).astype(np.uint8)


def page(who, act, way, column, one, side=0, grown=0):
    """[칸 하나의 그림, 쥔 눈뭉치의 자리(발에서 잰 가로, 세로, 지름)]. side 는 칸의 크기, grown 은 눈뭉치의 지름을 바꿀 때만 적습니다. 커진 만큼 손 위로 솟습니다."""
    side = side or CELL[act]
    a = np.array(Image.open(ART / f"raw/{who}_{act}_{way.lower()}/frame_{one:03d}.png").convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    for box in STAINED.get((who, act, way, one), []):
        skin(a, box)
    a, spot, gone = wipe(a, who, WIDE[act] if column in HELD[act] and (act, way) != ("pack", "N") else 0, HIDDEN.get((who, act, way, one)))      # 등 뒤에서는 뭉치는 눈이 보이지 않습니다
    moved = LATE[f"{who}_{act}_{way.lower()}"] if f"{who}_{act}_{way.lower()}" in LATE else SHIFT[act]
    at = [(side - 256) // 2 - moved[2], (side - 256) // 2 - moved[3]]
    def set_down(small):
        big = Image.new("RGBA", (side, side)); big.alpha_composite(Image.fromarray(small), tuple(at)); return np.array(big)
    def close(big):      # 받은 그림의 끝에 닿아 잘린 손끝에 테두리를 두릅니다
        for edge, past in [(at[0], at[0] - 1), (at[0] + a.shape[1] - 1, at[0] + a.shape[1])]:
            big[:, past][(big[:, edge, 3] > 0) & (big[:, past, 3] == 0)] = (24, 15, 16, 255)
    out, held = Image.new("RGBA", (side, side)), None
    if spot:
        wide = max(WIDE[act], int(np.ceil(spot[2] * 2.0 + 1.0)))
        x, y = spot[0] + at[0] + 0.5, spot[1] + at[1] + 0.5
        if grown:
            y -= (grown - wide) * 0.46
            wide = grown
        out.alpha_composite(Image.fromarray(ball(wide)), (max(0, round(x - wide / 2)), max(0, round(y - wide / 2))))
        held = [round(x - side / 2), round(y - (200 + (side - 256) // 2)), wide]
    body = set_down(a); close(body)
    out.alpha_composite(Image.fromarray(body))
    out = np.array(out)
    mark = np.zeros(a.shape, np.uint8); mark[gone] = 255
    patch(out, body, set_down(mark)[..., 3] > 0)
    rinse(out)
    return Image.fromarray(out), held


BEADS = {7: (6, [(106, 48, 8), (107, 62, 9), (106, 78, 11)]), 8: (10, [(110, 56, 8), (109, 75, 10), (109, 113, 13)]), 9: (10, [(109, 76, 9)]), 10: (11, [(110, 92, 9), (109, 118, 11)])}      # 토비가 닦아 낸 눈이 손 곁에 구슬처럼 이어져 나온 장: (팔꿈치를 빌려 올 장, [가로, 세로, 반지름]...)


def brush_off(a, one, folder):
    """구슬처럼 이어진 눈을 지우고, 가려 있던 팔꿈치는 이웃 장의 것으로 메웁니다. 떨어지는 눈은 게임이 그립니다."""
    lender, beads = BEADS[one]
    spare = np.array(Image.open(folder / f"frame_{lender:03d}.png").convert("RGBA"))
    warm = (spare[..., 3] > 127) & (spare[..., 2].astype(int) <= spare[..., 0].astype(int) + 2)
    y, x = np.mgrid[:a.shape[0], :a.shape[1]]
    gone = np.zeros(a.shape[:2], bool)
    for cx, cy, r in beads:
        gone |= (x - cx) ** 2 + (y - cy) ** 2 <= r * r
    gone &= (a[..., 3] > 0) & ((a[..., 2].astype(int) > a[..., 0].astype(int) + 2) | ndimage.binary_erosion(gone, iterations=2))
    a[gone] = 0
    fill = gone & warm & (y > 64)
    a[fill] = spare[fill]
    holes = ndimage.binary_closing(a[..., 3] > 0, np.ones((3, 3)), iterations=3) & (a[..., 3] == 0) & gone & (y > 58) & (y < 92)      # 그래도 빈 데는 옷의 흰색입니다
    a[holes] = (238, 228, 222, 255)
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)


def plain(who, act, way, one, side):
    """눈뭉치가 없는 장 하나를 칸에 놓습니다. 몸에서 떨어진 작은 점(뽑을 때 따라온 잔상의 부스러기)은 지웁니다."""
    a = np.array(Image.open(ART / f"raw/{who}_{act}_{way.lower()}/frame_{one:03d}.png").convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    if act == "snowface" and one in BEADS:
        brush_off(a, one, ART / f"raw/{who}_{act}_{way.lower()}")
    spots, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    sizes = ndimage.sum_labels(np.ones_like(spots), spots, range(1, count + 1))
    crumbs = np.isin(spots, np.nonzero(sizes < (1.0 if act == "snowface" else 0.02) * sizes.max())[0] + 1)
    if crumbs.any():
        print(f"  {who}/{act} {way} {one}장: 떨어진 점 {crumbs.sum()}개를 지움")
    a[crumbs] = 0
    _, _, dx, dy = LATE[f"{NAMES.get(who, who)}_{act}_{way.lower()}"]
    cell = Image.new("RGBA", (side, side))
    cell.alpha_composite(Image.fromarray(a), ((side - 256) // 2 - dx, (side - 256) // 2 - dy))
    return cell


def fall(who):
    """벌러덩 넘어지기. 방향은 둘뿐이라 여덟 줄에 나눠 씁니다."""
    drawn = {way: [plain(who, "flop", way, one, FLOP) for one in range(1, 9)] for way in FALLEN[who]}
    if "W" not in drawn:
        drawn["W"] = [one.transpose(Image.Transpose.FLIP_LEFT_RIGHT) for one in drawn["E"]]
    sheet = Image.new("RGBA", (FLOP * 8, FLOP * len(ROWS)))
    for j, way in enumerate(ROWS):
        for i, one in enumerate(drawn[SIDE[way]]):
            sheet.paste(one, (i * FLOP, j * FLOP))
    return sheet


def note_hand(name, told):
    """손을 떠나는 자리를 그 인물의 hand.json 에 더해 적습니다."""
    note = OUT / name / "hand.json"
    hand = json.loads(note.read_text()) if note.exists() else {}
    note.write_text(json.dumps(hand | told, ensure_ascii=False) + "\n")


def late(asked):
    """장면을 쓰면서 나중에 뽑은 것들."""
    made = []
    for who in FALLEN:
        if not asked or f"{who}/flop" in asked:
            made.append(fall(who))
            made[-1].save(OUT / NAMES.get(who, who) / "flop.png", optimize=True)
    for name, (way, ones) in ONCE.items():
        if not asked or name in asked:
            who, act = name.split("/")
            made.append(Image.new("RGBA", (256 * len(ones), 256)))
            for i, one in enumerate(ones):
                made[-1].paste(plain(who, act, way, one, 256), (i * 256, 0))
            made[-1].save(OUT / f"{name}.png", optimize=True)
    for name, ones in AMBLE.items():
        if not asked or name in asked:
            made.append(Image.new("RGBA", (256 * len(ones), 256 * len(ROWS))))
            for i, one in enumerate(ones):
                made[-1].paste(plain(*name.split("/"), "W", one, 256), (i * 256, ROWS.index("W") * 256))
            made[-1].save(OUT / f"{name}.png", optimize=True)
    for who, way in (("hero", "E"), ("elf", "W")):
        if not asked or f"{who}/hoist" in asked:
            made.append(Image.new("RGBA", (TOWER * len(HOIST), TOWER)))
            for i, (column, wide) in enumerate(HOIST):
                made[-1].paste(page(who, "heave", way, column, PICK[f"{who}/heave"][way][column], TOWER, wide)[0], (i * TOWER, 0))
            made[-1].save(OUT / NAMES[who] / "hoist.png", optimize=True)
    if not asked or "priest/heave" in asked:
        side, sheet, held = CELL["heave"], Image.new("RGBA", (CELL["heave"] * 8, CELL["heave"] * len(ROWS))), {}
        for i, one in enumerate(PICK["priest/heave"]["W"]):
            cell, spot = page("priest", "heave", "W", i, one)
            for j, way in enumerate(ROWS):
                turned = cell if SIDE[way] == "W" else cell.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                sheet.paste(turned, (i * side, j * side))
                if i == max(HELD["heave"]):
                    held[way] = [spot[0] if SIDE[way] == "W" else -spot[0], spot[1]]
        sheet.save(OUT / "priest/heave.png", optimize=True)
        note_hand("priest", {"heave": held})
        made.append(sheet)
    return made


def shards(many=8, cell=(36, 28)):
    """부서진 눈사람에서 튀어 나간 조각을 큰 것부터 한 줄로."""
    a = np.array(Image.open(ART.parent / "snow/kit/lump_burst.png").convert("RGBA"))
    a[a[..., 3] < 128] = 0
    marks, _ = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    order = np.argsort(-np.bincount(marks.ravel())[1:])[1:many + 1] + 1      # 가장 큰 것은 바닥에 남은 더미입니다
    sheet = Image.new("RGBA", (cell[0] * many, cell[1]))
    for i, mark in enumerate(order):
        box = ndimage.find_objects(marks)[mark - 1]
        one = Image.fromarray(np.where((marks == mark)[box][..., None], a[box], 0).astype(np.uint8))
        sheet.alpha_composite(one, (i * cell[0] + (cell[0] - one.width) // 2, (cell[1] - one.height) // 2))
    return sheet


def main():
    look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
    asked = [a for a in sys.argv[1:] if "/" in a and a != look]
    strips = []
    for who, name in NAMES.items():
        note = OUT / name / "hand.json"
        hand = json.loads(note.read_text()) if note.exists() else {}
        for act in CELL:
            if asked and f"{who}/{act}" not in asked:
                continue
            side, last = CELL[act], max(HELD[act])
            sheet = Image.new("RGBA", (side * 8, side * len(ROWS)))
            hand[act] = {}
            for j, way in enumerate(ROWS):
                told = []
                for i, one in enumerate(PICK.get(f"{who}/{act}", {}).get(way, range(1, 9))):
                    cell, held = page(who, act, way, i, one)
                    sheet.paste(cell, (i * side, j * side))
                    told.append("-" if held is None else str(held[2]))
                    if i == last and act != "pack":
                        hand[act][way] = held[:2]      # 손을 떠나기 바로 앞에 눈뭉치가 있는 자리. 발에서 잰 값입니다
                print(f"{who}/{act} {way:2} 눈뭉치의 지름 {' '.join(told)}")
            if act == "pack":
                del hand[act]
            sheet.save(OUT / name / f"{act}.png", optimize=True)
            strips.append(sheet)
        note.write_text(json.dumps(hand, ensure_ascii=False) + "\n")
    strips += late(asked)
    if not asked or "props/snow_shards" in asked:
        shards().save(PROPS / "snow_shards.png", optimize=True)
    for name, wides, side in BALLS:
        if not asked or f"props/{name}" in asked:
            sheet = Image.new("RGBA", (side * 8, side * len(wides)))
            for j, wide in enumerate(wides):
                for i in range(8):
                    sheet.alpha_composite(Image.fromarray(ball(wide, i * np.pi / 4)), (i * side + (side - wide) // 2, j * side + (side - wide) // 2))
            sheet.save(PROPS / f"{name}.png", optimize=True)
            strips.append(sheet)
    if look:
        wide = max(s.width for s in strips)
        out = Image.new("RGBA", (wide, sum(s.height for s in strips)), (126, 146, 178, 255))
        y = 0
        for s in strips:
            out.alpha_composite(s, (0, y)); y += s.height
        out.convert("RGB").save(look)


if __name__ == "__main__":
    main()
