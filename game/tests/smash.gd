extends Node
## 철퇴에 맞으면 부서지는 짐(상자, 통, 수레, 탁자)의 시험.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=den --smash [--shots=폴더]
## 맵의 부서지는 물건마다: 그대로일 때는 걸어서 지나가지 못함 → smash 가 부숨 → 같은 자리를 걸어서 지나감 → 조각이 사라짐.
## 끝으로 처음부터 다시 시작하면 모두 되돌아와 다시 막는지 봅니다. 끝까지 가면 SMASH OK, 어긋나면 SMASH FAIL.

const WALK := 1.6         # 물건을 지나 걸어 보는 시간

var world: Fight
var _shots := ""
var _time := 0.0
var _part := "start"
var _list: Array[Prop] = []
var _now := 0
var _from := Vector2.ZERO
var _way := Vector2.RIGHT
var _next := 0.0
var _slow := 0.0
var _least := INF       # 이 대목에서 물건의 한가운데에 가장 가까이 간 거리


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func _start(part: String) -> void:
	_part = part
	_time = 0.0
	_next = 0.0
	_least = INF


func _end(line: String, code: int) -> Vector2:
	print("SMASH " + line)
	get_tree().quit(code)
	set_process(false)
	_part = "end"
	return Vector2.ZERO


func think(dt: float) -> Vector2:
	_time += dt
	if _shots != "" and _part in ["broken", "rest"] and _time >= _next:
		_next = _time + (0.07 if _time < 0.8 else 0.6)
		_shot("%d_%s_%s_%03d" % [_now, _list[_now].kind, _part, int(_time * 100.0)])
	return _act(world.hero)


func _act(hero: Hero) -> Vector2:
	hero.safe = 1.0
	if _now < _list.size():
		_least = minf(_least, Rules.span(hero.position - _list[_now].position))
	match _part:
		"start":
			_alone()
			_list = world.props.filter(func(p: Prop) -> bool: return p.breaks)
			var kinds := {}
			var longest := 0.0
			for prop in _list:
				var before := Time.get_ticks_usec()
				kinds[prop.kind] = Shards.pieces(prop.kind, prop.picture()).size()
				longest = maxf(longest, (Time.get_ticks_usec() - before) / 1000.0)
			print("부서지는 물건 %d개, 종류마다 조각의 수 %s, 그림을 처음 쪼개는 데 길어야 %.1f ms" % [_list.size(), kinds, longest])
			if kinds.size() < 5 or kinds.values().any(func(n: int) -> bool: return n < 12 or n > 20):
				return _end("FAIL 다섯 종류가 다 있지 않거나 조각의 수가 12~20 이 아님", 1)
			for prop in world.props:
				if not prop.breaks and prop.radius > 0.0 and _near(prop.position) > 100.0 and world.smash(prop.position, 10.0, Vector2.RIGHT):
					return _end("FAIL 부서지면 안 되는 %s 가 부서짐" % prop.kind, 1)
			_line_up()
		"wall":
			var prop := _list[_now]
			if _time < WALK:
				return _way
			if _past(prop):
				return _end("FAIL 부수기 전의 %s 를 지나감" % prop.kind, 1)
			if world.smash(prop.position + Vector2(prop.radius + 60.0, 0), 50.0, _way) or prop.broken:
				return _end("FAIL 닿지 않는 곳에서 때렸는데 %s 가 부서짐" % prop.kind, 1)
			var before := Time.get_ticks_usec()
			var hit := world.smash(prop.position - Rules.screen(Rules.ground(_way).normalized()) * (prop.radius + 30.0), 50.0, _way)
			_slow = maxf(_slow, (Time.get_ticks_usec() - before) / 1000.0)
			if not hit or not prop.broken or prop.visible or world._effects.shards() < 12:
				return _end("FAIL %s 가 부서지지 않음" % prop.kind, 1)
			if world.smash(prop.position, 5.0, _way):
				return _end("FAIL 부서진 %s 가 또 부서짐" % prop.kind, 1)
			if prop.hides(prop.position + Vector2(0, -20)) or world.settle(prop.position) != prop.position:
				return _end("FAIL 부서진 %s 가 아직 막거나 가림" % prop.kind, 1)
			if prop.cover and not _through(prop):
				return _end("FAIL 부서진 %s 가 아직 시야를 막음 %.0f, 쪽 %s, 자리 %s" % [prop.kind, _seen(prop), _way, _from], 1)
			hero.position = world.settle(_from)      # 옆으로 비켜났을 수 있어 다시 앞에 세웁니다
			_start("broken")
		"broken":
			if _time < WALK:
				return _way
			if not _past(_list[_now]):
				return _end("FAIL 부순 뒤에도 %s 를 지나가지 못함 %s" % [_list[_now].kind, hero.position], 1)
			_start("rest")
		"rest":
			if world._effects.shards() > 0:
				return _end("FAIL 조각이 사라지지 않음", 1) if _time > 6.0 else Vector2.ZERO
			_now += 1
			if _now < _list.size():
				_line_up()
				return Vector2.ZERO
			var before := Time.get_ticks_usec()
			for i in 1000:
				world.smash(Vector2(1300, 1000), 60.0, Vector2.RIGHT)
			print("맞은 것이 없을 때 한 번에 %.4f ms, 부술 때 가장 오래 걸린 것 %.1f ms" % [(Time.get_ticks_usec() - before) / 1000000.0, _slow])
			world.smash(_list[0].position, 5.0, Vector2.RIGHT)
			world.begin(world.fight)      # 모두 부순 채로 다시 시작합니다
			_alone()
			if world._effects.shards() > 0:
				return _end("FAIL 다시 시작했는데 조각이 남음", 1)
			for prop in _list:
				if prop.broken or not prop.visible or world.settle(prop.position) == prop.position:
					return _end("FAIL 다시 시작했는데 %s 가 돌아오지 않음" % prop.kind, 1)
				_aim(prop)
				if prop.cover and _through(prop):
					return _end("FAIL 다시 시작했는데 %s 가 시야를 막지 않음" % prop.kind, 1)
			_now = 0
			_line_up()
			_part = "again"
		"again":
			if _time < WALK:
				return _way
			if _past(_list[0]):
				return _end("FAIL 다시 시작한 뒤의 %s 를 지나감" % _list[0].kind, 1)
			return _end("OK 물건 %d개" % _list.size(), 0)
	return Vector2.ZERO


## 졸개 없이 물건만 봅니다.
func _alone() -> void:
	for foe: Bandit in world.foes.duplicate():
		world.remove(foe)


## 걸어 들어갈 쪽을 고릅니다: 물건 앞에 설 수 있고, 거기서 물건의 한가운데까지 벽이 없는 쪽.
func _aim(prop: Prop) -> void:
	for i in 16:
		_way = Vector2.from_angle(TAU * i / 16.0)
		_from = prop.position - Rules.screen(_way) * (prop.radius + 45.0)
		_way = (prop.position - _from).normalized()
		if world.settle(_from).distance_to(_from) < 1.0 and world.open_line(_from, prop.position):
			return


func _line_up() -> void:
	_aim(_list[_now])
	world.hero.position = world.settle(_from)
	world.cut_to(_list[_now].position)
	_start("wall")


## 이 대목에서 물건이 있는 한가운데를 밟았는지. 옆으로 돌아 지나간 것은 세지 않습니다.
func _past(prop: Prop) -> bool:
	return _least < prop.radius * 0.5


## 물건의 한쪽에서 건너편으로 볼 수 있는 거리.
func _seen(prop: Prop) -> float:
	var way := Rules.screen(Rules.ground(_way).normalized())
	return world.clear_way(prop.position - way * (prop.radius + 30.0), way, prop.radius * 2.0 + 60.0)


## 물건의 한가운데를 넘어 보이는지. 바로 뒤가 벽인 물건도 있어 더 먼 곳은 보지 않습니다.
func _through(prop: Prop) -> bool:
	return _seen(prop) > prop.radius + 40.0


func _near(at: Vector2) -> float:
	var least := INF
	for prop in _list:
		least = minf(least, Rules.span(prop.position - at) - prop.radius)
	return least


func _shot(id: String) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_shots.path_join(id + ".jpg"), 0.92)
