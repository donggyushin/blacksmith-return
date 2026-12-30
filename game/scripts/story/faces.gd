class_name Faces
## 대화 창에서 말하는 사람의 초상화(기획자, 2026-12-30: 상반신, 도트). 비중 있는 인물(HEAD 에 적은 사람)만 나오고, 나머지는 예전처럼 이름표만 나옵니다.
##
## 모양은 둘이고 그림은 하나입니다. 모양을 바꾸려면 STYLE 한 줄만 고칩니다.
##   "bust"   대화 창 뒤에 서는 상반신(기획자가 고른 것)
##   "round"  대화 창 모서리에 붙는 둥근 초상화. 같은 그림에서 얼굴(HEAD)만 둥글게 오려 씁니다
## 고치지 않고 해 보기만 하려면 어느 맵에나 --faces=round 를 더합니다. --faces=none 이면 이름표만 나옵니다.
##
## 그림은 assets/faces/<누구>_<표정>.png 이고, 기획자가 고른 인물 시안의 윗몸을 그대로 오린 것입니다(2026-12-31. 새로 그린 초상화는 보고 버림). tools/art/faces.py 가 넣습니다. 어느 말에 어느 표정인지는 moods.gd 에, 그리는 것은 ui/dialog.gd 에 있습니다.
## 사람을 더하려면: 그림 네 장(MOODS) → HEAD 에 한 줄 → moods.gd 에 그 사람의 말. 표정을 더하려면: 그림 → MORE 에 한 줄 → moods.gd 에 그 표정의 말.

const STYLE := "bust"
const PATH := "res://assets/faces/%s_%s.png"
const CALM := "calm"      # 표정을 적지 않은 말의 얼굴
const MOODS := [CALM, "smile", "start", "grave"]      # 누구에게나 있는 넷: 평소, 웃음, 놀람, 진지함
const MORE := {"hero": ["sad"], "reed": ["sad"]}      # 그 사람에게만 더 있는 표정. 두 사람은 진지한 얼굴이 굳세어서, 옛일을 말할 때의 슬픈 얼굴이 따로 있습니다

## 초상화가 있는 사람과, 둥글게 오릴 때의 얼굴의 자리 [가운데 x, 가운데 y, 반지름]. 그림의 너비를 1 로 센 값입니다. 반지름이 0.211 이면 둥근 초상화에서 도트 하나가 3px 입니다.
const HEAD := {
	"hero": [0.4, 0.22, 0.211],
	"reed": [0.575, 0.235, 0.211],
	"elf": [0.6, 0.22, 0.211],
	"priest": [0.6, 0.225, 0.211],
	"chief": [0.6, 0.23, 0.211],
	"smith": [0.6, 0.25, 0.211],
}
## 초상화도 함께 바뀌는 차림(시트의 이름).
const LOOKS := ["smith_apron"]

static var _kept := {}      # 읽어 둔 그림: 파일의 자리 → Texture2D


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
