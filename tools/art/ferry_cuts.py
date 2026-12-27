"""하늘 나룻배의 임시 소품입니다. 진짜 그림(그림 폴더의 round-2026-12-28-journey/BRIEF_FERRY.md 의 1~5번)이 들어오기 전까지, 시안과 목표 그림에서 오려 씁니다.
이름과 크기가 부탁한 그림과 같으므로, 진짜 그림이 오면 assets/ferry/ 의 파일을 바꾸고 scripts/world/skyboat.gd 의 자리만 맞춥니다.

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/ferry_cuts.py <시안 폴더(round-2026-12-28-journey/codex)> game/assets/ferry
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])


def poly(size, points):
    im = Image.new("1", size)
    ImageDraw.Draw(im).polygon([tuple(p) for p in points], fill=1)
    return np.array(im)


def save(name, rgba, size=None):
    """size 를 주면 그 크기로 키우고, 흐려진 가장자리는 또렷하게 자릅니다."""
    im = Image.fromarray(rgba.astype(np.uint8), "RGBA") if isinstance(rgba, np.ndarray) else rgba
    if size:
        a = np.array(im.resize(size, Image.LANCZOS))
        a[..., 3] = np.where(a[..., 3] > 120, 255, 0)
        im = Image.fromarray(a, "RGBA")
    OUT.mkdir(exist_ok=True)
    im.save(OUT / f"{name}.png")
    return im


def cut_boat(view):
    """목표 그림의 배를 오려 뒤(안쪽)와 앞(뱃전과 배 밑)으로 나눕니다. 그 사이에 사람이 앉습니다.
    등불은 뒤쪽 난간에 있으면 앉은 사람에게 가려지므로, 지우고 앞쪽 뱃전에 따로 답니다."""
    im = np.array(view)[215:390, 500:870].astype(int)
    h, w = im.shape[:2]
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    sky = (b >= r) & ((r * 3 + g * 6 + b) / 10 > 52)
    sky &= ~poly((w, h), [(26, 104), (66, 114), (262, 114), (296, 116), (262, 138), (210, 151), (163, 157), (110, 152), (66, 140), (40, 126)])      # 배 밑의 푸른 무늬
    part, _ = ndimage.label(sky)
    edge = set(part[0]) | set(part[-1]) | set(part[:, 0]) | set(part[:, -1])
    gone = np.isin(part, [i for i in edge if i]) & sky
    gone[:44] |= sky[:44]                             # 난간 사이로 보이는 하늘
    solid, count = ndimage.label(~gone)
    gone |= solid != 1 + np.argmax(ndimage.sum(~gone, solid, range(1, count + 1)))      # 배 밑에 흩날리던 반짝임
    rgba = np.dstack([im, np.where(gone, 0, 255)])
    lamps = [rgba[12:55, x:x + 26].copy() for x in (78, 149, 221)]
    for x in (78, 149, 221):                          # 뒤쪽 난간의 등불을 옆의 난간으로 덮습니다
        for i in range(26):
            rgba[10:56, x + i] = rgba[10:56, x + 26 + i % 17]
    front = poly((w, h), [(10, 70), (31, 70), (33, 84), (60, 98), (67, 111), (256, 111), (270, 98), (286, 80), (300, 64), (290, 46), (304, 30), (369, 26), (369, 174), (0, 174), (0, 74)])
    near = rgba.copy()
    near[..., 3] = np.where(front, rgba[..., 3], 0)
    save("boat", rgba, BOAT)
    save("boat_front", near, BOAT)
    lamp = lamps[1]
    lamp[..., 3] = 255 * poly((26, 43), [(8, 2), (15, 2), (19, 6), (19, 15), (20, 18), (23, 24), (23, 32), (20, 37), (15, 40), (8, 40), (4, 37), (1, 32), (1, 24), (4, 18), (5, 15), (5, 5)])
    save("lamp_off", lamp, LAMP)
    lit = lamp.astype(float)
    bright = lit[..., :3].mean(2, keepdims=True) / 255
    glass = (bright > 0.18) & (np.arange(43)[:, None, None] > 17)      # 유리알 안쪽만 환해지고 검은 살은 남습니다
    lit[..., :3] = np.where(glass, np.clip(np.array([255, 214, 96]) * 0.92 + np.array([60, 90, 150]) * bright, 0, 255), np.clip(lit[..., :3] * 1.1, 0, 255))
    save("lamp_on", lit, LAMP)


def cut_pots():
    """처음 시안의 오크가 등에 진 솥을 떼어 냅니다. 몸의 윗선은 6배로 키워 보며 짚은 것입니다."""
    family = Image.open(ART / "orc1.png").convert("RGBA")
    part, _ = ndimage.label(np.array(family)[..., 3].any(0))
    xs = np.where(part == 1)[0]
    dad = family.crop((xs[0], 0, xs[-1] + 1, family.height))
    dad = dad.crop(dad.getbbox())
    body = np.array(dad).astype(int)
    line = [(0, 257), (0, 150), (4, 128), (8, 118), (15, 109), (25, 98), (34, 92), (38, 79), (50, 77), (56, 79), (57, 75), (52, 65), (64, 67), (62, 55), (65, 47), (78, 41), (84, 40),
            (100, 49), (108, 55), (106, 66), (116, 64), (112, 77), (118, 77), (128, 78), (134, 92), (142, 98), (151, 108), (159, 119), (163, 132), (163, 257)]
    mine = poly(dad.size, line)
    pot = Image.new("RGBA", (150, 122))
    draw = ImageDraw.Draw(pot)
    draw.polygon([(24, 28), (126, 28), (141, 62), (143, 80), (134, 102), (116, 117), (34, 117), (16, 102), (7, 80), (9, 62)], fill=(76, 66, 78, 255), outline=(24, 18, 26, 255))
    grain = np.array(pot)
    dots = np.random.default_rng(3).integers(-7, 8, (61, 75)).repeat(2, 0).repeat(2, 1)
    shade = np.clip(1.25 - np.abs(np.linspace(-1, 1, 150)) ** 2 * 0.55, 0, 2)[None, :, None]
    inside = (grain[..., 3] > 0) & (grain[..., 0] > 40)
    grain[inside, :3] = np.clip(grain[..., :3] * shade + dots[..., None], 0, 255)[inside]
    top = body[:92, 7:157].copy()                     # 뚜껑과 손잡이, 테두리는 시안의 것
    rope = (top[..., 0] - top[..., 2] > 46)
    keep = (top[..., 3] > 0) & ~mine[:92, 7:157] & ~rope
    grain[:92][keep] = top[keep]
    pot = Image.fromarray(grain, "RGBA")
    save("cauldron", pot, CAULDRON)
    stew = pot.copy()                                 # 뚜껑을 연 냄비
    a = np.array(stew)
    a[:27, :, 3] = 0
    stew = Image.fromarray(a, "RGBA")
    draw = ImageDraw.Draw(stew)
    draw.ellipse((13, 14, 137, 44), fill=(58, 48, 60, 255), outline=(24, 18, 26, 255), width=2)
    draw.ellipse((22, 19, 128, 41), fill=(172, 98, 44, 255), outline=(96, 50, 26, 255), width=2)
    for x, y, r, color in ((44, 30, 6, (226, 150, 62)), (70, 25, 5, (238, 196, 110)), (92, 33, 7, (206, 70, 44)), (110, 27, 4, (120, 164, 70)), (60, 35, 4, (120, 164, 70)), (80, 29, 4, (226, 150, 62))):
        draw.ellipse((x - r, y - r * 0.6, x + r, y + r * 0.6), fill=color + (255,))
    save("cauldron_open", stew, CAULDRON)
    save("slime", Image.open(ART / "slime1.png").convert("RGBA"))


def cut_things(view):
    post = np.array(view)[300:374, 457:490].astype(int)
    r, g, b = post[..., 0], post[..., 1], post[..., 2]
    sky = (b >= r) & ((r * 3 + g * 6 + b) / 10 > 60)
    keep = poly((33, 74), [(4, 6), (10, 2), (24, 2), (29, 8), (29, 24), (32, 27), (32, 40), (29, 44), (29, 68), (24, 72), (9, 72), (4, 68), (4, 44), (1, 40), (1, 27), (4, 24)])
    save("post_chain", np.dstack([post, np.where(keep & ~sky, 255, 0)]), POST)
    bowl = Image.new("RGBA", (34, 20))
    d = ImageDraw.Draw(bowl)
    d.pieslice((1, -14, 32, 18), 0, 180, fill=(168, 112, 62, 255), outline=(60, 36, 24, 255), width=2)
    d.rectangle((0, 1, 33, 5), fill=(208, 154, 96, 255), outline=(60, 36, 24, 255))
    save("bowl", bowl)


def cut_deck(view):
    """목표 그림의 나무 선착장에서 판자 석 장을 떼어 늘려 깝니다. 나뭇결은 길게 늘여도 어색하지 않습니다. 앞쪽(남쪽) 가장자리에는 들보가 있습니다."""
    a, rng = np.array(view), np.random.default_rng(5)
    tall = DECK[1] - 24
    planks = []
    for x in (406, 421, 437):                         # 판자의 왼쪽 끝(아랫줄). 비스듬한 것을 곧게 세웁니다
        one = np.stack([a[y, x + round((330 - y) * 0.075):][:15] for y in range(284, 328)])
        planks.append(np.array(Image.fromarray(one).resize((15, tall), Image.NEAREST)))
    strip = []
    while sum(p.shape[1] for p in strip) < DECK[0]:
        plank = planks[rng.integers(3)][::rng.choice([-1, 1])].astype(float) * rng.uniform(0.88, 1.06)
        strip += [plank, np.full((tall, 2, 3), (46, 28, 26), float)]
    deck = np.concatenate(strip, 1)[:, :DECK[0]]
    deck[:3] = (70, 44, 36)
    front = np.concatenate([a[333:357, 408:440]] * 14, 1)[:, :DECK[0]].astype(float)
    deck = np.clip(np.concatenate([deck, front]), 0, 255)
    save("deck", np.dstack([deck, np.full(deck.shape[:2], 255)]))


def draw_chalk():
    """성직자가 땅에 그은 금. 우리와 오크의 자리를 가릅니다."""
    chalk = Image.new("L", CHALK[-1])
    ImageDraw.Draw(chalk).line(CHALK[:-1], fill=255, width=5, joint="curve")
    w, h = chalk.size
    dust = (np.array(chalk) > 0) & (np.random.default_rng(11).random((h // 2 + 1, w // 2 + 1)).repeat(2, 0).repeat(2, 1)[:h, :w] > 0.16)
    save("chalk", np.dstack([np.full((h, w), 244), np.full((h, w), 240), np.full((h, w), 226), dust * 255]))


# 부탁한 그림의 크기
BOAT, LAMP, DECK, POST, CAULDRON = (640, 300), (40, 64), (440, 200), (50, 112), (180, 146)
CHALK = [(4, 8), (150, 34), (330, 60), (500, 40), (504, 70)]      # 금이 꺾이는 점들과 그림의 크기

if __name__ == "__main__":
    target = Image.open(ART / "view3_ferry.png").convert("RGB")
    cut_boat(target)
    cut_pots()
    cut_things(target)
    cut_deck(target)
    draw_chalk()
    print("오렸습니다", sorted(p.stem for p in OUT.glob("*.png")))
