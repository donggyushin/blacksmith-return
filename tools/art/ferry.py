"""하늘 나룻배의 나루터를 그립니다(기획서 4.7.3). 임시 그림입니다: 땅은 색칠한 것이고, 사람·배·말뚝은 시안과 목표 그림에서 오린 한 장짜리입니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/ferry.py <시안 폴더(round-2026-12-28-journey/codex)> <game/assets 폴더>

나오는 것: map/ferry.png, map/ferry_walk.png, map/ferry.json, ferry/*.png(오린 그림). 놀이는 scripts/world/ferry.gd 입니다.
자리는 나루터가 한 화면에 다 보일 때의 화면 좌표(1280x720)로 적고, M 이 맵의 좌표로 옮깁니다. 왼쪽으로 숲 어귀의 빈터(PEN)가 더 있습니다.
배가 양쪽 절벽의 만(灣)에 들어와 섭니다. 협곡만 건너면 배의 길이(340)만큼 갈 곳이 없어서, 만을 파 480px 을 건너게 했습니다.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
OX, W, H = 660, 2180, 860                            # 나루터 화면의 왼쪽 끝, 맵의 크기. 놀이는 위쪽 720 에서만 하고, 아래쪽은 대화 창에 가려지는 만남 장면에서만 보입니다
VIEW = 720


def M(x, y):
    return [x + OX, y]


# --- 자리와 규칙 ------------------------------------------------------------
WATER = 515                                           # 만의 북쪽 물가
LEFT = [(-OX, 0), (452, 0), (462, 120), (470, 250), (470, WATER), (300, WATER), (300, H), (-OX, H)]
RIGHT = [(990, 0), (W - OX, 0), (W - OX, H), (1140, H), (1140, WATER), (970, WATER), (970, 250), (980, 120)]
PEN = [[210, 300], [640, 292], [742, 300], [742, 392], [640, 420], [632, 672], [218, 672]]      # 숲 어귀의 빈터(맵 좌표). 슬라임은 이 밖으로 나가지 않습니다
WALK_LEFT = [(-455, 285), (-20, 278), (456, 278), (456, WATER - 9), (288, WATER - 9), (288, 712), (0, 712), (0, 430), (-22, 424), (-22, 690), (-455, 690)]
WALK_RIGHT = [(984, 278), (W - OX - 10, 278), (W - OX - 10, 500), (1330, 520), (1290, 690), (1154, 690), (1154, WATER - 9), (984, WATER - 9)]
# 사람들. side 는 어느 편인지(us 우리, orc 오크), who 는 그림의 이름(characters/ 의 인물 시트, 아직 없으면 ferry/ 의 한 장), near·far 는 이쪽과 저쪽에서 설 자리,
# legs 는 배에 앉으면 뱃전에 가려지는 다리의 길이, looks 는 도중에 바뀌는 모습
FOLK = [
    {"id": "reed", "name": "리드", "side": "us", "who": "reed", "near": M(300, 350), "far": M(1012, 478), "legs": 58},
    {"id": "elf", "name": "엘프", "side": "us", "who": "elf", "near": M(240, 452), "far": M(1170, 476), "legs": 60},
    {"id": "priest", "name": "성직자", "side": "us", "who": "priest", "near": M(405, 345), "far": M(1092, 490), "legs": 52},
    {"id": "dad", "name": "오크 아빠", "side": "orc", "who": "orc_dad", "near": M(88, 590), "far": M(1184, 345), "legs": 73, "looks": ["orc_dad_bare"]},
    {"id": "mom", "name": "오크 엄마", "side": "orc", "who": "orc_mom", "near": M(232, 690), "far": M(1082, 320), "legs": 68},
    {"id": "bro", "name": "오크 형", "side": "orc", "who": "orc_brother", "near": M(140, 708), "far": M(1012, 354), "legs": 60},
    {"id": "kid", "name": "오크 막내", "side": "orc", "who": "orc_kid", "near": M(190, 520), "far": M(1296, 420), "legs": 36},
]
# 만남의 대화([누가, 말, 말하기 전에 일어나는 일]. grab 은 막내가 주인공의 대검에 달라붙음). 규칙 둘과 성직자와 엘프의 문답은 기획자가 정한 것이고 나머지는 초안입니다
MEET = [
    ["priest", "머, 멈추세요! 그 금 보이시죠? 금 이쪽은 우리, 저쪽은 오크입니다!"],
    ["hero", "……저 사람은 금 위에 앉아 있는데?"],
    ["elf", "안녕하세요. 이쪽도 저쪽도 볕이 좋아서요."],
    ["priest", "말뚝에 적혀 있습니다. 이 배는 딱 셋이 타야 뜹니다. 둘도 안 되고, 넷도 안 돼요."],
    ["reed", "우리 넷에 오크 넷이라. 그럼 섞어 타면 되겠네."],
    ["priest", "섞다니요! 우리는 같은 편이고 오크는 적이잖아요!"],
    ["elf", "왜 저희는 같은 편이고, 오크는 적이 되는 거죠?"],
    ["priest", "그, 그거야……. 그러니까……."],
    ["reed", "하나만 지키면 돼. 어디서든 오크가 우리보다 많아지면 안 돼. 저쪽이든, 배 위든."],
    ["hero", "어? 이 꼬마는 왜 내 대검에 매달려?", "grab"],
    ["reed", "반했나 보네. 넌 남아서 사슬을 풀어 줘. 저 무거운 걸 풀 사람은 대장장이뿐이야."],
]
# 놀이 도중의 말풍선. 오크의 말은 사람 말이 아닌 소리로만 적습니다
SAY = {
    "steer": ["reed", "네가 타면 사슬은 누가 풀어?"],
    "sign": ["hero", "“셋이 타면 뜬다.”"],
    "few": ["hero", "아직 %s이야. 셋이 타야 떠."],
    "full": ["reed", "좋아, 등불 셋! 사슬을 풀어 줘."],
    "clingy": ["hero", "……대검이 그렇게 좋아?"],
    "calm": ["elf", "저녁을 함께 먹자고 하시네요."],
    "bored": ["hero", "……슬라임? 구경하러 왔나 보네."],
    "landed": ["priest", "저, 저 냄비는 대체 뭡니까!"],
    "stuck": ["hero", "……둘로는 꿈쩍도 안 하네."],
    "short": ["reed", "하나만 더 있으면 되는데!"],
    "read": ["hero", "“셋이 타면 뜬다.” ……‘세 사람’이라고는 안 써 있네?"],
    "idea": ["hero", "꼬마야, 저기서 냄비 들고 기다려. 내가 그쪽으로 몰게!"],
    "afraid": ["reed", "그 녀석, 네 대검을 무서워해! 반대쪽에서 몰아!"],
    "got": ["hero", "잡았다! 이제 셋이야!"],
}
# 다 건너간 뒤의 반전([누가, 말, 말하기 전에 일어나는 일: open 뚜껑을 엶, sway 휘청, bowls 그릇을 나눠 줌, steady 정신을 차림, cheer 모두 신이 남]).
# 엘프와 주인공의 세 마디는 기획서의 것이고 나머지는 초안입니다
FEAST = [
    ["dad", "우르가!", "open"],
    ["priest", "오, 올 것이 왔군요……. 부디, 아프지 않게…….", "sway"],
    ["bro", "쿠르릉!", "bowls"],
    ["priest", "……네? 스튜요?", "steady"],
    ["elf", "말씀드렸잖아요. 저녁을 함께 먹자고 하신다고."],
    ["hero", "……오크 말을 할 줄 알아?!"],
    ["elf", "네. 아무도 묻지 않으셔서요."],
    ["reed", "며칠 만의 따뜻한 밥이네. ……한 그릇 더."],
    ["kid", "꾸우!", "cheer"],
]
SCREAM = {"priest": "으아악! 저, 저 냄비는 뭡니까!", "reed": "이봐, 그 국자 좀 내려놓지?", "hero": "잠깐, 나는 맛없어!"}
ROAR = ["우르가!", "우가우가!", "쿠르릉!", "꾸우!"]
# 같은 배를 자꾸 잘못 태울 때 리드의 귀띔. [몇 번째부터, 밀린 자리("" 는 어디든), 거기 있던 우리 편의 수(0 은 몇이든), 말]. 뒤의 것이 먼저입니다
HINTS = [[
    [3, "near", 1, "우리만 먼저 가면 네가 혼자 남잖아."],
    [3, "near", 2, "우리가 둘이나 타면, 남은 둘이 오크 셋하고 있어야 해."],
    [3, "boat", 0, "배 위에서도 밀리면 안 된다니까."],
    [4, "", 0, "꼭 우리가 먼저여야 해?"],
], [
    [2, "far", 0, "저 꼬마까지 건너가면 저쪽 오크는 넷이야."],
    [3, "far", 0, "꼬마를 내려 줘. 배 곁에서 부르면 내려."],
]]
FERRY = {
    "seats": 3,                                       # 딱 이만큼 타야 뜹니다
    "steer": "hero",                                  # 사슬을 푸는 사람. 맨 마지막 배에만 탑니다
    "steer_far": M(1242, 490),                        # 그 사람이 건너가서 설 자리
    "shy": "kid",                                     # 제 식구가 이쪽에 남아 있는 동안은 타지 않고, 다 건너가면 제가 먼저 올라탑니다
    "boat": {"near": M(480, 600), "far": M(960, 600), "time": 4.0, "back": 2.0},
    "post": M(276, 566), "near_edge": [M(312, WATER - 10), M(452, WATER - 10)], "far_edge": [M(988, WATER - 10), M(1124, WATER - 10)],
    "pot": M(1118, 400),                              # 먼저 건너간 오크들이 냄비를 거는 자리
    "folk": FOLK,
    "slime": {"watch": M(50, 338), "pen": PEN, "trap": [560, 590]},      # 구경하는 자리, 달아나는 빈터, 막내가 냄비를 들고 기다리는 자리. 주인공이 오는 쪽(동쪽)에 있어, 돌아가서 몰아야 합니다
    "view": [M(640, 0)[0], 720, 760, 440, VIEW // 2],   # 나루터를 볼 때와 빈터를 볼 때의 카메라의 x, 주인공의 x 가 어디서 어디까지 가는 동안 옮겨 가는지, 카메라의 y
    "score": {"near": M(214, 90), "far": M(1128, 466)},       # 몇 대 몇인지 띄우는 자리. 저쪽은 오크들의 머리가 화면 끝에 닿아 발치, 곧 우리가 내릴 자리에 띄웁니다. 배는 그 머리 위입니다
    "meet": {"from": M(120, 0)[0], "stand": M(196, 378), "side": M(300, 350), "look": M(430, 455), "talk": MEET},      # 주인공의 x 가 from 을 넘으면 만납니다
    "feast": {"look": M(880, 0)[0], "slime": M(1400, 462), "talk": FEAST},      # 카메라의 x(맵의 오른쪽 끝), 냄비에서 풀려난 슬라임이 노는 자리
    "say": SAY, "scream": SCREAM, "roar": ROAR, "hints": HINTS,
}
PROPS = [["pine%d" % (1 + (i * 3 + i // 4) % 4), 40 + i * 92 + (i * 37) % 30, 226 + (i * 53) % 30, i % 2 == 0, 0.92 + 0.02 * (i % 4)] for i in range(12)]
PROPS += [["pine%d" % (1 + (i * 5) % 4), 84 + i * 96, 150 + (i * 41) % 34, i % 2 == 1, 0.78] for i in range(11)]
PROPS += [["pine%d" % (1 + i % 4), OX + 1024 + i * 96, 232 + (i * 31) % 22, i % 2 == 1, 0.96] for i in range(6)]
PROPS += [["pine%d" % (1 + (i * 3) % 4), OX + 1066 + i * 100, 156 + (i * 29) % 30, i % 2 == 0, 0.8] for i in range(5)]
PROPS += [["spruce1", 70, 420, False, 0.92], ["spruce2", 118, 330, True, 0.92], ["bush1", 160, 560, False, 1], ["bush3", 150, 650, True, 1], ["rock2", 105, 560, False, 1],
          ["bush2", 652, 470, False, 1], ["rock1", 655, 540, True, 1], ["bush4", 648, 600, False, 1], ["rock3", 652, 664, False, 1], ["bush1", 640, 716, True, 1],
          ["bush3", 250, 716, False, 1], ["bush2", 360, 718, True, 1], ["rock4", 460, 716, False, 1], ["bush4", 560, 718, False, 1], ["stump2", 430, 470, False, 1],
          ["rock2", OX + 1350, 560, True, 1], ["bush1", OX + 1420, 520, False, 1], ["bush3", OX + 1340, 660, True, 1], ["bush2", OX + 1500, 540, False, 1]]


# --- 오린 그림 ---------------------------------------------------------------
def poly(size, points):
    im = Image.new("1", size)
    ImageDraw.Draw(im).polygon([tuple(p) for p in points], fill=1)
    return np.array(im)


def save(name, rgba):
    im = Image.fromarray(rgba.astype(np.uint8), "RGBA") if isinstance(rgba, np.ndarray) else rgba
    (OUT / "ferry").mkdir(exist_ok=True)
    im.save(OUT / "ferry" / f"{name}.png")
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
    back = rgba.copy()
    back[..., 3] = np.where(front, 0, rgba[..., 3])
    near = rgba.copy()
    near[..., 3] = np.where(front, rgba[..., 3], 0)
    save("boat_back", back)
    save("boat_front", near)
    lamp = lamps[1]
    lamp[..., 3] = 255 * poly((26, 43), [(8, 2), (15, 2), (19, 6), (19, 15), (20, 18), (23, 24), (23, 32), (20, 37), (15, 40), (8, 40), (4, 37), (1, 32), (1, 24), (4, 18), (5, 15), (5, 5)])
    save("lamp_off", lamp)
    lit = lamp.astype(float)
    bright = lit[..., :3].mean(2, keepdims=True) / 255
    glass = (bright > 0.18) & (np.arange(43)[:, None, None] > 17)      # 유리알 안쪽만 환해지고 검은 살은 남습니다
    lit[..., :3] = np.where(glass, np.clip(np.array([255, 214, 96]) * 0.92 + np.array([60, 90, 150]) * bright, 0, 255), np.clip(lit[..., :3] * 1.1, 0, 255))
    save("lamp_on", lit)


def cut_people():
    family = Image.open(ART / "orc1.png").convert("RGBA")
    inked = np.array(family)[..., 3].any(0)
    part, count = ndimage.label(inked)
    out = []
    for i in range(1, count + 1):
        xs = np.where(part == i)[0]
        one = family.crop((xs[0], 0, xs[-1] + 1, family.height))
        out.append(one.crop(one.getbbox()))
    dad, mom, bro, kid = out
    # 아빠가 등에 진 냄비를 떼어 냅니다. 몸의 윗선은 6배로 키워 보며 짚은 것입니다
    body = np.array(dad).astype(int)
    line = [(0, 257), (0, 150), (4, 128), (8, 118), (15, 109), (25, 98), (34, 92), (38, 79), (50, 77), (56, 79), (57, 75), (52, 65), (64, 67), (62, 55), (65, 47), (78, 41), (84, 40),
            (100, 49), (108, 55), (106, 66), (116, 64), (112, 77), (118, 77), (128, 78), (134, 92), (142, 98), (151, 108), (159, 119), (163, 132), (163, 257)]
    mine = poly(dad.size, line)
    bare = body.copy()
    bare[..., 3] = np.where(mine, body[..., 3], 0)
    save("orc_dad", Image.open(ART / "orc_dad.png").convert("RGBA"))
    bare = Image.fromarray(bare.astype(np.uint8), "RGBA")
    save("orc_dad_bare", bare.crop(bare.getbbox()))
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
    save("pot", pot)
    stew = pot.copy()                                 # 뚜껑을 연 냄비
    a = np.array(stew)
    a[:27, :, 3] = 0
    stew = Image.fromarray(a, "RGBA")
    draw = ImageDraw.Draw(stew)
    draw.ellipse((13, 14, 137, 44), fill=(58, 48, 60, 255), outline=(24, 18, 26, 255), width=2)
    draw.ellipse((22, 19, 128, 41), fill=(172, 98, 44, 255), outline=(96, 50, 26, 255), width=2)
    for x, y, r, color in ((44, 30, 6, (226, 150, 62)), (70, 25, 5, (238, 196, 110)), (92, 33, 7, (206, 70, 44)), (110, 27, 4, (120, 164, 70)), (60, 35, 4, (120, 164, 70)), (80, 29, 4, (226, 150, 62))):
        draw.ellipse((x - r, y - r * 0.6, x + r, y + r * 0.6), fill=color + (255,))
    save("pot_open", stew)
    small = pot.resize((64, 52), Image.LANCZOS)
    a = np.array(small)
    a[..., 3] = np.where(a[..., 3] > 120, 255, 0)
    save("pot_small", a)
    save("orc_mom", mom)
    save("orc_brother", bro)
    save("orc_kid", kid)
    for name, sheet in (("elf", "elf7_a"), ("priest", "priest1"), ("slime", "slime1")):
        save(name, Image.open(ART / f"{sheet}.png").convert("RGBA"))


def size_of(who):
    """[키, 너비]. 인물 시트가 있으면 남쪽을 보고 선 첫 장에서, 없으면 오린 그림에서 잽니다."""
    sheet = OUT / f"characters/{who}/idle.png"
    if not sheet.exists():
        return list(Image.open(OUT / f"ferry/{who}.png").size)[::-1]
    sheet = Image.open(sheet).convert("RGBA")
    cell = sheet.height // 8
    box = sheet.crop((0, 0, cell, cell)).getbbox()
    return [200 + (cell - 256) // 2 - box[1], box[2] - box[0]]


def cut_things(view):
    post = np.array(view)[300:374, 457:490].astype(int)
    r, g, b = post[..., 0], post[..., 1], post[..., 2]
    sky = (b >= r) & ((r * 3 + g * 6 + b) / 10 > 60)
    keep = poly((33, 74), [(4, 6), (10, 2), (24, 2), (29, 8), (29, 24), (32, 27), (32, 40), (29, 44), (29, 68), (24, 72), (9, 72), (4, 68), (4, 44), (1, 40), (1, 27), (4, 24)])
    save("post", np.dstack([post, np.where(keep & ~sky, 255, 0)]))
    ladle = Image.new("RGBA", (18, 58))
    d = ImageDraw.Draw(ladle)
    d.line([(9, 14), (9, 57)], fill=(60, 44, 36, 255), width=6)
    d.line([(9, 14), (9, 56)], fill=(196, 160, 110, 255), width=2)
    d.ellipse((0, 0, 17, 15), fill=(214, 220, 230, 255), outline=(50, 44, 56, 255), width=2)
    save("ladle", ladle)
    bowl = Image.new("RGBA", (34, 20))
    d = ImageDraw.Draw(bowl)
    d.pieslice((1, -14, 32, 18), 0, 180, fill=(168, 112, 62, 255), outline=(60, 36, 24, 255), width=2)
    d.rectangle((0, 1, 33, 5), fill=(208, 154, 96, 255), outline=(60, 36, 24, 255))
    save("bowl", bowl)


# --- 땅 -----------------------------------------------------------------------
def blocks(rng, size, cell, octaves=4):
    """도트에 맞춘 구름무늬. cell 은 한 칸의 px."""
    w, h = size[0] // cell + 1, size[1] // cell + 1
    out = np.zeros((h, w), np.float32)
    for o in range(octaves):
        n = 2 ** (o + 2)
        small = rng.random((max(2, h * n // 256 + 2), max(2, w * n // 256 + 2)), dtype=np.float32)
        out += cv2.resize(small, (w, h), interpolation=cv2.INTER_CUBIC) / 2 ** o
    out = (out - out.min()) / (out.max() - out.min())
    return out.repeat(cell, 0).repeat(cell, 1)[:size[1], :size[0]]


def tones(field, colors, cuts):
    out = np.zeros(field.shape + (3,), np.float32)
    out[:] = colors[0]
    for color, cut in zip(colors[1:], cuts):
        out[field > cut] = color
    return out


def paint(view):
    rng = np.random.default_rng(11)
    # 협곡은 목표 그림의 하늘에서 배가 있던 띠를 빼고 이어 붙입니다. 멀리 있는 것이라 조금 흐릿합니다
    strip = np.array(view)[:, 492:884].astype(np.float32)
    k = 1.32
    top, low = strip[:218], strip[392:]
    wide = int(strip.shape[1] * k)
    top = cv2.resize(top, (wide, int(218 * k)), interpolation=cv2.INTER_LINEAR)
    low = cv2.resize(low, (wide, int(low.shape[0] * k)), interpolation=cv2.INTER_LINEAR)
    lap = 36
    fade = np.linspace(0, 1, lap)[:, None, None]
    sky = np.concatenate([top[:-lap], top[-lap:] * (1 - fade) + low[:lap] * fade, low[lap:]])[:VIEW]
    sky = cv2.resize(sky, (wide, VIEW))
    sky = np.concatenate([sky, sky[VIEW - 1:2 * VIEW - H - 1:-1]])      # 아래로는 거울처럼 이어 갑니다
    image = np.zeros((H, W, 3), np.float32)
    x0 = OX + 720 - wide // 2
    for x in range(W):                                # 양옆의 절벽 밑까지 거울처럼 이어 갑니다
        i = (x - x0) % (2 * wide)
        image[:, x] = sky[:, i if i < wide else 2 * wide - 1 - i]
    image = image * 0.94 + np.array([190, 214, 240]) * 0.06

    land = poly((W, H), [(x + OX, y) for x, y in LEFT]) | poly((W, H), [(x + OX, y) for x, y in RIGHT])
    # 절벽의 벽. 남쪽을 보는 가장자리 밑으로 바위가 드러납니다
    rock = blocks(rng, (W, H), 3)
    streak = np.tile(rng.random((1, W // 5 + 1), dtype=np.float32), (H, 1)).repeat(5, 1)[:, :W]
    face = np.zeros((H, W), np.float32)
    for y in range(1, H):
        face[y] = np.where(land[y - 1] & ~land[y], 1.0, np.where(land[y], 0.0, np.maximum(0.0, face[y - 1] - 1 / 190)))
    side = ndimage.distance_transform_edt(~land) < 13
    cliff = tones(rock * 0.55 + streak * 0.45, [(66, 58, 78), (92, 80, 98), (124, 108, 118), (152, 134, 134)], [0.36, 0.52, 0.68])
    cover = np.clip(face * 1.7, 0, 1)
    image = image * (1 - cover[..., None]) + cliff * (0.55 + 0.45 * face[..., None]) * cover[..., None]
    image[side & ~land] = cliff[side & ~land] * 0.72
    grass = tones(blocks(rng, (W, H), 4), [(96, 142, 66), (110, 158, 74), (124, 172, 84), (138, 184, 94)], [0.34, 0.5, 0.7])
    specks = blocks(rng, (W, H), 2, 6)
    grass[specks > 0.86] = (166, 204, 112)
    walk = poly((W, H), [(x + OX, y) for x, y in WALK_LEFT]) | poly((W, H), [(x + OX, y) for x, y in WALK_RIGHT])
    deep = ndimage.distance_transform_edt(~walk)
    grass *= (1 - 0.42 * np.clip(deep / 60, 0, 1))[..., None]      # 들어갈 수 없는 숲은 어둡습니다
    # 사람이 다닌 흙길: 숲 어귀에서 뱃전까지, 건너편에서 동쪽으로
    path = Image.new("L", (W, H))
    d = ImageDraw.Draw(path)
    for points in ([(330, 470), (560, 350), (740, 350), (880, 410), (990, 482), (1080, 488)], [(OX + 1010, 486), (OX + 1180, 420), (OX + 1330, 384), (W, 380)]):
        d.line(points, fill=255, width=62, joint="curve")
    trail = cv2.GaussianBlur(np.array(path).astype(np.float32) / 255, (0, 0), 9) + (blocks(rng, (W, H), 4) - 0.5) * 0.6
    dirt = tones(blocks(rng, (W, H), 3), [(188, 148, 98), (204, 166, 114), (218, 184, 132)], [0.42, 0.62])
    grass[trail > 0.5] = dirt[trail > 0.5]
    image[land] = grass[land]
    rim = land & (ndimage.distance_transform_edt(land) < 4)
    image[rim] = (62, 88, 46)
    for _ in range(170):                              # 풀숲의 작은 꽃
        x, y = int(rng.integers(150, W - 20)), int(rng.integers(262, H - 8))
        if land[y - 2:y + 5, x - 2:x + 5].all() and trail[y, x] < 0.3:
            color = [(255, 246, 236), (250, 214, 96), (206, 176, 236)][int(rng.integers(3))]
            image[y:y + 2, x - 2:x + 4] = color
            image[y - 2:y + 4, x:x + 2] = color
    # 성직자가 땅에 그은 금. "우리"와 "오크"의 자리를 가릅니다
    chalk = Image.new("L", (W, H))
    ImageDraw.Draw(chalk).line([tuple(M(8, 398)), tuple(M(120, 420)), tuple(M(236, 462)), tuple(M(290, 500))], fill=255, width=5, joint="curve")
    dust = (np.array(chalk) > 0) & (rng.random((H // 2 + 1, W // 2 + 1)).repeat(2, 0).repeat(2, 1)[:H, :W] > 0.16)
    image[dust] = (244, 240, 226)
    return np.clip(image, 0, 255).astype(np.uint8), walk


if __name__ == "__main__":
    target = Image.open(ART / "view3_ferry.png").convert("RGB")
    cut_boat(target)
    cut_people()
    cut_things(target)
    ground, open_ = paint(target)
    Image.fromarray(ground).save(OUT / "map/ferry.png")
    Image.fromarray((open_[::4, ::4] * 255).astype(np.uint8)).save(OUT / "map/ferry_walk.png")
    for one in FOLK:                                  # 설 자리가 땅 위인지
        one["size"] = {who: size_of(who) for who in [one["who"]] + one.pop("looks", [])}
        for spot in (one["near"], one["far"]):
            assert open_[int(spot[1]), int(spot[0])], f"{one['name']}의 자리가 땅 밖입니다: {spot}"
    json.dump({"picture": "ferry.png", "walk": "ferry_walk.png", "sky": "fbf6f2", "music": ["skye_cuillin", -7.5, 8.0], "size": [W, H], "start": [470, 372], "zones": {},
               "great": True, "guest": ["reed", 580, 352], "ferry": FERRY, "exits": [{"at": [W - 40, y], "near": 46, "to": ""} for y in (330, 380, 430)],
               "fights": [], "items": [], "props": PROPS}, open(OUT / "map/ferry.json", "w"), ensure_ascii=False, separators=(",", ":"))
    print("만들었습니다", (W, H))
