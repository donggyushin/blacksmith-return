"""새 굴과 공터 사이의 T자 굴을 그립니다(기획서 4.7 의 4번 "T자 굴의 모양"). 짧고 보초가 없습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/fork.py <굴의 그림 폴더> <내보낼 폴더>

동쪽 팔은 새 굴(burrow.py)의 서쪽 끝과 이어지고, 아래쪽 줄기는 공터(den.py)의 북쪽 길로 내려가며, 서쪽 팔은 우두머리의 자리로 갑니다(리드가 막음).
땅과 벽은 cave_ground.py 가 그립니다. 자리와 말은 모두 이 파일의 표에서 고칩니다. 리드의 길이 무엇에 닿거나 서쪽이 막히지 않으면 오류로 끝나고 아무것도 내보내지 않습니다.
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
from sneak_plan import Plan  # noqa: E402

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H = 2200, 1600
ROOMS = [
    [(2260, 430), (2260, 660), (1780, 640), (1420, 675), (1080, 655), (1080, 430), (1400, 405), (1800, 440)],                     # 동쪽 팔. 새 굴에서 들어오는 길
    [(820, 450), (950, 400), (1130, 405), (1190, 540), (1130, 700), (880, 700), (800, 570)],                                      # 갈림길
    [(880, 440), (880, 660), (500, 650), (260, 610), (-60, 600), (-60, 370), (260, 385), (520, 430)],                             # 서쪽 팔. 우두머리의 자리로 가는 길
    [(890, 620), (1120, 620), (1105, 900), (1140, 1200), (1110, 1660), (890, 1660), (905, 1200), (870, 900)],                     # 아래쪽 줄기. 공터의 북쪽 길로 내려감
]
START = [2060, 545]                                   # 주인공이 나타나는 자리
REED = [1950, 545]                                    # 앞에 선 리드
END = [1000, 1370]                                    # 줄기의 끝. 리드가 여기서 기다립니다
EXITS = [{"at": [x, 1455], "near": 42, "to": "den_back"} for x in (930, 980, 1030, 1080)]     # 우두머리와 싸운 뒤의 공터(den.py 의 BACK)로. 줄기의 폭을 덮게 늘어놓음
# 리드가 앞장서 걷는 길 [x, y, 멈춤]. 갈림길에서 서쪽을 등지고 기다렸다가 아래로 내려갑니다
LEAD = [[1600, 550, 0], [930, 545, 1], [1000, 720, 0], [990, 1100, 0], [*END, 1]]
PACE = 300                                            # 앞장서는 빠르기. 숨어 갈 일이 없어 주인공과 같게 하여, 달려도 앞지르지 않습니다
# 서쪽 팔: 넘지 못하는 자리(edge: x, y, 반지름)와 리드가 막으며 하는 말(초안. 문장은 기획자와 정합니다)
BARRED = {"edge": [480, 540, 220], "ask": "그쪽은 안 돼. 우두머리가 있어."}
BRAZIERS = [[1290, 455], [915, 1010]]
# 불꽃 없는 빛 [x, y, 폭, 세기, 색]. 서쪽 팔의 안쪽에서 새어 나오는 불빛입니다(제안). 색은 공터의 북쪽 길에서 새어 나오는 것과 같습니다
LAMPS = [[150, 480, 1100, 1.0, "ff7a3a"]]
# 소품 [그림, x, y, 뒤집기, 밝기]
PROPS = [
    ["den_banner", 790, 470, False, 1], ["cave_crates", 1690, 465, False, 1], ["cave_barrel", 1610, 460, True, 1], ["cave_rock1", 1880, 625, False, 1],
    ["cave_stalagmite1", 1460, 635, False, 1], ["cave_rock3", 1190, 640, True, 1], ["cave_stalagmite2", 640, 460, True, 1], ["cave_rock2", 570, 625, False, 1],
    ["cave_rock4", 1090, 860, True, 1], ["cave_stalagmite1", 1110, 1190, True, 1], ["cave_rock1", 920, 1290, True, 1]]

image, walk = paint(ART, (W, H), ROOMS)
X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
# 동쪽 어귀와 줄기의 끝은 어둠에 잠깁니다. 서쪽 팔은 불빛이 비추므로 잠기지 않습니다
image *= np.where(X > W - 160, 0.06 + 0.94 * smooth(W - X, 10, 160), 1)[..., None]
image *= np.where(Y > 1200, 0.06 + 0.94 * smooth(H - Y, 110, 400), 1)[..., None]
walk[(X > W - 70) | (Y > 1470)] = 0

# --- 검사 ----------------------------------------------------------------------
plan = Plan(walk, [], BRAZIERS, PROPS, [], margin=12)
wrong = [f"{name} {spot} 이 {hit} 에 닿습니다" for name, spot in [("START", START), ("REED", REED), ("END", END)] if (hit := plan.touches(spot))]
wrong += plan.trip([REED] + LEAD)
x, y, r = BARRED["edge"]
if (walk[:, x] & (abs(np.arange(H) - y) >= r - 20)).any():
    wrong.append("서쪽 팔이 다 막히지 않았습니다. BARRED 의 edge 를 넓히십시오")
if wrong:
    sys.exit("\n".join(wrong))

Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(OUT / "fork.png", compress_level=6)
Image.fromarray((cv2.resize(walk, (W // 4, H // 4), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8) * 255).save(OUT / "fork_walk.png", optimize=True)
json.dump({"picture": "fork.png", "walk": "fork_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": START, "zones": {},
           "braziers": BRAZIERS, "lamps": LAMPS,
           # 곡은 새 굴과 같은 임시 곡입니다
           "music": ["drums_of_the_deep", -4.0, 8.0], "unarmed": True, "guest": ["reed", *REED], "lead": LEAD, "pace": PACE, "barred": BARRED,
           "exits": EXITS, "fights": [], "items": [], "props": PROPS},
          open(OUT / "fork.json", "w"), ensure_ascii=False, separators=(",", ":"))
