"""길에서 만나는 몬스터(슬라임, 고블린 둘)의 장을 게임 시트로 묶습니다.
  uv run --no-project --with pillow --with numpy --with scipy python -I tools/art/monster_sheets.py [이름...]
  이름: slime(작은 슬라임 slime_small 도 함께), goblin_knife, goblin_sling. 적지 않으면 모두.

줄은 S SE E NE N 다섯이고 왼쪽은 게임이 뒤집습니다(figure.gd 의 ROWS_8). 칸은 슬라임 160, 고블린 192(새총은 고무줄이 길게 튕겨 208)이고, 발은 칸의 가운데에서
아래로 72 입니다(256 칸의 (128,200) 을 잘라 낸 것과 같은 자리. figure.gd 의 CELLS).

그림은 PixelLab 인물 셋입니다(그림 폴더의 round-2026-12-28-journey/pixellab/ids.txt). 내려받은 장은 그 폴더의 raw/<이름>/ 에 있습니다.
- 고블린: 여덟 방향 가운데 동쪽은 얼굴이 뭉개지고 북동쪽은 단검이 막대처럼 길어져, 서쪽과 북서쪽을 뒤집어 씁니다(FLIP).
- 슬라임: PixelLab 이 뽑은 옆모습은 돔이 기울고 볼이 몸 밖으로 튀어나와, 앞모습의 얼굴만 떼어 얼굴 없는 돔에 옮겨 붙인 밑그림
  (ref/slime_se.png, slime_e.png)에서 다시 뽑았습니다. 뒤에서 본 북쪽과 북동쪽은 같은 그림(ref/slime_back.png 에서 뽑은 것)입니다.
- 작은 슬라임(slime_small)은 큰 것을 게임에서 줄이지 않고 여기서 줄입니다. 게임에서 줄이면 픽셀이 고르지 않습니다.
- 슬라임의 색은 파랑 하나만 굽고, 나머지는 게임의 셰이더가 색상을 돌려 만듭니다(figure.gd 의 dye, wild_slime.gd 의 COLORS).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-28-journey/pixellab/raw"
OUT = Path(__file__).resolve().parents[2] / "game/assets/characters"
ROWS = ["south", "south-east", "east", "north-east", "north"]
FLIP = {"east": "west", "north-east": "north-west"}      # 고블린: 이 줄은 맞은편을 뒤집은 것
DOWN = 72                                                  # 칸의 가운데에서 발까지
SMALL = 0.66                                               # 작은 슬라임의 크기

CELL = {"goblin_knife": 192, "goblin_sling": 208}      # figure.gd 의 CELLS 와 같아야 합니다
# 고블린의 동작마다 [놓는 법, 방향마다 쓸 장(PixelLab 의 장 번호. 0 은 서 있는 그림)]. 장의 차례는 goblin.gd 의 _show 와 같습니다.
# 놓는 법: stand 서 있는 그림의 발 자리 그대로, ground 장마다 밑변을 땅에, 숫자의 목록은 ground 에서 그만큼 띄움(음수는 내림. 앉으면 다리가 몸보다 앞에 놓입니다).
#   뛰거나 날아가는 장은 게임이 몸을 옮기고 띄우므로(position, air), 그림에서 움직인 만큼을 거둡니다.
S, SE, W, NW, N = "south", "south-east", "west", "north-west", "north"
EVEN = lambda *picks: {way: list(picks) for way in (S, SE, W, NW, N)}
GOBLINS = {
    "goblin_knife": {
        "idle": ["stand", EVEN(*range(8))],
        "run": ["stand", EVEN(*range(8))],
        "sneak": ["ground", EVEN(*range(1, 9))],
        # 웅크려 씰룩거리기 넷 → 낮게 뛰어들기 넷 → 내디딘 자세 둘
        "snatch": [[0, 0, 0, 0, 6, 16, 14, 4, 0, 0], {
            S: [1, 2, 3, 5, 8, 9, 10, 11, 12, 14], SE: [2, 3, 4, 6, 8, 9, 10, 11, 13, 15], W: [2, 3, 4, 6, 8, 9, 10, 11, 12, 15],
            NW: [3, 4, 5, 8, 11, 12, 13, 14, 15, 16], N: [3, 4, 5, 7, 11, 12, 13, 14, 15, 16]}],
        "tease": ["stand", EVEN(*range(1, 13))],
        # 웅크리기 → 솟기 → 무릎을 당겨 떠 있기 → 내려앉기
        "hop": ["ground", {
            S: [3, 4, 5, 7, 8, 10, 11, 12], SE: [2, 3, 4, 5, 7, 8, 9, 10], W: [1, 2, 3, 4, 5, 6, 7, 8], NW: [4, 5, 6, 7, 8, 9, 10, 11], N: [4, 5, 6, 7, 8, 9, 10, 11]}],
        # 귀를 세우고 비명 지르기. 앞의 장에는 부딪친 자리의 반짝이가 멋대로 그려져 있어 쓰지 않습니다
        "hurt": ["stand", {
            S: [3, 4, 5, 6, 7, 8], SE: [4, 5, 6, 5, 7, 8], W: [3, 4, 5, 6, 7, 8], NW: [3, 4, 5, 6, 7, 8], N: [2, 3, 4, 5, 7, 8]}],
        # 날아가 엉덩방아 넷 → 앉아서 별이 도는 여덟(되풀이)
        "down": [[0, 0, 0, 0] + [-8] * 8, {
            S: [1, 2, 3, 5, *range(9, 17)], SE: [3, 4, 5, 7, *range(9, 17)], W: [1, 3, 4, 5, *range(9, 17)], NW: [2, 3, 4, 7, *range(9, 17)], N: [1, 2, 3, 4, *range(9, 17)]}],
        # 동행의 발에 걸려 앞으로 엎어지기 여섯 → 자루에 깔린 채 별이 도는 일곱(되풀이). 배가 땅에 닿는 장에는 노란 번쩍임이나 흰 줄이 그려져 있어 쓰지 않습니다. 먼지는 게임이 날립니다
        "trip": [[0, 0, 0, -4, -10, -10] + [-10] * 7, {
            S: [3, 4, 5, 7, 7, 8, *range(10, 17)], SE: [3, 4, 5, 6, 8, 9, *range(10, 17)], W: [4, 5, 6, 6, 9, 9, *range(10, 17)],
            NW: [5, 6, 7, 8, 10, 11, *range(11, 17), 15], N: [3, 4, 5, 6, 9, 9, *range(10, 17)]}],
    },
    "goblin_sling": {
        "idle": ["stand", EVEN(*range(8))],
        "run": ["stand", EVEN(*range(8))],
        # 들어 올려 당겨 겨누기 여섯 → 쏘기 둘 → 내리기 둘
        "aim": ["stand", {
            S: [1, 3, 4, 6, 9, 13, 18, 18, 19, 20], SE: [1, 3, 5, 6, 9, 13, 19, 19, 20, 0], W: [2, 4, 9, 10, 12, 15, 18, 19, 20, 0],
            NW: [1, 3, 4, 6, 10, 14, 18, 18, 19, 20], N: [1, 3, 4, 5, 8, 12, 18, 18, 19, 20]}],
        "hop": ["ground", EVEN(3, 4, 5, 6, 8, 10, 11, 12)],
        "laugh": ["stand", EVEN(*range(1, 9))],
        "hurt": ["stand", {
            S: [3, 4, 5, 6, 7, 8], SE: [3, 4, 5, 6, 7, 8], W: [3, 4, 5, 6, 7, 8], NW: [3, 4, 5, 6, 7, 8], N: [2, 3, 4, 5, 6, 7]}],
        # 북쪽의 4, 5 에는 목도리가 깃털처럼 머리 위로 솟아 있어 쓰지 않습니다
        "down": [[0, 0, 0, 0] + [-8] * 8, {
            S: [1, 2, 3, 4, *range(9, 17)], SE: [1, 2, 4, 5, *range(9, 17)], W: [1, 2, 3, 4, *range(9, 17)], NW: [2, 3, 4, 5, *range(9, 17)], N: [2, 3, 3, 6, *range(9, 17)]}],
    },
}


def clean(image: Image.Image) -> Image.Image:
    """반투명한 테두리를 없애고 몸에서 떨어진 작은 점을 지웁니다."""
    a = np.array(image.convert("RGBA"))
    a[a[..., 3] < 128] = 0
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    labels, count = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if count > 1:
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, count + 1))
        for i, size in enumerate(sizes, 1):
            if size < 14:
                a[labels == i] = 0
    return Image.fromarray(a)


def body(image: Image.Image) -> tuple[int, int, int, int]:
    """머리 위를 도는 별을 뺀 몸만의 네모. 별까지 재면 별이 돌 때마다 몸이 좌우로 떨립니다."""
    labels, _ = ndimage.label(np.array(image)[..., 3] > 0, np.ones((3, 3)))
    ys, xs = np.where(labels == np.argmax(np.bincount(labels.ravel())[1:]) + 1)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def load(name: str, motion: str, direction: str, index: int) -> Image.Image:
    return clean(Image.open(ART / name / "Idle/animations" / motion / direction / f"frame_{index:03d}.png"))


def save(name: str, motion: str, rows: list[list[Image.Image]], cell: int) -> None:
    sheet = Image.new("RGBA", (max(len(r) for r in rows) * cell, len(rows) * cell))
    for j, row in enumerate(rows):
        for i, frame in enumerate(row):
            sheet.alpha_composite(frame, (i * cell, j * cell))
    (OUT / name).mkdir(parents=True, exist_ok=True)
    sheet.save(OUT / name / f"{motion}.png", optimize=True)
    print(name, motion, sheet.size, [len(r) for r in rows])


def put(image: Image.Image, foot: tuple[float, float], cell: int, flip: bool) -> Image.Image:
    """image 의 foot 이 칸의 발 자리에 오게 놓습니다. 칸 밖으로 나가는 그림이 있으면 알려 줍니다."""
    if flip:
        image = image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        foot = (image.width - foot[0], foot[1])
    out = Image.new("RGBA", (cell, cell))
    dx, dy = round(cell / 2 - foot[0]), round(cell / 2 + DOWN - foot[1])
    box = image.getbbox()
    if box is None:
        return out
    if box[0] + dx < 0 or box[1] + dy < 0 or box[2] + dx > cell or box[3] + dy > cell:
        print("  칸을 넘음", [box[0] + dx, box[1] + dy, box[2] + dx - cell, box[3] + dy - cell])
    part = image.crop(box)
    at = (box[0] + dx, box[1] + dy)
    cut = (max(-at[0], 0), max(-at[1], 0))
    out.alpha_composite(part.crop((cut[0], cut[1], part.width, part.height)), (max(at[0], 0), max(at[1], 0)))
    return out


# --- 고블린 ---

def standing(name: str, direction: str) -> tuple[float, float]:
    """서 있는 그림에서 두 장화의 가운데와 밑(그림의 가운데에서 잰 거리). 동작의 장은 칸의 크기만 다르고 가운데가 같습니다."""
    image = Image.open(ART / name / "Idle/rotations" / f"{direction}.png").convert("RGBA")
    a = np.array(image)[..., 3] > 128
    low = int(np.where(a.any(1))[0][-1])
    xs = np.where(a[low - 9:low + 1])[1]
    return (xs.min() + xs.max() + 1) / 2 - image.width / 2, low + 1 - 4 - image.height / 2


def goblin(name: str) -> None:
    for motion, (how, picks) in GOBLINS[name].items():
        root = ART / name / "Idle/animations" / motion
        if not all((root / way).is_dir() for way in (S, SE, W, NW, N)):
            print(name, motion, "아직 다 뽑지 않음")
            continue
        rows = []
        for way in ROWS:
            source = FLIP.get(way, way)
            x, y = standing(name, source)
            rest = Image.open(ART / name / "Idle/rotations" / f"{source}.png").convert("RGBA")
            box = rest.getbbox()
            middle = (box[0] + box[2]) / 2 - rest.width / 2 - x                # 두 발의 가운데에서 몸의 가운데까지
            row = []
            for i, frame in enumerate(picks[source]):
                image = load(name, motion, source, frame)
                foot = (image.width / 2 + x, image.height / 2 + y)
                if how != "stand":
                    box = body(image) if motion == "trip" else image.getbbox()
                    lift = how[i] if isinstance(how, list) else 0
                    # 몸을 옮기는 동작은 가로로도 몸의 가운데를 맞추고, 살금살금 걷기처럼 제자리에서 하는 동작은 세로만 맞춥니다
                    foot = ((box[0] + box[2]) / 2 - middle if isinstance(how, list) or motion == "hop" else foot[0], box[3] - 4 + lift)
                row.append(put(image, foot, CELL[name], way in FLIP))
            rows.append(row)
        save(name, motion, rows, CELL[name])


# --- 슬라임 ---
# 방향마다 (PixelLab 의 동작 이름, 방향, 쓸 장). 튀는 그림의 차례는 wild_slime.gd 의 CROUCH, FLY, LAND 와 같습니다:
# 웅크리기 셋(점점 납작) → 솟기 둘 → 떠 있기 셋 → 내려오기 하나 → 떨어져 퍼지기 넷
HOP = {
    "south": ("hop", "south", [1, 2, 3, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15]),
    "south-east": ("hop_se", "south-east", [4, 6, 5, 7, 8, 9, 10, 11, 12, 14, 14, 15, 16]),
    "east": ("hop_e", "east", [1, 3, 2, 4, 5, 6, 7, 8, 10, 12, 13, 14, 15]),
    "north-east": ("hop_back", "north", [1, 3, 2, 4, 5, 6, 7, 8, 10, 13, 14, 15, 16]),
}
IDLE = {
    "south": ("idle", "south", range(0, 8)),
    "south-east": ("idle_se", "south-east", range(0, 8)),
    "east": ("idle_e", "east", range(0, 8)),
    "north-east": ("idle_back", "north", range(0, 8)),
}
HURT = {
    "south": ("hurt", "south", [1, 2, 3, 4, 5, 6]),
    "south-east": ("hurt_se", "south-east", [1, 2, 3, 4, 2, 5]),
    "east": ("hurt_e", "east", [2, 4, 5, 4, 5, 6]),                  # 3번에는 붉은 줄이 그려져 있습니다
    "north-east": ("hop_back", "north", [2, 4, 1, 5, 3, 16]),      # 뒷모습은 얼굴이 없어, 튀는 그림의 출렁이는 장을 씁니다
}
SWELL = {
    "south": ("swell", "south", [2, 3, 4, 5, 6, 7]),
    "south-east": ("swell_se", "south-east", [2, 3, 4, 5, 6, 7]),
    "east": ("swell_e", "east", [2, 3, 4, 5, 6, 7]),
    "north-east": ("swell_back", "north", [2, 3, 4, 5, 6, 7]),
}


def grounded(image: Image.Image) -> Image.Image:
    """장마다 밑변을 발 자리에 맞춥니다. 뜬 높이는 게임이 정합니다(wild_slime.gd 의 air)."""
    box = image.getbbox()
    return put(image, ((box[0] + box[2]) / 2, box[3] - 3), 160, False)


def shrink(image: Image.Image) -> Image.Image:
    """작은 슬라임. 칸의 가운데 아래(발)를 그대로 두고 줄인 뒤, 흐려진 테두리를 또렷하게 고칩니다."""
    side = round(160 * SMALL)
    a = np.array(image).astype(float)
    a[..., :3] *= a[..., 3:] / 255.0                      # 빈 자리의 검정이 섞이지 않게 합니다
    channels = [np.array(Image.fromarray(a[..., k].astype(np.float32)).resize((side, side), Image.Resampling.BOX)) for k in range(4)]
    alpha = channels[3]
    rgb = np.stack([c / np.maximum(alpha, 1.0) * 255.0 for c in channels[:3]], -1)
    solid = alpha > 118
    # 한 겹의 짙은 테두리가 줄면서 옅어지므로, 가장자리의 점을 본디 테두리의 빛깔로 다시 칠합니다
    edge = solid & ~ndimage.binary_erosion(solid)
    rgb[edge] = rgb[edge] * 0.25 + np.array([6, 16, 62]) * 0.75
    out = np.zeros((side, side, 4), np.uint8)
    out[..., :3] = np.clip(rgb, 0, 255)
    out[..., 3] = np.where(solid, 255, 0)
    out[~solid] = 0
    cell = Image.new("RGBA", (160, 160))
    foot = round((80 + DOWN) * SMALL)
    cell.alpha_composite(Image.fromarray(out), (80 - side // 2, 80 + DOWN - foot))
    return cell


def slime() -> None:
    for motion, picks in {"idle": IDLE, "hop": HOP, "hurt": HURT, "swell": SWELL}.items():
        rows = []
        for way in ROWS:
            source, direction, chosen = picks.get(way, picks["north-east"])
            rows.append([grounded(load("slime", source, direction, i)) for i in chosen])
        save("slime", motion, rows, 160)
        save("slime_small", motion, [[shrink(f) for f in row] for row in rows], 160)


for name in sys.argv[1:] or ["slime", *GOBLINS]:
    if name == "slime":
        slime()
    else:
        goblin(name)
