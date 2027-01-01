"""첫 마을의 여관 두 맵을 만듭니다(기획서 4.7.4. 대본은 그림 폴더의 round-2026-12-29-village/SCRIPT.md 의 2장과 9장).

    uv run --no-project --with pillow --with numpy --with scipy python tools/art/inn.py <그림 폴더의 round-2026-12-29-village/kit> game/assets [--plan <그림>]
    말과 자리만 고쳤으면 그림을 다시 만들지 않습니다: python3 tools/art/inn.py --tell game/assets

inn          첫날 저녁의 식당. 계단을 오르면 달빛이 드는 다락방(inn_night.webp)이 화면을 덮고 잠자리의 대화가 나옵니다
inn_morning  새벽의 꿈과 아침의 다락방. 계단 구멍으로 내려가면 셋째 날 아침의 마을입니다
두 맵만의 일(불, 새는 주전자, 침대, 꿈)은 게임의 scripts/world/inn.gd 에 있고, 여기에는 자리와 대사만 적습니다. 표를 쓰는 방법은 scripts/world/town.gd 의 맨 위에 있습니다.
대본의 ★ 는 글자 그대로 둡니다.
"""
import json
import sys
from pathlib import Path

W, H = 1600, 1000                       # 식당의 크기이자 하늘 그림의 크기
ROOM = (300, 150)                       # 하늘 그림 안에서 다락방의 왼쪽 위
FLOOR = [(300, 578), (1366, 578), (1588, 716), (1588, 1000), (0, 1000), (0, 716), (92, 668), (300, 668)]      # 식당의 바닥
PLANTERS = [[(300, 1000), (330, 962), (420, 918), (480, 872), (592, 850), (592, 1000)], [(1008, 1000), (1008, 850), (1110, 872), (1200, 918), (1268, 962), (1300, 1000)]]      # 문 양쪽의 꽃밭
BLOCKS = [(26, 742, 498, 906), (1032, 640, 1424, 768)]      # 긴 상과 그 뒤의 자리, 계산대와 그 안쪽
ATTIC = [(200, 420), (800, 420), (930, 690), (70, 690)]      # 다락방의 바닥(방 안의 자리)
HATCH = (600, 830)                      # 다락방에서 내려가는 계단 구멍. 그림의 아래쪽 가운데

# 소품: 이름 [그림, 밑동의 반지름, 발의 높이(그림의 아래에서)]. 상차림(inn_table)과 빈 그릇(inn_bowl)은 아래에서 만듭니다
PROPS = {"inn_counter": ["counter", 0, 6], "inn_spoons": ["spoon_barrel", 40, 12], "inn_rug": ["rug", 0, 118], "inn_armchair": ["armchair", 44, 16],
         "inn_firewood": ["firewood", 46, 14], "inn_barrel": ["barrel", 34, 12], "inn_crates": ["crates", 50, 14], "inn_shelf": ["shelf_inn", 0, 6], "inn_hatch": ["hatch", 0, 140]}
FLAT = ["inn_rug", "inn_shelf", "inn_hatch"]      # 바닥에 깔거나 벽에 건 것. 그림자를 깔지 않고, 사람을 가리지 않습니다
LAY = {"inn": [["inn_table", 262, 908], ["inn_counter", 1228, 764], ["inn_spoons", 990, 776], ["inn_rug", 800, 596], ["inn_armchair", 588, 690], ["inn_firewood", 1012, 604],
               ["inn_barrel", 1530, 860], ["inn_crates", 1462, 940], ["inn_shelf", 486, 480]],
       "inn_morning": [["inn_hatch", HATCH[0], HATCH[1] - 140]]}

HALL = {
    "start": [800, 930], "face": [0, -1], "guest": ["reed", 742, 668], "music": ["world_op2_box", -13.0, 0.0], "great": True, "fights": [], "items": [], "exits": [],
    "sky": "cdb9b6",
    # 등불. [x, y, 크기, 세기, 빛깔]. 불가의 불은 inn.gd 가 일렁이게 그립니다
    "lamps": [[326, 190, 620, 0.20, "ffc27a"], [1270, 200, 620, 0.20, "ffc27a"], [800, 150, 620, 0.14, "ffc27a"], [1120, 680, 460, 0.16, "ffbe78"], [262, 800, 620, 0.20, "ffc27a"]],
    "inn": {"hearth": [808, 505], "kettle": [1296, 648], "counter": 764},      # 불의 밑동, 계산대 위 주전자의 밑, 계산대의 발
    "town": {
        "chapter": "village", "stage": "inn", "bare": True,
        "folk": [
            {"id": "innkeeper", "at": [1210, 668], "face": [0, 1], "reach": 250, "again": "더 줄까요? 더 먹어요.", "talk": [
                ["innkeeper", "많이 먹어요. 숟가락은 얼마든지 있으니까. 정말, 얼마든지요."],
                ["hero", "……진짜 많네요. 한 통 가득."],
                ["innkeeper", "이웃에 깎는 사람이 있어서요. 자꾸 사다 보니 그렇게 됐어요."],
                ["hero", "주전자에서 물이 새는데요?", "drip"],
                ["innkeeper", "알아요. 그래도 이게 제일 잘 끓어요.", {"view": [1240, 700, 1.12, 0.7]}]]},
            {"id": "priest", "at": [236, 752], "face": [0, 1], "motion": "sit", "still": True, "reach": 330, "sides": {"hero": "right"}, "again": "여기, 한 그릇만 더 주시겠습니까?", "talk": [
                ["priest", "고기가 들어 있습니다……. 두 조각이나요!"],
                ["hero", "세 그릇째 아니세요?"],
                ["priest", "네 그릇째입니다. 한 그릇은 감사 기도를 하느라 못 세었습니다."]]},
            {"id": "elf", "at": [1492, 712], "face": [0.4, -1], "sides": {"elf": "left"}, "again": "저 창문 불빛도, 누군가 멀리서 세고 있을까요?", "talk": [
                ["elf", "어젯밤에 내려다본 불빛들이 이런 거였군요."],
                ["elf", "하나하나가 다 누군가의 저녁이라더니, 오늘은 제 저녁도 있어요."],
                ["hero", "맛있죠?"],
                ["elf", "네. 숟가락도요. 조금 삐뚤지만, 손에 꼭 맞아요."]]},
            {"id": "reed", "at": [742, 668], "face": [1, 0.35], "motion": "sit", "still": True},
            {"id": "kid", "who": "kid_horse", "like": "kid", "at": [826, 676], "face": [-1, 0.2], "motion": "play", "still": True, "reach": 130,
             "again": [["kid", "이랴! 번개, 다리 위로 점프!"], ["reed", "내 다리거든."]], "talk": [
                ["kid", "아저씨, 번개 잠은 잘 잤어요?"],
                ["reed", "아저씨 아니고 형. ……내 베개 옆에서 잤어. 코 골더라."],
                ["kid", "번개 코 안 골아요!"],
                ["reed", "그럼 내가 골았나."],
                ["hero", "이제 인정하는 거야?"]]},
            # 같은 상에 앉은 이웃. 이야기에는 필요 없고, 말을 걸면 한마디씩 합니다(초안)
            {"id": "baker", "at": [112, 806], "face": [0.3, 1], "still": True, "reach": 205, "again": ["빵은 내가 구웠어요. 냄새로 알겠죠?", "그 집 스튜엔 이 빵이에요. 찍어 먹어 봐요!"]},
            {"id": "herbalist", "at": [390, 804], "face": [-0.4, 1], "still": True, "reach": 205, "again": ["네 그릇이라고? 아이고, 약도 잘 먹게 생겼네.", "천천히 먹어. 아무도 안 뺏어 가."]},
        ],
        "scenes": [
            {"id": "welcome", "open": True, "how": "bubble", "talk": [["innkeeper", "들어와요, 들어와! 식기 전에!"]]},
            {"id": "rooms", "open": True, "how": "bubble", "after": ["innkeeper", "priest", "elf", "kid"], "talk": [
                ["innkeeper", "방은 위층이에요. 여긴 아침이 조용해서, 늦잠 자기 좋아요."],      # ★
                ["innkeeper", "……예전엔 안 그랬는데."]]},
            {"id": "night", "in": [90, 640, 316, 716], "after": "rooms", "to": "village_day", "talk": [
                {"do": "upstairs"},
                ["hero", "리드. 자?"],
                ["reed", "자."],
                ["hero", "……그 장부, 언제부터 썼어?"],
                ["reed", "처음부터. 안 적어 두면 잊어버릴까 봐.", "turns"],
                ["reed", "……종을 들고 나온 놈한테 저녁을 두 배로 주는 동네가 어디 있냐."],
                ["hero", "여기 있네."],
                ["reed", "……그러게."],
                {"do": "asleep"}]},
        ],
        "bounds": [
            {"in": [24, 0, 1600, 972], "say": [["hero", "(밖은 벌써 깜깜하네. 배도 고프고.)"]]},      # 왼쪽도 그림의 끝까지 걸어갈 수 있는 바닥입니다
            {"edge": [200, 640, 64], "until": "rooms", "say": [["innkeeper", "벌써 자려고요? 더 먹고 가요!"]]},
        ],
        "nudges": [
            {"wait": 30, "until": "priest", "say": [["priest", "모루 님! 이쪽입니다! 자리를 맡아 뒀습니다!"]]},
            {"wait": 30, "until": "innkeeper", "say": [["innkeeper", "손님, 뭐 좀 먹었어요? 이리 와요!"]]},
            {"wait": 30, "until": "kid", "say": [["kid", "형아, 번개 볼래요?"]]},
            {"wait": 30, "until": "elf", "say": [["elf", "모루 님, 여기서 보면 집들이 다 보여요."]]},
            {"wait": 25, "after": "rooms", "say": [["innkeeper", "계단은 저쪽이에요. 푹 자요!"]]},
        ],
    },
}

MORNING = {
    "start": [752, 652], "face": [0, 1], "guest": ["reed", 872, 644], "music": ["", 0.0, 0.0], "great": True, "fights": [], "items": [], "sky": "fff6ee",
    "exits": [{"at": [HATCH[0] + dx, HATCH[1] + dy], "near": 34, "to": "village_morning", "after": "dream"} for dx, dy in ((62, -80), (74, -56), (84, -32))],      # 계단의 첫 단
    "town": {
        "chapter": "village", "stage": "inn", "bare": True,
        "folk": [{"id": "reed", "at": [872, 644], "face": [-0.6, 1], "after": "dream", "follow": 0},
                 {"id": "innkeeper", "at": [HATCH[0], HATCH[1] - 40], "reach": 0, "after": "dream/voice"}],      # 문밖의 목소리뿐이라 보이지 않고, 다가갈 수도 없습니다
        "scenes": [
            {"id": "dream", "open": True, "talk": [
                {"do": "dream"},
                ["hero", "……아버지?"],      # ★
                {"do": "dawn"},
                {"bubble": ["reed", "시끄러워……."], "wait": 2.0},
                ["innkeeper", "일어나요! 우리 마을은 아침이 시끄러워서, 늦잠은 못 자요!", "knock"],
                {"do": "bell"}, {"do": "up"}]},
            {"id": "grumble", "open": True, "how": "bubble", "after": "dream", "talk": [["reed", "……저 아저씨는 잠도 없나."]]},
        ],
        "nudges": [{"wait": 14, "after": "dream", "say": [["reed", "내려가 보자. 누가 저렇게 두드리는지."]]}],
    },
}


def save_maps(out):
    for name, data in (("inn", HALL), ("inn_morning", MORNING)):
        table = {"picture": f"{name}.webp", "walk": f"{name}_walk.png", "size": [W, H], "zones": {}, "props": LAY[name]} | data
        (out / "map" / f"{name}.json").write_text(json.dumps(table, ensure_ascii=False, separators=(",", ":")))


if sys.argv[1] == "--tell":
    save_maps(Path(sys.argv[2]))
    sys.exit()

import numpy as np  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402
from scipy import ndimage  # noqa: E402

KIT, OUT = Path(sys.argv[1]), Path(sys.argv[2])
PLAN = sys.argv[sys.argv.index("--plan") + 1] if "--plan" in sys.argv else ""


def art(name):
    """그림 하나를 또렷한 가장자리로."""
    a = np.array(Image.open(KIT / f"{name}.png").convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    a[a[..., 3] == 0] = 0
    return Image.fromarray(a)


def drained(stew):
    """다 먹은 그릇."""
    a = np.array(stew)
    soup = (a[..., 3] > 0) & (np.arange(stew.height)[:, None] < 17) & (np.abs(np.arange(stew.width)[None, :] - stew.width / 2) < 18)
    a[soup, :3] = (a[soup, :3] * 0.30 + np.array([58, 32, 20]) * 0.7).astype(np.uint8)
    return Image.fromarray(a)


def dripped(stew):
    """새는 주전자 밑에 받쳐 둔, 물이 고인 그릇."""
    a = np.array(stew)
    y, x = np.mgrid[0:stew.height, 0:stew.width]
    pool = (a[..., 3] > 0) & (y < 17) & (np.abs(x - stew.width / 2) < 18) & (a[..., :3].max(2) > 40)
    out = np.hypot((x - stew.width / 2) / 18, (y - 9) / 7)
    a[pool, :3] = [104, 158, 184]
    a[pool & (out > 0.8), :3] = [70, 116, 146]
    a[pool & (np.abs(out - 0.5) < 0.09) & (x < stew.width / 2), :3] = [168, 212, 226]      # 떨어진 방울이 만든 동그란 물결
    return Image.fromarray(a)


def meal():
    """긴 상에 저녁을 차립니다. 토비(가운데) 앞에는 빈 그릇이 쌓여 있습니다."""
    table, stew = art("table_long"), art("stew")
    empty = drained(stew)
    out = Image.new("RGBA", (table.width, table.height + 40))
    out.alpha_composite(table, (0, 40))
    for name, x, y in (("vase", 312, 56), ("bread_basket", 146, 58)):
        one = art(name)
        out.alpha_composite(one, (x - one.width // 2, max(0, y - one.height // 2)))
    for x, y, one in [(86, 62, stew), (346, 64, stew), (206, 72, stew), (262, 74, empty), (262, 64, empty), (262, 54, empty)]:
        out.alpha_composite(one, (x - stew.width // 2, y - stew.height // 2 + 8))
    mugs = art("mugs")
    out.alpha_composite(mugs, (398 - mugs.width // 2, 78 - mugs.height // 2))
    return out


def moonlit(room, sky):
    """다락방을 달빛으로 물들이고, 창 너머를 밤하늘로 바꿉니다."""
    a = np.array(room).astype(np.float32)
    rgb = a[..., :3].copy()
    y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32)
    lit = rgb * np.array([0.40, 0.47, 0.80]) + np.array([4, 5, 14])
    # 창에서 바닥으로 비스듬히 떨어지는 달빛. 창살의 그림자가 십자로 비칩니다
    t = np.clip((y - 392) / 210, 0, 1)
    middle, half = 500 + 74 * t, 46 + 34 * t
    pool = np.clip((half - np.abs(x - middle)) / 7, 0, 1) * np.clip((y - 392) / 14, 0, 1) * np.clip((612 - y) / 22, 0, 1)
    pool *= np.clip(1 - 0.75 * np.clip(1 - np.abs(x - middle) / 4.5, 0, 1), 0, 1) * (1 - 0.7 * np.clip(1 - np.abs(y - 498) / 5, 0, 1))
    lit += pool[..., None] * rgb * np.array([0.42, 0.52, 0.62])
    # 창유리: 꽃과 창틀을 남기고 별이 뜬 하늘로
    glass = np.zeros(a.shape[:2], bool)
    for x0, y0, x1, y1 in ((460, 207, 496, 238), (504, 207, 540, 238), (460, 246, 496, 273), (504, 246, 540, 273)):
        glass[y0:y1, x0:x1] = True
    pink = (rgb[..., 0] > rgb[..., 1] * 1.10) & (rgb[..., 0] > 110)
    flowers = ndimage.binary_dilation(pink & (y > 258), iterations=2)
    glass &= ~flowers
    behind = np.array(sky.crop((420, 40, 420 + 100, 40 + 80)).convert("RGB")).astype(np.float32) * 1.25 + np.array([6, 10, 26])
    lit[glass] = behind[(y[glass] - 200).astype(int), (x[glass] - 450).astype(int)]
    a[..., :3] = np.clip(lit, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


hall = Image.open(KIT / "inn_hall.png").convert("RGBA")
hall.alpha_composite(Image.open(KIT / "hearth_inner.png").convert("RGBA"), (700, 370))
room, night, dawn = art("inn_room"), Image.open(KIT / "sky_night.png").convert("RGBA"), Image.open(KIT / "sky_dawn.png").convert("RGBA")
night.alpha_composite(moonlit(room, night), ROOM)
dawn.alpha_composite(room, ROOM)

things = {name: art(row[0]) for name, row in PROPS.items() if (KIT / f"{row[0]}.png").is_file()}
things |= {"inn_table": meal(), "inn_bowl": dripped(art("stew")), "inn_kettle": art("kettle")}
if PLAN:
    look = Image.new("RGBA", (W, H * 3))
    for i, (page, name) in enumerate(((hall, "inn"), (night, ""), (dawn, "inn_morning"))):
        look.paste(page, (0, i * H))
        for kind, x, y in sorted(LAY.get(name, []), key=lambda row: row[2] - 600 * (row[0] in FLAT)):
            if kind in things:
                one = things[kind]
                look.alpha_composite(one, (x - one.width // 2, i * H + y - one.height + (PROPS[kind][2] if kind in PROPS else 6)))
    look.convert("RGB").save(PLAN)
    sys.exit()

for name, page in (("inn", hall), ("inn_night", night), ("inn_morning", dawn)):
    page.convert("RGB").save(OUT / f"map/{name}.webp", quality=95, method=5)
path = OUT / "props/props.json"
table = json.loads(path.read_text())
for name, one in things.items():
    one.save(OUT / f"props/{name}.png", optimize=True)
    if name in ("inn_bowl", "inn_kettle"):
        continue      # inn.gd 가 계산대 위에 놓습니다
    radius, up = (PROPS[name][1], PROPS[name][2]) if name in PROPS else (0, 6)
    table[name] = {"foot": [one.width // 2, one.height - up], "radius": radius, "cover": False, "see": name in FLAT or radius == 0}
path.write_text(json.dumps(table))
for name in ("bed_hero_sleep", "bed_hero_awake", "bed_hero_sit", "bed_reed_sleep", "bed_reed_awake", "bed_reed_pillow"):
    art(name).save(OUT / f"props/{name}.png", optimize=True)      # 침대에 겹쳐 놓는 그림. 놓는 자리는 inn.gd 에 있습니다

masks = {}
for name, shape in (("inn", FLOOR), ("inn_morning", [(ROOM[0] + x, ROOM[1] + y) for x, y in ATTIC])):
    page = Image.new("L", (W, H), 0)
    pen = ImageDraw.Draw(page)
    pen.polygon(shape, fill=255)
    if name == "inn":
        for bed in PLANTERS:
            pen.polygon(bed, fill=0)
        for box in BLOCKS:
            pen.rectangle(box, fill=0)
    else:      # 계단 구멍은 오른쪽에서만 들어섭니다. 뒤와 왼쪽은 난간이고, 앞은 턱입니다
        x, y = HATCH
        pen.rectangle((x - 104, y - 112, x + 92, y - 94), fill=0)
        pen.rectangle((x - 104, y - 112, x + 44, y + 2), fill=0)
        pen.rectangle((x - 104, y - 12, x + 104, y + 2), fill=0)
    masks[name] = np.array(page) > 0
    Image.fromarray((masks[name][2::4, 2::4]).astype(np.uint8) * 255).save(OUT / f"map/{name}_walk.png", optimize=True)
missing = [row[0] for name, row in PROPS.items() if name not in things]
for name in LAY:
    LAY[name] = [row for row in LAY[name] if row[0] in things]
save_maps(OUT)
spots = {"inn": {"start": HALL["start"], "stairs": (200, 690), **{f["id"]: f["at"] for f in HALL["town"]["folk"] if f["id"] in ("elf", "reed", "kid")}},
         "inn_morning": {"start": MORNING["start"], "reed": (872, 644), **{f"exit{i}": e["at"] for i, e in enumerate(MORNING["exits"])}}}
bad = [f"{name} {who}" for name, row in spots.items() for who, (x, y) in row.items() if not masks[name][y, x]]
if bad:
    sys.exit(f"걸을 수 없는 자리: {bad}")
print("아직 없는 소품:", missing or "없음")
