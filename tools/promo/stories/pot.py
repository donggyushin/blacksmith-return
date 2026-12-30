"""「우산은 왜 둘이야.」 제 몸집만 한 짐을 지고 산을 오른 토비가, 드디어 냄비를 꺼냅니다. 말은 게임의 것(flower_pass.py 의 REMARKS, pass_story.py 의 도착과 저녁) 그대로입니다."""
from pathlib import Path

from north import FILMS

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
EVE = 10.6              # 해 질 녘의 샘가

STORY = {
    "sec": 34.4,
    "films": {"pack": FILMS["pack"], "arrive": FILMS["arrive"], "supper": FILMS["supper"]},
    "cuts": [
        {"at": 0.0, "film": "pack", "from": 4.2, "mood": "day", "cam": [(0, 3090, 880, 1.9), (2.5, 3086, 880, 2.0, "line")]},
        {"at": 2.5, "film": "pack", "from": 6.2, "mood": "day", "cam": [(0, 2946, 960, 3.9), (3.4, 2950, 956, 4.2, "line")]},
        {"at": 5.9, "film": "pack", "from": 9.3, "mood": "day", "cam": [(0, 3230, 900, 3.8), (2.0, 3230, 900, 3.9, "line")]},
        {"at": 7.9, "film": "pack", "from": 11.3, "mood": "day", "cam": [(0, 2950, 956, 4.4), (2.7, 2950, 954, 4.7, "line")]},
        {"at": EVE, "film": "arrive", "from": 4.1, "mix": 0.45, "mood": "dusk", "cam": [(0, 5020, 1300, 1.7), (2.7, 5020, 1310, 1.85, "line")]},
        {"at": 13.3, "film": "arrive", "from": 6.75, "mood": "dusk", "cam": [(0, 4900, 1440, 3.9), (2.1, 4896, 1440, 4.1, "line")]},
        {"at": 15.4, "film": "arrive", "from": 16.6, "mood": "dusk", "cam": [(0, 4920, 1430, 4.0), (3.0, 4920, 1428, 4.3, "line")]},
        {"at": 18.4, "film": "arrive", "from": 19.65, "mood": "dusk", "cam": [(0, 5150, 1424, 3.4), (2.1, 5152, 1424, 3.5, "line")]},
        {"at": 20.5, "film": "supper", "from": 1.2, "mix": 0.4, "mood": "dusk", "cam": [(0, 5085, 1440, 2.0), (0.6, 5085, 1440, 2.0), (1.9, 5160, 1470, 4.0)]},
        {"at": 22.8, "film": "supper", "from": 6.85, "mood": "dusk", "cam": [(0, 5030, 1470, 4.2), (2.2, 5030, 1468, 4.3, "line")]},
        {"at": 25.0, "film": "supper", "from": 9.05, "mood": "dusk", "cam": [(0, 5000, 1500, 4.4), (3.0, 5000, 1498, 4.6, "line")]},
        {"at": 28.0, "film": "supper", "from": 12.3, "mood": "dusk", "cam": [(0, 5170, 1480, 4.4), (2.5, 5170, 1478, 4.6, "line")]},
        {"at": 30.5, "film": "supper", "from": 14.0, "mood": "dusk", "cam": [(0, 5085, 1400, 1.9), (3.9, 5085, 1370, 1.7, "line")]},
    ],
    "cards": [(0.0, 2.4, "hook", "그 안에 대체\n뭐가 들었어.", "reed"), (31.2, 34.4, "title", "Blacksmith Return")],
    "lines": [
        (2.55, 5.8, "toby", "냄비랑, 담요랑,\n여분 담요랑, 우산 둘이요."),
        (5.95, 7.8, "reed", "우산은 왜 둘이야."),
        (7.95, 10.5, "toby", "하나는…… 혹시 몰라서요."),
        (EVE + 0.2, 13.2, "reed", "오늘은 여기까지. 더 가면\n토비가 쓰러져."),
        (13.35, 15.3, "ayla", "벌써 쓰러졌는데요."),
        (15.45, 18.3, "toby", "저녁은 제가 할게요! 드디어\n냄비를 쓸 때가 왔네요!"),
        (18.45, 20.4, "reed", "……갑자기 멀쩡해졌네."),
        (20.7, 22.75, "reed", "……이거, 뭐로 만든 거야."),
        (22.85, 24.95, "ayla", "벌 받을 때 먹는 건가요?"),
        (25.05, 27.9, "moru", "맛있는데요? 스승님 밥보다\n훨씬 나아요."),
        (28.05, 30.45, "reed", "네 스승은 대체\n뭘 먹인 거야."),
    ],
    "songs": [(BGM / "Wildflowers.mp3", 8.6, 0.0, 34.4, 1.0, 0.4, 2.2)],
}
