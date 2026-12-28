"""뒷산 숯가마의 물건(가마, 통나무, 숯, 숯장이의 집)을 게임에 넣고 assets/props/props.json 에 더합니다. codex 가 그린 크기 그대로입니다.

    uv run --no-project --with pillow --with numpy python tools/art/kiln_props.py <재료 폴더(round-2026-12-29-village/kit)> game/assets/props

놓는 자리는 kiln.py 의 LANDMARKS 입니다. 그림을 다듬고 발의 자리를 찾는 방법과 표의 칸은 마을의 물건(village_props.py)과 같고, 마을에도 있는 통과 상자, 수레는 그 표의 것을 그대로 씁니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import village_props


def dome(rx, ry, n=20):
    """둥근 가마의 밑자리. 발은 그 한가운데입니다."""
    return [(round(rx * np.cos(t)), round(ry * np.sin(t))) for t in np.linspace(0, 2 * np.pi, n, endpoint=False)]


# 가마의 그림(420x320)에서 땅에 닿는 돌 둘레의 가운데가 (210, 262)이고, 앞의 문 밑이 y 318 입니다
BASE = {"size": (420, 320), "foot": (210, 262), "block": dome(202, 54)}
KILN = {
    "kiln": BASE, "kiln_open": BASE,
    "burner_hut": {"size": (420, 400), "up": 12, "block": village_props.box(-196, 192, -150)},
    "log_pile": {"size": (320, 190), "up": 30, "block": dome(142, 30, 12)},
    "log_rope": {"size": (320, 190), "up": 30, "radius": 0},      # 끈을 베면 굴러 내려가 없어지므로, 막는 자리는 게임의 쪽에서 정합니다(scripts/world/logs.gd)
    "charcoal": {"size": (180, 100), "up": 22, "radius": 70},
    "swords_bundle": {"size": (170, 80), "up": 26, "radius": 0, "see": True},      # 되찾은 칼을 천에 싸 놓은 꾸러미. 장면에서만 놓입니다(scripts/world/kiln.gd)
}
# 앞의 맵들에서 이미 게임에 넣은 물건. 도적들이 소굴에서 들고 온 살림과, 벌목한 그루터기입니다. 그림과 발의 자리를 게임의 폴더에서 그대로 읽으므로, 재료 폴더의 끝에 game/assets/props 를 적습니다
GAME = Path(__file__).parents[2] / "game/assets/props"
_table = json.loads((GAME / "props.json").read_text())
OLD = {name: {"foot": tuple(_table[name]["foot"]), "radius": _table[name]["radius"]} for name in ("den_campfire", "den_log_seat", "den_banner", "den_weapon_rack", "firewood", "stump1", "stump2", "stump3", "stump4")}
village_props.PROPS.update(KILN | OLD)
PROPS = {name: village_props.PROPS[name] for name in [*KILN, *OLD, "barrel", "crates", "cart", "sack"]}
picture, row = village_props.picture, village_props.row
CHIMNEY = {"kiln": (0, -244), "burner_hut": (-72, -372)}      # 발에서 잰, 연기가 나오는 자리
ROLL = 12                                 # 통나무가 한 바퀴 구르는 장의 수(scripts/world/logs.gd 의 SHOTS)
FACE = (29, 32, 25.0)                     # 누운 통나무(log_one)의 잘린 면의 가운데와 반지름
BARK = (66, 180)                          # 껍질의 무늬를 떼어 쓸 왼쪽과 오른쪽 끝


def rolling(image):
    """보는 사람 쪽으로 구르는 통나무. 껍질을 원통에서 펴서 돌린 만큼 밀어 다시 감고, 잘린 면은 제자리에서 돌립니다. 테두리와 위에서 드는 빛은 그대로 둡니다."""
    a = np.array(image.convert("RGBA")).astype(float)
    h, w = a.shape[:2]
    solid = a[..., 3] > 0
    yy, xx = np.mgrid[0:h, 0:w]
    disc = (xx - FACE[0]) ** 2 + (yy - FACE[1]) ** 2 <= FACE[2] ** 2
    rim = solid & ~(np.roll(solid, 2, 0) & np.roll(solid, -2, 0) & np.roll(solid, 1, 1) & np.roll(solid, -1, 1))
    bark = solid & ~rim & (xx > FACE[0]) & ((xx - FACE[0]) ** 2 + (yy - FACE[1]) ** 2 > (FACE[2] + 4.5) ** 2)
    # 열마다 껍질의 위와 아래 끝, 그 사이의 자리(-1 위 ~ 1 아래)
    top, low = np.full(w, np.nan), np.full(w, np.nan)
    for x in range(w):
        ys = np.where(solid[:, x])[0]
        if len(ys):
            top[x], low[x] = ys.min() + 1, ys.max() - 1
    spot = np.clip((yy - (top + low) / 2) / np.maximum((low - top) / 2, 1), -1, 1)
    # 위에서 드는 빛: 자리마다의 고른 밝기. 껍질의 무늬에서 이것을 걷어 냈다가, 구른 뒤의 자리에 다시 입힙니다
    bins = np.linspace(-1, 1, 25)
    tone = a[..., :3].mean(2)
    light = np.array([np.median(tone[bark & (np.abs(spot - b) < 0.12)]) for b in bins])
    at = lambda v: np.interp(v, bins, light)
    out = []
    for k in range(ROLL):
        shot = a.copy()
        turn = k / ROLL
        # 껍질은 한가운데의 120도만 또렷하므로, 그것을 세 번 이어 한 바퀴를 만듭니다. 같은 옹이가 되풀이되어 보이지 않게 조각마다 옆으로 밉니다
        ang = (np.arcsin(spot) / (2 * np.pi) - turn) * 3
        patch = np.floor(ang + 0.5)
        from_ = np.sin(2 * np.pi / 3 * (ang - patch))
        slide = (xx - BARK[0] + 71 * (patch % 3)) % (2 * (BARK[1] - BARK[0]))
        side = (BARK[0] + np.where(slide > BARK[1] - BARK[0], 2 * (BARK[1] - BARK[0]) - slide, slide)).astype(int)
        middle, half = (top + low) / 2, (low - top) / 2
        up = np.floor(middle[side] + from_ * half[side] + 0.5).astype(int).clip(0, h - 1)
        ok = bark & solid[up, side]
        shade = (at(spot) / np.maximum(at(from_), 1))[..., None]
        shot[..., :3][ok] = np.clip(a[up, side, :3] * shade, 0, 255)[ok]
        c, s = np.cos(2 * np.pi * turn), np.sin(2 * np.pi * turn)      # 잘린 면은 앞(오른쪽)으로 구르는 쪽, 곧 시계 방향으로 돕니다
        dx, dy = xx - FACE[0], yy - FACE[1]
        near = lambda v, most: np.floor(v + 0.501).astype(int).clip(0, most)
        shot[..., :3][disc] = a[near(FACE[1] - dx * s + dy * c, h - 1), near(FACE[0] + dx * c + dy * s, w - 1), :3][disc]
        out.append(Image.fromarray(shot.astype(np.uint8)))
    sheet = Image.new("RGBA", (w * ROLL, h))
    for k, one in enumerate(out):
        sheet.paste(one, (k * w, 0))
    return sheet


def main():
    kit, to = [Path(one) for one in sys.argv[1].split(":")], Path(sys.argv[2])
    table = json.loads((to / "props.json").read_text())
    find = lambda name: next((k / f"{name}.png" for k in kit if (k / f"{name}.png").exists()), None)
    for name in KILN:
        image = picture(name, find)
        table[name] = row(name, image)
        image.save(to / f"{name}.png", optimize=True)
        print(name, image.size, table[name])
    log = rolling(Image.open(find("log_one")))
    log.save(to / "log_roll.png", optimize=True)
    print("log_roll", log.size)
    (to / "props.json").write_text(json.dumps(table))


if __name__ == "__main__":
    main()
