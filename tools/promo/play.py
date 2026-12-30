"""플레이 쇼츠(싸움 위주의 신나는 세로 영상)의 도구입니다. 한 편의 표는 이야기 쇼츠처럼 stories/<이름>.py 이고, 찍고 묶는 것도 story.sh 가 합니다.
여기에는 싸움을 고르고, 칼이 닿는 순간을 곡의 박에 맞추고, 카메라를 사람에게 붙이는 것이 있습니다. 곡의 박은 표마다 맨 위에 적습니다(flail 은 e, slime 은 b).

    ./tools/promo/play.sh <이름> <장면> 1-20          창 없이 여러 판(seed)을 해 보고, 판마다 얼마나 볼 만한지 한 줄로 적습니다. 한 번 해 본 판은 다시 하지 않습니다
    ./tools/promo/play.sh <이름> <장면> 7 --tell      그 판에서 언제 무엇을 했는지 차례로 적습니다. 때는 모두 장면이 열린 뒤의 초이고, 표의 pace 에 그대로 씁니다
        게임이나 play.gd, story.gd 를 고쳤으면 --again 을 더해 다시 해 봅니다

표에서 쓰는 것:
    Fight(film)               그 장면의 기록. 찍기 전에는 창 없이 한 판을 해서 얻습니다(같은 seed 면 찍을 때와 똑같습니다)
      .cut(at, pace, ...)     컷 하나. pace 는 [(컷의 몇 초, 장면의 몇 초), ...] 이고 그 사이는 고르게 흐릅니다. 칼이 닿는 때를 박에 놓으면, 사이의 빠르기는 저절로 조금 빨라지거나 느려집니다
"""
import json
import math
import multiprocessing
import subprocess
import sys

import numpy as np

import story
from story import CACHE, GAME, H, W


# --- 기록 ---

ROW = ["t", "x", "y", "air", "state", "stage", "st", "struck", "hp", "heat", "ablaze", "held", "safe", "halted", "foes"]
FOE = ["id", "kind", "x", "y", "air", "state", "st", "hp"]
SQUASH = 0.77               # 바닥이 눕혀 보이는 정도(rules.gd 의 SQUASH)
SPAN = 0.0                  # 해 보는 판의 길이(초)를 늘립니다. 한 판에서 여러 토막을 쓰면 표에서 play.SPAN 을 그 판의 길이로 적어, 한 번 해 본 것을 함께 쓰게 합니다


def scouted(film, seed=None, again=False):
    """창 없이 한 판을 하고 기록을 돌려줍니다. 같은 장면과 seed 면 해 둔 것을 읽습니다."""
    plan = {**film, "skip": 0.0, "sec": max(float(film["sec"]), SPAN)}
    if seed is not None:
        plan["seed"] = seed
    folder = story.folder_of(plan)
    at = CACHE / "scout" / folder.name
    if again or not (at / "trace.json").exists():
        at.mkdir(parents=True, exist_ok=True)
        fps = film.get("fps", 30)
        (at / "plan.json").write_text(json.dumps(story.spec_of(plan), ensure_ascii=False))
        done = subprocess.run([str(GAME / "tests/godot.sh"), "--headless", "--path", str(story.stage(tuple(film["size"]))), "--fixed-fps", str(fps), "--quit-after", str(int(plan["sec"] * fps) + 60),
                               "--", *film["args"], "--promo", f"--story={at / 'plan.json'}", f"--trace={at / 'trace.json'}"], capture_output=True, text=True)
        (at / "log.txt").write_text(done.stdout + done.stderr)
        wrong = [line for line in (done.stdout + done.stderr).splitlines() if "SCRIPT ERROR" in line or "STORY 식" in line or "Parse Error" in line]
        if wrong or not (at / "trace.json").exists():
            (at / "trace.json").unlink(missing_ok=True)
            raise SystemExit(f"한 판을 하지 못했습니다({at})\n" + "\n".join(wrong or (done.stdout + done.stderr).splitlines()[-12:]))
    return json.loads((at / "trace.json").read_text())


class Fight:
    def __init__(self, film, seed=None, again=False):
        self.film = film if seed is None else {**film, "seed": seed}
        kept = scouted(self.film, again=again)
        shot = story.folder_of(self.film) / "trace.json"
        if multiprocessing.current_process().name == "MainProcess" and shot.exists() and (shot.parent / "done").exists():      # 찍은 판이 해 본 판과 같은지 봅니다. 다르면 표에 적은 때가 어긋납니다
            real = json.loads(shot.read_text())
            first = {row[0]: row[1:3] for row in kept["rows"]}
            off = [row[0] for row in real["rows"] if row[0] not in first or abs(first[row[0]][0] - row[1]) + abs(first[row[0]][1] - row[2]) > 1.0]
            if off:
                print(f"찍은 판이 해 본 판과 다릅니다: {off[0]}초부터 {len(off)}장", file=sys.stderr)
        self.rows = [dict(zip(ROW, row)) for row in kept["rows"]]
        for row in self.rows:
            row["foes"] = [self._foe(one) for one in row["foes"]]
        self.heard = kept["heard"]
        self.times = np.array([row["t"] for row in self.rows])

    @staticmethod
    def _foe(one):
        foe = dict(zip(FOE, one))
        rest = one[len(FOE):]
        if foe["kind"].startswith("chief"):
            foe["move"] = rest[0]
            if len(rest) > 1:
                foe["ball"] = rest[1:4]
        elif foe["kind"].startswith("slime"):
            foe["size"], foe["color"] = rest[:2]
        return foe

    def at(self, t):
        return self.rows[int(min(max(np.searchsorted(self.times, t - 1e-4), 0), len(self.rows) - 1))]

    def told(self):
        """언제 무엇을 했는지 [(초, 무엇, 자세히), ...]."""
        out, last, far = [], {}, {}
        was = self.rows[0]
        for row in self.rows[1:]:
            t = row["t"]
            if row["state"] != was["state"] or (row["state"] == "attack" and row["stage"] != was["stage"]) or row["st"] < was["st"] - 0.05:
                if row["state"] == "roll":
                    out.append((t, "구르기", ""))
                elif row["state"] == "release":
                    out.append((t, "불을 치켜듦", ""))
                elif row["state"] == "attack":
                    out.append((t, "휘두름", f"{row['held']} {row['stage'] + 1}단"))
                elif row["state"] in ("hurt", "down"):
                    out.append((t, "!! 맞음", ""))
            if row["hp"] < was["hp"]:
                out.append((t, "!! 다침", f"{was['hp'] - row['hp']:.0f}"))
            if row["held"] != was["held"]:
                out.append((t, "바꿔 듦", row["held"]))
            if row["ablaze"] > 0 and was["ablaze"] <= 0:
                out.append((t, "불이 터짐", ""))
            if row["ablaze"] <= 0 and was["ablaze"] > 0:
                out.append((t, "불이 꺼짐", ""))
            if row["heat"] >= 1.0 and was["heat"] < 1.0:
                out.append((t, "다 달아오름", ""))
            before = {foe["id"]: foe for foe in was["foes"]}
            cut = []
            for foe in row["foes"]:
                old = before.get(foe["id"])
                if old is None:
                    out.append((t, "나타남", f"{foe['kind']}{foe['id']} {foe.get('color', '')} {foe.get('size', '')}"))
                    continue
                if foe["hp"] < old["hp"]:
                    cut.append((foe["id"], old["hp"] - foe["hp"], foe["hp"]))
                if (foe["state"], foe.get("move")) != (old["state"], old.get("move")):
                    if foe["state"] in ("warn", "strike", "hold", "yank", "slip", "kneel", "flung", "swell", "yield"):
                        out.append((t, "적", f"{foe['kind']}{foe['id']} {foe['state']} {foe.get('move', '')}"))
                if foe.get("ball") and foe["state"] in ("strike", "yank"):      # 쇠공이 얼마나 가까이 지나갔는지
                    gap = math.hypot(foe["ball"][0] - row["x"], (foe["ball"][1] - row["y"]) / SQUASH)
                    far[foe["move"], foe["state"]] = min(far.get((foe["move"], foe["state"]), 9e9), gap)
                elif old.get("ball") and (old["move"], old["state"]) in far:
                    out.append((t, "비킴", f"{old['move']} {old['state']} 쇠공까지 {far.pop((old['move'], old['state'])):.0f}px"))
            for one in before:
                if one not in {foe["id"] for foe in row["foes"]}:
                    out.append((t, "사라짐", f"{before[one]['kind']}{one}"))
            blades = [c for c in cut if c[1] >= 9]
            if blades:
                out.append((t, "벰" if row["state"] == "attack" and row["struck"] else "뎀", " ".join(f"{i}번 -{d:.0f}(남은 {h:.0f})" for i, d, h in blades)))
            was = row
        return out

    # --- 컷 ---

    def spot(self, who, t):
        """그때 그 사람이 선 자리. who 는 hero, boss, 적의 번호, 또는 ball(쇠공)."""
        row = self.at(t)
        if who == "hero":
            return row["x"], row["y"]
        for foe in row["foes"]:
            if foe["id"] == who or (who == "boss" and foe["kind"].startswith("chief")):
                return foe["x"], foe["y"]
            if who == "ball" and foe.get("ball"):
                return foe["ball"][0], foe["ball"][1]
        return None

    def cut(self, at, pace, size=1.5, who=("hero", "boss"), lean=0.5, lift=-60, ease=0.2, room=(130, 210), punch=(), shift=(0, 0), **more):
        """컷 하나. 카메라는 who 의 두 사람 사이(lean 0 이면 앞사람, 1 이면 뒷사람)를 흔들림 없이 따라갑니다.
        size 는 배율이거나 [(컷의 몇 초, 배율), ...] 이고, 두 사람이 room 만큼의 여백을 두고 화면에 들어오지 않으면 그만큼만 물러납니다.
        punch 는 [(장면의 몇 초, 다가가는 정도), ...] 로, 그 순간 훅 다가갔다가 스르르 돌아옵니다. ease 는 따라가는 부드러움(초), lift 는 사람의 발에서 위로 보는 거리입니다."""
        outs, ins = np.array([key[0] for key in pace], float), np.array([key[1] for key in pace], float)
        assert (np.diff(outs) > 0).all() and (np.diff(ins) > 0).all(), f"컷 {at}: pace 의 때가 거꾸로 갑니다 {pace}"
        fps, long = 60, outs[-1]
        pad = int(ease * 3 * fps) + 1
        ts = np.arange(-pad, int(long * fps) + pad + 1) / fps
        film_t = np.interp(ts, outs, ins)
        film_t = np.where(ts < 0, ins[0] + ts * (ins[1] - ins[0]) / (outs[1] - outs[0]), np.where(ts > long, ins[-1] + (ts - long) * (ins[-1] - ins[-2]) / (outs[-1] - outs[-2]), film_t))
        ones, twos, last = [], [], None
        for t in np.maximum(film_t, 0.1):      # 사람들은 0.05초에 자리에 섭니다. 그 앞의 자리를 보면 카메라가 엉뚱한 데서 떠납니다
            one = self.spot(who[0], t)
            two = self.spot(who[1], t) if len(who) > 1 else one
            one, two = one or last or two, two or one or last
            last = one
            ones.append(one)
            twos.append(two)
        head = next(spot for spot in ones if spot)      # 아직 불러 세우지 않은 때를 물으면 처음 선 자리를 봅니다
        ones, twos = np.array([spot or head for spot in ones], float), np.array([spot or head for spot in twos], float)
        want = np.interp(ts, *zip(*size)) if isinstance(size, (list, tuple)) else np.full(len(ts), float(size))
        gap = np.abs(ones - twos)
        want = np.minimum(want, np.minimum(W / (gap[:, 0] + room[0] * 2), H / (gap[:, 1] + room[1] * 2))) if len(who) > 1 else want
        middle = ones * (1 - lean) + twos * lean + np.array([shift[0], lift + shift[1]])
        heft = np.exp(-0.5 * (np.arange(-pad, pad + 1) / fps / ease) ** 2)
        soft = lambda line: np.convolve(np.pad(line, pad, mode="edge"), heft / heft.sum(), mode="valid")
        xs, ys, sizes = soft(middle[:, 0]), soft(middle[:, 1]), soft(want)
        for when, much in punch:
            now = np.interp(when, ins, outs)
            sizes = sizes * (1 + np.where(ts >= now - 1 / fps, much * np.exp(-np.maximum(ts - now, 0) / 0.13), 0))
        (ex, ey), (wide, tall) = self.film["eye"][0][1:3], self.film["size"]
        xs = np.clip(xs, ex - wide / 2 + W / sizes / 2, ex + wide / 2 - W / sizes / 2)
        ys = np.clip(ys, ey - tall / 2 + H / sizes / 2, ey + tall / 2 - H / sizes / 2)
        cam = [(round(float(t), 4), round(float(x), 2), round(float(y), 2), round(float(z), 4), "line") for t, x, y, z in zip(ts, xs, ys, sizes) if -1 / fps < t]
        name = more.pop("film")
        return {"at": at, "film": name, "pace": [(float(a), float(b), "line") for a, b in zip(outs, ins)], "cam": cam, **more}

    def worth(self):
        """한 줄로 줄인 판의 모습."""
        told = self.told()
        count = lambda word: sum(1 for one in told if one[1] == word)
        near = [float(one[2].rsplit(" ", 1)[1][:-2]) for one in told if one[1] == "비킴"]
        foes = self.rows[-1]["foes"]
        return (f"다침 {count('!! 다침')}  벰 {count('벰'):2d}  구르기 {count('구르기'):2d}  불 {count('불이 터짐')}  아슬아슬 {sum(1 for v in near if v < 95)}/{len(near)}  "
                f"끝 {self.rows[-1]['t']:.1f}초 남은 적 {sum(1 for f in foes if f['hp'] > 0)}")


def main():
    name, film = sys.argv[1:3]
    first, _, last = next((a for a in sys.argv[3:] if not a.startswith("--")), "7").partition("-")
    table = story.module_of(name)
    film = table.STORY["films"][film] if film in table.STORY["films"] else table.FILMS[film]
    for seed in range(int(first), int(last or first) + 1):
        fight = Fight(film, seed, "--again" in sys.argv)
        print(f"seed {seed:3d}  {fight.worth()}", flush=True)
        if "--tell" in sys.argv:
            for t, what, more in fight.told():
                print(f"  {t:7.3f}  {what}  {more}")


if __name__ == "__main__":
    main()
