"""「방값이 두 배예요.」 종을 훔쳐 갔던 리드에게, 여관 주인이 방값 대신 저녁을 두 배로 줍니다. 그날 밤 다락방의 이야기까지. 말은 게임의 것(village_story.py 의 THUNDER, inn.py 의 NIGHT) 그대로입니다."""
from pathlib import Path

from town import scene

MUSIC = Path(__file__).resolve().parents[3] / "game/assets/music"
SKY = {"glow": 0.42, "edge": 0.22, "warm": 0.0, "fade": 0.0, "lift": 0.12}

STORY = {
    "sec": 33.2,
    "films": {
        "yard": {
            "args": ["--map=village", "--from=beds"], "size": (1080, 1440), "skip": 3.4, "sec": 13.4, "eye": [[0, 2560, 1560]],
            "acts": [[0.05, "world.daylight.turn('dusk')"]],
            "tell": [[0.05, [{"put": {"hero": [2384, 1688, 1, 0], "elf": [2474, 1628, 1, 0.2], "priest": [2548, 1748, 1, -0.1], "reed": [2270, 1712, 1, 0], "innkeeper": [2850, 1640, -1, 0.7]}, "hide": ["kid", "granny", "villager_a", "villager_b", "baker"]}, {"wait": 0.7},
                             *scene("village", "thunder", 27, 31, secs=[2.4, 3.2, 1.8, 3.4])]]],
        },
        "hall": {
            "args": ["--map=inn"], "size": (1080, 1000), "skip": 1.0, "sec": 6.0, "eye": [[0, 770, 500]],
            "tell": [[0.05, [{"put": {"hero": [900, 742, -1, -0.4], "reed": [742, 668, 1, 0]}, "motion": {"reed": "sit"}}]]],
        },
        "attic": {
            "args": ["--map=inn", "--from=night"], "size": (1280, 1000), "skip": 3.6, "sec": 28.0, "acts": [[3.7, "still()"], [3.7, "stage._aim(1.0, 500.0)"], [3.7, "put(stage._black, 'modulate', Color(1, 1, 1, 0))"]],
            "tell": [[0.05, scene("inn", "night", 0, 9, secs=[1.7, 1.4, 2.6, 3.0, 4.4, 1.6, 2.6])]],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "yard", "from": 3.8, "cam": [(0, 2850, 1600, 5.0), (3.0, 2850, 1596, 5.2, "line")]},
        {"at": 3.0, "film": "yard", "from": 7.0, "cam": [(0, 2270, 1672, 5.0), (1.6, 2270, 1670, 5.1, "line")]},
        {"at": 4.6, "film": "yard", "from": 8.8, "cam": [(0, 2850, 1600, 5.0), (3.4, 2850, 1596, 5.2, "line")]},
        {"at": 8.0, "film": "hall", "from": 1.1, "mix": 0.4, "cam": [(0, 770, 528, 2.05), (4.4, 770, 556, 2.32, "line")]},
        {"at": 12.0, "film": "attic", "from": 3.9, "mix": 0.5, "mood": SKY, "cam": [(0, 641, 500, 1.93), (3.2, 641, 500, 1.93)]},
        {"at": 15.2, "film": "attic", "from": 7.1, "mood": SKY, "cam": [(0, 446, 516, 5.6), (2.9, 446, 512, 5.8, "line")]},
        {"at": 18.1, "film": "attic", "from": 10.0, "mood": SKY, "cam": [(0, 832, 516, 5.6), (3.5, 832, 512, 5.9, "line")]},
        {"at": 21.6, "film": "attic", "from": 13.5, "mood": SKY, "cam": [(0, 641, 500, 1.93), (4.4, 660, 520, 2.5)]},
        {"at": 26.0, "film": "attic", "from": 17.9, "mood": SKY, "cam": [(0, 446, 516, 5.7), (1.5, 446, 514, 5.8, "line")]},
        {"at": 27.5, "film": "attic", "from": 19.4, "mood": SKY, "cam": [(0, 832, 516, 5.7), (2.3, 832, 512, 5.9, "line")]},
        {"at": 29.8, "film": "attic", "from": 21.7, "mix": 0.4, "mood": SKY, "cam": [(0, 641, 500, 2.05), (3.4, 641, 500, 1.93, "line")]},
    ],
    "cards": [(0.0, 2.8, "hook", "종 들고 간 사람은\n방값이 두 배예요.", "innkeeper"), (30.2, 33.2, "title", "Blacksmith Return")],
    "lines": [
        (3.1, 4.5, "reed", "……얼만데요?"),
        (4.8, 7.9, "innkeeper", "오늘은 공짜예요.\n그러니까 두 배로 먹어요."),
        (12.3, 13.8, "hero", "리드. 자?"),
        (14.0, 15.2, "reed", "자."),
        (15.4, 18.0, "hero", "……그 장부,\n언제부터 썼어?"),
        (18.7, 21.6, "reed", "처음부터. 안 적어 두면\n잊어버릴까 봐."),
        (21.8, 25.9, "reed", "……종을 들고 나온 놈한테\n저녁을 두 배로 주는 동네가\n어디 있냐."),
        (26.1, 27.4, "hero", "여기 있네."),
        (27.7, 29.7, "reed", "……그러게."),
    ],
    "songs": [(MUSIC / "night_lullaby.ogg", 12.4, 0.0, 33.2, 1.0, 0.6, 2.4)],      # 하프가 24.4초에 들어오고(다락방), 42.6초의 악구에서 제목이 뜹니다
    "airs": [("night_crickets", 0.0, 8.4, 0.5), ("fire_loop", 8.0, 4.4, 0.25), ("night_crickets", 12.0, 21.2, 0.4)],
}
