class_name Save
extends Node
## 저장과 이어하기. 기록은 하나이고 저절로 저장됩니다. Fight 에 하나씩 딸려 세상을 지켜보다가, 이어 할 자리가 바뀌면 파일에 적습니다.
## 맵과 장면의 이름은 모르므로, 새 맵이나 새 장면을 만들 때 따로 부를 것이 없습니다. 장면은 시작하는 그 프레임에 world.over 를 켜거나 cinema 를 열기만 하면 됩니다.
##
## 저장하는 때: 맵에 들어섰을 때와, _place 가 적는 것이 하나라도 바뀌었을 때(싸움이 넘어감, 싸움 앞에 닿음, 쉼터를 지남, 가방을 챙김, 대검을 쥠, 방에서 무엇을 찾음, 막은 더미를 태움, 장면을 다 봄, 나룻배를 한 번 건넘, 길에서 말을 나눔).
## 장면이 나오거나 쓰러져 있는 동안에는 기다립니다. 그래서 장면 도중에 끄면 그 장면부터 다시 봅니다:
## 맵이 열리며 나오는 장면은 맵에 들어선 때부터, 이기자마자 이어지는 장면은 이긴 순간(won)부터 다시 흐르게 합니다. 이긴 싸움을 또 하지는 않습니다.
##
## 이어하기: 시작 화면이 open(read()) 뒤에 게임을 엽니다. 쓰러졌을 때 다시 하는 자리(Fight._retry)에 서고 체력은 가득 찹니다. 가방은 저장한 그대로입니다.
##
## 칸을 더할 때: 맵을 넘어 들고 다니는 것(무기, 돈, 물건)은 passage.gd 의 belongings 와 unpack 에 한 줄씩 적으면 저장에도 들어갑니다.
## 이 맵에서 벌어진 일이면 여기의 FIELDS 와 _place, _resume 에 한 줄씩 적습니다. Vector2 나 정수 열쇠도 그대로 돌아옵니다(객체는 담지 못합니다).
## 파일에 없는 칸은 FIELDS 의 처음 값이 되므로 VERSION 은 그대로 둡니다. 있던 칸의 뜻이나 맵 json 의 싸움 차례가 바뀌어 옛 기록을 쓸 수 없을 때만 올립니다.

const VERSION := 1
const FILE := "user://save.dat"
const TEST_FILE := "user://save_test_%d.dat"
const FIELDS := {
	"version": 0,
	"map": "",
	"entry": {},         # 이 맵에 들어설 때의 짐(Passage.brought). 멈춤 화면의 "처음부터"가 이것으로 되돌립니다
	"goods": {},         # 지금의 짐(Passage.belongings)
	"fight": 0,          # 지금(또는 다음) 싸움
	"won": false,        # 그 싸움을 이긴 순간인지. 뒤에 이어질 장면이 남아 있을 수 있습니다
	"met": false,        # 그 싸움 앞에 이미 닿았는지. 닿기 전이면 맵의 처음에서 이어집니다
	"camp": -1,          # 마지막으로 지난 쉼터(맵 json 의 camps 의 차례)
	"packed": false,
	"armed": false,
	"door": false,       # 잠긴 문이 열려 있는지
	"begun": false,      # 맵이 열리며 나오는 장면이 있으면 그것까지 다 보고 움직일 수 있게 됐는지
	"seen": {},          # 이미 본 장면(Fight._seen)
	"taken": [],         # 이미 주운 물건이 놓여 있던 자리
	"found": [],         # 뒤지는 방에서 이미 찾은 것(Finds.found)
	"burnt": false,      # 길을 막은 더미가 타서 트였는지(Barricade.open)
	"fallen": [],        # 몰래 지나가는 굴이나 넓은 길에서 이미 쓰러뜨린 적의 차례
	"said": [],          # 걷다가 이미 나눈 말의 차례(Remarks.heard). 이것만 바뀌었을 때는 저장했다는 표시를 띄우지 않습니다
	"hour": 0,           # 걸어서 닿은 하루의 때(Daylight.reached). 쉼터는 싸움터보다 앞에 있어, 적지 않으면 해가 되돌아갑니다. 이것도 바뀌었다고 저장했다는 표시를 띄우지는 않습니다
	"tale": {},          # 여정에서 벌어진 일(Passage.tale). 짐(goods)에도 들어 있고 그것으로 이어 합니다. 여기에는 바뀐 것을 알아채고 저장하려고 적습니다
}

## 시작 화면이 연 기록. 게임이 열리면 이어하고 비웁니다.
static var opened := {}

var world: Fight
var _kept := {}          # 마지막으로 저장한 _place
var _fight := 0          # 마지막으로 조작할 수 있던 때의 싸움과, 그때까지 본 장면
var _seen := {}
var _met := false
var _begun := false
var _fallen := []
var _said := []
var _hour := 0


## 저장할 파일. 조각만 열어 해 보는 판(-- --map=... 등)과 시험은 플레이어의 기록을 읽지도 쓰지도 않으므로 "" 입니다.
## 시작 화면부터 하는 시험(--title, --save, --journey)만 제 파일을 따로 씁니다. 여러 시험이 함께 돌아도 섞이지 않게 이름에 프로세스 번호가 들어갑니다.
static func path() -> String:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		return "" if OS.has_environment("BLACKSMITH_TEST") or DisplayServer.get_name() == "headless" else FILE
	if ("--title" in args or "--save" in args or "--journey" in args) and not Array(args).any(func(arg: String) -> bool: return arg.begins_with("--map=")):
		return TEST_FILE % OS.get_process_id()
	return ""


## 저장한 기록. 없거나, 깨졌거나, 판이 다르거나, 그 맵이 사라졌으면 {} 입니다.
static func read() -> Dictionary:
	var at := path()
	if at == "" or not FileAccess.file_exists(at):
		return {}
	var parts := FileAccess.get_file_as_string(at).split("\n", true, 1)      # 첫 줄은 뒤의 글이 온전한지 보는 값입니다
	var json := JSON.new()
	if parts.size() < 2 or parts[0] != parts[1].md5_text() or json.parse(parts[1]) != OK:
		return {}
	var got: Variant = JSON.to_native(json.data)
	if not got is Dictionary or got.get("version", 0) != VERSION or not FileAccess.file_exists(Fight.MAP % got.get("map", "")):
		return {}
	return (got as Dictionary).merged(FIELDS.duplicate(true))


## 게임을 열기 전에 시작 화면이 부릅니다. saved 는 read 가 준 기록이고, 비어 있으면 처음부터 시작합니다.
static func open(saved := {}) -> void:
	opened = saved
	Passage.brought = saved.get("entry", {})
	if not saved.is_empty():
		Passage.brought.map = saved.map


## 쓰다가 꺼져도 앞의 기록이 남도록, 새 파일을 다 쓴 뒤에 바꿔 놓습니다.
static func _write(what: Dictionary) -> bool:
	var at := path()
	var text := JSON.stringify(JSON.from_native(what))
	var file := FileAccess.open(at + ".new", FileAccess.WRITE)
	if file != null and file.store_string(text.md5_text() + "\n" + text):
		file.close()
		if DirAccess.rename_absolute(at + ".new", at) == OK:
			return true
	push_warning("저장하지 못했습니다: " + at)
	return false


func _ready() -> void:
	world = get_parent()
	if path() == "":
		set_process(false)
		return
	world.menu.restart.connect(_enter)
	if opened.is_empty():
		_enter()
	else:
		_resume(opened)
		opened = {}


## 맵의 처음입니다. 막 들어섰거나, 멈춤 화면에서 "처음부터"를 골랐습니다.
func _enter() -> void:
	_fight = world.fight
	_seen = {}
	_met = false
	_begun = not (world.over or world.cinema.busy)
	_fallen = []
	_said = world.remarks.heard()
	_hour = 0
	_kept = {}
	_keep()


func _process(_delta: float) -> void:
	var calm := world.hero.alive() and not (world.over or world.cinema.busy or world.passage.busy)
	if calm:
		_met = (world.fighting and not Fight.loose(_rules(world.fight))) or (_met and world.fight == _fight)
		_fight = world.fight
		if _rules(world.fight).is_empty() or _far_off():      # 싸울 것이 없는 맵이나 다 이긴 맵에서는 Fight 가 쉼터를 살피지 않습니다
			for pair: Array in world._data.get("camps", []):
				var at := Fight._point(pair)
				if at != world._camp and Rules.span(world.hero.position - at) < 150.0:
					world._camp = at
					world.town.move_on()
		_seen = world._seen.duplicate()
		_begun = true
		if not world.fighting:      # 무리 하나를 다 이긴 뒤에 한 번만 저장합니다. 싸우는 동안에는 짐을 빼앗겨 있을 수도 있습니다
			_fallen = _count()
			_said = world.remarks.heard()
	if not world.fighting:      # 이긴 바로 그 순간의 기록에도 적히게, 장면이 나오는 동안에도 살핍니다. 싸우다 말고 저장하지는 않습니다
		_hour = world.daylight.reached
	var place := _place()
	if (calm or place.won) and place != _kept:
		_keep()


## 장면이 나오는 중이라도, 이어 할 자리가 바뀌었으면 바로 적습니다. 조작 없이 이어지는 긴 이야기가 다음 대목으로 넘어갈 때 부르면, 도중에 꺼도 그 대목부터 다시 봅니다(world/camp.gd).
func mark() -> void:
	if path() != "" and _begun and _place() != _kept:
		_keep()


## 이어 할 자리. 이 가운데 하나라도 바뀌면 저장합니다.
func _place() -> Dictionary:
	var on := clampi(_fight, 0, maxi(world._data.fights.size() - 1, 0))
	# 이긴 순간: 벌써 다음으로 넘어가 장면이 나오는 중이거나, 마지막 적과 함께 쓰러져 일어나기를 기다리는 중입니다
	var won := world.fight > on or (world.fighting and not world.party.coming() and not (world.hearth != null and world.hearth.coming()) and not world.foes.any(func(foe: Bandit) -> bool: return foe.alive()))
	return {
		"fight": on,
		"won": won,
		"met": won or on > 0 or _met or _seen.has(on),
		"camp": world._data.get("camps", []).map(Fight._point).find(world._camp),
		"packed": world.packed,
		"armed": world.armed,
		"door": world.door_open(),
		"begun": _begun,
		"found": world.finds.found.duplicate(),
		"burnt": world.barricade.open,
		"seen": _seen,
		"fallen": _fallen,
		"said": _said,
		"hour": _hour,
		"tale": world.passage.tale.duplicate(true),
	}


## 굴이나 넓은 길에서 이미 쓰러뜨린 적의 차례.
func _count() -> Array:
	var rules := _rules(world.fight)
	if not Fight.loose(rules):
		return []
	var living := world.foes.filter(func(foe: Bandit) -> bool: return foe.alive()).map(func(foe: Bandit) -> int: return foe.number)
	return range(rules.enemies.size()).filter(func(number: int) -> bool: return not living.has(number))


func _keep() -> void:
	var was := _kept
	_kept = _place()
	var laid := world._pickups.map(func(pickup: Pickup) -> Vector2: return pickup.position)
	var what := _kept.merged({
		"version": VERSION,
		"map": Passage.brought.get("map", Fight.FIRST_MAP),
		"entry": Passage.brought,
		"goods": world.passage.belongings(),
		"taken": world._data.get("items", []).map(func(row: Array) -> Vector2: return Vector2(row[1], row[2])).filter(func(at: Vector2) -> bool: return not laid.has(at)),
	})
	if _write(what) and _kept.keys().any(func(id: String) -> bool: return not id in ["said", "hour"] and _kept[id] != was.get(id)):
		world.hud.saved()


func _rules(index: int) -> Dictionary:
	return world._data.fights[index] if index < world._data.fights.size() else {}


## 다음 싸움이 아직 저 멀리 있는지(맵 json 의 싸움의 apart). 넓은 땅에 싸움이 띄엄띄엄 놓인 맵에서는, 그 싸움의 장면을 보기 전까지 지나온 쉼터에서 이어 합니다.
func _far_off() -> bool:
	return _rules(world.fight).get("apart", false) and not world.fighting and not world._seen.has(world.fight)


## 맵이 처음 모습으로 열린 뒤에, 저장한 자리로 옮깁니다.
func _resume(saved: Dictionary) -> void:
	var data := world._data
	if saved.begun:      # 아니면 맵이 열리며 이미 시작된 장면을 그대로 둡니다
		world._seen = saved.seen.duplicate()
		world.begin(mini(saved.fight, maxi(data.fights.size() - 1, 0)))
		if saved.camp >= 0 and saved.camp < data.get("camps", []).size():
			world._camp = Fight._point(data.camps[saved.camp])
		if saved.met or world._camp != Vector2.INF:
			world._retry()
			if world._camp != Vector2.INF and not _rules(world.fight).has("retry"):      # 싸울 것이 없는 맵이나 다 이긴 맵에서도, 맵의 처음이 아니라 마지막 쉼터에 섭니다
				world.hero.position = world._camp
				world._camera.position = world._camp
		for foe: Bandit in world.foes.duplicate():
			if saved.fallen.has(foe.number):
				world.remove(foe)
		world._keep_items(world._pickups.filter(func(pickup: Pickup) -> bool:
			return not (saved.packed if pickup.id == "pack" else saved.taken.has(pickup.position))).map(func(pickup: Pickup) -> Vector2: return pickup.position))
		world.packed = saved.packed or not data.has("pack")
		if data.has("door"):
			world.set_door(saved.door)
		if world.guest:
			world.guest.following = not data.has("lead")
		if saved.armed and world.unarmed():
			world._hold_sword(true)
		world.finds.reset(saved.found)
		if saved.burnt:
			world.barricade.burn_down()
		if saved.won:
			_win()
		else:
			world.freeze(Passage.LIGHT)      # 곧바로 시작하는 싸움에서, 화면이 다 밝아지기도 전에 베이지 않습니다
			world.hero.safe = 0.0            # 멈춰 있는 동안 깜빡이다 만 모습(반투명)으로 서 있지 않습니다
	world.passage.unpack(world.hero, saved.goods)
	world.hero.hp = Rules.HERO.hp
	Passage.brought.done = world.coach.done      # 맵의 처음으로 돌아가도, 이미 본 안내는 다시 나오지 않습니다
	_fight = world.fight
	_seen = world._seen.duplicate()
	_met = saved.met
	_begun = saved.begun
	_fallen = saved.fallen.duplicate()
	_said = saved.said.duplicate()
	_hour = saved.hour
	world.daylight.reached = _hour
	for i: int in _said:
		world.remarks.said[i] = true
	for id: String in _place():      # 이어하기만 했을 때는 다시 저장하지 않습니다
		_kept[id] = saved[id]


## 이긴 순간으로 돌아갑니다. 그 뒤의 일(다음 싸움, 이어지는 장면)은 진짜로 이겼을 때처럼 Fight._check 가 잇습니다.
func _win() -> void:
	for foe: Bandit in world.foes.duplicate():
		if foe is Chief:      # 우두머리는 무릎을 꿇은 채 남아 다음 장면에 나옵니다
			foe.take(foe.hp, Vector2.DOWN, 0.0, false)
		elif foe is Bear:      # 잠든 채 서 있다가 다음 장면에서 일어납니다
			foe.nod_off()
		elif world.gives_up(foe.bout):      # 항복한 적은 무기를 곁에 놓고 앉아 있습니다
			if foe.state != "yield":
				foe.away = false
				foe.sit_beaten(Vector2.DOWN)
				world.tandem.lay(foe)
		else:
			world.remove(foe)
	world.party.empty_nest()
	if world.hearth:
		world.hearth.win(true)
	world.fighting = true
