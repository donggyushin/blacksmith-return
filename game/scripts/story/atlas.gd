class_name Atlas
## 세계의 지도 위의 자리. 곳과 길의 자리는 여기에만 적습니다. 모두 그림(assets/ui/world_map.png) 안의 자리이고 왼쪽 위가 (0, 0), 오른쪽 아래가 (1, 1) 입니다.
## 그림을 갈아 끼워도 땅의 모양은 같으므로 그대로 맞습니다. 그리는 것은 ui/world_map.gd 입니다.

## name 이 있는 곳에만 이름이 붙습니다. 나머지 곳의 이름은 기획자와 정한 뒤에 적습니다.
## frontier 는 도적 소굴과 나루터 사이의 숲이고, ferry 는 협곡 한가운데의 하늘 나룻배, pass 는 첫 마을에서 얼어붙은 호수로 가는 길의 첫 고개, forest 는 그다음 날의 붉은 안개 숲, field 는 셋째 날의 서리 싸움터, snow 는 넷째 날의 첫눈 언덕, brow 는 다섯째 날의 눈보라의 고개입니다. keep 은 그려진 배가 가리지 않게 점선을 찍지 않는 반지름(그림의 점)이고, wide 는 넓은 곳에 치는 동그라미의 배율입니다.
const PLACES := {
	"den": {"at": Vector2(0.21, 0.66), "name": "도적 소굴"},
	"frontier": {"at": Vector2(0.29, 0.73)},
	"ferry": {"at": Vector2(0.38, 0.62), "keep": 58.0},
	"village": {"at": Vector2(0.53, 0.60)},
	"pass": {"at": Vector2(0.555, 0.47)},
	"forest": {"at": Vector2(0.575, 0.385)},
	"field": {"at": Vector2(0.588, 0.305)},
	"snow": {"at": Vector2(0.600, 0.258)},
	"brow": {"at": Vector2(0.634, 0.254)},
	"lake": {"at": Vector2(0.60, 0.17)},
	"capital": {"at": Vector2(0.70, 0.432), "wide": 1.5},
}
## 길이 차례로 지나는 자리. 사이는 매끄럽게 이어집니다. ferry 는 배로 협곡을 곧게 건너는 빠른 길, detour 는 협곡의 남쪽 끝을 돌아가는 길입니다. village 는 협곡을 건넌 뒤 마을까지 남은 길입니다.
const ROADS := {
	"ferry": [Vector2(0.212, 0.690), Vector2(0.234, 0.742), Vector2(0.272, 0.757), Vector2(0.306, 0.700), Vector2(0.336, 0.627), Vector2(0.424, 0.620), Vector2(0.468, 0.655), Vector2(0.522, 0.650)],
	"detour": [Vector2(0.212, 0.690), Vector2(0.232, 0.775), Vector2(0.290, 0.872), Vector2(0.400, 0.910), Vector2(0.488, 0.862), Vector2(0.508, 0.745), Vector2(0.522, 0.650)],
	"village": [Vector2(0.424, 0.620), Vector2(0.468, 0.655), Vector2(0.522, 0.650)],
}
## 첫 마을의 대장간 굴뚝에 얹는 연기(map_smoke.png)의 왼쪽 위. 대장장이가 다시 망치를 든 뒤에만 보입니다(kindled).
const SMOKE := Vector2(1066, 614) / Vector2(1920, 1080)
## 게임의 맵(assets/map/<이름>.json)이 지도의 어느 곳인지. 새 맵을 더하면 여기에도 적습니다.
const MAPS := {
	"mountain": "den", "hideout": "den", "cave": "den", "den": "den", "jail": "den", "burrow": "den", "fork": "den",
	"den_back": "den", "jail_back": "den", "lair": "den", "cave_back": "den", "mountain_back": "den",
	"frontier": "frontier", "frontier_back": "frontier", "ferry": "ferry",
	"village": "village", "inn": "village", "village_day": "village", "kiln": "village", "village_night": "village", "inn_morning": "village", "village_morning": "village",
	"flower_pass": "pass", "red_forest": "forest", "frost_field": "field", "first_snow": "snow", "blizzard_pass": "brow",
}


## 대장간에 다시 불이 들어왔는지. 그날 새벽의 망치 소리를 들은 뒤부터입니다. tale 은 Passage.tale 입니다.
static func kindled(tale: Dictionary) -> bool:
	return "dream" in tale.get("village", {}).get("done", {}).get("inn_morning", [])
