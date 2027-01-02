class_name FloorMarks
extends Node2D
## 적의 공격이 닿을 자리를 바닥에 그려 알립니다. 판정과 같은 값(Rules)을 읽습니다.

var world: Fight


func _draw() -> void:
	for spot: Dictionary in world.puddles():
		_draw_puddle(spot)
	world.party.webs.paint(self)
	world.romp.paint(self)
	if world.hearth:
		world.hearth.paint(self)
	if world.guest and world.guest.ready_to_trip > 0.0:
		_draw_catch(world.guest)
	for mate in world.party.mates:
		if mate.mode == "down":
			_draw_help(mate)
	for who: Node2D in world.party.ills:
		if world.party.bound(who):
			_draw_bound(who)
	for foe in world.foes:
		if foe.dizzy() > 0.0:
			_draw_left(foe, foe.dizzy() / float(Rules.CALL.reel), 46.0)
		if foe is Beast:
			_draw_beast(foe)
		if foe.sneaky and not foe.awake and foe.alive() and not world.cinema.busy:
			_draw_sight(foe)
		if not foe.warning():
			continue
		if foe is Chief or foe is Beast or not foe.marks().is_empty():
			_draw_marks(foe)
			continue
		var ripe := foe.ripe()
		if foe.kind == "sword":
			_draw_fan(foe, ripe)
		else:
			_draw_line(foe, ripe)


## 터진 슬라임이 바닥에 남긴 젤리. 도트에 맞춰 2px 칸의 가로줄로 그리고, 스며들며 작아집니다.
func _draw_puddle(spot: Dictionary) -> void:
	var left: float = 1.0 - spot.t / spot.life
	var wide: float = spot.size * minf(1.0, 0.45 + spot.t * 6.0) * (0.7 + 0.3 * left)
	var tall := wide * 0.42
	var y := -tall
	while y < tall:
		var half := roundf(wide * sqrt(maxf(0.0, 1.0 - y * y / (tall * tall))) * (1.0 + 0.10 * sin(y * 1.7 + spot.at.x)) * 0.5) * 2.0
		draw_rect(Rect2((spot.at / 2.0).round() * 2.0 + Vector2(-half, y), Vector2(half * 2.0, 2.0)), Color(spot.color, 0.62 * minf(1.0, left * 2.0)))
		if absf(y + tall * 0.4) < 2.0:      # 윗쪽의 밝은 줄 하나
			draw_rect(Rect2((spot.at / 2.0).round() * 2.0 + Vector2(-half * 0.55, y), Vector2(half * 0.6, 2.0)), Color(1, 1, 1, 0.4 * minf(1.0, left * 2.0)))
		y += 2.0


## 동행이 발을 걸 채비를 한 자리. 훔쳐 달아나는 고블린을 이 고리 안으로 몰면 걸려 넘어집니다. 적의 예고(붉은빛)와 헷갈리지 않게 천천히 도는 흰 점선입니다.
## 꽃과 풀이 많은 밝은 땅에서도 보이게, 바닥을 옅게 눌러 깔고 점선에 어두운 테를 두릅니다. 채비가 끝나면 고리가 퍼져 나가 눈길을 끕니다.
func _draw_catch(mate: Companion) -> void:
	var full := mate.ready_to_trip
	var far: float = Rules.MATE.reach * (0.6 + 0.4 * full)
	var disc := PackedVector2Array()
	for i in 32:
		disc.append(mate.position + Rules.screen(Vector2.from_angle(TAU * i / 32.0)) * far)
	draw_colored_polygon(disc, Color(0.07, 0.07, 0.03, 0.26 * full))
	for layer: Array in [[Color(0.10, 0.07, 0.03, 0.75), 8.0], [Color(1.0, 0.98, 0.88), 4.0]]:
		for i in 8:
			var points := PackedVector2Array()
			for k in 6:
				points.append(mate.position + Rules.screen(Vector2.from_angle(TAU * (i + k * 0.12) / 8.0 + world.clock * 0.9)) * far)
			draw_polyline(points, Color(layer[0], layer[0].a * full), layer[1])
	if full >= 1.0:
		var wave := fposmod(world.clock, 1.0)
		var points := PackedVector2Array()
		for i in 33:
			points.append(mate.position + Rules.screen(Vector2.from_angle(TAU * i / 32.0)) * far * (1.0 + 0.45 * wave))
		draw_polyline(points, Color(1.0, 0.98, 0.88, 0.75 * (1.0 - wave)), 3.0)


## 틈이 난 괴물의 발밑에는 금빛 고리를, 괴물이 지금 치려고 벼르는 사람의 발밑에는 붉은 고리를 그립니다. 혼자 싸울 때는 노릴 사람이 하나뿐이라 붉은 고리를 그리지 않습니다.
func _draw_beast(foe: Beast) -> void:
	if foe.gap > 0.0 and foe.alive():
		_draw_left(foe, foe.gap / foe.gap_full, foe.radius + 26.0)
	if world.party.on() and foe.alive() and foe.warning() and foe.singles() and world.party.up(foe.prey):
		var beat := 0.5 + 0.5 * sin(world.clock * 16.0)
		for layer: Array in [[Color(0.20, 0.03, 0.02, 0.6), 6.0], [Color(1.0, 0.36, 0.22, 0.65 + 0.35 * beat), 3.0]]:
			for i in 4:
				var points := PackedVector2Array()
				for k in 6:
					points.append(foe.prey.position + Rules.screen(Vector2.from_angle(TAU * (i + 0.14 + k * 0.144) / 4.0)) * (36.0 + 3.0 * beat))
				draw_polyline(points, layer[0], layer[1])


## 주저앉은 동료의 발밑. 이 고리 안에 멈춰 서 있으면 일으켜 세웁니다. 차오른 만큼 초록으로 이어집니다.
func _draw_help(mate: Fellow) -> void:
	var far: float = Rules.PARTY.near
	var beat := 0.5 + 0.5 * sin(world.clock * 5.0)
	var disc := PackedVector2Array()
	for i in 32:
		disc.append(mate.position + Rules.screen(Vector2.from_angle(TAU * i / 32.0)) * far)
	draw_colored_polygon(disc, Color(0.30, 0.75, 0.55, 0.10 + 0.06 * beat))
	for layer: Array in [[Color(0.04, 0.10, 0.08, 0.7), 8.0], [Color(0.80, 1.0, 0.90, 0.75 + 0.25 * beat), 4.0]]:
		for i in 10:
			var points := PackedVector2Array()
			for k in 5:
				points.append(mate.position + Rules.screen(Vector2.from_angle(TAU * (i + k * 0.13) / 10.0 + world.clock * 0.5)) * far)
			draw_polyline(points, layer[0], layer[1])
	if mate.lift > 0.0:
		for layer: Array in [[Color(0.04, 0.10, 0.08, 0.8), 12.0], [Color("7df0b4"), 7.0]]:
			var points := PackedVector2Array()
			for i in 33:
				points.append(mate.position + Rules.screen(Vector2.from_angle(-PI * 0.5 + TAU * minf(mate.lift, 1.0) * i / 32.0)) * far)
			draw_polyline(points, layer[0], layer[1])


## 거미줄에 묶였거나 얼어붙은 사람의 발밑. 풀릴 때까지 남은 만큼 고리가 줄어듭니다. 누를 때마다 뚝뚝 줄어, 빠르게 누를수록 빨리 풀리는 것이 보입니다.
func _draw_bound(who: Node2D) -> void:
	var ill: Dictionary = world.party.ills[who]
	var part := clampf(float(ill.left) / float(Rules.ILLS[ill.id]["time" if who == world.hero else "mate"]), 0.0, 1.0)
	for layer: Array in [[Color(0.08, 0.07, 0.12, 0.8), 9.0, 1.0], [Color(0.55, 0.62, 0.70, 0.55), 5.0, 1.0], [Color("f4f7f8") if ill.id == "web" else Frost.BLUE, 5.0, part]]:
		var points := PackedVector2Array()
		for i in 33:
			points.append(who.position + Rules.screen(Vector2.from_angle(-PI * 0.5 + TAU * float(layer[2]) * i / 32.0)) * 46.0)
		draw_polyline(points, layer[0], layer[1])


## 지금 베면 크게 드는 적의 발밑(손목을 맞아 휘청이는 졸개, 틈이 난 괴물). 남은 시간(part)만큼 고리가 줄어들고, 적의 예고(붉은빛)와 헷갈리지 않게 금빛입니다.
func _draw_left(foe: Bandit, part: float, wide: float) -> void:
	var pop := clampf((foe.t if foe.dizzy() > 0.0 else (1.0 - part) * 3.0) * 6.0, 0.0, 1.0)
	var far := wide + 26.0 * (1.0 - pop)
	var disc := PackedVector2Array()
	for i in 28:
		disc.append(foe.position + Rules.screen(Vector2.from_angle(TAU * i / 28.0)) * far)
	draw_colored_polygon(disc, Color(1.0, 0.80, 0.30, 0.16 * pop))
	for layer: Array in [[Color(0.16, 0.09, 0.03, 0.75), 8.0], [Color("ffd65a"), 4.0]]:
		var points := PackedVector2Array()
		for i in 29:
			points.append(foe.position + Rules.screen(Vector2.from_angle(-PI * 0.5 + TAU * part * i / 28.0)) * far)
		draw_polyline(points, Color(layer[0], layer[0].a * pop), layer[1])


## 눈치채지 못한 적의 시야. 안에 머무는 동안 눈에서부터 차오릅니다.
## 가까운 보초(SIGHT.show)의 것과, 멀어도 화면에 보이는 보초의 것은 모두 그립니다. 카메라가 물러나 있어도 멈춰서 길을 고를 수 있어야 합니다.
func _draw_sight(foe: Bandit) -> void:
	var seen := world.shown()
	var out := foe.position.distance_to(foe.position.clamp(seen.position, seen.end))
	var near := clampf(maxf(Rules.SIGHT.show - Rules.span(world.hero.position - foe.position), 120.0 - out) / 120.0, 0.0, 1.0)
	near *= 1.0 - clampf(foe.fooled / Rules.EXCUSE.back, 0.0, 1.0)      # 변명에 넘어간 동안에는 보지 않습니다
	if near <= 0.0:
		return
	var edge := PackedVector2Array()
	var full := PackedVector2Array([foe.position])
	var half := deg_to_rad(Rules.SIGHT.arc * 0.5)
	var middle := foe.gaze
	for i in 41:
		var way := Vector2.from_angle(middle - half + half * 2.0 * i / 40.0)
		way.y *= Rules.SQUASH
		var far := world.clear_way(foe.position, way, Rules.SIGHT.reach)
		edge.append(foe.position + way * far)
		full.append(foe.position + way * minf(far, Rules.SIGHT.reach * maxf(foe.noticed, 0.01)))
	var yellow := Color(1.0, 0.84, 0.34)
	var whole := PackedVector2Array([foe.position])
	whole.append_array(edge)
	draw_colored_polygon(whole, Color(yellow, 0.15 * near))
	if foe.noticed > 0.02:
		draw_colored_polygon(full, Color(1.0, 0.74, 0.20, 0.34 * near))
	whole.append(foe.position)
	draw_polyline(whole, Color(yellow, 0.55 * near), 2.0)


func _draw_fan(foe: Bandit, ripe: float) -> void:
	# 휘두르며 조금 내딛는 만큼 앞에 그립니다.
	var center := foe.position + foe.facing * float(foe.rules.lunge) * 0.4
	var middle := Rules.ground(foe.facing).angle()
	var half := deg_to_rad(foe.rules.arc * 0.5)
	for layer: Array in [[1.0, 0.2], [ripe, 0.3]]:
		var points := PackedVector2Array([center])
		for i in 15:
			var angle := middle - half + half * 2.0 * i / 14.0
			points.append(center + Vector2(cos(angle), sin(angle) * Rules.SQUASH) * (float(foe.rules.reach) + 8.0) * maxf(layer[0], 0.05))
		draw_colored_polygon(points, Color(0.95, 0.22, 0.12, layer[1]))
		if layer[0] == 1.0:
			points.append(center)
			draw_polyline(points, Color(1.0, 0.45, 0.3, 0.6), 2.0)


## 우두머리와 몬스터의 예고. 모양과 크기는 판정과 같은 값(Bandit.marks)이고, 안쪽이 다 차는 순간에 내려칩니다.
## 방향을 굳히면 테두리가 밝아집니다. 불이 뻗어 갈 자리(hot)는 주황 테두리로만 알립니다.
func _draw_marks(foe: Bandit) -> void:
	var all := foe.ripe()
	for mark: Dictionary in foe.marks():
		var ripe := float(mark.get("ripe", all))      # 저마다 다른 때에 닿는 것(걷어차인 눈덩이)은 차오르는 정도를 따로 적습니다
		if mark.shape == "ring":
			_draw_ring(mark, ripe, foe.locked)
			continue
		if mark.shape == "wave":
			_draw_wave(mark)
			continue
		if mark.has("spared"):
			_draw_breath(mark, ripe, foe.locked)
			continue
		if mark.has("later"):
			_draw_path(mark, ripe)
			continue
		var hot: bool = mark.get("hot", false)
		var whole := _shape(mark, 1.0)
		if mark.get("cold", false):      # 대장의 입김: 다치지는 않고 얼어붙는 자리라 푸르게 그립니다
			draw_colored_polygon(whole, Color(0.45, 0.74, 1.0, 0.16))
			draw_colored_polygon(_shape(mark, maxf(ripe, 0.05)), Color(0.62, 0.86, 1.0, 0.20))
			whole.append(whole[0])
			draw_polyline(whole, Color(0.03, 0.10, 0.22, 0.60), 7.0)
			draw_polyline(whole, Color(0.78, 0.93, 1.0, 0.85), 3.0)
			continue
		if hot:
			draw_colored_polygon(whole, Color(1.0, 0.5, 0.1, 0.10))
			whole.append(whole[0])
			draw_polyline(whole, Color(1.0, 0.62, 0.2, 0.5 + 0.3 * ripe), 2.0)
			continue
		# 북쪽 길의 괴물은 꽃과 풀이 우거진 밝은 땅에서 여럿이 한꺼번에 덤빕니다. 풀빛에 묻히지 않게 더 진하게 칠하고 어두운 테를 두릅니다
		var loud := foe is Beast
		draw_colored_polygon(whole, Color(0.92, 0.10, 0.08, 0.40) if loud else Color(0.95, 0.22, 0.12, 0.2))
		draw_colored_polygon(_shape(mark, maxf(ripe, 0.05)), Color(1.0, 0.16, 0.08, 0.42) if loud else Color(0.95, 0.22, 0.12, 0.3))
		whole.append(whole[0])
		if loud:
			draw_polyline(whole, Color(0.20, 0.02, 0.03, 0.70), 7.0)
		draw_polyline(whole, Color(1.0, 0.8, 0.6, 0.95) if foe.locked else Color(1.0, 0.45, 0.3, 0.6), 3.0 if foe.locked else 2.0)


## 곰이 데굴데굴 굴러갈 길의 한 토막. 굴러가는 쪽으로 화살표가 흐르고, 아직 차례가 아닌 토막(later)은 옅습니다.
func _draw_path(mark: Dictionary, ripe: float) -> void:
	var whole := _shape(mark, 1.0)
	var pale := 0.5 if mark.later else 1.0
	draw_colored_polygon(whole, Color(0.92, 0.10, 0.08, 0.36 * pale))
	if not mark.later:
		draw_colored_polygon(_shape(mark, maxf(ripe, 0.05)), Color(1.0, 0.16, 0.08, 0.30))
	var along := Rules.ground(mark.facing).normalized()
	var side := Vector2(-along.y, along.x) * float(mark.wide) * 0.5
	for hand: float in [-1.0, 1.0]:
		var from: Vector2 = mark.from + Rules.screen(along * float(mark.near) + side * hand)
		var to: Vector2 = mark.from + Rules.screen(along * float(mark.far) + side * hand)
		draw_line(from, to, Color(0.20, 0.02, 0.03, 0.70 * pale), 7.0)
		draw_line(from, to, Color(1.0, 0.8, 0.6, 0.95 * pale), 3.0)
	var at := float(mark.near) + 90.0 + fmod(world.clock * 260.0, 150.0)
	while at < float(mark.far) - 40.0:
		var tip: Vector2 = mark.from + Rules.screen(along * at)
		for layer: Array in [[Color(0.20, 0.02, 0.03, 0.55 * pale), 13.0], [Color(1.0, 0.82, 0.66, 0.9 * pale), 6.0]]:
			draw_polyline(PackedVector2Array([tip + Rules.screen(-along * 42.0 + side * 0.34), tip, tip + Rules.screen(-along * 42.0 - side * 0.34)]), layer[0], layer[1])
		at += 150.0


## 안쪽이 빈 고리(철퇴를 크게 휘돌리는 자리). 안쪽은 안전하므로 칠하지 않고, 안쪽 테두리를 밝게 그려 들어갈 자리를 알립니다.
func _draw_ring(mark: Dictionary, ripe: float, locked: bool) -> void:
	var outs: PackedFloat32Array = mark.outs
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	var full := PackedVector2Array()
	for i in outs.size():
		var way := Rules.screen(Vector2.from_angle(mark.start + mark.span * i / maxf(outs.size() - 1, 1.0)))
		var far := maxf(outs[i], mark.inner)
		inner.append(mark.from + way * float(mark.inner))
		outer.append(mark.from + way * far)
		full.append(mark.from + way * lerpf(mark.inner, far, ripe))
	for i in outs.size() - 1:
		if outer[i].distance_to(inner[i]) < 2.0 or outer[i + 1].distance_to(inner[i + 1]) < 2.0:
			continue
		draw_colored_polygon([inner[i], inner[i + 1], outer[i + 1], outer[i]], Color(0.95, 0.22, 0.12, 0.2))
		if ripe > 0.03:
			draw_colored_polygon([inner[i], inner[i + 1], full[i + 1], full[i]], Color(0.95, 0.22, 0.12, 0.3))
	if outs.size() > 1:
		var edge := Color(1.0, 0.8, 0.6, 0.95) if locked else Color(1.0, 0.45, 0.3, 0.6)
		draw_polyline(outer, edge, 3.0 if locked else 2.0)
		draw_polyline(inner, edge, 3.0 if locked else 2.0)


## 퍼져 나가는 고리(곰이 땅을 친 자리). 안쪽은 이미 지나간 자리입니다.
func _draw_wave(mark: Dictionary) -> void:
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in 49:
		var way := Rules.screen(Vector2.from_angle(TAU * i / 48.0))
		inner.append(mark.from + way * maxf(mark.inner, 4.0))
		outer.append(mark.from + way * float(mark.outer))
	for i in 48:
		draw_colored_polygon([inner[i], inner[i + 1], outer[i + 1], outer[i]], Color(0.95, 0.14, 0.09, 0.42))
	draw_polyline(outer, Color(0.20, 0.02, 0.03, 0.70), 7.0)
	draw_polyline(outer, Color(1.0, 0.8, 0.6, 0.95), 3.0)
	draw_polyline(inner, Color(1.0, 0.45, 0.3, 0.6), 2.0)


## 곰의 하품이 닿을 부채꼴. 바위와 짐의 뒤는 칠하지 않아, 숨을 자리가 붉은 바닥의 빈 데로 보입니다.
## 가운데가 뚫린 모양은 한 번에 칠할 수 없어서, 숨을 자리의 한가운데를 지나는 선마다 부채꼴을 나눠 칠합니다. 내쉬는 동안에는 눈보라가 보이게 붉은빛을 거둡니다(pale).
func _draw_breath(mark: Dictionary, ripe: float, locked: bool) -> void:
	var from: Vector2 = mark.from
	var face := Rules.ground(mark.facing).angle()
	var half := deg_to_rad(mark.arc * 0.5)
	var pale := 1.0 - 0.72 * float(mark.pale)
	var whole := _slice(from, face - half, face + half, mark.reach, 24)
	var holes: Array[PackedVector2Array] = []
	var cuts: Array[float] = [-half, half]
	for lee: Dictionary in world.gale.lees(from, float(mark.reach) + 200.0):
		var turn := wrapf(Rules.ground((lee.at as Vector2) - from).angle() - face, -PI, PI)
		if absf(turn) > half + 0.5:
			continue
		if absf(turn) < half - 0.02:
			cuts.append(turn)
		var side := Vector2(-lee.way.y, lee.way.x)
		var hole := PackedVector2Array()
		for spot: Array in [[lee.near, lee.wide], [lee.far, lee.tip], [lee.far, -lee.tip], [lee.near, -lee.wide]]:
			hole.append((lee.at as Vector2) + Rules.screen(lee.way * float(spot[0]) + side * float(spot[1])))
		holes.append(hole)
	cuts.sort()
	for layer: Array in [[1.0, Color(0.92, 0.10, 0.08, 0.26 * pale)], [ripe, Color(1.0, 0.16, 0.08, 0.24 * pale)]]:
		var far := float(mark.reach) * float(layer[0])
		if far < 30.0:
			continue
		for i in cuts.size() - 1:
			if cuts[i + 1] - cuts[i] < 0.01:
				continue
			var left: Array[PackedVector2Array] = [_slice(from, face + cuts[i], face + cuts[i + 1], far, 10)]
			for hole in holes:
				var next: Array[PackedVector2Array] = []
				for piece in left:
					next.append_array(Geometry2D.clip_polygons(piece, hole))
				left = next
			for piece in left:
				if piece.size() > 2 and not Geometry2D.is_polygon_clockwise(piece):
					_fill(piece, layer[1])
	var bright := Color(1.0, 0.8, 0.6, 0.95) if locked else Color(1.0, 0.45, 0.3, 0.7)
	for turn: float in [-half, half]:
		var edge := from + Rules.screen(Vector2.from_angle(face + turn)) * float(mark.reach)
		draw_line(from, edge, Color(0.20, 0.02, 0.03, 0.70 * pale), 7.0)
		draw_line(from, edge, Color(bright, bright.a * pale), 3.0)
	for hole in holes:      # 숨을 자리의 테두리. 부채꼴의 바깥은 그리지 않습니다
		for piece in Geometry2D.intersect_polygons(hole, whole):
			piece.append(piece[0])
			draw_polyline(piece, Color(0.10, 0.12, 0.25, 0.55), 7.0)
			draw_polyline(piece, Color(0.92, 0.97, 1.0, 0.95), 3.0)


## 부채꼴의 한 조각. 각도는 바닥에서 잰 것입니다.
func _slice(from: Vector2, one: float, two: float, far: float, parts: int) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	for k in parts + 1:
		out.append(from + Rules.screen(Vector2.from_angle(lerpf(one, two, float(k) / parts))) * far)
	return out


## 오려 내고 남은 모양을 칠합니다. 점이 겹쳐 셋씩 나눌 수 없는 것은 겹친 점을 빼고, 그래도 안 되면 두고 넘어갑니다.
func _fill(piece: PackedVector2Array, color: Color) -> void:
	var points := PackedVector2Array()
	for at in piece:
		if points.is_empty() or (points[-1].distance_to(at) > 0.6 and points[0].distance_to(at) > 0.6):
			points.append(at)
	if points.size() > 2 and not Geometry2D.triangulate_polygon(points).is_empty():
		draw_colored_polygon(points, color)


## 예고의 테두리. part 는 가까운 쪽부터 채운 정도(0~1)입니다.
func _shape(mark: Dictionary, part: float) -> PackedVector2Array:
	var from: Vector2 = mark.from
	var along := Rules.ground(mark.facing).normalized()
	var points := PackedVector2Array()
	if mark.shape == "fan" and mark.arc >= 360.0:      # 가운데 점을 넣으면 처음과 끝이 겹쳐 칠하지 못할 때가 있습니다
		for i in 32:
			points.append(from + Rules.screen(Vector2.from_angle(TAU * i / 32.0)) * float(mark.reach) * part)
		return points
	if mark.shape == "fan":
		var half := deg_to_rad(mark.arc * 0.5)
		points.append(from)
		for i in 21:
			points.append(from + Rules.screen(Vector2.from_angle(along.angle() - half + half * 2.0 * i / 20.0)) * float(mark.reach) * part)
		return points
	var side := Vector2(-along.y, along.x) * float(mark.wide) * 0.5
	var far: float = lerpf(mark.near, mark.far, part)
	for corner: Vector2 in [along * float(mark.near) - side, along * far - side, along * far + side, along * float(mark.near) + side]:
		points.append(from + Rules.screen(corner))
	return points


func _draw_line(foe: Bandit, ripe: float) -> void:
	var locked: bool = foe.t >= foe.rules.warn - foe.rules.lock
	var from := foe.position + foe.facing * 30.0
	var to := from + foe.facing * foe.aims()
	draw_line(from, to, Color(0.95, 0.22, 0.12, 0.45 if locked else 0.18), 18.0 if locked else 8.0)
	draw_line(from, from.lerp(to, ripe), Color(1.0, 0.5, 0.3, 0.5), 3.0)
