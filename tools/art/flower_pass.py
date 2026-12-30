"""첫 마을을 떠난 첫날의 땅 「들꽃 고개」(flower_pass)의 표입니다(기획서 4.7.5). 땅을 그리는 방법은 journey_ground.py, 물건은 pass_props.py 에 있습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/flower_pass.py <재료 폴더들> game/assets/map [--plan <그림>]

남쪽 끝에서 북쪽을 보고 시작해, 굽이굽이 북쪽으로 오릅니다. 아침에 떠나 해 질 녘에 고갯마루에 닿습니다.
    어귀(start, 높이 0) → 돌아보는 언덕(look, 150. 서쪽이 트여 떠나온 마을이 내려다보임) → 들꽃 초원(field, 210. 이 맵에서 가장 넓은 곳, 외딴 큰 나무)
    → 개울과 통나무 다리(bridge) → 부러진 숲(gap)과 큰 빈터(arena, 330) → 굽은 비탈 → 고갯마루(pass, 520. 북쪽이 트여 닷새의 길이 보임) → 샘가의 야영지(camp, 430) → 북쪽 끝(exit)
곁길 셋: 초원 남동쪽의 산딸기 골(berry), 개울을 거슬러 오른 폭포 웅덩이의 향초(herb), 빈터 서쪽 어두운 숲의 버섯(shroom. 여기서도 서쪽이 내려다보임)
좌표는 (x, 화면 y) 이고, 땅의 모양(TERRACES, SKY, RAMPS, CREEKS, LAKES)만 (x, v) 입니다: 화면의 y = v - 높이. up 이 바꿔 줍니다.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import journey_ground
import pass_fights
import pass_props
import pass_story
from journey_ground import smooth

NAME = "flower_pass"
W, H, VH = 6700, 5400, 6150
REACH = ["start"]
PROPS, PROPS_BY = pass_props.PROPS, pass_props


def up(level, points):
    """화면의 자리들을 그 높이의 땅의 자리(x, v)로 바꿉니다."""
    return [(x, y + level) for x, y in points]


# --- 배치 --------------------------------------------------------------------
# 자리: (x, 화면 y, 높이, 가로 반지름, 세로 반지름)
SPOTS = {
    "start": (2560, 5180, 0, 430, 200), "bend": (2230, 5080, 0, 260, 130),
    "hill": (1410, 4480, 150, 400, 210), "look": (1190, 4440, 150, 250, 140),
    "field_w": (2050, 3920, 210, 640, 300), "field": (3280, 3960, 210, 1260, 510), "field_e": (4560, 3980, 210, 720, 380), "shore": (4300, 3570, 210, 500, 130), "berry": (5760, 4330, 210, 330, 180),
    "bridge_s": (5080, 3710, 210, 220, 110), "bridge_n": (5080, 3310, 210, 210, 90), "herb": (5620, 3290, 210, 300, 105),
    "gap": (4900, 2560, 330, 270, 330), "arena": (3440, 2240, 330, 1000, 560), "arena_w": (2960, 2240, 330, 640, 540), "arena_e": (3920, 2240, 330, 640, 540), "bed": (3000, 1860, 330, 330, 190), "shroom": (1640, 2590, 330, 350, 170),
    "foot": (2230, 2070, 330, 260, 150),
    "pass_w": (2640, 1090, 520, 440, 190), "pass": (3380, 1040, 520, 620, 200), "brow": (3300, 930, 520, 300, 130), "pass_e": (4060, 1070, 520, 360, 170),
    "camp": (5160, 1480, 430, 640, 330), "range": (5640, 1500, 430, 330, 240), "exit": (5650, 560, 430, 170, 330),
}
# 높은 땅: (높이, 가장자리 (x, v))
TERRACES = [
    (150, up(150, [(930, 4420), (970, 4560), (1090, 4650), (1350, 4740), (1600, 4800), (1850, 4780), (2080, 4700), (2160, 4500), (2060, 4300), (1800, 4100), (1500, 4060), (1290, 4110), (1120, 4240), (990, 4310)])),
    (210, up(210, [(900, 3480), (910, 3700), (1000, 3740), (1190, 3745), (1260, 3900), (1290, 4040), (1480, 4130), (1780, 4220), (2080, 4380), (2450, 4540), (2900, 4590), (3400, 4565), (3900, 4600), (4400, 4550), (4900, 4490), (5250, 4600), (5700, 4660), (6150, 4600), (6900, 4560), (6900, 1900), (1280, 1900), (1130, 3000)])),
    (330, up(330, [(1220, 2450), (1240, 2720), (1460, 2860), (2000, 2940), (2600, 2990), (3200, 2960), (3800, 3000), (4300, 2970), (4800, 2940), (5200, 2900), (5600, 2940), (6900, 2880), (6900, 1470), (2200, 1470), (2090, 1230), (1500, 1230), (1350, 1470), (1330, 2000)])),
    (420, up(420, [(5480, 2420), (5560, 2800), (5700, 2960), (6050, 2990), (6400, 2960), (6900, 2980), (6900, 1700), (5700, 1750), (5520, 2050)])),
    (430, up(430, [(4420, 1085), (4370, 1180), (4380, 1500), (4520, 1760), (4800, 1900), (5200, 1935), (5650, 1900), (6000, 1870), (6300, 1760), (6350, 900), (6300, -900), (5380, -900), (5395, 60), (5335, 190), (5418, 320), (5362, 470), (5448, 610), (5392, 735), (5440, 850), (5262, 1005), (4900, 1040), (4640, 1090)])),
    (520, up(520, [(2060, 960), (1800, 1000), (1700, 1180), (1800, 1330), (2150, 1400), (2500, 1450), (3000, 1420), (3500, 1450), (4000, 1430), (4350, 1390), (4480, 1240), (4440, 1020), (4100, 930), (3640, 900), (3520, 840), (3300, 800), (3070, 835), (2940, 900), (2600, 930), (2250, 940)])),
    (640, up(640, [(500, -900), (560, 900), (800, 1300), (1100, 1580), (1400, 1640), (1580, 1540), (1660, 1300), (1780, 1080), (2060, 960), (2092, 890), (2022, 800), (2070, 700), (1985, 560), (1990, 300), (1950, -900)])),
    (600, up(600, [(5900, -900), (5880, 300), (5900, 800), (6050, 1100), (6120, 1500), (6300, 1760), (6900, 1760), (6900, -900)])),
]
# 완만한 둔덕(걷는 데는 상관없음). 넓은 초원이 너울져 보이게 합니다. BED 는 큰 괴물이 웅크리고 자던 움푹한 자리의 한가운데(hollow 가 그림)
BED = (2980, 1815)
MOUNDS = [
    (x, y + 210, rx, rv, tall) for x, y, rx, rv, tall in
    [(1980, 3700, 420, 240, 34), (2560, 4320, 380, 210, 30), (2820, 3740, 460, 230, 38), (3480, 4020, 360, 200, 26), (3940, 4330, 420, 220, 34), (4060, 3760, 360, 190, 24), (4700, 4180, 380, 220, 32), (4880, 3860, 260, 150, 18), (5750, 4200, 300, 160, 24)]
] + [(3560, 2560 + 330, 380, 180, 20), (4120, 2060 + 330, 340, 190, 20)]
# 절벽 너머: 이 안에서 높은 땅이 아닌 곳은 비어 있습니다. 서쪽으로는 떠나온 마을이, 고갯마루의 북쪽으로는 앞으로 갈 땅이 보입니다
SKY = [(-400, -400), (5700, -400), (5700, 1500), (4900, 1750), (2300, 1750), (1500, 2300), (1440, 3200), (1330, 4100), (1420, 4760), (1560, 4990), (1590, 5200), (1540, 5450), (1500, 6500), (-400, 6500)]
RAMPS = [
    ("grass", 220, [(1800, 2330, 334), (1768, 2180, 388), (1748, 2010, 446), (1800, 1890, 482), (1950, 1765, 516)]),      # 굽은 비탈의 서쪽 옆
    ("grass", 150, [(2170, 2330, 332), (2070, 2210, 368), (2015, 2110, 398)]),                                                   # 굽은 비탈의 밑, 절벽이 시작되는 자리
    ("grass", 200, [(4930, 3490, 212), (4880, 3340, 258), (4800, 3190, 330)]),                                                   # 다리 북쪽 비탈의 서쪽 옆
    ("dirt", 210, [(2180, 5060, 0), (1980, 4920, 60), (1760, 4760, 150)]),
    ("dirt", 220, [(1430, 4470, 150), (1500, 4330, 180), (1660, 4200, 210)]),
    ("dirt", 210, [(5060, 3480, 210), (4990, 3340, 260), (4900, 3170, 330)]),
    ("dirt", 210, [(2160, 2340, 330), (1900, 2170, 390), (1880, 1990, 450), (2060, 1860, 500), (2300, 1740, 520)]),
    ("dirt", 230, [(4280, 1690, 520), (4500, 1710, 480), (4760, 1780, 430)]),
]
# 이어지는 길: (자리, 자리, 휨, 흙길의 너비 절반). 마을에서 멀어질수록 사람이 덜 다녀 좁아집니다
TRAILS = [
    ((2580, 5560, 0), "start", 0), ("start", (2180, 5060, 0), 10), ((1760, 4610, 150), "hill", 0), ("hill", "look", 20, 56), ("hill", (1430, 4320, 150), 0),
    ((1660, 3990, 210), "field_w", 0, 66), ("field_w", (2620, 4120, 210), 40, 62), ((2620, 4120, 210), (3420, 4180, 210), 30, 62), ((3420, 4180, 210), (4240, 4000, 210), 30, 62), ((4240, 4000, 210), "bridge_s", 20, 62),
    ((4640, 3920, 210), "berry", 90, 46), ((4060, 4030, 210), "shore", 0, 46), ("bridge_s", "bridge_n", 0), ("bridge_n", (5060, 3270, 210), 0), ("bridge_n", "herb", 10, 40),
    ((4900, 2840, 330), "gap", 0, 66), ("gap", (4700, 2320, 330), 0, 66), ((4700, 2320, 330), "arena", -30, 60), ("arena", "foot", 20, 60), ("foot", (2160, 2010, 330), 0, 66), ((2760, 2440, 330), "shroom", 60, 40),
    ((2300, 1220, 520), "pass_w", 0, 62), ("pass_w", "pass", 10, 60), ("pass", "pass_e", 10, 60), ("pass_e", (4280, 1170, 520), 0, 62), ((4760, 1350, 430), (5190, 1322, 430), 0, 58), ((5190, 1322, 430), (5430, 1284, 430), 0, 56), ((5430, 1284, 430), (5600, 1080, 430), 22, 56), ((5600, 1080, 430), "exit", 0, 56), ("exit", (5660, 60, 430), 0, 56),
]
CREEKS = [
    (46, up(420, [(6150, 2500), (6080, 2750), (6060, 2990)])),
    (70, up(210, [(5900, 3400), (5600, 3500), (5080, 3510), (4600, 3400), (4050, 3340), (3400, 3300), (2700, 3330), (2050, 3360), (1600, 3420), (1250, 3500), (1090, 3600), (1080, 3760)])),
]
LAKES = [(6060, 3330 + 210, 270, 92)]
FORDS = []
FALLS = [(6060, 48, 2990, 3270), (1085, 62, 3742, 4700, 180)]
BRIDGE = (5080, 3510)                                  # 통나무 다리의 한가운데(화면). 남북으로 놓입니다
DECKS = [(5024, 3340, 5136, 3692)]
BAKED = [("log_bridge", BRIDGE[0], BRIDGE[1] + 190), ("den_campfire", pass_story.FIRE[0], pass_story.FIRE[1] + 27)]      # 통나무 다리와, 먼저 지나간 나그네들이 불을 피우던 자리

# 손으로 놓는 물건: (이름, x, 화면 y, 뒤집기)
LANDMARKS = [
    # 어귀와 돌아보는 언덕
    ("oak_a", 2990, 5030, False), ("oak_b", 2120, 5300, True), ("rock_b", 2840, 5060, False), ("log_seat_a", 1180, 4390, False), ("oak_a", 1790, 4290, True), ("rock_a", 1350, 4310, False),
    # 들꽃 초원
    ("lone_tree", 3480, 3990, False), ("hornet_nest", 3764, 4000, False), ("rock_c", 2420, 3850, False), ("rock_b", 4180, 4180, True), ("rock_a", 2960, 4250, False), ("rock_d", 3730, 4060, False), ("rock_d", 3240, 4070, True), ("log_moss", 4470, 3660, False),
    # 개울과 산딸기 골
    ("log_seat_b", 4190, 3560, False), ("rock_d", 4420, 3540, False),
    ("helm_nest", 5920, 4250, False), ("berry_bush", 5700, 4210, False), ("berry_bush", 5990, 4350, True), ("berry_bush", 5560, 4250, True), ("herb_tuft", 5760, 3240, False), ("herb_tuft", 5660, 3225, True), ("herb_tuft", 5850, 3290, False),
    # 부러진 숲: 다리를 건너자마자 보이는 둘(여기서 걸으며 나누는 말이 시작됩니다)과, 어귀의 양옆과 빈터. 싸움터(ARENA) 안에 선 것은 큰 괴물이 들이받을 것들입니다
    ("snapped_b", 4800, 3070, False), ("snapped_a", 5195, 3165, False),
    ("snapped_a", 4690, 2700, False), ("snapped_b", 5160, 2470, False), ("snapped_c", 4620, 2500, False), ("snapped_b", 5130, 2700, True), ("fallen_a", 5210, 2290, False), ("fallen_b", 4540, 2780, True), ("clawed_tree", 4450, 2090, False), ("snapped_a", 4690, 2080, True),
    ("clawed_rock", 3960, 2080, False), ("rock_c", 2760, 2360, False), ("clawed_tree", 3380, 1980, True), ("snapped_a", 3090, 2560, True), ("snapped_c", 3700, 2540, True), ("rock_c", 4250, 2430, True),
    ("bush_b", 1992, 1778, False), ("fern_a", 2062, 1790, True),      # 굽은 비탈 밑에서 절벽이 시작되는 뾰족한 끝을 가립니다
    ("fallen_a", 2540, 2700, True), ("fallen_b", 3560, 1740, False), ("snapped_b", 2520, 1790, False), ("clawed_tree", 2420, 1830, True), ("snapped_a", 3960, 1740, False),
    ("shroom_small_a", 2660, 1790, False), ("shroom_small_b", 2770, 1950, True), ("shroom_small_c", 3250, 1950, False), ("shroom_small_a", 3300, 1815, True), ("shroom_small_b", 3225, 1712, False), ("shroom_small_c", 2775, 1700, True), ("log_moss", 2620, 1940, True),
    ("forage_shroom", 1560, 2520, False), ("forage_shroom", 1700, 2500, True), ("forage_shroom", 1470, 2570, True), ("log_moss", 1630, 2480, False),
    # 고갯마루와 야영지
    ("cairn", 3600, 955, False), ("rock_c", 2520, 985, False), ("rock_a", 3900, 965, True), ("frost_a", 2640, 978, False), ("frost_b", 2430, 1012, True), ("frost_a", 3010, 925, True), ("frost_b", 3700, 962, False), ("frost_a", 3985, 968, False), ("frost_b", 4200, 985, True), ("frost_b", 5520, 700, False), ("frost_a", 5790, 420, True),
    ("camp_tree", 4960, 1195, False), ("spring", 5330, 1200, False), ("wall_a", 4720, 1205, False), ("wall_c", 4530, 1410, False), ("wall_b", 4590, 1600, False), ("wall_a", 4900, 1830, True), ("wall_b", 5330, 1860, False), ("wall_b", 5900, 1380, True),
]
# 싸움터. 물건과 적은 아직 놓지 않았고 자리만 적어 둡니다(맵 json 의 later. 게임은 읽지 않습니다). 야영지의 자리는 pass_story.py 에 있습니다
ARENA = [2690, 1765, 1500, 950]                        # 큰 괴물의 싸움터 [왼쪽, 위, 너비, 높이]. 이 네모는 모두 걸을 수 있습니다(선 물건만 빼고)
# 바닥의 흙이 드러난 자리: 잠자리와, 빈터에 짓밟힌 자국 (x, y, 가로, 세로)
BARE = [(*BED, 250, 116), (3880, 2560, 170, 66), (3240, 2440, 130, 54), (4230, 2110, 120, 56)]


def blob(x, y, rx, ry, lift, seed):
    """울퉁불퉁하게 둥근 자리를 이루는 점들."""
    r = np.random.default_rng(seed)
    turn = np.linspace(0, 2 * np.pi, 26, endpoint=False)
    wave = 1 + sum(r.uniform(0.03, 0.10) * np.sin(k * turn + r.uniform(0, 6.28)) for k in (2, 3, 5))
    return [(x + rx * w * np.cos(a), y + ry * w * np.sin(a), lift) for a, w in zip(turn, wave)]


PATCHES = {"t_path": [blob(x, y, rx, ry, 330, k) for k, (x, y, rx, ry) in enumerate(BARE)] + [blob(*pass_story.FIRE, 116, 58, 430, 8)]}      # 끝의 것은 모닥불 밑의 다져진 흙
BLOCKS = [[(BED[0] + x, BED[1] + y) for x, y in [(-250, -18), (-215, -72), (-140, -118), (-50, -150), (60, -150), (150, -118), (220, -72), (255, -18), (170, -42), (80, -62), (-80, -62), (-170, -42)]]]      # 움푹한 자리의 위쪽에 드러난 흙벽
SEAL = True
# 큰 괴물의 발자국이 지나간 길(화면). 잠자리에서 일어나 빈터를 가로질러, 나무를 꺾으며 어귀 쪽 숲으로 갔습니다
TRACKS = [[(3170, 1950), (3400, 2110), (3720, 2230), (4100, 2220), (4440, 2330), (4700, 2470), (4900, 2650), (5060, 2830)]]

# 긴 풀이 무리 지어 자라는 자리(화면): (x, y, 가로, 세로). 바람의 결이 지나가면 함께 눕습니다(ground.gd 의 SWAY)
TALL = [(2380, 3690, 300, 74), (2960, 4350, 300, 60), (3990, 3850, 250, 62), (4660, 4190, 270, 66), (1930, 4090, 190, 60), (2790, 3950, 210, 48), (4430, 4330, 250, 56), (3130, 3660, 240, 60), (2330, 4270, 210, 54), (3830, 4390, 220, 46), (2130, 5230, 230, 52), (2880, 5190, 170, 46), (5640, 1790, 190, 48), (4040, 1220, 210, 42), (2900, 1190, 230, 42)]

# 흩뿌리는 것: (이름들, 한 칸의 px, 나올 확률, 흙길에서 떨어질 거리, 걸을 자리를 가려도 되는 정도, 자라는 곳). 자라는 곳은 풀밭 "meadow", 숲 "forest", 고갯마루 "ridge", 산 "peak"
GROWTH = [
    (["pine_a", "pine_b", "pine_a", "oak_a"], 215, 0.97, 150, 0.02, "forest peak"), (["pine_b", "pine_c", "oak_b"], 160, 0.80, 110, 0.03, "forest peak"), (["pine_c", "pine_d"], 140, 0.45, 90, 0.05, "forest peak"),
    (["oak_a", "oak_b", "oak_a"], 300, 0.80, 190, 0.02, "meadow"), (["pine_a", "pine_b", "oak_a"], 210, 0.90, 460, 0.02, "meadow"), (["oak_b", "pine_c"], 260, 0.45, 150, 0.03, "meadow"),
    (["pine_c", "pine_d", "pine_b"], 250, 0.42, 140, 0.04, "ridge"), (["rock_a", "rock_b", "rock_d", "rock_d"], 270, 0.55, 60, 0.3, "ridge peak"),
    (["rock_a", "rock_b", "rock_d", "rock_d"], 330, 0.45, 70, 0.3, "forest meadow"), (["fern_a", "fern_b", "fern_a"], 112, 0.62, 26, 1, "forest"), (["bush_a", "bush_b"], 180, 0.42, 60, 0.5, "forest meadow"),
    (["tall_a", "tall_b", "tall_a"], 66, 0.88, 12, 1, "tall"), (["flower_white_a", "flower_blue_a"], 170, 0.45, 26, 1, "brow"),
    (["shroom_small_a", "shroom_small_b", "shroom_small_c"], 420, 0.35, 60, 1, "forest"), (["flower_white_a", "flower_lavender_a", "flower_blue_b"], 150, 0.30, 20, 1, "forest"), (["flower_white_a", "flower_lavender_b"], 190, 0.35, 24, 1, "ridge"),
]
HEDGE = [(["bush_a", "bush_b", "fern_b", "rock_d"], 170, 0.55, 0.45), (["flower_white_a", "flower_lavender_a", "flower_yellow_a", "flower_blue_a", "flower_pink_a"], 120, 0.55, 0.9)]
BANK = [(["rock_d", "rock_a", "fern_b", "bush_b"], 190, 0.55), (["flower_blue_b", "flower_white_a", "fern_a", "flower_lavender_a"], 90, 0.55)]
WIND = True
FLOW = True
HIVE = (3770, 3945, 185, 130)                          # 벌집이 매달린 자리의 둘레. 첫 싸움의 눈길이 가는 곳이라 꽃을 비웁니다
HEARTH = (pass_story.FIRE[0], pass_story.FIRE[1] - 48, 190, 158)      # 모닥불과 둘러앉는 자리. 작은 들꽃도 밟혀 없습니다
NORTH = 2350                                           # 이 자리(v)부터 북쪽으로 900px 에 걸쳐 풀빛이 서늘해집니다


def finish(land, image, at, spots, shade, grown):
    """북쪽으로 갈수록 풀빛이 조금씩 서늘해지고, 고갯마루의 그늘에는 서리가 몇 점 앉습니다."""
    cold = smooth(NORTH - at(land.V), 0, 900)
    dull = (cold * np.where(grown, 0.30, 0.16))[..., None]
    grey = (image @ np.array([0.30, 0.55, 0.15], np.float32))[..., None]
    image = (image * (1 - dull) + grey * dull) * (1 + cold[..., None] * np.array([-0.05, -0.015, 0.09], np.float32))
    patch = smooth(spots(110, 71) + 0.5 * spots(34, 72) + 1.3 * shade, 0.9, 1.7) * smooth(cold, 0.55, 0.95)
    rime = grown & (spots(3.2, 73) + 0.6 * spots(9, 74) > 2.5 - 2.0 * patch)
    return np.where((rime & (patch > 0.05))[..., None], image * 0.35 + np.array([214, 232, 244], np.float32) * 0.65, image)


# 풀밭에 흩뿌리는 아주 작은 들꽃. 큰 꽃과 같은 자리에 같은 빛깔이 모여 핍니다(journey_ground.py 의 BLOOM 과 같은 차례)
TINY = {"pink": ("tiny_11", "tiny_12", "tiny_13", "tiny_14"), "white": ("tiny_01", "tiny_02", "tiny_03"), "lavender": ("tiny_07", "tiny_08"), "yellow": ("tiny_04", "tiny_05", "tiny_06"), "blue": ("tiny_09", "tiny_10")}
SPRIG = {"pink": (244, 150, 170), "white": (250, 250, 244), "lavender": (186, 150, 232), "yellow": (252, 214, 74), "blue": (104, 142, 240)}


def tiny(name, hue):
    """작은 들꽃 한 포기. 그림이 아직 없으면 점 몇 개로 대신합니다."""
    if journey_ground.find(name):
        return journey_ground.piece(name)[0]
    a = np.zeros((16, 20, 4), np.uint8)
    for k, (x, y) in enumerate([(4, 6), (11, 3), (15, 8)][: 2 + int(name[-1]) % 2]):
        a[y + 3:14, x + 1:x + 2] = (58, 112, 40, 255)
        a[y:y + 4, x - 1:x + 4], a[y - 1:y + 5, x:x + 3] = (*SPRIG[hue], 255), (*SPRIG[hue], 255)
        a[y + 1:y + 3, x + 1:x + 3] = (250, 206, 90, 255) if hue != "yellow" else (226, 150, 40, 255)
    return a


def sow(image, garden):
    """풀밭에 작은 들꽃을 수천 포기 흩뿌리고, 큰 괴물의 발자국을 찍습니다. 땅의 그림에 굽는 것이라 게임을 느리게 하지 않습니다."""
    rng, step, hues = np.random.default_rng(31), 26, list(TINY)
    gy, gx = np.mgrid[0:H:step, 0:W:step]
    y, x = (gy + rng.uniform(0, step, gy.shape)).astype(int), (gx + rng.uniform(0, step, gx.shape)).astype(int)
    roll, pick, flip = rng.random(gy.shape), rng.integers(0, 12, gy.shape), rng.random(gy.shape) < 0.5
    X, Y = x.astype(np.float32), y.astype(np.float32) * 1.5
    n = journey_ground.noise
    thick = n(X, Y, 210, 61) + 0.4 * n(X, Y, 60, 62) + 0.25 * n(X, Y, 26, 65)
    hue = np.clip((n(X, Y, 420, 63) + 0.25 * n(X, Y, 90, 64) + 1.5) / 3 * 5, 0, 4).astype(int)
    y, x = np.clip(y, 0, H - 1), np.clip(x, 0, W - 1)
    much = np.where(y > 3000, 0.80 * smooth(thick, -0.15, 0.85) + 0.05, (0.34 * smooth(thick, 0.2, 1.1) + 0.02) * np.where(y > 1500, 1.0, 0.45))
    good = (roll < much) & garden.flat[y, x] & (garden.water[y, x] > 16) & (garden.road[y, x] < 4) & (garden.sunny[y, x] > 0.5)
    for cx, cy, rx, ry in (HIVE, HEARTH):
        good &= np.hypot((x - cx) / rx, (y - cy) / ry) > 0.95
    for i, j in np.argwhere(good):
        color = hues[hue[i, j]]
        one = tiny(TINY[color][pick[i, j] % len(TINY[color])], color)
        journey_ground.stamp(image, one[:, ::-1] if flip[i, j] else one, x[i, j] - one.shape[1] // 2, y[i, j] - one.shape[0] + 3)
    print("작은 들꽃", int(good.sum()))
    hollow(image)
    tread(image, garden.walk)
    journey_ground.shed(image, [(BRIDGE[0] - 84, BRIDGE[1] - 176), (BRIDGE[0] + 116, BRIDGE[1] - 160), (BRIDGE[0] + 158, BRIDGE[1] + 190), (BRIDGE[0] - 120, BRIDGE[1] + 196)], 0.5)      # 다리의 그늘


def hollow(image, deep=78):
    """큰 괴물이 웅크리고 자던 자리(BED). 흙이 움푹 파여, 위쪽에는 흙벽이 드러나고 그 위로 풀이 늘어지며, 아래쪽 가장자리는 볕을 받습니다. deep 은 파인 깊이(px)."""
    n = journey_ground.noise
    l, t, r, b = BED[0] - 380, BED[1] - 230, BED[0] + 380, BED[1] + 240
    y, x = np.mgrid[t:b, l:r].astype(np.float32)
    shape = np.zeros((b - t, r - l), np.uint8)
    cv2.fillPoly(shape, [np.round([(px - l, py - t) for px, py, _ in blob(*BED, 282, 138, 0, 0)]).astype(np.int32)], 1)
    far = cv2.distanceTransform(shape, cv2.DIST_L2, 5) - cv2.distanceTransform(1 - shape, cv2.DIST_L2, 5)
    rim = far + 6 * n(x, y * 1.5, 30, 81) + 2.6 * n(x, y * 1.5, 9, 82) + 1.6 * n(x, y * 1.5, 3, 83)      # 가장자리에서 안쪽으로 들어온 만큼
    hole = rim > 0
    down = np.cumsum(hole, 0).astype(np.float32)          # 위쪽 가장자리에서 아래로 내려온 만큼
    wide = np.clip(1 - ((x - BED[0]) / 292) ** 2, 0, 1) ** 0.55
    wall = deep * wide + 2.5 * n(x, np.zeros_like(x), 17, 84) + 1.5 * n(x, np.zeros_like(x), 5, 85)
    # 흙벽: 아래로 갈수록 어두워지는 겹겹의 흙과 드러난 뿌리, 박힌 돌
    grain = 0.55 * n(x, down * 1.9, 15, 86) + 0.35 * n(x, down * 1.1, 5, 87) + 0.7 - 2.3 * down / np.maximum(wall, 1)
    dirt = np.select([(grain > 0.30)[..., None], (grain > -0.35)[..., None], (grain > -0.95)[..., None]], [np.array([126, 84, 52]), np.array([98, 64, 43]), np.array([74, 48, 36])], np.array([52, 34, 30])).astype(np.float32)
    root = np.abs(n(x + 0.5 * down, down * 0.22, 21, 88)) < 0.05
    dirt = np.where((root & (down < wall * 0.62))[..., None], np.array([158, 116, 76]), dirt)
    rock = n(x, down * 1.4, 7, 89) > 1.9
    dirt = np.where(rock[..., None], np.array([128, 120, 128]), dirt)
    # 바닥: 웅크린 몸에 다져진 흙. 벽 아래와 왼쪽은 그늘지고 오른쪽과 아래쪽의 비탈은 볕을 받습니다. 빛깔은 몇 층으로 끊습니다
    under = down - wall
    gx, gy = cv2.Sobel(cv2.GaussianBlur(far, (0, 0), 16), cv2.CV_32F, 1, 0), cv2.Sobel(cv2.GaussianBlur(far, (0, 0), 16), cv2.CV_32F, 0, 1)
    faces = -(gx * 0.55 + gy * 0.85) / np.maximum(np.hypot(gx, gy), 1e-3)
    slope = 1 - smooth(far, 0, 96)
    light = 0.70 + slope * np.where(faces > 0, 0.42, 0.20) * faces - 0.34 * (1 - smooth(under, -4, 46)) + 0.035 * n(x, y * 1.5, 24, 90) + 0.02 * n(x, y * 1.5, 7, 95)
    light = np.round(light / 0.085) * 0.085
    floor = journey_ground.scatter("t_path", y, x, 50) * light[..., None] * np.array([0.98, 0.88, 0.80], np.float32)
    part = image[t:b, l:r].astype(np.float32)
    clod = (rim <= 0) & (rim > -58) & (n(x, y * 1.5, 5.5, 91) + 0.35 * n(x, y * 1.5, 40, 92) > 1.42 + 0.95 * smooth(-rim, 0, 58) - 0.35 * (y > BED[1]))      # 둘레로 튄 흙덩이
    part = np.where(cv2.dilate(clod.astype(np.uint8), np.ones((3, 1), np.uint8), anchor=(0, 0))[..., None] > 0, part * 0.62, part)
    part = np.where(clod[..., None], np.where((n(x - 1, y * 1.5 - 2, 5.5, 91) < n(x, y * 1.5, 5.5, 91))[..., None], np.array([150, 104, 66]), np.array([112, 76, 50])), part)
    part = np.where(((rim <= 0) & (rim > -5))[..., None], part * [0.74, 0.76, 0.70], part)
    low = hole & (np.roll(rim, -6, 0) <= 0) & (under > 6)                                                     # 볕을 받는 아래쪽 턱
    body = np.where((under > 0)[..., None], floor, dirt)
    body = np.where(low[..., None], np.array([238, 188, 120]), body)
    hang = np.clip(11 + 6 * n(x, np.zeros_like(x), 13, 93) + 5 * n(x, np.zeros_like(x), 4, 94), 3, 28) * wide
    grass = journey_ground.scatter("t_glade", y, x, 40) * (1.02 - 0.5 * np.clip(down / np.maximum(hang, 1), 0, 1))[..., None]
    body = np.where((down < hang)[..., None], grass, np.where(((down < hang + 7) & (under < 0))[..., None], body * 0.62, body))
    image[t:b, l:r] = np.where(hole[..., None], body, part).clip(0, 255).astype(np.uint8)


def press(image, a, l, t, rng):
    """발자국 하나를 땅의 빛깔에 섞어 찍습니다."""
    h, w = a.shape[:2]
    inside = cv2.distanceTransform((a[..., 3] > 127).astype(np.uint8), cv2.DIST_L2, 5)
    torn = cv2.resize(rng.random((h // 2 + 1, w // 2 + 1)).astype(np.float32), (w, h), interpolation=cv2.INTER_NEAREST)
    mask = (inside > 1.5 + 7.0 * torn)[..., None]
    grey = (a[..., :3] @ np.array([0.30, 0.55, 0.15], np.float32))[..., None]
    mud = (a[..., :3] * 0.62 + grey * 0.38) * np.array([0.90, 0.86, 0.80], np.float32)
    part = image[t:t + h, l:l + w].astype(np.float32)
    image[t:t + h, l:l + w] = np.where(mask, mud * 0.80 + part * 0.20, part * np.where((inside > 0)[..., None], 0.80, 1.0)).clip(0, 255).astype(np.uint8)


def tread(image, walk):
    """큰 괴물의 발자국. 왼발과 오른발이 번갈아 찍힙니다. 눌린 가장자리로 풀이 넘어와 있어 땅에 박힌 것처럼 보입니다."""
    from PIL import Image
    name = "print_brute" if journey_ground.find("print_brute") else "print_big"
    foot = Image.fromarray(journey_ground.piece(name)[0])
    if name == "print_big":
        foot = foot.resize((150, 96), Image.NEAREST)
    rng, stride, side = np.random.default_rng(8), 236, 58
    for way in TRACKS:
        gone, left = 0.0, 1
        for (x0, y0), (x1, y1) in zip(way, way[1:]):
            far = np.hypot(x1 - x0, y1 - y0)
            dx, dy = (x1 - x0) / far, (y1 - y0) / far
            while gone < far:
                x, y = x0 + dx * gone - dy * side * left, y0 + dy * gone + dx * side * left * 0.62
                left = -left
                turn = np.degrees(np.arctan2(-dy / 0.62, dx)) - 90 + rng.uniform(-9, 9)      # 그림의 발가락은 위쪽을 봅니다
                one = foot.resize((foot.width, round(foot.height / 0.62)), Image.NEAREST).rotate(turn, expand=True, resample=Image.NEAREST)
                one = np.array(one.resize((one.width, max(1, round(one.height * 0.62))), Image.NEAREST))
                if walk[int(np.clip(y, 0, H - 1)), int(np.clip(x, 0, W - 1))]:
                    press(image, one.astype(np.float32), int(x - one.shape[1] / 2), int(y - one.shape[0] / 2), rng)
                gone += stride * rng.uniform(0.92, 1.08)
            gone -= far


def bloom(walk):
    """큰 꽃이 피는 정도. 걸을 자리의 꽃은 하나하나가 게임의 물건이 되므로 성기게, 그 밖은 촘촘하게 둡니다. 고갯마루로 오를수록 드물어집니다."""
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    much = np.where(walk > 0, 0.17, 0.85).astype(np.float32) * np.where(y > 3000, 1.0, np.where(y > 1500, 0.35, 0.10))
    for cx, cy, rx, ry in [(3440, 2240, 900, 520), (5100, 1520, 700, 330), HIVE, *pass_story.CLEARING]:      # 싸움터와 야영지, 벌집의 둘레는 비웁니다
        much *= smooth(np.hypot((x - cx) / rx, (y - cy) / ry), 0.85, 1.15)
    return much


# --- 맵 json 에 적는 것 ---------------------------------------------------------
# 시험이 걷는 길(화면)과 곁길
ROUTE = [[2560, 5140], [2180, 5050], [1980, 4860], [1760, 4620], [1410, 4490], [1130, 4440], [1410, 4460], [1430, 4310], [1500, 4150], [1660, 3990], [2050, 3920], [2620, 4120], [3420, 4180], [4240, 4000], [5080, 3740], [5080, 3300], [5000, 3080], [4900, 2840], [4900, 2560], [4700, 2320], [3560, 2330], [3180, 2180], [2230, 2070],
         [2150, 2000], [1900, 1780], [1880, 1540], [2060, 1360], [2300, 1220], [2640, 1100], [3300, 1010], [3300, 905], [3380, 1045], [4060, 1080], [4280, 1170], [4500, 1230], [4760, 1350], [5190, 1326], [5430, 1290], [5600, 1080], [5650, 560], [5655, 200]]
_at = ROUTE.index
SIDE = ROUTE[:_at([5080, 3740])] + [[4200, 3640], [4240, 4000], [4560, 3980], [5300, 4240], [5760, 4330], [5200, 4060], [4640, 3920], [5080, 3740], [5080, 3300], [5620, 3290]] \
    + ROUTE[_at([5080, 3300]):_at([3560, 2330])] + [[2900, 2420], [2300, 2600], [1640, 2600], [1380, 2600], [1640, 2600], [2300, 2600], [2700, 2430]] + ROUTE[_at([3180, 2180]) + 1:]
CAMPS = [[2560, 5140], [1680, 3985], [5080, 3740], [4900, 2840], [2230, 2070], [3380, 1045], [4760, 1350]]
# 절벽 너머의 풍경 셋(vista.gd). 돌아보는 언덕에서는 마을이 가까이, 버섯이 자라는 벼랑에서는 한참 작아져서 보이고, 고갯마루와 야영지에서는 북쪽이 지평선까지 트입니다. 풍차와 굴뚝의 자리는 그림(pass_views.py) 안의 점입니다
VISTA = {"views": [
    {"in": [[0, 3000, 6700, 2400]], "picture": "vale_home", "at": [1216, 4364], "look": [1255, 624], "far": [0.25, 0.10], "mist": 0.40, "mill": [833, 575], "smoke": [[742, 674, 1.0], [728, 624, 0.55], [764, 611, 0.5], [909, 631, 0.55], [853, 720, 0.5]]},
    {"in": [[0, 1500, 4300, 1500], [4300, 2000, 2400, 1000]], "picture": "vale_away", "at": [1426, 2514], "look": [1416, 900], "far": [0.20, 0.08], "mist": 0.65, "mill": [1000, 935], "smoke": [[945, 994, 0.7], [958, 957, 0.35], [1045, 969, 0.35]]},
    {"in": [[0, 0, 6700, 1500], [4300, 1500, 2400, 500]], "north": {"at": [3326, 964], "look": [612, 369]}},
]}
# 걷는 자리를 따라 흐르는 하루(daylight.gd). 아침에 떠나, 초원에서 한낮이 되고, 숲에서 해가 기울어, 고갯마루에서 해가 집니다
HOURS = [["morning", 0, []], ["noon", 26, [[1540, 3480, 5160, 1020]]], ["gold", 40, [[0, 1420, 6700, 1720]]], ["sunset", 13, [[1700, 1200, 620, 780], [0, 0, 6700, 1420], [4580, 1300, 2120, 620]]]]
BREEZE = [{"kind": "petal", "in": [0, 3000, 6700, 2400]}, {"kind": "spore", "in": [4960, 4040, 1500, 700]}, {"kind": "spore", "in": [1300, 1640, 5400, 1700]}, {"kind": "pollen", "in": [2300, 1640, 2300, 1180]}, {"kind": "pollen", "in": [0, 0, 6700, 1640]}, {"kind": "sky", "in": [2000, -200, 3400, 1185]}, {"kind": "sky", "in": [4320, 0, 1080, 1160]}]
DATA = {"vista": VISTA, "hours": HOURS, "breeze": BREEZE, "music": ["whistling_winds", -12.5, 0.0], "start": [2570, 5230], "face": [0, -1], "great": True, "party": pass_story.PARTY, "route": ROUTE, "side": SIDE, "fights": [], "camps": CAMPS, "items": [], "exits": pass_story.EXITS, "remarks": pass_story.REMARKS, "town": pass_story.TOWN,
        "later": {"arena": ARENA, "bed": list(BED), "hornet": {"nest": [3764, 4000], "field": [2900, 3700, 1500, 620]}}}

DATA |= pass_fights.DATA      # 싸움 둘과 그 앞뒤의 장면


def sunny(land):
    """햇살 받은 풀밭이 1, 그늘진 숲이 0. 개울을 건너면 숲이고, 빈터와 고갯마루는 다시 트입니다. 초원의 동쪽 끝(산딸기 골)도 나무 그늘입니다."""
    X, V = land.X, land.V
    south = smooth(V, 3300, 3420) * (1 - smooth(X, 5180, 5420))
    clear = smooth(land.trail, -170, -70) * smooth(3300 - V, 0, 60)
    high = smooth(land.L, 400, 425) * (1 - smooth(V, 2400, 2500))
    mossy = 1 - smooth(np.hypot((X - BED[0]) / 270, (V - BED[1] - 330) / 130), 1.35, 1.75)      # 큰 괴물이 자던 자리의 둘레에만 짙은 이끼가 남아 있습니다
    return np.maximum(np.maximum(south, clear), high) - 0.9 * mossy


def place(x, y, sun):
    if any(((x - a) / rx) ** 2 + ((y - b) / ry) ** 2 < 1 for a, b, rx, ry in pass_story.CLEARING):
        return "camp"                                   # 천막과 모닥불의 자리에는 아무것도 자라지 않습니다
    if sun > 0.5 and any(((x - a) / rx) ** 2 + ((y - b) / ry) ** 2 < 1 for a, b, rx, ry in TALL):
        return "tall"
    if 2250 < x < 4420 and y < 1120 or 4420 <= x < 5450 and y < 1200:      # 벼랑의 끝에는 나무가 서지 않아 북쪽이 훤히 보입니다
        return "brow"
    return "peak" if x < 2110 and y < 1700 or x > 5860 and y < 1500 else "ridge" if y < 1900 and sun > 0.5 and not 2200 < x < 4560 or y < 1450 else "meadow" if sun > 0.5 else "forest"


if __name__ == "__main__":
    journey_ground.run(sys.modules[__name__])
