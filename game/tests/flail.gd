extends "res://tests/chief.gd"
## 철퇴를 든 우두머리와의 싸움 시험.  ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=den_back --fight=2 --flail [--shots=폴더]
## 짐을 부수며 조금 싸우다 쓰러져 다시 하기(짐이 되돌아와야 함) → 네 가지 공격을 모두 읽고 피하며 이기기. 끝까지 가면 FLAIL OK, 어긋나면 FLAIL FAIL.
## 난이도를 잴 때의 인자(--tries, --slip, --lag, --mash, --seed, --why)는 tests/chief.gd 와 같습니다.
##   "--set=hp:1400;slip.hits:3;throw.warn:[0.7,1.0]"   파일을 고치지 않고 Rules.FLAIL 과 FLAIL_MOVES 의 값을 바꿔 재 봅니다.
##   --mix=3        칼과 대검을 바꿔 가며 싸웁니다(--both 와 함께). 세 번 휘두를 때마다 바꿉니다. 0 이면 칼만 씁니다.
##   --film         주인공은 맞지 않고 서 있고, 우두머리의 모습을 --every(초, 기본 0.1)마다 찍습니다. --only=<공격> 과 함께 씁니다.
##   --around       --film 과 함께. 공격마다 주인공이 우두머리의 둘레를 45도씩 돌아, 여덟 방향의 자세와 사슬을 봅니다.
##                  --every 도 주면 공격이 시작될 때부터 끝날 때까지 우두머리의 둘레만 오려 촘촘히 찍습니다(<방향>_<장>_<상태>_<시간>.jpg).
##   --burn         평소처럼 싸우면서, 대검의 불을 푼 때부터 꺼질 때까지를 --every 마다 찍습니다(burn_<장>.jpg).

const ALL := ["throw", "whirl", "ride", "fend"]

var _film := false
var _around := false
var _turns := -1
var _every := 0.1
var _dense := false
var _reads_back := true      # 내던지기의 돌아오는 길을 읽는지. 던질 때와 따로 정합니다
var _hurt_by := {}
var _hooked := false
var _slipped := false
var _smashed := false
var _held := false
var _set := {}
var _spent := {}             # 상태마다 보낸 시간
var _cuts := 0               # 우두머리를 벤 횟수
var _chief_hp := 0.0
var _state := ""
var _tuned: FlailChief
var _released := 0           # 대검의 불을 푼 횟수
var _hero_state := ""
var _mix := -1               # 몇 번 휘두를 때마다 무기를 바꿀지
var _swings := 0
var _swinging := false
var _swaps := 0
var _burn := false
var _burn_left := 0.0
var _burn_shots := 0


func _ready() -> void:
	super()
	for arg in OS.get_cmdline_user_args():
		if arg == "--film":
			_film = true
		elif arg == "--around":
			_around = true
		elif arg == "--burn":
			_burn = true
		elif arg.begins_with("--mix="):
			_mix = int(arg.trim_prefix("--mix="))
		elif arg.begins_with("--every="):
			_every = float(arg.trim_prefix("--every="))
			_dense = true
		elif arg.begins_with("--set="):
			for pair: String in arg.trim_prefix("--set=").split(";"):
				_set[pair.get_slice(":", 0)] = str_to_var(pair.get_slice(":", 1))


func think(dt: float) -> Vector2:
	var hero := world.hero
	var chief := world.chief() as FlailChief
	if chief != null and not _set.is_empty() and chief != _tuned:
		_tuned = chief
		chief.rules = chief.rules.duplicate(true)
		chief.moves = chief.moves.duplicate(true)
		for id: String in _set:
			if "." in id:
				var table: Dictionary = chief.moves if chief.moves.has(id.get_slice(".", 0)) else chief.rules
				table[id.get_slice(".", 0)][id.get_slice(".", 1)] = _set[id]
			else:
				chief.rules[id] = _set[id]
		chief.hp = chief.rules.hp
	_tap -= dt
	_done += dt
	if hero.hp < _last_hp:
		_hits += 1
		if chief != null:
			var by := chief.move + ("(돌아옴)" if chief.state == "yank" else "")
			_hurt_by[by] = _hurt_by.get(by, 0) + 1
			if _why:
				print("  맞음 -%d: %s %s t=%.2f 읽음=%s/%s 거리=%d 거셈=%s" % [_last_hp - hero.hp, chief.move, chief.state, chief.t, _reads, _reads_back, Rules.span(hero.position - chief.position), chief.wild])
	_last_hp = hero.hp
	if hero.state == "release" and _hero_state != "release":
		_released += 1
	_hero_state = hero.state
	if chief != null and world.fighting:
		if _was != Vector2.INF and chief.position.distance_to(_was) < 200.0:
			_walked += Rules.span(chief.position - _was)
		_fought += dt
		_was = chief.position
		_spent[chief.state] = _spent.get(chief.state, 0.0) + dt
		if _why and chief.state != _state:
			print("%6.2f %s %s 거리=%d 체력=%d/%d" % [world.clock, chief.state, chief.move if chief.state != "idle" else "(%s)" % chief._next, Rules.span(hero.position - chief.position), hero.hp, chief.hp])
		_state = chief.state
		if chief.hp < _chief_hp:
			_cuts += 1
		_chief_hp = chief.hp
		_hooked = _hooked or (chief.move == "ride" and chief._cast_at < 0.0)
		_slipped = _slipped or chief.state == "slip"
		_smashed = _smashed or world.props.any(func(p: Prop) -> bool: return p.broken)
		_held = _held or chief.state == "hold"
	else:
		_was = Vector2.INF
	if world.clock > MOST * maxi(_tries, 1):
		return _end("FAIL %s 에서 멈춤 %s" % [_part, hero.position], 1)
	if _film:
		return _shoot_film(dt, chief)
	_burn_left -= dt
	if _burn and _shots != "" and _burn_left <= 0.0 and world.deaths > 0 and (hero.state == "release" or hero.ablaze > 0.0):
		_burn_left = _every
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("burn_%03d.jpg" % _burn_shots), 0.92)
		_burn_shots += 1
	_look_at(chief)
	if _mix >= 0 and world.fighting:
		_mix_up()
	if _tries > 0:
		return _measure(chief)
	match _part:
		"wake":
			if chief == null or world.foes.size() != 1 or world.unarmed() or hero.figure.who != "hero_great":
				return _end("FAIL 우두머리가 혼자 서 있지 않거나 대검을 들지 않음", 1)
			if world.fighting:
				_part = "fall"
				_done = 0.0
				return Vector2.ZERO
			return (chief.position - hero.position).normalized() if not world.cinema.busy else Vector2.ZERO
		"fall":
			# 조금 싸우다 짐을 부수고 쓰러집니다. 우두머리 앞에서, 채워진 체력과 되돌아온 짐으로 다시 해야 합니다
			if hero.alive() and _done < 5.0:
				return _play(chief)
			if hero.alive() and world.deaths == 0:
				world.smash(Vector2(1180, 930), 30.0, Vector2.DOWN)
				if not world.props.any(func(p: Prop) -> bool: return p.broken):
					return _end("FAIL 짐이 부서지지 않음", 1)
				hero.safe = 0.0
				hero.take(999.0, Vector2.DOWN)
				return Vector2.ZERO
			if world.deaths > 0 and hero.alive():
				chief = world.chief() as FlailChief
				if world.fight != 2 or chief == null or chief.hp != Rules.FLAIL.hp or chief.wild:
					return _end("FAIL 다시 할 때 우두머리가 처음 모습이 아님", 1)
				if world.props.any(func(p: Prop) -> bool: return p.broken):
					return _end("FAIL 다시 할 때 부서진 짐이 되돌아오지 않음", 1)
				if not is_equal_approx(hero.heat, Rules.HEAT.start) or hero.ablaze > 0.0:
					return _end("FAIL 다시 할 때 대검의 열이 처음과 다름 %.2f" % hero.heat, 1)
				if hero.hp != Rules.HERO.hp or world.unarmed() or hero.position.distance_to(Fight._point(world._data.fights[2].retry)) > 60.0:
					return _end("FAIL 다시 할 때 주인공이 처음 모습이 아님 %s" % hero.position, 1)
				_part = "win"
				_done = 0.0
				_hits = 0
				_last_hp = hero.hp
				_released = 0
				_began = world.clock
				_seen.clear()
		"win":
			if world.deaths > 1:
				return _end("FAIL 읽고 피하는 봇이 쓰러짐. 우두머리 체력 %d" % chief.hp, 1)
			if chief.state == "kneel":
				print("쓴 공격: ", _seen.keys(), " 박힌 쇠공으로 날아듦=", _hooked, " 사슬로 빠져나감=", _slipped, " 짐을 부숨=", _smashed)
				for id: String in ALL:
					if not _seen.has(id):
						return _end("FAIL 한 번도 쓰지 않은 공격: " + id, 1)
				if not _slipped or not _held or not chief.wild:
					return _end("FAIL 쇠공이 박히지 않았거나, 사슬로 빠져나가지 않았거나, 거세지지 않음", 1)
				if _released == 0:
					return _end("FAIL 싸우는 동안 대검이 한 번도 다 달아오르지 않음", 1)
				print("싸운 시간 %.1f초, 맞은 횟수 %d %s, 남은 체력 %d, 회복약 %d, 불을 푼 횟수 %d" % [world.clock - _began, _hits, _hurt_by, hero.hp, hero.bag.count("potion"), _released])
				_part = "after"
				_done = 0.0
				return Vector2.ZERO
			return _play(chief)
		"after":
			_shot("after_%02d" % int(_done * 4.0))
			if _done > 3.0:
				if world.fighting or not hero.alive() or world.lockup.beat != "mercy" or world.guest.position.distance_to(hero.position) > 150.0:
					return _end("FAIL 이긴 뒤에도 싸움이 남거나, 가두는 장면이 시작되지 않거나, 리드가 곁에 오지 않음 %s" % world.lockup.beat, 1)
				return _end("OK", 0)
	return Vector2.ZERO


## 읽고 파고드는 사람의 움직임. 게임과 같은 값(Rules)과 같은 조작(press)만 씁니다.
func _play(chief: Chief) -> Vector2:
	var foe := chief as FlailChief
	var hero := world.hero
	if hero.hp < 45.0:
		hero.use_quick(0)
	var to := foe.position - hero.position
	var d := Rules.span(to)
	var along := Rules.ground(foe.facing).normalized()
	var away := -to.normalized()
	if foe.move != "":
		_seen[foe.move] = true
	if foe.moves_done != _read:
		_read = foe.moves_done
		_reads = not _mash and randf() >= _slip
		_reads_back = not _mash and randf() >= _slip
		# 이미 비켜 있는 쪽으로, 가운데에 서 있으면 공터의 가운데에 가까운 쪽으로 비킵니다
		var lean := along.cross(Rules.ground(hero.position - foe.position))
		if absf(lean) < 20.0:
			lean = along.cross(Rules.ground(world.map_size * 0.5 - hero.position))
		_side = 1.0 if lean >= 0.0 else -1.0
	var beside := Rules.screen(along.orthogonal()) * -_side      # orthogonal 은 cross 가 음수인 쪽입니다
	if hero.can_release() and d < Rules.HEAT.reach and foe.can_be_hit():      # 다 달아오르면 터지는 불이 닿는 자리에서 풉니다
		hero.press("skill_1")
	var left := foe.left()
	var off := absf(along.cross(Rules.ground(hero.position - foe.position)))      # 던지는 줄에서 벗어난 거리
	match foe.state:
		"warn":
			if not _reads or foe.t < _lag:
				return _cut(foe, to, d)
			var now: Dictionary = foe.moves[foe.move]
			match foe.move:
				"throw":
					# 방향을 굳힐 무렵부터 옆으로 나옵니다. 그 전에는 다가갑니다
					if left < now.lock + 0.12:
						if left < 0.1 and off < now.wide * 0.5 + 12.0:
							_roll()
						return beside
					return _near(to, d)
				"whirl":
					# 품으로 파고듭니다. 걸어서 닿지 않으면 구릅니다
					var inside: float = now.inner - 34.0
					if d <= inside:
						return _cut(foe, to, d, left > 0.5)
					if d - inside > left * Rules.HERO.speed:
						if d - inside > left * Rules.HERO.speed + 170.0:      # 품까지 닿지 못하면 바깥으로 나갑니다
							if left < 0.2 and d < now.reach + 45.0:
								_roll()
							return away if d < now.reach + 60.0 else Vector2.ZERO
						if left < 0.36:
							_roll()
					return to.normalized()
				"ride":
					# 떨어질 자리의 동그라미 밖으로 나갑니다
					var out := hero.position - foe.target
					if foe.locked or foe.t >= foe._cast_at:
						if Rules.span(out) < now.radius + 34.0:
							if left < 0.22:
								_roll()
							return out.normalized() if Rules.span(out) > 4.0 else beside
						return Vector2.ZERO
					return Vector2.ZERO if d < 260.0 else to.normalized()
				"fend":
					# 쓸리는 순간에 맞춰 품 쪽으로 굴러 따라붙습니다
					if left < 0.05:
						_roll()
						return to.normalized()
					return Vector2.ZERO if d > 60.0 else to.normalized() * 0.01
		"strike":
			if _reads:
				match foe.move:
					"throw":
						return beside if off < 90.0 else _near(to, d)
					"whirl":
						return _cut(foe, to, d) if d < foe.moves.whirl.inner else (to.normalized() if d < 260.0 else Vector2.ZERO)
					"fend":
						if d < 300.0 and foe.t < 0.1:
							_roll()
						return to.normalized()
					"ride":
						return Vector2.ZERO
		"hold", "yank":
			# 박힌 동안이 틈입니다. 돌아올 줄에서 비켜서서 다가갑니다
			if _reads_back:
				var ahead := along.dot(Rules.ground(hero.position - foe.position))
				if off < foe.moves.throw.wide * 0.5 + 24.0 and ahead > 30.0:
					if foe.state == "hold" and left < 0.12 or foe.state == "yank":
						_roll()
					return beside
				if d > 150.0 and ahead > 60.0:      # 줄과 나란히 다가갑니다
					return Rules.screen((-along * 1.0 - along.orthogonal() * _side * (0.25 if off < 110.0 else -0.35)).normalized())
			return _cut(foe, to, d)
		"slip":
			return to.normalized()
	return _cut(foe, to, d)


## 무기를 바꿔 가며 싸웁니다. 바꾼 뒤에 칠 수 있는 때는 사람과 똑같이 Hero 가 정합니다.
func _mix_up() -> void:
	var hero := world.hero
	var struck := hero.state == "attack" and hero._struck
	if struck and not _swinging:
		_swings += 1
	_swinging = struck
	if (hero.held == "great") if _mix == 0 else (_swings >= _mix):
		if hero._swap_left <= 0.0:
			_swaps += 1
		_swings = 0
		hero.press("swap")


## 닿으면 베고, 멀면 다가갑니다. swing 이 false 면 다가가기만 합니다.
func _cut(foe: FlailChief, to: Vector2, d: float, swing := true) -> Vector2:
	if not foe.can_be_hit():
		return to.normalized() if d > 140.0 else Vector2.ZERO
	if d < 150.0 + foe.radius:
		if swing and _tap <= 0.0:
			_tap = 0.12
			world.hero.press("attack")
		return to.normalized() * 0.01
	return to.normalized()


func _near(to: Vector2, d: float) -> Vector2:
	return to.normalized() if d > 150.0 else Vector2.ZERO


func _roll() -> void:
	if _tap <= 0.0:
		_tap = 0.3
		world.hero.press("roll")


## 한 공격을 되풀이하는 모습을 고르게 찍습니다.
func _shoot_film(dt: float, chief: FlailChief) -> Vector2:
	if chief == null or world.cinema.busy:
		return Vector2.ZERO
	world.hero.safe = 9.0
	world.hero.figure.modulate.a = 1.0
	if not world.fighting:
		return (chief.position - world.hero.position).normalized()
	if _around:      # 공격마다 주인공을 우두머리의 둘레로 45도씩 옮겨 여덟 방향을 모두 봅니다
		if chief.moves_done != _turns and chief.state == "warn" and chief.t < 0.05:
			_turns = chief.moves_done
			chief.position = _stage()
			world.hero.position = chief.position + Rules.screen(Vector2.from_angle(TAU * _turns / 8.0)) * 230.0
		if _dense:
			if chief.moves_done == _turns:
				_snip(dt, chief, _turns % 8)
			return Vector2.ZERO
		for part: Array in [["warn", 0.3], ["warn", 0.75], ["strike", 0.1], ["hold", 0.3], ["yank", 0.12], ["rest", 0.3]]:
			if chief.state == part[0] and chief.t >= part[1]:
				_shot("%d_%d_%s_%d" % [_turns % 8, ["warn", "strike", "hold", "yank", "rest"].find(part[0]), part[0], int(part[1] * 100.0)])
		return Vector2.ZERO
	if chief.only == "kneel":      # 여덟 방향으로 무릎을 꿇습니다
		if chief.state != "kneel" or chief.t > 1.6:
			_turns += 1
			chief.position = _stage()
			world.hero.position = chief.position + Rules.screen(Vector2.from_angle(TAU * _turns / 8.0)) * 230.0
			chief.facing = (world.hero.position - chief.position).normalized()
			chief.enter("kneel")
	_snip(dt, chief, _turns % 8)
	return Vector2.ZERO


## 우두머리의 둘레만 오려 --every 마다 찍습니다.
func _snip(dt: float, chief: FlailChief, way: int) -> void:
	_next_shot -= dt
	if _next_shot > 0.0 or _shots == "":
		return
	_next_shot = _every
	_n += 1
	var seen := chief.get_global_transform_with_canvas().origin
	var image := get_viewport().get_texture().get_image()
	image.get_region(Rect2i(Vector2i(seen) - Vector2i(300, 340), Vector2i(600, 500))).save_jpg(
		_shots.path_join("%d_%04d_%s_%03d.jpg" % [way, _n, chief.state, roundi(chief.t * 100.0)]), 0.9)


## 둘레가 가장 트인 자리. 짐과 벽에 가리지 않고 찍습니다.
func _stage() -> Vector2:
	var best := world.map_size * 0.5
	var most := 0.0
	for x in range(400, int(world.map_size.x) - 400, 40):
		for y in range(400, int(world.map_size.y) - 300, 40):
			var room := 500.0
			for i in 12:
				room = minf(room, world.throw_way(Vector2(x, y), Vector2.from_angle(TAU * i / 12.0), 500.0))
			if room > most:
				most = room
				best = Vector2(x, y)
	return best


func _shot(id: String) -> void:
	if _shots != "":
		super(id)


func _look_at(chief: Chief) -> void:
	if _shots == "" or chief == null:
		return
	var foe := chief as FlailChief
	var mood := "wild" if foe.wild else "calm"
	match foe.state:
		"warn":
			if foe.ripe() > 0.75:
				_shot("%s_%s_1warn" % [mood, foe.move])
		"strike":
			if foe.t > 0.12:
				_shot("%s_%s_2strike" % [mood, foe.move])
		"hold":
			if foe.t > 0.3:
				_shot("%s_%s_3hold" % [mood, foe.move])
		"yank":
			if foe.t > 0.12:
				_shot("%s_%s_4yank" % [mood, foe.move])
		"rest":
			if foe.t > 0.3:
				_shot("%s_%s_5rest" % [mood, foe.move])
		"slip":
			if foe.t > 0.3:
				_shot("slip")
		"kneel":
			if foe.t > 0.8:
				_shot("kneel")
		"idle":
			if world.fighting:
				_shot("prowl_%d" % int(world.clock * 2.0))


func _end(text: String, code: int) -> Vector2:
	print("FLAIL " + text)
	if text.begins_with("MEASURE"):
		var parts: Array[String] = []
		for id: String in _spent:
			parts.append("%s %d%%" % [id, roundi(_spent[id] / maxf(_fought, 1.0) * 100.0)])
		print("  맞은 것: %s, 1분에 벤 횟수 %d%s, 보낸 시간 %s" % [_hurt_by, roundi(_cuts / maxf(_fought, 1.0) * 60.0),
			", 무기를 바꾼 횟수 %d" % _swaps if _mix >= 0 else "", ", ".join(parts)])
	get_tree().quit(code)
	return Vector2.ZERO
