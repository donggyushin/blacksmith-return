"""「저, 저리 가세요!」 넷 가운데 가장 겁이 많은 토비가 쓰러진 모루의 앞을 막아서고, 그것을 본 리드가 처음으로 칼을 뽑습니다. 말은 게임의 것(pass_fights.py 의 draw 와 won) 그대로입니다."""
from pathlib import Path

from north import DRAWN, FILMS

MUSIC, SFX = (Path(__file__).resolve().parents[3] / "game/assets" / k for k in ("music", "sfx"))
HUSH = 14.5             # 북소리가 그치고 온 들판이 고요해지는 때
STAB = 20.0             # 리드의 칼이 박히는 때. 곡이 터집니다
FIGHT = {"glow": 0.20, "edge": 0.34, "warm": 0.0, "fade": 0.0}

STORY = {
    "sec": 34.6,
    "films": {"draw": FILMS["draw"], "won": FILMS["won"]},
    "cuts": [
        {"at": 0.0, "art": DRAWN / "stand_a.png", "cam": [(0, 0.5, 0.5, 1.0), (2.2, 0.5, 0.47, 1.10, "line")]},
        {"at": 2.2, "film": "draw", "from": 21.85, "mood": FIGHT, "cam": [(0, 3010, 2070, 2.4), (1.4, 3020, 2060, 2.8, "line")]},
        {"at": 3.6, "film": "draw", "from": 25.6, "mood": FIGHT, "cam": [(0, 3130, 2170, 2.5), (1.9, 3130, 2170, 2.7, "line")]},
        {"at": 5.5, "film": "draw", "from": 27.7, "mood": FIGHT, "cam": [(0, 3150, 2180, 2.2), (0.8, 3170, 2180, 2.2), (1.7, 3380, 2210, 2.6)]},
        {"at": 7.2, "film": "draw", "from": 30.7, "mood": FIGHT, "cam": [(0, 3390, 2230, 4.2), (1.5, 3390, 2230, 4.4, "line")]},
        {"at": 8.7, "film": "draw", "from": 33.0, "mood": FIGHT, "cam": [(0, 3240, 2100, 2.1), (2.2, 3236, 2096, 2.25, "line")]},
        {"at": 10.9, "film": "draw", "from": 35.7, "mood": FIGHT, "cam": [(0, 3280, 2150, 3.4), (1.5, 3230, 2110, 2.5)]},
        {"at": 12.4, "art": DRAWN / "stand_b.png", "cam": [(0, 0.5, 0.52, 1.12), (2.1, 0.5, 0.5, 1.0)]},
        {"at": HUSH, "film": "draw", "from": 39.0, "mood": FIGHT, "cam": [(0, 3230, 2100, 2.3), (1.0, 3230, 2100, 2.34, "line")]},
        {"at": 15.5, "film": "draw", "from": 39.95, "mood": FIGHT, "cam": [(0, 3556, 2230, 4.6), (1.8, 3556, 2228, 4.9, "line")]},
        {"at": 17.3, "film": "draw", "from": 41.8, "mood": FIGHT, "cam": [(0, 3560, 2230, 6.0), (1.3, 3560, 2226, 6.3, "line")]},
        {"at": 18.6, "film": "draw", "from": 43.1, "mood": FIGHT, "cam": [(0, 3530, 2220, 4.4), (0.8, 3530, 2220, 4.5, "line")]},
        {"at": 19.4, "film": "draw", "from": 43.95, "mood": FIGHT, "cam": [(0, 3320, 2140, 2.7), (0.4, 3170, 2070, 2.6), (1.5, 3160, 2066, 2.7, "line")]},
        {"at": 20.9, "film": "draw", "from": 46.05, "mood": FIGHT, "cam": [(0, 3284, 2172, 2.95), (1.7, 3284, 2170, 3.05, "line")]},
        {"at": 22.6, "film": "draw", "from": 47.95, "mood": FIGHT, "cam": [(0, 3180, 2130, 3.0), (1.9, 3170, 2140, 3.2, "line")]},
        {"at": 24.5, "film": "draw", "from": 50.9, "mood": FIGHT, "cam": [(0, 3110, 2140, 2.5), (1.7, 3100, 2140, 2.7, "line")]},
        {"at": 26.2, "film": "won", "from": 4.45, "mix": 0.4, "mood": "day", "cam": [(0, 3166, 2206, 3.9), (2.2, 3166, 2204, 4.05, "line")]},
        {"at": 28.4, "film": "won", "from": 6.6, "mood": "day", "cam": [(0, 3130, 2170, 4.2), (2.1, 3134, 2170, 4.3, "line")]},
        {"at": 30.5, "film": "won", "from": 8.7, "mood": "day", "cam": [(0, 3230, 2200, 3.6), (4.1, 3230, 2200, 3.0)]},
    ],
    "cards": [(0.0, 2.1, "hook", "저, 저리 가세요!", "toby"), (31.5, 34.6, "title", "Blacksmith Return")],
    "lines": [
        (3.8, 5.4, "moru", "……칼이\n안 들어가."),
        (12.5, 14.4, "toby", "저리 가시라고요!"),
        (15.6, 17.2, "reed", "……아, 진짜."),
        (21.0, 22.5, "moru", "리드…… 칼."),
        (22.65, 24.45, "reed", "구경은 나중에 해.\n지금이야, 쳐!"),
        (26.4, 28.35, "toby", "……저, 살아 있어요?"),
        (28.5, 30.45, "ayla", "네. 아주 잘\n서 있었어요."),
    ],
    "sounds": [(SFX / "brute_step.ogg", 0.05, 0.7), (SFX / "brute_step.ogg", 1.15, 0.9)],
    "airs": [("wind_hush", 0.0, 2.4, 0.5), ("wind_hush", HUSH, STAB - HUSH, 0.7), ("morning_birds", 26.3, 8.3, 0.4)],
    "songs": [(MUSIC / "drums_of_the_deep.ogg", 62.4, 2.2, HUSH - 2.2, 1.0, 0.02, 0.12), (MUSIC / "goliath.ogg", 0.0, STAB, 26.6 - STAB, 1.0, 0.02, 1.0), (MUSIC / "world_op2_box.ogg", 9.5, 26.4, 8.2, 0.7, 0.8, 2.2)],
}
