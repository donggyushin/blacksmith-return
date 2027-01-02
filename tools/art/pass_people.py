"""다섯째 날(눈보라의 고개)의 장면에서만 쓰는 사람들의 몸짓과, 손에 들거나 땅에 놓는 작은 물건을 게임에 넣습니다.

    uv run --no-project --with pillow --with numpy python -I tools/art/pass_people.py [인물/동작]...

원본은 그림 폴더의 round-2026-12-29-north/people/pose/ 에 codex 가 그린 것이고, 주문서는 그 위의 BRIEF_PEOPLE.md 입니다. 한 장이 게임의 한 칸(256)이고 발의 자리도 같아, 옮겨 담기만 합니다.
앞모습뿐인 몸짓은 한 줄, 옆모습이 있는 것은 여덟 줄이고 그린 방향만 채웁니다. 옆모습을 한쪽만 그린 것은 반대쪽을 뒤집어 채웁니다(모루는 장갑이 오른손에만 있어 뒤집지 않음).
아직 그려지지 않은 것은 건너뜁니다. 넣은 뒤에는 --import 를 두 번 돌리고 그 사이에 tools/art/pack_sheets.py 를 돌립니다.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ART = Path.home() / "Documents/blacksmith-return-art/round-2026-12-29-north/people/pose"
GAME = Path(__file__).resolve().parents[2] / "game/assets"
CELL, FOOT = 256, (128, 200)
ROWS = ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]

SHEETS = {      # 인물/동작: {보는 쪽: 장들}
    "hero_bare/cup": {"S": ["hero_cup_0", "hero_cup_1"]},                     # 언덕에 등을 기대고 컵을 든 모루. 1 은 컵 속을 보다 웃음이 굳음
    "reed/cup": {"S": ["reed_cup_0", "reed_cup_1"]},
    "priest/jar": {"S": ["priest_jar_0", "priest_jar_1"], "E": ["priest_jar_2", "priest_jar_3"]},      # 꿀단지를 안은 토비. 앞의 장은 신나서, 뒤의 장은 겁먹어서
    "priest/gust": {"S": ["priest_gust_0", "priest_gust_1"]},                 # 등 뒤에서 불어온 더운 바람
    "priest/read": {"S": ["priest_read_0", "priest_read_1", "priest_read_2", "priest_read_3"]},      # 헛기침, 점잖게, 도취해서, 깜짝
    "reed/yawn": {"S": ["reed_yawn_0", "reed_yawn_1", "reed_yawn_2"]},
    "hero_bare/stroke": {"E": ["hero_stroke_0", "hero_stroke_1", "hero_stroke_2"]},      # 콧등을 쓸어내림
    "priest/fold": {"S": ["priest_fold_0"]},
    "priest/mail": {"S": ["priest_mail_0", "priest_mail_1", "priest_mail_2"]},      # 짐을 멘 채 품에서 편지를 꺼내 읽음. 2 는 고개를 들고 웃음
    "priest/lay": {"W": ["priest_lay_0", "priest_lay_1"]},                    # 곰의 코에 담요를 덮어 주고 토닥임
    "priest/spread": {"S": ["priest_spread_0", "priest_spread_1", "priest_spread_2"]},
    "hero_bare/lean": {"S": ["hero_lean_0", "hero_lean_1", "hero_lean_2"]},   # 곰의 등에 기대어 자는 밤
    "reed/lean": {"S": ["reed_lean_0", "reed_lean_1", "reed_lean_2", "reed_lean_3", "reed_lean_4"]},
    "priest/lean": {"S": ["priest_lean_0", "priest_lean_1"]},
    "priest/pick": {"S": ["priest_pick_0", "priest_pick_1"]},
}
# 거센 바람에 맞선 세 사람. 한 장(576x384)에 함께 그려져 있습니다: 칸 192, 윗줄은 바람을 등진 앞모습, 아랫줄은 바람을 안고 나아가는 뒷모습, 왼쪽부터 모루와 리드와 토비
BRACE = ("brace_sheet.png", ["hero_bare", "reed", "priest"])
BRACE_FOOT = [[(97, 178), (96, 180), (97, 180)], [(94, 166), (96, 172), (95, 166)]]      # 줄마다 사람마다 두 발의 한가운데
BRACE_ROWS = {"S": 0, "SE": 0, "SW": 0, "N": 1, "NE": 1, "NW": 1}      # 보는 쪽마다 쓸 줄. 바람을 안고 왼쪽으로 가는 NW 는 뒤집습니다
MARKS = ["mark_cup_0", "mark_cup_1", "mark_cup_2", "mark_eye_0", "mark_eye_1", "mark_eye_2", "mark_eye_3"]      # 둥근 확대 그림(closeup.gd). 곰의 눈은 곰의 폴더에서 eye_0~3 으로 나옵니다
PROPS = {      # 물건: [땅에 닿는 점이 아래 끝에서 올라온 만큼, 납작한 것인지]
    "jar_down_0": (5, False), "jar_down_1": (5, False), "jar_down_2": (5, False), "blanket_down": (22, True),
    "lean_blanket": (21, False),      # 곰의 등에 기댄 셋이 함께 덮는 털담요(people/quilt 의 둘째 안). 셋이 105px 씩 떨어져 앉고, 담요는 가운데 사람의 발보다 2px 앞에 놓습니다
}


def read(path: Path) -> np.ndarray:
    a = np.array(Image.open(path).convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    a[a[..., 3] == 0] = 0
    return a


def pack(name: str, ways: dict[str, list[str]]) -> bool:
    if not all((ART / f"{frame}.png").is_file() for frames in ways.values() for frame in frames):
        return False
    many = max(len(frames) for frames in ways.values())
    rows = ROWS if set(ways) != {"S"} else ["S"]
    sheet = np.zeros((CELL * len(rows), CELL * many, 4), np.uint8)
    for way, frames in ways.items():
        for k, frame in enumerate(frames):
            a = read(ART / f"{frame}.png")
            assert a.shape[:2] == (CELL, CELL), f"{frame}: {a.shape[1]}x{a.shape[0]}"
            sheet[ROWS.index(way) * CELL:(ROWS.index(way) + 1) * CELL, k * CELL:(k + 1) * CELL] = a
            if way == "E" and not name.startswith("hero"):
                sheet[ROWS.index("W") * CELL:(ROWS.index("W") + 1) * CELL, k * CELL:(k + 1) * CELL] = a[:, ::-1]
    Image.fromarray(sheet).save(GAME / "characters" / f"{name}.png", optimize=True)
    print(f"{name} {sheet.shape[1]}x{sheet.shape[0]}")
    return True


def brace() -> bool:
    path = ART.parents[1] / "pass/kit" / BRACE[0]
    if not path.is_file():
        return False
    whole = read(path)
    for x, who in enumerate(BRACE[1]):
        sheet = np.zeros((CELL * len(ROWS), CELL, 4), np.uint8)
        for way, y in BRACE_ROWS.items():
            foot = BRACE_FOOT[y][x]
            cell = np.zeros((CELL, CELL, 4), np.uint8)
            left, top = FOOT[0] - foot[0], FOOT[1] - foot[1]
            cell[top:top + 192, left:left + 192] = whole[y * 192:(y + 1) * 192, x * 192:(x + 1) * 192]
            sheet[ROWS.index(way) * CELL:(ROWS.index(way) + 1) * CELL] = cell[:, ::-1] if way == "NW" else cell
        Image.fromarray(sheet).save(GAME / "characters" / f"{who}/brace.png", optimize=True)
        print(f"{who}/brace {CELL}x{CELL * len(ROWS)}")
    return True


def main() -> None:
    given = sys.argv[1:]
    missing = [name for name, ways in SHEETS.items() if (not given or name in given) and not pack(name, ways)]
    if not given and not brace():
        missing.append("brace")
    for mark in [] if given else MARKS:
        path = ART / f"{mark}.png" if "eye" not in mark else ART.parents[1] / "bear/pose" / f"{mark.removeprefix('mark_')}.png"
        if path.is_file():
            Image.open(path).convert("RGBA").save(GAME / "ui" / f"{mark}.png", optimize=True)
        else:
            missing.append(mark)
    table = json.loads((GAME / "props/props.json").read_text())
    for prop, (up, flat) in {} if given else PROPS.items():
        if not (ART / f"{prop}.png").is_file():
            missing.append(prop)
            continue
        a = read(ART / f"{prop}.png")
        ys, xs = np.nonzero(a[..., 3])
        a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        table[prop] = {"foot": [a.shape[1] // 2, a.shape[0] - up], "radius": 0, "see": True} | ({"flat": True} if flat else {})
        Image.fromarray(a).save(GAME / "props" / f"{prop}.png", optimize=True)
        print(f"props/{prop} {a.shape[1]}x{a.shape[0]}")
    (GAME / "props/props.json").write_text(json.dumps(table))
    if missing:
        print("아직 그림이 없는 것:", " ".join(missing))


if __name__ == "__main__":
    main()
