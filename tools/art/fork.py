"""새 굴과 공터 사이의 T자 굴을 그립니다(기획서 4.7 의 4번 "T자 굴의 모양"). 짧고 보초가 없습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/fork.py <굴의 그림 폴더> <내보낼 폴더>

동쪽 팔은 새 굴(burrow.py)의 서쪽 끝과 이어지고, 아래쪽 줄기는 공터(den.py)의 북쪽 길로 내려가며, 서쪽 팔은 우두머리의 자리로 갑니다(리드가 막음).
아래쪽 줄기에서는 두 사람이 나란히 걸으며 말을 나눕니다(STROLL. 게임에서는 scripts/world/stroll.gd 가 틉니다).
땅과 벽은 cave_ground.py 가 그립니다. 자리와 말은 모두 이 파일의 표에서 고칩니다. 리드의 길이 무엇에 닿거나, 나란히 걸을 폭이 모자라거나, 서쪽이 막히지 않으면
오류로 끝나고 아무것도 내보내지 않습니다.
나오는 것: fork.png, fork_walk.png, fork.json.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from cave_ground import paint, smooth  # noqa: E402
from sneak_plan import FLAT, SQUASH, Plan  # noqa: E402

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H = 2200, 2450
# 아래쪽 줄기의 가운데 줄 [x, y]. 공터의 북쪽 길로 내려가며 살짝 굽습니다. 아래로 1 갈 때 옆으로 0.45 넘게 가면 두 사람이 남쪽이 아니라 비스듬히 보게 됩니다
STEM = [[1005, 620], [1000, 760], [950, 960], [915, 1130], [935, 1290], [1030, 1540], [1095, 1740], [1080, 1880], [1010, 2080], [970, 2190], [965, 2520]]
HALF = 128                                            # 줄기의 폭의 절반
ROOMS = [
    [(2260, 430), (2260, 660), (1780, 640), (1420, 675), (1080, 655), (1080, 430), (1400, 405), (1800, 440)],                     # 동쪽 팔. 새 굴에서 들어오는 길
    [(820, 450), (950, 400), (1130, 405), (1190, 540), (1130, 700), (880, 700), (800, 570)],                                      # 갈림길
    [(880, 440), (880, 660), (500, 650), (260, 610), (-60, 600), (-60, 370), (260, 385), (520, 430)],                             # 서쪽 팔. 우두머리의 자리로 가는 길
    [(x - HALF, y) for x, y in STEM] + [(x + HALF, y) for x, y in STEM[::-1]],                                                      # 아래쪽 줄기
    # 줄기의 벽이 움푹 들어간 자리. 화로와 소품을 놓아도 가운데는 비어 있습니다
    [(760, 900), (950, 860), (950, 1090), (760, 1060)], [(1000, 1290), (1190, 1330), (1200, 1510), (1030, 1540)],
    [(890, 1660), (1060, 1640), (1060, 1880), (900, 1850)], [(1020, 2060), (1185, 2080), (1180, 2260), (980, 2280)],
    [(770, 2090), (950, 2070), (950, 2290), (785, 2270)],
]
START = [2060, 545]                                   # 주인공이 나타나는 자리
REED = [1950, 545]                                    # 앞에 선 리드
END = [970, 2190]                                     # 줄기의 끝. 나란히 걷기가 여기서 끝나고 조작이 돌아옵니다
EXITS = [{"at": [x, 2300], "near": 42, "to": "den_back"} for x in (865, 915, 965, 1015, 1065)]     # 우두머리와 싸운 뒤의 공터(den.py 의 BACK)로. 줄기의 폭을 덮게 늘어놓음
# 두 사람이 나란히 걸으며 나누는 말 [누가, 말](기획서 14장 51번에서 확정). 줄기에 들어서면 한 번, 저절로 흘러갑니다.
# 줄을 더하거나 빼면 말이 끝난 뒤 말없이 걷는 시간(2~4초)이 달라지므로, STEM 의 길이를 함께 맞춥니다(game/tests/fork.gd 가 잽니다)
TALK = [
    ["hero", "아까 그 빚 말이야. 얼마짜린데?"],
    ["reed", "아, 그거? 그냥 시시한 이야기야."],
    ["hero", "……."],
    ["reed", "녀석은 도적이잖아. 도적들은 나쁜 짓거리를 많이 하고 다니고. 그런 빚이야, 그냥."],
    ["hero", "시시한데 몇 년을 기다렸어?"],
    ["reed", "내가 뒤끝이 좀 길거든. 마침 웬 후배가 혼자 쳐들어와서 녀석 무릎도 꿇려 줬고."],
    ["hero", "그다음에 내가 날아간 건 못 봤어?"],
    ["reed", "그래? 난 꿇린 데까지만 봤는데."]]
# 줄기의 끝에 서서 하는 말(초안)
ARRIVE = [["reed", "이제 다음 동굴로 가면 녀석들 몇 명이 검을 지키고 있을 거야."]]
# from·near: 주인공이 이 둘레(바닥에서 잰 반지름)에 들어서면 시작. path: 두 사람의 가운데가 걷는 길. pace: 빠르기. apart: 가운데에서 한 사람까지
STROLL = {"from": [1000, 800], "near": 150, "path": [p for p in STEM if 760 <= p[1] <= END[1]], "pace": 60, "apart": 46, "talk": TALK, "arrive": ARRIVE}
CLEAR = 150                                           # 나란히 걷는 길에서 비어 있어야 하는 폭
# 리드가 앞장서 걷는 길 [x, y, 멈춤]. 갈림길에서 서쪽을 등지고 기다렸다가, 줄기의 어귀에서 한 번 더 기다립니다(거기서 나란히 걷기 시작)
LEAD = [[1600, 550, 0], [930, 545, 1], [1000, 720, 0], [1035, 880, 1]] + [[*p, 0] for p in STEM if 960 <= p[1] < END[1]] + [[END[0] + STROLL["apart"], END[1], 1]]
PACE = 300                                            # 앞장서는 빠르기. 숨어 갈 일이 없어 주인공과 같게 하여, 달려도 앞지르지 않습니다
# 서쪽 팔: 넘지 못하는 자리(edge: x, y, 반지름)와 리드가 막으며 하는 말(초안. 문장은 기획자와 정합니다). fetch 는 앞장서던 리드가 곁으로 돌아와 따라다니게 합니다
BARRED = [{"edge": [480, 540, 220], "ask": "그쪽은 안 돼. 우두머리가 있어.", "fetch": True}]
BRAZIERS = [[1290, 455], [812, 985], [1140, 1420], [945, 1760], [1128, 2180], [812, 2180]]
# 불꽃 없는 빛 [x, y, 폭, 세기, 색]. 서쪽 팔의 안쪽에서 새어 나오는 불빛입니다(제안). 색은 공터의 북쪽 길에서 새어 나오는 것과 같습니다
LAMPS = [[150, 480, 1100, 1.0, "ff7a3a"]]
# 소품 [그림, x, y, 뒤집기, 밝기]
PROPS = [
    ["den_banner", 790, 470, False, 1], ["cave_crates", 1690, 465, False, 1], ["cave_barrel", 1610, 460, True, 1], ["cave_rock1", 1880, 625, False, 1],
    ["cave_stalagmite1", 1460, 635, False, 1], ["cave_rock3", 1190, 640, True, 1], ["cave_stalagmite2", 640, 460, True, 1], ["cave_rock2", 570, 625, False, 1],
    ["cave_rock4", 1120, 790, True, 1], ["cave_stalagmite1", 1040, 1130, True, 1], ["cave_rock1", 798, 1235, True, 1], ["cave_barrel", 1165, 1510, False, 1],
    ["cave_rock3", 1215, 1720, False, 1], ["cave_crates", 925, 1870, True, 1], ["cave_stalagmite2", 1190, 1950, False, 1], ["cave_rock2", 878, 2050, True, 1],
    ["cave_stalagmite1", 1118, 2290, False, 1]]

image, walk = paint(ART, (W, H), ROOMS)
X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
# 동쪽 어귀와 줄기의 끝은 어둠에 잠깁니다. 서쪽 팔은 불빛이 비추므로 잠기지 않습니다
image *= np.where(X > W - 160, 0.06 + 0.94 * smooth(W - X, 10, 160), 1)[..., None]
image *= np.where(Y > H - 300, 0.06 + 0.94 * smooth(H - Y, 110, 300), 1)[..., None]
walk[(X > W - 70) | (Y > H - 130)] = 0

# --- 검사 ----------------------------------------------------------------------
plan = Plan(walk, [], BRAZIERS, PROPS, [], margin=12)
wrong = [f"{name} {spot} 이 {hit} 에 닿습니다" for name, spot in [("START", START), ("REED", REED), ("END", END)] if (hit := plan.touches(spot))]
wrong += plan.trip([REED] + LEAD)
radius = {name: row["radius"] for name, row in json.loads((Path(__file__).parents[2] / "game/assets/props/props.json").read_text()).items()}
for (ax, ay), (bx, by) in zip(STROLL["path"], STROLL["path"][1:]):
    if abs(bx - ax) > 0.45 * (by - ay):
        wrong.append(f"나란히 걷는 길 {(ax, ay)} → {(bx, by)} 이 너무 비스듬합니다")
    for t in np.linspace(0, 1, 60):
        cx, cy = ax + (bx - ax) * t, ay + (by - ay) * t
        across = np.linspace(cx - CLEAR / 2, cx + CLEAR / 2, 31)
        hit = [kind for kind, px, py, *_ in PROPS if (np.hypot(across - px, (cy - py) / FLAT) < radius[kind]).any()]
        hit += ["화로" for px, py in BRAZIERS if (np.hypot(across - px, (cy - py) / SQUASH) < 44).any()]
        hit += [] if walk[int(cy), across.astype(int)].all() else ["벽"]
        if hit:
            wrong.append(f"나란히 걷는 길의 ({cx:.0f}, {cy:.0f}) 에서 {CLEAR}px 가 비어 있지 않습니다: {hit}")
            break
for gate in EXITS:      # 조작을 돌려받은 자리에서 저절로 넘어가면 안 됩니다
    for side in (-STROLL["apart"], STROLL["apart"]):
        if np.hypot(END[0] + side - gate["at"][0], (END[1] - gate["at"][1]) / SQUASH) < gate["near"] + 40:
            wrong.append(f"나란히 걷기가 끝나는 자리가 {gate['at']} 의 넘어가는 자리에 너무 가깝습니다")
x, y, r = BARRED[0]["edge"]
if (walk[:, x] & (abs(np.arange(H) - y) >= r - 20)).any():
    wrong.append("서쪽 팔이 다 막히지 않았습니다. BARRED 의 edge 를 넓히십시오")
if wrong:
    sys.exit("\n".join(wrong))

Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(OUT / "fork.png", compress_level=6)
Image.fromarray((cv2.resize(walk, (W // 4, H // 4), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8) * 255).save(OUT / "fork_walk.png", optimize=True)
json.dump({"picture": "fork.png", "walk": "fork_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": START, "face": [-1, 0], "zones": {},
           "braziers": BRAZIERS, "lamps": LAMPS,
           # 곡은 새 굴과 같은 임시 곡입니다
           "music": ["drums_of_the_deep", -4.0, 8.0], "unarmed": True, "guest": ["reed", *REED], "lead": LEAD, "pace": PACE, "barred": BARRED, "stroll": STROLL,
           "exits": EXITS, "fights": [], "items": [], "props": PROPS},
          open(OUT / "fork.json", "w"), ensure_ascii=False, separators=(",", ":"))
