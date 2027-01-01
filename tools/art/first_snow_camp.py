"""첫눈 언덕(first_snow)에서 셋이 맞는 첫 저녁과 이튿날 아침입니다(대본의 11번, 13번, 14번). first_snow_story.py 가 불러 표에 넣습니다.

대본은 기획자가 보고 좋다고 한 것이라 글자 그대로 둡니다(2027-01-01). 표로 적을 수 없는 일("camp ...")은 game/scripts/world/snow_camp.gd 에 있습니다.
"""

CAMP = {}                                              # town.gd 의 camp(불과 야영 물건의 자리)
SEATS = {"reed": [], "priest": []}                     # 저녁에 앉아 있는 줄(folk). after camp, until leave
EVENING = []                                           # camp, ask_reed, ask_priest, bowls
NIGHT = []                                             # rumble, leave
STATES = []
LOOKS = []
BOUNDS = []
NUDGES = []
