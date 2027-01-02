class_name Fellow
extends Companion
## 넷의 싸움에서 스스로 싸우는 동료의 공통(world/party.gd). 체력이 있고, 붉은 예고를 보고 비키고, 체력이 다하면 죽지 않고 주저앉습니다.
## 리드와 에일라는 공격을 여러 단으로 이어 치고(_chain. 단의 표는 rules.gd 의 REED, ELF), 걸어서 비키기에 늦었으면 닿기 직전에 하던 것을 끊고 몸을 던져 피한 뒤(_evade) 바로 되받아칩니다.
## 사람마다의 싸움은 fellow_reed.gd(칼), fellow_elf.gd(활), fellow_priest.gd(약병)에 있습니다. 싸우지 않을 때는 발자취를 따라 저마다의 자리에서 흩어져 걷습니다(Party.spot).
## 동행(Companion)의 연출(go, pull, dash, join)과 부름(strike)은 그대로 받습니다. 값은 rules.gd 의 PARTY, REED, ELF, PRIEST 입니다.
## 그림은 assets/characters/<이름>/<동작>.png 입니다. 싸울 때 서 있는 그림(ready)과 달리는 그림(dash)이 없는 사람은 걸어 다닐 때의 것(idle, run)을 씁니다.

const CUT := {"raise": [0, 1, 2], "hit": [3], "hold": [4, 5], "back": [6, 7]}
const LOOSE := {"raise": [0, 1, 2, 3], "hit": [4], "hold": [5], "back": [6, 7]}
const SLIP := {"raise": [0], "loop": [1, 2, 3], "back": [4, 5], "rise": [6, 7]}      # 박차고, 떠서 비켜나고, 낮게 내려앉아 미끄러지고, 되받아칠 것이 없으면 일어섭니다
## 동작마다 쓸 장. hit 이 맞는(놓는) 순간입니다. 세 번 이어 찌르는 flurry 는 찌를 때마다의 장을 hit0, hit1, hit2 에 적습니다.
const ACTS := {
	"slash": CUT, "slash2": CUT, "lunge": CUT, "thrust": CUT, "strike": CUT, "strike2": CUT, "strike3": CUT, "toss": CUT,
	"flurry": {"raise": [0, 1], "hit0": [2, 3], "hit1": [4, 5], "hit2": [2, 3], "hold": [5], "back": [6, 7]},
	"shoot": LOOSE, "shoot2": LOOSE,
	"volley": {"raise": [0, 1, 2, 3, 4], "hit": [5], "hold": [6, 7], "back": [8, 9]},
	"dodge": SLIP, "dodge_sheathed": SLIP,
	"flip": {"raise": [0], "loop": [1, 2, 3, 4, 5, 6, 7], "back": [8, 9]},
	"hop": {"raise": [0], "loop": [1, 2, 3], "back": [4, 5]},
	"bless": {"raise": [0, 1, 2], "loop": [3, 4, 5, 6, 7]},
	"down": {"raise": [0, 1, 2, 3, 4], "loop": [5, 6, 7]},
}
const READY_FPS := 6.0
const RISE := 0.5         # 일어서는 시간
const ROOM := 48.0        # 주인공과 이보다 가까우면 비켜섭니다
const WIDE := 42.0        # 다른 동료와 이만큼은 떨어집니다
const STILL := [Vector2.ZERO, 0.0]
const STUCK := ["hurt", "down", "rise", "evade", "back", "hop", "dragged", "webbed"]      # 이 동안에는 몸을 던져 피하지 못합니다
const SETTLE := 0.14      # 내려앉은 자세에서 일어서는 시간
const LYING := 78.0       # 끌려가는 몸의 한가운데까지, 물린 발목에서 잰 거리
const STAY := [3.2, 5.2]      # 멀찍이 서는 두 사람이 한자리에 머무는 시간. 지나면 조금 못한 자리라도 옮겨 섭니다

var id := ""
var rules: Dictionary
var hp := 1.0
var radius := 20.0
var _iced := false        # 묶인 것(webbed)이 거미줄이 아니라 얼음인지
## 지금 하는 동작. "" 이면 걷거나 서 있습니다. hurt 움찔함, down 주저앉음, rise 일어섬, chain 이어 치는 중, evade 몸을 던져 피함, back 다 이은 뒤 한 걸음 물러남, settle 그 뒤에 일어섬, dragged 늑대에게 끌려감, webbed 거미줄에 묶임. 나머지는 사람마다의 것입니다.
var mode := ""
var t := 0.0
## 나를 물고 끌고 가는 늑대(mode 가 dragged 인 동안). 없으면 null.
var captor: Wolf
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
var _done := false        # 이번 동작의 할 일(놓기, 던지기)을 했는지
var _mark: Bandit         # 맡은(겨누는) 적
var _again := 1.0         # 다시 치기까지
var _stage := 0           # 이어 치는 몇째 단인지
var _hits := 0            # 이번 단에서 친 횟수
var _closing := false     # 더 잇지 않고 거두는 중인지
var _menace: Beast        # 지금 몸을 던져 피하는(막 피한) 공격의 주인
var _evade_in := 0.0      # 다시 몸을 던져 피할 수 있을 때까지
var _lying := Vector2.ZERO      # 끌려가는 동안 몸이 누운 자리. 늑대의 뒤에 그려지도록 position 은 조금 위에 둡니다
var _heart := Node2D.new()      # 그동안 안개를 걷는 자리


func setup(world_: Fight, who: String) -> void:
	super(world_, who)
	id = who
	rules = {"reed": Rules.REED, "elf": Rules.ELF, "priest": Rules.PRIEST}[who]
	hp = rules.hp
	add_child(_heart)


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
	_mark = null
	_menace = null
	if captor != null:      # 끌려가던 도중에 싸움을 처음부터 다시 합니다
		_part_mist(0.0)
	captor = null
	_evade_in = 0.0
	_flash = 0.0
	figure.flash(0.0)
	figure.position = Vector2.ZERO
	super(at, face)


## 싸울 때 쓰는 그림들. 먼저 쓰일 것부터 적으면, 맵이 열린 뒤 하나씩 뒤에서 읽어 두어 처음 뜰 때 멈칫하지 않습니다(party.gd).
func motions() -> Array:
	return ["ready", "dash"] + _rows().map(func(row: Dictionary) -> String: return row.motion) + ([_slip()] if rules.has("evade") else []) + ["hurt", "down", "rise"]


## 서서 싸울 수 있는지. 주저앉은 동안에는 적도 노리지 않습니다.
func standing() -> bool:
	return mode not in ["down", "rise"]


func can_strike() -> bool:
	return standing() and mode not in ["hurt", "dragged", "webbed"] and super()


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
	if not standing() or safe > 0.0 or _blow != "" or mode == "dragged" or (mode == "evade" and t < rules.evade.safe):      # 불려 와 틈을 내는 동안과 몸을 던져 피하는 동안에는 맞지 않습니다
		return false
	hp = maxf(0.0, hp - damage * (float(Rules.ILLS.web.bare) if mode == "webbed" and not _iced else 1.0))      # 묶여 있으면 막지도 비키지도 못합니다. 얼음은 몸을 덮고 있어 그만큼만 다칩니다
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
		_collapse()
	return true


func _collapse() -> void:
	_begin("down")
	lift = 0.0
	fallen = 0.0
	Sound.play("fall", -6.0)
	world.dust(position, 8)
	world.party.note(world.party.downs, id)
	world.party.shout(self, id + "down", _lines("down"), 0.0)


# --- 늑대에게 끌려가기(wolf.gd) ---

## by 가 물고 끌고 갑니다. 그 늑대가 한 대 맞으면 놓여납니다. 끌고 갈 수 없으면 false.
func seize(by: Wolf) -> bool:
	if not standing() or _blow != "" or mode == "dragged":
		return false
	captor = by
	slide = Vector2.ZERO
	air = 0.0
	_begin("dragged")
	hauled(by.jaws(), by.position - position)
	_part_mist(Rules.WOLF.murk)
	world.party.note(world.party.dragged, id)
	world.party.shout(self, id + "seized", _lines("seized"), 0.0)
	return true


## 이빨이 jaws 에 있는 늑대(captor)에게 way 쪽으로 끌려갑니다. 몸은 물린 발목에 매달려 그 반대쪽으로 눕습니다.
func hauled(jaws: Vector2, way: Vector2) -> void:
	facing = -way.normalized() if way != Vector2.ZERO else facing
	_lying = world.settle(jaws + Vector2(0, 14) + Rules.screen(Rules.ground(facing).normalized()) * LYING, true)
	position = Vector2(_lying.x, minf(_lying.y, captor.position.y - 1.0))      # 늑대가 사람 위에 그려져야 문 것으로 보입니다
	_heart.position = _lying - position


## 물린 채 조금씩 다칩니다.
func bleed(damage: float) -> void:
	hp = maxf(0.0, hp - damage)
	_flash = 0.7
	world.party.note(world.party.suffered, id, damage)
	Sound.play("hurt", -16.0, 0.15)
	if hp <= 0.0:
		give_in()


## 끌려가는 동안에는 둘레의 안개가 바짝 다가와, 몸부림치는 자리만 작게 보입니다. 0 이면 걷힌 자리를 도로 사람에게 둡니다.
func _part_mist(radius: float) -> void:
	if world.mist != null:
		world.mist.lamp(_heart, radius)
		world.mist.lamp(self, Mist.NEAR if radius <= 0.0 else 0.0)


## 누워 있던 자리에 도로 섭니다.
func _loosen() -> void:
	captor = null
	position = world.settle(_lying, true)
	figure.position = Vector2.ZERO
	_part_mist(0.0)


## 놓여났습니다.
func let_go() -> void:
	_loosen()
	if mode == "dragged":
		safe = 1.2
		_free()
		world.party.shout(self, id + "freed", _lines("thanks"), 0.0)


## 아무도 구해 주지 않아 끝내 주저앉습니다.
func give_in() -> void:
	_loosen()
	hp = 0.0
	_collapse()


## 거미줄(web)에 묶였거나 꽁꽁 얼어붙었습니다(chill. Party.sicken). 스스로 풀리기(Rules.ILLS)까지 걷지도 치지도 피하지도 못합니다.
func wrap(what := "web") -> void:
	slide = Vector2.ZERO
	air = 0.0
	_iced = what == "chill"
	_begin("webbed")
	world.party.shout(self, id + "webbed", _lines("iced" if _iced else "webbed"), 0.0)


func unwrap() -> void:
	figure.position = Vector2.ZERO
	if mode == "webbed":
		safe = maxf(safe, 0.5)
		_free()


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
		if mode in ["chain", "evade", "back", "settle"]:      # 연출이 시작되면 하던 공격은 거기서 그칩니다
			_free()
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
	_evade(dt)
	if mode == "":
		var next := _fight(dt) if fights() else _stroll(dt)
		if mode == "":      # 새 동작을 시작하지 않았으면 걷습니다
			if not _advance(dt, next[0], next[1]):
				_stand(dt)
	else:
		_act(dt)
	_elbow(dt)
	_show()


## 바닥의 거미줄을 밟으면 느려집니다.
func _advance(dt: float, way: Vector2, wish: float) -> bool:
	return super(dt, way, wish * world.party.webs.drag(position))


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
	if far < 12.0 or _jammed(at, far):
		_moving = false
	elif far > 44.0:
		_moving = true
	if not _moving or not world.hero.alive():
		return STILL
	return [_toward(at, dt), Rules.HERO.speed * clampf(0.42 + far / 150.0, 0.45, 1.16)]


## 맵의 끝에서, 갈 자리에 이미 다른 동료가 서 있는지. 끝의 한 줄에서는 서로 비켜설 데가 없어, 그대로 두면 밀고 밀리며 제자리에서 달립니다.
func _jammed(at: Vector2, far: float) -> bool:
	return far < WIDE * 1.5 and not world.land().grow(-WIDE * 2.0).has_point(at) and world.party.mates.any(func(mate: Fellow) -> bool: return mate != self and Rules.span(mate.position - at) < WIDE)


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


## at 까지 곰을 돌아서 가려면 지금 걸을 자리. 곰의 몸이 사이에 없으면 at 그대로입니다. 곧장 가면 곰의 바로 맞은편에서는 몸에 막혀 제자리에서 달립니다. 가까운 쪽이 바위에 막혀 있으면 먼 쪽으로 돕니다.
func _round_bear(at: Vector2) -> Vector2:
	var it := world.romp.bear() if world.romp.on() else null
	if it == null:
		return at
	var need := radius + it.radius + 14.0
	var from := Rules.ground(position - it.position)
	var to := Rules.ground(at - it.position)
	var turn := wrapf(to.angle() - from.angle(), -PI, PI)
	if absf(turn) < 0.5 or Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, to).length() >= need:
		return at
	var r := clampf(from.length(), need + 14.0, need + 70.0)
	for side: float in [signf(turn), -signf(turn)]:
		var whole := absf(turn) if side == signf(turn) else TAU - absf(turn)
		var last := position
		var open_ := true
		for i in int(whole / 0.5):
			var next := it.position + Rules.screen(Vector2.from_angle(from.angle() + side * 0.5 * (i + 1)) * r)
			open_ = open_ and world.free_line(last, next)
			last = next
		if open_:
			return it.position + Rules.screen(Vector2.from_angle(from.angle() + side * minf(whole, 0.6)) * r)
	return at


## 겹치지 않게 비켜섭니다. 주인공의 걸음을 막지 않게 동료가 비키고, 큰 괴물의 몸 안으로는 들어가지 않습니다.
func _elbow(dt: float) -> void:
	if mode in ["down", "dragged", "webbed", "brace", "dive"] or air > 0.0:      # 짐으로 막고 선 토비도 밀리지 않습니다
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
		if foe.solid and foe.alive() and not foe.overhead() and not (mode == "rush" and foe is Bear):      # 하품을 막으러 가는 토비는 곰의 배 밑으로 빠져나갑니다
			off = Rules.ground(position - foe.position)
			var need := radius + foe.radius
			if off.length() < need:
				push += (off.normalized() if off != Vector2.ZERO else Vector2.DOWN) * (need - off.length())
	if push != Vector2.ZERO:
		position = world.settle(position + Rules.screen(push))


# --- 예고를 보고 비키기 ---

## 벼르기 시작한 괴물마다 한 번씩, 그 예고를 읽는지와 언제 비키기 시작하는지, 몸을 던져 피한다면 닿기 몇 초 전인지(late), 걸어 나갈 시간이 있어도 그때까지 버틸지(nerve)를 정합니다.
func _watch_out(dt: float) -> void:
	var now := {}
	for foe in world.foes:
		if foe is Beast and foe.alive() and foe.warning():
			var key := foe.get_instance_id()
			now[key] = _read.get(key, {"foe": foe, "yes": randf() < float(rules.get("read", Rules.PARTY.read)) * (foe as Beast).sly(), "in": randf_range(Rules.PARTY.react[0], Rules.PARTY.react[1]),
					"late": randf_range(Rules.PARTY.late[0], Rules.PARTY.late[1]), "nerve": rules.has("evade") and randf() < Rules.PARTY.nerve})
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


## 지금 선 자리에, 읽은 공격이 닿기까지 남은 시간. 없으면 INF.
func _risk() -> float:
	var least := INF
	for one: Dictionary in _read.values():
		if one.yes and one.in <= 0.0 and _touched((one.foe as Beast).marks(), position, 6.0):
			least = minf(least, (one.foe as Beast).nears(self))
	return least


## 걸어 나가지 않고, 마지막 순간에 몸을 던질 셈으로 버티는 중인지.
func _braves() -> bool:
	return _read.values().all(func(one: Dictionary) -> bool:
		if not one.yes or one.in > 0.0 or not _touched((one.foe as Beast).marks(), position, 10.0):
			return true
		return one.nerve and _evade_in <= maxf(0.0, (one.foe as Beast).nears(self) - one.late))


## 읽은 예고의 자리에 서 있으면, 가장 가까운 바깥쪽. 비킬 것이 없으면 ZERO.
func _escape(dt: float) -> Vector2:
	var marks := _heeded()
	if marks.is_empty() or not _touched(marks, position, 10.0) or _braves():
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


## 곰이 하품하는 동안. 몸을 던져서는 피할 수 없으므로 숨을 데로 갑니다(Romp.haven). 바위나 짐의 뒤에서는 그칠 때까지 그대로 기다리고, 곰의 옆구리 너머에 있으면 줄이 굳은 뒤부터 하던 대로 싸웁니다.
func _weather(dt: float) -> Array:
	_refuge = Vector2.INF
	var it := world.romp.bear()
	if it.sweeps(position, 26.0, false):
		var at: Vector2 = world.romp.haven(self)[0]
		if at != Vector2.INF and position.distance_to(at) > (8.0 if _speed > 12.0 else 20.0):      # 그늘의 가장자리에서 멈추면 숨에 조금씩 밀려 나오므로 안쪽까지 갑니다
			return [_toward(_round_bear(at), dt), float(rules.speed) * 1.14]
		return STILL
	if rules.has("evade") and not it.locked and it.state == "warn":      # 곰이 아직 돌고 있으면 달려들지 않습니다
		return STILL
	var next := _plan(dt)
	return STILL if next[1] > 0.0 and it.sweeps(position + (next[0] as Vector2) * 34.0, 26.0, false) else next


# --- 몸을 던져 피하기 ---

## 읽은 공격이 곧 닿는데 아직 그 자리에 있으면, 하던 것을 끊고 몸을 던져 빠져나갑니다. 표에 evade 가 있는 사람만입니다.
func _evade(dt: float) -> void:
	_evade_in -= dt
	if _evade_in > 0.0 or safe > 0.4 or not rules.has("evade") or mode in STUCK or not fights() or world.romp.gusty():      # 막 맞은 다음에는 어차피 잠깐 맞지 않습니다
		return
	for one: Dictionary in _read.values():
		var foe: Beast = one.foe
		if one.yes and one.in <= 0.0 and _touched(foe.marks(), position, 4.0) and foe.nears(self) <= one.late:
			_menace = foe
			_evade_in = rules.evade.every
			if foe.position != position:      # 적을 보는 채로 비켜섭니다
				facing = (foe.position - position).normalized()
			_leap("evade", _way_clear())
			return


## to 로 몸을 던집니다. what 은 evade(피함)나 back(한 걸음 물러남)입니다.
func _leap(what: String, to: Vector2) -> void:
	_from = position
	_to = to
	_post = Vector2.INF
	_refuge = Vector2.INF
	_begin(what)
	world.dust(position, 5)
	Sound.play("roll", -10.0 if what == "evade" else -15.0, 0.12)


## 몸을 던져 닿을 자리. 읽은 예고들의 바깥 가운데 가장 가까운 곳이고, 바깥이 없으면 그나마 나은 데입니다. 가는 길은 적의 몸 한가운데를 지나지 않습니다.
func _way_clear() -> Vector2:
	var marks := _heeded()
	var best := position
	var least := INF
	for i in 16:
		var way := Rules.screen(Vector2.from_angle(TAU * i / 16.0))
		for x: float in [0.0, 0.5, 1.0]:
			var far := lerpf(rules.evade.far[0], rules.evade.far[1], x)
			var at := position + way * far
			if not world.free_line(position, at):
				break
			var cost := far + maxf(0.0, 90.0 - Rules.span(at - world.hero.position)) * 1.2
			if _touched(marks, at, 10.0):
				cost += 500.0
			for foe in world.foes:
				if not _counts(foe) or foe.overhead():
					continue
				cost += maxf(0.0, foe.radius + 46.0 - Rules.span(at - foe.position)) * 3.0
				if foe.solid and Rules.span(Geometry2D.get_closest_point_to_segment(foe.position, position, at) - foe.position) < foe.radius * 0.8:
					cost += 160.0
				if _behind(foe, at):
					cost += 60.0
			if cost < least:
				least = cost
				best = at
	return best


## at 이 아주 큰 적의 뒤라, 거기 선 사람이 그 몸에 가려지는지.
static func _behind(foe: Bandit, at: Vector2) -> bool:
	var off := foe.position - at
	return foe.head > GIANT and off.y > 0.0 and off.y < foe.head * 0.8 and absf(off.x) < foe.radius * 1.4


## 피한 다음에 할 일. 사람마다 적습니다.
func _answer() -> void:
	pass


func _glide(dt: float) -> void:
	var x := clampf(t / _leap_time(), 0.0, 1.0)
	var up := minf(x / float(rules.evade.lands), 1.0)
	position = world.settle(_from.lerp(_to, x * (2.0 - x)))
	air = float(rules.evade.high) * 4.0 * up * (1.0 - up)
	if mode == "evade":
		_leave_ghost(dt)
	if x < 1.0:
		return
	var fled := mode == "evade"
	_free()
	if not fled:
		_menace = null
	elif fights():
		_answer()
	if mode == "" and ACTS[_slip()].has("rise"):
		_begin("settle")


func _leap_time() -> float:
	return float(rules.evade.time) * (1.0 if mode == "evade" else 0.85)


# --- 이어 치기 ---

## 이어 칠 단들(rules.gd 의 표).
func _rows() -> Array:
	return []


func _row() -> Dictionary:
	return _rows()[_stage]


## stage 째 단을 칩니다. gone 은 앞의 자세에서 그대로 이어져, 이미 지난 것으로 치는 시간입니다.
func _chain(stage: int, gone := 0.0) -> void:
	_stage = stage
	_hits = 0
	_closing = false
	_begin("chain")
	t = gone


## 한 장만큼 이어 칩니다. 겨누고 내딛는 것은 _drive, 맞는 순간은 _land, 다음 단을 고르는 것은 _follow_up, 다 치고 난 뒤는 _rest_up 이고 모두 사람마다 적습니다.
func _carry_on(dt: float) -> void:
	var row := _row()
	var times: int = row.get("times", 1)
	_drive(dt, row)
	if mode != "chain":      # 칠 것이 없어 그만두었습니다
		return
	while _hits < times and t >= float(row.raise) + float(row.land) * _hits:
		_hits += 1
		_land(row)
	var over := float(row.raise) + float(row.land) * times + float(row.hold)
	if t >= over and not _closing:
		var next := _follow_up() if fights() and not world.romp.hushed() and not (world.romp.gusty() and world.romp.bear().sweeps(position, 26.0, false)) else -1
		if next >= 0:
			_chain(next)
			return
		_closing = true
		if _hits > 0 and _step_back():
			return
	if t >= over + float(row.back):
		_rest_up()


## 더 칠 것이 없어 도중에 거둡니다. 아직 치지 않았으면 바로 풉니다.
func _fold() -> void:
	if _hits == 0:
		_rest_up()
		return
	var row := _row()
	t = float(row.raise) + float(row.land) * int(row.get("times", 1)) + float(row.hold)
	_hits = 99
	_closing = true


func _drive(_dt: float, _now: Dictionary) -> void:
	pass


func _land(_now: Dictionary) -> void:
	pass


## 다음에 칠 단. 그치려면 -1.
func _follow_up() -> int:
	return -1


## 다 이은 뒤, 거두는 대신 바로 한 걸음 물러섰으면 true. 물러서는 사람만 적습니다.
func _step_back() -> bool:
	return false


func _rest_up() -> void:
	_free()


## 다음 단을 치는 동안 읽은 공격이 닿을지. 몸을 던져 피할 수 있으면 때린 다음에 피해도 됩니다.
func _pressed(row: Dictionary) -> bool:
	var time := float(row.raise) + float(row.land) * int(row.get("times", 1))
	return _risk() < (time + float(Rules.PARTY.late[1]) + 0.04 if _evade_in <= time else time + float(row.hold) + 0.55)


## 이미 사라진 적도 물어보므로 foe 의 갈래를 적지 않습니다.
func _good(foe) -> bool:
	return is_instance_valid(foe) and _counts(foe) and (foe.counts() or foe.can_be_hit())      # 엎어져 별을 보는 구경꾼 고블린은 잊습니다


# --- 싸우기 ---

## 싸우는 동안 다음에 갈 [쪽, 빠르기]. 비킬 것이 있으면 그것이 먼저이고, 나머지는 사람마다의 _plan 입니다.
func _fight(dt: float) -> Array:
	if world.romp.gusty():
		return _weather(dt)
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
func _act(dt: float) -> void:
	match mode:
		"hurt":
			if t >= Rules.PARTY.hurt:
				_free()
		"down":
			fallen = t
		"rise":
			if t >= RISE:
				_free()
		"chain":
			_carry_on(dt)
		"evade", "back":
			_glide(dt)
		"settle":
			if t >= SETTLE:
				_free()
			elif _menace != null and is_instance_valid(_menace) and fights():      # 내려앉은 순간에는 아직 위험했더라도, 일어서는 동안 때를 봐서 되받아칩니다
				_answer()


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
		if _behind(foe, at):
			out -= 80.0
	if least < INF:
		out -= maxf(0.0, least - float(rules.far)) * 0.5
	var off := Rules.span(at - world.hero.position)
	out -= maxf(0.0, 150.0 - off) * 0.9 + maxf(0.0, off - (float(Rules.WOLF.huddle) if world.party.pack.about else 370.0)) * 0.9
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
	var frames: Array = ACTS[motion][part]
	figure.show_frame(motion, frames[clampi(int(x * frames.size()), 0, frames.size() - 1)], facing)


## 이어 치는 단의 지금 장.
func _show_chain() -> void:
	var row := _row()
	var times: int = row.get("times", 1)
	var x := t
	if x < row.raise:
		_shot(row.motion, "raise", x / row.raise)
		return
	x -= row.raise
	if x < row.land * times:
		var i := int(x / row.land)
		_shot(row.motion, "hit" if times == 1 else "hit%d" % i, x / row.land - i)
		return
	x -= row.land * times
	if x < row.hold:
		_shot(row.motion, "hold", x / row.hold)
	else:
		_shot(row.motion, "back", (x - row.hold) / row.back)


## 몸을 던져 피하는 그림의 이름. 사람마다 적습니다.
func _slip() -> String:
	return "dodge"


func _show_leap() -> void:
	var x := clampf(t / _leap_time(), 0.0, 1.0)
	var lands: float = rules.evade.lands
	if mode == "settle":
		_shot(_slip(), "rise", t / SETTLE)
	elif x < 0.1:
		_shot(_slip(), "raise", 0.0)
	elif x < lands:
		_shot(_slip(), "loop", (x - 0.1) / (lands - 0.1))
	else:
		_shot(_slip(), "back", (x - lands) / (1.0 - lands))


## 불려 와서 칠 때의 그림.
func _summoned() -> String:
	return "thrust"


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
	figure.modulate.a = 0.55 if safe > 0.0 and hp > 0.0 and mode not in ["rise", "webbed", "dragged"] and fmod(safe, 0.14) > 0.07 else 1.0
	if _blow != "" and _blow != "rush":
		var spans := {"raise": Rules.CALL.windup, "hold": Rules.CALL.hold, "back": Rules.CALL.back}
		var part := "hit" if _blow == "hold" and _blow_t < 0.05 else _blow
		_shot(_summoned(), part, 0.0 if part == "hit" else _blow_t / float(spans[_blow]))
	elif mode == "down" and t >= 0.5:
		figure.show_frame("down", ACTS.down.loop[int((t - 0.5) * 5.0) % ACTS.down.loop.size()], facing)
	elif mode == "down":
		_shot("down", "raise", t / 0.5)
	elif mode == "rise":
		figure.show_frame("rise", int(t / RISE * figure.columns("rise")), facing)
	elif mode == "hurt":
		figure.show_frame("hurt", int(t / Rules.PARTY.hurt * figure.columns("hurt")), facing)
	elif mode == "dragged":      # 줄은 발이 향하는 쪽, 곧 늑대가 있는 쪽입니다. 물린 발목을 늑대의 이빨에 놓아, 이빨이 움직이는 대로 홱홱 끌려갑니다
		figure.show_frame("dragged", int(t * 10.0) % maxi(figure.columns("dragged"), 1), -facing)
		if captor != null:
			figure.position = (captor.jaws() - Wolf.ankle(figure.shown[1]) + figure.foot - position).round()
	elif mode == "webbed" and _iced:      # 얼어붙은 사람은 하던 자세 그대로 굳어 있습니다
		figure.position.x = world.party.webs.shiver(self) * 0.5
	elif mode == "webbed":      # 묶이면 누구든 화면 쪽을 봅니다
		figure.show_frame("webbed", int(t * Webs.WRITHE) % maxi(figure.columns("webbed"), 1), Vector2.DOWN)
		figure.position.x = world.party.webs.shiver(self)
	elif mode == "chain":
		_show_chain()
	elif mode in ["evade", "back", "settle"]:
		_show_leap()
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
	if mode == "dragged":      # 누운 몸을 따라 긴 그림자
		var along := Rules.screen(Rules.ground(facing).normalized()) * 34.0
		for part: float in [-1.0, 0.0, 1.0]:
			draw_set_transform(_lying - position + along * part, 0.0, Vector2(1.0, 0.46))
			draw_circle(Vector2.ZERO, 26.0, Color(0.03, 0.02, 0.05, 0.20))
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 28.0 * clampf(1.0 - air / 200.0, 0.5, 1.0), Color(0.03, 0.02, 0.05, 0.38))
