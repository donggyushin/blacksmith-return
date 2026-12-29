class_name FellowElf
extends Fellow
## 함께 싸우는 에일라(Rules.ELF). 멀찍이 떨어져 활을 쏩니다. 날고 있는 적을 먼저 노려 떨어뜨리고, 다음은 주인공이 치는 적입니다. 적이 붙으면 깡충 물러납니다.

const CRIES := {      # 모두 초안
	"drop": ["떨어뜨렸어요!", "지금이에요!", "하나 내려가요!"],
	"down": ["아야……. 저, 못 일어나겠어요."],
	"thanks": ["고마워요!"],
}
const BOW := 92.0        # 활을 쥔 높이

var _mark: Bandit
var _again := 1.0
var _hop_in := 0.0


func place(at: Vector2, face: Vector2) -> void:
	super(at, face)
	_mark = null
	_again = 1.0
	_hop_in = 0.0


func _lines(key: String) -> Array:
	return CRIES[key]


func take(damage: float, way: Vector2, push: float) -> bool:
	return false if mode == "hop" else super(damage, way, push)


func _plan(dt: float) -> Array:
	_again -= dt
	_hop_in -= dt
	if _hop_in <= 0.0 and _crowded():
		return STILL
	if _again <= 0.0:
		_mark = _choose()
		if _mark != null:
			facing = (_mark.position - position).normalized()
			_begin("shoot")
			Sound.play("bow_draw", -14.0, 0.1)
			return STILL
	return _roam(dt, float(rules.speed) * 0.8)


## 적이 붙었으면 그 반대쪽의 트인 곳으로 깡충 물러납니다. 물러났으면 true.
func _crowded() -> bool:
	var near: Bandit
	var least: float = rules.tight
	for foe in world.foes:
		var d := Rules.span(foe.position - position) - foe.radius
		if _counts(foe) and foe.can_be_hit() and d < least and not (foe is Beast and (foe as Beast).gap > 0.0 and not foe.solid):      # 땅에서 버둥거리는 것은 무섭지 않습니다
			least = d
			near = foe
	if near == null:
		return false
	var off := Rules.ground(position - near.position)
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var at := position + Rules.screen(off.normalized().rotated(turn)) * float(rules.hop)
		if world.free_line(position, at) and not _touched(_heeded(), at, 10.0):
			_from = position
			_to = at
			_post = Vector2.INF
			_hop_in = rules.hop_every
			facing = (near.position - position).normalized()
			_begin("hop")
			world.dust(position, 5)
			Sound.play("roll", -10.0, 0.1)
			return true
	return false


## 쏠 적: 날고 있는 것 > 주인공이나 동료를 치려고 벼르는 것 > 주인공이 치는 것 > 가까운 것.
func _choose() -> Bandit:
	var best: Bandit
	var least := INF
	for foe in world.foes:
		if not _counts(foe):
			continue
		var d := Rules.span(foe.position - position)
		if d > rules.reach:
			continue
		var cost := d
		if foe is Hornet:
			cost -= 420.0 if (foe as Hornet).aloft() else 60.0
		if foe.warning():
			cost -= 240.0
		if world.party.hero_on(foe):
			cost -= 90.0
		if cost < least:
			least = cost
			best = foe
	return best


func _act(dt: float) -> void:
	match mode:
		"shoot":
			if not _done:
				if not is_instance_valid(_mark) or not _counts(_mark):      # 당기는 사이에 쓰러졌으면 다른 적을 겨눕니다
					_mark = _choose()
					if _mark == null:
						_free()
						return
				facing = facing.slerp((_mark.position - position).normalized(), 1.0 - exp(-16.0 * dt)).normalized() if _mark.position != position else facing
				if t >= rules.draw:
					_done = true
					_loose()
			elif t >= float(rules.draw) + rules.back:
				_again = randf_range(rules.every[0], rules.every[1])
				_free()
		"hop":
			var x := clampf(t / rules.hop_time, 0.0, 1.0)
			position = world.settle(_from.lerp(_to, x * (2.0 - x)))
			air = 34.0 * 4.0 * x * (1.0 - x)
			if x >= 1.0:
				air = 0.0
				_again = minf(_again, 0.2)      # 물러난 다음에는 바로 쏩니다
				_free()
		_:
			super(dt)


func _loose() -> void:
	var foe := _mark
	var shot := Shot.new()
	world.party.send(shot)
	var far := Rules.span(foe.position - position)
	shot.fling("arrow", position + facing * 26.0, BOW, foe, foe.position, foe.air + foe.core, far / float(rules.speed_arrow), 5.0)
	var from := position
	var key := foe.get_instance_id()      # 날아가는 사이에 쓰러져 사라질 수 있어 번호로 찾습니다
	shot.landed = func() -> void:
		var there := instance_from_id(key) as Bandit
		if there == null or not there.alive():
			return
		world.party.hit(self, there, rules.arrow, (there.position - from).normalized(), 20.0)
		if there is Hornet and there.alive() and (there as Hornet).shoot_down():
			world.party.shout(self, "drop", CRIES.drop, 7.0)
	Sound.play("bow_shot", -7.0, 0.08)


func _show_act() -> void:
	if mode == "shoot":
		_swing("shoot", [rules.draw, 0.06, float(rules.back) * 0.5, float(rules.back) * 0.5])
		return
	var x := clampf(t / rules.hop_time, 0.0, 1.0)
	_shot("hop", "raise" if x < 0.12 else ("loop" if x < 0.8 else "back"), (x - 0.12) / 0.68 if x < 0.8 else (x - 0.8) / 0.2)
