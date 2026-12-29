"""「숟가락은 이제 그만 사도 돼.」 물이 새는 주전자를 세 해 동안 고쳐 달라고 하지 못한 여관 주인의 이야기. 말은 게임의 것(inn.py, village_story.py 의 주전자, village_morning.py 의 KETTLE) 그대로입니다."""
from pathlib import Path

from town import scene

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"

STORY = {
    "sec": 34.2,
    "films": {
        "supper": {
            "args": ["--map=inn"], "size": (1080, 1000), "skip": 1.4, "sec": 9.0, "eye": [[0, 1060, 500]],
            "tell": [[0.05, [{"put": {"hero": [1128, 742, 0.9, -0.5], "reed": [742, 668, 1, 0]}, "motion": {"reed": "sit"}}, *scene("inn", "innkeeper", 3, 5, secs=[2.6, 3.6])]]],
        },
        "noon": {
            "args": ["--map=village_day", "--from=innkeeper"], "size": (1080, 1440), "skip": 1.0, "sec": 15.0, "eye": [[0, 3230, 1520]],
            "tell": [[0.05, [{"put": {"hero": [3114, 1642, 1, -0.3], "reed": [3034, 1672, 1, -0.3]}, "wait": 1.0}, *scene("village_day", "innkeeper", 2, 6, secs=[3.6, 2.0, 3.0, 4.0])]]],
        },
        "carve": {"args": ["--map=village_day", "--from=outside"], "size": (1080, 1440), "skip": 1.0, "sec": 5.0, "eye": [[0, 2480, 2560]], "tell": [[0.05, [{"put": {"hero": [3600, 1700, 1, 0], "reed": [3500, 1700, 1, 0]}}]]]},
        "line": {
            "args": ["--map=village_morning", "--from=kettle"], "size": (1080, 1440), "skip": 0.6, "sec": 26.0, "eye": [[0, 2640, 2560]],
            "tell": [[0.05, [{"put": {"hero": [2420, 2790, 0.7, -1], "reed": [2330, 2802, 0.7, -1], "kid": [2880, 2766, -1, -0.6]}, "wait": 1.4}, *scene("village_morning", "kettle", 1, 11, secs=[2.8, 1.5, 1.6, 2.2, 2.2, 3.2])]]],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "supper", "from": 1.76, "cam": [(0, 1232, 632, 4.3), (2.5, 1240, 628, 4.6, "line")]},
        {"at": 2.5, "film": "supper", "from": 4.3, "cam": [(0, 1246, 606, 5.6), (2.7, 1246, 604, 5.8, "line")]},
        {"at": 5.2, "film": "noon", "from": 1.1, "cam": [(0, 3200, 1604, 3.9), (3.5, 3206, 1602, 4.1, "line")]},
        {"at": 8.7, "film": "noon", "from": 6.7, "cam": [(0, 3276, 1600, 5.3), (2.8, 3276, 1598, 5.5, "line")]},
        {"at": 11.5, "film": "carve", "from": 1.1, "cam": [(0, 2446, 2606, 4.8), (1.7, 2446, 2604, 4.9, "line")]},
        {"at": 13.2, "film": "supper", "from": 7.4, "cam": [(0, 990, 700, 5.2), (1.4, 990, 698, 5.4, "line")]},
        {"at": 14.6, "film": "line", "from": 2.95, "cam": [(0, 2636, 2608, 4.5), (2.8, 2640, 2606, 4.7, "line")]},
        {"at": 17.4, "film": "line", "from": 5.75, "cam": [(0, 2748, 2566, 5.5), (1.5, 2748, 2566, 5.5)]},
        {"at": 18.9, "film": "line", "from": 7.25, "cam": [(0, 2606, 2612, 5.4), (2.7, 2606, 2610, 5.7, "line")]},
        {"at": 21.6, "film": "line", "from": 9.95, "cam": [(0, 2750, 2560, 6.0), (2.2, 2750, 2559, 6.1, "line")]},
        {"at": 23.8, "film": "line", "from": 12.15, "cam": [(0, 2606, 2612, 5.5), (2.2, 2606, 2611, 5.6, "line")]},
        {"at": 26.0, "film": "line", "from": 14.35, "cam": [(0, 2750, 2560, 5.6), (4.5, 2750, 2556, 6.0, "line")]},
        {"at": 30.5, "film": "line", "from": 18.85, "cam": [(0, 2680, 2574, 3.6), (3.7, 2660, 2566, 2.5)]},
    ],
    "cards": [(0.0, 2.4, "hook", "주전자에서\n물이 새는데요?", "moru"), (31.2, 34.2, "title", "Blacksmith Return")],
    "lines": [
        (2.7, 5.1, "innkeeper", "알아요. 그래도\n이게 제일 잘 끓어요."),
        (5.4, 8.6, "innkeeper", "나 혼인할 때 그 양반이\n만들어 준 거예요."),
        (8.9, 11.4, "innkeeper", "새 걸 사면, 그 양반이\n볼 거 아니에요."),
        (11.6, 14.5, "innkeeper", "……그래서 숟가락만 사요.\n벌써 한 통이에요."),
        (14.8, 17.3, "innkeeper", "……저기, 이거.\n물이 좀 새는데."),
        (17.5, 18.8, "smith", "언제부터."),
        (19.0, 20.5, "innkeeper", "세 해 됐지."),
        (21.7, 23.7, "smith", "……왜 이제 가져왔어."),
        (23.9, 25.9, "innkeeper", "숟가락 사느라\n바빴지 뭐."),
        (27.4, 30.4, "smith", "……숟가락은 이제\n그만 사도 돼."),
    ],
    "songs": [(BGM / "TheLongWayHome.mp3", 52.55 - 14.6, 0.0, 34.2, 1.0, 0.5, 2.4)],       # 52.55초에 곡이 다시 피어나는 데가 셋째 날 아침입니다
}
