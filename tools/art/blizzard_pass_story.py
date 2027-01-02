"""눈보라의 고개(blizzard_pass)의 이야기: 북쪽 길의 다섯째 날입니다. 땅의 표는 blizzard_pass.py 이고 이 파일을 불러 맵 json 에 넣습니다.

말이나 자리만 고쳤으면 `blizzard_pass.py x --tell game/assets/map` 으로 1초 만에 끝납니다.
표를 쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있고, 표로 적을 수 없는 일(숨 쉬는 눈보라, 날아가는 담요)은 game/scripts/world/blizzard_pass.gd 에 있습니다.
대본은 그림 폴더의 round-2026-12-29-north/SCRIPT_day5.md 이고, 말은 글자를 바꾸지 않습니다. "지음" 은 대본에 없어 여기서 지은 말입니다.
"""
NAME = "blizzard_pass"

TOWN = {
    "chapter": NAME,
    "folk": [{"id": "reed", "party": True}, {"id": "priest", "party": True}],
    "scenes": [],
    "bounds": [{"in": [0, 0, 7200, 5800], "say": [["priest", "그쪽은 눈싸움하던 언덕입니다."]]}],      # 들어온 쪽(남쪽 끝). 지음
    "nudges": [],
}
