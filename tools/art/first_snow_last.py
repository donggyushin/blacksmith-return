"""첫눈 언덕(first_snow)의 마지막 한 판이 끝난 뒤, 큰 나무 밑에서 일어나는 일입니다(대본의 9번 "나무가요"). first_snow_story.py 가 불러 표에 넣습니다.

어떻게 싸웠든 리드와 토비가 눈사람이 되어 모루와 에일라만 남습니다. 둘이 놓은 가장 큰 눈뭉치가 공중에서 부딪혀 터지고, 그 소리에 나무가 이고 있던 눈이 통째로 무너져 넷을 파묻습니다.
눈더미 위로 머리 넷이 나오고, 줄곧 그 자리에 높게 솟아 있던 눈더미에서 이정표가 드러납니다. 표로 적을 수 없는 일("last ...")은 game/scripts/world/last_throw.gd 와 avalanche.gd 에 있습니다.
"""

TREE = [4650, 1330]                                    # first_snow.py 의 GIANT 와 같은 자리. 눈더미와 이정표는 여기서 잰 자리에 놓입니다(avalanche.gd)
FACE = {"hero": [4416, 1694, 1, 0], "elf": [4948, 1694, -1, 0]}
SNOWMEN = {"priest": [4214, 1806, 1, -0.3], "reed": [5136, 1806, -1, -0.3]}      # 눈사람이 된 둘은 양옆에서 지켜봅니다
HEADS = [4400, 1524, 1.5]                              # 머리 넷이 다 보이고, 왼쪽에 선 초상화에 가리지 않으며, 이정표는 오른쪽 화면 밖에 있습니다
POST = [4990, 1510, 1.5]
OUT = {"hero": [4930, 1746, 0.6, -1], "elf": [5052, 1776, -1, -0.1], "reed": [4806, 1726, 1, -0.5], "priest": [5190, 1706, -1, -0.6]}      # 이정표 앞에 둥글게

LAST = [
    {"do": "last face", "go": {who: [*spot, 330] for who, spot in FACE.items()}, "stride": 1.0, "view": [4680, 1600, 0.84, 1.5], "soften": -12, "still": True},
    {"put": SNOWMEN, "view": [4452, 1604, 1.5, 0], "wait": 0.35, "firm": True},      # 둘을 가까이 비추는 사이에 눈사람들을 양옆에 놓습니다
    ["hero", "안 봐드릴 거예요!", "", "elf"],
    {"view": [4912, 1604, 1.5, 0], "wait": 0.35, "firm": True},
    ["elf", "저도요.", "", "hero"],
    {"do": "last throw", "view": [4680, 1566, 0.86, 1.1]},      # 플레이어가 가장 큰 눈뭉치를 뭉칩니다. 놓는 순간 에일라도 놓습니다
    {"do": "last creak", "wait": 1.5, "firm": True},   # 조용하다가, 머리 위에서 우지끈
    ["priest", "……방금, 무슨 소립니까?", {"view": [4290, 1700, 1.4, 0.5], "wait": 0.3}, [0.5, -1]],
    {"face": {"hero": [0, -1], "elf": [0, -1], "reed": [0, -1], "priest": [0, -1]}, "view": [4680, 1566, 0.86, 0.5], "wait": 0.7, "firm": True},      # 넷이 위를 봅니다
    {"view": [4650, 880, 0.78, 1.3], "wait": 1.4, "firm": True},
    {"do": "last creak", "wait": 0.9, "firm": True},
    {"view": [4670, 1400, 0.78, 0.9], "do": "last fall"},      # 와르르르르. 온통 하얗습니다
    {"do": "last bury", "face": {"hero": [0, 1], "elf": [0, 1], "reed": [0, 1], "priest": [0, 1]}, "view": [*HEADS, 0], "wait": 1.1, "firm": True},
    {"do": "last clear", "wait": 1.9, "firm": True},
    {"do": "last pop priest", "wait": 0.55, "firm": True},
    {"do": "last pop hero", "wait": 0.38, "firm": True},
    {"do": "last pop elf", "wait": 0.95, "firm": True},
    {"do": "last pop reed", "wait": 1.0, "firm": True},
    ["reed", "……누가 이겼어?", "", [0, 1]],
    {"view": [4560, 820, 1.0, 1.0], "wait": 1.7, "firm": True},      # 눈을 다 쏟은 나무는 온통 초록입니다
    {"view": [*HEADS, 0.8], "wait": 0.8, "firm": True},
    ["priest", "나무가요.", "", [0, 1]],
    {"do": "last laugh", "music": ["village_fete", -12.0, 0.0, 0.5], "soften": [0, True], "face": {"elf": [0, 1], "hero": [0.6, 1], "priest": [1, 0.4], "reed": [-1, 0.4]}, "wait": 3.2, "firm": True},      # 에일라가 소리 내어 웃고, 넷이 한참 웃습니다
    ["hero", "비겼으니까, 그럼 한 판만…….", {"do": "last hush", "words": {"한 판만": {"soften": -30}}}, [1, 0.2]],
    {"face": {"reed": [1, 0], "elf": [1, 0], "priest": [1, 0]}, "view": [*POST, 1.9], "wait": 2.4, "firm": True},      # 쏟아진 눈 사이로 돌 이정표가 서 있습니다
    ["priest", "……이정표입니다.", "", [1, 0]],
    ["reed", "여태 이 뒤에 숨어 있었네.", "", [1, 0]],
    {"music": "map", "view": [4700, 660, 0.9, 2.4], "wait": 2.5, "firm": True},
    {"put": OUT, "do": "last out", "wait": 0.3, "firm": True},
    {"do": "last shine", "soften": 0, "wait": 0.9, "firm": True},      # 구름이 갈라지고 낮은 햇살이 듭니다. 우듬지부터 환해져 빈터로 내려옵니다
    {"view": [4960, 1560, 0.84, 2.8], "wait": 5.8, "firm": True},      # 온 빈터가 반짝입니다. 모두 이정표를 보는데, 에일라는 모루를 봅니다
]
SCENE = {"id": "tree", "open": True, "after": ["more1", "three"], "start": [4416, 1740], "sides": {"reed": "left", "priest": "left"}, "talk": LAST}
STATES = [{"hour": ["honey"], "after": "tree"}]
