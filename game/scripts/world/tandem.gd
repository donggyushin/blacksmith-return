class_name Tandem
extends RefCounted
## 동행과 함께 싸우기. 부르면(E) 동행이 달려들어 칼을 뽑지 않고 칼집째로 적의 손목을 치고(Companion.strike), 맞은 적은 휘청입니다(Bandit.reel).
## 그때 주인공이 베면 무기가 손에서 튕겨 나가 땅에 꽂히고, 그 적은 두 손을 들고 물러나 앉습니다(Bandit.give_up). 그냥 체력을 다 깎아도 무기를 놓습니다.
## 맵 json 의 싸움에 mate_strike 가 적힌 곳에서만 부를 수 있고, 적이 죽지 않습니다. 다른 싸움은 그대로입니다. 값은 rules.gd 의 CALL 입니다.
## 넷이 함께 싸우는 맵(party.gd)에서는 늘 부를 수 있고, 리드가 주인공이 보는 괴물에게 달려와 틈을 냅니다(Beast.open_up). 괴물은 항복하지 않습니다.

const HOLD := 0.3        # 조금 일찍 누른 것도 이만큼은 받아 둡니다
const HAND := 74.0       # 무기가 튕겨 나가는 손의 높이

var world: Fight
## 다시 부르기까지 남은 시간.
var wait := 0.0
## 놓친 무기들. 날아가는 것과 땅에 떨어진 것 모두입니다.
var blades: Array[LooseBlade] = []
var _want := 0.0
var _slow := 0.0         # 느려져 있을 남은 시간(실제 시간)
var _told := 0           # 동행이 치며 말한 횟수


## 지금의 싸움에서 부를 수 있는지. 화면의 E 칸은 이때만 보입니다.
func on() -> bool:
	return world.guest != null and world.guest.following and not world.unarmed() and (world.gives_up(world.fight) or world.party.calls())


## 다시 부를 수 있을 때까지 찬 정도 0~1.
func full() -> float:
	return 1.0 - clampf(wait / _again(), 0.0, 1.0)


## 다시 부르기까지의 시간. 넷이 싸우는 싸움의 줄에 again 이 적혀 있으면 그만큼입니다.
func _again() -> float:
	if not world.party.on():
		return Rules.CALL.again
	return world._data.fights[world.fight].get("again", Rules.PARTY.again) if world.fight < world._data.fights.size() else Rules.PARTY.again


## 부르는 키를 눌렀습니다.
func press() -> void:
	_want = HOLD


## 지금 부르면 달려들 적. 공격할 때처럼 보는 쪽의 가까운 적입니다. 없으면 null.
func prey() -> Bandit:
	var hero := world.hero
	return _nearest(hero.position, Rules.CALL.reach, Rules.ground(hero.facing), [])


## 달려가던 적이 그새 쓰러졌을 때 대신 칠 적. at 에서 가까운 적입니다.
func instead(at: Vector2) -> Bandit:
	return _nearest(at, 300.0, Vector2.ZERO, [])


func _nearest(from: Vector2, reach: float, toward: Vector2, skip: Array) -> Bandit:
	var best: Bandit
	var least := INF
	for foe in world.foes:
		if not world.guest.takes(foe) or skip.has(foe):
			continue
		var to := Rules.ground(foe.position - from)
		var cost := to.length()
		if cost > reach + (300.0 if foe is ArmourChief and (foe as ArmourChief).inhaling() else 0.0):      # 화로 너머에서 불러도 입김은 막으러 갑니다
			continue
		if toward != Vector2.ZERO:
			cost += absf(toward.angle_to(to)) * float(Rules.CALL.turn)
		cost += Pack.urgency(foe, true)      # 동료를 끌고 가거나 우는 늑대에게 먼저 보냅니다
		if cost < least:
			least = cost
			best = foe
	if best != null and not _reachable(best):      # 돌아갈 길이 너무 멀면 다음 적을 봅니다
		return _nearest(from, reach, toward, skip + [best])
	return best


## 동행이 그만두기 전에 걸어서 닿을 수 있는 적인지.
func _reachable(foe: Bandit) -> bool:
	var at := world.guest.position
	if world.free_line(at, foe.position):
		return true
	var far := 0.0
	for spot: Vector2 in world.way_to(at, foe.position):
		far += at.distance_to(spot)
		at = spot
	return far < Rules.CALL.speed * (Rules.CALL.give_up - 0.2)


## real 은 느려지지 않은 실제 시간입니다. 화면이 멈춘 동안에는 부르지 않습니다.
func step(real: float, dt: float) -> void:
	_slow = maxf(0.0, _slow - real)
	_want -= real
	if world.fighting and not world.over:
		wait = maxf(0.0, wait - dt)
	if _want > 0.0 and wait <= 0.0 and on() and world.fighting and world.guest.can_strike():
		var foe := prey()
		if foe != null:
			_want = 0.0
			wait = _again()
			if not foe is Beast:
				world.coach.did("mate")
			elif (foe as Beast).tough():
				world.coach.did("opening")
			world.hud.pressed("skill_2")
			world.guest.strike(foe)
		elif world.party.on():      # 칠 수 있는 것이 하늘에만 있습니다. 왜 오지 않는지 말해 줍니다
			_want = 0.0
			world.party.refuse()
	for blade in blades:      # 사람들이 느려져 있는 동안에도 튕겨 나간 무기는 돌며 날아오릅니다
		if blade.step(maxf(dt, real * Rules.CALL.fly) if _slow > 0.0 else dt):
			_land(blade)


## 지금의 시간의 빠르기.
func pace() -> float:
	return Rules.CALL.slow if _slow > 0.0 else 1.0


## 동행이 닿지 못했습니다. 곧바로 다시 부를 수 있습니다.
func refund() -> void:
	wait = 0.0


## 동행의 칼집이 foe 의 손목에 닿았습니다. from 은 동행의 자리입니다. 멀리 있던 적은 주인공 쪽으로 밀려나고, 가까이 있던 적은 조금만 밀립니다.
func wrist(foe: Bandit, from: Vector2) -> void:
	if foe is Beast:
		world.party.open_up(foe, from)
		return
	var hero := world.hero
	var to := hero.position - foe.position
	var gap := Rules.span(to)
	var way := (foe.position - from).normalized()
	var push := 26.0
	if gap > 150.0:
		way = (to.normalized() + way * 0.35).normalized()
		push = clampf(gap - 120.0, 26.0, Rules.CALL.push)
	foe.reel(way, push)
	world.sparks(foe.position + Vector2(0, -foe.core), way, 10, 1.0)
	world.freeze(0.07)
	world.shake(4.0)
	Sound.play("sheath_rap", 0.0)
	var lines: Array = Companion.LINES.strike
	if _told < lines.size() or _told % 2 == 0:      # 처음 몇 번은 저마다 다른 말을 하고, 그 뒤로는 두 번에 한 번만 말합니다
		world.speech.say(world.guest, lines[_told % lines.size()], 0.0, 1.3, "", foe)
	_told += 1


## foe 가 무기를 놓칩니다. way 는 맞은 쪽입니다. clean 은 휘청이던 적을 베어 튕겨 낸 것이고, 이때만 불티가 크게 튀고 맑은 쇳소리가 납니다(이어서 savor).
func knock(foe: Bandit, way: Vector2, push: float, clean: bool, heavy: bool) -> void:
	way = way.normalized() if way != Vector2.ZERO else foe.facing * -1.0
	foe.give_up(way, push, heavy)
	var blade := LooseBlade.new()
	blade.setup(foe.kind)
	world.people_layer().add_child(blade)
	blades.append(blade)
	blade.fly(foe.position, HAND, _landing(foe, way))
	if clean:
		world.sparks(foe.position + Vector2(0, -HAND), way, 26, 1.7)
		world.daunt(Rules.CALL.daunt)
	Sound.play("disarm", 1.0 if clean else -7.0, 0.03)


## 무기를 깨끗이 쳐낸 순간. 화면이 멈칫하고, 무기가 날아오르는 동안 잠깐 느려집니다.
func savor() -> void:
	_slow = Rules.CALL.slow_time
	world.freeze(0.1)
	world.shake(9.0)


## 무기가 떨어질 자리. 맞은 쪽의 옆으로 비켜, 물건이 없는 땅에 떨어집니다. 이미 떨어진 무기나 물러나 앉을 적과 겹치지 않고, 나무 같은 물건에 가려지지 않는 곳을 먼저 봅니다.
func _landing(foe: Bandit, way: Vector2) -> Vector2:
	var best := foe.position
	var most := -INF
	var ground := Rules.ground(way).normalized()
	var over := world.props.filter(func(prop: Prop) -> bool: return not prop.see and prop.frame().grow(180.0).has_point(foe.position))
	for turn: float in [0.8, -0.8, 1.3, -1.3, 0.45, -0.45, 1.9, -1.9, 2.6, -2.6]:
		for far: float in [165.0, 120.0]:
			var at := foe.position + Rules.screen(ground.rotated(turn)) * far
			var worth := far * 0.1 - absf(turn) * 4.0 + randf() * 6.0
			if world.settle(at).distance_to(at) > 2.0 or not world.free_line(foe.position, at):
				worth -= 400.0
			if over.any(func(prop: Prop) -> bool: return prop.covers(at + Vector2(0, -10), at.y) or prop.covers(at + Vector2(0, -44), at.y)):
				worth -= 120.0
			for blade in blades:
				worth -= maxf(0.0, 60.0 - Rules.span(blade._to - at)) * 2.0
			worth -= maxf(0.0, 70.0 - Rules.span(world.hero.position - at)) * 1.5
			if worth > most:
				most = worth
				best = at
	return world.settle(best)


func _land(blade: LooseBlade) -> void:
	world.dust(blade.position, 5)
	Sound.play("blade_stick" if blade.kind == "sword" else "fall", -3.0 if blade.kind == "sword" else -9.0)
	if blade.kind == "sword":
		world.shake(2.0)


## 되찾은 칼의 수. 앞의 싸움에 나온 칼 든 적은 모두 놓은 것이고, 이 싸움에서는 지금까지 놓은 만큼입니다. 그래서 쓰러져 다시 하거나 껐다 켜도 늘 맞습니다.
## 아직 날아가는 칼은 땅에 꽂힐 때 셉니다.
func swords() -> int:
	var out := 0
	for i in world.fight:
		out += world.blades_in(i)
	out += world.foes.filter(func(f: Bandit) -> bool: return f.bout == world.fight and f.kind == "sword" and f.state == "yield").size()
	return out - blades.filter(func(b: LooseBlade) -> bool: return b.kind == "sword" and not b.down).size()


## 싸움을 처음부터 합니다. 떨어진 무기를 치웁니다. 앞의 싸움의 것은 Fight 가 lay 로 다시 놓습니다.
func reset() -> void:
	sweep()
	wait = 0.0
	_want = 0.0
	_slow = 0.0


## 떨어진 무기를 모두 치웁니다.
func sweep() -> void:
	for blade in blades:
		blade.queue_free()
	blades.clear()


## 이미 진 적의 곁에 그 무기를 꽂아 둡니다.
func lay(foe: Bandit) -> void:
	var blade := LooseBlade.new()
	blade.setup(foe.kind)
	world.people_layer().add_child(blade)
	blade.lie(_landing(foe, Vector2(1.0 if foe.number % 2 == 0 else -1.0, 0.2)))
	blades.append(blade)
