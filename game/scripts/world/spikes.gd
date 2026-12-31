class_name Spikes
extends RefCounted
## 대장이 도끼를 내려찍은 자리에서 앞으로 한 줄로 솟아 나가는 얼음 가시(Hearth 에 딸림. 값은 Rules.ARMOUR_MOVES.chop).
## 줄의 앞머리(front)가 지나가는 순간에만 다치고, 뒤에 남은 가시는 잠깐 서 있다가 땅으로 가라앉습니다. 벽과 큰 물건에 막히고, 화로에 닿으면 녹으면서 불을 그만큼 식힙니다.

## 가시의 그림 → 땅에 닿는 점(그림 안의 자리).
const TEETH := {"spike_a": Vector2(20, 57), "spike_b": Vector2(24, 77), "spike_c": Vector2(28, 97), "spike_d": Vector2(32, 117)}
const GAP := 34.0         # 가시가 솟는 자리의 사이(바닥의 px)
const RISE := 0.08        # 솟는 시간과 가라앉는 시간
const SINK := 0.14

static var _art := {}

var world: Fight
var hearth: Hearth
var _runs: Array[Dictionary] = []       # 뻗어 나가는 줄: foe, from, facing, way(바닥의 1px 에 가는 화면의 벡터), front 앞머리, next 다음 가시, far 끝, now 값, but 이미 맞은 사람
var _teeth: Array[Dictionary] = []      # 서 있는 가시: pic, foot, t, stay


## foe 의 앞으로 near 에서 far 까지 솟아 나갑니다. but 에 든 사람은 이미 도끼에 맞아 또 맞지 않습니다.
func shoot(foe: Armour, near: float, far: float, now: Dictionary, but: Dictionary) -> void:
	_runs.append({"foe": foe, "from": foe.position, "facing": foe.facing, "way": Rules.screen(Rules.ground(foe.facing).normalized()), "front": near, "next": near, "far": maxf(near, far), "now": now, "but": but})


## foe 가 내려찍어 아직 뻗어 나가고 있는 줄. 없으면 {} 입니다.
func of(foe: Armour) -> Dictionary:
	for run in _runs:
		if is_instance_valid(run.foe) and run.foe == foe:
			return run
	return {}


func clear() -> void:
	_runs.clear()
	for tooth in _teeth:
		tooth.pic.queue_free()
	_teeth.clear()


func step(dt: float) -> void:
	for run: Dictionary in _runs.duplicate():
		if not is_instance_valid(run.foe) or _push(run, dt):
			_runs.erase(run)
	for tooth: Dictionary in _teeth.duplicate():
		var was: float = tooth.t
		tooth.t += dt
		var sinks: float = tooth.stay + RISE
		if was < sinks and tooth.t >= sinks:
			world.splash(tooth.pic.position + Vector2(0, -14), Vector2.UP, 3, 0.4, Frost.ICE)
		if tooth.t >= sinks + SINK:
			_teeth.erase(tooth)
			tooth.pic.queue_free()
			continue
		_raise(tooth, minf(tooth.t / RISE, 1.0) if tooth.t < sinks else 1.0 - (tooth.t - sinks) / SINK)


## 줄의 앞머리를 옮기며, 그 사이에 든 사람을 찌릅니다. 끝까지 갔으면 true.
func _push(run: Dictionary, dt: float) -> bool:
	var was: float = run.front
	run.front = minf(was + float(run.now.pace) * dt, run.far)
	while run.next <= run.front and run.next < run.far:
		_sprout(run, run.next)
		run.next += GAP
	var hit := (run.foe as Armour).bite({"facing": run.facing, "shape": "lane", "from": run.from, "near": was, "far": run.front, "wide": run.now.wide}, run.now.damage, run.now.push, run.from + run.way * was, run.but)
	for who in hit:
		run.but[who] = true
		hearth.frost.bite(who, run.now.chill)
	if run.front < run.far:
		return false
	var tip: Vector2 = run.from + run.way * float(run.far)
	if hearth.on() and Rules.span(tip - hearth.at) < Frost.MELTS + 20.0:
		world.steam(tip, 14)
		Sound.play("quench", -6.0, 0.08)
		hearth.chill(run.now.cool, "spike")
		hearth.explain("spike", ["priest", "가시가 불에 닿았습니다!"], ["reed", "불을 등지고 서지 마!"])      # 지음
	return true


## 앞머리가 지난 자리에 가운데의 큰 가시 하나와 양옆의 작은 가시 둘이 솟습니다. 줄이 되풀이되어 보이지 않게 모양과 뒤집기를 섞습니다.
func _sprout(run: Dictionary, ahead: float) -> void:
	var side: Vector2 = Rules.screen(Rules.ground(run.facing).normalized().orthogonal())
	var spot: Vector2 = run.from + run.way * ahead
	_stick(["spike_c", "spike_d"].pick_random(), spot + side * randf_range(-8, 8), randf_range(0.75, 1.0))
	for one: float in [-1.0, 1.0]:
		_stick(["spike_a", "spike_b"].pick_random(), spot + side * one * randf_range(20, 36) + run.way * randf_range(-10, 10), randf_range(0.60, 0.85))
	world.splash(spot + Vector2(0, -10), Vector2.UP, 5, 0.6, Frost.ICE)
	if int(ahead / GAP) % 2 == 0:
		Sound.play("ice_break" if Sound.has("ice_break") else "stone_crack", -10.0, 0.12)


func _stick(kind: String, spot: Vector2, stay: float) -> void:
	if not _art.has(kind):
		_art[kind] = load("res://assets/props/%s.png" % kind)
	var pic := Sprite2D.new()
	pic.texture = _art[kind]
	pic.centered = false
	pic.region_enabled = true
	pic.flip_h = randf() < 0.5
	pic.material = CanvasItemMaterial.new()
	pic.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	pic.position = spot.round()
	world.people_layer().add_child(pic)
	var foot: Vector2 = TEETH[kind]
	if pic.flip_h:
		foot.x = pic.texture.get_width() - foot.x
	var tooth := {"pic": pic, "foot": foot, "t": 0.0, "stay": stay}
	_teeth.append(tooth)
	_raise(tooth, 0.0)


## 가시가 much(0~1)만큼 땅 위로 나온 모습.
func _raise(tooth: Dictionary, much: float) -> void:
	var pic: Sprite2D = tooth.pic
	var size := pic.texture.get_size()
	var tall := maxf(1.0, roundf(size.y * much))
	pic.region_rect = Rect2(0, 0, size.x, tall)
	pic.offset = -(tooth.foot as Vector2) + Vector2(0, size.y - tall)
