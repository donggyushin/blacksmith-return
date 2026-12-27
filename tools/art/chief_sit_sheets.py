"""감방에 앉은 우두머리의 그림을 게임 시트로 묶습니다(scripts/actors/captive.gd 가 씀).

    uv run --no-project --with pillow python tools/art/chief_sit_sheets.py [확인용 그림]

몸은 PixelLab 의 우두머리("chief test half size")의 "Sitting prisoner" 상태(철퇴와 칼을 치우고 바닥에 앉힘)이고, 동작은 그 그림을 128 칸으로 잘라
pixminimax 로 뽑은 것입니다(그림 폴더의 round-2026-12-27-after-boss/pixellab/. crop.py 가 자르고 fetch.py 가 내려받음).
남쪽 한 줄뿐이고, 칸과 발의 자리는 철퇴를 든 시트(chief_flail_sheets.py)와 같습니다: 칸 192, 256 칸으로 치면 발 (128, 194). 게임이 두 배로 키웁니다.
"""
import sys
from pathlib import Path

from PIL import Image

CLIPS = Path.home() / "Documents/blacksmith-return-art/round-2026-12-27-after-boss/pixellab/clips"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/chief_flail"
CROP, SRC, CELL = (66, 78), 256, 192                  # crop.py 가 자른 자리
EDGE = (SRC - CELL) // 2
# 시트의 이름: [묶음, 쓸 장]. 고개나 손을 드는 것은 처음 몇 장이면 다 들고, 그 뒤는 들고 있는 장입니다
PICK = {
    "sit": ("breathe", range(8)), "sit_up": ("up", range(8)), "sit_gaze": ("gaze", range(8)),
    "sit_look": ("look", range(1, 5)), "sit_hand": ("hand", range(1, 6)),
}

for name, (clip, frames) in PICK.items():
    sheet = Image.new("RGBA", (CELL * len(frames), CELL))
    for k, i in enumerate(frames):
        image = Image.open(CLIPS / clip / f"{i}.png").convert("RGBA")
        image.putalpha(image.getchannel("A").point(lambda a: 255 if a > 127 else 0))
        sheet.paste(image, (k * CELL + CROP[0] - EDGE, CROP[1] - EDGE))
    sheet.save(OUT / f"{name}.png", optimize=True)
    print(name, sheet.size)
if len(sys.argv) > 1:
    rows = [Image.open(OUT / f"{name}.png") for name in PICK]
    look = Image.new("RGB", (max(r.width for r in rows), CELL * len(rows)), (70, 64, 88))
    for y, row in enumerate(rows):
        look.paste(row, (0, y * CELL), row)
    look.save(sys.argv[1])
