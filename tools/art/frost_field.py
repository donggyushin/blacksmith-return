"""북쪽 길 셋째 날의 땅 「서리 싸움터」(frost_field)의 표입니다(기획서 4.7.5). 땅을 그리는 방법은 journey_ground.py, 물건은 frost_props.py, 들판에 선 갑옷의 줄은 이 파일의 ARMY 입니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/frost_field.py <재료 폴더들> game/assets/map [--plan <그림>]

남쪽 끝에서 북쪽을 보고 시작합니다. 창백한 한낮에 들어서서, 밤새 예배당의 불을 지키고, 아침에 북쪽 끝으로 나갑니다.
    서리 어귀(start, woods. 얼음 옷을 입은 마지막 붉은 나무) → 언덕마루(crest. 갑옷 수백 벌이 내려다보임) → 남쪽 들판(field_e 에서 서쪽으로 가로지름. mid 가 한가운데)
    → 얼다 만 개울과 돌다리(bridge) → 예배당의 마당(yard) → 지붕 없는 예배당(room. 화로가 맵의 가운데) → 북동쪽 틈 → 북쪽 들판 → 지평선이 트인 벼랑 끝(brow) → 나가는 자리(exit)
    예배당의 서쪽과 동쪽, 북쪽 들판은 모두 트여 있어, 밤에 갑옷이 사방에서 걸어옵니다
곁길 둘: 다리 앞의 서쪽에 있는 군대의 천막과 언 솥(camp), 개울이 떨어지던 모양 그대로 언 폭포(falls)
좌표는 (x, 화면 y) 이고, 땅의 모양(TERRACES, SKY, RAMPS, CREEKS)만 (x, v) 입니다: 화면의 y = v - 높이. up 이 바꿔 줍니다.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import frost_night
import frost_props
import frost_story
import journey_ground
from journey_ground import smooth

NAME = "frost_field"
W, H, VH = 7000, 5600, 5960
REACH = ["start"]
PROPS, PROPS_BY = frost_props.PROPS, frost_props


def up(level, points):
    """화면의 자리들을 그 높이의 땅의 자리(x, v)로 바꿉니다."""
    return [(x, y + level) for x, y in points]


# --- 배치 --------------------------------------------------------------------
NORTH, HILL, FALL = 90, 220, 360                       # 예배당이 선 북쪽 땅, 남쪽의 언덕마루, 언 폭포가 걸린 벼랑
HEARTH = (3500, 2130)                                  # 예배당의 화로. 예배당의 모든 자리는 여기서 잽니다
# 자리: (x, 화면 y, 높이, 가로 반지름, 세로 반지름)
SPOTS = {
    "start": (1000, 5440, 0, 460, 170), "woods": (1180, 5200, 0, 480, 230), "woods_e": (1720, 5270, 0, 430, 180),
    "hill": (2900, 5230, HILL, 400, 150), "crest": (3350, 5150, HILL, 560, 140), "hill_e": (4060, 5210, HILL, 640, 150), "top": (4700, 5200, HILL, 330, 130),
    "field_e": (5200, 4650, 0, 440, 210), "lane_a": (4650, 4490, 0, 460, 170), "mid": (3900, 4480, 0, 660, 230), "lane_b": (3120, 4400, 0, 480, 170), "lane_c": (2620, 4210, 0, 380, 190), "bridge_s": (2310, 3980, 0, 420, 130),
    "camp_in": (1800, 4190, 0, 380, 150), "camp": (1180, 4260, 0, 520, 270),
    "falls_in": (5760, 4400, 0, 360, 180), "falls_mid": (6120, 4130, 0, 300, 210), "falls": (6360, 3870, 0, 400, 140),
    "bridge_n": (2330, 3210, NORTH, 260, 130), "yard_in": (2520, 3180, NORTH, 300, 150), "yard_w": (3000, 3090, NORTH, 560, 420), "yard": (3500, 3090, NORTH, 700, 440), "yard_e": (4060, 3090, NORTH, 560, 420), "gate": (3500, 2790, NORTH, 320, 170),
    "room_w": (3020, 2140, NORTH, 720, 720), "room_e": (3980, 2140, NORTH, 720, 720), "west": (1700, 2150, NORTH, 1000, 1250), "west_n": (900, 1300, NORTH, 900, 640), "west_s": (900, 2800, NORTH, 900, 620), "east": (5150, 2150, NORTH, 760, 1250), "east_n": (5900, 1400, NORTH, 900, 760), "north": (3500, 1080, NORTH, 2300, 470), "north_w": (1300, 900, NORTH, 1200, 320),
    "road_n": (4420, 1240, NORTH, 380, 300), "brow": (4500, 760, NORTH, 700, 200), "exit": (5750, 720, NORTH, 440, 140),
}
BROW = [(-200, 660), (300, 630), (760, 590), (1180, 620), (1500, 575), (1900, 600), (2300, 540), (2700, 575), (3060, 530), (3500, 560), (3900, 505), (4300, 560), (4700, 520), (5100, 585), (5480, 530), (5900, 600), (6300, 560), (6700, 630), (7200, 600)]
# 개울의 한가운데(높이 0). 동쪽 벼랑의 언 폭포에서 시작해 서쪽으로 흐릅니다
STREAM = [(6350, 3560), (5900, 3520), (5300, 3590), (4600, 3740), (3850, 3800), (3150, 3780), (2650, 3700), (2300, 3660), (1800, 3680), (1200, 3780), (600, 3850), (-200, 3900)]
BANKS = 165                                            # 개울의 한가운데에서 북쪽 둔덕의 끝까지
# 높은 땅: (높이, 가장자리 (x, v))
TERRACES = [
    (NORTH, up(NORTH, BROW) + [(7200, 3380), (6500, 3380)] + [(x, y - BANKS) for x, y in STREAM[1:]]),
    (HILL, up(HILL, [(2500, 5900), (2440, 5600), (2480, 5380), (2590, 5190), (2800, 5085), (3040, 5050), (3350, 4995), (3700, 5010), (4000, 5065), (4300, 5080), (4700, 5045), (5050, 5030), (5450, 5080), (5900, 5010), (6400, 5060), (7200, 5000), (7200, 5900)])),
    (FALL, up(FALL, [(6010, 2560), (6030, 2860), (6110, 3040), (6350, 3070), (6600, 3040), (6800, 3085), (7200, 3060), (7200, 2300), (6500, 2280), (6150, 2350)])),
]
SKY = [(-900, -900), (7900, -900), (7900, 900), (-900, 900)]      # 북쪽 벼랑 너머. 지평선까지 트인 평원이 내려다보입니다
RAMPS = [
    ("dirt", 330, [(2110, 5310, 0), (2400, 5390, 110), (2700, 5460, HILL)]),
    ("dirt", 340, [(4830, 5400, HILL), (5000, 5170, 110), (5170, 4840, 0)]),
    ("dirt", 300, [(2300, 3520, 0), (2310, 3430, 45), (2330, 3320, NORTH)]),
]
# 이어지는 길: (자리, 자리, 휨, 흙길의 너비 절반). 군대가 지나간 길이라 들판에서는 넓고 수레바퀴 자국이 얼어붙어 있습니다(finish). 언덕과 어귀에서는 좁습니다
TRAILS = [
    ((1000, 5760, 0), "start", 0, 60), ("start", "woods", 0, 60), ("woods", "woods_e", 20, 60), ("woods_e", (2110, 5310, 0), 0, 62), ((2700, 5240, HILL), "hill", 0, 60), ("hill", "crest", 0, 56), ("crest", "hill_e", 0, 56), ("hill_e", "top", 0, 60), ("top", (4830, 5180, HILL), 0, 62),
    ((5170, 4840, 0), "field_e", 0, 88), ("field_e", "lane_a", 10, 100), ("lane_a", "mid", 0, 104), ("mid", "lane_b", 0, 104), ("lane_b", "lane_c", 0, 102), ("lane_c", "bridge_s", 0, 100), ("bridge_s", (2300, 3780, 0), 0, 96),
    ("bridge_s", "camp_in", 20, 50), ("camp_in", "camp", 0, 46), ("field_e", "falls_in", 0, 42), ("falls_in", "falls_mid", 0, 38), ("falls_mid", "falls", 0, 34),
    ((2330, 3230, NORTH), "yard_in", 0, 84), ("yard_in", "yard_w", 10, 76), ("yard_w", "yard", 0, 70), ("yard", "gate", 0, 74), ("yard", "yard_e", 0, 40), ("yard_e", (4760, 3060, NORTH), 0, 44), ((4760, 3060, NORTH), "east", 0, 40),
    ((4090, 1580, NORTH), "road_n", 0, 60), ("road_n", "brow", 0, 62), ("brow", (5200, 730, NORTH), 0, 60), ((5200, 730, NORTH), "exit", 0, 58), ("exit", (6020, 640, NORTH), 0, 56), ("east", "road_n", 0, 36), ((2440, 2150, NORTH), "west", 0, 34),
]
CREEKS = [(105, STREAM)]
LAKES = [(6350, 3570, 290, 105)]
FORDS, FALLS = [], []
# 완만하게 솟은 둔덕: (x, v, 가로 반지름, 세로 반지름, 높이). 들판이 너울져 보입니다
MOUNDS = [(3500, 4100, 900, 260, 26), (4700, 4800, 800, 240, 22), (2600, 4900, 700, 260, 24), (1300, 1700, 800, 420, 26), (700, 2700, 700, 460, 30), (5500, 1800, 700, 420, 26), (5200, 3000, 620, 340, 22), (2300, 1000, 900, 300, 26), (6100, 1100, 800, 300, 24), (6200, 4900, 760, 260, 24)]
DIP = (18, 46)
DECKS = [(2170, 3480, 2430, 3860)]                     # 돌다리의 위

# --- 예배당 ------------------------------------------------------------------
HX, HY = HEARTH


def at_hearth(points):
    return [(HX + x, HY + y) for x, y in points]


ROOM = at_hearth([(-640, -530), (480, -530), (700, -560), (1080, -370), (1050, 560), (-1000, 560), (-1000, -350)])      # 돌바닥이 깔린 방의 안쪽
# 벽의 밑자리(걷지 못하는 자리. 화로에서 잰 다각형). 북동쪽 틈은 x +480~+700, 서쪽 틈은 y -60~+200, 남쪽의 큰 문은 x -130~+130 입니다
WALLS = {
    "north": [(-650, -590), (480, -590), (480, -528), (-640, -528)],
    "glass": [(690, -625), (1110, -415), (1110, -353), (690, -561)],
    "west": [(-640, -590), (-640, -526), (-1040, -326), (-1040, -390)],
    "west_a": [(-1055, -360), (-945, -360), (-945, -60), (-1055, -60)], "west_b": [(-1055, 200), (-945, 200), (-945, 575), (-1055, 575)],
    "east_a": [(1000, -380), (1110, -380), (1110, 575), (1000, 575)],
    "south_a": [(-1055, 535), (-130, 535), (-130, 585), (-1055, 585)], "south_b": [(130, 535), (1110, 535), (1110, 585), (130, 585)],
}
DOOR = [(-130, 540), (130, 540), (130, 582), (-130, 582)]      # 큰 문이 닫혔을 때 막는 자리
BLOCKS = [at_hearth(shape) for shape in WALLS.values()]
PATCHES = {"t_slab": [[(x, y, NORTH) for x, y in at_hearth([(-700, -580), (520, -580), (700, -600), (1110, -400), (1110, 600), (-1060, 600), (-1060, -380)])]]}
# 큰 벽은 세로로 잘라 놓습니다: (자르는 자리들 x, 땅에 닿는 줄의 왼쪽 끝 y, 오른쪽 끝 y). 모두 그림 안의 px 입니다. 비스듬한 벽은 조각마다 앞뒤를 가르는 줄이 다르고, 북쪽 벽은 창 사이의 기둥에서 잘라 가려진 데만 비칩니다
CUTS = {
    "wall_north": ([0, 150, 490, 790, 1120], 518, 518),
    "wall_glass": (list(range(0, 421, 60)), 443, 653),
    "wall_west": (list(range(0, 401, 50)), 589, 389),
}


def slabs(name, x, y):
    """벽 하나를 자른 조각들의 자리."""
    edges, left, right = CUTS[name]
    wide, foot = frost_props.NEW[name]["size"][0], frost_props.NEW[name]["foot"]
    out = []
    for k, (x0, x1) in enumerate(zip(edges, edges[1:])):
        base = round(left + (right - left) * (x0 + x1) / 2 / wide)
        frost_props.cut(name, f"{name}_{k}", x0, x1, base)
        out.append((f"{name}_{k}", x + (x0 + x1) // 2 - foot[0], y + base - foot[1], False))
    return out


# 벽의 그림: (이름, 화로에서 잰 발의 자리 x, y, 뒤집기)
CHAPEL = [
    ("wall_north", -640, -530, False), ("wall_glass", 690, -565, False), ("wall_west", -640, -530, False),
    ("side_b", -1000, -60, False), ("side_a", -1000, 570, False), ("side_a", 1055, 80, False), ("side_a", 1055, 570, False),
    ("low_a", -800, 580, False), ("low_b", -420, 580, False), ("low_a", 440, 580, True), ("low_b", 800, 580, True), ("low_c", 1000, 582, False), ("low_c", -960, 584, False),
    ("gate_post_a", -190, 582, False), ("gate_post_b", 190, 582, False), ("gate_open", 0, 580, False),
    ("hearth_stone", 0, 0, False), ("altar", 0, -440, False), ("pulpit", -760, -130 - 200, False),
    ("pew_heap", -470, -400, False), ("pew_heap", 880, -210, True), ("pew_heap", -780, 440, False), ("pew_heap", 790, 440, True),
    ("rubble_b", -1010, 262, False), ("rubble_c", -985, -112, False), ("rubble_c", 352, -496, True), ("rubble_c", 752, -486, False),      # 두 틈의 옆. 틈에서 화로까지 곧은 길의 양옆 70px 은 비웁니다(갑옷이 걸어 들어오는 길)
]

# 손으로 놓는 물건: (이름, x, 화면 y, 뒤집기)
LANDMARKS = [
    # 서리 어귀: 얼음 옷을 입은 붉은 나무 두 그루가 문처럼 섭니다
    ("iced_maple_a", 610, 5330, False), ("iced_maple_a", 1560, 5080, True), ("iced_maple_b", 620, 5080, False), ("iced_maple_b", 1330, 4960, True), ("waystone", 1330, 5450, False), ("rime_b", 930, 4950, True), ("rime_a", 1990, 5080, False), ("iced_maple_a", 1720, 5520, False),
    # 언덕마루
    ("waystone_rime", 2780, 5180, False), ("banner_c", 3720, 5085, False), ("rock_frost_a", 4420, 5120, False), ("rime_a", 4560, 5130, True), ("waystone_rime", 4880, 5110, False),
    # 남쪽 들판의 한가운데
    ("wagon", 3640, 4400, False), ("barrels", 3850, 4350, False), ("drum", 4260, 4600, False), ("banner_a", 4530, 4290, False), ("rack", 3280, 4540, False), ("banner_b", 2880, 4200, False), ("banner_a", 5270, 4330, True), ("stakes", 5480, 4640, False), ("stakes", 2990, 4570, True), ("banner_a", 3660, 4180, False), ("banner_b", 3820, 4690, False),
    ("banner_a", 2580, 3960, False), ("banner_b", 2040, 3990, True), ("stakes", 2820, 4010, False),
    # 군대의 천막과 언 솥
    ("army_tent_a", 900, 4190, False), ("army_tent_b", 1360, 4130, True), ("army_tent_b", 820, 4450, False), ("pot_frozen", 1200, 4330, False), ("rack", 1560, 4420, True), ("barrels", 1130, 4070, True), ("banner_b", 1640, 4080, False),
    # 언 폭포
    ("icicle_a", 6040, 3880, False), ("icicle_b", 6690, 3860, True), ("icicle_b", 6590, 3940, False), ("rime_a", 5830, 4060, True),
    # 다리와 마당. 낮은 돌담이 마당을 두르고, 길이 드나드는 서쪽과 동쪽은 트여 있습니다
    ("banner_a", 2110, 3170, False), ("banner_a", 2540, 3010, True), ("banner_a", 3170, 2800, False), ("banner_b", 3850, 2800, True),
    ("yard_wall_c", 2700, 3040, False), ("rubble_a", 2700, 3352, True), ("yard_wall_a", 2960, 3432, False), ("yard_wall_b", 3262, 3462, False), ("rubble_c", 3420, 3476, False), ("yard_wall_a", 3740, 3484, True), ("yard_wall_a", 4110, 3466, False),
    ("yard_wall_c", 4440, 3010, True), ("yard_wall_c", 4440, 3486, False),
    # 북쪽 들판과 벼랑 끝
    ("banner_a", 4230, 1150, False), ("banner_b", 4720, 1110, True), ("rime_a", 5480, 690, False), ("waystone_rime", 6080, 600, True), ("rime_b", 4170, 640, True), ("banner_c", 4960, 640, False),
]
SEEN = [(6300, 5200, 7000, 5600, 2), (6880, 2840, 7000, 3060, 2)]      # 걸을 자리에서 조금 멀지만 화면의 구석에 걸릴 수 있는 두 곳
BAKED = [("bridge_stone", 2300, 3900), ("fall_frozen", 6350, 3600)]


# --- 들판에 선 갑옷 ------------------------------------------------------------
# 부대: (종류, 첫 줄의 왼쪽 x, 오른쪽 x, 맨 뒷줄(북쪽) y, 맨 앞줄(남쪽) y). 모두 북쪽을 보고 섰고, 몇 벌은 조금 비스듬합니다. 부대가 선 자리는 걷지 못합니다
ARMY = [
    # 남쪽 들판: 길의 북쪽(개울가)과 남쪽(언덕마루 바로 아래)
    ("spear", 3010, 3570, 3960, 4262), ("shield", 3780, 4440, 3905, 4300), ("bow", 4630, 5180, 3830, 4330), ("shield", 5370, 5710, 3760, 4140),
    ("shield", 2560, 3010, 4660, 4980), ("spear", 3180, 3740, 4710, 4930), ("bow", 3900, 4460, 4760, 4985), ("shield", 4610, 4840, 4830, 4985), ("spear", 1800, 2250, 4430, 4740), ("bow", 5700, 6480, 4680, 4950), ("spear", 6560, 6900, 4300, 4600),
    # 서쪽 들판
    ("shield", 920, 1580, 2820, 3200), ("spear", 920, 1580, 2150, 2530), ("bow", 920, 1580, 1480, 1860), ("shield", 180, 720, 2440, 3120), ("spear", 180, 720, 1500, 2180),
    # 동쪽 들판
    ("spear", 5340, 5880, 2720, 3100), ("shield", 5340, 5980, 2030, 2410), ("bow", 5340, 5900, 1400, 1740), ("shield", 6140, 6800, 1450, 2130),
    # 북쪽 들판
    ("bow", 180, 840, 740, 1120), ("shield", 1040, 1700, 720, 1100), ("spear", 1900, 2560, 700, 1080), ("shield", 2760, 3320, 680, 1060), ("bow", 3510, 4070, 680, 1060), ("spear", 4910, 5470, 980, 1210), ("shield", 5650, 6210, 960, 1190), ("bow", 6350, 6900, 720, 1100),
]
STEP = (112, 76)                                       # 옆 사람과의 사이, 뒷줄과의 사이
# 따로 떨어져 선 갑옷: (종류, x, y, 방향)
LONE = [("spear", 3700, 5078, "north"), ("shield", 4030, 5118, "north-west"), ("bow", 4300, 5142, "north"),
        ("shield", 4230, 3130, "north"), ("spear", 4090, 2880, "south"), ("shield", 4330, 3370, "north-east"), ("spear", 2870, 2850, "north"), ("shield", 2960, 3330, "north-west"), ("bow", 3930, 3392, "north")]


def squads():
    """부대마다, 옆으로 나란히 선 줄마다 [종류, x, y, 방향]. 자리는 늘 같습니다. 끝에는 따로 선 갑옷이 한 벌씩 한 줄로 붙습니다."""
    rng = np.random.default_rng(77)
    out = []
    for kind, x0, x1, y0, y1 in ARMY:
        squad = []
        for r in range((y1 - y0) // STEP[1] + 1):
            squad.append([])
            for c in range((x1 - x0) // STEP[0] + 1):
                roll = rng.random(4)
                x = x0 + c * STEP[0] + (roll[0] - 0.5) * 22 + (r % 2) * 18
                y = y1 - r * STEP[1] + (roll[1] - 0.5) * 16
                way = "north" if roll[2] < 0.78 else "north-east" if roll[2] < 0.89 else "north-west"
                if roll[3] < 0.95:                     # 군데군데 이가 빠져 있습니다
                    squad[-1].append([kind, int(x), int(y), way])
        out.append(squad)
    return out + [[[list(one)]] for one in LONE]


def army():
    """갑옷 하나하나 [종류, x, y, 방향]. 북쪽부터 적습니다."""
    return sorted((one for squad in squads() for row in squad for one in row), key=lambda one: one[2])


def lines():
    """맵 json 의 host: 옆으로 나란히 선 한 줄마다 [앞뒤를 가르는 y, [[종류, x, y, 방향], ...]]. 종류와 방향은 world/host.gd 의 KINDS, WAYS 의 차례입니다."""
    kinds, ways = ["shield", "spear", "bow"], {"south": 0, "south-east": 1, "east": 2, "north-east": 3, "north": 4, "north-west": 5, "west": 6, "south-west": 7}
    out = []
    for squad in squads():
        for row in squad:
            if row:
                out.append([max(y for _, _, y, _ in row), [[kinds.index(kind), x, y, ways[way]] + gloom(x, y) for kind, x, y, way in sorted(row, key=lambda one: one[2])]])
    return sorted(out, key=lambda one: one[0])


RIM = [(x, y) for x, y in up(-HILL, TERRACES[1][1])[2:-1]]      # 언덕마루의 북쪽 끝(화면의 자리)


def gloom(x, y):
    """언덕 바로 너머에 서서 그늘진 갑옷의 다섯째 값(0~1). 그늘이 없으면 적지 않습니다."""
    off = float(np.interp(x, *zip(*RIM))) - y
    much = 0.0 if x < 2500 or not 0 < off < 230 else round(0.8 * (1 - off / 230), 2)
    return [much] if much > 0.04 else []


def ranks():
    """갑옷이 선 자리(걷지 못하는 자리): 부대는 네모로, 따로 선 것은 발밑만."""
    out = [[(x0 - 46, y0 - 18), (x1 + 64, y0 - 18), (x1 + 64, y1 + 14), (x0 - 46, y1 + 14)] for _, x0, x1, y0, y1 in ARMY]
    return out + [[(x + 32 * np.cos(a), y - 4 + 18 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 12, endpoint=False)] for _, x, y, _ in LONE]


BLOCKS += ranks()
for name, x, y, flip in CHAPEL:
    LANDMARKS += slabs(name, HX + x, HY + y) if name in CUTS else [(name, HX + x, HY + y, flip)]


# --- 들판의 얼굴 ----------------------------------------------------------------
WOODS = [(180, 4700), (1700, 4640), (2420, 4830), (2470, 5200), (2380, 5700), (-300, 5700), (-300, 4640)]      # 서리 어귀: 어제의 붉은 숲이 얼음 옷을 입고 끝나는 자리


def sunny(land):
    """들판은 트여 있어 1, 어귀의 숲은 나무 그늘이 져 0. 낙엽이 깔린 정도(land.leaf)도 여기서 정해 둡니다."""
    wood = land.within([WOODS])
    L, rows = land.L, np.arange(land.L.shape[0])

    def south(off):                                    # 남쪽으로 off 만큼 떨어진 자리의 높이
        return L[np.clip(rows + round(off / land.q), 0, len(rows) - 1)]
    land.under = land.blur(sum(((L < 60) & (south(HILL + off) > HILL - 60)).astype(np.float32) for off in (4, 24, 52, 88, 132, 184)) / 6, 9)      # 언덕마루의 북쪽 끝 너머. 220px 아래의 땅이라 푸른 그늘에 잠깁니다
    land.lip = (L > HILL - 60) & (south(-12) < HILL - 90)
    land.leaf = (smooth(wood + 60 * land.noise(210, 51) + 24 * land.noise(60, 52), -150, 190) * (land.L < 60)).astype(np.float32)
    return 2.4 - 2.2 * smooth(wood, -60, 160) * (1 - 0.6 * smooth(land.trail, -190, -40))      # 1 을 넉넉히 넘겨, 들판에 잎 사이로 든 햇살의 얼룩이 지지 않게 합니다


def calm(a, mean, flat, grey):
    """무늬를 가라앉힙니다: 평균 빛깔(mean) 쪽으로 모아 얼룩을 줄이고, 빛깔을 조금 뺍니다. 그래야 그 위에 선 사람과 붉은 예고가 눈에 띕니다."""
    was, want = np.array(mean[0], np.float32), np.array(mean[1], np.float32)
    a = want + (a - was) * want.mean() / was.mean() * flat
    return a * (1 - grey) + (a @ np.array([0.30, 0.55, 0.15], np.float32))[..., None] * grey


def small(name):
    """무늬를 절반으로 줄인 것의 이름."""
    key = name + "_small"
    if key not in journey_ground._sheets:
        a = journey_ground.sheet(name)
        journey_ground._sheets[key] = a.reshape(a.shape[0] // 2, 2, a.shape[1] // 2, 2, 3).mean((1, 3))
    return key


# 무늬마다 (본디의 평균 빛깔, 깔고 싶은 평균 빛깔): 서리가 두꺼운 은빛 풀, 서리가 얇아 풀빛이 비치는 자리, 얼어붙은 낙엽, 언 흙
SILVER, THIN, LITTER, MUD = ((139, 140, 142), (174, 194, 222)), ((139, 140, 142), (134, 158, 176)), ((89, 27, 17), (146, 122, 128)), ((241, 178, 128), (146, 144, 156))


def turf(land, at, spots, sy, x):
    """은빛 풀. 서리가 두꺼운 자리와 얇은 자리가 섞이고, 어귀에는 어제의 붉은 낙엽이 서리에 묻혀 있습니다."""
    grass = journey_ground.scatter(small("t_frost"), sy, x, 45, 260)
    ragged = 0.30 * spots(40, 53) + 0.16 * spots(12, 54) + 0.08 * spots(4, 55)
    thin = spots(330, 61) + 0.5 * spots(110, 62) + ragged
    image = np.where((thin > 0.75)[..., None], calm(grass, THIN, 0.50, 0.55), calm(grass, SILVER, 0.48, 0.55))
    image = np.where((np.abs(thin - 0.75) < 0.05)[..., None], image * 0.95, image)
    leaves = calm(journey_ground.scatter(small("t_leaves"), sy, x, 47), LITTER, 0.52, 0.42)
    return np.where((at(land.leaf) + 0.35 * ragged > 0.5)[..., None], leaves, image)


def dirt(land, at, spots, sy, x, dry=False):
    """얼어붙은 흙길. 군대의 수레가 지나간 바퀴 자국 두 줄이 길을 따라 그대로 얼어 있습니다. dry 는 웅덩이가 고이지 않는 자리입니다(첫눈 언덕의 바위 지붕 밑)."""
    earth = calm(journey_ground.scatter("t_path", sy, x, 50), MUD, 0.60, 0.35)
    road = at(land.road) + 3.0 * spots(40, 71) + 1.2 * spots(9, 72)
    rut = (np.abs(road - 62) < 7) & (spots(130, 73) > -1.1)      # 길의 한가운데에서 40px 쯤 떨어진 두 줄
    lip = (np.abs(road - 62) < 10) & ~rut & (spots(130, 73) > -1.1)
    image = np.where(rut[..., None], earth * np.array([0.74, 0.76, 0.84], np.float32), earth)
    image = np.where(lip[..., None], image * 0.55 + np.array([226, 234, 246], np.float32) * 0.45, image)
    ice = np.where(dry, -9, spots(58, 74) + 0.4 * spots(17, 75) + 0.15 * spots(5, 76))      # 얼어붙은 웅덩이
    glass = np.array([176, 200, 222], np.float32) + 26 * np.clip(spots(16, 77), -1, 1.4)[..., None]
    image = np.where((ice > 1.75)[..., None], glass, image)
    return np.where(((ice > 1.62) & (ice <= 1.75))[..., None], image * 0.4 + np.array([232, 240, 250], np.float32) * 0.6, image)


ROW, ROWS = 64, 8                                      # 돌바닥의 한 줄의 높이(절반으로 줄인 뒤)와, 무늬에 그려진 줄의 수


def pave(name, sy, x):
    """예배당의 돌바닥. 돌판 하나가 200px 이라 사람의 걸음에 맞게 절반으로 줄이고, 줄마다 무늬의 다른 줄을 골라 옆으로 밀어 깔아 되풀이가 보이지 않게 합니다."""
    a = journey_ground.sheet(small("t_slab"))
    rng = np.random.default_rng(12)
    pick, slide = rng.integers(0, ROWS, H // ROW + 2), rng.integers(0, a.shape[1], H // ROW + 2)
    row = (sy // ROW).astype(np.int64)
    return calm(a[pick[row] * ROW + (sy.astype(np.int64) % ROW), (x.astype(np.int64) + slide[row]) % a.shape[1]], ((145, 149, 153), (140, 142, 154)), 0.86, 0.45)


def rock(a):
    """개울가의 바위벽: 보랏빛을 빼고 서리 낀 잿빛으로 돌립니다."""
    grey = (a @ np.array([0.30, 0.55, 0.15], np.float32))[..., None]
    return (a * 0.38 + grey * 0.62) * np.array([0.98, 1.05, 1.16], np.float32) + 10


HANG = ("t_frost", (1.28, 1.34, 1.42))
HAZE = (198, 210, 230)
FLOW = True


def shelf(deep, x, v):
    """개울에서 언 자리의 안쪽으로 양수인 거리(px). 양쪽 기슭에서 자라 나온 얼음과, 가운데로 떠내려가다 멈춘 얼음판입니다. 폭포가 떨어지던 못은 통째로 얼었습니다."""
    n = journey_ground.noise
    bank = 40 + 20 * n(x, v, 150, 81) + 8 * n(x, v, 44, 82) + 4 * n(x, v, 13, 83) - deep
    floe = 26 * (n(x, v * 1.7, 62, 84) + 0.35 * n(x, v * 1.7, 20, 85) - 1.0)
    pond = 150 * (1.12 + 0.10 * n(x, v, 60, 86) - np.hypot((x - 6350) / 420, (v - 3560) / 190))
    return np.maximum.reduce([bank, floe, pond])


def pool(land, at, spots, sy, x, deep, tone):
    """얼다 만 개울. 가운데로만 검푸른 물이 흐릅니다."""
    see, X, V = land.view, at(land.X), at(land.V)
    ice = shelf(deep, X, V)
    lip = shelf(-at(see.shift(land.water, -8)), X, V - 8)      # 얼음의 남쪽 끝은 두께가 보입니다
    flow = np.clip(-ice / 60, 0, 1)[..., None]
    water = np.array([66, 104, 138], np.float32) * (1 - flow) + np.array([34, 58, 92], np.float32) * flow
    streak = journey_ground.noise(X * 0.22, V, 9, 87) + 0.5 * spots(30, 88)
    water = np.where((streak > 1.15)[..., None], water * 0.62 + np.array([170, 200, 224], np.float32) * 0.38, water)
    water = np.where((lip > 0)[..., None], np.array([112, 150, 188], np.float32), water)
    pale = 0.5 + 0.5 * np.clip(0.6 * spots(70, 89) + 0.3 * spots(18, 90), -1, 1)[..., None]
    solid = np.array([176, 202, 224], np.float32) * (1 - pale) + np.array([218, 230, 242], np.float32) * pale
    crack = np.minimum(np.abs(spots(120, 91) + 0.12 * spots(14, 92)), np.abs(spots(86, 93) + 0.12 * spots(11, 94) - 0.6))
    solid = np.where((crack < 0.022)[..., None], np.array([240, 247, 252], np.float32), solid)
    solid = np.where(((crack >= 0.022) & (crack < 0.045))[..., None], solid * 0.90, solid)
    solid = np.where((ice < 4)[..., None], np.array([244, 250, 254], np.float32), solid)
    image = np.where((ice > 0)[..., None], solid, water)
    image = np.where((deep < 5)[..., None], image * 0.5 + np.array([228, 238, 248], np.float32) * 0.5, image)
    return image * (0.70 + 0.30 * tone)


def still(land):
    """물결이 흐르지 않는 자리(언 자리)."""
    at = land.view.at
    return shelf(-at(land.water), at(land.X), at(land.V)) > -9


def finish(land, image, at, spots, shade, grown):
    """옅은 구름 사이로 드는 창백한 볕과 서리."""
    glint = spots(260, 66) + 0.45 * spots(80, 67) + 0.18 * spots(20, 68) + 0.08 * spots(5, 69)
    step = (0.5 * (glint > 0.6) + 0.5 * (glint > 1.05) - 0.5 * (glint < -0.8) - 0.4 * (glint < -1.3))[..., None]
    image = image * (1 + step * np.array([0.11, 0.09, 0.05], np.float32))
    bright = image.mean(-1)
    vein = smooth(bright - cv2.GaussianBlur(bright, (0, 0), 5), 5, 26) * smooth(0.55 * spots(90, 75) + 0.35 * spots(24, 74), -0.9, 1.0) * grown
    vein = (np.round(vein * 3) / 3)[..., None]
    image = image * (1 - 0.55 * vein) + np.array([240, 246, 253], np.float32) * 0.55 * vein
    deep = np.clip(np.round((at(land.under) + 0.06 * spots(24, 78) * (at(land.under) > 0.02)) * 7) / 7, 0, 1)[..., None]
    image = image * (1 - deep * np.array([0.50, 0.42, 0.25], np.float32)) + np.array([128, 160, 210], np.float32) * 0.12 * deep
    image = np.where(at(land.lip)[..., None], image * 0.40 + np.array([246, 250, 255], np.float32) * 0.60, image)      # 언덕 끝에 하얗게 선 서리
    if "t_slab" in land.patch:
        image = floor(land, image, at, spots)
    if land.q == 1:
        LAND.append(land)
    return image


LAND = []                                              # 다 그린 땅. 언덕 끝에 풀을 놓을 때(sow) 씁니다


def floor(land, image, at, spots):
    """예배당의 돌바닥: 벽 밑과 무너진 틈에서 서리가 번져 들고, 화로 둘레는 오래된 그을음이 남아 있습니다."""
    inside = at(land.patch["t_slab"])
    x, y = at(land.X), at(land.V) - np.maximum(at(land.L), 0)
    far = np.hypot(x - HX, (y - HY) / 0.62)
    gap = np.minimum(np.hypot((x - HX - 590) / 1.2, (y - HY + 545) / 0.8), np.hypot((x - HX + 1000) / 0.9, (y - HY - 70) / 1.0))
    ragged = 34 * spots(70, 95) + 16 * spots(20, 96) + 7 * spots(6, 97)
    grain = np.clip((image.mean(-1) - 128) / 60, -1, 1)                              # 서리는 돌의 도드라진 결에 먼저 앉습니다
    rime = np.maximum(120 - inside, 330 - gap) + ragged + 44 * grain
    much = (0.24 * (rime > 0) + 0.18 * (rime > 40) + 0.14 * (rime > 84) + 0.08 * (rime > 130)) * (inside > 0)
    image = image * (1 - much[..., None]) + np.array([224, 233, 245], np.float32) * much[..., None]
    soot = (0.20 * (far + 0.8 * ragged < 330) + 0.20 * (far + 0.8 * ragged < 215)) * (inside > 0)
    return image * (1 - soot[..., None] * np.array([0.86, 0.92, 0.98], np.float32))


# 흩뿌리는 것: (이름들, 한 칸의 px, 나올 확률, 흙길에서 떨어질 거리, 걸을 자리를 가려도 되는 정도, 자라는 곳).
# 자라는 곳은 어귀의 숲 "woods", 언덕 "hill", 들판 "field"
GROWTH = [
    (["rime_a", "rime_b", "iced_maple_a", "rime_b", "iced_maple_b"], 215, 0.95, 120, 0.05, "woods"), (["rime_b", "rime_c", "iced_maple_b", "rime_c"], 170, 0.75, 90, 0.06, "woods"),
    (["rime_a", "rime_b"], 420, 0.55, 260, 0.03, "hill"), (["rime_c", "rime_b"], 620, 0.40, 200, 0.05, "field"),
    (["rock_frost_a", "rock_frost_b", "rock_frost_b"], 460, 0.40, 90, 0.30, "woods hill field"), (["rock_frost_c"], 260, 0.35, 40, 1, "woods hill field"),
    (["grass_frost_a", "grass_frost_b", "grass_frost_c", "grass_frost_d"], 190, 0.42, 20, 1, "woods hill field"), (["flower_ice_a", "flower_ice_b"], 330, 0.40, 24, 1, "hill field"),
]
HEDGE = [(["grass_frost_a", "grass_frost_c", "rock_frost_c", "flower_ice_a", "grass_frost_d"], 150, 0.55, 0.6)]
SEAL = True


def bloom(walk):
    """들꽃은 피지 않습니다."""
    return np.zeros(walk.shape, np.float32)


def place(x, y, sun):
    if cv2.pointPolygonTest(np.array(WOODS, np.float32), (float(x), float(y)), False) >= 0:
        return "woods"
    if y > 4990:
        return "hill"
    return "field"


def strew(image, garden):
    """달아난 사람들이 벗어 던진 장화와 장갑. 부대의 뒤에서 시작해 온 길을 거슬러 남쪽 숲까지 드문드문 이어집니다."""
    rng = np.random.default_rng(19)
    names, odds = ["boots_a", "boots_b", "gloves", "helm", "shield_flat"], [0.36, 0.28, 0.22, 0.08, 0.06]
    spots = []
    for _, x0, x1, _, y1 in ARMY:
        for _ in range(int(3 + (x1 - x0) / 130)):
            spots.append((rng.uniform(x0 - 30, x1 + 40), y1 + 46 + rng.exponential(110)))
    way = [one for one in ROUTE[:ROUTE.index([3000, 3090]) + 1]]
    for (ax, ay), (bx, by) in zip(way, way[1:]):
        far = np.hypot(bx - ax, by - ay)
        for gone in np.arange(rng.uniform(0, 90), far, 90):
            x, y = ax + (bx - ax) * gone / far, ay + (by - ay) * gone / far
            if rng.random() < (0.22 if x < 2100 and y > 4900 else 0.45 if y > 5000 else 0.62):
                spots.append((x + rng.normal(0, 74), y + rng.normal(0, 46)))
    inside = [np.array(shape, np.float32) for shape in ranks()]
    put = 0
    for x, y in sorted(spots, key=lambda one: one[1]):
        x, y = int(np.clip(x, 60, W - 60)), int(np.clip(y, 60, H - 30))
        if not garden.solid[y, x] or garden.water[y, x] < 20 or 3340 < y < 3920 and 2100 < x < 2500 or any(cv2.pointPolygonTest(shape, (float(x), float(y)), False) >= 0 for shape in inside):
            continue
        name = rng.choice(names, p=odds)
        a = journey_ground.piece(name)[0]
        a = a[:, ::-1] if rng.random() < 0.5 else a
        journey_ground.puddle(image, x + 4, y - 5, a.shape[1] * 0.56, 13, 0.34)
        journey_ground.stamp(image, a, x - a.shape[1] // 2, y - a.shape[0], 0.98)
        put += 1
    print("떨어진 장화와 장갑", put)


def crest(image, garden):
    """언덕마루의 북쪽 끝을 따라 언 풀 포기를 놓습니다. 끝이 어디인지 눈에 띄고, 그 너머가 낮아 보입니다."""
    rng = np.random.default_rng(23)
    high = LAND[0].view.at(LAND[0].L)
    for x in range(2620, W - 20, 34):
        column = high[4880:5330, x]
        steps = np.argwhere((column[1:] > HILL - 60) & (column[:-1] < 70))
        if len(steps) == 0 or rng.random() < 0.18:
            continue
        a = journey_ground.piece(TUFTS[rng.integers(4)])[0]
        a = a[:, ::-1] if rng.random() < 0.5 else a
        journey_ground.stamp(image, a, x - a.shape[1] // 2, 4880 + int(steps[-1][0]) + int(rng.uniform(10, 22)) - a.shape[0], 1.0)


TUFTS = ["grass_frost_a", "grass_frost_b", "grass_frost_c", "grass_frost_d"]


def sow(image, garden):
    """땅에 굽는 작은 것들: 얼어붙은 풀 포기, 갑옷과 벽의 그늘. 게임의 물건으로 두지 않아 화면을 느리게 하지 않습니다."""
    from PIL import Image
    for shape in WALLS.values():
        journey_ground.shed(image, at_hearth(shape), 0.36)
    for _, x, y, _ in army():
        journey_ground.puddle(image, x + 12, y - 2, 58, 21, 0.46)
    strew(image, garden)
    rng, step = np.random.default_rng(31), 30
    cuts = {}
    for name in TUFTS:                                 # 발치에 오는 작은 포기. 본디 크기(무릎 높이)로 구우면 뒤에 선 사람의 발이 풀 위에 떠 보입니다
        a = Image.fromarray(journey_ground.piece(name)[0])
        for k, size in enumerate((0.42, 0.52, 0.64)):
            one = np.array(a.resize((max(1, int(a.width * size)), max(1, int(a.height * size))), Image.LANCZOS))
            one[one[..., 3] < 120] = 0
            one[..., 3] = np.where(one[..., 3] > 0, 255, 0)
            cuts[name, k] = one
    gy, gx = np.mgrid[0:H:step, 0:W:step]
    y, x = np.clip((gy + rng.uniform(0, step, gy.shape)).astype(int), 0, H - 1), np.clip((gx + rng.uniform(0, step, gx.shape)).astype(int), 0, W - 1)
    roll, pick, big, flip = rng.random(gy.shape), rng.integers(0, 4, gy.shape), rng.integers(0, 3, gy.shape), rng.random(gy.shape) < 0.5
    n = journey_ground.noise
    thick = n(x.astype(np.float32), y.astype(np.float32) * 1.5, 260, 62) + 0.5 * n(x.astype(np.float32), y.astype(np.float32) * 1.5, 70, 63)
    much = 0.05 + 0.34 * smooth(thick, -0.1, 1.3)
    good = (roll < much) & garden.flat[y, x] & (garden.water[y, x] > 16) & (garden.road[y, x] < -12)
    for i, j in np.argwhere(good):
        one = cuts[TUFTS[pick[i, j]], big[i, j]]
        px, py = x[i, j], y[i, j]
        journey_ground.puddle(image, px + 2, py, one.shape[1] * 0.42, 5, 0.22)
        journey_ground.stamp(image, one[:, ::-1] if flip[i, j] else one, px - one.shape[1] // 2, py - one.shape[0] + 3, 0.96 + 0.10 * float(roll[i, j] / 0.4))
    print("구운 풀 포기", int(good.sum()))
    crest(image, garden)


ROUTE = [[1000, 5440], [1180, 5200], [1720, 5270], [2110, 5310], [2400, 5280], [2700, 5240], [2900, 5230], [3350, 5150], [4060, 5210], [4700, 5200], [4830, 5180], [5000, 5060], [5170, 4840], [5200, 4650], [4650, 4490], [3900, 4480], [3120, 4400], [2620, 4210], [2310, 3980], [2300, 3700], [2310, 3385], [2330, 3220], [2520, 3180], [3000, 3090], [3500, 3090], [3500, 2790], [3500, 2560], [3250, 2300], [3700, 1800], [4090, 1580], [4420, 1240], [4500, 760], [5200, 720], [5750, 700], [6000, 660]]
VISTA = {"views": [{"in": [[0, 0, W, 1500]], "low": 760, "north": {"set": "frost", "at": [4500, 900], "look": [740, 424]}}]}
HOURS = [["pale", 0, []], ["slant", 34, [[2100, 2600, 2700, 800], [0, 0, W, 2600]]]]
# 껐다 켜거나 쓰러지면 이어 서는 자리: 어귀, 언덕마루, 들판 한가운데, 다리 앞, 마당, 예배당 안, 벼랑 끝
CAMPS = [[1000, 5420], [3350, 5150], [3900, 4480], [2380, 3860], [2520, 3180], [3500, 2420], [4500, 800]]
# 둘러보는 자리(world/fight.gd 의 _look_around): [x, y, 너비, 높이, 옆으로, 아래로, 크기]
GAZE = [[2960, 5040, 1900, 260, 0, -270, 0.89], [3300, 4330, 1500, 330, 0, -60, 0.90], [2560, 1640, 1960, 1040, 0, -70, 0.90], [3760, 560, 2000, 420, 0, -190, 0.92]]
BREEZE = [{"kind": "rime", "in": [0, 0, W, H]}, {"kind": "sky", "in": [0, -300, W, 760]}]
EXITS = [{"at": [6130, 760], "near": 230, "to": "first_snow", "after": "leave"}]      # 밤을 다 지키고 떠나는 장면까지 봐야 열립니다. 흙길의 끝과 그 아래 풀밭을 함께 덮습니다. 좁으면 풀밭으로 걷는 사람이 문을 지나쳐 나무 앞에 섭니다
# 다리에 몰렸던 군대가 통째로 언 얼음덩이. 불의 대검으로 녹이면 길이 납니다(world/thaw.gd)
ICE = {"ice": True, "at": [2300, 3716], "wide": 330, "deep": 96, "whole": "ice_heap", "burnt": "ice_heap_melt",
       "sight": [["hero", "다리가 얼음으로 꽉 막혔어."], ["reed", "화덕 뒀다 뭐 해."], ["hero", "화덕이라고 부르지 마!"]],
       "hint": "칼로 긁어서 언제 다 녹이게? 불을 풀어."}
# 밤에 불을 지키는 자리(world/hearth.gd 가 읽음): 화로, 방, 큰 문 [x, y, 너비], 갑옷이 들어오는 틈 둘 [틈 x, y, 나타나는 바깥 자리 x, y](곧은 길의 양옆이 92 넘게 비어 있음), 활 갑옷이 밖에서 쏘는 깨진 창 둘, 장작이 될 의자 더미 넷, 에일라가 올라서는 설교단 [x, y, 높이],
# 해가 뜰 때 색유리의 빛이 눕는 자리, 돌바닥의 다각형. 예배당의 짜임(WALLS, CHAPEL)을 옮기면 함께 고칩니다
ALTAR = {"hearth": [HX, HY], "room": [HX - 1000, HY - 530, 2050, 1090], "door": [HX, HY + 570, 260], "gaps": [[HX - 1000, HY + 70, HX - 1260, HY + 70], [HX + 600, HY - 515, HX + 560, HY - 800]], "panes": [[HX - 300, HY - 530], [HX + 300, HY - 530]],
         "wood": [[HX - 470, HY - 400], [HX + 880, HY - 210], [HX - 780, HY + 440], [HX + 790, HY + 440]], "perch": [HX - 760, HY - 330, 95], "light": [HX - 430, HY - 530, 1440, 860],
         "floor": [[int(x), int(y)] for x, y in ROOM], "unlit": True}      # unlit: 밤에 모루가 대검의 불을 옮겨 붙이기 전까지는 꺼져 있습니다
DATA = {"vista": VISTA, "barricade": ICE, "chapel": ALTAR, "hours": HOURS, "gaze": GAZE, "breeze": BREEZE, "breath": True, "exits": EXITS, "music": ["midvinter", -12.0, 8.0], "start": [1000, 5480], "face": [0, -1], "great": True, "party": ["reed", "elf", "priest"], "fights": frost_night.fights(HX, HY), "items": [["potion", 1420, 4300], ["potion", 6190, 3990]], "camps": CAMPS, "route": ROUTE, "host": lines(), **frost_story.DATA, "town": frost_night.fill(frost_story.TOWN)}


def annotate(path):
    """자리의 그림에 갑옷과 예배당, 카메라가 보는 네모를 얹습니다."""
    from PIL import Image, ImageDraw
    image = Image.open(path).convert("RGB")
    pen = ImageDraw.Draw(image, "RGBA")
    tint = {"shield": (70, 96, 190, 235), "spear": (150, 70, 170, 235), "bow": (40, 130, 110, 235)}
    for kind, x, y, _ in army():
        pen.rectangle(((x - 30) / 4, (y - 150) / 4, (x + 30) / 4, y / 4), fill=tint[kind], outline=(20, 20, 40, 255))
    pen.line([(x / 4, y / 4) for x, y in ROUTE], fill=(255, 70, 40, 255), width=3)
    for x, y, zoom, color in ((3350, 5150 - 460, 2 / 3, (255, 60, 60)), (3350, 5150 - 640, 0.5, (200, 60, 160)), (3500, 2130, 0.75, (255, 220, 0)), (3500, 2130 - 90, 2 / 3, (255, 160, 0)), (3500, 1000, 2 / 3, (60, 200, 255))):
        w, h = 1280 / zoom / 4, 720 / zoom / 4
        pen.rectangle((x / 4 - w / 2, y / 4 - h / 2, x / 4 + w / 2, y / 4 + h / 2), outline=color + (255,), width=3)
    image.save(path)
    print("갑옷", len(army()), "길의 길이", int(sum(np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(ROUTE, ROUTE[1:]))))


if __name__ == "__main__":
    journey_ground.run(sys.modules[__name__])
    if "--plan" in sys.argv:
        annotate(sys.argv[sys.argv.index("--plan") + 1])
