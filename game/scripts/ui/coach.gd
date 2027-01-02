class_name Coach
extends CanvasLayer
## 처음 하는 사람에게 조작을 알려 주는 안내 창. 그 조작이 필요한 순간에 한 번씩만 나옵니다.
## 해내면 바로 닫히고, 해내지 않아도 STAY 초 뒤에 닫힌 다음 다시 나오지 않습니다.

## [작은 제목, 문장 조각들, 둘째 줄(없어도 됨)]. {"key"} 는 키 모양으로 그립니다. {"action"} 은 그 행동의 키(core/controls.gd)입니다.
## 공격과 회복약은 화면의 아이콘(hud.gd)에 키가 적혀 있어 알려 주지 않습니다. 불을 푸는 것(release)은 길을 막은 나무 더미 앞에서만 알려 줍니다.
const CARDS := {
	"walk": ["이동", ["움직이시려면", {"key": "←"}, {"key": "↑"}, {"key": "↓"}, {"key": "→"}, "를 누르세요"]],
	"roll": ["회피", ["회피하시려면", {"key": "Shift"}, "나", {"key": "Space"}, "를 누르세요"]],
	"grasp": ["대검", ["대검을 쥐시려면", {"key": "Q"}, "를 누르세요"]],
	"bag": ["가방", ["주운 물건을 보시려면", {"key": "I"}, "를 누르세요"]],
	"ledger": ["약탈 장부", ["가방을 열어 약탈 장부를 펼쳐 보세요", {"action": "bag"}]],
	"swap": ["무기", ["무기를 바꾸시려면", {"action": "swap"}, "를 누르세요"]],
	"map": ["지도", ["지도를 펼치시려면", {"action": "map"}, "을 누르세요"]],
	"ferry": ["나룻배", ["태울 사람 곁에서", {"action": "attack"}, "를 누르세요"]],
	"mate": ["함께 싸우기", ["리드를 부르시려면", {"action": "skill_2"}, "를 누르세요"], "리드가 칼집으로 적의 손을 치면, 그때 베어서 칼을 떨어뜨릴 수 있습니다"],
	"opening": ["함께 싸우기", ["리드를 부르시려면", {"action": "skill_2"}, "를 누르세요"], "리드가 단단한 괴물을 찔러 비틀거리게 하면, 그때 더 깊이 벨 수 있습니다"],
	"raise": ["주저앉은 동료", ["동료를 일으키시려면 곁에 잠깐 멈춰 서 계세요"], "동료는 죽지 않습니다. 싸움이 끝나면 저절로 일어납니다"],
	"web": ["거미줄", ["거미줄에 묶이면", {"key": "Q"}, "나", {"key": "Shift"}, "를 여러 번 누르세요"]],
	"chill": ["추위", ["꽁꽁 얼면", {"key": "Q"}, "나", {"key": "Shift"}, "를 여러 번 누르세요"], "불에서 멀리 있을수록 발끝부터 얼어 올라옵니다. 불가로 돌아오면 녹습니다"],
	"beat": ["망치질", ["대장장이가 짚은 박자대로", {"action": "attack"}, "를 누르세요"]],
	"bow": ["활", ["활을 당기시려면", {"action": "attack"}, "를 누르고 계세요"], "손을 떼면 화살이 날아갑니다"],
	"snowball": ["눈싸움", ["눈뭉치를 던지시려면", {"action": "attack"}, "를 누르세요"], "누르고 계시면 크게 뭉칩니다. 크게 맞은 사람은 벌러덩 넘어집니다"],
	"snow_wall": ["함께하기", ["토비를 부르시려면", {"action": "skill_2"}, "를 누르세요"], "토비가 달려와 커다란 짐으로 눈뭉치를 막아 줍니다"],
	"brace": ["함께하기", ["토비를 부르시려면", {"action": "skill_2"}, "를 누르세요"], "토비가 달려와 커다란 짐으로 눈보라를 막아 줍니다"],
	"lure": ["함께하기", ["토비를 부르시려면", {"action": "skill_2"}, "를 누르세요"], "곰은 토비의 꿀단지를 쫓아 달려듭니다. 바위를 등지고 불러 보세요"],
	"yawn": ["함께하기", ["토비를 부르시려면", {"action": "skill_2"}, "를 누르세요"], "토비가 커다란 짐으로 곰의 하품을 막아 줍니다. 바위 뒤에 숨으셔도 됩니다"],
	"snow_scoop": ["눈뭉치", ["눈뭉치가 떨어지면", {"action": "attack"}, "를 눌러 다시 뭉치세요"], "뭉치는 동안은 맞기 쉽습니다. 눈 둔덕 뒤에 숨어서 뭉치세요"],
	"snow_friend": ["눈사람", ["토비를 구하시려면 곁에 잠깐 멈춰 서 계세요"], "둘이 함께 눈사람이 되면 집니다"],
	"snow_stuck": ["눈사람", ["눈을 터시려면", {"action": "attack"}, "를 여러 번 누르세요"], "토비가 무사하면 달려와서 털어 줍니다"],
	"farewell": ["눈싸움", ["눈뭉치를 던지시려면", {"action": "attack"}, "를 누르세요"]],
	"soothe": ["재우기", ["콧등을 쓸어 주시려면", {"action": "attack"}, "를 누르세요"]],
	"snow_last": ["마지막 한 판", ["가장 크게 뭉치시려면", {"action": "attack"}, "를 누르고 계세요"], "손을 떼시면 두 사람이 함께 던집니다"],
	"bowls": ["저녁", ["그릇을 놓으시려면", {"action": "attack"}, "를 누르세요"]],
	"lay_ball": ["저녁", ["눈뭉치를 내려놓으시려면", {"action": "attack"}, "를 누르세요"]],
	"kindle": ["화로", ["화로에 불을 붙이시려면", {"key": "W"}, "를 누르세요"]],
	"release": ["대검의 불", ["달아오른 불을 푸시려면", {"key": "W"}, "를 누르세요"]],
}
const WAIT := 2.5         # 처음에 이만큼 움직이지 않으면 걷는 법을 알려 줍니다
const STAY := 7.0
const LONG := 12.0        # 두 줄짜리 안내가 떠 있는 시간
const FIRST := 1.2        # 동행을 부르는 안내는 싸움이 시작되고 이만큼 뒤에 나옵니다
const LURE := 6.0         # 곰이 토비를 쫓아다니는 것을 먼저 본 뒤에, 토비를 부르는 법을 알려 줍니다
const READ := 2.5         # 이만큼 떠 있었으면 읽은 것으로 봅니다
const SLOW := 0.12        # 회피를 알려 줄 때의 시간의 빠르기. 적의 칼이 오는 동안 읽을 수 있게 합니다
const SLOW_FOR := 4.0
const HOT := ["roll", "mate", "opening", "raise", "web", "chill", "lure", "yawn", "snow_scoop", "snow_friend", "snow_stuck"]      # 싸우는 동안에 나오는 안내. 이때만 시간이 느려집니다
const HIGH := ["brace"]      # 카메라가 갈 쪽을 멀리 내다보아 사람들이 화면 아래쪽에 서 있을 때 나오는 안내. 사람을 가리지 않게 위쪽에 띄웁니다
const GOLD := Color("e8c27a")
const INK := Color("f7efdf")
const FONT := "res://assets/fonts/Hahmlet-Variable.ttf"

var world: Fight
## 지금 보이는 안내의 이름. 없으면 "".
var now := ""
## 해냈거나 이미 보여 준 조작. "bat"(날아오는 돌멩이를 쳐 냄)은 안내 창이 없고 동료가 말로 일러 줍니다(party.gd 의 pelted).
var done := {}
## 연출이 누르기를 기다리며 띄운 안내. 연출 중에도, 오래 두어도 닫히지 않습니다.
var _asked := ""
var _found := false      # 땅에서 물건을 처음 주웠습니다

var _card := Control.new()
var _shown := ""          # 사라지는 동안에도 그릴 안내
var _open := 0.0          # 0 닫힘 ~ 1 열림
var _age := 0.0
var _still := 0.0
var _fought := 0.0        # 싸움이 시작된 뒤 지난 시간
var _body: FontVariation
var _strong: FontVariation
var _board := StyleBoxTexture.new()
var _jewel: Texture2D
var _cap: StyleBoxTexture


func _ready() -> void:
	layer = 3
	_body = font(500)
	_strong = font(700)
	_board.texture = load(PLAQUE)
	_board.set_texture_margin_all(44)
	_jewel = load(GEM)
	_cap = Hud.key_box("key", 11, 9, 15)
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_paint)
	add_child(_card)


static func font(weight: int) -> FontVariation:
	var made := FontVariation.new()
	made.base_font = load(FONT)
	made.variation_opentype = {"wght": weight}
	made.opentype_features = {"calt": 0}      # 켜 두면 한글 바로 뒤의 "…"만 가운데로 떠서, "……"의 두 글자가 어긋납니다
	return made


## 그 조작을 해냈습니다.
func did(what: String) -> void:
	done[what] = true
	if now == what:
		now = ""
		if get_tree().paused:      # 가방이나 지도를 펴며 게임이 멈췄습니다. 사라지다 만 모습으로 창 뒤에 남지 않게 바로 거둡니다
			_open = 0.0
			_card.queue_redraw()


## what 의 안내를 띄우고 그대로 둡니다. "" 이면 거둡니다.
func ask(what: String) -> void:
	_asked = what
	if what != "":
		_shown = what
		_age = 0.0


func found() -> void:
	_found = true


## 이 안내가 떠 있는 동안의 시간의 빠르기.
func pace() -> float:
	return SLOW if now in HOT and _age < SLOW_FOR else 1.0


## dt 는 느려지지 않은 실제 시간입니다.
func step(dt: float) -> void:
	_still = 0.0 if done.has("walk") or world.cinema.busy or world.over else _still + dt
	_age += dt
	_fought = _fought + dt if world.fighting else 0.0
	if world.over or world.cinema.busy or not world.hero.alive() or (_age > (LONG if now != "" and CARDS[now].size() > 2 else STAY) and now != "ledger"):      # 장부는 꺼내야만 이야기가 나아가므로, 가방을 열 때까지 둡니다
		now = ""
	if now.begins_with("snow") and not (world.snowfight.on() and world.snowfight.still_needs(now)):
		now = ""
	if now == "brace" and not world.party.calls_pack:      # 비탈에서 굴러 내려왔습니다. 아직 토비를 부른 적이 없으면 다시 오를 때 또 알려 줍니다
		if world.party.pack_full() >= 1.0:
			done.erase(now)
		now = ""
	if now == "yawn" and not world.romp.gusty():
		now = ""
	if now == "raise" and not _someone_down():      # 일으켜 세웠거나, 그새 토비가 일으켰습니다
		now = ""
	if now in ["web", "chill"] and not world.party.bound(world.hero):      # 토비의 약병이나 불에 풀렸습니다
		now = ""
	if world.fighting and now != "" and not now in HOT:      # 싸움에 필요 없는 안내는 거둡니다. 읽을 틈이 없었으면 싸움이 끝난 뒤에 다시 보입니다
		if _age < READ:
			done.erase(now)
		now = ""
	if now == "" and not world.over and not world.cinema.busy and world.hero.alive():
		var need := _need()
		if need != "" and _open <= 0.0:
			now = need
			done[need] = true
			_shown = need
			_age = 0.0
	_open = move_toward(_open, 1.0 if now != "" or _asked != "" else 0.0, dt * 5.0)
	_card.queue_redraw()


func _need() -> String:
	var hero := world.hero
	if world.snowfight and world.snowfight.on():
		return world.snowfight.advice()
	if not done.has("roll") and world.foes.any(func(f: Bandit) -> bool: return f.alive() and f.warning() and (f.kind == "bow" or Rules.span(f.position - hero.position) < 190.0)):
		return "roll"
	if world.fighting and world.party.bound(hero) and not done.has(world.party.ills[hero].id):
		return world.party.ills[hero].id
	if not done.has("raise") and world.fighting and _someone_down():
		return "raise"
	if world.fighting and _fought > FIRST and world.tandem.on() and world.tandem.wait <= 0.0 and world.tandem.prey() != null:
		if not done.has("mate") and world.gives_up(world.fight):
			return "mate"
		var beast := world.tandem.prey() as Beast
		if not done.has("opening") and beast != null and beast.tough():      # 베어도 잘 들어가지 않는 괴물 앞에서만 나옵니다
			return "opening"
	if not done.has("yawn") and world.romp.gusty() and world.romp.ready():
		return "yawn"
	if not done.has("lure") and _fought > LURE and world.romp.ready() and not world.romp.gusty():
		return "lure"
	if world.fighting:
		return ""
	if not done.has("walk") and _still > WAIT:
		return "walk"
	if not done.has("bag") and _found:
		return "bag"
	if not done.has("ledger") and world.town.quiet() and world.town.wants("ledger"):
		return "ledger"
	if not done.has("swap") and hero.other() != "" and world.finds.quiet():      # 칼을 되찾고 하던 말이 끝난 뒤입니다
		return "swap"
	if not done.has("map") and hero.bag.count("map") > 0 and world.finds.quiet():
		return "map"
	if not done.has("release") and world.barricade.wants_fire():
		return "release"
	if not done.has("ferry") and world.ferry.puzzled():
		return "ferry"
	if not done.has("brace") and world.party.calls_pack:
		return "brace"
	return ""


func _someone_down() -> bool:
	return world.party.on() and world.party.mates.any(func(mate: Fellow) -> bool: return mate.mode == "down")


# --- 그리기 ---

const SIZE := 23
const GAP := 9.0
const TALL := 116.0
const MORE := 34.0        # 둘째 줄이 있으면 판자가 이만큼 커집니다
const TOP := 24.0         # 위쪽에 띄우는 안내와 화면 끝의 사이
const SMALL := 18
const PLAQUE := "res://assets/ui/plaque.png"
const GEM := "res://assets/ui/plaque_gem.png"


func _cap_text(part: Dictionary) -> String:
	return Controls.label(part.action) if part.has("action") else part.key


func _width(part: Variant) -> float:
	if part is String:
		return _body.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	return maxf(48.0, roundf(_strong.get_string_size(_cap_text(part), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 30.0))


func _paint() -> void:
	if _open <= 0.0:
		return
	var ease_ := 1.0 - pow(1.0 - _open, 3.0)
	_card.modulate.a = ease_
	var parts: Array = CARDS[_shown][1]
	var wide := -GAP
	for part: Variant in parts:
		wide += _width(part) + GAP
	var more: String = CARDS[_shown][2] if CARDS[_shown].size() > 2 else ""
	var under := _body.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x if more != "" else 0.0
	var middle := Vector2(_card.size.x * 0.5, _card.size.y - 138.0 - (MORE if more != "" else 0.0) + 16.0 * (1.0 - ease_))
	if _shown in HIGH:
		middle.y = TOP + TALL * 0.5 - 16.0 * (1.0 - ease_)
	_back(middle, maxf(wide * 0.5 + 62.0, under * 0.5 + 44.0), MORE if more != "" else 0.0)
	if more != "":
		_card.draw_string(_body, Vector2(middle.x - under * 0.5, middle.y + 16.0 + 48.0).round(), more, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, Color(INK, 0.86))
	# 작은 제목과 양옆의 마름모
	var title: String = CARDS[_shown][0]
	var tw := _strong.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	_card.draw_string(_strong, middle + Vector2(-tw * 0.5, -18), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, GOLD)
	for side: float in [-1.0, 1.0]:
		_gem(middle + Vector2(side * (tw * 0.5 + 18.0), -24), 4.0)
	var x := middle.x - wide * 0.5
	var line := middle.y + 16.0
	for part: Variant in parts:
		var w := _width(part)
		if part is String:
			_card.draw_string(_body, Vector2(x, line + 8.0), part, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, INK)
		else:
			_key(Rect2(x, line - 20.0, w, 44.0), _cap_text(part))
		x += w + GAP


## 청동 테를 두른 판자. 위아래 가운데에 장식이 박혀 있습니다. more 만큼 아래로 더 큽니다.
func _back(middle: Vector2, half: float, more := 0.0) -> void:
	var board := Rect2(middle - Vector2(half, TALL * 0.5), Vector2(half * 2.0, TALL + more))
	board.position = board.position.round()
	board.size = board.size.round()
	var dark := StyleBoxFlat.new()
	dark.bg_color = Color(0.02, 0.01, 0.03, 0.4)
	dark.set_corner_radius_all(6)
	_card.draw_style_box(dark, Rect2(board.position + Vector2(4, 7), board.size))
	_card.draw_style_box(_board, board)
	var jewel := _jewel.get_size()
	for y: float in [board.position.y + 6.0, board.end.y - 6.0]:
		_card.draw_texture(_jewel, (Vector2(middle.x, y) - jewel * 0.5).round())


func _gem(at: Vector2, r: float) -> void:
	_card.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), GOLD)


func _key(rect: Rect2, text: String) -> void:
	# 눌러야 할 키가 천천히 눌렸다 올라옵니다.
	var press := 3.0 if fmod(_age, 1.1) > 0.75 else 0.0
	var face := Rect2((rect.position + Vector2(0, press)).round(), rect.size)
	_card.draw_style_box(_cap, face)
	var w := _strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	_card.draw_string(_strong, (face.position + Vector2((face.size.x - w) * 0.5, 23.0)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("33261c"))
