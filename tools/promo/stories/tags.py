"""「꼬리표」 도적 소굴에서 몇 년을 보낸 리드가, 빼앗긴 물건마다 주인의 이름을 몰래 달아 두었습니다. 말은 게임의 것(lair.py 의 FINDS) 그대로입니다."""
from pathlib import Path

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
CUT = Path(__file__).resolve().parents[3] / "game/assets/ending"
ROOM = {"glow": 0.42, "edge": 0.30, "warm": 0.04, "fade": 0.0, "lift": 0.22}      # 우두머리의 방은 감옥보다 어둡습니다
STILL = [[0.03, "put(world.finds, '_rules', {})"], [0.03, "world.finds._glints.stolen.hide()"], [0.04, "reed.lead([])"],
         [0.05, "reed.place(Vector2(754, 930), Vector2(-1, 0.2))"], [0.05, "stand(hero, Vector2(614, 948), Vector2(-1, 0.1))"]]

STORY = {
    "sec": 34.0,
    "films": {
        "heap": {
            "args": ["--map=lair"], "size": (1080, 1440), "skip": 1.0, "sec": 14.0, "eye": [[0, 620, 665]],
            "acts": STILL + [[4.0, "put(hero, 'facing', Vector2(1, 0.1).normalized())"], [8.0, "put(hero, 'facing', Vector2(-1, 0.1))"], [10.2, "put(hero, 'facing', Vector2(1, 0.1).normalized())"]],
        },
        # 리드가 먼저 나가고, 소년은 한 번 더 보고 뒤따라갑니다
        "leave": {
            "args": ["--map=lair"], "size": (1080, 1440), "skip": 0.5, "sec": 7.6, "eye": [[0, 620, 665]],
            "acts": STILL + [[1.0, "reed.go(Vector2(1300, 800))"], [2.2, "put(hero, 'facing', Vector2(0.9, -0.3).normalized())"], [2.9, "put(hero, 'facing', Vector2(-1, 0.1))"]],
            "walk": [[0, 614, 948], [4.0, 614, 948], [6.4, 1240, 800, "line"]],
        },
        # 골짜기의 밤. 마을마다 불이 켜져 있습니다
        "valley": {
            "args": ["--map=ferry", "--camp=watch"], "size": (720, 1280), "skip": 3.0, "sec": 9.6, "eye": [[0, 4560, 2420], [3.0, 4560, 2420], [9.6, 4500, 2300, "line"]],
            "acts": [[0.5, "ferry.boat.hide()"]], "every": ["put(camp, '_snore', -1.0)"],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "heap", "from": 1.1, "mood": ROOM, "cam": [(0, 456, 940, 6.6), (3.2, 474, 976, 4.8)]},
        {"at": 3.2, "film": "heap", "from": 2.0, "mood": ROOM, "cam": [(0, 592, 926, 2.55), (2.6, 592, 920, 2.7, "line")]},
        {"at": 5.8, "film": "heap", "from": 4.2, "mood": ROOM, "cam": [(0, 610, 902, 5.0), (2.4, 610, 899, 5.2, "line")]},
        {"at": 8.2, "film": "heap", "from": 5.0, "mood": ROOM, "cam": [(0, 738, 888, 5.0), (2.2, 738, 885, 5.2, "line")]},
        {"at": 10.4, "film": "heap", "from": 6.0, "mood": ROOM, "cam": [(0, 418, 966, 7.0), (3.0, 552, 984, 7.0)]},
        {"at": 13.4, "art": CUT / "cut_that_night.png", "mix": 0.4, "mood": "memory", "cam": [(0, 0.80, 0.5, 1.0), (3.6, 0.62, 0.5, 1.06)]},
        {"at": 16.8, "film": "heap", "from": 9.0, "mood": ROOM, "mix": 0.4, "cam": [(0, 600, 904, 4.8), (2.6, 598, 900, 5.1, "line")]},
        {"at": 19.4, "film": "heap", "from": 10.5, "mood": ROOM, "cam": [(0, 734, 888, 4.8), (3.2, 734, 884, 5.1, "line")]},
        {"at": 22.6, "film": "leave", "from": 0.7, "mood": ROOM, "cam": [(0, 566, 922, 2.7), (3.2, 540, 924, 3.1), (5.8, 474, 950, 4.6)]},
        {"at": 28.2, "film": "valley", "from": 3.4, "mix": 0.8, "cam": [(0, 0, 0, 1.52)], "follow": True},
    ],
    "cards": [(0.0, 3.1, "note", "도적 우두머리의 방, 맨 구석"), (0.0, 3.1, "hook", "그건 전부\n남의 집 물건이야.", "reed"), (31.4, 34.0, "title", "Blacksmith Return")],
    "lines": [
        (3.4, 5.7, "reed", "꼬리표, 내가 달아 놨어."),
        (6.0, 8.1, "hero", "몰래 이런 걸\n하고 있었어?"),
        (8.4, 10.3, "reed", "장부도 있지."),
        (10.6, 13.3, "reed", "어느 마을 누구네 건지\n다 적혀 있어."),
        (13.8, 16.7, "", "12년 전, 소년도\n빼앗긴 적이 있습니다."),
        (17.1, 19.3, "hero", "……이걸 다\n지고 다니자고?"),
        (19.6, 22.5, "reed", "배달은 안 해.\n찾으러 오라고 하면 되지."),
        (28.7, 31.2, "", "주인들은\n아직 모릅니다."),
    ],
    "songs": [(BGM / "Childhood.mp3", 20.0, 0.0, 34.0, 1.0, 0.05, 2.4)],
}
