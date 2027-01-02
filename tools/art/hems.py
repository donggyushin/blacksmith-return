"""막힌 데와 걸을 수 있는 데가 똑같아 보이는 자리를 찾고(count), 그 가장자리에 막는 것을 심습니다(plant). 새 맵을 만들면 count 부터 돌려 봅니다.

기획자가 "걸을 수 있는 길이랑 못걷는 길이 똑같이 생긴 경우가 있어"라고 해서(2027-01-01) 정한 약속: 트인 땅은 걸을 수 있고, 못 가는 데는 꼭 무엇인가가 막고 있습니다.

    uv run -q --no-project --with pillow --with numpy --with opencv-python-headless python tools/art/hems.py count [맵 ...] [--draw <폴더>]
    uv run -q --no-project --with pillow --with numpy --with opencv-python-headless --with scipy python tools/art/hems.py plant <맵 ...>
    uv run -q --no-project --with pillow --with numpy --with opencv-python-headless --with scipy python tools/art/hems.py bind [맵 ...]
    uv run -q --no-project --with pillow --with numpy --with opencv-python-headless python tools/art/hems.py check [맵 ...]

count 는 맵마다 세 가지를 셉니다. --draw 를 더하면 온 맵의 그림에 그 자리를 칠해 둡니다(빨강 ㄱ, 노랑 ㄴ, 하늘색 ㄷ, 흰 줄은 걸을 자리의 끝).
    ㄱ  길이 맵의 끝까지 이어지는데, 나가지지도 않고 막는 말도 없는 데(왔던 길)
    ㄴ  트인 땅이 그대로 이어지는데 보이지 않는 벽에 막히는 데. 사람 하나가 지나갈 만한 틈(GAP)이 걸을 자리의 밖으로 FAR 넘게 이어지면 셉니다
    ㄷ  거꾸로, 막는 것으로 보이는 수풀인데 지나가지는 데
check 는 셋 가운데 하나라도 남아 있으면 어디인지 적고 실패로 끝납니다. game/tests/run.sh 가 돌립니다. 맵을 적지 않으면 모두 봅니다(seen 에 지도가 있는 새 땅도 저절로).
막는 까닭으로 치는 것: 절벽, 물, 하늘, 밀밭, 맵의 끝, 나무와 바위와 집과 수풀의 그림. 꽃과 고사리와 키 큰 풀처럼 헤치고 갈 것 같은 것(journey_ground.py 의 SOFT)은 까닭이 아닙니다.

plant 는 ㄴ 이 없어질 때까지 가장자리에 덤불과 바위와 통나무를 심어 game/assets/hems/<땅>.json(자리의 표)과 묶음의 그림을 씁니다. 무엇을 심을지는 PLANTS 에 땅마다 적습니다.
    땅의 그림과 걸을 자리는 바뀌지 않습니다. 게임은 이것을 사람 밑에 까는 한 겹으로 그립니다(game/scripts/world/hem.gd). 그래서 그림이 걸을 자리를 덮지 않는 자리만 고르고, 꽃이 빽빽해 밑에 깔면 묻히는 데서만 물건들 사이에 세웁니다.
    그림자도 그 땅의 물건과 같게 답니다. 둥근 그림자는 묶음의 그림에 함께 그리고, 물건의 그림자를 땅에 길게 구운 땅(PLANTS 의 shades)에서는 <땅>_shade.png 에 따로 모읍니다(shade).
    bind 는 심은 자리는 그대로 두고 묶음의 그림과 그림자만 다시 씁니다.
    씨앗이 정해져 있어 다시 돌리면 같은 자리에 심습니다. 땅이나 물건, 장면의 자리를 고쳤으면 다시 돌리고, 그 뒤에 godot --headless --path game --import 를 한 번 돌립니다. 심은 것을 게임에서 보는 시험은 tests/hems.gd 입니다.

읽는 것: 맵 json 과 걸을 자리(<땅>_walk.png), 그리고 땅의 그림에서 눈에 보이는 것의 지도(tools/art/seen/<땅>.png). 그림자를 길게 구운 땅은 땅에 구운 나무와 바위의 목록(seen/<땅>.json)도 읽습니다. 둘은 땅을 그릴 때 함께 써집니다.
땅은 그대로인데 지도만 없으면 <표>.py <재료 폴더들> --seen 으로 씁니다(땅을 처음부터 다시 칠해 셈하므로 맵에 따라 1~7분. 산속 맵은 terrain.py 를 임시 폴더에 돌리면 됩니다).
굴(맵 json 의 lit)은 벽이 곧 걸을 자리의 끝이라 ㄱ 만 봅니다(holes). 집 안은 세지 않습니다.
"""
import importlib
import json
import sys
from itertools import pairwise
from pathlib import Path
from types import SimpleNamespace

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import journey_ground
from journey_ground import SHOWN, SOFT

GAME = Path(__file__).parents[2] / "game/assets"
SEEN = Path(__file__).parent / "seen"
K = 4                     # 한 칸의 px. 걸을 자리의 그림과 같습니다
GAP = (45, 30)            # 사람 하나가 지나갈 만한 틈의 반(가로, 세로 px)
FAR = 50                  # 그 틈의 한가운데가 걸을 자리에서 이만큼 나가도록 막는 것이 없으면 보이지 않는 벽입니다
BODY = 14                 # 물건에 부딪히는 몸의 반지름(fight.gd 의 settle)
DARK = 60                 # 굴에서 길의 끝 너머가 이보다 어두우면(0~255) 어둠에 잠긴 것으로 봅니다. 지금 굴들은 잠기는 끝이 40 아래, 이어져 보이는 끝이 77 위입니다
MAPS = ["mountain", "frontier", "ferry", "village", "kiln", "flower_pass", "red_forest", "frost_field", "first_snow", "blizzard_pass"]      # 플레이하는 차례
MAPS += sorted(one.stem for one in SEEN.glob("*.png") if one.stem not in MAPS)
CAVES = sorted(one.stem for one in (GAME / "map").glob("*.json") if json.loads(one.read_text()).get("lit"))
TABLE = json.loads((GAME / "props/props.json").read_text())
_arts = {}


def disc(rx, ry):
    """가로 rx, 세로 ry px 의 타원."""
    rx, ry = max(round(rx / K), 1), max(round(ry / K), 1)
    y, x = np.mgrid[-ry:ry + 1, -rx:rx + 1]
    return ((x / (rx + 0.3)) ** 2 + (y / (ry + 0.3)) ** 2 <= 1).astype(np.uint8)


def several(ids):
    """장면 하나의 이름이나 이름들을 늘 이름들로."""
    return [ids] if isinstance(ids, str) else ids


def art(name):
    """물건의 그림과 발의 자리."""
    if name not in _arts:
        _arts[name] = np.array(Image.open(GAME / f"props/{name}.png").convert("RGBA"))
    return _arts[name], TABLE[name]["foot"]


def spread(on, a, x0, y0):
    """a 의 불투명한 데를 on 의 (x0, y0)px 자리에 켭니다."""
    small = cv2.resize((a[..., 3] > 127).astype(np.uint8), (max(a.shape[1] // K, 1), max(a.shape[0] // K, 1)), interpolation=cv2.INTER_AREA) > 0
    x0, y0 = int(x0) // K, int(y0) // K
    l, t, r, b = max(x0, 0), max(y0, 0), min(x0 + small.shape[1], on.shape[1]), min(y0 + small.shape[0], on.shape[0])
    if l < r and t < b:
        on[t:b, l:r] |= small[t - y0:b - y0, l - x0:r - x0]


class Look:
    """맵 하나를 플레이어가 보는 대로: walk 걸을 자리, reach 몸이 닿는 자리, bar 막는 것으로 보이는 자리, shown 땅의 그림에 보이는 것."""

    def __init__(self, name):
        self.name, self.data = name, json.loads((GAME / f"map/{name}.json").read_text())
        self.ground = Path(self.data["picture"]).stem
        self.kin = {name: self.data}                                            # 같은 땅을 쓰는 맵들(마을의 낮과 밤, 되돌아온 길)
        for one in sorted((GAME / "map").glob("*.json")):
            if (data := json.loads(one.read_text())).get("picture") == self.data["picture"]:
                self.kin.setdefault(one.stem, data)
        self.walk = cv2.imread(str(GAME / "map" / self.data["walk"]), 0) > 0
        self.shown = np.array(Image.open(SEEN / f"{self.ground}.png"))
        self.bar = np.isin(self.shown, [SHOWN[k] for k in ("절벽", "물", "하늘", "물건", "밭")])
        solid = np.zeros(self.walk.shape, np.uint8)
        for name, x, y, *rest in self.data["props"]:
            need = TABLE[name]["radius"] + BODY
            if need > BODY:
                cv2.ellipse(solid, (int(x / K), int(y / K)), (max(round(need / K), 1), max(round(need * 0.6 / K), 1)), 0, 0, 360, 1, -1)
            if not name.startswith(SOFT):
                a, (fx, fy) = art(name)
                flip = bool(rest and rest[0])
                spread(self.bar, a[:, ::-1] if flip else a, x - (a.shape[1] - fx if flip else fx), y - fy)
        self.host()
        self.hem()
        _, label = cv2.connectedComponents((self.walk & (solid == 0)).astype(np.uint8), connectivity=4)
        size = np.bincount(label.ravel())
        size[0] = 0
        self.reach = np.isin(label, np.flatnonzero(size * K * K > 300 * 300))
        self.out = cv2.distanceTransform((~self.reach).astype(np.uint8), cv2.DIST_L2, 5) * K      # 걸을 자리에서 떨어진 거리

    def suits(self):
        """들판에 줄지어 선 갑옷(host.gd) 한 벌씩 (발의 y, 그림, 왼쪽, 위)."""
        if "host" in self.data:
            sheet, table = np.array(Image.open(GAME / "host/suits.png").convert("RGBA")), json.loads((GAME / "host/suits.json").read_text())
            for _, rank in self.data["host"]:
                for kind, x, y, way, *_ in rank:
                    l, t, w, h, fx, fy = table[["shield", "spear", "bow"][kind]][way]["body"]
                    yield y, sheet[t:t + h, l:l + w], x - fx, y - fy

    def host(self):
        """줄지어 선 갑옷은 막습니다. 옆으로 나란히 선 한 줄은 군데군데 이가 빠져 있어도 통째로 막힌 줄로 보입니다."""
        for _, a, x0, y0 in self.suits():
            spread(self.bar, a, x0, y0)
        for _, rank in self.data.get("host", []):
            row = sorted(one[1:3] for one in rank)
            for (ax, ay), (bx, by) in pairwise(row):
                if bx - ax < 300:
                    self.bar[(min(ay, by) - 44) // K:max(ay, by) // K + 1, ax // K:bx // K + 1] = True

    def hem(self):
        """심어 둔 가장자리(plant)."""
        path = GAME / f"hems/{self.ground}.json"
        if path.exists():
            hem = json.loads(path.read_text())
            sheet = np.array(Image.open(GAME / f"hems/{hem['sheet']}.png").convert("RGBA"))
            pieces = json.loads((GAME / f"hems/{hem['sheet']}.json").read_text())
            for name, x, y, flip, *_ in hem["rows"]:
                if not name.startswith(SOFT):
                    l, t, w, h, fx, fy = pieces[name]
                    a = sheet[t:t + h, l:l + w]
                    spread(self.bar, a[:, ::-1] if flip else a, x - (w - fx if flip else fx), y - fy)

    def open_ground(self, gap):
        """사람 하나가 들어설 만큼 트인 땅의 한가운데들. 맵의 끝에서는 화면이 멈추므로 뺍니다."""
        room = cv2.dilate((self.bar & ~self.reach).astype(np.uint8), disc(*gap)) == 0
        edge = round(64 / K)
        room[:edge] = room[-edge:] = False
        room[:, :edge] = room[:, -edge:] = False
        return room & (self.doors(70) == 0)

    def doors(self, more):
        """다음 맵으로 넘어가는 자리의 둘레(near 보다 more px 더). 거기는 길로 봅니다. 길 한가운데를 막은 문(숯가마의 비탈)은 뺍니다: 그 옆의 풀밭은 길이 이어지는 데가 아닙니다."""
        out = np.zeros(self.walk.shape, np.uint8)
        for data in self.kin.values():
            for one in data.get("exits", []):
                at, near = (int(one["at"][0]) // K, int(one["at"][1]) // K), one["near"]
                door = cv2.ellipse(np.zeros(out.shape, np.uint8), at, (int(near) // K, int(near * 0.77) // K), 0, 0, 360, 1, -1) > 0
                _, land = cv2.connectedComponents(self.reach.astype(np.uint8), connectivity=4)
                here = np.isin(land, np.unique(land[door & self.reach])) & self.reach                # 문이 놓인 땅
                sizes = sorted(cv2.connectedComponentsWithStats((here & ~door).astype(np.uint8), connectivity=4)[2][1:, 4])
                if len(sizes) < 2 or sizes[-2] * K * K < 200 * 200:                                 # 문을 지나면 걸을 땅이 더 없습니다
                    cv2.circle(out, at, int(near + more) // K, 1, -1)
        return out

    def walls(self, gap=GAP, out_by=FAR):
        """ㄴ. [{at 한가운데, long 가장자리를 따라 잰 길이, wide 그 너머로 300px 안에 트인 땅의 넓이(화면의 몇 분의 몇), cells}]"""
        room = self.open_ground(gap)
        zone = room & (self.out <= out_by + 12)
        _, label = cv2.connectedComponents(zone.astype(np.uint8), connectivity=8)
        from_here = np.unique(label[zone & (cv2.dilate(self.reach.astype(np.uint8), disc(20, 20)) > 0)])      # 걸을 자리에서 막히지 않고 나간 것만
        far = zone & (self.out >= out_by) & np.isin(label, from_here[from_here > 0])
        many, label, stats, _ = cv2.connectedComponentsWithStats(far.astype(np.uint8), connectivity=8)
        beyond = room & (self.out >= out_by) & (self.out < 300)
        _, zones = cv2.connectedComponents(beyond.astype(np.uint8), connectivity=8)
        _, near = cv2.distanceTransformWithLabels((label == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_CCOMP)
        out = []
        for i in range(1, many):
            cells = label == i
            points = np.argwhere(cells)
            middle = points[np.argmin(((points - points.mean(0)) ** 2).sum(1))]
            mine = beyond & (near == near[tuple(points[0])]) & (zones == zones[tuple(points[0])])
            out.append({"at": (int(middle[1] * K), int(middle[0] * K)), "long": int(stats[i][4] * K * K / 12 + 72), "wide": float(mine.sum() * K * K / (1707 * 960)), "cells": cells})
        return sorted(out, key=lambda one: -one["wide"] * one["long"])

    def ends(self):
        """ㄱ. 걸어서 맵의 끝에 닿는데 넘어가지도 않고 막는 말도 없는 데 [(맵, x, y, 어느 장면 뒤에)]. 같은 땅이라도 맵마다 문과 말이 달라 따로 보고, 이야기가 나아가는 대목마다 봅니다."""
        H, W = np.array(self.walk.shape) * K
        mouths = []
        for line, place in ((self.walk[:, 6], lambda k: (24, k)), (self.walk[:, -7], lambda k: (W - 24, k)), (self.walk[6], lambda k: (k, 24)), (self.walk[-7], lambda k: (k, H - 24))):
            steps = np.flatnonzero(np.diff(np.concatenate([[0], line.astype(int), [0]])))
            mouths += [place(int(a + b) // 2) for a, b in zip(steps[::2] * K, steps[1::2] * K) if b - a > 60]
        out = []
        for name, data in self.kin.items():
            silent = {(int(x), int(y)): None for x, y in mouths if not any(np.hypot(one["at"][0] - x, one["at"][1] - y) < one["near"] + 400 for one in data.get("exits", []))}
            for when, done, stood in self.chapters(data) if silent else ():
                land = self.within(data, done, stood)
                for x, y in silent:
                    if not silent[x, y] and land[max(y // K - 3, 0):y // K + 4, max(x // K - 3, 0):x // K + 4].any():
                        silent[x, y] = when
            out += [(name, *at, when) for at, when in silent.items() if when]
        return out

    def within(self, data, done, stood):
        """그 대목에 stood 의 자리들에서 걸어 닿는 데. 동행이 말하며 막는 줄과, 밟으면 시작되는 아직 보지 않은 장면은 넘지 못합니다(장면을 비켜 갈 틈이 없는지는 시험 --kiln --part=skip 이 봅니다)."""
        land = self.reach.astype(np.uint8)
        town = data.get("town", {})
        for rule in [rule for rule in town.get("bounds", []) if rule.get("say") and self.holds(rule, done)] + data.get("barred", []):
            if "edge" in rule:
                x, y, r = (int(v) // K for v in rule["edge"])
                cv2.circle(land, (x, y), r, 0, -1)
            elif "ring" in rule:                                                                     # town.gd 의 kept 와 같습니다: 바닥에서 잰 둥근 둘레의 안
                x, y, r = (int(v) // K for v in rule["ring"])
                land &= cv2.ellipse(np.zeros_like(land), (x, y), (r, int(r * 0.77)), 0, 0, 360, 1, -1)
            else:
                x0, y0, x1, y1 = (max(int(v) // K, 0) for v in rule["in"])
                inside = land[y0:y1, x0:x1].copy()
                land[:] = 0
                land[y0:y1, x0:x1] = inside
        for one in town.get("scenes", []):
            if "in" in one and one.get("how") != "bubble" and one["id"] not in done and self.holds(one, done):
                x0, y0, x1, y1 = (max(int(v) // K, 0) for v in one["in"])
                land[y0:y1, x0:x1] = 0
        _, label = cv2.connectedComponents(land, connectivity=4)
        here = np.unique(np.concatenate([label[max(int(y) // K - 15, 0):int(y) // K + 16, max(int(x) // K - 15, 0):int(x) // K + 16].ravel() for x, y in stood]))
        return np.isin(label, here[here > 0])

    @classmethod
    def chapters(cls, data):
        """그 맵의 이야기가 나아가는 대목들 [(마지막으로 본 장면, 그때까지 본 장면들, 그때 서 있을 만한 자리들)]. 다음 장면이 저절로 이어져 걸을 틈이 없는 대목과, 마지막 장면이 다음 맵으로 데려간 뒤는 뺍니다."""
        scenes = data.get("town", {}).get("scenes", [])
        bouts = {one["id"] for one in data.get("snowfight", [])}      # 눈싸움은 앞 장면이 끝나면 바로 시작되고, 끝나면 바로 다음 장면입니다
        gone = scenes and ("to" in scenes[-1] or any(isinstance(row, dict) and row.get("do") == "leave" for row in scenes[-1].get("talk", [])))
        for k in range(len(scenes) + (0 if gone else 1)):
            done = {one["id"] for one in scenes[:k]} | {one for row in scenes[:k + 1] for one in several(row.get("after", [])) if one in bouts}
            if not any(one.get("open") and one.get("how") != "bubble" and one["id"] not in done and cls.holds(one, done) for one in scenes):
                yield scenes[k - 1]["id"] if k else "처음", done, [data["start"]] + [one["start"] for one in scenes[max(k - 1, 0):k] if "start" in one]

    @staticmethod
    def holds(row, done):
        """그 줄이 지금 쓰이는지(town.gd 의 holds). 다른 맵의 장면("맵/장면")은 이미 본 것으로 칩니다."""
        told = lambda ids: all(one in done or "/" in one for one in several(ids))
        return told(row.get("after", [])) and not ("until" in row and told(row["until"])) and not row.get("won")

    def shams(self):
        """ㄷ. 걸을 자리의 안쪽에 있어 그대로 지나가지는 수풀 [(이름, x, y)]. 이야기의 물건인 산딸기(berry_bush)는 뺍니다."""
        deep = cv2.distanceTransform(self.reach.astype(np.uint8), cv2.DIST_L2, 5) * K
        return [(name, x, y) for name, x, y, *_ in self.data["props"]
                if "bush" in name and name != "berry_bush" and TABLE[name]["radius"] == 0 and 0 <= y // K < deep.shape[0] and 0 <= x // K < deep.shape[1] and deep[int(y) // K, int(x) // K] > 24]

    def picture(self):
        """땅과 물건을 게임에서처럼 합친 그림."""
        image = np.array(Image.open(GAME / "map" / self.data["picture"]).convert("RGBA"))
        out = np.where(image[..., 3:] < 128, np.array([150, 186, 214], np.uint8), image[..., :3])
        def stamp(a, x0, y0):
            x0, y0 = int(x0), int(y0)
            l, t, r, b = max(x0, 0), max(y0, 0), min(x0 + a.shape[1], out.shape[1]), min(y0 + a.shape[0], out.shape[0])
            if l < r and t < b:
                part, k = a[t - y0:b - y0, l - x0:r - x0], a[t - y0:b - y0, l - x0:r - x0, 3:] / 255.0
                out[t:b, l:r] = (out[t:b, l:r] * (1 - k) + part[..., :3] * k).astype(np.uint8)
        rows = []
        path = GAME / f"hems/{self.ground}.json"
        if path.exists():
            hem = json.loads(path.read_text())
            sheet, pieces = np.array(Image.open(GAME / f"hems/{hem['sheet']}.png").convert("RGBA")), json.loads((GAME / f"hems/{hem['sheet']}.json").read_text())
            for name, x, y, flip, bright, *stand in hem["rows"]:
                l, t, w, h, fx, fy = pieces[name]
                a = sheet[t:t + h, l:l + w] * np.array([bright, bright, bright, 1.0])
                one = (y, a[:, ::-1] if flip else a, x - (w - fx if flip else fx), y - fy)
                if stand:
                    rows.append(one)
                else:
                    stamp(*one[1:])
        for name, x, y, *rest in self.data["props"]:
            a, (fx, fy) = art(name)
            flip = bool(rest and rest[0])
            rows.append((y, a[:, ::-1] if flip else a, x - (a.shape[1] - fx if flip else fx), y - fy))
        rows += self.suits()
        for _, a, x0, y0 in sorted(rows, key=lambda row: row[0]):
            stamp(a, x0, y0)
        return out

    def drawn(self, walls):
        """센 자리를 칠한 그림(맵의 1/4)."""
        out = cv2.resize(self.picture(), self.walk.shape[::-1], interpolation=cv2.INTER_AREA)
        lines, _ = cv2.findContours(self.reach.astype(np.uint8), cv2.RETR_LIST, cv2.CHAIN_APPROX_NONE)
        cv2.drawContours(out, lines, -1, (255, 255, 255), 1)
        for one in walls:
            on = cv2.dilate(one["cells"].astype(np.uint8), disc(*GAP)) > 0
            out[on] = out[on] * 0.45 + np.array([255, 210, 0]) * 0.55
        for _, x, y, _ in self.ends():
            cv2.circle(out, (x // K, y // K), 24, (255, 40, 40), 5)
        for _, x, y in self.shams():
            cv2.circle(out, (int(x) // K, int(y) // K - 8), 16, (80, 230, 255), 3)
        return out


# 가장자리에 심는 것(땅마다): wall 막는 것 (이름, 몫, 사이), low 그 발치에 곁들이는 풀과 꽃. 사이는 같은 것이 이만큼(px) 안에 또 나오지 않게 하는 거리입니다.
# 한 맵 안에서 땅이 바뀌면 only 에 (이름: 그것만 심을 y 의 처음과 끝)을 적습니다
# 풍경이 곧 볼거리인 물가는 spare 에 네모 [x0, y0, x1, y1] 로 적습니다. 거기서는 셀 때 걸리는 데(GAP)만 수풀로 막고, 물이 바로 앞에 보이는 나머지는 비워 둡니다
# 너머를 내려다보는 벼랑의 끝은 small 에 네모로 적습니다. 거기서는 키 작은 것(SMALL 안쪽)만 씁니다
# 물건의 그림자를 땅에 길게 구운 땅은 shades 에 그 표의 이름을 적습니다. 심은 것의 그림자도 그 표의 shadows() 로 만듭니다
# 그 땅에 이미 있는 것에서 고릅니다: 풀밭은 떨기나무와 돌, 숲은 그루터기와 쓰러진 나무. 울타리 토막처럼 사람이 세운 것은 외따로 서면 어색해서 넣지 않습니다
MEADOW = [("bush_a", 5, 260), ("bush_b", 5, 260), ("rock_a", 3, 420), ("rock_b", 3, 520), ("rock_c", 1, 1100), ("log_moss", 1.4, 1300)]
BLOOMS = ["fern_a", "fern_b", "flower_white_a", "flower_yellow_a", "flower_lavender_a", "flower_pink_b", "rock_d"]
SNOW_EDGE = [[640, 0, 1900, 900], [1900, 600, 2600, 880], [2600, 600, 3900, 1200], [3900, 900, 5900, 1130], [5900, 1060, 7000, 1640]]      # 첫눈 언덕의 북쪽 벼랑을 따라
PASS_EDGE = [[400, 700, 5000, 1130], [4900, 800, 5600, 1260], [5500, 900, 6300, 1430]]      # 눈보라의 고개의 북쪽 벼랑을 따라
PLANTS = {
    "mountain": {"sheet": "pines", "wall": [("bush1", 3, 300), ("bush2", 3, 300), ("bush3", 3, 300), ("bush4", 3, 300), ("rock1", 1, 600), ("rock3", 1, 600), ("stump1", 1, 900)], "low": ["bush2", "bush4"]},
    "frontier": {"sheet": "meadow", "wall": MEADOW, "low": BLOOMS},
    "ferry": {"sheet": "meadow", "wall": MEADOW, "low": BLOOMS},
    "village": {"sheet": "meadow", "wall": MEADOW, "low": BLOOMS},
    "flower_pass": {"sheet": "meadow", "wall": MEADOW, "low": BLOOMS},
    # 벌목한 산이라 그루터기가 섞입니다. 장작더미와 통나무 더미는 사람이 쌓은 것이라 넣지 않습니다
    "kiln": {"sheet": "meadow", "wall": [("bush_a", 5, 260), ("bush_b", 5, 260), ("rock_a", 3, 420), ("rock_b", 2, 520), ("stump1", 1.5, 900), ("stump2", 1.5, 900), ("stump3", 1.5, 900), ("stump4", 1.5, 900), ("log_moss", 1, 1300)],
             "low": ["fern_a", "fern_b", "flower_yellow_a", "flower_blue_a", "flower_white_a", "flower_lavender_b", "rock_d"]},
    # 들어서는 남쪽 끝(y 5000 아래)은 아직 들꽃 고개의 푸른 숲이라, 떨기나무도 거기서 붉게 바뀝니다
    "red_forest": {"sheet": "red", "wall": [("bush_red_a", 5, 300), ("bush_red_b", 5, 260), ("bush_a", 5, 260), ("bush_b", 4, 300), ("rock_a", 3, 420), ("rock_b", 2.4, 560), ("rock_c", 0.8, 1400), ("log_hollow", 1.2, 1500), ("stump1", 1, 1100), ("stump3", 1, 1100)],
                   "low": ["leafpile_a", "leafpile_b", "leafpile_c", "fern_gold_a", "fern_gold_b", "fern_a", "fern_b", "rock_d"],
                   "only": {"bush_red_a": (0, 5150), "bush_red_b": (0, 5250), "bush_a": (5080, 5600), "bush_b": (5080, 5600), "leafpile_a": (0, 5150), "leafpile_b": (0, 5250), "fern_gold_a": (0, 5250), "fern_gold_b": (0, 5250), "fern_a": (5080, 5600), "fern_b": (5080, 5600)},
                   "spare": [[3600, 2720, 5440, 3320]]},      # 거울 못. 물가에 세운 것은 물에 비치지 않습니다
    # 군대가 통째로 얼어붙은 들판이라, 여기서는 사람이 두고 간 것(뾰족한 말뚝, 북, 통)도 섞습니다
    "frost_field": {"sheet": "frost", "wall": [("rock_frost_a", 2, 800), ("rock_frost_b", 4, 380), ("rock_frost_c", 1.5, 260), ("rubble_a", 1, 1500), ("rubble_b", 1.6, 900), ("rubble_c", 2, 480), ("stakes", 1.6, 1300), ("rime_c", 1.6, 700), ("drum", 1, 1900), ("barrels", 0.8, 1900)],
                    "low": ["grass_frost_a", "grass_frost_b", "grass_frost_c", "grass_frost_d", "flower_ice_a", "flower_ice_b"]},
    # 볼록한 둔덕(snow_mound_*)은 파 볼 수 있다는 표시이고 눈더미(snow_bank_*)는 눈싸움의 것이라 심지 않습니다. 북쪽은 너머의 푸른 들과 수도를 내려다보는 벼랑입니다
    "first_snow": {"sheet": "snow", "wall": [("snow_bush_a", 5, 300), ("snow_bush_b", 5, 240), ("snow_bush_c", 2, 160), ("snow_rock_a", 1.6, 900), ("snow_rock_b", 3, 480), ("snow_rock_c", 1.6, 220), ("snow_pine_c", 1, 700)],
                   "low": ["snow_bloom_a", "snow_bloom_b", "snow_bloom_c", "snow_bloom_d", "snow_bush_c", "snow_rock_c"], "spare": SNOW_EDGE, "small": SNOW_EDGE, "shades": "first_snow"},
    # 바람이 센 고개라 누운 소나무와 휘어 자란 작은 나무, 바위뿐입니다. 곧게 자란 어린 나무는 언덕 둘레의 전나무 다섯이 전부여야 합니다. 북쪽은 얼어붙은 호수를 내려다보는 벼랑입니다
    "blizzard_pass": {"sheet": "pass", "wall": [("creep_a", 3, 420), ("creep_b", 5, 260), ("creep_c", 2, 160), ("snow_rock_a", 1.8, 800), ("snow_rock_b", 3, 420), ("snow_rock_c", 1.6, 220), ("bent_c", 1.2, 620)],
                      "low": ["hay_b", "hay_d", "creep_c", "snow_rock_c"], "spare": PASS_EDGE, "small": PASS_EDGE, "shades": "blizzard_pass"},
}


KIN = {"rock": 210, "snow_rock": 210, "stump": 360, "rubble": 260}      # 한 갈래로 보이는 것끼리의 사이(px)
SMALL = 60                # 이보다 낮은 그림(px)은 그 너머의 풍경을 가리지 않습니다(사람의 무릎께)
TIGHT = (30, 20)          # 심을 때는 이 틈(반)도 남기지 않습니다. 셀 때의 GAP 보다 촘촘해야 한눈에 막힌 줄로 보입니다


# 자리를 고르는 잣대. 첫째로 되는 데까지 심고, 남은 데는 차례로 너그러워집니다. 그림의 몫으로 적습니다
#   near 가장자리에서 이 안(px)에 걸치고, taken 이미 심은 것과 겹쳐도 되는 몫, baked 땅에 구운 것과 겹쳐도 되는 몫, soil 밑동이 마른 땅에 놓여야 하는 몫
#   front 게임의 물건에 가려져도 되는 몫, back 뒤에 선 게임의 물건을 잘못 가리는 몫(심은 것은 그 밑에 그려지므로)
#   fore 가 적힌 차례는 땅에 까는 겹이 아니라 물건들 사이에 세웁니다(꽃이 빽빽한 데). 앞에 선 것에 가려져도 되는 몫입니다
RULES = [
    {"near": 26, "taken": 0.30, "baked": 0.08, "soil": 0.97, "front": 0.30, "back": 0.10},
    {"near": 44, "taken": 0.30, "baked": 0.16, "soil": 0.93, "front": 0.50, "back": 0.18},
    {"near": 80, "taken": 0.45, "baked": 0.30, "soil": 0.85, "fore": 0.45},
    {"near": 80, "taken": 0.60, "baked": 0.45, "soil": 0.80, "fore": 0.70},
]


class Piece:
    """심을 것 하나(한쪽을 보는): on 그림이 차지하는 칸, wide 사람이 끼어들지 못하게 되는 칸, (fx, fy) 발의 칸."""
    made = {}

    def __new__(cls, name, flip):
        if (name, flip) not in cls.made:
            one = cls.made[name, flip] = object.__new__(cls)
            a, (fx, fy) = art(name)
            a = a[:, ::-1] if flip else a
            one.name, one.flip, one.size = name, flip, (a.shape[1], a.shape[0])
            one.foot = (a.shape[1] - fx if flip else fx, fy)
            gx, gy = round(GAP[0] / K) + 1, round(GAP[1] / K) + 1
            small = cv2.resize((a[..., 3] > 127).astype(np.uint8), (a.shape[1] // K, a.shape[0] // K), interpolation=cv2.INTER_AREA)
            one.on = np.pad(small, ((gy, gy), (gx, gx)))
            one.wide = cv2.dilate(one.on, disc(*TIGHT))
            one.fx, one.fy = one.foot[0] // K + gx, one.foot[1] // K + gy
            one.cells = int(one.on.sum())
            one.long = one.size[0] > 1.7 * one.size[1]                          # 통나무처럼 긴 것. 다른 것 뒤로 끝만 삐져나오면 어색하므로 거의 가려지지 않게 둡니다
        return cls.made[name, flip]


class Plot(Look):
    """가장자리에 막는 것을 심습니다. 걸을 자리를 가리지 않고, 가장자리에 바싹 붙입니다."""

    def __init__(self, name):
        super().__init__(name)
        self.rows = []
        H, W = self.walk.shape
        self.taken = np.zeros((H, W), np.uint8)                       # 이미 심은 것
        self.long = np.zeros((H, W), np.uint8)                        # 그 가운데 긴 것
        self.back = np.full((H, W), np.inf, np.float32)                # 그 칸을 덮는 게임 물건 가운데 가장 북쪽에 선 것의 발
        self.fore = np.full((H, W), -np.inf, np.float32)               # 가장 남쪽에 선 것의 발
        rows = []
        for name, x, y, *rest in self.data["props"]:
            a, (fx, fy) = art(name)
            flip = bool(rest and rest[0])
            rows.append((y, a[:, ::-1] if flip else a, x - (a.shape[1] - fx if flip else fx), y - fy))
        for y, a, x0, y0 in rows + list(self.suits()):
            x0, y0 = int(x0) // K, int(y0) // K
            small = cv2.resize((a[..., 3] > 127).astype(np.uint8), (max(a.shape[1] // K, 1), max(a.shape[0] // K, 1)), interpolation=cv2.INTER_AREA) > 0
            l, t, r, b = max(x0, 0), max(y0, 0), min(x0 + small.shape[1], W), min(y0 + small.shape[0], H)
            if l < r and t < b:
                on = small[t - y0:b - y0, l - x0:r - x0]
                self.back[t:b, l:r][on] = np.minimum(self.back[t:b, l:r][on], y)
                self.fore[t:b, l:r][on] = np.maximum(self.fore[t:b, l:r][on], y)
        self.front = np.isfinite(self.back).astype(np.uint8)
        self.baked = (self.shown == SHOWN["물건"]).astype(np.uint8)
        self.soil = np.isin(self.shown, [SHOWN["땅"], SHOWN["길"], SHOWN["물건"]]).astype(np.uint8)
        self.keep, self.way = self.kept()

    def hem(self):
        """예전에 심은 것은 보지 않고 처음부터 다시 심습니다."""

    def kept(self):
        """장면과 싸움의 표에 적힌, 걸을 자리 밖의 자리들(숲에서 나타나는 짐승 등): (서는 자리, 지나가는 길). 서는 자리는 비워 두고, 길에는 밟고 지나갈 덤불만 둡니다."""
        out, way = np.zeros(self.walk.shape, np.uint8), np.zeros(self.walk.shape, np.uint8)
        def dig(one):
            if isinstance(one, dict):
                for key, value in one.items():
                    if key not in ("view", "in", "look"):                       # 카메라가 보는 자리와 네모의 귀퉁이
                        dig(value)
            elif isinstance(one, list):
                if len(one) >= 2 and all(isinstance(v, (int, float)) and not isinstance(v, bool) for v in one[:2]) and one[0] > 64 and one[1] > 64:
                    x, y = int(one[0]) // K, int(one[1]) // K
                    if y < out.shape[0] and x < out.shape[1] and not self.walk[y, x]:
                        cv2.ellipse(out, (x, y), (70 // K, 46 // K), 0, 0, 360, 1, -1)
                stops = [v[:2] for v in one if isinstance(v, list) and len(v) >= 2 and all(isinstance(k, (int, float)) for k in v[:2])]
                if len(stops) == len(one):                                      # 걸어가는 길
                    for a, b in pairwise(stops):
                        cv2.line(way, (int(a[0]) // K, int(a[1]) // K), (int(b[0]) // K, int(b[1]) // K), 1, 96 // K)
                else:
                    stops = []
                for value in one:
                    if not stops:
                        dig(value)
        for data in self.kin.values():
            for key, value in data.items():
                if key not in ("props", "host", "vista", "breeze", "size", "zones", "smoke", "gaze", "remarks", "mist", "fog", "snow", "glows", "homes", "turf", "mirror", "chapel", "hours", "camps"):
                    dig(value)
        out |= self.doors(0)
        for name, x, y, *rest in self.data["props"]:                            # 집 앞에는 덤불만 두고, 창과 문은 가리지 않습니다
            if home := TABLE[name].get("home"):
                a, (fx, fy) = art(name)
                flip = bool(rest and rest[0])
                x0, y0 = x - (a.shape[1] - fx if flip else fx), y - fy
                box = lambda on, l, t, w, h: cv2.rectangle(on, (int(x0 + (a.shape[1] - l - w if flip else l)) // K, int(y0 + t) // K), (int(x0 + (a.shape[1] - l if flip else l + w)) // K, int(y0 + t + h) // K), 1, -1)
                box(way, 0, a.shape[0] // 2, a.shape[1], a.shape[0] // 2)
                for pane in home["panes"]:
                    box(out, *pane)
                l, t, w, h = home["door"]
                box(out, l - 16, t + h - 60, w + 32, 130)
        return out, way

    def spots(self, piece, x0, y0, x1, y1, far, rule, over=None, hide=0.012):
        """그 네모(칸) 안에서 이 물건의 발을 놓을 수 있는 자리마다 (x, y, 막아 주는 칸의 수). rule 은 RULES 의 한 줄."""
        on, fx, fy = piece.on, piece.fx, piece.fy
        h, w = on.shape
        H, W = self.walk.shape
        x0, y0, x1, y1 = max(x0, fx), max(y0, fy), min(x1, W - w + fx), min(y1, H - h + fy)      # 그림이 맵 밖으로 나가지 않게
        if x0 >= x1 or y0 >= y1:
            return []
        l, t, r, b = x0 - fx, y0 - fy, x1 - fx + w, y1 - fy + h
        area = lambda a, k: cv2.filter2D(a[t:b, l:r].astype(np.float32), -1, k.astype(np.float32), anchor=(0, 0), borderType=cv2.BORDER_CONSTANT)[:y1 - y0, :x1 - x0]
        gain = area(far, piece.wide)
        good = area(self.reach, on) <= hide * piece.cells                      # 걸을 자리를 가리지 않고
        if over:
            shared = area(self.taken, on)
            good &= (shared >= over[0] * piece.cells) & (shared <= over[1] * piece.cells)
        else:
            good &= area(self.out <= rule["near"], on) > 0                      # 가장자리에 바싹 붙어 있으며
            good &= area(self.taken, on) <= (0.12 if piece.long else rule["taken"]) * piece.cells
        good &= area(self.long, on) <= 0.08 * piece.cells
        good &= area(self.baked, on) <= rule["baked"] * piece.cells
        sole = np.zeros(on.shape, np.uint8)                                     # 밑동은 마른 땅에
        cv2.ellipse(sole, (w // 2, fy), (max(piece.size[0] * 42 // 100 // K, 1), max(piece.size[1] // 9 // K, 1)), 0, 0, 360, 1, -1)
        good &= area(self.soil, sole) >= rule["soil"] * sole.sum()
        good &= area(self.keep, on) <= 0.05 * piece.cells
        if "bush" not in piece.name:
            good &= area(self.way, on) <= 0.05 * piece.cells
        if "front" in rule:
            good &= area(self.front, on) <= (0.12 if piece.long else rule["front"]) * piece.cells
        gain[~good] = 0
        for y, x in zip(*np.nonzero(gain)):
            cut = slice(y0 + y - fy, y0 + y - fy + h), slice(x0 + x - fx, x0 + x - fx + w)
            if "fore" in rule:
                wrong = (self.fore[cut][on > 0] > (y0 + y) * K).mean() > (0.12 if piece.long else rule["fore"])
            else:
                wrong = (self.back[cut][on > 0] < (y0 + y) * K - 4).mean() > rule["back"]
            if wrong:
                gain[y, x] = 0
        return [(x0 + x, y0 + y, gain[y, x]) for y, x in zip(*np.nonzero(gain))]

    @staticmethod
    def dice(turn, x, y):
        """그 자리의 주사위. 자리마다 씨앗이 따로라, 한 군데를 고쳐 다시 심어도 먼 데의 것은 그대로입니다."""
        return np.random.default_rng([31, turn, int(x), int(y)])

    def put(self, piece, x, y, rng, bright=1.0, stand=False):
        """발을 (x, y)칸에 두고 심습니다. stand 이면 땅에 까는 겹이 아니라, 게임의 물건들 사이에 앞뒤가 맞게 섭니다(꽃이 빽빽한 데)."""
        t, l = y - piece.fy, x - piece.fx
        h, w = piece.on.shape
        self.taken[t:t + h, l:l + w] |= piece.on
        if piece.long:
            self.long[t:t + h, l:l + w] |= piece.on
        if not piece.name.startswith(SOFT):
            self.bar[t:t + h, l:l + w] |= piece.on > 0
        self.rows.append([piece.name, int(x * K + rng.integers(0, K)), int(y * K + rng.integers(0, K)), piece.flip, round(bright, 2), *([1] if stand else [])])

    def crowd(self, name, gap, x, y):
        """같은 것이 얼마나 떨어져 있는지를 그 사이(gap)에 견준 몫(많아야 1). 바위끼리는 모양이 달라도 KIN 안에 또 나오면 돌밭처럼 보이므로 함께 봅니다."""
        off = lambda same: min((np.hypot(row[1] - x * K, (row[2] - y * K) * 1.4) for row in self.rows if same(row[0])), default=9999.0)
        near = off(lambda one: one == name) / gap
        if kin := next((kin for kin in KIN if name.startswith(kin)), None):
            near = min(near, off(lambda one: one.startswith(kin)) / KIN[kin])
        return min(near, 1.0)

    def here(self, kinds, x, y):
        """그 자리(칸)에 심을 수 있는 것만."""
        low = any(x0 <= x * K < x1 and y0 <= y * K < y1 for x0, y0, x1, y1 in self.small)

        def fits(name):
            top, end = self.only.get(name, (0, 1e9))
            return top <= y * K < end and not (low and art(name)[0].shape[0] > SMALL)
        return [one for one in kinds if fits(one if isinstance(one, str) else one[0])]

    def todo(self):
        """아직 메울 자리들. 비워 둘 네모(spare) 안에서는 셀 때 걸리는 것만입니다."""
        out = [one | {"cells": one["cells"] & ~self.spare} for one in self.walls(TIGHT, 40)]
        if self.spare.any():
            out += [one | {"cells": one["cells"] & self.spare} for one in self.walls()]
        return [one for one in out if one["cells"].any()]

    def plant(self, wall, low, only=None, spare=(), small=()):
        """보이지 않는 벽이 없어질 때까지 막는 것을 심고, 사이사이에 풀과 꽃을 곁들입니다."""
        self.only, self.small, self.spare = only or {}, small, np.zeros(self.walk.shape, bool)
        for x0, y0, x1, y1 in spare:
            self.spare[y0 // K:y1 // K, x0 // K:x1 // K] = True
        for rule in RULES:
            for turn in range(4):
                stretches = self.todo()
                if not stretches:
                    break
                for one in stretches:
                    self.fill(one["cells"], wall, rule)
        self.thicken(wall)
        self.dress(low)
        return self.walls()

    def beside(self, piece, x, y, ahead, over, hide):
        """(x, y)칸의 둘레에서 이 물건의 발을 놓을 수 있는 자리들. ahead 는 가로로 벌리는 칸, over 는 이미 심은 것과 겹치는 몫의 (적어도, 많아야), hide 는 걸을 자리를 가려도 되는 몫."""
        return [spot[:2] for spot in self.spots(piece, x - ahead, y - 18, x + ahead + 1, y + 19, np.ones(self.walk.shape, np.uint8), RULES[1], over=over, hide=hide)]

    def thicken(self, wall):
        """한 줄로 심은 것처럼 보이지 않게, 군데군데 뒤에 하나를 더 겹쳐 무리를 짓습니다. 뒤의 것은 조금 어둡습니다."""
        wall = [one for one in wall if not Piece(one[0], False).long]
        for name, px, py, *_ in list(self.rows):
            rng = self.dice(1, px, py)
            if rng.random() > 0.6:
                continue
            x, y = px // K, py // K
            if self.spare[min(y, self.spare.shape[0] - 1), x]:
                continue
            kinds = self.here(wall, x, y)
            weights = np.array([share * (0.15 if kind == name else 1.0) * self.crowd(kind, gap, x, y) ** 3 + 1e-7 for kind, share, gap in kinds])
            piece = Piece(kinds[rng.choice(len(kinds), p=weights / weights.sum())][0], bool(rng.random() < 0.5))
            away = self.out[min(y, self.out.shape[0] - 1), x]
            spots = [(u, v) for u, v in self.beside(piece, x, y, 30, (0.06, 0.42), 0.012) if self.out[v, u] > away + 14]
            if spots:
                self.put(piece, *spots[rng.integers(len(spots))], rng, bright=rng.uniform(0.84, 0.92))

    def dress(self, low):
        """물건의 발치에 풀과 꽃을 곁들입니다."""
        for name, px, py, *_ in list(self.rows):
            rng = self.dice(2, px, py)
            if rng.random() > 0.5:
                continue
            kinds = self.here(low, px // K, py // K)
            piece = Piece(kinds[rng.integers(len(kinds))], bool(rng.random() < 0.5))
            spots = [(u, v) for u, v in self.beside(piece, px // K, py // K + 2, 22, (0.0, 0.40), 0.012) if v * K >= py - 6]
            if spots:
                self.put(piece, *spots[rng.integers(len(spots))], rng)

    def fill(self, far, wall, rule):
        """한 군데의 보이지 않는 벽을 끝에서 끝까지 메웁니다."""
        far = far.copy()
        ys, xs = np.nonzero(far)
        at = (xs[np.argmin(xs + ys * 0.3)], ys[np.argmin(xs + ys * 0.3)])
        for _ in range(200):
            ys, xs = np.nonzero(far)
            if not len(xs):
                return
            k = np.argmin(np.hypot(xs - at[0], ys - at[1]))
            tx, ty = int(xs[k]), int(ys[k])
            rng, kinds = self.dice(0, tx, ty), self.here(wall, tx, ty)
            if self.spare[ty, tx]:
                kinds = [one for one in kinds if "bush" in one[0] or "creep" in one[0]]
            far_off = [self.crowd(name, gap, tx, ty) for name, _, gap in kinds]
            weights = np.array([share * off ** 3 * (1 if off > 0.35 else 1e-4) + 1e-7 for (_, share, _), off in zip(kinds, far_off)])
            done = False
            for pick in rng.choice(len(kinds), len(kinds), replace=False, p=weights / weights.sum()):
                piece = Piece(kinds[pick][0], bool(rng.random() < 0.5))
                h, w = piece.on.shape
                spots = self.spots(piece, tx - w, ty - h, tx + w, ty + h, far, rule)
                best = max((gain for _, _, gain in spots), default=0)
                # 그 자리를 막으면서, 막아 주는 칸이 꽤 많은 것 가운데 아무 데나. 늘 가장 많은 데만 고르면 사이가 고르게 벌어져 심은 티가 납니다
                covers = [(x, y) for x, y, gain in spots if gain >= (0.5 if rule is RULES[0] else 0.3) * best and self.stops(piece, x, y, tx, ty)]
                if not covers:
                    continue
                x, y = covers[rng.integers(len(covers))]
                self.put(piece, x, y, rng, stand="fore" in rule)
                t, l = y - piece.fy, x - piece.fx
                far[t:t + h, l:l + w] &= piece.wide == 0
                at, done = (x, y), True
                break
            if not done:                                                        # 여기에는 맞는 것이 없습니다. 다음 차례(조금 더 너그러운 잣대)로 미룹니다
                cv2.circle(u := far.astype(np.uint8), (tx, ty), 6, 0, -1)
                far = u > 0

    @staticmethod
    def stops(piece, x, y, tx, ty):
        """발을 (x, y)에 둔 물건이 (tx, ty)칸을 막는지."""
        v, u = ty - y + piece.fy, tx - x + piece.fx
        return 0 <= v < piece.on.shape[0] and 0 <= u < piece.on.shape[1] and piece.wide[v, u] > 0


def plant(names, folder=None):
    assert not {rule["sheet"] for rule in PLANTS.values()} & set(MAPS), "묶음의 이름이 땅의 이름과 같으면 자리의 표와 묶음의 표가 서로 덮어씁니다"
    for name in names:
        rule = PLANTS[name]
        plot = Plot(name)
        before = len(plot.walls())
        left = plot.plant(rule["wall"], rule["low"], rule.get("only"), rule.get("spare", ()), rule.get("small", ()))
        rows = sorted(plot.rows, key=lambda row: row[2])
        print(f"{name:12} 심은 것 {len(rows)}개(물건 사이에 세운 것 {sum(len(row) > 5 for row in rows)}). ㄴ {before} → {len(left)}", "  ".join(f"{one['at'][0]},{one['at'][1]}({one['long']}px)" for one in left[:8]), flush=True)
        (GAME / "hems").mkdir(exist_ok=True)
        (GAME / f"hems/{plot.ground}.json").write_text(json.dumps({"sheet": rule["sheet"], "rows": rows}, ensure_ascii=False, separators=(",", ":")))
        bind(rule["sheet"])
        if "shades" in rule:
            shade(name)


def bind(sheet):
    """그 묶음을 쓰는 맵들의 것을 한 장에 모읍니다(game/assets/hems/<묶음>.png 와 .json). 땅에 닿는 둥근 그림자를 함께 그려 둡니다. 그림자를 따로 까는 땅(shades)의 것에는 그리지 않습니다."""
    plain = any("shades" in rule for rule in PLANTS.values() if rule["sheet"] == sheet)
    names = sorted({one[0] for rule in PLANTS.values() if rule["sheet"] == sheet for one in rule["wall"]} | {one for rule in PLANTS.values() if rule["sheet"] == sheet for one in rule["low"]}, key=lambda n: (-art(n)[0].shape[0], n))      # 이름까지 견주어야 돌릴 때마다 같은 차례로 놓입니다
    WIDE, GUTTER = 1024, 2
    x = y = row = 0
    table, tiles = {}, []
    for name in names:
        a, (fx, fy) = art(name)
        wide = 0 if plain else min(max(TABLE[name]["radius"] * 1.5, a.shape[1] * 0.26), a.shape[1] * 0.56)      # prop.gd 의 둥근 그림자와 같은 크기. 무너진 돌무더기처럼 몸집보다 넓게 막는 것은 그림만큼만
        left, right = max(0, int(np.ceil(wide * 0.85 + 2)) - fx), max(0, int(np.ceil(fx + wide * 1.15 + 2)) - a.shape[1])
        down = max(0, int(np.ceil(fy + wide * 0.4 + 2)) - a.shape[0])
        w, h = a.shape[1] + left + right, a.shape[0] + down
        tile = np.zeros((h, w, 4), np.float32)
        yy, xx = np.mgrid[0:h, 0:w]
        for off, size, dark in ((0.15, 1.0, 0.30), (0.08, 0.6, 0.28)):
            on = np.hypot(xx + 0.5 - (fx + left + wide * off), (yy + 0.5 - fy) / 0.4) <= wide * size
            tile[..., 3] = np.where(on, 1 - (1 - tile[..., 3]) * (1 - dark), tile[..., 3])
        tile[..., :3] = np.array([0.03, 0.02, 0.06]) * 255
        part, k = tile[:a.shape[0], left:left + a.shape[1]], a[..., 3:] / 255.0
        part[..., :3] = np.where(k > 0, a[..., :3] * k + part[..., :3] * (1 - k), part[..., :3])
        part[..., 3:] = k + part[..., 3:] * (1 - k)
        if x + w > WIDE:
            x, y, row = 0, y + row + GUTTER, 0
        tiles.append((tile, x, y))
        table[name] = [x, y, w, h, fx + left, fy]
        x, row = x + w + GUTTER, max(row, h)
    out = np.zeros((y + row, WIDE, 4), np.uint8)
    for tile, x, y in tiles:
        out[y:y + tile.shape[0], x:x + tile.shape[1]] = np.dstack([tile[..., :3], tile[..., 3] * 255]).clip(0, 255).astype(np.uint8)
    (GAME / "hems").mkdir(exist_ok=True)
    Image.fromarray(out).save(GAME / f"hems/{sheet}.png", optimize=True)
    (GAME / f"hems/{sheet}.json").write_text(json.dumps(table, ensure_ascii=False, separators=(",", ":")))


def shade(name):
    """물건의 그림자를 땅에 길게 구운 땅에서, 심은 것의 그림자를 한 장에 모읍니다(game/assets/hems/<땅>_shade.png 와 .json). 게임은 이것을 땅에 곱합니다(hem.gd).
    둥근 그림자를 달면 원래 있던 덤불과 나란히 섰을 때 심은 것만 달라 보입니다. 땅을 그린 함수로 심은 것까지 함께 셈하고 이미 구운 만큼을 빼므로, 처음부터 함께 구운 것과 같고 겹친 데가 두 번 어두워지지 않습니다."""
    land, data = importlib.import_module(PLANTS[name]["shades"]), json.loads((GAME / f"map/{name}.json").read_text())
    ground = Path(data["picture"]).stem
    rows, stamped = json.loads((GAME / f"hems/{ground}.json").read_text())["rows"], json.loads((SEEN / f"{ground}.json").read_text())      # 심은 것, 땅에 구운 것
    grown = data["props"][:data["grown"]] + stamped
    for kind in {row[0] for row in rows + grown}:                              # 재료 폴더의 그림 대신 게임에 넣은 그림을 씁니다
        journey_ground._cuts[kind] = (*art(kind), TABLE[kind]["radius"])
    solid = (np.array(Image.open(GAME / "map" / data["picture"]).convert("RGBA"))[..., 3] > 250).astype(np.float32)
    solid[cv2.resize(np.array(Image.open(SEEN / f"{ground}.png")), solid.shape[::-1], interpolation=cv2.INTER_NEAREST) == SHOWN["절벽"]] = 0

    def lit(those):
        white = np.full((*solid.shape, 3), 255, np.uint8)
        land.shadows(white, SimpleNamespace(rows=[row[:4] for row in those], solid=solid))
        return white[..., 0].astype(np.float32)
    dark = (1 - lit(grown + rows) / lit(grown)) / (1 - land.DIM[0])
    for kind, x, y, flip in stamped:                                           # 땅에 구운 것의 몸은 그늘보다 위에 그려져 있습니다
        a, foot, _ = journey_ground.flipped(kind, flip)
        l, t, r, b = max(x - foot[0], 0), max(y - foot[1], 0), min(x - foot[0] + a.shape[1], dark.shape[1]), min(y - foot[1] + a.shape[0], dark.shape[0])
        if l < r and t < b:
            dark[t:b, l:r][a[t - y + foot[1]:b - y + foot[1], l - x + foot[0]:r - x + foot[0], 3] > 127] = 0
    most = float(dark.max())
    dark = np.round(dark / most * 255).astype(np.uint8)
    CELL, WIDE = 128, 2048
    cuts = []
    for y0 in range(0, dark.shape[0], CELL):
        for x0 in range(0, dark.shape[1], CELL):
            part = dark[y0:y0 + CELL, x0:x0 + CELL]
            if part.any():
                ys, xs = np.flatnonzero(part.any(1)), np.flatnonzero(part.any(0))
                cuts.append((int(x0 + xs[0]), int(y0 + ys[0]), int(xs[-1] - xs[0] + 1), int(ys[-1] - ys[0] + 1)))
    x = y = row = 0
    cells = []
    for left, top, w, h in sorted(cuts, key=lambda cut: (-cut[3], cut)):
        if x + w > WIDE:
            x, y, row = 0, y + row, 0
        cells.append([left, top, w, h, x, y])
        x, row = x + w, max(row, h)
    out = np.zeros((y + row, WIDE), np.uint8)
    for left, top, w, h, x, y in cells:
        out[y:y + h, x:x + w] = dark[top:top + h, left:left + w]
    Image.fromarray(out).save(GAME / f"hems/{ground}_shade.png", optimize=True)
    (GAME / f"hems/{ground}_shade.json").write_text(json.dumps({"dim": [round(float(v), 4) for v in land.DIM], "most": round(most, 4), "cells": sorted(cells, key=lambda cell: cell[1])}, separators=(",", ":")))
    print(f"{name:12} 그림자 {len(cells)}조각, {out.shape[1]}x{out.shape[0]}")


def holes(name):
    """굴의 ㄱ [(x, y)]. 길이 곧은 줄로 끊기는데 그 너머의 바닥이 그대로 밝고, 문도 막는 말도 없는 데. 너머가 어둠에 잠기는 끝은 거기까지인 줄 압니다."""
    data = json.loads((GAME / f"map/{name}.json").read_text())
    walk = (np.array(Image.open(GAME / "map" / data["walk"]).convert("L")) > 127).astype(np.uint8)
    light = cv2.resize(np.array(Image.open(GAME / "map" / data["picture"]).convert("L")), walk.shape[::-1], interpolation=cv2.INTER_AREA).astype(np.float32)
    land = walk.copy()
    for rule in data.get("barred", []):
        x, y, r = (int(v) // K for v in rule["edge"])
        cv2.circle(land, (x, y), r + 3, 0, -1)      # 줄이 길의 끝 바로 바깥에 있어도 말합니다(fight.gd 의 _pushes)
    _, label = cv2.connectedComponents(land, connectivity=4)
    land = label == label[int(data["start"][1]) // K, int(data["start"][0]) // K]
    ys, xs = np.mgrid[:walk.shape[0], :walk.shape[1]]
    out = []
    for turn in range(4):      # 네 쪽을 차례로 위로 돌려놓고, 위쪽의 끝만 봅니다
        w, lit, ok, gx, gy = (np.rot90(one, turn) for one in (walk, light, land, xs, ys))
        rim = w & ~np.vstack([np.zeros_like(w[:1]), w[:-1]]) & 1
        for row in np.flatnonzero(rim.sum(1) >= 22):
            steps = np.flatnonzero(np.diff(np.concatenate([[0], rim[row].astype(int), [0]])))
            for a, b in zip(steps[::2], steps[1::2]):
                past = lit[max(row - 12, 0):row - 2, a:b] if row > 4 else lit[row:row + 10, a:b]      # 그림의 끝까지 이어진 길이면 안쪽의 밝기로 봅니다
                x, y = int(gx[row, (a + b) // 2]) * K, int(gy[row, (a + b) // 2]) * K
                if 22 <= b - a <= 75 and past.mean() > DARK and ok[row, a:b].any() and not any(np.hypot(one["at"][0] - x, one["at"][1] - y) < one["near"] + 120 for one in data.get("exits", [])):
                    out.append((x, y))
    return out


def count(names, folder=None):
    total = [0, 0, 0, 0]
    for name in names:
        if name in CAVES:
            ends = holes(name)
            total[0] += len(ends)
            print(f"{name:12} ㄱ {len(ends):2}  (굴)   " + "  ".join(f"ㄱ {x},{y}" for x, y in ends))
            continue
        look = Look(name)
        walls, ends, shams = look.walls(), look.ends(), look.shams()
        rim = cv2.morphologyEx(look.reach.astype(np.uint8), cv2.MORPH_GRADIENT, np.ones((3, 3), np.uint8)).sum() / 2 * K
        long = sum(one["long"] for one in walls)
        total = [a + b for a, b in zip(total, (len(ends), len(walls), len(shams), long))]
        print(f"{name:12} ㄱ {len(ends):2}  ㄴ {len(walls):3} (모두 {long:6}px, 가장자리의 {long / rim:4.0%})  ㄷ {len(shams):2}   " + "  ".join([f"ㄱ {one[0]} {one[1]},{one[2]}({one[3]} 뒤)" for one in ends] + [f"ㄴ {one['at'][0]},{one['at'][1]}({one['long']}px)" for one in walls[:5]]), flush=True)
        if folder:
            Path(folder).mkdir(parents=True, exist_ok=True)
            Image.fromarray(look.drawn(walls)).save(Path(folder) / f"{name}.png")
    print(f"{'모두':12} ㄱ {total[0]:2}  ㄴ {total[1]:3} (모두 {total[3]}px)  ㄷ {total[2]:2}")
    return sum(total[:3])


if __name__ == "__main__":
    args = sys.argv[1:]
    folder = args[args.index("--draw") + 1] if "--draw" in args else None
    names = [a for a in args[1:] if not a.startswith("--") and a != folder]
    if args[:1] == ["count"]:
        count(names or MAPS + CAVES, folder)
    elif args[:1] == ["check"]:
        if left := count(names or MAPS + CAVES):
            sys.exit(f"막힌 데와 걸을 수 있는 데가 똑같아 보이는 자리가 {left}곳 남았습니다. 어디인지는 count --draw 로 봅니다")
        print("HEMS OK")
    elif args[:1] == ["plant"]:
        plant(names or list(PLANTS))
    elif args[:1] == ["bind"]:
        for sheet in sorted({PLANTS[name]["sheet"] for name in names or PLANTS}):
            bind(sheet)
        for name in names or PLANTS:
            if "shades" in PLANTS[name]:
                shade(name)
    else:
        sys.exit(__doc__)
