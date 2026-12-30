"""칼로 이어 치다가 싸우는 도중에 불의 대검으로 바꿔 드는 플레이 쇼츠입니다. 이야기 없이 싸움만 보여 줍니다.
곡은 공터의 곡 Juggernaut(한 박 0.48초, 네 박 한 마디)의 마지막 대목입니다. 192.0초부터 쓰면 넷째 마디가 끝나는 199.68초에 대검의 불이 터지고, 209.28초의 마지막 큰 타격에서 내려치기가 떨어집니다.
게임의 싸움에서는 한 번에 많아야 다섯이지만, 여기서는 장면을 위해 졸개를 열둘에서 열여섯까지 불러 세웠습니다. 베고 날리고 태우는 것은 모두 게임의 규칙 그대로입니다."""
import json
import math
from pathlib import Path

from play import Fight

MUSIC = Path(__file__).resolve().parents[3] / "game/assets/music"
FIRST = 192.0024            # 영상의 0초에 놓이는 곡의 때
BEAT = 0.48


def e(many):
    """영상이 시작하고 여덟분음표 many 개가 지난 때(초). 여덟이 한 마디입니다."""
    return many * BEAT / 2


def part(args, seed, skip, sec, eye, start, hand="gang", **play):
    return {"args": args, "size": (1700, 2000), "fps": 60, "seed": seed, "skip": skip, "sec": sec, "eye": [[0, *eye]], "show": ["shake"],
            "acts": [[0.05, start], [0.06, "put(hero, 'safe', 0.0)"]], "play": {"hand": hand, "from": 0.1, **play}}


def swarm(at, many, near, step, turn=0.6):
    """at 의 둘레에 소용돌이로 선 칼 든 졸개들."""
    return [["sword", round(at[0] + math.cos(k * 2.4 + turn) * (near + step * k)), round(at[1] + math.sin(k * 2.4 + turn) * (near + step * k) * 0.77)] for k in range(many)]


CAMP = (1300, 1200)          # 공터의 한가운데


def sword(turn, skip=0.0, sec=16.0):
    """열두 졸개와 칼로. 이 싸움에는 운이 끼지 않아, 둘러선 방향(turn)을 바꿔 가며 볼 만한 판을 골랐습니다."""
    return part(["--map=den"], 1, skip, sec, CAMP, f"brawl(Vector2{CAMP}, Vector2(0, 1), 0.4, {json.dumps(swarm(CAMP, 12, 150, 21, 0.6 + 0.37 * turn))})")


def swap(seed, skip=0.0, sec=9.0):
    """열두 졸개에게 에워싸인 채 칼을 대검으로 바꿔 들고 불을 풉니다."""
    film = part(["--map=den", "--both"], seed, skip, sec, CAMP, f"brawl(Vector2{CAMP}, Vector2(0, 1), 1.0, {json.dumps(swarm(CAMP, 12, 170, 18))})", keys=[[0.45, "swap"], [0.8, "skill_1"]], **{"from": 1.2})
    film["acts"].insert(0, [0.04, "world.hero.wield('sword')"])
    return film


def reap(turn, skip=0.0, sec=9.0):
    """불타는 대검으로 이어 칩니다. 열여섯이 두 겹으로 에워싸고 있습니다."""
    rows = [["sword", round(CAMP[0] + math.cos(math.tau * k / 8 + far + 0.3 * turn) * far), round(CAMP[1] + math.sin(math.tau * k / 8 + far + 0.3 * turn) * far * 0.77)] for far in (190, 290) for k in range(8)]
    film = part(["--map=den", "--both"], 1, skip, sec, CAMP, f"brawl(Vector2{CAMP}, Vector2(0, 1), 0.4, {json.dumps(rows)})")
    film["acts"] = [[0.04, "world.hero.wield('great')"], *film["acts"], [0.06, "put(hero, 'ablaze', 9.0)"]]
    return film


def column(seed, skip=0.0, sec=6.6):
    """북쪽 길에서 한 줄로 달려오는 졸개들을 내려치기 한 번에."""
    rows = [["sword", 1300 + (-1) ** k * (14 + 12 * (k % 3)), 700 - 30 * k, 12] for k in range(12)]
    film = part(["--map=den_back", "--fight=1"], seed, skip, sec, (1300, 1000), f"brawl(Vector2(1300, 1130), Vector2(0, -1), 0.4, {json.dumps(rows)})", hand="none")
    film["acts"] += [[0.06, "hide(reed)"], [0.1, "put(hero, 'ablaze', 8.0)"], [1.35, "blow(4, Vector2(0, -1))"], [3.0, "look(hero, world.hero.position + Vector2(0, 9))"]]
    return film


FILMS = {
    "first": sword(2, 0.0, 4.2),                    # 세 단, 구르기, 넷째 단에 여덟이 날아감
    "second": sword(15, 3.2, 5.2),                  # 넷째 단에 일곱
    "third": sword(9, 6.9, 8.1),
    "swap": swap(1, 0.0, 2.0),                      # 바꿔 들고, 불을 풀고, 열하나가 날아감
    "reap": reap(3, 0.0, 4.0),                      # 가로 베기에 일곱, 되돌려 베기에 일곱
    "again": reap(4, 0.0, 2.2),                     # 되돌려 베기에 열
    "column": column(1),
}
FIGHTS = {name: Fight(film) for name, film in FILMS.items()}
DARK = {"glow": 0.32, "edge": 0.24, "warm": 0.0, "fade": 0.0, "lift": 0.14}


def shot(at, name, pace, **more):
    """컷 하나. 때는 모두 여덟분음표의 수로 적습니다."""
    return FIGHTS[name].cut(e(at), [(e(n), t) for n, t in pace], film=name, mood=DARK, who=more.pop("who", ("hero",)), **more)


STORY = {
    "sec": 22.0,
    "fps": 60,
    "films": FILMS,
    "scrim": 0.0,
    "shout": 150,
    "shout_y": 350,
    "cuts": [
        shot(0, "first", [(0, 0.09), (1, 0.25), (2, 0.517), (3, 0.817), (5, 1.283), (7, 1.817), (10, 2.567), (11, 2.833), (12, 3.133), (14, 3.60), (16, 3.97)], size=[(0, 1.75), (e(8), 2.0), (e(16), 1.8)],
             punch=[(0.25, 0.04), (0.517, 0.04), (0.817, 0.06), (1.283, 0.12), (1.817, 0.04), (2.567, 0.04), (2.833, 0.04), (3.133, 0.06), (3.60, 0.16)], sound=1.35),
        shot(16, "second", [(0, 3.25), (1, 3.433), (2, 3.70), (3, 4.0), (5, 4.467), (8, 5.02)], size=[(0, 2.25), (e(8), 2.0)], punch=[(3.433, 0.04), (3.70, 0.04), (4.0, 0.06), (4.467, 0.16)], sound=1.35),
        shot(24, "third", [(0, 7.0), (1, 7.283), (3, 7.75), (4, 7.97)], size=2.0, punch=[(7.283, 0.05), (7.75, 0.14)], sound=1.35),
        shot(28, "swap", [(0, 0.12), (2, 0.467), (3, 0.80), (4, 0.95)], size=[(0, 2.4), (e(4), 3.0)], punch=[(0.467, 0.14)], sound=1.8),
        shot(32, "swap", [(0, 0.983), (3, 1.45)], size=[(0, 1.75), (e(3), 1.45)], punch=[(0.983, 0.12)], sound=1.3),
        shot(35, "reap", [(0, 0.22), (1, 0.45), (5, 1.20), (9, 2.133), (10, 2.40)], size=[(0, 1.6), (e(10), 1.5)], punch=[(0.45, 0.14), (1.20, 0.14), (2.133, 0.10)]),
        shot(45, "reap", [(0, 2.85), (3, 3.483), (6, 3.95)], size=[(0, 2.2), (e(3), 2.3), (e(6), 1.7)], punch=[(3.483, 0.18)]),
        shot(51, "again", [(0, 0.12), (2, 0.45), (5, 1.267), (9, 2.05)], size=[(0, 1.7), (e(9), 1.45)], punch=[(0.45, 0.12), (1.267, 0.18)]),
        shot(60, "column", [(0, 0.15), (4, 1.02)], size=[(0, 1.45), (e(4), 1.55)], shift=(0, -250)),
        shot(64, "column", [(0, 1.02), (2, 1.36), (8, 1.76)], size=[(0, 1.75), (e(8), 2.4)], shift=(0, -110)),
        shot(72, "column", [(0, 1.783), (4, 2.42), (8, 3.10)], size=[(0, 1.42), (e(8), 1.36)], shift=(0, -300), punch=[(1.783, 0.14)]),
        shot(80, "column", [(0, 3.30), (11.7, 6.10)], size=[(0, 2.0), (e(12), 2.3)]),
    ],
    "cards": [
        (0.0, e(12), "shout", "1 대 12"),
        (e(28), e(32), "shout", "무기를 바꾸면"),
        (e(82), 22.0, "title", "Blacksmith Return"),
    ],
    "songs": [(MUSIC / "juggernaut.ogg", FIRST, 0.0, 22.0, 0.46, 0.02, 0.5)],
    "dips": [(e(32), 6, 0.7), (e(72), 4, 0.6)],
    "fades": [(e(32), e(32) + 0.13, 0.8, 0.0, (255, 240, 205)), (e(72), e(72) + 0.1, 0.55, 0.0, (255, 226, 180))],
}
