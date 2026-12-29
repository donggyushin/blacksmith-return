"""「그저께는 절벽에서 잤어요.」 장터에서 값을 깎는 소년의 뜻밖의 재능. 말은 게임의 것(village_story.py 의 SHOPS 와 GOODS) 그대로입니다."""
from pathlib import Path

from town import scene

NOON = [[0.05, "world.daylight.turn('noon')"]]
MUSIC = Path(__file__).resolve().parents[3] / "game/assets/music"
TWO = 17.9              # 잡화점. 곡의 둘째 가락이 여기서 들어옵니다

STORY = {
    "sec": TWO + 16.2,
    "films": {
        "herbs": {
            "args": ["--map=village_day", "--from=herbs"], "size": (1080, 1440), "skip": 1.0, "sec": 12.0, "eye": [[0, 4290, 2480]], "acts": NOON,
            "tell": [[0.05, [{"put": {"hero": [4230, 2582, 1, 0], "reed": [4134, 2606, 1, 0]}, "wait": 1.0}, *scene("village_day", "herbs/plea", secs=[2.6, 3.0, 1.9, 2.4])]]],
        },
        "bread": {
            "args": ["--map=village_day", "--from=bread"], "size": (1080, 1440), "skip": 1.0, "sec": 10.0, "eye": [[0, 3660, 2360]], "acts": NOON,
            "tell": [[0.05, [{"put": {"hero": [3560, 2478, 0, -1], "reed": [3652, 2494, 0, -1]}, "wait": 1.0}, *scene("village_day", "bread/plea", secs=[2.2, 2.8, 2.6])]]],
        },
        "goods": {
            "args": ["--map=village_day", "--from=goods"], "size": (1080, 1440), "skip": 1.0, "sec": 19.0, "eye": [[0, 4700, 2390]], "acts": NOON,
            "tell": [[0.05, [{"put": {"hero": [4660, 2498, 0, -1], "reed": [4752, 2514, 0, -1]}, "wait": 1.0}, *scene("village_day", "goods", 1, 3, secs=[3.0, 1.7]), *scene("village_day", "goods/leave", secs=[5.6]), *scene("village_day", "goods", 5, 7, secs=[3.0])]]],
        },
        "market": {"args": ["--map=village_day", "--from=scale"], "size": (1080, 1920), "skip": 1.0, "sec": 5.0, "eye": [[0, 4200, 2250]], "acts": NOON, "tell": [[0.05, [{"put": {"hero": [4420, 2330, 1, 0.2], "reed": [4330, 2350, 1, 0.1]}}]]]},
    },
    "cuts": [
        {"at": 0.0, "film": "herbs", "from": 1.05, "cam": [(0, 4270, 2540, 4.5), (2.6, 4270, 2538, 4.7, "line")]},
        {"at": 2.6, "film": "herbs", "from": 3.6, "cam": [(0, 4336, 2540, 5.2), (3.0, 4336, 2538, 5.4, "line")]},
        {"at": 5.6, "film": "herbs", "from": 6.6, "cam": [(0, 4180, 2560, 5.4), (1.9, 4180, 2558, 5.5, "line")]},
        {"at": 7.5, "film": "herbs", "from": 8.5, "cam": [(0, 4186, 2556, 5.0), (2.4, 4186, 2554, 5.1, "line")]},
        {"at": 9.9, "film": "bread", "from": 1.05, "cam": [(0, 3590, 2430, 4.2), (2.2, 3590, 2428, 4.3, "line")]},
        {"at": 12.1, "film": "bread", "from": 3.2, "cam": [(0, 3590, 2380, 5.4), (2.8, 3590, 2378, 5.6, "line")]},
        {"at": 14.9, "film": "bread", "from": 6.0, "cam": [(0, 3740, 2440, 4.6), (3.0, 3750, 2438, 4.8, "line")]},
        {"at": TWO, "film": "goods", "from": 1.05, "cam": [(0, 4690, 2390, 5.0), (3.0, 4690, 2388, 5.2, "line")]},
        {"at": TWO + 3.0, "film": "goods", "from": 4.0, "cam": [(0, 4700, 2466, 4.2), (2.5, 4700, 2476, 4.2, "line")]},
        {"at": TWO + 5.5, "film": "goods", "from": 6.5, "cam": [(0, 4694, 2430, 4.2), (5.3, 4694, 2420, 4.8, "line")]},
        {"at": TWO + 10.8, "film": "goods", "from": 13.4, "cam": [(0, 4664, 2470, 5.8), (2.4, 4664, 2474, 6.2, "line")]},
        {"at": TWO + 13.2, "film": "market", "from": 1.1, "cam": [(0, 4320, 2330, 1.6), (3.0, 4200, 2250, 1.1)]},
    ],
    "cards": [(0.0, 2.5, "hook", "그저께는\n절벽에서 잤어요.", "hero"), (TWO + 13.2, TWO + 16.2, "title", "Blacksmith Return")],
    "lines": [
        (2.7, 5.5, "herbalist", "절벽에서! 아이고,\n가져가, 가져가. 반만 내."),
        (5.7, 7.4, "reed", "……너 재능 있다."),
        (7.6, 9.7, "hero", "진짜로 절벽에서\n잤잖아."),
        (10.0, 12.0, "hero", "저희가 며칠을\n굶었거든요……."),
        (12.2, 14.8, "baker", "어제 여관에서 네 그릇\n먹었다던데요?"),
        (15.0, 17.2, "reed", "그건 저 사람이고요."),
        (TWO + 0.1, TWO + 2.9, "merchant", "손님! 가지 마세요! 아직\n아무것도 안 보셨잖아요!"),
        (TWO + 3.1, TWO + 4.7, "hero", "……지금 왔는데요."),
        (TWO + 5.6, TWO + 6.7, "merchant", "아, 아니, 손님!"),
        (TWO + 6.75, TWO + 7.45, "merchant", "서른!"),
        (TWO + 7.5, TWO + 8.2, "merchant", "스물!"),
        (TWO + 8.25, TWO + 10.7, "merchant", "……열일곱!\n양말도 드릴게요!"),
        (TWO + 10.9, TWO + 13.1, "hero", "우아, 발가락이\n안 보여!"),
    ],
    "songs": [(MUSIC / "village_fete.ogg", 23.9 - TWO, 0.0, TWO + 16.2, 0.5, 0.1, 2.2)],       # 23.9초에 둘째 가락이 크게 들어옵니다(잡화점). 한 박은 0.75초
}
