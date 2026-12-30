class_name Faces
## 대화 창에서 말하는 사람의 초상화. 기획자가 고른 일반 일러스트입니다(2026-12-31: "도트스타일 말고 일반 일러스트 스타일로 부탁해."). 비중 있는 인물(HEAD 에 적은 사람)만 나오고, 나머지는 예전처럼 이름표만 나옵니다.
##
## 모양은 둘이고 그림은 하나입니다. 모양을 바꾸려면 STYLE 한 줄만 고칩니다.
##   "bust"   대화 창 뒤에 서는 상반신(기획자가 고른 것)
##   "round"  대화 창 모서리에 붙는 둥근 초상화. 같은 그림에서 얼굴(HEAD)만 둥글게 오려 씁니다
## 고치지 않고 해 보기만 하려면 어느 맵에나 --faces=round 를 더합니다. --faces=none 이면 이름표만 나옵니다.
##
## 그림은 assets/faces/<누구>_<표정>.webp 이고 tools/art/faces.py 가 넣습니다. 화면보다 크게 그린 그림을 밉맵으로 줄여 그리므로, .import 에 mipmaps/generate=true 가 있어야 합니다(시험 --moods 가 봄). 어느 말에 어느 표정인지는 moods.gd 에, 그리는 것은 ui/dialog.gd 에 있습니다.
## 한 장이 커서(풀면 6MB) 처음 뜨는 순간에 읽으면 화면이 멈칫합니다. 그래서 맵의 대사에서 누가 어떤 표정으로 말하는지 스스로 찾아(files), 로딩 화면이 미리 읽고(ui/loading.gd), 맵이 열릴 때 붙잡습니다(hold). 그 맵에서 쓰지 않는 것은 놓아 줍니다. 대사만 적으면 되고 따로 적을 것은 없습니다.
## 사람을 더하려면: 그림 네 장(MOODS) → HEAD 에 한 줄 → moods.gd 에 그 사람의 말. 표정을 더하려면: 그림 → MORE 에 한 줄 → moods.gd 에 그 표정의 말.

const STYLE := "bust"
const PATH := "res://assets/faces/%s_%s.webp"
const SIZE := Vector2i(1200, 940)      # 그림 한 장의 크기. 화면에서는 480 너비로 줄여 그립니다. 2880px 너비의 창에서도 늘려 그리지 않을 만큼입니다
const CALM := "calm"      # 표정을 적지 않은 말의 얼굴
const MOODS := [CALM, "smile", "start", "grave"]      # 누구에게나 있는 넷: 평소, 웃음, 놀람, 진지함
const MORE := {"hero": ["sad"], "reed": ["sad"]}      # 그 사람에게만 더 있는 표정. 두 사람은 진지한 얼굴이 굳세어서, 옛일을 말할 때의 슬픈 얼굴이 따로 있습니다

## 초상화가 있는 사람과, 둥글게 오릴 때의 얼굴의 자리 [가운데 x, 가운데 y, 반지름]. 그림의 너비를 1 로 센 값입니다.
const HEAD := {
	"hero": [0.54, 0.205, 0.2],
	"reed": [0.39, 0.235, 0.2],
	"elf": [0.515, 0.21, 0.205],
	"priest": [0.535, 0.215, 0.2],
	"chief": [0.485, 0.2, 0.19],
	"smith": [0.485, 0.21, 0.195],
}
## 초상화도 함께 바뀌는 차림(시트의 이름).
const LOOKS := ["smith_apron"]

static var _kept := {}      # 붙잡아 둔 그림: 파일의 자리 → Texture2D


## 지금 쓰는 모양. "bust", "round", "none" 가운데 하나입니다.
static func style() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--faces="):
			return arg.trim_prefix("--faces=")
	return STYLE


## who 가 text 를 말할 때의 그림. wears 는 지금 입은 시트의 이름입니다. 초상화가 없는 사람이면 null 입니다.
static func art(who: String, text: String, wears: String) -> Texture2D:
	if not HEAD.has(who):
		return null
	var at := PATH % [wears if wears in LOOKS else who, Moods.of(who, text)]
	if not _kept.has(at):
		_kept[at] = load(at)
	return _kept[at]


## 이 맵의 대사에 나오는 초상화의 파일들. data 는 맵 json 입니다.
static func files(data: Dictionary) -> PackedStringArray:
	if style() == "none":
		return []
	var said := {}
	var worn := {}
	_gather(data, said, worn)
	var out: PackedStringArray = []
	for who: String in said:
		for look: String in [who] + worn.keys().filter(func(one: String) -> bool: return Names.key(one) == who):
			for mood: String in said[who]:
				out.append(PATH % [look, mood])
	return out


## 맵이 열릴 때 그 맵의 초상화를 붙잡고, 앞 맵의 것은 놓아 줍니다. 로딩 화면이 읽어 둔 것이라 여기서 기다리는 일은 없습니다. 로딩 화면 없이 열린 맵에서는 어두운 지금 읽습니다.
static func hold(data: Dictionary) -> void:
	var wanted := files(data)
	for at: String in _kept.keys():
		if not at in wanted:
			_kept.erase(at)
	for at in wanted:
		if not _kept.has(at):
			_kept[at] = load(at)


## 맵의 표에서 [누가, 말, ...] 로 적힌 것을 모두 찾아 said(누구 → 표정들)에, 초상화가 바뀌는 차림(LOOKS)의 이름은 worn 에 적습니다.
static func _gather(from: Variant, said: Dictionary, worn: Dictionary) -> void:
	if from is Dictionary:
		from = from.values()
	if from is Array:
		if from.size() > 1 and from[0] is String and from[1] is String and HEAD.has(Names.key(from[0])):
			said.get_or_add(Names.key(from[0]), {})[Moods.of(Names.key(from[0]), from[1])] = true
		for one: Variant in from:
			_gather(one, said, worn)
	elif from is String and from in LOOKS:
		worn[from] = true
