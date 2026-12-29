"""「저희 아버지도 잘못한 거예요?」 되찾은 칼을 벽에 건 밤, 대장장이의 자책에 소년이 묻습니다. 말은 게임의 것(village_night.py 의 twelfth) 그대로입니다.
마지막 걸이가 누구의 칼로 채워지는지는 드러내지 않습니다(걸이는 비워 두고, 리드는 화면에 담지 않음)."""
from pathlib import Path

from town import scene

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
SET = {"put": {"smith": [2634, 2520, 0, -1], "hero": [2616, 2690, 0.2, -1]}, "hide": ["reed", "elf", "priest"]}

STORY = {
    "sec": 29.6,
    "films": {
        "night": {
            "args": ["--map=village_night", "--from=twelfth"], "size": (1080, 1440), "skip": 1.0, "sec": 33.0, "eye": [[0, 2610, 2560]],
            "acts": [[0.05, "stage.hooks.fill(['sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword'])"], [0.05, "put(hero, 'burden', false)"], [0.05, "put(stage._stool, 'visible', true)"]],
            "tell": [[0.05, [SET, {"wait": 1.4}, *scene("village_night", "twelfth", 14, 23, secs=[3.6, 5.6, 3.4, 0.6, 2.8, 3.0, 5.0])]]],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "night", "from": 1.5, "cam": [(0, 2424, 2430, 4.3), (3.3, 2536, 2440, 4.1)]},
        {"at": 3.3, "film": "night", "from": 5.3, "cam": [(0, 2628, 2580, 3.5), (2.4, 2628, 2576, 3.6, "line")]},
        {"at": 5.7, "film": "night", "from": 8.0, "cam": [(0, 2616, 2650, 5.6), (2.8, 2616, 2646, 5.9, "line")]},
        {"at": 8.5, "film": "night", "from": 11.7, "cam": [(0, 2632, 2468, 5.2), (3.0, 2632, 2462, 5.5, "line")]},
        {"at": 11.5, "film": "night", "from": 14.7, "cam": [(0, 2634, 2440, 6.2), (2.9, 2634, 2436, 6.5, "line")]},
        {"at": 14.4, "film": "night", "from": 17.3, "cam": [(0, 2628, 2540, 4.2), (2.9, 2628, 2536, 4.4, "line")]},
        {"at": 17.3, "film": "night", "from": 20.4, "cam": [(0, 2632, 2462, 5.4), (4.0, 2630, 2470, 6.4, "line")]},
        {"at": 21.3, "film": "night", "from": 24.6, "cam": [(0, 2634, 2452, 5.6), (2.8, 2634, 2450, 5.8, "line")]},
        {"at": 24.1, "film": "night", "from": 28.2, "cam": [(0, 2622, 2600, 4.4), (1.9, 2622, 2598, 4.5, "line")]},
        {"at": 26.0, "film": "night", "from": 29.3, "mix": 0.4, "cam": [(0, 2622, 2560, 2.6), (3.6, 2622, 2530, 1.9, "line")]},
    ],
    "cards": [(0.0, 3.2, "hook", "운 사람이 몇인데.\n다 만든 놈 잘못이야.", "smith"), (26.6, 29.6, "title", "Blacksmith Return")],
    "lines": [
        (3.5, 5.6, "hero", "저희 아버지도\n대장장이였어요."),
        (5.8, 8.4, "hero", "아버지가 만든 검도\n나쁜 사람들이 가져갔고요."),
        (8.7, 11.4, "hero", "그럼…… 저희 아버지도\n잘못한 거예요?"),
        (14.5, 17.2, "smith", "아니다. 네 아버지\n잘못이 아니야."),
        (21.4, 24.0, "smith", "……그 칼 이리 줘 봐라.\n날이 엉망이구나."),
        (24.3, 25.9, "hero", "……네!"),
    ],
    "songs": [(BGM / "HomeWasYou.mp3", 221.0, 0.0, 12.4, 1.0, 0.3, 2.0), (BGM / "HomeWasYou.mp3", 238.0, 17.3, 12.3, 1.0, 0.8, 2.0)],
    "airs": [("night_crickets", 0.0, 29.6, 0.6)],       # 곡이 멎는 12~17초에는 풀벌레 소리만 남습니다
}
