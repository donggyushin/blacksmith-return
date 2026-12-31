"""서리 싸움터(frost_field)의 밤: 해가 뜰 때까지 예배당의 불을 지키는 싸움 다섯입니다. frost_field.py 가 불러 맵 json 의 fights 에 넣습니다.

갑옷이 들어오는 차례나 말만 고쳤으면 `frost_field.py x game/assets/map --tell game/assets/map` 으로 1초 만에 끝납니다.
싸움의 값은 game/scripts/combat/rules.gd 의 HEARTH, ARMOUR 에 있고, 여기 줄의 hearth 에 같은 이름을 적으면 그 싸움에서만 그 값을 씁니다. 줄의 다른 칸은 game/scripts/world/hearth.gd 의 맨 위에 있습니다.
차례: 마당(yard) → 첫 물결 → 둘째 물결(활, 얼기) → 셋째 물결(장작이 떨어짐) → 대장 → 해돋이. 사이마다 frost_story.py 의 장면이 하나씩 끼고, 싸움은 그 장면(after)이 끝나자마자 시작합니다.
"""

SHIELD, SPEAR = "armour_shield", "armour_spear"
WEST, NORTH = 0, 1                                     # 벽의 틈의 차례(frost_field.py 의 ALTAR 의 gaps)
BATTLE = ["juggernaut", -7.0, 6.0]

# 갑옷이 들어오는 차례: [초, 종류, 틈의 차례]. 마당에서는 틈 대신 줄지어 선 자리 [x, y] 이고, 거기 선 갑옷이 걸어 나옵니다
YARD = [[0.2, SHIELD, [4230, 3130]], [0.6, SPEAR, [2870, 2850]], [2.4, SPEAR, [4090, 2880]], [4.0, SHIELD, [2960, 3330]], [6.0, SHIELD, [4330, 3370]]]
FIRST = [
    [0.6, SHIELD, WEST], [2.0, SPEAR, NORTH],
    [7.0, SHIELD, NORTH], [9.0, SHIELD, WEST], [15.0, SPEAR, WEST], [17.0, SHIELD, NORTH],
    [23.0, SHIELD, WEST], [24.0, SPEAR, NORTH], [30.0, SHIELD, NORTH], [31.0, SHIELD, WEST],
    [37.0, SPEAR, WEST], [39.0, SPEAR, NORTH], [45.0, SHIELD, WEST], [48.0, SHIELD, NORTH],
]


def fights(hx, hy):
    """맵 json 의 fights. hx, hy 는 화로의 자리입니다."""
    beside = [hx, hy + 170]                            # 쓰러지면 화로의 남쪽에서 그 싸움을 다시 합니다
    return [
        {"name": "night_yard", "after": "guest", "apart": True, "enemies": [], "retry": [hx, hy + 960], "music": BATTLE, "hearth": {"yard": True, "door": "open", "come": YARD}},
        {"name": "wave_1", "after": "inside", "enemies": [], "retry": beside, "music": BATTLE, "hearth": {"door": "shut", "come": FIRST}},
        {"name": "wave_2", "after": "gap1", "enemies": [], "retry": beside, "music": BATTLE, "hearth": {"door": "shut", "come": FIRST}},      # 아직 첫 물결을 베낀 것입니다
        {"name": "wave_3", "after": "gap2", "enemies": [], "retry": beside, "music": BATTLE, "hearth": {"door": "shut", "come": FIRST}},      # 아직 첫 물결을 베낀 것입니다
        {"name": "warlord", "after": "gap3", "enemies": [], "retry": beside, "music": BATTLE, "hearth": {"door": "broken", "start": 0.35, "dwindle": True, "come": FIRST}},      # 아직 첫 물결을 베낀 것입니다
    ]


# --- 임시 장면 -------------------------------------------------------------------
# 싸움이 기다리는 장면이 frost_story.py 에 아직 없으면 그 자리만 이것으로 채웁니다. 없는 장면을 기다리면 밤이 끝없이 멈추기 때문입니다. 말은 대본(SCRIPT_day3.md 5~11장)의 것입니다.
STAND_IN = [
    {"id": "guest", "open": True, "after": "yard", "talk": [
        {"dark": [1, 0.6], "wait": 0.8, "firm": True}, {"hour": ["night", 0], "camp": {"gear": ["ring", "pack"], "fire": [0, 0]}}, {"dark": [0, 0.8], "wait": 0.6, "firm": True},
        ["reed", "……다 추운가 본데."]]},
    {"id": "inside", "open": True, "won": 1, "after": "guest", "talk": [["priest", "부, 불을 끄면 안 옵니까?"], ["elf", "네. 따뜻한 데만 찾아오니까요."], ["priest", "……켜 둡시다."]]},
    {"id": "gap1", "open": True, "won": 2, "after": "inside", "talk": [["reed", "우산은 태워도 되겠다. 둘이나 있네."], ["priest", "안 됩니다! 비가 오면 어쩝니까!"]]},
    {"id": "gap2", "open": True, "won": 3, "after": "gap1", "talk": [["hero", "아까 그 편지, 누가 보낸 거예요?"]]},
    {"id": "gap3", "open": True, "won": 4, "after": "gap2", "talk": [["priest", "……역시."], ["reed", "빨리 오긴 왔네. 해 말고."]]},
    {"id": "sunrise", "open": True, "won": 5, "after": "gap3", "talk": [["elf", "이제 안 춥대요."]]},
]
DARK = [{"hour": ["night", 0], "camp": {"gear": ["ring", "pack"], "fire": [0, 0]}, "after": "guest"}]


def fill(town):
    """이야기의 표에 아직 없는 밤의 장면만 임시 장면으로 채웁니다."""
    has = {row["id"] for row in town["scenes"]}
    lacks = [row for row in STAND_IN if row["id"] not in has]
    if lacks:
        print("임시 장면", " ".join(row["id"] for row in lacks))
    return {**town, "scenes": town["scenes"] + lacks, "states": town.get("states", []) + (DARK if "guest" not in has else [])}
