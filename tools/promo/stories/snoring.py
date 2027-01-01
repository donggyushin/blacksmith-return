"""「나 코 안 골아」 소굴에서 늘 한쪽 눈을 뜨고 자던 리드가, 처음으로 두 눈을 다 감고 잔 밤의 이야기입니다. 말은 게임의 것(ferry_camp.py 의 sits, watch, morning) 그대로입니다."""
from pathlib import Path

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
FIRE, WATCH = 7.0, 6.0          # 모닥불 곁과 엘프 곁의 장면에서 쓰기 시작하는 때
REED, ELF, PRIEST = "folk.reed", "folk.elf", "folk.priest"


def face(t, who, x, y):
    return [t, f"put({who}, 'facing', Vector2({x}, {y}).normalized())"]


STORY = {
    "sec": 34.0,
    "films": {
        "fire": {
            "args": ["--map=ferry", "--camp=talk"], "size": (1080, 1920), "skip": FIRE - 0.1, "sec": FIRE + 10.0,
            "eye": [[0, 5400, 1600]],
            "acts": [[2.6, "camp._chat('reed')"], face(FIRE - 0.3, REED, -0.8, 0.6), face(FIRE - 0.3, "hero", -1.0, 0.1),
                     face(FIRE + 0.7, REED, 0.8, 0.3), face(FIRE + 2.7, REED, -0.8, 0.6), face(FIRE + 5.3, "hero", -0.8, 0.6), face(FIRE + 6.0, "hero", -1.0, 0.1), face(FIRE + 7.8, REED, 0.8, 0.3)],
        },
        "tent": {
            "args": ["--map=ferry", "--camp=watch"], "size": (720, 1280), "skip": 0.1, "sec": 7.0,
            "eye": [[0, 5460, 1420]],
            "acts": [face(4.6, "hero", 1.0, 0.3), face(5.4, "hero", 0.1, 1.0)],
        },
        "elf": {
            "args": ["--map=ferry", "--camp=watch"], "size": (720, 1280), "skip": WATCH - 0.1, "sec": WATCH + 7.0,
            "eye": [[0, 5130, 1590]],
            "acts": [[3.0, "camp._confide()"], face(WATCH - 0.3, ELF, 0.8, 0.6), face(WATCH - 0.3, "hero", -1.0, -0.2), face(WATCH + 3.9, "hero", -0.8, 0.6)],
        },
        "morning": {
            "args": ["--map=ferry", "--camp=morning"], "size": (1080, 1440), "skip": 0.1, "sec": 13.0,
            "eye": [[0, 5310, 1520]],
            "acts": [[4.6, "freeze_story()"], [4.62, "put(folk.reed, 'motion', '')"], [4.62, "folk.reed.look_at_spot(hero.position)"], face(4.7, ELF, -0.8, 0.6), face(4.8, PRIEST, -0.8, 0.6),
                     face(6.7, REED, -0.8, 0.6), face(8.0, REED, 0.8, 0.5), face(9.6, REED, 0.0, 1.0), [11.4, "tread(folk.reed, [Vector2(5420, 1470), Vector2(5700, 1400)], 120.0)"]],
        },
        # 돌문 아래의 길을 리드가 먼저 내빼고, 둘은 걷고, 소년이 뒤따라 뛰어갑니다
        "leave": {
            "args": ["--map=ferry", "--camp=morning"], "size": (720, 1280), "skip": 3.2, "sec": 9.4,
            "eye": [[0, 5850, 1190], [3.4, 5850, 1190], [9.4, 6036, 1190, "line"]],
            "acts": [[2.4, "freeze_story()"], [2.5, "stand(folk.reed, Vector2(5880, 1316), Vector2(1, 0))"], [2.5, "stand(folk.elf, Vector2(5785, 1334), Vector2(1, 0))"], [2.5, "stand(folk.priest, Vector2(5700, 1318), Vector2(1, 0))"], [2.5, "stand(hero, Vector2(5470, 1360), Vector2(1, 0))"],
                     [2.6, "tread(folk.reed, [Vector2(6420, 1300)], 250.0, false)"], [2.6, "tread(folk.elf, [Vector2(6420, 1322)], 96.0)"], [2.6, "tread(folk.priest, [Vector2(6420, 1306)], 96.0)"], [2.7, "put(world, 'over', false)"]],
            "walk": [[0, 5470, 1360, "wait"], [3.9, 5470, 1360], [6.3, 5880, 1350, "line"], [9.4, 6170, 1346, "line"]],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "fire", "from": FIRE, "cam": [(0, 5452, 1560, 2.4), (2.8, 5462, 1536, 2.7, "line")]},
        {"at": 2.8, "film": "fire", "from": FIRE + 2.8, "cam": [(0, 5436, 1468, 5.0), (2.8, 5434, 1464, 5.4, "line")]},
        {"at": 5.6, "film": "fire", "from": FIRE + 5.6, "cam": [(0, 5522, 1476, 5.0), (2.0, 5522, 1474, 5.2, "line")]},
        {"at": 7.6, "film": "fire", "from": FIRE + 7.6, "cam": [(0, 5444, 1466, 5.4), (1.8, 5444, 1464, 5.6, "line")]},
        {"at": 9.4, "film": "tent", "from": 0.7, "mix": 0.5, "cam": [(0, 5526, 1362, 3.4), (3.0, 5534, 1352, 3.8, "line")]},
        {"at": 12.4, "film": "tent", "from": 4.4, "cam": [(0, 5390, 1310, 4.6), (1.6, 5390, 1308, 4.8, "line")]},
        {"at": 14.0, "film": "elf", "from": WATCH, "cam": [(0, 5104, 1552, 5.2), (2.8, 5104, 1548, 5.5, "line")]},
        {"at": 16.8, "film": "elf", "from": WATCH + 3.0, "cam": [(0, 5172, 1574, 5.2), (2.9, 5170, 1571, 5.7, "line")]},
        {"at": 19.7, "film": "morning", "from": 1.5, "mood": "day", "mix": 0.7, "cam": [(0, 5258, 1470, 3.1), (2.5, 5256, 1464, 3.4, "line")]},
        {"at": 22.2, "film": "morning", "from": 5.0, "mood": "day", "cam": [(0, 5164, 1500, 4.4), (1.6, 5164, 1498, 4.5, "line")]},
        {"at": 23.8, "film": "morning", "from": 6.8, "mood": "day", "cam": [(0, 5250, 1452, 5.2), (1.3, 5250, 1451, 5.3, "line")]},
        {"at": 25.1, "film": "morning", "from": 8.1, "mood": "day", "cam": [(0, 5440, 1462, 5.2), (1.1, 5440, 1461, 5.3, "line")]},
        {"at": 26.2, "film": "morning", "from": 9.2, "mood": "day", "cam": [(0, 5352, 1500, 5.2), (1.4, 5352, 1499, 5.3, "line")]},
        {"at": 27.6, "film": "morning", "from": 10.6, "mood": "day", "cam": [(0, 5262, 1462, 4.4), (0.9, 5262, 1462, 4.4), (2.2, 5300, 1456, 4.2)]},
        {"at": 29.6, "film": "leave", "from": 3.4, "mood": "day", "mix": 0.4, "follow": True, "cam": [(0, 0, 0, 1.56)]},
    ],
    "cards": [(0.0, 2.8, "note", "도적 소굴을 떠난 첫날 밤"), (0.0, 2.8, "hook", "거기선 늘\n한쪽 눈을 뜨고 잤거든.", "reed"), (30.4, 34.0, "title", "Blacksmith Return")],
    "lines": [
        (2.9, 5.5, "reed", "……오늘은 둘 다\n감아 보려고."),
        (5.7, 7.5, "hero", "푹 자. 코 골면 깨울게."),
        (7.7, 9.3, "reed", "나 코 안 골아."),
        (9.9, 12.3, "reed", "드르렁…… 쿠우울……"),
        (12.5, 13.9, "hero", "……안 곤다더니."),
        (14.1, 16.8, "elf", "아까 보니까,\n두 눈을 다 꼭 감고 자던데요."),
        (17.1, 19.7, "hero", "……그래요? 다행이다."),
        (20.0, 22.1, "reed", "하암……. 오랜만에 푹 잤네."),
        (22.3, 23.7, "hero", "코를 그렇게 골더니."),
        (23.9, 25.0, "reed", "안 골았어."),
        (25.1, 26.1, "elf", "골았어요."),
        (26.2, 27.5, "priest", "골았습니다."),
        (27.9, 30.0, "reed", "……가자. 마을은 이 길 끝이야."),
    ],
    "songs": [(BGM / "Midvinter.mp3", 1.35, 0.0, 34.0, 0.9, 0.05, 2.4)],
}
