"""붉은 안개 숲(red_forest)의 싸움입니다. 땅의 표는 red_forest.py 이고 이 파일을 불러 맵 json 에 넣습니다. 싸울 자리는 그 파일의 LATER 에 있습니다.
싸움만 고쳤으면 `red_forest.py x y --tell game/assets/map` 으로 1초 만에 끝납니다.

1. 첫 빈터의 늑대 넷(하나는 늙은 우두머리). 안개 속의 눈, 몰려나오는 물결, 끌려가는 동료를 배우는 싸움입니다.
mist 는 싸우는 동안의 짙기이고, 주인공이 mist_in(왼쪽, 위, 너비, 높이)에 들어서면 싸움이 시작되기 전부터 그만큼 짙어집니다(world/mist.gd). 늑대는 안개에 묻혀 눈만 보입니다.
apart 는 싸움이 저 멀리 있어, 시작하기 전까지는 지나온 쉼터에서 이어 한다는 뜻입니다(core/save.gd).
첫 줄의 적에게서 wake_near(바닥의 px) 안으로 들어서면 싸움이 시작됩니다. retry 는 쉼터를 지나지 않았을 때 다시 일어나는 자리입니다.
"""

FIGHTS = [
    {"name": "wolves", "apart": True, "enemies": [["wolf", 3880, 4500], ["wolf", 3700, 4330], ["wolf", 3680, 4720], ["wolf", 3500, 4520, {"old": True}]],
     "wake_near": 520, "retry": [4800, 4840], "mist": 1.0, "mist_in": [3000, 4000, 1720, 1000], "music": ["juggernaut", -9.0, 6.0]},
]
DATA = {"fights": FIGHTS}
