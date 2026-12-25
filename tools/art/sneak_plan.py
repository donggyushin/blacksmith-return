"""보초의 시야를 피해 지나갈 길을 찾고 난이도를 잽니다. 잠입하는 굴(cave.py, burrow.py)이 함께 씁니다.

값은 게임(rules.gd 의 SIGHT, bandit.gd 의 gaze_at)과 같습니다. 사람이 할 수 있게 여유를 둡니다: 시야를 조금 크게 보고, 조금 느리게 걷습니다.
"""
import cv2
import numpy as np
from PIL import Image

REACH, ARC, TURN, NOTICE, SQUASH, FLAT = 440.0, 84.0, 90.0, 0.45, 0.77, 0.6
CELL, STEP = 20, 0.1                                  # 0.1초에 한 칸이면 초속 200(비스듬히 283). 주인공은 300 입니다
# 뒤에 숨을 수 있는 큰 물건의 밑동. cave_props.py 와 같은 값
RADIUS = {"pillar1": 58, "pillar2": 58, "boulder1": 84, "boulder2": 84, "crates_big": 84, "cart": 90}


def gap(a, b):
    return (b - a + 180) % 360 - 180


def around(watch):
    """두리번거리는 차례를 한 바퀴 도는 데 걸리는 시간."""
    return sum(w[1] + abs(gap(w[0], n[0])) / TURN for w, n in zip(watch, watch[1:] + watch[:1]))


def gaze_at(watch, time):
    turns = [gap(a[0], b[0]) for a, b in zip(watch, watch[1:] + watch[:1])]
    left = time % around(watch)
    for (angle, hold), turn in zip(watch, turns):
        if left < hold:
            return angle
        left -= hold
        if left < abs(turn) / TURN:
            return angle + np.sign(turn) * left * TURN
        left -= abs(turn) / TURN
    return watch[0][0]


def cell(p):
    return int(p[1] // CELL), int(p[0] // CELL)


class Plan:
    """walk 는 걸을 자리, covers 는 [그림, x, y, ...](이름은 RADIUS 의 것), others 는 시야를 막지 않는 소품, guards 는 [종류, x, y, 무리, watch].
    margin 은 길이 벽에서 떨어질 거리(px)입니다. 시야는 margin 과 상관없이 진짜 벽으로 잽니다."""

    def __init__(self, walk, covers, braziers, others, guards, margin=0):
        self.walk, self.covers, self.braziers, self.others, self.guards = walk, covers, braziers, others, guards
        h, w = walk.shape
        gy, gx = np.mgrid[CELL // 2:h:CELL, CELL // 2:w:CELL].astype(np.float32)
        open_ = walk[gy.astype(int), gx.astype(int)] > 0
        self.room = cv2.erode(walk, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (margin * 2 + 1,) * 2)) if margin else walk
        free = self.room[gy.astype(int), gx.astype(int)] > 0
        clear = open_.copy()
        for kind, x, y, *_ in covers:
            r = np.hypot(gx - x, (gy - y) / FLAT)
            free &= r > RADIUS[kind] + 26
            clear &= r > RADIUS[kind]
        for x, y in braziers:
            free &= np.hypot(gx - x, (gy - y) / SQUASH) > 58
        for _, x, y, *_ in others:
            free &= np.hypot(gx - x, (gy - y) / FLAT) > 72
        self.eyes = []
        for _, x, y, _, watch in guards:
            free &= np.hypot(gx - x, gy - y) > 60
            d, angle = np.hypot(gx - x, (gy - y) / SQUASH), np.degrees(np.arctan2((gy - y) / SQUASH, gx - x))
            sight = d < REACH + 25
            for t in np.linspace(0.08, 0.96, 34):       # 벽이나 큰 물건에 막힌 자리는 보이지 않습니다
                px, py = x + (gx - x) * t, y + (gy - y) * t
                sight &= clear[np.clip(py // CELL, 0, clear.shape[0] - 1).astype(int), np.clip(px // CELL, 0, clear.shape[1] - 1).astype(int)] | (d * t < 45)
            sight = cv2.dilate(sight.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
            self.eyes.append((sight, angle, watch))
        self.free = free

    def ghost(self, start, goal, most=700, phase=0.0, blind=False):
        """(0.1초에 한 점씩 적힌 길, 닿은 자리). 길이 없으면 길이 None 이고, 있으면 닿은 자리가 None 입니다. blind 는 보초가 없는 셈 치고 뛰는 길."""
        free = self.free
        now = np.zeros(free.shape, np.uint8)
        now[cell(start)] = 1
        past = [now]
        for i in range(1, most):
            now = cv2.dilate(now, np.ones((3, 3), np.uint8)) & free
            for sight, angle, watch in ([] if blind else self.eyes):
                for ahead in (-0.15, 0.0, 0.15):
                    now &= ~(sight & (np.abs(gap(gaze_at(watch, max(phase + i * STEP + ahead, 0)), angle)) < ARC / 2 + 5))
            past.append(now)
            if now[cell(goal)]:
                break
        else:
            return None, np.maximum.reduce(past) > 0
        at = cell(goal)
        route = [at]
        for was in past[-2::-1]:
            y, x = at
            # 될 수 있으면 제자리에 머물러, 필요 없이 서성이지 않습니다
            at = next((y + dy, x + dx) for dy, dx in [(0, 0), (0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)]
                      if 0 <= y + dy < was.shape[0] and 0 <= x + dx < was.shape[1] and was[y + dy, x + dx])
            route.append(at)
        return [[int(x * CELL + CELL // 2), int(y * CELL + CELL // 2)] for y, x in route[::-1]], None

    def caught(self, dash, phase=0.0):
        """dash 를 그대로 뛰어가면 몇 번째 점에서 들키는지. 들키지 않으면 None."""
        first = None
        for sight, angle, watch in self.eyes:
            run = 0.0
            for i, (x, y) in enumerate(dash):
                c = (y // CELL, x // CELL)
                run = run + STEP if sight[c] and abs(gap(gaze_at(watch, phase + i * STEP), angle[c])) < ARC / 2 else 0.0
                if run >= NOTICE:
                    first = i if first is None else min(first, i)
                    break
        return first

    def measure(self, name, a, b):
        """난이도: 언제 들어서도 길이 있는지와, 그냥 뛰어가면 들키는지."""
        dash = self.ghost(a, b, blind=True)[0]
        caught, times = 0, []
        for phase in np.arange(0, 12, 1.0):
            found = self.ghost(a, b, phase=phase, most=450)[0]
            times.append(len(found) * STEP if found else 0)
            caught += self.caught(dash, phase) is not None
        print(f"{name}: 그냥 뛰면 {len(dash) * STEP:.1f}초, 12번 가운데 {caught}번 들킴. 숨어 가면", " ".join(f"{t:.0f}" if t else "없음" for t in times))
        return caught, times

    def swept(self):
        """보초마다, 두리번거리는 동안 한 번이라도 보는 칸."""
        out = []
        for sight, angle, watch in self.eyes:
            ever = np.zeros(sight.shape, bool)
            for t in np.arange(0, around(watch), 0.05):
                ever |= np.abs(gap(gaze_at(watch, t), angle)) < ARC / 2 + 5
            out.append(sight & ever)
        return out

    def watched(self, spot):
        """spot 을 언젠가 한 번이라도 보는 보초의 차례들."""
        return [i for i, seen in enumerate(self.swept()) if seen[cell(spot)]]

    def touches(self, spot, body=14):
        """spot 에 선 사람의 몸이 닿는 것. 아무것도 닿지 않으면 None."""
        x, y = spot
        if not self.room[int(y), int(x)] or not self.walk[int(y) - body // 2:int(y) + body // 2 + 1, int(x) - body:int(x) + body + 1].all():
            return "벽"
        for kind, px, py, *_ in self.covers:
            if np.hypot(x - px, (y - py) / FLAT) < RADIUS[kind] + body:
                return kind
        for kind, px, py, *_ in self.others:
            if np.hypot(x - px, (y - py) / FLAT) < 60 + body:
                return kind
        if any(np.hypot(x - px, (y - py) / SQUASH) < 58 for px, py in self.braziers):
            return "화로"
        return next((f"보초 {i}" for i, g in enumerate(self.guards) if np.hypot(x - g[1], y - g[2]) < 60), None)

    def trip(self, points):
        """점과 점 사이를 곧게 걷는 사람(리드)이 무엇에 닿는지 적은 글들. 비어 있으면 걸을 수 있습니다."""
        out = []
        for a, b in zip(points, points[1:]):
            steps = int(np.hypot(b[0] - a[0], b[1] - a[1]) // 4) + 1
            hit = next((h for t in np.linspace(0, 1, steps + 1) if (h := self.touches((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)))), None)
            if hit:
                out.append(f"리드의 길 {a[:2]} → {b[:2]} 이 {hit} 에 닿습니다")
        return out

    def picture(self, route, stuck):
        """배치를 고칠 때 보는 그림. 길이 없으면 닿은 자리를 칠합니다."""
        h, w = self.walk.shape
        see = np.dstack([self.walk * 90] * 3).astype(np.uint8).copy()
        for kind, x, y, *_ in self.covers:
            cv2.ellipse(see, (x, y), (RADIUS[kind], int(RADIUS[kind] * FLAT)), 0, 0, 360, (170, 130, 80), -1)
        for _, x, y, _, watch in self.guards:
            for angle, _hold in watch:
                cv2.ellipse(see, (x, y), (int(REACH), int(REACH * SQUASH)), 0, angle - ARC / 2, angle + ARC / 2, (230, 200, 60), 2)
            cv2.circle(see, (x, y), 18, (230, 60, 50), -1)
        if route:
            cv2.polylines(see, [np.array(route, np.int32)], False, (90, 230, 120), 5)
        else:
            reached = cv2.resize(stuck.astype(np.uint8), (w, h), interpolation=cv2.INTER_NEAREST)[..., None]
            see = np.where(reached > 0, (see * 0.6 + np.array([20, 90, 40])).astype(np.uint8), see)
        return see


def save_half(see, path):
    Image.fromarray(see).resize((see.shape[1] // 2, see.shape[0] // 2)).save(path)
