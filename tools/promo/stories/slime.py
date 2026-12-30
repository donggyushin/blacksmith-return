"""슬라임을 칼로 베면 둘로 늘어나고, 불타는 대검으로 베면 옆으로 옮아가며 터집니다. 이야기 없이 신나는 플레이 쇼츠입니다.
곡은 장날의 곡 Village_Fete(세 박 한 마디 1.5초)이고, 북과 베이스가 들어오는 24.48초가 영상의 12초에 오게 씁니다.
게임의 길에서는 한 무리가 많아야 셋이지만, 여기서는 장면을 위해 많이 불러 세웠습니다. 갈라지고 터지고 옮아가는 것은 모두 게임의 규칙 그대로입니다."""
import math
import random
from pathlib import Path

import story
from play import Fight

MUSIC = Path(__file__).resolve().parents[3] / "game/assets/music"
RAINBOW = ["red", "yellow", "green", "mint", "blue", "purple", "pink"]
X = 3330                    # 꽃 언덕을 세로로 오르는 길의 가운데


def field(sec, hero, acts, skip=0.0, **play):
    """꽃 언덕의 길. hero 는 주인공이 설 자리입니다."""
    return {"args": ["--map=frontier", "--foes=slime:green", f"--spot={hero[0]},{hero[1]}", "--both"], "size": (1500, 2100), "fps": 60, "seed": 3, "skip": skip, "sec": sec,
            "eye": [[0, X, 1320]], "show": ["shake"], "acts": [[0.03, "hide(reed)"], [0.03, "world.remarks.skip()"], [0.04, "put(hero, 'safe', 0.0)"], *acts], "play": {"hand": "none", **play}}


def spots(rows):
    return "[" + ", ".join(f"[{x:.0f}, {y:.0f}, '{color}', '{size}']" for x, y, color, size in rows) + "]"


SWORD, GREAT = [0.04, "world.hero.wield('sword')"], [0.04, "world.hero.wield('great')"]


def crowd():
    """달아나는 길의 양옆과 뒤에서 튀어나와 쫓아오는 떼 [(언제, [슬라임 …])]. 모두 화면 밖에서 나옵니다."""
    dice = random.Random(5)
    out = []
    for k in range(8):
        t = 0.45 + 0.3 * k
        y = 940 + 186 * (t - 0.3) - 90             # 달아나는 주인공보다 조금 뒤
        side = -1 if k % 2 else 1
        out.append((round(t, 3), [(X + side * dice.uniform(395, 470), y + dice.uniform(-60, 50), RAINBOW[(k * 3 + j) % 7], "big" if (k + j) % 3 == 0 else "small") for j in range(2)]))
    out.append((2.9, [(X + 20 + math.cos(k * 2.4) * 36 * math.sqrt(k), 830 + math.sin(k * 2.4) * 28 * math.sqrt(k), RAINBOW[k % 7], "big") for k in range(12)]))      # 맨 뒤의 큰 무리
    return out


BEHIND = [(X - 160 + (k * 97) % 320, 860 - (k * 53) % 170, RAINBOW[k % 7], "small") for k in range(40)]      # 앞 장면에서 갈라진 작은 것들


def round_up(at, rows, middle=90, first=0):
    """at 을 둘러싼 떼 [(거리, 수, 벌어진 각도), ...]. 각도가 360 이면 빙 둘러서고, 아니면 middle 쪽(90 이 아래쪽)에 부채꼴로 섭니다."""
    out = []
    for far, many, wide in rows:
        for k in range(many):
            angle = math.radians(middle + (360 * k / many + far if wide == 360 else wide * (k / (many - 1) - 0.5)))
            out.append((at[0] + math.cos(angle) * far, at[1] + math.sin(angle) * far * 0.77, RAINBOW[(len(out) + first) % 7], "big"))
    return out


HOPS = [(0.95, 3480, 56.0), (1.45, 3424, 44.0), (1.95, 3372, 44.0)]      # 끝에 튀어오는 분홍 슬라임 [언제, 내려앉을 자리의 x, 높이]. 첫 장면의 슬라임이 있던 자리에 앉아, 영상이 처음으로 되돌아갈 때 그대로 이어집니다

FILMS = {
    "one": field(2.0, (3278, 1400), [SWORD, [0.05, f"slimes({spots([(3372, 1396, 'pink', 'big')])}, true, 10.0)"], [0.5, "blow(1, Vector2(1, 0))"]]),
    "ten": field(2.0, (X, 1360), [SWORD, [0.05, f"slimes({spots(round_up((X, 1360), [(84, 4, 120), (146, 6, 124)]))}, true, 10.0)"], [0.5, "blow(4, Vector2(0, 1))"]]),
    "twenty": field(2.9, (X, 1400), [SWORD, [0.05, f"slimes({spots(round_up((X, 1400), [(84, 8, 360), (136, 12, 360)]))}, true, 10.0)"], [0.8, "blow(3, Vector2(0, 1))"]]),
    "chase": {**field(10.0, (X, 940), [SWORD, [0.05, f"slimes({spots(BEHIND)})"], *[[t, f"slimes({spots(rows)}, false, 0.0, true)"] for t, rows in crowd()],
                                       [4.62, "look(hero, world.hero.position + Vector2(0, -9))"], [5.0, "put(hero, 'heat', 1.0)"]],
                      ways=[[0.3, 4.6, X, 1750, 0.62]], keys=[[5.05, "swap"], [5.5, "skill_1"]]), "every": ["hurry(0.04)"], "seed": 16},
    "last": {**field(4.4, (3278, 1400), [GREAT, [0.05, f"slimes({spots([(3560, 1396, 'pink', 'big')])}, true)"], [0.06, "put(world.foes[0], 'visible', false)"],
                                         [0.94, "put(world.foes[0], 'visible', true)"], [0.94, "put(world.foes[0], 'position', Vector2(3592, 1396))"],
                                         *[[t, f"world.foes[0]._leap(Vector2({x}, 1396), 0.38, {high}, 'hop')"] for t, x, high in HOPS], [1.50, "look(hero, world.foes[0])"]], keys=[[2.93, "swap"]]),
             "every": ["put(world.foes[0], '_wait', 9.0)"]},
}
FIGHTS = {name: Fight(film) for name, film in FILMS.items()}
SUNNY = {"glow": 0.16, "edge": 0.20, "warm": 0.01, "fade": 0.0}


def b(many):
    """영상이 시작하고 many 박이 지난 때(초). 세 박이 한 마디입니다."""
    return many * 0.50005


def shot(at, name, pace, **more):
    """컷 하나. 때는 모두 박의 수로 적습니다."""
    return FIGHTS[name].cut(b(at), [(b(n), t) for n, t in pace], film=name, mood=SUNNY, **more)


WAVES = [6.10, 6.45, 6.78, 7.18, 7.52, 7.90, 8.28, 8.73, 9.12]      # 도화선이 옮아가며 터지는 때. 한 박에 한 물결씩입니다


def tally(image, now):
    """화면에 있는 슬라임의 수. 바뀔 때마다 통 튑니다. 게임의 기록을 그대로 셉니다."""
    k = max(j for j, cut in enumerate(STORY["cuts"]) if cut["at"] <= now + 1e-6)
    cut = STORY["cuts"][k]
    fight, t = FIGHTS[cut["film"]], story.when(cut, now - cut["at"])
    many = len(fight.at(t)["foes"])
    if cut["film"] == "last":
        many = 1 if t > 1.2 else 0      # 화면에 뛰어든 순간
    since = next((n / 60 for n in range(1, 12) if len(fight.at(t - n / 60)["foes"]) != many), 1.0) if cut["film"] != "last" and t > 0.2 else 1.0
    story.stamp(image, story.shouted(f"{many}", 190, story.GOLD), (story.W / 2, 330), story.popped(since, 0.3, 0.16))


STORY = {
    "sec": b(43),
    "fps": 60,
    "films": FILMS,
    "scrim": [(b(37), 0.0), (b(39), 0.42), (b(41.6), 0.42), (b(43) - 0.05, 0.0)],      # 끝에는 다시 거두어, 처음으로 되돌아가는 자리가 보이지 않습니다
    "shout": 104,
    "shout_y": 510,
    "over": tally,
    # 꽃밭은 잘게 빽빽해서, 카메라가 조금씩 다가가면 온 화면이 장마다 달라져 올릴 판(10MB)이 뭉개집니다. 그래서 달아나는 대목 말고는 카메라를 세워 두고 때리는 순간에만 다가갑니다
    "cuts": [
        shot(0, "one", [(0, 0.15), (1, 0.60), (3, 1.55)], who=("hero",), size=2.7, ease=0.4, shift=(46, 0), punch=[(0.60, 0.10)], sound=1.8),
        shot(3, "ten", [(0, 0.30), (1, 0.767), (3, 1.70)], who=("hero",), size=2.05, ease=0.4, shift=(0, 70), punch=[(0.767, 0.14)], sound=1.5),
        shot(6, "twenty", [(0, 0.45), (1, 0.917), (3, 1.85)], who=("hero",), size=2.0, ease=0.4, shift=(0, 40), punch=[(0.917, 0.14)], sound=1.7),
        shot(9, "twenty", [(0, 1.85), (3, 2.76)], who=("hero",), size=[(0, 2.6), (1.5, 3.1)], sound=1.5),
        shot(12, "chase", [(0, 0.10), (9, 4.62)], who=("hero",), size=[(0, 1.9), (4.5, 1.6)], shift=(0, -130), sound=1.6),
        shot(21, "chase", [(0, 4.62), (1, 5.07), (2, 5.52), (3, 5.70)], who=("hero",), size=[(0, 2.7), (1.5, 3.1)], punch=[(5.07, 0.12)], sound=1.6),
        {"at": b(24), "film": "chase", "pace": [(b(n), t, "line") for n, t in [(0, 5.70), *[(k + 1, t) for k, t in enumerate(WAVES)], (12, 9.95)]],
         "cam": [(0, X, 1360, 1.56), (b(9), X, 1360, 1.56, "line"), (b(9) + 0.05, X, 1360, 1.72, "out"), (b(10), X, 1360, 1.56), (b(12), X, 1360, 1.56)], "mood": SUNNY},
        {"at": b(36), "film": "last", "pace": [(0, 0.45, "line"), (b(7), 3.95, "line")], "cam": [(0, 3324, 1340, 2.7), (b(7), 3324, 1340, 2.7)], "mood": SUNNY, "sound": 4.0},
    ],
    "cards": [
        (0.0, b(3), "shout", "슬라임을 칼로 베면"),
        (b(4), b(8), "shout", "늘어난다"),
        (b(21), b(24), "shout", "불을 붙이면"),
        (b(25), b(29), "shout", "터진다"),
        (b(38), b(43), "title", "Blacksmith Return"),
    ],
    # 다 터뜨린 뒤(열두째 마디)에는 음악이 작아져, 하나가 통통 튀어오는 소리가 들립니다
    "songs": [(MUSIC / "village_fete.ogg", 0.4782 + 24 * 0.50005, 0.0, b(36) + 0.4, 0.40, 0.02, 0.8), (MUSIC / "village_fete.ogg", 0.4782 + 24 * 0.50005 + b(36) - 0.4, b(36) - 0.4, b(7) + 0.4, 0.22, 0.8, 1.2)],
    "dips": [(b(24), 6, 0.6), (b(33), 9, 0.9)],
    "sounds": [("slime_burst", b(28), 0.7), ("slime_burst", b(28) + 0.07, 0.5)],      # 이 물결은 게임이 한꺼번에 내는 소리의 수(14)를 넘어 소리가 빠졌습니다
    "fades": [(b(24), b(24) + 0.13, 0.7, 0.0, (255, 244, 210)), (b(33), b(33) + 0.1, 0.45, 0.0, (255, 252, 240))],
}
