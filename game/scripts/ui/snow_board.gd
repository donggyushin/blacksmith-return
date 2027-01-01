class_name SnowBoard
extends RefCounted
## 눈싸움 동안의 화면 칸(hud.gd 가 그리는 동안 부릅니다). 왼쪽 위는 모루와 토비, 오른쪽 위는 리드와 에일라입니다.
## 쌓인 눈만큼 초상화가 아래에서부터 덮이고, 눈사람이 되면 그 자리에 눈사람의 얼굴이 나옵니다. 털려 나가는 동안에는 위에서부터 다시 얼굴이 보입니다.
## 오른쪽 아래의 공격 칸에는 뭉쳐 둔 눈뭉치가 보입니다. 누르고 있으면 한 덩이로 커지고, 눈을 푸는 동안에는 둘레가 차오릅니다.

const EDGE := 18.0        # 화면 모서리에서
const STEP := 58.0        # 초상화 사이
const BALL := preload("res://assets/props/snowball.png")
const BIG_BALL := preload("res://assets/props/snowball_big.png")
const EYE := Color("2a2530")
const CARROT := Color("e8813a")

var _level := {}          # 사람 → 지금 보이는 눈의 높이 0~1
var _jolt := {}           # 사람 → 맞아서 흔들리는 정도
var _was := {}            # 사람 → 마지막으로 본, 맞은 눈의 셈


func paint(face: Control, hud: Hud, fight: Snowfight, dt: float) -> void:
	for kid in fight.kids:
		var ours := kid.team == 0
		var near := kid.id in ["hero", "reed"]      # 모서리 쪽에 섭니다
		var plate: Texture2D = hud.plate(kid.id)
		var size := plate.get_size()
		var x := EDGE + (0.0 if near else STEP)
		var at := Vector2(x if ours else face.size.x - x - size.x, 14.0 + (50.0 - size.y) * 0.5)
		_watch(kid, dt)
		var jolt: float = _jolt[kid]
		at += Vector2(sin(fight.clock * 52.0) * 5.0 * jolt, 0.0).round()
		if kid.state == "frozen":      # 풀려나려고 들썩입니다
			at.x += roundf(sin(fight.clock * 34.0) * 2.0 * clampf(kid.loosened * 1.5, 0.0, 1.0))
		face.draw_texture(plate, at + Vector2(1, 3), Color(0.05, 0.06, 0.18, 0.45))
		face.draw_texture(plate, at, Color.WHITE.lerp(Color(1.5, 1.5, 1.6), jolt))
		_bury(face, at + size * 0.5, size.x * 0.5 - 5.0, _level[kid], kid)


	if fight.over():
		var x := clampf(fight.since_end() / 0.22, 0.0, 1.0)
		if fight.last == null or fight.asks_again():      # 마지막 판은 마주 선 둘의 장면으로 그대로 이어집니다
			hud.banner({"won": "이겼습니다!", "lost": "졌습니다!", "draw": "비겼습니다!"}[fight.result()], 168.0 - 22.0 * (1.0 - x), 46, Color(Hud.INK, x))
		if fight.asks_again():
			hud.banner("Q 를 누르시면 한 판 더 합니다", 212.0, 21, Color(Hud.INK, 0.9))


func _watch(kid: SnowKid, dt: float) -> void:
	var full := float(Rules.SNOW.full)
	var goal := kid.snow / full * 0.88
	if kid.state == "frozen":
		goal = lerpf(1.0, float(Rules.SNOW.left) / full * 0.88, clampf(kid.loosened, 0.0, 1.0))
	elif kid.state == "done" and kid.snow >= Rules.SNOW.full:
		goal = 1.0
	_level[kid] = lerpf(_level.get(kid, 0.0), goal, 1.0 - exp(-11.0 * dt))
	if kid.tally.taken > _was.get(kid, 0):
		_jolt[kid] = 1.0
	_was[kid] = kid.tally.taken
	_jolt[kid] = maxf(0.0, _jolt.get(kid, 0.0) - dt * 3.2)


## 둥근 틀 안을 아래에서부터 level 만큼 눈으로 덮습니다. 2px 칸입니다.
func _bury(face: Control, middle: Vector2, half: float, level: float, kid: SnowKid) -> void:
	if level < 0.02:
		return
	var x := -half
	while x < half:
		var tall := floorf(sqrt(maxf(0.0, half * half - (x + 1.0) * (x + 1.0))) / 2.0) * 2.0
		var heap := 2.0 * sin(x * 0.34 + kid.id.length()) + 1.5 * sin(x * 0.71 + 2.0 * kid.id.length())
		var top := maxf(-tall, roundf((half - half * 2.0 * level - heap * (1.0 - level)) / 2.0) * 2.0)
		if top < tall:
			face.draw_rect(Rect2(middle + Vector2(x, top), Vector2(2, tall - top)), SnowArt.MID)
			face.draw_rect(Rect2(middle + Vector2(x, top), Vector2(2, minf(4.0, tall - top))), SnowArt.LIT)
			var low := maxf(top, tall - 4.0 - maxf(0.0, x) * 0.5)
			face.draw_rect(Rect2(middle + Vector2(x, low), Vector2(2, tall - low)), SnowArt.LOW)
		x += 2.0
	if level > 0.93:      # 눈사람의 얼굴
		var wink := kid.state == "frozen" and fmod(kid.t, 2.3) < 0.12
		for side: float in [-8.0, 4.0]:
			face.draw_rect(Rect2(middle + Vector2(side, -5.0 if not wink else -3.0), Vector2(4, 4 if not wink else 2)), EYE)
		face.draw_rect(Rect2(middle + Vector2(-2, 1), Vector2(10, 2)), CARROT)
		face.draw_rect(Rect2(middle + Vector2(-2, 3), Vector2(6, 2)), CARROT.darkened(0.18))
		for dot: Vector2 in [Vector2(-8, 6), Vector2(-4, 8), Vector2(0, 9), Vector2(4, 8)]:
			face.draw_rect(Rect2(middle + dot, Vector2(2, 2)), EYE)


## 공격 칸의 안쪽(at 은 가운데, hole 은 빈 자리의 반지름).
func hand(face: Control, at: Vector2, hole: float, hero: SnowHero) -> void:
	if hero.state == "hold" and hero.big:
		var grown := clampf((hero.t - Rules.SNOW.tap) / (Rules.SNOW.grow - Rules.SNOW.tap), 0.0, 1.0)
		if grown >= 1.0:
			var beat := 0.5 + 0.5 * sin(hero.t * 14.0)
			for i in 3:
				face.draw_circle(at, hole + 6.0 + i * 5.0 + 2.0 * beat, Color(0.72, 0.86, 1.0, 0.34 - i * 0.10), true, -1.0, true)
		var wide := roundf(lerpf(26.0, hole * 1.9, grown) / 2.0) * 2.0
		face.draw_texture_rect_region(BIG_BALL, Rect2((at - Vector2.ONE * wide * 0.5).round(), Vector2.ONE * wide), Rect2(0, 0, 80, 80))
		return
	var spots: Array[Vector2] = [Vector2(0, -13), Vector2(-14, 9), Vector2(14, 9)]
	for i in spots.size():
		var got := i < hero.hands
		face.draw_texture_rect_region(BALL, Rect2((at + spots[i] - Vector2(14, 14)).round(), Vector2(28, 28)), Rect2(0, 0, 28, 28), Color.WHITE if got else Color(0.30, 0.34, 0.50, 0.55))
	if hero.state == "scoop":
		face.draw_arc(at, hole - 2.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(hero.t / Rules.SNOW.scoop, 0.0, 1.0), 40, SnowArt.MID, 5.0, true)
