class_name Hero
extends Actor
## 주인공. 이동, 이어지는 기본 공격, 구르기, 회복약, 불의 대검의 열과 불(Rules.HEAT).

signal died

const LAP := 215.0      # 달리기 한 바퀴(두 걸음)에 가는 거리. 짧으면 종종걸음, 길면 미끄러져 보입니다
const WALK_LAP := 52.0  # 천천히 걷는 그림(walk.png)의 한 바퀴. 발이 디딘 만큼은 45 이고, 종종걸음이 되지 않게 조금 늘렸습니다
const BREATH := 6.0     # 서 있을 때 1초에 넘기는 장
const GLINT := 0.6       # 무기를 바꿀 때 번쩍이는 세기. 맞았을 때(1)보다 옅어야 다친 것으로 보이지 않습니다
const HUG := [0, 11, 7, 8, 10, 12, 12, 8]      # 꾸러미를 안고 서 있을 때 쓸 장(방향의 줄마다. 두 발이 모인 장)
const HUG_LAP := 118.0      # 안고 걷는 그림(carry.png)의 한 바퀴에 가는 거리와, 그 빠르기(달릴 때의 몫)
const HUG_PACE := 0.68
const WEAPONS := {"sword": [Rules.SWORD, "hero"], "great": [Rules.GREATSWORD, "hero_great"]}      # 무기마다의 공격표와 그림
const HEAVY := {"great": ["roll", "down"]}      # 달리기와 공격 말고도 미리 읽어 둘 동작(_rehearse). 처음 쓰는 순간에 읽으면 그 한 장이 30ms 를 넘는 것만 적습니다

var blows := Rules.SWORD    # 든 무기의 공격표. wield 로 바꿉니다
var stage := 0          # 지금(또는 방금) 친 단, 0 부터
var bag := Bag.new()
var safe := 0.0
var _struck := false
var _stepped := false
var _sounded := false
var _roll_wait := 0.0
var _iced := false       # 묶인 것(bound)이 거미줄이 아니라 얼음인지
var _grace := 0.0       # 다음 단으로 이을 수 있는 남은 시간
var _want := ""         # 미리 누른 행동
var _want_left := 0.0
var _swap_left := 0.0   # 미리 누른 무기 바꾸기가 살아 있는 시간. 바꾸는 데는 시간이 걸리지 않으므로, 미리 누른 다른 행동(_want)을 지우지 않고 따로 받아 둡니다
var _strike_wait := 0.0 # 바꿔 든 무기로 칠 수 있을 때까지 남은 시간
var _lap := 0.0
var _roll_way := Vector2.DOWN
## 연출이 직접 고른 동작과 장(감옥에서 누워 있다가 일어나는 모습). 비어 있지 않으면 조작을 받지 않고 그대로 그립니다.
var staged := ""
var staged_frame := 0
## 불의 대검이 달아오른 정도 0~1. 벨 때마다 오르고, 다 달아오르면 불을 풀 수 있습니다.
var heat := 0.0
## 불을 푼 뒤 불타는 대검으로 싸울 남은 시간.
var ablaze := 0.0
var _hot := HotBlade.new()      # 달아오른 칼날의 그림
var _known := ""          # 그림을 미리 읽고 있는 무기
var _wanted: Array = []   # 그 무기의 미리 읽을 그림(_moves)과, 그 가운데 아직 읽지 않은 것
var _cold: Array = []
static var _reading := []      # 지금 뒤에서 읽는 것. 바꿔 들거나 맵이 바뀌어도 마저 받습니다. 맡겨 놓고 받지 않으면 그 그림이 메모리에 그대로 남습니다
## 지닌 무기의 이름(sword 칼, great 불의 대검). 우두머리의 방에서 칼을 되찾으면 둘이 되고, 그때부터 바꿔 들 수 있습니다.
var owned: Array[String] = []
## 지금 든 무기. 맨손이면 "" 입니다.
var held := "sword"
## 마을에서 넣어 둔 무기. 없으면 "" 입니다.
var sheathed := ""
## 칼 꾸러미를 두 팔에 안고 있는지. 무기를 넣은(sheathe) 뒤에만 켭니다. 안은 채로는 느리게 걷기만 합니다.
var burden := false
## 주저앉은 동료를 일으켜 세우는 동안의 시간. 다 일으켜 몸을 펴는 동안은 음수이고, 0 이면 아닙니다(world/party.gd).
var tending := 0.0
## 싸우고 있지 않던 때에 마지막으로 든 무기. 쓰러져 그 싸움을 다시 할 때 이것부터 듭니다.
var drawn := "sword"


func setup(world_: Fight) -> void:
	world = world_
	radius = Rules.HERO.radius
	hp = Rules.HERO.hp
	add_child(figure)
	figure.setup("hero", true)
	figure.add_child(_hot)
	_hot.setup(self)


## 무기를 손에 듭니다. 그 그림에 없는 동작은 칼 든 그림으로 그립니다. 대검의 열과 남은 불은 건드리지 않습니다.
func wield(id: String) -> void:
	held = id
	blows = WEAPONS[id][0]
	figure.who = WEAPONS[id][1]
	figure.spare = "hero"


## 불의 대검을 새로 듭니다. 열은 처음의 것입니다.
func wield_great() -> void:
	wield("great")
	cool()


## 바꿔 들 무기. 지닌 것이 하나뿐이거나 맨손이면(무기를 내려놓고 쉬는 밤) "" 입니다.
func other() -> String:
	return owned[(owned.find(held) + 1) % owned.size()] if owned.size() > 1 and held != "" else ""


## 칼을 빼앗겨 맨손입니다. 맨손 그림에 아직 없는 동작은 칼 든 그림으로 그립니다.
func go_bare() -> void:
	held = ""
	blows = Rules.SWORD
	figure.who = "hero_bare"
	figure.spare = "hero"
	cool()


## 마을에서는 무기를 넣고 맨손으로 다닙니다. 맵을 나가면 넣어 둔 것을 다시 듭니다(passage.gd).
func sheathe() -> void:
	if held != "":
		sheathed = held
	go_bare()


## 불의 대검을 들고 있는지. 열과 불은 이 무기에만 있습니다.
func has_fire() -> bool:
	return held == "great"


## 대검의 열을 처음으로 되돌리고 불을 끕니다(무기를 바꾸거나 싸움을 다시 시작할 때).
func cool() -> void:
	heat = Rules.HEAT.start if has_fire() else 0.0
	ablaze = 0.0
	_hot.posing = 0


## 든 무기의 달리기와 공격 그림을 뒤에서 하나씩 미리 읽습니다(싸움이 있는 맵에서만). 대검은 시트 하나가 메모리에서 55~74MB 라, 처음 휘두르는 순간에 읽으면 그 한 장이 30~50ms 걸립니다.
## 자리를 많이 차지하므로 들지 않은 무기의 것은 읽지 않고, 바꿔 들면 읽어 두고 쓰지 않은 것을 놓아 줍니다. 한 번 쓴 것은 맵을 떠날 때까지 남습니다(Figure.forget).
func _rehearse() -> void:
	if _known != held:
		_let_go()
		_known = held
		if held != "" and not world._data.get("fights", []).is_empty():
			_wanted = _moves(held)
			_cold = _wanted.duplicate()
	if _reading.is_empty() and not _cold.is_empty():
		_reading = _cold.pop_front()
	if _reading.is_empty() or not (Figure.warm(_reading[0], _reading[1]) if _reading[2] else Figure.fetch(_reading[0], _reading[1])):
		return
	if _reading not in _wanted:      # 읽는 사이에 바꿔 들었거나 맵이 바뀌었습니다
		Figure.drop(_reading[0], _reading[1])
	_reading = []


func _let_go() -> void:
	for one: Array in _wanted:
		Figure.drop(one[0], one[1])
	_wanted = []
	_cold = []
	_known = ""


## 미리 읽을 그림 [시트, 동작, 줄마다의 장 수도 셀지]. 쓰일 차례이고, 맵이 열리면 먼저 달립니다. 공격은 장 수를 쓰지 않아, 그것을 세려고 그림을 도로 꺼내지 않습니다.
static func _moves(id: String) -> Array:
	var who: String = WEAPONS[id][1]
	return [[who, "run", true]] + WEAPONS[id][0].map(func(now: Dictionary) -> Array: return [who, now.motion, false]) + HEAVY.get(id, []).map(func(motion: String) -> Array: return [who, motion, true])


func _exit_tree() -> void:
	_let_go()


## 무기를 얻었습니다.
func own(id: String) -> void:
	if not owned.has(id):
		owned.append(id)


## 장면에서 그 자리에서 폴짝 뜁니다. 앉은 채로도 됩니다.
func hop(tall := 26.0, sec := 0.28) -> void:
	create_tween().tween_method(func(t: float) -> void: figure.position.y = -roundf(tall * sin(t * PI)), 0.0, 1.0, sec)


## 연출에서 대검의 불을 보이거나(1) 감추거나(-1) 있는 그대로(0) 둡니다. 열과 남은 불은 바뀌지 않습니다.
func pose_fire(how: int) -> void:
	var shown := _hot.posing > 0
	_hot.posing = how
	if how > 0 and not shown:
		_hot.ignite()
	elif shown and how <= 0 and ablaze <= 0.0:
		_hot.die_down()


## 남은 불을 거둡니다. 대검은 달아오른 채 남습니다.
func douse() -> void:
	if ablaze > 0.0:
		ablaze = 0.0
		heat = 1.0
		_hot.die_down()


## 벨 때마다 달아오릅니다. 불타는 동안에는 오르지 않습니다.
func warm(amount: float) -> void:
	if not has_fire() or ablaze > 0.0 or heat >= 1.0:
		return
	heat = minf(1.0, heat + amount)
	if heat >= 1.0:
		_hot.flare_up()
		Sound.play("heat_full", 0.0, 0.0)


## 다 달아올라 불을 풀 수 있는지.
func can_release() -> bool:
	return has_fire() and heat >= 1.0 and ablaze <= 0.0


## 누른 것은 화면이 멈춘 동안에도 받아 둡니다.
func press(action: String) -> void:
	if action == "swap" and state != "bound":
		_swap_left = Rules.HERO.buffer
		return
	if action == "attack" and _want in ["roll", "skill_1"]:
		return       # 미리 누른 구르기나 기술을 뒤이은 공격이 지우지 않게 합니다
	if action == "skill_1" and not can_release():
		return       # 아직 달아오르지 않았습니다. 미리 누른 공격을 지우지 않습니다
	if state == "bound" and action != "skill_1":      # 거미줄에 묶인 동안에는 누를 때마다 몸부림칩니다. 불은 그대로 풀 수 있습니다
		if action != "swap":
			world.party.webs.tug()
		return
	_want = action
	_want_left = Rules.HERO.buffer + (_strike_wait if action == "attack" else 0.0)


## 공격을 누르고 있으면 다음 단으로 계속 잇습니다. 먼저 누른 구르기를 지우지 않습니다.
func hold_attack() -> void:
	if _want == "" and state != "bound":      # 누르고만 있어서는 거미줄이 끊어지지 않습니다
		press("attack")


func step(dt: float, move: Vector2, aim: Vector2) -> void:
	step_body(dt)
	_rehearse()
	safe = maxf(0.0, safe - dt)
	_roll_wait = maxf(0.0, _roll_wait - dt)
	_grace = maxf(0.0, _grace - dt)
	_strike_wait = maxf(0.0, _strike_wait - dt)
	_swap_left -= dt
	_want_left -= dt
	if _want_left <= 0.0:
		_want = ""
	if ablaze > 0.0 and not world.over and not world.cinema.busy:      # 연출이 나오는 동안에는 줄지 않습니다
		ablaze = maxf(0.0, ablaze - dt)
		if ablaze <= 0.0:
			_hot.die_down()
	if not world.fighting:
		drawn = held
	if staged != "":
		figure.modulate.a = 1.0
		figure.show_frame(staged, staged_frame, facing)
		_hot.follow(dt)
		return
	if state == "down":
		_show(move)
		_hot.follow(dt)
		return
	if _swap_left > 0.0 and other() != "" and _want != "skill_1" and not world.over and state in ["idle", "attack"]:
		_swap()
	# 구르기는 공격 도중 언제든 끊고 나갑니다.
	if _want == "roll" and _roll_wait <= 0.0 and state in ["idle", "attack"]:
		_start_roll(move)
	elif _want == "skill_1" and can_release() and state in ["idle", "attack", "bound"]:      # 불을 푸는 것도 휘두르던 것을 끊고 바로 나갑니다. 묶고 있던 거미줄은 타 버립니다
		_start_release(move)
	elif _want == "attack" and _strike_wait <= 0.0 and (state == "idle" or (state == "attack" and t >= blows[stage].next)):
		_start_attack(move, aim)
	match state:
		"idle":
			if move != Vector2.ZERO:
				facing = move.normalized()
				position = world.settle(position + move * Rules.HERO.speed * (HUG_PACE if burden else 1.0) * world.party.webs.drag(position) * dt)
				world.coach.did("walk")
		"attack":
			var now: Dictionary = blows[stage]
			if not _stepped and t >= now.get("step_at", 0.0):
				_step_in(now)
			if not _sounded and now.has("sound") and t >= now.get("sound_at", now.hit):
				_sounded = true
				Sound.play(now.sound, -2.0)
			if not _struck and t >= now.hit:
				_struck = true
				world.hero_strike(now)
			if t >= now.end:
				_grace = Rules.HERO.combo_grace
				enter("idle")
		"roll":
			var left := 1.0 - t / Rules.ROLL.time
			position = world.settle(position + _roll_way * Rules.ROLL.distance / Rules.ROLL.time * (0.6 + 0.8 * maxf(left, 0.0)) * dt)
			if t >= Rules.ROLL.time:
				enter("idle")
		"release":
			if not _struck and t >= Rules.HEAT.raise:
				_struck = true
				heat = 0.0
				ablaze = Rules.HEAT.time
				_hot.ignite()
				world.hero_release()
			if t >= Rules.HEAT.end:
				enter("idle")
		"hurt":
			if t >= Rules.HERO.hurt:
				enter("idle")
	_show(move)
	_hot.follow(dt)


## 지닌 다른 무기로 바꿔 듭니다. 휘두르던 것은 구르기처럼 언제든 끊고, 바꿔 든 무기는 1단부터 칩니다.
func _swap() -> void:
	_swap_left = 0.0
	if state == "attack":
		if _struck:      # 이미 벤 뒤에 끊었으면, 본디 다음 단을 이을 수 있던 때부터 칩니다. 바꿔 드는 것으로 더 빨리 칠 수는 없습니다
			_strike_wait = maxf(_strike_wait, blows[stage].next - t)
			if _want == "attack":      # 미리 눌러 둔 공격이 그동안 잊히지 않게
				_want_left += _strike_wait
		enter("idle")
	stage = 0
	_grace = 0.0
	wield(other())
	world.coach.did("swap")
	world.hud.pressed("swap")
	world.hud.pressed("attack")
	_flash = GLINT
	figure.flash(_flash)      # 바뀐 그 프레임부터 번쩍입니다
	Sound.play("chief_thrust", -8.0)
	Sound.play(blows[0].get("sound", "swing1"), -5.0)      # 바꿔 든 무기의 첫 공격 소리를 옅게


## 대검을 낮게 끌어모았다가 머리 위로 치켜들며 불을 풉니다.
func _start_release(move: Vector2) -> void:
	if state == "bound":
		world.party.cure(self)
	_want = ""
	_struck = false
	world.coach.did("release")
	world.hud.pressed("skill_1")
	if move != Vector2.ZERO:
		facing = move.normalized()
	slide = Vector2.ZERO
	air = 0.0
	air_speed = 0.0
	stage = 0
	_grace = 0.0
	safe = maxf(safe, Rules.HEAT.safe)
	enter("release")
	Sound.play("swing_heavy", -4.0)


func _start_attack(move: Vector2, aim: Vector2) -> void:
	var follows := state == "attack" or _grace > 0.0
	stage = stage + 1 if follows and stage + 1 < blows.size() else 0
	_want = ""
	_struck = false
	_sounded = false
	world.hud.pressed("attack")
	if aim != Vector2.ZERO:
		facing = aim.normalized()
	elif move != Vector2.ZERO:
		facing = move.normalized()
	var now: Dictionary = blows[stage]
	facing = world.assist(position, facing, aim != Vector2.ZERO or move != Vector2.ZERO, now.get("seek", Rules.ASSIST.reach))
	enter("attack")
	_stepped = false
	if not now.has("step_at"):
		_step_in(now)
	if now.get("heavy", false):
		air_speed = now.get("hop", 200.0)
		Sound.play("swing_heavy")
	elif not now.has("sound"):
		Sound.play("swing%d" % (stage + 1))


## 적의 몸을 뚫고 지나가지 않을 만큼만 내딛습니다.
func _step_in(now: Dictionary) -> void:
	_stepped = true
	shove(facing, world.lunge_room(position, facing, now.lunge))


func _start_roll(move: Vector2) -> void:
	_want = ""
	_roll_wait = Rules.ROLL.every
	world.coach.did("roll")
	world.hud.pressed("roll")
	_roll_way = move.normalized() if move != Vector2.ZERO else facing
	facing = _roll_way
	slide = Vector2.ZERO
	air = 0.0
	air_speed = 0.0
	stage = 0
	_grace = 0.0
	safe = maxf(safe, Rules.ROLL.safe)
	enter("roll")
	Sound.play("roll", -6.0)
	world.dust(position, 6)


## 다시 구를 수 있을 때까지 남은 시간.
func roll_wait() -> float:
	return _roll_wait


## 단축 칸(0 은 1, 1 은 2)에 넣어 둔 아이템을 씁니다.
func use_quick(slot: int) -> void:
	if bag.quick[slot] != "" and use(bag.quick[slot]):
		world.hud.pressed("slot_%d" % (slot + 1))


## 썼으면 true. 없거나 쓸 필요가 없으면 줄어들지 않습니다.
func use(id: String) -> bool:
	if not alive() or hp >= Rules.HERO.hp or state == "bound" or not bag.take(id):
		return false
	hp = minf(Rules.HERO.hp, hp + Items.TABLE[id].heal)
	Sound.play("potion", -4.0)
	world.glow(position)
	return true


## 거미줄(web)에 묶였거나 꽁꽁 얼어붙었습니다(chill. Party.sicken). 걷지도 구르지도 치지도 못하고, 누를 때마다 조금씩 끊어집니다(world/webs.gd, frost.gd).
func wrap(id := "web") -> void:
	_want = ""
	_swap_left = 0.0
	_grace = 0.0
	slide = Vector2.ZERO
	air = 0.0
	air_speed = 0.0
	_iced = id == "chill"
	if not _iced:
		figure.who = "hero_bare"      # 온몸이 감겨 있어, 든 무기는 보이지 않습니다
	enter("bound")


func unwrap() -> void:
	if held != "":
		figure.who = WEAPONS[held][1]
	figure.position.x = 0.0
	if state == "bound":
		enter("idle")


## 맞으면 true, 피했으면 false. push 는 밀려나는 거리입니다.
func take(damage: float, way: Vector2, push := 46.0) -> bool:
	if safe > 0.0 or not alive():
		return false
	hp = maxf(0.0, hp - damage)
	safe = Rules.HERO.hurt_safe
	flash()
	_grace = 0.0
	shove(way, push)
	Sound.play("hurt")
	if alive():
		facing = -way.normalized()
		enter("hurt")
	else:
		enter("down")
		died.emit()
	return true


func _show(move: Vector2) -> void:
	figure.spin = 0.0
	figure.lean = 0.0
	figure.squeeze = 1.0
	figure.blade = 0.9
	figure.modulate.a = 0.55 if safe > 0.0 and world.fighting and not state in ["roll", "release", "bound"] and fmod(safe, 0.14) > 0.07 else 1.0
	match state:
		"attack":
			var now: Dictionary = blows[stage]
			figure.blade = _temp_blade(now)
			figure.lean = 0.16 if t >= now.hit else -0.08
			figure.squeeze = 1.05 if t < now.hit else 0.95
			figure.show_frame(now.motion, _attack_frame(now), facing)
		"roll":
			figure.spin = TAU * clampf(t / Rules.ROLL.time, 0.0, 1.0) * (-1.0 if facing.x < 0.0 else 1.0)
			figure.show_frame("roll", int(t / Rules.ROLL.time * maxi(figure.row_frames("roll", facing), 5)), facing)
		"release":      # 내려친 자세(칼끝이 땅)에서 머리 위로 치켜든 자세로 넘어갑니다. 그 사이는 터지는 불이 덮습니다
			if t < Rules.HEAT.raise - 0.03:
				figure.show_frame("slam", figure.columns("slam") - 1, facing)
			else:
				figure.show_frame("overhead", figure.columns("overhead") - 2 + int(t * 7.0) % 2, facing)
		"bound":
			figure.position.x = world.party.webs.shiver(self)
			if not _iced:      # 얼어붙은 사람은 하던 자세 그대로 굳어 있습니다
				figure.show_frame("webbed", int(world.party.webs.writhing(t) * Webs.WRITHE) % maxi(figure.columns("webbed"), 1), Vector2.DOWN)
		"hurt":
			figure.lean = -0.22
			figure.show_frame("hurt", 0, facing)
		"down":
			figure.lean = -minf(t * 5.0, 1.45)
			figure.show_frame("down", mini(int(t / 0.13), maxi(figure.row_frames("down", facing), 2) - 1), facing)
		_ when burden:
			var steps := maxi(figure.row_frames("carry", facing), 1)
			_lap = fposmod(_lap + move.length() * Rules.HERO.speed * HUG_PACE * get_process_delta_time() / HUG_LAP, 1.0) if move != Vector2.ZERO else float(HUG[maxi(figure.row("carry", facing), 0)]) / steps
			figure.show_frame("carry", int(_lap * steps + 0.001), facing)
		_:
			if move != Vector2.ZERO:
				# 방향마다 장 수가 달라, 장이 아니라 한 바퀴에서 온 만큼(0~1)으로 넘깁니다.
				var pace: float = move.length() * Rules.HERO.speed
				var gait := figure.gait(facing, LAP, WALK_LAP, pace)
				_lap = fposmod(_lap + pace * get_process_delta_time() / gait[1], 1.0)
				var count := maxi(figure.row_frames(gait[0], gait[2]), 1)
				figure.lean = 0.07
				figure.squeeze = 1.0 + 0.03 * sin(_lap * TAU)
				figure.show_frame(gait[0], int(_lap * count), gait[2])
			else:
				figure.squeeze = 1.0 + 0.008 * sin(Time.get_ticks_msec() * 0.004)
				_lap = 0.0
				if tending != 0.0:
					figure.show_frame("help", (int(minf(tending, 0.23) / 0.12) if tending < 0.24 else 2 + int(tending * 3.0) % 2) if tending > 0.0 else 5 - int(-tending / 0.13), facing)
					return
				var breath := maxi(figure.row_frames("idle", facing), 1)
				figure.show_frame("idle", int(t * BREATH) % breath, facing)


## 맞는 순간(hit)에 베는 장이 보이게 장을 나눕니다. 그림과 판정이 같은 표(blows)를 읽습니다.
func _attack_frame(now: Dictionary) -> int:
	var count := maxi(figure.columns(now.motion), 4)
	var strike: int = count - now.get("tail", 3)      # 끝의 세 장: 베는 중, 다 벤 자세, 거두기. 무거운 공격은 버티는 장이 하나 더 있습니다
	if t < now.hit - 0.03:
		return int(t / (now.hit - 0.03) * strike)
	if t < now.hit + 0.03:
		return strike
	# 칼자국이 남은 다음 장은 짧게 지나가고, 나머지 시간은 버티고 거두는 자세입니다.
	var after: float = t - now.hit - 0.03
	if after < 0.05:
		return strike + 1
	return mini(count - 1, strike + 2 + int((after - 0.05) / (now.end - now.hit - 0.08) * (count - strike - 2)))


func _temp_blade(now: Dictionary) -> float:
	var x := clampf((t - now.hit + 0.05) / 0.09, 0.0, 1.0)
	match stage:
		0: return lerpf(-1.9, 1.5, x)
		1: return lerpf(1.9, -1.5, x)
		2: return lerpf(-1.2, -1.2 + TAU, x)
	return lerpf(-2.4, 0.2, x)
