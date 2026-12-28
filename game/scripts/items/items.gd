class_name Items
extends RefCounted
## 아이템의 표. 아이템을 더하려면 여기에 한 줄과 assets/ui/icon_<이름>.png 를 넣습니다.
## heal 이 있는 것만 쓰거나 단축 칸에 넣을 수 있습니다. 나머지는 지니고 다니며 가방에서 읽어 보는 것입니다.

const TABLE := {
	"potion": {"name": "회복약", "heal": 45.0, "about": "마시면 체력이 45 돌아옵니다."},
	"berry": {"name": "산딸기", "heal": 15.0, "about": "길가에서 딴 새콤달콤한 산딸기입니다. 먹으면 체력이 15 돌아옵니다."},
	"order": {"name": "찢어진 명령서", "about": "귀족의 도장이 찍힌 명령서의 반쪽입니다. \"대장간의 일곱 자루를 모두\" 에서 찢겨 나갔습니다."},
	"ledger": {"name": "약탈 장부", "about": "도적들이 어느 마을 누구에게서 무엇을 빼앗았는지 리드가 몰래 적어 둔 장부입니다."},
	"spoon": {"name": "나무 숟가락", "about": "대장장이가 깎은 나무 숟가락입니다. 조금 삐뚤지만 손에 꼭 맞습니다."},
	"map": {"name": "낡은 지도", "about": "왕국이 멀쩡하던 시절에 그린 지도입니다. 산과 숲, 마을과 성이 빼곡합니다."},      # 펼쳐 보는 창은 ui/map_window.gd
}
## 처음에 들고 있는 것.
const START := {"potion": 3}

static var _icons := {}


## 쓰거나 단축 칸에 넣을 수 있는 것인지.
static func usable(id: String) -> bool:
	return TABLE[id].has("heal")


static func label(id: String) -> String:
	return TABLE[id].name


## 그리는 동안 그림이 버려지지 않게 들고 있습니다(버려지면 흰 네모로 나옵니다).
static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load("res://assets/ui/icon_%s.png" % id)
	return _icons[id]
