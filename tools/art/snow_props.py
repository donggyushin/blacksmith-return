"""첫눈 언덕(first_snow)의 물건을 게임에 넣고 assets/props/props.json 에 더합니다. 표의 칸은 마을의 물건(village_props.py)과 같습니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless python tools/art/snow_props.py <재료 폴더(round-2026-12-29-north/snow/kit)> game/assets/props

눈 위에 남는 자국의 그림(assets/map/tracks.png. scripts/world/tracks.gd)과, 높은 눈더미에서 드러난 화살표의 끝(snow_drift_tip.png)도 여기서 그립니다(tracks, tip).

놓는 자리는 first_snow.py 의 LANDMARKS 와 GROWTH 입니다. 아직 그려지지 않은 물건은 적어 둔 크기의 네모로 놓입니다.
게임의 이름은 재료의 이름 앞에 snow_ 를 붙인 것입니다(KIT 은 그렇지 않은 것). 여러 모습이 있는 것(눈더미, 눈을 쏟은 나무)은 크기와 발의 자리가 같아야 게임에서 그 자리에 갈아 끼울 수 있습니다.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import frost_props
import village_props

box = village_props.box
NEW = {
    # 눈을 잔뜩 인 침엽수와, 눈을 쏟은 뒤의 같은 나무
    "snow_pine_a": {"size": (320, 470), "foot": (154, 446), "radius": 46}, "snow_pine_b": {"size": (250, 360), "foot": (123, 340), "radius": 40}, "snow_pine_c": {"size": (160, 220), "foot": (82, 208), "radius": 24},
    "snow_pine_a_bare": {"size": (320, 470), "foot": (154, 446), "radius": 46}, "snow_pine_b_bare": {"size": (250, 360), "foot": (123, 340), "radius": 40}, "snow_pine_c_bare": {"size": (160, 220), "foot": (82, 208), "radius": 24},
    # 눈싸움의 눈더미: 멀쩡한 것, 패인 것(_1), 허물어진 것(_2). 맵에는 놓지 않고 눈싸움(snowfight)이 표를 읽어 세웁니다
    "snow_bank_a": {"size": (270, 120), "foot": (135, 104), "radius": 104}, "snow_bank_a_1": {"size": (270, 120), "foot": (135, 104), "radius": 104}, "snow_bank_a_2": {"size": (270, 120), "foot": (135, 104), "radius": 0, "see": True},
    "snow_drift": {"size": (240, 275), "foot": (120, 252), "radius": 104},      # 부서지지 않는 높은 눈더미. 속에 이정표가 파묻혀 있습니다
    "snow_bank_b": {"size": (170, 105), "foot": (85, 90), "radius": 70}, "snow_bank_b_1": {"size": (170, 105), "foot": (85, 90), "radius": 70}, "snow_bank_b_2": {"size": (170, 105), "foot": (85, 90), "radius": 0, "see": True},
    # 덤불, 울타리, 바위
    "snow_bush_a": {"size": (190, 120), "up": 14, "radius": 66}, "snow_bush_b": {"size": (130, 85), "up": 10, "radius": 46}, "snow_bush_c": {"size": (80, 55), "up": 7, "radius": 26},
    "snow_fence_a": {"size": (270, 95), "up": 14, "block": box(-128, 128, -18, 8)}, "snow_fence_b": {"size": (180, 90), "up": 14, "block": box(-82, 82, -18, 8)}, "snow_fence_c": {"size": (70, 240), "up": 12, "block": box(-22, 22, -196, 6)},
    "snow_rock_a": {"size": (240, 160), "up": 26, "radius": 98}, "snow_rock_b": {"size": (150, 105), "up": 18, "radius": 62}, "snow_rock_c": {"size": (80, 55), "up": 10, "radius": 30},
    "snow_stump": {"size": (110, 85), "up": 16, "radius": 40}, "snow_bucket": {"size": (55, 50), "up": 8, "radius": 0},
    "snow_bloom_a": {"size": (60, 48), "up": 6, "radius": 0}, "snow_bloom_b": {"size": (60, 48), "up": 6, "radius": 0}, "snow_bloom_c": {"size": (60, 48), "up": 6, "radius": 0}, "snow_bloom_d": {"size": (60, 48), "up": 6, "radius": 0},
    "snow_mound_a": {"size": (130, 45), "up": 10, "radius": 0, "see": True}, "snow_mound_b": {"size": (90, 35), "up": 8, "radius": 0, "see": True},
    # 버려진 양 우리와 건초 수레
    "snow_fold_a": {"size": (360, 125), "up": 14, "block": box(-172, 172, -28, 8)}, "snow_fold_b": {"size": (220, 115), "up": 14, "block": box(-104, 104, -28, 8)}, "snow_fold_c": {"size": (95, 320), "up": 12, "block": box(-40, 40, -288, 6)},
    "snow_hay": {"size": (300, 220), "up": 30, "block": box(-124, 128, -48, 14)},
    # 숲의 구석에 누가 먼저 만들어 둔 작은 눈사람
    "snow_doll": {"size": (64, 84), "foot": (32, 80), "radius": 20},
    # 갈림길: 눈을 산더미처럼 인 나무와 눈을 쏟은 뒤의 같은 나무, 쏟아진 눈더미, 이정표. 벼랑 위의 바위
    "giant_snow": {"size": (1040, 1120), "foot": (524, 1050), "radius": 170}, "giant_green": {"size": (1040, 1120), "foot": (524, 1050), "radius": 170}, "giant_heap": {"size": (1100, 360), "foot": (550, 300), "radius": 0},
    "signpost_stone": {"size": (150, 230), "foot": (75, 210), "radius": 44},
    "snow_shelter": {"size": (760, 500), "foot": (130, 450), "block": box(-122, 122, -64, 14)},
}
KIT = {"snow_bank_a": "bank_a_0", "snow_bank_b": "bank_b_0", "snow_drift": "drift_post", "giant_snow": "giant_snow", "giant_green": "giant_green", "giant_heap": "giant_heap", "signpost_stone": "signpost_stone", "snow_shelter": "snow_shelter"}
OLD = dict(frost_props.PROPS)
village_props.PROPS.update(NEW | OLD)
PROPS = NEW | OLD
row = village_props.row


def source(name):
    """재료의 이름."""
    return KIT.get(name, name.removeprefix("snow_"))


def picture(name, find):
    """게임에 넣을 그림. 땅을 그리는 도구(journey_ground.py)도 같은 것을 씁니다."""
    if name not in NEW:
        return frost_props.picture(name, find)
    path = find(source(name))
    if path is None:
        return village_props.stand_in(name)
    image = Image.open(path).convert("RGBA")
    a = np.array(image)
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    a[a[..., 3] == 0] = 0
    image = Image.fromarray(a)
    return image if "foot" in NEW[name] else image.crop(image.getbbox())


# 자국의 종류마다 한 칸의 크기와, 땅 위에서 본 모양. 모양은 양 끝이 둥근 토막들입니다 [앞뒤, 좌우, 굵기 → 앞뒤, 좌우, 굵기]. 칸은 열여섯 방향이고, tracks.gd 의 CELLS 와 같아야 합니다
TRACKS = {
    "foot": ((38, 30), [(-9.5, 0, 5.0, 5.5, 0, 7.2)]),
    "roll": ((54, 38), 16.0),      # 구르며 쓸린 넓은 고랑의 한 토막(고랑의 절반 너비). 앞뒤 끝이 옅어서, 이어 찍으면 한 줄로 이어집니다
    "body": ((124, 84), [(37, 0, 9.0, 37, 0, 9.0), (28, 0, 5.5, 20, 0, 9.0), (17, 0, 12.0, -12, 0, 10.5), (15, 10, 6.0, 23, 37, 4.6), (15, -10, 6.0, 23, -37, 4.6), (-14, 6, 6.6, -50, 15, 5.2), (-14, -6, 6.6, -50, -15, 5.2)]),
}
DENT = [((120, 131, 198), 205), ((150, 160, 217), 175), ((180, 188, 230), 150), ((250, 248, 244), 190)]      # 눌린 눈의 짙은 그늘, 그늘, 바닥, 볕을 받는 벽


def groove(u, side, way, half):
    """쓸린 고랑의 한 토막. 벽은 양옆에만 있고, 어느 쪽 벽이 그늘지는지는 향한 쪽(way)에 달렸습니다."""
    edge = half + 1.6 * np.sin(u * 0.45) + 0.9 * np.sin(u * 1.1 + 1.0) - np.abs(side)      # 고랑의 가장자리에서 안으로 들어온 만큼
    sun = np.sign(side) * (-np.sin(way) * 0.62 + np.cos(way) * 0.78)      # 햇살이 왼쪽 위에서 드니, 오른쪽 아래의 벽이 밝습니다
    fade = np.clip(1.25 - np.abs(u) / 13.0, 0, 1)
    out = np.zeros(u.shape + (4,), np.uint8)
    for where, tone in ((edge > 0, 2), ((edge > 0) & (edge < 4.5 * np.maximum(-sun, 0.2)), 1), ((edge > 0) & (edge < 2.4 * np.maximum(-sun, 0)), 0), ((edge > -2.2 * np.maximum(sun, 0)) & (edge < 0.8) & (sun > 0.1), 3)):
        out[where] = (*DENT[tone][0], DENT[tone][1])
    out[..., 3] = (out[..., 3] * fade).astype(np.uint8)
    return out


def tracks():
    """눈이 눌린 자국. 햇살이 왼쪽 위에서 드니, 눌린 데의 왼쪽 위 벽은 그늘지고 오른쪽 아래 벽은 볕을 받습니다."""
    rows = []
    for (w, h), shape in TRACKS.values():
        row = np.zeros((h, w * 16, 4), np.uint8)
        gy, gx = np.mgrid[0:h, 0:w].astype(np.float32)
        x, y = gx - w / 2 + 0.5, (gy - h / 2 + 0.5) / 0.62
        for k in range(16):
            way = k * np.pi / 8
            u, side = x * np.cos(way) + y * np.sin(way), -x * np.sin(way) + y * np.cos(way)
            if isinstance(shape, float):
                row[:, k * w:k * w + w] = groove(u, side, way, shape)
                continue
            into = np.full((h, w), -9.0, np.float32)
            for u0, s0, r0, u1, s1, r1 in shape:
                far = (u1 - u0) ** 2 + (s1 - s0) ** 2
                t = np.clip(((u - u0) * (u1 - u0) + (side - s0) * (s1 - s0)) / far, 0, 1) if far else 0.0
                into = np.maximum(into, r0 + (r1 - r0) * t - np.hypot(u - u0 - (u1 - u0) * t, side - s0 - (s1 - s0) * t))
            soft = cv2.GaussianBlur((into > 0).astype(np.float32), (0, 0), 1.3 if w < 40 else 2.2)
            down, right = np.gradient(soft)
            tilt = (right * 0.62 + down * 0.78) * (3.2 if w < 40 else 5.0)      # 왼쪽 위의 벽에서 +, 오른쪽 아래의 벽에서 -
            cell = row[:, k * w:k * w + w]
            for where, tone in ((into > 0, 2), ((into > 0) & (tilt > 0.20), 1), ((into > 0) & (tilt > 0.55), 0), ((into > -1.3) & (tilt < -0.34), 3)):
                cell[where] = (*DENT[tone][0], DENT[tone][1])
        rows.append(row)
    wide = max(r.shape[1] for r in rows)
    page = np.zeros((sum(r.shape[0] for r in rows), wide, 4), np.uint8)
    y = 0
    for r in rows:
        page[y:y + r.shape[0], :r.shape[1]] = r
        y += r.shape[0]
    return Image.fromarray(page)


def tip(to):
    """높은 눈더미(snow_drift)에서 눈이 한 움큼 떨어져 나가, 파묻혀 있던 이정표의 화살표 끝이 드러난 자리. 눈더미와 같은 크기의 투명한 그림이라 그대로 겹칩니다(first_snow.gd 의 _find)."""
    drift, post = (np.array(Image.open(to / f"{name}.png").convert("RGBA")).astype(np.float32) for name in ("snow_drift", "signpost_stone"))
    h, w = drift.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    dice = np.random.default_rng(11)

    def noise(wide):
        one = cv2.GaussianBlur(dice.standard_normal((h, w)).astype(np.float32), (0, 0), wide)
        return one / np.abs(one).max()

    def dye(where, tint, much):
        out[where, :3] = out[where, :3] * (1 - much) + np.array(tint, np.float32) * much

    dx, dy = (a - b for a, b in zip(NEW["snow_drift"]["foot"], NEW["signpost_stone"]["foot"]))      # 이정표는 눈더미와 같은 자리에 서 있습니다(avalanche.gd 의 POST)
    stone = np.zeros((h, w, 4), np.float32)
    stone[dy:dy + post.shape[0], dx:dx + post.shape[1]] = post[:h - dy, :w - dx]
    u, v = (x - 181) / 27, (y - 173) / 23              # 파인 자리. 화살표의 뾰족한 끝이 오른쪽에 있고, 왼쪽은 눈에 묻혀 들어갑니다
    into = (1 - (np.abs(u) ** 2.3 + np.abs(v) ** 2.3) ** (1 / 2.3)) * 24 + 5 * noise(3.4) + 2.2 * noise(1.4)      # 가장자리에서 안으로 들어온 만큼(px)
    heap = 159 + (y - 150) * 0.24 + 7 * noise(2.4)      # 왼쪽에서 돌을 덮고 있는 눈의 끝. 아래쪽이 더 두껍습니다
    hole = (into > 0) & (drift[..., 3] > 0) & (x > heap - 2)
    deep = np.clip(into / 7, 0, 1) * np.clip((193 - y) / 22, 0, 1)      # 위쪽이 깊고, 아래로 갈수록 떨어져 쌓인 눈
    tone = np.clip(np.floor(deep * 5 + 0.35 * noise(1.2)) / 5, 0, 1)[..., None]
    out = np.zeros((h, w, 4), np.float32)
    out[hole] = np.concatenate([(drift[..., :3] + np.array([196, 196, 240], np.float32)) / 2 * (1 - tone) + np.array([98, 104, 176], np.float32) * tone, np.full((h, w, 1), 255, np.float32)], 2)[hole]
    on = hole & (stone[..., 3] > 127) & (x >= heap)
    out[on, :3] = stone[on, :3] * 0.94
    dye(hole & ~on & (np.roll(on, (3, 1), (0, 1)) | np.roll(on, (2, 1), (0, 1)) | np.roll(on, 1, 0)), (74, 80, 150), 0.65)      # 돌 밑의 그늘
    buried = (stone[..., 3] > 127) & (into > 0) & ~on
    out[buried] = drift[buried]
    dye(on & np.roll(buried, (1, 2), (0, 1)), (70, 76, 140), 0.5)
    dye(buried & np.roll(on, -1, 1), (244, 242, 255), 0.8)
    dye(hole & (into < 2.4) & (v < -0.15) & ~on & ~buried, (82, 88, 162), 1)      # 위쪽 눈의 처마와, 그 위의 밝은 모서리
    brow = (into > -2) & (into <= 0) & (v < -0.35) & (x > heap)
    out[brow] = drift[brow]
    dye(brow, (252, 248, 255), 0.55)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def main():
    kit, to = [Path(one) for one in sys.argv[1].split(":")], Path(sys.argv[2])
    table = json.loads((to / "props.json").read_text())
    find = lambda name: next((k / f"{name}.png" for k in kit if (k / f"{name}.png").exists()), None)
    for name, one in NEW.items():
        image = picture(name, find)
        assert "foot" not in one or image.size == one["size"], f"{name}: 그림의 크기가 {image.size} 라 발의 자리가 어긋납니다"
        table[name] = row(name, image)
        if not one.get("see"):
            table[name]["house"] = True                # 그늘은 땅의 그림에 길게 구워 두었으므로(first_snow.py 의 shadows) 둥근 그림자를 깔지 않습니다
        image.save(to / f"{name}.png", optimize=True)
    (to / "props.json").write_text(json.dumps(table))
    tip(to).save(to / "snow_drift_tip.png", optimize=True)
    tracks().save(to.parent / "map/tracks.png", optimize=True)
    print("넣음", len(NEW), "아직 네모인 것", [name for name in NEW if find(source(name)) is None])


if __name__ == "__main__":
    main()
