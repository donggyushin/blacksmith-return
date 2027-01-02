extends "res://tests/allies.gd"
## 다섯째 날의 시험: 토비의 짐을 부르기(world/party.gd 의 brace).
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=den --party=reed,priest --spot=1300,1150 --bear [--shots=폴더]
## 1. brace: 부르면 어디에서든 달려와 바람이 오는 쪽을 등지고 버티고, 모루는 그 짐의 바로 뒤에 있으며, 리드도 그 뒤로 모인다. 버티는 동안은 밀리지 않는다. 주저앉았거나 막 불렀으면 부르지 못한다
##   --part=brace    그것만 봅니다.


func _ready() -> void:
	_parts = ["brace"]
	_read_args()
	await _open("hornet")
	for part in _parts:
		await call("_part_" + part)
	print("BEAR %s" % ("OK" if _failed == 0 else "FAIL %d" % _failed))
	get_tree().quit(_failed)


# --- 1. 토비의 짐을 부르기 ---

## 싸우지 않고 셋이 서 있게 합니다.
func _idle_here() -> void:
	await _set_up("hornet", "sword", [Vector2(900, 0)])
	world._data.fights[0].wake_near = 10.0
	world.begin(0)
	await _frames(40)


func _part_brace() -> void:
	var hero := world.hero
	var toby := _mate("priest") as FellowPriest
	var party := world.party
	for way: Vector2 in [Vector2.UP, Vector2(1, -1), Vector2.RIGHT, Vector2(1, 1), Vector2.DOWN, Vector2(-1, 1), Vector2.LEFT, Vector2(-1, -1)]:
		await _idle_here()
		var against := Rules.screen(way.normalized())
		_check("버티지 않을 때는 자리가 없다", party.braced() == Vector2.INF)
		var from := world.clock
		var good := party.brace(against)
		_check("부르면 온다", good and toby.mode == "rush" and not party.brace(against))
		await _until(func() -> bool: return party.braced() != Vector2.INF, 3.0)
		var took := world.clock - from
		await _frames(30)
		var off := Rules.ground(toby.position - hero.position)
		var back := -Rules.ground(toby.facing).normalized()      # 짐이 향한 쪽
		_check("%s: %.1f초 만에 와서, 모루의 그쪽 %d 에 서고, 짐이 그쪽을 본다 (%.2f, %.2f)" % [way, took, off.length(), off.normalized().dot(way.normalized()), back.dot(way.normalized())],
				took < 2.3 and absf(off.length() - float(Rules.BRACE.ahead)) < 24.0 and off.normalized().dot(way.normalized()) > 0.9 and back.dot(way.normalized()) > 0.99)
		await _frames(40)
		var reed := Rules.ground(_mate("reed").position - toby.position)
		_check("리드도 짐의 뒤로 모인다 (뒤로 %d, 옆으로 %d)" % [-reed.dot(way.normalized()), absf(reed.cross(way.normalized()))], -reed.dot(way.normalized()) > 60.0 and absf(reed.cross(way.normalized())) < 70.0)
		await _shoot("brace_%d_%d" % [int(way.x), int(way.y)])
		var at := toby.position
		await _until(func() -> bool: return party.braced() == Vector2.INF, 6.0)
		_check("버티는 동안 제자리에 있고, %.1f초 뒤에 푼다" % (world.clock - from - took), toby.position.distance_to(at) < 1.0 and absf(world.clock - from - took - float(Rules.BRACE.time)) < 0.2)
		_check("다시 부르려면 기다린다 %.2f" % party.pack_full(), not party.brace(against) and party.pack_full() < 1.0)
		await _until(func() -> bool: return party.pack_full() >= 1.0, 6.0)
		_check("%.1f초 뒤에 다시 부를 수 있다" % (world.clock - from), absf(world.clock - from - float(Rules.BRACE.again)) < 0.2)
	# 모루가 달리는 동안 부르면 따라와 섭니다
	await _idle_here()
	_move = Vector2.LEFT
	party.brace(Vector2.UP)
	await _until(func() -> bool: return party.braced() != Vector2.INF, 3.0)
	_move = Vector2.ZERO
	var gap := Rules.span(toby.position - hero.position)
	_check("달리는 모루에게도 따라가 선다 %d" % gap, gap < 90.0)
	# 주저앉아 있으면 부르지 못합니다
	await _idle_here()
	toby.safe = 0.0
	toby.take(9999.0, Vector2.LEFT, 0.0)
	_check("주저앉은 토비는 오지 못한다", not party.brace(Vector2.UP) and party.braced() == Vector2.INF and party.pack_full() >= 1.0)
	# 버티다 맞으면 풀립니다
	await _idle_here()
	party.brace(Vector2.UP)
	await _until(func() -> bool: return party.braced() != Vector2.INF, 3.0)
	toby.safe = 0.0
	toby.take(5.0, Vector2.LEFT, 0.0)
	_check("버티다 맞으면 풀린다 (%s)" % toby.mode, party.braced() == Vector2.INF)
