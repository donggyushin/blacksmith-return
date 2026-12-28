"""「우리 아버지거든」 큰 공터에서 도적 우두머리와 처음 마주 선 소년이, 그가 멘 대검을 알아봅니다. 말은 게임의 것(den.py 의 TALK) 그대로입니다."""
from pathlib import Path

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
CUT = Path(__file__).resolve().parents[3] / "game/assets/ending"
TALK = 6.6          # 불길이 갈라지고 우두머리가 다 드러나, 마주 서서 말을 시작하는 때
TITLE = CUT.parent / "title/title.png"

STORY = {
    "sec": 34.0,
    "films": {
        # 불길이 달려와 갈라지고, 그 사이로 우두머리가 드러납니다
        "meet": {
            "args": ["--map=den"], "size": (1080, 1440), "skip": 5.6, "sec": TALK + 9.6, "eye": [[0, 1300, 830]],
            "acts": [[0.05, "stand(hero, Vector2(1290, 1010), Vector2(0, -1))"], [0.06, "beat_foes()"]],
        },
        "duel": {
            "args": ["--map=den", "--fight=1"], "size": (1080, 1440), "skip": 1.0, "sec": 9.0, "track": [["hero", "chief"], 0, -40], "show": ["shake"],
            "acts": [[0.05, "stand(hero, Vector2(1290, 960), Vector2(0, -1))"], [0.06, "veil_marks()"]], "bot": ["chief", 0.6],
        },
        # 무릎 꿇은 우두머리 앞에 섭니다
        "kneel": {
            "args": ["--map=den", "--fight=1"], "size": (1080, 1440), "skip": 3.4, "sec": 7.4, "eye": [[0, 1320, 880]],
            "acts": [[0.05, "stand(hero, Vector2(1310, 960), Vector2(0, -1))"], [0.4, "world.chief().take(99999.0, Vector2(0, -1), 0.0, false)"]],
        },
    },
    # 곡의 낮은 울림이 6.0, 12.1, 17.9, 24.0, 30.0초에 옵니다: 12년 전, 아이, 아버지, 싸움, 제목
    "cuts": [
        {"at": 0.0, "film": "meet", "from": TALK, "mood": "cave", "cam": [(0, 1296, 846, 2.3), (2.9, 1296, 842, 2.45, "line")]},
        {"at": 2.9, "film": "meet", "from": TALK + 2.9, "mood": "cave", "cam": [(0, 1296, 850, 2.7), (3.1, 1296, 848, 2.85, "line")]},
        {"at": 5.95, "film": "meet", "from": TALK + 5.9, "mood": "cave", "cam": [(0, 1300, 640, 4.4), (3.1, 1300, 634, 4.8, "line")]},
        {"at": 9.0, "art": CUT / "cut_that_night.png", "mix": 0.5, "cam": [(0, 0.84, 0.5, 1.0), (3.4, 0.76, 0.5, 1.04, "line")]},
        {"at": 12.1, "art": CUT / "cut_child.png", "mix": 0.25, "cam": [(0, 0.5, 0.5, 1.0), (4.0, 0.5, 0.42, 1.12, "line")]},
        {"at": 15.8, "film": "meet", "from": TALK + 4.0, "mood": "cave", "mix": 0.5, "cam": [(0, 1290, 890, 4.8), (2.3, 1290, 886, 5.2, "line")]},
        {"at": 17.9, "art": CUT / "cut_now.png", "mix": 0.12, "cam": [(0, 0.5, 0.5, 1.0), (4.0, 0.5, 0.42, 1.12, "line")]},
        {"at": 21.7, "film": "meet", "from": TALK + 1.0, "mood": "cave", "cam": [(0, 1300, 628, 5.0), (2.3, 1300, 624, 5.3, "line")]},
        {"at": 23.9, "film": "duel", "from": 4.0, "mood": "cave", "cam": [(0, 0, 60, 2.7)]},
        {"at": 25.3, "film": "duel", "from": 6.7, "mood": "cave", "cam": [(0, 0, 60, 2.5)]},
        {"at": 26.5, "film": "duel", "from": 2.2, "mood": "cave", "cam": [(0, 0, 60, 2.9)]},
        {"at": 27.4, "film": "kneel", "from": 4.4, "mood": "cave", "cam": [(0, 1320, 890, 3.2), (2.8, 1320, 886, 3.4, "line")]},
        {"at": 30.0, "art": TITLE, "mix": 0.3, "cam": [(0, 0.47, 0.5, 1.0), (3.0, 0.73, 0.5, 1.0), (4.0, 0.735, 0.5, 1.01, "line")]},
    ],
    "cards": [(0.0, 2.9, "hook", "그 검, 아저씨한테\n영 안 어울린다.", "hero"), (31.0, 34.0, "title", "Blacksmith Return\n빼앗긴 일곱 자루를 되찾으러")],
    "lines": [
        (3.1, 5.6, "hero", "어디서 났어?"),
        (6.2, 8.9, "chief", "12년 전,\n불타는 대장간에서."),
        (9.4, 12.0, "chief", "이걸 만든 자는\n거기서 죽었지."),
        (16.2, 17.8, "hero", "……알아."),
        (18.0, 21.5, "hero", "우리 아버지거든."),
        (21.8, 23.8, "chief", "아들이 살아 있었나."),
        (27.7, 29.9, "hero", "그 검, 이제 돌려줘."),
    ],
    "songs": [(BGM / "MemoriesOfStone.mp3", 42.68, 0.0, 34.0, 1.0, 0.05, 2.4)],
}
