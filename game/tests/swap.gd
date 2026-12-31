extends Node
## 칼과 불의 대검을 바꿔 드는 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=lair --swap [--shots=폴더]
## 우두머리의 방: 하나뿐이면 바뀌지 않음 → 칼을 되찾고 하던 말이 끝나면 안내가 한 번 나옴 → 달리며, 휘두르며 바꿔 듦 → 구르기·맞기·불을 푸는 동안에는 바뀌지 않음 → 대검의 열이 남음
## → 막힌 입구: 들고 온 그대로이고, 불타는 시간은 칼을 들어도 흐르며, 불은 대검으로 벤 것에만 붙음 → 산속: 든 무기의 그림만 미리 읽혀 있고, 적과 싸우며 바꿔 치고, 쓰러지면 그 싸움을 시작할 때 든 것부터 듦 → 큰 공터: 다음 싸움으로 이어짐.
## 끝까지 맞으면 SWAP OK, 어긋나면 SWAP FAIL. 키와 휠은 tests/keys.gd 가, 저장하고 이어하기는 tests/save.gd 가 봅니다.
## 바뀐 직후의 그림을 여덟 방향으로 보기:  ... -- --map=den --both --swap --around --shots=폴더
##   줄은 S SE E NE N NW W SW, 칸은 바꾸기 바로 전과 그 뒤의 프레임(FRAMES)입니다. 서서(stand)와 달리며(run), 칼로(sword)와 대검으로(great) 바꾼 네 장이 나옵니다.
##   --around=stand 나 --around=run 은 그것만 찍습니다. 둘을 동시에 돌리면 빠릅니다.

signal gone      # 울리지 않습니다. 맵이 바뀌어 떠난 판의 시험은 여기서 멈춥니다

const FRAMES := [0, 1, 2, 3, 4, 6, 9, 14]      # 0 은 바꾸기 바로 전
const VIEW := Vector2i(260, 230)

static var _leg := 0
static var _failed := 0

var world: Fight
var _move := Vector2.ZERO
var _shots := ""
var _poses := []          # 여덟 방향으로 볼 자세
var _cards := 0           # 바꾸라는 안내가 나온 횟수
var _was := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--around"):
			_poses = ["stand", "run"].filter(func(pose: String) -> bool: return arg in ["--around", "--around=" + pose])
	await _frames(3)
	if not _poses.is_empty():
		await _around()
	else:
		_leg += 1
		match _leg:
			1: await _lair()
			2: await _way_out()
			3: await _mountain()
			_: await _den()
	print("SWAP OK" if _failed == 0 else "SWAP FAIL %d" % _failed)
	get_tree().quit(_failed)


func think(_dt: float) -> Vector2:
	if world.coach.now == "swap" and _was != "swap":
		_cards += 1
	_was = world.coach.now
	return _move


# --- 우두머리의 방 ---

func _lair() -> void:
	var hero := world.hero
	hero.press("swap")
	await _frames(20)
	_check("무기가 하나뿐이면 바뀌지 않는다", hero.held == "great" and hero.owned == ["great"] and hero.other() == "" and hero.has_fire() and _cards == 0)
	await _shoot("one")
	# 칼을 되찾고, 하던 말이 끝난 뒤에 안내가 나옵니다
	hero.position = Fight._point(world._data.finds.things[0].at)
	await _frames(3)
	var said := 0
	var early := false
	for i in 1200:
		if world.coach.now == "swap":
			break
		said += 0 if world.finds.quiet() else 1
		early = early or (world.finds.quiet() and not hero.owned.has("sword"))
		await _frames(1)
	_check("칼을 되찾고 하던 말이 끝나면 안내가 나온다 (말하는 데 %.1f초)" % (said / 60.0), hero.owned == ["great", "sword"] and world.coach.now == "swap" and said > 200 and not early \
		and world.finds.quiet() and world.speech.showing().is_empty())
	_check("칼을 되찾아도 들고 있던 것은 그대로다", hero.held == "great" and hero.other() == "sword")
	await _frames(20)
	await _shoot("card")
	hero.press("swap")
	await _frames(1)
	_check("서 있을 때는 누른 그 프레임에 바뀐다", hero.held == "sword" and hero.blows == Rules.SWORD and hero.figure.who == "hero" and hero.state == "idle" and not hero.has_fire())
	await _frames(1)
	await _shoot("to_sword")
	_check("바꾸면 안내가 닫힌다", world.coach.now == "" and world.coach.done.has("swap"))
	await _heat()
	await _on_the_run()
	await _cut_in()
	await _not_now()
	_check("안내는 한 번만 나온다 (%d번)" % _cards, _cards == 1)
	# 칼을 든 채 다음 맵으로 나갑니다
	for thing: Dictionary in world._data.finds.things.slice(1):
		world.finds._find(thing)
	await _hold("sword")
	hero.heat = 0.9
	hero.position = Fight._point(world._data.exits[1].at)
	await _frames(300)
	_check("다음 맵으로 나가지 못함 %s" % hero.position, false)


## 대검의 열은 칼을 드는 동안 그대로이고, 칼로는 오르지도 풀지도 못합니다.
func _heat() -> void:
	var hero := world.hero
	hero.heat = 0.7
	hero.warm(0.2)
	await _strike_once(Vector2.UP)
	_check("칼로 베어서는 열이 오르지 않는다", hero.held == "sword" and is_equal_approx(hero.heat, 0.7))
	hero.heat = 1.0
	hero.press("skill_1")
	await _frames(3)
	_check("칼을 든 동안에는 불을 풀지 못한다", hero.state == "idle" and hero.ablaze == 0.0 and not hero._hot.visible)
	await _swap()
	_check("다시 대검을 들면 열이 그대로 남아 있다", hero.held == "great" and hero.heat == 1.0 and hero.can_release() and hero.blows == Rules.GREATSWORD)
	await _frames(20)
	_check("달아오른 칼날도 다시 보인다", hero._hot.visible and hero._hot._seen > 0.9)
	await _shoot("to_great")


## 달리는 중에 바꿔도 걸음이 멈칫하지 않습니다.
func _on_the_run() -> void:
	var hero := world.hero
	hero.position = Vector2(700, 760)
	_move = Vector2.RIGHT
	await _frames(12)
	var slow := 0
	for i in 24:
		var from := hero.position
		if i in [6, 14]:
			hero.press("swap")
		await _frames(1)
		if absf(hero.position.x - from.x - Rules.HERO.speed / 60.0) > 0.01:
			slow += 1
	_move = Vector2.ZERO
	_check("달리며 두 번 바꿔도 멈칫하지 않는다 (느려진 프레임 %d)" % slow, slow == 0 and hero.held == "great" and hero.state == "idle")
	await _frames(5)


## 휘두르는 중에는 바로 끊고 바뀝니다. 그렇다고 더 자주 벨 수는 없습니다.
func _cut_in() -> void:
	var hero := world.hero
	hero.press("attack")
	await _frames(8)
	_check("대검을 젖히는 중이다", hero.state == "attack" and not hero._struck)
	hero.press("swap")
	hero.press("attack")
	await _frames(1)
	_check("젖히다 바꾸면 끊고, 미리 누른 공격은 바꿔 든 칼의 1단으로 바로 이어진다", hero.held == "sword" and hero.state == "attack" and hero.stage == 0 and hero.t < 0.02)
	await _until(func() -> bool: return hero.state == "idle")
	for round: Array in [["대검으로 벤 뒤 칼로", "great", 1], ["칼로 벤 뒤 대검으로", "sword", 1], ["대검으로 벤 뒤 칼을 거쳐 다시 대검으로", "great", 2]]:
		await _hold(round[1])
		await _frames(30)
		var first: Dictionary = hero.blows[0]
		hero.press("attack")
		await _until(func() -> bool: return hero._struck and hero.state == "attack")
		var since: float = hero.t
		for i in round[2]:
			hero.press("swap")
			await _frames(1)
			since += 1.0 / 60.0
		_check("%s: 벤 뒤에는 그 프레임에 바뀐다" % round[0], hero.held == ("sword" if (round[1] == "great") == (round[2] == 1) else "great") and hero.state == "idle")
		hero.press("attack")      # 한 번만 눌러 둬도 칠 수 있는 때에 나갑니다
		while hero.state != "attack" and since < 3.0:
			await _frames(1)
			since += 1.0 / 60.0
		_check("%s: 다음 공격은 본디 이을 수 있던 때(%.2f초)부터다 (%.2f초)" % [round[0], first.next, since], hero.stage == 0 and since >= first.next - 0.001 and since < first.next + 0.05)
		await _until(func() -> bool: return hero.state == "idle")


## 구르기, 맞기, 불을 푸는 동안에는 바뀌지 않습니다. 끝나기 직전에 누른 것만 끝나자마자 바뀝니다.
func _not_now() -> void:
	var hero := world.hero
	for round: Array in [["roll", 0.05, false], ["roll", 0.24, true], ["hurt", 0.02, false], ["hurt", 0.18, true], ["release", 0.1, false], ["release", 0.4, true]]:
		await _hold("great")
		await _frames(45)
		hero.position = Vector2(760, 760)
		hero.ablaze = 0.0
		hero.heat = 1.0
		hero.safe = 0.0
		match round[0]:
			"roll": hero.press("roll")
			"hurt": hero.take(1.0, Vector2.LEFT, 0.0)
			"release": hero.press("skill_1")
		await _frames(1)
		var kept: bool = hero.state == round[0]
		while hero.state == round[0]:
			if absf(hero.t - round[1]) < 0.009:
				hero.press("swap")
			kept = kept and hero.held == "great"
			await _frames(1)
		await _frames(1)
		var after := hero.held
		await _frames(15)
		_check("%s 도중(%.2f초)에 누르면 %s" % [round[0], round[1], "끝나자마자 바뀐다" if round[2] else "바뀌지 않는다"], kept and (after == "sword") == round[2] and (hero.held == "sword") == round[2])
	# 불을 풀려고 미리 누른 W 를, 뒤이어 누른 바꾸기가 빼앗지 않습니다
	await _hold("great")
	hero.ablaze = 0.0
	hero.heat = 1.0
	hero.press("roll")
	await _frames(14)
	hero.press("skill_1")
	hero.press("swap")
	await _until(func() -> bool: return hero.state != "roll")
	await _frames(2)
	_check("미리 누른 불 풀기가 먼저다", hero.state == "release" and hero.held == "great")
	await _until(func() -> bool: return hero.state == "idle")
	hero.ablaze = 0.0
	hero.heat = 0.4


# --- 막힌 입구 ---

func _way_out() -> void:
	var hero := world.hero
	var pile := world.barricade
	_check("칼을 든 채 다음 맵에 선다", world._data.has("barricade") and hero.held == "sword" and hero.owned == ["great", "sword"] and hero.figure.who == "hero" and hero.blows == Rules.SWORD)
	_check("지닌 대검의 열은 맵의 처음 것이다 %.2f" % hero.heat, hero.heat == Rules.HEAT.start)
	await _swap()
	world.restart()
	await _frames(2)
	_check("이 맵 처음부터를 고르면 들어설 때 든 것으로 돌아간다", hero.held == "sword" and hero.owned == ["great", "sword"] and hero.heat == Rules.HEAT.start)
	# 더미에서 떨어진 곳에서 불을 풀고 칼로 바꿉니다
	hero.position = Vector2(452, 1850)
	await _swap()
	hero.heat = 1.0
	hero.press("skill_1")
	await _until(func() -> bool: return hero.ablaze > 0.0 and hero.state == "idle")
	await _frames(10)
	await _shoot("ablaze")
	await _swap()
	var left := hero.ablaze
	await _frames(30)
	_check("불타는 시간은 칼을 들어도 흐른다 (%.2f → %.2f)" % [left, hero.ablaze], absf(left - hero.ablaze - 0.5) < 0.02 and not hero._hot.visible and not hero._hot._lamp.enabled)
	await _shoot("stowed")
	var top: float = pile._box.position.y
	hero.position = Vector2(452, top - 40.0)
	for i in 4:
		await _strike_once(Vector2.DOWN)
	_check("불타는 대검을 지니고 있어도, 칼로 벤 더미에는 불이 붙지 않는다 (%d번 벰, 남은 불 %.1f초)" % [pile.blows, hero.ablaze], pile.blows == 4 and pile.cause == "" and hero.ablaze > 1.0 and world.flames.count() == 0 and hero.heat == 0.0)
	await _swap()
	await _frames(10)
	_check("다시 대검을 들면 아직 불타고 있다", hero.ablaze > 0.0 and hero._hot.visible and hero._hot._fire > 0.9)
	await _strike_once(Vector2.DOWN)
	_check("그 대검으로 베면 불이 붙는다", pile.cause == "blade")
	await _shoot("caught")
	world.passage.carry("mountain", hero.hp)
	await gone


# --- 적과 싸우며 ---

func _mountain() -> void:
	var hero := world.hero
	_check("칼만 들려 주는 맵에도, 대검을 든 채 두 자루를 지니고 선다", hero.held == "great" and hero.owned == ["great", "sword"] and hero.figure.who == "hero_great" and hero.heat == Rules.HEAT.start)
	world._seen[0] = true      # 보초를 비추는 연출은 다른 시험이 봅니다
	await _ahead()
	hero.position = Fight._point(world._data.fights[0].retry)
	world.foes[0].awake = true
	await _until(func() -> bool: return world.fighting)
	# 대검의 열은 맞힌 만큼 오르고, 칼로는 오르지 않습니다
	var foe := world.foes[0]
	hero.safe = INF
	for id: String in ["great", "sword"]:
		await _hold(id)
		foe.hp = 60.0
		foe.enter("idle")
		var heat := hero.heat
		await _strike_once(Vector2.UP, foe)
		_check("%s: 적이 %d 만큼 다치고, 열은 %.2f 오른다" % [id, 60 - foe.hp, hero.heat - heat], is_equal_approx(60.0 - foe.hp, hero.blows[0].damage) and is_equal_approx(hero.heat - heat, Rules.HEAT.hit if id == "great" else 0.0))
	hero.ablaze = 6.0
	for id: String in ["sword", "great"]:
		await _hold(id)
		foe.hp = 60.0
		foe.enter("idle")
		foe.afire = 0.0
		await _strike_once(Vector2.UP, foe)
		_check("%s: 불타는 동안 맞은 적에게 불이 %s" % [id, "붙는다" if id == "great" else "붙지 않는다"], (foe.afire > 0.0) == (id == "great") and (world.flames.count() > 0) == (id == "great"))
	# 싸우다 바꿔 들고 쓰러지면, 그 싸움을 시작할 때 든 것부터 다시 듭니다
	await _fall("sword", "great")
	_check("대검으로 시작한 싸움은 대검으로 다시 한다", hero.held == "great" and hero.owned == ["great", "sword"] and hero.heat == Rules.HEAT.start and hero.hp == Rules.HERO.hp)
	await _hold("sword")
	await _frames(2)
	world.foes[0].awake = true
	await _until(func() -> bool: return world.fighting)
	await _fall("great", "sword")
	_check("칼로 시작한 싸움은 칼로 다시 한다", hero.held == "sword" and hero.owned == ["great", "sword"] and hero.figure.who == "hero")
	# 바꿔 가며 두 보초를 쓰러뜨립니다
	var used := {}
	hero.safe = INF
	for i in 1800:
		if not world.foes.any(func(f: Bandit) -> bool: return f.alive()):
			break
		var near: Bandit = null
		for f in world.foes:
			if f.alive() and (near == null or f.position.distance_to(hero.position) < near.position.distance_to(hero.position)):
				near = f
		var to := near.position - hero.position
		_move = to.normalized() * (1.0 if to.length() > 90.0 else 0.01)
		if to.length() < 130.0:
			hero.hold_attack()
		if i % 37 == 0:
			hero.press("swap")
		if hero.state == "attack" and hero._struck:
			used[hero.held] = used.get(hero.held, 0) + 1
		await _frames(1)
	_move = Vector2.ZERO
	await _frames(2)
	_check("두 무기를 바꿔 가며 이긴다 %s" % [used], used.size() == 2 and not world.fighting and world.fight == 1)
	await _hold("great")
	world.restart()
	await _frames(2)
	_check("이 맵 처음부터를 고르면 들어설 때 든 대검이다", hero.held == "great" and hero.owned == ["great", "sword"] and world.fight == 0)
	await _hold("sword")
	world.passage.carry("den", hero.hp)
	await gone


## 싸움이 있는 맵에서는 든 무기의 그림이 미리 읽히고, 들지 않은 무기의 것은 읽는 도중에 바꿔 들었어도 남지 않습니다(hero.gd 의 _rehearse).
func _ahead() -> void:
	var path := func(one: Array) -> String: return Figure.DIR % [one[0], one[1]]
	for id: String in ["sword", "great"]:
		await _hold("great" if id == "sword" else "sword")
		await _frames(2)
		await _hold(id)
		await _frames(1)
		for i in 2000:      # 뒤에서 읽는 것은 시험의 시계보다 느립니다
			if world.hero._cold.is_empty() and Hero._reading.is_empty():
				break
			OS.delay_msec(5)
			await _frames(1)
		var waits := Hero._moves(id).filter(func(one: Array) -> bool: return Figure.waiting(one[0], one[1]) > 0.0)
		var left := Hero._moves(world.hero.other()).filter(func(one: Array) -> bool: return ResourceLoader.has_cached(path.call(one)) and not Figure._sheets.has(path.call(one)))
		_check("%s: 든 무기의 그림은 모두 읽혀 있고(미리 읽은 것 %d개), 들지 않은 무기의 쓰지 않은 그림은 남지 않는다 %s" % [id, waits.size(), left], \
			Hero._moves(id).all(func(one: Array) -> bool: return Figure.ready(one[0], one[1])) and not waits.is_empty() and left.is_empty())


## 싸우다 to 로 바꿔 들고 쓰러집니다. 쓰러져 있는 동안에는 바뀌지 않습니다.
func _fall(to: String, back: String) -> void:
	var hero := world.hero
	await _hold(to)
	hero.safe = 0.0
	hero.take(9999.0, Vector2.DOWN)
	hero.press("swap")
	await _frames(30)
	_check("쓰러져 있는 동안에는 바뀌지 않는다", hero.held == to and hero.state == "down")
	await _until(func() -> bool: return hero.alive())
	await _frames(2)
	if hero.held != back:
		print("     다시 일어난 뒤 든 것: ", hero.held)


## 한 싸움이 끝나고 다음 싸움(우두머리)이 이어져도 지닌 것과 든 것이 그대로입니다.
func _den() -> void:
	var hero := world.hero
	_check("칼을 든 채 두 자루를 지니고 선다", hero.held == "sword" and hero.owned == ["great", "sword"])
	await _hold("great")
	hero.heat = 0.8
	await _hold("sword")
	for foe: Bandit in world.foes.duplicate():
		foe.take(9999.0, Vector2.DOWN, 0.0, false)
	await _until(func() -> bool: return world.fight == 1)
	await _frames(2)
	_check("다음 싸움으로 넘어가도 지닌 것과 든 것, 대검의 열이 그대로다 %.2f" % hero.heat, world.chief() != null and hero.held == "sword" and hero.owned == ["great", "sword"] and is_equal_approx(hero.heat, 0.8))


# --- 여덟 방향 ---

func _around() -> void:
	var hero := world.hero
	world.coach.visible = false
	world.hud.visible = false
	hero.safe = INF
	var spot := hero.position
	for pose: String in _poses:
		for to: String in ["sword", "great"]:
			var sheet := Image.create(FRAMES.size() * VIEW.x, 8 * VIEW.y, false, Image.FORMAT_RGB8)
			for way in 8:
				await _hold("great" if to == "sword" else "sword")
				hero.heat = 0.0
				var facing := Vector2.from_angle(PI / 2.0 - way * PI / 4.0)
				_move = Vector2.ZERO
				hero.position = spot
				hero.facing = facing
				world.cut_to(world._hero_view())
				await _frames(30)
				if pose == "run":
					hero.position = spot - facing * 60.0
					_move = facing
					await _frames(12)
				for i in FRAMES[-1] + 1:
					if FRAMES.has(i):
						_snip(sheet, Vector2i(FRAMES.find(i) * VIEW.x, way * VIEW.y))
					if i == 0:
						hero.press("swap")
					await _frames(1)
			_move = Vector2.ZERO
			sheet.save_png(_shots.path_join("%s_to_%s.png" % [pose, to]))


## 지금 화면에서 주인공의 둘레를 오려 sheet 의 at 에 붙입니다.
func _snip(sheet: Image, at: Vector2i) -> void:
	RenderingServer.force_draw(false)
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var feet := Vector2i(world.hero.get_global_transform_with_canvas().origin)
	sheet.blit_rect(image, Rect2i(feet - Vector2i(VIEW.x / 2, VIEW.y - 40), VIEW), at)


# --- 거들기 ---

## id 를 들고 서 있게 합니다.
func _hold(id: String) -> void:
	await _until(func() -> bool: return world.hero.state in ["idle", "attack"])
	if world.hero.held != id:
		await _swap()


func _swap() -> void:
	var was := world.hero.held
	world.hero.press("swap")
	await _until(func() -> bool: return world.hero.held != was)


## way 쪽으로 1단을 한 번 치고 끝나기를 기다립니다. foe 가 있으면 그 앞에 세워 놓고 칩니다.
func _strike_once(way: Vector2, foe: Bandit = null) -> void:
	var hero := world.hero
	await _until(func() -> bool: return hero.state == "idle" and hero._strike_wait <= 0.0 and hero._grace <= 0.0)
	hero.facing = way
	if foe:
		foe.slide = Vector2.ZERO
		foe.position = hero.position + way * 90.0
	hero.press("attack")
	await _until(func() -> bool: return hero.state == "attack")
	await _until(func() -> bool: return hero.state == "idle")


func _until(done: Callable) -> void:
	for i in 1200:
		if done.call():
			return
		await _frames(1)
	_check("20초를 기다려도 되지 않음 %s" % done, false)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
		if not is_inside_tree():
			await gone


func _shoot(id: String) -> void:
	if _shots == "":
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join("%d_%s.png" % [_leg, id]))


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failed += 1
