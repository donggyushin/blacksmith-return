"""땅을 눈으로 덮습니다(첫눈 언덕. first_snow.py 가 씁니다). journey_ground.py 의 band 가 풀과 길과 절벽을 다 그린 뒤에 cover 를 부릅니다.

눈의 빛깔은 흰색 한 가지가 아닙니다. 볕을 받는 정도(0~1)를 자리마다 셈해 TONES 의 빛깔로 바꿉니다: 그늘은 하늘색과 연보라, 볕은 미색입니다. 본보기는 그림 폴더의 snow/kit/concept_field.png 입니다.
    땅의 기울기(relief) + 너울과 바람결(가로로 길쭉한 물결) + 드리운 그늘 + 촘촘한 반짝임(눈 알갱이)
가장 밝은 빛깔도 245 를 넘지 않습니다. 사람과 눈뭉치가 눈밭에 묻히지 않게 하는 값이니 더 밝게 하지 않습니다.
눈이 쌓인 정도는 land.snow(0 맨땅 ~ 1 넘게 두껍게 덮임)에, 바위 대신 눈 둔치로 그릴 데는 land.bank 에 맵의 표가 적어 둡니다(sunny). 0.5 를 넘는 데가 눈이고, 그 아래에서는 풀 위에 희끗희끗 앉기만 합니다.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import journey_ground
from journey_ground import noise, smooth

# 볕을 받는 정도 → 빛깔
TONES = [(0.00, (140, 150, 212)), (0.16, (162, 170, 222)), (0.32, (184, 189, 231)), (0.46, (201, 203, 236)), (0.58, (213, 213, 238)), (0.70, (223, 221, 239)), (0.82, (232, 229, 240)), (0.92, (239, 236, 239)), (1.00, (244, 241, 236))]
BEST = 244                                             # 이보다 밝은 점은 없습니다
LIP = np.array([160, 172, 222], np.float32)            # 눈이 끝나는 남쪽 가장자리의 두께
PITCH = 4                                              # 눈의 굴곡은 네 점마다 셉니다
PLAIN = 0.60                                           # 평평한 눈밭이 볕을 받는 정도


def tint(value):
    """볕을 받는 정도를 눈의 빛깔로."""
    at = [one[0] for one in TONES]
    return np.dstack([np.interp(value, at, [one[1][k] for one in TONES]) for k in range(3)]).astype(np.float32)


def relief(land):
    """땅의 기울기가 볕을 받는 정도. 네 점마다 적어 둡니다. 왼쪽 위의 햇살이라, 왼쪽이나 북쪽을 보는 비탈이 밝습니다."""
    a = cv2.GaussianBlur(np.maximum(land.L[::PITCH, ::PITCH], -60), (0, 0), 6.0)
    gx, gv = cv2.Sobel(a, cv2.CV_32F, 1, 0, ksize=3) / 8 / PITCH, cv2.Sobel(a, cv2.CV_32F, 0, 1, ksize=3) / 8 / PITCH
    land.relief = np.clip(gx * 1.15 + gv * 0.95, -0.35, 0.35).astype(np.float32)


def read(a, x, v):
    """네 점마다 적어 둔 것을 맵의 자리로 읽습니다."""
    return cv2.remap(a, x / PITCH, v / PITCH, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


def grains(x, v, cell=4, seed=116):
    """눈 알갱이의 반짝임 0~1. 한두 점짜리 알갱이가 cell 점마다 하나씩, 자리를 흩뜨려 놓입니다."""
    size = 512
    r = np.random.default_rng(seed)
    dx, dy, bright, wide = (r.random((size, size), np.float32) for _ in range(4))
    row = (v // cell).astype(np.int32)
    shifted = x + (row % 2) * cell * 0.5
    col = (shifted // cell).astype(np.int32)
    i, j = row % size, col % size
    px, py = shifted - col * cell - np.floor(dx[i, j] * (cell - 1)), v - row * cell - np.floor(dy[i, j] * (cell - 1))
    return ((px >= 0) & (px < 1.5 + (wide[i, j] > 0.45)) & (py >= 0) & (py < 1)) * bright[i, j]


def drifts(x, v):
    """바람이 쓸어 놓은 낮은 눈두둑. 등성이를 따라 위쪽은 볕을 받고 아래쪽은 그늘집니다. 등성이는 또렷하고 거기서 멀어질수록 스러집니다."""
    out = np.zeros(x.shape, np.float32)
    for tall, wide, lean, seed, much in ((150, 0.30, 0.10, 130, 0.105), (62, 0.34, 0.16, 131, 0.060)):
        def crest(down):
            n = noise(x * wide + lean * (v + down), v + down, tall, seed) + 0.16 * noise(x * 0.8, v + down, tall * 0.24, seed + 10)
            return np.exp(-np.abs(n) * 2.4)
        step = tall * 0.05
        out += much * np.clip((crest(step) - crest(-step)) * 2.6, -1, 1) * smooth(noise(x * 0.5, v, tall * 2.2, seed + 20), -0.9, 0.9)
    return out


def white(land, x, v, spots, shade):
    """눈의 빛깔."""
    value = PLAIN + 0.55 * read(land.relief, x, v) + drifts(x, v)
    value = value + 0.048 * noise(x * 0.42 + 0.05 * v, v, 210, 101) + 0.036 * noise(x * 0.34 + 0.07 * v, v, 86, 102)      # 너울
    value = value + 0.030 * noise(x * 0.24 + 0.05 * v, v, 30, 106) + 0.024 * noise(x * 0.30 + 0.09 * v, v, 12, 107) + 0.014 * noise(x, v, 2.2, 109)      # 바람결
    if hasattr(land.m, "combed"):                                  # 그 맵만의 눈결(blizzard_pass.py)
        value = value + land.m.combed(x, v)
    value = np.clip(value, 0.24, 0.94)
    dim = np.clip(shade, 0, 1)
    value = value * (1 - 0.62 * dim) + 0.10 * dim
    spark = grains(x, v)
    value = value + (spark > 0.25) * (0.03 + 0.05 * spark) + (spark > 0.78) * (0.05 + 0.16 * smooth(value, 0.35, 0.85))
    return tint(np.round(value * 48) / 48)


def ragged(x, v):
    """눈이 끝나는 가장자리의 들쭉날쭉함."""
    return 0.16 * noise(x, v * 1.35, 74, 111) + 0.085 * noise(x, v * 1.35, 24, 112) + 0.045 * noise(x, v * 1.35, 8, 113)


def snowed(rock):
    """바위벽의 무늬에서 위를 보는 턱마다 눈을 얹습니다."""
    light = rock @ np.array([0.30, 0.59, 0.11], np.float32)
    soft = cv2.GaussianBlur(light, (0, 0), 1.6)
    shelf = cv2.GaussianBlur(smooth(soft - np.roll(soft, 5, 0), 9, 26), (0, 0), 1.0)      # 위보다 밝아지는 데가 돌의 윗면입니다
    a = (rock * 0.36 + light[..., None] * 0.64) * np.array([0.94, 0.96, 1.14], np.float32) + 6
    k = (np.round(smooth(shelf, 0.22, 0.60) * 3) / 3)[..., None]
    top = np.where((shelf > 0.72)[..., None], np.array([238, 235, 240], np.float32), np.array([204, 207, 237], np.float32))
    return a * (1 - k) + top * k


def cover(land, image, rows, spots, shade):
    """띠 하나에 눈을 덮습니다. image 는 풀과 길과 절벽을 다 그린 그림입니다."""
    see = land.view
    pick, cols, wall = see.pick[rows], see.cols[rows], see.wall[rows]
    if hasattr(land, "bank"):                                      # 가파르지만 깎아지르지는 않은 둔치에는 눈이 붙어 있습니다
        soft = (see.steep[pick, cols] < 30) | (see.ledge[rows] - see.foot[rows] < 64)
        wall = wall & ~(land.bank[pick, cols] & soft)
    x, v = cols.astype(np.float32), pick.astype(np.float32)
    deep = land.L.shape[0] - 1

    def much(down=0):
        """눈이 쌓인 정도. down 만큼 남쪽의 것."""
        return land.snow[np.clip(pick + down, 0, deep), cols] + ragged(x, v + down)
    here = much()
    snow = (here > 0.5) & ~wall
    # 풀 위에 희끗희끗 앉은 눈
    dust = smooth(here, 0.16, 0.50) * smooth(0.55 * spots(26, 114) + 0.45 * spots(7, 115), -0.7, 0.9)
    dust = (np.round(dust * 4) / 4 * (here <= 0.5) * ~wall)[..., None]
    image = image * (1 - 0.62 * dust) + np.array([222, 224, 241], np.float32) * 0.62 * dust
    pale = white(land, x, v, spots, shade)
    image = np.where(snow[..., None], pale, image)
    thin = (here > 0.5) & (here < 0.60) & ~wall                    # 눈이 얇은 가장자리로 풀빛이 비칩니다
    image = np.where(thin[..., None], image * np.array([0.965, 0.985, 0.965], np.float32), image)
    lip = snow & (much(7) <= 0.5)                                  # 남쪽 가장자리에는 눈의 두께가 보입니다
    fine = land.soft[pick, cols] if hasattr(land, "soft") else np.zeros(snow.shape, bool)      # 여기서는 두께를 얇고 옅게 그립니다
    rim = np.where(fine, np.where(snow & (much(2) <= 0.5), 0.85, np.where(snow & (much(4) <= 0.5), 0.42, 0.0)), lip)[..., None]
    image = image * (1 - rim) + LIP * rim
    under = ~snow & ~wall & (np.where(fine, much(-3), much(-6)) > 0.5)      # 그 밑에 드리운 그늘
    image = np.where(under[..., None], image * np.array([0.68, 0.70, 0.86], np.float32), image)
    edge = see.side[rows] & wall & (here > 0.5)                           # 옆에서 몇 점만 보이는 벼랑의 옆면. 검은 선이 되지 않게 눈빛을 섞습니다
    image = np.where(edge[..., None], image * 0.16 + np.array([158, 168, 220], np.float32) * 0.84, image)

    def sky(up):
        """up 만큼 위가 벼랑 너머의 하늘인 자리."""
        y0 = rows.start - up
        part = see.open[max(y0, 0):rows.stop - up]
        return np.vstack([np.zeros((max(-y0, 0), part.shape[1]), bool), part]) & ~see.open[rows]
    image = np.where((sky(14) & snow)[..., None], image + (np.array([246, 243, 240], np.float32) - image) * 0.38, image)      # 벼랑의 끝은 둥글게 넘어가며 볕을 받고, 마지막 두 점은 그늘져 먼 비탈의 눈과 갈라져 보입니다
    image = np.where((sky(2) & snow)[..., None], np.array([172, 181, 226], np.float32), image)
    # 절벽의 위 끝에는 눈이 도톰하게 넘쳐 있습니다
    down = np.maximum(see.ledge[rows] - see.lift[rows], 0)
    lap = np.clip(19 + 9 * noise(x, np.zeros_like(x), 48, 120) + 5 * noise(x, np.zeros_like(x), 15, 121), 7, 44) * np.where(see.ledge[rows] - see.foot[rows] < 46, 0.5, 1.0)
    full = wall & ~see.side[rows] & (here > 0.5)
    left, right = (np.roll(np.where(wall, see.ledge[rows], np.nan), k, 1) for k in (4, -4))      # 네 점 왼쪽과 오른쪽의 벽의 위 끝
    lean = full & (down < lap + 9) & (np.fmax(np.abs(see.ledge[rows] - left), np.abs(right - see.ledge[rows])) > 36)
    full &= ~lean
    roll = np.clip(down / np.maximum(lap, 1), 0, 2)
    image = np.where((full & (roll < 1))[..., None], tint(0.86 - 0.52 * roll ** 2 - 0.25 * np.clip(shade, 0, 1)), image)
    image = np.where((full & (roll >= 1) & (down < lap + 9))[..., None], image * np.array([0.62, 0.64, 0.80], np.float32), image)
    # 벽의 모서리가 거의 곧추서서 위 끝이 몇 점 사이에 뚝 떨어지는 데에는 눈이 얹힐 턱이 없습니다. 흰 띠가 내려오지 않게, 벽이 높은 쪽의 옆 그림을 이어 붙입니다
    beside = np.where((np.nan_to_num(left, nan=-1e9) >= np.nan_to_num(right, nan=-1e9))[..., None], np.roll(image, 14, 1), np.roll(image, -14, 1))
    image = np.where(lean[..., None], beside, image)
    return np.minimum(image, BEST)


def shadows(image, garden, cast, dim):
    """나무와 바위와 울타리의 그림자가 눈밭에 길게 눕습니다. 물건의 그림을 눕혀 만들고, 겹친 데가 더 어두워지지 않게 한 장에 모아 한 번만 칠합니다.
    cast 는 키 1 만큼의 그늘이 땅에서 오른쪽과 아래로 뻗는 만큼, dim 은 그늘진 눈의 빛깔(곱함)입니다."""
    H, W = image.shape[:2]
    gloom = np.zeros((H, W), np.float32)
    for name, x, y, flip in garden.rows:
        a, foot, _ = journey_ground.flipped(name, flip)
        tall = int(foot[1])
        if tall < 44 or "bloom" in name or "grass" in name:
            continue
        solid = cv2.blur((a[:tall + 1, :, 3] > 127).astype(np.float32), (3, 7))
        w, h = int(a.shape[1] + tall * cast[0]) + 8, int(tall * cast[1]) + 12
        lay = cv2.warpAffine(solid, np.float32([[1, -cast[0], tall * cast[0]], [0, -cast[1], tall * cast[1] + 4]]), (w, h), flags=cv2.INTER_LINEAR)
        x0, y0 = x - int(foot[0]), y - 8
        l, t, r, b = max(x0, 0), max(y0, 0), min(x0 + w, W), min(y0 + h, H)
        if l >= r or t >= b:
            continue
        gy, gx = np.mgrid[t:b, l:r].astype(np.float32)
        part = lay[t - y0:b - y0, l - x0:r - x0] + 0.16 * noise(gx, gy * 1.6, 17, 141) + 0.07 * noise(gx, gy * 1.6, 5, 142)      # 잎 사이로 새는 볕의 얼룩
        dark = smooth(part, 0.34, 0.58) * (1 - 0.35 * (gy - y0) / h)
        gloom[t:b, l:r] = np.maximum(gloom[t:b, l:r], dark)
        wide = max(journey_ground.piece(name)[2] * 1.15, a.shape[1] * 0.20)      # 밑동 둘레의 짙은 그늘
        l, t, r, b = max(int(x - wide), 0), max(int(y - wide * 0.36), 0), min(int(x + wide * 1.3) + 1, W), min(int(y + wide * 0.36) + 1, H)
        if l < r and t < b:
            gy, gx = np.mgrid[t:b, l:r].astype(np.float32)
            d = np.hypot((gx - x - wide * 0.15) / (wide * 1.15), (gy - y) / (wide * 0.36))
            gloom[t:b, l:r] = np.maximum(gloom[t:b, l:r], 1.35 * smooth(1 - d, 0, 0.30))
    few, label, stats, _ = cv2.connectedComponentsWithStats((gloom > 0.25).astype(np.uint8))
    gloom[np.isin(label, 1 + np.where(stats[1:, cv2.CC_STAT_AREA] < 420)[0])] = 0      # 잎 끝에서 떨어져 나온 작은 얼룩은 눈밭의 때처럼 보입니다
    gloom *= garden.solid
    for y in range(0, H, 400):
        part = gloom[y:y + 400, :, None]
        image[y:y + 400] = (image[y:y + 400] * (1 - part * (1 - dim))).astype(np.uint8)
