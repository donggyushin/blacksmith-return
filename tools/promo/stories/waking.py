"""「……이 소리.」 세 해 만에 울린 망치 소리에, 불 꺼진 마을이 하나씩 깨어납니다. 말은 게임의 것(village_night.py 의 fire 와 WAKE) 그대로이고, 해설은 한 줄만 더했습니다.
망치는 모두 곡의 박(1.2초)에 떨어집니다. 필름마다 1.2초의 곱에서 치므로, 컷의 at 은 1.2의 곱으로, from 은 거기서 LATE 를 뺀 것으로 적으면 저절로 맞습니다(컷이 바뀌고 LATE 뒤에 닿아야 소리의 첫머리가 잘리지 않음)."""
from pathlib import Path

from town import scene

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
B = 1.2                 # 한 박
FAR = {"glow": 0.55, "edge": 0.22, "warm": 0.0, "fade": 0.0, "lift": 0.2}        # 멀리서 본 밤의 마을은 휴대폰에서도 보이게 조금 밝힙니다
LATE = 0.1
FULL = 12 * B           # 곡이 가득 차는 때(곡의 67.8초). 온 마을에 불이 켜집니다
NIGHT = ["--map=village_night", "--from=hammer"]
OUT = {"baker": [2610, 1600, -0.2, 1], "kid": [2668, 1622, -0.3, 1], "merchant": [2860, 1640, -0.4, 1], "innkeeper": [3420, 1608, -0.6, 1], "herbalist": [3560, 1604, -0.6, 1], "priest": [3318, 1676, -0.6, 1], "elf": [3246, 1650, -0.6, 1],
       "villager_a": [2766, 1668, -0.2, 1], "villager_b": [3064, 1668, -0.5, 1], "granny": [3700, 1700, -0.8, 1]}


def beating(*more, lit=(), out=False):
    """망치질이 이어지는 밤. lit 은 벌써 불이 켜진 집, out 은 문밖에 나온 사람들."""
    return {"args": NIGHT, "tell": [[0.05, [{"put": OUT, "show": list(OUT)}] if out else [{"hide": ["elf", "priest"]}]]],
            "acts": [[0.08, f"hammering({B}, {B}, 1.25)"], [0.08, "stage.hooks.fill(['sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword'])"], [0.1, "world.daylight.turn('deep')"],
                     *[[0.1, f"world.homes.light('{one}', 1.0)"] for one in lit], *([[0.1, "world.homes.door('inn', true)"], [0.1, "world.homes.door('bakery', true)"]] if out else []), *more]}


def light(t, one):
    return [t, f"world.homes.light('{one}', 1.0, 0.35)"]


STORY = {
    "sec": 28 * B,
    "films": {
        "melt": {      # 되찾은 칼을 화덕에 넣습니다. 첫 망치 소리는 이 뒤에 울립니다
            "args": NIGHT, "size": (1080, 1440), "skip": 0.5, "sec": 6.0, "eye": [[0, 2780, 2480]],
            "tell": [[0.05, [{"hide": ["elf", "priest"]}, *scene("village_night", "fire", 20, 22, secs=[4.0])]]], "acts": [[0.05, "stage.hooks.fill(['sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword', 'sword'])"], [0.05, "world.daylight.turn('deep')"]],
        },
        "anvil": {**beating(), "size": (1080, 1440), "skip": 1.0, "sec": 9.8, "eye": [[0, 2720, 2480]], "show": ["shake"]},
        "mill": {**beating(light(2 * B, "mill")), "size": (720, 1280), "skip": 1.0, "sec": 4.2, "eye": [[0, 4400, 720]]},
        "inn": {**beating(light(2 * B, "inn")), "size": (720, 1280), "skip": 1.0, "sec": 5.4, "eye": [[0, 3480, 1290]]},
        "bakery": {**beating(light(1.5 * B, "bakery")), "size": (720, 1280), "skip": 1.0, "sec": 4.2, "eye": [[0, 2540, 1290]]},
        "all": {**beating(*[light(B + 0.6 * k, one) for k, one in enumerate(["west", "field", "south", "corner", "east", "hill"])], lit=("mill", "inn", "bakery")),
                "size": (1800, 3200), "skip": 1.0, "sec": 6.6, "eye": [[0, 2700, 1700], [B, 2700, 1700], [5 * B, 4700, 1700]]},
        "folk": {**beating(lit=("*",), out=True), "size": (1620, 1440), "skip": 1.0, "sec": 12.6, "eye": [[0, 3130, 1600]]},
        "end": {**beating(lit=("*",), out=True), "size": (1800, 3200), "skip": 1.0, "sec": 7.0, "eye": [[0, 3050, 1700]]},
    },
    "cuts": [
        {"at": 0.0, "film": "melt", "from": 0.7, "cam": [(0, 2690, 2500, 2.9), (3 * B, 2722, 2492, 3.2, "line")]},
        {"at": 3 * B, "film": "anvil", "from": 5 * B - LATE, "cam": [(0, 2700, 2590, 6.2), (2 * B, 2700, 2588, 6.6, "line")]},
        {"at": 5 * B, "film": "mill", "from": B - LATE, "mood": FAR, "cam": [(0, 4400, 720, 1.5), (2 * B, 4400, 700, 1.62, "line")]},
        {"at": 7 * B, "film": "inn", "from": B - LATE, "mood": FAR, "cam": [(0, 3480, 1290, 1.5), (3 * B, 3480, 1270, 1.66, "line")]},
        {"at": 10 * B, "film": "bakery", "from": B - LATE, "mood": FAR, "cam": [(0, 2540, 1290, 1.7), (2 * B, 2540, 1280, 1.82, "line")]},
        {"at": FULL, "film": "all", "from": B - LATE, "follow": True, "mood": FAR, "cam": [(0, 0, 0, 0.6)]},
        {"at": 16 * B, "film": "folk", "from": B - LATE, "mix": 0.3, "cam": [(0, 3480, 1570, 3.2), (4 * B, 3260, 1570, 3.2)]},
        {"at": 20 * B, "film": "folk", "from": 5 * B - LATE, "mix": 0.3, "cam": [(0, 2900, 1580, 3.2), (4 * B, 2660, 1560, 3.4)]},
        {"at": 24 * B, "film": "end", "from": B - LATE, "mix": 0.5, "mood": FAR, "cam": [(0, 3050, 1700, 0.66), (4 * B, 3050, 1700, 0.6, "line")]},
    ],
    "cards": [(0.0, 3.4, "hook", "열한 자루는 녹인다.\n이 마을엔 냄비가 더 급해.", "smith"), (25 * B, 28 * B, "title", "Blacksmith Return")],
    "lines": [
        (5 * B + 0.3, 7 * B - 0.1, "granny", "……이 소리."),
        (7 * B + 0.2, 8 * B + 0.5, "innkeeper", "들려요?"),
        (8 * B + 0.7, 10 * B - 0.1, "herbalist", "들려."),
        (10 * B + 0.2, 12 * B - 0.1, "kid", "엄마, 깡깡 소리 나!"),
        (16 * B + 0.8, 20 * B - 0.2, "", "세 해 동안 멈춰 있던\n망치 소리였습니다."),
    ],
    "songs": [(BGM / "HomeWasYou.mp3", 67.8 - FULL - LATE, 0.0, 28 * B, 1.0, 0.1, 2.4)],
}
