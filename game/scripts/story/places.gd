class_name Places
## 맵마다의 이름과, 그 맵으로 넘어갈 때 로딩 화면(scripts/ui/loading.gd)에 나오는 그림과 한 줄. 이름과 문장은 모두 초안입니다.
## art 는 assets/loading/ 의 그림 이름이고 tools/art/loading_art.py 가 넣습니다. 그림이나 한 줄이 둘 이상이면 볼 때마다 다른 것이 나옵니다.

const OF := {
	"mountain": {"land": "도적들의 산", "name": "산속 숲길", "art": ["mountain_a", "mountain_b"], "lines": [
		"불의 대검을 든 도적이 이 산에 산다고 했다. 좋아, 가 보자!",
		"날씨 한번 좋다. 도적만 없으면 소풍이라고 해도 믿겠다."]},
	"cave": {"land": "도적 소굴", "name": "굴 어귀", "art": ["cave"], "lines": [
		"보초들이 하품을 한다. 발소리만 조심하면 된다.",
		"노란 빛은 보초의 눈길이다. 그 사이로 살금살금."]},
	"den": {"land": "도적 소굴", "name": "큰 공터", "art": ["den"], "lines": [
		"노랫소리에 고기 굽는 냄새. 오늘은 잔칫날인가 보다.",
		"초대는 못 받았지만, 일단 들어가 보자."]},
	"jail": {"land": "도적 소굴", "name": "지하감옥", "art": ["jail"], "lines": [
		"눈을 떠 보니 철창 안. 그런데 밖에 웬 사람이 서 있다."]},
	"burrow": {"land": "도적 소굴", "name": "좁은 굴", "art": ["burrow"], "lines": [
		"칼은 없지만 리드가 있다. 등 뒤에 꼭 붙어 가자.",
		"들키면 리드가 둘러대 준다. 다만 두 번까지만."]},
	"fork": {"land": "도적 소굴", "name": "갈림길", "art": ["fork"], "lines": [
		"리드는 우두머리에게 받을 빚이 있다고 한다. 얼마짜리일까?"]},
	"den_back": {"land": "도적 소굴", "name": "다시, 큰 공터", "art": ["den_back"], "lines": [
		"리드가 보초들의 등을 돌려 놓는 사이, 대검까지 살금살금!"]},
	"jail_back": {"land": "도적 소굴", "name": "다시, 지하감옥", "art": ["jail_back"], "lines": [
		"이번에는 철창 밖에 서 있다. 공기부터 다르다."]},
	"lair": {"land": "도적 소굴", "name": "우두머리의 방", "art": ["lair"], "lines": [
		"방 주인은 당분간 못 돌아온다. 챙길 건 챙겨 가자."]},
	"cave_back": {"land": "도적 소굴", "name": "굴 어귀", "art": ["cave_back"], "lines": [
		"곧 해가 뜬다. 바깥 공기가 이렇게 그리울 줄이야."]},
	"mountain_back": {"land": "도적들의 산", "name": "굴 밖의 아침", "art": ["mountain_back"], "lines": [
		"아침이다! 이제 어디로 갈까?"]},
	"frontier": {"land": "나루터 가는 길", "name": "거인 버섯의 숲", "art": ["frontier_a", "frontier_b"], "lines": [
		"집채만 한 버섯이 줄지어 서 있다. 여기가 정말 위험한 숲일까?",
		"통통, 통통. 풀숲에서 무언가 튀어 오르는 소리가 난다."]},
	"frontier_back": {"land": "나루터 가는 길", "name": "절벽의 꽃밭", "art": ["frontier_c"], "lines": [
		"왔던 길에 뭐가 있었더라? 잘 떠올려 보자."]},
	"ferry": {"land": "협곡 위", "name": "하늘 나루터", "art": ["ferry_a"], "lines": [
		"강은 저 아래에 있는데, 배는 하늘에 떠 있다."]},
	# 첫 마을. 마을의 이름은 아직 정하지 않아 생김새로 적습니다
	"village": {"land": "골짜기 건너", "name": "개울가 마을", "art": ["village"], "lines": [
		"굴뚝마다 연기가 오른다. 오늘은 지붕 밑에서 잘 수 있을까?"]},
	"inn": {"land": "개울가 마을", "name": "여관의 저녁", "art": ["inn"], "lines": [
		"스튜에 고기가 들어 있다. 게다가 오늘은 공짜라고 한다!"]},
	"village_day": {"land": "개울가 마을", "name": "이튿날의 장터", "art": ["village_day"], "lines": [
		"금화는 쉰 닢. 상인마다 약한 데가 있다는데, 어디일까?"]},
	"kiln": {"land": "마을의 뒷산", "name": "숯가마", "art": ["kiln"], "lines": [
		"숯 굽는 아저씨는 작년에 이사 갔다는데, 가마에서 연기가 난다."]},
	"village_night": {"land": "개울가 마을", "name": "대장간의 밤", "art": ["village_night"], "lines": [
		"모두 잠든 밤. 대장간에 작은 등불 하나가 켜져 있다."]},
	"inn_morning": {"land": "개울가 마을", "name": "여관의 아침", "art": ["inn_morning"], "lines": [
		"깡. 깡. 깡. 어디선가 망치 소리가 들린다."]},
	"village_morning": {"land": "개울가 마을", "name": "시끄러운 아침", "art": ["village_morning"], "lines": [
		"연기가 오른다. 제일 굵은 굴뚝에서도!"]},
	# 얼어붙은 호수로 가는 북쪽 길
	"flower_pass": {"land": "북쪽으로 가는 길", "name": "들꽃 고개", "art": ["flower_pass_a", "flower_pass_b"], "lines": [
		"도시락 챙겼고, 신발 끈 묶었고, 날씨 좋고. 북쪽으로 출발!"]},
	"red_forest": {"land": "북쪽으로 가는 길", "name": "붉은 안개 숲", "art": ["red_forest_a", "red_forest_b", "red_forest_c"], "lines": [
		"아직 여름인데 온 숲이 단풍이다. 안개가 짙으니 다 같이 붙어 가자!"]},
	"frost_field": {"land": "북쪽으로 가는 길", "name": "서리 싸움터", "art": ["frost_field_a", "frost_field_b"], "lines": [
		"낙엽이 바스락거리지 않는다. 밟으면 쨍, 하고 깨진다."]},
	"first_snow": {"land": "북쪽으로 가는 길", "name": "첫눈 언덕", "art": ["first_snow_a", "first_snow_b"], "lines": [
		"아직 아무도 밟지 않은 눈밭이다. 제일 먼저 밟는 사람은 누구일까?"]},
	"blizzard_pass": {"land": "북쪽으로 가는 길", "name": "눈보라의 고개", "art": ["blizzard_pass_a", "blizzard_pass_b"], "lines": [      # 이 눈보라가 무엇인지는 비밀이라, 여기서는 비치지 않습니다
		"나무들이 모두 한쪽으로 누워 있다. 도대체 얼마나 센 바람이 불기에!"]},
	# 같은 맵이라도 이야기가 다른 때(at 이 고릅니다)
	"ferry_night": {"land": "협곡 위", "name": "야영의 밤", "art": ["ferry_night"], "lines": [
		"배부르고, 불은 따뜻하고, 별은 많다. 오늘은 여기까지!"]},
	"flower_pass_eve": {"land": "들꽃 고개", "name": "고갯마루의 저녁", "art": ["flower_pass_eve"], "lines": [
		"저 멀리 반짝이는 게 호수란다. 내일부터 저기까지 걸어야 한다!"]},
	"red_forest_eve": {"land": "붉은 안개 숲", "name": "숲의 저녁", "art": ["red_forest_eve"], "lines": [
		"안개는 축축하고, 장작은 다 젖었다. 그래도 저녁은 먹어야지!"]},
	"frost_field_eve": {"land": "서리 싸움터", "name": "예배당의 밤", "art": ["frost_field_eve"], "lines": [
		"화로는 하나, 불 쬐러 온 손님은 수백 벌. 해가 뜰 때까지만 버티자!"]},
	"first_snow_eve": {"land": "첫눈 언덕", "name": "바위 밑의 저녁", "art": ["first_snow_eve"], "lines": [
		"눈뭉치가 녹을까 봐, 오늘은 불에서 한 뼘 떨어져 앉는다."]},
	"blizzard_pass_eve": {"land": "눈보라의 고개", "name": "곰의 등", "art": ["blizzard_pass_eve"], "lines": [
		"세상에서 제일 큰 베개를 찾았다. 숨을 쉴 때마다 조금 들썩거린다!"]},
	"blizzard_pass_dawn": {"land": "북쪽으로 가는 길", "name": "고갯마루의 아침", "art": ["blizzard_pass_dawn"], "lines": [
		"파도까지 꽁꽁 얼어붙은 호수다. 그 한가운데에 불 켜진 집들이 있다!"]},
}


## to 맵으로 갈 때 보일 것. tale 은 여기까지의 이야기(Passage.tale)입니다. 나루터나 고갯마루, 붉은 숲에서 야영하는 밤, 예배당에서 불을 지키는 밤, 바위 밑에서 셋이 보내는 밤, 곰의 등에 기댄 밤에 이어서 하면 그 밤의 그림이 나옵니다. 북쪽 길을 끝까지 본 뒤에는 얼어붙은 호수입니다.
static func at(to: String, tale := {}) -> Dictionary:
	if to == "ferry" and str(tale.get("ferry", {}).get("camp", "")) in ["fire", "watch"]:
		return OF.ferry_night
	var done: Array = tale.get("flower_pass", {}).get("done", {}).get("flower_pass", [])
	if to == "flower_pass" and done.has("arrive") and not done.has("night"):
		return OF.flower_pass_eve
	done = tale.get("red_forest", {}).get("done", {}).get("red_forest", [])
	if to == "red_forest" and done.has("arrive") and not done.has("last"):
		return OF.red_forest_eve
	done = tale.get("frost_field", {}).get("done", {}).get("frost_field", [])
	if to == "frost_field" and done.has("guest") and not done.has("sunrise"):
		return OF.frost_field_eve
	done = tale.get("first_snow", {}).get("done", {}).get("first_snow", [])
	if to == "first_snow" and done.has("camp") and not done.has("leave"):
		return OF.first_snow_eve
	done = tale.get("blizzard_pass", {}).get("done", {}).get("blizzard_pass", [])
	if to == "blizzard_pass" and done.has("turn"):
		return OF.blizzard_pass_dawn if done.has("lake") else OF.blizzard_pass_eve
	return OF.get(to, {})
