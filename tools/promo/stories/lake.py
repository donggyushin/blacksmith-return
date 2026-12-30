"""「여기는 예전에 호수였어요.」 네 사람이 걷는 들꽃 분지가, 에일라가 기억하는 때에는 호수였습니다. 말은 게임의 것(flower_pass.py 의 REMARKS, pass_story.py 의 도착) 그대로이고, 처음과 끝의 그림 두 장은 같은 자리의 옛날과 지금입니다."""
from pathlib import Path

from north import DRAWN, FILMS

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
THEN = 20.4             # 옛 호수로 돌아가는 때
NOW = 24.0              # 옛 호수가 지금의 들꽃밭으로 바뀌는 때. 곡이 여기서 넓게 펼쳐집니다

STORY = {
    "sec": 33.0,
    "films": {"basin": FILMS["basin"], "lone": FILMS["lone"], "arrive": FILMS["arrive"]},
    "cuts": [
        {"at": 0.0, "art": DRAWN / "lake_then.png", "cam": [(0, 0.5, 0.49, 1.10), (3.4, 0.5, 0.49, 1.15, "line")]},
        {"at": 2.7, "film": "basin", "from": 3.6, "mix": 0.6, "mood": "day", "cam": [(0, 2450, 5230, 2.2), (2.6, 2446, 5236, 2.35, "line")]},
        {"at": 5.3, "film": "basin", "from": 5.6, "mood": "day", "cam": [(0, 2400, 5290, 3.5), (4.3, 2396, 5286, 3.8, "line")]},
        {"at": 9.6, "film": "lone", "from": 1.1, "mood": "day", "cam": [(0, 3570, 4030, 3.3), (2.4, 3590, 4028, 3.4, "line")]},
        {"at": 12.0, "film": "lone", "from": 3.7, "mood": "day", "cam": [(0, 3680, 4040, 4.4), (2.3, 3680, 4038, 4.6, "line")]},
        {"at": 14.3, "film": "arrive", "from": 9.1, "mix": 0.4, "mood": "dusk", "cam": [(0, 5030, 1240, 1.55), (3.0, 5030, 1250, 1.65, "line")]},
        {"at": 17.3, "film": "arrive", "from": 12.15, "mood": "dusk", "cam": [(0, 5110, 1340, 4.0), (3.9, 5114, 1320, 4.5, "line")]},
        {"at": THEN, "art": DRAWN / "lake_then.png", "mix": 0.8, "cam": [(0, 0.5, 0.49, 1.10), (6.0, 0.5, 0.49, 1.10)]},
        {"at": NOW - 0.7, "art": DRAWN / "lake_now.png", "mix": 1.8, "cam": [(0, 0.5, 0.49, 1.10), (1.8, 0.5, 0.49, 1.10), (9.7, 0.5, 0.49, 1.17)]},
    ],
    "cards": [(0.0, 2.6, "hook", "여기는 예전에\n호수였어요.", "ayla"), (29.6, 33.0, "title", "Blacksmith Return")],
    "lines": [
        (3.0, 5.2, "moru", "예전이면 언제요?"),
        (5.4, 9.5, "ayla", "음…… 토비 님의 할아버지의\n할아버지가 아기였을 때요."),
        (9.7, 11.9, "toby", "……에일라 님은\n대체 몇 살이세요?"),
        (12.1, 14.1, "ayla", "세다가 그만뒀어요."),
        (14.7, 17.2, "moru", "이 나무, 엄청\n오래됐겠어요."),
        (17.5, 20.2, "ayla", "저보다는 어려요."),
    ],
    "songs": [(BGM / "ThereWasATime.mp3", 84.0 - NOW, 0.0, 33.0, 1.0, 0.8, 2.6)],
}
