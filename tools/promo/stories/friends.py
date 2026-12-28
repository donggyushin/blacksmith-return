"""「친구는, 언제부터 친구인가요?」 깊은 밤, 잠들지 않은 엘프와 소년의 이야기입니다. 말은 게임의 것(ferry_camp.py 의 watch) 그대로입니다."""
from pathlib import Path

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
AT = 6.0                              # 밤의 장면에서 영상의 0초가 되는 때
OUT, YOU, HIM = "Vector2(-0.8, 0.6)", "Vector2(0.8, 0.6)", "Vector2(-1.0, -0.2)"      # 골짜기 쪽, 엘프가 소년 쪽, 소년이 엘프 쪽


def turn(t, who, way):
    return [AT + t, f"put({who}, 'facing', {way}.normalized())"]


ELF, HERO = "folk.elf", "hero"
FOLK = ["reed", "elf", "priest", "boss", "axe", "club", "runt"]

STORY = {
    "sec": 33.6,
    "films": {
        "night": {
            "args": ["--map=ferry", "--camp=watch"], "size": (1080, 1920), "skip": AT - 0.1, "sec": AT + 28.0,
            "eye": [[0, 5040, 1700]],
            "acts": [[2.6, "put(camp, '_snore', -1.0)"], [3.0, "camp._confide()"],
                     turn(-0.2, ELF, OUT), turn(-0.2, HERO, OUT),
                     turn(5.2, HERO, HIM), turn(6.5, ELF, YOU), turn(9.0, HERO, HIM),
                     turn(15.9, ELF, OUT), turn(18.1, HERO, OUT), turn(19.0, HERO, HIM), turn(19.9, ELF, OUT), turn(22.9, HERO, HIM), turn(24.9, ELF, YOU)],
            "every": ["put(camp, '_snore', -1.0)"],
        },
        "day": {
            "args": ["--map=ferry", "--camp=stew"], "size": (1080, 1440), "skip": 1.6, "sec": 6.0,
            "eye": [[0, 5290, 1500]],
            "acts": [[0.3, "freeze_story()"], [0.32, "put(camp, '_sun', -1.0)"], [0.34, "camp._shine(Color('ffedcf'), 0.0, 0.0)"], [0.36, "camp._burn(1.0)"],
                     [0.4, "folk.boss.dress('orc_boss_bare')"], [0.4, "put(ferry._pot, 'visible', true)"], [0.4, "folk.runt.put(Vector2(5560, 1530))"], [0.42, "ferry.pet.stay(Vector2(5420, 1690))"], [0.42, "put(ferry.pet, 'visible', true)"]]
            + [[0.5, f"put(folk.{one}, 'held', 'bowl')"] for one in FOLK]
            + [[0.5, f"folk.{one}.look_at_spot(Vector2(5290, 1560))"] for one in FOLK]
            + [[0.6, "folk.runt.look_at_spot(ferry.pet.position)"], [1.0, "put(folk.runt, 'glee', 1.0)"], [1.0, "put(folk.priest, 'glee', 0.6)"]],
        },
        "valley": {
            "args": ["--map=ferry", "--camp=watch"], "size": (720, 1280), "skip": AT, "sec": AT + 7.4,
            "eye": [[0, 5040, 1760], [AT + 0.2, 5040, 1760], [AT + 6.6, 4760, 2150]],
            "acts": [[3.0, "camp._confide()"], turn(-0.2, ELF, OUT), turn(-0.2, HERO, OUT)],
            "every": ["put(camp, '_snore', -1.0)"],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "night", "from": AT, "cam": [(0, 5046, 1800, 1.50), (2.7, 5062, 1766, 1.62, "line")]},
        {"at": 2.7, "film": "night", "from": AT + 2.7, "cam": [(0, 5140, 1590, 3.0), (3.7, 5150, 1584, 3.25, "line")]},
        {"at": 6.4, "film": "night", "from": AT + 6.4, "cam": [(0, 5104, 1552, 5.3), (2.5, 5106, 1548, 5.6, "line")]},
        {"at": 8.9, "film": "night", "from": AT + 8.9, "cam": [(0, 5168, 1586, 4.4), (0.18, 5174, 1572, 5.3, "out"), (2.7, 5174, 1570, 5.5, "line")]},
        {"at": 11.6, "film": "night", "from": AT + 11.6, "cam": [(0, 5104, 1552, 5.5), (2.2, 5104, 1548, 5.8, "line")]},
        {"at": 13.8, "film": "night", "from": AT + 13.8, "cam": [(0, 5138, 1588, 3.5), (2.1, 5138, 1586, 3.65, "line")]},
        {"at": 15.9, "film": "night", "from": AT + 15.9, "cam": [(0, 5086, 1556, 5.0), (2.2, 5080, 1560, 5.0, "line")]},
        {"at": 18.1, "film": "night", "from": AT + 18.1, "cam": [(0, 5172, 1574, 5.3), (1.8, 5172, 1572, 5.5, "line")]},
        {"at": 19.9, "film": "day", "from": 2.0, "mood": "memory", "mix": 0.35, "sound": 0.0, "cam": [(0, 5296, 1500, 1.90), (3.4, 5300, 1488, 2.04, "line")]},
        {"at": 23.0, "film": "night", "from": AT + 23.0, "mix": 0.3, "cam": [(0, 5174, 1574, 5.3), (1.7, 5174, 1572, 5.5, "line")]},
        {"at": 24.7, "film": "day", "from": 3.4, "mood": "memory", "mix": 0.25, "sound": 0.0, "cam": [(0, 5420, 1660, 5.0), (1.2, 5420, 1658, 5.2, "line")]},
        {"at": 25.7, "film": "night", "from": AT + 25.0, "mix": 0.25, "cam": [(0, 5104, 1552, 5.5), (1.6, 5104, 1549, 5.7, "line")]},
        {"at": 27.2, "film": "valley", "from": AT, "mix": 0.8, "cam": [(0, 5040, 1760, 1.56), (0.2, 5040, 1760, 1.56), (6.6, 4760, 2150, 1.56)]},
    ],
    "cards": [(0.0, 2.7, "hook", "친구는, 언제부터\n친구인가요?", "elf"), (29.6, 33.6, "title", "Blacksmith Return")],
    "lines": [
        (2.8, 6.3, "hero", "음……. 같이 밥 먹고,\n같이 고생하면? 그때부터요."),
        (6.5, 8.8, "elf", "그럼 저희는 오늘부터네요."),
        (8.9, 11.5, "hero", "네? 그래도 돼요?\n저보다 훨씬 어른이시잖아요."),
        (11.7, 13.7, "elf", "나이가 많으면\n친구를 못 하나요?"),
        (13.8, 15.8, "hero", "아, 아뇨! 돼요! 친구 해요!"),
        (16.0, 18.0, "elf", "그럼 오크분들도 친구인가요?"),
        (18.2, 19.8, "hero", "어……. 그러네요?"),
        (20.0, 22.9, "elf", "오늘 하루에 친구가\n일곱이나 생겼어요."),
        (23.1, 24.6, "hero", "슬라임은요?"),
        (25.0, 27.2, "elf", "아. 여덟이요."),
    ],
    "songs": [(BGM / "TheLongWayHome.mp3", 130.85, 0.0, 34.0, 0.9, 0.05, 1.6)],
}
