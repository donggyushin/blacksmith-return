class_name Fellow
extends Companion
## 넷의 싸움에서 스스로 싸우는 동료의 공통(world/party.gd). 체력이 있고, 붉은 예고를 보고 비키고, 체력이 다하면 죽지 않고 주저앉습니다.
## 사람마다의 싸움은 fellow_reed.gd(칼), fellow_elf.gd(활), fellow_priest.gd(약병)에 있습니다. 싸우지 않을 때는 발자취를 따라 저마다의 자리에서 흩어져 걷습니다(Party.spot).
## 동행(Companion)의 연출(go, pull, dash, join)과 부름(strike)은 그대로 받습니다. 값은 rules.gd 의 PARTY, REED, ELF, PRIEST 입니다.
## 그림은 assets/characters/<이름>/<동작>.png 입니다. 싸울 때 서 있는 그림(ready)과 달리는 그림(dash)이 없는 사람은 걸어 다닐 때의 것(idle, run)을 씁니다.

## 동작마다 쓸 장 [처음, 장 수].
const ACTS := {
	"slash": {"raise": [0, 3], "hit": [3, 1], "hold": [4, 2], "back": [6, 2]},
	"thrust": {"raise": [0, 3], "hit": [3, 1], "hold": [4, 2], "back": [6, 2]},
	"strike": {"raise": [0, 3], "hit": [3, 1], "hold": [4, 2], "back": [6, 2]},
	"shoot": {"raise": [0, 4], "hit": [4, 1], "hold": [5, 1], "back": [6, 2]},
	"toss": {"raise": [0, 3], "hit": [3, 1], "hold": [4, 2], "back": [6, 2]},
	"hop": {"raise": [0, 1], "loop": [1, 3], "back": [4, 2]},
	"bless": {"raise": [0, 3], "loop": [3, 5]},
	"down": {"raise": [0, 5], "loop": [5, 3]},
}
const READY_FPS := 6.0
const RISE := 0.5         # 일어서는 시간
const ROOM := 48.0        # 주인공과 이보다 가까우면 비켜섭니다
const WIDE := 42.0        # 다른 동료와 이만큼은 떨어집니다
const STILL := [Vector2.ZERO, 0.0]
const STAY := [3.2, 5.2]      # 멀찍이 서는 두 사람이 한자리에 머무는 시간. 지나면 조금 못한 자리라도 옮겨 섭니다

var id := ""
var rules: Dictionary
var hp := 1.0
var radius := 20.0
## 지금 하는 동작. "" 이면 걷거나 서 있습니다. hurt 움찔함, down 주저앉음, rise 일어섬. 나머지는 사람마다의 것입니다.
var mode := ""
var t := 0.0
var safe := 0.0           # 맞지 않는 남은 시간
var air := 0.0            # 뛰어오른 높이. 뛰는 그림이 이미 떠 있어, 그림자를 줄이는 데에만 씁니다
var lift := 0.0           # 일으켜 세워진 정도 0~1
var blessed := false      # 토비가 지금 일으키는 중인지(한 장마다 다시 적음)
var fallen := 0.0         # 주저앉은 뒤의 시간
var slide := Vector2.ZERO
## 연출이 정해 주는 동작과 장(world/unsheathe.gd). "" 이면 스스로 합니다. 그동안에는 걷지도 싸우지도 않습니다.
var staged := ""
var staged_frame := 0
var _flash := 0.0
var _read := {}           # 지금 벼르는 괴물마다: 예고를 읽었는지와, 비키기 시작하기까지 남은 시간
var _refuge := Vector2.INF      # 비켜서 갈 자리
var _refuge_in := 0.0
var _look_in := 0.0
var _move_at := 0.0       # 이때(world.clock)가 지나면 자리를 옮깁니다
var _done := false        # 이번 동작의 할 일(베기, 놓기, 던지기)을 했는지


func setup(world_: Fight, who: String) -> void:
	super(world_, who)
	id = who
	rules = {"reed": Rules.REED, "elf": Rules.ELF, "priest": Rules.PRIEST}[who]
	hp = rules.hp


func place(at: Vector2, face: Vector2) -> void:
	hp = rules.hp
	mode = ""
	staged = ""
	t = 0.0
	safe = 0.0
	air = 0.0
	lift = 0.0
	slide = Vector2.ZERO
	_read.clear()
	_refuge = Vector2.INF
	_flash = 0.0
	figure.flash(0.0)
	super(at, face)


## 서서 싸울 수 있는지. 주저앉은 동안에는 적도 노리지 않습니다.
func standing() -> bool:
	return mode not in ["down", "rise"]


func can_strike() -> bool:
	return standing() and mode != "hurt" and super()


func strike(foe: Bandit) -> void:
	_free()
	super(foe)


## 부름을 받고 칠 수 있는 적인지. 괴물에게는 틈을 냅니다.
func takes(foe: Bandit) -> bool:
	return (foe as Beast).opens() if foe is Beast else super(foe)


## 몸이 큰 적에게서는 그만큼 더 떨어져 섭니다.
func _arm(foe: Bandit) -> float:
	return maxf(super(foe), foe.radius + 46.0)


## 훔쳐 달아나는 고블린의 발을 거는 일은 하지 않습니다.
func _thief() -> Goblin:
	return null


# --- 맞고 주저앉기 ---

## 맞으면 true, 피했으면 false.
func take(damage: float, way: Vector2, push: float) -> bool:
	if not standing() or safe > 0.0 or _blow != "":      # 불려 와 틈을 내는 동안에는 맞지 않습니다
		return false
	hp = maxf(0.0, hp - damage)
	safe = Rules.PARTY.safe
	_flash = 1.0
	slide = way.normalized() * push * Actor.SLIDE_DRAG
	air = 0.0
	Sound.play("hurt", -12.0, 0.15)
	world.shake(3.0)
	_refuge = Vector2.INF
	_post = Vector2.INF
	facing = -way.normalized()
	if hp > 0.0:
		_begin("hurt")
	else:
		_begin("down")
		lift = 0.0
		fallen = 0.0
		Sound.play("fall", -6.0)
		world.dust(position, 8)
		world.party.note(world.party.downs, id)
		world.party.shout(self, id + "down", _lines("down"), 0.0)
	return true


## 일어섭니다. thanks 는 주인공이 일으켜 준 것이라 고맙다고 합니다.
func rise(thanks := false) -> void:
	_begin("rise")
	hp = maxf(hp, float(rules.hp) * Rules.PARTY.back)
	safe = 1.4
	lift = 0.0
	if thanks:
		world.party.shout(self, id + "thanks", _lines("thanks"), 0.0)


## 싸우며 하는 짧은 말의 초안. 사람마다 적습니다.
func _lines(_key: String) -> Array:
	return [""]


func _begin(what: String) -> void:
	mode = what
	t = 0.0
	_done = false
	_speed = 0.0


func _free() -> void:
	mode = ""
	t = 0.0
	air = 0.0
	_speed = 0.0


# --- 매 장 ---

func step(dt: float) -> void:
	if world.halted():      # 크게 맞부딪쳐 화면이 멈춘 동안에는 함께 멈춥니다
		return
	var hero := world.hero
	t += dt
	safe = maxf(0.0, safe - dt)
	_flash = maxf(0.0, _flash - dt * 9.0)
	figure.flash(_flash)
	if slide.length_squared() > 16.0:
		position = world.settle(position + slide * dt)
		slide *= exp(-Actor.SLIDE_DRAG * dt)
	if staged != "":
		_fade_ghosts(dt)
		figure.modulate.a = 1.0
		figure.show_frame(staged, staged_frame, facing)
		queue_redraw()
		return
	if _blow != "" or (mode == "" and (pull != Vector2.INF or goal != Vector2.INF or not _detour.is_empty() or not following)):      # 부름과 연출은 동행의 것 그대로입니다
		super(dt)
		return
	var was := _was_fighting
	_mind_fight(dt, hero)
	if _was_fighting != was and mode == "":
		_arms(_was_fighting)
	_fade_ghosts(dt)
	_watch_out(dt)
	if mode == "":
		var next := _fight(dt) if fights() else _stroll(dt)
		if mode == "":      # 새 동작을 시작하지 않았으면 걷습니다
			if not _advance(dt, next[0], next[1]):
				_stand(dt)
	else:
		_act(dt)
	_elbow(dt)
	_show()


## 싸움이 시작되거나(on) 끝났습니다. 무기를 뽑거나 거두는 사람만 적습니다.
func _arms(_on: bool) -> void:
	pass


## 서 있는 동안 볼 쪽. 싸울 때는 가까운 적을, 아닐 때는 조금 뒤에 주인공 쪽을 봅니다.
func _stand(dt: float) -> void:
	_still += dt
	if fights():
		_face(_nearest_foe(), dt)
	elif _still > 0.5 and hp > 0.0:
		var to := world.hero.position - position
		if to.length() > 20.0:
			facing = facing.slerp(to.normalized(), 1.0 - exp(-7.0 * dt)).normalized() if facing.dot(to) > -0.9 * to.length() else to.normalized()


## 싸우지 않을 때. 저마다의 자리로 걸으며, 다친 몸이 낫습니다. [갈 쪽, 빠르기]를 돌려줍니다.
func _stroll(dt: float) -> Array:
	hp = minf(rules.hp, hp + float(rules.hp) * dt / Rules.PARTY.heal)
	var at := world.party.spot(self)
	var far := Rules.span(at - position)
	if Rules.span(world.hero.position - position) > JUMP:
		position = at
		return STILL
	if far < 12.0:
		_moving = false
	elif far > 44.0:
		_moving = true
	if not _moving or not world.hero.alive():
		return STILL
	return [_toward(at, dt), Rules.HERO.speed * clampf(0.42 + far / 150.0, 0.45, 1.16)]


## at 으로 갈 쪽. 곧게 갈 수 없으면 돌아가는 길을 찾습니다.
func _toward(at: Vector2, dt: float) -> Vector2:
	if position.distance_to(at) < 6.0:
		return Vector2.ZERO
	if world.free_line(position, at):
		_way.clear()
		return (at - position).normalized()
	_path_in -= dt
	if _path_in <= 0.0 or _way.is_empty():
		_path_in = 0.3
		_way = world.way_to(position, at)
	while _way.size() > 1 and position.distance_to(_way[0]) < 14.0:
		_way.remove_at(0)
	return (_way[0] - position).normalized()


## 겹치지 않게 비켜섭니다. 주인공의 걸음을 막지 않게 동료가 비키고, 큰 괴물의 몸 안으로는 들어가지 않습니다.
func _elbow(dt: float) -> void:
	if mode == "down" or air > 0.0:
		return
	var push := Vector2.ZERO
	var off := Rules.ground(position - world.hero.position)
	if off.length() < ROOM and world.hero.alive():
		push += (off.normalized() if off != Vector2.ZERO else Vector2.RIGHT) * minf(ROOM - off.length(), 190.0 * dt)
	for mate in world.party.mates:
		off = Rules.ground(position - mate.position)
		if mate != self and off.length() < WIDE:
			push += (off.normalized() if off != Vector2.ZERO else Vector2.from_angle(float(get_index()))) * minf(WIDE - off.length(), 230.0 * dt)
	for foe in world.foes:
		if foe.solid and foe.alive() and not foe.overhead():
			off = Rules.ground(position - foe.position)
			var need := radius + foe.radius
			if off.length() < need:
				push += (off.normalized() if off != Vector2.ZERO else Vector2.DOWN) * (need - off.length())
	if push != Vector2.ZERO:
		position = world.settle(position + Rules.screen(push))


# --- 예고를 보고 비키기 ---

## 벼르기 시작한 괴물마다 한 번씩, 그 예고를 읽는지와 언제 비키기 시작하는지를 정합니다.
func _watch_out(dt: float) -> void:
	var now := {}
	for foe in world.foes:
		if foe is Beast and foe.alive() and foe.warning():
			var key := foe.get_instance_id()
			now[key] = _read.get(key, {"foe": foe, "yes": randf() < Rules.PARTY.read, "in": randf_range(Rules.PARTY.react[0], Rules.PARTY.react[1])})
			now[key].in -= dt
	_read = now


## 읽은 예고들의 자리.
func _heeded() -> Array:
	var out := []
	for one: Dictionary in _read.values():
		if one.yes and one.in <= 0.0:
			out.append_array((one.foe as Beast).marks())
	return out


func _touched(marks: Array, at: Vector2, more: float) -> bool:
	return marks.any(func(mark: Dictionary) -> bool: return Beast.covers(mark, at, radius * 0.5 + more))


## 읽은 예고의 자리에 서 있으면, 가장 가까운 바깥쪽. 비킬 것이 없으면 ZERO.
func _escape(dt: float) -> Vector2:
	var marks := _heeded()
	if marks.is_empty() or not _touched(marks, position, 10.0):
		_refuge = Vector2.INF
		return Vector2.ZERO
	_refuge_in -= dt
	if _refuge == Vector2.INF or _refuge_in <= 0.0:
		_refuge_in = 0.1
		_refuge = position
		var least := INF
		for i in 16:
			var way := Rules.screen(Vector2.from_angle(TAU * i / 16.0))
			for far: float in [45.0, 80.0, 120.0, 170.0, 230.0]:
				var at := position + way * far
				if not world.free_line(position, at):
					break
				if _touched(marks, at, 16.0):
					continue
				var cost := far
				for foe in world.foes:
					if _counts(foe):
						cost += maxf(0.0, foe.radius + 60.0 - Rules.span(at - foe.position))
				if cost < least:
					least = cost
					_refuge = at
				break
	return (_refuge - position).normalized() if _refuge.distance_to(position) > 3.0 else Vector2.ZERO


# --- 싸우기 ---

## 싸우는 동안 다음에 갈 [쪽, 빠르기]. 비킬 것이 있으면 그것이 먼저이고, 나머지는 사람마다의 _plan 입니다.
func _fight(dt: float) -> Array:
	var out := _escape(dt)
	if out != Vector2.ZERO:
		return [out, float(rules.speed) * 1.14]
	var next := _plan(dt)
	if next[1] > 0.0 and mode == "":      # 붉은 자리로 걸어 들어가지 않고 그 앞에서 기다립니다
		var marks := _heeded()
		if not marks.is_empty() and _touched(marks, position + (next[0] as Vector2) * 30.0, 12.0):
			return STILL
	return next


## 사람마다의 싸움. [갈 쪽, 빠르기]를 돌려주고, 새 동작을 시작하려면 _begin 을 부릅니다.
func _plan(_dt: float) -> Array:
	return STILL


## 시작한 동작을 이어 갑니다.
func _act(_dt: float) -> void:
	match mode:
		"hurt":
			if t >= Rules.PARTY.hurt:
				_free()
		"down":
			fallen = t
		"rise":
			if t >= RISE:
				_free()


## 둘레의 자리 가운데 가장 나은 데로 옮겨 다닙니다(멀찍이 서는 두 사람). 지금 자리가 그만하면 움직이지 않되, 한자리에 오래(STAY) 서 있지는 않습니다.
func _roam(dt: float, pace: float) -> Array:
	_look_in -= dt
	if _look_in <= 0.0 or _post == Vector2.INF:
		_look_in = 0.22
		var marks := _heeded()
		var foes := world.foes.filter(_counts)
		var seen := world.shown().grow_individual(-50.0, -110.0, -50.0, -30.0)
		var bored := world.clock > _move_at
		if bored:
			_move_at = world.clock + randf_range(STAY[0], STAY[1])
		if _post == Vector2.INF or not world.free_line(position, _post):
			_post = position
		var most := _worth(_post, foes, marks, seen) + (-70.0 if bored else 16.0)
		for i in 12:
			var way := Rules.screen(Vector2.from_angle(TAU * i / 12.0))
			for far: float in ([120.0, 190.0] if bored else [70.0, 160.0]):
				var at := position + way * far
				if not world.free_line(position, at):
					break
				var now := _worth(at, foes, marks, seen) - far * 0.05
				if now > most:
					most = now
					_post = at
	if position.distance_to(_post) < 8.0:
		return STILL
	return [(_post - position).normalized(), pace]


## 멀찍이 서는 사람에게 at 이 얼마나 좋은 자리인지: 적에게서 near~far 떨어지고, 주인공에게서 너무 멀지 않고, 화면 안이고, 서로 겹치지 않는 곳.
func _worth(at: Vector2, foes: Array, marks: Array, seen: Rect2) -> float:
	var out := 0.0
	var least := INF
	for foe: Bandit in foes:
		var d := Rules.span(at - foe.position)
		least = minf(least, d)
		out -= maxf(0.0, float(rules.near) - d) * (1.3 if (foe as Beast) != null and (foe as Beast).prey == self else 0.7)
	if least < INF:
		out -= maxf(0.0, least - float(rules.far)) * 0.5
	var off := Rules.span(at - world.hero.position)
	out -= maxf(0.0, 150.0 - off) * 0.9 + maxf(0.0, off - 370.0) * 0.9
	for mate in world.party.mates:
		if mate != self:
			out -= maxf(0.0, 100.0 - Rules.span(at - mate.position)) * 0.8
	if not marks.is_empty() and _touched(marks, at, 14.0):
		out -= 260.0
	if not seen.has_point(at):
		out -= 60.0 + at.distance_to(at.clamp(seen.position, seen.end)) * 0.6
	return out


# --- 보이기 ---

## 한 동작의 부분(part)의 x(0~1)만큼 온 장을 그립니다.
func _shot(motion: String, part: String, x: float) -> void:
	var span: Array = ACTS[motion][part]
	figure.show_frame(motion, span[0] + clampi(int(x * span[1]), 0, span[1] - 1), facing)


## 젖히고(windup) 치고 버티고 거두는 동작의 지금 장. 시간들은 [젖히기, 치는 순간, 버티기, 거두기]입니다.
func _swing(motion: String, spans: Array) -> void:
	var left := t
	for i in 4:
		if left < spans[i] or i == 3:
			_shot(motion, ["raise", "hit", "hold", "back"][i], left / maxf(spans[i], 0.01))
			return
		left -= spans[i]


## 싸울 때 쓰는 그림. 그 사람에게 없으면 걸어 다닐 때의 것입니다.
func _armed(motion: String, plain: String) -> String:
	return motion if fights() and figure.columns(motion) > 0 else plain


func _show() -> void:
	figure.modulate.a = 0.55 if safe > 0.0 and hp > 0.0 and mode != "rise" and fmod(safe, 0.14) > 0.07 else 1.0
	if _blow != "" and _blow != "rush":
		var spans := {"raise": Rules.CALL.windup, "hold": Rules.CALL.hold, "back": Rules.CALL.back}
		var part := "hit" if _blow == "hold" and _blow_t < 0.05 else _blow
		_shot("thrust", part, 0.0 if part == "hit" else _blow_t / float(spans[_blow]))
	elif mode == "down" and t >= 0.5:
		figure.show_frame("down", ACTS.down.loop[0] + int((t - 0.5) * 5.0) % int(ACTS.down.loop[1]), facing)
	elif mode == "down":
		_shot("down", "raise", t / 0.5)
	elif mode == "rise":
		figure.show_frame("rise", int(t / RISE * figure.columns("rise")), facing)
	elif mode == "hurt":
		figure.show_frame("hurt", int(t / Rules.PARTY.hurt * figure.columns("hurt")), facing)
	elif mode != "":
		_show_act()
	elif _speed > 12.0:
		if _armed("dash", "run") == "dash":
			figure.show_frame("dash", int(_lap * maxi(figure.row_frames("dash", facing), 1)), facing)
		else:
			var gait := _gait()
			figure.show_frame(gait[0], int(_lap * maxi(figure.row_frames(gait[0], gait[2]), 1)), gait[2])
	else:
		_lap = 0.0
		var stand := _armed("ready", "idle")
		figure.show_frame(stand, int(world.clock * READY_FPS) % maxi(figure.row_frames(stand, facing), 1), facing)
	queue_redraw()


## 사람마다의 동작을 그립니다.
func _show_act() -> void:
	pass


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 28.0 * clampf(1.0 - air / 200.0, 0.5, 1.0), Color(0.03, 0.02, 0.05, 0.38))
