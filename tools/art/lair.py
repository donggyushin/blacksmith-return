"""우두머리의 방을 그립니다(기획서 4.7 의 8번). 땅과 벽은 첫 방, 큰 공터, 감옥과 같이 cave_ground.py 가 그립니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/lair.py <굴의 그림 폴더> <내보낼 폴더>

나오는 것: lair.png, lair_walk.png, lair.json. T자 굴(fork.py)에서 리드가 막아섰던 서쪽 팔의 끝이고, 이긴 뒤에 감옥에서 리드가 데려옵니다.
싸움이 없는 방이라 조작을 빼앗지 않고 뒤져서 찾게 합니다(게임에서는 scripts/world/finds.gd). 찾을 것과 두 사람의 말은 FINDS 에서 고칩니다.
소품의 그림은 lair_props.py 가 넣습니다. 문장과 보상은 모두 초안입니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from cave_ground import paint, smooth  # noqa: E402

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H = 1760, 1330
ROOMS = [
    [(300, 520), (560, 430), (1120, 430), (1330, 510), (1400, 700), (1370, 930), (1180, 1080), (560, 1090), (330, 1000), (230, 780)],      # 방
    [(1300, 640), (1820, 640), (1820, 830), (1300, 850)],                                                                                      # 동쪽 길. T자 굴로 이어집니다
]
START = [1460, 740]                                   # 주인공이 들어서는 자리
REED = [1360, 745]                                    # 앞에 선 리드
LEAD = [[1190, 780, 1], [900, 830, 1]]                # 리드가 앞장서는 길 [x, y, 멈춤]
EXITS = [{"at": [1690, y], "near": 46, "to": "cave_back"} for y in (690, 740, 790)]      # 굴의 첫 방의 북쪽 길로(cave.py 의 BACK). 사이의 T자 굴과 공터는 건너뜁니다
# 찾을 것(scripts/world/finds.gd). 다가가면(near 안) hint 를 말하고, hits 가 있으면 그만큼 베어야, 없으면 다가가기만 해도 열려 gains 와 gold 를 얻고 talk 를 말합니다.
# shut, open 은 열리기 전과 뒤의 소품이고, first 는 처음 벤 순간의 말, nudge 는 곁에서 베지 않고 머뭇거릴 때의 귀띔, done 은 다 챙긴 뒤의 말(제 말이 이미 나가자는 뜻인 것(leaving)을 마지막에 챙겼으면 하지 않음), left 는 챙기지 않고 나가려 할 때(edge [x, y, 반지름]) 리드가 하는 말입니다. 말은 [누가, 말]
FINDS = {
    "enter": [["reed", "여기가 그 양반 방이야. 네 칼부터 찾고, 챙길 건 챙겨."]],
    "things": [
        {"id": "sword", "at": [905, 612], "near": 78, "shut": "lair_sword", "gains": ["sword"], "left": "어이, 칼 두고 가?",
         "talk": [["hero", "내 칼! ……어, 깨끗하게 닦아 놨네."], ["reed", "그 양반, 무기한테는 친절했거든."], ["hero", "사람한테도 좀 그러지."]]},
        {"id": "box", "at": [1155, 610], "near": 170, "hits": 3, "shut": "lair_box", "open": "lair_box_open", "gold": 50, "gains": ["order"], "left": "잠깐, 금고는? 두고 가면 밤에 잠 안 온다.",
         "hint": [["reed", "금고네. 열쇠는 그 양반이 갖고 있을 텐데."], ["hero", "열쇠 여기 있잖아."]],
         "nudge": [["reed", "그 큰 칼은 뒀다 뭐 해. 한 대 쳐 봐."]],
         "first": [["reed", "쉿, 조용히! ……아, 이제 들을 사람도 없지."]],
         "talk": [["reed", "금화에, 편지에…… 잠깐, 이거 귀족 도장이잖아."], ["hero", "반쪽이네. 나머지 반은?"], ["reed", "누가 갖고 있겠지. 챙겨 둬."]]},
        {"id": "stolen", "at": [470, 900], "near": 150, "gains": ["ledger"], "left": "잠깐, 장부. 저 안쪽 꼬리표 붙은 짐 옆에 있어.",
         "talk": [["reed", "그건 전부 남의 집 물건이야. 꼬리표, 내가 달아 놨어."], ["hero", "몰래 이런 걸 하고 있었어?"], ["reed", "장부도 있지. 어느 마을 누구네 건지 다 적혀 있어."],
                  ["hero", "……이걸 다 지고 다니자고?"], ["reed", "배달은 안 해. 찾으러 오라고 하면 되지."]]},
        # 벽에 꽂힌 지도. 책상 뒤로 돌아가야 닿고, 칼의 자리와는 겹치지 않습니다
        {"id": "map", "at": [860, 474], "near": 95, "shut": "lair_map", "gains": ["map"], "leaving": True, "left": "잠깐, 지도. 길도 모르면서 어딜 가.",
         "talk": [["reed", "오, 지도네. 그것도 왕국이 멀쩡하던 시절 거야."], ["hero", "우리 지금 어디쯤인데?"], ["reed", "나가서 보자. 여긴 어두워서 글자도 안 보여."]]},
    ],
    "edge": [1700, 740, 180], "done": [["reed", "다 챙겼네. 이제 나가자."]],
}
BRAZIERS = [[715, 545], [1290, 905]]
LAMPS = [[850, 505, 420, 0.75, "ffb26a"], [470, 560, 520, 0.40, "c99a86"], [480, 880, 480, 0.55, "c9a08a"], [1150, 590, 400, 0.55, "d9ab86"]]      # 책상의 촛불, 침대, 살림살이, 금고
# 소품 [그림, x, y, 뒤집기, 밝기]
PROPS = [
    ["lair_bed", 455, 610, False, 1], ["lair_tub", 345, 760, False, 1], ["lair_desk", 850, 545, False, 1], ["lair_sword", 948, 556, False, 1],
    ["lair_box", 1155, 560, False, 1], ["lair_stolen", 470, 960, False, 1], ["lair_map", 850, 412, False, 1],
    ["den_banner", 640, 470, False, 1], ["den_banner", 1040, 470, True, 1], ["den_weapon_rack", 1290, 610, False, 1],
    ["cave_barrel", 1085, 1010, False, 1], ["cave_crates", 1180, 990, True, 1], ["cave_rock2", 690, 1040, False, 1], ["cave_stalagmite2", 285, 880, True, 1], ["cave_rock4", 1385, 610, True, 1],
    ["cave_stalagmite1", 1430, 865, False, 1]]

image, walk = paint(ART, (W, H), ROOMS)
X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
image *= np.where(X > W - 200, 0.06 + 0.94 * smooth(W - X, 10, 200), 1)[..., None]      # 동쪽 길은 안으로 들어갈수록 어둠에 잠깁니다
walk[X > W - 40] = 0
spots = {"start": START, "reed": REED, **{f"lead{i}": p[:2] for i, p in enumerate(LEAD)}, **{f"exit{i}": e["at"] for i, e in enumerate(EXITS)},
         **{t["id"]: t["at"] for t in FINDS["things"]}}
bad = [k for k, (x, y) in spots.items() if not walk[y, x]]
if bad:
    sys.exit(f"걸을 수 없는 자리: {bad}")
OUT.mkdir(exist_ok=True)
Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(OUT / "lair.png", compress_level=6)
Image.fromarray((walk[2::4, 2::4] > 0).astype(np.uint8) * 255).save(OUT / "lair_walk.png", optimize=True)
json.dump({"picture": "lair.png", "walk": "lair_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": START, "face": [-1, 0], "zones": {},
           "braziers": BRAZIERS, "lamps": LAMPS, "music": ["world_op2_box", -9.0, 0.0], "great": True,
           "guest": ["reed", *REED], "lead": LEAD, "pace": 260, "finds": FINDS, "exits": EXITS, "fights": [], "items": [], "props": PROPS},
          open(OUT / "lair.json", "w"), ensure_ascii=False, separators=(",", ":"))
