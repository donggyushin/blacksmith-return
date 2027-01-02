class_name Town
extends CanvasLayer
## 싸움 없이 돌아다니며 사람과 이야기하는 맵의 틀입니다(첫 마을과 여관). 맵 json 의 town 에 적힌 표대로 사람을 세우고, 말을 걸고, 장면을 틀고, 어디까지 했는지 적습니다.
## 새 맵은 표만 적으면 되고, 표로 적을 수 없는 일(물건 꺼내기, 문 닫기, 가게)만 scripts/world/<stage>.gd(stage.gd 를 이어받음)에 씁니다.
## 싸움이 있는 맵(숯가마)에서는 싸움이 모두 끝난 뒤부터 움직입니다(on). 이야기와 싸움이 번갈아 나오는 맵(서리 싸움터)에서는, 맵 json 의 싸움의 줄에 "after": "장면의 id" 를 적습니다.
## 그 싸움은 그 장면이 끝나자마자 시작하고, 그때까지는 이야기가 움직입니다. 그 싸움을 이긴 뒤에 나올 장면에는 아래의 won 을 적습니다.
##
## 표(town)의 칸. 없어도 되는 것은 적지 않습니다.
##   chapter  이야기의 이름. 끝난 것을 Passage.tale[chapter].done[맵] 에 적어, 다음 맵과 저장에서도 압니다
##   stage    이 맵만의 일을 맡는 스크립트의 이름
##   bare     true 면 무기를 넣고 맨손으로 다닙니다(맵을 나가면 들고 있던 것을 다시 듭니다)
##   folk     사람들   looks  살펴볼 것들   scenes  장면들   bounds  넘지 못하는 자리들   nudges  헤맬 때의 귀띔들
##   states   그때의 모습들. 맵에 들어서거나 이어 할 때, 때가 맞는 줄의 일을 위에서부터 모두 합니다(아래의 일과 같은 열쇠. 기다리는 일은 적지 않습니다)
##   camp     야영지의 불과 천막과 짐(campsite.gd). 놓고 거두는 것은 아래의 일 camp 입니다
##
## 때: 모든 줄에 after(이것이 다 끝나야)와 until(이것이 다 끝나기 전까지)을 적을 수 있습니다. 값은 끝난 장면이나 이야기의 id 하나 또는 여럿이고, 다른 맵의 것은 "맵/id" 입니다.
##   won 은 이 맵의 싸움을 앞에서부터 이만큼 이긴 뒤입니다(1 이면 첫 싸움을 이긴 뒤). 맵에 싸움이 그만큼 없으면 모두 이긴 뒤입니다
##
## folk 의 한 줄: id 는 Names.WHO 의 열쇠, 또는 그 뒤에 "_" 를 붙인 것("villager_well").
##   at [x, y], face [x, y] 보는 쪽, who 시트의 이름(없으면 id), like 시트가 아직 없을 때 대신할 시트, motion 되풀이할 동작
##   talk 처음 말을 걸면 나누는 이야기(사람마다 한 번. 때마다 다른 이야기는 scenes 의 with 로), again 그 뒤에 말을 걸면 하는 한마디(글 하나, 돌아가며 할 글 여럿, 또는 [[누가, 말], ...])
##   still true 면 말을 걸어도 돌아보지 않음, reach 말을 걸 수 있는 거리(좌판이나 식탁 너머처럼 곁에 설 수 없는 사람에게 적음), noise [동작, 장(여럿이면 [장, ...]), 소리, dB] 그 장이 보일 때 나는 소리
##   follow 주인공을 이만큼 뒤에서 따라다님(0 부터), stroll [[x, y, 쉬는 초], ...] 거니는 길
##   party true 면 이때는 함께 걷고 싸우는 동료(party.gd)가 그 사람입니다. 장면이 시작되면 같은 자리에서 연기하는 사람으로 바뀌고, 끝나면 도로 동료가 됩니다
##   gone true 면 그때부터 일행을 떠난 사람입니다. 이 맵을 처음부터 다시 하면 돌아옵니다. 다음 맵의 일행은 그 맵 json 의 party 입니다
##         off [[x, y], ...] 를 함께 적으면, 조작이 돌아온 뒤에도 보는 앞에서 그 점들을 밟고 걸어가 사라집니다
##   pace  거닐거나(stroll), 이야기가 끝나고 제자리(at)로 가거나, 떠나는(off) 빠르기
##   sides {누구: "left" 나 "right"} 그 이야기에서만 이름표와 초상화가 설 쪽. 적지 않으면 주인공은 왼쪽, 나머지는 오른쪽입니다. 카메라가 더 갈 수 없는 구석이라 초상화가 이야기하는 사람을 가릴 때만 적습니다(tests/covers.gd 가 찾음)
##   glint [x, y] 새로 할 이야기가 있는 동안 반짝이는 자리(그 사람 곁의 물건), do 말을 걸 수 있을 때 머리 위에 뜨는 말("빵 사기")
##   같은 id 를 여러 줄 적으면 지금의 때에 맞는 마지막 줄이 그 사람의 모습입니다. 맞는 줄이 없으면 보이지 않습니다. 줄이 바뀌면 보는 앞에서 걸어갑니다.
## looks 의 한 줄: id, at, do 머리 위에 뜨는 말("우물 살펴보기"), up 그 말이 뜨는 높이, reach, glint true 면 반짝임, talk, again
## scenes 의 한 줄: id, talk, 그리고 시작하는 때 하나: open(때가 되면 바로) / in [x0, y0, x1, y1](그 안에 들어서면) / away [x, y, 거리](그 자리에서 이만큼 멀어지면) / with(그 사람이나 살펴볼 것에 말을 걸면) / item(가방에서 그 물건을 골라 쓰면. 그동안 가방의 그 칸이 반짝입니다) / cue(stage 가 cue(이름)을 부르면. 어느 자리에 가야 나오는 것이면 spot [x, y] 도 적어 시험이 그리로 걸어가게 함)
##   start [x, y] `--from=<id>` 로 여기부터 해 볼 때 주인공이 설 자리(맵의 처음이 아닌 데서 시작하는 장면에만 적음)
##   how "bubble" 이면 걸어 다니는 동안 말풍선으로 흐르고, 적지 않으면 조작을 멈추고 대화 창으로 나눕니다. to 는 끝난 뒤 넘어갈 맵(빈 글이면 어두워진 채 unmade 에 적은 한 줄로 끝남)
##   back 끝나기 전에 그만둔 장면(drop)을 다시 시작하면 talk 대신 나오는 대사(다시 온 손님에게는 인사하지 않음)
##   whole true 면 말풍선의 말을 끝까지 다 해야 끝난 것입니다. 적지 않으면 말을 시작할 때 끝난 것으로 칩니다
##   brief true 면 말풍선의 말이 다른 말에 끊겼을 때 나중에 마저 하지 않습니다(그 순간에만 맞는 말)
##   sides folk 의 것과 같습니다
##   profile true 면 앉은 사람(sit)이 북쪽의 사람을 돌아볼 때 등을 보이지 않고 옆얼굴만 돌립니다(둘러앉은 자리)
##   patient true 면 말풍선으로 하던 말이 다 끝난 뒤에 시작합니다. 적지 않으면 하던 말을 그치고 시작합니다(그 말은 장면이 끝난 뒤에 마저 합니다)
## bounds 의 한 줄: in [x0, y0, x1, y1] 이나 ring [x, y, 바닥의 반지름] 밖으로 나가지 못하거나, edge [x, y, 반지름] 안으로 들어가지 못함. say [[누가, 말]](없으면 말없이 막기만 함)
##   맵의 끝에서는 적지 않아도 멈춥니다(Fight.SHORE, 20px 안쪽). 거기서 말도 하게 하려면 그보다 안쪽(24)으로 적습니다
## nudges 의 한 줄: wait 초 동안 이야기가 나아가지 않으면 say 를 말풍선으로 합니다. in [x0, y0, x1, y1] 을 적으면 주인공이 그 안에 있을 때만 합니다. 때와 자리가 맞는 것끼리 돌아가며 나옵니다
##   다음 싸움터까지 걷는 동안에도 합니다(won 에 이긴 싸움의 수를 적음). 걸으며 나누는 말(remarks)이 흐르는 동안에는 기다립니다
##
## 대사의 한 줄: [누가, 말, 말하기 전에 일어나는 일, 볼 쪽]. 뒤의 둘은 없어도 됩니다. 볼 쪽은 사람의 id 나 [x, y] 이고, 적지 않으면 앞서 말한 사람을 봅니다.
## 일은 글이면 stage.act 가 하고, 사전이면 여기서 합니다(happen). 말 없이 일만 있는 줄은 사전 하나로 적습니다.
##   show, hide [id, ...]    put {id: [x, y, 볼 쪽 x, y]} 바로 그 자리에 놓기    go {id: [x, y, 볼 쪽 x, y, 빠르기]} 걸어가기    stride 0~1 주인공이 이번에 걷는 빠르기(go 의 빠르기는 나머지 사람의 것. 적지 않으면 STRIDE)    straight true 주인공이 길 찾기의 칸을 따라 꺾지 않고 곧은 줄로 걷기(사이에 막는 것이 없을 때만)    dress {id: 시트}
##   face {id: 볼 id 나 [x, y]}    motion {id: 동작} 앞에 "-" 를 붙이면 그 동작을 거꾸로 풀고 섭니다    leap [id, ...]
##   blend [id, ...] 이 줄의 put, dress, motion 으로 바뀌는 모습을 앞 모습과 겹쳐 넘깁니다(선 사람이 툭 앉아 있지 않게)
##   view [x, y, 크기, 초] 나 [id, 크기, 초](0초면 장면이 바로 바뀜. 앞의 것에 다섯째 칸 1 을 적으면 처음에 빠르고 갈수록 느려짐) 또는 id 또는 "back"    sound 이름 또는 [이름, dB]    loop {갈래: [소리, dB] 또는 ""} 이어지는 소리(이미 흐르는 소리면 크기만 바꿈)
##   music [곡, dB, 되돌아갈 초, 커지는 초], "map" 맵의 곡, "" 뚝 끊기    soften dB 또는 [dB, true 면 천천히가 아니라 바로] 곡을 그만큼 낮춤(장면이 끝나면 저절로 돌아옴)    hour [때, 초] 하늘빛(daylight.gd)
##   homes [[집, "shut", true, 창 번호(없으면 모두)], [집, "door", true], [집, "light", 0~1, 초], [집, "smoke", 0~1], ...] 창과 문, 불, 굴뚝(homes.gd)
##   props {물건: false 치우기, true 도로 놓기, "그림" 다른 그림으로} 맵의 물건(앉은 사람의 그림에 걸상이 들어 있으면 놓인 걸상을 치움)
##   camp {"gear": [놓아둘 무리, ...], "fire": [크기 0~1, 초]} 야영지(campsite.gd). 적지 않은 무리는 거둡니다    bare true 무기를 내려놓기, false 다시 들기    rest true 하룻밤을 푹 잔 것. 모두의 체력이 다 찹니다
##   mist [짙기 0~1, 초] 숲의 안개(mist.gd). -1 은 그 맵의 짙기로 돌아가기
##   dark [세기 0~1, 초] 화면을 덮거나(1) 걷기(0). 자리를 옮기거나 때가 바뀌는 사이에 씁니다
##   mark 살펴보는 것의 그림(ui/closeup.gd), "" 거두기    glint [x, y] 그 자리의 반짝임, [] 거두기(장면이 끝나면 저절로 거둠)
##   read 장부의 장 을 펼쳐 끝까지 읽기, "" 덮기(ui/ledger.gd)    gain, lose [물건, ...] 가방에 넣기(이미 있으면 그대로), 빼기
##   bubble [누가, 말]    shake 세기    do stage.act 에 넘길 글    wait 초(firm true 면 눌러도 넘어가지 않는 침묵)    still true 면 go 로 보낸 사람이 다 설 때까지
##   words {낱말: 일, ...} 이 줄의 말에서 그 낱말이 찍히는 순간에 하는 일들. 눌러서 말을 한꺼번에 넘기면 그때 모두 합니다. 기다리는 일(wait, still)은 적지 않습니다
## 기다리는 일이 있으면 그동안 대화 창이 닫히고, 공격 키를 누르면 빨리 지나갑니다.

const NEWS := 45.0       # 할 이야기가 남은 사람은 이만큼 더 가까운 것으로 칩니다
const REACH := 116.0            # 말을 걸 수 있는 거리
const WALK := 150.0             # 장면에서 걷는 빠르기
const STRIDE := 0.72            # 장면에서 주인공이 걷는 빠르기(달릴 때의 몫)
const FLAT := ["flop"]          # 누워 있는 동작. 말하는 사람 쪽으로 몸이 돌아가지 않습니다
const STROLL := 76.0            # 거니는 빠르기
const ROOM := 34.0              # 주인공이 서 있는 사람을 뚫고 지나가지 않게 떨어뜨리는 거리
const HUSH := 0.3               # 이보다 오래 기다리는 동안에는 대화 창을 닫아 둡니다
const RUSH := 2.6               # 말이 없는 대목에서 공격 키를 누르면 걸음이 이만큼 빨라집니다
const LOW := Vector2(0, -22)    # 말하는 두 사람의 발에서 여기를 화면의 가운데로 봅니다. 위아래의 띠와 대화 창 사이에 몸이 다 보입니다
const TURN := 0.7               # 말을 걸 수 있던 사람이 제 일로 돌아가기까지
const PAUSE := 0.18             # 말풍선 사이의 틈
const BEHIND := 84.0            # 따라다니는 사람을 처음 놓는 거리
const ASIDE := [100.0, 150.0]   # 이야기하는 동안 따라다니던 사람이 비켜서는, 주인공에게서의 거리
const BODY := Vector2(64, 96)   # 두 사람의 발이 이보다 가까우면 한 사람이 다른 사람을 가립니다
const UNDO := 0.75              # 동작을 거꾸로 푸는 시간

var world: Fight
var stage: Stage
var ledger := Ledger.new()
var glass := Closeup.new()
var panel := TownPanel.new()
var rehearsal := Rehearsal.new()
## 야영지(표의 camp). 야영을 하지 않는 맵에서는 null 입니다.
var camp: Campsite
## id → 사람(Traveler). 지금 보이지 않는 사람도 들어 있습니다.
var folk := {}
## 지금 말을 걸거나 살펴볼 수 있는 사람이나 물건의 줄. 없으면 {} 입니다.
var target := {}
## 지금 나오는 장면의 id. 없으면 "" 입니다.
var playing := ""
## 연출이 정한 카메라의 자리. INF 면 주인공을 따라갑니다.
var gaze := Vector2.INF
var age := 0.0
## 이 맵에서 한 번이라도 말을 걸었는지. 그 뒤로는 머리 위에 누를 키를 적지 않습니다.
var knows := false

var _rules := {}
var _life := 0                  # 맵을 처음으로 되돌릴 때마다 바뀝니다
var _run := 0                   # 맵을 처음으로 되돌리거나 새 장면이 시작될 때마다 바뀝니다. 기다리던 옛 장면은 이것을 보고 그만둡니다
var _chat := 0                  # 말풍선으로 나누는 말의 번호
var _chatting := false
var _rest: Array = []           # 장면의 말풍선(how "bubble")이 다른 말에 끊겨 아직 하지 못한 말들
var _whole := ""                # 그 말들을 다 하면 끝나는 장면의 id
var _flow := {}                  # 그 말들이 적힌 장면
var _fresh := false
var _resumed := false           # 저장한 자리에서 막 열었는지
var _now := {}                  # id → 지금 그 사람의 줄
var _cast: Array[String] = []   # 이 장면에서 말하는 사람들
var _turned := {}               # 장면이 볼 쪽을 정해 둔 사람. 다른 사람이 말해도 돌아보지 않습니다
var _profile := false           # 지금 장면에서 앉은 사람이 등을 보이지 않는지(profile)
var _sent: Array[String] = []   # 장면이 걸어가게 한 사람
var _partner := ""              # 말을 건 상대
var _before := ""               # 앞서 말한 사람
var _road: Array[Vector2] = []  # 장면에서 주인공이 걸어갈 길
var _front := Vector2.ZERO      # 다 걸은 뒤 주인공이 볼 쪽
var _stride := STRIDE           # 그 길을 걷는 빠르기
var _pose := ""                 # 주인공이 되풀이할 동작
var _posed := 0.0
var _skip := false
var _dropped := false           # 지금 장면을 끝난 것으로 적지 않고 그만두는 중(drop)
var _left: Array[String] = []   # 그렇게 그만둔 장면들
var _rush := 1.0
var _off := {}                  # 일행을 떠나 걸어 나가는 중인 사람(gone 의 off)
var _glance := {}               # 주인공을 돌아본 사람 → 남은 시간
var _legs := {}                 # 거니는 사람 → [지금 자리의 차례, 더 쉴 시간]
var _turns := {}                # 돌아가며 하는 말의 차례
var _still := 0.0               # 이야기가 나아가지 않은 시간
var _asked := 0.0
var _heard := {}                # 사람 → 마지막으로 소리를 낸 장
var _pan: Tween
var _close: Tween
var _undo := {}                 # 동작을 거꾸로 푸는 중인 사람
var _lanes := {}                # 표(loop)가 흘려 둔 소리의 갈래 → 그 소리


func _ready() -> void:
	layer = 1
	panel.town = self
	rehearsal.town = self
	add_child(panel)
	add_child(glass)
	add_child(ledger)


## 이 맵이 틀을 쓰고, 싸움도 모두 끝났거나 다음 싸움이 이야기를 기다리는 중인지. 눈싸움 판이 벌어지는 동안에도 이야기는 쉽니다.
func on() -> bool:
	return not _rules.is_empty() and not (world.snowfight and world.snowfight.on()) and (world.fight >= world._data.fights.size() or (not world.fighting and waits(world._data.fights[world.fight])))


## 그 싸움이 앞의 장면(after)이 끝나기를 아직 기다리는지.
func waits(bout: Dictionary) -> bool:
	return bout.has("after") and not did(bout.after)


# --- 준비 ---

func setup(rules: Dictionary) -> void:
	_rules = rules
	_resumed = not Save.opened.is_empty()
	for row: Dictionary in rules.get("folk", []):
		if not folk.has(row.id):
			folk[row.id] = _make(row.id)
	if folk.has("reed") and not world.party.on():      # 리드도 장면에서 연기해야 하므로, 따라다니기만 하는 동행을 바꿉니다
		if world.guest:
			world.guest.queue_free()
		world.guest = folk.reed
	if rules.has("camp"):
		camp = Campsite.new()
		world.people_layer().add_child(camp)
		camp.setup(world, rules.camp)
	stage = load("res://scripts/world/%s.gd" % rules.stage).new() if rules.has("stage") else Stage.new()
	stage.town = self
	stage.world = world
	add_child(stage)
	stage.setup()
	world.way_to(Fight._point(world._data.start), Fight._point(world._data.start))      # 길 찾기의 칸을 미리 만들어, 처음 걸을 때 멈칫하지 않습니다


func _make(id: String) -> Traveler:
	var sizes := {}
	for row in _rows(id):
		sizes[sheet(row)] = Figure.body(sheet(row))
	var who: String = sizes.keys()[0]
	var one := Traveler.new()
	world.people_layer().add_child(one)
	one.setup(world, who)
	one.outfit({"id": id, "side": "us", "near": [0, 0], "far": [0, 0], "legs": 60.0, "size": sizes, "face": [-20, -int(sizes[who][0]), 40], "who": who})
	one.visible = false
	return one


## 그 줄의 사람을 그릴 시트. 아직 그림이 없으면 like, 그것도 없으면 성직자의 것입니다. 시트가 들어오면 저절로 바뀝니다.
static func sheet(row: Dictionary) -> String:
	for who: String in [row.get("who", row.id), row.get("like", "")]:
		if who != "" and Figure.sheet(who, "idle") != null:
			return who
	return "priest"


## 표에 id 라는 장면이나 이야기가 있는지.
static func tells(rules: Dictionary, id: String) -> bool:
	return (rules.get("scenes", []) + rules.get("folk", [])).any(func(row: Dictionary) -> bool: return row.id == id and row.has("talk"))


## id 부터 해 볼 때(--from) 이미 이겨 있을 싸움의 수. 싸움이 이야기 사이에 끼어 있지 않은 맵에서는 모두입니다.
static func beaten(rules: Dictionary, id: String, bouts: Array) -> int:
	if not bouts.any(func(bout: Dictionary) -> bool: return bout.has("after")):
		return bouts.size()
	var rows: Array = (rules.get("scenes", []) + rules.get("folk", [])).filter(func(row: Dictionary) -> bool: return row.id == id and row.has("talk"))
	return mini(rows[0].get("won", 0), bouts.size()) if not rows.is_empty() else 0


## 맵을 열 때 미리 읽을 시트들(ui/loading.gd).
static func files(rules: Dictionary) -> PackedStringArray:
	var wanted := {}
	var worn := {}      # id → 이 맵에서 입는 시트들
	for row: Dictionary in rules.get("folk", []):
		var who: String = row.get("who", row.id)
		worn.get_or_add(row.id, {})[who] = true
		for motion: String in ["idle", "walk", "run", row.get("motion", "idle")]:
			wanted[Figure.DIR % [who, motion]] = true
	for scene: Dictionary in rules.get("scenes", []):
		for line: Variant in scene.get("talk", []):
			var what: Variant = line if line is Dictionary else line[2] if line.size() > 2 else ""
			if not what is Dictionary:
				continue
			for id: String in what.get("dress", {}):
				worn.get_or_add(id, {})[what.dress[id]] = true
				for motion: String in ["idle", "walk", "run"]:
					wanted[Figure.DIR % [what.dress[id], motion]] = true
			for part: Dictionary in [what] + what.get("words", {}).values():
				for id: String in part.get("motion", {}):
					for who: String in worn.get(id, {"hero_bare": true} if id == "hero" else {}):
						wanted[Figure.DIR % [who, part.motion[id].trim_prefix("-")]] = true
			if what.get("read", "") != "":
				for path: String in [Ledger.BOOK, Ledger.SKETCH % what.read, Ledger.ROUGH, Ledger.NEAT]:
					wanted[path] = true
	return PackedStringArray(wanted.keys().filter(func(path: String) -> bool: return ResourceLoader.exists(path)))


func reset() -> void:
	if _rules.is_empty():
		return
	_life += 1
	_run += 1
	_fresh = true
	_rest = []
	_whole = ""
	_left.clear()
	playing = ""
	target = {}
	gaze = Vector2.INF
	_quiet()
	_road.clear()
	_pose = ""
	_rush = 1.0
	_glance.clear()
	_legs.clear()
	_sent.clear()
	_off.clear()
	_still = 0.0
	for tween: Tween in [_pan, _close] + _undo.values():
		if tween:
			tween.kill()
	_undo.clear()
	_hush()
	if camp:
		camp.turn({"gear": [], "fire": [0.0, 0.0]})
	ledger.close(0.0)
	glass.clear()
	panel.shown = []
	world.dialog.close()
	world.ending.zoom = 1.0
	world.ending.dark(0.0)


func _exit_tree() -> void:
	_hush()
	rehearsal.leave()


## 표가 흘려 둔 소리를 모두 그칩니다. 맵을 떠나면 저절로 그칩니다.
func _hush() -> void:
	for lane: String in _lanes:
		Sound.stop_loop(0.6, lane)
	_lanes.clear()
	Sound.soften(0.0)


## 맵에 들어섰거나 이어 하는 자리로 옮긴 뒤의 첫 장. 끝난 것만 보고 모두를 지금의 자리에 놓습니다.
func _pick_up() -> void:
	var here: Array = story().get("here", [])
	if _resumed and here.size() == 3 and here[0] == world.place and on():      # 싸우다가 껐으면 그 싸움을 다시 하는 자리에 이미 서 있습니다
		world.hero.position = Vector2(here[1], here[2])
	_resumed = false
	if _rules.get("bare", false):
		world.hero.sheathe()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from=") and not Passage.crossed():
			_skip_to(arg.trim_prefix("--from="))
	if world.party.on():      # 야영하다가 맵을 처음부터 다시 했으면 감춰 둔 동료들이 있습니다
		for id: String in folk:
			world.party.keep(id, not _left_us(id))
		for mate in world.party.mates:
			mate.visible = true
		world.party.gather()
	for id: String in folk:
		_stand(id, false)
	var states: Array = _rules.get("states", []).filter(holds)
	if not world.fighting and not states.any(func(state: Dictionary) -> bool: return state.has("music")):      # 멈춤 화면에서 맵의 처음으로 돌아왔으면 곡도 처음의 것입니다. 쓰러진 자리에서 바로 다시 시작한 싸움의 곡은 그대로 둡니다
		world.play_map_music()
	for state: Dictionary in states:
		happen(state, _run)
	_sent.clear()
	stage.enter()
	world.cut_to(world._hero_view())
	rehearsal.again()
	for scene: Dictionary in _rules.get("scenes", []):      # 그 장면을 다 보고 다음 맵으로 넘어가는 도중에 껐습니다. 이어서 넘어갑니다
		if scene.has("to") and did(scene.id):
			world.passage._go(scene.to, scene.get("unmade", Passage.UNMADE))


## `-- --map=village_day --from=mill` 은 그 장면이나 이야기의 바로 앞부터 해 보는 인자입니다. 그 앞에 끝나 있어야 할 것과, 표에서 그보다 앞에 있고 저절로 나오는 장면을 끝난 것으로 적습니다.
func _skip_to(id: String) -> void:
	var rows: Array = _rules.get("scenes", []) + _rules.folk.filter(func(row: Dictionary) -> bool: return row.has("talk"))
	var to := rows.find_custom(func(row: Dictionary) -> bool: return row.id == id)
	if to < 0:
		return
	world.remarks.skip()
	if rows[to].has("start"):
		world.hero.position = Fight._point(rows[to].start)
	var over: Array = story().get_or_add("done", {}).get_or_add(world.place, [])
	var need: Array = rows.slice(0, to).filter(func(row: Dictionary) -> bool: return (row.has("open") or row.has("in") or row.has("away")) and not row.has("after")).map(func(row: Dictionary) -> String: return row.id)
	var ask: Array = [id]
	while not ask.is_empty():
		var one: String = ask.pop_back()
		for row: Dictionary in rows:
			if row.id == one:
				ask.append_array([row.after] if row.get("after") is String else row.get("after", []))
		if one != id and not need.has(one):
			need.append(one)
	over.append_array(need.filter(func(one: String) -> bool: return not over.has(one) and not one.contains("/")))


## ids 의 장면과, 그보다 먼저 끝나 있어야 하는 것을 모두 본 것으로 적습니다. 뒤의 싸움부터 해 볼 때(`--fight=`) 맵이 열리는 동안 부릅니다.
func skip(ids: Array) -> void:
	var over: Array = story().get_or_add("done", {}).get_or_add(world.place, [])
	var ask := ids.duplicate()
	while not ask.is_empty():
		var one: String = ask.pop_back()
		if over.has(one) or one.contains("/"):
			continue
		over.append(one)
		for row: Dictionary in _rules.get("scenes", []) + _rules.get("folk", []):
			if row.id == one:
				ask.append_array([row.after] if row.get("after") is String else row.get("after", []))


# --- 어디까지 했는지 ---

## 이 이야기에서 벌어진 일(Passage.tale[chapter]). 맵이 바뀌어도 남고 저장됩니다. stage 가 제 것을 더 적어도 됩니다.
func story() -> Dictionary:
	return world.passage.tale.get_or_add(_rules.get("chapter", "town"), {})


## 그 장면이나 이야기가 끝났는지. 다른 맵의 것은 "맵/id" 로 묻습니다.
func did(id: String) -> bool:
	var parts := id.split("/")
	return story().get("done", {}).get(parts[0] if parts.size() > 1 else world.place, []).has(parts[-1])


## 끝난 것으로 적습니다. 때가 바뀐 사람들은 새 자리로 갑니다.
func mark(id: String) -> void:
	if did(id):
		return
	story().get_or_add("done", {}).get_or_add(world.place, []).append(id)
	story().here = [world.place, roundi(world.hero.position.x), roundi(world.hero.position.y)]
	_still = 0.0
	for one: String in folk:
		if _row(one) != _now.get(one, {}):
			_stand(one, true)
	rehearsal.again()
	world.save.mark()
	stage.finished(id)


## 이야기가 끝난 뒤에 새 쉼터를 지났습니다. 이제는 이야기가 끝난 자리가 아니라 그 쉼터에서 이어 합니다(save.gd).
func move_on() -> void:
	if not _rules.is_empty() and story().get("here", [""])[0] == world.place:
		story().erase("here")


## 그 줄의 때가 맞는지.
func holds(row: Dictionary) -> bool:
	return _all_done(row.get("after", [])) and not (row.has("until") and _all_done(row.until)) and world.fight >= mini(row.get("won", 0), world._data.fights.size())


func _all_done(ids: Variant) -> bool:
	return did(ids) if ids is String else (ids as Array).all(did)


# --- 사람 ---

## id 의 사람. 주인공은 "hero" 입니다. 없으면 null 입니다.
func who(id: String) -> Node2D:
	if id == "hero":
		return world.hero
	var mate := world.party.mate_of(id)
	if mate and mate.visible:
		return mate
	return folk.get(id, world.guest if id == "reed" else null)


## 그 사람이 지금 입은 시트의 이름. 이 맵의 표에 없는 사람이면 그 이름 그대로입니다. 초상화가 차림을 따라 바뀝니다(Faces.LOOKS).
func wearing(id: String) -> String:
	return folk[id].figure.who if folk.has(id) else id


## 함께 걷던 동료(party.gd)와 장면에서 연기하는 사람을 같은 자리에서 바꿔 세웁니다. walking 이면 동료가 되어 다시 따라 걷습니다.
func _trade(id: String, walking: bool) -> void:
	var mate := world.party.mate_of(id)
	if mate == null:
		return
	var one: Traveler = folk[id]
	if mate.visible != walking:
		if walking:
			mate.place(one.position, one.facing)
		else:
			one.put(mate.position)
			one.facing = mate.facing
			one._show()      # 보는 쪽까지 바로 그립니다. 다음 걸음까지 두면 한 장 동안 앞을 봅니다
		mate.visible = walking
		mate.following = walking
	if walking:
		one.visible = false


## 지금의 줄에 party 가 적힌 사람인지. 걸어 다니는 동안에는 함께 걷는 동료가 그 사람입니다.
func _walks(id: String) -> bool:
	return _now.get(id, {}).get("party", false) and world.party.mate_of(id) != null


func _rows(id: String) -> Array:
	return _rules.folk.filter(func(row: Dictionary) -> bool: return row.id == id)


## 그 사람의 지금 줄. 때가 맞는 줄이 없거나 일행을 떠났으면(gone) 비어 있습니다.
func _row(id: String) -> Dictionary:
	var out := {}
	for row: Dictionary in _rules.folk:
		if row.id == id and holds(row):
			out = row
	return {} if out.get("gone", false) else out


func _left_us(id: String) -> bool:
	return _rows(id).any(func(row: Dictionary) -> bool: return row.get("gone", false) and holds(row))


## 일행을 떠나 화면 밖으로 걸어 나가는 중인지.
func leaving(id: String) -> bool:
	return _off.has(id)


## 걸어 나가던 사람을 거둡니다. 보이지 않는 사이에 부릅니다.
func lose(id: String) -> void:
	_off.erase(id)
	folk[id].halt()
	folk[id].visible = false


## 떠난 사람이 보는 앞에서 걸어 나갑니다. 걸어 나갈 길(off)이 적혀 있지 않으면 거짓입니다.
func _walk_off(id: String) -> bool:
	var rows := _rows(id).filter(func(row: Dictionary) -> bool: return row.get("gone", false) and row.has("off") and holds(row))
	if rows.is_empty():
		return false
	var one: Traveler = folk[id]
	var road: Array[Vector2] = []
	road.assign(rows[-1].off.map(Fight._point))
	_off[id] = true
	one.visible = true
	one.motion = ""
	one.gentle = _homing(rows[-1]) < Traveler.SLOW
	one.tread(road, _homing(rows[-1]), func() -> void:
		_off.erase(id)
		one.visible = false)
	return true


## 지금의 줄대로 세웁니다. live 면 보는 앞에서 걸어가고, 아니면 바로 그 자리에 놓습니다.
func _stand(id: String, live: bool) -> void:
	var row := _row(id)
	var before: Dictionary = _now.get(id, {})
	_now[id] = row
	_legs.erase(id)
	_glance.erase(id)
	world.party.keep(id, not _left_us(id))
	if _walks(id):
		if playing == "":      # 장면이 나오는 동안에는 끝난 뒤에(_let_go) 바꿔 세웁니다
			_trade(id, true)
		return
	_trade(id, false)
	var one: Traveler = folk[id]
	var seen := live and one.visible
	_off.erase(id)
	one.visible = not row.is_empty()
	if row.is_empty():
		one.halt()
		one.following = false
		if seen:
			_walk_off(id)
		return
	one.dress(sheet(row))
	if row.has("follow"):
		one.motion = ""
		one.gentle = false
		one.behind = row.follow
		if not seen:
			one.put(Fight._point(row.at) if row.has("at") else world.settle(world.hero.position - world.hero.facing * (BEHIND + one.behind)))
			one.facing = world.hero.facing
		if not before.has("follow") or not live:
			one.tag_along()
		return
	one.following = false
	var at := Fight._point(row.at if row.has("at") else row.stroll[0])
	if seen and one.position.distance_to(at) > 6.0:
		one.motion = ""
		one.gentle = _homing(row) < Traveler.SLOW
		one.walk(at, _homing(row), _settle.bind(id))
		return
	if not seen:
		one.put(at)
	_settle(id)


## 이야기가 끝나고 제자리로 가거나 떠나는 빠르기. 거니는 사람(stroll)의 pace 는 거닐 때의 것입니다.
static func _homing(row: Dictionary) -> float:
	return WALK if row.has("stroll") else row.get("pace", WALK)


## 제자리에서 제 일을 합니다.
func _settle(id: String) -> void:
	var one: Traveler = folk[id]
	var row: Dictionary = _now.get(id, {})
	one.gentle = true
	one.motion = row.get("motion", "")
	if row.has("face"):
		one.facing = Fight._point(row.face).normalized()


## 장면에서 id 를 to 로 보냅니다. 다 가면 front 쪽을 봅니다(적지 않으면 가던 쪽).
func send(id: String, to: Vector2, front := Vector2.ZERO, speed := WALK) -> void:
	if not _sent.has(id):
		_sent.append(id)
	var one := who(id)
	if one == world.hero:
		act_out("hero", "")
		_stride = STRIDE
		_front = front.normalized()
		_road = world.way_to(world.hero.position, to)
	elif one is Traveler:
		one.motion = ""
		one.gentle = speed < Traveler.SLOW
		one.walk(to, speed, func() -> void:
			if front != Vector2.ZERO:
				one.facing = front.normalized())
	elif one:
		(one as Companion).go(to, front.normalized())


## 장면이 보낸 사람들이 모두 다 갔는지.
func arrived() -> bool:
	return _sent.all(func(id: String) -> bool:
		var one := who(id)
		if one == world.hero:
			return _road.is_empty()
		return not one.visible or (one.idle() if one is Traveler else (one as Companion).goal == Vector2.INF))


## one 을 at 쪽으로 돌려세웁니다. 걷는 중이거나, 지금 하는 동작에 그쪽을 보는 그림이 없으면 그대로 둡니다.
func _look_at(one: Node2D, at: Vector2) -> void:
	if one == null or at.distance_to(one.position) < 4.0:
		return
	var way := (at - one.position).normalized()
	var act: String = one.staged if one == world.hero else one.motion if one is Traveler else ""
	if act in FLAT:
		return
	if _profile and act == "sit" and way.y < 0.0:
		way = Vector2(signf(way.x), 0.0)
	if act != "" and one.figure.row_frames(act, way) == 0 and one.figure.row_frames(act, one.facing) > 0:
		return
	if one == world.hero:
		if _road.is_empty():
			world.hero.facing = way
			_front = Vector2.ZERO
	elif not one is Traveler or one.idle():
		one.facing = way


## 볼 쪽 to 는 사람의 id 이거나 방향 [x, y] 입니다.
func _turn(one: Node2D, to: Variant) -> void:
	if to is String:
		if who(to):
			_look_at(one, who(to).position)
	else:
		_look_at(one, one.position + Fight._point(to).normalized() * 100.0)


## id 가 말합니다. 말하는 사람은 앞서 말한 사람을, 듣는 사람들은 말하는 사람을 봅니다.
func _attend(id: String, to: Variant) -> void:
	var one := who(id)
	_turned.erase(id)
	if to is Array or to != "":
		_turn(one, to)
	elif not _stays(id):
		_turn(one, _before if _before != "" and _before != id else _partner if _partner != id and _partner != "" else "hero")
	for other in _cast:
		if other != id and not _turned.has(other) and not _stays(other):
			_look_at(who(other), one.position)
	_before = id


func _stays(id: String) -> bool:
	return _now.get(id, {}).get("still", false)


# --- 매 프레임 ---

func step(dt: float) -> void:
	if _rules.is_empty():
		return
	if _fresh:
		_fresh = false
		_pick_up()
	age += dt
	for one: Traveler in folk.values():
		if one != world.guest:
			one.step(dt * _rush)
		elif _rush > 1.0:      # 동행의 걸음은 Fight 가 이미 한 번 걸렸습니다
			one.step(dt * (_rush - 1.0))
	_noises()
	stage.step(dt)
	if not on():
		_mind_road(dt)
		return
	rehearsal.step()
	_lead_hero(dt)
	_mind_glances(dt)
	_wander(dt)
	target = {}
	if world.over or world.cinema.busy or world.passage.busy:
		return
	_make_room()
	_mind_scenes()
	if world.over:
		return
	target = _nearest()
	if not target.is_empty():
		_notice(target.id, TURN)
	_mind_bounds(dt)
	_mind_nudges(dt)


func _process(_delta: float) -> void:
	panel.queue_redraw()


## 카메라가 볼 자리.
func view() -> Vector2:
	return gaze if gaze != Vector2.INF else world.hero.position + Vector2(0, -50) + world.hero.facing * 26.0


## 장면에서 주인공을 걸리고, 되풀이하는 동작을 흘립니다.
func _lead_hero(dt: float) -> void:
	if not world.over or playing == "":
		return
	while not _road.is_empty() and world.hero.position.distance_to(_road[0]) < 8.0:
		_road.pop_front()
		if _road.is_empty() and _front != Vector2.ZERO:
			world.hero.facing = _front
	world.ending.walk = (_road[0] - world.hero.position).normalized() * minf(_stride * _rush, 1.0) if not _road.is_empty() else Vector2.ZERO
	if _pose != "":
		_posed += dt
		world.hero.staged = _pose
		world.hero.staged_frame = Traveler.beat(_pose, _posed, maxi(world.hero.figure.row_frames(_pose, world.hero.facing), 1))


## id 가 sec 초 동안 주인공을 돌아봅니다. 어디로 가는 중인 사람은 그대로 갑니다.
func _notice(id: String, sec: float) -> void:
	if folk.has(id) and not _walks(id) and not _stays(id) and not folk[id].following and (folk[id].idle() or _now[id].has("stroll")):
		_glance[id] = maxf(_glance.get(id, 0.0), sec)


## 주인공이 곁에 있는 동안에는 주인공을 보고, 떠나면 제 일로 돌아갑니다.
func _mind_glances(dt: float) -> void:
	for id: String in _glance.keys():
		var one: Traveler = folk[id]
		if world.over:
			continue
		_glance[id] -= dt
		if _glance[id] <= 0.0:
			_glance.erase(id)
			if one.idle() and not one.following:
				_settle(id)
		elif not one.following:
			if not one.idle():
				one.halt()      # 거닐던 사람은 멈춰 섭니다
			_look_at(one, world.hero.position)


## stroll 이 있는 사람들이 길을 따라 거닙니다.
func _wander(dt: float) -> void:
	for id: String in _now:
		var row: Dictionary = _now[id]
		var one: Traveler = folk[id]
		if not row.has("stroll") or _glance.has(id) or (world.over and (_sent.has(id) or _cast.has(id))) or not one.idle():
			continue
		var leg: Array = _legs.get_or_add(id, [0, row.stroll[0][2] if row.stroll[0].size() > 2 else 0.0])
		leg[1] -= dt
		if leg[1] > 0.0:
			continue
		leg[0] = (leg[0] + 1) % row.stroll.size()
		var stop: Array = row.stroll[leg[0]]
		leg[1] = stop[2] if stop.size() > 2 else 0.0
		one.gentle = true
		one.walk(Fight._point(stop), row.get("pace", STROLL))


## 동작에 딸린 소리(깎는 소리, 뚜껑을 두드리는 소리). 멀면 작게 들립니다.
func _noises() -> void:
	for id: String in _now:
		var noise: Array = _now[id].get("noise", [])
		if noise.is_empty():
			continue
		var one: Traveler = folk[id]
		var frame: int = one.figure.shown[2] if one.figure.shown[0] == noise[0] else -1
		if (frame in noise[1] if noise[1] is Array else frame == int(noise[1])) and _heard.get(id, -1) != frame and one.visible:
			var far := one.position.distance_to(world.eye())
			if far < 1100.0:
				Sound.play(noise[2], noise[3] - 20.0 * smoothstep(250.0, 1100.0, far))
		_heard[id] = frame


## 서 있는 사람을 뚫고 지나가지 않습니다.
func _make_room() -> void:
	var hero := world.hero
	for one: Traveler in folk.values():
		if not one.visible or one.following:
			continue
		var off := Rules.ground(hero.position - one.position)
		if off.length() < ROOM:
			hero.position = world.settle(one.position + Rules.screen((off.normalized() if off != Vector2.ZERO else Vector2.DOWN) * ROOM))


# --- 말 걸기 ---

## 가장 가까운, 말을 걸거나 살펴볼 수 있는 것. 주인공이 보고 있는 쪽과, 할 이야기가 남은 사람을 조금 먼저 칩니다(줄을 선 사람들 틈에서도 그 사람이 잡힙니다).
func _nearest() -> Dictionary:
	var hero := world.hero
	var best := {}
	var least := INF
	for row: Dictionary in _now.values() + _rules.get("looks", []):
		if row.is_empty() or not _speaks(row):
			continue
		var at: Vector2 = folk[row.id].position if folk.has(row.id) else Fight._point(row.at)
		var gap := Rules.span(at - hero.position)
		if gap > row.get("reach", REACH):
			continue
		gap -= 30.0 * hero.facing.dot((at - hero.position).normalized()) + (NEWS if news(row) else 0.0)
		if gap < least:
			least = gap
			best = row
	return best


## 말을 걸 수 있는지. 따라다니는 사람은 늘 곁에 있으므로, 새로 할 이야기가 있을 때만입니다.
func _speaks(row: Dictionary) -> bool:
	if folk.has(row.id):
		if not folk[row.id].visible:
			return false
		return news(row) or (row.has("again") and not row.has("follow"))
	return holds(row) and (news(row) or row.has("again"))


## 아직 듣지 않은 이야기가 있는지.
func news(row: Dictionary) -> bool:
	return (row.has("talk") and not did(row.id)) or not _with(row.id).is_empty()


func _with(id: String) -> Dictionary:
	for scene: Dictionary in _rules.get("scenes", []):
		if scene.get("with", "") == id and not did(scene.id) and holds(scene):
			return scene
	return {}


## 무기를 쓰지 않는 때인지. 마을에서는 늘 그렇고, 넷이 함께 걷는 길에서는 무기를 내려놓고 쉬는 동안뿐입니다.
func rests() -> bool:
	return on() and (not world.party.on() or world.hero.held == "")


## 공격 키가 말을 거는 키인지. 무기를 든 채 걷는 길에서는 말을 걸 상대가 곁에 있거나 장면이 나오는 동안에만 그렇고, 아니면 여느 때처럼 휘두릅니다.
func hears() -> bool:
	return rests() or (on() and (world.over or not target.is_empty()))


## 공격 키를 눌렀습니다.
func press() -> void:
	if ledger.up:
		ledger.press()
		return
	if stage.key("attack"):
		return
	if world.over:
		_skip = true
		_rush = RUSH
		return
	if target.is_empty():
		return
	var row := target
	knows = true
	if stage.press(row.id):
		return
	var scene := _with(row.id)
	if not scene.is_empty():
		play(scene)
	elif news(row):
		play({"id": row.id, "talk": row.talk, "with": row.id, "sides": row.get("sides", {})})
	elif row.has("again"):
		chat(_again(row))


## 가방에서 그 물건을 고르면 시작할 장면이 있는지. 가방의 칸이 반짝이고, 안내 창(coach.gd)이 가방을 열라고 합니다.
func wants(item: String) -> bool:
	return on() and not world.over and not _by_item(item).is_empty() and world.hero.bag.count(item) > 0


## 가방에서 그 물건을 골라 썼습니다.
func use(item: String) -> void:
	if wants(item):
		play(_by_item(item))


## 가방에 지금 이야기에 필요한 물건이 있는지. 화면의 가방 칸이 일렁입니다.
func calls() -> bool:
	return _rules.get("scenes", []).any(func(scene: Dictionary) -> bool: return scene.has("item") and wants(scene.item))


func _by_item(item: String) -> Dictionary:
	for scene: Dictionary in _rules.get("scenes", []):
		if scene.get("item", "") == item and not did(scene.id) and holds(scene):
			return scene
	return {}


## 말풍선으로 하던 말이 없는지.
func quiet() -> bool:
	return not _chatting and _rest.is_empty()


## 다시 말을 걸었을 때의 말. 글이 여럿이면 돌아가며 하나씩 합니다.
func _again(row: Dictionary) -> Array:
	var said: Variant = row.again
	if said is Array and said[0] is Array:
		return said
	if said is Array:
		_turns[row.id] = _turns.get(row.id, -1) + 1
		said = said[_turns[row.id] % said.size()]
	return [[row.id if folk.has(row.id) else "hero", said]]


## 돌아다니는 동안 말풍선으로 차례차례 말합니다. 끝까지 했으면 true 이고, 그 사이 다른 말이나 장면이 시작되면 거기서 그칩니다.
## keep 이면 하다 만 말부터 나중에 마저 합니다.
func chat(lines: Array, keep := false) -> bool:
	_quiet()
	var mine := _chat
	var run := _run
	var life := _life
	_chatting = true
	for i in lines.size():
		var line: Array = lines[i]
		var done: bool = line.size() < 3 or await happen(line[2], run)
		var one := who(line[0])
		if done and mine == _chat and one and one.visible:
			var sec := Speech.reading(line[1])
			_notice(line[0], sec + 0.4)
			say(line[0], line[1])
			sec += PAUSE
			while sec > 0.0 and mine == _chat and await _frame(run):
				sec -= _tick()
			done = sec <= PAUSE      # 말은 다 보였습니다
		if not done or mine != _chat:
			if keep and life == _life:
				_rest = lines.slice(i + int(done))
			return false
	_chatting = false
	return true


## 말풍선으로 하던 말을 그칩니다.
func _quiet() -> void:
	_chat += 1
	_chatting = false
	world.speech.clear()


# --- 장면 ---

func _mind_scenes() -> void:
	if not _rest.is_empty() and not _chatting:
		var rest := _rest
		_rest = []
		if holds(_flow):
			_say_all(rest)
		else:      # 끊긴 사이에 때가 지난 말입니다(밥 먹으라고 부르던 말을 다음 날 아침에 잇지 않습니다)
			_whole = ""
	for scene: Dictionary in _rules.get("scenes", []):
		if did(scene.id) or not holds(scene):
			continue
		if not _due(scene) or (scene.get("patient", false) and not quiet()):
			continue
		if scene.get("how", "") != "bubble":
			play(scene)
			return
		if not _chatting:      # 앞의 말이 다 끝난 뒤에 합니다
			_murmur(scene)


## 걸어 다니는 동안 말풍선으로 흐르는 장면.
func _murmur(scene: Dictionary) -> void:
	_flow = scene
	if scene.get("whole", false):
		_whole = scene.id
	else:
		mark(scene.id)
	if scene.get("brief", false):
		chat(scene.talk)
	else:
		_say_all(scene.talk)


func _say_all(lines: Array) -> void:
	if await chat(lines, true) and _whole != "":
		var id := _whole
		_whole = ""
		mark(id)


## 누르지 않아도 지금 저절로 시작할 장면인지.
func _due(scene: Dictionary) -> bool:
	var at := world.hero.position
	if scene.has("in"):
		var area: Array = scene["in"]
		return Rect2(area[0], area[1], area[2] - area[0], area[3] - area[1]).has_point(at)
	if scene.has("away"):
		return at.distance_to(Fight._point(scene.away)) > scene.away[2]
	return scene.get("open", false)


## stage 가 정한 순간에 시작하는 장면입니다(cue). 때가 맞지 않으면 아무 일도 없습니다.
func cue(what: String) -> void:
	for scene: Dictionary in _rules.get("scenes", []):
		if scene.get("cue", "") == what and not did(scene.id) and holds(scene):
			if scene.get("how", "") == "bubble":
				_murmur(scene)
			else:
				play(scene)
			return


## 지금 장면을 끝난 것으로 적지 않고 여기서 그만둡니다(가게에서 사지 않고 나올 때). 다시 말을 걸면 처음부터 나옵니다.
func drop() -> void:
	_dropped = true
	_left.append(playing)


## 조작을 멈추고 장면을 틉니다. 끝난 자리에서 저절로 시작할 장면이 있으면 바로 잇습니다.
func play(scene: Dictionary) -> void:
	_run += 1
	var run := _run
	_dropped = false
	_quiet()
	world.over = true
	world.hero.enter("idle")
	world.ending.walk = Vector2.ZERO
	world.cinema.open(0.4)
	for id: String in folk:
		if _walks(id):
			_trade(id, false)
	for id: String in folk:
		if not _off.has(id):      # 떠나는 사람은 그대로 걸어갑니다
			folk[id].halt()
			folk[id].following = false
	world.coat.step(0.0)      # 대신 선 사람에게도 쌓인 눈을 바로 입힙니다. 다음 걸음까지 두면 한두 장 동안 눈이 벗겨집니다
	while not scene.is_empty():
		playing = scene.id
		rehearsal.again()
		_partner = scene.get("with", "")
		_before = ""
		_profile = scene.get("profile", false)
		world.dialog.sides = scene.get("sides", {})
		_turned.clear()
		_cast.assign([])
		var lines: Array = scene.back if scene.has("back") and _left.has(scene.id) else scene.get("talk", [])
		for line: Variant in lines:
			if line is Array and not _cast.has(line[0]):
				_cast.append(line[0])
		if _partner != "":
			var at: Vector2 = who(_partner).position if who(_partner) else _spot(_partner)
			look((world.hero.position + at) * 0.5 + LOW, 0.6)
			_look_at(world.hero, at)
			_step_aside(at)
		if not await tell(lines, run):
			return
		if _dropped:
			break
		mark(scene.id)
		if scene.has("to"):
			world.passage._go(scene.to, scene.get("unmade", Passage.UNMADE))
			return
		scene = _following()
	_let_go()


## 따라다니던 사람들이 at 에 있는 상대와 주인공을 가리고 있으면 곁으로 비켜섭니다.
func _step_aside(at: Vector2) -> void:
	var hero := world.hero.position
	var taken: Array[Vector2] = [hero, at]
	var trails := func(id: String) -> bool: return _now[id].has("follow") or _walks(id)
	for id: String in folk:
		if folk[id].visible and not trails.call(id):
			taken.append(folk[id].position)
	for id: String in folk:
		var one: Traveler = folk[id]
		if not one.visible or not trails.call(id):
			continue
		var spot := one.position
		if _hides(spot, taken):
			var least := INF
			for i in 32:
				var to := hero + Rules.screen(Vector2.from_angle(TAU * i / 16.0) * ASIDE[i / 16])
				if not _hides(to, taken) and to.distance_to(one.position) < least and world.settle(to).distance_to(to) < 1.0 and world.open_line(hero, to):
					least = to.distance_to(one.position)
					spot = to
			send(id, spot, at - spot)
		else:
			_look_at(one, at)
		taken.append(spot)


static func _hides(at: Vector2, taken: Array[Vector2]) -> bool:
	return taken.any(func(other: Vector2) -> bool: return absf(at.x - other.x) < BODY.x and absf(at.y - other.y) < BODY.y)


## 바로 이어서 나올 장면.
func _following() -> Dictionary:
	for scene: Dictionary in _rules.get("scenes", []):
		if _due(scene) and scene.get("how", "") != "bubble" and not did(scene.id) and holds(scene):
			return scene
	return {}


## 살펴볼 것의 자리.
func _spot(id: String) -> Vector2:
	for row: Dictionary in _rules.get("looks", []):
		if row.id == id and holds(row):
			return Fight._point(row.at)
	return world.hero.position


## 조작을 돌려줍니다. 장면에 나온 사람들은 제자리로 돌아갑니다.
func _let_go() -> void:
	playing = ""
	world.dialog.close()
	world.dialog.sides = {}
	glass.look("")
	panel.shown = []
	Sound.soften(0.0)
	world.cinema.close(0.35)
	world.ending.walk = Vector2.ZERO
	world.over = false
	world.hero.staged = ""
	_pose = ""
	_road.clear()
	_rush = 1.0
	look_back()
	for id: String in folk:
		if _walks(id):
			_trade(id, true)
		elif _now[id].is_empty():      # 장면에만 나온 사람입니다
			folk[id].visible = _off.has(id)
		elif folk[id].visible and (_now[id].has("follow") or _sent.has(id) or _cast.has(id) or _turned.has(id)):
			_come_home(id)
	world.coat.step(0.0)
	_sent.clear()
	_cast.clear()
	_turned.clear()


func _come_home(id: String) -> void:
	var row: Dictionary = _now[id]
	var one: Traveler = folk[id]
	if row.has("follow"):
		one.tag_along()
	elif row.has("at") and one.position.distance_to(Fight._point(row.at)) > 6.0:
		one.gentle = _homing(row) < Traveler.SLOW
		one.motion = ""
		one.walk(Fight._point(row.at), _homing(row), _settle.bind(id))
	elif _stays(id):
		_settle(id)
	elif not row.has("stroll"):
		_glance[id] = TURN      # 잠깐 더 보고 제 일로 돌아갑니다


## 대화 창으로 차례차례 말합니다. 다 했으면 true, 그 사이 맵이 처음으로 돌아갔으면 false 입니다.
func tell(lines: Array, run: int) -> bool:
	for line: Variant in lines:
		_rush = 1.0
		if line is Dictionary:
			if not await happen(line, run):
				return false
			if _dropped:
				return true
			continue
		if line.size() > 2 and not await happen(line[2], run):
			return false
		if not _cast.has(line[0]):
			_cast.append(line[0])
		_attend(line[0], line[3] if line.size() > 3 else "")
		world.dialog.say(line[0], line[1])
		var beats := _beats(line)
		while not world.dialog.passed or not beats.is_empty():
			if not beats.is_empty() and (world.dialog.passed or world.dialog.said() >= beats[0][0]):
				if not await happen(beats.pop_front()[1], run):
					return false
			elif not await _frame(run):
				return false
	_rush = 1.0
	world.dialog.close()
	return true


## 대사 한 줄의 낱말에 맞춘 일(words)들을 [그 낱말이 찍히기까지의 글자 수, 일] 로, 말하는 차례대로.
static func _beats(line: Array) -> Array:
	var out := []
	if line.size() > 2 and line[2] is Dictionary:
		for word: String in line[2].get("words", {}):
			out.append([maxi((line[1] as String).find(word), 0) + 1, line[2].words[word]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


## 표에 적은 일을 합니다. 글이면 stage 가 합니다.
func happen(what: Variant, run: int) -> bool:
	if what is String:
		return what == "" or await stage.act(what, run)
	for id: String in what.get("show", []):
		folk[id].visible = true
	for id: String in what.get("hide", []):
		folk[id].visible = false
	for id: String in what.get("blend", []):
		stage.fade_out(who(id))
	for id: String in what.get("put", {}):
		_put(id, what.put[id])
	for id: String in what.get("dress", {}):
		_dress(id, what.dress[id])
	for id: String in what.get("go", {}):
		var to: Array = what.go[id]
		send(id, Fight._point(to), Vector2(to[2], to[3]) if to.size() > 3 else Vector2.ZERO, to[4] if to.size() > 4 else WALK)
	_stride = what.get("stride", _stride)
	if what.get("straight", false) and not _road.is_empty():
		_road = [_road[-1]]
	for id: String in what.get("face", {}):
		_turned[id] = true
		_turn(who(id), what.face[id])
	for id: String in what.get("motion", {}):
		act_out(id, what.motion[id])
	for id: String in what.get("blend", []):
		stage.fade_in(who(id))
	for id: String in what.get("leap", []):
		if id == "hero":
			world.hero.hop()
		else:
			folk[id].leap(folk[id].position, Callable(), 26.0, 0.28)
	if what.has("view"):
		_see(what.view)
	if what.has("hour"):
		world.daylight.turn(what.hour[0], what.hour[1] if what.hour.size() > 1 else 0.0)
	for row: Array in what.get("homes", []):
		match row[1]:
			"shut":
				world.homes.shut(row[0], row[2], row[3] if row.size() > 3 else -1)
			"door":
				world.homes.door(row[0], row[2])
			"light":
				world.homes.light(row[0], row[2], row[3] if row.size() > 3 else 0.0)
			"smoke":
				world.homes.smoke(row[0], row[2])
	for kind: String in what.get("props", {}):
		_swap(kind, what.props[kind])
	if what.has("camp"):
		camp.turn(what.camp)
	if what.has("bare"):
		if what.bare:
			world.hero.sheathe()
		elif world.hero.held == "" and world.hero.sheathed != "":
			world.hero.wield(world.hero.sheathed)
	if what.get("rest", false):
		world.hero.hp = Rules.HERO.hp
		for mate in world.party.mates:
			mate.hp = mate.rules.hp
	if what.has("mist") and world.mist:
		world.mist.turn(what.mist[0], what.mist[1])
	if what.has("dark"):
		world.ending.dark(what.dark[0], what.dark[1])
	for item: String in what.get("gain", []):
		if world.hero.bag.count(item) == 0:
			world.hero.bag.add(item)
	for item: String in what.get("lose", []):
		world.hero.bag.take(item)
	for lane: String in what.get("loop", {}):
		if what.loop[lane] is Array and _lanes.get(lane, "") == what.loop[lane][0]:
			Sound.level(lane, what.loop[lane][1])
		elif what.loop[lane] is Array:
			Sound.loop(what.loop[lane][0], what.loop[lane][1], lane)
			_lanes[lane] = what.loop[lane][0]
		else:
			Sound.stop_loop(1.2, lane)
			_lanes.erase(lane)
	if what.has("sound"):
		Sound.play(what.sound if what.sound is String else what.sound[0], 0.0 if what.sound is String else what.sound[1])
	if what.has("music"):
		if what.music is Array:
			world.play_tune(what.music, what.music[3] if what.music.size() > 3 else 0.6)
		elif what.music == "map":
			world.play_map_music()
		else:
			Sound.stop_music(0.05)
	if what.has("soften"):
		if what.soften is Array:
			Sound.soften(what.soften[0], what.soften[1])
		else:
			Sound.soften(what.soften)
	if what.has("mark"):
		glass.look(what.mark)
	if what.has("glint"):
		panel.shown = what.glint
	if what.has("shake"):
		world.shake(what.shake)
	if what.has("bubble"):
		say(what.bubble[0], what.bubble[1])
	if what.has("do") and not await stage.act(what["do"], run):
		return false
	if what.has("read") and not await _read(what.read, run):
		return false
	if what.get("still", false) and not await until(arrived, 5.0, run):
		return false
	return await wait(what.get("wait", 0.0), run, what.get("firm", false))


## id 에게 동작을 시킵니다. "" 이면 그냥 섭니다. 시트가 없는 동작이면 선 모습 그대로입니다.
func act_out(id: String, motion: String) -> void:
	if _undo.has(id):
		_undo[id].kill()
		_undo.erase(id)
	if motion.begins_with("-") and folk.has(id):
		_unfold(folk[id], motion.trim_prefix("-"))
	elif id == "hero":
		_pose = motion if world.hero.figure.columns(motion) > 0 else ""
		_posed = 0.0
		if _pose == "":
			world.hero.staged = ""
		elif world.hero.staged != "" and world.hero.figure.row_frames(world.hero.staged, world.hero.facing) == 0:
			world.hero.staged = _pose      # 막 돌아선 쪽에는 하던 동작의 그림이 없습니다. 다음 장까지 기다리면 한 장 동안 사라집니다
			world.hero.staged_frame = 0
	elif folk.has(id):
		folk[id].motion = motion
		folk[id].hold = -1


## 숙인 고개를 들듯이, 다 한 동작을 거꾸로 풀고 섭니다. 앉은 채 제 일을 하던 사람(still)은 그 일을 이어서 합니다.
func _unfold(one: Traveler, act: String) -> void:
	var many := maxi(one.figure.row_frames(act, one.facing), 1)
	one.motion = act
	one.hold = many - 1
	var back := create_tween()
	back.tween_property(one, "hold", 0, UNDO)
	back.tween_callback(func() -> void:
		one.motion = _now[one.id].get("motion", "") if _stays(one.id) else ""
		one.hold = -1)
	_undo[one.id] = back


## 걸리지 않고 바로 그 자리에 세웁니다(화면이 바뀌거나 장부가 가린 사이에).
func _put(id: String, to: Array) -> void:
	var one := who(id)
	var at := Fight._point(to)
	if one == world.hero:
		_road.clear()
		one.position = at
	else:
		(one as Traveler).put(at)
		if not _sent.has(id):
			_sent.append(id)
	if to.size() > 3:
		one.facing = Vector2(to[2], to[3]).normalized()


## 맵의 물건을 치우거나(false) 도로 놓거나(true), 같은 크기의 다른 그림으로 바꿉니다. 지나가지 못하는 자리는 그대로입니다.
func _swap(kind: String, to: Variant) -> void:
	for prop in world.props:
		if prop.kind == kind:
			prop.visible = to is String or to
			if to is String:
				prop.wear_picture(load(Prop.DIR % (to + ".png")))


## 시트를 갈아입힙니다. 아직 없는 시트면 그대로 둡니다.
func _dress(id: String, name: String) -> void:
	var one: Traveler = folk[id]
	if Figure.sheet(name, "idle") != null or Figure.sheet(name, "walk") != null:
		one._sizes[name] = one._sizes.get(name, Figure.body(name))
		one.dress(name)


## 장부의 그 장을 펼치고, 다 읽어 넘길 때까지 기다립니다. "" 이면 덮습니다.
func _read(page: String, run: int) -> bool:
	world.dialog.close()
	if page == "":
		ledger.close()
		return true
	ledger.open(page)
	while not ledger.passed:
		if not await _frame(run):
			return false
	return true


## 말풍선 하나. 대화 창과 함께 띄워도 됩니다.
func say(id: String, text: String) -> void:
	world.speech.say(who(id), text, 0.01, Speech.reading(text), "" if id == "hero" else Names.tag(id))


# --- 카메라 ---

func _see(what: Variant) -> void:
	if what is Array and what[0] is String:
		look(who(what[0]).position + LOW, what[2] if what.size() > 2 else 0.8, what[1] if what.size() > 1 else 1.0)
	elif what is Array:
		look(Fight._point(what), what[3] if what.size() > 3 else 0.9, what[2] if what.size() > 2 else 1.0, what.size() > 4)
	elif what == "back":
		look_back()
	else:
		look(who(what).position + LOW, 0.8, world.ending.zoom)


## 카메라를 sec 초에 걸쳐 at 으로 옮깁니다. 0초면 장면이 바뀌듯 바로 옮깁니다. trailing 이면 처음에 빠르고 갈수록 느려집니다(걷는 사람을 따라가다가 놓아주며 오래 물러나는 그림).
func look(at: Vector2, sec := 0.8, size := 1.0, trailing := false) -> void:
	if _pan:
		_pan.kill()
	if sec <= 0.0:
		if _close:
			_close.kill()
		gaze = at
		world.ending.zoom = size
		world.cut_to(at)
		return
	if gaze == Vector2.INF:
		gaze = world.eye()
	_pan = create_tween()
	_pan.tween_property(self, "gaze", at, sec).set_trans(Tween.TRANS_QUAD if trailing else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if trailing else Tween.EASE_IN_OUT)
	zoom(size, sec, trailing)


## 이야기가 카메라의 자리를 정해 두었는지. 아니면 주인공을 따라갑니다.
func framed() -> bool:
	return gaze != Vector2.INF


## 카메라를 주인공에게 돌려줍니다. 멀리 가 있었으면 천천히 돌아옵니다.
func look_back(sec := 0.6) -> void:
	if _pan:
		_pan.kill()
	zoom(1.0, sec)
	if gaze == Vector2.INF:
		return
	var from := gaze
	if from.distance_to(world.hero.position) < 420.0:
		gaze = Vector2.INF
		return
	_pan = create_tween()
	_pan.tween_method(func(x: float) -> void:
		gaze = from.lerp(world.hero.position + Vector2(0, -50) + world.hero.facing * 26.0, x), 0.0, 1.0, sec).set_trans(Tween.TRANS_SINE)
	_pan.tween_callback(func() -> void: gaze = Vector2.INF)


func zoom(size: float, sec: float, trailing := false) -> void:
	if _close:
		_close.kill()
	_close = create_tween()
	_close.tween_property(world.ending, "zoom", size, sec).set_trans(Tween.TRANS_QUAD if trailing else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if trailing else Tween.EASE_IN_OUT)


# --- 기다리기 ---

## sec 초 기다립니다. 공격 키를 누르면 바로 지나가고, firm 이면 끝까지 기다립니다(일부러 두는 침묵).
func wait(sec: float, run: int, firm := false) -> bool:
	if sec > HUSH:
		world.dialog.close()
	_skip = false
	while sec > 0.0 and (firm or not _skip):
		if not await _frame(run):
			return false
		sec -= _tick()
	return run == _run


## done 이 되거나 sec 초가 지날 때까지 기다립니다.
func until(done: Callable, sec: float, run: int) -> bool:
	if sec > HUSH and not done.call():
		world.dialog.close()
	while sec > 0.0 and not done.call():
		if not await _frame(run):
			return false
		sec -= _tick() * _rush
	return run == _run


func _frame(run: int) -> bool:
	if not is_inside_tree():
		return false
	await get_tree().process_frame
	return run == _run and is_inside_tree()      # 말하는 동안 맵을 떠났을 수 있습니다


## 한 장에 지난 시간. 멈춤 화면에서는 가지 않습니다.
func _tick() -> float:
	return 0.0 if get_tree().paused else minf(get_process_delta_time(), 1.0 / 30.0)


# --- 넘지 못하는 자리와 귀띔 ---

## at 에서 그 줄(bounds)을 넘지 않는 가장 가까운 자리. 넘지 않았으면 at 그대로입니다. 시험도 이것으로 셈하고, 땅의 가장자리를 세는 tools/art/hems.py 에는 같은 셈이 따로 있습니다.
static func kept(rule: Dictionary, at: Vector2) -> Vector2:
	if rule.has("in"):
		return at.clamp(Vector2(rule["in"][0], rule["in"][1]), Vector2(rule["in"][2], rule["in"][3]))
	if rule.has("ring"):
		var middle := Vector2(rule.ring[0], rule.ring[1])
		return middle + Rules.screen(Rules.ground(at - middle).limit_length(rule.ring[2]))
	var off := at - Vector2(rule.edge[0], rule.edge[1])
	return at - off + (off.normalized() if off != Vector2.ZERO else Vector2.LEFT) * float(rule.edge[2]) if off.length() < rule.edge[2] else at


func _mind_bounds(dt: float) -> void:
	_asked = maxf(0.0, _asked - dt)
	for rule: Dictionary in _rules.get("bounds", []):
		if not holds(rule):
			continue
		var to := kept(rule, world.hero.position)
		if to.distance_to(world.hero.position) < 0.5:
			continue
		world.hero.position = world.settle(to)
		if _asked <= 0.0 and quiet() and not world.remarks.talking() and rule.has("say"):      # 다른 말이 흐르는 동안에는 끊지 않고 막기만 합니다
			_asked = 3.4
			chat(rule.say)


## 다음 싸움이 남아 있는 길에서는 이야기가 쉬지만, 거기서도 왔던 길로 되돌아가려 하거나 갈 곳을 몰라 헤맬 수 있습니다. 싸우거나 장면을 보고 나면 처음부터 다시 셉니다.
func _mind_road(dt: float) -> void:
	if world.fighting or world.over or world.cinema.busy or world.passage.busy or not world.hero.alive() or (world.snowfight and world.snowfight.on()):
		_still = 0.0
	else:
		_mind_bounds(dt)
		_mind_nudges(dt)


func _mind_nudges(dt: float) -> void:
	if _chatting or world.remarks.talking():
		return
	_still += dt
	var due: Array = _rules.get("nudges", []).filter(func(rule: Dictionary) -> bool: return _still > rule.wait and holds(rule) and (not rule.has("in") or _due(rule)))
	if due.is_empty():
		return
	_still = 0.0
	_turns.nudge = _turns.get("nudge", -1) + 1
	chat(due[_turns.nudge % due.size()].say)
