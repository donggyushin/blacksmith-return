class_name SnowHero
extends SnowKid
## 눈싸움의 모루. 톡 누르면 작은 눈뭉치를 던지고, 누르고 있으면 머리만큼 크게 뭉쳐 머리 위로 치켜들었다가 떼는 순간 던집니다. 걷기와 구르기는 hero.gd 의 것 그대로입니다.
## 던질 상대는 스스로 고릅니다: 방향키로 가리킨 쪽의 가까운 사람, 그리고 지금 멈춰 있는 사람. 달아나면서도 던질 수 있습니다.

const BUFFER := 0.25      # 이만큼 일찍 누른 것도 받아 줍니다
const DRAWN := 1.3        # 대검을 꺼내 들고 있는 시간(W). 맞으면 바로 집어넣습니다

## 플레이어가 누르는 걸음의 쪽과 마우스가 가리키는 쪽. snowfight.gd 가 한 장마다 적습니다.
var move := Vector2.ZERO
var aim := Vector2.ZERO
var mark: SnowKid         # 지금 던지면 날아갈 상대
var _held := false
var _want := 0.0
var _quiet := 0.0
var _lazy := false        # 가만히 서 있다가 저절로 푸는 중인지. 걷기 시작하면 그만둡니다
var _ripe := false        # 다 뭉쳐졌는지
var _waddle := 0.0


func setup(field_: Snowfight, who_: Node2D, id_: String, team_: int, at: Vector2) -> void:
	super(field_, who_, id_, team_, at)
	if hero().owned.has("great"):
		Figure.warm("hero_great", "idle")      # 장난으로 꺼내 드는 순간에 멈칫하지 않게


func hero() -> Hero:
	return who as Hero


func press() -> void:
	_held = true
	_want = BUFFER
	if state == "frozen":
		loosened += Rules.SNOW.shake_off
		_pop = 0.35
		Sound.play("snow_pack", -12.0, 0.2)


func let_go() -> void:
	_held = false


func roll() -> void:
	if state in GROUNDED or state == "toss" and big and t < 0.1:
		return
	if state != "free":
		enter("free")
		_held = false
		_want = 0.0
	hero().press("roll")


func ducking() -> bool:
	return hero().state == "roll" and hero().safe > 0.0


func rolling() -> bool:
	return hero().state == "roll"


func darting() -> bool:
	return rolling()


## 구르고 있으면 다 굴러서 설 자리, 아니면 지금 자리.
func lands_at() -> Vector2:
	return who.position + who.facing * float(Rules.ROLL.distance) * maxf(0.0, 1.0 - hero().t / float(Rules.ROLL.time)) if rolling() else who.position


## 대검을 꺼내 들었다가(foul) 도로 집어넣습니다.
func enter(next: String) -> void:
	if next == "foul":
		hero().wield("great")
		hero().pose_fire(1)
		Sound.play("fire_rush", -8.0)
	elif state == "foul":
		hero().pose_fire(0)
		hero().go_bare()
	super(next)


## 플레이어가 누른 걸음을 지금 걸을 수 있는 만큼으로 줄입니다.
func steer(want: Vector2) -> Vector2:
	match state:
		"free":
			return want * float(Rules.SNOW.wade)
		"hold":
			return want * lerpf(Rules.SNOW.wade, Rules.SNOW.carry, clampf(t / Rules.SNOW.tap, 0.0, 1.0))
	return Vector2.ZERO


func step(dt: float) -> void:
	super(dt)
	_want -= dt
	mark = _pick()
	match state:
		"free":
			if rolling():
				_quiet = 0.0
			elif move == Vector2.ZERO and not _held and _want <= 0.0 and _can_brush():
				enter("brush")
			elif _want > 0.0 or _held:
				_want = 0.0
				_lazy = false
				_ripe = false
				big = false
				if hands > 0:
					enter("hold")
				else:
					_start_scoop()
			elif move == Vector2.ZERO and hands < Rules.SNOW.hands:
				_quiet += dt
				if _quiet >= Rules.SNOW.idle_scoop:
					_lazy = true
					_start_scoop()
			else:
				_quiet = 0.0
		"hold":
			if t >= Rules.SNOW.tap and not big:
				big = true
				Sound.play("snow_pack", -8.0, 0.05)
			if t >= Rules.SNOW.grow and not _ripe:
				_ripe = true
				_pop = 1.0
				Sound.play("snow_hit_small", -13.0, 0.05)
			if not _held and (t >= Rules.SNOW.cock and not big or _ripe):      # 크게 뭉치기 시작했으면 다 뭉쳐질 때까지는 떼어도 기다립니다
				throw_at(_aim_at(), big)
				if big:
					field.say(self, "big", 0.5)
		"toss":
			if t >= (Rules.SNOW.big_after if big else Rules.SNOW.after):
				enter("free")
		"scoop":
			if _lazy and (move != Vector2.ZERO or _want > 0.0 and hands > 0):
				enter("free")
				_quiet = 0.0
			elif t >= Rules.SNOW.scoop:
				hands = Rules.SNOW.hands
				_quiet = 0.0
				enter("free")
		"brush":      # 걷거나 누르면 그칩니다. 턴 만큼은 남습니다
			if move != Vector2.ZERO or _want > 0.0 or not _can_brush():
				enter("free")
			else:
				brush(dt)
		"foul":
			if t >= DRAWN:
				enter("free")
		"frozen":
			if loosened >= 1.0:
				thaw()


## 눈사람이 된 토비의 곁에 섰는지. 가만히 서 있으면 저절로 털어 줍니다.
func _can_brush() -> bool:
	var other := mate()
	return other != null and other.state == "frozen" and Rules.span(other.who.position - who.position) < float(Rules.SNOW.brush_near[1])


func _start_scoop() -> void:
	enter("scoop")
	Sound.play("snow_pack", -7.0)


## 던질 자리. 마우스로 가리키고 있으면 그 자리(사람의 곁이면 그 사람), 아니면 고른 상대입니다.
func _aim_at() -> Vector2:
	if mark == null:
		return who.position + Rules.screen(Rules.ground(aim if aim != Vector2.ZERO else who.facing).normalized() * 460.0)
	var flight := Rules.span(mark.who.position - who.position) / float(Rules.SNOW.big_speed if big else Rules.SNOW.speed)
	return mark.who.position + mark.drift * flight * float(Rules.SNOW.lead)


func _pick() -> SnowKid:
	var best: SnowKid = null
	var least := INF
	for kid in field.kids:
		if kid.team == team or kid.state == "frozen":
			continue
		var off := Rules.ground(kid.who.position - who.position)
		if aim != Vector2.ZERO:      # 마우스로 가리킨 데서 가까운 사람만
			var near := Rules.ground(kid.who.position - who.position - aim).length()
			if near < 130.0 and near < least:
				least = near
				best = kid
			continue
		var score := off.length()
		if move != Vector2.ZERO:
			score += absf(Rules.ground(move).angle_to(off)) * 190.0
		if kid == mark:      # 겨눈 사람이 자꾸 바뀌지 않게
			score -= 60.0
		if kid.still():
			score -= 110.0
		if field.trees.any(func(tree: SnowTree) -> bool: return tree.full() and tree.under(kid.who.position, 0.8)):      # 눈을 인 나무 밑에 있는 사람
			score -= 70.0
		if score < least:
			least = score
			best = kid
	return best


func _drop() -> void:
	_held = false
	_want = 0.0
	if state == "hold":      # 뭉치던 것이 부서집니다
		hands = maxi(0, hands - 1)


func take(ball: Snowball) -> int:
	var much := super(ball)
	if much > 0 and state != "frozen":
		safe = maxf(safe, Rules.SNOW.safe if not ball.big else 0.0)
	if state == "fall":
		safe = Rules.SNOW.fall + Rules.SNOW.fall_safe
	return much


# --- 몸짓 ---

func pose() -> void:
	if rolling() or state == "free":      # 걷기와 구르기는 hero.gd 가 그려 두었습니다
		_stand_straight()
		field.world.coat.flatten(who, false)
		_lump.visible = false
		return
	if state == "hold":
		who.facing = (_aim_at() - who.position).normalized()
	super()
	if state == "hold":
		_carry()
	elif state == "foul":
		_play("idle", int(t * 6.0) % maxi(figure().row_frames("idle", who.facing), 1))


## 눈을 뭉치며 든 모습: 팔을 젖힘 → 배에 안고 키움 → 다 되면 머리 위로 치켜듦. 걸을 때는 뒤뚱거립니다.
func _carry() -> void:
	if not big:
		_play("throw", 0 if t < 0.04 else 1)
		return
	var x := clampf((t - Rules.SNOW.tap) / (Rules.SNOW.grow - Rules.SNOW.tap), 0.0, 1.0)
	_play("heave", 0 if x < 0.5 else 1 if x < 1.0 else 2 if t - Rules.SNOW.grow < 0.06 else 3 + int(t * 6.0) % 2)
	_waddle = fposmod(_waddle + drift.length() * who.get_process_delta_time() / 74.0, 2.0)
	var on := clampf(drift.length() / 90.0, 0.0, 1.0)
	figure().rotation = sin(_waddle * PI) * 0.07 * on
	figure().position.y = -absf(sin(_waddle * PI)) * 7.0 * on
	if _ripe:
		figure().scale = Vector2.ONE * (1.0 + 0.07 * _pop)


## 걷기와 구르기는 hero.gd 가 하므로, 그 그림 위에 지금의 몸짓만 덮어 그립니다.
func _play(motion: String, frame: int, toward := Vector2.INF) -> void:
	if toward != Vector2.INF:
		who.facing = toward
	figure().show_frame(motion, frame, who.facing)


func _flinch(x: float) -> void:
	_play("hurt", mini(int(x * 2.0), maxi(figure().row_frames("hurt", who.facing) - 1, 0)))
	figure().position.x = 5.0 * _out() * (1.0 - x)
