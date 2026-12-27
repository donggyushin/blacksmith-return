class_name Atlas
## 세계의 지도 위의 자리. 곳과 길의 자리는 여기에만 적습니다. 모두 그림(assets/ui/world_map.png) 안의 자리이고 왼쪽 위가 (0, 0), 오른쪽 아래가 (1, 1) 입니다.
## 그림을 갈아 끼워도 땅의 모양은 같으므로 그대로 맞습니다. 그리는 것은 ui/world_map.gd 입니다.

## name 이 있는 곳에만 이름이 붙습니다. 나머지 곳의 이름은 기획자와 정한 뒤에 적습니다.
const PLACES := {
	"den": {"at": Vector2(0.21, 0.66), "name": "도적 소굴"},
	"bridge": {"at": Vector2(0.38, 0.62)},
	"village": {"at": Vector2(0.53, 0.60)},
	"lake": {"at": Vector2(0.60, 0.17)},
	"capital": {"at": Vector2(0.70, 0.47)},
}
## 길이 차례로 지나는 자리. 사이는 매끄럽게 이어집니다. bridge 는 다리를 건너는 빠른 길, detour 는 협곡의 남쪽 끝을 돌아가는 길입니다.
const ROADS := {
	"bridge": [Vector2(0.212, 0.690), Vector2(0.234, 0.742), Vector2(0.272, 0.757), Vector2(0.306, 0.700), Vector2(0.336, 0.627), Vector2(0.424, 0.620), Vector2(0.468, 0.655), Vector2(0.522, 0.650)],
	"detour": [Vector2(0.212, 0.690), Vector2(0.232, 0.775), Vector2(0.290, 0.872), Vector2(0.400, 0.910), Vector2(0.488, 0.862), Vector2(0.508, 0.745), Vector2(0.522, 0.650)],
}
## 게임의 맵(assets/map/<이름>.json)이 지도의 어느 곳인지. 새 맵을 더하면 여기에도 적습니다.
const MAPS := {
	"mountain": "den", "hideout": "den", "cave": "den", "den": "den", "jail": "den", "burrow": "den", "fork": "den",
	"den_back": "den", "jail_back": "den", "lair": "den", "cave_back": "den", "ferry": "bridge",
}
