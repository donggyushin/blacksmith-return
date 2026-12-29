"""「지금은 숟가락 가게다.」 망치를 놓은 대장장이의 대장간에서, 소년은 혼자만 반짝거리는 망치를 봅니다. 말은 게임의 것(village_story.py 의 SMITHY 와 OUTSIDE) 그대로입니다."""
from pathlib import Path

from town import scene

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
NIGHT = 29.2            # 혼자 망치를 닦는 밤

STORY = {
    "sec": 34.4,
    "films": {
        "shop": {
            "args": ["--map=village_day", "--from=smithy"], "size": (1080, 1440), "skip": 1.0, "sec": 27.0, "eye": [[0, 2520, 2560]],
            "tell": [[0.05, [{"put": {"hero": [2538, 2712, -1, -0.6], "reed": [2290, 2760, -1, 0.4]}, "wait": 1.2}, *scene("village_day", "smithy", 1, 16, secs=[2.4, 2.0, 2.4, 3.0, 2.6, 2.6], leave=(5, 6, 7, 8))]]],
        },
        "road": {
            "args": ["--map=village_day", "--from=outside"], "size": (1080, 1440), "skip": 1.0, "sec": 13.0, "eye": [[0, 3010, 1560]],
            "tell": [[0.05, [{"put": {"hero": [3064, 1650, -1, 0], "reed": [2962, 1662, 1, 0]}, "hide": ["innkeeper", "villager_b"], "wait": 1.0}, *scene("village_day", "outside", 2, 7, secs=[2.4, 2.0, 3.2, 3.2], leave=(3,))]]],
        },
        "alone": {
            "args": ["--map=village_night"], "size": (1080, 1440), "skip": 1.0, "sec": 7.5, "eye": [[0, 2520, 2560]],
            "tell": [[0.05, [{"put": {"hero": [2100, 3000, 0, -1]}, "hide": ["reed", "elf", "priest"]}]]], "acts": [[0.05, "put(hero, 'visible', false)"]],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "shop", "sound": 2.5, "from": 1.25, "cam": [(0, 2492, 2650, 4.2), (2.6, 2492, 2648, 4.4, "line")]},
        {"at": 2.6, "film": "shop", "sound": 2.5, "from": 3.6, "cam": [(0, 2448, 2606, 5.6), (2.0, 2448, 2605, 5.7, "line")]},
        {"at": 4.6, "film": "shop", "sound": 2.5, "from": 5.6, "cam": [(0, 2530, 2660, 5.0), (2.4, 2530, 2658, 5.2, "line")]},
        {"at": 7.0, "film": "shop", "sound": 2.5, "from": 8.0, "cam": [(0, 2420, 2404, 5.0), (1.7, 2560, 2404, 5.0, "line")]},
        {"at": 8.7, "film": "shop", "sound": 2.5, "from": 9.7, "cam": [(0, 2448, 2606, 5.6), (1.5, 2448, 2605, 5.7, "line")]},
        {"at": 10.2, "film": "shop", "sound": 2.5, "from": 11.6, "cam": [(0, 2652, 2620, 5.0), (4.2, 2652, 2616, 5.4, "line")]},
        {"at": 14.4, "film": "shop", "sound": 2.5, "from": 16.1, "cam": [(0, 2448, 2606, 5.6), (2.6, 2450, 2602, 6.3)]},
        {"at": 17.0, "film": "shop", "sound": 2.5, "from": 19.8, "cam": [(0, 2448, 2604, 5.8), (2.4, 2448, 2603, 5.9, "line")]},
        {"at": 19.4, "film": "shop", "sound": 2.5, "from": 9.0, "cam": [(0, 2746, 2640, 6.6), (2.2, 2752, 2642, 7.4, "line")]},
        {"at": 21.6, "film": "road", "from": 3.3, "cam": [(0, 3012, 1572, 3.6), (4.6, 3014, 1576, 4.0, "line")]},
        {"at": 26.2, "film": "road", "from": 8.7, "cam": [(0, 3060, 1606, 5.8), (3.0, 3060, 1604, 6.0, "line")]},
        {"at": NIGHT, "film": "alone", "from": 1.1, "mix": 0.4, "cam": [(0, 2440, 2600, 5.0), (5.2, 2470, 2560, 2.6)]},
    ],
    "cards": [(0.0, 2.5, "hook", "계세요? 칼 좀\n갈 수 있을까요?", "hero"), (31.4, 34.4, "title", "Blacksmith Return")],
    "lines": [
        (2.8, 4.5, "smith", "숟가락이면 있다."),
        (4.8, 6.9, "hero", "아뇨, 칼이요. 여기\n대장간 맞죠?"),
        (7.2, 10.1, "smith", "대장간이었지.\n지금은 숟가락 가게다."),
        (12.0, 14.3, "hero", "……우리 집에도\n이런 거 있었는데."),
        (17.2, 19.3, "smith", "……손 더러워진다.\n가라."),
        (19.6, 21.5, "hero", "근데 망치만\n반짝거렸어."),
        (21.8, 23.4, "hero", "우리 아버지도 그랬거든."),
        (23.6, 26.1, "hero", "쉬는 날에도\n망치는 닦으셨어."),
        (26.3, 29.0, "hero", "그만두고 싶은 사람은,\n망치 안 닦아."),
    ],
    "songs": [(BGM / "Midvinter.mp3", 59.3 - NIGHT, 0.0, 34.4, 1.0, 0.5, 2.4)],      # 59.3초의 화음이 밤의 대장간에서 울립니다
    "airs": [("brook", 0.0, 29.4, 0.3), ("night_crickets", NIGHT, 5.2, 0.5)],
}
