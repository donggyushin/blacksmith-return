"""눈보라의 고개(blizzard_pass)의 이야기: 북쪽 길의 다섯째 날입니다. 땅의 표는 blizzard_pass.py 이고 이 파일을 불러 맵 json 에 넣습니다.

말이나 자리만 고쳤으면 `blizzard_pass.py x --tell game/assets/map` 으로 1초 만에 끝납니다.
표를 쓰는 방법은 game/scripts/world/town.gd 의 맨 위에 있고, 표로 적을 수 없는 일(숨 쉬는 눈보라, 날아가는 담요)은 game/scripts/world/blizzard_pass.gd 에 있습니다. do 에 적은 글이 그 일의 이름입니다.
곰이 나오는 장면(whale 부터 turn 까지)은 blizzard_pass_bear.py 에 있고, 여기서 이어 붙입니다.
대본은 그림 폴더의 round-2026-12-29-north/SCRIPT_day5.md 이고, 말은 글자를 바꾸지 않습니다. "지음" 은 대본에 없어 여기서 지은 말입니다.
"""
import blizzard_pass_bear as bear

NAME = "blizzard_pass"

# 1. 하얀 벽. 모루와 리드가 벽 앞에 서고, 토비가 뒤에서 머릿수를 셉니다. 넷째 손가락은 어제 떠난 에일라의 것이라 갈 데가 없습니다
GATE = [6290, 5306]
WALL = [
    {"go": {"hero": [*GATE, 0, -1], "reed": [GATE[0] - 92, GATE[1] + 10, 0, -1], "priest": [GATE[0] + 34, GATE[1] + 98, 0, -1, 190]}, "view": [GATE[0], GATE[1] - 96, 1.0, 1.3], "still": True, "wait": 0.5},
    ["priest", "잃어버리면 큰일이니, 제가 세겠습니다. 하나, 둘, 셋…….", {"words": {"하나": {"do": "count 1"}, "둘": {"do": "count 2"}, "셋": {"do": "count 3"}}}, [0, -1]],
    {"do": "count 4", "wait": 0.9, "firm": True},
    {"face": {"hero": "priest", "reed": "priest"}, "wait": 0.8, "firm": True},
    ["priest", "……아. 셋이 맞지요.", {"motion": {"priest": ""}}],
    ["reed", "맞아. 딱 붙어."],
]

# 2. 숨을 쉬는 눈보라. 조작을 멈추지 않습니다. 첫 들숨은 마지막 말까지 이어집니다
BREATH = [
    ["reed", "바위 뒤로!", "gust"],
    ["hero", "어? 이번엔 잡아당기는데?", "inhale"],
    ["priest", "꼭, 눈보라가 숨을 쉬는 것 같습니다."],
    ["reed", "잘됐네. 들이쉴 때 뛰자.", "go"],
]

# 3. 여분 담요. 둘째 바위(지나쳤으면 그다음에 숨은 바위)의 뒤입니다. 자리는 바위에 맞춰 blizzard_pass.gd 의 _huddle 이 정합니다
SNEEZE = [
    {"do": "huddle"},
    {"do": "sniff", "bubble": ["hero", "에, 에……."], "wait": 0.85, "firm": True},      # 재채기의 소리말은 지음
    {"do": "achoo", "bubble": ["hero", "에취!"], "wait": 0.9},
    ["priest", "이럴 줄 알고 챙겼습니다. 여분 담요!", "fold"],
    {"do": "spread"},
    ["priest", "제 여분 담요가!"],
    ["hero", "저쪽이에요! 쫓아가요!", "chase", [-1, -0.25]],
]

# 바위가 하나도 없는 비탈. 조작을 멈추지 않습니다
OPEN = [
    ["hero", "숨을 데가 없어!"],
    ["priest", "모루 님! 제 짐 뒤로요! 이 짐은 눈보라도 막습니다!", "offer"],
]
SLIP = [
    ["reed", "밀리는데?"],
    ["priest", "안 밀립니다!", "steady"],
]

SCENES = [
    {"id": "wall", "in": [5990, 5130, 6620, 5390], "talk": WALL},
    {"id": "breath", "after": "wall", "cue": "out", "how": "bubble", "whole": True, "start": [6290, 5240], "talk": BREATH},
    {"id": "sneeze", "after": "breath", "cue": "sneeze", "start": [6560, 4640], "talk": SNEEZE},
    {"id": "open", "after": "sneeze", "cue": "bare", "how": "bubble", "brief": True, "start": [4290, 3760], "talk": OPEN},
    {"id": "slip", "after": "open", "cue": "slip", "how": "bubble", "talk": SLIP},
    {"id": "slip_more", "after": "slip", "cue": "slip", "how": "bubble", "talk": [["priest", "……조금만 밀립니다!"]]},
    # 임시: 여기만 봄(warm)이 생길 때까지는 언덕 밑에서 끝납니다
    {"id": "soon", "after": "sneeze", "cue": "there", "talk": [{"view": [2070, 2540, 0.9, 1.6], "wait": 2.2}], "to": "", "unmade": "(이 다음은 아직 만드는 중입니다)"},
]

NUDGES = [      # 모두 지음
    {"until": "wall", "wait": 16, "say": [["reed", "저기, 하얗게 서 있는 데. 저 속으로 가야 해."]]},
    {"after": "wall", "until": "breath", "wait": 14, "say": [["reed", "들어가자. 바위가 보일 거야."]]},
    {"after": "breath", "until": "sneeze", "wait": 14, "say": [["reed", "내쉴 때는 바위 뒤로. 들이쉴 때 뛰어."]]},
    {"after": "sneeze", "until": "soon", "wait": 20, "say": [["priest", "빨간 게 보입니다! 제 담요예요!"]]},
]

TOWN = {
    "chapter": NAME,
    "clears": ["hill", "pass_drift"],      # 곰의 장면이 치우는 물건입니다. 시험이 그 자리에 서는 사람을 나무라지 않습니다
    "folk": [{"id": "reed", "party": True}, {"id": "priest", "party": True}],
    "scenes": SCENES + bear.SCENES,
    "states": bear.STATES,
    "bounds": [{"in": [0, 0, 7200, 5800], "say": [["priest", "그쪽은 눈싸움하던 언덕입니다."]]}],      # 들어온 쪽(남쪽 끝). 지음
    "nudges": NUDGES,
}
