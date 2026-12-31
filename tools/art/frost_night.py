"""서리 싸움터(frost_field)의 밤: 해가 뜰 때까지 예배당의 불을 지키는 싸움 다섯입니다. frost_field.py 가 불러 맵 json 의 fights 에 넣습니다.

갑옷이 들어오는 차례나 말만 고쳤으면 `frost_field.py x game/assets/map --tell game/assets/map` 으로 1초 만에 끝납니다.
싸움의 값은 game/scripts/combat/rules.gd 의 HEARTH, ARMOUR 에 있고, 여기 줄의 hearth 에 같은 이름을 적으면 그 싸움에서만 그 값을 씁니다. 줄의 다른 칸은 game/scripts/world/hearth.gd 의 맨 위에 있습니다.
차례: 마당(yard) → 첫 물결 → 둘째 물결(활, 얼기) → 셋째 물결(장작이 떨어짐) → 대장 → 해돋이. 사이마다 frost_story.py 의 장면이 하나씩 끼고, 싸움은 그 장면(after)이 끝나자마자 시작합니다.
"""

SHIELD, SPEAR, BOW = "armour_shield", "armour_spear", "armour_bow"
WEST, NORTH = 0, 1                                     # 벽의 틈의 차례(frost_field.py 의 ALTAR 의 gaps)
LEFT, RIGHT = 0, 1                                     # 활 갑옷이 서는 깨진 창의 차례(ALTAR 의 panes)
BATTLE = ["juggernaut", -7.0, 6.0]
GIANT = ["goliath", -7.0, 6.0]      # 대장과의 싸움의 곡. 우두머리와 싸울 때와 같은 곡입니다(제안)
CHIEF = "armour_chief"

# 갑옷이 들어오는 차례: [초, 종류, 틈의 차례]. 마당에서는 틈 대신 줄지어 선 자리 [x, y] 이고, 거기 선 갑옷이 걸어 나옵니다
# 맨 앞의 것은 앞의 장면(guest)에서 투구를 비뚤게 쓰고 불을 쬐던 갑옷입니다(world/frost_field.gd 의 husk)
YARD = [[0.0, SPEAR, [4030, 3056]], [0.4, SHIELD, [4230, 3130]], [1.2, SPEAR, [2870, 2850]], [4.0, SHIELD, [2960, 3330]], [6.0, SHIELD, [4330, 3370]]]
FIRST = [
    [0.6, SHIELD, WEST], [2.0, SPEAR, NORTH],
    [7.0, SHIELD, NORTH], [9.0, SHIELD, WEST], [15.0, SPEAR, WEST], [17.0, SHIELD, NORTH],
    [23.0, SHIELD, WEST], [24.0, SPEAR, NORTH], [30.0, SHIELD, NORTH], [31.0, SHIELD, WEST],
    [37.0, SPEAR, WEST], [39.0, SPEAR, NORTH], [45.0, SHIELD, WEST], [48.0, SHIELD, NORTH],
]
# 둘째 물결: 깨진 창의 활. 처음에는 활 하나만 보여 주고, 뒤에서는 두 창에서 함께 쏩니다
SECOND = [
    [0.6, SPEAR, NORTH], [3.0, BOW, LEFT], [5.0, SHIELD, WEST],
    [11.0, SHIELD, NORTH], [14.0, SPEAR, WEST], [17.0, BOW, RIGHT],
    [22.0, SHIELD, WEST], [25.0, SHIELD, NORTH], [29.0, BOW, LEFT], [30.5, BOW, RIGHT],
    [35.0, SPEAR, NORTH], [38.0, SHIELD, WEST], [44.0, SPEAR, WEST], [46.0, BOW, LEFT], [49.0, SHIELD, NORTH], [52.0, SHIELD, WEST],
]
# 셋째 물결: 서쪽 틈과 북쪽 틈과 두 창에서 한꺼번에 옵니다. 남은 의자는 넷이고, 다 타면 불을 살리는 것은 녹은 갑옷과 대검뿐입니다
THIRD = [
    [0.6, SHIELD, WEST], [0.6, SHIELD, NORTH], [2.0, BOW, LEFT],
    [11.0, SPEAR, WEST], [14.0, SPEAR, NORTH], [16.0, BOW, RIGHT],
    [23.0, SHIELD, WEST], [25.0, SHIELD, NORTH],
    [33.0, SPEAR, NORTH], [34.0, SHIELD, WEST], [36.0, BOW, LEFT],
    [44.0, SHIELD, NORTH], [46.0, SPEAR, WEST], [47.0, BOW, RIGHT],
    [55.0, SHIELD, WEST], [55.6, SHIELD, NORTH], [57.0, BOW, LEFT],
]
LIFT = 120                                             # 깨진 창에 선 활 갑옷이 보이게 카메라가 위를 보는 만큼


def fights(hx, hy):
    """맵 json 의 fights. hx, hy 는 화로의 자리입니다."""
    beside = [hx, hy + 170]                            # 쓰러지면 화로의 남쪽에서 그 싸움을 다시 합니다
    return [
        {"name": "night_yard", "after": "guest", "apart": True, "enemies": [], "retry": [3896, 2996], "music": BATTLE, "hearth": {"yard": True, "door": "open", "come": YARD}},
        {"name": "wave_1", "after": "inside", "enemies": [], "retry": beside, "music": BATTLE, "hearth": {"door": "shut", "come": FIRST}},
        {"name": "wave_2", "after": "gap1", "enemies": [], "retry": beside, "music": BATTLE, "hearth": {"door": "shut", "frost": True, "lift": LIFT, "come": SECOND}},
        {"name": "wave_3", "after": "gap2", "enemies": [], "retry": beside, "music": BATTLE, "hearth": {"door": "shut", "frost": True, "lift": LIFT, "wood": [[0, 1], [1, 1], [2, 1], [3, 1]], "come": THIRD}},
        # 대장: 의자가 다 타서 손바닥만 해진 불로 시작하고, 넣을 장작도 없습니다. 불을 살리는 것은 대검(W)과, 깃발 소리에 문으로 들어오는 갑옷을 녹이는 것(gift 를 크게)뿐입니다
        {"name": "warlord", "after": "gap3", "enemies": [], "retry": beside, "music": GIANT, "hearth": {"door": "broken", "start": 0.35, "dwindle": True, "fade": 0.002, "frost": True, "wood": [], "gift": 0.10, "frail": 0.6, "come": [[0.0, CHIEF, [hx, hy + 510]]]}},
    ]


# --- 임시 장면 -------------------------------------------------------------------
# 싸움이 기다리는 장면이 frost_story.py 에 아직 없으면 그 자리만 이것으로 채웁니다. 없는 장면을 기다리면 밤이 끝없이 멈추기 때문입니다. 말은 대본(SCRIPT_day3.md 5~11장)의 것입니다.
STAND_IN = [
    {"id": "inside", "open": True, "won": 1, "after": "guest", "talk": [["priest", "부, 불을 끄면 안 옵니까?"], ["elf", "네. 따뜻한 데만 찾아오니까요."], ["priest", "……켜 둡시다."]]},
    {"id": "gap1", "open": True, "won": 2, "after": "inside", "talk": [["reed", "우산은 태워도 되겠다. 둘이나 있네."], ["priest", "안 됩니다! 비가 오면 어쩝니까!"]]},
    {"id": "gap2", "open": True, "won": 3, "after": "gap1", "talk": [["hero", "아까 그 편지, 누가 보낸 거예요?"]]},
    {"id": "gap3", "open": True, "won": 4, "after": "gap2", "talk": [["priest", "……역시."], ["reed", "빨리 오긴 왔네. 해 말고."]]},
    {"id": "sunrise", "open": True, "won": 5, "after": "gap3", "talk": [["elf", "이제 안 춥대요."]]},
]


def fill(town):
    """이야기의 표에 아직 없는 밤의 장면만 임시 장면으로 채웁니다."""
    has = {row["id"] for row in town["scenes"]}
    lacks = [row for row in STAND_IN if row["id"] not in has]
    if lacks:
        print("임시 장면", " ".join(row["id"] for row in lacks))
    return {**town, "scenes": town["scenes"] + lacks}
