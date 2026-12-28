"""하늘 나룻배의 물건(배, 등불, 선착장, 솥, 그릇)을 게임에 넣습니다. codex 가 그린 크기 그대로입니다(그림 폴더의 round-2026-12-28-journey/BRIEF_FERRY.md).

    uv run --no-project --with pillow --with numpy python -I tools/art/ferry_props.py <그린 폴더(round-2026-12-28-journey/ferry)> game/assets/ferry

배의 그림을 바꾸면 scripts/world/skyboat.gd 위쪽의 자리도 맞춥니다. 성직자가 땅에 그은 금(chalk)은 여기서 그립니다.
엘프가 버섯을 굽는 불(grill)과 꼬치(skewer)는 round-2026-12-28-camp/kit 의 것입니다. 불은 몸이 지나가지 못하게 assets/props/props.json 에 더합니다.
졸개 오크가 떨어뜨리는 뚜껑(lid)은 냄비를 안은 졸개의 시트에서 오리고, 뚜껑을 떨어뜨린 모습(characters/orc_runt_open. 동쪽을 볼 때만 냄비가 열려 있음)도 그 시트로 만듭니다. 시트를 바꾸면 다시 돌립니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
SAME = {"boat": "boat", "boat_front": "boat_front", "lamp_on": "lamp_on", "lamp_off": "lamp_off", "post_chain": "post_chain", "cauldron": "cauldron", "cauldron_open": "cauldron_open", "bowl_stew": "bowl"}
BOARDS = 133              # 선착장 그림에서 판자가 끝나고 들보가 시작하는 줄
DEEP = 172                # 게임에서 판자가 앞뒤로 덮어야 하는 길이(ferry.py 의 DECK, BEAM)
CHALK = [(4, 8), (150, 34), (330, 60), (500, 40), (504, 70)]      # 금이 꺾이는 점들과 그림의 크기
CAMP = ART.parents[1] / "round-2026-12-28-camp" / "kit"
GRILL = {"foot": [65, 60], "radius": 58, "cover": False, "see": True}      # 땅에 놓인 둥근 돌 고리라, 발은 그 가운데입니다
HUG, CELL = "characters/orc_runt_hug/idle.png", 256      # 냄비를 안은 졸개의 시트
LID = (103, 133, 139, 147)      # 그 첫 칸(남쪽)에서 뚜껑이 있는 자리
MOUTH = (154.5, 137.0, 16.5, 5.2)      # 동쪽을 볼 때 냄비의 아가리(타원의 가운데와 두 반지름)


def lay(deck):
    """판자는 위아래로 뻗은 결이라, 줄을 고르게 되풀이해 늘려도 티가 나지 않습니다."""
    a = np.array(deck)
    rows = np.linspace(0, BOARDS - 1, DEEP).round().astype(int)
    return Image.fromarray(np.concatenate([a[rows], a[BOARDS:]]))


def draw_chalk():
    """성직자가 땅에 그은 금. 우리와 오크의 자리를 가릅니다."""
    chalk = Image.new("L", CHALK[-1])
    ImageDraw.Draw(chalk).line(CHALK[:-1], fill=255, width=5, joint="curve")
    w, h = chalk.size
    dust = (np.array(chalk) > 0) & (np.random.default_rng(11).random((h // 2 + 1, w // 2 + 1)).repeat(2, 0).repeat(2, 1)[:h, :w] > 0.16)
    return Image.fromarray(np.dstack([np.full((h, w), 244), np.full((h, w), 240), np.full((h, w), 226), dust * 255]).astype(np.uint8), "RGBA")


def cut_lid():
    """냄비에 얹힌 뚜껑에서 냄비와 손을 떼어 냅니다. 뚜껑은 가운데의 둥근 손잡이와 그 아래의 납작한 타원입니다."""
    lid = np.array(Image.open(OUT.parent / HUG).convert("RGBA").crop(LID))
    y, x = np.mgrid[:lid.shape[0], :lid.shape[1]] + 0.5
    plate = ((x - 18) / 17.4) ** 2 + ((y - 8.2) / 5.4) ** 2 <= 1
    knob = (np.abs(x - 18) < 5) & (y > 1) & (y < 7)
    lid[~(plate | knob)] = 0
    rim = plate & ~(((x - 18) / 16.2) ** 2 + ((y - 8.2) / 4.4) ** 2 <= 1)
    lid[rim] = [18, 14, 16, 255]      # 냄비에 붙어 있던 자리까지 테두리를 두릅니다
    return Image.fromarray(lid)


def open_pot():
    """방향마다 첫 장만 가져와, 동쪽(셋째 줄) 냄비의 뚜껑을 걷어 내고 빈 아가리를 그립니다."""
    sheet = np.array(Image.open(OUT.parent / HUG).convert("RGBA"))[:, :CELL].copy()
    cell = sheet[CELL * 2:CELL * 3]
    y, x = np.mgrid[:CELL, :CELL] + 0.5
    cx, cy, rx, ry = MOUTH
    far = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
    knob = (far > 1) & (x > 148) & (x < 172) & (y > 130) & (y < cy)      # 뚜껑의 손잡이. 턱에 닿은 데는 턱의 그늘로 메웁니다
    cell[knob] = 0
    cell[knob & (x < 154)] = [18, 14, 16, 255]
    cell[far <= 1] = [18, 14, 16, 255]
    cell[((x - cx) / (rx - 1)) ** 2 + ((y - cy) / (ry - 1)) ** 2 <= 1] = [92, 86, 86, 255]
    cell[(y > cy) & (far <= 1) & (((x - cx) / (rx - 1)) ** 2 + ((y - cy) / (ry - 1)) ** 2 <= 1)] = [138, 132, 130, 255]
    inside = ((x - cx) / (rx - 2.6)) ** 2 + ((y - cy) / (ry - 2)) ** 2
    cell[inside <= 1] = [20, 16, 20, 255]
    cell[(inside <= 1) & (y < cy - 1)] = [44, 39, 43, 255]      # 안쪽 벽
    return Image.fromarray(sheet)


if __name__ == "__main__":
    for source, name in SAME.items():
        Image.open(ART / f"{source}.png").convert("RGBA").save(OUT / f"{name}.png", optimize=True)
    lay(Image.open(ART / "deck.png").convert("RGBA")).save(OUT / "deck.png", optimize=True)
    draw_chalk().save(OUT / "chalk.png", optimize=True)
    cut_lid().save(OUT / "lid.png", optimize=True)
    (OUT.parent / "characters/orc_runt_open").mkdir(exist_ok=True)
    open_pot().save(OUT.parent / "characters/orc_runt_open/idle.png", optimize=True)
    Image.open(CAMP / "skewer.png").convert("RGBA").save(OUT / "skewer.png", optimize=True)
    props = OUT.parent / "props"
    Image.open(CAMP / "grill.png").convert("RGBA").save(props / "grill.png", optimize=True)
    (props / "props.json").write_text(json.dumps(json.loads((props / "props.json").read_text()) | {"grill": GRILL}))
    print("넣었습니다", {name: Image.open(OUT / f"{name}.png").size for name in [*SAME.values(), "deck", "chalk", "lid", "skewer"]})
