"""「마을이 손바닥만 해요.」 세 해 만에 다시 울린 망치 소리가, 떠나온 언덕까지 따라옵니다. 말은 게임의 것(flower_pass.py 의 REMARKS, village_morning.py 의 LAST) 그대로입니다."""
from pathlib import Path

from north import FILMS

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
SFX = Path(__file__).resolve().parents[3] / "game/assets/sfx"
HEAR = 5.6              # 바람 소리 사이로 망치 소리가 처음 들리는 때
BACK = 21.6             # 다시 언덕. 곡이 가장 넓게 펼쳐집니다
BEAT = 0.62             # 망치 소리의 사이

STORY = {
    "sec": 34.0,
    "films": {
        "hill": FILMS["hill"], "last": FILMS["last"], "anvil": FILMS["anvil"],
        "wide": {"args": ["--map=village_morning", "--from=last"], "size": (1800, 3200), "skip": 1.0, "sec": 7.0, "eye": [[0, 3050, 1700]], "tell": [[0.05, []]], "acts": [[0.05, "world.daylight.turn('morning')"]]},
    },
    "cuts": [
        {"at": 0.0, "film": "hill", "from": 1.0, "mood": "day", "cam": [(0, 812, 4424, 1.62), (4.0, 780, 4426, 1.70, "line")]},
        {"at": 4.0, "film": "hill", "from": 4.4, "mood": "day", "cam": [(0, 712, 4428, 2.2), (4.9, 700, 4432, 2.5, "line")]},
        {"at": 8.9, "film": "last", "from": 0.9, "mix": 0.7, "mood": "day", "cam": [(0, 2760, 2570, 4.4), (2.2, 2764, 2568, 4.5, "line")]},
        {"at": 11.1, "film": "last", "from": 2.9, "mood": "day", "cam": [(0, 2826, 2580, 5.0), (2.2, 2826, 2578, 5.1, "line")]},
        {"at": 13.3, "film": "anvil", "from": 1.0, "mood": "day", "cam": [(0, 2716, 2560, 3.4), (3.7, 2710, 2550, 3.0, "line")]},
        {"at": 17.0, "film": "wide", "from": 1.1, "mix": 0.4, "mood": "day", "cam": [(0, 2800, 2200, 1.25), (4.9, 3050, 1700, 0.62)]},
        {"at": BACK, "film": "hill", "from": 9.0, "mix": 0.8, "mood": "day", "cam": [(0, 1010, 4392, 3.4), (4.4, 1004, 4388, 3.6, "line")]},
        {"at": 26.0, "film": "hill", "from": 11.95, "mood": "day", "cam": [(0, 860, 4424, 1.64), (8.0, 800, 4424, 1.62)]},
    ],
    "cards": [(0.0, 3.8, "hook", "저기 봐요. 마을이\n손바닥만 해요.", "moru"), (9.0, 11.0, "note", "그날 아침"), (30.4, 34.0, "title", "Blacksmith Return")],
    "lines": [
        (4.3, 8.4, "ayla", "망치 소리는\n여기까지 와요."),
        (9.1, 11.0, "smith", "가는 거냐."),
        (11.2, 13.2, "moru", "네. 북쪽으로요."),
        (17.3, 21.4, "", "세 해 동안\n조용하던 마을입니다."),
        (BACK + 1.6, 25.8, "moru", "……진짜네요."),
    ],
    "sounds": [(SFX / "anvil_far.ogg", HEAR + k * BEAT, 0.8) for k in range(3)] + [(SFX / "anvil_far.ogg", BACK - 0.5 + k * BEAT, 0.9) for k in range(3)] + [(SFX / "anvil_far.ogg", 28.0 + k * BEAT, 0.55) for k in range(3)],
    "songs": [(BGM / "Wildflowers.mp3", 75.0 - BACK, 0.0, 34.0, 0.9, 0.6, 2.6)],
}
