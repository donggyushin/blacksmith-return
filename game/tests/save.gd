extends Node
## 저장과 이어하기의 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --save [--shots=폴더]
## 시작 화면(기록 없음) → 시작하기 → 깨진 파일들 → 맵마다 저장하고 껐다 켠 것처럼 시작 화면으로 나갔다가 "이어하기"를 눌러, 나가기 전과 같은지 봅니다.
## 장면 도중에 나가면 그 장면부터 다시 나오는지, 다 본 장면은 다시 나오지 않는지, 이긴 싸움을 또 하지 않는지도 봅니다. 끝으로 두 "처음부터"를 눌러 봅니다.
## 다 맞으면 SAVE OK, 어긋나면 SAVE FAIL.
## 서로 기대지 않는 열다섯 토막으로 나눠 동시에 돌릴 수 있습니다: --part=first(감옥까지와 두 "처음부터"), --part=back(돌아온 공터부터 나루터까지), --part=night(나루터의 하룻밤과 그 밤이 생기기 전의 기록), --part=village(첫 마을), --part=kiln(마을 뒷산의 숯가마), --part=forge(그날 밤의 대장간), --part=pass(들꽃 고개의 두 싸움), --part=eve(들꽃 고개의 첫 저녁), --part=sack(붉은 안개 숲의 감자 자루), --part=woods(그 숲의 둘째 저녁), --part=vigil(서리 싸움터에서 불을 지키는 밤), --part=snow(첫눈 언덕의 눈싸움), --part=three(그 언덕에서 셋이 맞는 저녁과 아침), --part=gale(눈보라의 고개를 건너는 동안), --part=maps(모든 맵).
## 조각만 연 판:  ... -- --map=mountain --save  (이기고 맵을 넘어가도 아무것도 저장하지 않는지)
## 적은 한 번에 쓰러뜨리고 주인공은 옮겨 놓습니다. 싸움과 잠입과 장면 자체는 다른 시험이 봅니다.

const Kilns := preload("res://tests/kiln.gd")
const Towns := preload("res://tests/town.gd")
const TITLE := "res://scenes/title.tscn"

## 다른 시험(tests/journey.gd)이 껐다 켜는 손(_same, _reopen, _opened)만 빌려 쓸 때 켭니다. 제 차례의 시험은 하지 않습니다.
var lent := false
var world: Fight
var _shots := ""
var _failed := 0
var _count := 0


func _ready() -> void:
	if lent:
		return
	Engine.time_scale = 2.0      # 긴 장면을 기다리는 시간을 줄입니다. 한 프레임이 1/30초로, 게임이 한 번에 나아가는 가장 큰 걸음입니다
	var parts := ["first", "back", "night", "village", "kiln", "forge", "pass", "eve", "sack", "woods", "vigil", "snow", "three", "gale", "maps"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--part="):
			parts = [arg.trim_prefix("--part=")]
	if Array(OS.get_cmdline_user_args()).any(func(arg: String) -> bool: return arg.begins_with("--map=")):
		await _piece()
	else:
		await _first()
		if "first" in parts:
			await _broken()
			await _mountain()
			await _cave()
			await _den()
			await _jail()
		if "back" in parts:
			await _den_back()
			await _lair()
			await _way_out()
			await _road()
			await _ferry()
		if "night" in parts:
			await _night()
		if "village" in parts:
			await _village()
			await _third_morning()
		if "kiln" in parts:
			await _kiln()
		if "forge" in parts:
			await _forge()
		if "pass" in parts:
			await _pass()
		if "maps" in parts:
			await _every_map()
		if "eve" in parts:
			await _eve()
		if "sack" in parts:
			await _sack()
		if "woods" in parts:
			await _woods()
		if "vigil" in parts:
			await _vigil()
		if "snow" in parts:
			await _snow()
		if "three" in parts:
			await _three()
		if "gale" in parts:
			await _gale()
		if "first" in parts:
			await _again()
	print("SAVE OK" if _failed == 0 else "SAVE FAIL %d" % _failed)
	get_tree().quit(_failed)


func _exit_tree() -> void:
	DirAccess.remove_absolute(Save.path())


# --- 시작 화면 ---

func _first() -> void:
	await _frames(100)
	_check("기록이 없으면 시작하기가 골라져 있다", _entries() == ["시작하기", "설정", "끝내기"] and _chosen() == "시작하기")
	await _shoot("title_new")
	_check("시험은 진짜 기록을 쓰지 않는다 " + Save.path(), Save.path() != Save.FILE and not FileAccess.file_exists(Save.path()))
	await _tap(KEY_ENTER)
	await _opened()
	_check("시작하면 첫 맵이 열리고 바로 저장된다", _map() == Fight.FIRST_MAP and Save.read().get("map", "") == Fight.FIRST_MAP)
	await _until(func() -> bool: return world.hud._saved > 0.35)
	_check("저장한 순간 불씨가 켜진다", world.hud.visible and world.hud._saved < Hud.SAVED)
	await _shoot("saved_start", 1)


## 깨졌거나 판이 다른 파일은 없는 것으로 칩니다.
func _broken() -> void:
	var good := FileAccess.get_file_as_string(Save.path())
	var bad := {
		"빈 파일": "",
		"엉뚱한 글": "이것은 저장 파일이 아닙니다\n{}",
		"쓰다가 끊긴 파일": good.left(good.length() / 2),
		"한 글자가 바뀐 파일": good.replace("i:3", "i:9"),
		"판이 다른 파일": _signed({"version": Save.VERSION + 1, "map": Fight.FIRST_MAP}),
		"없는 맵의 파일": _signed({"version": Save.VERSION, "map": "nowhere"}),
		"짜임이 다른 파일": _signed([1, 2, 3]),
	}
	for what: String in bad:
		_check(what + "은 시험이 바꾼 것이다", bad[what] != good)
		_put(bad[what].to_utf8_buffer())
		_check(what + "은 없는 것으로 친다", Save.read().is_empty())
	_put(PackedByteArray([0, 255, 254, 10, 200, 0, 7]))
	await _quit()
	_check("깨진 파일이 있으면 시작하기만 있다", _entries()[0] == "시작하기")
	await _tap(KEY_ENTER)
	await _opened()
	_check("깨진 파일이 있어도 새로 시작하고, 새 기록으로 바뀐다", _map() == Fight.FIRST_MAP and Save.read().get("map", "") == Fight.FIRST_MAP)
	# 나중에 칸이 더해져도, 그 칸이 없는 옛 파일은 처음 값으로 읽힙니다
	_put(_signed({"version": Save.VERSION, "map": "den"}).to_utf8_buffer())
	await _reopen()
	_check("적혀 있지 않은 칸은 처음 값이다", _map() == "den" and world.fight == 0 and world.hero.bag.count("potion") == Items.START.potion)


## 두 "처음부터". 멈춤 화면의 것은 이 맵의 처음이고, 시작 화면의 것은 기록을 지우고 새로 시작하는 것입니다.
func _again() -> void:
	world.hero.bag.take("potion")      # 처음 가방과 다른 짐을 들고 들어섭니다
	await _go("den_back")
	var came := _state()
	world.coach.did("roll")
	came["짐"].done.roll = true      # 이미 본 안내는 되돌아가지 않습니다
	world.begin(1)
	world.hero.bag.take("potion")
	await _frames(5)
	await _reopen()
	_check("들어설 때의 짐과 지금의 짐을 따로 저장한다", world.fight == 1 and world.hero.bag.cells != came["짐"].cells)
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 맵의 처음과 들어설 때의 짐으로 돌아간다", _state() == came)
	await _same("멈춤 화면의 처음부터")
	var kept := FileAccess.get_file_as_string(Save.path())
	await _quit()
	_check("기록이 있으면 이어하기가 맨 위에 골라져 있다", _entries() == ["이어하기", "처음부터", "설정", "끝내기"] and _chosen() == "이어하기")
	await _shoot("title_saved")
	for how: Callable in [_tap.bind(KEY_ESCAPE), _tap.bind(KEY_ENTER), _click.bind(false)]:
		await _tap(KEY_DOWN)
		await _tap(KEY_ENTER)
		_check("처음부터를 누르면 묻는다", _ask().visible and get_tree().current_scene is Title)
		await _shoot("ask_no")
		await how.call()
		_check("그만두면 기록이 그대로 있고 처음부터로 돌아온다", not _ask().visible and _chosen() == "처음부터" and FileAccess.get_file_as_string(Save.path()) == kept)
		await _tap(KEY_UP)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await _tap(KEY_LEFT)
	await _shoot("ask_yes")
	await _tap(KEY_ENTER)
	await _opened()
	_check("지우고 처음부터 시작한다", _map() == Fight.FIRST_MAP and world.fight == 0 and world.hero.bag.count("potion") == Items.START.potion \
		and world.coach.done.is_empty() and Save.read().map == Fight.FIRST_MAP and Save.read().fight == 0)


# --- 맵마다 ---

func _mountain() -> void:
	await _go(Fight.FIRST_MAP)
	world.hero.bag.take("potion")
	await _reopen()
	_check("맵에 들어서서 바로 껐으면 맵의 처음에서 이어진다", world.hero.position == Fight._point(world._data.start) and world.hero.bag.count("potion") == Items.START.potion)
	var first := world._pickups[0].position
	world.hero.position = first
	await _frames(5)
	world.hero.bag.assign(1, "potion")
	world.hero.bag.cells[5] = world.hero.bag.cells[0]
	world.hero.bag.cells[0] = {}
	world.coach.did("walk")
	_check("물건을 주웠다", world.hero.bag.count("potion") == Items.START.potion + 1 and world.hero.bag.quick == (["", "potion"] as Array[String]))
	await _meet()
	await _same("싸움 앞의 장면을 본 뒤")
	_check("그 싸움 앞에서 이어지고, 본 장면은 다시 나오지 않는다", _at_retry(0) and world._seen.has(0) and not world.cinema.busy)
	world.hero.bag.take("potion")
	_beat()
	await _frames(5)
	await _same("싸움에서 이긴 뒤")
	_check("이긴 보초는 다시 나오지 않는다", world.fight == 1 and world.foes.is_empty() and _at_retry(0))


func _cave() -> void:
	await _go("cave")
	for foe: Bandit in world.foes.slice(0, 2):
		world.remove(foe)
	world.hero.position = world._pickups[0].position
	await _frames(3)
	world.hero.position = Fight._point(world._data.camps[1])
	await _frames(5)
	await _same("두 번째 쉼터")
	_check("지나온 쉼터에서 이어지고, 쓰러뜨린 보초만 없다", world.hero.position.distance_to(Fight._point(world._data.camps[1])) < 30.0 \
		and world.foes.map(func(foe: Bandit) -> int: return foe.number) == [2, 3, 4, 5, 6, 7])
	_beat()
	await _until(func() -> bool: return world.fight == 1)
	await _frames(3)
	await _same("보초를 모두 쓰러뜨린 굴")


func _den() -> void:
	await _go("den")
	await _meet()
	await _same("졸개들의 잡담을 들은 뒤")
	_beat()
	await _until(func() -> bool: return world.ending.beat == "talk")
	await _same("우두머리가 드러나는 장면 도중")
	_check("그 장면의 처음부터 다시 나온다 " + world.ending.beat, world.fight == 1 and world.over and world.ending.beat == "quiet")
	await _until(func() -> bool: return not world.over)
	await _frames(3)
	await _same("우두머리와 마주 선 뒤")
	_check("장면 없이 우두머리 앞에서 이어진다", world.fight == 1 and not world.over and _at_retry(1) and world.chief().hp == Rules.CHIEF.hp)
	_beat()
	await _until(func() -> bool: return world.ending.beat == "unleash")
	await _same("압도하는 장면 도중")
	_check("우두머리를 다시 이기지 않아도 그 장면부터 나온다 " + world.ending.beat, world.over and world.ending.beat == "kneel" and not world.chief().alive())
	await _opened(world.get_instance_id(), 200.0)


func _jail() -> void:
	_check("장면이 끝나면 다음 맵이 열리고 저장된다", _map() == "jail" and Save.read().map == "jail" and not Save.read().begun)
	await _until(func() -> bool: return not world.over)
	await _frames(3)
	await _same("눈을 뜨는 장면을 다 본 뒤")
	_check("장면 없이 문이 열려 있고 동행이 따라온다", world.door_open() and world.guest.following and not world.packed and world._pickups.size() == 1)
	world.hero.position = Fight._point(world._data.pack.at)
	await _frames(5)
	await _same("가방을 챙긴 뒤")
	_check("가방을 지니고 있다", world.packed and world._pickups.is_empty() and world.door_open())


func _den_back() -> void:
	await _go("den_back")
	await _same("돌아온 공터에 들어선 뒤")
	for tries in 2:
		var goal: Array = world._data.fights[0].lure.goal
		world.hero.position = Vector2(goal[0], goal[1])
		if tries == 0:
			await _until(func() -> bool: return world.armed)
			await _reopen()
			_check("대검을 쥐는 장면 도중에 끄면 쥐기 전에서 이어진다", world.fight == 0 and world.unarmed() and not world.over)
	await _until(func() -> bool: return world.armed and not world.over)
	await _frames(3)
	await _same("대검을 쥔 뒤")
	_check("대검을 든 채 보초들 앞에서 이어진다", world.armed and world.fight == 1 and world.hero.has_fire() and _at_retry(1) and world.foes.size() == 4)
	await _until(func() -> bool: return world.fighting)
	_check("화면이 다 밝아진 뒤에 싸움이 시작된다", not world.passage.dark() and world.hero.hp == Rules.HERO.hp)
	_beat()
	await _until(func() -> bool: return world.comeback.beat == "talk")
	await _same("우두머리가 돌아오는 장면 도중")
	_check("그 장면의 처음부터 다시 나온다 " + world.comeback.beat, world.fight == 2 and world.over and world.comeback.beat == "hush")
	await _until(func() -> bool: return not world.over)
	await _frames(3)
	await _same("돌아온 우두머리와 마주 선 뒤")
	_check("장면 없이 우두머리 앞에서 이어진다", world.fight == 2 and world.comeback.beat == "" and not world.over and _at_retry(2) and world.chief().hp == Rules.FLAIL.hp)
	# 우두머리와 함께 쓰러졌습니다. 일어나기 전에 꺼도 이긴 것입니다
	world.hero.position = world.chief().position + Vector2(0, 120)
	await _until(func() -> bool: return world.fighting)
	_beat()
	world.hero.safe = 0.0
	world.hero_hit(9999.0, Vector2.DOWN)
	await _frames(5)
	_check("함께 쓰러져 있는 동안에도 이긴 것이 저장된다", not world.hero.alive() and Save.read().fight == 2 and Save.read().won)
	await _reopen()
	_check("일어나서, 가두는 장면이 처음부터 나온다 " + world.lockup.beat, world.hero.hp == Rules.HERO.hp and world.over and world.lockup.beat == "kneel")
	await _until(func() -> bool: return world.lockup.beat == "mercy")
	await _same("가두는 장면 도중")
	await _opened(world.get_instance_id(), 120.0)
	_check("가두는 장면이 끝나면 다음 맵이 열리고 저장된다", _map() == "jail_back" and Save.read().map == "jail_back" and not Save.read().begun)


## 뒤지는 방. 찾은 것은 찾은 채이고, 거기서 얻은 것도 지니고 있습니다.
func _lair() -> void:
	await _go("lair")
	var gold := world.hero.bag.gold
	for id: String in ["box", "sword"]:
		for thing: Dictionary in world._data.finds.things:
			if thing.id == id:
				world.finds._find(thing)
		await _frames(5)
		await _same("%s 을(를) 찾은 뒤" % id)
	_check("찾은 것이 다시 나오지 않고, 얻은 것을 지니고 있다 %s" % [world.finds.found], world.finds.found == (["box", "sword"] as Array[String]) and not world.finds._shut.box.visible \
		and world.hero.bag.gold > gold and world.hero.bag.count("order") == 1 and world.hero.owned == (["great", "sword"] as Array[String]))
	# 칼로 바꿔 들고 하나를 더 찾습니다. 저장하는 때에 든 무기도 함께 적힙니다
	world.hero.press("swap")
	await _until(func() -> bool: return world.hero.held == "sword")
	for thing: Dictionary in world._data.finds.things:
		if not world.finds.found.has(thing.id):
			world.finds._find(thing)
	await _frames(5)
	await _same("칼로 바꿔 든 뒤")
	_check("칼을 든 채 이어진다", world.hero.held == "sword" and not world.hero.has_fire() and world.hero.other() == "great")
	await _tap(KEY_M)
	_check("벽에서 뗀 지도도 남아 있어, 이어한 뒤에 펼쳐진다", world.hero.bag.count("map") == 1 and not world.finds._shut.map.visible and world.map_window.visible)
	await _tap(KEY_M)
	# 든 무기가 적혀 있지 않은 옛 기록(무기를 바꿀 수 없던 때의 것)
	var old := Save.read()
	for goods: Dictionary in [old.goods, old.entry]:
		_check("옛 기록에서 든 무기를 지웠다", goods.erase("held"))
	_put(_signed(old).to_utf8_buffer())
	await _reopen()
	_check("옛 기록도 읽힌다. 지닌 것은 그대로이고, 맵이 들려 준 대검을 든다", _map() == "lair" and world.hero.held == "great" and world.hero.figure.who == "hero_great" \
		and world.hero.owned == (["great", "sword"] as Array[String]) and world.finds.found.size() == world._data.finds.things.size())
	world.hero.press("swap")      # 다음 맵에는 칼을 든 채 들어섭니다
	await _until(func() -> bool: return world.hero.held == "sword")


## 막힌 길. 더미가 다 타서 트인 뒤에는 도로 막히지 않습니다.
func _way_out() -> void:
	await _go("cave_back")
	await _same("칼을 든 채 다음 맵에 들어선 뒤")
	_check("다음 맵에도 칼을 든 채 들어서고, 그대로 이어진다", world.hero.held == "sword" and world.hero.other() == "great")
	var at := world.barricade._at
	for done: bool in [false, true]:
		world.hero.position = at + Vector2(0, -200)
		world.barricade._catch(at.x, "floor")
		await _until(func() -> bool: return world.barricade.open if done else world.barricade._t > 1.0)
		await _frames(5)
		if done:
			await _same("막은 더미를 태운 뒤")
			world.hero.position = at + Vector2(0, -160)
			world.cut_to(world.hero.position)
			await _shoot("burnt")
		else:
			await _reopen()
		_check("더미가 타는 도중에 끄면 막힌 채이고, 다 탄 뒤에 끄면 트인 채다", world.barricade.open == done and world.open_line(at + Vector2(0, -120), at + Vector2(0, 40)) == done \
			and (Sound.music_id == world._data.barricade.music[0]) == done)


## 넓은 길. 무리마다 따로 저장됩니다. 이긴 무리는 이어해도 없고, 싸우는 도중에 꺼도 빼앗긴 것을 잃지 않습니다.
func _road() -> void:
	await _go("frontier")
	var all := world.foes.size()
	var first := world.foes.filter(func(foe: Bandit) -> bool: return foe.group == 0).size()
	for foe: Bandit in world.foes.duplicate():
		if foe.group == 0:
			world.remove(foe)
	await _frames(3)
	world.hero.position = Fight._point(world._data.camps[1])
	await _frames(5)
	await _same("무리 하나를 이긴 뒤")
	_check("이긴 무리만 없고, 지나온 쉼터에서 이어진다 %d" % world.foes.size(), world.foes.size() == all - first and world.won(0) and not world.won(1) \
		and world.hero.position.distance_to(Fight._point(world._data.camps[1])) < 30.0)
	world.hero.bag.gold += 50
	world.hero.bag.add("berry")
	var gold := world.hero.bag.gold
	world.hero.position = Fight._point(world._data.camps[2])
	await _frames(5)
	var thief: Goblin = world.foes.filter(func(foe: Bandit) -> bool: return foe is Goblin and foe.group == 1)[0]
	world.hero.position = world.settle(thief.position + Vector2(-150, 0))
	await _until(func() -> bool: return world.fighting)
	thief.stolen = world.loot.snatch(Rules.GOBLIN_KNIFE)
	await _frames(5)
	_check("금화를 빼앗긴 채 끈다 %d" % world.hero.bag.gold, world.hero.bag.gold < gold)
	await _reopen()
	_check("빼앗긴 것은 돌아와 있다 %d" % world.hero.bag.gold, world.hero.bag.gold == gold and world.hero.bag.count("berry") == 1 and not world.fighting)


## 하늘 나룻배. 어디까지 건넜는지가 배가 한 번 건널 때마다 저장되고, 건너는 도중에 끄면 그 배부터 다시 태웁니다.
func _ferry() -> void:
	await _go("ferry")
	await _parley()
	await _same("오크들과 손을 잡은 뒤")
	_check("만남은 다시 나오지 않는다 (%s)" % world.ferry.beat, world.ferry.beat == "load" and world.ferry.trip == 0)
	await _ride(["boss", "axe", "club"])
	await _until(func() -> bool: return world.ferry.beat == "load" and world.ferry.trip == 1)
	await _frames(3)
	await _same("첫 배가 건너간 뒤")
	_check("오크 셋은 저쪽에서 솥을 걸고 있다 %s" % [world.ferry.far], world.ferry.trip == 1 and world.ferry.far.size() == 3 \
		and world.ferry.folk.boss.position == world.ferry.folk.boss.away and world.ferry._camp.visible)
	await _ride(["reed", "elf", "priest"])
	await _until(func() -> bool: return world.ferry.boat.along() > 0.5)
	await _reopen()
	_check("건너는 도중에 껐으면 그 배부터 다시 태운다 %s" % [world.ferry.near()], world.ferry.beat == "load" and world.ferry.trip == 1 and world.ferry.near().size() == 5)
	await _go("frontier_back")
	await _frames(5)
	var kind: String = world.herd.critters[1].kind
	world.herd._catch(world.herd.critters[1])
	await _until(func() -> bool: return world.herd.beat == "tag")
	await _frames(3)
	await _same("이전 맵에서 슬라임을 잡은 뒤")
	_check("졸개 오크가 잡은 슬라임을 안고 있다", world.herd.runt.held == "catch" and world.passage.tale.ferry.slime == kind and not world.herd.critters[1].visible)
	await _go("ferry")
	await _frames(5)
	var came := _state()
	_check("슬라임을 데리고 돌아온 나루터는 건너던 자리 그대로다", world.ferry.trip == 1 and world.ferry.slime != "" and world.ferry.folk.runt.held == "catch")
	await _ride(["reed", "elf", "priest"])
	await _until(func() -> bool: return world.ferry.beat == "load" and world.ferry.trip == 2)
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 이 맵에 들어올 때의 자리로 돌아간다 (배 %d)" % world.ferry.trip, _state() == came and world.ferry.trip == 1 and world.ferry.near().size() == 5)


## 엘프와 성직자를 만나 기다리다가 오크들과 손을 잡기까지. 장면 도중에 끄면 그 장면의 앞부터 다시 나옵니다.
func _parley() -> void:
	var rules: Dictionary = world._data.ferry
	var alone := func() -> bool: return not world.over and not world.ferry.folk.boss.visible and not world.ferry.parley._chalk.visible and world.ferry.folk.elf.motion == "sit"
	var stop: String = rules.clash.talk.filter(func(line: Array) -> bool: return line.size() > 2 and line[2] == "burst")[0][1]
	_come_near()
	await _until(func() -> bool: return world.dialog.showing() == rules.meet.talk[5][1])
	await _reopen()
	_check("만나는 도중에 껐으면 선착장으로 걸어가는 데부터다 (%s)" % world.ferry.beat, world.ferry.beat == "arrive" and alone.call())
	_come_near()
	await _until(func() -> bool: return world.ferry.beat == "wait")
	await _frames(3)
	await _same("엘프와 성직자를 만난 뒤")
	_check("둘 곁에서 다시 기다린다 (%s)" % world.ferry.beat, world.ferry.beat == "wait" and alone.call() and not world.ferry.parley.came)
	world.hero.position = world.settle(Fight._point(rules.meet.elf) + Vector2(-70, 40))
	await _frames(2)
	_check("버섯을 받을 수 있다", world.ferry.parley.offer().get("do", "") == "eat")
	world.ferry.press()
	await _frames(50)
	await _same("버섯을 받아먹은 뒤")
	world.hero.position = world.settle(Fight._point(rules.meet.elf) + Vector2(-70, 40))
	_check("또 받지는 못한다", world.ferry.parley.ate and world.ferry.parley.offer().is_empty())
	await _until(func() -> bool: return world.dialog.showing() == stop)
	await _reopen()
	_check("오크들과 마주 선 도중에 껐으면 발소리를 들은 데부터다 (%s)" % world.ferry.beat, world.ferry.beat == "wait" and alone.call() and world.ferry.parley.came)
	await _until(func() -> bool: return world.dialog.showing() == stop)
	world.menu.restart.emit()
	await _frames(5)
	_check("도중에 처음부터 다시 하면 아직 만나지 않은 나루터다 (%s, %s)" % [world.ferry.beat, Sound.music_id], world.ferry.beat == "arrive" and alone.call() \
		and Sound.music_id == world._data.music[0] and world.hero.staged == "" and world.sky.color == world.dusk)
	_come_near()
	await _until(func() -> bool: return world.ferry.beat == "load")
	await _frames(3)
	_check("손을 잡은 뒤의 기록은 예전과 같은 모양이다", not world.passage.tale.ferry.has("wait"))


func _come_near() -> void:
	world.hero.position = world.settle(Fight._point(world._data.ferry.meet.stand))


## 나루터의 하룻밤. 대목마다 도중에 꺼도 그 대목부터 이어지고, 이 밤이 생기기 전에 다 건넌 판은 오크들과 작별하는 데서 이어집니다. 밤을 지나는 것 자체는 tests/camp.gd 가 봅니다.
func _night() -> void:
	await _go("ferry")
	world.hero.position = world.settle(Fight._point(world._data.ferry.meet.stand))
	await _until(func() -> bool: return world.ferry.beat == "load")
	await _frames(3)
	var old := Save.read()
	var was := Ferry.after(2, world._data.ferry).merged({"trip": 3, "slime": "yellow", "done": true}, true)
	was.far += ["runt", "hero", "slime"]
	old.tale = {"ferry": was}
	old.goods.tale = {"ferry": was}
	_put(_signed(old).to_utf8_buffer())
	await _reopen()
	_check("예전에 다 건넌 기록은 오크들과 작별하는 데서 이어진다 '%s'" % _part(), _part() == "farewell" and world.over and world.ferry.folk.boss.visible)
	await _frames(400)
	await _reopen()
	_check("작별하는 도중에 꺼도 작별부터 다시 본다 '%s'" % _part(), _part() == "farewell" and world.over and world.ferry.folk.boss.visible)
	await _until(func() -> bool: return _part() == "fire" and world.dialog.open, 90.0)
	await _frames(240)
	_check("넷이 더운물을 나눠 마시는 중이다 '%s'" % world.dialog.showing(), world.over and not world.ferry.camp.tea)
	await _reopen()
	_check("더운물을 마시는 도중에 껐으면 처음부터 다시 마신다", _part() == "fire" and world.over and not world.ferry.camp.tea and world.hero.staged == "sit")
	await _open_night("fire")
	await _same("모닥불에 둘러앉은 뒤", 9.0)
	var again: Array = []
	await _reopen()
	await _until(func() -> bool:
		if world.dialog.open:
			again.append(world.dialog.showing())
		return not world.over)
	_check("다 마셨으면 이어 해도 다시 마시지 않는다 %s" % [again], world.ferry.camp.tea and again.is_empty() and world.ferry.camp.awake().size() == 3)
	_check("서로 이름을 나눈 밤이면 이름표도 이름이다 %s %s" % [Names.tag("elf"), Names.tag("priest")], Names.known("elf") and Names.known("priest"))
	_check("밤에는 불과 풀벌레 소리가 함께 들린다 %s" % [Sound._loops.keys()], Sound._loops.has("fire") and Sound._loops.has("night"))
	get_tree().change_scene_to_file(TITLE)
	await _until(func() -> bool: return get_tree().current_scene is Title)
	_check("밤에 시작 화면으로 나가면 그 소리가 남지 않는다 %s" % [Sound._loops.keys()], Sound._loops.is_empty())
	await _reopen()
	await _open_night("fire")
	await _talk("elf")
	await _same("엘프와 이야기한 뒤", 9.0)
	_check("나눈 이야기를 기억한다 %s" % [world.ferry.camp.met], world.ferry.camp.met == ["elf"] and _part() == "fire")
	world.ferry.camp._chat("priest")
	await _until(func() -> bool: return world.dialog.open)
	await _reopen()
	_check("이야기하는 도중에 껐으면 그 사람과는 다시 이야기한다 %s" % [world.ferry.camp.met], world.ferry.camp.met == ["elf"] and _part() == "fire" and not world.dialog.open)
	await _open_night("fire")
	await _talk("priest")
	await _talk("reed")
	await _same("셋과 다 이야기한 뒤", 9.0)
	_check("리드와 성직자는 벌써 잠자리에 들었다 %s" % [world.ferry.camp.awake()], world.ferry.camp.awake() == ["elf"])
	world.hero.position = Fight._point(world._data.ferry.camp.beds.hero)
	await _frames(3)
	_check("천막 앞에서 잘 수 있다 %s" % [world.ferry.target], world.ferry.target.get("do", "") == "sleep")
	world.ferry.camp._sleep()
	await _open_night("watch")
	await _same("깊은 밤에 깬 뒤", 9.0)
	world.ferry.camp._confide()
	await _until(func() -> bool: return world.dialog.open)
	await _reopen()
	_check("깊은 밤의 이야기 도중에 껐으면 그 밤부터다 '%s'" % _part(), _part() == "watch" and world.vista.night == 1.0)
	await _open_night("watch")
	world.ferry.camp._confide()
	await _until(func() -> bool: return _part() == "morning")
	await _frames(30)
	await _reopen()
	_check("아침에 껐다 켜면 그 아침이다 '%s'" % _part(), _part() == "morning" and world.vista.night == 0.0)
	await _open_night("gone")
	_check("아침에는 무기를 다시 들고 있다 '%s'" % world.hero.held, world.hero.owned.has(world.hero.held))
	await _same("셋이 앞서 간 뒤", 9.0)
	_check("셋은 길에서 기다린다", ["reed", "elf", "priest"].all(func(id: String) -> bool: return world.ferry.folk[id].position.x > world.hero.position.x + 300.0))
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 이 맵에 들어올 때로 돌아간다 '%s' %s" % [_part(), world.ferry.beat], _part() == "" and world.ferry.trip == 0 and world.vista.night == 0.0 and world.hero.held != "" and world.ferry.camp._gear.is_empty())


## 첫 마을. 장면 도중에 끄면 그 장면의 앞에서 이어지고, 문을 닫은 마을과 불을 켠 저녁의 마을이 이어해도 그 모습 그대로인지 봅니다. 이야기를 지나는 것 자체는 tests/village.gd 가 봅니다.
func _village() -> void:
	await _go("village")
	world.hero.position = Vector2(1500, 1732)
	for id: String in ["smoke", "roofs", "behind"]:
		world.town.mark(id)
	await _frames(5)
	await _same("다리 위에서 이야기한 뒤")
	_check("다리 위에서 이어진다 %s" % world.hero.position, world.hero.position.distance_to(Vector2(1500, 1732)) < 30.0)
	world.hero.position = Vector2(3120, 1720)
	await _until(func() -> bool: return world.dialog.showing() == "오해 아니야.")
	await _reopen()
	_check("알아보는 도중에 껐으면 아직 문이 열려 있고 다리 위다", not world.town.did("meet") and world.homes.looks().inn[1] and world.homes.looks().bakery[2].all(func(shut: bool) -> bool: return not shut) \
		and world.hero.position.distance_to(Vector2(1500, 1732)) < 30.0 and world.town.folk.granny.visible)
	world.hero.position = Vector2(3120, 1720)
	await _settled_town("meet")
	await _same("마을이 문을 닫은 뒤")
	_check("문과 덧문이 모두 닫혀 있고, 장부를 꺼낼 수 있다", world.homes.looks().values().all(func(home: Array) -> bool: return not home[1] and home[2].all(func(shut: bool) -> bool: return shut)) \
		and world.town.calls() and not world.town.folk.innkeeper.visible)
	world.town.use("ledger")
	await _until(func() -> bool: return world.dialog.showing() == "알아요. 제가 물었어요.")
	await _reopen()
	_check("장부를 읽는 도중에 껐으면 장부를 다시 꺼낼 수 있다", world.town.calls() and not world.town.ledger.up and world.homes.looks().bakery[2].all(func(shut: bool) -> bool: return shut))
	world.town.use("ledger")
	await _settled_town("thunder")
	await _same("마을이 다시 문을 연 뒤")
	_check("저녁이고 창마다 불이 켜져 있으며, 여관의 문이 열려 있다 (%s, %s)" % [world.daylight.hour, Sound.music_id], world.daylight.hour == "dusk" and world.homes.looks().inn[1] and world.homes.looks().bakery[0] > 1.0 \
		and world.homes.looks().smithy[0] == 0.0 and Sound.music_id == "amberlight" and world.hero.bag.count("ledger") == 0)
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 해 지기 전의 마을이고, 장부도 다시 들고 있다 (%s, %s, %s, 장부 %d, %s)" % [world.daylight.hour, Sound.music_id, world.homes.looks().inn, world.hero.bag.count("ledger"), world.passage.tale], world.daylight.hour == "gold" and not world.town.did("meet") and world.hero.bag.count("ledger") == 1 \
		and world.homes.looks().inn[1] and Sound.music_id == "echoes_of_home")
	await _go("inn")
	for id: String in ["welcome", "innkeeper", "priest", "elf", "kid", "rooms"]:
		world.town.mark(id)
	await _frames(5)
	world.hero.position = _inside("night")
	await _until(func() -> bool: return world.passage.busy, 120.0)
	await _reopen()
	await _until(func() -> bool: return _map() == "village_day", 20.0)
	await _opened()
	_check("첫날 밤이 끝나 다음 날로 넘어가는 도중에 껐어도 이튿날이 온다 (%s)" % world.place, world.place == "village_day")
	world.hero.bag.earn(50)
	await _go("village_day")
	_check("이튿날은 새소리뿐인 조용한 아침으로 열린다 (%s)" % Sound.music_id, Sound.music_id == "")
	await _settled_town("wake")
	_check("장을 보러 나서면 장터의 곡이 흐른다 (%s)" % Sound.music_id, Sound.music_id == "village_fete")
	await _same("이튿날 여관 앞")
	await _trade(["haggle", "praise", "quit"])
	_check("빵값을 깎아만 두고 나왔다", not world.town.did("bread") and world.town.story().deals.bread == 5 and not world.over)
	await _same("빵값을 깎아만 두고 나온 뒤")
	var gold := world.hero.bag.gold
	await _trade(["buy"])
	_check("껐다 켜도 깎아 둔 값에 산다 (금화 %d → %d, 빵 %d)" % [gold, world.hero.bag.gold, world.hero.bag.count("bread")], world.town.did("bread") and world.hero.bag.count("bread") == 5 and world.hero.bag.gold == gold - 5)
	for id: String in ["herbs", "goods", "scale"]:
		world.town.mark(id)
	world.hero.position = Vector2(2520, 2720)
	await _frames(5)
	world.town.play(world.town._with("smith"))
	await _until(func() -> bool: return world.dialog.showing() == "……우리 집에도 이런 거 있었는데.")
	await _reopen()
	_check("대장간의 장면 도중에 껐으면 그 장면을 처음부터 다시 본다", not world.town.did("smithy") and not world.town._with("smith").is_empty() and world.town.folk.smith.motion == "carve")
	world.hero.position = Vector2(2520, 2720)
	await _frames(5)
	world.town.play(world.town._with("smith"))
	await _settled_town("smithy")
	_check("식은 대장간을 나서면 장터의 곡이 그치고 다른 곡으로 바뀐다 (%s)" % Sound.music_id, Sound.music_id == "overworld_folk")
	for id: String in ["outside", "villager_well", "kid"]:
		world.town.mark(id)
	await _frames(5)
	await _same("표시 셋 가운데 둘을 본 뒤")
	_check("남은 하나만 새로 할 이야기가 있다", world.town.news(world.town._now.innkeeper) and not world.town.news(world.town._now.kid) and not world.town.did("creak"))
	world.town.mark("innkeeper")
	await _settled_town("creak")
	world.hero.position = Vector2(4400, 860)
	await _frames(5)
	world.town.play(world.town._with("granny"))
	await _settled_town("mill")
	await _same("풍차의 이야기가 끝난 뒤")
	_check("뒷산에서 연기가 오르고, 막내는 풍차 곁에, 토비는 돌계단 밑에 있으며, 뒷산으로 가는 길이 열려 있다", world.town.stage._kiln.burning("") and world.town.folk.kid.position.distance_to(world.town.folk.granny.position) < 120.0 \
		and world.town.folk.priest.position.distance_to(Vector2(4530, 1446)) < 10.0 and world._data.exits.filter(world.town.holds).size() == 1)


## 빵집 주인에게 말을 걸어, 가게 창에서 picks 를 차례로 고릅니다. 고르는 손과 여러 가지로 사 보는 것은 tests/village.gd 가 봅니다.
func _trade(picks: Array) -> void:
	world.hero.position = Vector2(3590, 2470)
	await _frames(5)
	world.town.play(world.town._with("baker"))
	var shop: Shop = world.town.stage.shop
	for one: String in picks:
		await _until(func() -> bool: return shop.asking)
		shop.answer = one
		shop.asking = false
	await _until(func() -> bool: return not world.over)
	await _frames(5)


## 망치 소리가 돌아온 셋째 날 아침. 주전자를 맡긴 뒤와, 대장장이에게 인사한 뒤에 껐다 켭니다.
func _third_morning() -> void:
	await _go("village_morning")
	_check("안개 낀 아침에 열린다 (%s, %s)" % [world.daylight.hour, Sound.music_id], world.daylight.hour == "dawn" and Sound.music_id == "overworld_folk")
	world.hero.position = Vector2(2600, 2770)
	await _settled_town("kettle")
	await _same("주전자를 맡긴 뒤")
	_check("안개가 걷혔고, 대장장이는 망치질을 하고, 벽에는 살림살이가 걸려 있다", world.daylight.hour == "morning" and world.town.folk.smith.motion == "work" and world.town.stage.hooks.things().count("") == 1)
	for row: Array in [["kid", "ear"], ["smith", "last"]]:
		await _meet_with(row[0])
		await _settled_town(row[1])
	await _same("대장장이에게 인사한 뒤")
	_check("숫돌을 하나 받았고, 에일라와 토비는 북쪽 길목에서 기다린다 (%d개, %s)" % [world.hero.bag.count("whetstone"), world.town.folk.priest.position], world.hero.bag.count("whetstone") == 1 and world.town.folk.elf.position.y < 900.0 and world.town.folk.priest.position.y < 900.0)
	_check("한낮이고, 인사한 뒤의 곡이 흐른다 (%s, %s)" % [world.daylight.hour, Sound.music_id], world.daylight.hour == "noon" and Sound.music_id == "echoes_of_home" and world.town.did("last"))


## 들꽃 고개의 첫 저녁. 두 싸움은 이긴 것으로 칩니다. 대목의 도중에 끄면 그 대목의 앞이나 처음이고, 기다리며 나눈 이야기와 천막과 불은 그대로여야 합니다. 이야기를 지나는 것 자체는 tests/town.gd 가 봅니다.
func _eve() -> void:
	await _go("flower_pass")
	var town := func(ids: Array) -> bool: return ids.all(world.town.did)
	var walking := func() -> bool: return world.hero.held != "" and world.party.mates.all(func(mate: Fellow) -> bool: return mate.visible and mate.following) and ["reed", "elf", "priest"].all(func(id: String) -> bool: return not world.town.folk[id].visible)
	var looks := func() -> Array: return [world.daylight.hour, Sound.music_id, world.town.camp.gear(), snappedf(world.town.camp.size, 0.1)]
	world.begin(world._data.fights.size())
	for i in world._data.fights.size():
		world._seen[i] = true
	for id: String in ["honey", "won"]:
		world.town.mark(id)
	await _frames(5)
	world.hero.position = _inside("arrive")
	await _until(func() -> bool: return world.dialog.showing() == "저보다는 어려요.")
	await _reopen()
	_check("야영지에 닿은 장면 도중에 껐으면 아직 넷이 함께 걷고 있고 천막은 없다 %s" % [looks.call()], not world.town.did("arrive") and walking.call() and world.town.camp.gear().is_empty())
	world.hero.position = _inside("arrive")
	await _settled_town("arrive")
	await _same("천막을 친 뒤")
	_check("해가 저물고, 천막과 냄비가 놓였고, 무기는 내려놓았다 %s" % [looks.call()], looks.call() == ["dusk", "gentle_brew", ["tents", "pot"], 0.4] and world.hero.held == "" and world.party.mates.all(func(mate: Fellow) -> bool: return not mate.visible))
	await _meet_with("elf", Vector2(0, 60))
	await _settled_town("elf")
	await _meet_with("reed", Vector2(-80, -30))
	await _until(func() -> bool: return world.dialog.open)
	await _reopen()
	_check("이야기하는 도중에 껐으면 그 사람과는 다시 이야기한다", town.call(["arrive", "elf"]) and not world.town.did("reed") and world.town.news(world.town._now.reed) and not world.town.news(world.town._now.elf))
	await _meet_with("reed", Vector2(-80, -30))
	await _settled_town("reed")
	await _meet_with("priest", Vector2(0, -80))
	await _settled_town("priest")
	await _same("셋과 이야기한 뒤")
	_check("앉을 자리가 반짝인다", world.town._speaks(world._data.town.looks.filter(func(row: Dictionary) -> bool: return row.id == "seat")[0]) and not world.town.did("supper"))
	world.hero.position = world.settle(Fight._point(world.town._with("seat").start))
	await _frames(5)
	world.town.play(world.town._with("seat"))
	await _until(func() -> bool: return world.dialog.showing() == "벌 받을 때 먹는 건가요?")
	await _reopen()
	_check("밥 먹는 도중에 껐으면 아직 앉기 전이다 %s" % [looks.call()], not world.town.did("supper") and not world.over and looks.call() == ["dusk", "gentle_brew", ["tents", "pot"], 0.4])
	world.town.play(world.town._with("seat"))
	await _until(func() -> bool: return world.dialog.showing() == "……오늘은?", 120.0)
	await _reopen()
	await _until(func() -> bool: return world.dialog.open)
	_check("모닥불 앞에서 이야기하는 도중에 껐으면 그 밤의 처음부터다 '%s' %s" % [world.dialog.showing(), looks.call()], town.call(["supper"]) and not world.town.did("night") and world.town.playing == "night" and looks.call() == ["night", "childhood", ["tents", "wood"], 1.0]
		and "할아버지가 그러셨어. 리드도 언젠가 뽑을 거라고. 그때 갈아 주라고.".begins_with(world.dialog.showing()) and not world.town.folk.priest.visible)
	await _until(func() -> bool: return world.dialog.showing() == "토비 님, 눈이 퉁퉁 부었어요.", 120.0)
	await _reopen()
	await _until(func() -> bool: return world.dialog.open)
	_check("아침의 이야기 도중에 껐으면 그 아침의 처음부터다 '%s'" % world.dialog.showing(), town.call(["night"]) and world.town.playing == "morning" and "토비 님, 눈이 퉁퉁 부었어요.".begins_with(world.dialog.showing()) and world.vista.night == 0.0)
	await _settled_town("morning")
	await _same("넷이 다시 걷기 시작한 뒤")
	_check("천막을 걷었고, 무기를 다시 들었고, 북쪽 길이 열려 있다 %s" % [looks.call()], looks.call() == ["morning", "whistling_winds", [], 0.0] and walking.call() and world._data.exits.filter(world.town.holds).size() == 1)
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 고개의 어귀이고, 새벽이고, 넷이 함께 있다 %s" % [looks.call()], world.fight == 0 and not world.town.did("arrive") and looks.call() == [world._data.hours[0][0], "whistling_winds", [], 0.0] and walking.call()
		and world.party.mates.all(func(mate: Fellow) -> bool: return mate.position.distance_to(world.hero.position) < 400.0) and world.remarks.heard().is_empty())


## 붉은 안개 숲의 감자 자루. 싸움 앞의 장면, 싸움, 이긴 뒤의 장면마다 도중에 껐다 켭니다. 이긴 싸움을 또 하지 않고, 흘린 감자와 매달린 고치가 그때의 모습이어야 합니다.
func _sack() -> void:
	world.hero.owned.assign(["sword", "great"])
	world.hero.wield("great")
	await _go("red_forest")
	var things := func() -> Array:      # [감자가 흘려져 있는지, 온전히 매달린 고치의 수, 고블린이 나와 있는지]
		return [world.drama._trail.visible, world.drama._pods.values().filter(func(pod: Pod) -> bool: return pod.visible and not pod.broken and not pod.empty).size(), world.drama._gang.values().any(func(one: Node2D) -> bool: return one.visible)]
	var hidden := func() -> bool: return world.foes.all(func(foe: Bandit) -> bool: return foe.away or (foe is Wolf and (foe as Wolf).shut))
	var light := func() -> float: return world.breeze.brightness()      # 거미의 숲에 빛이 든 정도. 거미를 이긴 뒤에는 켜자마자 다 들어 있어야 합니다
	for i in 3:
		var before: String = ["snatch", "bait", "cocoon"][i]
		var after: String = ["gone", "hushed", "fair"][i]
		var camp := Fight._point(world._data.camps[[1, 3, 6][i]])
		var inside := world.settle([Vector2(4300, 4560), Vector2(1700, 3440), Vector2(5430, 1590)][i])
		var hung: int = [0, 0, 4][i]
		var left: int = [0, 4, 4][i]      # 이긴 뒤에 매달려 있는 고치. 골짜기를 이기면 거미의 숲에 고치가 걸립니다
		world.hero.position = camp
		await _frames(30)
		await _same("%s 앞의 쉼터에 닿은 뒤" % before)
		_check("그 쉼터에 서 있다 %s %s" % [world.hero.position.round(), things.call()], world.hero.position.distance_to(camp) < 160.0 and world.drama.beat == "" and hidden.call() and things.call() == [i > 0, hung, false])
		world.hero.position = inside
		await _until(func() -> bool: return world.drama.beat == before)
		await _frames(200)
		await _reopen()
		_check("%s 도중에 껐으면 그 장면을 다시 본다 %s" % [before, things.call()], world.fight == i and not world.fighting and hidden.call() and things.call()[1] == hung and (world.drama.beat == before or not world._seen.has(i)))
		world.hero.position = inside
		await _until(func() -> bool: return world.drama.beat == before)
		await _until(func() -> bool: return world.fighting and not world.over)
		if i == 2:      # 고치 하나를 벤 뒤에 꺼 봅니다
			world.drama._let_go("sling_a")
			await _frames(20)
			_check("싸우다가 고치를 하나 열었다 %s" % [things.call()], things.call() == [true, 3, true])
		await _same("%s 뒤의 싸움이 시작된 뒤" % before)
		await _frames(2)
		_check("그 싸움의 앞에 서 있고, 적은 숨지 않고 기다린다 %s %s" % [world.hero.position.round(), things.call()], _at_retry(i) and world.foes.all(func(foe: Bandit) -> bool: return not foe.away and (not foe is Beast or (foe as Beast).staged == "") and not (foe is Wolf and (foe as Wolf).shut)) and things.call()[1] == hung and light.call() == 0.0)
		world.hero.position = inside
		await _until(func() -> bool: return world.fighting)
		_check("장면 없이 싸움만 한다", world.drama.beat == "")
		await _until(func() -> bool:
			if world.fight == i and world.fighting:
				_beat()
			return world.drama.beat == after)
		await _frames(90)
		await _reopen()
		_check("%s 도중에 껐으면 그 장면을 처음부터 다시 보고, 싸움은 또 하지 않는다 %s" % [after, things.call()], world.fight == i + 1 and world.drama.beat == after and world.over and not world.drama.did(after) and things.call()[1] == left and light.call() == float(i == 2))
		await _until(func() -> bool: return world.drama.beat == "" and not world.over)
		await _frames(30)
		await _reopen()      # 앞의 쉼터로 돌아가므로 때(아침, 한낮)가 다를 수 있습니다. 그 자리에서 다시 꺼 보면 똑같아야 합니다
		var back := Fight._point(world._data.sack[after].get("camp", world._data.fights[i].retry))      # 뒤에 싸움이 없으면 막 이긴 그 싸움터입니다
		_check("%s 뒤에 껐으면 지나온 자리에서 이어 하고, 다음 싸움터로 건너뛰지 않는다 %s" % [after, world.hero.position.round()], world.hero.position.distance_to(back) < 60.0 and world.fight == i + 1)
		await _frames(60)
		await _same("%s 뒤에 이어 한 다음" % after)
		_check("한 번만 나온다 %s" % [things.call()], world.drama.beat == "" and world.drama.did(after) and things.call() == [true, [0, 4, 0][i], false] and light.call() == float(i == 2))
		if i == 1:      # 못은 싸움이 없는 장면입니다. 도중에 끄면 다시 닿을 때 또 나옵니다
			var shore := world.settle(Vector2(3470, 3170))
			var rest := Fight._point(world._data.camps[4])
			world.hero.position = rest
			await _frames(30)
			world.hero.position = shore
			await _until(func() -> bool: return world.drama.beat == "pond")
			await _frames(40)
			await _reopen()
			_check("못을 훑는 도중에 껐으면 그 앞의 쉼터이고, 아직 보지 않은 것이다", not world.drama.did("pond") and world.fight == 2 and world.hero.position.distance_to(rest) < 60.0)
			world.hero.position = shore
			await _until(func() -> bool: return world.drama.beat == "pond")
			await _until(func() -> bool: return world.drama.beat == "" and not world.over)
			await _frames(30)
			await _reopen()
			world.hero.position = shore
			await _frames(30)
			_check("못은 한 번만 훑는다", world.drama.beat == "" and world.drama.did("pond"))
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 숲의 어귀이고, 감자도 고치도 아직 없다 %s" % [things.call()], world.fight == 0 and hidden.call() and things.call() == [false, 0, false] and light.call() == 0.0 and not world.drama.did("gone") and world.hero.position.distance_to(Fight._point(world._data.start)) < 5.0)


## 붉은 안개 숲의 둘째 저녁. 싸움은 모두 이긴 것으로 칩니다. 여덟 장면이 끊기지 않고 이어지므로, 도중에 끄면 그 장면의 처음부터 물건과 불과 소리가 제자리에 있어야 합니다. 이야기를 지나는 것 자체는 tests/town.gd 가 봅니다.
func _woods() -> void:
	world.hero.owned.assign(["sword", "great"])      # 이 길에 오른 사람은 두 무기를 다 지니고 있습니다
	world.hero.wield("great")
	await _go("red_forest")
	var walking := func() -> bool: return world.hero.held == "great" and world.party.mates.all(func(mate: Fellow) -> bool: return mate.visible and mate.following) and ["reed", "elf", "priest"].all(func(id: String) -> bool: return not world.town.folk[id].visible)
	var looks := func() -> Array: return [world.town.playing, world.daylight.hour, Sound.music_id, world.town.camp.gear(), roundi(world.town.camp.size * 10.0), _laid()]
	var hushed := func() -> bool: return Sound._loops.values().any(func(player: AudioStreamPlayer) -> bool: return player.stream_paused)
	world.begin(world._data.fights.size())
	for i in world._data.fights.size():
		world._seen[i] = true
	world.drama._mark("fair")      # 감자 자루도 돌려받은 뒤입니다
	await _frames(5)
	world.hero.position = _inside("arrive")
	await _cut(func() -> bool: return world.dialog.showing().begins_with("제가 할게요!"))
	_check("밥 당번을 정하는 도중에 껐으면 아직 넷이 함께 걷고 있고 아무것도 꺼내지 않았다 %s" % [looks.call()], not world.town.did("arrive") and walking.call() and looks.call().slice(3) == [[], 0, []])
	world.hero.position = _inside("arrive")
	await _cut(func() -> bool: return world.town.playing == "bowls" and _laid().has("bowl1"))
	await _until(func() -> bool: return world.town.playing == "bowls" and world.town.stage.mode == "bowls" and not world.ending.covered())
	_check("그릇을 놓는 도중에 껐으면 넷을 처음부터 다시 놓는다 %s" % [looks.call()], world.town.did("arrive") and looks.call() == ["bowls", "dusk", "gentle_brew", ["pack", "tents"], 9, ["pot", "stack0", "stack1", "stack2", "stack3", "sword"]] and world.hero.held == "")
	await _cut(func() -> bool: return world.dialog.showing() == "네?")
	_check("소리가 멎은 채로 꺼도 다시 켜면 소리가 난다", not hushed.call())
	await _until(func() -> bool: return world.town.playing == "legend" and world.dialog.open)
	_check("그림자가 굳은 데서 껐으면 이야기의 처음부터다 '%s' %s" % [world.dialog.showing(), looks.call()], "다 지던 전쟁이었습니다. 그런데 대장장이 하나가, 수레를 끌고 성문 앞에 나타난 겁니다!".begins_with(world.dialog.showing())
		and looks.call() == ["legend", "night", "there_was_a_time", ["pack", "tents"], 10, ["pot", "sword"]] and Sound._loops.has("pot") and Sound._loops.has("night") and Sound._loops.has("fire"))
	await _cut(func() -> bool: return world.dialog.showing() == "……이거 하나 들고 나왔어요.")
	await _until(func() -> bool: return world.dialog.open)
	_check("장갑을 보여 주는 도중에 껐으면 그 이야기의 처음부터다 '%s' %s" % [world.dialog.showing(), looks.call()], "그런데 그 이야기는, 끝이……. 대장간에 불이 나서, 다 사라졌다고만…….".begins_with(world.dialog.showing()) and looks.call() == ["that_night", "night", "world_op2_box", ["pack", "tents"], 10, ["pot", "sword"]])
	await _cut(func() -> bool: return world.dialog.showing() == "……제가요?")
	await _until(func() -> bool: return world.dialog.open)
	_check("밤이 깊은 뒤에 껐으면 그 깊은 밤부터이고, 토비는 짐 뒤에 있다 '%s' %s" % [world.dialog.showing(), looks.call()], looks.call() == ["last", "deep", "with_these_hands", ["pack", "tents"], 7, ["empty0", "empty1", "pot_new", "sword"]] and not world.town.folk.priest.visible and world.town.folk.reed.visible)
	await _cut(func() -> bool: return world.dialog.showing() == "한 그릇 더.")
	await _until(func() -> bool: return world.dialog.open)
	_check("아침의 이야기 도중에 껐으면 그 아침의 처음부터다 '%s' %s" % [world.dialog.showing(), looks.call()], "앗! 오늘이야말로 제가 하려고 했는데요!".begins_with(world.dialog.showing()) and looks.call() == ["morning", "morning", "midvinter", ["tents"], 6, ["pot", "sword"]] and world.town.folk.priest.visible)
	await _settled_town("morning")
	await _same("넷이 다시 걷기 시작한 뒤")
	_check("천막을 걷었고, 대검을 다시 들었고, 북쪽 길이 열려 있다 %s" % [looks.call()], looks.call() == ["", "morning", "midvinter", [], 0, []] and walking.call() and world._data.exits.filter(world.town.holds).size() == 1 and not world.mist._told)
	world.hero.position = world.settle(Vector2(1500, 900))
	await _frames(200)
	_check("야영지를 떠나 북쪽으로 걸어도 저녁으로 되돌아가지 않는다 %s" % [looks.call()], looks.call() == ["", "morning", "midvinter", [], 0, []])
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 숲의 어귀이고, 넷이 함께 있다 %s" % [looks.call()], world.fight == 0 and not world.town.did("arrive") and looks.call() == ["", world._data.hours[0][0], "midvinter", [], 0, []] and walking.call()
		and world.party.mates.all(func(mate: Fellow) -> bool: return mate.position.distance_to(world.hero.position) < 400.0))
	# 그림자가 비치고 소리가 멎은 한가운데에서 "처음부터"
	world.begin(world._data.fights.size())
	for id: String in ["arrive", "bowls", "grace"]:
		world.town.mark(id)
	await _until(func() -> bool: return world.dialog.showing() == "네?", 120.0)
	var shaded: bool = world.town.stage.shades.visible
	world.menu.restart.emit()
	await _frames(5)
	_check("그림자가 굳은 데서 처음부터를 골라도 그림자와 물건이 남지 않고 소리가 난다 %s" % [looks.call()], shaded and not world.town.stage.shades.visible and looks.call() == ["", world._data.hours[0][0], "midvinter", [], 0, []] and walking.call() and not hushed.call() and not Sound._music.stream_paused and not world.mist._told)


## 붉은 숲의 저녁에 지금 나와 있는 물건들.
## 서리 싸움터의 밤. 싸움과 장면이 번갈아 이어지는 다섯 싸움마다, 싸우다가 끄고, 이긴 뒤의 장면 도중에도 꺼 봅니다. 불과 문과 장작은 저장에 적지 않고 싸움의 차례에서 스스로 정해지므로, 그것이 끄기 전과 같은지 봅니다.
func _vigil() -> void:
	world.hero.owned.assign(["sword", "great"])
	world.hero.wield("great")
	await _go("frost_field")
	var looks := func() -> Array:      # [불이 붙었는지, 문, 남은 장작 더미]
		return [world.hearth.lit, world.hearth.door, world.hearth.stacks()]
	var read := func() -> void:      # 나오는 장면을 눌러 넘깁니다
		if world.dialog.open and world.dialog.full() and not world.dialog.passed:
			world.dialog.press()
	world.barricade.burn_down()
	world.hero.position = Vector2(3500, 2880)
	world.coach.did("roll")      # 여기까지 온 사람은 이미 본 안내입니다
	for id: String in ["anyone", "yard", "bow"]:      # 추운 손님의 장면부터 봅니다
		world.town.mark(id)
	var bouts: Array = world._data.fights
	for i in bouts.size():
		await _until(func() -> bool:
			read.call()
			return world.fighting and world.fight == i)
		await _frames(30)
		var before: Array = looks.call()
		var start: float = world.hearth.rules.start
		_check("%s 의 불과 문 %s" % [bouts[i].name, before], before[0] == (i > 0) and before[1] == bouts[i].hearth.door)
		await _same("%s 도중" % bouts[i].name)
		_check("그 싸움의 앞에 서 있다 %s %s %s" % [world.fight, world.hero.position.round(), looks.call()], world.fight == i and _at_retry(i) and looks.call() == before and world.barricade.open)
		await _until(func() -> bool: return world.fighting)
		await _frames(3)
		var falls := world.deaths
		world.hero.safe = 0.0
		world.hero.take(999.0, Vector2.DOWN)
		await _until(func() -> bool: return world.deaths > falls and world.hero.alive() and world.fighting, 20.0)
		await _frames(3)
		_check("쓰러져 다시 해도 그 싸움의 곡이 이어진다 %s" % Sound.music_id, Sound.music_id == bouts[i].music[0])
		_check("장면 없이 곧바로 싸움이고, 온기는 처음과 같다 %.2f" % world.hearth.warmth, world.town.playing == "" and (i == 0 or absf(world.hearth.warmth - start) < 0.02))
		world.hearth.win()
		await _until(func() -> bool: return world.fight == i + 1 and world.town.playing != "" and world.hearth._laid == world.hearth._bout())      # 장작은 장면이 화면을 다 덮은 사이에 바뀝니다
		await _frames(10)
		var scene: String = world.town.playing
		before = looks.call()
		await _reopen()
		_check("%s 도중에 껐으면 싸움은 또 하지 않는다 %s" % [scene, world.fight], world.fight == i + 1 and not world.fighting and not world.town.did(scene))
		await _until(func() -> bool: return world.town.playing == scene)
		await _frames(10)
		_check("그 장면을 처음부터 다시 본다 %s %s" % [before, looks.call()], looks.call() == before)
	await _until(func() -> bool:
		read.call()
		return world.town.playing == "" and not world.over)
	await _frames(20)
	await _same("밤이 다 지난 뒤")
	var field := func() -> Array:      # [들판에 도로 서 있는 갑옷, 무너져 누운 갑옷, 켜진 색유리, 때]
		var suits: Array = world.host._ranks.reduce(func(all: Array, rank: Host.Rank) -> Array: return all + Array(rank.suits), [])
		return [suits.filter(func(suit: Host.Suit) -> bool: return suit.act < 0 and not suit.gone).size(), suits.filter(func(suit: Host.Suit) -> bool: return suit.act == Host.LAIN).size(), world.town.stage._dawn.pane, world.daylight.hour]
	var many := world.host.count()
	_check("싸움은 모두 끝났고 불은 남아 있다 %s" % [looks.call()], world.fight == bouts.size() and world.hearth.lit)
	_check("해가 뜬 들판에 갑옷이 모두 무너져 있다 %s" % [field.call()], field.call() == [0, many, 1.0, "morning"])
	world.hero.position = Fight._point(world._data.camps[-1])      # 예배당을 나서 벼랑 끝의 쉼터까지 걸어간 뒤에 껐습니다
	await _frames(10)
	await _reopen()
	_check("이야기가 끝난 뒤에 지난 쉼터에서 이어진다 %s" % world.hero.position.round(), world.hero.position.distance_to(Fight._point(world._data.camps[-1])) < 5.0 and not world.over)
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 낮의 어귀이고, 화로는 꺼져 있고 문은 열려 있다 %s" % [looks.call()], world.fight == 0 and not world.fighting and looks.call() == [false, "open", [0, 1, 2, 3]] and world.hero.position.distance_to(Fight._point(world._data.start)) < 5.0)
	_check("무너졌던 갑옷이 모두 도로 서 있고, 색유리는 꺼져 있고, 낮의 하늘이다 %s" % [field.call()], not world.host.fallen and field.call() == [many, 0, 0.0, world._data.hours[0][0]])


## 첫눈 언덕의 눈싸움들. 장면과 판이 번갈아 이어지므로, 눈뭉치를 쥔 채로, 판을 하다가, 판 뒤의 장면을 보다가, 나무가 눈을 쏟은 뒤에, 해가 기운 뒤에 꺼 봅니다.
func _snow() -> void:
	world.hero.owned.assign(["sword", "great"])
	world.hero.wield("great")
	await _go("first_snow")
	var stage := func() -> Stage: return world.town.stage
	var walking := func() -> bool: return world.party.mates.all(func(mate: Fellow) -> bool: return mate.visible and mate.following) and ["reed", "elf", "priest"].all(func(id: String) -> bool: return not world.town.folk[id].visible)
	await _frames(5)
	_check("막 들어서면 아직 눈이 내리지 않고, 무기는 넣고 맨손이다 %.2f" % world.breeze.snowfall, world.breeze.snowfall < 0.02 and world.hero.held == "" and world.hero.figure.who == "hero_bare" and walking.call())
	world.hero.position = _inside("first")
	await _cut(func() -> bool: return world.dialog.showing() == "눈이에요! 여름에 눈이 와요!")
	_check("첫눈을 보는 도중에 껐으면 도로 눈이 오기 전이다 %.2f" % world.breeze.snowfall, not world.town.did("first") and world.breeze.snowfall < 0.02 and not stage.call()._flake.visible)
	for id: String in ["first", "signpost"]:
		world.town.mark(id)
	world.hero.position = _inside("wind")
	await _cut(func() -> bool: return stage.call().asking)
	_check("눈뭉치를 쥔 채로 껐으면 그 장면의 처음부터이고, 쥔 것도 안내도 남지 않는다", not world.town.did("wind") and stage.call().mode == "" and world.coach._asked == "" and world.coat.of(world.hero) == 0.0)
	world.hero.position = _inside("wind")
	await _until(func() -> bool: return world.snowfight.on() and world.snowfight.clock > 2.0, 200.0)
	await _same("눈싸움 판을 하는 도중", 0.0)
	await _until(func() -> bool: return world.snowfight.on())
	_check("앞의 장면은 다시 보지 않고 판을 처음부터 다시 한다 %.1f" % world.snowfight.clock, world.town.did("wind") and not world.town.did("one") and world.town.playing == "" and world.snowfight.clock < 1.0 and world.snowfight.kids.size() == 4)
	world.snowfight._finish("lost")
	await _cut(func() -> bool: return world.dialog.showing() == "아프셨어요?")
	_check("판 뒤의 장면을 보다가 껐으면 판은 또 하지 않고, 진 것도 기억한다 %s" % [world.town.story().get("bouts")], world.town.did("one") and not world.town.did("more1") and world.town.story().bouts == {"one": "lost"} and not world.snowfight.on())
	await _until(func() -> bool: return world.dialog.showing() == "진 쪽이 설거지다.")
	_check("그 장면을 처음부터 다시 본다 '%s'" % world.dialog.showing(), world.town.playing == "more1")
	await _settled_town("more1")
	await _same("넷이 다시 걷기 시작한 뒤")
	_check("맵의 곡으로 돌아왔고, 눈은 내리고, 넷이 함께 걷는다 %s %.2f" % [Sound.music_id, world.breeze._snow], Sound.music_id == "midvinter" and world.breeze._snow < 0.0 and walking.call() and world.hero.held == "" and not world.snowfight.on())
	world.hero.position = _inside("woods")
	await _cut(func() -> bool: return world.dialog.showing() == "……나무도 던지네.")
	_check("나무가 눈을 쏟은 뒤에 껐으면 숲길의 처음부터이고, 나무는 도로 눈을 이고 있다 %s" % stage.call()._tree.state, not world.town.did("woods") and stage.call()._tree.state == "full" and world.coat.of(world.town.folk.reed) < 1.0)
	world.hero.position = _inside("woods")
	await _settled_town("woods")
	await _same("숲길을 지난 뒤")
	_check("숲길의 나무는 눈을 다 쏟은 모습이다 %s" % stage.call()._tree.state, stage.call()._tree.state == "bare" and world.daylight.hour != "slant")
	world.hero.position = _inside("fold")
	await _until(func() -> bool: return world.snowfight.on() and world.snowfight.clock > 1.0, 200.0)
	_check("둘째 판이다 '%s'" % world.snowfight.bout(), world.snowfight.bout() == "two")
	world.snowfight._finish("draw")
	await _settled_town("more2")
	await _same("해가 기운 뒤")
	_check("이어 해도 해는 기운 채이고, 긴 그림자가 처음부터 누워 있다 %s %.2f %s" % [world.daylight.hour, stage.call()._shade.much, Sound.music_id], world.daylight.hour == "slant" and stage.call()._shade.much == 1.0 and Sound.music_id == "midvinter" and world.town.story().bouts == {"one": "lost", "two": "draw"} and walking.call())
	world.hero.position = _inside("more3")
	await _cut(func() -> bool: return stage.call()._tip.visible)
	_check("눈 속의 화살표가 드러난 때에 껐으면 빈터의 앞이고, 화살표는 도로 묻혀 있다 %s" % Sound.music_id, not world.town.did("more3") and not stage.call()._tip.visible and walking.call() and Sound.music_id == "midvinter")
	world.hero.position = _inside("more3")
	await _until(func() -> bool: return world.snowfight.on() and world.snowfight.clock > 2.0, 200.0)
	await _same("마지막 판을 하는 도중", 0.0)
	await _until(func() -> bool: return world.snowfight.on())
	_check("마지막 판도 처음부터 다시 하고, 곡은 눈싸움의 곡이다 '%s' %s" % [world.snowfight.bout(), Sound.music_id], world.snowfight.bout() == "three" and world.snowfight.clock < 1.0 and Sound.music_id == "village_fete")
	world.snowfight._finish("draw")
	await _cut(func() -> bool: return not stage.call()._last.avalanche._heads.is_empty())
	_check("나무의 눈에 묻혔을 때 껐으면 판은 또 하지 않고, 나무는 도로 눈을 이고 있다 %s" % [world.town.story().bouts], world.town.did("three") and not world.town.did("tree") and stage.call()._last.avalanche._load.visible and not stage.call()._last.avalanche._post.visible)
	await _until(func() -> bool: return world.town.did("tree"), 120.0)      # 갈림길의 장면이 바로 이어집니다
	await _same("이정표가 드러난 뒤", 0.0)
	await _until(func() -> bool: return world.town.playing == "fork")
	_check("이어 해도 이정표가 서 있고 햇살이 들어 있고, 바로 갈림길의 장면이 시작된다 %s" % world.daylight.hour, world.daylight.hour == "honey" and stage.call()._last.avalanche._post.visible and not stage.call()._last.avalanche._load.visible and world.town.playing == "fork" and world.town.story().bouts == {"one": "lost", "two": "draw", "three": "draw"})
	# 작별. 마지막 눈뭉치를 받고 일행이 셋이 됩니다
	var farewell := func() -> Array: return [world.party.mates.size(), world.hero.bag.count("last_snowball"), stage.call()._parting._umbrella.visible, stage.call()._parting._fly >= 0.0]
	await _cut(func() -> bool: return world.dialog.showing() == "어려운 건 놓는 거라고, 제가 그랬죠.")
	_check("눈뭉치를 둘이 함께 쥐고 있을 때 껐으면 갈림길의 처음부터이고, 꽂아 둔 우산도 없다 %s" % [farewell.call()], not world.town.did("fork") and farewell.call() == [3, 0, false, false])
	await _cut(func() -> bool: return world.town.playing == "fork" and world.hero.bag.count("last_snowball") == 1)
	_check("눈뭉치를 받은 뒤에 껐어도 도로 받기 전이다 %s" % [farewell.call()], not world.town.did("fork") and farewell.call() == [3, 0, false, false])
	await _settled_town("fork")
	await _same("에일라와 헤어진 뒤")
	_check("이어 해도 리드와 토비만 함께이고, 눈뭉치는 하나이고, 눈이 내린다 %s %s %.2f" % [farewell.call(), Sound.music_id, world.breeze.snowfall], farewell.call() == [2, 1, false, false] and not world.town.folk.elf.visible and Sound.music_id == "childhood" and is_equal_approx(world.breeze.snowfall, Parting.SNOWFALL) and world.daylight.hour == "honey")
	world.hero.position = _inside("edge")
	await _cut(func() -> bool: return stage.call()._parting._fly >= 0.0)
	_check("먼 데서 눈뭉치가 날아올 때 껐으면 아직 배웅하기 전이고, 가방의 눈뭉치는 그대로다 %s %.2f" % [farewell.call(), world.vista.walk], not world.town.did("edge") and farewell.call() == [2, 1, false, false] and world.vista.walk < 0.0)
	world.hero.position = _inside("edge")
	await _settled_town("edge")
	await _same("벼랑 끝에서 배웅한 뒤")
	_check("이어 해도 비탈을 내려가는 우산이 보이고, 둘이 따라온다 %s %.2f" % [farewell.call(), world.vista.walk], farewell.call() == [2, 1, false, false] and world.vista.walk > 0.0 and walking.call() and Sound.music_id == "childhood")
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 눈이 오기 전의 어귀이고, 해도 도로 높다 %.2f" % world.breeze.snowfall, world.daylight.hour == "white" and stage.call()._tree.state == "full" and not world.town.did("first") and not world.town.did("one") and world.breeze.snowfall < 0.02 and walking.call() and world.hero.position.distance_to(Fight._point(world._data.start)) < 5.0)


## 첫눈 언덕에서 셋이 맞는 저녁과 아침. 그릇부터 떠나는 아침까지 끊기지 않고 이어지므로, 도중에 끄면 그 장면의 처음부터 그릇과 불과 짐이 제자리에 있어야 하고, 마지막 눈뭉치는 그릇 위에 얹은 뒤에 꺼도 가방에 돌아와 있어야 합니다. 이야기를 지나는 것 자체는 tests/first_snow.gd 가 봅니다.
func _three() -> void:
	world.hero.owned.assign(["sword", "great"])
	world.hero.wield("great")
	await _go("first_snow")
	var walking := func() -> bool: return world.party.mates.all(func(mate: Fellow) -> bool: return mate.visible and mate.following) and ["reed", "elf", "priest"].all(func(id: String) -> bool: return not world.town.folk[id].visible)
	var things := func() -> Array:
		var out: Array = world.town.stage._camp._things.keys().filter(func(id: String) -> bool: return world.town.stage._camp._things[id].visible)
		out.sort()
		return out
	var looks := func() -> Array: return [world.town.playing, world.daylight.hour, Sound.music_id, world.town.camp.gear(), roundi(world.town.camp.size * 10.0), things.call(), world.hero.bag.count("last_snowball")]
	world.town.story().bouts = {"one": "won", "two": "draw", "three": "draw"}
	if world.hero.bag.count("last_snowball") == 0:      # 에일라가 맡긴 것입니다
		world.hero.bag.add("last_snowball")
	for id: String in ["first", "signpost", "wind", "one", "more1", "woods", "fold", "two", "more2", "more3", "three", "tree", "fork", "edge"]:
		world.town.mark(id)
	world.hero.position = Vector2(4600, 1900)      # 큰 나무에서 걸어옵니다. 하루의 때는 지나온 데까지 저장됩니다
	await _frames(20)
	world.hero.position = _inside("camp")
	await _cut(func() -> bool: return world.hero.figure.shown[0] == "chop")
	_check("감자를 썰기 시작할 때 껐으면 아직 걷고 있고 아무것도 꺼내지 않았다 %s" % [looks.call()], not world.town.did("camp") and walking.call() and looks.call().slice(3) == [[], 0, [], 1])
	world.hero.position = _inside("camp")
	await _settled_town("camp")
	await _same("불 앞에 둘이 앉은 뒤")
	var eve := ["", "blush", "gentle_brew", ["ring", "pot", "pack"], 6, [], 1]
	_check("이어 해도 불과 냄비와 짐이 그대로이고, 리드와 토비가 앉아 있다 %s" % [looks.call()], looks.call() == eve and world.town.folk.reed.motion == "sit" and world.town.folk.priest.motion == "note" and Sound._loops.has("pot"))
	_meet_with("reed", Vector2(80, 50))
	await _cut(func() -> bool: return world.dialog.showing() == "바람이었다니까.")
	_check("리드와 이야기하다 껐으면 그 이야기는 아직 하지 않은 것이다 %s" % [looks.call()], not world.town.did("ask_reed") and looks.call() == eve)
	_meet_with("reed", Vector2(80, 50))
	await _settled_town("ask_reed")
	await _same("리드와 이야기한 뒤")
	_check("토비와의 이야기만 남았다", world.town.did("ask_reed") and not world.town.did("ask_priest"))
	_meet_with("priest", Vector2(-84, 30))
	await _until(func() -> bool: return world.dialog.showing().begins_with("오늘의 전적입니다."), 60.0)
	_check("토비는 플레이어가 한 대로 적고 있다 '%s'" % world.dialog.showing(), world.dialog.showing().contains("일승 이무"))
	# 넷째 그릇을 놓기 전, 엎어 둔 그릇에 눈뭉치를 얹은 뒤, 나중에 셋이 먹을 때
	var table := ["bowls", "dusk", "gentle_brew", ["ring", "pot", "pack"], 7, ["stack0", "stack1", "stack2", "stack3"], 1]
	await _cut(func() -> bool: return things.call().has("bowl1"))
	await _until(func() -> bool: return world.town.playing == "bowls" and world.town.stage.mode == "bowls" and not world.ending.covered())
	_check("그릇을 놓는 도중에 껐으면 넷을 처음부터 다시 놓는다 %s" % [looks.call()], world.town.did("ask_priest") and looks.call() == table and world.hero.held == "")
	await _cut(func() -> bool: return world.dialog.showing() == "치, 치울까요?")
	await _until(func() -> bool: return world.town.playing == "bowls" and world.town.stage.mode == "bowls" and not world.ending.covered())
	_check("곡이 멎은 채로 꺼도 다시 켜면 곡이 흐르고, 그릇은 도로 쌓여 있다 %s" % [looks.call()], looks.call() == table and Sound._music.playing)
	for line: String in ["……이러면 넷입니다.", "그때까지 안 씻을 겁니까?!"]:
		await _cut(func() -> bool: return world.dialog.showing() == line)
		await _until(func() -> bool: return world.town.playing == "bowls" and world.town.stage.mode == "bowls" and not world.ending.covered())
		_check("'%s' 에서 껐으면 얹었던 눈뭉치는 도로 가방에 있다 %s" % [line, looks.call()], looks.call() == table)
	for when: Array in [["대검을 꺼낸 때", func() -> bool: return world.town.stage.mode == "light"], ["불길이 솟은 때", func() -> bool: return world.town.stage._parting._pillar.power > 0.5], ["먼 불이 꺼진 때", func() -> bool: return world.town.playing == "beacon" and world.vista.fire == 0.0]]:
		await _cut(when[1])
		await _bright("beacon")
		_check("%s에 껐으면 그 불빛을 보는 데부터이고, 대검은 도로 넣었고 먼 불은 켜져 있다 %s %.1f" % [when[0], looks.call(), world.vista.fire], world.town.did("bowls") and looks.call() == ["beacon", "starry", "night_lullaby", ["ring", "night"], 4, ["ears"], 0] and world.hero.held == "" and world.hero.sheathed == "great" and world.vista.fire == 1.0 and not world.town.stage._parting._pillar.visible)
	await _cut(func() -> bool: return world.dialog.showing().begins_with("나 코 안 골아."))
	await _bright("rumble")
	_check("산이 고는 밤에 껐으면 그 밤의 처음부터이고, 눈뭉치는 그릇 위에 있다 %s" % [looks.call()], looks.call() == ["rumble", "starry", "", ["ring", "night"], 4, ["ears"], 0] and world.hero.figure.shown[0] == "bed")
	await _cut(func() -> bool: return world.dialog.showing() == "가자. 저 위는 눈보라다.")
	await _bright("leave")
	_check("눈뭉치를 챙긴 뒤에 껐으면 그 아침의 처음부터이고, 눈뭉치는 도로 그릇 위에 있다 %s" % [looks.call()], looks.call() == ["leave", "morning", "midvinter", ["ring"], 0, ["ears"], 0])
	await _settled_town("leave")
	await _same("셋이 다시 걷기 시작한 뒤")
	_check("야영지에는 그을린 돌만 남았고, 눈뭉치는 가방에 하나 있고, 북쪽 길이 열려 있다 %s" % [looks.call()], looks.call() == ["", "morning", "midvinter", ["ring"], 0, [], 1] and walking.call() and world.party.mates.size() == 2 and world.hero.sheathed == "great" and world._data.exits.all(world.town.holds))
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 눈이 오기 전의 어귀이고, 야영지는 비어 있다 %s" % [looks.call()], not world.town.did("first") and not world.town.did("camp") and looks.call().slice(3, 6) == [[], 0, []] and world.daylight.hour == "white" and walking.call() and world.party.mates.size() == 3)
	# 곡이 멎고 눈가루가 떨어지는 한가운데에서 "처음부터"
	for id: String in ["first", "signpost", "wind", "one", "more1", "woods", "fold", "two", "more2", "more3", "three", "tree", "fork", "edge", "camp", "ask_reed", "ask_priest", "bowls", "beacon"]:
		world.town.mark(id)
	await _until(func() -> bool: return world.town.stage._camp._bits.size() > 3, 60.0)
	world.menu.restart.emit()
	await _frames(5)
	_check("눈가루가 흘러내리는 밤에 처음부터를 골라도 아무것도 남지 않는다 %s" % [looks.call()], looks.call().slice(3, 6) == [[], 0, []] and world.town.stage._camp._bits.is_empty() and world.town.stage._camp._roar <= 0.0 and world.daylight.hour == "white" and walking.call())


func _laid() -> Array:
	var things: Dictionary = world.town.stage._things
	var out := things.keys().filter(func(id: String) -> bool: return things[id].visible)
	out.sort()
	return out


## 마을의 틀로 세운 사람 id 에게서 off 만큼 떨어진 자리로 옮겨 가 말을 겁니다.
func _meet_with(id: String, off := Vector2(-20, 90)) -> void:
	world.hero.position = world.settle(world.town.folk[id].position + off)
	world.hero.facing = -off.normalized()
	await _frames(4)
	world.town.press()


## 눈보라의 고개를 건너는 동안. 첫 숨들은 말에 맞춰 멈춰 있으므로, 도중에 껐다 켜도 바람이 멎은 채로 남거나 하지 않은 말을 건너뛰지 않아야 합니다.
func _gale() -> void:
	world.hero.owned.assign(["sword", "great"])
	world.hero.wield("great")
	if world.hero.bag.count("last_snowball") == 0:      # 에일라가 맡긴 것입니다
		world.hero.bag.add("last_snowball")
	await _go("blizzard_pass")
	var stage := func() -> Stage: return world.town.stage
	var said := func(text: String) -> bool: return world.dialog.showing() == text or world.speech.showing().has(text)
	var wind := func() -> Array: return [world.gale.breathing(), world.gale.beat, world.gale.stay]
	var open := Vector2(6320, 4900)
	await _frames(5)
	_check("막 들어서면 눈보라가 불고 있고, 담요는 아직 토비에게 있다 %s" % [wind.call()], world.gale.breathing() and not stage.call()._blanket.visible)
	world.hero.position = _inside("wall")
	await _cut(func() -> bool: return said.call("……아. 셋이 맞지요."))
	_check("세다가 껐으면 세기 전이다", not world.town.did("wall") and not stage.call()._offered)
	world.hero.position = _inside("wall")
	await _settled_town("wall")
	await _same("벽 앞에서 다 센 뒤")
	_check("첫 날숨은 바람 속으로 들어설 때까지 기다린다 %s" % [wind.call()], wind.call() == [true, "rest", "rest"])
	world.hero.position = open
	await _cut(func() -> bool: return said.call("꼭, 눈보라가 숨을 쉬는 것 같습니다."))
	_check("첫 숨의 말을 하다가 껐으면 말도 바람도 첫 날숨의 앞이다 %s" % [wind.call()], not world.town.did("breath") and wind.call()[1] in ["rest", "hold"])
	world.hero.position = open
	await _until(func() -> bool: return said.call("바위 뒤로!"), 10.0)
	await _until(func() -> bool: return world.town.did("breath"), 40.0)
	await _until(func() -> bool: return world.gale.beat == "hold", 10.0)
	_check("말이 끝나면 숨이 도로 저절로 이어진다 %s" % [wind.call()], world.gale.stay == "")
	world.hero.position = Vector2(6090, 4350)      # 둘째 바위의 뒤
	await _cut(func() -> bool: return said.call("제 여분 담요가!"))
	_check("담요가 날아가는 도중에 껐으면 아직 펴기 전이다 %s" % [wind.call()], not world.town.did("sneeze") and not stage.call()._blanket.visible and world.gale.stay == "")
	world.hero.position = Vector2(6090, 4350)
	await _settled_town("sneeze")
	await _frames(200)
	await _same("담요를 쫓는 동안")
	_check("이어 해도 담요가 앞의 바위에 걸려 있고, 바람은 멈추지 않는다 %d %s" % [stage.call()._hook, wind.call()], stage.call()._blanket.visible and stage.call()._hook == 0 and world.gale.stay == "")
	world.hero.position = Vector2(3700, 3600)      # 바위가 없는 비탈
	await _until(func() -> bool: return world.party.calls_pack, 30.0)
	await _same("비탈에서 토비가 부른 뒤", 0.0)
	await _frames(5)
	_check("이어 해도 E 로 토비를 부를 수 있다 %s" % [wind.call()], world.town.did("open") and world.party.calls_pack and world.gale.stay == "")
	# 언덕 밑: 돌 틈에 꽂아 불을 붙인 대검과 맨손, 주전자
	var camp := func() -> Array: return [world.town.playing, world.daylight.hour, Sound.music_id, stage.call()._stove.burning(), stage.call()._stove._kettle.visible, world.hero.held, world.hero.sheathed, world.party.calls_pack]
	var foot := Fight._point(world._data.town.scenes.filter(func(row: Dictionary) -> bool: return row.id == "warm")[0].spot)
	world.hero.position = foot
	await _cut(func() -> bool: return said.call("……따뜻합니다. 땅이 따뜻해요!"))
	_check("언덕 밑에서 이야기하다 껐으면 그 이야기의 앞이고, 담요는 앞쪽에 걸려 있다 %s" % [camp.call()], not world.town.did("warm") and stage.call()._blanket.visible and wind.call()[0] and camp.call().slice(0, 7) == ["", "white", "midvinter", false, false, "great", ""])
	world.hero.position = foot
	await _settled_town("warm")
	await _same("따뜻한 땅에 닿은 뒤")
	var rest := ["", "pale", "gentle_brew", false, false, "great", "", false]
	_check("이어 해도 언덕 밑이고, 리드는 나무 곁에, 토비는 앉아서 부싯돌을 치고, 눈보라는 둘레에서만 분다 %s %s" % [world.hero.position.round(), camp.call()], camp.call() == rest and world.gale.reach(world.hero.position) < 0.02 and world.town.folk.priest.motion == "flint" and not world.town.folk.reed.following and wind.call()[0])
	world.hero.wield("sword")
	await _frames(30)
	_meet_with("priest", Vector2(0, 80))
	await _cut(func() -> bool: return stage.call().mode == "light")
	_check("칼을 든 채 말을 걸어도 대검을 꽂고, W 를 기다릴 때 껐으면 꽂기 전이다 %s" % [camp.call()], not world.town.did("ask_flint") and stage.call().mode == "" and camp.call() == rest)
	_meet_with("priest", Vector2(0, 80))
	await _settled_town("ask_flint")
	await _same("돌 틈의 대검에 불을 붙인 뒤")
	var lit := ["", "pale", "gentle_brew", true, false, "", "great", false]
	_check("이어 해도 대검은 돌 틈에서 타고 모루는 맨손이다 %s" % [camp.call()], camp.call() == lit and Sound._loops.has("stove"))
	_meet_with("reed", Vector2(80, 30))
	await _cut(func() -> bool: return said.call("섬이 아니었던 거지요. 고래의 등이었답니다!"))
	await _bright("whale")
	_check("고래 이야기를 하다 껐으면 그 이야기의 처음부터이고, 대검은 그대로 타고 있다 %s" % [camp.call()], world.town.did("ask_firs") and not world.town.did("whale") and camp.call().slice(3, 4) == [true] and camp.call().slice(5) == ["", "great", false])
	# 곰과의 싸움으로 이어지고, 쓰러지고, 끄고, 재운 뒤
	var romping := func() -> bool: return world.romp.on() and world.fighting
	var hand := ["", "clear", "wacky_witnes", false, true, "great"]
	await _until(romping, 240.0)
	_check("곰이 일어나 싸움이 열리면 대검은 손에 있고 돌 틈은 비어 있다 %s" % [camp.call()], world.town.did("spring") and camp.call().slice(0, 6) == hand)
	var falls := world.deaths
	world.hero.safe = 0.0
	world.hero.take(999.0, Vector2.DOWN)
	await _until(func() -> bool: return world.deaths > falls and world.hero.alive() and romping.call(), 20.0)
	_check("쓰러지면 지나온 쉼터가 아니라 싸움터의 앞에서 다시 하고, 곡도 이어진다 %s %s" % [world.hero.position.round(), camp.call()], _at_retry(0) and camp.call().slice(0, 6) == hand)
	await _same("곰과 싸우는 도중")
	await _until(romping, 20.0)
	_check("이어 해도 싸움터의 앞이다 %s %s" % [world.hero.position.round(), camp.call()], _at_retry(0) and camp.call().slice(0, 6) == hand)
	world.romp.bear().hp = 1.0
	world.romp.bear().take(50.0, Vector2.UP, 0.0, true)
	await _cut(func() -> bool: return said.call("……제일 장. 인내에 관하여."))
	await _bright("sermon")
	_check("설교를 듣다 껐으면 싸움은 또 하지 않고 그 이야기의 처음부터다 %s %s" % [world.hero.position.round(), camp.call()], world.fight == 1 and not world.fighting and not world.town.did("sermon") and camp.call().slice(1, 2) == ["clear"] and camp.call().slice(3, 5) == [false, true])
	var stuck := func() -> Array: return [stage.call()._stove._sword.visible, stage.call()._stove.burning(), world.hero.held]
	var cold := [true, false, ""]      # 불 없이 돌 틈에 꽂혀 있고, 모루는 맨손입니다
	await _until(func() -> bool: return stuck.call() == cold, 8.0)
	_check("곰을 따라가는 길에 대검을 돌 틈에 도로 꽂는다 %s" % [stuck.call()], stuck.call() == cold)
	# 잠든 곰에게 기대어 보내는 저녁과 밤
	var nook := func() -> Array:
		var it: PassCamp = stage.call()._camp
		return [world.town.playing, world.daylight.hour, it._hump.visible, it._eating, it._sky.visible, it._quilt != null, it._balls.snowball_ears.visible, world.hero.bag.count("last_snowball"), world.town.camp.size > 0.0]
	await _cut(func() -> bool: return said.call("미안. 아직 봄이 아니야."))
	await _bright("promise")
	_check("이어 해도 대검은 불 없이 돌 틈에 꽂혀 있고, 주전자도 그 돌 위에 있고, 모루는 맨손이다 %s" % [stuck.call()], stuck.call() == cold and stage.call()._stove._kettle.visible)
	var held := func() -> bool: return world.coach._asked == "lay_ball"
	await _cut(held)
	var eve := FileAccess.get_file_as_bytes(Save.path())
	await _bright("supper")
	_check("눈뭉치를 꺼내 들고 있을 때 껐으면 저녁의 처음부터이고, 쥔 것도 안내도 남지 않는다 %s" % [nook.call()], nook.call() == ["supper", "blush", true, true, false, false, false, 1, true] and not held.call() and not stage.call()._camp._hand.visible)
	await _cut(func() -> bool: return said.call("휴."))
	await _bright("supper")
	_check("저녁에 이어 해도 그렇다 %s" % [stuck.call()], stuck.call() == cold)
	_check("눈뭉치를 내려놓고 돌아와 앉았다가 껐으면 저녁의 처음부터이고, 눈뭉치는 도로 가방에 있다 %s" % [nook.call()], nook.call() == ["supper", "blush", true, true, false, false, false, 1, true])
	await _cut(func() -> bool: return said.call("배를 탄 것 같습니다."))
	await _bright("night")
	_check("밤에 이어 해도 그렇다 %s" % [stuck.call()], stuck.call() == cold)
	_check("밤에 껐으면 밤의 처음부터이고, 별 아래 셋이 담요를 덮고 있으며, 눈뭉치는 눈 위에 있다 %s" % [nook.call()], nook.call() == ["night", "starry", true, false, true, true, true, 0, true])
	# 이튿날 새벽: 혼자 고갯마루에 올라 불빛을 보고, 내려와 둘을 깨우고, 셋이 함께 올라가 북쪽 길을 마칩니다
	var morn := func() -> Array:
		var it: PassCamp = stage.call()._camp
		var asleep := PassCamp.SLEEP.keys().all(func(id: String) -> bool: return world.town.folk[id].figure.shown[0] == "lean" and world.town.folk[id].figure.shown[2] == PassCamp.SLEEP[id])
		return [world.town.playing, world.daylight.hour, it._quilts.find_key(it._quilt), asleep, it._jar.visible, world.vista.lamps, world.hero.bag.count("last_snowball"), world.hero.held, Sound.music_id]
	await _cut(func() -> bool: return said.call("(둘 다 푹 자네.)"))
	await _bright("dawn")
	_check("새벽에 껐으면 새벽의 처음부터이고, 셋이 담요를 덮고 있다 %s" % [morn.call()], morn.call() == ["dawn", "blue", "lean_blanket", true, false, 0, 0, "", ""])
	await _settled_town("dawn")
	await _same("새벽에 혼자 일어난 뒤")
	_check("새벽에도 대검은 그 돌 틈에 있다 %s" % [stuck.call()], stuck.call() == cold)
	_check("이어 해도 둘은 담요 하나를 덮고 자고, 눈뭉치는 챙겼다 %s" % [morn.call()], morn.call() == ["", "blue", "lean_blanket_two", true, false, 0, 1, "", ""])
	var sleepers := Fight._point(world._data.town.looks.filter(func(row: Dictionary) -> bool: return row.id == "sleepers")[0].at)
	var belly: Vector2 = stage.call()._camp._bear.position + Vector2(0, -300)
	_check("자는 둘과 곰의 몸은 밟고 지나가지 못한다 %s %s" % [world.settle(sleepers) - sleepers, world.settle(belly) - belly], world.settle(sleepers) != sleepers and world.settle(belly) != belly)
	world.hero.position = _inside("glimmer")
	await _cut(func() -> bool: return said.call("……호수 위에?"))
	_check("불빛을 보다 껐으면 올라가기 전이고, 불빛도 켜지기 전이다 %s %s" % [world.hero.position.round(), morn.call()], not world.town.did("glimmer") and morn.call() == ["", "blue", "lean_blanket_two", true, false, 0, 1, "", ""])
	world.hero.position = _inside("glimmer")
	await _settled_town("glimmer")
	await _same("고갯마루에서 불빛을 본 뒤")
	_check("이어 해도 불빛 둘이 켜져 있고, 둘은 아직 자며, 곁의 꽃이 피어 있다 %s" % [morn.call()], morn.call() == ["", "blue", "lean_blanket_two", true, false, 2, 1, "", ""] and stage.call()._camp._flower.ice_bloom_c.visible)
	var wake := func() -> void:
		world.hero.position = world.settle(sleepers + Vector2(0, 50))
		world.hero.facing = Vector2.UP
		await _frames(4)
		world.town.press()
	await wake.call()
	await _cut(func() -> bool: return said.call("……피었네요."))
	_check("깨우다 껐으면 둘은 도로 자고 있다 %s" % [morn.call()], not world.town.did("wake") and morn.call() == ["", "blue", "lean_blanket_two", true, false, 2, 1, "", ""])
	await wake.call()
	await _settled_town("wake")
	await _same("둘을 깨운 뒤")
	_check("떠날 채비를 하며 돌 틈의 대검을 뽑아 들었다 %s" % [stuck.call()], stuck.call() == [false, false, "great"])
	var kept: Dictionary = world.town.story()
	_check("이어 해도 둘이 따라오고, 꿀단지와 담요는 곰에게 있고, 꽃은 편지 사이에 있다 %s %s" % [morn.call(), kept], morn.call() == ["", "blue", null, false, true, 2, 1, "great", "with_these_hands"] and world.party.mates.all(func(mate: Node2D) -> bool: return mate.visible and mate.following) and kept.bear == {"keeps": ["blanket", "honey_jar"], "promise": "spring"} and kept.letter == "ice_bloom")
	world.hero.position = _inside("lake")
	await _cut(func() -> bool: return said.call("갑시다."))
	_check("셋이 호수를 보다 껐으면 올라가기 전이다 %s %s" % [world.hero.position.round(), morn.call()], not world.town.did("lake") and morn.call() == ["", "blue", null, false, true, 2, 1, "great", "with_these_hands"])
	world.hero.position = _inside("lake")
	var over := func() -> bool: return not world.passage._lines.is_empty()
	await _until(over, 120.0)
	_check("첫 햇살까지 다 보면 한 줄로 끝난다", over.call() and world.town.did("lake"))
	await _reopen()
	await _until(over, 10.0)
	_check("끝까지 본 뒤에 이어 하면 그 한 줄로 바로 간다", over.call() and world.town.did("lake"))
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 돌 틈이 비어 있고, 대검은 손에 있다 %s" % [stuck.call()], stuck.call() == [false, false, "great"])
	_check("멈춤 화면의 처음부터는 길의 처음이고, 담요도 한 말도 돌 틈의 대검도 잠든 곰도 밤하늘도 없다 %s %s %s" % [wind.call(), camp.call(), nook.call()], not world.town.did("wall") and not world.town.did("warm") and not stage.call()._blanket.visible and not stage.call()._offered and world.gale.stay == "" and camp.call().slice(3, 6) == [false, false, "great"] and not camp.call()[7] and nook.call() == ["", "white", false, false, false, false, false, 1, false] and not Sound._loops.has("stove") and world.hero.position.distance_to(Fight._point(world._data.start)) < 5.0)
	# 눈뭉치를 꺼내 들고 누르기를 기다리는 한가운데에서 "처음부터"
	_put(eve)
	await _reopen()
	await _until(held, 60.0)
	world.menu.restart.emit()
	await _frames(5)
	_check("눈뭉치를 쥔 채로 처음부터를 골라도 쥔 것도 안내도 남지 않고, 눈뭉치는 가방에 있다 %s" % [nook.call()], not held.call() and not stage.call()._camp._hand.visible and not stage.call().key("attack") and nook.call() == ["", "white", false, false, false, false, false, 1, false])


## 숯가마. 장면 도중과 싸움 사이마다 껐다 켭니다. 되찾은 칼의 수, 앉아 있는 졸개들, 안고 있는 꾸러미가 그대로여야 합니다.
func _kiln() -> void:
	await _go("kiln")
	world.hero.position = Kilns.WAY.camp
	await _until(func() -> bool: return world.kiln.beat == "hear")
	await _frames(60)
	await _reopen()
	_check("엿듣는 도중에 껐으면 엿듣기 전이고, 졸개들은 도로 앉아 있다", world.kiln.beat == "" and not world._seen.has(0) and not world.over and world.foes.all(func(f: Bandit) -> bool: return not f.awake))
	world.hero.position = Kilns.WAY.camp
	await _until(func() -> bool: return world.kiln.beat == "hear")
	await _until(func() -> bool: return world.fighting and not world.over)
	for i in 3:
		if i == 2:
			world.hero.position = Kilns.WAY.log_mid
			await _until(func() -> bool: return world.kiln.beat == "trap")
			await _frames(60)
			await _reopen()
			_check("덮치는 도중에 껐으면 그 싸움의 앞이고, 셋은 도로 가마 안에 있다", world.kiln.beat == "" and not world._seen.has(2) and _at_retry(2) and _napping() == 3 and not world.kiln.logs.cut)
			world.hero.position = Kilns.WAY.log_mid
			await _until(func() -> bool: return world.kiln.beat == "trap")
			await _until(func() -> bool: return world.fighting and not world.over)
		await _same("숯가마의 %d번째 싸움이 시작된 뒤" % (i + 1))
		await _frames(2)
		_check("그 싸움의 앞에 서 있고 싸움은 아직이다 %s" % world.hero.position.round(), _at_retry(i) and not world.fighting and world.tandem.swords() == [0, 3, 6][i] and world.kiln.tally.count == [0, 3, 6][i])
		world.hero.position = [Kilns.WAY.camp, Kilns.WAY.yard, Kilns.WAY.top][i]
		await _until(func() -> bool: return world.fighting)
		_beat()
		await _until(func() -> bool: return world.fight == i + 1)
		if i < 2:
			await _until(func() -> bool: return world.tandem.swords() == [3, 6][i], 5.0)
			await _frames(30)
			await _same("숯가마의 %d번째 싸움을 이긴 뒤" % (i + 1))
			await _frames(2)
			_check("진 졸개들은 앉아 있고 되찾은 칼은 %d자루다" % world.tandem.swords(), _beaten() == [3, 8][i] and world.tandem.swords() == [3, 6][i] and world.kiln.tally.count == [3, 6][i] and world.kiln.tally.open)
	# 이긴 순간과 그 뒤의 장면
	await _until(func() -> bool: return world.kiln.beat == "after" and world.dialog.open)
	await _reopen()
	_check("이긴 뒤의 장면 도중에 껐으면 그 장면을 처음부터 다시 보고, 싸움은 또 하지 않는다", world.fight == 3 and world.kiln.beat == "after" and world.over and world.tandem.swords() == 11)
	await _until(func() -> bool: return world.kiln.beat == "down" and not world.over)
	await _frames(30)
	await _same("꾸러미를 안은 뒤")
	_check("꾸러미를 안고 칼은 열한 자루이며, 열다섯이 모두 앉아 있다", world.hero.burden and world.kiln.beat == "down" and world.kiln.tally.count == 11 and _beaten() == 15 and not world.over)
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 빈손으로 산에 들어선 때다", world.fight == 0 and not world.hero.burden and world.hero.held != "" and world.tandem.swords() == 0 and world.kiln.tally.count == 0 and not world.kiln.tally.open \
		and not world.kiln.done() and _beaten() == 0 and world.hero.position.distance_to(Fight._point(world._data.start)) < 5.0)


## 항복해 앉아 있는 적의 수와, 아직 가마 안에서 자는 적의 수.
func _beaten() -> int:
	return world.foes.filter(func(f: Bandit) -> bool: return f.beaten()).size()


func _napping() -> int:
	return world.foes.filter(func(f: Bandit) -> bool: return f.away).size()


## 그날 밤의 대장간. 네 장면이 이어져 흐르므로 도중에 끄면 그 장면의 처음부터 다시 하고, 앞의 장면이 남긴 것(옷, 벽, 화덕, 깨어난 마을)은 그대로여야 합니다. 박자를 치는 놀이 자체는 tests/forge.gd 가 봅니다.
func _forge() -> void:
	world.hero.owned.append("great")
	world.hero.bag.earn(20)
	await _go("village_night")
	var gold := world.hero.bag.gold
	var swords := []
	swords.resize(11)
	swords.fill("sword")
	await _settled_town("asleep")
	world.hero.position = Vector2(2100, 2300)
	await _settled_town("lamp")
	await _same("대장간의 불빛을 본 뒤")
	for line: String in ["……문 닫았다.", "……만든 날 그대로구먼. 한 번도 안 뽑았어."]:
		world.hero.position = _inside("twelfth")
		await _cut(func() -> bool: return world.dialog.showing() == line)
		var now := _workshop()
		_check("칼을 거는 도중('%s')에 껐으면, 다시 꾸러미를 안고 길에 서 있다 %s" % [line, now], now.안은_것 and now.벽.count("") == 12 and now.화덕 == 0.0 and now.옷 == ["smith", "reed"] and now.몸짓 == "wipe" and now.켜진_집 == ["smithy"] \
			and world.town.folk.reed.following and world.hero.position.distance_to(Vector2(2100, 2300)) < 30.0 and not world.over)
	world.hero.position = _inside("twelfth")
	for when: Array in [["불을 풀기를 기다릴 때", func() -> bool: return world.town.stage.mode == "light"], ["큰 망치를 받은 뒤", func() -> bool: return world.dialog.showing() == "모루요!"]]:
		await _cut(when[1])
		await _bright("fire")
		var now := _workshop()
		_check("%s에 껐으면, 꺼진 화덕 앞에서 다시 시작한다 %s" % [when[0], now], not now.안은_것 and now.벽 == swords + ["reed"] and now.화덕 == 0.0 and now.옷 == ["smith_apron", "reed_bare"] and now.켜진_집 == ["smithy"] \
			and now.곡 == "the_long_way_home" and world.daylight.hour == "deep" and world.hero.figure.who == "hero_bare")
	await _cut(func() -> bool: return world.town.playing == "hammer" and world.town.stage.beat == world._data.night.beats[2] and world.town.stage.next == 2)
	await _bright("hammer")
	var again := _workshop()
	_check("셋째 박자를 치다가 껐으면, 첫 박자부터 다시 친다 %s" % again, again.벽 == swords + ["reed"] and again.화덕 >= 1.0 and again.옷 == ["smith_apron", "reed_bare"] and again.몸짓 == "tap" and again.켜진_집 == ["smithy"] \
		and again.곡 == "with_these_hands" and world.hero.staged == "hammer" and world.town.stage.blows == 0)
	for line: String in ["이건 지키라고 만든 칼이다. 그렇게 쓴 놈은 너뿐이야.", "우아, 이제 빵도 썰리겠다!"]:
		await _cut(func() -> bool: return world.dialog.showing() == line)
		await _bright("home")
		var now := _workshop()
		_check("끝 장면의 도중('%s')에 껐으면, 온 마을이 깨어 있는 데서 다시 시작하고 값도 아직 치르지 않았다 %s, 금화 %d, 숟가락 %d" % [line, now, world.hero.bag.gold, world.hero.bag.count("spoon")], now.벽 == Hooks.household() + ["reed"] and now.화덕 > 0.5 and now.옷 == ["smith_apron", "reed_bare"] \
			and now.켜진_집.size() == 10 and world.homes.looks().inn[1] and world.homes.looks().bakery[1] and now.곡 == "with_these_hands" and world.hero.bag.gold == gold and world.hero.bag.count("spoon") == 0)
	await _until(func() -> bool: return world.dialog.showing() == "우아, 이제 빵도 썰리겠다!", 200.0)
	world.town.mark("home")      # 저장한 바로 그 장에 새벽으로 넘어가므로, 여기서 저장하고 끕니다
	await _reopen()
	await _until(func() -> bool: return _map() == "inn_morning", 20.0)
	await _opened()
	_check("다 보고 새벽으로 넘어가는 순간에 껐어도 새벽이 오고, 값은 한 번만 치렀다 (%s, 금화 %d → %d, 숟가락 %d)" % [world.place, gold, world.hero.bag.gold, world.hero.bag.count("spoon")], world.place == "inn_morning" and world.hero.bag.gold == gold - 1 and world.hero.bag.count("spoon") == 1)


## when 이 되는 순간에 껐다 켭니다.
func _cut(when: Callable) -> void:
	await _until(when, 200.0)
	await _reopen()


## 껐다 켠 뒤 장면 id 가 다시 시작되고 화면이 다 밝아질 때까지 기다립니다.
func _bright(id: String) -> void:
	await _until(func() -> bool: return world.town.playing == id and not world.ending.visible, 20.0)


## 지금 대장간의 모습.
func _workshop() -> Dictionary:
	var town := world.town
	return {"안은_것": world.hero.burden, "벽": town.stage.hooks.things(), "화덕": snappedf(town.stage.forge.heat(), 0.1), "옷": [town.folk.smith.figure.who, town.folk.reed.figure.who], "몸짓": town.folk.smith.motion,
		"켜진_집": world.homes.names().filter(func(id: String) -> bool: return not id.begins_with("lamp_") and world.homes.looks()[id][0] > 0.0), "곡": Sound.music_id}


## 이야기 도중에 손으로 하는 일: 밤의 대장간에서 불을 풀고 짚은 박자대로 망치를 치며, 붉은 숲의 저녁에서 장작에 불을 풀고 그릇을 놓고, 눈보라의 고개에서 곰을 쓸어 주고 눈뭉치를 내려놓습니다.
func _swing() -> void:
	var stage := world.town.stage
	if stage.mode == "toss" and stage.asking:      # 얼마나 누르고 있는지를 보는 놀이라, 진짜 키를 눌렀다가 바로 뗍니다
		Input.action_press("attack")
		return
	Input.action_release("attack")
	if stage.mode == "light":
		stage.key("skill_1")
	elif stage.mode == "bowls" or world.coach._asked in Towns.PRESSES:
		stage.key("attack")
	elif stage.mode == "answer" and stage.next < stage.beat.size() and (stage.next == 0 or stage._t - stage._hit_at > stage._gap() - 0.02):
		stage.key("attack")


## 들어서면 시작되는 마을의 장면 id 의 자리.
func _inside(id: String) -> Vector2:
	var area: Array = world._data.town.scenes.filter(func(scene: Dictionary) -> bool: return scene.id == id)[0]["in"]
	return world.settle(Vector2(area[0] + area[2], area[1] + area[3]) * 0.5)


## 마을의 장면 id 를 끝까지 보고, 사람들이 제자리로 돌아갈 때까지 기다립니다.
func _settled_town(id: String) -> void:
	await _until(func() -> bool: return world.town.did(id) and not world.over and world.town.quiet() and world.town.folk.values().all(func(one: Traveler) -> bool: return one.following or one.idle()), 120.0)
	await _frames(3)


func _part() -> String:
	return world.ferry.camp.part


## 대목 part 가 열려 움직일 수 있을 때까지 기다립니다.
func _open_night(part: String) -> void:
	await _until(func() -> bool: return _part() == part and not world.over, 90.0)
	await _frames(3)


## 그 사람과 나눌 이야기를 끝까지 나눕니다.
func _talk(id: String) -> void:
	world.ferry.camp._chat(id)
	await _until(func() -> bool: return world.ferry.camp.met.has(id) and not world.over)
	await _frames(3)


## 나룻배에 crew 를 태우고 사슬을 풉니다. 태우는 것과 사슬을 푸는 것 자체는 tests/ferry.gd 가 봅니다.
func _ride(crew: Array) -> void:
	for id: String in crew:
		if not world.ferry.seats.has(id):
			world.ferry._board(world.ferry.folk[id])
	await _until(world.ferry.full)
	world.ferry._sail()


## 들꽃 고개의 두 싸움. 땅이 넓어, 싸움 앞의 장면을 다 보기 전에는 지나온 쉼터에서 이어 합니다. 이긴 뒤의 장면은 다 볼 때까지 처음부터 다시 나옵니다.
func _pass() -> void:
	await _go("flower_pass")
	var wild := func() -> bool: return world.drama._trees.all(func(tree: Dictionary) -> bool: return tree.stand.visible and not tree.down.visible)
	for i in 2:
		var scene: String = ["flower", "draw"][i]
		var after: String = ["honey", "won"][i]
		var camp := Fight._point(world._data.camps[[1, 3][i]])
		var inside := [Vector2(3000, 4120), Vector2(3920, 2310)][i] as Vector2
		world.hero.position = camp
		await _frames(30)
		await _same("%s 앞의 쉼터에 닿은 뒤" % scene)
		_check("그 쉼터에 서 있다 %s" % world.hero.position.round(), world.hero.position.distance_to(camp) < 160.0 and world.drama.beat == "")
		world.hero.position = inside
		await _until(func() -> bool: return world.drama.beat == scene)
		await _frames(260 if i == 1 else 60)
		await _reopen()
		_check("%s 도중에 껐으면 그 앞의 쉼터이고, 적은 아직 숨어 있다" % scene, world.drama.beat == "" and not world._seen.has(i) and world.hero.position.distance_to(camp) < 160.0 and not world.fighting
			and (world.foes[0].staged == "fly" and world.foes[1].away if i == 0 else world.foes[0].away and wild.call()))
		world.hero.position = inside
		await _until(func() -> bool: return world.drama.beat == scene)
		await _until(func() -> bool: return world.fighting and not world.over)
		await _same("%s 뒤의 싸움이 시작된 뒤" % scene)
		await _frames(2)
		_check("그 싸움의 앞에 서 있고, 적은 숨지 않고 기다린다 %s" % world.hero.position.round(), _at_retry(i) and not world.fighting and world.foes.all(func(foe: Bandit) -> bool: return not foe.away and foe.staged == "") and wild.call() == (i == 0))
		world.hero.position = inside
		await _until(func() -> bool: return world.fighting)
		_check("장면 없이 싸움만 한다", world.drama.beat == "")
		if i == 0:
			_beat()
			await _frames(20)
			_check("다 쓰러뜨려도 벌집에서 셋이 더 날아온다", world.fight == 0 and world.fighting and world.party.coming())
			await _reopen()
			_check("그 사이에 껐으면 그 싸움을 처음부터 다시 한다", world.fight == 0 and _at_retry(0) and not world.party.coming() and world.foes.filter(func(foe: Bandit) -> bool: return foe.alive()).size() == 4)
			world.hero.position = inside
			await _until(func() -> bool: return world.fighting)
		await _until(func() -> bool:      # 벌집에서 마저 나오는 것까지 쓰러뜨립니다. 다음 싸움의 적은 건드리지 않습니다
			if world.fight == i and world.fighting:
				_beat()
			return world.drama.beat == after)
		await _frames(90)
		await _reopen()
		_check("%s 도중에 껐으면 그 장면을 처음부터 다시 보고, 싸움은 또 하지 않는다" % after, world.fight == i + 1 and world.drama.beat == after and world.over and world.hero.bag.count("honey") == i)
		await _until(func() -> bool: return world.drama.beat == "" and not world.over)
		await _frames(30)
		await _same("%s 뒤" % after)
		await _frames(60)
		_check("한 번만 나오고, 벌집과 나무는 떨어지고 쓰러진 그대로다", world.drama.beat == "" and world.hero.bag.count("honey") == 1 and world.drama._dropped.visible and wild.call() == (i == 0))
	world.menu.restart.emit()
	await _frames(5)
	_check("멈춤 화면의 처음부터는 고개에 들어선 때다", world.fight == 0 and world.hero.bag.count("honey") == 0 and world.foes[0].staged == "fly" and world.drama._hung.visible and wild.call() and not world.drama.did("honey") and world.hero.position.distance_to(Fight._point(world._data.start)) < 5.0)


## 맵 폴더에 있는 모든 맵에서, 들어서서 껐다 켜도 같은지. 맵이 열리며 장면이 나오면 도중에 꺼 보고, 다 본 뒤에도 꺼 봅니다. 새 맵을 더해도 저절로 봅니다.
func _every_map() -> void:
	for file in DirAccess.get_files_at("res://assets/map"):
		if not file.ends_with(".json"):
			continue
		var map := file.get_basename()
		await _go(map)
		await _frames(2)
		await _same(map + " 맵에 들어선 뒤")
		if world.over:
			await _until(func() -> bool: return not world.over or world.passage.busy)
			await _frames(3)
			if not world.passage.busy:      # 장면의 끝에서 곧바로 다음 맵으로 떠나는 맵도 있습니다
				await _same(map + " 맵이 열리며 나오는 장면을 다 본 뒤")
		if world._data.has("hours"):      # 걷는 자리를 따라 하루가 흐르는 맵(daylight.gd)은, 이어 하면 선 자리의 때로 바로 시작합니다. 아침부터 다시 흐르지 않습니다
			world.hero.position = Fight._point(world._data.camps[-1])
			await _frames(30)
			await _same(map + " 맵의 마지막 쉼터에 닿은 뒤")
			_check("%s 맵의 마지막 쉼터에서 이어 하면 그 자리의 때다 '%s'" % [map, world.daylight.hour], world.daylight.hour == world._data.hours[-1][0] and not world.daylight.turning())


## -- --map=... 으로 연 판. 이기고 맵을 넘어가도 기록을 만들지 않습니다.
func _piece() -> void:
	await _opened()
	_check("저장할 파일이 없다", Save.path() == "" and Save.read().is_empty() and not world.save.is_processing())
	_beat()
	await _frames(10)
	_check("이겨도 저장하지 않는다", world.fight == 1 and world.save._kept.is_empty() and world.hud._saved >= Hud.SAVED)
	await _go("cave")
	await _frames(10)
	_check("맵을 넘어가도 저장하지 않는다", _map() == "cave" and world.save._kept.is_empty())
	var mine := Array(DirAccess.get_files_at("user://")).filter(func(file: String) -> bool: return file.contains(str(OS.get_process_id())))
	_check("이 시험이 만든 파일이 없다 %s" % [mine], mine.is_empty())


# --- 거들기 ---

## 지금 모습을 적어 두고, 껐다 켜서 이어한 뒤와 견줍니다. 이어하기만 했으면 기록도 그대로여야 합니다.
func _same(when: String, opens := 0.0) -> void:
	var before := _state()
	var kept := FileAccess.get_file_as_string(Save.path())
	await _reopen()
	if opens > 0.0:
		await _until(func() -> bool: return not world.over, opens)
	var after := _state()
	var off := before.keys().filter(func(id: String) -> bool: return before[id] != after[id])
	var now := FileAccess.get_file_as_string(Save.path())
	_check("%s: 껐다 켜도 같다" % when, off.is_empty() and world.hero.hp == Rules.HERO.hp and now == kept)
	for id: String in off:
		print("     %s: %s → %s" % [id, before[id], after[id]])
	if now != kept:      # 첫 줄은 글 전체의 값이라 늘 다릅니다. 그다음에 처음으로 달라진 데를 보입니다
		var i := 33
		while i < mini(now.length(), kept.length()) and now[i] == kept[i]:
			i += 1
		print("     기록이 바뀜: …%s → …%s" % [kept.substr(i - 60, 120), now.substr(i - 60, 120)])
	_count += 1
	if not world.over:      # 장면은 기다리는 동안 흘러가므로 찍지 않습니다
		await _shoot("resume_%02d_%s_%d" % [_count, _map(), world.fight])


func _state() -> Dictionary:
	var goods := world.passage.belongings().duplicate(true)      # 들고 다니는 것이 늘어도 저절로 견줍니다
	goods.erase("hp")      # 이어하면 가득 찹니다
	return {
		"맵": _map(),
		"싸움": world.fight,
		"짐": goods,
		"찾은 것": world.finds.found.duplicate(),
		"탄 더미": world.barricade.open,
		"가방 챙김": world.packed,
		"대검": world.armed,
		"맨손": world.unarmed(),
		"그림": world.hero.figure.who,
		"문": world.door_open(),
		"본 장면": world._seen.duplicate(),
		"장면 중": world.over or world.cinema.busy,
		"땅의 물건": world._pickups.map(func(pickup: Pickup) -> Vector2: return pickup.position),
		"때": world.daylight.hour,
		"집": world.homes.looks() if world.homes else {},
		"야영지": [world.town.camp.gear(), world.town.camp.size] if world.town.camp else [],
		"곡": Sound.music_id if world.fight >= world._data.get("fights", []).size() else "",      # 싸움이 남아 있으면 견주지 않습니다. 이어 하면 싸움이 다시 시작될 때까지 맵의 곡이 흐릅니다
	}


## 게임을 껐다 켜서 "이어하기"를 누릅니다.
func _reopen() -> void:
	await _quit()
	if _chosen() != "이어하기":
		_check("이어하기가 골라져 있다", false)
		return
	await _tap(KEY_ENTER)
	await _opened()
	await _frames(3)
	await _until(func() -> bool: return not is_instance_valid(world) or world._stop <= 0.0)      # 화면이 다 밝아질 때까지는 멈춰 있습니다. 넘어가는 도중에 끈 판은 곧바로 다음 맵으로 떠납니다


## 게임을 껐다 켠 것처럼, 메모리에 남은 것을 모두 잊고 시작 화면을 엽니다.
func _quit() -> void:
	_stop_scenes()
	Passage.brought = {}
	Save.opened = {}
	get_tree().change_scene_to_file(TITLE)
	await _until(func() -> bool: return get_tree().current_scene is Title)
	await _frames(5)


## 나오던 장면이 사라진 판을 붙잡고 있지 않게 모두 멈춥니다. 같은 프레임에 떠나므로 저장은 되지 않습니다.
func _stop_scenes() -> void:
	if is_instance_valid(world):
		world.begin(mini(world.fight, maxi(world._data.fights.size() - 1, 0)))


## 지금 판을 버리고, 짐을 그대로 들고 map 맵으로 갑니다.
func _go(map: String) -> void:
	var old := world.get_instance_id()
	var goods := world.passage.belongings()
	_stop_scenes()
	world.passage.unpack(world.hero, goods)
	world.passage.carry(map, 57.0)
	await _opened(old)


## 새 판이 열릴 때까지 기다립니다. old 는 떠나온 판의 번호입니다(판은 사라지므로 번호로 견줍니다).
func _opened(old := 0, sec := 60.0) -> void:
	await _until(func() -> bool: return get_tree().current_scene is Fight and get_tree().current_scene.get_instance_id() != old, sec)
	world = get_tree().current_scene as Fight


## 싸움 앞의 장면을 끝까지 봅니다.
func _meet() -> void:
	world.hero.position = Fight._point(world._data.fights[world.fight].scene.from)
	await _until(func() -> bool: return world.cinema.busy)
	await _until(func() -> bool: return not world.cinema.busy)
	await _frames(3)


## 지금 싸움의 적을 모두 쓰러뜨립니다.
func _beat() -> void:
	for foe: Bandit in world.foes.duplicate():
		foe.take(9999.0, Vector2.DOWN, 0.0, false)


func _at_retry(fight: int) -> bool:
	return world.hero.position.distance_to(Fight._point(world._data.fights[fight].retry)) < 30.0


func _map() -> String:
	return Passage.brought.get("map", Fight.FIRST_MAP)


func _entries() -> Array:
	return (get_tree().current_scene as Title)._items.map(func(item: Button) -> String: return item.text)


func _chosen() -> String:
	var item := get_viewport().gui_get_focus_owner() as Button
	return item.text if item else ""


func _ask() -> Ask:
	return (get_tree().current_scene as Title)._ask


## what 을 저장 파일의 모양(첫 줄은 온전한지 보는 값)으로 적습니다.
func _signed(what: Variant) -> String:
	var text := JSON.stringify(JSON.from_native(what))
	return text.md5_text() + "\n" + text


func _put(bytes: PackedByteArray) -> void:
	var file := FileAccess.open(Save.path(), FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


## done 이 될 때까지, 뜨는 대화를 넘기고 누르라는 것을 누르며 기다립니다.
func _until(done: Callable, sec := 60.0) -> void:
	for i in int(sec * 60.0):
		if done.call():
			return
		await get_tree().process_frame
		if not world or not is_instance_valid(world) or not world.is_inside_tree():
			continue
		if world.place in ["village_night", "red_forest", "frost_field", "first_snow", "blizzard_pass"]:
			_swing()
		if i % 6 == 0:
			if world.hero.alive() and not world.fighting:
				world.hero.safe = 1.0
			world.dialog.press()
			world.cinema.skip()
			world.grasp.press()
			world.town.ledger.press()
	_check("%.0f초를 기다려도 되지 않음 %s%s" % [sec, done, " 장면 '%s', 말 '%s', 놀이 '%s', 주인공 %s %s" % [world.town.playing, world.dialog.showing(), world.town.stage.get("mode") if world.town.stage else "", world.hero.position.round(), world.hero.staged] if is_instance_valid(world) else ""], false)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _tap(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(5)


## 묻는 창의 대답을 마우스로 누릅니다.
func _click(yes: bool) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = get_viewport().get_screen_transform() * _ask()._spot(yes).get_center()
		Input.parse_input_event(event)
		await _frames(5)


## 화면이 다 밝아지기를 기다렸다가 찍습니다.
func _shoot(id: String, wait := 70) -> void:
	if _shots != "":
		await _frames(wait)
		get_viewport().get_texture().get_image().save_png(_shots.path_join(id + ".png"))


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failed += 1
