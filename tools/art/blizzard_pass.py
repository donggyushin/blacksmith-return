"""북쪽 길 다섯째 날의 땅 「눈보라의 고개」(blizzard_pass)의 표입니다(기획서 4.7.5). 땅을 그리는 방법은 journey_ground.py, 눈을 덮는 방법은 snow_cover.py, 물건은 blizzard_props.py 에 있습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/blizzard_pass.py <재료 폴더들> game/assets/map [--plan <그림>]

나무도 드문 높은 고개입니다. 벼랑 밑의 아래 길을 오른쪽으로 걷다가, 모퉁이의 두 돌기둥 사이로 꺾어 위의 비탈을 왼쪽으로 오릅니다(꺾인 산길).
    남쪽 끝(start) → 아래 길(dale) → 모퉁이(corner)와 두 돌기둥(gate), 그 너머가 하얀 벽 → 바람막이 바위 넷(ROCKS) → 바위 없는 비탈(open)
    → 바람이 불지 않는 한가운데의 둥근 언덕(HOME. 싸움터 FIELD 가 그 남쪽) → 고갯길(mouth, CLIMB) → 얼어붙은 호수가 내려다보이는 고갯마루(top) → 벼랑을 따라 내려가는 길(exit)
바람은 모두 언덕에서 나옵니다. 비탈이 언덕에서 오른쪽 아래로 뻗어 있어 눈발도 비스듬히 흐르고, 바위의 빈 자리는 오른쪽 아래에 생깁니다. 길을 가로로 길게 둔 것은, 화면이 가로로 넓어 다음 바위가 보이게 하려는 것입니다.
걸을 자리의 둘레는 거의 다 바위벽이나 벼랑이라, 어디까지 걸을 수 있는지가 그림으로 보입니다.
좌표는 (x, 화면 y) 이고, 땅의 모양(TERRACES, SKY, RAMPS)만 (x, v) 입니다: 화면의 y = v - 높이. 높이는 자리마다 달라서 lift 가 셈해 줍니다.
"""
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
import blizzard_pass_bear
import blizzard_pass_fight
import blizzard_pass_story
import blizzard_props
import frost_field
import journey_ground
import snow_cover
from journey_ground import noise, smooth

NAME = "blizzard_pass"
W, H, VH = 7200, 5900, 6340      # VH 는 가장 아래 줄의 땅이 놓이는 자리(H + 아래 길의 높이)보다 커야 합니다
REACH = ["start"]
PROPS, PROPS_BY = blizzard_props.PROPS, blizzard_props

# --- 언덕과 바람 --------------------------------------------------------------
HOME = (1950, 2600)                                    # 언덕이 땅에 닿는 앞쪽의 한가운데. 곰이 나오는 장면과 저녁의 자리는 모두 여기서 잽니다
HILL = (HOME[0], HOME[1] - 98)                         # 물건으로 놓는 자리(밑동의 한가운데)
FLOW = (0.90, 0.436)                                   # 언덕에서 비탈을 따라 내려가는 쪽(화면)
FIELD = [760, 2620, 2480, 1400]                        # 싸움터

# --- 높이 --------------------------------------------------------------------
# 가장 낮은 땅이 0 입니다. 아래 길의 남쪽 끝과 모퉁이, 비탈의 아래 끝, 언덕이 있는 높은 땅, 고갯마루의 차례로 높아집니다
DALE, CORNER, EDGE, CROWN, TOP = 190, 320, 440, 660, 920


def dale(x, v):
    """벼랑 밑의 아래 길. 남쪽 끝에서 모퉁이까지 오른쪽으로 오릅니다."""
    return DALE + (CORNER - DALE) * smooth(x, 3500, 6000)


def shelf(x, v):
    """언덕으로 오르는 비탈."""
    return EDGE + (CROWN - EDGE) * smooth((6500 - x) * 0.90 + (5110 - v) * 0.43, 0, 4300)


def middle(x, v):
    """비탈과 고갯마루 사이의 바위 턱. 오른쪽 끝에서 옆 산(SIDE)과 이어집니다."""
    return shelf(x, v) + 190 + 50 * smooth(x, 5600, 6620)


def crest(x, v):
    """고갯마루. 호수로 내려가는 동쪽으로 낮아집니다."""
    return TOP - 230 * smooth(x, 4700, 6600)


def peak(x, v):
    """고갯마루의 서쪽을 막은 봉우리."""
    return TOP + 250 * smooth(2360 - x, 0, 620)


def lift(x, y, tall=shelf):
    """화면의 자리 (x, y) 가 그 땅(tall)의 어느 높이인지."""
    high = 0.0
    for _ in range(40):
        high = float(tall(x, y + high))
    return round(high)


def up(points, tall):
    """(x, 화면 y) 를 땅의 자리 (x, v) 로."""
    return [(x, y + lift(x, y, tall)) for x, y in points]


def level(tall):
    return lambda land: np.broadcast_to(np.asarray(tall(land.X, land.V), np.float32), land.X.shape)


# 벼랑과 바위벽의 윗선(화면). 그 밑으로 높이의 차이만큼 바위벽이 보입니다
RIM = [(-400, 1020), (700, 1010), (1500, 980), (2200, 1000), (2900, 960), (3500, 985), (4200, 965), (4900, 1020), (5400, 1110), (5900, 1240), (6500, 1400), (7700, 1680)]      # 북쪽 벼랑. 이 너머로 얼어붙은 호수가 보입니다
LEDGE = [(7700, 2260), (6900, 2080), (6200, 1910), (5600, 1790), (5000, 1730), (4400, 1760), (3900, 1840), (3500, 1900), (3200, 1870), (2700, 1850), (2100, 1835), (1500, 1850), (1210, 1880), (1010, 1930), (850, 2010), (710, 2125), (600, 2270), (520, 2450), (465, 2640), (420, 2850), (360, 3200), (240, 3650), (40, 4020), (-400, 4300)]      # 고갯마루의 남쪽 끝(동쪽에서 서쪽으로). 이 밑의 바위벽이 언덕을 북쪽과 서쪽에서 감쌉니다
SHOULDER = [(2380, 940), (2150, 1120), (1900, 1230), (1690, 1370), (1550, 1520)]      # 서쪽 봉우리의 발치를 내려다보는 선
MID = [(3470, 2410), (3650, 2540), (4100, 2770), (4600, 3020), (5050, 3200), (5500, 3330), (5900, 3420), (6300, 3560), (6640, 3760)]      # 비탈 위쪽의 바위 턱
DROP = [(-400, 4160), (700, 4170), (1500, 4210), (2400, 4190), (3100, 4200), (3700, 4270), (4300, 4420), (4900, 4730), (5400, 4910), (5800, 5020), (6060, 5090), (6340, 5100), (6640, 5090)]      # 비탈 아래쪽의 벼랑. 모퉁이에서는 두 돌기둥 사이의 오르막(SLOPE_UP)이 이 턱을 넘습니다
SIDE = [(6640, 3760), (6790, 4060), (6930, 4420), (6950, 4700), (6830, 4900), (6690, 5040), (6640, 5170), (6720, 5330), (6900, 5450), (7200, 5540), (7700, 5640)]      # 오른쪽을 막은 산. 모퉁이에서 안으로 튀어나와 돌기둥과 맞닿습니다
SPINE = [(3640, 6300), (3650, 5880), (3790, 5700), (4150, 5580), (4600, 5520), (5100, 5540), (5600, 5580), (6050, 5570), (6500, 5510), (6900, 5470), (7700, 5560)]      # 아래 길의 남쪽 벼랑
WEST = [(2950, 6300), (2930, 5880), (2850, 5580), (2700, 5280), (2520, 4980), (2330, 4640), (2200, 4200)]      # 아래 길의 서쪽 벼랑
TERRACES = [
    (level(dale), up(WEST[:1] + SPINE, dale) + [(W + 400, 2250), (2200, 2250)] + up(WEST[:0:-1], dale)),
    (level(shelf), up(DROP, shelf) + [(W + 400, 5090 + EDGE), (W + 400, 2250), (-400, 2250)]),
    (level(middle), up(MID, middle) + [(W + 400, 3760 + 680), (W + 400, 2250), (3470, 2250)]),
    (680, [(x, y + 680) for x, y in SIDE] + [(W + 500, 2600), (6640, 2600)]),
    (level(crest), up(RIM, crest) + up(LEDGE, crest) + [(-400, 1700)]),
    (level(peak), up([(-400, 900), (2380, 940)], peak) + up(SHOULDER[1:], peak) + [(1390, 2680), (980, 2740), (-400, 2840)]),
]
SKY = [(-900, -900), (W + 900, -900), (W + 900, 2300), (-900, 2300)]

# --- 배치 --------------------------------------------------------------------
# 자리: (x, 화면 y, 가로 반지름, 세로 반지름). 벼랑과 바위벽은 저절로 걸을 자리에서 빠지므로 넉넉히 잡습니다. 하나라도 고치면 흩뿌리는 나무와 바위가 온 맵에서 모두 새로 놓입니다. 물건 하나 때문이라면 여기 말고 SHIFTS 를 고칩니다
LOW = {
    "start": (3290, 5640, 430, 330), "dale_a": (3640, 5270, 760, 560), "dale_b": (4340, 5100, 780, 500), "dale_c": (5040, 5190, 760, 400), "dale_d": (5640, 5320, 640, 300), "corner": (6260, 5400, 540, 220),
}
SLOPE = {
    "gate": (6330, 5010, 420, 160), "one": (6460, 4740, 560, 420), "one_n": (6340, 4220, 620, 520), "two": (5780, 4330, 760, 690), "two_w": (5400, 4130, 720, 720), "three": (4980, 4010, 780, 720), "three_w": (4560, 3850, 720, 740), "four": (4130, 3700, 760, 760), "four_w": (3760, 3520, 720, 800), "open": (3400, 3360, 760, 880),
    "field_w": (1020, 3240, 560, 950), "field": (1700, 3150, 800, 1040), "eye": (2380, 3150, 800, 1040), "field_e": (2950, 3260, 700, 960), "mouth": (2860, 2470, 360, 300),
}
HIGH = {
    "pass": (3300, 1660, 420, 260), "top_w": (2560, 1420, 760, 420), "top": (3560, 1420, 900, 430), "top_e": (4400, 1370, 800, 400), "down": (5060, 1390, 680, 360), "exit": (5620, 1500, 480, 300),
}
SPOTS = {name: (x, y, lift(x, y, tall), rx, ry) for rows, tall in ((LOW, dale), (SLOPE, shelf), (HIGH, crest)) for name, (x, y, rx, ry) in rows.items()}
CLIMB = [(2830, 2470, 648), (3010, 2170, 765), (3240, 1800, TOP - 2)]      # 언덕의 둘레에서 고갯마루로 오르는 고갯길
SLOPE_UP = [(6290, 5340, CORNER), (6310, 5200, 378), (6330, 5030, EDGE)]      # 모퉁이의 두 돌기둥 사이로 오르는 짧은 비탈
RAMPS = [("grass", 900, [(x, y + high, high) for x, y, high in [(2800, 2520, 644), (3010, 2170, 759), (3260, 1770, TOP - 6)]]), ("dirt", 380, [(x, y + high, high) for x, y, high in CLIMB]),
         ("dirt", 400, [(x, y + high, high) for x, y, high in SLOPE_UP])]
# 이어지는 길: (자리, 자리, 휨, 드러난 흙길의 너비 절반). 눈에 다 묻혀 길은 보이지 않습니다
BARE = -40
WAY = ["start", "dale_a", "dale_b", "dale_c", "dale_d", "corner", "gate", "one", "two", "three", "four", "open", "eye"]
TRAILS = [((3290, 6090, DALE), "start", 0, BARE)] + [(a, b, 0, BARE) for a, b in zip(WAY, WAY[1:])] + [
    ("one", "one_n", 0, BARE), ("one_n", "two", 0, BARE), ("eye", "field", 0, BARE), ("field", "field_w", 0, BARE), ("eye", "mouth", 0, BARE), ("mouth", CLIMB[0], 0, BARE),
    (CLIMB[-1], "pass", 0, BARE), ("pass", "top_w", 0, BARE), ("pass", "top", 0, BARE), ("top_w", "top", 0, BARE), ("top", "top_e", 0, BARE), ("top_e", "down", 0, BARE), ("down", "exit", 0, BARE), ("exit", (6060, 1590, lift(6060, 1590, crest)), 0, BARE)]
CREEKS, FORDS, FALLS, LAKES = [], [], [], []
# 완만한 둔덕: (x, v, 가로 반지름, 세로 반지름, 높이). 걷는 데는 상관없고, 눈밭이 너울져 보입니다. 싸움터 안에서는 낮게 둡니다
MOUNDS = [(x, y + lift(x, y, tall), rx, ry, high) for x, y, rx, ry, high, tall in [
    (3300, 5350, 620, 190, 26, dale), (4060, 5420, 700, 170, 26, dale), (4000, 4900, 700, 200, 34, dale), (4800, 5370, 620, 160, 22, dale), (4900, 5010, 560, 150, 26, dale), (5700, 5400, 560, 140, 22, dale), (2960, 4980, 480, 220, 36, dale),
    (6450, 5000, 420, 130, 18, shelf), (5950, 3950, 520, 170, 30, shelf), (5500, 4560, 620, 170, 24, shelf), (5300, 3680, 620, 190, 34, shelf), (4650, 4350, 640, 180, 26, shelf), (4450, 3290, 640, 200, 34, shelf), (3800, 3880, 700, 190, 24, shelf), (3500, 2980, 560, 180, 26, shelf),
    (2900, 3720, 560, 170, 14, shelf), (1250, 3160, 520, 160, 12, shelf), (1900, 3760, 620, 170, 14, shelf), (700, 3700, 460, 240, 28, shelf),
    (2500, 1250, 560, 150, 24, crest), (3300, 1260, 620, 140, 20, crest), (4300, 1560, 640, 150, 24, crest), (5000, 1220, 480, 120, 18, crest)]]

# --- 놓는 것 -------------------------------------------------------------------
# 눈보라를 막아 주는 바위 넷. 사이가 차츰 멀어집니다. 부서지는 바위와 같은 물건이라 그늘은 굽지 않습니다(옮길 때는 SHIFTS)
ROCKS = [("wind_rock_b", 6450, 4580, False), ("wind_rock_a", 5900, 4260, False), ("wind_rock_b", 5040, 4090, True), ("wind_rock_a", 4130, 3710, True)]
# 언덕의 온기로 자란 동갑 전나무 다섯. 녹은 땅의 북쪽과 양옆이고, 싸움터의 바깥입니다
FIRS = [("fir_a", HOME[0] - 530, HOME[1] - 70, False), ("fir_b", HOME[0] - 410, HOME[1] - 275, True), ("fir_c", HOME[0] + 40, HOME[1] - 385, False), ("fir_a", HOME[0] + 425, HOME[1] - 285, True), ("fir_b", HOME[0] + 545, HOME[1] - 60, False)]
LANDMARKS = [
    ("hill", *HILL, False), *FIRS,
    # 눈을 녹이고 올라온 꽃봉오리와 마른 풀 포기. 언덕의 앞(HOME 에서 x -150~150, y 60~270)은 셋이 이야기하는 자리라 비웁니다
    ("ice_bud_b", HOME[0] - 330, HOME[1] + 62, False), ("ice_bud_a", HOME[0] - 392, HOME[1] + 20, False), ("ice_bud_c", HOME[0] + 306, HOME[1] + 84, True), ("ice_bud_a", HOME[0] + 372, HOME[1] + 34, True), ("ice_bud_b", HOME[0] - 470, HOME[1] - 150, True), ("ice_bud_c", HOME[0] + 470, HOME[1] - 170, False), ("ice_bud_a", HOME[0] + 200, HOME[1] + 118, False),
    ("hay_a", HOME[0] - 420, HOME[1] - 40, False), ("hay_c", HOME[0] - 356, HOME[1] - 190, False), ("hay_b", HOME[0] - 470, HOME[1] + 66, False), ("hay_c", HOME[0] + 404, HOME[1] - 110, False), ("hay_a", HOME[0] + 452, HOME[1] + 40, False), ("hay_d", HOME[0] + 356, HOME[1] - 230, False), ("hay_b", HOME[0] - 210, HOME[1] - 330, False), ("hay_d", HOME[0] + 236, HOME[1] - 348, False),
    *ROCKS,
    # 모퉁이의 두 돌기둥. 사이로 길이 위로 꺾입니다
    ("gate_rock_a", 5990, 5290, False), ("gate_rock_b", 6600, 5310, False),
    # 아래 길: 바람에 휜 나무들과 길손들의 돌탑
    ("bent_a", 3060, 5330, False), ("cairn_snow_a", 3540, 5560, False), ("bent_b", 3960, 4870, False), ("cairn_snow_b", 4300, 5330, False), ("ledge_a", 4620, 4880, False), ("bent_c", 4880, 4990, False), ("bent_a", 5330, 5110, False), ("cairn_snow_a", 5330, 5400, True), ("bent_b", 5760, 5490, False),
    # 비탈의 위쪽 바위벽 밑과 아래쪽 벼랑 끝
    ("ledge_b", 6230, 3900, False), ("bent_b", 5640, 3690, False), ("ledge_a", 5020, 3530, False), ("bent_a", 4420, 3270, False), ("bent_c", 4770, 3380, False), ("ledge_b", 3720, 2900, False), ("bent_b", 3540, 2790, False), ("ledge_a", 4520, 4430, False), ("bent_c", 5130, 4710, False),
    # 오른쪽 산은 이쪽을 등지고 있어 바위벽이 그려지지 않습니다. 그 등줄기를 따라 바위를 세워, 넘을 수 없는 줄로 보이게 합니다
    ("snow_rock_a", 6968, 4560, False), ("ledge_b", 6950, 4700, True), ("bent_b", 6935, 4790, False), ("ledge_a", 6880, 4880, False), ("snow_rock_b", 6760, 4985, False), ("snow_rock_a", 6690, 5085, True),
    # 고갯길의 양옆에도 돌기둥이 둘 서 있습니다. 바람이 시작되는 문과 끝나는 문입니다. 그 사이를 눈 둔덕 둘이 막고 있다가, 언덕이 돌아누우면 이야기가 치웁니다. 그 너머가 고갯마루
    ("gate_rock_b", 2880, 1985, True), ("gate_rock_a", 3385, 2330, True),
    ("pass_drift", 3000, 2075, False), ("pass_drift", 3222, 2222, True), ("snow_rock_a", 3585, 2038, False), ("snow_rock_a", 3668, 1906, True), ("snow_rock_b", 3482, 2446, False), ("cairn_snow_b", 3520, 1730, False), ("cairn_snow_a", 3060, 1640, True), ("bent_b", 2100, 1640, False), ("ledge_b", 2420, 1720, False), ("cairn_snow_a", 5230, 1330, False), ("bent_a", 4560, 1600, False), ("ledge_a", 3980, 1710, False),
]
SEEN = [(6700, 2880, 7200, 3000, 2)]                   # 걸을 자리에서 조금 멀지만 세로로 긴 화면(16:10)의 귀퉁이에 걸리는 데
# 모루가 대검을 꽂는 자리의 꽃봉오리 하나를 비켜 놓고, 벼랑 끝의 휜 나무 하나는 마지막 그림에서 얼음 위의 길과 마을을 가리지 않게 왼쪽으로 옮깁니다
# 나머지 봉오리 하나는 새벽에 떠날 채비를 한 모루(blizzard_pass_camp.py 의 READY)의 손 뒤에 꼭 겹쳐, 핀 꽃을 얼굴에 대고 있는 것처럼 보이던 것을 머리 위쪽의 눈 가장자리로 옮깁니다
SHIFTS = {("ice_bud_b", 1620, 2662): (1446, 2606), ("bent_b", 4481, 1028): (3990, 1012), ("ice_bud_c", 2420, 2430): (2440, 2338)}
CLEARS = ["pass_drift"]                                # 이야기가 나중에 치우는 것
BLOCKS = [[(x - 30, y) for x, y in SIDE] + [(W + 40, 5640), (W + 40, 3700), (6610, 3700)]]      # 오른쪽 산은 벼랑이 화면에 보이지 않는 쪽을 향해 있어, 걸을 자리가 산 위로 넘어가지 않게 따로 막습니다
LEAN = ("bent_", "hay_", "creep_")                     # 바람에 누운 것은 모두 오른쪽으로 기웁니다. 흩뿌릴 때 뒤집지 않습니다
# 곰과의 싸움의 표(기획의 이름은 developer1 이 읽는 그대로). 바위와 나무는 싸움 쪽이 세우므로 맵의 물건으로 놓지 않습니다
# 맵이 열릴 때부터 서 있으므로, 넷째 바위에서 언덕으로 오르는 길의 둘레에는 바람을 막지 못하는 나무만 둡니다. "숨을 데가 없어!"라고 말할 때 가까이에 바위가 보이면 안 됩니다
BEAR = {"home": list(HOME), "field": FIELD, "rocks": [[1180, 3060, "wind_rock_b"], [1960, 3380, "wind_rock_a"], [840, 3480, "wind_rock_b"], [1330, 3800, "wind_rock_a"], [2330, 3830, "wind_rock_b"]],
        "trees": [[2780, 3080, "snag_a"], [3090, 3520, "snag_b"]], "retry": [1950, 2980], "reed": [1800, 3060], "priest": [2100, 3060]}

# --- 눈밭의 얼굴 ---------------------------------------------------------------
HANG, HAZE, BLANK = frost_field.HANG, (206, 214, 238), (214, 214, 238)
HAY, STONE = ((218, 166, 107), (206, 160, 110)), ((71, 77, 117), (122, 130, 168))      # 무늬의 본디 평균 빛깔과, 깔고 싶은 평균 빛깔: 금빛 마른 풀, 드러난 언 땅
WARM = [(HOME[0], HOME[1] - 120, 640, 262)]            # 눈이 녹은 자리 (x, 화면 y, 가로 반지름, 세로 반지름)
SPECK = 60                                             # 이보다 작게(점의 수) 떨어져 나온 맨땅은 눈으로 덮습니다


def along(x, v):
    """바람이 흐르는 쪽으로 간 거리와, 옆으로 비킨 거리."""
    return x * FLOW[0] + v * FLOW[1], v * FLOW[0] - x * FLOW[1]


def turf(land, at, spots, sy, x):
    """눈 밑의 땅: 언덕 둘레는 마른 풀, 나머지는 바람에 드러난 언 돌바닥입니다."""
    hay = frost_field.calm(journey_ground.scatter("t_hay", sy, x, 45, 260), HAY, 0.90, 0.06)
    stone = frost_field.calm(journey_ground.scatter(frost_field.small("t_bare"), sy, x, 47, 260), STONE, 0.74, 0.20)
    return np.where(at(land.hay)[..., None], hay, stone)


def dirt(land, at, spots, sy, x):
    return turf(land, at, spots, sy, x)


def ROUGH(land):
    """눈 덮인 벼랑 끝은 둥글고 부드럽습니다."""
    rim = np.interp(land.X[0], *zip(*RIM)) + crest(land.X[0], 0)
    return 0.36 + 0.64 * smooth(land.V - rim[None, :], 120, 460)


def bare(X, V, a, b, rx, ry):
    """(a, b) 둘레의 마른 자리에서 그 가장자리까지의 거리(px). 안쪽이 양수입니다. 혀처럼 드나드는 가장자리입니다."""
    u, w = np.abs(X - a) / rx, np.abs(V - b) / ry
    r = np.maximum((u ** 2.4 + w ** 2.4) ** (1 / 2.4), 0.05)
    far = np.clip((1 - r) / np.maximum(np.hypot((u / r) ** 1.4 / rx, (w / r) ** 1.4 / ry), 1e-5), -200, 90)
    for k, (wide, much) in enumerate(((130, 30), (52, 13), (19, 6), (7, 2.5))):
        far = far + much * noise(0.8 * X + 0.9 * V + 6000, 1.2 * V - 0.6 * X + 6000, wide, 254 + k)
    return far


def scoured(land):
    """바람이 눈을 쓸어 가 언 땅이 드러난 정도(0~1). 바람을 따라 길쭉하고, 비탈의 가장자리로 갈수록 많습니다. 싸움터와 언덕 둘레에는 거의 두지 않습니다."""
    s, n = along(land.X, land.V)
    streak = noise(s * 0.30, n, 120, 261) + 0.45 * noise(s * 0.34, n, 44, 262) + 0.18 * noise(s * 0.5, n, 15, 263)
    y = land.V - np.maximum(land.L, 0)
    x0, y0, w, h = FIELD
    calm = smooth(np.maximum(np.abs(land.X - x0 - w / 2) - w / 2, (np.abs(y - y0 - h / 2) - h / 2) * 1.3), -60, 260)      # 싸움터 안이 0
    high = smooth(y, 1700, 1900)                       # 고갯마루에는 호수를 보는 데에 눈이 머물게 조금만
    low = 1 - smooth(land.V - 5250 + 0.35 * (land.X - 5600), -160, 160)      # 바람이 닿지 않는 아래 길에는 두지 않습니다
    return smooth(streak, 1.50 - 0.25 * high, 1.95 - 0.25 * high) * calm * np.where(y < 1900, 0.6, low)


def sunny(land):
    """햇살의 얼룩은 지지 않습니다. 눈이 쌓인 정도(land.snow)와 너울(land.relief)을 여기서 정해 둡니다."""
    land.snow = (1.6 - 1.45 * scoured(land)).astype(np.float32)
    land.soft = np.zeros(land.X.shape, bool)           # 눈이 끝나는 데의 두께를 얇고 옅게 그릴 자리(snow_cover.py)
    land.hay = np.zeros(land.X.shape, bool)
    for a, b, rx, ry in WARM:
        high = lift(a, b)
        box = (slice(max(int((b + high - 2.2 * ry - 60) / land.q), 0), int((b + high + 2.2 * ry + 60) / land.q)), slice(max(int((a - 1.6 * rx - 60) / land.q), 0), int((a + 1.6 * rx + 60) / land.q)))
        far = bare(land.X[box], land.V[box], a, b + high, rx, ry)
        part, _ = ndimage.label(far > -5)              # 떨어져 나온 작은 맨땅은 눈밭에 뚫린 구멍처럼 보이므로 메웁니다
        main = part == np.bincount(part[part > 0]).argmax()
        far = np.where(ndimage.binary_dilation((part > 0) & ~main, iterations=max(12 // land.q, 1)) & ~main, -40, far)
        land.snow[box] = np.minimum(land.snow[box], np.interp(far, (-24, -9, 0, 14, 34), (9, 0.95, 0.50, 0.14, -1.0)))
        land.hay[box] |= far > -60
        land.soft[box] = True
    if land.q == 1:                                    # 한두 점만 드러난 맨땅은 눈밭에 떨어진 까만 점처럼 보입니다
        part, _ = ndimage.label(land.snow + snow_cover.ragged(land.X, land.V) <= 0.5)
        land.snow[(part > 0) & (np.bincount(part.ravel())[part] < SPECK)] = 1.2
    land.leaf = np.zeros(land.X.shape, np.float32)
    land.bank = (land.along([(x, y + high) for x, y, high in CLIMB])[0] < 620) | (land.along([(x, y + high) for x, y, high in SLOPE_UP])[0] < 300)      # 오르막의 옆은 바위가 드러나지 않는 눈 둔치입니다
    if land.q == 1:
        snow_cover.relief(land)
        journey_ground._sheets["t_cliff"] = snow_cover.snowed(journey_ground.sheet("t_cliff"))      # 바위벽의 턱마다 눈이 얹혀 있습니다
    return np.full(land.X.shape, 2.4, np.float32)


def combed(x, v):
    """바람이 빗어 놓은 눈의 결. 바람을 따라 길게 눕고, 언덕 둘레와 아래 골짜기에서는 스러집니다. 눈이 볕을 받는 정도에 더합니다(snow_cover.py 의 white 가 부름)."""
    s, n = along(x, v)
    y = v - 300
    much = smooth(np.hypot((x - HOME[0]) / 1.3, y - HOME[1]), 500, 1300) * (1 - 0.75 * smooth(v - 5250 + 0.35 * (x - 5600), -200, 200))
    return 1.15 * much * snow_cover.drifts(s * 1.0, n) + 0.030 * much * noise(s * 0.10, n, 17, 271) + 0.022 * much * noise(s * 0.16, n, 7, 272)


def cover(land, image, rows, spots, shade):
    return snow_cover.cover(land, image, rows, spots, shade)


def place(x, y, sun):
    """무엇이 자라는 자리인지: 싸움터와 언덕 둘레는 비우고(field), 고갯마루(top), 비탈(slope), 비탈 위의 바위 턱과 옆 산(high), 아래 길(dale), 가장 낮은 땅(low)."""
    a, b, w, h = FIELD
    if a - 60 < x < a + w + 60 and b - 520 < y < b + h + 50:
        return "field"
    line = lambda rows: np.interp(x, *zip(*sorted(rows)))
    if y < line([p for p in LEDGE if p[0] > 440]) and x > 440 or x <= 440 and y < 3000:
        return "top"
    if x > 3470 and y < line(MID) or x > 6600 and y < 5100:
        return "high"
    if x < 6040 and y < line(DROP) + 20 or x >= 6040 and y < 5150:
        return "slope"
    return "dale" if line(WEST[1:]) is not None and x > np.interp(y, *zip(*sorted((v, u) for u, v in WEST))) and (x < 3640 or y < line(SPINE[1:])) else "low"


# 흩뿌리는 것: (이름들, 한 칸의 px, 나올 확률, 길의 한가운데에서 떨어질 거리 - 40, 걸을 자리를 가려도 되는 정도, 자라는 곳). 어린 푸른 나무는 언덕 둘레의 전나무 다섯뿐이라, 여기서는 휘어 자란 늙은 나무만 씁니다
GROWTH = [
    (["bent_a", "bent_b", "bent_b"], 460, 0.60, 260, 0.05, "low high"), (["bent_b", "bent_c", "bent_c"], 330, 0.45, 200, 0.05, "low high dale top"), (["bent_b", "bent_c"], 560, 0.34, 330, 0.05, "slope"),
    (["snow_rock_a", "ledge_b", "snow_rock_b"], 520, 0.50, 200, 0.22, "low high dale top"), (["snow_rock_b", "snow_rock_c", "snow_rock_c"], 300, 0.42, 220, 0.5, "low high dale slope top"),
    (["creep_a", "creep_b", "creep_b"], 380, 0.48, 240, 0.3, "low high dale slope top"), (["creep_c", "creep_b"], 250, 0.36, 220, 0.6, "low high dale slope top"),
    (["hay_b", "hay_d", "hay_a"], 250, 0.30, 20, 1, "low high dale slope top"),
]
HEDGE = [(["creep_b", "creep_c", "snow_rock_c", "creep_c", "hay_a", "snow_rock_b", "creep_a"], 170, 0.55, 0.5)]
SEAL = True


def bloom(walk):
    """꽃은 언덕 둘레의 얼음새꽃뿐이라 손으로 심습니다(LANDMARKS)."""
    return np.zeros(walk.shape, np.float32)


CAST = (0.95, 0.27)                                    # 첫눈 언덕과 같은 볕. 키 1 만큼의 그늘이 땅에서 오른쪽과 아래로 뻗는 만큼
DIM = np.array([0.765, 0.800, 0.945], np.float32)      # 그늘진 눈의 빛깔(곱함)
BRINK = 1400                                           # 벼랑 끝의 눈밭(이 줄보다 북쪽). 여기는 해가 뜨기 전에만 서 보므로 발치의 그늘만 굽고, 첫 햇살의 긴 그림자는 게임이 눕힙니다(first_light.gd)


def shadows(image, garden):
    """물건의 그늘을 눈밭에 길게 굽습니다. 부서지는 바위와 나무(FELLED), 나중에 치우는 눈 둔덕의 그늘은 굽지 않습니다."""
    from types import SimpleNamespace
    rows = [(name, *SHIFTS.get((name, x, y), (x, y)), flip) for name, x, y, flip in garden.rows if name not in blizzard_props.FELLED and name != "pass_drift"]
    for some, cast in ([row for row in rows if row[2] >= BRINK], CAST), ([row for row in rows if row[2] < BRINK], (0.16, 0.05)):
        snow_cover.shadows(image, SimpleNamespace(rows=some, solid=garden.solid), cast, DIM)


def sow(image, garden):
    shadows(image, garden)


# --- 맵의 표 --------------------------------------------------------------------
at = lambda names: [[SPOTS[name][0], SPOTS[name][1]] for name in names]


def lee(x, y, back, aside=0):
    """바위 (x, y) 에서 바람을 등진 쪽으로 back, 아래 벼랑 쪽으로 aside 만큼 떨어진 자리(바닥의 px 로 잰 것)."""
    way = np.array([x - HILL[0], (y - HILL[1]) / 0.77])
    way /= np.hypot(*way)
    spot = way * back + np.array([-way[1], way[0]]) * aside
    return [round(float(x + spot[0])), round(float(y + spot[1] * 0.77))]


# 바위마다 바람을 등진 쪽에 섰다가, 아래쪽으로 돌아 나가 다음 바위로 갑니다
HIDES = [(lee(x, y, blizzard_props.FELLED[name]["radius"] + 70), lee(x, y, 0, blizzard_props.FELLED[name]["radius"] + 80)) for name, x, y, _ in ROCKS]
ROUTE = at(WAY[:WAY.index("gate") + 1]) + [spot for pair in HIDES for spot in pair] + at(["open", "eye", "mouth"]) + [[x, y] for x, y, _ in CLIMB[::2]] + at(["pass", "top", "top_e", "down", "exit"])
EXITS = [{"at": [x, y], "near": 90, "to": "", "unmade": blizzard_pass_story.camp.END} for x, y in ((5900, 1360), (5900, 1470), (5900, 1580), (5900, 1690))]
CAMPS = [[3300, 5620], [5090, 5290], [6320, 4900], [3560, 1400]]      # 언덕 밑에는 두지 않습니다. 거기서는 이야기가 끝난 자리에서 이어 하고(town.gd), 쓰러지면 싸움터의 앞(BEAR 의 retry)에서 다시 합니다
HOURS = [["white", 0, []]]
BREEZE = [{"kind": "snow", "in": [-200, -200, W + 400, H + 400], "much": {"white": 0.55, "pale": 0.26}}]
GAZE = [[2900, 1060, 2000, 420, 0, -260, 0.9]]         # 고갯마루: 얼어붙은 호수
VISTA = {"views": [{"in": [[0, 0, W, 1900]], "low": 1690, "north": {"set": "lake", "at": [3560, 1000], "look": [940, 468]}}]}
CALM = (560, 720)                                      # 언덕에서 이 안쪽(바닥의 px)에는 바람이 없고, 여기부터는 다 붑니다. 눈이 녹은 자리(WARM)를 밟는 순간 바람이 그칩니다
GATE = (10, 190)                                       # 비탈 아래쪽 벼랑(DROP)에서 이만큼 내려가면 바람이 없습니다. 두 돌기둥 사이가 하얀 벽입니다
# 바위 없는 비탈에는 길손들의 낮은 돌탑 둘이 서 있습니다. 날아간 담요가 차례로 걸리는 자리는 [걸리는 점 x, y, 그 물건의 발 x, y] 이고, 셋째와 넷째 바위의 꼭대기, 두 돌탑, 언덕의 꼭대기(곰의 장면이 그리는 담요와 같은 점)입니다
CAIRNS = [(3255, 3382), (2560, 2950)]
HOOKS = [[5100, 3872, *ROCKS[2][1:3]], [4145, 3456, *ROCKS[3][1:3]], *[[x + 6, y - 58, x, y] for x, y in CAIRNS], [HILL[0] + 8, HILL[1] - 166, *HILL]]
CLIMB_FAR = [(CALM[0] + CALM[1]) // 2, round(float(np.hypot(ROCKS[3][1] - HILL[0], (ROCKS[3][2] - HILL[1]) / 0.77))) - 130]      # 오르막: 바람이 그치는 데부터 넷째 바위를 막 떠난 데까지
assert list(blizzard_pass_bear.HOME) == list(HOME), "곰의 장면(blizzard_pass_bear.py)이 언덕의 자리를 다르게 알고 있습니다"
TOWN = blizzard_pass_story.TOWN | {"stage": NAME, "bear": blizzard_pass_bear.PLACES, "hooks": HOOKS}
DATA = {"props": [["cairn_snow_b", x, y, k == 1] for k, (x, y) in enumerate(CAIRNS)] + blizzard_pass_story.STONES, "hours": HOURS, "vista": VISTA, "gaze": GAZE, "breeze": BREEZE, "tracks": f"{NAME}_deep.png", "breath": True, "exits": EXITS, "music": ["midvinter", -12.0, 8.0], "start": [3290, 5740], "face": [1, 0], "great": True, "party": ["reed", "priest"], "fights": [row | {"apart": True} for row in blizzard_pass_fight.fights(BEAR)], "items": [], "camps": CAMPS, "route": ROUTE, "bear": BEAR, "gale": {"from": list(HILL), "over": f"{NAME}_gale.png", "climb": CLIMB_FAR}, "town": TOWN}


def deep(out):
    """발자국이 남을 만큼 눈이 쌓인 자리를 8px 마다 한 점으로 적은 그림(scripts/world/tracks.gd). 흰 곳이 눈입니다."""
    from PIL import Image
    land = journey_ground.Land(sys.modules[__name__], 8)
    see = land.view
    x, v = see.cols.astype(np.float32) * 8, see.pick.astype(np.float32) * 8
    snow = (see.at(land.snow) + snow_cover.ragged(x, v) > 0.5) & ~see.wall & ~see.open
    snow = ndimage.binary_closing(np.pad(snow, 4, mode="edge"), np.ones((5, 3)))[4:-4, 4:-4]
    Image.fromarray((snow * 255).astype(np.uint8)).save(Path(out) / f"{NAME}_deep.png", optimize=True)
    print("눈이 쌓인 자리", round(float(snow.mean()), 3))


def blows(out):
    """눈보라가 부는 세기를 16px 마다 한 점으로 적은 그림(scripts/world/gale.gd). 흰 곳에 다 붑니다. 자리의 표만 보므로 땅을 굽지 않고도 만듭니다."""
    from PIL import Image
    wide, tall = W // 16, H // 16
    x = (np.arange(wide) + 0.5)[None, :] * W / wide
    y = (np.arange(tall) + 0.5)[:, None] * H / tall
    far = np.hypot(x - HILL[0], (y - HILL[1]) / 0.77)
    much = smooth(far, *CALM) * (1 - smooth(y - np.interp(x, *zip(*DROP)), *GATE))
    Image.fromarray((np.broadcast_to(much, (tall, wide)) * 255).astype(np.uint8)).save(Path(out) / f"{NAME}_gale.png", optimize=True)


def export(land, garden, image, out):
    deep(out)
    blows(out)


def annotate(path):
    """자리의 그림에 걷는 길, 싸움터, 바람 그늘, 카메라가 보는 네모를 얹습니다."""
    from PIL import Image, ImageDraw
    image = Image.open(path).convert("RGB")
    pen = ImageDraw.Draw(image, "RGBA")
    pen.line([(x / 4, y / 4) for x, y in ROUTE], fill=(255, 70, 40, 255), width=3)
    x, y, w, h = FIELD
    pen.rectangle((x / 4, y / 4, (x + w) / 4, (y + h) / 4), outline=(40, 90, 255, 255), width=3)
    for x, y, name in BEAR["rocks"] + BEAR["trees"]:
        pen.ellipse((x / 4 - 34, y / 4 - 20, x / 4 + 34, y / 4 + 20), fill=(40, 60, 130, 160))
    for name, x, y, _ in ROCKS:
        wide, far = blizzard_props.FELLED[name]["lee"]
        way = np.array([x - HILL[0], (y - HILL[1]) / 0.77])
        way /= np.hypot(*way)
        side, tip = np.array([-way[1], way[0]]) * wide / 2, way * far
        pen.polygon([((x + p[0]) / 4, (y + p[1] * 0.77) / 4) for p in (side, tip, -side)], fill=(255, 255, 255, 200))
    for (_, ax, ay, _), (_, bx, by, _) in zip(ROCKS, ROCKS[1:]):
        print("바위 사이", round(float(np.hypot(bx - ax, by - ay))), end="  ")
    print("마지막 바위에서 언덕까지", round(float(np.hypot(ROCKS[-1][1] - HOME[0], ROCKS[-1][2] - HOME[1]))))
    for x, y, zoom, color in ((5900, 4240, 0.75, (255, 220, 0)), (4170, 3560, 0.75, (255, 220, 0)), (2000, 3220, 0.667, (60, 200, 255)), (3560, 1010, 8 / 9, (255, 60, 60))):
        w, h = 1280 / zoom / 4, 720 / zoom / 4
        pen.rectangle((x / 4 - w / 2, y / 4 - h / 2, x / 4 + w / 2, y / 4 + h / 2), outline=color + (255,), width=3)
    image.save(path)
    print("길의 길이", int(sum(np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(ROUTE, ROUTE[1:]))))


if __name__ == "__main__":
    journey_ground.run(sys.modules[__name__])
    if "--plan" in sys.argv:
        annotate(sys.argv[sys.argv.index("--plan") + 1])
    if "--tell" in sys.argv:                           # 바람의 세기도 자리의 표만 보므로 함께 다시 그립니다
        blows(sys.argv[2])
