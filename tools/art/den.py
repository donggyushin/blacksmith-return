"""도적 소굴의 가장 깊은 곳, 큰 공터를 그립니다(기획서 4.7.1). 땅과 벽은 첫 방과 같이 cave_ground.py 가 그립니다.

    uv run --no-project --with pillow --with numpy --with scipy --with opencv-python-headless \
        python tools/art/den.py <굴의 그림 폴더> <내보낼 폴더>

나오는 것: den.png, den_walk.png, den.json 과, 맨손으로 돌아온 같은 공터의 den_back_walk.png, den_back.json(땅 그림은 den.png 를 함께 씁니다). 졸개, 소품, 대사의 자리는 모두 이 파일의 표에서 고칩니다.
한가운데는 비워 둡니다. 졸개와 싸우고, 이어서 우두머리와 싸울 자리입니다. 북쪽 길에서 우두머리가 나타납니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from cave_ground import paint, smooth  # noqa: E402
from sneak_plan import ARC, RADIUS, SQUASH, TURN, Plan, around, gap, gaze_at, save_half  # noqa: E402

ART, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H = 2600, 2200
ROOMS = [
    [(1175, 1600), (1425, 1600), (1410, 1900), (1430, 2260), (1170, 2260), (1190, 1900)],                # 첫 방에서 올라오는 길
    [(330, 1180), (400, 900), (620, 730), (960, 650), (1300, 630), (1660, 650), (1990, 735), (2200, 910), (2270, 1190),
     (2180, 1450), (1930, 1630), (1560, 1720), (1300, 1735), (1040, 1720), (660, 1620), (420, 1440)],     # 큰 공터
    [(1185, 760), (1200, -60), (1400, -60), (1415, 760)],                                                # 우두머리의 자리로 가는 북쪽 길
]
START = [1300, 2090]
MOUTH = [1300, 1700]                                  # 공터의 어귀. 쓰러지면 여기서 다시 합니다
FIRE = [900, 1010]
CHIEF = [1300, 730]                                  # 우두머리가 나타나는 자리. 북쪽 길의 어귀입니다
CHIEF_RETRY = [1300, 1420]                           # 우두머리에게 쓰러지면 공터 한가운데에서 다시 합니다
# 한가운데는 천장 틈으로 드는 달빛(아래의 lamps)이 비춥니다
BRAZIERS = [[1080, 700], [1520, 700], [470, 1220], [2130, 1220], [980, 1660], [1620, 1660]]
# 졸개 [종류, x, y]. 모닥불에 둘러앉아 있습니다. SIT 는 같은 차례로 앉아서 보는 쪽입니다(왼쪽은 그림을 뒤집음)
FOES = [["sword", 745, 1050], ["sword", 1058, 1056], ["sword", 838, 912], ["bow", 992, 902], ["bow", 1190, 948]]
SIT = [[1, 0], [-1, 0], [0, 1], [-1, 0], [-1, 0]]
# 우두머리와의 첫 만남(기획서 4.7.1 의 초안. 문장은 기획자와 더 다듬습니다). [누가, 말, 함께 띄울 일러스트 컷]
# 누가: scripts/story/names.gd 의 열쇠. 말이 비어 있으면 컷만 잠깐 보입니다.
TALK = [
    ["hero", "부하들은 다 재워 뒀어. 이불까지는 못 덮어 줬고."],
    ["chief", "애송이 하나한테 이 꼴이라니."],
    ["hero", "근데 그 검, 아저씨한테 영 안 어울린다. 어디서 났어?"],
    ["chief", "12년 전, 불타는 대장간에서.", "chief"],
    ["chief", "이걸 만든 자는 거기서 죽었지.", "that_night"],
    ["", "", "child"],
    ["hero", "……알아. 우리 아버지거든.", "now"],
    ["chief", "아들이 살아 있었나. 그럼 아비의 검에 죽어라."],
]

# 우두머리가 무릎을 꿇은 뒤의 연출에 나오는 말(초안. 문장은 기획자와 정합니다. last 는 기획서 4.7.1 의 것).
# at: 장면을 펼칠 자리(우두머리가 서는 곳. 주인공은 그 아래에 서고, 아래쪽으로 날아갑니다. 그 길에 소품이 없어야 합니다).
# win: 이긴 줄 안 주인공, unleash: 불을 모두 풀기 전의 우두머리, last: 정신을 잃는 주인공이 듣는 말, cut: 그 말과 함께 뜨는 일러스트 컷(덴 손).
OVER = {
    "at": [1320, 830],
    "win": [["hero", "하아…… 끝났어. 그 검, 이제 돌려줘."]],
    "unleash": [["chief", "……십이 년 만이군. 이 검을 끝까지 푸는 건."]],
    "last": [["chief", "네 아비는 이걸 어떻게 쥐었지."]], "cut": "hand",
    "to": "jail",                                     # 제목 뒤에 이어질 맵
}

# 우두머리가 모습을 드러내는 동안의 곡([이름, 음량, 되돌아갈 초]). 첫 만남(reveal)과 돌아오는 장면(COMEBACK)이 함께 씁니다
ENTRANCE = ["the_summoning", -6.0, 6.0]
FIGHTS = [{
    "name": "den", "enemies": FOES, "retry": MOUTH, "wake_y": 1590, "music": ["juggernaut", -7.0, 6.0],
    # 다시 할 때는 이미 일어나 있고, 다가가면 바로 덤빕니다
    "scene": {
        "from": [1300, 1600], "near": 150, "look": [950, 890], "sit": SIT,
        "chat": [[0, "그래서 그 상인이 뭐랬는 줄 알아?", 2.0, 0], [1, "살려만 달라 그랬겠지. 다들 똑같아.", 2.1, 0], [2, "크하하! 자자, 하겐 두목 오시기 전에 더 따라!", 2.5, 1]],
        "notice": [[3, "……잠깐.", 1.0], [0, "웬 놈이지?", 1.4]],
        "reply": [["이거 귀찮게 됐네.", 1.6, [-0.7, 0.7]], ["조용히 지나가려고 했는데.", 1.8, [-1, 0]]],
    },
    "lines": [[1, "뭘 중얼거리는 거야! 잡아!", 0.9]],
}, {
    # 우두머리와의 첫 싸움(기획서 4.7.1). 졸개를 모두 물리치면 북쪽 길 앞에 나타나고, 다가가거나 베면 싸움이 시작됩니다.
    # 쓰러지면 이 싸움부터 다시 하고, 등장 연출과 대화는 되풀이하지 않습니다
    "name": "chief", "enemies": [["chief", *CHIEF]], "retry": CHIEF_RETRY, "wake_near": 460, "reveal": True, "entrance": ENTRANCE, "talk": TALK, "overpower": OVER, "music": ["goliath", -7.0, 6.0],
}]
# 소품 [그림, x, y, 뒤집기, 밝기]. 앉는 통나무는 앉은 사람보다 조금 뒤에 놓습니다
PROPS = [["den_campfire", FIRE[0], FIRE[1], False, 1]] + [["den_log_seat", x, y - 6, i % 2 == 1, 1] for i, (_, x, y) in enumerate(FOES)] + [
    ["den_table", 640, 900, False, 1], ["den_weapon_rack", 830, 745, False, 1], ["den_loot", 1830, 765, False, 1], ["den_loot", 560, 1000, True, 1],
    ["den_banner", 1150, 715, False, 1], ["den_banner", 1450, 715, True, 1],
    ["cave_bedroll", 480, 1080, False, 1], ["cave_barrel", 730, 800, False, 1], ["cave_crates_big", 2030, 850, False, 1], ["cave_crates", 1700, 720, True, 1],
    ["cave_barrel", 2140, 980, True, 1], ["cave_cart", 2080, 1410, True, 1], ["cave_bedroll", 1960, 1530, True, 1], ["cave_crates", 520, 1470, False, 1],
    ["cave_pillar1", 400, 1330, False, 1], ["cave_pillar2", 2210, 1090, True, 1], ["cave_boulder1", 760, 1600, False, 1], ["cave_boulder2", 1840, 1610, True, 1],
    ["cave_stalagmite1", 420, 960, False, 1], ["cave_stalagmite2", 2190, 1330, True, 1], ["cave_rock1", 620, 1560, False, 1], ["cave_rock3", 1130, 1690, True, 1],
    ["cave_rock2", 1470, 1690, False, 1], ["cave_rock4", 1990, 780, True, 1]]
ITEMS = [["potion", 2060, 1130], ["potion", 560, 1330]]
# 말하며 막는 자리(cave.py 의 BARRED 와 같음). 남쪽은 첫 방에서 들어온 길이고, 북쪽 굴은 싸우는 동안에만 닿을 수 있습니다. 둘 다 길의 끝보다 2px 바깥이라 싸움의 땅은 그대로입니다. 말은 모루의 혼잣말입니다(초안)
SOUTH = [1290, 4150, 2000]
BARRED = [{"edge": SOUTH, "alone": "(여기까지 와서 돌아갈 순 없지.)"}, {"edge": [1298, -1362, 2000], "alone": "(지금은 등을 보이면 안 돼.)"}]

# --- 돌아온 공터(den_back) --------------------------------------------------------
# 우두머리에게 진 뒤, 맨손으로 T자 굴(fork.py)의 줄기를 내려와 북쪽 길로 들어섭니다(기획서 4.7 의 4번 "검을 식히는 자리").
# 대검은 우두머리가 놓친 그 자리에 그대로 있습니다: 연출(Ending.overpower)이 끝날 때 우두머리가 서 있던 자리의 발밑입니다. OVER 의 at 을 옮기면 함께 고칩니다
SWORD = [1320, 1364]
RETRY = [1300, 560]                                   # 잡히면 여기서 다시 합니다. 북쪽 길의 안쪽이라 아무에게도 보이지 않습니다
FLAIL_REFUGE = [1262, 1990]                            # 철퇴를 든 우두머리와 싸우는 동안 리드가 물러나 있는 자리. 쇠공이 닿지 않는 남쪽 길입니다
REACH = [1300, 1262]                                  # 숨어들어 닿을 자리. 대검의 북쪽 곁입니다
# 뒤에 숨을 큰 물건 [그림, x, y, 뒤집기, 밝기]. 싸움이 끝난 뒤 졸개들이 옮겨 놓은 짐입니다
COVERS = [["crates_big", 1180, 930, False, 1], ["cart", 1440, 1010, False, 1], ["crates_big", 1235, 1130, True, 1]]
# 대검을 지키는 보초 [종류, x, y, 무리, 두리번거리는 차례]. 리드가 말을 걸기 전에는 두 명이 늘 북쪽을 살펴, 혼자서는 다가갈 수 없습니다
GUARDS = [
    ["sword", 1120, 1370, 0, [[276, 2.0], [264, 1.2]]],
    ["sword", 1490, 1370, 0, [[264, 2.0], [276, 1.2]]],
    ["sword", 1215, 1500, 0, [[205, 2.0], [190, 1.4]]],
    ["sword", 1420, 1500, 0, [[335, 2.0], [350, 1.4]]],
]
CYCLE = 16.0                                          # 등을 돌린 뒤의 한 바퀴(초). 보초마다 같아야 돌아보는 때가 어긋나지 않습니다


def peek(rest, side, *turns):
    """등을 돌리고(rest 쪽) 있다가 정해진 때에만 돌아보는 차례. turns 는 [돌아서기 시작하는 때, 볼 쪽, 머무는 초]. 언제나 side 쪽을 거쳐 돕니다."""
    out, now = [], 0.0
    for start, way, hold in turns:
        turn = (abs(gap(rest, side)) + abs(gap(side, way))) / TURN
        out += [[rest, round(start - now, 3)], [side, 0], [way, hold], [side, 0]]
        now = start + turn * 2 + hold
    return out + [[rest, round(CYCLE - now, 3)]]


# 리드가 말을 거는 동안의 차례. GUARDS 와 같은 차례입니다. 등을 돌린 동안에는 모두 똑바로 남쪽(90)을 보고, 뒤를 돌아볼 때는
# 대검의 반대쪽(바깥쪽)으로 돌아, 바닥의 시야가 대검에 한 번도 걸치지 않습니다. 걸치면 다가가도 되는지 알 수 없습니다(기획자, 2026-12-26. 아래에서 검사합니다)
AWAY = 90
LURED = [peek(AWAY, 180, [3.8, 285, 1.2], [10.2, 285, 1.2]), peek(AWAY, 0, [0.7, 255, 1.2], [6.9, 255, 1.2]), peek(AWAY, 180), peek(AWAY, 0)]
CATCH = [1303, 1350, 128]                             # 이 안에 들어서면 대검에 닿은 것입니다
# 리드가 보초들의 등을 돌려 놓는 놀이(scripts/world/lure.gd). chat 은 [때, 누가(guest 리드 또는 보초의 차례), 말, 보이는 초]이고, 돌아보는 때(LURED)와 맞춥니다.
# 문장은 모두 초안입니다
LURE = {
    "beckon": "여기 있어. 내가 저 녀석들 등을 돌려 놓을게.", "watch": LURED, "goal": CATCH, "again": [CYCLE, CYCLE * 3],
    "chat": [
        [0.0, "guest", "형님들, 고생 많으십니다.", 2.0], [2.4, 2, "어, 리드. 죄수는 어쩌고?", 2.0], [4.8, "guest", "푹 자던데요. 근데 저 검, 아직도 뜨겁습니까?", 2.8],
        [8.0, 3, "말도 마. 장갑을 두 짝이나 태워 먹었어.", 2.6], [12.2, 0, "……방금 무슨 소리 안 났어?", 1.8], [14.1, "guest", "쥐겠죠. 여기 쥐 많잖아요.", 2.0],
        [17.4, 2, "우두머리 손은 좀 어떻대?", 2.2], [19.8, "guest", "퉁퉁 부었죠. 숟가락도 못 듭니다.", 2.4], [22.6, 3, "크하하! 그럼 밥은 누가 먹여?", 2.2],
        [25.2, "guest", "그건 형님들이 정하셔야죠.", 2.2], [34.7, 1, "뒤가 자꾸 서늘한데…….", 2.0], [37.0, "guest", "기분 탓입니다. 자, 이쪽 보세요, 이쪽.", 2.6]],
}
# 들켰을 때 리드가 둘러대는 말(초안). 짜임은 burrow.py 의 EXCUSES 와 같습니다
EXCUSES = [
    [["guard", "어? 저놈, 감옥에 있던 놈이잖아!", 1.7], ["guest", "검 구경 한번 시켜 주려고요. 마지막 소원이랍니다.", 2.4], ["guard", "……별 소원이 다 있네. 저리 치워.", 1.7]],
    [["guard", "저놈 또 왔어!", 1.3], ["guest", "한 번 더 보고 싶답니다. 취향이 독특해서요.", 2.2], ["guard", "……한 번만 더 오면 너도 가둔다.", 1.7]],
]
BUSTED = "둘 다 감옥으로 끌고 가!"
# 대검을 쥐는 장면(scripts/world/grasp.gd). at 은 주인공이 서는 자리(자루의 뒤), aside 는 그것을 본 리드의 속말입니다(기획자가 정함, 2026-12-26).
# 이 장면의 말은 이것 하나뿐입니다. 주인공도 장갑이 견딜지 모르고 쥐는 것이라, 쥔 뒤에 까닭을 설명하지 않습니다.
# cut 은 자루를 쥐는 순간의 일러스트 컷이고, refuge 는 싸우는 동안 리드가 물러나 있는 자리입니다
GRASP = {
    "at": [1386, 1326], "aside": "(아직 뜨거울 텐데…….)", "cut": "grip", "refuge": [1040, 1610],
}
# 보초들을 이기면 우두머리가 철퇴를 들고 돌아오는 장면(scripts/world/comeback.gd). 대사는 기획자가 고른 것입니다(2026-12-27, 기획서 14장의 57번).
# hear 는 사슬 소리를 들은 리드의 말, way 는 우두머리가 북쪽 어둠에서 걸어 나와 서는 자리까지의 길(상자와 수레의 사이로 지나갑니다),
# hero, mate 는 두 사람이 서는 자리입니다. 우두머리가 대검을 놓친 자리를 사이에 두고 마주 섭니다.
# talk 는 [누가, 말, 말하기 전에 일어나는 일]: raise(대검을 치켜들자 불이 솟음), turn(우두머리가 리드를 봄), hush(조용해지며 다가감), loud(돌아옴).
# shout 는 싸움이 시작되며 리드가 물러나다 외치는 말입니다. 이 싸움은 멀리 있을수록 위험합니다
COMEBACK = {
    "entrance": ENTRANCE,
    "hear": "……쉿. 사슬 소리야. 그 양반, 철퇴를 꺼냈네.",
    "way": [[1300, 330], [1300, 780], [1307, 960], [1365, 1110], [1395, 1240]], "hero": [1325, 1445], "mate": [1228, 1465],
    "talk": [
        ["chief", "네 아비도, 너도. 그걸 어떻게 쥐는 거지."], ["hero", "이렇게.", "raise"],
        ["chief", "……리드. 그놈은 네가 지키겠다고 했을 텐데.", "turn"], ["reed", "지키고 있잖습니까, 바로 옆에서. 받을 빚도 좀 있고요."],
        ["chief", "네놈한테 빚진 기억은 없다."], ["reed", "……기억 못 할 줄 알았어.", "hush"], ["hero", "좋아. 선배는 빚 받고, 나는 내 칼 받고.", "loud"],
    ],
    "shout": "떨어지면 더 아파! 안으로 파고들어!",
}
# 철퇴를 든 우두머리를 이기면 이어지는 장면(scripts/world/lockup.gd 의 take). 두 마디 뒤에 어두워지고, 사슬을 끄는 소리와 철창 소리 뒤에 to 맵이 열립니다.
# 이어지는 말은 jail.py 의 LOCKUP 에 있습니다. 문장은 초안입니다
DEFEAT = {"talk": [["chief", "……죽여라."], ["hero", "싫어. 방 하나 비었잖아. 내가 쓰던 데."]], "to": "jail_back"}
BACK = {
    "start": [1300, 300], "reed": [1300, 420],
    # 리드가 앞장서는 길 [x, y, 멈춤]. 북쪽 길의 어귀에서 주인공을 기다렸다가, 서쪽으로 돌아 보초들의 앞(남쪽)에 섭니다
    "lead": [[1300, 700, 1], [1130, 830, 0], [930, 1130, 0], [960, 1430, 0], [1130, 1620, 0], [1310, 1640, 0]], "pace": 260,
    # 달아오른 대검: 불티가 오르는 칼날의 두 끝
    "hot": [[1212, 1356], [1372, 1334]],
    # 우두머리가 마지막에 내려찍은 자리의 금 [x, y, 뻗는 쪽 x, y, 길이]. 연출과 같은 값입니다
    "cracks": [[1320, 934, 0, 1, 210]],
    # 남쪽 길의 끝. 싸우는 동안 그 길에 물러나 있는 리드가 말하며 막습니다(초안)
    "barred": [{"edge": SOUTH, "ask": "지금 나가면 등에 맞아."}],
    "lamps": [[1300, 1345, 760, 1.5, "ff5a1a"], [1290, 1350, 300, 1.2, "ff8a3a"]],
    "props": [[f"cave_{c[0]}", *c[1:]] for c in COVERS] + [["den_greatsword", *SWORD, False, 1], ["den_glove", 1432, 1312, False, 1.8], ["den_glove2", 1186, 1412, False, 1.8], ["den_tongs", 1400, 1428, False, 1.3]],
}

image, walk = paint(ART, (W, H), ROOMS)
X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
deep = (abs(X - 1300) < 260) & (Y < 480)              # 북쪽 길은 안으로 들어갈수록 어둠에 잠깁니다
image = np.where(deep[..., None], image * (0.06 + 0.94 * smooth(Y, 150, 470))[..., None], image)
back = walk.copy()                                    # 돌아온 공터는 북쪽 길로 들어섭니다
walk[(abs(X - 1300) < 260) & (Y < 640)] = 0           # 우두머리가 나오기 전에는 들어가지 못합니다

# 돌아온 공터의 검사: 리드가 등을 돌려 놓기 전에는 갈 길이 없고, 돌려 놓은 뒤에는 언제 나서도 있어야 합니다
BIG = [p for p in PROPS if p[0][5:] in RADIUS]
SMALL = [p for p in PROPS if p not in BIG and p[0] not in ("den_campfire", "den_log_seat", "cave_bedroll")]
hides, fires = COVERS + [[p[0][5:], *p[1:]] for p in BIG], BRAZIERS + [FIRE]
alone = Plan(back, hides, fires, SMALL, GUARDS, margin=12)
plan = Plan(back, hides, fires, SMALL, [[*g[:4], w] for g, w in zip(GUARDS, LURED)], margin=12)
HERE = BACK["lead"][0][:2]                            # 리드가 떠나는 자리. 여기서 나섭니다
ghost, stuck = plan.ghost(HERE, REACH)
if "--plan" in sys.argv:
    save_half(plan.picture(ghost, stuck), OUT / "den_back_plan.png")
    alone.measure("리드 없이", HERE, REACH)
    plan.measure("등을 돌린 뒤", HERE, REACH)
wrong = [f"돌아온 공터의 {name} {spot} 이 {hit} 에 닿습니다" for name, spot in [("start", BACK["start"]), ("reed", BACK["reed"]), ("RETRY", RETRY), ("REACH", REACH), ("refuge", GRASP["refuge"]), ("flail_refuge", FLAIL_REFUGE)] if (hit := plan.touches(spot))]
wrong += plan.trip([BACK["reed"]] + BACK["lead"])
after = Plan(back, hides, fires, SMALL, [], margin=12)      # 보초들을 이긴 뒤의 장면이라 보초는 없습니다
wrong += [f"돌아오는 장면의 {name} {COMEBACK[name]} 이 {hit} 에 닿습니다" for name in ("hero", "mate") if (hit := after.touches(COMEBACK[name]))]
wrong += [w.replace("리드의", "돌아오는 우두머리의") for w in after.trip(COMEBACK["way"])]
wrong += [f"{name} {spot} 이 보초 {alone.watched(spot)} 에게 보입니다" for name, spot in [("RETRY", RETRY), ("리드가 떠나는 자리", HERE)] if alone.watched(spot)]
if any(abs(around(w) - CYCLE) > 0.01 for w in LURED):
    wrong.append("LURED 의 한 바퀴가 서로 다릅니다")
for i, (_, x, y, *_rest) in enumerate(GUARDS):          # 리드가 말을 거는 동안 시야가 대검에 걸치지 않는지
    for sx, sy in BACK["hot"]:
        way = np.degrees(np.arctan2((sy - y) / SQUASH, sx - x))
        if any(abs(gap(gaze_at(LURED[i], t), way)) < ARC / 2 for t in np.arange(0, CYCLE, 0.05)):
            wrong.append(f"보초 {i} 의 시야가 대검 {[sx, sy]} 에 걸칩니다")
for phase in np.arange(0, CYCLE, 3.0):
    if alone.ghost(HERE, REACH, phase=phase, most=300)[0]:
        wrong.append(f"리드 없이도 {phase:.0f}초에 나서면 대검까지 갈 수 있습니다")
    if not plan.ghost(HERE, REACH, phase=phase, most=300)[0]:
        wrong.append(f"등을 돌린 뒤에도 {phase:.0f}초에 나서면 갈 길이 없습니다")
if wrong:
    sys.exit("\n".join(wrong))
OUT.mkdir(exist_ok=True)
Image.fromarray(np.clip(image, 0, 255).astype(np.uint8)).save(OUT / "den.png", compress_level=6)
Image.fromarray((walk[2::4, 2::4] > 0).astype(np.uint8) * 255).save(OUT / "den_walk.png", optimize=True)
json.dump({"picture": "den.png", "walk": "den_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": START, "zones": {},
           "braziers": BRAZIERS, "campfires": [FIRE], "lamps": [[1300, 2230, 700, 0.45, "8c93c0"], [1330, 1210, 1500, 0.62, "a9b8ea"], [1300, 330, 620, 0.55, "ff7a3a"]],
           "music": ["drums_of_the_deep", -1.0, 8.0], "barred": BARRED, "fights": FIGHTS, "items": ITEMS, "props": PROPS},
          open(OUT / "den.json", "w"), ensure_ascii=False, separators=(",", ":"))
Image.fromarray((back[2::4, 2::4] > 0).astype(np.uint8) * 255).save(OUT / "den_back_walk.png", optimize=True)
LAMPS = json.load(open(OUT / "den.json"))["lamps"]
json.dump({"picture": "den.png", "walk": "den_back_walk.png", "sky": "464058", "lit": True, "size": [W, H], "start": BACK["start"], "face": [0, 1], "zones": {},
           "braziers": BRAZIERS, "campfires": [FIRE], "lamps": LAMPS + BACK["lamps"],
           # 곡은 새 굴, T자 굴과 같은 임시 곡입니다
           "music": ["drums_of_the_deep", -4.0, 8.0], "unarmed": True, "guest": ["reed", *BACK["reed"]], "lead": BACK["lead"], "pace": BACK["pace"], "ghost": ghost,
           "hot": BACK["hot"], "cracks": BACK["cracks"], "barred": BACK["barred"], "exits": [], "items": [], "props": PROPS + BACK["props"],
           "fights": [{"name": "den_back", "sneak": True, "caught": True, "enemies": GUARDS, "retry": RETRY, "excuses": EXCUSES, "busted": BUSTED, "lure": LURE, "grasp": GRASP},
                      # 대검을 쥔 뒤의 싸움. 쓰러지면 쥔 자리에서 다시 합니다
                      {"name": "den_back_fight", "armed": True, "heat": 1.0, "enemies": [g[:3] for g in GUARDS], "retry": GRASP["at"], "guest": GRASP["refuge"], "music": ["juggernaut", -7.0, 6.0]},
                      # 소란에 우두머리가 철퇴를 들고 북쪽 길에서 돌아옵니다(기획서 4.7 의 5번). 보초들을 이기면 돌아오는 장면(comeback)에서 바로 이어지고,
                      # 쓰러져 다시 할 때는 장면 없이 북쪽에 선 우두머리에게 다가가면 시작됩니다. scene 은 이 싸움부터 해 볼 때(--fight=2) 한 번 비추는 자리입니다.
                      # 곡은 첫 싸움의 것을 임시로 씁니다
                      {"name": "den_back_chief", "armed": True, "enemies": [["chief_flail", *CHIEF]], "retry": CHIEF_RETRY, "guest": FLAIL_REFUGE, "wake_near": 620, "comeback": COMEBACK, "defeat": DEFEAT,
                       "scene": {"from": CHIEF_RETRY, "near": 1500, "look": [CHIEF[0], CHIEF[1] - 20]}, "music": ["goliath", -7.0, 6.0]}]},
          open(OUT / "den_back.json", "w"), ensure_ascii=False, separators=(",", ":"))
spots = {"start": START, "mouth": MOUTH, "chief": CHIEF, "chief_retry": CHIEF_RETRY, **{f"foe{i}": f[1:] for i, f in enumerate(FOES)}, **{f"item{i}": g[1:] for i, g in enumerate(ITEMS)}}
bad = [k for k, (x, y) in spots.items() if not walk[y, x]]
sys.exit(f"걸을 수 없는 자리: {bad}" if bad else 0)
