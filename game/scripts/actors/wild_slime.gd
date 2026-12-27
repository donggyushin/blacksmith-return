class_name WildSlime
extends Bandit
## 길에서 만나는 슬라임(Rules.SLIME). 통통 튀어 다니다가, 납작 웅크린 뒤 튀어 올라 덮칩니다. 떨어질 자리는 웅크릴 때부터 바닥에 보입니다.
## 칼에 쓰러지면 작은 둘로 갈라지고(작은 것은 더 갈라지지 않음), 대검에 닿거나 불에 데면 갈라지지 않고 부풀었다가 터집니다.
## 나루터에서 잡아 배에 태우는 슬라임(actors/critter.gd)은 싸우지 않는 다른 것이고, 그림의 시트만 함께 쓸 수 있습니다.
##
## 상태: idle 땅에 앉아 있음, hop 자리를 옮기며 튐, warn 덮치려고 웅크림, strike 덮치러 날아감, rest 떨어져 납작해진 틈, stagger 맞고 출렁임,
## apart 막 갈라져 튀어 나감, swell 불에 데어 부풂, dead 사라짐(그 자리에서 바로 치웁니다).

## 색마다 [색상(도), 채도의 배수, 밝기의 배수]. 밑그림은 파랑(색상 203)이고, 몸의 푸른 점만 이 색상으로 돌립니다(figure.gd 의 dye). 눈과 볼은 그대로입니다.
const COLORS := {
	"blue": [203.0, 1.0, 1.0], "green": [128.0, 0.78, 1.0], "pink": [335.0, 0.62, 1.05], "yellow": [46.0, 0.86, 1.06],
	"purple": [274.0, 0.66, 1.0], "red": [8.0, 0.80, 1.02], "mint": [172.0, 0.70, 1.0],
}
const ART := {"big": "slime", "small": "slime_small"}
## 튀는 그림(hop.png)에서 때마다 쓸 장. 웅크리기 → 솟구치기 → 떠 있기 → 떨어지기 → 납작해지기 → 돌아오기.
const CROUCH := [0, 1, 2]
const FLY := [3, 4, 5, 6, 7, 8]
const LAND := [9, 10, 11, 12]
const BREATH := 7.0       # 앉아 있을 때 1초에 넘기는 장
const GATHER := 0.10      # 튀기 전에 살짝 웅크리는 시간
const ROAM := 62.0        # 아직 모를 때 제자리에서 이만큼 안에서 놉니다

var size := "big"
var color := "blue"
var _home := Vector2.ZERO
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _sec := 0.0           # 뛰어서 떠 있는 시간
var _high := 0.0
var _again := 0.0         # 다시 덮치기까지 남은 시간
var _chained := false     # 불타며 터져 옆으로 옮는지
var _spin := 1.0          # 맴도는 쪽


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	add_child(figure)
	figure.setup(ART[size], true)
	_home = position
	_breath = fmod(position.x * 0.017 + position.y * 0.011, 2.0)
	_spin = 1.0 if fmod(position.x, 2.0) < 1.0 else -1.0
	_become()


## 색과 크기를 정합니다. 맵 json 에는 {"color": "green", "size": "small"} 처럼 적습니다. setup 보다 먼저 불립니다.
func adorn(look: Dictionary) -> void:
	color = look.get("color", color)
	size = look.get("size", size)


func _become() -> void:
	rules = Rules.SLIME[size]
	hp = rules.hp
	radius = rules.radius
	head = 88.0 if size == "big" else 62.0
	core = 36.0 if size == "big" else 24.0
	budge = 5.0
	figure.dye(COLORS[color][0], COLORS[color][1], COLORS[color][2])
	_wait = randf_range(rules.pause[0], rules.pause[1])


func ambushable() -> bool:
	return false      # 모르고 있어도 한 번에 쓰러지지 않고, 늘 베인 만큼만 다칩니다


func queues() -> bool:
	return false      # 도적의 차례를 기다리지 않고, 저희끼리 Rules.JELLY.together 마리까지 덮칩니다


func roams() -> bool:
	return true


func overhead() -> bool:
	return state in ["hop", "strike", "apart"]


func can_be_hit() -> bool:
	return alive() and state not in ["apart", "swell"]


## 떨어질 자리는 날아가는 동안에도 보입니다.
func warning() -> bool:
	return state in ["warn", "strike"]


func ripe() -> float:
	var whole: float = rules.warn + rules.fly
	return clampf((t if state == "warn" else rules.warn + t) / whole, 0.0, 1.0)


func marks() -> Array[Dictionary]:
	return [{"facing": facing, "shape": "fan", "from": _to, "reach": rules.land, "arc": 360.0}]


func step(dt: float) -> void:
	step_body(dt)
	_wait = maxf(0.0, _wait - dt)
	_again = maxf(0.0, _again - dt)
	rested += dt
	_breath += dt
	var to := world.hero.position - position
	match state:
		"idle":
			if _wait <= 0.0:
				if awake and world.hero.alive():
					_think(to)
				else:
					_play()
		"hop", "strike", "apart":
			_soar()
		"warn":
			if t < rules.warn - rules.lock:
				facing = to.normalized()
				_to = world.settle(position + to.limit_length(rules.start * 1.15))
			else:
				locked = true
			if t >= rules.warn:
				_leap(_to, rules.fly, rules.high, "strike")
				Sound.play("slime_leap", -3.0 if size == "big" else -7.0)
		"rest":
			if t >= rules.splat:
				_settle_down()
		"stagger":
			if t >= rules.stagger and air <= 0.0:
				_settle_down()
		"flung":
			if air == 0.0 and t > 0.1:
				enter("stagger")
		"swell":
			if t >= Rules.JELLY.swell:
				_pop()
				return
	_show(0.0)


func _settle_down() -> void:
	locked = false
	_wait = randf_range(rules.pause[0], rules.pause[1])
	enter("idle")


## 아직 모르고 놉니다. 제자리 둘레에서 통통 튑니다. 멀리까지 쫓아갔다가 그만두었으면 튀어서 돌아갑니다.
func _play() -> void:
	if Rules.span(_home - position) > ROAM * 1.5:
		var way := _toward(_home)
		facing = Rules.screen(way).normalized()
		_leap(world.settle(position + Rules.screen(way) * float(rules.hop)), rules.hop_time, rules.hop_high, "hop")
		_wait = 0.08
		return
	var spot := _home + Rules.screen(Vector2.from_angle(randf() * TAU)) * randf_range(0.0, ROAM)
	if Rules.span(spot - position) > 12.0:
		facing = (spot - position).normalized()
	_leap(world.settle(spot), rules.hop_time, rules.hop_high * randf_range(0.7, 1.1), "hop")
	_wait = randf_range(0.5, 1.3)


## 멀면 다가가고, 가까우면 둘레를 맴돌다가, 틈이 나면 덮칩니다.
func _think(to: Vector2) -> void:
	facing = to.normalized()
	var d := Rules.span(to)
	if d <= rules.start and _again <= 0.0 and _may_pounce():
		locked = false
		_to = world.settle(world.hero.position)
		enter("warn")
		Sound.play("slime_squash", -7.0 if size == "big" else -10.0)
		return
	var way := Rules.ground(to).normalized()
	if d < float(rules.stand) * 0.7:
		way = way.rotated(PI + 0.7 * _spin)
	elif d < float(rules.stand) * 1.35:
		way = way.rotated(PI * 0.5 * _spin)
	elif world.open_line(position, world.hero.position):
		way = way.rotated(randf_range(-0.45, 0.45))
	else:
		way = _toward(world.hero.position)
	way = (way + Rules.ground(world.apart(self)) * 1.2).normalized()
	var spot := position + Rules.screen(way) * float(rules.hop)
	if world.settle(spot).distance_to(spot) > 24.0:      # 막힌 쪽이면 다음에는 반대로 맴돕니다
		_spin = -_spin
	_leap(world.settle(spot), rules.hop_time, rules.hop_high, "hop")


## goal 로 갈 때 튈 쪽(바닥의 단위 벡터). 턱이나 벽 너머면 돌아가는 길을 따릅니다.
func _toward(goal: Vector2) -> Vector2:
	var way := Rules.ground(goal - position).normalized()
	if world.open_line(position, goal):
		return way
	for spot: Vector2 in world.way_to(position, goal):
		if spot.distance_to(position) > rules.hop or not world.open_line(position, spot):
			break
		way = Rules.ground(spot - position).normalized()
	return way


func _may_pounce() -> bool:
	var busy := 0
	for foe in world.foes:
		if foe is WildSlime and foe.state in ["warn", "strike"]:
			busy += 1
	return busy < Rules.JELLY.together


## 지금 자리에서 to 까지 sec 초 동안 high 만큼 높이 떠서 갑니다.
func _leap(to: Vector2, sec: float, high: float, how: String) -> void:
	_from = position
	_to = to
	_sec = sec
	_high = high
	slide = Vector2.ZERO
	enter(how)
	if how == "hop":
		t = -GATHER      # 튀기 전에 살짝 웅크립니다


func _soar() -> void:
	var x := clampf(t / _sec, 0.0, 1.0)
	position = _from.lerp(_to, x)
	air = _high * 4.0 * x * (1.0 - x)
	air_speed = 0.0
	figure.position.y = -air
	if x < 1.0:
		return
	air = 0.0
	figure.position.y = 0.0
	if state == "strike":
		_crash()
		return
	if world.fighting or Rules.span(world.hero.position - position) < 700.0:
		Sound.play("slime_hop", -15.0 if size == "big" else -18.0, 0.14)
	_wait = maxf(_wait, randf_range(rules.pause[0], rules.pause[1]))
	enter("idle")


## 덮친 자리에 떨어졌습니다. 안에 있던 주인공은 맞고, 슬라임은 납작해져 잠깐 움직이지 못합니다. 주인공을 깔아뭉갰으면 도로 튕겨 납니다.
func _crash() -> void:
	locked = false
	_again = Rules.JELLY.again
	Sound.play("slime_land", -2.0 if size == "big" else -6.0)
	world.dust(position, 8 if size == "big" else 4)
	_drops(position, Vector2.ZERO, 7 if size == "big" else 4, 0.7)
	if size == "big":
		world.shake(3.0)
	var off := world.hero.position - position
	if Rules.span(off) < rules.land + world.hero.radius * 0.5 and world.hero.alive():
		var way := off if off.length() > 4.0 else facing
		world.hero_hit(rules.damage, way, 60.0)
		_leap(world.settle(position - way.normalized() * 86.0), 0.34, 56.0, "hop")
		t = 0.0
		_wait = rules.splat
		return
	enter("rest")


# --- 맞기 ---

func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	rested = 0.0
	awake = true
	flash()
	if wound in ["hot", "fire"]:
		_swell(wound == "fire")
		return
	hp = maxf(0.0, hp - damage)
	if hp > 0.0:
		Sound.play("slime_hurt", -6.0)
		if state == "strike":      # 날아오다 맞으면 그 자리에 떨어집니다
			air_speed = 0.0
		if heavy:
			air_speed = 260.0
		shove(way, push)
		enter("flung" if heavy else "stagger")
	elif size == "big":
		_split(way)
	else:
		_burst(way, 16)
		Sound.play("slime_pop", -5.0, 0.12)
		_vanish()


## 칼에 베여 둘로 갈라집니다. 벤 쪽의 양옆으로 튀어 나갑니다.
func _split(way: Vector2) -> void:
	_burst(way, 14)
	Sound.play("slime_split", -1.0)
	var side := Rules.ground(way).normalized().orthogonal()
	for hand: float in [-1.0, 1.0]:
		var half := world.join(kind, position + Rules.screen(side) * hand * 12.0, {"color": color, "size": "small"}) as WildSlime
		half.number = number      # 어미의 번호와 무리, 놀던 자리를 물려받습니다
		half.group = group
		half._home = _home
		half.apart(Rules.screen((side * hand + Rules.ground(way).normalized() * 0.45).normalized()))
	world.remarks.cue("split")      # 처음 갈라지는 것을 보고 동행이 외칩니다
	_vanish()


## 막 갈라져 나와 way 쪽으로 튀어 나갑니다.
func apart(way: Vector2) -> void:
	awake = true
	facing = (world.hero.position - position).normalized()
	_leap(world.settle(position + way * float(Rules.JELLY.apart_far)), Rules.JELLY.apart, Rules.JELLY.apart_high, "apart")
	_again = randf_range(0.7, 1.3)


func catch_fire(_sec: float) -> void:
	_swell(true)


## 불을 밟으면 바로 부풉니다. 크게 데는 것(scorch)이 따로 필요 없어 늘 false 입니다.
func tread_fire() -> bool:
	_swell(true)
	return false


func smolder(_dt: float) -> void:
	pass      # 몸에 불이 붙어 있을 틈 없이 터집니다


## 불에 데어 부풀어 오릅니다. chained 면 터질 때 옆의 슬라임에게 옮습니다.
func _swell(chained: bool) -> void:
	if not alive():
		return
	_chained = _chained or chained
	if state == "swell":
		return
	slide = Vector2.ZERO
	air_speed = 0.0
	locked = false
	enter("swell")
	Sound.play("slime_swell", -4.0)


func _pop() -> void:
	_burst(Vector2.ZERO, 30)
	world.freeze(0.035)
	world.shake(7.0 if size == "big" else 4.0)
	Sound.play("slime_burst", 0.0 if size == "big" else -4.0, 0.08)
	world.remarks.cue("burst")
	world.puff(position + Vector2(0, -core - air), 1.0 if size == "big" else 0.7, _tone(0.75, 1.25))
	if _chained:
		for foe: Bandit in world.foes.duplicate():
			if foe != self and foe is WildSlime and foe.alive() and Rules.span(foe.position - position) < Rules.JELLY.burst:
				(foe as WildSlime)._swell(true)
	_vanish()


## 그 자리에서 사라집니다. 갈라진 것은 이미 foes 에 들어가 있어, 싸움이 끝났는지 셀 때 함께 셉니다.
func _vanish() -> void:
	hp = 0.0
	enter("dead")
	world.remove(self)


func _burst(way: Vector2, count: int) -> void:
	_drops(position + Vector2(0, -core - air), way, count, 1.0)
	world.puddle(position, (34.0 if size == "big" else 21.0), _tone(0.95, 0.72))


## 몸의 빛깔의 방울이 튑니다.
func _drops(at: Vector2, way: Vector2, count: int, power: float) -> void:
	world.splash(at, way, count, power, [_tone(0.8, 1.0), _tone(1.0, 0.78), _tone(0.35, 1.25)])


func spatter(way: Vector2, count: int, power: float) -> void:
	_drops(position + Vector2(0, -core - air), way, maxi(4, count / 2), power)


## 몸의 빛깔. rich 는 채도, bright 는 밝기의 배수입니다.
func _tone(rich: float, bright: float) -> Color:
	var dye: Array = COLORS[color]
	return Color.from_hsv(dye[0] / 360.0, clampf(0.82 * dye[1] * rich, 0.0, 1.0), clampf(0.86 * dye[2] * bright, 0.0, 1.0))


# --- 보이는 것 ---

func _show(_moved: float) -> void:
	match state:
		"warn":      # 점점 납작해지다가, 뛰기 직전에는 부르르 떱니다
			var deep := int(t / rules.warn * 5.0)
			figure.position.x = roundf(sin(t * 60.0) * 1.5) if locked else 0.0
			figure.show_frame("hop", CROUCH[clampi(deep, 0, 2)] if not locked else CROUCH[2 - int(t * 16.0) % 2], facing)
		"hop", "strike", "apart":
			figure.position.x = 0.0
			if t < 0.0:
				figure.show_frame("hop", CROUCH[clampi(int((t + GATHER) / GATHER * 2.0), 0, 1)], facing)
			else:
				figure.show_frame("hop", FLY[clampi(int(t / _sec * FLY.size()), 0, FLY.size() - 1)], facing)
		"rest":
			figure.position.x = 0.0
			var x: float = t / rules.splat
			figure.show_frame("hop", LAND[0] if x < 0.4 else LAND[clampi(1 + int((x - 0.4) / 0.6 * 3.0), 1, 3)], facing)
		"stagger", "flung":
			figure.position.x = roundf(sin(t * 46.0) * 3.0 * (1.0 - clampf(t / rules.stagger, 0.0, 1.0)))
			figure.show_frame("hurt", clampi(int(t / rules.stagger * figure.columns("hurt")), 0, maxi(figure.columns("hurt") - 1, 0)), facing)
		"swell":
			var x := clampf(t / Rules.JELLY.swell, 0.0, 1.0)
			figure.position.x = roundf(sin(t * 80.0) * 2.0 * x)
			figure.light(0.25 + 0.75 * x)
			figure.show_frame("swell", clampi(int(x * figure.columns("swell")), 0, maxi(figure.columns("swell") - 1, 0)), facing)
		_:
			figure.position.x = 0.0
			figure.show_frame("idle", int(_breath * BREATH) % maxi(figure.columns("idle"), 1), facing)


## 떠 있을수록 그림자가 작아집니다.
func _draw() -> void:
	var wide: float = rules.radius * 1.35 * clampf(1.0 - air / 320.0, 0.5, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, wide, Color(0.03, 0.02, 0.05, 0.34 * clampf(1.0 - air / 400.0, 0.5, 1.0)))
