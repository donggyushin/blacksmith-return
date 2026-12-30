"""「비밀이래.」 떠나는 아침에 대장장이가 모루의 귀에 한 말이, 그날 밤에야 풀립니다. 말은 게임의 것(village_morning.py 의 LAST, pass_fights.py 의 won, pass_story.py 의 밤) 그대로입니다."""
from pathlib import Path

from north import DRAWN, FILMS

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
NIGHT = 15.2            # 그날 밤
GRIND = 24.4            # "다 됐어." 곡이 넓게 펼쳐지는 때

STORY = {
    "sec": 34.4,
    "films": {"last": FILMS["last"], "draw": FILMS["draw"], "won": FILMS["won"], "night": FILMS["night"]},
    "cuts": [
        {"at": 0.0, "art": DRAWN / "whisper_b.png", "cam": [(0, 0.5, 0.5, 1.0), (2.6, 0.53, 0.45, 1.10, "line")]},
        {"at": 2.5, "film": "last", "from": 15.75, "mood": "day", "cam": [(0, 2744, 2560, 4.2), (2.1, 2742, 2556, 4.4, "line")]},
        {"at": 4.6, "film": "last", "from": 17.95, "mood": "day", "cam": [(0, 2800, 2580, 3.5), (2.1, 2802, 2578, 3.7, "line")]},
        {"at": 6.7, "film": "draw", "from": 42.9, "mood": "day", "cam": [(0, 3540, 2224, 5.0), (1.0, 3536, 2222, 4.8, "line")]},
        {"at": 7.7, "film": "draw", "from": 43.95, "mood": "day", "cam": [(0, 3320, 2140, 2.7), (0.4, 3170, 2070, 2.6), (1.5, 3160, 2066, 2.7, "line")]},
        {"at": 9.2, "film": "won", "from": 11.2, "mood": "day", "cam": [(0, 3420, 2190, 4.6), (3.0, 3420, 2186, 4.9, "line")]},
        {"at": 12.2, "film": "won", "from": 14.3, "mood": "day", "cam": [(0, 3330, 2200, 4.2), (3.0, 3334, 2198, 4.4, "line")]},
        {"at": NIGHT, "film": "night", "from": 1.2, "mix": 0.6, "mood": "night", "cam": [(0, 5080, 1330, 1.6), (0.9, 5080, 1340, 1.7), (2.4, 5070, 1430, 4.4)]},
        {"at": 19.8, "art": DRAWN / "whisper_a.png", "mix": 0.4, "cam": [(0, 0.56, 0.44, 1.20), (2.4, 0.57, 0.43, 1.28, "line")]},
        {"at": 21.9, "film": "night", "from": 7.0, "mix": 0.4, "mood": "night", "cam": [(0, 5140, 1430, 5.0), (2.5, 5140, 1428, 5.2, "line")]},
        {"at": GRIND, "film": "night", "from": 56.2, "mood": "night", "cam": [(0, 5070, 1430, 4.4), (4.0, 5074, 1428, 4.7, "line")]},
        {"at": 28.4, "film": "night", "from": 62.2, "mood": "night", "cam": [(0, 5140, 1430, 5.0), (2.2, 5140, 1428, 5.2, "line")]},
        {"at": 30.6, "film": "night", "from": 63.2, "mix": 0.5, "mood": "night", "cam": [(0, 5080, 1330, 1.7), (3.4, 5080, 1310, 1.55, "line"), (4.0, 5080, 1306, 1.52, "line")]},
    ],
    "cards": [(0.0, 2.4, "hook", "(소곤소곤)", "smith"), (NIGHT + 0.1, NIGHT + 1.5, "note", "그날 밤"), (31.2, 34.4, "title", "Blacksmith Return")],
    "lines": [
        (2.6, 4.5, "reed", "……뭐라셔?"),
        (4.7, 6.6, "moru", "비밀이래."),
        (9.3, 12.1, "reed", "……이 나갔네.\n갈아야겠네. 귀찮게."),
        (12.3, 15.1, "moru", "내가 갈아 줄게.\n할아버지가 숫돌 주셨어."),
        (16.6, 19.9, "moru", "할아버지가 그러셨어.\n리드도 언젠가 뽑을 거라고."),
        (20.2, 21.9, "moru", "그때 갈아 주라고."),
        (22.2, 24.3, "reed", "……별걸 다 아시네."),
        (GRIND + 0.1, 28.3, "moru", "다 됐어. 내일 또 뽑아도 돼.\n또 갈아 줄게."),
        (28.5, 30.6, "reed", "……귀찮게 됐네."),
    ],
    "songs": [(BGM / "Reawakening.mp3", 130.5 - GRIND, 0.0, 34.4, 1.0, 0.6, 2.4)],
}
