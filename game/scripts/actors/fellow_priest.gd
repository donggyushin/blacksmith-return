class_name FellowPriest
extends Fellow
## 뒤에서 돕는 토비(Rules.PRIEST). 싸우지 않습니다. 체력이 낮거나 독에 쏘인 사람에게 약병을 던지고, 오래 주저앉아 있는 동료를 가서 일으킵니다.
## 저를 노리는 적이 다가오면 겁먹고 일행 쪽으로 달아납니다(panic). 그동안은 아무도 돕지 못하므로 지켜 줘야 합니다.

const CRIES := {      # 모두 초안
	"toss": ["받으세요!", "약이에요!", "이거 쓰세요!"],
	"panic": ["오, 오지 마세요!", "으아아!", "살려 주세요!"],
	"bless": ["일어나세요, 어서요!"],
	"down": ["저, 저는 여기까지인가 봐요……."],
	"thanks": ["고, 고맙습니다!"],
	"seized": ["으아아! 끌려가요!"],
	"webbed": ["으악, 모, 못 움직이겠어요!"],
}
const HAND := 104.0      # 약병이 손을 떠나는 높이
const CHEST := 70.0
const PANIC := {"start": 3, "fps": 10.0}      # 달아나는 그림(panic)은 놀라는 석 장 뒤부터 되풀이합니다

var _scared := 0.0
var _dash_t := 0.0       # 달아나기 시작한 뒤의 시간
var _whom: Node2D        # 약병을 받을 사람


func place(at: Vector2, face: Vector2) -> void:
	super(at, face)
	_again = rules.first
	_scared = 0.0
	_whom = null


func _lines(key: String) -> Array:
	return CRIES[key]


func _plan(dt: float) -> Array:
	_again -= dt
	_scared -= dt
	if _menaced():
		if _scared <= 0.0:
			_dash_t = 0.0
			world.party.shout(self, "panic", CRIES.panic, 8.0)
		_scared = rules.calm
	if _scared > 0.0:
		_dash_t += dt
		return _run_away(dt)
	var hurt := _to_raise()
	if hurt != null:
		if Rules.span(hurt.position - position) < 66.0:
			facing = (hurt.position - position).normalized() if hurt.position != position else facing
			_whom = hurt
			_begin("bless")
			world.party.shout(self, "bless", CRIES.bless, 6.0)
			return STILL
		return [_toward(hurt.position, dt), rules.speed]
	if _again <= 0.0:
		_whom = _needy()
		if _whom != null:
			facing = (_whom.position - position).normalized() if _whom.position != position else facing
			_begin("toss")
			world.party.shout(self, "toss", CRIES.toss, 4.0)
			return STILL
	return _roam(dt, float(rules.speed) * 0.8)


## 저를 노리는 적이 가까이 다가왔는지.
func _menaced() -> bool:
	return world.foes.any(func(foe: Bandit) -> bool:
		if not _counts(foe) or not foe is Beast or (foe as Beast).prey != self or foe.state in ["lie", "drop", "reel"]:
			return false
		return Rules.span(foe.position - position) - foe.radius < rules.tight)


## 적에게서 멀어지면서, 지켜 줄 사람(주인공과 리드) 쪽으로 달아납니다.
func _run_away(dt: float) -> Array:
	_look_in -= dt
	if _look_in <= 0.0 or _post == Vector2.INF or position.distance_to(_post) < 16.0:
		_look_in = 0.35
		var most := -INF
		var marks := _heeded()
		for i in 16:
			var at := position + Rules.screen(Vector2.from_angle(TAU * i / 16.0)) * 150.0
			if not world.free_line(position, at):
				continue
			var worth := 0.0
			for foe in world.foes:
				if _counts(foe):
					worth -= maxf(0.0, 300.0 - Rules.span(at - foe.position)) * (1.6 if foe is Beast and (foe as Beast).prey == self else 0.6)
			for who in world.party.people():
				if who != self:
					worth -= Rules.span(at - who.position) * (0.35 if who is FellowElf else 0.5)
			if not marks.is_empty() and _touched(marks, at, 14.0):
				worth -= 300.0
			if worth > most:
				most = worth
				_post = at
	if _post == Vector2.INF:
		return STILL
	return [_toward(_post, dt), rules.panic]


## 약이 가장 필요한 사람. 독에 쏘인 사람과 주인공을 조금 먼저 봅니다. 없으면 null.
func _needy() -> Node2D:
	var best: Node2D
	var least := INF
	for who in world.party.people():
		var ill: bool = world.party.ills.has(who)
		var left := world.party.health(who)
		if (left >= rules.below and not ill) or Rules.span(who.position - position) > rules.reach:
			continue
		left -= (0.25 if ill else 0.0) + (0.12 if who == world.hero else 0.0)
		if left < least:
			least = left
			best = who
	return best


## 오래 주저앉아 있는 동료. 주인공이 일으키는 중이면 맡깁니다.
func _to_raise() -> Fellow:
	for mate in world.party.mates:
		if mate.mode == "down" and mate.fallen > rules.patience and world.party.lifting() != mate:
			return mate
	return null


func _act(dt: float) -> void:
	match mode:
		"toss":
			if not _done and t >= rules.windup:
				_done = true
				_throw()
			if t >= float(rules.windup) + rules.back:
				_free()
		"bless":
			var mate := _whom as Fellow
			if mate == null or mate.mode != "down" or _menaced():
				_free()
				return
			mate.blessed = true
			mate.lift += dt / float(rules.bless)
			if mate.lift >= 1.0:
				world.party.note(world.party.raised, id)
				mate.rise()
				world.glow(mate.position)
				Sound.play("potion", -9.0)
				_free()
		_:
			super(dt)


func _throw() -> void:
	if not world.party.up(_whom):
		return
	_again = rules.every
	var whom := _whom
	var shot := Shot.new()
	world.party.send(shot)
	shot.fling("bottle", position + facing * 14.0, HAND, whom, whom.position, CHEST, rules.fly, 90.0)
	shot.landed = func() -> void:
		if world.party.up(whom):
			world.party.mend(whom, rules.heal)
	Sound.play("roll", -12.0, 0.2)


func _show() -> void:
	super()
	if mode == "" and _scared > 0.0 and fights() and _speed > 12.0:
		var count := maxi(figure.row_frames("panic", facing), PANIC.start + 1)
		var shot := int(_dash_t * PANIC.fps)
		figure.show_frame("panic", shot if shot < PANIC.start else PANIC.start + (shot - PANIC.start) % (count - PANIC.start), facing)


func _show_act() -> void:
	if mode == "toss":
		_swing("toss", [rules.windup, 0.05, float(rules.back) * 0.5, float(rules.back) * 0.5])
	elif t < 0.3:
		_shot("bless", "raise", t / 0.3)
	else:
		figure.show_frame("bless", ACTS.bless.loop[int((t - 0.3) * 7.0) % ACTS.bless.loop.size()], facing)
