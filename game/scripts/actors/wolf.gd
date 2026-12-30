class_name Wolf
extends Beast
## 잿빛 늑대(Rules.WOLF). 안개의 가장자리를 맴돌다가 나서서 뛰어 물고, 내려앉아 숨을 고른 뒤 도로 물러납니다. 몇이 나설지와 에워싸기, 우두머리의 울음은 떼의 규칙(world/pack.gd)입니다.
## 벨 틈은 셋입니다: 뛰어 문 뒤 내려앉아 있는 동안(low), 함께 뛴 늑대끼리 부딪혀 비틀거리는 동안(reel. 칼이 더 들어감), 사람을 물고 끌고 가는 동안(drag. 한 대만 때리면 놓음).
## 체력이 다하면 죽지 않고 쓰러졌다가, 비틀비틀 일어나 안개 속으로 달아납니다.
## 체력이 절반 아래로 떨어지면 한 번은 안개 속으로 달아나 상처를 핥다가 돌아옵니다(nurse).
## 상태: idle 맴돎, stalk 뛸 자리로 다가감, warn 웅크림, veer 뛰지 않고 옆으로 돎(속임), strike 뛰어 묾(곁의 사람은 제자리에서 묾), low 내려앉음, hop 깡충 물러남, drag 끌고 감, howl 울부짖음, stagger 맞아 움찔함, reel 비틀거림, dead 쓰러졌다가 달아남.
## 그림은 assets/characters/wolf/<동작>.png 이고, 칸마다 두 눈의 자리는 eyes.json 입니다. 안개에 묻혀 있을 때는 눈만 빛납니다.

const FOOT := Vector2(128, 196)
const EYES := "res://assets/characters/wolf/eyes.json"
const GLOW := {false: Color("4fb8ff"), true: Color("ffab2e")}      # 눈빛. 늙은 우두머리는 호박색입니다
const LAPS := {"run": 210.0, "prowl": 116.0}      # 한 바퀴에 가는 거리
const BITES := "res://assets/characters/wolf/jaws.json"      # 끌고 가는 장마다의 이빨의 자리(tug)와, 끌려가는 그림의 줄마다 물린 발목의 자리(ankle). tools/art/caught_sheets.py
const LEAP_HIGH := 24.0
## 쓰러지고, 누워 있고, 일어나고, 달아나며 사라지는 시간.
const BEATEN := {"fall": 0.62, "lie": 0.8, "rise": 0.5, "run": 1.2}

static var _eyes := {}
static var _bites := {}

## 늙은 우두머리인지(적의 줄의 {"old": true}).
var old := false
## 장면이 숨겨 둔 늑대인지. 그동안에는 눈도 그림도 보이지 않고, 그 자리에서 덤비지도 맞지도 부딪히지도 않습니다. false 로 바꾸면 안개 속에 두 눈이 켜집니다. 싸움이 시작되면 저절로 풀립니다.
var shut := false:
	set(value):
		shut = value
		visible = not shut and not away
		if world != null and world.mist != null and shut:
			world.mist.eyes(self, [])
		elif not shut and figure.shown[0] != "":
			_show(0.0)
## 함께 뛰는 무리(Pack._surround 의 표). 혼자면 비어 있습니다.
var gang := {}
## 떨어져 있는 사람을 끌고 가려고 나섰는지(Pack._snatch). 조금만 떨어져 있어도 물고 가고, 동료가 잘 읽지 못합니다.
var greedy := false
var _met := false         # 맴돌기 시작했는지
var _hurry := false       # 맴도는 자리로 달려가는 중인지
var _stare := 0.0         # 멈춰 서서 노려보는 남은 시간(음수면 다음에 멈출 때까지)
var _snarl := 0.0         # 곁을 지나는 고블린에게 이를 드러내는 남은 시간
var _feints := false      # 이번에는 속일 셈인지
var _twice := false       # 내려앉자마자 한 번 더 뛸 셈인지
var _snapping := false    # 뛰지 않고 제자리에서 무는 중인지
var _snap_in := 1.0
var _bolt_in := 0.0       # 다시 깡충 물러날 수 있을 때까지
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _far := 0.0
var _stung := {}
var _rest := 0.0          # 내려앉아 있을 시간
var _worn := 0.0          # 웅크리는 동안 맞은 만큼
var _drift := Vector2.ZERO      # 노리는 사람이 가고 있는 빠르기. 가는 앞을 질러 뜁니다
var _was := Vector2.INF
var _nursed := false      # 이미 한 번 달아나 상처를 핥고 왔는지
var _hits := 0            # 물러나지 못하고 잇달아 맞은 횟수
var _catch: Fellow        # 물고 끌고 가는 사람
var _tow_way := Vector2.ZERO
var _tow_in := 0.0
var _chew_in := 0.0
var _howl_in := 0.0
var _lap := 0.0
var _road: Array[Vector2] = []
var _road_in := 0.0
var _flee_way := Vector2.ZERO


func adorn(look: Dictionary) -> void:
	super(look)
	old = look.get("old", false) or look.get("color", "") == "old"


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = Rules.WOLF
	if old:
		rules = rules.merged({"hp": rules.old.hp, "damage": rules.old.damage}, true)
	hp = rules.hp
	radius = rules.radius
	head = 112.0
	core = 46.0
	add_child(figure)
	figure.foot = FOOT
	figure.setup("wolf", true)
	figure.outline()
	if old:
		figure.hoar(1.0)
	var luck := fmod(position.x * 0.37 + position.y * 0.61, 1.0)
	_breath = luck * 3.0
	_stare = -1.0 - luck * 2.0
	_howl_in = rules.old.first
	if _eyes.is_empty() and FileAccess.file_exists(EYES):
		_eyes = JSON.parse_string(FileAccess.get_file_as_string(EYES))
	if _bites.is_empty():
		_bites = JSON.parse_string(FileAccess.get_file_as_string(BITES))


# --- 밖에서 묻는 것 ---

## 굴의 어둠에서 at 으로 뛰어나와 떼에 섞입니다(Pack 의 more).
func burst(at: Vector2) -> void:
	awake = true
	_hurry = true
	march = [at]
	march_pace = rules.speed
	facing = (at - position).normalized()
	modulate = Color(0.16, 0.16, 0.22)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.4)
	Sound.play("wolf_growl" if Sound.has("wolf_growl") else "warn", -3.0, 0.1)


## 사람들 앞에 나서 있는지. 한꺼번에 나서는 수를 셀 때 봅니다.
func hunting() -> bool:
	return state in ["stalk", "warn", "veer", "strike"]


## 물결에 나서서 아직 물러나지 않았는지. 곁에 온 사람을 제자리에서 무는 것은 물결이 아닙니다.
func charging() -> bool:
	return not _snapping and (hunting() or state == "low")


## 멀리서 맴돌기만 하는지.
func lurking() -> bool:
	return alive() and state in ["idle", "hop", "nurse"]


## 사람을 물고 끌고 가는 중이면 그 사람, 아니면 null.
func dragging() -> Fellow:
	return _catch if state == "drag" else null


func howling() -> bool:
	return state == "howl"


## 끌고 가는 사람의 발목을 문 이빨이 지금 그려진 자리(맵의 px).
func jaws() -> Vector2:
	var on: bool = figure.shown[0] == "tug"      # 막 문 순간에는 아직 끄는 그림이 아닙니다
	var at: Array = _bites.tug[figure.shown[1] if on else figure.row("tug", facing)][figure.shown[2] if on else 0]
	return position + figure.position + Vector2(at[0], at[1]) - FOOT


## 끌려가는 그림의 row 째 줄에서, 물린 발목의 자리(칸의 px).
static func ankle(row: int) -> Vector2:
	return Vector2(_bites.ankle[row][0], _bites.ankle[row][1])


## 일행에게서 떨어진 사람일수록 가까운 것으로 칩니다. 무리의 앞에 선 주인공도 조금 더 봅니다.
func taste(who: Node2D) -> float:
	return -(float(rules.hero) if who == world.hero else 0.0) - clampf(world.party.pack.alone(who) - float(rules.flock), 0.0, 420.0) * float(rules.stray)


func sly() -> float:
	return rules.sly if greedy else 1.0


## 맴도는 늑대는 아직 아무도 노리지 않습니다.
func rivals(who: Node2D) -> int:
	return world.party.pack.out(who, self)


func overhead() -> bool:
	return shut or state in ["strike", "hop"] and not _snapping


func can_be_hit() -> bool:
	return super() and not shut


func soak(damage: float) -> float:
	return damage * (float(rules.gap_cut) if gap > 0.0 else 1.0)


func warning() -> bool:
	return state == "warn" or state == "strike"


func _now() -> Dictionary:
	return rules.snap if _snapping else rules


func ripe() -> float:
	return clampf(t / float(_now().warn), 0.0, 1.0) if state == "warn" else 1.0


func left() -> float:
	return maxf(0.0, float(_now().warn) - t) if state == "warn" else 0.0


func lands(who: Node2D) -> float:
	if _snapping or state != "warn":
		return left()
	return left() + float(rules.dive) * clampf(Rules.span(who.position - position) / maxf(_far, 1.0), 0.0, 1.0)


func nears(who: Node2D) -> float:
	if _snapping:
		return left() if state == "warn" or not _struck else INF
	var pace := float(rules.dive) / maxf(_far, 1.0)      # 1px 을 가는 데 걸리는 시간
	var ahead := float(rules.wide) * 0.5 + 8.0           # 몸의 앞이 먼저 닿습니다
	if state != "strike":
		return maxf(0.0, lands(who) - ahead * pace)
	var gone := Rules.span(position - _from)
	var far := Rules.span(who.position - _from)
	return INF if far < gone - ahead else maxf(0.0, far - gone - ahead) * pace


func marks() -> Array[Dictionary]:
	if not warning():
		return []
	if _snapping:
		return [{"facing": facing, "shape": "fan", "from": position, "reach": rules.snap.reach, "arc": rules.snap.arc}]
	return [{"facing": facing, "shape": "lane", "from": _from if state == "strike" else position, "near": 0.0, "far": _far + float(rules.wide) * 0.5, "wide": rules.wide}]


func deed() -> String:
	return "snap" if _snapping else "leap"


# --- 하는 일 ---

func step(dt: float) -> void:
	if shut and awake:
		shut = false
	if not shut:
		super(dt)


func _live(dt: float) -> void:
	_bolt_in -= dt
	_snap_in -= dt
	_snarl -= dt
	air = 0.0
	match state:
		"idle":
			if awake and prey != null:
				_circle(dt)
		"stalk":
			_close_in(dt)
		"warn":
			_crouch(dt)
		"veer":
			_veer(dt)
		"strike":
			if _snapping:
				_bite_down()
			else:
				_fly()
		"low":
			if t >= _rest:
				_leave()
			elif not _snapping and t > float(rules.blind) and _bolt_in <= 0.0 and _sees_heavy():      # 느린 대검은 보고 피합니다. 내려앉을 자리에 미리 휘둘러 두면 맞습니다
				_bolt(world.hero.position)
		"hop":
			var x := clampf(t / float(rules.hop_time), 0.0, 1.0)
			position = _from.lerp(_to, x * (2.0 - x))
			air = 20.0 * 4.0 * x * (1.0 - x)
			if x >= 1.0:
				if world.party.pack.holds(gang) and world.party.up(prey):      # 차례를 기다리다가 물러났으면 도로 제자리에 섭니다
					enter("stalk")
				else:
					_leave()
		"drag":
			_tow(dt)
		"howl":
			_howl(dt)
		"nurse":
			_nurse(dt)
		"stagger":
			if t >= rules.stagger:
				if _hits >= int(rules.grit) and _bolt_in <= 0.0:
					_bolt(world.hero.position)
				else:
					_leave()
		"reel":
			if gap <= 0.0:
				_leave()
		"dead":
			_slink(dt)
	air_speed = 0.0
	figure.position.y = -air
	if _dizzy:
		_dizzy.follow(head + 8.0, gap if state == "reel" else 0.0, dt)


## 하던 것을 마치고 물러나 다시 맴돕니다.
func _leave() -> void:
	gang = {}
	greedy = false
	_feints = false
	_twice = false
	_snapping = false
	_struck = false
	locked = false
	_hits = 0
	_hurry = true
	seat = Pack.side(world.party.pack.hub(), position)
	enter("idle")


## 사람들의 둘레를 맴돕니다. 떼가 나눠 준 자리(Pack.post)로 벌려 서서 함께 돌고, 이따금 멈춰 서서 노려보며, 다가오는 사람은 물거나 피합니다.
func _circle(dt: float) -> void:
	var pack := world.party.pack
	var near := _nearest()
	if near == null or _shies(near):
		return
	if old:
		_howl_in -= dt
		if _howl_in <= 0.0 and pack.wolves().size() > 2 and Rules.span(near.position - position) > 200.0:
			enter("howl")
			Sound.play("wolf_howl" if Sound.has("wolf_howl") else "brute_groan", 0.0, 0.0)
			return
	var hub := pack.hub()
	if not _met:
		_met = true
		seat = Pack.side(hub, position)
	var off := angle_difference(seat, pack.post(self))
	_stare -= dt
	if _stare < -2.6:
		_stare = randf_range(0.5, 1.1)
	if not _hurry and _stare > 0.0 and absf(off) < 0.4:
		_turn_to(near.position - position, 7.0 * dt)
		return
	var far := pack.room(seat)
	var lap := float(rules.speed) / maxf(far, 200.0) * dt      # 달려서 이 프레임에 돌 수 있는 각도
	var slow: float = lap * rules.prowl
	seat += clampf(off, -lap if off < -0.3 else -slow, lap if off > 0.3 else slow)
	var spot := world.settle(hub + Rules.screen(Vector2.from_angle(seat)) * far)
	var gone := position.distance_to(spot)
	if gone > 150.0:
		_hurry = true
	elif gone < 40.0:
		_hurry = false
	_go(dt, spot, 1.0 if _hurry else maxf(rules.prowl, minf(gone / 90.0, 1.0)))


## 가장 가까이 선 사람. 없으면 null.
func _nearest() -> Node2D:
	var best: Node2D
	var least := INF
	for who in world.party.people():
		var d := Rules.span(who.position - position)
		if d < least:
			least = d
			best = who
	return best


## 다가온 사람을 물거나, 느리게 젖히는 대검을 보고 깡충 물러납니다. 그랬으면 true.
func _shies(near: Node2D) -> bool:
	if _bolt_in <= 0.0 and _sees_heavy():
		_bolt(world.hero.position)
		return true
	if Rules.span(near.position - position) > rules.shy:
		return false
	var pack := world.party.pack
	if _snap_in <= 0.0 and pack.cowed <= 0.0 and pack.out() < int(rules.most) and pack.out(near) < int(rules.on_one) and world.party.clear_of(self, near, rules.snap.warn):
		prey = near
		_snapping = true
		_snap_in = randf_range(rules.snap.every[0], rules.snap.every[1])
		_brace()
		return true
	if _bolt_in <= 0.0:
		_bolt(near.position)
		return true
	return false


## 주인공이 느린 대검을 젖히고 있고, 그 끝이 닿을 자리인지.
func _sees_heavy() -> bool:
	var hero := world.hero
	if hero.state != "attack" or not hero.has_fire():
		return false
	var blow: Dictionary = hero.blows[hero.stage]
	return hero.t > 0.08 and hero.t < blow.hit - 0.12 and Rules.span(hero.position - position) < blow.reach + 40.0


## at 에서 멀어지는 쪽의 트인 데로 깡충 물러납니다.
func _bolt(at: Vector2) -> void:
	var out := Rules.ground(position - at)
	out = out.normalized() if out != Vector2.ZERO else Vector2.DOWN
	_bolt_in = rules.wary
	_from = position
	_to = position
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var to := position + Rules.screen(out.rotated(turn)) * float(rules.hop)
		if world.free_line(position, to):
			_to = to
			break
	if at != position:
		facing = (at - position).normalized()
	enter("hop")
	world.dust(position, 4)
	Sound.play("roll", -12.0, 0.15)


## spot 으로 갑니다. 물건에 막히면 돌아가는 길을 찾습니다.
func _go(dt: float, spot: Vector2, pace: float) -> void:
	if position.distance_to(spot) < 6.0:
		return
	_road_in -= dt
	if world.free_line(position, spot):
		_road.clear()
	elif _road.is_empty() or _road_in <= 0.0:
		_road_in = 0.4
		_road = world.way_to(position, spot)
	while _road.size() > 1 and position.distance_to(_road[0]) < 18.0:
		_road.pop_front()
	var next: Vector2 = spot if _road.is_empty() else _road[0]
	var way := (next - position).normalized() + world.apart(self) * 0.8
	_turn_to(way, 11.0 * dt)
	position = world.settle(position + way.limit_length(1.0) * float(rules.speed) * pace * dt, true)


# --- 나서기 ---

## 이제 나섭니다(Pack 의 물결). gang_ 은 함께 뛰는 무리의 표이고 혼자면 null 입니다. feints 면 한 번 속입니다.
func hunt(gang_: Variant, feints: bool) -> void:
	gang = gang_ if gang_ != null else {}
	_feints = feints
	_twice = gang.is_empty() and not feints and randf() < rules.twice
	_snapping = false
	enter("stalk")


## 뛸 자리로 다가갑니다. 무리로 나섰으면 모두 제자리에 설 때까지 기다렸다가 함께 웅크립니다.
func _close_in(dt: float) -> void:
	if not world.party.up(prey) or t > (2.6 if not gang.get("turns", false) else float(rules.siege) + 1.0):
		_leave()
		return
	gang.t = float(gang.get("t", 0.0))
	var angle := Rules.ground(position - prey.position).angle()
	if gang.get("turns", false):
		_wait_turn(dt)
		return
	var together: bool = gang.has("wolves")
	if together:
		angle = float(gang.base) + TAU * (gang.wolves as Array).find(self) / (gang.wolves as Array).size()
	var d := Rules.span(prey.position - position)
	var fit: bool = d > rules.near and d < rules.reach and world.open_line(position, prey.position)
	if together:
		fit = fit and absf(angle_difference(angle, Rules.ground(position - prey.position).angle())) < 0.5
		if gang.wolves[0] == self:
			gang.t += dt
		if fit:
			gang.ready[self] = true
		else:
			gang.ready.erase(self)
		if t > rules.gather or (gang.wolves as Array).all(func(one: Variant) -> bool: return not is_instance_valid(one) or one.state != "stalk" or gang.ready.has(one)):
			gang.go = true
		if not gang.go:
			fit = false
		elif not fit:      # 때를 놓쳤습니다
			_leave()
			return
	if fit and world.party.clear_of(self, prey, float(rules.warn) + float(rules.dive) * 0.6):
		_brace()
		return
	var spot := world.settle(Pack.stand(prey, angle))
	if position.distance_to(spot) > 14.0:
		_go(dt, spot, 1.0)
	else:
		_turn_to(prey.position - position, 9.0 * dt)


## 한 사람을 에워싸고 돌며 차례를 기다립니다(차례는 Pack._conduct 가 정함). 차례가 되면 뛰고, 코앞까지 온 사람은 그 자리에서 물며, 대검을 치켜드는 것을 보면 깡충 물러났다가 돌아옵니다.
func _wait_turn(dt: float) -> void:
	if _bolt_in <= 0.0 and _sees_heavy():
		_bolt(world.hero.position)
		return
	var angle := float(gang.base) + TAU * (gang.wolves as Array).find(self) / (gang.wolves as Array).size()
	var spot := world.settle(Pack.stand(prey, angle, true))
	var gone := position.distance_to(spot)
	var d := Rules.span(prey.position - position)
	if gone < 60.0:
		gang.ready[self] = true
	if gang.next == self:
		if d > rules.near and d < rules.reach and world.open_line(position, prey.position) and world.party.clear_of(self, prey, float(rules.warn) + float(rules.dive) * 0.6):
			gang.from = prey.position
			_brace()
			return
		if d <= rules.near and _snap_in <= 0.0 and world.party.clear_of(self, prey, rules.snap.warn):
			_snapping = true
			_snap_in = randf_range(rules.snap.every[0], rules.snap.every[1])
			gang.from = prey.position
			_brace()
			return
	_go(dt, spot, 1.0 if gone > 70.0 else rules.prowl)


## 겨누며 웅크립니다.
func _brace() -> void:
	_worn = 0.0
	_was = Vector2.INF
	_drift = Vector2.ZERO
	_struck = false
	_stung.clear()
	aim()
	Sound.play("wolf_growl" if Sound.has("wolf_growl") else "warn", -5.0, 0.12)


func _crouch(dt: float) -> void:
	var now := _now()
	var to := prey.position - position if world.party.up(prey) else facing
	if not _snapping and world.party.up(prey):      # 가고 있는 사람은 앞질러 겨눕니다. 예고를 보고 멈추거나 돌아서면 빗나갑니다
		if _was != Vector2.INF:
			_drift = _drift.lerp(((prey.position - _was) / dt).limit_length(300.0), minf(1.0, 8.0 * dt))
		_was = prey.position
		to += _drift * float(rules.lead)
	locked = t >= float(now.warn) - float(now.lock)
	if not locked:
		if to != Vector2.ZERO:
			facing = to.normalized()
		_far = clampf(Rules.span(to) + float(rules.over), 170.0, rules.far)
		_far = _room(Rules.screen(Rules.ground(facing).normalized()), _far)
	if _feints and t >= rules.feint_at:
		_slip_aside()
	elif t >= now.warn:
		_from = position
		_to = world.settle(_from + Rules.screen(Rules.ground(facing).normalized()) * _far)
		enter("strike")
		if not _snapping:
			world.dust(position, 6)
		Sound.play("wolf_snarl" if Sound.has("wolf_snarl") else "goblin_dash", -3.0 if not _snapping else -6.0, 0.1)


## way 쪽으로 far 만큼 뛸 수 있는지. 벽에 막히거나 내려설 자리에 물건이 있으면 그 앞까지로 줄입니다. 바닥에 보이는 길에서 벗어나 떨어지지 않습니다.
func _room(way: Vector2, far: float) -> float:
	far = world.clear_way(position, way, far)
	while far > 60.0:
		var at := position + way * far
		if world.settle(at).distance_to(at) < 5.0:
			break
		far -= 16.0
	return far


## 속였습니다. 노리는 사람의 둘레를 따라 옆으로 달려가 다시 웅크립니다.
func _slip_aside() -> void:
	_feints = false
	locked = false
	var off := Rules.ground(position - prey.position)
	var far := clampf(off.length(), float(rules.near) + 40.0, float(rules.reach) - 40.0)
	var side := 1.0 if randf() < 0.5 else -1.0
	_from = position
	_to = position
	for turn: float in [side, -side]:
		var to := prey.position + Rules.screen(off.normalized().rotated(turn * float(rules.veer) / far)) * far
		if world.free_line(position, to):
			_to = to
			break
	enter("veer")
	world.dust(position, 5)
	Sound.play("roll", -10.0, 0.15)


func _veer(dt: float) -> void:
	var x := clampf(t / float(rules.veer_time), 0.0, 1.0)
	position = _from.lerp(_to, x)
	_turn_to(_to - _from, 20.0 * dt)
	if x < 1.0:
		return
	if not world.party.up(prey):
		_leave()
	elif t > 1.2 or world.party.clear_of(self, prey, float(rules.warn) + float(rules.dive) * 0.6):
		facing = (prey.position - position).normalized() if prey.position != position else facing
		_worn = 0.0
		_was = Vector2.INF
		_drift = Vector2.ZERO
		_stung.clear()
		locked = false
		enter("warn")
		Sound.play("wolf_growl" if Sound.has("wolf_growl") else "warn", -5.0, 0.12)


## 한 줄로 길게 뛰어 지나가는 길에 있는 사람을 뭅니다.
func _fly() -> void:
	var x := clampf(t / float(rules.dive), 0.0, 1.0)
	position = _from.lerp(_to, x)
	air = LEAP_HIGH * 4.0 * x * (1.0 - x)
	for who in bite({"shape": "lane", "from": position, "facing": facing, "near": 0.0, "far": float(rules.wide) * 0.5, "wide": rules.wide}, rules.damage, rules.push, position - facing * 40.0, _stung):      # 바닥에 보이는 길의 안에서만 물립니다
		_stung[who] = true
		Sound.play("wolf_bite" if Sound.has("wolf_bite") else "hit", -4.0, 0.1)
		if _carries_off(who) and (who as Fellow).standing():
			_grab(who)
			return
	if _bumps():
		return
	if x >= 1.0:
		locked = false
		world.dust(position, 5)
		if _twice and world.party.up(prey) and Rules.span(prey.position - position) < rules.reach and world.party.clear_of(self, prey, float(rules.warn) + float(rules.dive) * 0.6):      # 내려앉자마자 돌아서서 한 번 더 뜁니다
			_twice = false
			facing = (prey.position - position).normalized() if prey.position != position else facing
			_brace()
			return
		_rest = rules.low
		enter("low")


## 함께 뛴 늑대끼리 아무도 물지 못하고 마주치면, 둘 다 부딪혀 비틀거립니다.
func _bumps() -> bool:
	if not _stung.is_empty():
		return false
	for one: Variant in gang.get("wolves", []):
		if not is_instance_valid(one) or one == self or one.state not in ["strike", "reel"] or not one._stung.is_empty() or one.position.distance_to(position) > 54.0:
			continue
		var way: Vector2 = (position - one.position).normalized() if position != one.position else -facing
		world.sparks((position + one.position) * 0.5 + Vector2(0, -core), Vector2.UP, 14, 0.9)
		world.shake(4.0)
		Sound.play("wolf_yelp" if Sound.has("wolf_yelp") else "goblin_yelp", -4.0, 0.12)
		Sound.play("fall", -6.0, 0.1)
		for wolf: Wolf in [self, one]:
			if wolf.state != "reel":
				wolf.open_up(rules.daze, true, way if wolf == self else -way)
		return true
	return false


## 제자리에서 고개를 휘둘러 뭅니다.
func _bite_down() -> void:
	if not _struck and t >= 0.03:
		_struck = true
		if not bite(marks()[0], rules.snap.damage, rules.snap.push, position).is_empty():
			Sound.play("wolf_bite" if Sound.has("wolf_bite") else "hit", -6.0, 0.1)
	if t >= rules.snap.strike:
		locked = false
		_rest = rules.snap.rest
		enter("low")


# --- 끌고 가기 ---

## 뛰어든 채 who 의 발목을 물고, 그 자리에서 바로 끌기 시작합니다. 문 사람은 늑대의 반대쪽으로 넘어집니다.
func _grab(who: Fellow) -> void:
	locked = false
	_catch = who
	_twice = false
	position = world.settle(who.position - Vector2(0, 16) - (jaws() - position - figure.position), true)
	_chew_in = rules.chew
	_tow_in = 0.0
	enter("drag")
	world.dust(position, 5)
	who.seize(self)


## 문 사람을 끌고 갈지: 일행에게서 떨어져 있는 토비나 에일라이고, 다른 늑대가 끌고 가는 중이 아닐 때만입니다. 리드는 제 칼로 뿌리칩니다.
func _carries_off(who: Node2D) -> bool:
	return (who is Fellow and (who as Fellow).id != "reed" and (who as Fellow).standing() and world.party.pack.alone(who) > float(rules.pluck if greedy else rules.alone)
			and not world.party.pack.wolves().any(func(one: Wolf) -> bool: return one != self and (one.state == "drag" or one._catch != null)))


## 사람들에게서 멀어지는 쪽으로 뒷걸음질 치며 끌고 갑니다. 다 끌고 갔으면 그 사람이 주저앉습니다.
func _tow(dt: float) -> void:
	if _catch == null or _catch.captor != self or not world.party.people().any(func(who: Node2D) -> bool: return who != _catch):
		_let_go()
		_leave()
		return
	if t >= rules.drag:
		var who := _catch
		_catch = null
		who.give_in()
		_leave()
		return
	_tow_in -= dt
	if _tow_in <= 0.0:
		_tow_in = 0.3
		var most := -INF
		for i in 12:
			var way := Rules.screen(Vector2.from_angle(TAU * i / 12.0))
			var room := world.walk_way(position, way, 130.0)
			var least := INF
			for who in world.party.people():
				if who != _catch:
					least = minf(least, Rules.span(position + way * minf(room, 80.0) - who.position))
			var worth := least + minf(room, 90.0) * 1.4 + way.dot(_tow_way) * 30.0
			if worth > most:
				most = worth
				_tow_way = way
	var before := position
	air = move_toward(air, 0.0, 420.0 * dt)      # 뛰어든 높이에서 내려섭니다
	position = world.settle(position + _tow_way * float(rules.tow) * dt, true)
	_turn_to(-_tow_way, 6.0 * dt)
	_catch.hauled(jaws(), -facing)
	_lap += before.distance_to(position)
	_chew_in -= dt
	if _chew_in <= 0.0:
		_chew_in = rules.chew
		_catch.bleed(rules.chew_damage)


func _let_go() -> void:
	if _catch != null and _catch.captor == self:
		_catch.let_go()
	_catch = null


# --- 울부짖기 ---

func _howl(dt: float) -> void:
	_turn_to(world.party.pack.hub() - position, 4.0 * dt)
	if t > 0.35 and int(t / 0.24) != int((t - dt) / 0.24):
		world.howl(position + Vector2(facing.x * 62.0, -104.0), Vector2(facing.x * 0.6, -1.0).normalized())
	if t >= rules.old.howl:
		_howl_in = randf_range(rules.old.every[0], rules.old.every[1])
		world.party.pack.rouse()
		_leave()


# --- 맞고 달아나기 ---

## 체력이 절반 아래로 떨어지면 한 번은 안개 속 깊이 달아나 상처를 핥다가 돌아옵니다. 싸울 늑대가 둘은 더 남아 있을 때만입니다.
func _breaks_off() -> bool:
	return not _nursed and not old and hp < float(rules.hp) * float(rules.hurt) and world.party.pack.wolves().filter(func(one: Wolf) -> bool: return one != self and one.state != "nurse").size() >= 2


func _nurse(dt: float) -> void:
	if t >= _rest:
		_leave()
		return
	var hub := world.party.pack.hub()
	var way := Rules.ground(position - hub).normalized()
	var spot := world.settle(hub + Rules.screen(way) * (world.party.pack.ring(hub, way) + 150.0))
	if position.distance_to(spot) > 24.0:
		_go(dt, spot, 1.3 if t < 1.6 else rules.prowl)
	else:
		_turn_to(hub - position, 6.0 * dt)


func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	_worn = _worn + soak(damage) if state == "warn" else 0.0
	super(damage, way, push, heavy)


func open_up(sec: float, stun: bool, way: Vector2) -> void:
	_let_go()
	_feints = false
	_snapping = false
	super(sec, stun, way)


func flinch(way: Vector2, push: float, heavy: bool) -> void:
	if state == "reel":      # 비틀거리는 동안에는 맞아도 그대로입니다
		shove(way, minf(push, 26.0))
		return
	if state == "strike" and not _snapping:      # 이미 뛰어오른 몸은 멈추지 않습니다
		return
	if state == "warn" and not heavy and _worn < float(rules.steady):
		return
	if state == "nurse" or (world.party.by_mate() and state not in ["warn", "howl", "drag"] and not _breaks_off()):      # 동료의 칼과 화살에는 밀리기만 합니다. 붙들어 두고 베는 것은 주인공의 몫입니다
		shove(way, minf(push, 30.0))
		return
	if state == "howl":
		_howl_in = randf_range(rules.old.every[0], rules.old.every[1]) * 0.7
		Sound.play("wolf_yelp" if Sound.has("wolf_yelp") else "goblin_yelp", -1.0, 0.08)
	elif state == "drag" or randf() < 0.4:
		Sound.play("wolf_yelp" if Sound.has("wolf_yelp") else "goblin_yelp", -7.0, 0.15)
	_let_go()
	gang = {}
	_feints = false
	_snapping = false
	locked = false
	if _breaks_off():
		_nursed = true
		_rest = randf_range(rules.nurse[0], rules.nurse[1])
		shove(way, minf(push, 90.0))
		enter("nurse")
		Sound.play("wolf_yelp" if Sound.has("wolf_yelp") else "goblin_yelp", -2.0, 0.1)
		return
	_hits += 1
	shove(way, minf(push, 130.0 if heavy else 64.0))
	if way != Vector2.ZERO:
		facing = -way.normalized()
	enter("stagger")


## 고블린의 돌멩이에 맞았습니다. 다치지는 않지만 하던 것을 놓칩니다.
func pelt(way: Vector2) -> void:
	flash()
	Sound.play("wolf_yelp" if Sound.has("wolf_yelp") else "goblin_yelp", -3.0, 0.12)
	flinch(way, 40.0, true)


## 고블린 at 이 near 안으로 지나가면 이를 드러내고 으르렁거립니다. 맴도는 동안에만이고, 으르렁거렸으면 true.
func snarls_at(at: Bandit, near: float) -> bool:
	if not alive() or not awake or state != "idle" or Rules.span(at.position - position) > near:
		return false
	_stare = 0.8
	_hurry = false
	_snarl = 0.7
	if at.position != position:
		facing = (at.position - position).normalized()
	Sound.play("wolf_growl" if Sound.has("wolf_growl") else "warn", -4.0, 0.1)
	return true


func fall(way: Vector2, push: float) -> void:
	_let_go()
	gang = {}
	super(way, push)
	shove(way, minf(push, 110.0))
	world.dust(position, 6)
	Sound.play("wolf_yelp" if Sound.has("wolf_yelp") else "goblin_yelp", -3.0, 0.12)
	if old:
		world.party.pack.lose_elder()


## 떼를 다 잃었습니다. 싸우지 않고 꼬리를 내린 채 달아납니다.
func lose_heart() -> void:
	hp = 0.0
	super.fall(Vector2.ZERO, 0.0)
	t = BEATEN.fall + BEATEN.lie + BEATEN.rise
	Sound.play("wolf_whine" if Sound.has("wolf_whine") else "goblin_yelp", -5.0, 0.1)


## 쓰러져 누웠다가 비틀비틀 일어나, 꼬리를 내리고 사람들에게서 멀어지며 사라집니다.
func _slink(dt: float) -> void:
	var run: float = t - BEATEN.fall - BEATEN.lie - BEATEN.rise
	if run < 0.0:
		return
	if _flee_way == Vector2.ZERO:
		var most := -INF
		var away := Rules.ground(position - world.party.pack.hub()).normalized()
		for i in 12:
			var way := Vector2.from_angle(TAU * i / 12.0)
			var worth := way.dot(away) + world.walk_way(position, Rules.screen(way), 300.0) / 200.0
			if worth > most:
				most = worth
				_flee_way = way
	_turn_to(Rules.screen(_flee_way), 9.0 * dt)
	position = world.settle(position + Rules.screen(_flee_way) * float(rules.speed) * 0.7 * dt, true)
	figure.modulate.a = clampf((BEATEN.run - run) / 0.7, 0.0, 1.0)
	if run > BEATEN.run:
		world.remove(self)


# --- 보이기 ---

func _part(motion: String, from: int, to: int, x: float) -> void:
	figure.show_frame(motion, from + clampi(int(x * (to - from + 1)), 0, to - from), facing)


func _show(moved: float) -> void:
	figure.position.x = 0.0
	match state:
		"warn":
			if _snapping:
				_part("snap", 0, 1, ripe())
			elif t < 0.16:
				_part("aim", 0, 1, t / 0.16)
			else:
				figure.show_frame("aim", 2 + int(t * 11.0) % 2, facing)
			if locked:
				figure.position.x = roundf(sin(t * 75.0))
		"strike":
			if _snapping:
				figure.show_frame("snap", 2, facing)
			else:
				var x: float = t / rules.dive
				figure.show_frame("leap", 0 if x < 0.1 else 1 if x < 0.25 else 2 if x < 0.5 else 3 if x < 0.78 else 4, facing)
		"low":
			if _snapping:
				_part("snap", 3, 5, t / _rest)
			elif t < 0.34:
				figure.show_frame("leap", 4 if t < 0.09 else 5, facing)
			else:
				figure.show_frame("idle", int(_breath * 9.0) % maxi(figure.columns("idle"), 1), facing)
		"hop":
			var x: float = t / rules.hop_time
			figure.show_frame("leap", 1 if x < 0.2 else 2 if x < 0.7 else 5, facing)
		"drag":
			figure.show_frame("tug", int(_lap / 20.0) % maxi(figure.columns("tug"), 1), facing)
		"howl":
			if t < 0.35:
				_part("howl", 0, 2, t / 0.35)
			else:
				figure.show_frame("howl", 3 + int(t * 8.0) % 4, facing)
		"stagger":
			figure.position.x = roundf(sin(t * 50.0) * 2.0 * (1.0 - t / float(rules.stagger)))
			_part("hurt", 0, 3, t / float(rules.stagger))
		"reel":
			figure.position.x = roundf(sin(t * 9.0) * 3.0)
			figure.show_frame("hurt", 1 if fmod(t, 0.7) < 0.35 else 2, facing)
		"dead":
			_show_beaten(moved)
		_:
			if moved > 0.3:
				_lap += moved
				var motion := "run" if moved > 2.6 or state != "idle" else "prowl"
				var count := maxi(figure.columns(motion), 1)
				figure.show_frame(motion, int(_lap / float(LAPS[motion]) * count) % count, facing)
			elif _snarl > 0.0:
				figure.show_frame("snap", 1 if _snarl > 0.12 else 0, facing)
			else:
				figure.show_frame("idle", int(_breath * 7.0) % maxi(figure.columns("idle"), 1), facing)
	_glow()
	queue_redraw()


func _show_beaten(moved: float) -> void:
	var last := maxi(figure.columns("fall") - 1, 0)
	var up: float = t - BEATEN.fall - BEATEN.lie
	if up < 0.0:
		_part("fall", 0, last, minf(t / float(BEATEN.fall), 1.0))
	elif up < BEATEN.rise:
		figure.show_frame("fall", last - clampi(int(up / float(BEATEN.rise) * (last + 1)), 0, last), facing)
	else:
		_lap += moved
		var count := maxi(figure.columns("run"), 1)
		figure.show_frame("run", int(_lap / float(LAPS.run) * count) % count, facing)


## 안개 속에서는 두 눈만 빛납니다. 지금 그린 칸의 눈의 자리를 안개에 알려 줍니다.
func _glow() -> void:
	if world.mist == null:
		return
	var spots := []
	if alive() and _eyes.has(figure.shown[0]):
		for at: Array in _eyes[figure.shown[0]][figure.shown[1]][figure.shown[2]]:
			var x := float(at[0]) - FOOT.x
			spots.append(Vector2(-x if figure.flipped() else x, float(at[1]) - FOOT.y) + figure.position)
	world.mist.eyes(self, spots, GLOW[old])


func _draw() -> void:
	var size := clampf(1.0 - air / 160.0, 0.5, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	var long := Vector2(facing.x, facing.y / Rules.SQUASH).normalized() * 34.0      # 몸이 길어, 앞뒤로 둘을 겹칩니다
	for at: Vector2 in [long, -long]:
		draw_circle(at, 25.0 * size, Color(0.03, 0.02, 0.05, 0.27))
