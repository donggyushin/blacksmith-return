"""대화 창의 초상화를 게임에 넣습니다.

    uv run --no-project --with pillow --with numpy python tools/art/faces.py [그림 폴더] [모아 볼 그림.png]

초상화는 새로 그린 그림이 아니라, 기획자가 고른 인물 시안의 윗몸을 그대로 오린 것입니다(기획자, 2026-12-31: 새로 그린 것보다 "훨씬 나은데?"). 게임에서 네 배로 키워 씁니다.
표정은 같은 그림의 머리를 PixelLab(edit_image_pixen)으로 바꾼 장에서 얼굴만 옮겨 붙입니다. 그래서 표정이 바뀌어도 머리와 옷은 한 점도 움직이지 않습니다.
→ game/assets/faces/<누구>_<표정>.png (120x94, 도트 하나가 1px). 쓰는 자리는 game/scripts/story/faces.gd 와 moods.gd 입니다.

사람을 더하려면: CHOSEN 에 한 줄 → 이 도구를 돌려 <라운드>/v2/heads/<누구>.png 를 얻음 → 그 머리로 표정을 뽑아 <라운드>/v2/pixen/ 에 둠 → FACE 에 한 줄. 뽑은 방법은 그 폴더의 NOTES.md 에 있습니다.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ART = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / "Documents/blacksmith-return-art"
ROUND = ART / "round-2026-12-30-portraits/v2"
SHEETS = ROOT / "game/assets/characters"
OUT = ROOT / "game/assets/faces"
SIZE = (120, 94)
HEAD = 64      # 표정을 바꾸는 머리 그림의 크기. 바탕의 맨 위에서, 머리의 가운데(MID)를 중심으로 오립니다
MID = {"hero": 48}      # 주인공은 화면의 왼쪽에 서므로 머리가 왼쪽으로, 나머지는 오른쪽으로 치우쳐 있습니다
RIGHT = 72

# 누구: (고른 그림, 뒤집을지, 바탕의 왼쪽 위에 오는 자리). 모두 화면의 가운데 쪽을 봅니다. 앞치마를 두른 대장장이는 시안이 없어 게임의 그림(남쪽을 보고 선 첫 칸)을 씁니다
CHOSEN = {
    "hero": (ART / "round-2026-12-22-proportions/codex3/E2.png", False, (-10, 0)),
    "reed": (ART / "round-2026-12-24-companion/codex2/R4_straight.png", True, (-22, 9)),
    "elf": (ART / "round-2026-12-28-journey/codex/elf7_a.png", False, (-42, -3)),
    "priest": (ART / "round-2026-12-28-journey/codex/priest1.png", False, (-30, -2)),
    "chief": (ART / "round-2026-12-26-chief-flail/codex2/F1_final.png", False, (139, 56)),
    "smith": (ART / "round-2026-12-29-village/codex/smith4.png", False, (-19, -2)),
    "smith_apron": (SHEETS / "smith_apron/idle.png", False, (58, 25)),
}
# 누구: (얼굴의 자리. 머리 그림 안의 다각형, 표정 → 쓸 장). 빈 글자는 고른 그림의 얼굴 그대로입니다
FACE = {
    "hero": ([(24, 20), (50, 20), (51, 40), (44, 46), (33, 45), (27, 40), (16, 38), (16, 24)],
             {"calm": "calm2", "smile": "smile2", "start": "start", "grave": "", "sad": "sad2"}),
    "reed": ([(12, 20), (34, 20), (38, 30), (38, 42), (30, 47), (20, 46), (12, 38)],
             {"calm": "", "smile": "smile", "start": "start3", "grave": "grave", "sad": "sad"}),
    "elf": ([(20, 12), (42, 12), (45, 30), (38, 40), (24, 40), (18, 30)],
            {"calm": "", "smile": "smile", "start": "start", "grave": "grave2"}),
    "priest": ([(22, 16), (48, 16), (50, 34), (42, 41), (28, 41), (20, 34)],
               {"calm": "", "smile": "smile", "start": "start", "grave": "grave"}),
    "chief": ([(17, 14), (42, 14), (43, 36), (36, 45), (20, 45), (17, 36)],
              {"calm": "", "smile": "smile2", "start": "start2", "grave": "grave"}),
    "smith": ([(18, 14), (48, 14), (48, 40), (40, 54), (24, 54), (18, 40)],
              {"calm": "", "smile": "smile", "start": "start2", "grave": "grave"}),
    "smith_apron": ([(16, 20), (46, 20), (46, 40), (40, 50), (24, 50), (16, 40)],
                    {"calm": "", "smile": "smile", "start": "start3", "grave": "grave"}),
}
SAME = 14      # 뽑은 장은 얼굴 밖에서도 빛깔이 조금씩 흔들립니다. 이만큼 안쪽의 차이는 바뀐 것으로 치지 않습니다
DARK = (20, 13, 18)


def bust(who: str) -> np.ndarray:
    way, flip, at = CHOSEN[who]
    picture = Image.open(way).convert("RGBA")
    if way.is_relative_to(SHEETS):
        picture = picture.crop((0, 0, 256, 256))
    if flip:
        picture = picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    base = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    base.paste(picture, (-at[0], -at[1]))
    a = np.array(base)
    a[a[..., 3] < 128] = 0
    a[a[..., 3] > 0, 3] = 255
    return {"hero": unarm_hero, "chief": unarm_chief}.get(who, lambda same: same)(a)


def unarm_hero(a: np.ndarray) -> np.ndarray:
    """허리에 찬 칼의 자루를 지우고, 그 뒤에 가려 있던 팔을 잇습니다. 칼을 빼앗기고 맨손으로 다니는 동안에도 같은 초상화를 쓰기 때문입니다."""
    a = a.copy()
    a[62:78, 73:80] = 0
    a[65:78, 72] = 0
    edge, warm, skin, pale, shade = DARK, (232, 104, 72), (255, 159, 102), (255, 203, 136), (184, 96, 56)
    # 줄마다 살갗이 놓이는 칸 [왼쪽, 오른쪽]. 소매 밑에서 손목까지 조금씩 바깥으로 갑니다
    for y, (left, right) in {68: (65, 70), 69: (65, 70), 70: (66, 70), 71: (66, 71), 72: (67, 71), 73: (67, 71), 74: (68, 72), 75: (68, 72), 76: (69, 72), 77: (69, 73)}.items():
        a[y, 64:left] = (*edge, 255)
        a[y, left:right + 1] = (*pale, 255)
        a[y, left] = (*warm, 255)
        a[y, left + 1] = (*skin, 255)
        if y >= 73:
            a[y, right] = (*shade, 255)
        a[y, right + 1] = (*edge, 255)
        a[y, right + 2:80] = 0
    for y, x0, x1 in ((78, 64, 70), (79, 64, 70), (80, 64, 70), (81, 64, 70), (82, 64, 69), (83, 64, 69)):      # 허리띠에 걸린 고리
        a[y, x0:x1] = (*DARK, 255)
    return a


def unarm_chief(a: np.ndarray) -> np.ndarray:
    """허리에 찬, 빼앗은 칼의 자루를 갑옷 사이의 어둠으로 덮습니다. 처음 만났을 때는 아직 빼앗기 전이기 때문입니다."""
    a = a.copy()
    part = a[79:94, 97:111]
    r, b = part[..., 0].astype(int), part[..., 2].astype(int)
    part[(r > 60) & ((r > b * 1.5) | (r > 200)), :3] = DARK      # 금빛 자루와 그 끝의 흰 점
    return a


def made(who: str, mood: str) -> np.ndarray:
    a = bust(who)
    corners, use = FACE[who]
    if use[mood]:
        x = MID.get(who, RIGHT) - HEAD // 2
        head = a[:HEAD, x:x + HEAD]
        new = np.array(Image.open(ROUND / f"pixen/{who}_{use[mood]}.png").convert("RGBA"))
        inside = Image.new("L", (HEAD, HEAD), 0)
        ImageDraw.Draw(inside).polygon(corners, fill=255)
        other = np.abs(head.astype(int) - new).max(-1) > SAME
        on = (np.array(inside) > 0) & other & (head[..., 3] > 0) & (new[..., 3] > 127)
        head[on, :3] = new[on, :3]
    return a


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    (ROUND / "heads").mkdir(parents=True, exist_ok=True)
    rows, bad = [], []
    for who in CHOSEN:
        a = bust(who)
        x = MID.get(who, RIGHT) - HEAD // 2
        Image.fromarray(a[:HEAD, x:x + HEAD]).save(ROUND / f"heads/{who}.png")
        if who not in FACE:
            continue
        if any(way and not (ROUND / f"pixen/{who}_{way}.png").exists() for way in FACE[who][1].values()):
            bad.append(f"{who}: 표정의 그림이 모자랍니다")
            continue
        faces = [made(who, mood) for mood in FACE[who][1]]
        if any((one[..., 3] != a[..., 3]).any() for one in faces):
            bad.append(f"{who}: 표정마다 테두리가 다릅니다")
        for mood, one in zip(FACE[who][1], faces):
            Image.fromarray(one).save(OUT / f"{who}_{mood}.png", optimize=True)
        rows.append(faces)
        ys, xs = np.nonzero(a[..., 3])
        print(f"{who:12} 표정 {len(faces)}  몸이 놓인 자리 ({xs.min()}, {ys.min()})~({xs.max() + 1}, {ys.max() + 1})")
    if len(sys.argv) > 2 and rows:
        big = 4
        look = Image.new("RGB", ((SIZE[0] * big + 8) * max(map(len, rows)), (SIZE[1] * big + 8) * len(rows)), (92, 100, 86))
        for r, faces in enumerate(rows):
            for c, one in enumerate(faces):
                whole = Image.fromarray(one).resize((SIZE[0] * big, SIZE[1] * big), 0)
                look.paste(whole, (c * (SIZE[0] * big + 8), r * (SIZE[1] * big + 8)), whole)
        look.save(sys.argv[2])
    if bad:
        sys.exit("\n".join(bad))


if __name__ == "__main__":
    main()
