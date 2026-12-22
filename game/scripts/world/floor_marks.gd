class_name FloorMarks
extends Node2D
## 적의 공격이 닿을 자리를 바닥에 그려 알립니다. 판정과 같은 값(Rules)을 읽습니다.

var world: Fight


func _draw() -> void:
	for foe in world.foes:
		if not foe.warning():
			continue
		var ripe := foe.ripe()
		if foe.kind == "sword":
			_draw_fan(foe, ripe)
		else:
			_draw_line(foe, ripe)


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


func _draw_line(foe: Bandit, ripe: float) -> void:
	var locked: bool = foe.t >= foe.rules.warn - foe.rules.lock
	var from := foe.position + foe.facing * 30.0
	var to := from + foe.facing * 640.0
	draw_line(from, to, Color(0.95, 0.22, 0.12, 0.45 if locked else 0.18), 18.0 if locked else 8.0)
	draw_line(from, from.lerp(to, ripe), Color(1.0, 0.5, 0.3, 0.5), 3.0)
