"""「아버지의 장갑」 쥐는 손마다 데이는 대검을, 소년은 아버지가 남긴 낡은 장갑으로 쥡니다. 말은 게임의 것(den.py 의 OVER, LURE, GRASP, COMEBACK, jail.py 의 LOCKUP) 그대로입니다."""
from pathlib import Path

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
CUT = Path(__file__).resolve().parents[3] / "game/assets/ending"
GRIP = 14.6         # 피아노가 들어오는 때. 장갑 낀 손이 자루를 쥡니다

STORY = {
    "sec": 34.0,
    "films": {
        # 쓰러진 소년에게 걸어가던 우두머리가, 달아오른 대검을 놓칩니다
        "drop": {
            "args": ["--map=den", "--fight=1"], "size": (1080, 1440), "skip": 21.0, "sec": 27.0, "track": [["chief"], 0, 60],
            "acts": [[0.05, "stand(hero, Vector2(1310, 960), Vector2(0, -1))"], [0.4, "world.chief().take(99999.0, Vector2(0, -1), 0.0, false)"]], "press": [4.2, 5.4],
        },
        # 아무도 쥐지 못해 그 자리에 놓인 대검. 둘레에 타 버린 장갑과 녹은 집게가 있고, 보초들이 지킵니다
        "sword": {
            "args": ["--map=den_back"], "size": (1080, 1440), "skip": 1.0, "sec": 7.0, "eye": [[0, 1300, 1400]],
            "acts": [[0.05, "veil_marks()"], [0.06, "hide(reed)"], [0.06, "stand(hero, Vector2(1300, 320), Vector2(0, 1))"], [0.1, "world.foes[2].turn_to([[0.0, 99.0]])"], [0.1, "world.foes[3].turn_to([[180.0, 99.0]])"]],
        },
        # 리드가 남쪽에서 보초들의 등을 돌려 놓은 사이, 소년이 대검을 쥡니다
        "grasp": {
            "args": ["--map=den_back"], "size": (1080, 1440), "skip": 0.6, "sec": 13.2, "eye": [[0, 1340, 1380]], "show": ["shake"],
            "acts": [[0.05, "stand(hero, Vector2(1386, 1250), Vector2(0, 1))"], [0.06, "put(world.lure, 'reached', true)"], [0.1, "veil_marks()"], [0.12, "stand(reed, Vector2(1310, 1572), Vector2(0, -1))"], [0.15, "world.grasp.play(world.grasp_rules())"], [8.0, "world.grasp.press()"]],
        },
        "raise": {
            "args": ["--map=den_back", "--fight=2", "--scene"], "size": (1080, 1440), "skip": 8.2, "sec": 16.4, "eye": [[0, 1330, 1300]], "show": ["shake"],
            "first": [[0, "rewrite(2, 'comeback', 'way', [[1300, 700], [1307, 960], [1365, 1110], [1395, 1240]])"]], "press": [3.5, 12.0],
        },
        "cell": {
            "args": ["--map=jail_back"], "size": (1080, 1440), "skip": 13.0, "sec": 24.0, "eye": [[0, 760, 800]],
            "press": [3.0, 3.3, 3.6, 3.9, 7.3, 8.6, 8.9, 9.2, 9.5, 9.8, 10.1, 10.4, 10.7],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "drop", "from": 21.05, "mood": "cave", "cam": [(0, 0, 0, 2.6), (1.7, 0, 0, 2.7, "line")]},
        {"at": 1.7, "art": CUT / "cut_hand.png", "mix": 0.15, "cam": [(0, 0.60, 0.5, 1.0), (2.0, 0.66, 0.5, 1.08, "line")]},
        {"at": 3.6, "film": "sword", "from": 1.2, "mood": "cave", "cam": [(0, 1300, 1404, 3.1), (3.2, 1304, 1396, 3.4, "line")]},
        {"at": 6.7, "film": "grasp", "from": 0.8, "mood": "cave", "cam": [(0, 1316, 1432, 2.4), (2.5, 1322, 1428, 2.5, "line")]},
        {"at": 9.2, "film": "grasp", "from": 3.2, "mood": "cave", "cam": [(0, 1386, 1270, 5.4), (2.6, 1386, 1266, 6.0, "line")]},
        {"at": 11.6, "art": CUT / "cut_child.png", "mix": 0.4, "cam": [(0, 0.44, 0.75, 1.2), (3.0, 0.48, 0.6, 1.08, "line")]},
        {"at": GRIP, "art": CUT / "cut_grip.png", "mix": 0.08, "cam": [(0, 0.44, 0.5, 1.0), (2.8, 0.50, 0.5, 1.08, "line")]},
        {"at": 17.3, "film": "grasp", "from": 10.75, "mood": "cave", "cam": [(0, 1386, 1290, 3.3), (2.2, 1370, 1310, 2.8)]},
        {"at": 19.2, "film": "raise", "from": 8.6, "mood": "cave", "cam": [(0, 1350, 1320, 2.6), (2.6, 1350, 1316, 2.8, "line")]},
        {"at": 21.8, "film": "raise", "from": 12.5, "mood": "cave", "cam": [(0, 1330, 1400, 3.4), (2.8, 1330, 1396, 3.8, "line")]},
        {"at": 24.6, "film": "cell", "from": 18.4, "mood": "cave", "mix": 0.4, "cam": [(0, 572, 928, 5.4), (2.4, 568, 924, 6.0, "line")]},
        {"at": 27.0, "film": "cell", "from": 18.0, "mood": "cave", "cam": [(0, 850, 642, 4.4), (3.6, 850, 636, 4.8, "line")]},
        {"at": 30.6, "film": "cell", "from": 20.4, "mood": "cave", "mix": 0.4, "cam": [(0, 716, 884, 2.3), (3.4, 716, 884, 2.12, "line")]},
    ],
    "cards": [(0.0, 3.5, "hook", "네 아비는\n이걸 어떻게 쥐었지.", "chief"), (6.9, 9.1, "note", "리드가 보초들의 등을 돌려 놓은 사이,"), (31.0, 34.0, "title", "Blacksmith Return")],
    "lines": [
        (3.9, 6.5, "guard", "장갑을 두 짝이나\n태워 먹었어."),
        (7.0, 9.1, "reed", "(아직 뜨거울 텐데…….)"),
        (11.6, 14.65, "", "12년 전 불 속에서 안고 나온,\n아버지의 장갑."),
        (19.4, 21.7, "chief", "네 아비도, 너도.\n그걸 어떻게 쥐는 거지."),
        (22.2, 24.3, "hero", "이렇게."),
        (27.6, 30.4, "chief", "……장갑.\n그깟 장갑이었나."),
    ],
    "songs": [(BGM / "WithTheseHands.mp3", 24.6 - GRIP, 0.0, 34.0, 1.0, 0.4, 2.4)],
}
