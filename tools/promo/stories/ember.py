"""「불은 있어요.」 세 해 동안 꺼 둔 화덕에, 소년이 아버지가 만든 불의 대검으로 불을 붙입니다. 말은 게임의 것(village_night.py 의 fire) 그대로입니다.
여기서 소년이 처음으로 이름을 말하고, 그때부터 이름표가 모루로 바뀝니다(뒤의 편들도 모루)."""
from pathlib import Path

from town import scene

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
FIRE = 6.5          # 대검이 화덕에 닿는 때. 곡이 여기서 터집니다
BLOW = 13.52        # 그 순간이 필름의 몇 초인지

STORY = {
    "sec": 30.0,
    "films": {
        "fire": {
            "args": ["--map=village_night", "--from=fire"], "size": (1080, 1920), "skip": 2.0, "sec": 40.0, "eye": [[0, 2780, 2240]],
            "acts": [[0.05, "stage.hooks.fill(['sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword'])"], [0.05, "hide(folk.elf)"], [0.05, "hide(folk.priest)"]],
            "every": ["stage.key('skill_1')"],
            "tell": [[0.05, scene("village_night", "fire", 0, 15, secs=[3.4, 2.6, 2.8, 2.4, 3.0, 2.4, 2.4, 5.0], leave=(10, 11, 12))]],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "fire", "from": 2.2, "cam": [(0, 2830, 2476, 4.4), (3.0, 2830, 2466, 4.9, "line")]},
        {"at": 3.0, "film": "fire", "from": 7.9, "cam": [(0, 2770, 2590, 4.3), (2.2, 2768, 2586, 4.5, "line")]},
        {"at": 5.2, "film": "fire", "from": BLOW - 1.3, "cam": [(0, 2812, 2560, 3.5), (1.2, 2812, 2552, 3.7, "line"), (1.34, 2816, 2536, 4.3, "out"), (3.1, 2816, 2532, 4.1, "line")]},
        {"at": 8.3, "film": "fire", "from": 15.0, "cam": [(0, 2918, 1990, 2.7), (4.0, 2918, 1690, 2.5)]},
        {"at": 12.3, "film": "fire", "from": 19.3, "mix": 0.3, "cam": [(0, 2852, 2590, 3.85), (2.5, 2852, 2586, 4.0, "line")]},
        {"at": 14.8, "film": "fire", "from": 22.1, "cam": [(0, 2768, 2610, 5.4), (2.0, 2768, 2606, 5.7, "line")]},
        {"at": 16.8, "film": "fire", "from": 24.6, "cam": [(0, 2936, 2592, 5.4), (3.8, 2936, 2586, 5.9, "line")]},
        {"at": 20.6, "film": "fire", "from": 28.6, "cam": [(0, 2768, 2608, 5.6), (1.6, 2768, 2606, 5.7, "line")]},
        {"at": 22.2, "film": "fire", "from": 31.1, "cam": [(0, 2852, 2588, 3.95), (1.8, 2852, 2586, 4.05, "line")]},
        {"at": 24.0, "film": "fire", "from": 33.5, "cam": [(0, 2734, 2610, 5.0), (2.0, 2734, 2606, 5.2, "line")]},
        {"at": 26.0, "film": "fire", "from": 35.5, "mix": 0.4, "cam": [(0, 2810, 2480, 2.5), (4.0, 2810, 2330, 1.55, "line")]},
    ],
    "cards": [(0.0, 2.9, "hook", "……불씨가 없군.\n세 해를 꺼 뒀으니.", "smith"), (27.0, 30.0, "title", "Blacksmith Return")],
    "lines": [
        (3.2, 5.0, "hero", "불은 있어요."),
        (12.5, 14.7, "smith", "……그건 누가 만든 거냐."),
        (15.0, 16.7, "hero", "저희 아버지요."),
        (18.0, 20.5, "smith", "……좋은 대장장이였구나."),
        (20.8, 22.1, "hero", "……네."),
        (22.4, 23.9, "smith", "이름이 뭐냐."),
        (24.2, 26.0, "moru", "모루요!"),
    ],
    "songs": [(BGM / "Reawakening.mp3", 34.0, 0.0, FIRE + 0.4, 0.7, 0.4, 0.5), (BGM / "Reawakening.mp3", 168.45, FIRE, 30.0, 1.0, 0.06, 2.2)],
}
