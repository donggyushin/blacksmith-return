"""표로 움직이는 맵(첫 마을, 여관)의 장면을 맵 json 에서 그대로 꺼내, 쇼츠의 표(stories/<이름>.py)의 tell 에 넣습니다.
게임의 대사나 사람의 자리가 바뀌면 찍을 표도 함께 바뀌므로, 바뀐 장면만 저절로 다시 찍힙니다(찍어 둔 것은 표의 해시로 알아봄).

    from town import scene
    "tell": [[0.03, [{"hour": ["night"]}, *scene("village_night", "twelfth", 14, 20, secs=[3.0, 3.4])]]]
"""
import json
from functools import lru_cache
from pathlib import Path

MAPS = Path(__file__).resolve().parents[2] / "game/assets/map"
QUIET = 1.8         # secs 에 적지 않은 말이 머무는 초


@lru_cache(maxsize=None)
def table(where):
    return json.loads((MAPS / f"{where}.json").read_text())["town"]


def scene(where, which, start=0, stop=None, secs=(), leave=()):
    """맵 where 의 장면이나 이야기 which 의 start 번째 줄부터 stop 번째 줄 앞까지. secs 는 말하는 줄마다 머무는 초(차례대로), leave 는 뺄 줄의 번호입니다."""
    rows = table(where)
    if "/" in which:        # 가게에서 깎는 말은 "goods/leave" 처럼 가게와 방법으로 적습니다
        shop, way = which.split("/")
        talk = rows["shops"][shop]["ways"][way]
    else:
        talk = next(row["talk"] for kind in ("scenes", "folk", "looks") for row in rows.get(kind, []) if row["id"] == which and row.get("talk"))
    out, secs = [], list(secs)
    for k, line in list(enumerate(talk))[start:stop]:
        if k in leave:
            continue
        if isinstance(line, list):
            who, text, what, to = (line + ["", ""])[:4] if len(line) < 4 else line
            line = [who, text, what, to, secs.pop(0) if secs else QUIET]
        out.append(line)
    assert not secs, f"{where}/{which}: 말하는 줄보다 secs 가 {len(secs)}개 많습니다"
    return out
