"""도적 소굴의 가장 깊은 곳, 큰 공터를 그립니다(기획서 4.7.1). 땅과 벽은 첫 방과 같이 cave_ground.py 가 그립니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/den.py <굴의 그림 폴더> <내보낼 폴더>

나오는 것: den.png, den_walk.png, den.json 과, 맨손으로 돌아온 같은 공터의 den_back_walk.png, den_back.json(땅 그림은 den.png 를 함께 씁니다). 졸개, 소품, 대사의 자리는 모두 이 파일의 표에서 고칩니다.
한가운데는 비워 둡니다. 졸개와 싸우고, 이어서 우두머리와 싸울 자리입니다. 북쪽 길에서 우두머리가 나타납니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from cave_ground import paint, smooth  # noqa: E402
from sneak_plan import Plan  # noqa: E402

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H = 2600, 2200
ROOMS = [
    [(1175, 1600), (1425, 1600), (1410, 1900), (1430, 2260), (1170, 2260), (1190, 1900)],                # 첫 방에서 올라오는 길
    [(330, 1180), (400, 900), (620, 730), (960, 650), (1300, 630), (1660, 650), (1990, 735), (2200, 910), (2270, 1190),
     (2180, 1450), (1930, 1630), (1560, 1720), (1300, 1735), (1040, 1720), (660, 1620), (420, 1440)],     # 큰 공터
    [(1185, 760), (1200, -60), (1400, -60), (1415, 760)],                                                # 우두머리의 자리로 가는 북쪽 길
]
START = [1300, 2090]
MOUTH = [1300, 1700]                                  # 공터의 어귀. 쓰러지면 여기서 다시 합니다
FIRE = [900, 1010]
CHIEF = [1300, 730]                                  # 우두머리가 나타나는 자리. 북쪽 길의 어귀입니다
CHIEF_RETRY = [1300, 1420]                           # 우두머리에게 쓰러지면 공터 한가운데에서 다시 합니다
# 한가운데는 천장 틈으로 드는 달빛(아래의 lamps)이 비춥니다
BRAZIERS = [[1080, 700], [1520, 700], [470, 1220], [2130, 1220], [980, 1660], [1620, 1660]]
# 졸개 [종류, x, y]. 모닥불에 둘러앉아 있습니다. SIT 는 같은 차례로 앉아서 보는 쪽입니다(왼쪽은 그림을 뒤집음)
FOES = [["sword", 745, 1050], ["sword", 1058, 1056], ["sword", 838, 912], ["bow", 992, 902], ["bow", 1190, 948]]
SIT = [[1, 0], [-1, 0], [0, 1], [-1, 0], [-1, 0]]
# 우두머리와의 첫 만남(기획서 4.7.1 의 초안. 문장은 기획자와 더 다듬습니다). [누가, 말, 함께 띄울 일러스트 컷]
# 누가: scripts/story/names.gd 의 열쇠. 말이 비어 있으면 컷만 잠깐 보입니다.
TALK = [
    ["hero", "부하들은 다 재워 뒀어. 이불까지는 못 덮어 줬고."],
    ["chief", "애송이 하나한테 이 꼴이라니."],
    ["hero", "근데 그 검, 아저씨한테 영 안 어울린다. 어디서 났어?"],
    ["chief", "12년 전, 불타는 대장간에서.", "chief"],
    ["chief", "이걸 만든 자는 거기서 죽었지.", "that_night"],
    ["", "", "child"],
    ["hero", "……알아. 우리 아버지거든.", "now"],
    ["chief", "아들이 살아 있었나. 그럼 아비의 검에 죽어라."],
]

# 우두머리가 무릎을 꿇은 뒤의 연출에 나오는 말(초안. 문장은 기획자와 정합니다. last 는 기획서 4.7.1 의 것).
# at: 장면을 펼칠 자리(우두머리가 서는 곳. 주인공은 그 아래에 서고, 아래쪽으로 날아갑니다. 그 길에 소품이 없어야 합니다).
# win: 이긴 줄 안 주인공, unleash: 불을 모두 풀기 전의 우두머리, last: 정신을 잃는 주인공이 듣는 말.
OVER = {
    "at": [1320, 830],
    "win": [["hero", "하아…… 끝났어. 그 검, 이제 돌려줘."]],
    "unleash": [["chief", "……십이 년 만이군. 이 검을 끝까지 푸는 건."]],
    "last": [["chief", "네 아비는 이걸 어떻게 쥐었지."]],
    "to": "jail",                                     # 제목 뒤에 이어질 맵
}

FIGHTS = [{
    "name": "den", "enemies": FOES, "retry": MOUTH, "wake_y": 1590, "music": ["juggernaut", -7.0, 6.0],
    # 다시 할 때는 이미 일어나 있고, 다가가면 바로 덤빕니다
    "scene": {
        "from": [1300, 1600], "near": 150, "look": [950, 890], "sit": SIT,
        "chat": [[0, "그래서 그 상인이 뭐랬는 줄 알아?", 2.0, 0], [1, "살려만 달라 그랬겠지. 다들 똑같아.", 2.1, 0], [2, "크하하! 자자, 술이나 더 따라!", 1.9, 1]],
        "notice": [[3, "……잠깐.", 1.0], [0, "웬 놈이지?", 1.4]],
        "reply": [["이거 귀찮게 됐네.", 1.6, [-0.7, 0.7]], ["조용히 지나가려고 했는데.", 1.8, [-1, 0]]],
    },
    "lines": [[1, "뭘 중얼거리는 거야! 잡아!", 0.9]],
}, {
    # 우두머리와의 첫 싸움(기획서 4.7.1). 졸개를 모두 물리치면 북쪽 길 앞에 나타나고, 다가가거나 베면 싸움이 시작됩니다.
    # 등장 연출과 대화는 아직 없습니다(4단계). 쓰러지면 이 싸움부터 다시 합니다
    "name": "chief", "enemies": [["chief", *CHIEF]], "retry": CHIEF_RETRY, "wake_near": 460, "reveal": True, "talk": TALK, "overpower": OVER, "music": ["goliath", -7.0, 6.0],
}]
# 소품 [그림, x, y, 뒤집기, 밝기]. 앉는 통나무는 앉은 사람보다 조금 뒤에 놓습니다
PROPS = [["den_campfire", FIRE[0], FIRE[1], False, 1]] + [["den_log_seat", x, y - 6, i % 2 == 1, 1] for i, (_, x, y) in enumerate(FOES)] + [
    ["den_table", 640, 900, False, 1], ["den_weapon_rack", 830, 745, False, 1], ["den_loot", 1830, 765, False, 1], ["den_loot", 560, 1000, True, 1],
    ["den_banner", 1150, 715, False, 1], ["den_banner", 1450, 715, True, 1],
    ["cave_bedroll", 480, 1080, False, 1], ["cave_barrel", 730, 800, False, 1], ["cave_crates_big", 2030, 850, False, 1], ["cave_crates", 1700, 720, True, 1],
    ["cave_barrel", 2140, 980, True, 1], ["cave_cart", 2080, 1410, True, 1], ["cave_bedroll", 1960, 1530, True, 1], ["cave_crates", 520, 1470, False, 1],
    ["cave_pillar1", 400, 1330, False, 1], ["cave_pillar2", 2210, 1090, True, 1], ["cave_boulder1", 760, 1600, False, 1], ["cave_boulder2", 1840, 1610, True, 1],
    ["cave_stalagmite1", 420, 960, False, 1], ["cave_stalagmite2", 2190, 1330, True, 1], ["cave_rock1", 620, 1560, False, 1], ["cave_rock3", 1130, 1690, True, 1],
    ["cave_rock2", 1470, 1690, False, 1], ["cave_rock4", 1990, 780, True, 1]]
ITEMS = [["potion", 2060, 1130], ["potion", 560, 1330]]

# --- 돌아온 공터(den_back) --------------------------------------------------------
# 우두머리에게 진 뒤, 맨손으로 T자 굴(fork.py)의 줄기를 내려와 북쪽 길로 들어섭니다(기획서 4.7 의 4번 "검을 식히는 자리").
# 대검은 우두머리가 놓친 그 자리에 그대로 있습니다: 연출(Ending.overpower)이 끝날 때 우두머리가 서 있던 자리의 발밑입니다. OVER 의 at 을 옮기면 함께 고칩니다
SWORD = [1320, 1364]
BACK = {
    "start": [1300, 300], "reed": [1300, 420],
    # 리드가 앞장서는 길 [x, y, 멈춤]. 북쪽 길의 어귀에서 한 번 기다리고, 대검 곁에서 멈춥니다
    "lead": [[1300, 760, 1], [1230, 1080, 0], [1160, 1270, 1]], "pace": 300,
    # 대검에는 아직 다가가지 못합니다(집는 장면은 다음 조각). 리드의 말은 초안입니다
    "barred": {"edge": [1303, 1350, 128], "ask": "아직 뜨거워. 식을 때까지 기다리자."},
    # 달아오른 대검: 불티가 오르는 칼날의 두 끝
    "hot": [[1212, 1356], [1372, 1334]],
    # 우두머리가 마지막에 내려찍은 자리의 금 [x, y, 뻗는 쪽 x, y, 길이]. 연출과 같은 값입니다
    "cracks": [[1320, 934, 0, 1, 210]],
    "lamps": [[1300, 1345, 760, 1.5, "ff5a1a"], [1290, 1350, 300, 1.2, "ff8a3a"]],
    "props": [["den_greatsword", *SWORD, False, 1], ["den_glove", 1432, 1312, False, 1.8], ["den_glove2", 1186, 1412, False, 1.8], ["den_tongs", 1400, 1428, False, 1.3]],
}

image, walk = paint(ART, (W, H), ROOMS)
X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
deep = (abs(X - 1300) < 260) & (Y < 480)              # 북쪽 길은 안으로 들어갈수록 어둠에 잠깁니다
image = np.where(deep[..., None], image * (0.06 + 0.94 * smooth(Y, 150, 470))[..., None], image)
back = walk.copy()                                    # 돌아온 공터는 북쪽 길로 들어섭니다
walk[(abs(X - 1300) < 260) & (Y < 640)] = 0           # 우두머리가 나오기 전에는 들어가지 못합니다

OUT.mkdir(exist_ok=True)
Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(OUT / "den.png", compress_level=6)
Image.fromarray((walk[2::4, 2::4] > 0).astype(np.uint8) * 255).save(OUT / "den_walk.png", optimize=True)
json.dump({"picture": "den.png", "walk": "den_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": START, "zones": {},
           "braziers": BRAZIERS, "campfires": [FIRE], "lamps": [[1300, 2230, 700, 0.45, "8c93c0"], [1330, 1210, 1500, 0.62, "a9b8ea"], [1300, 330, 620, 0.55, "ff7a3a"]],
           "music": ["drums_of_the_deep", -1.0, 8.0], "fights": FIGHTS, "items": ITEMS, "props": PROPS},
          open(OUT / "den.json", "w"), ensure_ascii=False, separators=(",", ":"))
Image.fromarray((back[2::4, 2::4] > 0).astype(np.uint8) * 255).save(OUT / "den_back_walk.png", optimize=True)
LAMPS = json.load(open(OUT / "den.json"))["lamps"]
json.dump({"picture": "den.png", "walk": "den_back_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": BACK["start"], "zones": {},
           "braziers": BRAZIERS, "campfires": [FIRE], "lamps": LAMPS + BACK["lamps"],
           # 곡은 새 굴, T자 굴과 같은 임시 곡입니다
           "music": ["drums_of_the_deep", -4.0, 8.0], "unarmed": True, "guest": ["reed", *BACK["reed"]], "lead": BACK["lead"], "pace": BACK["pace"], "barred": BACK["barred"],
           "hot": BACK["hot"], "cracks": BACK["cracks"], "exits": [], "fights": [], "items": [], "props": PROPS + BACK["props"]},
          open(OUT / "den_back.json", "w"), ensure_ascii=False, separators=(",", ":"))
plan = Plan(back, [], BRAZIERS + [FIRE], [p for p in PROPS if p[0] not in ("den_campfire", "den_log_seat", "cave_bedroll")], [], margin=12)
wrong = [f"돌아온 공터의 {name} {spot} 이 {hit} 에 닿습니다" for name, spot in [("start", BACK["start"]), ("reed", BACK["reed"])] if (hit := plan.touches(spot))]
wrong += plan.trip([BACK["reed"]] + BACK["lead"])
if wrong:
    sys.exit("\n".join(wrong))
spots = {"start": START, "mouth": MOUTH, "chief": CHIEF, "chief_retry": CHIEF_RETRY, **{f"foe{i}": f[1:] for i, f in enumerate(FOES)}, **{f"item{i}": g[1:] for i, g in enumerate(ITEMS)}}
bad = [k for k, (x, y) in spots.items() if not walk[y, x]]
sys.exit(f"걸을 수 없는 자리: {bad}" if bad else 0)
