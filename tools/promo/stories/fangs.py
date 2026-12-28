"""「네 등을 지키기를」 아침에는 서로 칼을 겨눈 오크들과, 해 질 녘에 인사를 나누고 헤어지기까지의 하루입니다.
말은 게임의 것(ferry.py 의 clash 와 feast, ferry_camp.py 의 farewell) 그대로이고, 위쪽의 금빛 글(note)만 영상에서 덧붙인 것입니다.
배에 탄 셋은 퍼즐의 답이 아닌 차림입니다(답을 보이지 않으려고)."""
from pathlib import Path

ART = Path.home() / "Documents/blacksmith-return-art"
BGM = ART / "round-2026-12-29-story-bgm/original"
FOLK = ["reed", "elf", "priest", "boss", "axe", "club", "runt"]
CLIFF = {"runt": (5330, 754), "axe": (5432, 742), "boss": (5556, 792), "club": (5652, 726)}
BELOW = {"priest": (5312, 1298), "reed": (5462, 1244), "elf": (5644, 1242)}
AWAY = {"axe": [(5352, 610), (5338, 330)], "boss": [(5410, 700), (5348, 590), (5348, 330)], "club": [(5560, 712), (5400, 690), (5350, 570), (5350, 330)], "runt": [(5336, 640), (5336, 330)]}
OATH = 3.0          # 절벽 장면에서 쓰기 시작하는 때


def spots(row):
    return "[" + ", ".join(f"Vector2({x}, {y})" for x, y in row) + "]"


STORY = {
    "sec": 34.0,
    "films": {
        "clash": {
            "args": ["--map=ferry", "--orcs"], "size": (1080, 1440), "skip": 1.0, "sec": 13.6,
            "eye": [[0, 1230, 1440]], "show": ["shake"],
            "acts": [[0.2, "stand_off(4, ['line'])"], [9.1, "hide(folk.runt)"]], "press": [5.0, 5.3],
        },
        "boat": {
            "args": ["--map=ferry", "--trip=0"], "size": (1080, 1440), "skip": 4.6, "sec": 9.0,
            "eye": [[0.6, 1986, 1560], [11.6, 4636, 1560]],
            "acts": [[0.4, "put(world, 'over', true)"], [0.45, "embark(['elf', 'priest', 'boss'])"], [0.5, "put(folk.priest, 'scared', true)"], [0.6, "ferry.boat.sail(Vector2(4636, 1602), 11.0)"]],
        },
        "stew": {
            "args": ["--map=ferry", "--camp=stew"], "size": (1080, 1440), "skip": 1.6, "sec": 6.2,
            "eye": [[0, 5290, 1480]],
            "acts": [[0.3, "freeze_story()"], [0.32, "put(camp, '_sun', -1.0)"], [0.34, "camp._shine(Color('ffcf9c'), 0.35, 0.0)"], [0.36, "camp._burn(1.0)"],
                     [0.4, "folk.boss.dress('orc_boss_bare')"], [0.4, "put(ferry._pot, 'visible', true)"], [0.4, "folk.runt.put(Vector2(5560, 1530))"], [0.42, "put(ferry.pet, 'visible', false)"]]
            + [[0.5, f"put(folk.{one}, 'held', 'bowl')"] for one in FOLK]
            + [[0.5, f"folk.{one}.look_at_spot(Vector2(5290, 1560))"] for one in FOLK]
            + [[1.0, "put(folk.runt, 'glee', 1.0)"], [2.4, "put(folk.boss, 'glee', 0.5)"], [2.6, "put(folk.axe, 'glee', 0.6)"], [2.7, "put(folk.club, 'glee', 0.6)"]],
        },
        "oath": {
            "args": ["--map=ferry", "--camp=stew"], "size": (1080, 1920), "skip": OATH - 0.6, "sec": OATH + 17.4,
            "eye": [[0, 5490, 1010]],
            "acts": [[0.3, "freeze_story()"], [0.32, "camp._send_off()"], [0.4, "sink(0.8)"], [0.4, "camp._last_light(1.25, 0.1)"], [0.42, "put(hero, 'visible', true)"], [0.42, "stand(hero, Vector2(5560, 1206), Vector2(0, -1))"]]
            + [[0.45, f"stand(folk.{k}, Vector2({x}, {y}), Vector2(0, 1))"] for k, (x, y) in CLIFF.items()]
            + [[0.45, f"stand(folk.{k}, Vector2({x}, {y}), Vector2(0, -1))"] for k, (x, y) in BELOW.items()]
            # 주먹을 가슴에 얹고 올리는 인사(salute). 대장이 먼저이고 셋이 뒤따릅니다
            + [[OATH + 0.9, "put(folk.boss, 'motion', 'salute')"], [OATH + 0.9, "play('chief_land', -13.0)"], [OATH + 1.02, "put(folk.axe, 'motion', 'salute')"], [OATH + 1.02, "play('chief_land', -15.0)"],
               [OATH + 1.14, "put(folk.club, 'motion', 'salute')"], [OATH + 1.14, "play('chief_land', -15.0)"], [OATH + 1.26, "put(folk.runt, 'motion', 'salute')"]]
            # 등을 보이고 북쪽의 어스름으로 걸어갑니다
            + [[OATH + 6.7, f"put(folk.{k}, 'motion', '')"] for k in CLIFF] + [[OATH + 6.7, "put(camp, '_leaving', true)"], [OATH + 6.7, "sink(1.0, 9.0)"], [OATH + 6.7, "camp._last_light(0.7, 5.0)"]]
            + [[OATH + 7.0 + d, f"tread(folk.{k}, {spots(AWAY[k])}, 112.0)"] for k, d in (("axe", 0.0), ("boss", 0.6), ("runt", 1.2), ("club", 1.7))]
            + [[OATH + 11.4, "put(folk.priest, 'motion', 'wave')"], [OATH + 12.6, "folk.elf.look_at_spot(folk.priest.position)"]],
        },
    },
    "cuts": [
        {"at": 0.0, "film": "clash", "from": 2.45, "mood": "day", "cam": [(0, 1190, 1440, 1.5), (0.95, 1196, 1436, 1.54, "line"), (1.12, 1216, 1430, 2.5, "out"), (3.2, 1216, 1426, 2.62, "line")]},
        {"at": 3.2, "film": "clash", "from": 5.8, "mood": "day", "cam": [(0, 1560, 1400, 4.6), (3.4, 1556, 1394, 4.9, "line")]},
        {"at": 6.6, "film": "clash", "from": 9.2, "mood": "day", "cam": [(0, 1062, 1390, 3.4), (2.3, 1062, 1384, 3.55, "line")]},
        {"at": 8.9, "film": "clash", "from": 11.1, "mood": "day", "cam": [(0, 1086, 1352, 4.8), (2.2, 1088, 1348, 5.0, "line")]},
        {"at": 11.0, "film": "boat", "from": 4.8, "mood": "day", "mix": 0.4, "follow": True, "cam": [(0.0, 0, 0, 1.66), (3.7, 0, -10, 1.74, "line")]},
        {"at": 14.3, "film": "stew", "from": 1.8, "mood": "dusk", "mix": 0.4, "cam": [(0, 5290, 1460, 2.0), (3.6, 5290, 1440, 2.3, "line")]},
        {"at": 17.6, "film": "oath", "from": OATH - 0.4, "mood": "dusk", "mix": 0.5, "cam": [(0, 5490, 1096, 1.60), (1.3, 5490, 1096, 1.60), (6.6, 5490, 1076, 1.70, "line")]},
        {"at": 24.0, "film": "oath", "from": OATH + 6.4, "mood": "dusk", "cam": [(0, 5450, 1060, 1.72), (4.6, 5430, 1050, 1.72, "line")]},
        {"at": 28.4, "film": "oath", "from": OATH + 11.0, "mood": "dusk", "cam": [(0, 5440, 1120, 1.8), (5.6, 5430, 1080, 1.6, "line")], "dim": [(0, 0.0), (1.6, 0.0), (4.2, 0.30)]},
    ],
    "cards": [
        (0.0, 3.1, "note", "아침에는 서로 칼을 겨눴고,"), (1.1, 3.1, "hook", "잠깐만!", "reed"), (11.2, 14.4, "note", "낮에는 한배를 탔고,"), (14.7, 17.6, "note", "저녁에는 한 솥의 국을 먹었다."),
        (18.9, 22.2, "hook", "그라쿰의 어금니가\n네 등을 지키기를!", "boss"), (29.9, 34.0, "title", "Blacksmith Return"),
    ],
    "lines": [
        (3.4, 6.5, "elf", "왜 저희는 같은 편이고,\n오크는 적이 되는 거죠?"),
        (6.8, 8.8, "boss", "……좋다. 배, 같이 탄다."),
        (9.0, 10.9, "boss", "그래도 등은 안 보인다."),
        (15.2, 17.6, "boss", "……인간, 맛없다.\n국, 맛있다!"),
        (22.3, 23.9, "orcs", "등을 지키기를!"),
        (24.6, 28.2, "reed", "등을 보이고 가네. 아까는\n죽어도 안 보인다더니."),
    ],
    "songs": [(BGM / "Amberlight.mp3", 14.6, 3.2, 30.8, 0.95, 0.3, 2.2)],
}
