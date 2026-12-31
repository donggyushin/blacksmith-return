class_name Armour
extends Beast
## 얼어붙은 갑옷(Rules.ARMOUR, ARMOUR_MOVES. 북쪽 길의 셋째 날 밤). 추워서 불을 쬐러 옵니다. 사람을 찾아다니지 않고 곧장 화로(world/hearth.gd)로 걸어가, 불가에 서서 두 손을 내밀고 온기를 빼앗습니다.
## 앞을 막아선 사람과 저를 때린 사람하고만 싸웁니다. 에일라의 화살에는 돌아보지 않습니다.
## 상태: idle 걸음, warm 두 손을 내밀고 불을 쬠, pick 내려놓은 무기를 다시 집음, warn 벼름, strike 침, rest 친 뒤의 틈, reel 휘청임, heap 쇳더미, rise 다시 일어섬, melt 녹아 없어짐.
## armour_shield(칼과 방패)는 걷는 동안 앞에서 오는 칼을 방패로 막습니다. 등 뒤, 칼을 쳐들었을 때, 치고 난 뒤, 불을 쬐는 동안에는 다 들어가고, 이어 치기의 마지막 단이 방패를 밀쳐 틈을 냅니다.
## armour_spear(긴 창)는 멀리서 한 줄로 찌르고, 이따금 세 번 잇달아 찌릅니다. 품에 붙으면 창대로 떨쳐 냅니다.
## armour_bow(활)는 깨진 창 너머에 서서(post) 방 안의 사람을 쏩니다. 거기서 쓰러지면 창턱을 넘어 방 안으로 떨어집니다. 방 안에서 다시 일어난 것은 불로 걸어가고, 맞으면 돌아서서 쏩니다.
## 그림은 assets/characters/<이름>/<동작>.png 여덟 줄이고 tools/art/armour_sheets.py 가 묶습니다. 아직 없는 동작은 서 있는 그림(still)을 기울여 보입니다.
## 투구 속의 푸른빛은 glow.json(동작마다 [줄][장] 의 틈의 자리)을 따라 그 위에 얹습니다. 벼르는 동안 밝아지고, 온기를 빼앗을수록 주황으로 바뀝니다.

const FOOT := Vector2(128, 212)      # 칸 안에서 발이 놓인 자리
const RISE := 0.8         # 쇳더미에서 일어서는 시간
const RATTLE := 1.7       # 일어나기 전에 덜그럭거리는 시간
const MELT := 1.2         # 녹아 없어지는 시간
const TOPPLE := 0.5       # 무너져 눕기까지
const REACH_OUT := 0.6    # 불가에 서서 무기를 내려놓고 손을 내밀기까지. 그 뒤부터 온기가 줄어듭니다
const PICK := 0.36        # 맞고 손을 거두어 무기를 다시 집기까지
const COLD := Color("8fd0ff")
const HOT := Color("ff9a3c")
## 걷는 그림의 한 바퀴에 가는 거리(화면의 px). 줄(S SE E NE N NW W SW)마다 디딘 발이 밀리는 만큼에 맞춘 것입니다. 한 바퀴가 한 걸음인 줄도, 두 걸음인 줄도 있습니다.
const WALK_LAPS := {
	"armour_shield": [92.0, 94.0, 132.0, 78.0, 88.0, 84.0, 72.0, 66.0],
	"armour_spear": [92.0, 128.0, 100.0, 92.0, 88.0, 100.0, 62.0, 70.0],
	"armour_bow": [92.0, 92.0, 126.0, 78.0, 92.0, 84.0, 74.0, 70.0],
}
## 치는 그림에서 쓸 장 [처음, 장 수]: raise 쳐들기(마지막 장에서 버팀), hit 치는 순간, back 거두기, again 이어 칠 때의 쳐들기.
const ACTS := {
	"strike": {"raise": [0, 5], "hit": [5, 3], "back": [8, 4]},
	"bash": {"raise": [0, 3], "hit": [3, 3], "back": [6, 2]},
	"thrust": {"raise": [0, 4], "hit": [4, 3], "back": [7, 4], "again": [2, 2]},
	"shaft": {"raise": [0, 3], "hit": [3, 3], "back": [6, 2]},
	"loose": {"sheet": "shoot", "raise": [0, 5], "hit": [5, 2], "back": [7, 2]},
}
## 종류마다 쓰는 시트(미리 읽어 둡니다).
const MOTIONS := {
	"armour_shield": ["walk", "strike", "still", "fall", "bash", "warm"],
	"armour_spear": ["walk", "thrust", "still", "fall", "shaft", "warm"],
	"armour_bow": ["walk", "shoot", "still", "fall", "warm"],
	"armour_chief": ["walk", "still", "chop", "sweep", "plant", "breath", "kneel"],      # 대장은 armour_chief.gd
}
const TUMBLE := 0.42      # 창턱을 넘어 방 안으로 떨어지는 시간
const SNAG := {"wait": 0.4, "time": 2.0}      # 벽의 모서리에 걸려 이만큼 나아가지 못하면, 이만큼 돌아가는 길을 칸마다 밟아 갑니다(초)
const HOLD_OUT := 3       # 불 쬐는 그림에서, 이 장부터는 손가락만 움직이며 되풀이됩니다

var move := ""            # 지금 하는(또는 방금 한) 공격
var gap_of := -1          # 들어온 틈의 차례
var heat := 0.0           # 빼앗은 온기. 많을수록 주황빛으로 달아오릅니다
var risen := 0            # 다시 일어난 횟수
var _foe: Node2D          # 화가 난 상대
var _anger := 0.0
var _steady := 0.0        # 다시 휘청이지 않는 남은 시간
var _numb := 0.0          # 맞고 나서 온기를 빼앗지 못하는 남은 시간
var _more := 0            # 이어서 더 찌를 횟수
var _hurry := 0.0         # 이어 치는 공격의 벼르는 시간. 0 이면 표의 값
var _rise_in := 0.0
var _side := 1.0          # 넘어지는 쪽
var _lap := 0.0
var _came := 0.0          # 틈으로 들어서기 시작한 뒤의 시간
var _barred := false      # 방금 맞은 것을 방패가 막았는지
var _mote := 0.0
var _tick := 0.0
## 지키고 선 창의 차례(Hearth.panes). 음수면 창에 있지 않습니다.
var post := -1
var _stand := Vector2.ZERO      # 창에서 서는 자리와, 창 바로 안쪽의 바닥
var _within := Vector2.ZERO
var _volley := 0           # 지금 노리는 사람에게 더 쏠 화살
var _far := 0.0           # 지금 겨눈 쪽으로 화살이 날아갈 수 있는 거리
var _drop: Array[Vector2] = []      # 창턱을 넘어 떨어지는 길 [창, 바닥]
var _path: Array[Vector2] = []
var _path_in := 0.0
var _snagged := 0.0       # 걷는데도 나아가지 못한 시간
var _careful := 0.0       # 돌아가는 길을 칸마다 밟아 가는 남은 시간
var _late := 0.0          # 불가에 다 와서 자리를 잡지 못한 시간
var _visor := Node2D.new()      # 투구 속의 빛
var _lit := 0.0           # 그 빛의 세기(0~1)
var glint := 0.0          # 대장이 깃발을 꽂은 순간 눈이 번쩍이는 남은 시간
var bright := 1.0         # 눈빛에 곱하는 몫. 두 배로 크게 그린 대장은 작게 적습니다
var tame := false         # 대장이 무릎을 꿇은 뒤. 사람은 거들떠보지 않고 불로만 걸어갑니다

static var _eyes := {}    # 종류 → glow.json
static var _disc: GradientTexture2D


func setup(world_: Fight, kind_: String) -> void:
	world = world_
	kind = kind_
	rules = Rules.ARMOUR[kind]
	hp = rules.hp
	radius = rules.radius
	head = 182.0
	core = 88.0
	solid = true
	hugs = true
	_wait = 0.4
	add_child(figure)
	figure.foot = FOOT
	figure.setup(kind, true)
	_visor.material = CanvasItemMaterial.new()
	_visor.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_visor.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_visor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_visor.draw.connect(_draw_visor)
	add_child(_visor)
	_breath = fmod(position.x * 0.011, 1.6)


## 틈의 바깥에서 way 를 따라 걸어 들어옵니다. 그동안은 치지도 맞지도 않고, 어둠 속에서 차츰 드러납니다.
func come_in(which: int, way: Array[Vector2]) -> void:
	gap_of = which
	march = way
	march_pace = rules.speed * 1.3
	facing = (way[0] - position).normalized()
	modulate.a = 0.0


## 어둠에서 걸어와 which 째 창 너머(stand)에 섭니다. within 은 그 창의 바로 안쪽 바닥입니다.
func man(which: int, stand: Vector2, within: Vector2) -> void:
	come_in(-1, [stand])
	post = which
	_stand = stand
	_within = within


## 창틀은 벽 안이라, 걸을 수 있는 자리로 밀려나지 않게 붙잡습니다.
func step_body(dt: float) -> void:
	super(dt)
	if post >= 0:
		position = _stand


func _perform(dt: float) -> void:
	if not march.is_empty():
		_came += dt
		modulate.a = clampf(_came / 0.8, 0.0, 1.0)
	super(dt)


## 싸움이 끝나 그 자리에 멈춥니다. 무너져 있던 것도 다시 일어나지 않습니다.
func stop() -> void:
	if staged != "" or state == "melt":
		return
	var lying := state == "heap"
	enter("idle")      # 하던 공격의 예고도 거둡니다
	world.hearth.frost.hush(self)
	if not _drop.is_empty():
		position = _drop[1]
		_drop.clear()
	march.clear()
	modulate.a = 1.0
	staged = "fall" if lying else "still"
	staged_frame = figure.row_frames("fall", facing) - 1 if lying else 0
	_visor.visible = not lying
	_visor.queue_redraw()


## 대장이 무릎을 꿇었습니다. 하던 공격을 거두고, 사람은 거들떠보지 않은 채 불로 걷던 걸음을 그대로 걷습니다. 이 밤의 갑옷을 멈추는 것은 해입니다(장면 sunrise).
func plod() -> void:
	if staged != "" or state == "melt":
		return
	tame = true
	prey = null
	world.hearth.frost.hush(self)
	if state in ["warn", "strike", "rest", "reel"]:
		gap = 0.0
		locked = false
		enter("idle")


## 불 지키기가 켜져 있으면 그 화로, 아니면 null. 화로가 없는 곳에서는 사람을 노립니다.
func _fire() -> Hearth:
	return world.hearth if world.hearth != null and (tame or world.hearth.on()) else null


# --- 막고 맞기 ---

## 지금 방패를 앞에 들고 있는지.
func _guards() -> bool:
	return rules.has("guard") and gap <= 0.0 and (state == "idle" or (state == "warn" and move == "bash"))


## way 쪽으로 들어오는 칼이나 화살을 방패가 막는지.
func wards(way: Vector2) -> bool:
	return _guards() and absf(Rules.ground(facing).angle_to(Rules.ground(-way))) <= deg_to_rad(float(rules.wide) * 0.5)


func tough() -> bool:
	return _guards()


func soak(damage: float) -> float:
	if gap <= 0.0:
		return damage
	return damage * float(rules.pierce if world.party.striker() == world.hero and world.hero.held == "sword" else rules.gap)


func take(damage: float, way: Vector2, push: float, heavy: bool) -> void:
	var who := world.party.striker()
	var mine := who == world.hero
	_barred = wards(way)
	if _barred:
		damage *= float(rules.guard)
	_blink = 0.18 if _barred else (0.85 if gap > 0.0 else 0.5)
	if not who is FellowElf:
		_foe = who
		_anger = rules.anger
	var fire := _fire()
	if fire != null:
		_numb = rules.get("numb", fire.rules.numb)
	if fire != null and heat > 0.0:      # 빼앗은 온기가 맞을 때마다 불티로 튀어 불로 돌아갑니다
		var much := minf(heat, rules.get("spill", fire.rules.spill))
		heat -= much
		fire.feed(much, "spill")
		_return_embers(fire, 5)
	var last := mine and world.hero.state == "attack" and world.hero.stage == world.hero.blows.size() - 1
	super(damage, way, push, heavy)
	if last and _breaks():
		open_up(rules.broken, true, way)
		if rules.has("guard"):
			Sound.play("disarm", -4.0, 0.05)
			world.chips(position + Vector2(0, -core) + facing * 24.0, 12, 0.9, way)


## 주인공이 이어 치는 마지막 단에 휘청일지.
func _breaks() -> bool:
	return alive() and _steady <= 0.0 and state not in ["reel", "rise"]


func flinch(way: Vector2, push: float, _heavy: bool) -> void:
	if post < 0:
		shove(way, push * float(rules.heft))
	if state == "warm" and _angry():      # 손을 거두고, 내려놓은 무기를 집어 돌아섭니다
		_leave_fire()
		enter("pick")


## 막힌 칼에서는 불티 대신 쇳조각과 쨍하는 소리가 납니다.
func spatter(way: Vector2, count: int, power: float) -> void:
	var at := position + Vector2(0, -core) - way * radius * 0.7
	if _barred:
		world.chips(at, 3 + count / 5, 0.45 * power, -way)
		Sound.play("stone_hit", -9.0, 0.12)
	elif gap > 0.0:
		world.sparks(at, way, count + 12, power * 1.3)
	else:
		world.sparks(at, way, count, power)


func open_up(sec: float, stun: bool, way: Vector2) -> void:
	_more = 0
	super(sec, stun, way)
	if stun:
		_steady = sec + float(rules.steady)


## 창 너머에 선 것에게는 리드가 닿지 못합니다.
func opens() -> bool:
	return post < 0 and super()


## 화로나 대검에서 터진 불이 닿았습니다. 휘청이고, 쇳더미는 녹습니다.
func scald() -> void:
	if state == "heap":
		_melt()
	elif alive() and march.is_empty() and state != "rise":
		_seared = 1.0
		open_up(world.hearth.rules.daze, true, Vector2.ZERO)


# --- 무너지고, 녹거나 다시 일어나기 ---

func fall(way: Vector2, push: float) -> void:
	super(way, push)
	_leave_fire()
	_more = 0
	_side = signf(way.x) if absf(way.x) > 0.1 else (1.0 if number % 2 == 0 else -1.0)
	var fire := _fire()
	if world.hearth != null:
		world.hearth.frost.hush(self)
	if post >= 0:      # 창턱을 넘어 방 안으로 떨어집니다
		slide = Vector2.ZERO
		_drop = [position, world.settle(_within + Vector2(randf_range(-26, 26), 34))]
		post = -1
	else:
		shove(_homeward(way, fire) if fire != null else way, clampf(push, 40.0, 240.0))      # 마지막 한 대로 불가에 쳐 넣을 수도 있습니다
	world.shake(5.0)
	world.dust(position, 12)
	Sound.play("crate_smash", -7.0, 0.1)
	Sound.play("pot_clang", -6.0, 0.1)
	_rise_in = world.hearth.rules.get("rise", rules.rise) if world.hearth != null else float(rules.rise)
	enter("heap")


## 쇳더미가 되어 누워 있습니다. 따뜻한 둘레에 들거나 불에 지져지면 녹고, 그러지 않으면 다시 일어납니다.
func _lie(dt: float) -> void:
	if not _drop.is_empty():
		position = _drop[0].lerp(_drop[1], clampf(t / TUMBLE, 0.0, 1.0))
		if t >= TUMBLE:
			_drop.clear()
			world.dust(position, 14)
			world.chips(position + Vector2(0, -16), 9, 0.8, Vector2.UP)
			world.shake(4.0)
			Sound.play("pot_clang", -4.0, 0.1)
		return
	var fire := _fire()
	if fire != null and slide.length() > float(fire.rules.bowl):
		_bowl(fire)
	if t > TOPPLE * 0.7 and ((fire != null and fire.warm(position)) or world.flames.hot(position, 14.0)):
		_melt()
		return
	_rise_in -= dt
	if _rise_in < RATTLE:
		_tick -= dt
		if _tick <= 0.0:      # 차츰 빨라지는 덜그럭 소리
			_tick = lerpf(0.09, 0.34, clampf(_rise_in / RATTLE, 0.0, 1.0))
			Sound.play("lid_bang", lerpf(-9.0, -16.0, _rise_in / RATTLE), 0.14)
		if fire != null and risen == 0:
			fire.explain("rise", ["priest", "저, 저쪽 건 또 일어납니다!"], ["reed", "불가로 쳐 넣어! 거기선 녹아!"])
	if _rise_in <= 0.0:
		risen += 1
		hp = float(rules.hp) * pow(rules.half, risen)      # 일어날 때마다 약해집니다
		heat = 0.0
		_anger = 0.0
		_wait = 0.5
		if world.hearth != null:
			world.hearth.tally.rose += 1
		Sound.play("chain_drag", -5.0, 0.05)
		world.dust(position, 8)
		enter("rise")


## 빠르게 미끄러지는 더미가 서 있는 갑옷의 다리를 칩니다. 맞은 갑옷은 휘청이고, 더미는 거기서 느려집니다.
func _bowl(fire: Hearth) -> void:
	for other in fire.armours():
		if other == self or not other.alive() or not other.march.is_empty() or other.state == "rise" or Rules.span(other.position - position) > radius + other.radius + 14.0:
			continue
		var way := slide.normalized()
		slide *= 0.45
		if other._steady <= 0.0:
			other.shove(way, 46.0)
			other.open_up(fire.rules.trip, true, way)
			fire.tally.bowled += 1
		world.chips(other.position + Vector2(0, -20), 10, 0.9, way)
		world.shake(5.0)
		Sound.play("pot_clang", -5.0, 0.12)
		Sound.play("stone_hit", -4.0, 0.1)
		return


## 주인공이 쇳더미를 벴습니다. way 쪽으로 미끄러지되, 불 쪽으로 HEARTH.lead 도까지 휘어 갑니다. 옆에서 쳐도 불가로 갑니다.
func knock(way: Vector2, heavy: bool) -> void:
	var fire := _fire()
	if fire == null:
		return
	way = _homeward(way, fire)
	shove(way, fire.rules.knock[1 if heavy else 0])
	flash()
	_blink = 0.4
	world.chips(position + Vector2(0, -16), 7, 0.6, way)
	world.shake(2.5)
	Sound.play("stone_hit", -7.0, 0.12)
	Sound.play("pot_clang", -12.0, 0.15)
	fire.tally.knocked += 1


func _homeward(way: Vector2, fire: Hearth) -> Vector2:
	var flat := Rules.ground(way)
	var off := flat.angle_to(Rules.ground(fire.at - position))
	var most := deg_to_rad(float(fire.rules.lead))
	return Rules.screen(flat.rotated(clampf(off, -most, most))).normalized()


func _melt() -> void:
	var fire := _fire()
	enter("melt")
	slide *= 0.4
	Sound.play("quench", -4.0, 0.08)
	world.steam(position + Vector2(0, -22), 20)
	if fire == null:
		return
	fire.tally.melted += 1
	fire.explain("melt", ["elf", "불가에서 쓰러지면 다시 안 일어나요."], ["reed", "좋아, 불가로 몰아!"])
	fire.feed(float(fire.rules.gift) + heat * float(fire.rules.back), "back")
	_return_embers(fire, 16)


## 불티가 갑옷에서 화로로 날아 돌아갑니다.
func _return_embers(fire: Hearth, count: int) -> void:
	var from := Vector2(0, -core * (1.0 if alive() else 0.3))
	for i in count:
		world.ember(position + from + Vector2(randf_range(-26, 26), randf_range(-20, 20)), (fire.at + Vector2(0, -30) - position - from) * randf_range(1.0, 1.9))


## 쇳더미에 남은 시간: 발밑의 푸른 고리가 좁아 들고, 다 좁아지면 일어납니다.
func paint_rise(on: CanvasItem) -> void:
	var left := clampf(_rise_in / float(rules.rise), 0.0, 1.0)
	var strong := lerpf(0.95, 0.45, left)
	for ring: Array in [[40.0, 0.35, 2.0], [40.0 + 62.0 * left, strong, 3.0]]:
		var points := Hearth._circle(position, ring[0])
		points.append(points[0])
		on.draw_polyline(points, Color(0.04, 0.10, 0.20, 0.45 * float(ring[1])), float(ring[2]) + 4.0)
		on.draw_polyline(points, Color(COLD, ring[1]), ring[2])
	for i in 9:      # 둘레에서 모여드는 푸른빛
		var x := fposmod(_breath * lerpf(1.7, 0.6, left) + i / 9.0, 1.0)
		var spot := position + Rules.screen(Vector2.from_angle(TAU * i / 9.0 + i * 1.3)) * lerpf(110.0, 24.0, x) + Vector2(0, -18.0 * x)
		on.draw_rect(Rect2((spot / 2.0).floor() * 2.0, Vector2(4, 4)), Color(COLD, x * strong))


func _leave_fire() -> void:
	if world.hearth != null:
		world.hearth.leave(self)


# --- 싸울 사람 고르기 ---

func _angry() -> bool:
	return not tame and _anger > 0.0 and is_instance_valid(_foe) and world.party.up(_foe) and Rules.span(_foe.position - position) < float(rules.leash)


## 싸울 사람: 저를 때린 사람이 먼저이고, 없으면 바로 앞을 막아선 사람입니다. 둘 다 없으면 null(불로 갑니다).
func _quarrel() -> Node2D:
	if tame:
		return null
	if _angry():
		return _foe
	var best: Node2D
	var least: float = rules.bother
	for who in world.party.people():
		var to := who.position - position
		if Rules.span(to) < least and _faces(to, 70.0):
			least = Rules.span(to)
			best = who
	return best


func _faces(to: Vector2, most: float) -> bool:
	return absf(Rules.ground(facing).angle_to(Rules.ground(to))) <= deg_to_rad(most)


# --- 하는 일 ---

func _live(dt: float) -> void:
	_anger = maxf(0.0, _anger - dt)
	_steady = maxf(0.0, _steady - dt)
	var near := _fire()
	_numb = maxf(0.0, _numb - dt)
	if near != null and alive() and state != "warm" and _numb <= 0.0 and near.warm(position):      # 둘레 안에 내버려 두면, 서 있는 것만으로도 불이 줄어듭니다
		near.chill(near.cold() * dt, "sap")
	match state:
		"idle" when post >= 0:
			_keep_post(dt)
		"idle":
			_advance(dt)
		"warm":
			_bask(dt)
		"pick":
			if t >= PICK:
				_wait = 0.1
				enter("idle")
		"warn":
			_wind_up(dt)
		"strike":
			if t >= float(_now().strike):
				_follow_on()
		"rest":
			if t >= float(_now().rest):
				_wait = randf_range(rules.rest[0], rules.rest[1])
				enter("idle")
		"reel":
			if gap <= 0.0:
				_wait = 0.3
				enter("idle")
		"heap":
			_lie(dt)
		"rise":
			if t >= RISE:
				enter("idle")
		"melt":
			if t >= MELT:
				world.remove(self)


func _advance(dt: float) -> void:
	_wait = maxf(0.0, _wait - dt)
	var fire := _fire()
	if fire != null:
		prey = _quarrel()
	var turn := float(rules.turn) * dt
	if prey != null:
		var to := prey.position - position
		var far := Rules.span(to)
		var cross := _angry() or fire == null
		if cross or _wait <= 0.0:
			_turn_to(to, turn)
		if _wait <= 0.0 and _faces(to, 24.0):
			var id := _choose(far)
			if id != "" and world.party.clear_of(self, prey, Rules.ARMOUR_MOVES[id].warn):
				_more = 2 if id == "thrust" and randf() < float(rules.volley) else 0
				_begin(id)
				return
		if cross:
			if far > float(rules.hold) + 16.0:
				_go(dt, prey.position, 1.0)
			return
	if fire == null:
		return
	var seat := fire.seat(self)
	var near := position.distance_to(seat)
	_late = _late + dt if near < 46.0 else 0.0
	if near < 12.0 or _late > 0.8:
		prey = null
		_late = 0.0
		enter("warm")
		return
	if prey == null or _wait > 0.0:
		_turn_to(seat - position, turn)
	_go(dt, seat, 1.0 if prey == null else 0.7)


## 창 너머에 서서 방 안의 사람을 하나씩 겨눕니다. 저를 벤 사람이 있으면 그 사람이 먼저입니다.
func _keep_post(dt: float) -> void:
	_wait = maxf(0.0, _wait - dt)
	if tame:
		prey = null
	elif _angry():
		prey = _foe
	elif _volley <= 0 or not world.party.up(prey) or not _open_to(prey):
		prey = _someone()
		_volley = rules.again
	if prey == null:
		_turn_to(Vector2.DOWN, float(rules.turn) * dt)
		return
	var to := prey.position - position
	_turn_to(to, float(rules.turn) * dt)
	if _wait <= 0.0 and _faces(to, 12.0) and world.party.clear_of(self, prey, float(Rules.ARMOUR_MOVES.loose.warn) + Rules.span(to) / float(Rules.ARMOUR_MOVES.loose.pace)):
		_volley -= 1
		_begin("loose")


## 창에서 화살이 닿는 사람 하나. 주인공을 조금 더 자주 고릅니다. 불이나 벽 뒤에 있는 사람은 고르지 않습니다.
func _someone() -> Node2D:
	var best: Node2D
	var most := 0.0
	for who in world.party.people():
		var worth := randf() * (1.5 if who == world.hero else 1.0)
		if worth > most and who != prey and _open_to(who):
			most = worth
			best = who
	return best if best != null else prey if world.party.up(prey) and _open_to(prey) else null


func _open_to(who: Node2D) -> bool:
	var from := _muzzle()
	var far := Rules.span(who.position - from)
	return far < float(Rules.ARMOUR_MOVES.loose.far) and world.hearth.frost.flight(from, (who.position - from) / maxf(far, 1.0), far) > far - 40.0


## 화살이 방으로 들어서는 바닥의 자리. 창에 서 있으면 창 바로 안쪽입니다.
func _muzzle() -> Vector2:
	return _within if post >= 0 else position


## 지금 보는 쪽으로 화살이 날아갈 거리를 다시 잽니다. 예고(marks)와 날아가는 화살이 함께 씁니다.
func _sight() -> void:
	var way := Rules.screen(Rules.ground(facing).normalized())
	var skip := _skip()
	_far = skip + world.hearth.frost.flight(position + way * skip, way, float(Rules.ARMOUR_MOVES.loose.far) - skip)


## 창에 선 것이 쏘는 화살이 벽을 벗어나기까지의 거리(바닥의 px).
func _skip() -> float:
	return Rules.span(_within - _stand) + 6.0 if post >= 0 else 0.0


## 불가에 서서 두 손을 내밀고 있습니다. 누가 때릴 때까지 그대로입니다.
func _bask(dt: float) -> void:
	prey = null
	var fire := _fire()
	if fire == null:
		enter("idle")
		return
	_turn_to(fire.at - position, 4.0 * dt)
	if t < REACH_OUT:
		return
	var much := float(fire.rules.steal) * dt
	heat += much
	fire.chill(much, "steal")
	_mote -= dt
	if _mote <= 0.0:      # 불티가 하나씩 불에서 손으로 옮겨 갑니다
		_mote = 0.10
		var from := fire.at + Vector2(randf_range(-10, 10), randf_range(-58, -26))
		world.ember(from, (position + Vector2(0, -core) - from) * randf_range(1.2, 1.8) + Vector2(0, 40))
	fire.explain("warm", ["priest", "또, 또 쬡니다! 불이 줄어요!"], ["reed", "떼어 내! 한 대만 쳐도 돌아서!"])


## 길이 막혔으면 돌아서 spot 으로 걷습니다. 벽의 뾰족한 모서리에서는 곧은 길(free_line)로 보여도 걸릴 때가 있어, 나아가지 못하면 한동안 돌아가는 길을 칸마다 밟습니다.
func _go(dt: float, spot: Vector2, pace: float) -> void:
	_path_in -= dt
	_careful = maxf(0.0, _careful - dt)
	if _path_in <= 0.0:
		_path_in = 0.4
		_path.assign([] if _careful <= 0.0 and world.free_line(position, spot) else world.way_to(position, spot))
	while _path.size() > 1 and position.distance_to(_path[0]) < (18.0 if _careful <= 0.0 else 5.0):
		_path.remove_at(0)
	var before := position
	_walk(dt, _path[0] if not _path.is_empty() else spot, pace)
	_snagged = _snagged + dt if before.distance_to(position) < float(rules.speed) * pace * dt * 0.3 else 0.0
	if _snagged > SNAG.wait:
		_snagged = 0.0
		_careful = SNAG.time
		_path_in = 0.0


# --- 공격 ---

func _choose(far: float) -> String:
	if kind == "armour_spear" and far <= float(rules.hug):
		return "shaft"
	var fits: Array = (rules.moves as Array).filter(func(id: String) -> bool: return far <= float(Rules.ARMOUR_MOVES[id].fits))
	return fits.pick_random() if not fits.is_empty() else ""


func _begin(id: String, hurry := 0.0) -> void:
	move = id
	_hurry = hurry
	aim()
	if id == "loose":
		_sight()
		Sound.play("bow_draw", -8.0, 0.08)
	Sound.play("warn", -7.0 if id != "loose" else -13.0, 0.1)


func _now() -> Dictionary:
	return Rules.ARMOUR_MOVES[move]


func _warn() -> float:
	return _hurry if _hurry > 0.0 else float(_now().warn)


func _wind_up(dt: float) -> void:
	if t < _warn() - float(_now().lock):
		if world.party.up(prey):
			_turn_to(prey.position - position, float(rules.turn) * 1.5 * dt)
			if move == "loose":
				_sight()
		return
	locked = true
	if t < _warn():
		return
	var now := _now()
	if move == "loose":
		world.hearth.frost.loose(self, position + Vector2(0, 1), Rules.screen(Rules.ground(facing).normalized()), _far, now)
	else:
		for mark in marks():
			for who in bite(mark, now.damage, now.push, position):
				if world.hearth != null and world.party.up(who):
					world.hearth.frost.bite(who, now.get("chill", 0.0))
	locked = false
	enter("strike")
	if float(now.step) > 0.0:
		shove(facing, now.step)
	match move:
		"loose":
			Sound.play("bow_shot", -5.0, 0.06)
			world.splash(position + facing * 40.0 + Vector2(0, -Frost.BOW), facing, 8, 0.5, Frost.ICE)
		"thrust":
			Sound.play("chief_thrust", -7.0, 0.08)
		"bash":
			Sound.play("stone_hit", -5.0, 0.08)
		_:
			Sound.play("chief_sweep", -8.0, 0.08)


## 친 뒤에 이어 칠 것이 있으면 잇습니다.
func _follow_on() -> void:
	if world.party.up(prey) and alive():
		var quick: Array = _now().quick
		if move == "bash":
			_begin("strike", Rules.ARMOUR_MOVES.strike.quick[0])
			return
		if _more > 0:
			_more -= 1
			_begin("thrust", randf_range(quick[0], quick[1]))
			return
	enter("rest")


func warning() -> bool:
	return alive() and (state == "warn" or not _flying().is_empty())


## 놓아서 아직 날아가고 있는 화살들.
func _flying() -> Array[Frost.Bolt]:
	return world.hearth.frost.of(self) if move == "loose" and world.hearth != null else [] as Array[Frost.Bolt]


func ripe() -> float:
	return clampf(t / _warn(), 0.0, 1.0) if state == "warn" else 1.0


func left() -> float:
	return maxf(0.0, _warn() - t) if state == "warn" else 0.0


func deed() -> String:
	return move


## 화살은 날아오는 시간까지 셉니다.
func lands(who: Node2D) -> float:
	return flies_to(who.position) if move == "loose" else left()


func nears(who: Node2D) -> float:
	return flies_to(who.position, 1.0) if move == "loose" else left()


## 화살이 at 에 닿기까지 남은 시간. early 가 1 이면 화살의 앞이 닿는 때입니다. 이미 날아가는 화살이 그리로 가지 않으면 INF 입니다.
func flies_to(at: Vector2, early := 0.0) -> float:
	var now: Dictionary = Rules.ARMOUR_MOVES.loose
	var edge := (float(now.wide) * 0.5 + 10.0) * early
	var least := left() + maxf(0.0, Rules.span(at - position) - edge) / float(now.pace) if state == "warn" else INF
	for bolt in _flying():
		var to := Rules.ground(at - bolt.position)
		var along := Rules.ground(bolt.way)
		if to.dot(along) > -20.0 and absf(to.cross(along)) < float(now.wide) * 0.5 + 24.0:
			least = minf(least, maxf(0.0, to.dot(along) - edge) / float(now.pace))
	return least


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bolt in _flying():
		out.append({"facing": bolt.way, "shape": "lane", "from": bolt.position, "near": 0.0, "far": bolt.left, "wide": bolt.now.wide})
	if state != "warn":
		return out
	var now := _now()
	if move == "loose":
		out.append({"facing": facing, "shape": "lane", "from": position, "near": _skip(), "far": _far, "wide": now.wide})
		return out
	if now.has("arc"):
		return [{"facing": facing, "shape": "fan", "from": position, "reach": now.reach, "arc": now.arc}]
	return [{"facing": facing, "shape": "lane", "from": position, "near": 0.0, "far": now.far, "wide": now.wide}]


# --- 그림 ---

func _show(moved: float) -> void:
	figure.rotation = 0.0
	figure.scale = Vector2.ONE
	figure.position = Vector2.ZERO
	match state:
		"warn", "strike", "rest":
			_show_move()
		"reel":      # 빈 갑옷이라 투구가 들썩거립니다
			figure.show_frame("fall" if fmod(t, 0.20) < 0.10 else "still", 0, facing)
			figure.position = Vector2(2.0 * sin(t * 31.0), 0)
		"heap", "melt":
			_show_heap()
		"rise":
			_show_fall(1.0 - t / RISE)
		"warm":
			var last := maxi(figure.row_frames("warm", facing) - 1, HOLD_OUT)
			var shot := int(t / REACH_OUT * HOLD_OUT) if t < REACH_OUT else HOLD_OUT + int(_breath * 5.0) % (last - HOLD_OUT + 1)
			figure.show_frame("warm", shot, facing)
		"pick":
			figure.show_frame("warm", int((1.0 - clampf(t / PICK, 0.0, 0.99)) * HOLD_OUT), facing)
		_:
			if moved > 0.05:
				_step_on(moved)
			else:
				figure.show_frame("still", 0, facing)
	if _dizzy:
		_dizzy.follow(head * 0.94, gap if state == "reel" else 0.0, get_process_delta_time())
	_shine(get_process_delta_time())
	queue_redraw()


func _step_on(moved: float) -> void:
	var before := _lap
	_lap = fposmod(_lap + moved / float(WALK_LAPS[kind][maxi(figure.row("walk", facing), 0)]), 1.0)
	if (before < 0.5) != (_lap < 0.5):      # 한 걸음마다 쇠 발소리
		Sound.play("brute_step", -21.0, 0.12)
	figure.show_frame("walk", int(_lap * figure.row_frames("walk", facing)), facing)


func _show_move() -> void:
	var now := _now()
	var x := clampf(t / _warn(), 0.0, 1.0) if state == "warn" else clampf(t / float(now[state]), 0.0, 1.0)
	var sheet: String = ACTS[move].get("sheet", move)
	if figure.columns(sheet) > 0:
		var parts: Dictionary = ACTS[move]
		var part: Array = parts.raise
		if state != "warn":
			part = parts["hit" if state == "strike" else "back"]
		else:
			if _hurry > 0.0:
				part = parts.get("again", part)
			x = minf(x * 1.6, 1.0)      # 일찍 쳐들고, 치기 전에 잠깐 멈춰 있습니다
		figure.show_frame(sheet, int(part[0]) + mini(int(x * int(part[1])), int(part[1]) - 1), facing)
		return
	var side := signf(facing.x) if absf(facing.x) > 0.2 else 0.0
	figure.show_frame("still", 0, facing)
	match state:
		"warn":
			var back := minf(_ease(x * 1.5), 1.0)
			figure.rotation = -0.10 * side * back
			figure.position = -facing * 14.0 * back
		"strike":
			figure.rotation = 0.16 * side
			figure.position = facing * 24.0
		"rest":
			figure.rotation = 0.13 * side * (1.0 - _ease(x))
			figure.position = facing * 20.0 * (1.0 - _ease(x))


## 무너지는 그림. much 0 투구가 막 들썩임, 1 다 누운 쇳더미. 거꾸로 가면 일어나는 모습입니다.
func _show_fall(much: float) -> void:
	figure.show_frame("fall", int(clampf(much, 0.0, 0.999) * figure.row_frames("fall", facing)), facing)


func _show_heap() -> void:
	_show_fall(t / TOPPLE if state == "heap" else 1.0)
	if not _drop.is_empty():
		var x := clampf(t / TUMBLE, 0.0, 1.0)
		figure.position = Vector2(0, -52.0 * 4.0 * x * (1.0 - x) - 14.0 * (1.0 - x))
	if state == "heap" and _rise_in < RATTLE:
		var hard := 1.0 - _rise_in / RATTLE
		figure.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * lerpf(1.0, 4.0, hard)
	if state == "melt":
		var x := clampf(t / MELT, 0.0, 1.0)
		figure.veil(Color("ffc27a"), 0.65 * x, x * x)
		figure.scale.y = lerpf(1.0, 0.55, x)
		modulate.a = 1.0 - x * x * 0.3
		if randf() < 0.3:
			world.steam(position + Vector2(randf_range(-40, 40), -14), 1)


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


## 투구 속의 빛이 있어야 할 세기로 옮겨 갑니다. 벼르는 동안 밝아지고, 무너지면 꺼졌다가 일어나며 다시 켜집니다.
func _shine(dt: float) -> void:
	var want := 0.42 + 0.06 * sin(_breath * 2.3)
	match state:
		"warn":
			want = lerpf(0.6, 1.0, minf(t / _warn() * 1.4, 1.0))
		"strike":
			want = 1.0
		"rest":
			want = 0.3
		"reel":
			want = 0.5 if fmod(t, 0.20) < 0.10 else 0.15
		"warm":
			want = 0.55 + 0.35 * clampf(heat / 0.12, 0.0, 1.0)
		"heap", "melt":
			want = 0.0
		"rise":
			want = 1.0 - absf(t / RISE * 2.0 - 1.4)
		"breathe":
			want = 1.0
		"kneel":
			want = 0.3
	want *= bright
	glint = maxf(0.0, glint - dt)
	if glint > 0.0 and alive():
		want = 1.0
	_lit = move_toward(_lit, clampf(want, 0.0, 1.0), dt * (14.0 if glint > 0.0 else 6.0))
	_visor.queue_redraw()


## 지금 그린 장에서 투구의 틈이 있는 자리(발에서 잰 px). 등을 보이거나 가려졌으면 INF.
func _eye() -> Vector2:
	if not _eyes.has(kind):
		_eyes[kind] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/%s/glow.json" % kind))
	var rows: Array = _eyes[kind].get(figure.shown[0], [])
	if figure.shown[1] >= rows.size() or figure.shown[2] >= rows[figure.shown[1]].size() or rows[figure.shown[1]][figure.shown[2]] == null:
		return Vector2.INF
	var at: Array = rows[figure.shown[1]][figure.shown[2]]
	return (Vector2(at[0], at[1]) - figure.foot - Vector2.ONE * (Figure.cell(kind, figure.shown[0]) - Figure.CELL) * 0.5) * figure.zoom + figure.position


func _draw_visor() -> void:
	var eye := _eye()
	if _lit <= 0.01 or eye == Vector2.INF:
		return
	if _disc == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
		_disc = GradientTexture2D.new()
		_disc.gradient = fade
		_disc.width = 64
		_disc.height = 64
		_disc.fill = GradientTexture2D.FILL_RADIAL
		_disc.fill_from = Vector2(0.5, 0.5)
		_disc.fill_to = Vector2(1.0, 0.5)
	var color := COLD.lerp(HOT, clampf(heat / 0.12, 0.0, 1.0))
	for ring: Array in [[Vector2(30, 14), 0.9], [Vector2(74, 50), 0.42], [Vector2(150, 110), 0.16]]:
		var size: Vector2 = ring[0] * lerpf(0.75, 1.25, _lit) * figure.zoom
		_visor.draw_texture_rect(_disc, Rect2(eye - size * 0.5, size), false, Color(color, float(ring[1]) * _lit * modulate.a))


func _draw() -> void:
	var lying := state in ["heap", "melt"]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 62.0 if lying else 38.0, Color(0.03, 0.02, 0.05, (0.30 if lying else 0.40) * modulate.a))
