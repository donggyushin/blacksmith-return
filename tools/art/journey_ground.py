"""여정의 맵(나루터까지 가는 길, 나루터)의 땅을 3D 높이로 만들어 게임과 같은 각도로 그립니다. 산속 맵(terrain.py)과 같은 방법입니다.

맵 하나는 표를 적은 파이썬 모듈 하나입니다(frontier.py 를 보기로 씁니다). 그 파일의 끝에서 run(표) 를 부르면
    <표>.py <재료 폴더> <내보낼 폴더>          땅의 그림, 걸을 자리, 물, 맵 json 을 씁니다(약 1분)
    <표>.py x y --plan <그림>                  땅의 모양과 걸을 자리만 작은 그림으로 봅니다(몇 초). 자리나 길을 고치면 이것부터 봅니다
    <표>.py <재료 폴더> --seen                 땅은 두고, 눈에 보이는 것의 지도(seen/<이름>.png)만 다시 씁니다(1~7분). 보이지 않는 벽을 찾는 hems.py 가 읽습니다. 땅을 그리면 저절로 함께 써집니다

표에 적는 것: NAME, W, H(화면의 크기), VH(땅의 앞뒤. H 에 가장 높은 땅의 높이와 100 을 더한 값 이상), SPOTS, REACH(걸어서 닿는지 볼 자리의 이름들), TERRACES, SKY, RAMPS, TRAILS,
CREEKS, LAKES, FORDS, FALLS, LANDMARKS, sunny(land), place(x, y, 햇살), DATA(맵 json 에 그대로 들어갈 것). 없어도 되는 것: STONES, BAKED, PRINTS, GROWTH, ALWAYS, SEEN(연출의 카메라가 가서 더 그려 둘 곳 [(왼쪽, 위, 오른쪽, 아래), ...]. 다섯째 값은 심는 차례이고 없으면 0. SIGHTS),
ALSO(같은 땅을 쓰는 다른 맵: {이름: DATA 에서 바꿀 것}. 값이 None 인 칸은 뺍니다. trade 는 그 맵에서만 다른 물건으로 바꿀 것 {이름: 바꿀 이름, 치우려면 None}),
PROPS(journey_props.py 에 없는 물건의 표. village_props.py 를 보기로 씁니다), PATCHES(풀과 흙길 말고 다른 무늬를 깔 자리: {재료의 이름: [[(x, 화면 y), ...], ...]}. 높은 땅이면 점의 셋째 값에 높이를 적습니다),
BLOCKS(걷지 못하는 자리의 다각형. 화면의 자리), DECKS(물 위에서도 걷는 자리 [왼쪽, 위, 오른쪽, 아래]. 화면의 자리), BAKED(땅과 한 몸으로 굽는 그림 [(이름, x, 아래 끝의 y), ...]. 돌계단이나 다리. 그 위로는 물결이 흐르지 않습니다), BANK(물가에 놓을 것: [(이름들, 놓는 간격 px, 나올 확률), ...]), DIP(물가가 꺼진 깊이와 그만큼 비스듬히 내려가는 너비. 없으면 (26, 34)),
TERRACES 의 높이에는 수 대신 땅을 받아 자리마다의 높이를 돌려주는 함수를 적을 수도 있습니다(기울어진 산등성이. kiln.py 의 slope).
HEDGE(걸을 자리의 가장자리를 따라 놓을 것: [(이름들, 간격, 확률, 가려도 되는 정도), ...]. 풀밭 한가운데에 보이지 않는 벽이 생기지 않게 합니다),
MOUNDS(완만하게 솟은 둔덕: [(x, v, 가로 반지름, 세로 반지름, 높이), ...]. 걷는 데는 아무 상관이 없고 땅이 너울져 보이게 합니다), finish(land, image, at, spots, shade, grown)(띠를 다 그린 뒤 빛깔을 손봄. grown 은 풀이 난 자리),
 TRAILS 의 넷째 값(흙길의 너비 절반. 없으면 80), FALLS 의 다섯째 값(꼭대기가 이 높이보다 높은 절벽에만 흐르는 폭포. 앞에 있는 낮은 땅의 뒤로 떨어져 물보라가 없습니다),
 SEAL(True 이면 물건 사이의 틈이 빠듯한 구석을 걸을 자리에서 뺍니다. seal 이 어디를 뺐는지 적어 줍니다. 물건의 표 props.json 을 먼저 만들어 두어야 합니다),
sow(image, garden)(물건을 굽기 전에 땅에 아주 작은 것을 흩뿌림), WIND(True 이면 풀이 난 자리를 <이름>_turf.png 로 함께 씁니다. 바람이 지나가는 결은 게임의 assets/shaders/meadow.gdshader),
 RAMPS 의 종류 "grass"(비탈길 곁의 가파른 옆면을 메우는 풀로 덮인 둔치. 낮은 자리를 돋우기만 하고 길은 나지 않습니다. 비탈길보다 먼저 적습니다),
 FLOW(True 이면 물길이 옆으로 흐르는 데를 물의 그림에 적어, 물살도 옆으로 흐르게 합니다),
땅의 빛깔이 전혀 다른 맵이 갈아 끼우는 것(red_forest.py 를 보기로 씁니다. 모두 (land, at, spots, sy, x, ...) 를 받아 띠 하나의 색을 돌려줍니다): turf(풀밭 대신 깔 바닥), dirt(흙길), pool(물낯. 끝에 물의 깊이 deep 과 빛 tone 을 더 받음). 이 밖에 pave(이름, sy, x)(PATCHES 의 무늬를 까는 방법), rock(바위의 색)(절벽의 빛깔을 바꿈).
 cover(land, image, 줄, spots, shade)(풀과 길과 절벽을 다 그린 뒤에 통째로 덮는 것. 눈: snow_cover.py), HANG(절벽 위에서 늘어지는 풀: (재료의 이름, 빛깔의 배수)), HAZE(절벽 너머로 떨어지며 잠기는 빛깔), BLANK(카메라가 가지 않아 비워 둔 데의 빛깔), ROUGH(land)(절벽과 벼랑의 가장자리가 들쭉날쭉한 정도. 1 이 보통), WET(False 이면 물의 그림을 비워 물결이 흐르지 않음), still(land)(물 가운데 얼어 있어 물결이 흐르지 않는 자리. frost_field.py), export(land, garden, image, out)(그 맵만의 그림을 더 내보냄).
재료 폴더는 "가:나" 처럼 여럿을 적을 수 있고, 앞에 적은 폴더의 그림을 먼저 씁니다. 아직 그려지지 않은 물건은 PROPS 에 적은 크기의 네모로 놓입니다.
절벽 너머는 비워 둡니다(투명). 게임이 그 뒤에 멀리 내려다보이는 계곡을 그립니다(scripts/world/vista.gd, tools/art/valley.py).
눈에 띄는 물건은 LANDMARKS 에 손으로 놓고, 나무·꽃·바위는 GROWTH 의 표대로 흩뿌립니다. 사람이 뒤로 지나갈 수 있는 것은 게임의 물건(props)이 되고,
나머지는 땅의 그림에 함께 굽습니다. 맵 json 은 손으로 고치지 않습니다.

좌표: x 는 맵의 가로, v 는 땅의 앞뒤, L 은 높이(화면에서 올라가는 px). (x, v) 는 화면의 (x, v - L) 에 보입니다.
"""
import json
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import journey_props

VOID = -430.0                                        # 절벽 너머로 떨어지는 곳의 높이
WATER = -40.0
# 둘레의 땅을 물들이는 것: 이름: (가로 반지름, 더하는 빛)
GLOW = {"shroom_teal_big": (330, (0.42, 0.24, 0.02)), "shroom_coral_big": (310, (0.42, 0.24, 0.02)), "shroom_teal_mid": (170, (0.34, 0.20, 0.02)), "shroom_coral_mid": (160, (0.34, 0.20, 0.02)), "crystal_b": (130, (0.02, 0.16, 0.34)), "pedestal": (90, (0.02, 0.14, 0.28))}
# 흩뿌리는 것: (이름들, 한 칸의 px, 나올 확률, 흙길에서 떨어질 거리, 길과 싸움터를 가려도 되는 정도, 자라는 곳). 자라는 곳은 숲 "forest", 풀밭 "meadow", 하늘 절벽 "cliff"
GROWTH = [
    (["pine_a", "pine_b", "pine_a", "oak_a"], 230, 0.95, 330, 0.02, "forest"), (["pine_b", "pine_c", "oak_b"], 170, 0.75, 220, 0.03, "forest"), (["shroom_teal_mid", "shroom_coral_mid"], 330, 0.75, 150, 0.06, "forest"),
    (["oak_a", "oak_b"], 420, 0.55, 260, 0.03, "meadow"), (["pine_a", "pine_b", "oak_a"], 210, 0.95, 620, 0.02, "meadow"), (["cherry"], 460, 0.35, 230, 0.05, "cliff"), (["pine_c", "pine_d", "pine_b"], 210, 0.55, 210, 0.04, "cliff"),
    (["rock_a", "rock_b", "rock_d", "rock_d"], 300, 0.55, 70, 0.3, "forest meadow cliff"), (["crystal_b"], 560, 0.40, 80, 0.3, "forest cliff"),
    (["shroom_small_a", "shroom_small_b", "shroom_small_c"], 165, 0.60, 34, 1, "forest"), (["bush_a", "bush_b"], 180, 0.45, 60, 0.5, "forest meadow cliff"), (["fern_a", "fern_b", "fern_a"], 112, 0.62, 26, 1, "forest"),
    (["flower_blue_a", "flower_blue_b", "flower_lavender_a", "flower_white_a"], 128, 0.42, 14, 1, "forest"),
]
BLOOM = [("flower_pink_a", "flower_pink_b"), ("flower_white_a", "flower_white_a"), ("flower_lavender_a", "flower_lavender_b"), ("flower_yellow_a", "flower_yellow_a"), ("flower_blue_a", "flower_blue_b")]


# 카메라에 들어올 수 있는 거리: 걸을 자리에서 (가로, 세로) 이만큼까지 그리고, 그 밖은 비워 파일을 줄입니다. 화면의 반과 주인공을 비켜 보는 만큼(가로 26, 위로 76)을 더한 값 이상이어야 합니다(scripts/world/fight.gd 의 ROAM. 마지막 둘레면 16:10 화면에서 0.667 까지 물러날 수 있습니다).
# 카메라를 물러나게 하면서 뒤의 둘레를 더했습니다. 한꺼번에 넓히면 이미 있던 나무와 꽃까지 모두 자리가 바뀌므로, 적힌 차례대로 따로 심습니다
SIGHTS = [(720, 480), (848, 592), (992, 688)]


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def noise(x, y, scale, seed):
    """맵 전체에서 이어지는 얼룩. 어느 조각을 어떤 촘촘함으로 읽어도 같은 자리에서 같은 값입니다. 평균 0, 표준편차 1 쯤."""
    small = np.random.default_rng(seed).standard_normal((int(5200 / scale) + 6, int(7200 / scale) + 6)).astype(np.float32)
    return cv2.remap(small, (x / scale + 2).astype(np.float32), (y / scale + 2).astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT) / 0.74


class View:
    """화면의 점마다 보이는 땅. 앞(남쪽)에서부터 가려진 곳을 뺍니다. L 은 (v, x) 의 높이, q 는 한 칸의 px."""

    def __init__(self, L, sky, q, H):
        self.q = q
        h, w = H // q, L.shape[1]
        top = np.arange(L.shape[0], dtype=np.float32)[:, None] - L / q
        seen = np.minimum.accumulate(top[::-1], axis=0)[::-1]
        pick = np.empty((h, w), np.int32)
        rows = np.arange(h) + 0.5
        for c in range(w):
            pick[:, c] = np.searchsorted(seen[:, c], rows, side="right") - 1
        none = pick < 0
        self.pick = np.clip(pick, 0, L.shape[0] - 1)
        self.cols = np.broadcast_to(np.arange(w), (h, w))
        self.lift = ((self.pick - np.arange(h)[:, None]) * q).astype(np.float32)
        steep = np.maximum(self.shift(L, -4) - self.shift(L, 4), 0)
        wall = (self.at(L) - self.lift > 4.0) | (self.at(steep) > 11.0)
        self.ledge = np.maximum.reduce([self.at(self.shift(L, -k)) for k in (16, 34, 52)])      # 절벽의 맨 위와 발치의 높이
        self.foot = np.minimum.reduce([self.at(self.shift(L, k)) for k in (18, 36, 54)])
        wall &= self.ledge - self.foot > 11
        # 동쪽이나 서쪽을 보는 절벽은 옆면이 몇 px 만 보입니다. 풀이 아니라 바위로 그립니다(east 는 해를 등진 면)
        slope = self.shift(L, 0, -4) - self.shift(L, 0, 4)
        side = (np.abs(self.at(slope)) > 26) & ~wall | (self.lift < -60) & ~wall
        self.side, self.east = side, self.at(slope) > 0
        self.wall = wall | side
        self.open = none | self.at(sky) & ~self.wall | (self.lift < VOID + 6)          # 비어 있는 곳(하늘이 보임)
        self.brim = none & (L[0] > WATER - 30)         # 맵의 북쪽 끝에서 땅이 조금 낮아 그 너머가 보이는 몇 줄. 비워 두지 않고 같은 땅이 이어진 것으로 칠합니다
        self.steep = steep

    def at(self, a):
        return a[self.pick, self.cols]

    def shift(self, a, dv, dx=0):
        """a 를 (v+dv, x+dx) 자리의 값으로 읽습니다. 밖은 가장자리 값."""
        h, w = a.shape
        return a[np.clip(np.arange(h) + round(dv / self.q), 0, h - 1)][:, np.clip(np.arange(w) + round(dx / self.q), 0, w - 1)]


class Land:
    """땅의 모양. q px 마다 한 점으로 셉니다. m 은 맵의 표(frontier.py 처럼 이름을 적은 모듈)입니다."""

    def __init__(self, m, q):
        self.m, self.q = m, q
        self.X, self.V = np.meshgrid(np.arange(0, m.W, q, dtype=np.float32), np.arange(0, m.VH, q, dtype=np.float32))
        self.build()

    def noise(self, scale, seed):
        return noise(self.X, self.V, scale, seed)

    def blur(self, a, px):
        return cv2.GaussianBlur(a, (0, 0), px / self.q)

    def inside(self, points):
        """다각형 안쪽으로 양수인 거리(px)."""
        mask = np.zeros(self.X.shape, np.uint8)
        cv2.fillPoly(mask, [np.round(np.array(points, np.float32) / self.q).astype(np.int32)], 1)
        return (cv2.distanceTransform(mask, cv2.DIST_L2, 5) - cv2.distanceTransform(1 - mask, cv2.DIST_L2, 5)) * self.q

    def within(self, shapes):
        """여러 다각형(화면의 자리)의 안쪽으로 양수인 거리."""
        mask = np.zeros(self.X.shape, np.uint8)
        for shape in shapes:
            cv2.fillPoly(mask, [np.round(np.array([(p[0], p[1] + (p[2] if len(p) > 2 else 0)) for p in shape], np.float32) / self.q).astype(np.int32)], 1)
        return ((cv2.distanceTransform(mask, cv2.DIST_L2, 5) - cv2.distanceTransform(1 - mask, cv2.DIST_L2, 5)) * self.q).astype(np.float32)

    def along(self, points):
        """꺾은선까지의 거리와, 가장 가까운 자리의 높이(점의 셋째 값)."""
        best, value = np.full(self.X.shape, 1e9, np.float32), np.zeros(self.X.shape, np.float32)
        for a, b in zip(points, points[1:]):
            dx, dv = b[0] - a[0], b[1] - a[1]
            t = np.clip(((self.X - a[0]) * dx + (self.V - a[1]) * dv) / (dx * dx + dv * dv + 1e-6), 0, 1)
            d = np.hypot(self.X - a[0] - t * dx, self.V - a[1] - t * dv)
            near = d < best
            best = np.where(near, d, best)
            if len(a) > 2:
                value = np.where(near, a[2] + (b[2] - a[2]) * t, value)
        return best, value

    def build(self):
        X, V, m = self.X, self.V, self.m
        rough = self.blur(24 * self.noise(130, 1) + 11 * self.noise(46, 2) + 2.5 * self.noise(16, 3), 3)
        if hasattr(m, "ROUGH"):
            rough = rough * m.ROUGH(self)
        L = np.full(X.shape, 0.0, np.float32)
        sky = self.inside(m.SKY) + rough
        L = np.where(sky > 0, VOID, L)
        for level, edge in m.TERRACES:
            level = level(self) if callable(level) else level
            d = self.inside(edge) + rough
            up = smooth(d, -5, 7)
            slope = np.where(L >= 0, level * 0.16 * smooth(d, -46, -4), L)      # 땅 위의 절벽은 밑이 조금 비스듬합니다
            L = np.maximum(np.maximum(L, slope), np.minimum(L, 0) * (1 - up) + level * up)
        self.sky = L < VOID * 0.5
        spot = {k: (x, y + lift, lift, rx, rv) for k, (x, y, lift, rx, rv) in m.SPOTS.items()}
        flat = L.copy()
        for x, v, rx, rv, tall in getattr(m, "MOUNDS", []):
            near = np.hypot((X - x) / rx, (V - v) / rv)
            L = L + np.where(self.sky, 0, tall * (1 - smooth(near, 0, 1)))
        trail = np.full(X.shape, -1e9, np.float32)         # 길의 한가운데로 갈수록 큰 값(px)
        for x, v, _, rx, rv in spot.values():
            trail = np.maximum(trail, (1 - np.hypot((X - x) / rx, (V - v) / rv)) * min(rx, rv) * 1.15 - 22)

        road = np.full(X.shape, -1e9, np.float32)          # 흙이 드러난 길. 걸을 자리보다 좁습니다

        def place(p):
            return spot[p][:2] if isinstance(p, str) else (p[0], p[1] + p[2])
        for a, b, bend, *half in m.TRAILS:
            tall = [spot[p][2] if isinstance(p, str) else p[2] for p in (a, b)]
            a, b = place(a), place(b)
            d, _ = self.along([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + bend), b])
            d = np.where((flat < min(tall) - 40) | (flat > max(tall) + 40), 1e9, d)      # 위층이나 아래층의 땅에 길이 비쳐 그려지지 않게 합니다
            trail, road = np.maximum(trail, 84 - d), np.maximum(road, (half[0] if half else 80) - d)
        bumps = 7 * self.noise(150, 5) + 5 * self.noise(52, 6) + 2.0 * self.noise(20, 7)
        calm = smooth(trail, -30, 30)
        L = np.where(self.sky, L, L + bumps * (1 - 0.72 * calm) - 5 * calm)
        self.steps = np.zeros(X.shape, bool)
        for kind, width, points in m.RAMPS:
            d, target = self.along(points)
            if kind == "grass":                            # 풀로 덮인 둔치: 낮은 자리를 돋우기만 하고 길은 내지 않습니다
                L = np.where(self.sky, L, L + np.maximum(target + bumps * 0.6 - L, 0) * (1 - smooth(d + 7 * self.noise(30, 8), width * 0.25, width * 0.5 + 40)))
                continue
            wide = d + 7 * self.noise(30, 8)
            mix = 1 - smooth(wide, width * 0.5 - 6, width * 0.5 + (9 if kind != "dirt" else 40))
            if kind == "stone":
                mix = np.where(V > points[0][1] + 2, 0, mix)
            near = smooth(np.minimum(np.hypot(X - points[0][0], V - points[0][1]), np.hypot(X - points[-1][0], V - points[-1][1])), 0, 60)
            target = target + (bumps * 0.2 if kind == "dirt" else 0) * near
            L = L * (1 - mix) + target * mix
            self.steps |= (d < 62) & (kind != "dirt") & (V <= points[0][1] + 2)
            trail, road = np.maximum(trail, width * 0.5 - 12 - d), np.maximum(road, width * 0.5 - 26 - d)
        # 물: 물길은 둘레보다 조금 낮게 파고, 물낯은 땅의 높이를 따라 내려갑니다
        self.water = np.full(X.shape, 1e3, np.float32)     # 물가까지의 거리. 물속이 음수
        ripple = 9 * self.noise(58, 9) + 3 * self.noise(16, 10)
        for half, points in m.CREEKS:
            d, _ = self.along(points)
            self.carve(L, d + ripple - half)
        for one in m.LAKES:                                # 여러 타원을 [ ] 로 묶어 적으면 이어진 못 하나로 한 번만 팝니다
            self.carve(L, np.minimum.reduce([(np.hypot((X - x) / rx, (V - v) / rv) - 1) * min(rx, rv) for x, v, rx, rv in (one if isinstance(one, list) else [one])]) + ripple)
        few, label, stats, _ = cv2.connectedComponentsWithStats((self.water >= 0).astype(np.uint8))
        for k in range(1, few):                            # 물 가운데 남은 손톱만 한 땅은 물로 메웁니다
            if stats[k, cv2.CC_STAT_AREA] * self.q ** 2 < 9000:
                self.water[label == k] = -8
        self.wet = self.water < 0
        self.L, self.trail, self.road = L.astype(np.float32), trail.astype(np.float32), road.astype(np.float32)
        self.patch = {name: self.within(shapes) for name, shapes in getattr(m, "PATCHES", {}).items()}      # 다른 무늬를 깐 자리의 안쪽으로 양수인 거리
        self.sunny = m.sunny(self).astype(np.float32)      # 1 은 햇살 받은 풀밭, 0 은 버섯의 숲
        self.ford = np.minimum.reduce([np.full(X.shape, 1e9, np.float32)] + [np.hypot((X - x) / 1.5, V - v) for x, v in m.FORDS])
        self.view = View(self.L, self.sky, self.q, m.H)
        self.turf = np.zeros((m.H, m.W), np.uint8) if getattr(m, "WIND", False) and self.q == 1 else None      # 풀이 난 자리(화면). band 가 채웁니다

    def carve(self, L, d):
        """d 가 0 보다 작은 곳이 물입니다."""
        deep, wide = getattr(self.m, "DIP", (26, 34))      # 물가가 꺼진 깊이와, 그만큼 비스듬히 내려가는 너비
        L[:] = np.where(self.sky, L, L - deep * (1 - smooth(d, -4, wide)))
        self.water = np.minimum(self.water, np.where(self.sky, 1e3, d)).astype(np.float32)

    def walk(self):
        """걸을 자리(화면). 표의 REACH 에 적은 자리에서 이어진 곳만 남깁니다."""
        q, see = self.q, self.view

        def grow(mask, high, wide):
            return cv2.dilate(mask.astype(np.uint8), np.ones((max(high // q, 1), max(wide // q, 1)), np.uint8)).astype(bool)
        free = self.trail > -34
        free &= ~grow(see.steep > 26, 9, 13) | self.steps
        free &= ~grow(self.wet, 13, 19) | (self.ford < 62)
        free &= ~grow(self.sky, 31, 41)
        walk = (see.at(free) & ~see.wall | see.at(self.steps)) & ~see.open
        n = max(25 // q, 1)
        walk = cv2.morphologyEx(walk.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((n, n), np.uint8))
        for x0, y0, x1, y1 in getattr(self.m, "DECKS", []):
            walk[y0 // q:y1 // q, x0 // q:x1 // q] = 1
        for shape in blocks(self.m):
            cv2.fillPoly(walk, [np.round(np.array(shape, np.float32) / q).astype(np.int32)], 0)
        walk = cv2.erode(walk, np.ones((max(9 // q, 1), max(13 // q, 1)), np.uint8))
        _, label = cv2.connectedComponents(walk)
        on = np.zeros(label.shape, bool)
        for name in self.m.REACH:
            x, y = self.m.SPOTS[name][:2]
            on |= label == max(label[y // q, x // q], 1)
        return on.astype(np.uint8)


def blocks(m):
    """걷지 못하는 자리(화면의 다각형). 표의 BLOCKS 와, 밑자리(block)가 적힌 물건들입니다."""
    shapes = list(getattr(m, "BLOCKS", []))
    for name, x, y, flip in m.LANDMARKS:
        shape = getattr(m, "PROPS", {}).get(name, {}).get("block")
        if shape:
            shapes.append([(x - a if flip else x + a, y + b) for a, b in shape])
    return shapes


def plan(m, out):
    """땅의 모양과 걸을 자리만 작은 그림으로 봅니다. 표의 PROPS 에 크기가 적힌 물건은 그림이 차지하는 자리를 네모로 보입니다."""
    from PIL import Image, ImageDraw
    land, W, H = Land(m, 8), m.W, m.H
    see = land.view
    L = see.at(land.L)
    lit = np.clip(1.0 + (see.at(cv2.Sobel(land.blur(land.L, 14), cv2.CV_32F, 1, 0, ksize=3)) / 60), 0.6, 1.4)
    color = np.dstack([110 + L * 0.16, 150 + L * 0.10, 84 + L * 0.05]) * lit[..., None]
    color = np.where(see.wall[..., None], [104, 92, 108], color)
    color = np.where(see.at(land.wet)[..., None], [70, 176, 190], color)
    color = np.where(see.open[..., None], [176, 208, 246], color)
    for name, tint in (("t_wheat", (226, 190, 84)), ("t_garden", (122, 96, 62)), ("t_cobble", (190, 176, 160)), ("t_soot", (88, 66, 62)), ("t_slab", (176, 178, 192))):
        if name in land.patch:
            color = np.where(((see.at(land.patch[name]) > 0) & ~see.wall)[..., None], tint, color)
    color = np.where(((see.at(land.road) > 6) & ~see.wall & ~see.open & ~see.at(land.wet))[..., None], color * 0.5 + np.array([196, 150, 96]) * 0.5, color)
    walk = land.walk()
    color = np.where((walk > 0)[..., None], color * 0.55 + np.array([240, 206, 150]) * 0.45, color)
    image = Image.fromarray(np.clip(color, 0, 255).astype(np.uint8)).resize((W // 4, H // 4), Image.NEAREST)
    pen = ImageDraw.Draw(image, "RGBA")
    for name, x, y, flip in sorted(m.LANDMARKS, key=lambda r: r[2]):
        row = getattr(m, "PROPS", {}).get(name)
        if row and "size" in row:
            w, h = row["size"]
            l, t = (x - w // 2) / 4, (y + row.get("up", 0) - h) / 4
            pen.rectangle((l, t, l + w / 4, t + h / 4), fill=(170, 60, 50, 70), outline=(90, 30, 30, 255))
            if w > 200:
                pen.text((l + 4, t + 3), name, fill=(255, 255, 255))
    for shape in blocks(m):
        pen.polygon([(x / 4, y / 4) for x, y in shape], fill=(40, 20, 30, 120))
    for name, (x, y, *_r) in m.SPOTS.items():
        on = walk[min(y, H - 1) // 8, x // 8]
        pen.text((x / 4 - 14, y / 4 - 5), name, fill=(20, 10, 20) if on else (220, 0, 0))
    pen.rectangle((40, 40, 40 + 320, 40 + 180), outline=(255, 0, 0))
    image.save(out)
    print("걸을 자리", {k: int(walk[min(y, H - 1) // 8, x // 8]) for k, (x, y, *_r) in m.SPOTS.items()}, f"{walk.mean():.3f}")


# --- 그리기 --------------------------------------------------------------------
KIT = []                                             # 재료 폴더들. make 가 채웁니다
OWN, OWN_TABLE = {}, None                            # 맵의 표에 적힌 물건(PROPS)과 그 그림을 만드는 모듈(PROPS_BY). make 가 채웁니다
_sheets = {}


def find(name):
    """재료 그림의 파일. 아직 그려지지 않았으면 None."""
    return next((kit / f"{name}.png" for kit in KIT if (kit / f"{name}.png").exists()), None)


def sheet(name):
    from PIL import Image
    if name not in _sheets:
        if find(name) is None:                         # 아직 없는 무늬는 흙길에 빛깔만 입혀 자리를 표시합니다
            _sheets[name] = np.clip(sheet("t_path") * {"t_cobble": (0.86, 0.90, 1.0), "t_wheat": (1.06, 0.96, 0.42), "t_garden": (0.58, 0.52, 0.44)}.get(name, (0.5, 0.4, 0.4)), 0, 255)
        else:
            _sheets[name] = np.array(Image.open(find(name)).convert("RGB")).astype(np.float32)
    return _sheets[name]


def tile(name, y, x):
    """그림을 뒤집어 이어 깔아 이음매가 보이지 않게 읽습니다."""
    a = sheet(name)
    h, w = a.shape[:2]
    yy, xx = np.mod(y.astype(np.int64), 2 * h), np.mod(x.astype(np.int64), 2 * w)
    return a[np.where(yy < h, yy, 2 * h - 1 - yy), np.where(xx < w, xx, 2 * w - 1 - xx)]


def scatter(name, y, x, seed, size=230):
    """그림에서 여러 조각을 떼어 울퉁불퉁한 경계로 이어 깝니다. 같은 무늬가 되풀이되거나 비쳐 보이지 않습니다. y, x 는 맵의 자리라 띠로 나눠 불러도 이어집니다."""
    a = sheet(name)
    r = np.random.default_rng(seed)
    ny, nx = 5600 // size + 4, 7600 // size + 4
    jy, jx = r.uniform(0.15, 0.85, (2, ny, nx)) * size
    oy, ox = r.integers(0, a.shape[0], (ny, nx)), r.integers(0, a.shape[1], (ny, nx))
    x, y = np.broadcast_to(x, y.shape).astype(np.float32), y.astype(np.float32)
    wy = noise(x, y, 24, seed + 1) * 15 + noise(x, y, 6, seed + 2) * 5
    wx = noise(x, y, 24, seed + 3) * 15 + noise(x, y, 6, seed + 4) * 5
    cy, cx = (y // size).astype(np.int32), (x // size).astype(np.int32)
    best, ty, tx = np.full(y.shape, 1e9, np.float32), np.zeros(y.shape, np.int32), np.zeros(y.shape, np.int32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            gy, gx = np.clip(cy + dy, 0, ny - 1), np.clip(cx + dx, 0, nx - 1)
            d = np.hypot(gy * size + jy[gy, gx] - y - wy, gx * size + jx[gy, gx] - x - wx)
            near = d < best
            best = np.where(near, d, best)
            ty, tx = np.where(near, y + oy[gy, gx], ty), np.where(near, x + ox[gy, gx], tx)
    return a[ty.astype(np.int64) % a.shape[0], tx.astype(np.int64) % a.shape[1]]


class Light:
    """땅의 자리마다의 빛. 해는 왼쪽 위(북서쪽)에 있습니다. 두 칸마다 세어 늘립니다."""

    def __init__(self, land):
        L = land.L[::2, ::2]
        size = (land.L.shape[1], land.L.shape[0])

        def full(a):
            return cv2.resize(a.astype(np.float32), size, interpolation=cv2.INTER_LINEAR)

        def shift(a, dv, dx):
            h, w = a.shape
            return a[np.clip(np.arange(h) + dv, 0, h - 1)][:, np.clip(np.arange(w) + dx, 0, w - 1)]
        soft = cv2.GaussianBlur(L, (0, 0), 2.5)
        gx, gv = cv2.Sobel(soft, cv2.CV_32F, 1, 0, ksize=3) / 16, cv2.Sobel(soft, cv2.CV_32F, 0, 1, ksize=3) / 16
        self.lit = full(np.clip(gx * 1.3 + gv * 0.35, -0.8, 0.8))
        self.face = full(np.clip(cv2.GaussianBlur(gx, (0, 0), 5) * 3.0, -0.75, 0.75))     # 절벽의 면이 왼쪽을 볼수록 밝습니다
        shade = np.zeros(L.shape, np.float32)
        for k in range(4, 380, 6):
            shade = np.maximum(shade, shift(L, -round(k * 0.36 / 2), -round(k * 0.93 / 2)) - L - k * 1.15)
        self.shade = full(cv2.GaussianBlur(smooth(shade, 0, 22), (0, 0), 1.3))
        self.crook = full(smooth(cv2.GaussianBlur(np.maximum(L, WATER - 60), (0, 0), 10) - L, 4, 80))      # 절벽 아래 구석의 어둠


class Fall:
    """폭포 하나. 물이 넘어가는 절벽의 끝선(brim)과 절벽의 발치(toe)를 그려진 땅에서 찾아, 물길의 끝에서 끝선까지, 끝선에서 발치까지, 발치에서 아래의 물까지 끊기지 않게 잇습니다.
    표(FALLS)의 꼭대기와 물에 닿는 y 는 그 절벽이 어느 것인지 찾는 데만 씁니다. 반듯하게 자르면 물이 허공에서 시작한 것처럼 보입니다(기획자가 받은 화면에서 찾음, 2027-01-01)."""
    REACH = 150                                        # 끝선에서 이만큼 위부터 물길이 폭포의 너비로 벌어집니다

    def __init__(self, land, fx, half, top, low, behind=None):
        see, m = land.view, land.m
        self.fx, self.half, self.behind = fx, half, behind
        x0, x1 = max(fx - half - 170, 0), min(fx + half + 170, m.W)
        a, b = max(top - 200, 0), min(low + 60, m.H)
        tall = see.wall[a:b, x0:x1] & (see.ledge[a:b, x0:x1] - see.foot[a:b, x0:x1] > 60)
        if behind is not None:
            tall &= see.ledge[a:b, x0:x1] > behind
        brim, toe = np.full(x1 - x0, np.nan), np.full(x1 - x0, np.nan)
        for c in range(x1 - x0):
            edge = np.flatnonzero(np.diff(np.concatenate([[0], cv2.morphologyEx(tall[:, c].astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 1), np.uint8)).ravel(), [0]])))
            if len(edge):
                k = int(np.argmax(edge[1::2] - edge[::2]))
                if edge[1::2][k] - edge[::2][k] > 40:
                    brim[c], toe[c] = a + edge[::2][k], a + edge[1::2][k]
        self.x = np.arange(x0, x1, dtype=np.float32)
        good = ~np.isnan(brim)
        assert good[np.abs(self.x - fx) < half * 0.6].any(), f"({fx}, {top}) 에 절벽이 없습니다"

        def calm(line):
            line = np.interp(self.x, self.x[good], line[good]).astype(np.float32)
            wide = np.pad(line, 24, mode="edge")
            line = np.median(np.stack([wide[24 + k:len(wide) - 24 + k] for k in range(-15, 16)]), axis=0)
            return cv2.GaussianBlur(line[None].astype(np.float32), (0, 0), 6)[0]
        self.brim, self.toe = calm(brim), calm(toe)
        mid = np.abs(self.x - fx) < half
        self.up, self.low = float(self.brim[mid].mean()), float(self.toe[mid].mean())
        # 위의 물길이 오는 자리(화면): 끝선 위에서 가장 가까운 물길. 없으면 곧게 위로 이어 그립니다
        self.above = None
        for wide, points in m.CREEKS:
            line = [(px, v - land.L[int(np.clip(v, 0, m.VH - 1)), int(np.clip(px, 0, m.W - 1))]) for px, v in points]
            line = [(line[k][0] + (line[k + 1][0] - line[k][0]) * t, line[k][1] + (line[k + 1][1] - line[k][1]) * t) for k in range(len(line) - 1) for t in np.linspace(0, 1, 40)]
            line = [(px, y) for px, y in line if self.up - 420 < y < self.up + 30 and abs(px - fx) < half + 190]
            if line and max(y for _, y in line) > self.up - 200:
                line.sort(key=lambda p: p[1])
                self.above = np.array([p[1] for p in line], np.float32), np.array([p[0] for p in line], np.float32), wide
        # 아래의 물: 발치 가까이에 있는 못이나 물길의 첫머리까지 이어 줍니다
        self.below = None
        if behind is None:
            spots = [(one[0], one[1]) for lake in m.LAKES for one in (lake if isinstance(lake, list) else [lake])] + [points[0] for _, points in m.CREEKS]
            spots = [(px, v - land.L[int(np.clip(v, 0, m.VH - 1)), int(np.clip(px, 0, m.W - 1))]) for px, v in spots]
            spots = [(np.hypot(px - fx, y - self.low), px, y) for px, y in spots if self.low - 30 < y < self.low + 330 and abs(px - fx) < 220]
            self.below = min(spots)[1:] if spots else None
        high = self.up - (self.REACH if self.above else 420)
        self.box = (x0, int(max(high - 40, 0)), x1, int(min(max(self.low + 150, self.below[1] + 90 if self.below else 0), m.H)))
        print(f"폭포 ({fx}): 끝선 {self.up:.0f}, 발치 {self.low:.0f}, 위의 물길 {'있음' if self.above else '없음'}, 아래의 물 {self.below}")

    def window(self, y0, y1):
        a, b = max(self.box[1], y0), min(self.box[3], y1)
        x, y = np.meshgrid(self.x, np.arange(a, b, dtype=np.float32))
        return (slice(a - y0, b - y0), slice(self.box[0], self.box[2])), x, y

    def fill(self, deep, drowned, y0, y1):
        """끝선 위의 물길과 발치의 웅덩이를 물의 깊이에 더합니다. drowned 는 웅덩이에 잠겨 그리지 않을 바위입니다."""
        at, x, y = self.window(y0, y1)
        if not x.size:
            return
        sway = 6 * noise(x, y, 34, 61) + 1.5 * noise(x, y, 11, 62)
        up = self.brim - y                                    # 끝선에서 위로 잰 길이
        if self.above:
            wide = self.above[2]
            t = smooth(up, 0, self.REACH)
            centre = self.fx + (np.interp(y, self.above[0], self.above[1]) - self.fx) * t
            width = self.half + 3 + (wide - self.half) * t
            band = np.where(up < self.REACH, width, -99) + sway * smooth(up, 0, 40) - np.abs(x - centre)
        else:
            centre = self.fx + 16 * np.sin(up / 62) * smooth(up, 10, 120)
            band = self.half + 3 - 14 * smooth(up, 20, 200) + sway * smooth(up, 0, 40) - np.abs(x - centre)
        if not self.above:
            deep[at] = np.where((up > -2) & (np.abs(x - self.fx) < self.half + 150), -99, deep[at])
        deep[at] = np.maximum(deep[at], np.where(up > -2, band, -99))
        drowned[at] |= (up > 0) & (band > 0)
        if self.behind is not None:
            return
        low = np.interp(np.clip(self.x, self.fx - self.half, self.fx + self.half), self.x, self.toe)
        pool = (1 - np.hypot((x - self.fx) / (self.half + 84), (y - low - 42) / 70)) * 56 + sway
        if self.below:                                        # 웅덩이에서 아래의 물까지 넘쳐 흐르는 물
            (ax, ay), (bx, by) = (self.fx, self.low + 30), self.below
            t = np.clip(((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2 + 1e-6), 0, 1)
            pool = np.maximum(pool, self.half * 1.35 + sway - np.hypot(x - ax - t * (bx - ax), (y - ay - t * (by - ay)) * 1.1))
        pool = np.where(y > self.toe - 10, pool, -99)
        deep[at] = np.maximum(deep[at], pool)
        drowned[at] |= (pool > 0) | (deep[at] > 0) & (y > low + 8) & (np.abs(x - self.fx) < self.half + 120)

    def pour(self, image, spray, y0, y1):
        """끝선을 넘어 떨어지는 물과, 발치에서 부서지는 물보라."""
        at, x, y = self.window(y0, y1)
        if not x.size:
            return
        down, low = y - self.brim, self.toe + (6 if self.behind is None else 0)
        side = self.half + (4 * noise(np.sign(x - self.fx) * 40, y, 34, 32) + 2 * noise(x, y, 6, 33)) * smooth(down, 0, 30) - np.abs(x - self.fx) + 9 * smooth(y, self.brim, low)
        body = (side > 0) & (down >= 0) & (y < low)
        run = down + 3000
        streak = 0.35 + noise(x, run * 0.06, 5, 28) + 0.7 * noise(x, run * 0.035, 13, 29) - 0.6 * smooth(-side, -14, 0)
        bend = smooth(down, 2, 12) * (1 - smooth(down, 16, 44))      # 끝선을 막 넘은 물은 고개를 숙이며 잠깐 짙어집니다
        streak = streak - 1.1 * bend
        veil = np.where((streak > 0.95)[..., None], np.array([250, 254, 255]), np.where((streak > 0.1)[..., None], np.array([190, 234, 244]), np.where((streak > -0.8)[..., None], np.array([130, 208, 230]), np.array([84, 172, 208]))))
        part = image[at]
        part = np.where(body[..., None], veil, part)
        # 끝선 바로 위에서는 물낯이 빨라지며 세로로 가는 결이 서고, 끝선을 따라 흰 물결이 끊어졌다 이어졌다 합니다
        rush = (side > 3) & (down < 0) & (down > -44)
        line = noise(x, y * 0.10, 3.4, 63) + 0.9 * smooth(down, -44, 0)
        part = np.where((rush & (line > 1.9))[..., None], np.array([196, 238, 244]), np.where((rush & (line > 1.45))[..., None], np.array([112, 200, 218]), part))
        crest = (side > 0) & (np.abs(down + 1.5 * noise(x, y, 11, 65)) < 2.6) & (noise(x, np.zeros_like(x), 10, 66) > -0.35)
        part = np.where(crest[..., None], np.array([250, 254, 255]), part)
        spray[at] |= body
        if self.behind is None:
            foam = 1 - np.hypot((x - self.fx) / (self.half + 44), (y - low) / 30) + 0.30 * noise(x, y, 9, 34) + 0.16 * noise(x, y, 4, 35)      # 떨어진 물이 부서지는 자리
            part = np.where((foam > 0.42)[..., None], np.array([250, 254, 255]), np.where((foam > 0.20)[..., None], np.array([198, 238, 244]), part))
            ring = np.hypot((x - self.fx) / (self.half + 62), (y - low - 8) / 40)      # 웅덩이로 번져 가는 흰 물결
            wave = (np.abs(ring - 0.98 + 0.05 * noise(x, y, 16, 67)) < 0.028) & (noise(x, y, 12, 68) > -0.2) & (y > low + 6)
            part = np.where(wave[..., None], np.array([214, 244, 248]), part)
            spray[at] |= foam > 0.20
        image[at] = part


def falls(land):
    """맵의 폭포들. 땅을 다 만든 뒤 한 번만 셉니다."""
    if not hasattr(land, "falls"):
        land.falls = [Fall(land, *row) for row in land.m.FALLS]
    return land.falls


def planted(land, garden):
    """심은 것들: (게임의 물건, 땅에 구울 것). 폭포의 물길과 웅덩이에 잠긴 풀과 나무는 뺍니다. 손으로 놓은 것(LANDMARKS)은 둡니다."""
    see, by_hand = land.view, {tuple(row[:3]) for row in land.m.LANDMARKS}
    live, baked = garden.split()
    for one in falls(land):
        x0, y0, x1, y1 = one.box
        deep, drowned = -land.water[see.pick[y0:y1], see.cols[y0:y1]], np.zeros((y1 - y0, see.wall.shape[1]), bool)
        one.fill(deep, drowned, y0, y1)
        wet = (deep > 0) & (~see.wall[y0:y1] | drowned)

        def soaked(row):
            return x0 <= row[1] < x1 and y0 <= row[2] < y1 and tuple(row[:3]) not in by_hand and wet[row[2] - y0, row[1]]
        print(f"폭포 ({one.fx})의 물에 잠겨 뺀 것", [row[:3] for row in live + baked if soaked(row)])
        live, baked = [row for row in live if not soaked(row)], [row for row in baked if not soaked(row)]
    return live, baked


def band(land, light, y0, y1):
    """화면의 y0~y1 줄을 그려 (색, 비치는 정도)로 돌려줍니다."""
    see = land.view
    pick, cols, lift = see.pick[y0:y1], see.cols[y0:y1], see.lift[y0:y1]
    wall, ledge, foot, side = see.wall[y0:y1], see.ledge[y0:y1], see.foot[y0:y1], see.side[y0:y1]
    x, v = cols.astype(np.float32), pick.astype(np.float32)
    sy = np.broadcast_to(np.arange(y0, y1, dtype=np.float32)[:, None], x.shape)

    def at(a):
        return a[pick, cols]

    def spots(scale, seed):
        return noise(x, v, scale, seed)
    # 풀: 버섯의 숲은 깊은 초록 이끼, 언덕과 절벽은 햇살 받은 풀밭
    sunny = at(land.sunny) + 0.30 * spots(60, 23) + 0.16 * spots(13, 24) + 0.08 * spots(4, 25)
    turf = land.m.turf(land, at, spots, sy, x) if hasattr(land.m, "turf") else np.where((sunny > 0.5)[..., None], scatter("t_meadow", sy, x, 45), scatter("t_glade", sy, x, 40))
    # 길: 가장자리가 들쭉날쭉하고, 밟히지 않은 자리에는 풀이 섬처럼 남습니다
    edge = at(land.road) + 9 * spots(72, 16) + 4.5 * spots(15, 17) + 2.0 * spots(5, 18)
    tuft = spots(70, 19) + 0.35 * spots(12, 17) + 0.12 * spots(4, 18)
    edge = np.minimum(edge, 34 - 40 * smooth(tuft, 1.75, 2.1))
    # 버섯의 숲에서도 길섶의 풀은 햇살을 받아 밝습니다
    verge = (smooth(at(land.road) + 14 * spots(38, 31), -78, -8) * (1 - smooth(sunny, 0.3, 0.7)))[..., None]
    turf = turf * (1 + verge * np.array([0.34, 0.24, 0.05], np.float32))
    path = edge > 6
    image = np.where(path[..., None], land.m.dirt(land, at, spots, sy, x) if hasattr(land.m, "dirt") else scatter("t_path", sy, x, 50), turf)
    image = np.where(((edge <= 6) & (edge > -6))[..., None], turf * [0.80, 0.84, 0.80], image)      # 길섶 풀의 그늘
    image = np.where((path & (edge < 11))[..., None], image * [0.76, 0.72, 0.76], image)
    # 광장의 돌바닥, 밀밭, 텃밭처럼 따로 깐 무늬
    for name, field in land.patch.items():
        rim = at(field) + (3.0 * spots(26, 41) + 1.6 * spots(7, 42) if name != "t_cobble" else 7 * spots(40, 43) + 4 * spots(13, 44))
        cover = land.m.pave(name, sy, x) if hasattr(land.m, "pave") else tile(name, sy, x) if name in ("t_wheat", "t_garden") else scatter(name, sy, x, 58, 460)      # 이랑이 있는 무늬는 결이 어긋나지 않게 그대로 이어 깝니다
        image = np.where((rim > 0)[..., None], cover, image)
        image = np.where(((rim > 0) & (rim < 5))[..., None], image * [0.72, 0.70, 0.74], image)
        image = np.where(((rim <= 0) & (rim > -7))[..., None], image * [0.82, 0.84, 0.82], image)
    # 빛
    shade = at(light.shade)
    bright = (1.0 + 0.55 * at(light.lit)) * (1 - 0.34 * at(light.crook))
    leaf = smooth(spots(46, 14) + 0.55 * spots(15, 15) + 0.2 * spots(5, 26), 0.35, 0.60) * (1 - shade)      # 잎 사이로 떨어진 햇살
    wooded = 1 - smooth(sunny, 0.3, 0.7)
    cool = np.array([0.80, 0.80, 0.92], np.float32)
    warm = np.array([1.14, 1.06, 0.86], np.float32)
    dapple = cool + (warm - cool) * leaf[..., None]
    drift = smooth(spots(330, 27), 0.6, 1.5)[..., None]                                              # 언덕을 지나는 구름의 그늘
    open_ = np.array([1.05, 1.02, 0.95], np.float32) * (1 - drift) + np.array([0.90, 0.92, 0.98], np.float32) * drift
    tone = bright[..., None] * (dapple * wooded[..., None] + open_ * (1 - wooded[..., None]))
    s = shade[..., None] * 0.9
    tone = tone * (1 - s) + bright[..., None] * np.array([0.62, 0.66, 0.86], np.float32) * s
    image = image * tone
    # 절벽: 바위 그림을 높이에 맞춰 붙이고, 위에는 풀이 늘어집니다
    up, down, tall = np.maximum(lift - foot, 0), np.maximum(ledge - lift, 0), ledge - foot
    rock = tile("t_cliff", 3000 - lift, x + (ledge > 260) * 310 + (ledge > 370) * 170)
    if hasattr(land.m, "rock"):
        rock = land.m.rock(rock)
    face = (1.02 + 0.42 * at(light.face)) * (0.66 + 0.34 * smooth(up, 0, 70)) * np.where(tall < 40, 0.86, 1.0)
    rock = rock * face[..., None] * (np.array([1.05, 1.0, 0.98]) * (1 - 0.5 * s) + np.array([0.70, 0.74, 0.94]) * 0.5 * s)
    rim = noise(x, np.zeros_like(x), 26, 20), noise(x, np.zeros_like(x), 7, 21), noise(x, np.zeros_like(x), 3, 22)
    hang = np.clip(12 + 9 * rim[0] + 7 * rim[1] + 4 * rim[2], 3, 44) * np.where(tall < 46, 0.5, 1.0)
    hang = np.where(side, 0.0, hang)
    rock = np.where(side[..., None], rock * np.where(see.east[y0:y1], 0.80, 1.10)[..., None], rock)
    grass, tint = getattr(land.m, "HANG", ("t_meadow", None))
    vine = scatter(grass, sy, x, 70) * (1.10 - 0.55 * np.clip(down / np.maximum(hang, 1), 0, 1))[..., None] * (1 - 0.4 * s)
    vine = vine if tint is None else vine * np.array(tint, np.float32)
    image = np.where(wall[..., None], np.where((down < hang)[..., None], vine, rock), image)
    brink = ~wall & (at(see.shift(land.L, 9)) < at(land.L) - 26) & ~path
    image = np.where(brink[..., None], image * [1.20, 1.14, 0.95], image)
    grown = ~path & ~wall & ~np.any([at(field) > 0 for name, field in land.patch.items() if name != "t_wheat"], axis=0) if land.patch else ~path & ~wall
    if hasattr(land.m, "finish"):
        image = land.m.finish(land, image, at, spots, shade, grown)
    if hasattr(land.m, "cover"):
        image = land.m.cover(land, image, slice(y0, y1), spots, shade)
    # 물
    pours = [fall for fall in falls(land) if fall.box[1] < y1 and fall.box[3] > y0]
    deep, drowned = -at(land.water), np.zeros(wall.shape, bool)
    for fall in pours:
        fall.fill(deep, drowned, y0, y1)
    wet = (deep > 0) & (~wall | drowned)
    pool = tile("t_water", sy, x)
    ripple = spots(18, 27)
    near = smooth(30 - deep + 8 * ripple, 0, 34)[..., None]
    pool = pool * (1 - 0.35 * near) + np.array([178, 224, 206]) * 0.35 * near
    pool = np.where(((deep < 2.2) & (deep > 0))[..., None], np.array([206, 240, 234]), pool)
    image = np.where(wet[..., None], land.m.pool(land, at, spots, sy, x, deep, tone) if hasattr(land.m, "pool") else pool * (0.55 + 0.45 * tone), image)
    spray = np.zeros(wall.shape, bool)
    for fall in pours:
        fall.pour(image, spray, y0, y1)
    # 골짜기로 떨어지는 절벽은 아래로 갈수록 멀리 있는 땅의 푸르스름한 빛(valley.py 의 HAZE)에 잠깁니다
    haze = (smooth(-lift, 40, 400) * wall)[..., None]
    image = image * (1 - 0.72 * haze) + np.array(getattr(land.m, "HAZE", (136, 178, 188))) * 0.72 * haze
    alpha = np.where(see.open[y0:y1] & ~see.brim[y0:y1], 0.0, 1 - smooth(-lift, 300, 424) * wall)
    if land.turf is not None:
        land.turf[y0:y1] = grown & ~wet & ~spray & (alpha > 0)
    return np.clip(image, 0, 255).astype(np.uint8), (alpha * 255).astype(np.uint8), (wet | spray)


# --- 물건 --------------------------------------------------------------------
_cuts = {}


def piece(name):
    """물건의 그림과 발의 자리, 반지름."""
    from PIL import Image
    if name not in _cuts:
        if name in OWN:                                # 맵의 표에 적힌 물건: 게임에 넣는 그림(village_props.py 의 picture, row)과 같은 것을 씁니다
            image = OWN_TABLE.picture(name, find)
            r = OWN_TABLE.row(name, image)
            _cuts[name] = (np.array(image), r["foot"], r["radius"])
            return _cuts[name]
        image = journey_props.cut(Image.open(find(name)))
        if name in journey_props.PROPS:
            r = journey_props.row(name, image)
            _cuts[name] = (np.array(image), r["foot"], r["radius"])
        else:
            _cuts[name] = (np.array(image), [image.width // 2, image.height // 2], 0)
    return _cuts[name]


def flipped(name, flip):
    a, foot, radius = piece(name)
    return (a[:, ::-1], [a.shape[1] - foot[0], foot[1]], radius) if flip else (a, foot, radius)


class Garden:
    """물건을 어디에 둘지. 땅과 겹치지 않고 길을 막지 않는 자리만 고릅니다."""

    def __init__(self, land, walk):
        self.m, self.walk = land.m, walk
        W, H = land.m.W, land.m.H
        see = land.view
        self.solid = ~(see.wall | see.open)
        self.road, self.water = see.at(land.road), see.at(land.water)
        steep = see.at(see.steep)
        self.flat = self.solid & (steep < 14)
        for field in land.patch.values():                 # 돌바닥과 밭, 집의 밑자리에는 아무것도 자라지 않습니다
            self.flat &= see.at(field) < -10
        built = np.zeros((H, W), np.uint8)
        for shape in blocks(land.m):
            cv2.fillPoly(built, [np.round(np.array(shape, np.float32)).astype(np.int32)], 1)
        self.flat &= cv2.dilate(built, np.ones((25, 41), np.uint8)) == 0
        self.sunny = see.at(land.sunny)
        self.sums = cv2.integral(walk.astype(np.uint8), sdepth=cv2.CV_64F)
        self.rings, self.near = [], np.zeros((H // 16, W // 16), bool)      # 카메라에 들어올 수 있는 곳. 심는 차례마다 새로 더해진 둘레를 따로 둡니다
        for turn, (across, down) in enumerate(SIGHTS):
            ring = cv2.dilate(cv2.resize(walk, (W // 16, H // 16), interpolation=cv2.INTER_NEAREST), np.ones((2 * down // 16 + 1, 2 * across // 16 + 1), np.uint8)) > 0
            for x0, y0, x1, y1, *late in getattr(land.m, "SEEN", []):      # 연출이 카메라를 데려가는 곳도 그립니다
                if late == [turn] or not late and turn == 0:
                    ring[max(y0, 0) // 16:y1 // 16 + 1, max(x0, 0) // 16:x1 // 16 + 1] = True
            self.rings.append(ring & ~self.near)
            self.near |= ring
        self.ring = self.rings[0]
        self.taken, self.rows = [], []

    def seen(self, x, y):
        """지금 심는 둘레 안인지."""
        return bool(self.ring[min(max(y, 0) // 16, self.m.H // 16 - 1), min(max(x, 0) // 16, self.m.W // 16 - 1)])

    def covers(self, x, y, a, foot):
        """그림이 가리는 걸을 자리의 비율."""
        x0, x1 = np.clip([x - foot[0], x - foot[0] + a.shape[1]], 0, self.m.W)
        y0, y1 = np.clip([y - foot[1], y], 0, self.m.H)
        got = self.sums[y1, x1] - self.sums[y0, x1] - self.sums[y1, x0] + self.sums[y0, x0]
        return got / max((x1 - x0) * (y1 - y0), 1)

    def fits(self, x, y, wide, away):
        """밑동의 너비만큼 평평하고 마른 땅이고 흙길에서 떨어져 있는지."""
        for dx, dy in ((0, 0), (-wide, 0), (wide, 0), (0, -wide * 0.4), (0, wide * 0.4)):
            px, py = int(x + dx), int(y + dy)
            if not (0 <= px < self.m.W and 0 <= py < self.m.H) or not self.flat[py, px] or self.water[py, px] < 14 or self.road[py, px] > -away:
                return False
        return True

    def free(self, x, y, wide):
        return all((x - a) ** 2 + ((y - b) * 1.7) ** 2 > (wide + c) ** 2 for a, b, c in self.taken)

    def put(self, name, x, y, flip, room=None):
        a, foot, radius = flipped(name, flip)
        self.taken.append((x, y, radius if room is None else room))
        self.rows.append([name, int(x), int(y), bool(flip)])

    def grow(self):
        for name, x, y, flip in self.m.LANDMARKS:
            self.put(name, x, y, flip, max(piece(name)[2], piece(name)[0].shape[1] * 0.30))
        for turn, self.ring in enumerate(self.rings):
            self.scatter(np.random.default_rng(12 + turn))
        self.rows.sort(key=lambda r: r[2])

    def scatter(self, rng):
        """지금의 둘레(ring)에 나무와 바위, 꽃을 흩뿌립니다."""
        W, H = self.m.W, self.m.H
        self.bank(rng)
        self.hedge(rng)
        for names, gap, chance, away, hide, where in getattr(self.m, "GROWTH", GROWTH):
            for cy in range(0, H, gap):
                for cx in range(0, W, gap):
                    x, y = int(cx + rng.uniform(0, gap)), int(cy + rng.uniform(0, gap))
                    name, flip, roll = names[rng.integers(len(names))], bool(rng.random() < 0.5), rng.random()
                    if roll > chance or not (0 <= x < W and 0 <= y < H) or not self.seen(x, y - 60):
                        continue
                    place = self.m.place(x, y, self.sunny[y, x])
                    a, foot, radius = flipped(name, flip)
                    wide = max(radius, a.shape[1] * 0.16)
                    if place in where.split() and self.fits(x, y, wide, away) and self.free(x, y, wide * 1.25) and self.covers(x, y, a, foot) <= hide:
                        self.put(name, x, y, flip, wide)
        # 꽃밭: 한 가지 빛깔이 모여 피고, 군데군데 비웁니다. 표에 bloom(걸을 자리) 가 있으면 자리마다 피는 정도를 정합니다
        step = 46
        much = self.m.bloom(self.walk) if hasattr(self.m, "bloom") else None
        for cy in range(0, H, step):
            for cx in range(0, W, step):
                x, y = int(cx + rng.uniform(0, step)), int(cy + rng.uniform(0, step))
                roll, pick, flip = rng.random(), rng.integers(2), bool(rng.random() < 0.5)
                if x >= W or y >= H or not self.seen(x, y) or self.sunny[y, x] < 0.5:
                    continue
                spot = np.array([[x]], np.float32), np.array([[y * 1.5]], np.float32)
                thick, hue = float(noise(*spot, 210, 61)[0, 0]) + 0.4 * float(noise(*spot, 60, 62)[0, 0]), float(noise(*spot, 420, 63)[0, 0]) + 0.25 * float(noise(*spot, 90, 64)[0, 0])
                kind = BLOOM[int(np.clip((hue + 1.5) / 3 * len(BLOOM), 0, len(BLOOM) - 1))][pick]
                if roll < (0.92 * smooth(thick, 0.05, 0.75) + 0.05) * (1 if much is None else much[y, x]) and self.fits(x, y, 12, 6) and self.free(x, y, 6):
                    self.put(kind, x, y, flip, 12)

    def bank(self, rng):
        """물길의 양쪽 기슭을 따라 바위와 풀을 놓습니다(표의 BANK). 길과 다리가 지나는 데는 비웁니다."""
        W, H = self.m.W, self.m.H
        for names, gap, chance in getattr(self.m, "BANK", []):
            for half, points in self.m.CREEKS:
                for a, b in zip(points, points[1:]):
                    far = np.hypot(b[0] - a[0], b[1] - a[1])
                    out = np.array([-(b[1] - a[1]), b[0] - a[0]]) / max(far, 1)
                    for gone in np.arange(rng.uniform(0, gap), far, gap):
                        for side in (-1, 1):
                            off = half + rng.uniform(6, 34)
                            x = int(a[0] + (b[0] - a[0]) * gone / far + out[0] * side * off)
                            y = int(a[1] + (b[1] - a[1]) * gone / far + out[1] * side * off)
                            name, flip = names[rng.integers(len(names))], bool(rng.random() < 0.5)
                            if rng.random() > chance or not (0 <= x < W and 0 <= y < H) or not self.seen(x, y):
                                continue
                            art, foot, radius = flipped(name, flip)
                            wide = max(radius, art.shape[1] * 0.2)
                            if self.solid[y, x] and self.road[y, x] < -30 and self.free(x, y, wide) and self.covers(x, y, art, foot) <= 0.45:
                                self.put(name, x, y, flip, wide)

    def hedge(self, rng):
        """걸을 자리가 끝나는 풀밭의 가장자리에 덤불과 바위, 꽃을 놓습니다(표의 HEDGE). 물가와 절벽, 집, 밭은 이미 눈에 보이는 끝이라 비웁니다."""
        W, H, k = self.m.W, self.m.H, 4
        rows = getattr(self.m, "HEDGE", [])
        if not rows:
            return
        on = cv2.resize(self.walk, (W // k, H // k), interpolation=cv2.INTER_NEAREST)
        lines, _ = cv2.findContours(on, cv2.RETR_LIST, cv2.CHAIN_APPROX_NONE)
        for names, gap, chance, hide in rows:
            for line in lines:
                points = line[:, 0, :] * k
                if len(points) < 40:
                    continue
                for i in range(int(rng.integers(0, gap // k)), len(points), max(gap // k, 1)):
                    (ax, ay), (bx, by) = points[i - 6], points[(i + 6) % len(points)]
                    far = max(np.hypot(bx - ax, by - ay), 1)
                    nx, ny = (by - ay) / far, -(bx - ax) / far      # 걸을 자리의 바깥쪽
                    px, py = points[i]
                    if self.walk[int(np.clip(py + ny * 24, 0, H - 1)), int(np.clip(px + nx * 24, 0, W - 1))]:
                        nx, ny = -nx, -ny
                    off = rng.uniform(16, 46)
                    x, y = int(px + nx * off), int(py + ny * off)
                    name, flip = names[rng.integers(len(names))], bool(rng.random() < 0.5)
                    if rng.random() > chance or not (0 <= x < W and 0 <= y < H) or not self.seen(x, y):
                        continue
                    art, foot, radius = flipped(name, flip)
                    wide = max(radius, art.shape[1] * 0.18)
                    if self.fits(x, y, wide * 0.6, 24) and self.free(x, y, wide) and self.covers(x, y, art, foot) <= hide:
                        self.put(name, x, y, flip, wide)

    def split(self):
        """게임의 물건으로 둘 것과 땅에 구울 것으로 나눕니다. 사람이 뒤에 설 수 있거나, 그런 물건의 앞에 겹쳐 놓인 것은 게임의 물건입니다."""
        boxes = []
        for name, x, y, flip in self.rows:
            a, foot, _ = flipped(name, flip)
            boxes.append((x - foot[0], y - foot[1], x - foot[0] + a.shape[1], y - foot[1] + a.shape[0]))
        live = np.array([self.covers(x, y, *flipped(name, flip)[:2]) > 0.004 or name in getattr(self.m, "ALWAYS", ()) for name, x, y, flip in self.rows])
        box = np.array(boxes)
        for k in range(len(self.rows)):                    # 북쪽부터: 앞에 겹친 것이 뒤의 게임 물건보다 아래에 그려지지 않게 합니다
            if live[k]:
                continue
            over = live[:k] & (box[:k, 0] < box[k, 2]) & (box[:k, 2] > box[k, 0]) & (box[:k, 1] < box[k, 3]) & (box[:k, 3] > box[k, 1])
            if over.any() and piece(self.rows[k][0])[0].shape[0] > 0:
                live[k] = True
        return [r for r, on in zip(self.rows, live) if on], [r for r, on in zip(self.rows, live) if not on]


def stamp(image, a, x0, y0, tone=1.0):
    """a(RGBA)를 image 의 (x0, y0) 에 찍습니다."""
    h, w = a.shape[:2]
    l, t, r, b = max(x0, 0), max(y0, 0), min(x0 + w, image.shape[1]), min(y0 + h, image.shape[0])
    if l >= r or t >= b:
        return
    part = a[t - y0:b - y0, l - x0:r - x0]
    mask = part[..., 3:] > 127
    image[t:b, l:r] = np.where(mask, np.clip(part[..., :3] * tone, 0, 255).astype(np.uint8), image[t:b, l:r])


def puddle(image, x, y, rx, ry, dark=0.30):
    """땅에 드리운 둥근 그늘."""
    l, t, r, b = max(int(x - rx), 0), max(int(y - ry), 0), min(int(x + rx) + 1, image.shape[1]), min(int(y + ry) + 1, image.shape[0])
    if l >= r or t >= b:
        return
    gy, gx = np.mgrid[t:b, l:r]
    d = np.hypot((gx - x) / rx, (gy - y) / ry)
    k = 1 - dark * smooth(1 - d, 0, 0.45)[..., None]
    image[t:b, l:r] = (image[t:b, l:r] * (1 - (1 - k) * np.array([1.0, 1.0, 0.82]))).astype(np.uint8)


def shed(image, shape, dark=0.42):
    """집이 땅에 드리운 그늘. shape 는 밑자리의 점들이고, 햇살이 왼쪽 위에서 비추므로 오른쪽 아래로 번집니다."""
    points = np.array(shape, np.float32)
    l, t = np.floor(points.min(0)).astype(int) - (70, 60)
    r, b = np.ceil(points.max(0)).astype(int) + (130, 110)
    mask = np.zeros((b - t, r - l), np.float32)
    for by in ((0, 0), (26, 12), (52, 26)):
        cv2.fillPoly(mask, [np.round(points - (l, t) + by).astype(np.int32)], 1.0)
    mask = cv2.GaussianBlur(mask, (0, 0), 13)
    l0, t0, r0, b0 = max(l, 0), max(t, 0), min(r, image.shape[1]), min(b, image.shape[0])
    if l0 >= r0 or t0 >= b0:
        return
    k = dark * mask[t0 - t:b0 - t, l0 - l:r0 - l, None]
    image[t0:b0, l0:r0] = (image[t0:b0, l0:r0] * (1 - k * np.array([1.0, 1.0, 0.80]))).astype(np.uint8)


def glow(image, x, y, rx, ry, color):
    """둘레의 땅을 따뜻하게 물들이는 빛."""
    l, t, r, b = max(int(x - rx), 0), max(int(y - ry), 0), min(int(x + rx) + 1, image.shape[1]), min(int(y + ry) + 1, image.shape[0])
    if l >= r or t >= b:
        return
    gy, gx = np.mgrid[t:b, l:r]
    k = smooth(1 - np.hypot((gx - x) / rx, (gy - y) / ry), 0, 0.9)[..., None]
    image[t:b, l:r] = np.clip(image[t:b, l:r] * (1 + k * np.array(color)), 0, 255).astype(np.uint8)


def prints(image, walk, ways):
    """오크 가족의 발자국. 걸을 수 있는 자리에만 찍히고, (x, y, 1) 로 적은 점부터는 길 밖의 풀밭에도 찍힙니다."""
    from PIL import Image
    big, small = (Image.fromarray(piece(n)[0]) for n in ("print_big", "print_small"))
    rng = np.random.default_rng(4)
    for way in ways:
        for image_, stride, side, start, size in ((big, 128, 25, 0, 0.92), (big, 104, 20, 60, 0.66), (small, 58, 11, 30, 1.0)):
            gone, foot, shift = -start, 1, {128: -16, 104: 34, 58: 62}[stride]
            for (x0, y0, *off), (x1, y1, *_) in zip(way, way[1:]):
                far = np.hypot(x1 - x0, y1 - y0)
                dx, dy = (x1 - x0) / far, (y1 - y0) / far
                while gone < far:
                    if gone >= 0:
                        x, y = x0 + dx * gone - dy * (side * foot + shift), y0 + dy * gone + dx * (side * foot + shift) * 0.7
                        foot = -foot
                        turn = np.degrees(np.arctan2(-dy / 0.7, dx)) - 18 + rng.uniform(-7, 7)
                        one_ = image_.resize((round(image_.width * size), round(image_.height * size / 0.62)), Image.NEAREST).rotate(turn, expand=True, resample=Image.NEAREST)
                        one_ = np.array(one_.resize((one_.width, max(1, round(one_.height * 0.62))), Image.NEAREST))
                        px, py = int(np.clip(x, 0, walk.shape[1] - 1)), int(np.clip(y, 0, walk.shape[0] - 1))
                        if (walk[py, px] or off) and rng.random() < 0.93:
                            stamp(image, one_, int(x - one_.shape[1] / 2), int(y - one_.shape[0] / 2))
                    gone += stride * rng.uniform(0.9, 1.1)
                gone -= far


def paint(land):
    light, H = light_of(land), land.m.H
    rows = list(range(0, H, 240))
    with ThreadPoolExecutor(5) as pool:
        parts = list(pool.map(lambda y: band(land, light, y, min(y + 240, H)), rows))
    return tuple(np.concatenate([p[k] for p in parts]) for k in range(3))


def make(m, kit, out):
    """맵 하나를 그려 <이름>.webp(땅), <이름>_walk.png(걸을 자리), <이름>_water.png(물), <이름>.json 을 씁니다. m 은 맵의 표를 적은 모듈입니다."""
    global KIT, OWN, OWN_TABLE
    from PIL import Image
    KIT, out, W, H, begun = [Path(one) for one in str(kit).split(":")], Path(out), m.W, m.H, time.time()
    OWN, OWN_TABLE = getattr(m, "PROPS", {}), getattr(m, "PROPS_BY", None)
    for name in {row[0] for row in m.LANDMARKS} | {name for row in getattr(m, "GROWTH", GROWTH) + getattr(m, "HEDGE", []) + getattr(m, "BANK", []) for name in row[0]}:
        assert name in OWN or find(name), f"재료 폴더에 {name}.png 가 없습니다"      # 땅을 다 그린 뒤가 아니라 처음에 멈춥니다
    land = Land(m, 1)
    print(f"땅 {time.time() - begun:.0f}초")
    image, alpha, wet = paint(land)
    print(f"그림 {time.time() - begun:.0f}초")
    walk = land.walk()
    garden = Garden(land, walk)
    garden.grow()
    live, baked = planted(land, garden)
    survey(m, land, baked, wet)
    image[alpha < 8] = 0
    if hasattr(m, "sow"):
        m.sow(image, garden)
    for name, x, y, flip in garden.rows:                # 버섯과 수정은 둘레를 물들입니다
        if name in GLOW:
            wide, color = GLOW[name]
            glow(image, x, y - 10, wide, wide * 0.55, color)
    prints(image, walk, getattr(m, "PRINTS", []))
    for k, (x, v) in enumerate(getattr(m, "STONES", [])):      # 물 위로 고개를 내민 징검돌
        a = piece(["step_a", "step_b", "step_c"][k % 3])[0]
        y = int(v - land.L[int(v), x] - 8)
        puddle(image, x + 3, y + 16, a.shape[1] * 0.52, 17, 0.45)
        stamp(image, a, x - a.shape[1] // 2, y - a.shape[0] // 2)
    for name, x, y in getattr(m, "BAKED", []):          # 땅과 한 몸인 것(돌계단 등). (x, y) 는 그림의 아래 가운데
        a = piece(name)[0]
        if name.startswith("rock"):
            puddle(image, x + 4, y - 10, a.shape[1] * 0.50, a.shape[1] * 0.17, 0.40)
        stamp(image, a, x - a.shape[1] // 2, y - a.shape[0])
        wet[y - a.shape[0]:y, x - a.shape[1] // 2:x - a.shape[1] // 2 + a.shape[1]] &= a[..., 3] <= 127      # 다리 위로는 물결이 흐르지 않습니다
    for name, x, y, flip in live:                       # 집은 둥근 그림자 대신 네모난 그늘을 땅에 굽습니다
        if OWN.get(name, {}).get("block"):
            shed(image, [(x + (-dx if flip else dx), y + dy) for dx, dy in OWN[name]["block"]])
    dark = land.view.at(light_of(land).shade)
    for name, x, y, flip in baked:
        a, foot, radius = flipped(name, flip)
        wide = max(radius * 1.35, a.shape[1] * 0.27)
        puddle(image, x + wide * 0.15, y, wide, wide * 0.40, 0.42)
        gloom = float(dark[min(max(y, 0), H - 1), min(max(x, 0), W - 1)])
        stamp(image, a, x - foot[0], y - foot[1], 1 - 0.30 * gloom if gloom > 0.3 else 1.0)
        box = slice(max(y - foot[1], 0), max(y - foot[1] + a.shape[0], 0)), slice(max(x - foot[0], 0), max(x - foot[0] + a.shape[1], 0))
        top = a[max(foot[1] - y, 0):, max(foot[0] - x, 0):, 3][:alpha[box].shape[0], :alpha[box].shape[1]]
        alpha[box] = np.maximum(alpha[box], np.where(top > 127, 255, 0))      # 하늘 앞에 선 나무도 비치지 않게 합니다
    print(f"물건 {len(live)}개, 땅에 구운 것 {len(baked)}개 {time.time() - begun:.0f}초")
    hidden = cv2.resize(garden.near.astype(np.uint8), (W, H), interpolation=cv2.INTER_NEAREST) == 0      # 카메라가 가지 않는 곳은 비워 파일을 줄입니다
    image[hidden & (alpha == 255)] = getattr(m, "BLANK", (52, 86, 44))
    alpha[hidden & (alpha < 255)] = 0
    image[alpha == 0] = 0
    if hasattr(m, "export"):
        m.export(land, garden, image, out)
    for one in falls(land):                             # 새로 흐르는 물 위로는 걷지 못합니다
        box = slice(one.box[1], one.box[3]), slice(one.box[0], one.box[2])
        walk[box] &= ~cv2.dilate(wet[box].astype(np.uint8), np.ones((13, 19), np.uint8)).astype(walk.dtype) & 1
    if not getattr(m, "WET", True):
        wet[:] = False
    if hasattr(m, "still"):
        wet &= ~m.still(land)
    write(m, [[n, x, y, f, 1.0] for n, x, y, f in live], walk, out)
    Image.fromarray(np.dstack([image, alpha])).save(out / f"{m.NAME}.webp", quality=93, method=4, alpha_quality=100)
    Image.fromarray(wet * (streams(land) if getattr(m, "FLOW", False) else np.uint8(255))).save(out / f"{m.NAME}_water.png", optimize=True)
    if land.turf is not None:
        Image.fromarray(cv2.resize(land.turf * 255, (W // 4, H // 4), interpolation=cv2.INTER_AREA)).save(out / f"{m.NAME}_turf.png", optimize=True)
    Image.fromarray((cv2.resize(walk, (W // 4, H // 4), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8) * 255).save(out / f"{m.NAME}_walk.png", optimize=True)
    print("걸을 자리", {k: int(walk[min(y, H - 1), x]) for k, (x, y, *_r) in m.SPOTS.items()}, f"{walk.mean():.3f}", f"{time.time() - begun:.0f}초")


SHOWN = {"땅": 0, "길": 1, "절벽": 2, "물": 3, "하늘": 4, "물건": 5, "밭": 6}      # seen/<이름>.png 의 값. hems.py 가 읽습니다
CROPS = ("t_wheat",)      # 들어갈 수 없는 것으로 보이는 무늬
# 막는 것으로 보이지 않는 물건(이름의 앞부분): 밟거나 헤치고 지나갈 것 같은 꽃과 고사리, 작은 버섯, 낙엽, 거미줄
SOFT = ("flower_", "fern_", "tall_", "reed_red", "snow_bloom", "grass_frost", "frost_", "shroom_small", "forage", "herb_", "leafpile", "web_big", "web_mid", "web_torn", "web_floor", "antler", "spoons", "den_log_seat", "print_")


def survey(m, land, baked, wet):
    """땅의 그림에서 플레이어의 눈에 보이는 것의 지도(맵의 1/4)를 tools/art/seen/<이름>.png 에 둡니다. 막힌 데와 걸을 수 있는 데가 똑같아 보이는 자리를 찾는 hems.py 가 읽습니다.
    게임의 물건은 맵 json 에 있지만, 땅에 구운 나무와 바위는 여기에만 적힙니다."""
    see, size = land.view, (m.W // 4, m.H // 4)
    small = lambda a: cv2.resize(np.ascontiguousarray(a).astype(np.float32), size, interpolation=cv2.INTER_AREA)
    out = np.zeros(size[::-1], np.uint8)
    out[small(see.at(land.road)) > 6] = SHOWN["길"]
    for name in CROPS:
        if name in land.patch:
            out[small((see.at(land.patch[name]) > 0) & ~see.wall) > 0.5] = SHOWN["밭"]
    out[small(see.wall) > 0.5] = SHOWN["절벽"]
    out[small(wet) > 0.5] = SHOWN["물"]
    whole = [(name, x - piece(name)[0].shape[1] // 2, y - piece(name)[0].shape[0], False) for name, x, y in getattr(m, "BAKED", [])]      # 왼쪽 위의 자리
    for name, x0, y0, flip in whole + [(name, x - flipped(name, flip)[1][0], y - flipped(name, flip)[1][1], flip) for name, x, y, flip in baked]:
        a, x0, y0 = flipped(name, flip)[0], x0 // 4, y0 // 4
        on = cv2.resize((a[..., 3] > 127).astype(np.uint8), (max(a.shape[1] // 4, 1), max(a.shape[0] // 4, 1)), interpolation=cv2.INTER_AREA) > 0
        l, t, r, b = max(x0, 0), max(y0, 0), min(x0 + on.shape[1], size[0]), min(y0 + on.shape[0], size[1])
        if l < r and t < b and not name.startswith(SOFT):
            out[t:b, l:r][on[t - y0:b - y0, l - x0:r - x0]] = SHOWN["물건"]
    out[(small(see.open) > 0.5) & (out != SHOWN["물건"])] = SHOWN["하늘"]
    keep_seen(out, m.NAME)
    if hasattr(m, "shadows"):                           # 그림자를 길게 굽는 땅에서는, 땅에 구운 것의 자리도 적어 둡니다(hems.py 의 shade)
        rows = [json.dumps([name, int(x), int(y), bool(flip)]) for name, x, y, flip in baked]
        (Path(__file__).parent / f"seen/{m.NAME}.json").write_text("[\n" + ",\n".join(rows) + "\n]\n")


def keep_seen(out, name):
    """눈으로도 알아볼 수 있게 빛깔을 입혀 둡니다."""
    from PIL import Image
    picture = Image.fromarray(out, "P")
    picture.putpalette([118, 158, 84, 206, 170, 120, 104, 92, 132, 60, 170, 200, 176, 206, 230, 44, 84, 48, 226, 186, 70])
    folder = Path(__file__).parent / "seen"
    folder.mkdir(exist_ok=True)
    picture.save(folder / f"{name}.png", optimize=True)


def streams(land):
    """물이 흐르는 쪽(화면의 점마다). 255 는 화면 아래로, 170 은 서쪽으로, 212 는 동쪽으로 흐릅니다(assets/shaders/creek.gdshader). 가장 가까운 물길(CREEKS)의 쪽을 따르고, 폭포는 늘 아래로 떨어집니다."""
    m, k = land.m, 8
    y, x = np.mgrid[0:m.H:k, 0:m.W:k].astype(np.float32)
    best, side = np.full(x.shape, 1e9, np.float32), np.full(x.shape, 255, np.uint8)
    for _, points in m.CREEKS:
        points = [(px, v - land.L[int(np.clip(v, 0, m.VH - 1)), int(np.clip(px, 0, m.W - 1))]) for px, v in points]
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            dx, dy = bx - ax, by - ay
            t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy + 1e-6), 0, 1)
            far = np.hypot(x - ax - t * dx, y - ay - t * dy)
            side = np.where(far < best, 255 if abs(dy) > abs(dx) else 170 if dx < 0 else 212, side).astype(np.uint8)
            best = np.minimum(best, far)
    for one in falls(land):
        side[(np.abs(x - one.fx) < one.half + 60) & (y > one.brim.min() - 8) & (y < one.toe.max() + 40)] = 255
    return cv2.resize(side, (m.W, m.H), interpolation=cv2.INTER_NEAREST)


def seal(m, folder):
    """사람 하나가 넉넉히 지나가지 못하는 틈 너머의 구석을 걸을 자리에서 뺍니다.
    그런 틈은 억지로 비집고 들어갈 수는 있는데 길 찾기의 칸(fight.gd 의 _make_grid)으로는 막혀 있어, 들어간 동행이나 졸개가 나올 길을 찾지 못합니다.
    칸의 크기와 몸의 너비, 막힌 칸을 가르는 규칙(prop.gd 의 push_out 이 화면에서 1px 넘게 밀어내는 칸)은 게임과 같아야 합니다. 조금만 달라도 한 칸짜리 구석을 놓칩니다.
    이야기가 나중에 치우는 물건(표의 CLEARS)은 없는 것으로 셈합니다. 길을 막고 있으면 그 너머가 통째로 빠지기 때문입니다."""
    from PIL import Image
    folder, cell, body, flat = Path(folder), 20, 14, 0.6
    table = json.loads((Path(__file__).parents[2] / "game/assets/props/props.json").read_text())
    path = folder / f"{m.NAME}_walk.png"
    walk = cv2.imread(str(path), cv2.IMREAD_GRAYSCALE) > 0
    one = m.W / walk.shape[1]
    x, y = np.meshgrid(np.arange(m.W // cell) * cell + cell / 2, np.arange(m.H // cell) * cell + cell / 2)
    free = walk[(y / one).astype(int), (x / one).astype(int)]
    for name, px, py, *_ in json.loads((folder / f"{m.NAME}.json").read_text())["props"]:
        need = table[name].get("radius", 0) + body
        if need > body and name not in getattr(m, "CLEARS", ()):
            dx, dy = x - px, (y - py) / flat
            far = np.hypot(dx, dy)
            out = np.maximum(need - far, 0) / np.maximum(far, 1e-6)
            free &= (far > 0) & (np.hypot(dx * out, dy * flat * out) <= 1)
    many, label = cv2.connectedComponents(free.astype(np.uint8), connectivity=4)
    size = np.bincount(label.ravel())
    size[0] = 0
    for i in range(1, many):
        if i != size.argmax():
            at = np.argwhere(label == i).mean(0) * cell + cell / 2
            print(f"빠듯한 틈 너머의 구석 {size[i]}칸을 막음: ({at[1]:.0f}, {at[0]:.0f})")
    # 걸을 자리의 점마다 가장 가까운 빈 칸이 구석의 것이면 뺍니다
    near = cv2.resize(label.astype(np.float32), (walk.shape[1], walk.shape[0]), interpolation=cv2.INTER_NEAREST).astype(np.int32)
    _, zone = cv2.distanceTransformWithLabels((near == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    owner = np.zeros(zone.max() + 1, np.int32)
    owner[zone[near > 0]] = near[near > 0]
    walk &= owner[zone] == size.argmax()
    Image.fromarray(walk.astype(np.uint8) * 255).save(path, optimize=True)


def look(m, kit):
    """땅의 그림은 그대로 두고, 땅의 모양과 물건의 자리를 다시 셈해 눈에 보이는 것의 지도(survey)만 씁니다. 땅을 그릴 때와 같은 씨앗이라 물건은 그린 그대로 나옵니다."""
    global KIT, OWN, OWN_TABLE
    KIT, OWN, OWN_TABLE = [Path(one) for one in str(kit).split(":")], getattr(m, "PROPS", {}), getattr(m, "PROPS_BY", None)
    land = Land(m, 1)
    wet = paint(land)[2]
    garden = Garden(land, land.walk())
    garden.grow()
    live, baked = planted(land, garden)
    old = json.loads((Path(__file__).parents[2] / f"game/assets/map/{m.NAME}.json").read_text())
    same = lambda rows: [[LOW.get(row[0], row[0]), *row[1:4]] for row in rows]      # 길 가운데의 덤불은 고사리로 바뀌어 적혀 있습니다(trodden)
    if same(old["props"][:old["grown"]]) != same(shifted(m, live)):
        raise SystemExit(f"{m.NAME}: 다시 셈한 물건이 맵 json 과 다릅니다. 표를 고친 뒤 땅을 아직 다시 그리지 않았으면 그것부터 합니다")
    survey(m, land, baked, wet)


LOW = {"bush_a": "fern_a", "bush_b": "fern_b", "bush_red_a": "fern_gold_a", "bush_red_b": "fern_gold_b"}      # 덤불 → 헤치고 지나갈 것으로 보이는 풀


def trodden(live, walk):
    """걸을 자리의 안쪽에 난 덤불은 몸을 막지 않아 그대로 지나가집니다. 막는 것으로 보이지 않게 고사리로 바꿉니다. 막는 것처럼 보이는 것은 정말 막아야 합니다(hems.py 의 약속)."""
    deep = cv2.distanceTransform(walk[::4, ::4].astype(np.uint8), cv2.DIST_L2, 5) * 4
    inside = lambda x, y: 0 <= y // 4 < deep.shape[0] and 0 <= x // 4 < deep.shape[1] and deep[y // 4, x // 4] > 24
    return [[LOW[row[0]], *row[1:]] if row[0] in LOW and inside(row[1], row[2]) else row for row in live]


def shifted(m, live):
    """맵의 표에 SHIFTS({(이름, x, y): (새 x, 새 y), 치우려면 None})가 있으면 심은 뒤에 옮깁니다.
    LANDMARKS 의 자리를 고치면 온 맵의 풀과 나무가 새로 흩어지므로, 다 만든 맵에서 물건 하나만 옮길 때 씁니다."""
    shifts = getattr(m, "SHIFTS", {})
    lost = [key for key in shifts if not any(tuple(row[:3]) in (key, (key[0], *(shifts[key] or key[1:]))) for row in live)]
    assert not [key for key in lost if shifts[key]], f"{m.NAME}: 옮길 물건이 없습니다 {lost}"
    return [[row[0], *shifts.get(tuple(row[:3]), row[1:3]), *row[3:]] for row in live if shifts.get(tuple(row[:3]), True)]


def write(m, live, walk, out):
    """맵 json 을 씁니다. live 는 땅과 함께 자란 물건들이고, 그 수를 grown 에 적어 두어 표만 다시 쓸 때(tell) 골라냅니다."""
    live = trodden(shifted(m, live), walk)
    data = {"picture": f"{m.NAME}.webp", "walk": f"{m.NAME}_walk.png", "water": f"{m.NAME}_water.png", "sky": "ffffff", "size": [m.W, m.H], "zones": {}, "grown": len(live)} | ({"turf": f"{m.NAME}_turf.png"} if getattr(m, "WIND", False) else {}) | m.DATA
    data["props"] = live + data.get("props", [])
    check(data, walk)
    for name, change in ({m.NAME: {}} | getattr(m, "ALSO", {})).items():
        one = data | change
        swap = one.pop("trade", None) or {}      # 같은 자리에서 그림만 바꿀 물건들 {이름: 바꿀 이름, 치우려면 None}
        assert set(swap) <= {row[0] for row in one["props"]}, f"{name}: 바꿀 물건이 없습니다 {set(swap)}"
        one["props"] = [[swap.get(row[0], row[0]), *row[1:]] for row in one["props"] if swap.get(row[0], row[0]) is not None]
        json.dump({k: v for k, v in one.items() if v is not None}, open(Path(out) / f"{name}.json", "w"), ensure_ascii=False, separators=(",", ":"))


def tell(m, out):
    """땅과 물건은 그대로 두고 표에 적은 것(DATA, ALSO)만 다시 씁니다. 대사나 사람의 자리를 고칠 때 씁니다(1초). 땅, 길, 물건의 자리를 고쳤으면 make 로 다시 그려야 합니다."""
    old = json.load(open(Path(out) / f"{m.NAME}.json"))
    walk = cv2.resize(cv2.imread(str(Path(out) / old["walk"]), 0), (m.W, m.H), interpolation=cv2.INTER_NEAREST) > 0
    write(m, old["props"][:old.get("grown", len(old["props"]))], walk, out)


def check(data, walk):
    """적과 물건과 쉼터가 걸을 수 있는 자리에 있는지, 쉼터가 무리에게서 떨어져 있는지 봅니다. 어긋나면 파일을 쓰지 않고 끝납니다."""
    foes = [(e[0], e[1], e[2]) for f in data["fights"] for e in f["enemies"]]
    camps = [("쉼터", x, y) for x, y in data.get("camps", [])]
    bad = [f"{name} ({x}, {y}) 가 걸을 수 없는 자리에 있음" for name, x, y in foes + camps + [tuple(i[:3]) for i in data["items"]] if not walk[y - 20:y + 21, x - 30:x + 31].all()]
    bad += [f"쉼터 ({cx}, {cy}) 가 {name} ({x}, {y}) 와 너무 가까움" for _, cx, cy in camps for name, x, y in foes if np.hypot(cx - x, (cy - y) / 0.77) < 430]
    if bad:
        raise SystemExit("\n".join(bad))


_light = {}


def light_of(land):
    if id(land) not in _light:
        _light[id(land)] = Light(land)
    return _light[id(land)]


def run(m):
    """표를 적은 파일의 끝에서 부릅니다."""
    if "--plan" in sys.argv:
        plan(m, sys.argv[sys.argv.index("--plan") + 1])
    elif "--tell" in sys.argv:
        tell(m, sys.argv[sys.argv.index("--tell") + 1])
    elif "--seen" in sys.argv:      # 땅은 그대로 두고, 눈에 보이는 것의 지도만 다시 씁니다(hems.py)
        look(m, sys.argv[1])
    elif "--seal" in sys.argv:      # 땅은 그대로 두고, 이미 그려 둔 걸을 자리에서 구석만 뺍니다
        seal(m, sys.argv[sys.argv.index("--seal") + 1])
    else:
        make(m, sys.argv[1], sys.argv[2])
        if getattr(m, "SEAL", False):
            seal(m, sys.argv[2])
