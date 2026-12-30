class_name Brute
extends Beast
## 숲에서 나온 큰 괴물(Rules.BRUTE, BRUTE_MOVES). 키가 주인공의 두 배입니다. 느리지만 한 방이 아프고, 가죽이 단단해 틈이 났을 때 베어야 합니다.
## 공격은 넷입니다: pound 두 주먹 내려찍기, sweep 팔로 크게 쓸기, heave 바위 뽑아 던지기(멀리 있는 사람), charge 들이받기(바위나 나무에 부딪히면 휘청임).
## 상태: idle 걸으며 고름, warn 벼름, strike 침(charge 는 달리는 동안), rest 친 뒤의 틈, reel 틈이 크게 나 휘청임, roar 체력이 절반이 되어 울부짖음, dead 쓰러짐.
## 그림은 assets/characters/brute/<동작>.png(절반 크기로 그려 두 배로 키움. 서 있는 키가 330px)입니다.

const ZOOM := 2.0
const FOOT := Vector2(128, 218)      # 칸 안에서 발이 놓인 자리
## 동작마다 쓸 장 [처음, 장 수]. swing 은 닿기 바로 앞(SWING 초)에 지나가는 장이라, 닿는 순간에는 다 휘두른 장이 보입니다.
const ACTS := {
	"pound": {"raise": [0, 3], "hit": [3, 1], "hold": [4, 3], "back": [7, 2]},
	"sweep": {"raise": [0, 3], "swing": [3, 1], "hit": [4, 2], "hold": [6, 1], "back": [7, 2]},
	"heave": {"lift": [0, 4], "raise": [4, 2], "hit": [6, 1], "hold": [7, 3], "back": [10, 2]},
	"charge": {"raise": [0, 2], "paw": [2, 4], "run": [6, 8]},
	"reel": {"raise": [0, 2], "loop": [2, 6]},
}
const SWING := 0.06
const PAW := 9.0         # 발로 땅을 긁는 그림의 빠르기(1초에 장)
const REEL := 7.0
const ROAR := 1.1        # 울부짖는 시간
const FALL := 0.12       # 쓰러지는 한 장의 시간. THUD 째 장에서 땅에 엎어집니다
const THUD := 6
const FADE := [2.8, 0.8]      # 쓰러지기 시작해 사라지기 시작하기까지와 사라지는 시간
const WALK_LAP := 150.0  # 걷는 그림의 한 바퀴에 가는 거리
const RUN_LAP := 300.0
const HANDS := 336.0     # 치켜든 바위의 높이
## 이어 치는 공격: 앞의 것 → [가까이 있을 때, 멀리 있을 때].
const CHAIN := {"pound": ["sweep", "charge"], "sweep": ["pound", "charge"], "charge": ["sweep", "charge"], "heave": ["charge", "heave"]}
const WHEEL := 5.5       # 이어 칠 때 홱 돌아서는 빠르기(1초에 라디안)
## 불에 데면 등과 어깨의 이끼에 불이 붙습니다(BodyFire 의 표와 같음). 끝의 값은 옆을 볼 때의 가로 자리(오른쪽을 볼 때)입니다.
const MOSS := [
	[[-0.30, 0.80, 0.075, 0.34, 0.0, -0.24], [0.30, 0.80, 0.080, 0.37, 0.0, 0.08], [0.0, 0.90, 0.070, 0.28, 0.0, -0.10]],
	[[-0.33, 0.76, 0.050, 0.20, 0.0, -0.17], [0.34, 0.77, 0.052, 0.22, 0.0, -0.22], [-0.20, 0.84, 0.036, 0.14, 0.0, -0.27]],
]

var move := ""           # 지금 하는(또는 방금 한) 공격
var target := Vector2.ZERO      # 바위가 떨어질 자리
var angry := false       # 체력이 절반 아래로 내려가 거칠어졌는지
## 다음에 할 공격. 비어 있으면 거리를 보고 고릅니다. 시험은 여기에 적어 한 공격만 시킵니다.
var next := ""
var only := ""
var _shown_first := 0    # 처음에 하나씩 보여 준 공격의 수
var _pause := 0.6
var _walked := 0.0
var _wish := 0.0         # 막는 것이 없으면 들이받으며 갈 거리
var _far := 0.0          # 실제로 갈 거리
var _bump := false       # 그 끝에 부딪힐 것이 있는지
var _ran := 0.0
var _bitten := {}        # 이번에 달리며 이미 받은 사람들
var _linked := false     # 지금 하는 것이 이어 친 둘째 공격인지
var _follow := ""        # 이어서 할 공격
var _rock: Shot          # 던진 바위
var _lap := 0.0
var _dirt := 0.0
var _veil := 1.0         # 주인공이 등 뒤에 가려지면 비쳐 보이는 정도


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = Rules.BRUTE
	hp = rules.hp
	radius = rules.radius
	head = 330.0
	core = 150.0
	solid = true
	add_child(figure)
	figure.zoom = ZOOM
	figure.foot = FOOT
	figure.setup("brute", true)
	_breath = fmod(position.x * 0.011, 1.6)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only=") and Rules.BRUTE_MOVES.has(arg.trim_prefix("--only=")):      # 시험은 찍을 마디도 같은 이름으로 고릅니다(--only=fight)
			only = arg.trim_prefix("--only=")


func tough() -> bool:
	return gap <= 0.0 and afire <= 0.0


func burns() -> Array:
	return MOSS


func soak(damage: float) -> float:
	return damage * float(rules.gap if gap > 0.0 else (rules.hide if tough() else rules.burnt))


## 틈이 없을 때 벤 자리에서는 불티 대신 단단한 부스러기가 튑니다.
func spatter(way: Vector2, count: int, power: float) -> void:
	var at := position + Vector2(0, -core) - way * radius * 0.5
	if gap > 0.0:
		world.sparks(at, way, count + 14, power * 1.4)
	elif tough():
		world.chips(at, 4 + count / 4, 0.5 * power, -way)
		Sound.play("stone_hit", -9.0, 0.12)
	else:
		world.sparks(at, way, count, power)


## 온몸이 크게 번쩍이는 것은 틈이 났을 때뿐입니다. 단단한 가죽을 때리면 조금만 번쩍여, 잘 드는 때와 구별됩니다.
func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	_blink = 0.8 if gap > 0.0 else (0.22 if tough() else 0.45)
	super(damage, way, push, heavy)


func flinch(_way: Vector2, _push: float, _heavy: bool) -> void:
	if not angry and hp < float(rules.hp) * float(rules.half) and state not in ["reel", "strike"]:
		_rage()


func fall(way: Vector2, push: float) -> void:
	super(way, push)
	_drop_rock()
	Sound.play("brute_groan", -2.0, 0.0)
	world.shake(4.0)


func open_up(sec: float, stun: bool, way: Vector2) -> void:
	super(sec, stun, way)
	if stun:
		_drop_rock()


## 울부짖습니다. 이때부터 공격 사이가 짧아지고, 그 소리에 놀란 왕말벌들이 둘레의 숲에서 날아듭니다.
func _rage() -> void:
	angry = true
	locked = false
	enter("roar")
	Sound.play("brute_roar", 0.0, 0.0)
	world.shake(9.0)
	world.party.rouse(rules.swarm)


## 울부짖을 때의 입의 자리.
func mouth() -> Vector2:
	return position + Vector2(facing.x * 134.0, facing.y * 34.0 - 232.0)


func warning() -> bool:
	return alive() and (state == "warn" or _rushes() or _in_air())


## 지금 달려드는 중인지. 그동안에도 남은 앞길이 바닥에 보입니다.
func _rushes() -> bool:
	return state == "strike" and move == "charge"


func ripe() -> float:
	if _rushes():
		return 1.0
	if state == "warn" and move != "heave":
		return clampf(t / _warn(), 0.0, 1.0)
	return clampf(1.0 - left() / (_warn() + _now().fly), 0.0, 1.0)


func left() -> float:
	if _in_air():
		return _rock.left()
	if state != "warn":
		return 0.0
	return maxf(0.0, _warn() - t) + (_now().fly if move == "heave" else 0.0)


func lands(who: Node2D) -> float:
	if move == "charge" and (state == "warn" or _rushes()):
		return left() + Rules.span(who.position - position) / float(_now().speed)
	return left()


## 달려오는 몸은 앞이 먼저 닿습니다.
func nears(who: Node2D) -> float:
	return maxf(0.0, lands(who) - ((float(_now().wide) * 0.5 + 12.0) / float(_now().speed) if move == "charge" else 0.0))


func _now() -> Dictionary:
	return Rules.BRUTE_MOVES[move]


## 벼르는 시간과, 그 가운데 바위를 뽑아 드는 시간. 이어 칠 때는 짧습니다.
func _warn() -> float:
	return _now().warn * (rules.hurry if _linked else 1.0)


func _lift() -> float:
	return _now().lift * (rules.hurry if _linked else 1.0)


## 시험이 무엇에 맞았는지 셀 때의 이름.
func deed() -> String:
	return move


## 던진 바위가 아직 떨어지지 않았는지.
func _in_air() -> bool:
	return is_instance_valid(_rock) and _rock.left() > 0.0


## 주먹이 떨어질 자리.
func _fist() -> Vector2:
	return position + Rules.screen(Rules.ground(facing).normalized()) * float(Rules.BRUTE_MOVES.pound.at)


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if move == "heave" and (_in_air() or (state == "warn" and t >= _lift())):
		out.append({"facing": facing, "shape": "fan", "from": target, "reach": _now().radius, "arc": 360.0})
	elif _rushes():
		out.append({"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": _far - _ran + float(_now().wide) * 0.5, "wide": _now().wide})
	elif state == "warn":
		match move:
			"pound":
				out.append({"facing": facing, "shape": "fan", "from": _fist(), "reach": _now().radius, "arc": 360.0})
			"sweep":
				out.append({"facing": facing, "shape": "fan", "from": position, "reach": _now().reach, "arc": _now().arc})
			"charge":
				out.append({"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": _far + float(_now().wide) * 0.5, "wide": _now().wide})
	return out


func _live(dt: float) -> void:
	match state:
		"idle":
			if awake and prey != null:
				_think(dt)
		"warn":
			_wind_up(dt)
		"strike":
			if move == "charge":
				_run(dt)
			elif t >= _now().strike:
				_rest()
		"rest":
			if _follow != "" and world.party.up(prey):
				_turn_to(prey.position - position, WHEEL * dt)
				if t >= rules.link and world.party.clear_of(self, prey, _comes(_follow, Rules.span(prey.position - position)) * float(rules.hurry)):
					_begin(_follow, true)
			elif t >= _now().rest:
				var span: Array = rules.hot_rest if _wild() else rules.rest
				_pause = randf_range(span[0], span[1])
				_walked = 0.0
				next = ""
				prey = world.party.pick(self)
				enter("idle")
		"reel":
			if gap <= 0.0:
				_pause = 0.3
				next = ""
				enter("idle")
		"roar":
			if t < ROAR - 0.15 and int(t / 0.16) != int((t - dt) / 0.16):
				world.howl(mouth(), facing)
			if t >= ROAR:
				_pause = 0.2
				enter("idle")
		"dead":
			if t >= FALL * THUD and t - dt < FALL * THUD:
				world.quake(position + facing * 60.0, 12.0)
				world.dust(position + facing * 90.0, 18)
				Sound.play("brute_fall", 0.0, 0.0)
			figure.modulate.a = clampf((FADE[0] + FADE[1] - t) / FADE[1], 0.0, 1.0)
			if t > FADE[0] + FADE[1]:
				world.remove(self)
	if state != "dead":
		for prop: Prop in world._near(position):      # 몸이 커서, 사람보다 멀찍이에서 물건에 막힙니다
			if prop.radius > 0.0:
				position = prop.push_out(position, 40.0)
		position = world.settle(position)


# --- 고르기 ---

func _think(dt: float) -> void:
	_pause -= dt
	if next == "":
		next = _pick()
		if next == "heave":      # 바위는 멀리 있는 사람에게 던집니다
			prey = world.party.farthest(position, Rules.BRUTE_MOVES.heave.reach)
	var to := prey.position - position
	var d := Rules.span(to)
	_turn_to(to, rules.turn * dt)
	if _pause <= 0.0 and _fits(next, d) and absf(Rules.ground(facing).angle_to(Rules.ground(to))) < 0.6 and world.party.clear_of(self, prey, _comes(next, d)):
		_begin(next)
		return
	if d > radius + 50.0:
		_walked += dt
		_walk(dt, prey.position, 1.0 if _pause <= 0.0 else 0.6)
	if _walked > rules.patience:      # 걸어서는 닿지 않습니다. 멀리서 할 수 있는 것으로 바꿉니다
		_walked = 0.0
		if only == "":
			next = "heave" if d > 430.0 and randf() < 0.5 else "charge"


func _pick() -> String:
	if only != "":
		return only
	if _shown_first < rules.first.size():
		_shown_first += 1
		return rules.first[_shown_first - 1]
	var d := Rules.span(prey.position - position)
	if d < rules.close:
		return ["pound", "sweep", "pound", "sweep", "charge"].pick_random()
	return ["charge", "heave", "pound", "charge", "heave"].pick_random()


## 그 공격을 지금의 거리에서 시작해도 되는지.
func _fits(id: String, d: float) -> bool:
	match id:
		"pound":
			return d < Rules.BRUTE_MOVES.pound.at + 70.0
		"sweep":
			return d < Rules.BRUTE_MOVES.sweep.reach - 40.0
		"heave":
			return d > Rules.BRUTE_MOVES.heave.near or world.party.people().size() == 1
	return d < Rules.BRUTE_MOVES.charge.far - 60.0


## 지금 id 를 시작하면 d 만큼 떨어진 사람에게 닿기까지 걸리는 시간.
func _comes(id: String, d: float) -> float:
	var one: Dictionary = Rules.BRUTE_MOVES[id]
	return one.warn + (one.fly if id == "heave" else (d / one.speed if id == "charge" else 0.0))


## 울부짖은 뒤이거나, 등에 불이 붙어 날뛰는 중인지. 불은 가죽을 무르게 하는 대신 괴물을 더 사납게 합니다.
func _wild() -> bool:
	return angry or afire > 0.0


## 친 다음. 날뛸 때에는 쉬지 않고 하나를 더 이어 치기도 합니다.
func _rest() -> void:
	_follow = ""
	if _wild() and not _linked and only == "" and randf() < rules.chain:
		prey = world.party.pick(self)
		if prey != null:
			_follow = CHAIN[move][0 if Rules.span(prey.position - position) < rules.close else 1]
	enter("rest")


func _begin(id: String, linked := false) -> void:
	move = id
	_linked = linked
	_follow = ""
	_bitten.clear()
	aim()
	Sound.play("warn", -4.0, 0.1)
	Sound.play("brute_grunt", -9.0, 0.14)
	if id == "charge":
		_measure()


# --- 벼르고 치기 ---

func _wind_up(dt: float) -> void:
	var now := _now()
	var warn := _warn()
	if world.party.up(prey) and t < warn - now.lock:
		_turn_to(prey.position - position, (WHEEL if _linked else float(rules.turn) * 1.5) * dt)
		if move == "heave":
			target = world.settle(prey.position)
	elif not locked:
		locked = true
	if move == "charge":
		_measure()
		_dirt -= dt
		if _dirt <= 0.0:      # 발로 땅을 긁습니다
			_dirt = 0.16
			world.dust(position - facing * 40.0, 5)
	elif move == "heave" and t >= _lift() and t - dt < _lift():
		Sound.play("rock_rip", -6.0)
		world.dust(position + facing * 60.0, 10)
		world.shake(3.0)
	if t < warn:
		return
	enter("strike")
	match move:
		"pound":
			var at := _fist()
			bite({"shape": "fan", "from": at, "facing": facing, "reach": now.radius, "arc": 360.0}, now.damage, now.push, at)
			world.quake(at, 12.0)
			world.chips(at, 12, 1.1)
			world.scars.crack(at, facing, 70.0, false)
			world.smash(at, now.radius, facing)
			Sound.play("chief_land", 1.0)
		"sweep":
			bite({"shape": "fan", "from": position, "facing": facing, "reach": now.reach, "arc": now.arc}, now.damage, now.push, position)
			world.dust(position + facing * 150.0, 16)
			world.shake(5.0)
			Sound.play("chief_sweep", 1.0)
		"heave":
			_throw()
		"charge":
			_ran = 0.0
			Sound.play("flail_sweep", 0.0)
	if move != "charge":
		locked = false


func _throw() -> void:
	var now := _now()
	_rock = Shot.new()
	world.party.send(_rock)
	_rock.fling("rock", position + facing * 40.0, HANDS, null, target, 0.0, now.fly, now.high)
	_rock.landed = func() -> void:
		world.quake(target, 9.0)
		world.chips(target, 16, 1.2)
		world.smash(target, now.radius, facing)
		Sound.play("flail_land", 0.0)
		bite({"shape": "fan", "from": target, "facing": facing, "reach": now.radius, "arc": 360.0}, now.damage, now.push, target)
	Sound.play("flail_throw", -2.0)


func _drop_rock() -> void:
	if is_instance_valid(_rock):
		_rock.cancel()
	_rock = null


## 들이받으며 갈 거리를 잽니다. 가는 길에 바위나 나무가 있으면 거기까지이고, 부딪힙니다(_bump).
## 걸을 수 없는 땅의 가장자리(벼랑 끝, 꽃밭)에서는 부딪히지 않고 발을 끌며 섭니다.
func _measure() -> void:
	var now := _now()
	var way := Rules.screen(Rules.ground(facing).normalized())
	if not locked and world.party.up(prey):
		_wish = clampf(Rules.span(prey.position - position) + float(now.over), 260.0, now.far)
	_far = _wish
	_bump = false
	var d := 40.0
	while d < _wish:
		var at := position + way * d
		_bump = _hard(at, way, 0.0)
		if _bump or not world.open_line(at, at + way * 24.0):
			_far = d
			_bump = _bump or _hard(at, way, 56.0)
			return
		d += 12.0


## at 에 선 큰 몸의 앞에 나무나 바위가 more 안으로 다가와 있는지. 이미 등지고 있는 물건은 치지 않습니다.
func _hard(at: Vector2, way: Vector2, more: float) -> bool:
	return world._near(at).any(func(prop: Prop) -> bool:
		return prop.radius >= 24.0 and not prop.broken and prop.push_out(at + way * more * 0.5, 34.0 + more * 0.5).distance_to(at + way * more * 0.5) > 1.0 and (prop.position - at).dot(way) > 0.0)


func _run(dt: float) -> void:
	var now := _now()
	var way := Rules.screen(Rules.ground(facing).normalized())
	var left_far := _far - _ran
	var pace: float = now.speed * (1.0 if _bump else clampf(left_far / 150.0, 0.25, 1.0))      # 부딪힐 것이 없으면 끝에서 발을 끌며 섭니다
	var go := minf(pace * dt, left_far)
	_ran += go
	position += way * go
	for who in bite({"shape": "lane", "from": position, "facing": facing, "near": 0.0, "far": float(now.wide) * 0.5, "wide": now.wide}, now.damage, now.push, position - way * 60.0, _bitten):      # 바닥에 보이는 앞길의 안에서만 맞습니다
		_bitten[who] = true
	_dirt -= dt
	if _dirt <= 0.0:
		_dirt = 0.05
		world.dust(position - facing * 34.0, 5)
		world.shake(2.0)
	if _ran < _far - 1.0:
		return
	locked = false
	if _bump:
		world.quake(position + facing * 40.0, 15.0)
		world.chips(position + facing * 50.0 + Vector2(0, -60), 18, 1.2, -facing)
		world.smash(position + facing * 60.0, 60.0, facing)
		world.freeze(0.08)
		Sound.play("chief_land", 0.0)
		Sound.play("stone_crack", -2.0)
		open_up(rules.crash, true, -facing)
	else:
		_rest()


# --- 보이기 ---

func _show(moved: float) -> void:
	if _dizzy:
		_dizzy.follow(head * 0.92, gap if state == "reel" else 0.0, get_process_delta_time())
	_pose(moved)
	if state != "dead":
		var off := world.hero.position - position      # 많이 가릴수록 더 비칩니다
		var hides := (1.0 - smoothstep(45.0, 105.0, absf(off.x))) * smoothstep(4.0, 30.0, -off.y) * smoothstep(-280.0, -200.0, off.y)
		_veil = move_toward(_veil, 1.0 - 0.34 * hides, get_process_delta_time() * 4.0)
		figure.modulate.a = _veil


## 한 동작의 부분 part 의 x(0~1)만큼 온 장.
func _shot(id: String, part: String, x: float) -> int:
	var span: Array = ACTS[id][part]
	return span[0] + clampi(int(x * span[1]), 0, span[1] - 1)


func _pose(moved: float) -> void:
	match state:
		"warn":
			if move == "heave":
				figure.show_frame(move, _shot(move, "lift", t / _lift()) if t < _lift() else _shot(move, "raise", fmod(t * 2.5, 1.0)), facing)
			elif move == "charge" and t > 0.24:
				figure.show_frame(move, ACTS.charge.paw[0] + int((t - 0.24) * PAW) % int(ACTS.charge.paw[1]), facing)
			elif ACTS[move].has("swing") and t > _warn() - SWING:
				figure.show_frame(move, _shot(move, "swing", 0.0), facing)
			else:
				figure.show_frame(move, _shot(move, "raise", t / (0.24 if move == "charge" else minf(_warn(), 0.55))), facing)
		"strike":
			if move == "charge":
				_stride(moved / RUN_LAP, -6.0)
				figure.show_frame(move, _shot(move, "run", _lap), facing)
			else:
				figure.show_frame(move, _shot(move, "hit", t / _now().strike), facing)
		"rest":
			if move == "charge":
				figure.show_frame("idle", 0, facing)
			else:
				var x: float = t / float(rules.link if _follow != "" else _now().rest)
				figure.show_frame(move, _shot(move, "hold", x / 0.7) if x < 0.7 else _shot(move, "back", (x - 0.7) / 0.3), facing)
		"reel":
			figure.show_frame("reel", _shot("reel", "raise", t / 0.24) if t < 0.24 else ACTS.reel.loop[0] + int((t - 0.24) * REEL) % int(ACTS.reel.loop[1]), facing)
		"roar":
			figure.show_frame("roar", int(t / ROAR * figure.columns("roar")), facing)
		"dead":
			figure.show_frame("fall", int(t / FALL), facing)
		_:
			_step_or_stand(moved)


## 걸음을 laps 바퀴만큼 옮깁니다. 한 바퀴에 두 번, 발이 땅에 닿을 때마다 쿵 소리가 납니다.
func _stride(laps: float, volume_db: float) -> void:
	var was := _lap
	_lap = fposmod(_lap + laps, 1.0)
	if int(was * 2.0) != int(_lap * 2.0):
		Sound.play("brute_step", volume_db, 0.08)


func _step_or_stand(moved: float) -> void:
	if moved > 0.2:
		_stride(moved / WALK_LAP, -13.0)
		figure.show_frame("walk", int(_lap * maxi(figure.row_frames("walk", facing), 1)), facing)
	else:
		figure.show_frame("idle", int(_breath * BREATH_FPS) % maxi(figure.row_frames("idle", facing), 1), facing)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 82.0, Color(0.03, 0.02, 0.05, 0.40))
