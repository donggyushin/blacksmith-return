"""다섯째 날 「눈보라의 고개」의 곰과의 싸움의 줄. blizzard_pass.py 가 맵 json 의 fights 에 넣습니다: DATA 의 "fights" 를 blizzard_pass_fight.fights(BEAR) 로 적습니다.

싸움터의 바위와 나무, 다시 하는 자리는 그 파일의 BEAR 에 있고, 싸움의 값은 game/scripts/combat/rules.gd 의 BEAR, BEAR_MOVES, ROMP 에만 있습니다.
규칙과, 장면의 곰과 자리를 주고받는 약속은 docs/north_road_day5_fight.md 에 있습니다.
"""

PLAY = ["wacky_witnes", -9.0, 9.0113]      # 기획자가 이 싸움에 넣자고 한 곡(2027-01-02). 바로 앞 장면(spring)이 이것을 먼저 틀어, 끊기지 않고 이어집니다(blizzard_pass_bear.py 도 이 줄을 읽음)


def fights(bear):
    """after: 그 장면이 끝나야 시작합니다. sheathed: 리드는 칼집째로 두드립니다. heat: 돌 틈에서 타던 대검을 뽑아 들고 시작하므로 다 달아올라 있습니다."""
    return [{"enemies": [["bear", *bear["home"]]], "after": "spring", "sheathed": True, "heat": 1.0, "retry": bear["retry"], "music": PLAY}]
