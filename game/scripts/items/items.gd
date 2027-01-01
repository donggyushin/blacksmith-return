class_name Items
extends RefCounted
## 아이템의 표. 아이템을 더하려면 여기에 한 줄과 assets/ui/icon_<이름>.png 를 넣습니다.
## heal 이 있는 것만 쓰거나 단축 칸에 넣을 수 있습니다(eat 은 마시지 않고 먹는 것). 나머지는 지니고 다니며 가방에서 읽어 보는 것입니다.

const TABLE := {
	"potion": {"name": "회복약", "heal": 45.0, "about": "마시면 체력이 45 돌아옵니다."},
	"berry": {"name": "산딸기", "heal": 15.0, "eat": true, "about": "길가에서 딴 새콤달콤한 산딸기입니다. 먹으면 체력이 15 돌아옵니다."},
	"bread": {"name": "빵", "heal": 30.0, "eat": true, "about": "빵집 주인이 아침에 구운 빵입니다. 먹으면 체력이 30 돌아옵니다."},
	"blanket": {"name": "털담요", "about": "얼어붙은 호수를 건널 때 두를 두툼한 털담요입니다. 네 사람 몫입니다."},
	"shoes": {"name": "새 신발", "about": "사자마자 갈아 신었습니다. 이제 발가락이 보이지 않습니다."},
	"order": {"name": "찢어진 명령서", "about": "귀족의 도장이 찍힌 명령서의 반쪽입니다. \"대장간의 일곱 자루를 모두\" 에서 찢겨 나갔습니다."},
	"ledger": {"name": "약탈 장부", "about": "도적들이 어느 마을 누구에게서 무엇을 빼앗았는지 리드가 몰래 적어 둔 장부입니다."},
	"spoon": {"name": "나무 숟가락", "about": "대장장이가 깎은 나무 숟가락입니다. 조금 삐뚤지만 손에 꼭 맞습니다."},
	"whetstone": {"name": "숫돌", "about": "대장장이가 오래 쓰던 숫돌입니다. 손때가 묻어 반들반들합니다."},
	"honey": {"name": "꿀단지", "about": "왕말벌네 집에서 되찾은 꿀입니다. 달고 끈적합니다."},
	"last_snowball": {"name": "마지막 눈뭉치", "about": "에일라가 꼭꼭 눌러 맡긴 눈뭉치입니다. 남겨 둔 한 판은 이것으로 합니다."},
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


## 쓰는 일의 이름과, 쓰고 난 뒤의 말.
static func verb(id: String) -> String:
	return "먹기" if TABLE[id].get("eat", false) else "마시기"


static func used(id: String) -> String:
	var name: String = label(id)
	var batchim := name.unicode_at(name.length() - 1) >= 0xAC00 and (name.unicode_at(name.length() - 1) - 0xAC00) % 28 > 0
	return "%s%s %s습니다." % [name, "을" if batchim else "를", "먹었" if TABLE[id].get("eat", false) else "마셨"]


## 그리는 동안 그림이 버려지지 않게 들고 있습니다(버려지면 흰 네모로 나옵니다).
static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load("res://assets/ui/icon_%s.png" % id)
	return _icons[id]
