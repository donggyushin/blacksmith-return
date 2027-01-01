"""첫눈 언덕(first_snow)의 작별과, 그 밤의 불빛 하나입니다(대본의 10번 "갈림길"과 12번 "혼자 켜진 불빛"). first_snow_story.py 가 불러 표에 넣습니다.

대본은 기획자가 보고 좋다고 한 것이라 글자 그대로 둡니다(2027-01-01). 표로 적을 수 없는 일("part ...")은 game/scripts/world/parting.gd 에 있습니다.
"""

FAREWELL = [
    {"id": "fork", "open": True, "after": "tree", "start": [4930, 1746], "talk": []},
    {"id": "edge", "in": [5040, 1000, 5900, 1420], "after": "fork", "start": [5300, 1740], "talk": []},
]
BEACON = [{"id": "beacon", "open": True, "after": "bowls", "start": [1760, 800], "talk": [{"dark": [1, 0], "hour": ["starry", 0], "wait": 0.5}]}]
STATES = []
BOUNDS = []
NUDGES = []
