"""맵을 넘어가는 장면을 찍은 뒤, 화면이 어두워진 장(dark1, dark2, ...)과 회색 한 가지뿐인 장(gray1, ...)을 찾아 그 장면의 기록에 적습니다.

    uv run --no-project --with pillow python tools/promo/marks.py <장면 폴더> <기록> [회색 장을 몇 장으로 늘릴지]

찍는 동안에는 시간이 멈춰 있어 회색 화면이 한 장만 찍힙니다. 실제로는 새 맵을 여는 동안(0.1~0.3초) 내내 보이므로, 그만큼 늘려 둡니다.
"""
import sys
from pathlib import Path

from PIL import Image

folder, log = Path(sys.argv[1]), Path(sys.argv[2])
hold = int(sys.argv[3]) if len(sys.argv) > 3 else 1
kinds, frames = [], sorted(folder.glob("*.png"))
for path in frames:
    low, high = Image.open(path).convert("L").resize((36, 64)).getextrema()
    kinds.append("dark" if high < 8 else "gray" if high - low <= 3 else "")
names, count, was = [], {"dark": 0, "gray": 0}, ""
out = folder.with_name(folder.name + "_held")
out.mkdir()
number = 0
for path, kind in zip(frames, kinds):
    if kind and kind != was and not (kind == "dark" and was == "gray"):      # 회색의 앞뒤로 이어진 어둠은 하나로 칩니다
        count[kind] += 1
        names.append(f"PROMO {kind}{count[kind]} {number}\n")
    was = kind or ""
    for _ in range(hold if kind == "gray" else 1):
        (out / f"f{number:08d}.png").hardlink_to(path)
        number += 1
for wav in folder.glob("*.wav"):
    (out / wav.name).hardlink_to(wav)
with log.open("a") as file:
    file.writelines(names)
print(folder.name, len(frames), "→", number, "".join(names).replace("\n", "  "))
