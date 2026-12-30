"""「왜 여태 안 뽑았어?」 리드가 칼을 뽑지 않던 까닭과, 오늘 뽑은 까닭입니다. 말은 게임의 것(pass_story.py 의 밤) 그대로이고, 어릴 적의 그림 한 장만 새로 그린 것입니다."""
from pathlib import Path

from north import DRAWN, FILMS

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
BACK = 21.0             # 토비의 등. 어릴 적 부모의 등과 같은 자세이고, 곡이 여기서 피어납니다

STORY = {
    "sec": 34.4,
    "films": {"night": FILMS["night"], "draw": FILMS["draw"]},
    "cuts": [
        {"at": 0.0, "film": "night", "from": 10.2, "mood": "night", "cam": [(0, 5054, 1430, 4.8), (2.6, 5056, 1428, 5.0, "line")]},
        {"at": 2.6, "film": "night", "from": 23.2, "mood": "night", "cam": [(0, 5140, 1430, 4.8), (5.2, 5140, 1426, 5.3, "line")]},
        {"at": 7.8, "art": DRAWN / "house_a.png", "mix": 0.8, "cam": [(0, 0.5, 0.52, 1.0), (4.0, 0.5, 0.48, 1.08, "line")]},
        {"at": 11.4, "art": DRAWN / "house_b.png", "mix": 0.5, "cam": [(0, 0.5, 0.5, 1.0), (3.6, 0.5, 0.46, 1.10, "line")]},
        {"at": 14.4, "film": "night", "from": 36.9, "mix": 0.6, "mood": "night", "cam": [(0, 5140, 1428, 5.2), (3.4, 5140, 1426, 5.4, "line")]},
        {"at": 17.8, "film": "night", "from": 41.2, "mood": "night", "cam": [(0, 5046, 1430, 5.2), (1.6, 5046, 1428, 5.3, "line")]},
        {"at": 19.4, "film": "night", "from": 44.1, "mood": "night", "cam": [(0, 5140, 1428, 5.2), (1.8, 5140, 1426, 5.3, "line")]},
        {"at": BACK, "film": "draw", "from": 36.0, "mix": 0.5, "mood": "memory", "sound": 0.0, "cam": [(0, 3236, 2160, 4.0), (0.9, 3236, 2160, 4.0), (3.4, 3200, 2084, 2.3)]},
        {"at": 24.2, "film": "draw", "from": 42.5, "mix": 0.3, "mood": "memory", "sound": 0.0, "cam": [(0, 3546, 2226, 5.4), (1.5, 3540, 2222, 4.8)]},
        {"at": 25.6, "film": "night", "from": 49.8, "mix": 0.5, "mood": "night", "cam": [(0, 5140, 1428, 5.2), (4.9, 5140, 1426, 5.5, "line")]},
        {"at": 30.4, "film": "night", "from": 3.2, "mix": 0.6, "mood": "night", "cam": [(0, 5080, 1330, 1.7), (4.0, 5080, 1300, 1.5, "line")]},
    ],
    "cards": [(0.0, 2.5, "hook", "왜 여태 안 뽑았어?\n귀찮아서 말고.", "moru"), (31.2, 34.4, "title", "Blacksmith Return")],
    "lines": [
        (2.8, 5.3, "reed", "……어릴 때 우리 집에\n도적이 들었거든."),
        (5.4, 7.9, "reed", "벽에 걸린 칼을\n뽑아 들고 나섰지."),
        (8.3, 11.4, "reed", "근데 그놈 칼 앞에 서 있는 게,\n어느새 내가 아니더라."),
        (11.8, 14.2, "reed", "우리 엄마랑 아빠였어."),
        (14.6, 16.3, "reed", "내가 칼을 뽑으면\n누가 내 앞에 서."),
        (16.4, 17.7, "reed", "그래서 안 뽑은 거야."),
        (17.9, 19.3, "moru", "……오늘은?"),
        (19.5, 21.0, "reed", "토비가 서 있더라."),
        (21.6, 24.0, "reed", "그 겁쟁이가, 네 앞에."),
        (24.5, 27.0, "reed", "그래서 이번엔\n내가 먼저 섰지."),
        (27.4, 30.3, "reed", "……해 보니까,\n이쪽이 낫더라."),
    ],
    "songs": [(BGM / "Childhood.mp3", 92.5 - BACK, 0.0, 34.4, 1.0, 0.8, 2.4)],
}
