"""거미줄의 그림을 만듭니다: 바닥에 깔린 것(web_floor.png. 모양 셋)과 날아가며 펴지는 것(web_ball.png. 네 장).

    uv run --no-project --with pillow python -I tools/art/web_props.py [--look <그림>]

2px 도트입니다(절반 크기에서 1px 로 긋고 두 배로 키움). 빛깔은 감긴 사람의 그림(webbed.png)의 실과 같은 세 가지뿐입니다.
자리와 쓰임은 game/scripts/world/webs.gd 에 있습니다. 바닥의 것은 판정의 반지름(rules.gd 의 WEB.radius)에 맞춥니다.
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "game/assets/characters/spider"
SQUASH = 0.77
WHITE, GREY, DARK = (244, 247, 248, 255), (190, 202, 210, 255), (38, 34, 48, 150)
RADIUS = 54          # WEB.radius
FLOOR = (66, 52)     # 한 모양의 칸(절반 크기)
BALL = 40            # 날아가는 것의 한 장(절반 크기)


def bent(a, b, middle, much, steps=7):
    """a 에서 b 로 가며 middle 쪽으로 much 만큼 처지는 실의 점들."""
    c = ((a[0] + b[0]) / 2 + (middle[0] - (a[0] + b[0]) / 2) * much, (a[1] + b[1]) / 2 + (middle[1] - (a[1] + b[1]) / 2) * much)
    out = []
    for i in range(steps + 1):
        x = i / steps
        out.append(tuple(round((1 - x) ** 2 * a[k] + 2 * x * (1 - x) * c[k] + x * x * b[k]) for k in (0, 1)))
    return out


def floor(seed):
    """바닥에 눌어붙은 거미줄: 고르지 않은 살과, 사이사이에 처진 가로줄."""
    luck = random.Random(seed)
    page = Image.new("RGBA", FLOOR)
    pen = ImageDraw.Draw(page)
    mid = (FLOOR[0] / 2 + luck.uniform(-2, 2), FLOOR[1] / 2 + luck.uniform(-1.5, 1.5))
    count = luck.choice([9, 10, 11])
    far = RADIUS / 2 * 1.08
    spokes = []
    for i in range(count):
        turn = math.tau * (i + luck.uniform(-0.24, 0.24)) / count
        reach = far * luck.uniform(0.84, 1.04)
        spokes.append((turn, reach))

    def at(i, part):
        turn, reach = spokes[i % count]
        return mid[0] + math.cos(turn) * reach * part, mid[1] + math.sin(turn) * reach * part * SQUASH

    lines = []
    for part in (0.24, 0.45, 0.66, 0.87):
        for i in range(count):
            if luck.random() < 0.08:      # 군데군데 끊어져 있습니다
                continue
            wobble = luck.uniform(-0.04, 0.04)
            lines.append((bent(at(i, part + wobble), at(i + 1, part - wobble), mid, 0.24), GREY if part < 0.4 else WHITE))
    for i in range(count):
        lines.append(([tuple(map(round, mid)), tuple(map(round, at(i, 1.0)))], WHITE))
    for points, _ in lines:      # 땅에 닿은 그늘을 먼저 깔아, 밝은 풀밭에서도 보이게 합니다
        pen.line([(x, y + 1) for x, y in points], fill=DARK)
    for points, color in lines:
        pen.line(points, fill=color)
    for i in range(count):      # 땅에 붙은 끝의 뭉치
        x, y = map(round, at(i, 1.0))
        pen.rectangle([x - 1, y, x, y + 1], fill=WHITE)
    pen.ellipse([mid[0] - 2, mid[1] - 1, mid[0] + 2, mid[1] + 1], fill=WHITE)
    return page


def ball(stage):
    """날아가는 거미줄. 뭉친 채 떠나(0) 그물처럼 펴집니다(3). 오른쪽으로 날아가는 모습입니다."""
    luck = random.Random(40 + stage)
    page = Image.new("RGBA", (BALL, BALL))
    pen = ImageDraw.Draw(page)
    mid = (BALL / 2 + [0, 0, 1, 2][stage], BALL / 2)
    wide, deep = [(4, 5), (8, 7), (13, 9), (18, 10)][stage]
    count = [8, 9, 10, 11][stage]
    rim = []
    for i in range(count):
        turn = math.tau * (i + luck.uniform(-0.2, 0.2)) / count
        rim.append((mid[0] + math.cos(turn) * deep * luck.uniform(0.85, 1.1), mid[1] + math.sin(turn) * wide * luck.uniform(0.85, 1.08)))
    lines = []
    for part in ([1.0] if stage == 0 else [0.5, 1.0] if stage < 3 else [0.38, 0.7, 1.0]):
        spots = [(mid[0] + (x - mid[0]) * part, mid[1] + (y - mid[1]) * part) for x, y in rim]
        for i in range(count):
            lines.append((bent(spots[i], spots[(i + 1) % count], mid, 0.18), WHITE if part == 1.0 else GREY))
    for x, y in rim:
        lines.append(([tuple(map(round, mid)), (round(x), round(y))], WHITE))
    for points, _ in lines:
        pen.line([(x, y + 1) for x, y in points], fill=DARK)
    for points, color in lines:
        pen.line(points, fill=color)
    heart = [4, 4, 3, 3][stage]
    pen.ellipse([mid[0] - heart, mid[1] - heart, mid[0] + heart, mid[1] + heart], fill=WHITE, outline=GREY)
    return page


def strip(pages):
    wide, tall = pages[0].size
    out = Image.new("RGBA", (wide * len(pages), tall))
    for i, page in enumerate(pages):
        out.paste(page, (i * wide, 0))
    return out.resize((out.width * 2, out.height * 2), Image.NEAREST)


def main():
    made = {"web_floor": strip([floor(seed) for seed in (3, 8, 21)]), "web_ball": strip([ball(i) for i in range(4)])}
    for name, image in made.items():
        image.save(OUT / f"{name}.png")
        print(name, image.size)
    if "--look" in sys.argv:
        page = Image.new("RGB", (900, 560), (96, 78, 60))
        ImageDraw.Draw(page).rectangle([450, 0, 900, 560], fill=(120, 150, 90))
        y = 10
        for image in made.values():
            for x in (10, 460):
                page.paste(image, (x, y), image)
            y += image.height + 30
        page.save(sys.argv[sys.argv.index("--look") + 1])


if __name__ == "__main__":
    main()
