"""대화 창의 초상화를 게임에 넣습니다.

    uv run --no-project --with pillow --with numpy python tools/art/faces.py [초상화 라운드의 폴더] [모아 볼 그림.png]

<폴더>/codex/faces/<누구>_<표정>.png → game/assets/faces/<누구>_<표정>.png (240x232, 도트 하나가 1px). 쓰는 자리는 game/scripts/story/faces.gd 와 moods.gd 입니다.
그림의 규칙은 <폴더>/RULES.md 에 있고, 넣으면서 그 규칙을 지켰는지 봅니다: 크기, 반투명한 점이 없음, 한 사람의 그림이 얼굴 말고는 모두 똑같음(표정이 바뀔 때 머리와 옷이 떨리지 않게), 예순네 빛깔 안쪽.
게임에서 얼굴이 차지하는 자리도 여기서 재어 적어 줍니다. 둥근 초상화(faces.gd 의 HEAD)에 씁니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ART = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / "Documents/blacksmith-return-art/round-2026-12-30-portraits"
OUT = ROOT / "game/assets/faces"
SIZE = (240, 232)
MOODS = ["calm", "smile", "start", "grave"]
MORE = {"hero": ["sad"], "reed": ["sad"]}      # 그 사람에게만 더 있는 표정(faces.gd 의 MORE 와 같음)
WHO = ["hero", "reed", "elf", "priest", "chief", "smith", "smith_apron"]
COLORS = 64

# 에일라의 눈은 평소에만 초록이고 다른 표정에서는 갈색으로 그려져 있습니다. 평소의 초록으로 맞춥니다: 표정 → 눈동자의 네모들(x0, y0, x1, y1)
IRIS = {"start": [(79, 77, 89, 94), (107, 76, 119, 95)], "grave": [(78, 85, 89, 95), (107, 85, 119, 96)]}
GREENS = np.array([(20, 44, 24), (35, 64, 29), (56, 90, 36), (80, 125, 45), (125, 166, 55)])
# 왼쪽 어깨의 망토가 살빛이라 어깨가 드러난 것처럼 보입니다. 망토의 밝은 빛깔로 바꿉니다
BARE = (226, 159, 122)
CLOTH = (186, 163, 98)
SHOULDER = (16, 150, 62, 232)


def light(rgb: np.ndarray) -> np.ndarray:
    return rgb @ np.array([0.299, 0.587, 0.114])


def touch(who: str, mood: str, a: np.ndarray) -> np.ndarray:
    if who != "elf":
        return a
    a = a.copy()
    x0, y0, x1, y1 = SHOULDER
    part = a[y0:y1, x0:x1]
    part[(part[..., :3] == BARE).all(-1), :3] = CLOTH
    for x0, y0, x1, y1 in IRIS.get(mood, []):
        part = a[y0:y1, x0:x1]
        rgb = part[..., :3].astype(int)
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        brown = (r >= g) & (g > b + 6) & (r < 175) & (r - g < 40) & (light(rgb) > 28)
        near = np.abs(light(rgb)[..., None] - light(GREENS)).argmin(-1)
        part[brown, :3] = GREENS[near][brown]
    return a


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rows, bad = [], []
    for who in WHO:
        moods = MOODS + MORE.get(who, [])
        ways = [ART / "codex/faces" / f"{who}_{mood}.png" for mood in moods]
        if not all(way.exists() for way in ways):
            bad.append(f"{who}: 그림이 모자랍니다")
            continue
        raw = [np.array(Image.open(way).convert("RGBA")) for way in ways]
        faces = [touch(who, mood, a) for mood, a in zip(moods, raw)]
        calm = faces[0]
        if any(a.shape[1::-1] != SIZE for a in faces):
            bad.append(f"{who}: 크기가 {SIZE} 가 아닙니다")
            continue
        if any(((a[..., 3] > 0) & (a[..., 3] < 255)).any() for a in faces):
            bad.append(f"{who}: 반투명한 점이 있습니다")
        if any((a[..., 3] != calm[..., 3]).any() for a in faces):
            bad.append(f"{who}: 표정마다 테두리가 다릅니다")
        many = len({tuple(c) for a in faces for c in np.unique(a[a[..., 3] > 0][:, :3], axis=0)})
        if many > COLORS:
            bad.append(f"{who}: 빛깔이 {many}개입니다")
        moved = np.any([(a != calm).any(-1) for a in faces[1:]], axis=0)
        ys, xs = np.nonzero(moved)
        x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        if (x1 - x0) > 80 or (y1 - y0) > 80:
            bad.append(f"{who}: 얼굴 밖도 바뀝니다 ({x0}, {y0})~({x1}, {y1})")
        for mood, a in zip(moods, faces):
            Image.fromarray(a).save(OUT / f"{who}_{mood}.png", optimize=True)
        rows.append(faces)
        print(f"{who:12} 빛깔 {many:2}  표정이 바뀌는 자리 ({x0}, {y0})~({x1}, {y1})  그 가운데 [{(x0 + x1) / 2 / SIZE[0]:.2f}, {(y0 + y1) / 2 / SIZE[0]:.2f}]")
    if len(sys.argv) > 2 and rows:
        look = Image.new("RGB", (SIZE[0] * max(map(len, rows)) * 2, SIZE[1] * len(rows) * 2), (92, 100, 86))
        for r, faces in enumerate(rows):
            for c, a in enumerate(faces):
                big = Image.fromarray(a).resize((SIZE[0] * 2, SIZE[1] * 2), 0)
                look.paste(big, (c * SIZE[0] * 2, r * SIZE[1] * 2), big)
        look.save(sys.argv[2])
    if bad:
        sys.exit("\n".join(bad))


if __name__ == "__main__":
    main()
