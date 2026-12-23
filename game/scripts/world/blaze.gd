class_name Blaze
extends Node2D
## 불붙은 대검이 바닥에 남긴 불(Rules.CHIEF_FIRE). 닿으면 데고, 구르는 동안에는 지나갈 수 있습니다.
## 이 노드는 바닥의 붉은 빛을 그리고, 불꽃(Flame)은 사람과 앞뒤로 정렬되게 사람의 층에 둡니다.

var world: Fight
## 불 하나: at 자리, wait 붙기까지 남은 시간, life 타는 시간, t 붙은 뒤 지난 시간, flame 불꽃.
var _spots: Array[Dictionary] = []
## 굴에서는 불이 둘레를 함께 밝힙니다. 빛은 하나만 두고 타는 불들의 가운데로 옮깁니다(한 그림에 닿는 빛의 수에 한도가 있습니다).
var _lamp: PointLight2D


func _ready() -> void:
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = glow
	_lamp = Flame.light(620.0, 0.0, Color("ff8a3a"))
	_lamp.enabled = false
	add_child(_lamp)


## 내려찍은 자리(from)에서 facing 쪽으로 뻗는 한 줄. 가까운 데부터 차례로 붙습니다.
func line(from: Vector2, facing: Vector2) -> void:
	var fire: Dictionary = Rules.CHIEF_FIRE
	var along := Rules.screen(Rules.ground(facing).normalized())
	var d: float = fire.from
	while d <= fire.reach:
		add(from + along * d, (d - fire.from) / fire.speed, fire.life)
		d += fire.every


## 가로로 벤 자리. center 에서 facing 을 가운데로 arc 도, 베는 쪽부터 차례로 붙습니다. reverse 는 되돌려 벨 때입니다.
func crescent(center: Vector2, facing: Vector2, arc: float, reverse := false) -> void:
	var fire: Dictionary = Rules.CHIEF_FIRE
	var middle := Rules.ground(facing).angle()
	var half := deg_to_rad(arc * 0.5)
	var count := maxi(2, int(half * 2.0 * fire.arc_at / fire.every))
	for i in count + 1:
		var angle := middle - half + half * 2.0 * i / count
		add(center + Rules.screen(Vector2.from_angle(angle) * fire.arc_at), 0.02 * (count - i if reverse else i), fire.arc_life)


## 뛰어 내려찍은 자리의 둘레. 안에 선 우두머리를 베려면 굴러 들어가야 합니다.
func ring(center: Vector2, radius: float) -> void:
	var fire: Dictionary = Rules.CHIEF_FIRE
	var count := maxi(6, int(TAU * radius / fire.every))
	for i in count:
		add(center + Rules.screen(Vector2.from_angle(TAU * i / count) * radius), 0.01 * i, fire.ring_life)


## 걸을 수 없는 자리(벽, 큰 물건)에는 붙지 않습니다.
func add(at: Vector2, wait: float, life: float) -> void:
	if world.settle(at).distance_squared_to(at) > 4.0:
		return
	_spots.append({"at": at, "wait": maxf(wait, 0.001), "life": life, "t": 0.0, "flame": null})


## at 에서 margin 안에 타고 있거나 곧 붙을 불이 있는지. 시험의 봇이 씁니다.
func hot(at: Vector2, margin := 0.0) -> bool:
	return _spots.any(func(spot: Dictionary) -> bool: return Rules.span(at - spot.at) < Rules.CHIEF_FIRE.radius + margin)


## at 에서 가장 가까운 불의 자리. 없으면 Vector2.INF.
func nearest(at: Vector2) -> Vector2:
	var best := Vector2.INF
	for spot in _spots:
		if best == Vector2.INF or Rules.span(at - spot.at) < Rules.span(at - best):
			best = spot.at
	return best


func count() -> int:
	return _spots.size()


func clear() -> void:
	for spot in _spots:
		if spot.flame:
			spot.flame.queue_free()
	_spots.clear()
	_lamp.enabled = false
	queue_redraw()


func step(dt: float) -> void:
	var fire: Dictionary = Rules.CHIEF_FIRE
	var hero := world.hero
	var lit := 0.0
	var middle := Vector2.ZERO
	for i in range(_spots.size() - 1, -1, -1):
		var spot := _spots[i]
		if spot.wait > 0.0:
			spot.wait -= dt
			if spot.wait > 0.0:
				continue
			spot.flame = Flame.column(Vector2.ZERO, 18.0, 58.0)
			spot.flame.position = spot.at
			world.people_layer().add_child(spot.flame)
		spot.t += dt
		var left: float = spot.life - spot.t
		if left <= 0.0:
			spot.flame.queue_free()
			_spots.remove_at(i)
			continue
		var strong := clampf(left / 0.5, 0.0, 1.0)
		spot.flame.power = minf(spot.t / 0.1, 1.0) * (1.35 if spot.t < fire.flare_time else 1.0) * strong
		lit += strong
		middle += spot.at * strong
		# 꺼져 가는 불은 뜨겁지 않습니다. 보이는 것보다 조금 일찍 식어야 억울하지 않습니다
		if left > 0.35 and hero.alive() and Rules.span(hero.position - spot.at) < fire.radius + hero.radius * 0.5:
			var away: Vector2 = hero.position - spot.at
			world.hero_hit(fire.flare if spot.t < fire.flare_time else fire.burn, away if away != Vector2.ZERO else Vector2.DOWN, 30.0)
	_lamp.enabled = lit > 0.0
	if lit > 0.0:
		_lamp.position = middle / lit + Vector2(0, -20)
		_lamp.energy = minf(lit / 5.0, 1.0) * (1.0 + 0.06 * sin(world.clock * 17.0))
	queue_redraw()


func _draw() -> void:
	var fire: Dictionary = Rules.CHIEF_FIRE
	for spot in _spots:
		if spot.wait > 0.0:
			continue
		var strong := clampf((spot.life - spot.t) / 0.5, 0.0, 1.0) * minf(spot.t / 0.1, 1.0)
		draw_set_transform(spot.at, 0.0, Vector2(1.0, Rules.SQUASH))
		draw_circle(Vector2.ZERO, fire.radius * 1.35, Color(1.0, 0.30, 0.06, 0.13 * strong))
		draw_circle(Vector2.ZERO, fire.radius * 0.9, Color(1.0, 0.52, 0.14, 0.20 * strong))
	draw_set_transform(Vector2.ZERO)
