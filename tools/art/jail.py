"""도적 소굴의 지하감옥을 그립니다(기획서 4.7.2). 땅과 벽은 첫 방, 큰 공터와 같이 cave_ground.py 가 그립니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/jail.py <굴의 그림 폴더> <내보낼 폴더>

나오는 것: jail.png, jail_walk.png, jail.json, jail_back.json. 자리와 대사는 모두 이 파일의 표에서 고칩니다.
감방은 북쪽 벽의 움푹한 자리이고, 남쪽이 철창(소품 jail_bars_l, jail_door, jail_bars_r)으로 막혀 있습니다.
jail_back 은 이긴 뒤에 우두머리를 가두러 돌아온 같은 감옥입니다(기획서 4.7 의 6, 7번. 이 파일의 LOCKUP). 땅과 걸을 자리의 그림을 함께 씁니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from cave_ground import paint, smooth  # noqa: E402

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H = 1700, 1400
BARS = 702                                            # 철창이 선 줄
ROOMS = [
    [(640, 470), (1060, 470), (1070, BARS + 3), (630, BARS + 3)],                                  # 감방
    [(240, BARS - 2), (1460, BARS - 2), (1500, 960), (1330, 1130), (380, 1130), (210, 960)],      # 감방 앞의 굴
    [(-60, 850), (260, 830), (260, 1000), (-60, 1010)],                                           # 소굴로 이어지는 서쪽 길
]
START = [800, 584]                                    # 주인공이 누워서 눈을 뜨는 자리
COME = [850, 668]                                     # 일어나 철창 앞으로 다가서는 자리
REED = [990, 752]                                     # 감옥 당번을 서는 리드. 철창 밖, 문의 오른쪽
KEY = [912, 746]                                      # 리드가 문을 열러 다가서는 자리
# 철창 [그림, x, y]. 세 장을 나란히 놓아 한 줄이 됩니다(160 + 150 + 160)
BARRED = [["jail_bars_l", 695, BARS], ["jail_door", 850, BARS], ["jail_bars_r", 1005, BARS]]
# 문: 닫힌 문의 소품, 열린 문의 소품과 경첩의 밑동, 열리면 트이는 길(x0, y0, x1, y1)
DOOR = {"shut": "jail_door", "ajar": ["jail_door_open", 778, BARS], "gap": [840, BARS - 20, 920, BARS + 20]}
# 감옥에서 눈을 뜬 주인공과 리드의 대화(기획서 4.7.2). [누가, 말, 말하기 전에 일어나는 일]
# rise: 주인공이 일어남, come: 철창 앞으로 다가섬, unlock: 리드가 문을 엶(기획서의 "(철컥)"), hush: 배경음악이 잦아듦, loud: 돌아옴
TALK = [
    ["hero", "……천장이 낮네. 방값은 안 받겠지?"],
    ["reed", "밥값도 안 받아. 밥이 안 나오거든."],
    ["hero", "대접 한번 박하다. 내 칼은?", "rise"],
    ["reed", "우두머리가 가져갔어. 그 양반이랑 그만큼 붙고 숨이 붙어 있는 건 네가 처음이야."],
    ["hero", "숨만 붙어 있어. 나머지는 다 떨어졌고.", "come"],
    ["reed", "입도 멀쩡히 붙어 있네."],
    ["reed", "나와. 감옥 당번, 내가 하겠다고 했거든.", "unlock"],
    ["hero", "……진짜 여네. 도적이 죄수를 풀어 주면 장사가 되나?"],
    ["reed", "저 인간한테 받을 빚이 있어. 몇 년을 기다렸는데 혼자선 못 받겠더라고. 오늘 보니까 너라면 되겠어."],
    ["hero", "방금 진 사람한테 할 말은 아닌데."],
    ["reed", "넌 검한테 진 거야. 그 검, 지금 식는 중이고. 불을 다 풀면 반나절은 못 쥐거든."],
    ["hero", "……그 검, 우리 아버지 거야.", "hush"],
    ["reed", "들었어. 그러니까 찾으러 가자고."],
    ["hero", "……좋아. 난 후치."],
    ["reed", "리드. 리드 오르벤."],      # 여기서부터 이름표가 "감옥 당번"에서 "리드"로 바뀝니다(story/names.gd)
    ["hero", "도둑질은 처음인데. 잘 가르쳐 줘, 선배.", "loud"],
]
WAKE = {"come": COME, "key": KEY, "talk": TALK}
# 주인공의 가방: 놓인 자리(at), 챙기지 않고 다가가면 리드가 묻는 자리(edge: x, y, 반지름. 그 안으로는 들어가지 못함)와 묻는 말
PACK = {"at": [884, 596], "edge": [215, 920, 130], "ask": "어이, 가방 안 챙겨?"}
EXITS = [{"at": [96, 925], "near": 60, "to": "burrow"}]     # 공터의 옆으로 돌아가는 짧은 굴(burrow.py)
# 우두머리를 가두는 장면(scripts/world/lockup.gd 의 play). captive 는 우두머리가 앉은 자리, halt 는 먼저 나가던 주인공이 멈춰 동행을 기다리는 자리(대검을 멘 손이 화로의 불빛을 받습니다),
# hero_out 과 mate_out 은 돌아서 나간 두 사람이 서는 자리, last 는 그 손의 장갑을 본 우두머리가 제 덴 손을 내려다보며 하는 혼잣말, shout 는 조작이 돌아온 뒤 동행의 말풍선입니다. 문장은 모두 초안입니다.
# talk 는 [누가, 말, 말하기 전에 일어나는 일, 누구에게]: lift(우두머리가 고개를 듦), lock(동행이 제 열쇠로 잠금. 일러스트), back(일러스트가 걷힘), near(다가감), loud(조용해졌던 것이 돌아옴)
LOCKUP = {
    "captive": [850, 662], "halt": [590, 930], "hero_out": [392, 905], "mate_out": [286, 930],
    "talk": [
        ["hero", "천장 낮지? 그래도 방값은 안 받아."],
        ["reed", "밥값도 안 받아. 밥이 안 나오거든."],
        ["chief", "……리드. 처음부터 이럴 셈이었나.", "lift"],
        ["reed", "검은 후배가 챙겼고, 부하들은 벌써 다 도망갔어. 남은 건 이거 하나네."],
        ["reed", "……우리 부모님 몫은 이걸로 됐어.", "lock"],
        ["hero", "……시시한 빚이라며.", "back", "reed"],
        ["reed", "응. 이제 좀 시시해졌네.", "", "hero"],
        ["hero", "나도 하나만. 그날 밤, 활은 누가 들고 나갔어?", "near", "chief"],
        ["chief", "……대장이다. 우리를 그 대장간으로 끌고 간 놈. 일이 끝나자 제일 먼저 우리를 버렸지."],
        ["chief", "나만 이 꼴일 수는 없지. 그놈도 끌어내려라."],
        ["reed", "활 쏘는 대장이라……. 들어 봤어. 북쪽에 여름에도 안 녹는 호수가 있거든.", "loud", "hero"],
        ["hero", "멀어?"],
        ["reed", "멀지. 대신 가는 길에 마을이 있어. 거긴 밥이 나와."],
    ],
    "last": ["chief", "……장갑. 그깟 장갑이었나."],
    "shout": "네 칼은 저 양반 방에 있을 거야. 따라와.",
}
# 두 사람이 서는 자리(동행은 자물쇠 곁)와, 끝난 뒤 동행이 앞장서는 길. 갇힌 우두머리가 보이게 감방을 더 밝힙니다
BACK = {"start": [748, 790], "reed": [950, 758], "lead": [[286, 930, 0], [150, 925, 1]], "lamps": [[850, 560, 560, 0.42, "8c93c0"], [850, 580, 430, 1.05, "dcb891"]]}
BRAZIERS = [[1215, 800], [455, 850]]
# 소품 [그림, x, y, 뒤집기, 밝기]
PROPS = [[name, x, y, False, 1] for name, x, y in BARRED] + [
    ["jail_bedroll", 800, 578, False, 1], ["cave_rock2", 1010, 520, True, 1],
    ["den_table", 1330, 905, False, 1], ["cave_barrel", 1400, 810, False, 1], ["cave_crates", 330, 770, False, 1], ["cave_barrel", 560, 760, True, 1],
    ["cave_stalagmite1", 1445, 1010, True, 1], ["cave_rock1", 420, 1085, False, 1], ["cave_rock4", 1230, 1095, True, 1], ["cave_stalagmite2", 285, 1050, False, 1]]

image, walk = paint(ART, (W, H), ROOMS)
X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
deep = (X < 300) & (Y > 560)                          # 서쪽 길은 안으로 들어갈수록 어둠에 잠깁니다
image = np.where(deep[..., None], image * (0.06 + 0.94 * smooth(X, 30, 290))[..., None], image)
walk[(abs(Y - BARS) < 18) & (X > 560) & (X < 1140)] = 0   # 철창. 문이 열리면 게임이 DOOR 의 gap 만큼 틉니다

OUT.mkdir(exist_ok=True)
Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(OUT / "jail.png", compress_level=6)
Image.fromarray((walk[2::4, 2::4] > 0).astype(np.uint8) * 255).save(OUT / "jail_walk.png", optimize=True)
json.dump({"picture": "jail.png", "walk": "jail_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": START, "zones": {},
           "braziers": BRAZIERS, "lamps": [[850, 560, 560, 0.42, "8c93c0"]],
           # 곡은 기획자가 아직 고르지 않았습니다. 굴의 곡을 낮춰 임시로 씁니다
           "music": ["drums_of_the_deep", -9.0, 8.0], "unarmed": True, "guest": ["reed", *REED], "door": DOOR, "wake": WAKE, "pack": PACK,
           "exits": EXITS, "fights": [], "items": [], "props": PROPS},
          open(OUT / "jail.json", "w"), ensure_ascii=False, separators=(",", ":"))
# 가방은 챙겨 나갔으므로 없고, 이불은 그대로 있습니다. 문은 닫힌 채입니다
json.dump({"picture": "jail.png", "walk": "jail_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": BACK["start"], "zones": {},
           "braziers": BRAZIERS, "lamps": BACK["lamps"],
           "music": ["world_op2_box", -9.0, 0.0], "great": True, "guest": ["reed", *BACK["reed"]], "lead": BACK["lead"], "lockup": LOCKUP,
           "exits": [{"at": EXITS[0]["at"], "near": 60, "to": "lair"}], "fights": [], "items": [], "props": PROPS},
          open(OUT / "jail_back.json", "w"), ensure_ascii=False, separators=(",", ":"))
spots = {"start": START, "come": COME, "reed": REED, "key": KEY, "pack": PACK["at"], "exit": EXITS[0]["at"],
         "back_start": BACK["start"], "back_reed": BACK["reed"], "halt": LOCKUP["halt"], "hero_out": LOCKUP["hero_out"], "mate_out": LOCKUP["mate_out"], **{f"lead{i}": p[:2] for i, p in enumerate(BACK["lead"])}}
bad = [k for k, (x, y) in spots.items() if not walk[y, x]]
x0, y0, x1, y1 = DOOR["gap"]
if walk[BARS - 10:BARS + 10, x0:x1].any():
    bad.append("닫힌 문이 뚫려 있음")
sys.exit(f"걸을 수 없는 자리: {bad}" if bad else 0)
