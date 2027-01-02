class_name Names
## 인물의 이름표. 대화 창에 뜨는 이름은 여기에만 적습니다. 주인공은 모루 일마르이고 이름표는 "모루"입니다(기획자, 2026-12-30. 쇠를 올려놓고 두드리는 그 모루. 성은 게임에 아직 나온 적이 없음).
## 대사에는 이 표의 열쇠("hero", "chief", "reed")를 적습니다. title 은 우두머리의 체력 막대에 이름 앞에 붙는 말입니다. 오크들의 이름은 아직 정하지 않아 하는 일로 적습니다.
##
## 이름을 듣기 전에는 하는 일(role)로 나옵니다. 누가 그 이름을 입에 올리면(대화 창과 말풍선의 글에 name 이 나오면) 그 순간부터 이름으로 나옵니다(기획자, 2026-12-29).
## 그래서 새 인물은 role 을 적고, 어느 대사에서든 이름을 한 번 말하게 하면 됩니다. 따로 켤 것은 없습니다.
## since 는 들어설 때 이미 이름을 알고 있는 첫 맵입니다. 이름을 말하는 장면을 지나온 옛 기록이나, 그 맵만 열어 해 볼 때 씁니다.

const WHO := {
	"hero": {"name": "모루", "color": Color("f0a35a"), "left": true},
	"chief": {"name": "하겐", "role": "우두머리", "since": "jail", "title": "도적 우두머리", "color": Color("c9584a"), "left": false},      # 공터의 졸개가 떠드는 말에서
	"reed": {"name": "리드", "role": "감옥 당번", "since": "burrow", "color": Color("7fb8c9"), "left": false},      # 감옥 문이 열린 뒤 서로 이름을 말함
	"elf": {"name": "에일라", "role": "엘프", "since": "village", "color": Color("a9d8b0"), "left": false},      # 나루터에서 천막을 치기 전에
	"priest": {"name": "토비", "role": "성직자", "since": "village", "color": Color("e6cf8f"), "left": false},
	"boss": {"name": "대장 오크", "color": Color("9cc65a"), "left": false},
	"axe": {"name": "도끼 오크", "color": Color("9cc65a"), "left": false},
	"club": {"name": "몽둥이 오크", "color": Color("9cc65a"), "left": false},
	"runt": {"name": "졸개 오크", "color": Color("9cc65a"), "left": false},
	# 첫 마을. 마을과 사람의 이름은 아직 정하지 않았습니다. 정하면 지금의 name 을 role 로 옮기고, 이름을 말하는 대사를 하나 넣습니다
	"smith": {"name": "대장장이", "color": Color("b9c2c9"), "left": false},
	"innkeeper": {"name": "여관 주인", "color": Color("e59a8c"), "left": false},
	"granny": {"name": "방앗간 할머니", "color": Color("c9a9d8"), "left": false},
	"kid": {"name": "빵집 막내", "color": Color("f2d06b"), "left": false},
	"baker": {"name": "빵집 주인", "color": Color("e0b878"), "left": false},
	"herbalist": {"name": "약초 할아버지", "color": Color("9fbf7a"), "left": false},
	"merchant": {"name": "잡화 상인", "color": Color("7cc4b0"), "left": false},
	"villager": {"name": "마을 사람", "color": Color("c8bda6"), "left": false},
	"bandit": {"name": "졸개", "color": Color("c98a62"), "left": false},
	"pot": {"name": "냄비 쓴 졸개", "color": Color("c98a62"), "left": false},
	# 북쪽 길의 괴물. 체력 막대에만 나옵니다. 부르는 말은 초안입니다
	"brute": {"name": "숲에서 나온 괴물", "color": Color("9aa58a"), "left": false},
	"spider": {"name": "붉은 숲의 거미", "color": Color("b06a5a"), "left": false},      # 제안
	"armour_chief": {"name": "깃발을 멘 대장", "color": Color("8fb4d8"), "left": false},      # 제안(대본의 말)
	"bear": {"name": "봄인 줄 알고 깬 곰", "color": Color("d8c08a"), "left": false},      # 제안. 막대가 차오르는 졸음이라, 싸움이 시작된 뒤에만 나옵니다
	"goblin": {"name": "고블린", "color": Color("b9c46a"), "left": false},      # 감자 자루를 훔친 셋 가운데 단검을 든 고블린
}
const NIGHT := ["fire", "watch", "morning", "gone"]      # 나루터에서 이름을 나눈 뒤의 대목(camp.gd 의 part)

## 이름을 들은 사람. Passage.tale["names"] 와 같은 것이라 맵이 바뀌어도 남고 저장됩니다.
static var heard := {}


## 이야기(tale)가 바뀔 때마다 Passage 가 부릅니다. 이 맵(map)에 들어설 때 이미 아는 이름을 채웁니다.
static func open(tale: Dictionary, map: String) -> void:
	heard = tale.get_or_add("names", {})
	var order := Places.OF.keys()
	var here := order.find(map)
	for who: String in WHO:
		if WHO[who].has("since") and order.has(WHO[who].since) and here >= order.find(WHO[who].since):
			heard[who] = true
	if tale.get("ferry", {}).get("camp", "") in NIGHT:
		heard.elf = true
		heard.priest = true


## 그 사람의 줄. 같은 사람의 다른 시트("reed_bare", "smith_apron")로 물어도 됩니다.
static func row(who: String) -> Dictionary:
	return WHO[key(who)]


static func key(who: String) -> String:
	return who if WHO.has(who) else who.get_slice("_", 0)


## 지금 이름표에 적을 말.
static func tag(who: String) -> String:
	var one := row(who)
	return one.name if known(key(who)) else one.role


static func known(who: String) -> bool:
	return heard.has(who) or not WHO[who].has("role")


## 우두머리와 큰 괴물의 체력 막대에 적을 말.
static func banner(who: String) -> String:
	if not WHO[who].has("title"):
		return WHO[who].name
	return WHO[who].title + (" " + WHO[who].name if known(who) else "")


## text 에 나오는, 아직 모르던 이름들: [누구, 글에서 이름이 끝나는 자리].
static func news(text: String) -> Array:
	var found := []
	for who: String in WHO:
		if not known(who) and text.contains(WHO[who].name):
			found.append([who, text.find(WHO[who].name) + WHO[who].name.length()])
	return found


## text 를 들었습니다.
static func hear(text: String) -> void:
	for one: Array in news(text):
		heard[one[0]] = true
