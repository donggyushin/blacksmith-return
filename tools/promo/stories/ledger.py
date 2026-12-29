"""「돌려줄 사람이 쓴 거지.」 훔친 것을 하나하나 적어 둔 장부 덕분에, 닫혔던 창이 다시 열립니다. 말은 게임의 것(village_story.py 의 MEET 와 THUNDER, ledger.gd 의 horse) 그대로입니다. 장부의 마지막 장(대장간)은 드러내지 않습니다."""
from pathlib import Path

from town import scene

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
KID = 18.6              # 막내가 문을 박차고 나오는 때
FACES = {"put": {"hero": [3230, 1706, 1, -0.3], "elf": [3140, 1640, 1, 0], "priest": [3128, 1764, 1, -0.2], "reed": [3022, 1720, 1, 0]}, "face": {"granny": "reed"}}

STORY = {
    "sec": 34.8,
    "films": {
        "shut": {      # 할머니가 알아봄 → 창이 하나씩 닫힘 → 고개 숙인 리드. 카메라는 닫히는 집을 따라 뜁니다
            "args": ["--map=village", "--from=meet"], "size": (1080, 1920), "skip": 1.0, "sec": 19.0,
            "eye": [[0, 3220, 1560], [6.92, 3480, 1240, "cut"], [7.54, 5390, 1740, "cut"], [8.14, 2560, 1420, "cut"], [9.14, 3290, 1590, "cut"], [10.94, 3260, 1600, "cut"]],
            "tell": [[0.05, [FACES, {"wait": 1.0}, *scene("village", "meet", 3, 14, secs=[1.9, 3.6]), {"loop": {"wind": ["wind_hush", -14]}}, *scene("village", "meet", 16, 19, secs=[5.6])]]],
        },
        "book": {"args": ["--map=village", "--from=thunder"], "size": (1080, 1440), "skip": 0.6, "sec": 9.0, "show": ["ledger"], "eye": [[0, 2400, 1650]], "tell": [[0.05, [{"put": {"kid": [2542, 1300, 0, 1]}}, *scene("village", "thunder", 2, 3)]]]},
        "horse": {      # 막내가 달려 나옴 → 나무 말 → 창이 다시 열림
            "args": ["--map=village", "--from=thunder"], "size": (1080, 1920), "skip": 0.6, "sec": 24.0,
            "eye": [[0, 2400, 1560], [18.36, 2540, 1220, "cut"], [19.51, 3480, 1220, "cut"], [20.44, 3200, 1560, "cut"]],
            "tell": [[0.05, scene("village", "thunder", 3, 21, secs=[2.4, 3.0, 2.2, 0.6, 2.4, 2.2, 2.2], leave=(5, 10, 11))]],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "shut", "from": 1.05, "cam": [(0, 3428, 1694, 5.6), (2.2, 3428, 1692, 5.9, "line")]},
        {"at": 2.2, "film": "shut", "from": 3.0, "cam": [(0, 3022, 1684, 5.2), (3.4, 3022, 1680, 5.8, "line")]},
        {"at": 5.6, "film": "shut", "from": 7.0, "follow": True, "cam": [(0, 0, 0, 1.5)]},
        {"at": 6.15, "film": "shut", "from": 7.6, "follow": True, "cam": [(0, 0, 0, 1.6)]},
        {"at": 6.7, "film": "shut", "from": 8.15, "follow": True, "cam": [(0, 0, 60, 2.2)]},
        {"at": 7.7, "film": "shut", "from": 9.15, "follow": True, "cam": [(0, 0, 0, 1.12), (1.7, 0, 0, 1.0, "line")]},
        {"at": 9.4, "film": "shut", "from": 11.0, "cam": [(0, 3240, 1700, 4.0), (2.4, 3318, 1700, 4.6), (4.6, 3318, 1700, 4.9, "line")]},
        {"at": 14.0, "film": "book", "from": 1.75, "follow": True, "cam": [(0, 0, -24, 1.4), (0.8, -216, -8, 2.75), (3.4, -216, -4, 2.85, "line"), (4.05, 214, -10, 2.8), (4.6, 220, -10, 2.84, "line")]},
        {"at": KID, "film": "horse", "sound": 0.5, "from": 0.64, "cam": [(0, 2480, 1590, 3.2), (1.0, 2350, 1690, 4.0)]},
        {"at": KID + 2.0, "film": "horse", "sound": 0.5, "from": 5.7, "cam": [(0, 2462, 1664, 5.0), (2.0, 2462, 1662, 5.2, "line")]},
        {"at": KID + 4.0, "film": "horse", "sound": 0.5, "from": 9.9, "cam": [(0, 2296, 1690, 5.0), (1.8, 2296, 1688, 5.2, "line")]},
        {"at": KID + 5.8, "film": "horse", "sound": 0.5, "from": 11.5, "cam": [(0, 2324, 1700, 5.4), (2.2, 2324, 1698, 5.6, "line")]},
        {"at": KID + 8.0, "film": "horse", "sound": 0.5, "from": 13.9, "cam": [(0, 2272, 1684, 5.4), (2.0, 2272, 1682, 5.6, "line")]},
        {"at": KID + 10.0, "film": "horse", "sound": 0.5, "from": 16.1, "cam": [(0, 2324, 1700, 5.4), (2.0, 2324, 1698, 5.6, "line")]},
        {"at": KID + 12.0, "film": "horse", "sound": 1.8, "from": 18.7, "follow": True, "cam": [(0, 0, 0, 1.8)]},
        {"at": KID + 12.7, "film": "horse", "sound": 1.8, "from": 19.65, "follow": True, "cam": [(0, 0, 0, 1.5)]},
        {"at": KID + 13.4, "film": "horse", "sound": 1.8, "from": 20.45, "follow": True, "cam": [(0, 0, 0, 1.25), (2.8, 0, 0, 1.0)]},
    ],
    "cards": [(0.0, 2.1, "hook", "……너로구나.", "granny"), (31.8, 34.8, "title", "Blacksmith Return")],
    "lines": [
        (2.4, 5.5, "granny", "그날 밤, 내 손에서\n빗을 가져간 게."),
        (9.9, 11.8, "reed", "……맞아요. 저도 그날\n여기 있었어요."),
        (11.9, 13.9, "reed", "이 집 저 집 물건,\n제가 들고 나갔어요."),
        (KID + 0.2, KID + 1.9, "kid", "번개! 번개\n거기 있어요?"),
        (KID + 2.2, KID + 3.9, "hero", "돌려줄 사람이\n쓴 거지."),
        (KID + 5.9, KID + 7.9, "kid", "왼쪽 귀가 없어!\n번개 맞아요!"),
        (KID + 8.1, KID + 9.9, "reed", "귀는 원래 없었다.\n나 아니야."),
        (KID + 10.1, KID + 11.9, "kid", "알아요.\n제가 물었어요."),
    ],
    "songs": [(BGM / "MemoriesOfStone.mp3", 0.35, 0.0, 14.4, 0.8, 0.05, 1.6), (BGM / "Amberlight.mp3", 109.7 - 4.8, KID - 4.8, 34.8 - KID + 4.8, 1.0, 1.0, 2.4)],      # 109.7초에 곡이 피어나며 막내가 뛰쳐나옵니다
}
