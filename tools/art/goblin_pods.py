"""거미줄에 감겨 매달린 고블린과 감자 자루.  uv run --no-project --with pillow --with numpy python tools/art/goblin_pods.py game/assets

새로 뽑은 그림이 아닙니다. 게임에 있는 고치(props/cocoon_a, cocoon_b)의 틈에 새총 고블린의 머리(characters/goblin_sling)를 끼우고, 감자 자루(props/sack_potato)에 고치의 실을 감은 것입니다.
pod_a.png, pod_b.png 는 넉 장이 나란히 있습니다: 겁먹은 눈으로 왼쪽을 봄, 오른쪽을 봄, 귀를 세우고 버둥거림, 빈 고치(cocoon_open). sack_webbed.png 는 실에 매달린 자루 한 장입니다.
그림의 맨 위가 실의 끝이고, 거기서 가지까지의 실은 게임이 그립니다. 매달린 높이(props.json 의 foot)도 여기서 적습니다. 칼이 닿는 줄 알 만큼 낮게, 밑이 땅에서 LOW 만큼 떨어져 있습니다.
매다는 것은 게임의 scripts/world/grove.gd 입니다. 고치나 고블린의 시트, props.json 을 다시 만들면 이것도 다시 돌립니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

GAME = Path(sys.argv[1])
CELL = 208                   # goblin_sling 의 한 칸
LOW = {"pod_a": 58, "pod_b": 50, "sack_webbed": 96}      # 매달린 것의 밑에서 땅까지
BLACK, WHITE = (10, 8, 12, 255), (250, 250, 244, 255)
HOLE, RIM, SHADE = (40, 26, 34, 255), (62, 42, 50, 255), (112, 78, 88, 255)
# 머리만 오려 내는 자리: 동작, 머리카락 끝에서 귀가 끝나는 줄, 입을 감을 줄, 얼굴의 가운데(칸 안의 x), 거기서 왼쪽과 오른쪽으로 귀가 뻗는 폭
HEADS = {"calm": ("idle", 23, 23, 108, 42, 38), "yell": ("hurt", 41, 41, 103, 24, 22)}


def picture(name):
    return np.array(Image.open(GAME / f"{name}.png").convert("RGBA"))


def head(kind):
    """앞을 보는 머리와, 그 안에서 얼굴의 가운데."""
    motion, ears, gag, middle, left, right = HEADS[kind]
    a = picture(f"characters/goblin_sling/{motion}")[:CELL, :CELL]
    a[..., 3] = np.where(a[..., 3] > 128, 255, 0)
    top = int(np.where((a[..., 3] > 0).any(1))[0][0])
    a = a[top:top + max(ears, gag) + 6].copy()
    keep = np.zeros(a.shape[:2], bool)
    keep[:ears, middle - left:middle + right] = True
    keep[:, middle - 11:middle + 11] = True
    a[~keep] = 0
    return a[:, middle - 45:middle + 45], 45, gag


def eyes(a, spots, look):
    """겁먹은 흰 눈. spots 는 눈마다의 왼쪽 위이고 look 은 눈동자가 쏠린 쪽입니다."""
    for x, y in spots:
        a[y:y + 7, x + 1:x + 5] = BLACK
        a[y + 1:y + 6, x:x + 6] = BLACK
        a[y + 1:y + 6, x + 1:x + 5] = WHITE
        a[y + 3:y + 5, x + 1 + look:x + 3 + look] = BLACK


def pod(name, kind, at, look=0, flip=False):
    """고치 name 에 머리를 끼웁니다. at 은 얼굴의 가운데와, 입을 감은 실의 윗변입니다. 그 줄부터 아래는 고치 그대로입니다."""
    web = picture(f"props/{name}")
    a, middle, gag = head(kind)
    if kind == "calm":
        eyes(a, [(middle - 8, 15), (middle + 1, 15)], look)
    if flip:
        a = a[:, ::-1]
        middle = a.shape[1] - 1 - middle
    yy, xx = np.mgrid[:web.shape[0], :web.shape[1]]
    inside = web[..., 3] > 0
    face = ((xx - at[0]) / 16.0) ** 2 + ((yy - (at[1] - 6)) / (17.0 if kind == "calm" else 21.0)) ** 2
    out = web.copy()
    out[(face < 1.0) & inside] = RIM
    out[(face < 0.8) & inside] = HOLE
    im, one = Image.fromarray(out), Image.fromarray(a)
    im.paste(one, (at[0] - middle, at[1] - gag), one)
    out = np.array(im)
    line = at[1] - 0.10 * (xx - at[0]) + 1.6 * np.sin((xx - at[0]) * 0.42)      # 실의 윗변은 곧지 않습니다
    out[yy >= line] = web[yy >= line]
    out[(yy >= line - 1.2) & (yy < line) & (np.abs(xx - at[0]) < 34) & (out != web).any(-1) & inside] = SHADE
    return out


def strip(name, calm, yell, flip):
    """넉 장. 실의 끝이 모두 칸의 맨 위 가운데에 옵니다."""
    empty = picture("props/cocoon_open")
    frames = [(pod(name, "calm", calm, 0, flip), calm[0]), (pod(name, "calm", calm, 2, flip), calm[0]), (pod(name, "yell", yell, 0, flip), yell[0]), (empty, 50)]
    tall, wide = max(one.shape[0] for one, _ in frames), 2 * max(max(x, one.shape[1] - x) for one, x in frames)
    out = np.zeros((tall, wide * len(frames), 4), np.uint8)
    for k, (one, x) in enumerate(frames):
        left = k * wide + wide // 2 - x
        out[:one.shape[0], left:left + one.shape[1]] = one
    return out


def sack():
    """실에 매달린 자루. 실은 고치의 것이고, 자루의 두 귀를 잡아맨 뒤 몸통을 비스듬히 세 번 감습니다."""
    web, bag = picture("props/cocoon_a"), picture("props/sack_potato")
    tall, wide = bag.shape[:2]
    left, top = 45 - wide // 2, 66
    out = np.zeros((top + tall, 90, 4), np.uint8)
    out[:52] = web[:52]
    yy, xx = np.mgrid[:out.shape[0], :90]
    for side, ear in ((-1, 20), (1, 19)):      # 실의 끝에서 자루의 귀까지 두 가닥
        near = 45 + side * ear * np.clip((yy - 50) / 22.0, 0.0, 1.0)
        out[(yy >= 50) & (yy < 73) & (np.abs(xx - near) < 2.0)] = (120, 74, 78, 255)
    im, one = Image.fromarray(out), Image.fromarray(bag)
    im.paste(one, (left, top), one)
    out = np.array(im)
    inside = np.zeros(out.shape[:2], bool)
    inside[top:, left:left + wide] = bag[..., 3] > 128
    for side, ear in ((-1, 20), (1, 19)):
        near = 45 + side * ear * np.clip((yy - 50) / 22.0, 0.0, 1.0)
        out[(yy >= 50) & (yy < 73) & (np.abs(xx - near) < 1.0)] = (255, 240, 232, 255)
    for low, thick, slope in ((20, 6, -0.24), (30, 5, 0.26), (40, 6, -0.18)):
        line = top + low + slope * (xx - 45)
        band = (yy >= line - thick / 2) & (yy < line + thick / 2) & inside
        out[band] = web[np.clip(yy + 30, 0, web.shape[0] - 1), xx][band]
        out[(yy >= line + thick / 2) & (yy < line + thick / 2 + 1) & inside] = (120, 82, 60, 255)
    return out


table = json.loads((GAME / "props/props.json").read_text())
for name, image, count in [("pod_a", strip("cocoon_a", (45, 92), (45, 98), False), 4), ("pod_b", strip("cocoon_b", (53, 104), (53, 112), True), 4), ("sack_webbed", sack(), 1)]:
    Image.fromarray(image).save(GAME / f"props/{name}.png")
    wide, full = image.shape[1] // count, image[:, :image.shape[1] // count, 3].any(1)
    table[name] = {"foot": [wide // 2, int(np.where(full)[0][-1]) + 1 + LOW[name]], "radius": 0, "hung": True}
    print(name, image.shape[1], image.shape[0], table[name])
(GAME / "props/props.json").write_text(json.dumps(table))
