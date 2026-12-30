"""하늘 나룻배의 나루터(ferry)의 표입니다(기획서 4.7.3). 땅을 그리는 방법은 journey_ground.py 에 있고, 놀이는 scripts/world/ferry.gd 입니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \\
        python tools/art/ferry.py <재료 폴더(round-2026-12-28-journey/kit)> game/assets/map [--plan <그림>]

서쪽 절벽(들어온 하늘 문, 나루터의 풀밭, 선착장) → 협곡 → 동쪽 절벽(선착장, 오크들이 솥을 거는 자리, 마을로 가는 길)입니다.
양쪽 절벽에서 바위 곶이 협곡으로 뻗어 있고, 배는 곶의 남쪽에 나란히 섭니다. 사람들은 곶의 남쪽 끝에서 배로 뛰어오릅니다.
자리나 길을 고치면 --plan 부터 봅니다(몇 초). 좌표는 (x, 화면 y) 입니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
import ferry_camp
import journey_ground

NAME = "ferry"
W, H, VH = 6400, 2800, 3300
REACH = ["gate", "far_dock"]

# 자리: (x, 화면 y, 높이, 가로 반지름, 세로 반지름)
SPOTS = {
    "gate": (360, 1330, 0, 250, 140), "field": (1190, 1480, 0, 580, 300), "dock": (1660, 1368, 0, 200, 104), "pier": (1880, 1360, 0, 200, 78),
    "lookout": (1330, 700, 160, 360, 140), "pond": (640, 2040, 0, 330, 180), "tip": (1130, 2090, 0, 230, 120),
    "far_pier": (4720, 1360, 0, 200, 78), "far_dock": (4950, 1368, 0, 200, 104), "camp": (5320, 1440, 0, 460, 270), "road": (5900, 1290, 0, 260, 130),
    "slope": (5760, 1960, 0, 400, 210), "ledge": (5380, 690, 170, 280, 130),
}
TERRACES = [
    (160, [(-200, -200), (-200, 1080), (120, 1065), (460, 1040), (800, 985), (1050, 965), (1330, 975), (1600, 960), (1790, 900), (1900, 760), (2000, 400), (2060, -200)]),
    (170, [(4500, -200), (4560, 380), (4680, 700), (4840, 880), (5060, 960), (5400, 965), (5700, 930), (6000, 940), (6600, 960), (6600, -200)]),
]
# 비어 있는 곳(골짜기가 내려다보임). 두 땅은 남쪽으로 내민 곶입니다: 이 시점에서는 남쪽을 보는 절벽만 보이므로, 가장자리가 비스듬히 물러나 바위 면이 넓게 보입니다
SKY = [(2130, -200), (2070, 400), (1960, 800), (1850, 1010), (1720, 1120), (1690, 1270), (2020, 1280), (2038, 1440), (1650, 1470), (1630, 1620), (1530, 1850), (1400, 2060), (1320, 2230), (1100, 2300), (900, 2330), (600, 2420), (250, 2470), (-200, 2480), (-200, 3500),
       (6600, 3500), (6600, 2430), (6250, 2400), (5950, 2280), (5600, 2220), (5330, 2060), (5130, 1860), (4990, 1640), (4955, 1470), (4562, 1440), (4580, 1280), (4915, 1270), (4900, 1130), (4780, 1020), (4640, 800), (4520, 400), (4440, -200)]
RAMPS = [("stone", 200, [(880, 1165, 0), (880, 995, 160)]), ("stone", 200, [(5560, 1165, 0), (5560, 985, 170)])]
TRAILS = [("gate", (760, 1500, 0), 60), ((760, 1500, 0), "field", 0), ("field", "dock", 30), ("dock", "pier", 0), ((880, 1420, 0), (880, 1180, 0), 0), ((880, 830, 160), "lookout", -30), ((900, 1640, 0), "pond", 40), ("pond", "tip", 50),
          ("far_pier", "far_dock", 0), ("far_dock", "camp", 30), ("camp", "road", -40), ("road", (6520, 1270, 0), 20), ((5560, 1330, 0), (5560, 1180, 0), 0), ((5560, 800, 170), "ledge", -20), ("camp", "slope", 60)]
CREEKS = [(30, [(1560, 700), (1540, 900), (1530, 1010)]), (34, [(1530, 1060), (1640, 1110), (1800, 1120)]), (36, [(5120, 700), (5140, 960)]), (30, [(5140, 1080), (5000, 1120), (4860, 1130)])]
LAKES, FORDS = [(1530, 1050, 110, 44), (5150, 1080, 130, 48), (420, 2250, 250, 90)], []
FALLS = [(1530, 34, 800, 1040), (5140, 40, 790, 1060)]
STELE = (1496, 1272)                                  # "셋이 타면 뜬다"가 새겨진 비석
# 손으로 놓는 물건: (이름, x, 화면 y, 뒤집기)
LANDMARKS = [
    ("gate", 360, 1230, False), ("griffin_l", 100, 1290, False), ("griffin_r", 618, 1290, False), ("signpost", 1190, 1262, False), ("stele", *STELE, False),
    ("pedestal", 700, 1392, False), ("pedestal", 1010, 1170, True), ("pedestal", 1618, 1246, False), ("pedestal", 1606, 1512, True),
    ("cherry", 1330, 1196, False), ("cherry", 1240, 1920, True), ("cherry", 1090, 620, False), ("cherry", 1540, 700, True), ("oak_a", 700, 1760, False), ("oak_b", 1500, 1860, True), ("oak_a", 240, 1660, True),
    ("column_b", 1200, 640, False), ("column_c", 1400, 800, False), ("rock_b", 560, 1240, False), ("rock_c", 1250, 2200, False), ("crystal_b", 1690, 1200, False), ("crystal_b", 860, 2150, True),
    ("camp", 5290, 1450, False), ("signpost", 5130, 1230, True), ("pedestal", 4998, 1262, False), ("pedestal", 5012, 1500, True), ("pedestal", 5690, 1220, False), ("pedestal", 6120, 1390, True),
    ("ruin_arch", 5960, 1150, False), ("column_a", 5700, 1180, False), ("column_a", 6210, 1180, True), ("column_b", 6060, 1430, False), ("ruin_wall", 5880, 1640, False), ("ruin_stone", 5480, 640, True),
    ("cherry", 5420, 1190, False), ("cherry", 5680, 1810, True), ("cherry", 5960, 1880, False), ("cherry", 5240, 640, True), ("oak_a", 5740, 1560, True), ("oak_b", 5180, 1880, False), ("rock_c", 5480, 2140, True), ("crystal_b", 5060, 1190, False),
]

BAKED = [("stairs_cliff", 880, 1180), ("stairs_cliff", 5560, 1176)]      # 높은 땅으로 오르는 돌계단의 아래 끝

# --- 놀이 --------------------------------------------------------------------
DECK = (440, 200)                                     # 선착장의 판자(172)와 앞쪽 들보(28)까지의 크기. 그림(assets/ferry/deck.png)에는 그 아래로 받침대가 더 있습니다
BEAM = 28                                             # 그 아래쪽의, 밟지 못하는 앞쪽 들보의 두께
NEAR_DECK, FAR_DECK = (1646, 1258), (4514, 1258)      # 왼쪽 위
EDGE = NEAR_DECK[1] + DECK[1] - BEAM                  # 뱃전 쪽 끝에 설 때의 발의 y
CAMP = (5290, 1450)                                   # 저쪽의 모닥불. 먼저 건너간 오크들이 가마솥을 거는 자리


def by_camp(x, y):
    return [CAMP[0] + x, CAMP[1] + y]


# 사람들. side 는 어느 편인지(us 우리, orc 오크), who 는 인물 시트의 이름(assets/characters/), near·far 는 이쪽과 저쪽에서 설 자리, legs 는 배에 앉으면 뱃전에 가려지는 다리의 길이,
# face 는 화면 위의 표에 쓸 얼굴의 자리(발에서 잰 왼쪽 위 x, y 와 한 변), bowl 은 저쪽에서 국을 먹을 때 그릇의 자리(발에서 잰 x, y. 빈손이나, 두 손이 무기를 쥐었으면 발치. 없으면 등에 가려 보이지 않음), looks 는 무엇을 들면 갈아입을 시트(pot 앞에 내놓은 가마솥, lid 머리 위로 쳐든 냄비, catch 슬라임을 담아 안은 냄비, open 뚜껑을 떨어뜨린 냄비)
FOLK = [
    {"id": "reed", "name": "리드", "side": "us", "who": "reed", "near": [1424, 1296], "far": by_camp(-164, 96), "legs": 58, "face": [-17, -157, 40], "bowl": [26, -54]},
    {"id": "elf", "name": "엘프", "side": "us", "who": "elf", "near": [1484, 1430], "far": by_camp(84, 104), "legs": 60, "face": [-20, -160, 40], "bowl": [-26, -62]},
    {"id": "priest", "name": "성직자", "side": "us", "who": "priest", "near": [1572, 1330], "far": by_camp(152, 122), "legs": 52, "face": [-18, -150, 40]},
    {"id": "boss", "name": "대장 오크", "side": "orc", "who": "orc_boss", "near": [1330, 1612], "far": by_camp(8, -62), "legs": 86, "face": [-38, -221, 80], "looks": {"pot": "orc_boss_bare"}},
    {"id": "axe", "name": "도끼 오크", "side": "orc", "who": "orc_axe", "near": [1520, 1650], "far": by_camp(-206, -78), "legs": 84, "face": [-37, -229, 80], "bowl": [74, 8]},
    {"id": "club", "name": "몽둥이 오크", "side": "orc", "who": "orc_club", "near": [1120, 1650], "far": by_camp(214, -72), "legs": 78, "face": [-40, -223, 80], "bowl": [-70, 8]},
    {"id": "runt", "name": "졸개 오크", "side": "orc", "who": "orc_runt", "near": [1214, 1494], "far": by_camp(262, 62), "legs": 34, "face": [-35, -119, 60], "bowl": [-26, -22], "looks": {"lid": "orc_runt_pot", "catch": "orc_runt_hug", "open": "orc_runt_open"}},
]
# --- 나루터에 닿아 오크들과 손을 잡기까지(기획서 4.7.3 의 「나루터의 새 구성」. scripts/world/parley.gd) ---
# 대사는 모두 [누가, 말, 말하기 전에 일어나는 일]이고, 일어나는 일은 parley.gd 의 _act 에 있습니다. 대본은 그림 폴더의 round-2026-12-28-camp/SCRIPT.md 입니다.
# "잠깐만!"과 그다음 줄, 같은 편과 적에 대한 문답, "조금 더 기다려 보죠"는 기획자의 말입니다. 나머지는 초안입니다.
# 오크는 말이 짧고 셈이 서툽니다: 낱말만 잇고, 셋이 넘으면 "많이"이고, 사이사이에 "취익" 하는 콧소리가 섞입니다
GRILL = (1268, 1284)                                  # 엘프가 버섯을 굽는 작은 불. 선착장으로 가는 길과 퍼즐에서 설 자리를 막지 않는, 표지판과 꽃밭 사이입니다
MEET = {
    "from": 1010, "stand": [1160, 1430], "side": [1052, 1366],      # 주인공의 x 가 from 을 넘으면 만납니다. 주인공과 리드가 설 자리
    "elf": [1356, 1342], "priest": [1470, 1412], "fret": [[1512, 1338], [1640, 1402]],      # 불 곁에 앉은 엘프, 성직자가 달려와 설 자리, 그 전까지 안절부절 오가는 두 자리(비석과 선착장)
    "boat": [1420, 1455], "look": [1290, 1330], "size": 1.12,      # 카메라의 자리: 배를 볼 때(왼쪽에 선 주인공이 제 초상화에 가리지 않는 자리)와, 네 사람을 볼 때(크기)
    "talk": [
        ["hero", "배다! 진짜 떠 있어!"],
        ["priest", "사람이다……! 드디어, 드디어 사람이 왔습니다!", "wave"],
        ["hero", "……근데 왜 안 타고 계세요?"],
        ["priest", "못 타는 겁니다. 비석에 새겨져 있어요. 이 배는 딱 셋이 타야 뜹니다. 둘도 안 되고, 넷도 안 돼요.", "sigh"],
        ["elf", "둘이서 앉아도 봤어요. 어제부터요. 배가 참 얌전하던데요."],
        ["reed", "우리까지 넷이니까……. 셋이 먼저 가면, 하나가 남네.", "count"],
        ["elf", "그럼 한 분만 여기 사시면 되겠네요.", "eyes"],
        ["priest", "왜 저를 보십니까!", "me"],
        ["reed", "둘만 더 오면 여섯이야. 셋씩 두 번이면 다 건너."],
        ["elf", "그럼 조금 더 기다려 보죠. 버섯도 아직 남았어요."],
    ],
}
WAIT = {
    "sec": 12.0, "in": [980, 1180, 1900, 1700],      # 이만큼 지나면 발소리가 들립니다(버섯을 받아먹었으면 그 말이 끝나는 대로). in 은 [왼쪽, 위, 오른쪽, 아래]이고, 이 안에 없으면 돌아올 때까지 기다립니다
    "chat": [[1.0, "elf", "오늘은 구름이 천천히 가네요."], [4.6, "hero", "……아무도 안 오네."], [7.8, "priest", "둘이면 됩니다. 딱 둘이면……."]],      # [몇 초 뒤, 누가, 말]
    "heal": 20, "treat": [["hero", "……우아, 맛있어요!"], ["elf", "그죠? 잘 익었어요."]],      # 구운 버섯이 채워 주는 체력과, 받아먹고 나누는 말
}
CLASH = {
    "music": ["drums_of_the_deep", -6.0, 8.0],
    "gate": {"from": [360, 1178], "foot": [360, 1262], "file": {"axe": [640, 1452], "boss": [512, 1392], "club": [400, 1340], "runt": [446, 1470]}, "look": [[540, 1205], [560, 1262]], "size": 1.12},      # 돌문의 계단 위에서 나와(from) 다 내려온 뒤(foot) 늘어서는 자리와, 그동안 카메라가 따라 내려가는 두 자리
    "first": {"axe": [826, 1404], "boss": [930, 1488], "club": [728, 1436], "runt": [986, 1566], "hero": [1292, 1440], "reed": [1196, 1398], "priest": [1446, 1416]},      # 오크들이 우리 앞에 와서 멈추는 자리와, 그동안 우리가 모여 서는 자리
    "ours": [1330, 1372], "theirs": [860, 1390],      # 한쪽씩 볼 때의 카메라
    "line": {"axe": [812, 1392], "boss": [900, 1476], "club": [712, 1424], "runt": [962, 1556], "hero": [1444, 1490], "reed": [1500, 1396], "elf": [1562, 1440], "priest": [1628, 1384]},      # 넷과 넷이 마주 서는 자리
    "look": [1240, 1345], "close": [1230, 1352], "size": 1.12,      # 마주 선 여덟 사람을 모두 담는 카메라와, 맞붙는 순간까지 다가가는 카메라(크기)
    "rush": {"axe": [930, 1380], "boss": [1052, 1480], "club": [828, 1448], "runt": [1078, 1566], "hero": [1378, 1492]}, "dash": [1364, 1436], "stop": [1222, 1484],      # 서로 달려들어 멈추는 자리와, 리드가 뛰어오르는 자리와 막아서는 자리
    "lid": [1128, 1532],                              # 졸개 오크가 떨어뜨린 뚜껑이 굴러가 눕는 자리
    "start": [1212, 1392], "beside": [1136, 1340], "after": [1410, 1442],      # 퍼즐이 시작될 때 주인공이 설 자리와 그 곁의 리드, 저마다 제자리로 가는 동안의 카메라
    "talk": [
        ["axe", "인간이다! 취익!", "march"],
        ["priest", "두, 둘이면 되는데……. 넷이잖습니까! 그것도 오크!", "ours"],
        ["boss", "비켜라. 배, 우리 먼저. 취익!", "theirs"],
        ["boss", "우리… 하나, 둘, 많이. 너희… 하나, 둘, 많이. ……같다. 취익.", "face"],
        ["reed", "잠깐만!", "burst"],
        ["reed", "우리끼리 싸워서 수가 줄면, 이긴 쪽도 저 배를 못 타!"],
        ["boss", "……이겨도, 배, 못 탄다?", "ease"],
        ["elf", "네. 저희도 어제부터 못 탔어요."],
        ["priest", "오, 오크와 한배를 타자고요? 우리는 같은 편이고 오크는 적이잖아요!"],
        ["elf", "왜 저희는 같은 편이고, 오크는 적이 되는 거죠?"],
        ["priest", "그, 그거야……. 그러니까……."],
        ["hero", "같이 건너면 되잖아요. 셋씩 타고요.", "lower"],
        ["boss", "오크, 그라쿰 보러 간다. 늦으면, 안 된다. ……좋다. 배, 같이 탄다.", "agree"],
        ["boss", "그래도 등은 안 보인다. 오크, 배고프다. 우리가 더 많아지면… 못 참는다. 취익."],
        ["reed", "들었지? 우리가 있는 데서 오크가 더 많아지면 안 돼. 이쪽이든, 저쪽이든, 배 위든.", "part"],
        ["priest", "그, 그럼 이 금은 넘지 말아 주십시오!", "chalk"],
        ["elf", "여기가 볕이 제일 좋네요.", "sit"],
        ["runt", "번쩍이 칼! 좋다! 취익!", "grab"],
        ["reed", "반했나 보네. 넌 그 녀석하고 남아서 사슬을 풀어 줘. 저 무거운 걸 풀 사람은 대장장이뿐이야."],
    ],
}
# 놀이 도중의 말풍선. 모두 초안입니다
SAY = {
    "steer": ["reed", "네가 타면 사슬은 누가 풀어?"],
    "sign": ["hero", "“셋이 타면 뜬다.”"],
    "few": ["hero", "아직 %s뿐이네. 셋이 타야 뜨는데."],
    "empty": ["hero", "빈 배네. 셋이 타야 뜨는데."],
    "full": ["reed", "좋아, 등불 셋! 사슬을 풀어 줘."],
    "clingy": ["runt", "번쩍이 칼이랑 탄다! 취익!"],
    "calm": ["elf", "저녁 시간인가 봐요."],
    "even": ["orc", "어? 또 같다. 못 싸운다. 취익……."],
    "landed": ["priest", "저, 저 솥은 대체 뭡니까!"],
    "soup": ["boss", "국 끓인다. 고기, 없다. 취익."],
    "stuck": ["hero", "……둘로는 꿈쩍도 안 하네."],
    "wait": ["runt", "번쩍이 칼! 어디 가나! 취익!"],
    "back": ["runt", "말랑이도 탄다! 취익!"],
    "got": ["runt", "잡았다! 말랑말랑! 취익!"],
    "three": ["hero", "좋아, 이제 셋이야!"],
    "here": ["runt", "취익! 이리! 이리!"],
    "early": ["reed", "나루터는 저쪽이야."],
}
# 수가 밀렸을 때: 맨 먼저 알아챈 오크의 말, 그다음 오크들의 말, 밀린 우리의 비명
MORE = "하나, 둘, 많이! 우리가 더 많다! 취이익!"
THREAT = {"boss": "솥에 넣자! 취익!", "axe": "잡아먹자! 취익!", "club": "쿵! 쿵! 저녁이다!", "runt": "저녁! 저녁! 취익!"}
SCREAM = {"priest": "으아악! 저, 저는 맛없습니다!", "reed": "이봐, 그것 좀 내려놓고 얘기하지?", "hero": "잠깐, 나는 질겨!"}
# 다 건너간 뒤의 반전([누가, 말, 말하기 전에 일어나는 일: open 뚜껑을 엶, sway 휘청, give 버섯과 당근을 건넴, bowls 스튜가 되어 그릇을 나눠 줌, ouch 이가 아픔, heal 낫게 해 줌, cheer 모두 신이 남, again 솥을 돌아봄]). 모두 초안입니다
FEAST = [
    ["axe", "대장. 솥, 물뿐이다. 인간, 넣자. 취익.", "open"],
    ["priest", "오, 올 것이 왔군요……. 부디, 아프지 않게…….", "sway"],
    ["boss", "인간… 하나, 둘, 많이. 우리도 많이. 같다. 못 넣는다."],
    ["elf", "그럼 이걸 넣어 보세요. 오는 길에 캔 버섯이랑 당근이에요.", "give"],
    ["boss", "……인간, 맛없다. 국, 맛있다! 취익! 같이 먹자!", "bowls"],
    ["runt", "아야야! 이빨! 취이익!", "ouch"],
    ["priest", "……입을 벌려 보세요. 깨물면 안 됩니다.", "heal"],
    ["runt", "안 아프다! 흰옷 인간, 좋다!", "cheer"],
    ["elf", "이제 오크도 같은 편인가요?"],
    ["priest", "……한 그릇만 더 주십시오.", "again"],
]
# 힌트(H). 배마다 [왜 막혔는지(밀린 자리와, 거기 있던 우리 편의 수. 0 은 몇이든)에 맞춘 말들, 누를 때마다 하나씩 더 알려 주는 말들]. 리드가 말하고, 곁에 없으면 주인공이 혼자 생각합니다. 모두 초안입니다
HINTS = [
    {"why": [["near", 1, "우리 셋이 먼저 가면, 넌 혼자 오크 넷하고 남잖아."], ["near", 2, "우리가 둘이나 타면, 남은 둘이 오크 셋하고 있어야 해."], ["boat", 0, "배 위도 마찬가지야. 가는 동안에도 밀리면 안 돼."]],
     "steps": ["배는 셋이 타야 떠. 셋을 태우고, 말뚝의 사슬을 풀어 줘.", "꼭 우리가 먼저 타야 할까?", "우리가 한 명도 없는 데서는, 오크가 몇이든 상관없잖아.", "저 졸개는 네 대검에서 안 떨어질걸. 나머지 오크 셋을 먼저 보내자."]},
    {"why": [["far", 0, "졸개까지 건너가면 저쪽 오크는 넷이야."]],
     "steps": ["저쪽엔 벌써 오크가 셋이야. 몇이 가야 안 밀릴까?", "졸개는 내려 줘. 배 곁에서 부르면 내려.", "나랑 엘프랑 성직자, 우리 셋이 갈게."]},
    {"why": [], "steps": ["셋, 셋, 그러면 둘. ……하나가 모자라네.", "꼭 사람이어야 할까? 자리만 채우면 배는 뜰 텐데.", "문 앞 꽃밭에서 통통 튀던 녀석들, 기억나?", "졸개한테 냄비가 있잖아. 몰아 주면 덥석 잡을걸."],
     "done": "셋이야! 그 말랑한 녀석이랑 같이 타."},
]
# 이전 맵(frontier_back)의 꽃밭에서 슬라임을 몰 때의 말(scripts/world/herd.gd). hints 는 [리드가 곁에 있을 때, 없어서 주인공이 혼자 생각할 때]
HERD = {
    "here": ["runt", "이리 몰아라! 이리! 취익!"],
    "got": ["runt", "잡았다! 말랑말랑! 취익!"],
    "home": ["hero", "좋아, 배로 돌아가자."],
    "hints": [["겁이 많은 녀석들이네. 다가가면 반대쪽으로 뛰어.", "졸개의 맞은편으로 돌아가서 몰아 봐."],
              ["(다가가면 반대쪽으로 달아나는구나.)", "(졸개의 맞은편으로 돌아가서 몰면 되겠어.)"]],
}
FERRY = {
    "seats": 3,                                       # 딱 이만큼 타야 뜹니다
    "steer": "hero", "steer_far": by_camp(-48, 116),  # 사슬을 푸는 사람(맨 마지막 배에만 탐)과, 건너가서 설 자리
    "hero": {"id": "hero", "name": "", "side": "us", "who": "hero_great", "near": [0, 0], "far": [0, 0], "legs": 58, "face": [-22, -153, 40], "bowl": [-30, -54]},      # 배에 탄 주인공
    "shy": "runt",                                    # 제 무리가 이쪽에 남아 있는 동안은 타지 않고, 다 건너가면 제가 먼저 올라탑니다
    "boat": {"near": [NEAR_DECK[0] + 340, EDGE + 172], "far": [FAR_DECK[0] + 122, EDGE + 172], "time": 6.6, "back": 3.0},
    "deck": [NEAR_DECK, FAR_DECK], "post": [NEAR_DECK[0] + 14, EDGE + 14], "chalk": [1150, 1376], "stele": STELE,
    "near_edge": [[NEAR_DECK[0] + 50, EDGE], [NEAR_DECK[0] + DECK[0] - 40, EDGE]], "far_edge": [[FAR_DECK[0] + 40, EDGE], [FAR_DECK[0] + DECK[0] - 50, EDGE]],
    "pot": CAMP, "folk": FOLK,
    "west": 980,                                      # 주인공이 이보다 서쪽으로 가면 이전 맵으로 돌아가려는 것으로 보고, 졸개 오크와 이쪽에 남은 리드가 따라옵니다
    "door": [360, 1210, 80],                          # 들어온 문 [x, y, 반지름]. 오크들과 손을 잡기 전에는 되돌아가지 못합니다
    "scare": {"near": [1740, 1356], "far": [4850, 1364]},      # 이쪽과 저쪽이 밀렸을 때 카메라의 자리
    # 밀린 자리에서 달려갈 곳. mob 은 오크들이 앞에서부터 차례로 서는 자리입니다. 이쪽에서는 선착장 어귀를 막아서고, 우리는 선착장 끝까지 몰립니다. 저쪽에서는 배가 닿을 자리로 마중을 나옵니다.
    # 가마솥을 젓는 대장, 태연한 엘프, 주인공 곁의 졸개 오크는 하던 대로 있습니다
    "charge": {"near": {"mob": [[1556, 1440], [1424, 1384], [1306, 1482]], "hero": [1800, 1392], "reed": [1884, 1336], "priest": [1946, 1400]},
               "far": {"mob": [[4620, 1396], [4806, 1396]]}},
    "land": [5010, 1380],                             # 건너간 사람들이 저쪽에 자리를 잡는 동안 카메라의 자리
    "dock": [1870, 1430],                             # 선착장에서 태우는 동안 카메라가 당겨 가는 자리. 배와 사람들이 함께 보입니다
    "grill": GRILL, "meet": MEET, "wait": WAIT, "clash": CLASH,
    "feast": {"look": by_camp(20, -48), "slime": by_camp(196, 204), "heal": by_camp(196, 78), "talk": FEAST},      # 카메라의 자리, 냄비에서 풀려난 슬라임이 노는 자리, 성직자가 졸개 오크를 낫게 해 주는 자리
    "say": SAY, "more": MORE, "threat": THREAT, "scream": SCREAM, "hints": HINTS, "herd": HERD,
    "camp": ferry_camp.CAMP,                          # 다 먹은 뒤 해가 지고, 넷이 야영하는 하룻밤(ferry_camp.py)
}
DATA = {
    "vista": {"at": [3300, 1400], "look": [1800, 1050]}, "breeze": [{"kind": "petal", "in": [0, 0, W, H]}],
    "music": ["whistling_winds", -12.5, 0.0], "start": SPOTS["gate"][:2], "face": [1, 0.8], "great": True, "guest": ["reed", 262, 1352], "ferry": FERRY, "fights": [],
    "items": [["potion", 1210, 700], ["potion", 560, 2060], ["potion", 5330, 700], ["potion", 5930, 1990]],
    "exits": [{"at": [360, 1210], "near": 46, "to": "frontier_back"}] + [{"at": [6352, y], "near": 60, "to": "village"} for y in (1210, 1270, 1330)],
}


def sunny(land):
    """나루터는 온통 햇살 받은 풀밭입니다. 선착장 밑만 0 으로 두어 꽃이 판자 위에 피지 않게 합니다."""
    lawn = np.ones(land.X.shape, np.float32)
    for x, y in (NEAR_DECK, FAR_DECK):
        lawn[(land.X > x - 14) & (land.X < x + DECK[0] + 14) & (land.V > y - 6) & (land.V < y + DECK[1] + 30)] = 0
    return lawn


def place(x, y, sun):
    return "" if sun < 0.5 else "cliff" if y < 1000 else "meadow"


def size_of(assets, who):
    """인물 시트에서 남쪽을 보고 선 첫 장의 [키, 너비]."""
    sheet = Image.open(assets / f"characters/{who}/idle.png").convert("RGBA")
    cell = sheet.height // 8
    x0, y0, x1, _ = sheet.crop((0, 0, cell, cell)).getbbox()
    return [200 + (cell - 256) // 2 - y0, x1 - x0]


def lay_decks(out):
    """선착장은 바위 곶의 울퉁불퉁한 끝을 덮으므로, 걸을 자리도 판자의 모양대로 고칩니다. 사람들이 설 자리가 땅 위인지도 봅니다."""
    walk = Image.open(out / f"{NAME}_walk.png").convert("L")
    pen, k = ImageDraw.Draw(walk), walk.width / W
    for x, y in (NEAR_DECK, FAR_DECK):
        pen.rectangle([(x - 20) * k, (y - 40) * k, (x + DECK[0] + 20) * k, (EDGE + 40) * k], fill=0)
        pen.rectangle([(x - 24) * k, (y + 14) * k, (x + DECK[0] + 24) * k, (EDGE + 2) * k], fill=255)
    pen.rectangle([(NEAR_DECK[0] + DECK[0] - 12) * k, 0, (NEAR_DECK[0] + DECK[0] + 90) * k, H * k], fill=0)      # 판자의 협곡 쪽 끝
    pen.rectangle([(FAR_DECK[0] - 90) * k, 0, (FAR_DECK[0] + 12) * k, H * k], fill=0)
    walk.save(out / f"{NAME}_walk.png", optimize=True)
    spots = {one["name"]: [one["near"], one["far"]] for one in FOLK}
    spots["만남"] = [MEET[who] for who in ("stand", "side", "elf", "priest")] + MEET["fret"] + [CLASH[key] for key in ("dash", "stop", "lid", "start", "beside")] + [CLASH["gate"]["foot"]]
    spots["만남"] += [at for row in (CLASH["gate"]["file"], CLASH["first"], CLASH["line"], CLASH["rush"]) for at in row.values()]
    for name, places in spots.items():
        for x, y in places:
            assert walk.getpixel((int(x * k), int(y * k))) > 127, f"{name}의 자리가 땅 밖입니다: {x, y}"
    for who, (x, y) in ferry_camp.places():
        assert walk.getpixel((int(x * k), int(y * k))) > 127, f"야영의 {who} 자리가 땅 밖입니다: {x, y}"


if __name__ == "__main__":
    if "--plan" not in sys.argv:
        for person in FOLK + [FERRY["hero"]]:
            person["size"] = {who: size_of(Path(sys.argv[2]).parent, who) for who in [person["who"], *person.get("looks", {}).values()]}
    journey_ground.run(sys.modules[__name__])
    if "--plan" not in sys.argv:
        lay_decks(Path(sys.argv[2]))
