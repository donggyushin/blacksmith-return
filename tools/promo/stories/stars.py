"""「자, 자고 있어요……!」 낮에 가장 용감했던 겁쟁이가 천막 안에서 울고, 셋은 모른 척해 줍니다. 말은 게임의 것(pass_fights.py 의 draw, pass_story.py 의 밤과 아침) 그대로입니다."""
from pathlib import Path

from north import FILMS

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
SKY = 14.6              # 카메라가 별하늘로 올라가며 곡이 피어나는 때

STORY = {
    "sec": 34.2,
    "films": {"stars": FILMS["stars"], "draw": FILMS["draw"], "morning": FILMS["morning"]},
    "cuts": [
        {"at": 0.0, "film": "stars", "from": 4.0, "mood": "night", "cam": [(0, 4950, 1330, 1.40), (1.9, 4950, 1360, 1.54, "line")]},
        {"at": 1.9, "film": "stars", "from": 6.3, "mood": "night", "cam": [(0, 4770, 1462, 4.1), (3.7, 4768, 1458, 4.4, "line")]},
        {"at": 5.6, "film": "stars", "from": 9.6, "mood": "night", "cam": [(0, 4756, 1450, 5.0), (2.5, 4754, 1446, 5.3, "line")]},
        {"at": 8.1, "film": "draw", "from": 36.0, "mix": 0.4, "mood": "memory", "sound": 0.0, "cam": [(0, 3240, 2150, 3.6), (1.0, 3240, 2150, 3.6), (3.2, 3196, 2080, 2.3)]},
        {"at": 11.1, "film": "stars", "from": 11.1, "mix": 0.4, "mood": "night", "cam": [(0, 4730, 1140, 4.2), (3.5, 4730, 1130, 4.5, "line")]},
        {"at": SKY, "film": "stars", "from": 16.5, "mood": "night", "follow": True, "cam": [(0, 0, 0, 1.36), (7.2, 0, 0, 1.36)]},
        {"at": 22.0, "film": "morning", "from": 1.0, "mix": 0.8, "mood": "day", "cam": [(0, 5120, 1560, 2.6), (2.4, 5120, 1556, 2.8, "line")]},
        {"at": 24.4, "film": "morning", "from": 3.4, "mood": "day", "cam": [(0, 5180, 1600, 4.6), (3.0, 5180, 1598, 4.8, "line")]},
        {"at": 27.4, "film": "morning", "from": 6.85, "mood": "day", "cam": [(0, 5290, 1520, 4.4), (2.6, 5290, 1518, 4.5, "line")]},
        {"at": 30.0, "film": "morning", "from": 11.2, "mood": "day", "cam": [(0, 5150, 1420, 1.6), (4.2, 5150, 1400, 1.45, "line")]},
    ],
    "cards": [(0.0, 1.85, "hook", "토비. 안 자냐.", "reed"), (31.0, 34.2, "title", "Blacksmith Return")],
    "lines": [
        (2.1, 5.5, "toby", "자, 자고 있어요……!\n훌쩍."),
        (5.7, 8.0, "toby", "저, 겁쟁이 맞아요……."),
        (11.5, 14.5, "ayla", "토비 님은 자면서\n울 줄도 아네요."),
        (22.3, 24.3, "ayla", "토비 님, 눈이\n퉁퉁 부었어요."),
        (24.5, 27.3, "toby", "이, 이건…… 벌이요! 어제\n벌에 쏘인 거예요!"),
        (27.5, 29.9, "reed", "그래그래, 벌이 독했지."),
    ],
    "songs": [(BGM / "Moonlight.mp3", 67.0 - SKY, 0.0, 34.2, 1.0, 0.8, 2.4)],
}
