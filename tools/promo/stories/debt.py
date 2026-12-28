"""「시시한 빚」 리드가 "시시한 이야기"라던 빚이 무엇이었는지, 감옥의 문을 잠그고서야 말합니다. 말은 게임의 것(fork.py 의 TALK, den.py 의 COMEBACK, jail.py 의 LOCKUP) 그대로입니다."""
from pathlib import Path

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
CUT = Path(__file__).resolve().parents[3] / "game/assets/ending"
LOCK = 14.9         # 곡이 한 번 넓어지는 때(곡의 19.1초). 리드가 자물쇠를 잠급니다
DAWN = 28.8         # 곡이 다시 넓어지는 때(곡의 33.0초). 바깥의 아침으로 나옵니다
LIGHT = (255, 250, 238)

STORY = {
    "sec": 34.0,
    "films": {
        # 두 사람이 나란히 걸으며 말을 나눕니다
        "walk": {
            "args": ["--map=fork"], "size": (1080, 1440), "skip": 1.0, "sec": 14.0, "track": [["hero", "reed"], 0, -40],
            "acts": [[0.03, "stand(reed, Vector2(1044, 830), Vector2(0, 1))"], [0.03, "stand(hero, Vector2(952, 800), Vector2(0, 1))"]],
        },
        # 돌아온 우두머리는 그 빚을 기억하지 못합니다
        "come": {
            "args": ["--map=den_back", "--fight=2", "--scene"], "size": (1080, 1440), "skip": 16.8, "sec": 24.0, "eye": [[0, 1330, 1300]],
            "first": [[0, "rewrite(2, 'comeback', 'way', [[1300, 700], [1307, 960], [1365, 1110], [1395, 1240]])"]], "press": [3.5, 10.9, 12.9, 14.9, 16.9, 18.9],
        },
        "duel": {
            "args": ["--map=den_back", "--fight=2"], "size": (1080, 1440), "skip": 0.6, "sec": 9.0, "track": [["hero", "chief"], 0, -20], "show": ["shake"],
            "acts": [[0.05, "square_off(Vector2(1300, 1180), Vector2(1310, 1420), 1.0)"], [0.06, "veil_marks()"], [0.06, "hide(reed)"]], "bot": ["flail", 0.3],
        },
        # 무릎 꿇은 우두머리 앞에 두 사람이 나란히 섭니다
        "kneel": {
            "args": ["--map=den_back", "--fight=2"], "size": (1080, 1440), "skip": 6.0, "sec": 10.0, "eye": [[0, 1310, 1360]],
            "acts": [[0.05, "square_off(Vector2(1330, 1290), Vector2(1310, 1460), 0.0)"], [0.06, "veil_marks()"], [0.5, "world.chief().take(99999.0, Vector2(0, -1), 0.0, false)"]],
        },
        # 철창을 잠그고 돌아온 리드
        "bars": {
            "args": ["--map=jail_back"], "size": (1080, 1440), "skip": 16.4, "sec": 22.6, "eye": [[0, 760, 800]], "press": [4, 6, 8, 10, 16, 19],
        },
        # 막혔던 입구가 타서 트이고, 두 사람이 바깥의 빛 속으로 나갑니다
        "out": {
            "args": ["--map=cave_back"], "size": (1080, 1440), "skip": 0.6, "sec": 6.6, "eye": [[0, 540, 1580]],
            "acts": [[0.05, "world.barricade.burn_down()"], [0.06, "reed.place(Vector2(512, 1756), Vector2(0, 1))"], [0.1, "stand(hero, Vector2(430, 1790), Vector2(0, 1))"], [0.7, "reed.dash(Vector2(500, 2176), 92.0)"]],
            "walk": [[0.0, 430, 1790], [0.7, 430, 1790], [5.4, 430, 2190, "line"]],
        },
        # 굴을 나온 아침
        "morning": {
            "args": ["--map=mountain_back"], "size": (1080, 1440), "skip": 0.6, "sec": 8.0, "eye": [[0, 1580, 560]],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "walk", "from": 1.6, "mood": "cave", "cam": [(0, 0, -14, 3.6), (2.6, 0, -18, 3.8, "line")]},
        {"at": 2.6, "film": "walk", "from": 4.4, "mood": "cave", "cam": [(0, 40, -46, 5.4), (2.1, 38, -48, 5.6, "line")]},
        {"at": 4.7, "film": "walk", "from": 6.8, "mood": "cave", "cam": [(0, -40, -44, 5.4), (2.0, -38, -46, 5.6, "line")]},
        {"at": 6.7, "film": "walk", "from": 9.2, "mood": "cave", "cam": [(0, 38, -46, 5.4), (1.9, 36, -48, 5.7, "line")]},
        {"at": 8.6, "film": "come", "from": 17.0, "mood": "cave", "cam": [(0, 1395, 1160, 4.2), (2.0, 1395, 1156, 4.4, "line")]},
        {"at": 10.6, "film": "come", "from": 19.7, "mood": "cave", "cam": [(0, 1240, 1404, 5.4), (2.2, 1238, 1400, 5.8, "line")]},
        {"at": 12.8, "film": "duel", "from": 1.65, "mood": "cave", "cam": [(0, 0, 10, 2.7)]},
        {"at": 13.7, "film": "kneel", "from": 7.4, "mood": "cave", "cam": [(0, 1386, 1360, 3.2), (1.2, 1386, 1356, 3.3, "line")]},
        {"at": LOCK, "art": CUT / "cut_lock.png", "mix": 0.15, "cam": [(0, 0.40, 0.5, 1.0), (1.4, 0.42, 0.5, 1.0, "line"), (3.4, 0.70, 0.5, 1.04), (4.8, 0.71, 0.5, 1.06, "line")]},
        {"at": 19.4, "film": "bars", "from": 17.0, "mood": "cave", "cam": [(0, 848, 826, 3.6), (4.9, 848, 820, 3.9, "line")]},
        {"at": 24.3, "film": "out", "from": 0.7, "mood": "cave", "mix": 0.3, "cam": [(0, 460, 1880, 2.66), (5.1, 460, 1932, 2.66, "line")]},
        {"at": DAWN, "film": "morning", "from": 0.65, "mood": "day", "cam": [(0, 1590, 560, 2.3), (5.2, 1590, 580, 1.75, "line")]},
    ],
    "fades": [(27.7, DAWN, 0.0, 0.94, LIGHT), (DAWN, 29.7, 0.94, 0.0, LIGHT)],       # 바깥의 빛에 눈이 부십니다
    "cards": [(0.0, 2.6, "hook", "아까 그 빚 말이야.\n얼마짜린데?", "hero"), (31.4, 34.0, "title", "Blacksmith Return")],
    "lines": [
        (2.8, 4.6, "reed", "아, 그거?\n그냥 시시한 이야기야."),
        (4.9, 6.6, "hero", "시시한데\n몇 년을 기다렸어?"),
        (6.9, 8.5, "reed", "내가 뒤끝이 좀 길거든."),
        (8.8, 10.5, "chief", "네놈한테\n빚진 기억은 없다."),
        (10.9, 12.7, "reed", "……기억 못 할 줄 알았어."),
        (16.0, 19.2, "reed", "……우리 부모님 몫은\n이걸로 됐어."),
        (19.7, 21.6, "hero", "……시시한 빚이라며."),
        (22.0, 24.2, "reed", "응. 이제 좀\n시시해졌네."),
        (29.6, 31.3, "hero", "바깥이다! 공기 맛있다!"),
    ],
    "songs": [(BGM / "Wildflowers.mp3", 19.1 - LOCK, 0.0, 34.0, 1.0, 0.3, 2.4)],
}
