extends Node
## 넓은 길에서 무리마다 따로 사는 싸움(맵 json 의 싸움의 wild. fight.gd 의 _check_wild)의 시험.
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=frontier --packs
## 1. 다가간 무리만 덤빔  2. 멀리 달아나면 그만 쫓고, 빼앗긴 것이 돌아옴  3. 쓰러지면 지나온 쉼터에서 일어나고, 이긴 무리는 다시 나오지 않음  4. 모두 이기면 싸움이 끝남
## 5. 다른 무리와 싸우는 동안에도, 멀리 뒤처진 무리는 그만 쫓음  6. 쫓기는 중에도 문으로 달아날 수 있고, 그동안 맞지 않으며, 빼앗긴 것이 돌아옴
## 모두 맞으면 PACKS OK, 어긋나면 PACKS FAIL.

var world: Fight
var _failed := 0


func _ready() -> void:
	seed(5)
	for card: String in Coach.CARDS:
		world.coach.done[card] = true
	await _frames(3)
	await _run()
	print("PACKS %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


func think(_dt: float) -> Vector2:
	return Vector2.ZERO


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


func _pack(index: int) -> Array[Bandit]:
	return world.foes.filter(func(foe: Bandit) -> bool: return foe.group == index)


func _awake() -> Array:
	var out := {}
	for foe in world.foes:
		if foe.awake and foe.alive():
			out[foe.group] = true
	return out.keys()


## 무리의 한가운데에서 서쪽으로 far 만큼 떨어진 곳에 섭니다.
func _stand(index: int, far: float) -> void:
	var middle := Vector2.ZERO
	for foe in _pack(index):
		middle += foe.position / _pack(index).size()
	world.hero.position = world.settle(middle - Vector2(far, 0))
	world.hero.safe = 99.0


func _run() -> void:
	var hero := world.hero
	var all := world.foes.size()
	var packs := {}
	for foe in world.foes:
		packs[foe.group] = true
	_check("무리가 여섯이고 처음에는 모두 모른다 %d마리" % all, packs.size() == 6 and _awake().is_empty() and not world.fighting)

	_stand(0, 260.0)
	await _until(func() -> bool: return world.fighting, 1.0)
	_check("다가간 무리만 덤빈다 %s" % [_awake()], world.fighting and _awake() == [0] and _pack(0).all(func(foe: Bandit) -> bool: return foe.awake))
	for foe in _pack(0):
		world.remove(foe)
	await _frames(2)
	_check("그 무리를 이기면 싸움이 멎는다", not world.fighting and world.fight == 0 and world.won(0) and not world.won(1))

	# 빼앗기고 달아나기
	hero.bag.gold = 60
	_stand(1, 200.0)
	await _until(func() -> bool: return world.fighting, 1.0)
	hero.safe = 0.0
	var thief: Goblin = _pack(1).filter(func(foe: Bandit) -> bool: return foe is Goblin)[0]
	await _until(func() -> bool: return not thief.stolen.is_empty() or not hero.alive(), 12.0)
	_check("금화를 빼앗겼다 %d" % hero.bag.gold, hero.bag.gold < 60 and hero.alive())
	hero.position = Fight._point(world._data.camps[0])
	hero.safe = 99.0
	await _until(func() -> bool: return not world.fighting, 1.0)
	_check("멀어지자마자 그치지는 않는다", world.fighting)
	await _until(func() -> bool: return not world.fighting, 8.0)
	_check("멀리 달아나면 그만 쫓고, 빼앗긴 것이 돌아온다 %d" % hero.bag.gold, not world.fighting and _awake().is_empty() and hero.bag.gold == 60 and _pack(1).size() == 2)
	await _until(func() -> bool: return thief.state == "idle", 4.0)
	await _until(func() -> bool: return _pack(1).all(func(foe: Bandit) -> bool: return Rules.span(foe._home - foe.position) < 130.0), 20.0)
	var gone := _pack(1).map(func(foe: Bandit) -> int: return int(Rules.span(foe._home - foe.position)))
	_check("놀던 자리로 돌아가 다시 논다 %s (%s)" % [gone, thief.state], gone.max() < 130 and thief.stolen.is_empty() and _awake().is_empty())

	# 쓰러져 다시 하기
	var camp := Fight._point(world._data.camps[1])
	hero.position = camp
	await _frames(3)
	_stand(1, 200.0)
	await _until(func() -> bool: return world.fighting, 1.0)
	var deaths := world.deaths
	hero.safe = 0.0
	hero.take(999.0, Vector2.DOWN)
	await _until(func() -> bool: return world.deaths > deaths and hero.alive(), 8.0)
	await _frames(3)
	_check("쓰러지면 마지막으로 지난 쉼터에서 일어난다 %s" % hero.position, hero.position.distance_to(camp) < 30.0 and hero.hp == Rules.HERO.hp and not world.fighting)
	_check("이긴 무리는 다시 나오지 않고, 진 무리는 그대로 있다", _pack(0).is_empty() and _pack(1).size() == 2 and world.foes.size() == all - 3)

	# 모두 이기기
	for foe: Bandit in world.foes.duplicate():
		if foe.group != 5:
			world.remove(foe)
	hero.safe = 99.0
	_check("남은 무리가 있으면 맵의 싸움은 끝나지 않는다", world.fight == 0)
	await _frames(2)
	_stand(5, 250.0)
	await _until(func() -> bool: return world.fighting, 1.0)
	for foe in _pack(5):
		world.remove(foe)
	await _frames(3)
	_check("모두 이기면 싸움이 끝난다", world.fight == 1 and not world.fighting and world.won(5))
	world.begin(0)

	# 따돌리기
	_stand(0, 260.0)
	await _until(func() -> bool: return world.fighting, 1.0)
	_stand(3, 260.0)
	await _until(func() -> bool: return _awake().size() == 2, 1.0)
	var both := _awake()
	await _until(func() -> bool: return _awake().size() == 1, 6.0)
	_check("다른 무리와 싸우는 동안에도 멀리 뒤처진 무리는 그만 쫓는다 %s → %s" % [both, _awake()], both.size() == 2 and _awake() == [3] and world.fighting)

	# 쫓기며 떠나기. 새 맵이 열리면 이 시험도 사라지므로, 화면이 어두워지는 동안에 봅니다
	thief = _pack(3).filter(func(foe: Bandit) -> bool: return foe is Goblin and foe.knife())[0]
	hero.bag.gold = 40
	thief.stolen = {"gold": 20}
	hero.safe = 0.0
	hero.position = Fight._point(world._data.exits[0].at)
	await _until(func() -> bool: return world.passage.busy, 1.0)
	_check("쫓기는 중에도 문으로 달아나고, 빼앗긴 것이 돌아온다 %d" % hero.bag.gold, world.passage.busy and world.fighting and hero.bag.gold == 60)
	var hp := hero.hp
	_check("문을 지나는 동안에는 맞지 않는다", not world.hero_hit(50.0, Vector2.DOWN, 0.0) and hero.hp == hp)
