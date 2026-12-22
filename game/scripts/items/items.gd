class_name Items
extends RefCounted
## 아이템의 표. 아이템을 더하려면 여기에 한 줄과 assets/ui/icon_<이름>.png 를 넣습니다.

const TABLE := {
	"potion": {"name": "회복약", "heal": 45.0, "about": "마시면 체력이 45 돌아옵니다."},
}
## 처음에 들고 있는 것.
const START := {"potion": 3}

static var _icons := {}


static func label(id: String) -> String:
	return TABLE[id].name


## 그리는 동안 그림이 버려지지 않게 들고 있습니다(버려지면 흰 네모로 나옵니다).
static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load("res://assets/ui/icon_%s.png" % id)
	return _icons[id]
