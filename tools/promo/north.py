"""북쪽 길의 첫날(들꽃 고개)을 찍은 장면들입니다. 여러 편이 같은 장면을 나눠 쓰므로 여기에 한 번만 적습니다(표가 같으면 한 번만 찍음).

    from north import FILMS
    "films": {"night": FILMS["night"]}

낮의 네 장면(꽃, 꿀, 칼 뽑기, 이긴 뒤)은 게임의 연출(scripts/world/unsheathe.gd)이 그대로 연기하고, 걷는 길과 저녁과 밤과 아침은 맵 json 의 표에서 꺼내 옵니다(town.py).
"""
from pathlib import Path

from town import scene

DRAWN = Path.home() / "Documents/blacksmith-return-art/round-2026-12-30-shorts-north/codex"     # codex 가 그린 그림
PASS = ["--map=flower_pass", "--both"]
QUIET = [0.6, "Sound.stop_loop(0.1, 'birds')"]      # 괴물의 발자국 앞에서는 새가 울지 않습니다


def before(beat, x, y, way="Vector2(1, 0)"):
    return [0.05, f"before('{beat}', Vector2({x}, {y}), {way})"]


EVENING = scene("flower_pass", "arrive", 14, 15)      # 천막과 냄비와 모닥불이 놓인 저녁
NIGHT = scene("flower_pass", "night", 1, 2)           # 밤의 자리
CLEAR = [0.02, "clear_foes()"]        # 싸움이 남아 있으면 주인공이 표대로 걷지 않습니다
HILL = {"hero": [972, 4452, -1, -0.1], "elf": [1048, 4428, -1, -0.1], "reed": [1140, 4470, -1, -0.1], "priest": [1222, 4448, -1, -0.1]}      # 마을이 내려다보이는 언덕의 벼랑 끝
FILMS = {
    # 예전에 호수였던 들꽃 분지. 걷다가 멈춰 섬
    "basin": {
        "args": PASS, "size": (1080, 1440), "skip": 0.6, "sec": 13.0, "eye": [[0, 2430, 4960]], "acts": [CLEAR],
        "tell": [[0.05, [
            {"put": {"elf": [2520, 5136, -1, -0.3], "hero": [2612, 5168, -1, -0.3], "priest": [2690, 5226, -1, -0.5], "reed": [2660, 5322, -0.4, -1]}, "wait": 0.7},
            {"go": {"elf": [2322, 5078, -1, -0.3, 120], "hero": [2412, 5116, -1, -0.3, 120], "priest": [2512, 5136, -1, -0.3, 120], "reed": [2596, 5190, -1, -0.3, 120]}, "wait": 0.4},
            ["elf", "여기는 예전에 호수였어요.", "", [-1, -0.5], 2.6], ["hero", "예전이면 언제요?", "", "elf", 1.9],
            ["elf", "음…… 토비 님의 할아버지의 할아버지가 아기였을 때요.", "", "priest", 5.0]]]],
    },
    # 들꽃 초원의 외딴 큰 나무 밑
    "lone": {
        "args": PASS, "size": (1080, 1440), "skip": 0.6, "sec": 10.0, "eye": [[0, 3530, 3830]], "acts": [CLEAR, [0.03, "world.drama._lay_nest(true)"]],
        "tell": [[0.05, [
            {"put": {"hero": [3420, 4128, 1, 0], "elf": [3510, 4112, 1, 0], "priest": [3330, 4140, 1, 0], "reed": [3240, 4122, 1, 0]}, "wait": 0.5},
            {"go": {"hero": [3590, 4132, 1, 0, 120], "elf": [3682, 4106, 1, 0, 120], "priest": [3500, 4122, 1, 0, 120], "reed": [3410, 4138, 1, 0, 120]}, "wait": 0.6},
            ["priest", "……에일라 님은 대체 몇 살이세요?", "", "elf", 2.6], ["elf", "세다가 그만뒀어요.", "", "priest", 4.0]]]],
    },
    # 마을이 내려다보이는 언덕
    "hill": {
        "args": PASS, "size": (1400, 1240), "skip": 0.6, "sec": 20.0, "eye": [[0, 1150, 4400]], "acts": [CLEAR],
        "tell": [[0.05, [{"put": HILL, "wait": 1.0}, ["hero", "저기 봐요. 마을이 손바닥만 해요.", "", [-1, 0.1], 3.4], ["elf", "망치 소리는 여기까지 와요.", "", [-1, 0.1], 5.0], ["hero", "……진짜네요.", "", [-1, 0.1], 4.0],
                         {"go": {"elf": [1452, 4300, 0.4, -1, 130], "reed": [1420, 4390, 0.4, -1, 130], "priest": [1500, 4190, 0.4, -1, 130]}, "wait": 3.0, "firm": True}, {"go": {"hero": [1420, 4440, 0.6, -1, 170]}, "wait": 4.0, "firm": True}]]],
    },
    # 꽃인 척하던 왕말벌
    "flower": {
        "args": PASS, "size": (1080, 1440), "skip": 1.0, "sec": 13.0, "eye": [[0, 3110, 3930]],
        "acts": [before("flower", 2760, 4120)], "walk": [[0.0, 2760, 4120], [0.7, 2760, 4120], [1.9, 2965, 4114, "line"]],
    },
    # 벌집이 떨어지고 꿀을 얻음
    "honey": {
        "args": PASS, "size": (1080, 1440), "skip": 1.0, "sec": 26.0, "eye": [[0, 3760, 3860]],
        "acts": [before("honey", 3420, 4120)], "read": [2.6, 4.8, 2.2, 2.2, 2.0, 1.6, 1.6],
    },
    # 발자국 → 걸어오는 나무 → 괴물 → 토비가 막아섬 → 리드가 칼을 뽑음
    "draw": {
        "args": PASS, "size": (1400, 1440), "skip": 1.6, "sec": 55.0,
        "eye": [[0, 3560, 2165], [10.15, 2420, 2640, "cut"], [12.80, 3560, 2165, "cut"], [16.80, 2810, 2605, "cut"], [19.76, 3300, 2080, "cut"]],
        "acts": [before("draw", 4260, 2322, "Vector2(-1, 0)"), QUIET, [50.8, "look(hero, Vector2(3010, 2130))"], [50.85, "hero.press('attack')"], [51.55, "hero.press('attack')"], [52.25, "hero.press('attack')"], [53.0, "hero.press('attack')"]],
        "walk": [[0.0, 4260, 2322], [0.6, 4260, 2322], [2.4, 3900, 2310, "line"], [50.0, 3900, 2310], [50.05, 3110, 2230]],
    },
    # 이긴 뒤. 리드가 이 나간 칼을 들여다봄
    "won": {
        "args": PASS, "size": (1080, 1440), "skip": 1.0, "sec": 20.0, "eye": [[0, 3290, 2150]],
        "acts": [before("won", 3300, 2290, "Vector2(-1, 0)"), QUIET], "read": [2.0, 2.0, 3.0, 3.0],
    },
    # 저녁을 기다리는 동안의 토비와 꿀단지
    "pot": {
        "args": PASS + ["--from=arrive"], "size": (1080, 1440), "skip": 0.6, "sec": 17.0, "eye": [[0, 5110, 1440]],
        "tell": [[0.05, [*EVENING, {"put": {"hero": [5082, 1580, 1, -0.5]}, "wait": 1.2}, *scene("flower_pass", "priest", 0, None, secs=[2.4, 2.2, 1.9, 1.9]), ["priest", "……한 방울이, 생각보다 크더라고요.", "", "", 3.4]]]],
    },
    # 고갯마루를 걸으며. 토비의 짐
    "pack": {
        "args": PASS, "size": (1080, 1440), "skip": 0.6, "sec": 17.0, "eye": [[0, 3060, 860]], "acts": [CLEAR, QUIET],
        "tell": [[0.05, [
            {"put": {"reed": [2850, 1052, 1, -0.3], "elf": [2960, 1010, 1, -0.3], "hero": [2752, 1078, 1, -0.3], "priest": [2600, 1112, 1, -0.3]}, "wait": 0.4},
            {"go": {"elf": [3330, 912, 1, -0.2, 70], "hero": [3150, 966, 1, -0.3, 70], "reed": [3230, 940, 1, -0.3, 70], "priest": [2960, 1022, 1, -0.3, 62]}, "wait": 0.6},
            ["priest", "저…… 조금만, 천천히요…….", "", "reed", 2.4], ["reed", "그 안에 대체 뭐가 들었어.", "", "priest", 2.4], ["priest", "냄비랑, 담요랑, 여분 담요랑, 우산 둘이요.", "", "reed", 3.4],
            ["reed", "우산은 왜 둘이야.", "", "priest", 2.0], ["priest", "하나는…… 혹시 몰라서요.", "", "reed", 3.6]]]],
    },
    # 해 질 녘에 샘가에 닿음. 토비가 주저앉음 → 고목 → 저녁을 하겠다고 벌떡 일어남
    "arrive": {
        "args": PASS + ["--from=arrive"], "size": (1080, 1440), "skip": 0.6, "sec": 26.0, "eye": [[0, 5030, 1240]],
        "tell": [[0.05, [{"put": {"hero": [5010, 1480, 1, -0.4], "reed": [5190, 1500, -1, -0.2], "elf": [5120, 1370, -1, 0.2], "priest": [4880, 1470, 1, 0.5]}, "wait": 0.9},
                         *scene("flower_pass", "arrive", 1, 10, secs=[2.4, 2.6, 2.4, 3.0, 3.4, 0.1, 0.1, 3.0, 2.4])]]],
    },
    # 밥을 먹음
    "supper": {
        "args": PASS + ["--from=supper"], "size": (1080, 1440), "skip": 0.6, "sec": 18.0, "eye": [[0, 5085, 1400]],
        "tell": [[0.05, [*EVENING, *scene("flower_pass", "supper", 3, 4), {"wait": 1.2, "firm": True}, *scene("flower_pass", "supper", 5, 11, secs=[2.4, 3.2, 2.2, 2.8, 2.8])]]],
    },
    # 밤. 칼을 가는 모루와 불을 보는 리드
    "night": {
        "args": PASS + ["--from=night"], "size": (1080, 1440), "skip": 0.6, "sec": 67.0, "eye": [[0, 5080, 1380]],
        "tell": [[0.05, [*NIGHT, {"do": "hone"}, {"wait": 1.6, "firm": True},
                         *scene("flower_pass", "night", 6, 30, secs=[4.4, 2.2, 2.6, 4.0, 2.2, 5.4, 3.6, 3.2, 1.6, 3.0, 4.2, 3.4, 2.4])]]],
    },
    # 훌쩍이는 천막 → 별하늘
    "stars": {
        "args": PASS + ["--from=night"], "size": (1400, 1440), "skip": 0.6, "sec": 27.6, "eye": [[0, 4950, 1366], [16.6, 4950, 1366], [23.6, 4700, 900]],
        "tell": [[0.05, [*NIGHT, {"motion": {"hero": "sit"}, "wait": 0.8, "firm": True}, *scene("flower_pass", "night", 30, None, secs=[1.6, 4.4, 3.4])]]],
    },
    # 이튿날 아침
    "morning": {
        "args": PASS + ["--from=morning"], "size": (1080, 1440), "skip": 0.6, "sec": 18.0, "eye": [[0, 5130, 1420]],
        "tell": [[0.05, [*scene("flower_pass", "morning", 0, 1), {"hour": ["morning", 0], "wait": 1.0}, *scene("flower_pass", "morning", 3, 6, secs=[2.4, 3.4, 4.0]),
                         {"go": {"hero": [5420, 1290, 1, -1, 190], "reed": [5500, 1220, 1, -1, 190], "elf": [5360, 1340, 1, -1, 190], "priest": [5300, 1400, 1, -1, 190]}, "wait": 5.0}]]],
    },
    # 마을을 떠나는 아침. 숫돌과 귓속말
    "last": {
        "args": ["--map=village_morning", "--from=last", "--both"], "size": (1080, 1440), "skip": 0.6, "sec": 24.0, "eye": [[0, 2740, 2540]],
        "tell": [[0.05, [{"motion": {"smith": ""}, "put": {"hero": [2826, 2636, -1, -0.2]}, "wait": 0.9}, *scene("village_morning", "last", 2, 12, secs=[2.0, 2.2, 2.4, 3.4, 2.2, 3.0])]]],
    },
    # 다시 망치를 드는 대장장이
    "anvil": {
        "args": ["--map=village_morning", "--from=last", "--both"], "size": (1080, 1440), "skip": 0.6, "sec": 14.0, "eye": [[0, 2700, 2540]],
        "tell": [[0.05, [{"put": {"hero": [2826, 2636, -1, -0.2]}, "wait": 0.6}, {"face": {"smith": [-1, 0]}, "motion": {"smith": "work"}, "wait": 3.0, "firm": True},
                         {"go": {"hero": [3060, 2700, 1, 0.2, 170], "reed": [3140, 2680, 1, 0.2, 170]}, "wait": 9.0, "firm": True}]]],
    },
}
