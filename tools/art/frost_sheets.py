"""북쪽 길 셋째 날의 장면에서만 쓰는 넷의 몸짓을 게임 시트로 묶습니다(갑옷은 armour_sheets.py).

    uv run -q --no-project --with pillow --with numpy python -I tools/art/frost_sheets.py [이름/동작]...

한 몸짓에 한 방향뿐이라, 시트는 그 줄까지만 있습니다(남 1줄, 동 3줄, 북 5줄. 앞의 줄은 비어 있음).
장은 그림 폴더의 round-2026-12-29-north/pixellab/raw/<원본>_<방향>/ 에 있고, 0 번이 게임의 시트에서 오려 준 그림입니다. 오린 자리는 src4/start/shift.json, 시작 그림을 만든 방법은 src4/cut.py 입니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/pixellab"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
CELL, ROWS = 256, {"south": 0, "east": 2, "north": 4}
# 인물/동작: (원본, 옮긴 만큼을 적은 이름, 방향, 쓸 장)
SHEETS = {
    # 활 연습. 0 활을 쥐고 섬, 1~4 들어 올려 화살을 얹음, 5~6 당김, 7~12 다 당기고 버팀, 13~14 놓음, 15~16 내림. 13 부터는 화살이 없습니다. 화살이 떠나는 자리는 칸의 (181, 75)
    "hero_bare/bow": ("hero_bow", "hero_bow", "east", range(17)),
    "hero_bare/pray": ("hero_pray", "hero_pray", "south", range(13)),       # 앉아서 두 손을 모음. 5 부터 모으고 있음
    "elf/pray": ("elf_pray", "elf_pray", "south", range(13)),               # 3 부터 모으고 있음
    "priest/pray": ("priest_rest", "priest_rest", "south", range(12, -1, -1)),      # 빈손으로 앉아 있다가(0~6) 두 손을 모음(10 부터). 원본은 손을 푸는 동작이라 거꾸로 씁니다
    "priest/letter": ("priest_letter", "priest_rest", "south", range(13)),  # 품에서 편지를 꺼내(1~3) 펴고(4~6) 읽음(7 부터)
    "priest/wipe": ("priest_wipe", "priest_rest", "south", [0, *range(2, 13)]),     # 소매로 눈을 문지르고(2~8) 웃음(10~11). 1 은 눈물이 안경처럼 보여 쓰지 않습니다
    "reed/knock": ("reed_knock", "reed_knock", "east", range(9)),           # 눈앞의 투구를 두 번 두드림. 닿는 장은 3 과 6
    "hero_bare/prone": ("hero_prone", "hero_prone", "north", range(9)),     # 엎드림. 3 부터 배를 깔고 있음
    "reed/prone": ("reed_prone", "reed_prone", "north", range(9)),
    "elf/prone": ("elf_prone", "elf_prone", "north", range(9)),
    "priest/prone": ("priest_prone", "priest_prone", "north", range(9)),    # 짐을 멘 채라 짐만 솟아 있음
}
SINK = {"hero_prone": [0, 14, 16, 14, 14, 14, 14, 14, 14], "reed_prone": [0, 0, 16, 21, 21, 21, 21, 21, 21]}      # 원본이 발의 자리보다 위에 누워 있어, 장마다 이만큼 내립니다. 그대로 두면 그림자 위에 떠 보입니다
WIPE = {("hero_bow", 13): (124, 0, 160, 216)}      # 원본의 장에서 지울 네모. 날아가는 화살은 게임이 그립니다


def page(name: str, way: str, i: int, shift: list[int]) -> np.ndarray:
    a = np.array(Image.open(ART / "raw" / f"{name}_{way}" / f"frame_{i:03d}.png").convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[a[..., 3] > 0, 3] = 255
    if (name, i) in WIPE:
        l, t, r, b = WIPE[name, i]
        a[t:b, l:r] = 0
    if name == "priest_wipe":      # 새파란 눈물을 옅게
        p = a.astype(int)
        blue = (p[..., 2] - p[..., 0] > 60) & (p[..., 1] - p[..., 0] > 30) & (a[..., 3] > 0)
        a[blue, :3] = (p[blue, :3] * 0.45 + np.array([236, 244, 250]) * 0.55).round()
    out = np.zeros((CELL, CELL, 4), np.uint8)
    ys, xs = np.where(a[..., 3] > 0)
    x, y = xs - shift[0], ys - shift[1] + (SINK[name][i] if name in SINK else 0)
    keep = (x >= 0) & (x < CELL) & (y >= 0) & (y < CELL)
    if (~keep).any():
        print(f"  {name} {i}: 칸을 넘음 {(~keep).sum()}점")
    out[y[keep], x[keep]] = a[ys[keep], xs[keep]]
    return out


def main() -> None:
    shifts = json.loads((ART / "src4/start/shift.json").read_text())
    for sheet in sys.argv[1:] or list(SHEETS):
        name, start, way, picks = SHEETS[sheet]
        row = ROWS[way]
        out = np.zeros(((row + 1) * CELL, len(picks) * CELL, 4), np.uint8)
        for k, i in enumerate(picks):
            out[row * CELL:, k * CELL:(k + 1) * CELL] = page(name, way, i, shifts[start])
        (OUT / sheet).parent.mkdir(parents=True, exist_ok=True)
        Image.fromarray(out).save(OUT / f"{sheet}.png", optimize=True)
        print(sheet, out.shape[1::-1], len(picks), "장")


if __name__ == "__main__":
    main()
