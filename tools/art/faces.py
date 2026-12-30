"""대화 창의 초상화를 게임에 넣습니다.

    uv run --no-project --with pillow --with numpy python tools/art/faces.py [그림 폴더] [모아 볼 그림.png]

기획자가 고른 일러스트입니다(2026-12-31: "도트스타일 말고 일반 일러스트 스타일로 부탁해."). 무엇을 골랐는지는 <라운드>/CHOSEN.md 에 있고, 그 폴더의 finish.py 가 표정까지 다듬어 final/ 에 둡니다.
<라운드>/final/<누구>_<표정>.png (1200x940, 투명한 바탕, 몸은 아래 끝까지) → game/assets/faces/<누구>_<표정>.webp. 쓰는 자리는 game/scripts/story/faces.gd 와 moods.gd 입니다.
화면에서는 480px 너비로 줄여 그리므로 밉맵을 켜서(.import) 넣습니다. 넣은 뒤에는 `godot --headless --path game --import` 를 돌립니다.

사람을 더하려면: final 에 그림 네 장 → WHO 에 한 줄 → faces.gd 의 HEAD 에 한 줄.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ART = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / "Documents/blacksmith-return-art"
FINAL = ART / "round-2026-12-31-portraits-illust/final"
OUT = ROOT / "game/assets/faces"
SIZE = (1200, 940)
MOODS = ["calm", "smile", "start", "grave"]      # 누구에게나 있는 넷: 평소, 웃음, 놀람, 진지함
WHO = {      # 누구: 그 사람에게만 더 있는 표정
    "hero": ["sad"], "reed": ["sad"], "elf": [], "priest": [], "chief": [], "smith": [], "smith_apron": [],
}
SWAY = 1500      # 표정이 바뀌면 볼과 턱의 선이 조금 움직입니다(150~300점). 그보다 훨씬 크게 다르면 몸까지 움직인 것입니다
# 처음 넣는 그림의 .import. 나머지 칸은 Godot 이 채웁니다
IMPORT = '[remap]\n\nimporter="texture"\n\n[params]\n\nmipmaps/generate=true\n'


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rows, bad, late, wanted = [], [], [], set()
    for who, more in WHO.items():
        base = Image.open(FINAL / f"{who}_calm.png").convert("RGBA")
        body = np.array(base)[..., 3] > 127
        if base.size != SIZE:
            sys.exit(f"{who}: 크기가 {SIZE[0]}x{SIZE[1]} 이 아닙니다({base.size[0]}x{base.size[1]})")
        if not body[-1].any():
            bad.append(f"{who}: 몸이 그림의 아래 끝까지 닿지 않아, 화면에서 떠 보입니다")
        row = []
        for mood in MOODS + more:
            at = FINAL / f"{who}_{mood}.png"
            one = Image.open(at).convert("RGBA") if at.exists() else base
            if not at.exists():
                late.append(f"{who}_{mood}")
            elif one.size != SIZE:
                sys.exit(f"{at.name}: 크기가 {SIZE[0]}x{SIZE[1]} 이 아닙니다({one.size[0]}x{one.size[1]})")
            elif (moved := int(((np.array(one)[..., 3] > 127) != body).sum())) > SWAY:
                bad.append(f"{at.name}: 몸의 윤곽이 평소의 그림과 {moved}점이나 달라, 표정이 바뀔 때 몸이 흔들립니다")
            to = OUT / f"{who}_{mood}.webp"
            one.save(to, quality=95, method=6)
            if not (note := to.with_name(to.name + ".import")).exists():
                note.write_text(IMPORT)
            wanted |= {to.name, note.name}
            row.append(one)
        rows.append(row)
        ys, xs = np.nonzero(body)
        print(f"{who:12} 표정 {len(row)}  몸이 놓인 자리 ({xs.min()}, {ys.min()})~({xs.max() + 1}, {ys.max() + 1})  {sum((OUT / f'{who}_{mood}.webp').stat().st_size for mood in MOODS + more) // 1024} KB")
    for old in OUT.iterdir():      # 이제 쓰지 않는 그림
        if old.name not in wanted:
            old.unlink()
    if len(sys.argv) > 2:
        wide, tall = SIZE[0] * 2 // 5, SIZE[1] * 2 // 5      # 1280x720 화면에서의 크기
        look = Image.new("RGB", ((wide + 8) * max(map(len, rows)), (tall + 8) * len(rows)), (92, 100, 86))
        for r, row in enumerate(rows):
            for c, one in enumerate(row):
                small = one.resize((wide, tall), Image.LANCZOS)
                look.paste(small, (c * (wide + 8), r * (tall + 8)), small)
        look.save(sys.argv[2])
    if late:
        print(f"아직 없는 표정(평소의 얼굴로 넣었습니다): {' '.join(late)}")
    if bad:
        sys.exit("\n".join(bad))


if __name__ == "__main__":
    main()
