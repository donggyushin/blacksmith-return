"""「시끄러웠냐.」 조용해서 늦잠 자기 좋다던 마을의 아침이, 망치 소리에 깨는 아침이 됩니다. 말은 게임의 것(inn.py 의 ROOMS 와 DREAM, village_morning.py 의 LAST) 그대로입니다."""
from pathlib import Path

from town import scene

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
WHITE = 13.9            # 꿈이 하얗게 번지는 때. 곡(EchoesOfHome 의 54.5초)이 여기서 피어납니다
ROOM = {"glow": 0.24, "edge": 0.16, "warm": 0.02, "fade": 0.0}
DREAM = {"glow": 0.5, "edge": 0.1, "warm": 0.0, "fade": 0.0}

STORY = {
    "sec": 33.4,
    "films": {
        "hall": {
            "args": ["--map=inn"], "size": (1080, 1000), "skip": 1.0, "sec": 9.0, "eye": [[0, 1060, 500]],
            "tell": [[0.05, [{"put": {"hero": [1128, 742, 0.9, -0.5], "reed": [742, 668, 1, 0]}, "motion": {"reed": "sit"}}, {"wait": 1.0}, *scene("inn", "rooms", secs=[3.6, 3.4])]]],
        },
        "dream": {
            "args": ["--map=inn_morning"], "size": (1280, 1000), "skip": 1.6, "sec": 21.0, "eye": [[0, 800, 500]],
            "acts": [[0.05, "stage.enter()"]],
            "tell": [[0.05, scene("inn_morning", "dream", 0, 5, secs=[2.4, 4.0])]],
        },
        "forge": {
            "args": ["--map=village_morning", "--from=last"], "size": (1080, 1440), "skip": 0.6, "sec": 10.0, "eye": [[0, 2720, 2560]],
            "tell": [[0.05, [{"put": {"hero": [2866, 2620, -1, 0], "reed": [2560, 2760, 0.8, -1], "kid": [2960, 2760, -1, -0.6]}}, *scene("village_morning", "last", 0, 5, secs=[2.0, 2.6])]]],
        },
        "wide": {"args": ["--map=village_morning", "--from=last"], "size": (1800, 3200), "skip": 1.0, "sec": 7.0, "eye": [[0, 3050, 1700]], "tell": [[0.05, []]], "acts": [[0.05, "world.daylight.turn('morning')"]]},
    },
    "cuts": [
        {"at": 0.0, "film": "hall", "from": 1.05, "cam": [(0, 1208, 604, 4.7), (3.5, 1208, 600, 4.9, "line")]},
        {"at": 3.5, "film": "hall", "from": 4.65, "cam": [(0, 1208, 590, 6.0), (2.9, 1208, 588, 6.3, "line")]},
        {"at": 6.4, "film": "dream", "from": 2.2, "mood": DREAM, "cam": [(0, 768, 420, 2.25), (7.5, 768, 424, 2.5, "line")]},
        {"at": 14.7, "film": "dream", "from": 10.5, "mood": ROOM, "cam": [(0, 801, 500, 1.93), (1.6, 801, 500, 1.93)]},
        {"at": 16.3, "film": "dream", "from": 12.1, "mood": ROOM, "cam": [(0, 605, 516, 5.4), (1.2, 605, 514, 5.5, "line")]},
        {"at": 17.5, "film": "dream", "from": 13.3, "mood": ROOM, "cam": [(0, 992, 516, 5.4), (2.0, 992, 514, 5.5, "line")]},
        {"at": 19.5, "film": "dream", "from": 15.3, "mood": ROOM, "cam": [(0, 801, 500, 1.93), (5.0, 801, 500, 2.1, "line")]},
        {"at": 24.4, "film": "forge", "from": 0.75, "cam": [(0, 2772, 2570, 5.0), (1.9, 2772, 2568, 5.1, "line")]},
        {"at": 26.3, "film": "forge", "from": 2.75, "cam": [(0, 2836, 2592, 5.0), (2.5, 2836, 2590, 5.1, "line")]},
        {"at": 28.8, "film": "wide", "from": 1.1, "mix": 0.3, "cam": [(0, 2780, 2240, 1.3), (4.6, 3050, 1700, 0.62)]},
    ],
    "cards": [(0.0, 3.3, "hook", "여긴 아침이 조용해서,\n늦잠 자기 좋아요.", "innkeeper"), (30.4, 33.4, "title", "Blacksmith Return")],
    "lines": [
        (3.7, 6.2, "innkeeper", "……예전엔\n안 그랬는데."),
        (10.8, 13.0, "moru", "……아버지?"),
        (17.7, 19.4, "reed", "시끄러워……."),
        (20.5, 24.3, "innkeeper", "일어나요! 우리 마을은\n아침이 시끄러워서,\n늦잠은 못 자요!"),
        (24.5, 26.2, "smith", "시끄러웠냐."),
        (26.5, 28.7, "moru", "아뇨. 하나도요."),
    ],
    "fades": [(13.1, 14.7, 0.0, 1.0, (255, 240, 207)), (14.7, 15.9, 1.0, 0.0, (255, 240, 207))],
    "songs": [(BGM / "EchoesOfHome.mp3", 54.5 - WHITE, 0.0, 33.4, 1.0, 0.6, 2.4)],
}
