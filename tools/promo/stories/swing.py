"""「그건 그냥 앉아 있는 거잖아요.」 사슬이 끊어진 그네에 앉아 있던 엘프가, 고쳐진 그네를 다시 탑니다. 말은 게임의 것(village_story.py 의 그네, village_morning.py 의 엘프) 그대로입니다."""
from pathlib import Path

from town import scene

MUSIC = Path(__file__).resolve().parents[3] / "game/assets/music"
UP = 13.4           # 고쳐진 그네가 처음 보이는 때

STORY = {
    "sec": 23.6,
    "films": {
        "still": {
            "args": ["--map=village_day", "--from=kid"], "size": (1080, 1440), "skip": 1.0, "sec": 17.0, "eye": [[0, 3880, 2020]],
            "tell": [[0.05, [{"put": {"hero": [3998, 2196, -0.8, -0.6], "reed": [3702, 2196, 0.9, -0.5]}, "hide": ["priest"], "wait": 1.0}, *scene("village_day", "kid", 2, 5, secs=[5.2, 3.6, 2.6], leave=(1,)), {"wait": 3.0}]]],
        },
        "swinging": {"args": ["--map=village_morning", "--from=ear"], "size": (1080, 1440), "skip": 1.0, "sec": 11.6, "eye": [[0, 3880, 1960]], "tell": [[0.05, [{"put": {"hero": [4046, 2210, -0.8, -0.6], "reed": [3690, 2240, 0.9, -0.5]}}]]]},
    },
    "cuts": [
        {"at": 0.0, "film": "still", "from": 1.1, "cam": [(0, 3890, 2050, 4.2), (2.9, 3890, 2046, 4.4, "line")]},
        {"at": 2.9, "film": "still", "from": 4.0, "cam": [(0, 3880, 2030, 5.6), (2.4, 3884, 2026, 5.9, "line")]},
        {"at": 5.3, "film": "still", "from": 6.2, "cam": [(0, 3842, 2060, 5.6), (3.6, 3842, 2058, 5.8, "line")]},
        {"at": 8.9, "film": "still", "from": 9.85, "cam": [(0, 3900, 2090, 3.9), (2.5, 3900, 2088, 4.0, "line")]},
        {"at": 11.4, "film": "still", "from": 12.35, "cam": [(0, 3842, 2060, 5.8), (2.0, 3842, 2060, 5.8)]},
        {"at": UP, "film": "swinging", "from": 1.1, "cam": [(0, 3856, 2050, 4.6), (4.0, 3856, 2046, 4.4, "line")]},
        {"at": UP + 4.0, "film": "swinging", "from": 5.1, "cam": [(0, 3856, 2046, 4.4), (2.6, 3856, 2040, 4.2, "line"), (6.2, 3900, 1900, 2.2)]},
    ],
    "cards": [(0.0, 2.7, "hook", "이 그네도\n대장장이 할아버지가\n만들어 줬어요.", "kid"), (20.6, 23.6, "title", "Blacksmith Return")],
    "lines": [
        (3.0, 5.2, "kid", "근데 사슬이 끊어져서\n못 타요."),
        (5.5, 8.8, "elf", "저는 탈 수 있어요.\n가만히 앉아 있으면요."),
        (9.1, 11.3, "moru", "그건 그냥\n앉아 있는 거잖아요."),
        (UP + 1.0, UP + 3.2, "elf", "다시 움직여요."),
        (UP + 3.4, UP + 6.8, "elf", "그냥 앉아 있는 것보다\n훨씬 좋네요."),
    ],
    "songs": [(MUSIC / "world_op2_box.ogg", 0.0, 0.0, 12.8, 0.8, 0.2, 1.6), (MUSIC / "whistling_winds.ogg", 0.0, UP - 3.2, 23.6 - UP + 3.2, 0.9, 1.0, 2.2)],     # 휘파람 곡은 3.2초에 들어옵니다
}
