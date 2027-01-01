extends Node
## 리드와 함께 싸우기와, 숯가마의 싸움의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=frontier --spot=2416,2792 --kiln --part=call [--shots=폴더]
## call: 부르면(E) 보는 쪽의 가까운 적에게 달려들어 손목을 침, 휘청이는 적을 베면 체력과 상관없이 무기를 놓고 항복함, 베지 않으면 정신을 차림, 다시 부르기까지 기다림,
##       절벽 너머의 적에게는 보내지 않음, 훔친 고블린을 쫓는 동안에는 받지 않음, mate_strike 가 없는 싸움에서는 아무 일도 없음, 쓰러져 다시 하면 처음으로 돌아감
## 모두 맞으면 KILN OK, 어긋나면 KILN FAIL.
## whole: 숯가마(--map=kiln)를 처음부터 끝까지 합니다. 엿듣기 → 첫 싸움 → 둘째 → 뒤에서 덮치기와 통나무 → 셋째 → 이긴 뒤 → 꾸러미를 안고 내려가기.
##   되찾은 칼이 늘 열하나로 끝나는지 봅니다. --read=0 은 말을 바로 넘김(적지 않으면 읽는 만큼 기다림), --from=2 는 그 싸움(0부터)의 앞에서 시작(3 은 다 이긴 뒤), --keep 은 통나무를 베지 않음,
##   --slope 는 이긴 뒤에 리드를 따라 산등성이로 가지 않고, 올라온 통나무 비탈로 되돌아 내려감
##   --shots 와 --every=0.1 을 함께 적으면 촘촘히 찍습니다(--only=trap 은 그 마디만: hear, trap, watch, after, down, fight)
## again: 세 싸움에서 저마다 도중에 쓰러져 봅니다. 그 싸움의 앞에서 다시 하는지, 칼의 셈과 적과 통나무가 처음으로 돌아가는지, 장면이 또 나오지 않는지 봅니다.
## measure: 세 싸움의 난이도를 봇으로 잽니다. --tries=10 --slip=0.35 --alone(부르지 않음) --arm=sword(great) --keep --pick=1(그 싸움만) --tell(판마다 적음) --first=17(그 판부터)
## nook: 어느 맵이든(--map=...), 길 찾기의 칸으로는 막혔지만 사람은 비집고 드나드는 물건 사이의 구석을 찾아, 길 찾기(Fight.way_to)가 준 길을 따라 걸어 나오고 들어갈 수 있는지 봅니다. 동행이 있으면 거기서 주인공을 따라 나오는지도 봅니다.
##   숯가마, 들꽃 고개, 첫 마을에는 그런 구석이 없어야 합니다(tools/art/journey_ground.py 의 seal 이 걸을 자리에서 뺍니다). 부르면 달려드는 동행이 거기 남습니다.
##   첫 마을의 밤(village_night)은 보지 않습니다. 옮겨 놓은 풀무 곁에 한 칸짜리 구석이 있지만, 거기 닿기 전에 장면이 시작되고 그 뒤로는 걸을 일이 없습니다.
## follow: 어느 맵이든, 주인공과 동행을 아무 데나 떨어뜨려 놓고(--tries=200 쌍) 동행이 물건에 걸리지 않고 곁으로 오는지 봅니다. 여럿이 따라다니면 한 사람씩 돌아가며 봅니다.
##   걸을 자리의 모서리에 걸리는 일은 한 장에 조금씩 가는 빠른 화면에서 더 잦습니다. `--` 앞에 --fixed-fps 120 을 적으면 1초에 120장으로 봅니다.
## edge: 어느 맵이든, 걸을 자리가 그림의 끝에 닿는 데마다 그쪽 키를 누른 채 걷고, 비스듬히 걷고, 구르고, 떠밀려도 맵 안에 머무는지 봅니다(Fight.SHORE). 그 뒤에 가만히 서 있으면 동행도 맵 안에 멈춰 섭니다.
##   나가는 자리가 모두 걸어 닿는 데 있는지도 봅니다.
## skip: 어느 맵이든, 들어서면 시작되는 장면(town 의 scenes 의 in)마다 그 네모를 밟지 않고 다음 장면이나 아직 닫힌 문까지 걸어갈 길이 있는지 찾습니다. 있으면 플레이어가 장면을 지나쳐 아무 일도 없는 데를 헤매게 됩니다.
##   그때의 넘지 못하는 자리(bounds)도 셈합니다. 네모는 걸을 자리보다 MARGIN 만큼 넉넉히 적어야 합니다(벽에 붙어 지나가는 사람도 걸리게). 장면을 비우는 다른 시험(nook, follow)과 함께 적을 때는 맨 앞에 적습니다.
##   한 길로 이어지는 맵에서만 봅니다. 마을처럼 아무 데나 먼저 갈 수 있는 맵에서는 어긋난다고 나옵니다.
## hints: 네모(in)가 적힌 귀띔(town 의 nudges)마다, 그 말에 적힌 쪽(오른쪽, 왼쪽 위)이 그 네모 안의 어디에서 들어도 갈 쪽과 맞는지 봅니다. 한 길로 이어지는 맵에서만 봅니다.
##   갈 데는 until 의 장면입니다. 그 이름이 scenes 에 없으면(길에서 벌어지는 장면) 그 뒤에 처음 들어설 네모이고, until 이 없으면 나가는 문입니다. 바위 뒤 같은 구석이 있어, 스물에 하나까지는 어긋나도 됩니다.
##   첫눈 언덕은 수레 같은 물건으로도 일러 주므로, 그 맵의 시험(first_snow.gd 의 stuck)이 말대로 걸어 봅니다.
## gates: 맵의 끝으로 난 문(exits)이 있는 맵이면 어디든, 길의 가장자리에서 문 쪽으로 곧장 걸어도 그 문을 지나치지 않는지 봅니다. 문이 길보다 좁으면 그 옆으로 지나가, 열린 문을 두고 맵의 끝에 서게 됩니다. near 를 길의 너비만큼 적습니다.
## ends: 길이 맵의 끝까지 이어지는데 나가지지 않는 데(들어온 쪽)마다, 그리로 걸으면 끝에 닿기 전에 막히고 까닭을 말하는지 봅니다. 말없이 막히면 걸을 수 있는 길과 구별되지 않습니다(tools/art/hems.py 의 ㄱ).
##   hints 와 gates, ends 도 장면을 비우는 시험(edge, nook, follow)과 함께 적을 때는 그 앞에 적습니다. ends 는 장면과 귀띔을 비우므로 hints 와 gates 의 뒤에 적습니다.
## barred: 어느 맵이든, 말하며 막는 자리(맵 json 의 barred)마다 그쪽으로 걸으면 넘지 못하고 곧 말하는지, 구르거나 떠밀리거나 휘두르다 닿은 것으로는 말하지 않는지 봅니다.
##   싸움이 있는 맵이면(--fight=1 은 그 싸움으로) 말이 떠 있는 동안에도 적이 그대로 움직이는지, 물러나 있는 동행이 그 자리에 남는지도 봅니다.
## climb: 숯가마의 두 비탈을, 위와 옆을 함께 누른 채 벽을 타고 끝까지 오를 수 있는지 봅니다. 땅의 가장자리는 들쭉날쭉해서 벽에 턱이 생기면 거기 걸립니다(kiln.py 의 BLOCKS 가 다듬습니다).
##   그렇게 올라도 뒤에서 덮치는 장면을 지나치지 않는지, 다 이긴 뒤 윗마당에서 내려갈 때 나가는 문을 비켜 지나갈 데가 없는지도 봅니다. 싸움을 비우는 다른 시험(follow, tour)과 함께 적을 때는 맨 앞에 적습니다.
## tour: 숯가마(--map=kiln)의 세 층을, 싸움을 비우고 처음부터 끝까지 걸어 봅니다. --at=x,y;x,y 는 걷지 않고 그 자리들의 풍경만 찍습니다.
##   --film=sword,sword,bow    그 적들과 봇이 싸우는 것을 찍습니다(--shots 와 함께). --every=0.1 은 찍는 간격, --sec=8 은 길이, --near 는 사람 둘레만 오려 찍음, --alone 은 부르지 않음, --calm 은 휘청이는 적만 벰
## 손으로 해 보기: godot --path game -- --map=frontier --foes=sword,sword,bow --spot=2416,2792 --mate --both

## 다른 시험(tests/journey.gd)이 손만 빌려 쓸 때는 lent 를 켜고 world 를 넣어 준 뒤 go_through() 를 부릅니다: 지금 있는 자리에서 숯가마의 끝까지 갑니다.

const Monsters := preload("res://tests/monsters.gd")
const TOUR := {"숲길": [900, 3000], "마당으로 드는 길": [2080, 2780], "아랫마당": [2800, 2800], "아랫마당의 가마 앞": [2760, 2480], "첫 비탈 밑": [3460, 2540], "첫 비탈 위": [3460, 1880], "가운데 마당": [4210, 1880], "가마 사이": [4200, 1620], "통나무 비탈 밑": [4955, 1750],
	"통나무 비탈 위": [4955, 960], "윗마당": [5730, 900], "숯 굽는 오두막 앞": [6090, 860], "산등성이 길": [3900, 1108], "산등성이 길의 끝": [2790, 1610], "다시 아래로": [300, 3080]}
## 처음부터 끝까지 걸을 때 지나는 자리입니다. 다른 시험(journey.gd, save.gd)도 이 표를 쓰므로, 땅(tools/art/kiln.py)을 옮기면 여기와 TOUR 만 고칩니다.
const WAY := {
	"woods": Vector2(900, 3000), "edge": Vector2(1500, 2930), "camp": Vector2(2510, 2760), "camp_out": Vector2(3000, 2740),      # 숲길, 엿듣는 모닥불, 아랫마당을 나서는 곳
	"up_a": Vector2(3460, 2500), "up_b": Vector2(3460, 1880), "yard": Vector2(3820, 1850), "yard_mid": Vector2(4200, 1840), "snore": Vector2(4460, 1830), "yard_out": Vector2(4880, 1800),      # 첫 비탈, 가운데 마당, 코 고는 가마
	"log_a": Vector2(4955, 1780), "log_b": Vector2(4955, 930), "log_mid": Vector2(4955, 1000), "top": Vector2(5080, 960), "top_mid": Vector2(5770, 940),      # 통나무 비탈과 윗마당
}
const MARGIN := 12.0         # 장면의 네모가 걸을 자리보다 이만큼은 넉넉해야 합니다(skip)
const SIDES := {"오른쪽": Vector2.RIGHT, "왼쪽": Vector2.LEFT, "위": Vector2.UP, "올라가": Vector2.UP}      # 귀띔에 적는 쪽의 말(hints)
const DOWN: Array[Vector2] = [Vector2(4830, 1006), Vector2(4250, 1070), Vector2(3560, 1140), Vector2(3080, 1285), Vector2(2790, 1610)]      # 꾸러미를 안고 내려가는 산등성이 길
const BEYOND := Vector2(2640, 1830)      # 산등성이 길의 문 너머, 나무에 막힌 끝
const EDGE: Array[Vector2] = [Vector2(4380, 948), Vector2(4044, 1116)]      # 여정의 길(frontier)의 절벽 위와 아래

var world: Fight
var lent := false
var _spot := Vector2.ZERO
var _move := Vector2.ZERO
var _mind := Callable()
var _shots := ""
var _failed := 0
var _parts: Array[String] = ["call"]
var _film := ""
var _every := 0.1
var _sec := 8.0
var _near := false
var _alone := false          # 봇이 동행을 부르지 않습니다
var _calm := false           # 봇이 서서 기다리다가 휘청이는 적만 벱니다
var _slip := 0.0             # 봇이 예고를 놓치는 비율
var _arm := "sword"
var _tap := 0.0
var _fate := {}
var _hits := 0
var _last_hp := 100.0
var _by := {}                # 한 번에 잃은 체력마다의 횟수. 칼과 화살의 피해가 달라, 무엇에 맞았는지 알 수 있습니다
var _views: Array[Vector2] = []
var _read := -1.0            # 말을 넘기기까지의 시간. 음수면 읽는 만큼 기다립니다
var _from := 0               # 이 싸움의 앞에서 시작합니다
var _keep := false           # 통나무를 베지 않습니다
var _slope := false          # 이긴 뒤에 올라온 비탈로 되돌아 내려갑니다
var _only: PackedStringArray = []
var _tries := 10
var _tell := false           # 판마다 어떻게 되었는지 적습니다
var _first := 0              # 재기를 시작하는 판. 판마다 운이 정해져 있어, 이상한 판만 다시 볼 수 있습니다
var _pick := -1              # 재는 싸움(0부터). 음수면 모두
var _rolling := false        # 지금 촘촘히 찍는 중인지
var _since := 0.0
var _shot := 0
var _calls := 0
var _hidden := {}            # 칼의 셈과 겹친 말풍선
var _waited := 0.0


func _ready() -> void:
	if lent:
		return
	seed(11)
	if DisplayServer.get_name() == "headless":      # 창이 없으면 화면이 정사각형으로 잡혀, 위쪽 끝에 붙는 말풍선의 자리가 게임과 달라집니다
		get_window().size = Vector2i(1280, 720)
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--part="):
			_parts.assign(value.split(","))
		elif arg.begins_with("--film="):
			_film = value
		elif arg.begins_with("--at="):
			for pair in value.split(";"):
				_views.append(Vector2(float(pair.get_slice(",", 0)), float(pair.get_slice(",", 1))))
		elif arg.begins_with("--every="):
			_every = float(value)
		elif arg.begins_with("--sec="):
			_sec = float(value)
		elif arg.begins_with("--slip="):
			_slip = float(value)
		elif arg.begins_with("--arm="):
			_arm = value
		elif arg.begins_with("--seed="):
			seed(int(value))
		elif arg.begins_with("--sky="):      # 하늘빛을 바꿔 봅니다
			world.sky.color = Color(value)
		elif arg.begins_with("--read="):
			_read = float(value)
		elif arg.begins_with("--from="):
			_from = int(value)
		elif arg.begins_with("--only="):
			_only = value.split(",")
		elif arg == "--tell":
			_tell = true
		elif arg.begins_with("--first="):
			_first = int(value)
		elif arg.begins_with("--hp="):      # 칼 든 졸개의 체력을 바꿔 재기
			for bout: Dictionary in world._data.fights:
				for foe: Array in bout.enemies:
					if foe[0] == "sword":
						if foe.size() < 4:
							foe.append({})
						foe[3].hp = float(value)
		elif arg.begins_with("--set="):      # 싸움의 값을 바꿔 재기. --set=rush:0.5,pincer:0.6
			for pair in value.split(","):
				for bout: Dictionary in world._data.fights:
					bout[pair.get_slice(":", 0)] = float(pair.get_slice(":", 1))
		elif arg.begins_with("--pick="):
			_pick = int(value)
		elif arg.begins_with("--tries="):
			_tries = int(value)
		elif arg == "--keep":
			_keep = true
		elif arg == "--slope":
			_slope = true
		elif arg == "--near":
			_near = true
		elif arg == "--alone":
			_alone = true
		elif arg == "--calm":
			_calm = true
	if _parts.has("ends") and not _parts.has("hints") and not _parts.has("skip"):      # 들어서자마자 시작하는 장면(이튿날 아침). hints 와 skip 은 장면의 표를 봅니다
		world._data.get("town", {}).erase("scenes")
	if _parts.has("edge"):      # 맵이 열리면서 시작하는 장면과, 앞장서 걷는 동행
		for part: String in ["wake", "lockup", "plan", "stroll", "lead"]:
			world._data.erase(part)
	if _film != "" or _parts.has("call"):
		_spot = Monsters.spot_of(world._data)
		Monsters.muster(world._data, _film if _film != "" else "sword")
		world._data.fights[0].mate_strike = true
	if not "--guide" in OS.get_cmdline_user_args():
		for card: String in Coach.CARDS:      # 처음 보는 예고에서 시간이 느려지는 안내를 끕니다
			world.coach.done[card] = true
	if _parts.has("tour") or (not _views.is_empty() and not _parts.has("pocket")):
		world.kiln._rules = {}
		world._data.fights = []
		world._data.exits = []      # 싸움이 없으면 나가는 자리를 밟는 순간 다음 맵으로 넘어갑니다
		world.begin(0)
	await _frames(3)
	if _film != "":
		await _make_film()
	elif not _views.is_empty() and not _parts.has("pocket"):
		await _look_around()
	else:
		for part in _parts:
			await call("_part_" + part)
	print("KILN %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


## 촘촘히 찍습니다(--every). 마디(--only)를 적었으면 그 마디에서만 찍습니다.
func _process(delta: float) -> void:
	if not _rolling:
		return
	_since += delta
	var beat := world.kiln.beat if world.kiln.beat != "" else ("fight" if world.fighting else "walk")
	if _since < _every - 0.001 or not (_only.is_empty() or _only.has(beat)):
		return
	_since = 0.0
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join("%04d_%s.png" % [_shot, beat]))
	_shot += 1


func think(dt: float) -> Vector2:
	_tap -= dt
	var tally := world.kiln.tally.frame()
	for line: Dictionary in world.speech._said:
		if line.t >= 0.0 and is_instance_valid(line.who) and tally.intersects(world.speech.place(line)):
			_hidden[line.text] = true
	if world.hero.hp < _last_hp:
		_hits += 1
		_by[int(_last_hp - world.hero.hp)] = _by.get(int(_last_hp - world.hero.hp), 0) + 1
	_last_hp = world.hero.hp
	return _mind.call(dt) if _mind.is_valid() else _move


# --- 도구 ---

## 적을 새로 세우고 싸움을 바로 시작합니다. where 를 주면 적마다 그 자리에 섭니다(주인공에게서 잰 바닥의 거리). mate 는 동행이 설 자리입니다.
func _set_up(list: String, where: Array = [], mate := Vector2(-90, 60)) -> void:
	world._data.fights[0].enemies = Monsters.line_up(list, _spot)
	world._data.fights[0].wake_near = 2000.0
	for i in where.size():
		var at: Vector2 = _spot + Rules.screen(where[i])
		world._data.fights[0].enemies[i][1] = at.x
		world._data.fights[0].enemies[i][2] = at.y
	_mind = Callable()
	_move = Vector2.ZERO
	world.hero.bag = Bag.new()
	world._heard.clear()
	world.begin(0)
	world.guest.place(world.settle(_spot + Rules.screen(mate)), Vector2.RIGHT)
	world.guest.following = true
	for id: String in ["sword", "great"]:
		world.hero.own(id)
	world.hero.wield(_arm)
	world.hero.cool()
	world.hero.facing = Vector2.RIGHT
	_last_hp = world.hero.hp
	_hits = 0
	_fate.clear()
	await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _until(what: Callable, sec: float) -> bool:
	for i in int(sec * 60.0):
		if what.call():
			return true
		await _frames(1)
	return what.call()


func _check(what: String, good: bool) -> void:
	if not good:
		_failed += 1
	print("%s %s" % ["ok" if good else "어긋남", what])


func _shoot(id: String) -> void:
	if _shots == "":
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join(id + ".png"))


## 적의 바로 옆에 서서 한 번 벱니다.
func _cut(foe: Bandit) -> void:
	var hero := world.hero
	hero.safe = 3.0
	hero.enter("idle")
	hero.position = world.settle(foe.position - Vector2(76, 0))
	hero.facing = (foe.position - hero.position).normalized()
	hero.press("attack")
	await _until(func() -> bool: return hero.state == "attack" and hero._struck, 1.5)
	await _frames(2)


func _hold(foes: Array) -> void:
	for foe: Bandit in foes:
		foe._wait = 99.0
		foe.rules = foe.rules.duplicate()
		foe.rules.speed = 0.0
	world._turn_wait = 99.0


# --- 걸어 보기 ---

func _look_around() -> void:
	for at in _views:
		world.hero.position = at
		world.guest.place(world.settle(at + Vector2(-80, 30)), Vector2.RIGHT)
		world.cut_to(world._hero_view())
		await _frames(40)
		_shoot("%d_%d" % [int(at.x), int(at.y)])


func _part_tour() -> void:
	for where: String in TOUR:
		var to := Fight._point(TOUR[where])
		var way := world.way_to(world.hero.position, to)
		var from := world.clock
		while world.hero.position.distance_to(to) > 26.0 and world.clock - from < 30.0:
			while way.size() > 1 and world.hero.position.distance_to(way[0]) < 14.0:
				way.pop_front()
			_move = (way[0] - world.hero.position).normalized()
			await _frames(1)
		_move = Vector2.ZERO
		_check("%s 까지 걸어간다 %.1f초" % [where, world.clock - from], world.hero.position.distance_to(to) <= 26.0)
		_check("리드가 따라온다", world.guest.position.distance_to(to) < 420.0)
		_shoot("tour_" + where)


# --- 부르기 ---

func _part_climb() -> void:
	var walls := [["통나무 비탈을 왼쪽", Vector2(4900, 1425), -1, 1060.0], ["통나무 비탈을 오른쪽", Vector2(4955, 1640), 1, 1060.0], ["첫 비탈을 왼쪽", WAY.up_a, -1, 1960.0], ["첫 비탈을 오른쪽", WAY.up_a, 1, 1960.0]]
	for row: Array in walls.slice(0, 2):
		world._seen.erase(2)
		world.begin(2)
		await _frames(3)
		var met := await _hug(row, func() -> bool: return world.kiln.beat == "trap")
		_check("%s 벽을 타고 올라도 뒤에서 덮치는 장면이 나온다 %s" % [row[0], world.hero.position.round()], met)
	world.kiln._rules = {}
	world._data.fights = []
	var doors: Array = world._data.exits
	world._data.exits = []
	world.begin(0)
	await _frames(3)
	var out := func(at: Vector2) -> bool: return doors.any(func(door: Dictionary) -> bool: return Rules.span(at - Fight._point(door.at)) < float(door.near) - MARGIN)
	var road := _way_past(WAY.top_mid, out, {"가운데 마당": Rect2(WAY.yard, Vector2.ZERO).grow(60.0), "산등성이 길의 막다른 끝": Rect2(BEYOND, Vector2.ZERO).grow(60.0)}, [])
	_check("다 이긴 뒤에는 어느 길로 내려가도 나가는 문을 지난다 %s" % [road], road.is_empty())
	for row: Array in walls:
		var up := await _hug(row, func() -> bool: return world.hero.position.y < row[3])
		_check("%s 벽을 타고 끝까지 오른다 %s" % [row[0], world.hero.position.round()], up)


## 위와 옆을 함께 누르고 벽을 탑니다. done 이 참이 되면 그칩니다.
func _hug(row: Array, done: Callable) -> bool:
	world.hero.position = row[1]
	_move = Vector2(row[2], -1).normalized()
	var ok := await _until(done, 5.0)
	_move = Vector2.ZERO
	return ok


func _part_call() -> void:
	var hero := world.hero
	var mate := world.guest
	var tandem := world.tandem

	# 보는 쪽의 적을 고름
	await _set_up("sword,sword", [Vector2(-170, 30), Vector2(330, 0)])
	_hold(world.foes)
	hero.safe = 99.0
	var behind := world.foes[0]
	var ahead := world.foes[1]
	_check("보는 쪽의 적을 고른다", tandem.prey() == ahead)
	hero.facing = Vector2.LEFT
	_check("돌아서면 그쪽의 적을 고른다", tandem.prey() == behind)
	hero.facing = Vector2.RIGHT
	world.coach.done.erase("mate")
	var told: bool = await _until(func() -> bool: return world.coach.now != "", 3.0)
	_check("졸개 앞에서는 칼을 떨어뜨리는 방법을 알려 준다", told and world.coach.now == "mate")
	tandem.press()
	await _frames(1)
	_check("부르면 달려든다", mate.striking() and tandem.wait > Rules.CALL.again - 0.1)
	var from := world.clock
	await _until(func() -> bool: return ahead.state == "reel", 3.0)
	_check("부르면 안내가 바로 닫힌다", world.coach.now == "")
	_check("손목을 맞은 적이 휘청인다 %.2f초" % (world.clock - from), ahead.state == "reel" and ahead.hp == ahead.rules.hp and world.clock - from < 1.2)
	_check("적의 앞에 멈춰서 친다 %d" % Rules.span(mate.position - ahead.position), Rules.span(mate.position - ahead.position) < 100.0)
	await _shoot("reel")

	# 휘청일 때 베면
	await _cut(ahead)
	_check("휘청이는 적을 베면 한 번에 항복한다", ahead.state == "yield" and not ahead.alive() and tandem.blades.size() == 1)
	_check("잠깐 느려진다", tandem.pace() < 0.5)
	_check("날아가는 칼은 아직 세지 않는다", tandem.swords() == 0)
	await _until(func() -> bool: return tandem.blades[0].down, 6.0)
	_check("칼이 땅에 꽂히면 되찾은 것으로 센다", tandem.swords() == 1 and tandem.pace() == 1.0)
	_check("꽂힌 자리는 걸을 수 있는 땅이다", world.settle(tandem.blades[0].position).distance_to(tandem.blades[0].position) < 2.0)
	await _until(ahead.beaten, 3.0)
	_check("두 손을 들고 물러나 주저앉는다", ahead.beaten() and Rules.span(ahead.position - hero.position) > 120.0)
	await _shoot("yield")
	_check("아직 하나가 남아 싸움은 이어진다", world.fighting and world.fight == 0)

	# 다시 부르기까지
	tandem.press()
	await _frames(3)
	_check("바로 다시 부를 수는 없다 %.1f초 남음" % tandem.wait, not mate.striking() and tandem.wait > 0.0)
	await _until(func() -> bool: return tandem.wait <= 0.0, 9.0)
	hero.position = world.settle(behind.position + Vector2(200, 0))
	hero.facing = Vector2.LEFT
	tandem.press()
	await _until(func() -> bool: return behind.state == "reel", 3.0)
	_check("차오르면 다시 부를 수 있다", behind.state == "reel")
	# 베지 않으면
	await _until(func() -> bool: return behind.state != "reel", 4.0)
	_check("베지 않으면 정신을 차린다", behind.state == "idle" and behind.alive() and behind.hp == behind.rules.hp)
	# 그냥 베어 쓰러뜨려도
	behind.hp = 1.0
	await _cut(behind)
	_check("체력을 다 깎아도 죽지 않고 무기를 놓는다", behind.state == "yield" and tandem.blades.size() == 2)
	await _frames(3)
	_check("모두 항복하면 이긴다", not world.fighting and world.fight == 1)
	await _until(func() -> bool: return tandem.blades.all(func(b: LooseBlade) -> bool: return b.down), 5.0)
	await _frames(240)
	_check("항복한 적은 사라지지 않고 앉아 있다", world.foes.size() == 2 and world.foes.all(func(f: Bandit) -> bool: return f.beaten()))
	_check("되찾은 칼은 둘", tandem.swords() == 2)
	_check("싸움이 끝나면 부르는 칸이 없다", not tandem.on())
	await _shoot("after")

	# 불을 풀어도, 넘어뜨려도
	await _set_up("bow,sword", [Vector2(300, 0), Vector2(300, 260)])
	_hold(world.foes)
	hero.safe = 99.0
	hero.wield("great")
	hero.heat = 1.0
	var archer := world.foes[0]
	tandem.press()
	await _until(func() -> bool: return archer.state == "reel", 3.0)
	hero.position = world.settle(archer.position - Vector2(120, 0))
	hero.press("skill_1")
	await _until(func() -> bool: return archer.state != "reel", 3.0)
	_check("불을 풀어도 놓친다. 활은 칼로 세지 않는다", archer.state == "yield" and tandem.blades.any(func(b: LooseBlade) -> bool: return b.kind == "bow") and tandem.swords() <= 1)

	# 쓰러져 다시 할 때
	await _set_up("sword,sword", [Vector2(300, 0), Vector2(300, 260)])
	_hold(world.foes)
	world.foes[0].reel(Vector2.RIGHT, 0.0)
	await _cut(world.foes[0])
	hero.safe = 0.0
	hero.hp = 1.0
	world.hero_hit(50.0, Vector2.LEFT)
	await _until(func() -> bool: return hero.alive() and world.foes.all(func(f: Bandit) -> bool: return f.alive()), 6.0)
	_check("쓰러지면 처음부터 다시 한다", hero.alive() and world.foes.size() == 2 and tandem.blades.is_empty() and tandem.swords() == 0 and tandem.wait == 0.0)

	# 절벽 너머: 화면으로는 가까운데 돌아가는 길이 먼 두 자리입니다
	await _set_up("sword", [Vector2(300, 0)])
	_hold(world.foes)
	hero.safe = 99.0
	hero.position = EDGE[0]
	mate.place(EDGE[0], Vector2.LEFT)
	mate.following = true
	world.foes[0].position = EDGE[1]
	hero.facing = (EDGE[1] - EDGE[0]).normalized()
	_check("시험할 절벽 너머는 가깝고 돌아가는 길이 멀다", Rules.span(EDGE[1] - EDGE[0]) < Rules.CALL.reach and not world.free_line(EDGE[0], EDGE[1]))
	tandem.press()
	await _frames(3)
	_check("돌아갈 길이 먼 적에게는 보내지 않고, 부르기도 그대로 남는다", not mate.striking() and tandem.wait <= 0.0)

	# 훔친 고블린
	await _set_up("goblin_knife,sword", [Vector2(260, 0), Vector2(300, 200)])
	hero.safe = 99.0
	_check("고블린에게는 보내지 않는다", tandem.prey() == world.foes[1])
	(world.foes[0] as Goblin).stolen = {"gold": 5}
	world.foes[0].enter("flee")
	await _frames(1)
	tandem.press()
	await _frames(2)
	_check("훔친 고블린을 쫓는 동안에는 받지 않는다", mate._thief() != null and not mate.striking())

	# 부를 수 없는 싸움
	world._data.fights[0].mate_strike = false
	await _set_up("sword", [Vector2(200, 0)])
	_hold(world.foes)
	tandem.press()
	await _frames(30)
	_check("다른 싸움에서는 아무 일도 없다", not tandem.on() and not mate.striking() and world.foes[0].state != "reel")
	world.foes[0].hp = 1.0
	await _cut(world.foes[0])
	await _until(func() -> bool: return world.foes.is_empty(), 5.0)
	_check("다른 싸움의 적은 예전처럼 쓰러져 사라진다", world.foes.is_empty() and tandem.blades.is_empty())
	world._data.fights[0].mate_strike = true


# --- 숯가마의 세 싸움 ---

## 그 자리까지 걸어갑니다. 장면이나 싸움이 시작되면 멈춥니다.
func _walk_to(to: Vector2, sec := 30.0) -> void:
	var from := world.clock
	while world.hero.position.distance_to(to) > 20.0 and world.clock - from < sec and world.kiln.beat in ["", "down"] and not world.fighting and not world.passage.busy:
		_move = _toward(to)
		await _frames(1)
	_move = Vector2.ZERO


## 장면이 끝날 때까지, 말마다 읽고 넘깁니다. 지나간 말을 돌려줍니다.
func _watch_scene(beat: String, sec := 90.0) -> Array[String]:
	var said: Array[String] = []
	var from := world.clock
	var since := 0.0
	while world.kiln.beat == beat and world.clock - from < sec:
		await _frames(1)
		since += get_process_delta_time()
		var now: String = world.dialog.showing() if world.dialog.open else ""
		for text: String in world.speech.showing():
			now = text
		if now != "" and (said.is_empty() or said[-1] != now):
			said.append(now)
			since = 0.0
		if world.dialog.open and world.dialog.full() and since > (_read if _read >= 0.0 else 1.6):
			world.dialog.press()
			since = 0.0
		elif _read == 0.0 and not world.dialog.open and since > 0.25:
			world.kiln.press()
			since = 0.0
	return said


## 봇이 이 싸움을 끝까지 합니다. 이겼으면 true.
func _win_fight(index: int, sec := 150.0) -> bool:
	var from := world.clock
	_mind = _battle
	while world.fight == index and world.clock - from < sec and world.deaths == _deaths:
		await _frames(1)
	_mind = Callable()
	_move = Vector2.ZERO
	return world.fight > index


var _deaths := 0


func _part_whole() -> void:
	var kiln := world.kiln
	var hero := world.hero
	for id: String in ["sword", "great"]:
		hero.own(id)
	hero.wield(_arm)
	_rolling = _every > 0.0 and _shots != "" and Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--every"))
	if _from > 2:      # 이긴 뒤의 장면까지 본 것으로 치고, 꾸러미를 안고 내려가는 데부터입니다
		kiln._mark()
		world.begin(_from)
		await _frames(3)
	elif _from > 0:
		world.begin(_from)
		hero.position = Fight._point(world._data.fights[0].retry) if _from == 1 else WAY.yard_out
		world.guest.place(world.settle(hero.position + Vector2(-70, 40)), Vector2.UP)
		world.guest.following = true
		world.cut_to(world._hero_view())
	for i in _from:      # 앞의 싸움에서 이미 나눈 말
		world.remarks.said[i] = true
	await go_through()


## 지금 있는 싸움의 앞에서부터, 꾸러미를 안고 산등성이 길을 내려가 다음 맵으로 넘어갈 때까지.
func go_through() -> void:
	var kiln := world.kiln
	var hero := world.hero
	world._bot = self
	_from = world.fight
	_deaths = world.deaths
	if _from > 2:
		await _go_down()
		return
	if _from == 0 and not world._seen.has(0):
		# 숲길을 걸어 올라 엿듣기
		await _walk_to(WAY.woods)
		_check("오르며 나눈 말이 나온다", world.remarks.said.has(0))
		await _walk_to(WAY.edge)
		await _walk_to(WAY.camp)
		_check("졸개들의 말을 엿듣는 장면이 시작된다", kiln.beat == "hear" and world.over)
		_check("아직 칼의 셈은 보이지 않는다", not kiln.tally.open)
		var said := await _watch_scene("hear")
		_check("엿듣는 말 열한 줄 %d" % said.size(), said.size() >= 11)
		await _frames(2)
		_check("장면이 끝나면 바로 싸움이 시작된다", world.fighting and world.fight == 0 and not world.over and hero.position.distance_to(world.foes[0].position) < 400.0)
	if _from <= 0:
		hero.safe = 99.0
		_check("첫 싸움을 이긴다", await _win_fight(0))
		_check("칼 셋을 되찾았다 %d" % world.tandem.swords(), await _until(func() -> bool: return world.tandem.swords() == 3, 5.0) and kiln.tally.count == 3)
		_check("달아난 두목은 사라졌다", kiln._boss == null)
		_shoot("won_a")
		await _until(func() -> bool: return world.remarks.said.has(1), 6.0)
		_check("왜 칼을 뽑지 않는지 묻는다", world.remarks.said.has(1))
		await _frames(260)
		await _walk_to(WAY.up_a)
	if _from <= 1:
		await _walk_to(WAY.up_b)
		await _walk_to(WAY.yard)
		_check("가운데 마당의 싸움이 시작된다", world.fighting and world.fight == 1)
		hero.safe = 99.0
		_check("둘째 싸움을 이긴다", await _win_fight(1))
		_check("칼 여섯을 되찾았다 %d" % world.tandem.swords(), await _until(func() -> bool: return world.tandem.swords() == 6, 5.0) and kiln.tally.count == 6)
		_shoot("won_b")
		await _frames(200)
		await _walk_to(WAY.snore)
		_check("가마가 코를 곤다", await _until(func() -> bool: return world.remarks.said.has(2), 16.0) and world.foes.filter(func(f: Bandit) -> bool: return f.away).size() == 3)
		await _frames(300)
		_shoot("snore")
	# 뒤에서 덮치기
	await _walk_to(WAY.log_a)
	await _walk_to(WAY.log_b)
	_check("윗마당에 닿으면 뒤에서 덮치는 장면이 나온다", kiln.beat == "trap" and world.over)
	await _watch_scene("trap")
	await _frames(2)
	var climbing := world.foes.filter(func(f: Bandit) -> bool: return not f.errand.is_empty())
	_check("장면이 끝나면 싸움이 시작되고, 셋이 비탈을 오르고 있다 %d" % climbing.size(), world.fighting and world.fight == 2 and climbing.size() == 3)
	if not _keep:
		_check("끈이 칼이 닿는 가까운 곳에 있다 %d" % Rules.span(hero.position - kiln.logs.pile.position), Rules.span(hero.position - kiln.logs.pile.position) < 330.0)
		_mind = func(_dt: float) -> Vector2:
			var to := kiln.logs.pile.position + Vector2(20, 30) - hero.position
			if Rules.span(to) < 150.0:
				hero.press("attack")
				return Vector2.ZERO if hero.state != "idle" else to.normalized() * 0.01
			return to.normalized()
		await _until(func() -> bool: return kiln.logs.cut, 4.0)
		_check("끈을 베면 통나무가 구른다", kiln.logs.cut and kiln.beat == "watch")
		_mind = Callable()
		_move = Vector2.ZERO
		await _until(func() -> bool: return kiln.beat == "", 6.0)
		_check("비탈을 오르던 셋이 모두 칼을 놓는다 %d" % kiln.logs.struck_down, kiln.logs.struck_down == 3)
		_check("주인공은 다치지 않는다", hero.hp > 0.0 and hero.alive())
	hero.safe = 99.0
	_check("셋째 싸움을 이긴다", await _win_fight(2))
	await _until(func() -> bool: return kiln.beat == "after", 3.0)
	_check("이긴 뒤의 장면이 이어진다", kiln.beat == "after" and world.over)
	await _watch_scene("after")
	_check("칼은 열한 자루, 한 자리가 빈다 %d" % kiln.tally.count, kiln.tally.count == 11 and world.tandem.swords() == 11 and kiln.tally.open)
	_check("모두 앉아 있다", world.foes.size() == 15 and world.foes.all(func(f: Bandit) -> bool: return f.beaten() and not f.away))
	_check("칼의 셈에 가린 말풍선이 없다 %s" % [_hidden.keys()], _hidden.is_empty())
	_check("꾸러미를 안고 조작이 돌아온다", hero.burden and not world.over and kiln.beat == "down" and kiln.done())
	await _go_down()


func _go_down() -> void:
	var kiln := world.kiln
	var hero := world.hero
	_shoot("down")
	await _frames(150)
	_check("리드가 앞장서 내려간다", world.guest.position.x < hero.position.x - 200.0)
	var road: Array[Vector2] = DOWN.duplicate()
	if _slope:
		road.assign([WAY.log_mid, Fight._point(world._data.exits[1].at)])
	for i in road.size():
		await _walk_to(road[i])
		_shoot("down_%d" % i)
	_check("%s 다 내려가면 밤의 마을로 넘어간다" % ("올라온 비탈을" if _slope else "산등성이 길을"), await _until(func() -> bool: return world.passage.busy, 3.0))
	_check("하늘이 저물었다 %.2f" % kiln._late, kiln._late > 3.5)


## 싸움마다 도중에 쓰러져, 그 싸움의 앞에서 다시 합니다.
func _part_again() -> void:
	var kiln := world.kiln
	var hero := world.hero
	for id: String in ["sword", "great"]:
		hero.own(id)
	for i in 3:
		world.remarks.said = {0: true, 1: true, 2: true}
		world._heard = {0: true, 1: true}
		world._seen = {0: true, 1: true, 2: true}
		var had: int = [0, 3, 6][i]
		var place := Fight._point(world._data.fights[i].retry)
		var many: int = world._data.fights[i].enemies.size()
		world.begin(i)
		hero.position = place
		await _frames(20)
		_check("%d: 싸움 앞의 칼은 %d자루, 화면에 %d" % [i, had, kiln.tally.count], kiln.tally.count == had and world.tandem.swords() == had)
		_deaths = world.deaths
		if i == 2:
			_mind = _cut_rope
			await _until(func() -> bool: return kiln.logs.cut, 5.0)
			await _until(func() -> bool: return kiln.beat == "", 6.0)
		hero.safe = 99.0
		_mind = _approach
		await _until(func() -> bool: return world.fighting, 8.0)
		_mind = _battle
		_check("%d: 싸우다가 칼을 하나 더 되찾았다" % i, await _until(func() -> bool: return world.tandem.swords() > had and world.fighting, 40.0))
		_mind = Callable()
		_move = Vector2.ZERO
		var wield := hero.drawn
		hero.safe = 0.0
		hero.hp = 1.0
		world.hero_hit(99.0, Vector2.LEFT)
		_check("%d: 쓰러진다" % i, not hero.alive())
		await _until(func() -> bool: return hero.alive(), 8.0)
		await _frames(2)
		_check("%d: 그 싸움의 앞에서 체력이 가득한 채 다시 한다 %s" % [i, hero.position.round()], world.fight == i and not world.fighting and hero.hp >= 100.0 and hero.position.distance_to(place) < 30.0 and hero.held == wield)
		_check("%d: 칼의 셈이 싸움 앞으로 돌아간다 %d" % [i, kiln.tally.count], kiln.tally.count == had and world.tandem.swords() == had and kiln.tally.open == (i > 0))
		var up := world.foes.filter(func(f: Bandit) -> bool: return f.bout == i and f.alive() and not f.beaten())
		_check("%d: 적이 모두 다시 선다 %d" % [i, up.size()], up.size() == many and world.foes.size() - many == [0, 3, 8][i])
		_check("%d: 자던 졸개는 다시 가마 안에 있고 통나무는 묶여 있다" % i, world.foes.filter(func(f: Bandit) -> bool: return f.away).size() == (3 if i == 2 else 0) and not kiln.logs.cut)
		_deaths = world.deaths
		_mind = _approach
		await _until(func() -> bool: return world.fighting, 8.0)
		_check("%d: 장면은 다시 나오지 않고 싸움이 시작된다" % i, world.fighting and not world.cinema.busy and kiln.beat == "")
		if i == 2:
			_check("셋이 다시 비탈을 오른다", world.foes.filter(func(f: Bandit) -> bool: return not f.errand.is_empty()).size() == 3)
		hero.safe = 99.0
		_check("%d: 다시 이긴다" % i, await _win_fight(i))
		_check("%d: 칼은 %d자루 %d" % [i, [3, 6, 11][i], world.tandem.swords()], await _until(func() -> bool: return world.tandem.swords() == [3, 6, 11][i], 5.0))
	await _until(func() -> bool: return kiln.beat == "after", 3.0)
	_check("이긴 뒤의 장면이 이어진다", kiln.beat == "after")


## 싸움마다 처음부터(체력은 가득) 여러 번 해 보고, 이긴 비율과 남은 체력을 잽니다.
func _part_measure() -> void:
	var hero := world.hero
	for id: String in ["sword", "great"]:
		hero.own(id)
	for index in (range(world._data.fights.size()) if _pick < 0 else [_pick]):
		var wins := 0
		var left := 0.0
		var hits := 0
		var secs := 0.0
		var calls := 0
		for i in range(_first, _first + _tries):
			seed(100 + i)
			world._seen = {0: true, 1: true, 2: true}
			world._heard = {0: true, 1: true, 2: true}
			world.begin(index)
			hero.position = Fight._point(world._data.fights[index].retry)
			if world.guest and not world.armed:
				world.guest.place(world.settle(hero.position + Vector2(-70, 40)), Vector2.UP)
				world.guest.following = true
			hero.bag = Bag.new()
			hero.wield(_arm)
			hero.hp = 100.0
			_last_hp = 100.0
			_hits = 0
			_calls = 0
			_fate.clear()
			_deaths = world.deaths
			_waited = 0.0
			var from := world.clock
			_mind = _approach
			await _until(func() -> bool: return world.fighting, 8.0)
			if index == 2 and not _keep and world.kiln.on():
				_mind = _cut_rope
				await _until(func() -> bool: return world.kiln.logs.cut or world.deaths > _deaths, 5.0)
				await _until(func() -> bool: return world.kiln.beat == "", 6.0)
			var won := await _win_fight(index, 120.0)
			secs += world.clock - from
			hits += _hits
			calls += _calls
			if _tell:
				print("TELL %d번 %d판 %s 체력 %.0f 맞음 %d %.0f초 부름 %d%s" % [index, i, "이김" if won else "못 이김", hero.hp, _hits, world.clock - from, _calls,
					"" if won else " 주인공 %s, 남은 적 %s" % [hero.position.round(), ", ".join(world.foes.filter(func(f: Bandit) -> bool: return f.alive()).map(func(f: Bandit) -> String: return "%s %s %s 체력 %.0f" % [f.kind, f.position.round(), f.state, f.hp]))]])
			if won:
				wins += 1
				left += hero.hp
			else:
				_deaths = world.deaths
				await _until(hero.alive, 4.0)
		print("MEASURE %d번 싸움 slip %.2f %s %s: %d/%d 이김, 남은 체력 %.0f, 맞은 횟수 %.1f, %.0f초, 부른 횟수 %.1f, 칼 %.1f 화살 %.1f" % [index, _slip, _arm, "혼자" if _alone or world.guest == null else "리드와", wins, _tries, left / maxi(wins, 1), float(hits) / _tries, secs / _tries, float(calls) / _tries, float(_by.get(int(Rules.SWORDSMAN.damage), 0)) / _tries, float(_by.get(int(Rules.ARCHER.damage), 0)) / _tries])
		_by.clear()


## 첫 적에게 다가갑니다. 곧장 갈 수 없으면 돌아갑니다.
func _approach(_dt: float) -> Vector2:
	return _toward(world.foes[0].position)


func _cut_rope(dt: float) -> Vector2:
	var to := world.kiln.logs.pile.position + Vector2(20, 30) - world.hero.position
	_waited += dt
	if _waited < _slip:      # 서툰 봇은 조금 늦게 알아차립니다
		return Vector2.ZERO
	if Rules.span(to) < 150.0:
		world.hero.press("attack")
		return to.normalized() * 0.01
	return to.normalized()


# --- 봇 ---

## 예고를 읽어 피하고, 휘청이는 적을 먼저 노리고, 차오르는 대로 동행을 부릅니다.
func _battle(_dt: float) -> Vector2:
	var hero := world.hero
	if hero.hp < 45.0:
		hero.use_quick(0)
	var target: Bandit
	var best := INF
	for foe in world.foes:
		if not foe.can_be_hit():
			continue
		var d := Rules.span(foe.position - hero.position)
		if foe.warning() and _tap <= 0.0:
			var id := foe.get_instance_id()
			if not _fate.has(id) or _fate[id][0] != world.clock - foe.t:
				var known: bool = _fate.has(id) and absf(_fate[id][0] - (world.clock - foe.t)) < 0.05
				if not known:
					_fate[id] = [world.clock - foe.t, randf() >= _slip]
			var danger := d < 150.0 if foe.kind == "sword" else absf(foe.facing.cross(hero.position - foe.position)) < 46.0
			if foe.rushing:
				danger = Rules.in_lane(foe.position, foe.facing, hero.position, hero.radius + 8.0, 0.0, 420.0, Rules.RUSH.wide)
			if _fate[id][1] and danger and foe.ripe() > (0.7 if foe.kind == "sword" else 0.88):
				_tap = 0.3
				hero.press("roll")
				var away := (hero.position - foe.position).normalized()
				var side := Vector2(-foe.facing.y, foe.facing.x)
				if foe.rushing:
					return side * (1.0 if side.dot(away) >= 0.0 else -1.0)
				return away.rotated(1.2) if foe.kind == "sword" else side
		var cost := d - (400.0 if foe.dizzy() > 0.25 and d - 90.0 < Rules.HERO.speed * foe.dizzy() else 0.0)      # 정신을 차리기 전에 닿을 수 있을 때만 쫓아갑니다
		if cost < best:
			best = cost
			target = foe
	if target == null or not world.fighting:
		return Vector2.ZERO
	if not _alone and world.tandem.wait <= 0.0:
		world.tandem.press()
		_calls += 1 if world.guest.can_strike() and world.tandem.prey() != null else 0
	var to := target.position - hero.position
	if _calm and target.dizzy() <= 0.0:
		return Vector2.ZERO
	if hero.can_release() and Rules.span(to) < Rules.HEAT.reach:
		hero.press("skill_1")
	if Rules.span(to) < (110.0 if hero.held == "sword" else 190.0):
		if _tap <= 0.0:
			_tap = 0.1 if _slip == 0.0 else 0.3
			hero.press("attack")
		return to.normalized() * 0.01
	return _toward(target.position)


var _road: Array[Vector2] = []
var _road_at := -1.0
var _stood := Vector2.ZERO
var _stood_at := 0.0


## 그리로 가는 쪽. 가마나 통나무 더미가 막고 있으면 돌아가는 길을 찾습니다.
func _toward(at: Vector2) -> Vector2:
	var here := world.hero.position
	if world.free_line(here, at):
		_road.clear()
		return (at - here).normalized()
	if _road.is_empty() or world.clock - _road_at > 0.3:
		_road = world.way_to(here, at)
		_road_at = world.clock
	while _road.size() > 1 and here.distance_to(_road[0]) < 16.0:
		_road.remove_at(0)
	if here.distance_to(_stood) > 60.0:
		_stood = here
		_stood_at = world.clock
	if world.clock - _stood_at > 1.2:      # 물건에 걸려 제자리걸음을 하고 있습니다. 아무 쪽으로나 비켜 섭니다
		if world.clock - _stood_at > 2.0:
			_stood = here
			_stood_at = world.clock
		return Vector2.from_angle(floorf(world.clock) * 2.4)
	return (_road[0] - here).normalized() if not _road.is_empty() else (at - here).normalized()


## 싸움도 이야기도 없이 땅과 동행만 남깁니다. 옮겨 놓은 자리에서 장면이나 말이 시작되면 동행이 멈춰 서기 때문입니다.
func _bare() -> void:
	world.kiln._rules = {}
	world._data.fights = []
	for part: String in ["scenes", "bounds", "nudges"]:
		world._data.get("town", {}).erase(part)
	world.begin(0)
	await _frames(3)
	for one: Companion in _walkers():      # 일부러 뒤에서 걷는 사람도 곁까지 오게 합니다
		one.behind = 0.0


## 지금 주인공을 따라다니는 사람들. 넷이 함께 걸을 때는 셋, 마을에서는 그때 함께 온 사람들입니다.
func _walkers() -> Array:
	if world.party.on():
		return world.party.mates
	var out: Array = world.town.folk.values().filter(func(one: Companion) -> bool: return one.following) if world.town.on() else []
	return out if not out.is_empty() or world.guest == null else [world.guest]


## one 을 there 에 떨어뜨려 놓습니다. sec 초 안에 주인공의 곁까지 오면 true. 넷이 함께 걸을 때는 곁이 아니라 저마다의 자리(Rules.PARTY.walk)에 섭니다.
func _comes(one: Companion, there: Vector2, sec: float) -> bool:
	var near := 134.0
	if one is Fellow:
		var walk: Array = Rules.PARTY.walk[one.id]
		near = float(walk[0]) + absf(walk[1]) + 60.0
	one.place(there, Vector2.DOWN)
	one.following = true
	one._met = true
	var from := world.clock
	while Rules.span(one.position - world.hero.position) >= near:
		if world.clock - from > sec:
			return false
		await _frames(1)
	return true


func _part_nook() -> void:
	await _bare()
	world.way_to(world.hero.position, world.hero.position)
	var lands := _lands()
	var bad := []
	var tried := 0
	for land: Array in lands.slice(1):
		for cell: Vector2i in [land[0], land[land.size() / 2], land[-1]].slice(0, mini(land.size(), 3)):
			var at := world._grid.get_point_position(cell)
			var home := _near_land(at, lands[0])
			if home == Vector2.INF or not _can_leave(at, home):      # 사람도 드나들 수 없는 데는 보지 않습니다
				continue
			tried += 1
			if not _follow(at, home):
				bad.append("%s 에서 나오지 못함" % at)
			if not _follow(home, at):
				bad.append("%s 로 들어가지 못함" % at)
			world.hero.position = home
			for one: Companion in _walkers():
				if not await _comes(one, world.settle(at), 12.0):
					bad.append("%s 에서 동행이 따라오지 못함(%s)" % [at, one.position.round()])
	_check("구석 %d곳의 %d자리에서 길을 찾아 드나든다 %s" % [lands.size() - 1, tried, bad], bad.is_empty())


func _part_edge() -> void:
	await _bare()
	_unbar()
	var doors: Array = world._data.get("exits", [])
	var bad := doors.filter(func(door: Dictionary) -> bool: return Rules.span(world.settle(Fight._point(door.at)) - Fight._point(door.at)) >= float(door.near))
	_check("나가는 자리 %d곳이 모두 걸어 닿는 데 있다 %s" % [doors.size(), bad], bad.is_empty())
	world._data.exits = []
	bad = []
	var seen := 0
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		for mouth: Vector2 in _mouths(way):
			seen += 1
			world.hero.position = world.settle(mouth - way * 240.0)
			for one: Companion in _walkers():
				one.place(world.settle(world.hero.position - way * 90.0), way)
				one.following = true
			var aside := Vector2(-way.y, way.x)
			for row: Array in [["걸으면", way, ""], ["비스듬히 걸으면", (way + aside).normalized(), ""], ["반대로 비스듬히 걸으면", (way - aside).normalized(), ""], ["구르면", way, "roll"], ["떠밀리면", Vector2.ZERO, "shove"]]:
				_move = row[1]
				for i in 110:
					if row[2] == "roll" and world.hero.state == "idle":
						world.hero.press("roll")
					elif row[2] == "shove" and i % 30 == 0:
						world.hero.shove(way, 260.0)
					await _frames(1)
					if _outside(world.hero.position):
						bad.append("%s 쪽 끝 %s 에서 %s 주인공이 %s" % [way, mouth.round(), row[0], world.hero.position.round()])
						break
				_move = Vector2.ZERO
			await _frames(150)
			var stood := _walkers().map(func(one: Companion) -> Vector2: return one.position)
			await _frames(20)
			_shoot("edge_%d" % seen)
			for i in stood.size():
				var one: Companion = _walkers()[i]
				if _outside(one.position) or one._speed > 12.0 and one.position.distance_to(stood[i]) < 20.0:
					bad.append("%s 쪽 끝 %s 에서 동행이 %s(빠르기 %.0f)" % [way, mouth.round(), one.position.round(), one._speed])
	_check("맵의 끝에 닿은 %d곳에서 밖으로 나가지 않는다 %s" % [seen, bad], bad.is_empty())
	world._data.exits = doors


## 벽에 붙어 미끄러질 때는 걸을 자리의 칸(4px)에 맞추느라 조금 더 나갈 수 있습니다.
func _outside(at: Vector2) -> bool:
	return not world.land().grow(6.0).has_point(at)


## 걸을 자리가 그림의 way 쪽 끝에 닿은 데들. 이어진 것마다 그 한가운데입니다.
func _mouths(way: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if world._walk == null:
		return out
	var many := world._walk.get_size()
	var one := world.map_size / Vector2(many)
	var from := -1
	for i in (many.y if way.x != 0.0 else many.x) + 1:
		var cell := Vector2i(0 if way.x < 0.0 else many.x - 1, i) if way.x != 0.0 else Vector2i(i, 0 if way.y < 0.0 else many.y - 1)
		if i < (many.y if way.x != 0.0 else many.x) and world._walk.get_bitv(cell):
			from = i if from < 0 else from
		elif from >= 0:
			out.append((Vector2((cell.x if way.x != 0.0 else (from + i - 1) / 2), ((from + i - 1) / 2 if way.x != 0.0 else cell.y)) + Vector2(0.5, 0.5)) * one)
			from = -1
	return out


func _part_skip() -> void:
	var town := world.town
	_unbar()
	var scenes: Array = town._rules.get("scenes", [])
	var done: Array = town.story().get_or_add("done", {}).get_or_add(world.place, [])
	var before := done.duplicate()
	for i in scenes.size():
		if not scenes[i].has("in"):
			continue
		done.assign(scenes.slice(0, i).map(func(row: Dictionary) -> String: return row.id))      # 이 장면을 보기 바로 앞입니다. 한 장 안에 셈하므로 이야기는 움직이지 않습니다
		var goals := {}
		for row: Dictionary in scenes.slice(i + 1):
			if row.has("in"):
				goals[row.id] = _box(row["in"])
		for row: Dictionary in world._data.exits:
			if row.has("after") and not town.holds(row):
				goals["닫힌 문 %s" % [row.at]] = Rect2(Fight._point(row.at), Vector2.ZERO).grow(row.near)
		var net := _box(scenes[i]["in"]).grow(-MARGIN)
		var road := _way_past(Fight._point(scenes[i].get("start", world._data.start)), func(at: Vector2) -> bool: return net.has_point(at), goals, town._rules.get("bounds", []).filter(town.holds))
		_check("%s 를 지나쳐 갈 길이 없다 %s" % [scenes[i].id, road], road.is_empty())
	done.assign(before)


static func _box(area: Array) -> Rect2:
	return Rect2(area[0], area[1], area[2] - area[0], area[3] - area[1])


## from 에서 shut(자리를 받아, 밟으면 안 되는 데인지)을 밟지 않고 goals 가운데 하나에 닿는 길을 [그 이름, 지나는 자리들] 로. 없으면 [] 입니다.
func _way_past(from: Vector2, shut: Callable, goals: Dictionary, bounds: Array) -> Array:
	var wide := int(world.map_size.x / MARGIN) + 1
	var seen := PackedByteArray()
	seen.resize(wide * (int(world.map_size.y / MARGIN) + 1))
	var edge: Array[Vector2] = [world.settle(from)]
	var came := PackedInt32Array([-1])
	var k := 0
	while k < edge.size():
		for i in 8:
			var to := edge[k]
			for step in 2:
				to = world.settle(to + Vector2.from_angle(TAU * i / 8.0) * 6.0)
			for rule: Dictionary in bounds:
				if rule.has("in") and not _box(rule["in"]).has_point(to):
					to = world.settle(to.clamp(_box(rule["in"]).position, _box(rule["in"]).end))
				elif rule.has("edge") and to.distance_to(Fight._point(rule.edge)) < rule.edge[2]:
					to = edge[k]
			if shut.call(to) or not Rect2(Vector2.ZERO, world.map_size).has_point(to):
				continue
			var key := int(to.y / MARGIN) * wide + int(to.x / MARGIN)
			if seen[key]:
				continue
			seen[key] = 1
			edge.append(to)
			came.append(k)
			for name: String in goals:
				if goals[name].has_point(to):
					var road := []
					var at := edge.size() - 1
					while at >= 0:
						if road.is_empty() or edge[at].distance_to(road[0]) > 260.0:
							road.push_front(edge[at].round())
						at = came[at]
					return [name, road]
		k += 1
	return []


## 길을 막은 것은 언젠가 치워집니다. 치운 뒤의 땅을 봅니다.
func _unbar() -> void:
	if world._data.has("barricade"):
		world.barricade.burn_down()


func _part_hints() -> void:
	_unbar()
	var scenes: Array = world.town._rules.get("scenes", []).filter(func(row: Dictionary) -> bool: return row.has("in"))
	world.way_to(world.hero.position, world.hero.position)
	var land: Array = _lands()[0]
	for rule: Dictionary in world.town._rules.get("nudges", []).filter(func(row: Dictionary) -> bool: return row.has("in")):
		var door: Dictionary = world._data.exits[0]
		var goal := Fight._point(door.at)
		if rule.has("until"):
			goal = _box((scenes.filter(func(row: Dictionary) -> bool: return row.id == rule.until) + scenes)[0]["in"]).get_center()
		var text: String = rule.say[0][1]
		var way := Vector2.ZERO
		for word: String in SIDES:
			if text.contains(word):
				way += SIDES[word]
		var seen := 0
		var off := []
		for cell: Vector2i in land:
			var at := world._grid.get_point_position(cell)
			if cell.x % 5 != 0 or cell.y % 5 != 0 or not _box(rule["in"]).has_point(at):      # 100px 마다
				continue
			if not rule.has("until") and Rules.span(at - goal) < float(door.near):      # 이미 문을 밟았습니다
				continue
			var ahead := at
			for spot in world.way_to(at, goal):
				ahead = spot
				if at.distance_to(ahead) > 400.0:
					break
			seen += 1
			if absf(way.sign().angle_to(ahead - at)) > PI / 2.0:
				off.append(at)
		_check("귀띔에 적힌 쪽이 맞다: %s (%d곳 가운데 %d곳에서 어긋남 %s)" % [text, seen, off.size(), off.slice(0, 4)], way != Vector2.ZERO and seen >= 20 and off.size() * 20 <= seen)


func _part_gates() -> void:
	_unbar()
	var doors: Array = world._data.get("exits", [])
	for door: Dictionary in doors:
		var at := Fight._point(door.at)
		var from := world.settle(Fight._point(world._data.start))
		for spot in world.way_to(from, at):      # 길을 따라 문에서 600px 앞까지 온 자리
			if spot.distance_to(at) < 600.0:
				break
			from = spot
		var ends := {Vector2.LEFT: at.x, Vector2.RIGHT: world.map_size.x - at.x, Vector2.UP: at.y, Vector2.DOWN: world.map_size.y - at.y}
		var way: Vector2 = ends.find_key(ends.values().min())      # 문은 길(route)의 끝이 가는 쪽, 길이 적혀 있지 않으면 가장 가까운 맵의 끝 쪽으로 나 있습니다
		var track: Array = world._data.get("route", [])
		if track.size() > 1:
			var last := Fight._point(track[-1]) - Fight._point(track[-2])
			way = Vector2(signf(last.x), 0) if absf(last.x) > absf(last.y) else Vector2(0, signf(last.y))
		var aside := Vector2(way.y, way.x).abs()
		var lanes := 0
		var past := []
		for side in range(-300, 301, 10):      # 길을 가로질러 늘어서서, 저마다 문 쪽의 키를 누르고 걷습니다
			var spot := from + aside * side
			if world.settle(spot).distance_to(spot) > 1.0:
				continue
			lanes += 1
			for i in 400:
				spot = world.settle(spot + way * 5.0)
				if doors.any(func(one: Dictionary) -> bool: return Rules.span(spot - Fight._point(one.at)) < float(one.near)):
					break
				if (spot - at).dot(way) > 40.0 and absf((spot - at).dot(aside)) < 300.0:
					past.append([(from + aside * side).round(), spot.round()])
					break
		_check("문 %s 의 옆으로 지나치지 않는다: %d줄로 걸어 %d줄이 지나침 %s" % [door.at, lanes, past.size(), past.slice(0, 3)], lanes >= 10 and past.is_empty())


func _part_ends() -> void:
	var town: Dictionary = world._data.get("town", {})
	var says: Array = town.get("bounds", []).filter(func(rule: Dictionary) -> bool: return rule.has("say")).map(func(rule: Dictionary) -> String: return rule.say[0][1]) + world._data.get("barred", []).map(func(rule: Dictionary) -> String: return rule.ask if world.guest and rule.has("ask") else rule.get("alone", ""))
	for part: String in ["scenes", "nudges"]:
		town.erase(part)
	world.remarks.setup([])
	world.remarks.reset()
	await _until(func() -> bool: return not world.passage.dark() and world.town.quiet(), 20.0)      # 맵이 열리며 하던 말이 끝난 뒤부터 봅니다
	var start := Fight._point(world._data.start)
	var told := func(ids: Variant) -> void: world.town.story().get_or_add("done", {}).get_or_add(world.place, []).append_array([ids] if ids is String else ids)      # 이 장면들을 본 것으로 합니다
	var seen := 0
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		for mouth: Vector2 in _mouths(way):
			if world._data.get("exits", []).any(func(door: Dictionary) -> bool: return mouth.distance_to(Fight._point(door.at)) < float(door.near) + 400.0):
				continue
			var from := start if start.distance_to(mouth) < 600.0 else world.settle(mouth - way * 420.0)
			for rule: Dictionary in town.get("bounds", []):      # 막는 말이 이야기가 나아간 뒤에야 시작되는 끝이면, 거기까지 본 것으로 하고 막는 자리의 바로 앞에서 걷습니다(첫눈 언덕의 동쪽 길은 에일라와 헤어진 뒤). 그 앞에는 걸어 닿지 못하는 것은 tools/art/hems.py 가 봅니다
				if rule.has("edge") and rule.has("after") and not world.town.holds(rule) and Fight._point(rule.edge).distance_to(mouth) < float(rule.edge[2]) + 500.0:
					told.call(rule.after)
					from = world.settle(Fight._point(rule.edge) - way * (float(rule.edge[2]) + 80.0))
			while true:      # 이야기가 나아간 뒤에야 갈 수 있는 데면, 막던 줄이 풀리는 대목까지 본 것으로 하고 봅니다(서리 싸움터의 서쪽 들판은 예배당의 마당에 닿은 뒤)
				var early: Array = town.get("bounds", []).filter(func(rule: Dictionary) -> bool: return rule.has("in") and rule.has("until") and world.town.holds(rule) and not _box(rule["in"]).has_point(from))
				if early.is_empty():
					break
				told.call(early[0].until)
			world.hero.position = from
			for one: Companion in _walkers():
				one.place(world.settle(from - way * 90.0), way)
			await _frames(3)
			if world.hero.position.distance_to(from) > 200.0:
				print("-- %s 쪽 끝 %s 에는 아직 갈 수 없다(이야기가 %s 에서 막음)" % [way, mouth.round(), world.hero.position.round()])
				continue
			seen += 1
			world.speech.clear()
			world._asked = 0.0
			world.town._asked = 0.0
			var heard := ""
			var close := INF
			_move = way
			for i in 240:
				await _frames(1)
				close = minf(close, (mouth - world.hero.position).dot(way))
				for text: String in world.speech.showing():
					heard = text if says.has(text) else heard
			_move = Vector2.ZERO
			_shoot("end_%d" % seen)
			_check("%s 쪽 끝 %s 에서 %.0fpx 앞에 막히며 말한다: %s" % [way, mouth.round(), close, heard], heard != "" and close > Fight.SHORE + 12.0)
	_check("나가지지 않는 끝이 %d곳 있다" % seen, seen > 0)


func _part_barred() -> void:
	var hero := world.hero
	var guest := world.guest
	world.remarks.setup([])
	world.remarks.reset()
	await _until(func() -> bool: return not world.passage.dark() and not world.cinema.busy and world.town.quiet(), 20.0)
	var rules: Array = world._data.get("barred", [])
	_check("말하며 막는 자리가 %d곳 있다" % rules.size(), not rules.is_empty())
	var bout: Dictionary = world._data.fights[world.fight] if world.fight < world._data.fights.size() else {}
	var battle: bool = not bout.is_empty() and not bout.get("sneak", false) and not bout.get("wild", false)
	var calm := func() -> void:      # 앞의 장면을 빼고, 싸움은 아래에서 시작할 때까지 기다리게 합니다. 적은 막는 자리에서 먼 맵의 가운데로 옮깁니다
		if battle:
			bout.erase("scene")
			bout.erase("wake_near")
			bout.wake_y = -INF
			world.begin(world.fight)
			for foe in world.foes:
				foe.position = world.settle(world.map_size * 0.5)
			await _frames(3)
	await calm.call()
	for rule: Dictionary in rules:
		var mid := Fight._point(rule.edge)
		var far := float(rule.edge[2])
		var way := (mid - _brink(mid, far)).normalized()
		var from := world.settle(mid - way * (far + 110.0))
		var who: Node2D = guest if guest and rule.has("ask") else hero
		var text: String = rule.ask if who == guest else rule.alone
		var deep := INF      # 막는 원의 가운데에 가장 가까이 간 거리
		var apart: bool = guest != null and not guest.following and not rule.get("fetch", false)      # 물러나 있는 동행은 말만 하고 그 자리에 남아야 합니다
		var stood := guest.position if guest else Vector2.ZERO
		var back := func() -> void:
			hero.enter("idle")
			hero.slide = Vector2.ZERO
			hero.position = from
			hero.hp = Rules.HERO.hp
			_move = Vector2.ZERO
			world.speech.clear()
			world._asked = 0.0
			await _frames(2)
		var on := func() -> bool: return world.speech.showing().has(text)

		# 구르고, 떠밀리고, 휘두르며 닿는 것. 구르는 사람은 쪽을 누른 채이고, 다 구른 뒤에도 손을 바로 떼지는 못합니다
		for row: Array in [["구르다", "roll"], ["떠밀려", ""], ["휘두르다", "attack"]]:
			var spoke := 0
			var met := 0
			for turn in 5:
				await back.call()
				hero.position = world.settle(mid - way * (far + (110.0 if row[1] == "roll" else 30.0)))
				hero.facing = way
				_move = way if row[1] != "" else Vector2.ZERO
				if row[1] == "":
					hero.shove(way, 260.0)
				var late := 0
				for i in 90:
					if row[1] != "" and i % 30 == 0 and (i == 0 or row[1] == "attack"):
						hero.press(row[1])
					await _frames(1)
					late = late + 1 if hero.state == "idle" and i > 6 else 0
					if late > 8:      # 0.15초
						_move = Vector2.ZERO
					deep = minf(deep, hero.position.distance_to(mid))
					met += int(hero.position.distance_to(mid) < far + 10.0)
					spoke += int(on.call())
			if row[1] == "attack" and world.unarmed():
				continue
			_check("%s 쪽: %s 닿아서는 말하지 않는다(다섯 번에 %d장을 닿아 있음)" % [way.round(), row[0], met], spoke == 0 and met > 10)

		# 그쪽으로 계속 걷는 것
		await back.call()
		_move = way
		var hit := -1.0
		var said: Array[float] = []
		var was := false
		var start := world.clock
		while world.clock - start < 8.0:
			await _frames(1)
			hero.hp = Rules.HERO.hp
			deep = minf(deep, hero.position.distance_to(mid))
			if hit < 0.0 and hero.position.distance_to(mid) < far + 10.0:
				hit = world.clock
			if on.call() and not was:
				said.append(world.clock - hit)
				_check("%s 쪽: 말하는 사람이 %s" % [way.round(), "동행" if who == guest else "주인공"], world.speech.talking().has(who))
				await _frames(20)
				_shoot("barred_%d_%d" % [int(hero.position.x), int(hero.position.y)])
			was = on.call()
		_move = Vector2.ZERO
		_check("%s 쪽: 막힌 뒤 %s초에 말한다: %s" % [way.round(), said.map(func(t: float) -> String: return "%.2f" % t), text], said.size() in [2, 3] and said[0] > 0.2 and said[0] < 0.7 and said[1] - said[0] > 3.1)
		_check("%s 쪽: 넘지 못한다(가장 가까이 간 자리가 줄에서 %.1fpx)" % [way.round(), deep - far], deep > far - 1.5)
		if guest and rule.get("fetch", false):
			_check("%s 쪽: 앞장서던 동행이 곁으로 돌아왔다" % way.round(), guest.following and Rules.span(guest.position - hero.position) < Companion.FAR + 10.0)
		if apart:
			_check("%s 쪽: 물러나 있는 동행이 그 자리에 남는다(%.1fpx)" % [way.round(), guest.position.distance_to(stood)], guest.position.distance_to(stood) < 3.0 and not guest.following)

		# 싸우는 동안. 맞지 않게 해 두고 그쪽으로 계속 걷습니다
		if battle:
			bout.erase("wake_y")
			_check("%s 쪽: 싸움이 시작된다" % way.round(), await _until(func() -> bool: return world.fighting, 2.0))
			await back.call()
			stood = guest.position if guest else Vector2.ZERO
			_move = way
			var clock := -1.0
			var moved := 0.0
			var spots := {}
			for i in 150:
				hero.safe = 1.0
				await _frames(1)
				if clock < 0.0 and on.call():
					clock = world.clock
				for foe in world.foes:
					moved += foe.position.distance_to(spots.get(foe, foe.position)) if on.call() else 0.0
					spots[foe] = foe.position
				if clock >= 0.0 and world.clock - clock >= 1.0:
					break
			_shoot("fight_%d_%d" % [int(hero.position.x), int(hero.position.y)])
			_check("%s 쪽: 말이 떠 있는 1초 동안 적이 모두 %.0fpx 움직였다(싸움이 멈추지 않는다)" % [way.round(), moved], clock >= 0.0 and moved > 20.0 and world.fighting)
			if apart:
				_check("%s 쪽: 싸우는 동안에도 동행이 그 자리에 남는다(%.1fpx)" % [way.round(), guest.position.distance_to(stood)], guest.position.distance_to(stood) < 3.0 and not guest.following)
			_move = Vector2.ZERO
			await calm.call()


## 막는 원의 둘레에서 걸어 다닐 수 있는 데의 한가운데. 여러 곳이면 맵의 시작에서 가까운 쪽입니다(T자 굴의 서쪽 팔은 원의 양쪽이 다 길).
func _brink(mid: Vector2, far: float) -> Vector2:
	var runs: Array[Array] = [[]]
	for i in 3000:
		var out := Vector2.from_angle(TAU * i / 3000.0)
		if world.open_line(mid + out * (far + 60.0), mid + out * (far + 8.0)):
			runs[-1].append(mid + out * far)
		elif not runs[-1].is_empty():
			runs.append([])
	var start := Fight._point(world._data.start)
	var best := Vector2.INF
	for run: Array in runs:
		if not run.is_empty() and (run[run.size() / 2] as Vector2).distance_to(start) < best.distance_to(start):
			best = run[run.size() / 2]
	return best


func _part_follow() -> void:
	if _walkers().is_empty():
		return
	seed(100 + _first)      # 늘 같은 자리들을 봅니다. 걸리면 그 자리를 다시 볼 수 있습니다. 다른 자리들은 --first=1
	world._data.exits = []
	await _bare()
	world.way_to(world.hero.position, world.hero.position)
	var walkers := _walkers()
	var land: Array = _lands()[0]
	var bad := []
	for i in _tries:
		var here := world._grid.get_point_position(land[randi() % land.size()])
		var there := here
		while there.distance_to(here) < 160.0 or there.distance_to(here) > 420.0 or _way_round(there, here) > 1500.0:      # 벼랑의 위와 아래처럼, 가까워 보여도 멀리 돌아가야 하는 짝은 뺍니다
			there = world._grid.get_point_position(land[randi() % land.size()])
		world.hero.position = here
		var one: Companion = walkers[i % walkers.size()]
		if not await _comes(one, there, 9.0):
			bad.append("%s → %s (%s 에 섬)" % [there, here, one.position.round()])
	_check("동행 %d명이 %d번 가운데 %d번 걸림 %s" % [walkers.size(), _tries, bad.size(), bad.slice(0, 6)], bad.is_empty())


## 걸어서 가는 거리.
func _way_round(from: Vector2, to: Vector2) -> float:
	var sum := 0.0
	for at in world.way_to(from, to):
		sum += from.distance_to(at)
		from = at
	return sum


## 길 찾기의 칸을 서로 이어진 것끼리 묶어, 너른 것부터.
func _lands() -> Array:
	var grid := world._grid
	var mark := {}
	var lands := []
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var first := Vector2i(x, y)
			if grid.is_point_solid(first) or mark.has(first):
				continue
			var land: Array[Vector2i] = [first]
			mark[first] = true
			var k := 0
			while k < land.size():
				for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var to := land[k] + step
					if grid.region.has_point(to) and not grid.is_point_solid(to) and not mark.has(to):
						mark[to] = true
						land.append(to)
				k += 1
			lands.append(land)
	lands.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	return lands


## 너른 땅에서 at 과 200 넘게 떨어진 가장 가까운 자리.
func _near_land(at: Vector2, land: Array) -> Vector2:
	var best := Vector2.INF
	for cell: Vector2i in land:
		var spot := world._grid.get_point_position(cell)
		var d := spot.distance_to(at)
		if d > 200.0 and d < best.distance_to(at):
			best = spot
	return best


## 길 찾기가 준 길을 동행처럼 한 자리씩 밟아 가 봅니다.
func _follow(from: Vector2, to: Vector2) -> bool:
	var at := world.settle(from)
	var road := world.way_to(at, to)
	for i in 3000:
		while road.size() > 1 and at.distance_to(road[0]) < 12.0:
			road.remove_at(0)
		if at.distance_to(to) < 24.0:
			return true
		at = world.settle(at.move_toward(road[0], 4.0))
	return false


## 구석에 들어간 사람이 걸어서 빠져나올 수 있는지. 주인공처럼 조금씩 걸으며(Fight.settle) 갈 수 있는 자리를 넓혀 봅니다.
func _part_pocket() -> void:
	world._seen = {0: true, 1: true, 2: true}
	world.begin(2)
	await _frames(3)
	for from in _views:
		var goal := WAY.top_mid if from.y < 1200.0 else (WAY.snore if from.y < 2100.0 else WAY.camp)
		print("POCKET %s → %s, 길 %s" % [from, "나올 수 있음" if _can_leave(from, goal) else "갇힘", world.way_to(from, goal).slice(0, 4)])


func _can_leave(from: Vector2, goal: Vector2) -> bool:
	var seen := {}
	var edge: Array[Vector2] = [world.settle(from)]
	var steps := 0
	while steps < mini(edge.size(), 60000):
		var at := edge[steps]
		steps += 1
		for i in 8:
			var to := at
			for k in 3:
				to = world.settle(to + Vector2.from_angle(TAU * i / 8.0) * 5.0)
			var key := Vector2i(to / 8.0)
			if seen.has(key):
				continue
			seen[key] = true
			edge.append(to)
			if to.distance_to(goal) < 40.0:
				return true
	return false


func _make_film() -> void:
	await _set_up(_film)
	world._data.fights[0].wake_near = 420.0
	_mind = _battle
	var shot := 0
	var since := _every
	var began := world.clock
	while world.clock - began < _sec:
		await _frames(1)
		since += get_process_delta_time()
		if since >= _every - 0.001:
			since = 0.0
			RenderingServer.force_draw(false)
			var image := get_viewport().get_texture().get_image()
			if _near:
				var middle: Vector2 = world.hero.get_global_transform_with_canvas().origin
				var side := Vector2i(640, 460)
				var at := Vector2i(middle - Vector2(320, 290)).clamp(Vector2i.ZERO, image.get_size() - side)
				image = image.get_region(Rect2i(at, side))
			image.save_png(_shots.path_join("%04d.png" % shot))
			shot += 1
	print("%d장, 맞은 횟수 %d, 되찾은 칼 %d" % [shot, _hits, world.tandem.swords()])
