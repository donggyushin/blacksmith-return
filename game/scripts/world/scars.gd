class_name Scars
extends Node2D
## 무거운 한 방이 땅에 남긴 금. 불붙은 대검이 낸 금은 한동안 달아올라 있다가 식습니다.
## 도트에 맞게 2px 네모를 이어 그립니다. 값은 보이는 것만 바꾸고 판정과는 상관없습니다.

const LIFE := 6.0         # 금이 남아 있는 시간
const FADE := 1.5         # 그 끝에서 옅어지는 시간
const HEAT := 1.6         # 달아오른 금이 식는 시간
const MOST := 6           # 한 번에 남겨 두는 금의 수
const DARK := Color(0.07, 0.05, 0.06)
const LIP := Color(0.62, 0.48, 0.40)

## 금 하나: lines 가지들(화면 자리의 점), t 지난 시간, hot 달아오른 금인지, stay 사라지지 않는 금인지.
var _scars: Array[Dictionary] = []


## at 을 가운데로 사방으로 갈라집니다. facing 쪽 가지가 더 깁니다. size 는 가장 긴 가지의 길이(땅 위의 px)입니다. stay 이면 식은 채로 계속 남습니다.
func crack(at: Vector2, facing: Vector2, size: float, hot: bool, stay := false) -> void:
	var lines: Array[PackedVector2Array] = []
	var front := Rules.ground(facing).angle()
	# 첫 가지는 facing 쪽으로 끝까지 곧게 뻗고, 나머지는 둘레로 짧게 퍼집니다
	_branch(lines, Vector2.ZERO, front, size, true, 0.3)
	var count := 6
	for i in count:
		var angle := front + TAU * (i + 0.5) / count + randf_range(-0.25, 0.25)
		var ahead := maxf(0.0, cos(angle - front))
		_branch(lines, Vector2.ZERO, angle, size * (0.3 + 0.35 * ahead) * randf_range(0.75, 1.0), true, 0.55)
	_scars.append({"at": at.round(), "lines": lines, "t": 0.0, "hot": hot, "stay": stay})
	var passing := _scars.filter(func(scar: Dictionary) -> bool: return not scar.stay)
	if passing.size() > MOST:      # 사라지지 않는 금은 세지 않습니다
		_scars.erase(passing[0])
	queue_redraw()


## bend 는 마디마다 꺾이는 정도입니다.
func _branch(lines: Array[PackedVector2Array], from: Vector2, angle: float, length: float, forks: bool, bend: float) -> void:
	var points := PackedVector2Array([Rules.screen(from)])
	var at := from
	var gone := 0.0
	while gone < length:
		var step := randf_range(9.0, 17.0)
		at += Vector2.from_angle(angle + randf_range(-bend, bend)) * step
		gone += step
		points.append(Rules.screen(at))
		if forks and gone > length * 0.3 and randf() < 0.4:
			_branch(lines, at, angle + (0.9 if randf() < 0.5 else -0.9), length * randf_range(0.2, 0.4), false, 0.55)
	lines.append(points)


func clear() -> void:
	_scars.clear()
	queue_redraw()


func step(dt: float) -> void:
	if _scars.is_empty():
		return
	for i in range(_scars.size() - 1, -1, -1):
		if _scars[i].stay:
			continue
		_scars[i].t += dt
		if _scars[i].t >= LIFE:
			_scars.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for scar in _scars:
		var left := clampf((LIFE - scar.t) / FADE, 0.0, 1.0)
		var heat := clampf(1.0 - scar.t / HEAT, 0.0, 1.0) if scar.hot else 0.0
		for points: PackedVector2Array in scar.lines:
			for i in points.size() - 1:
				# 가운데에 가까운 마디일수록 굵습니다
				var wide := 4.0 if i < 2 and points.size() > 4 else 2.0
				_line(scar.at + points[i] + Vector2(0, 2), scar.at + points[i + 1] + Vector2(0, 2), wide, Color(LIP, 0.22 * left))
				_line(scar.at + points[i], scar.at + points[i + 1], wide, Color(DARK, 0.8 * left))
				if heat > 0.0:
					var glow := Color(1.0, 0.45 + 0.4 * heat, 0.2 + 0.4 * heat * heat, heat)
					_line(scar.at + points[i], scar.at + points[i + 1], wide if heat > 0.5 else 2.0, glow)


## 2px 칸에 맞춘 네모를 이어 그은 줄.
func _line(a: Vector2, b: Vector2, wide: float, color: Color) -> void:
	var count := maxi(1, int(maxf(absf(b.x - a.x), absf(b.y - a.y)) / 2.0))
	for i in count:
		var at := (a.lerp(b, float(i) / count) / 2.0).floor() * 2.0
		draw_rect(Rect2(at, Vector2(wide, wide)), color)
