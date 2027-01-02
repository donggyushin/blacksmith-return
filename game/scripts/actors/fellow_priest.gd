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
	"iced": ["모, 몸이…… 얼었습니다……!"],
	"excuse": ["시, 실례합니다……! 장작 좀 넣겠습니다!", "자, 잠시만요. 지나가겠습니다……!", "조, 조금만 비켜 주십시오……!"],      # 불을 쬐는 갑옷들 사이로 장작을 넣을 때
	"spill": ["아앗, 장작이!"],      # 장작을 안고 가다 달아날 때
	"brace": ["안 밀립니다!", "……조금만 밀립니다!"],      # 짐을 돌리고 버틸 때(다섯째 날의 대본)
}
const HAND := 104.0      # 약병이 손을 떠나는 높이
const CHEST := 70.0
const PANIC := {"start": 3, "fps": 10.0}      # 달아나는 그림(panic)은 놀라는 석 장 뒤부터 되풀이합니다

var _scared := 0.0
var _dash_t := 0.0       # 달아나기 시작한 뒤의 시간
var _whom: Node2D        # 약병을 받을 사람
var _pile := {}          # 불을 지키는 싸움에서 장작을 가지러 갈 더미(Hearth.wood 의 하나). 없으면 {}
var _laden := false      # 장작을 안고 있는지
var _bundle: Sprite2D    # 안은 장작의 그림
var _against := Vector2.UP      # 짐을 돌릴 쪽(바닥의 방향). 바람이나 하품이 오는 쪽입니다
var _arrived := false       # 꿀단지를 들고 불려 와, 주인공의 곁에 닿았는지
var _leapt := Vector2.ZERO      # 몸을 던진 쪽(화면의 방향)


func place(at: Vector2, face: Vector2) -> void:
	super(at, face)
	_again = rules.first
	_scared = 0.0
	_whom = null
	_pile = {}
	_arrived = false
	_carry(false)


func _lines(key: String) -> Array:
	return CRIES[key]


func motions() -> Array:
	return super() + ["toss", "bless", "panic"] + (["shield", "jar", "jar_run", "flop"] if world._data.has("bear") else [])      # 짐으로 막고 꿀단지를 드는 그림은 눈보라와 곰이 있는 맵에서만 씁니다


# --- 짐으로 막기(world/party.gd 의 brace) ---

## 부름을 받고 주인공의 앞으로 달려가, against(화면의 방향. 바람이 오는 쪽)로 짐을 돌리고 버팁니다. 갈 수 없으면 false.
func come_brace(against: Vector2) -> bool:
	if not can_brace():
		return false
	if against != Vector2.ZERO:
		_against = Rules.ground(against).normalized()
	_carry(false)
	_scared = 0.0
	_way.clear()
	_begin("rush")
	return true


func can_brace() -> bool:
	return standing() and staged == "" and _blow == "" and not mode in ["hurt", "dragged", "webbed", "rush", "brace", "dive"]


## 달려가는 사이에 바람이 오는 쪽이 바뀌었습니다.
func turn_pack(against: Vector2) -> void:
	if against != Vector2.ZERO:
		_against = Rules.ground(against).normalized()


## 바람이 그쳐 짐을 거둡니다.
func drop_pack() -> void:
	if mode in ["rush", "brace"]:
		_free()


## 지금 짐을 돌리고 버티는 중인지. 연출이 같은 자세(shield)로 세워 둔 동안도 그렇습니다.
func bracing() -> bool:
	return mode == "brace" if staged == "" else staged == "shield"


## 막아설 자리: 주인공의 바람 쪽. 바위나 벽이 있으면 그 앞이고, 하품하는 곰의 몸 안으로는 들어가지 않습니다.
func _guard() -> Vector2:
	var at := world.hero.position + Rules.screen(_against) * float(Rules.BRACE.ahead)
	if world.romp.gusty():
		var it := world.romp.bear()
		var off := Rules.ground(at - it.position)
		if off.length() < it.radius + 34.0:
			at = it.position + Rules.screen(-_against) * (it.radius + 34.0)
	return world.settle(at)


func _rush(dt: float) -> void:
	var to := _guard()
	if position.distance_to(to) >= 12.0 and t < Rules.BRACE.give_up:
		_advance(dt, _toward(to, dt), Rules.BRACE.speed)
		return
	_begin("brace")
	facing = -Rules.screen(_against).normalized()      # 바람을 등지므로, 등의 짐이 바람 쪽입니다
	world.shake(2.0)
	world.splash(position, Vector2.UP, 14, 0.6, SnowArt.BURST)
	Sound.play("snow_hit_big", -13.0, 0.1)
	if not world.gale.breathing():      # 이야기의 눈보라에서는 blizzard_pass.gd 가 대본의 차례대로 시킵니다
		world.party.shout(self, "brace", CRIES.brace, 2.0)


# --- 꿀단지로 곰을 꾀기(world/romp.gd) ---

## 부름을 받고 꿀단지를 든 채 주인공의 등 뒤로 달려갑니다. 갈 수 없으면 false.
func come_lure() -> bool:
	if not standing() or staged != "" or _blow != "" or mode in ["hurt", "dragged", "webbed", "rush", "brace", "lure", "dive"]:
		return false
	_carry(false)
	_scared = 0.0
	_way.clear()
	_arrived = false
	_begin("lure")
	return true


## 불려 와서 주인공의 곁에 닿았는지.
func beside() -> bool:
	return mode == "lure" and _arrived


## 곰에게서 보아 주인공의 등 뒤로 가고, 닿은 뒤에는 주인공이 걷는 대로 그 뒤를 지킵니다. 바로 뒤가 바위이면 옆에 섭니다.
func _lure(dt: float) -> void:
	var it := world.romp.bear()
	var hero := world.hero
	if it == null:
		_free()
		return
	var back := Rules.ground(hero.position - it.position).normalized()
	var at := Vector2.INF
	for turn: float in [0.0, 1.0, -1.0, 1.8, -1.8]:
		var spot := hero.position + Rules.screen(back.rotated(turn)) * float(Rules.ROMP.beside)
		if world.settle(spot).distance_to(spot) < 4.0 and (at == Vector2.INF or Rules.span(spot - position) < Rules.span(at - position) - 50.0):
			at = spot
	if at == Vector2.INF:
		at = hero.position
	_arrived = _arrived or Rules.span(hero.position - position) < float(Rules.ROMP.near)
	if position.distance_to(at) > (10.0 if _speed > 12.0 else 26.0):
		_advance(dt, _toward(_round_bear(at), dt), float(Rules.ROMP.speed) * (0.8 if _arrived else 1.0))
		return
	_speed = 0.0
	facing = (it.position - position).normalized()


## 곰이 달려들 줄이 굳었습니다. way(화면의 방향) 쪽으로 벌러덩 몸을 던집니다. 일어설 때까지 맞지 않습니다.
func spring(way: Vector2) -> void:
	_leapt = way
	_arrived = false
	_begin("dive")
	facing = -way.normalized()      # 그림은 보는 쪽의 반대로 넘어갑니다
	world.dust(position, 6)
	Sound.play("roll", -6.0, 0.1)


func take(damage: float, way: Vector2, push: float) -> bool:
	return false if mode == "dive" else super(damage, way, push)


## 옆으로 날아가 짐을 깔고 누웠다가 일어섭니다.
func _dive(dt: float) -> void:
	var now: Dictionary = Rules.ROMP
	if t - dt < float(now.fly):
		var x := clampf(t / float(now.fly), 0.0, 1.0)
		position = world.settle(position + _leapt * float(now.dive) * 2.0 * (1.0 - x) / float(now.fly) * dt)
		if t >= float(now.fly):
			world.splash(position, _leapt, 16, 0.7, SnowArt.BURST)
			Sound.play("snow_hit_big", -10.0, 0.1)
	elif t >= float(now.fly) + float(now.lie) + float(now.up):
		_free()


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
		if _laden:
			_carry(false)
			world.dust(position, 6)
			Sound.play("fall", -10.0)
			world.party.shout(self, "spill", CRIES.spill, 9.0)
		_pile = {}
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
	if world.hearth != null and world.hearth.on():
		return _errand(dt)
	return _roam(dt, float(rules.speed) * 0.8)


## 불 당번. 구석의 장작 더미에서 한 아름 안고 와 화로에 넣습니다(world/hearth.gd). 적이 붙으면 떨어뜨리고 달아나므로, 지켜 줘야 불이 이어집니다.
func _errand(dt: float) -> Array:
	var hearth := world.hearth
	if _laden:
		var stove := hearth.stoke_spot(position)
		if position.distance_to(stove) < 16.0:
			facing = (hearth.at - position).normalized()
			_begin("stoke")
			if hearth.guests() > 0:
				world.party.shout(self, "excuse", CRIES.excuse, 7.0)
			return STILL
		return [_toward(stove, dt), float(rules.speed) * float(rules.laden)]
	if _pile.is_empty() or _pile.left == 0:
		_pile = hearth.pile(position)
		if _pile.is_empty():      # 태울 것이 다 떨어졌으면 불가를 지킵니다
			var by := hearth.stoke_spot(position)
			return [_toward(by, dt), float(rules.speed) * 0.8] if position.distance_to(by) > 16.0 else STILL
	if position.distance_to(_pile.by) < 16.0:
		facing = (_pile.at - position).normalized()
		_begin("gather")
		return STILL
	return [_toward(_pile.by, dt), rules.speed]


func _carry(on: bool) -> void:
	_laden = on
	if _bundle == null:
		if not on:
			return
		_bundle = Sprite2D.new()
		_bundle.texture = load("res://assets/props/firewood.png")
		_bundle.scale = Vector2.ONE * 0.56
		add_child(_bundle)
	_bundle.visible = on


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
		"rush":
			_rush(dt)
		"brace":
			_done = _done or world.gale.beat == "out"
			if (t >= Rules.BRACE.time and not world.romp.gusty()) or (_done and world.gale.beat in ["rest", "in"]):      # 눈보라의 날숨을 견뎌 냈으면 바로 짐을 거두고 함께 뜁니다
				_free()
		"lure":
			_lure(dt)
		"dive":
			_dive(dt)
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
		"gather", "stoke":
			if world.hearth == null or not world.hearth.on() or _menaced():
				_free()
				return
			if t < float(rules[mode]):
				return
			if mode == "gather":
				_carry(true)
				if not _pile.is_empty():
					world.hearth.pick(_pile)
				_pile = {}
				Sound.play("roll", -13.0, 0.2)
			else:
				_carry(false)
				world.hearth.log_on()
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
	if _laden:      # 두 팔에 안은 장작. 뒤를 보고 있으면 몸에 가립니다
		_bundle.position = Vector2(facing.x * 18.0, -78.0 + facing.y * 5.0)
		_bundle.show_behind_parent = facing.y < -0.3
		_bundle.modulate = figure.modulate


func _show_act() -> void:
	if mode == "rush":
		figure.show_frame("run", int(_lap * maxi(figure.row_frames("run", facing), 1)), facing)
	elif mode == "brace":      # 두 팔을 벌리는 두 장 뒤로는 버티는 장을 되풀이합니다
		figure.show_frame("shield", int(t / 0.07) if t < 0.14 else 2 + int(t * 9.0) % 10, facing)
	elif mode == "lure" and _speed > 12.0:      # 꿀단지를 안고 달립니다. 등을 보이는 쪽은 단지가 몸에 가려, 그냥 달리는 그림을 씁니다
		var act := "jar_run" if figure.row_frames("jar_run", facing) > 0 else "run"
		figure.show_frame(act, int(_lap * maxi(figure.row_frames(act, facing), 1)), facing)
	elif mode == "lure":      # 꿀단지를 안고 겁먹은 채 곰을 봅니다. 등을 돌린 그림은 없습니다
		if figure.row_frames("jar", facing) > 1:
			figure.show_frame("jar", 1, facing)
		else:
			figure.show_frame("idle", 0, facing)
		figure.position.x = sin(t * 46.0) * 1.5
	elif mode == "dive":
		var now: Dictionary = Rules.ROMP
		var up := t - float(now.fly) - float(now.lie)
		if t < float(now.fly):
			figure.show_frame("flop", mini(int(t / float(now.fly) * 4.0), 3), facing)
		elif up < 0.0:
			figure.show_frame("flop", 5 + int(t * 9.0) % 3, facing)
		else:
			figure.show_frame("rise", mini(3 + int(up / float(now.up) * 3.0), 5), facing)
	elif mode == "toss":
		_swing("toss", [rules.windup, 0.05, float(rules.back) * 0.5, float(rules.back) * 0.5])
	elif mode in ["gather", "stoke"]:      # 허리를 굽혀 줍거나 넣습니다
		_shot("bless", "raise", sin(minf(t / float(rules[mode]), 1.0) * PI))
	elif t < 0.3:
		_shot("bless", "raise", t / 0.3)
	else:
		figure.show_frame("bless", ACTS.bless.loop[int((t - 0.3) * 7.0) % ACTS.bless.loop.size()], facing)
