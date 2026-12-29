class_name Smoke
extends Node2D
## 굴뚝과 가마에서 오르는 연기. 맵 json 에 자리만 적으면 어느 맵에서나 오릅니다. 그림은 tools/art/village_homes.py 의 puffs 가 만듭니다.
##
##   "smoke": [[x, 화면 y, 크기], [x, y, 크기, "이름"], [x, y, 크기, "이름", "빛깔"], ...]
##
## 크기는 1 이 집의 굴뚝이고, 2 까지 커집니다(더 크고 높이 오름). 이름을 적은 것은 power("이름", 0) 으로 끄고 power("이름", 1) 로 다시 피웁니다. 한 이름을 여럿이 써도 됩니다.
## 빛깔은 곱하는 색이라 흰 연기가 그 빛깔이 됩니다(숯가마의 짙은 연기는 "8d8796" 쯤). 끄면 오르던 연기는 마저 오르고 새로 나지 않습니다.
## 화면에 들어올 것만 그립니다. 하늘빛에 함께 물들어 밤에는 어둡습니다.

const PUFF := "res://assets/map/puff.png"
const CELL := 80
const STAGES := 14
const KINDS := 3
const EVERY := 0.50       # 한 덩이가 나고 다음 덩이가 나기까지
const LIFE := 6.0         # 한 덩이가 사라지기까지
const RISE := 34.0
const WIND := 9.0         # 바람은 동쪽으로 붑니다
const THIN := 0.55        # 이만큼 산 뒤부터 옅어집니다
const REACH := 420.0      # 가장 큰 연기가 굴뚝에서 뻗는 거리. 이보다 멀리 화면을 벗어난 굴뚝은 그리지 않습니다

var _sheet: Texture2D
var _vents: Array[Dictionary] = []
var _t := 40.0            # 맵을 열 때 이미 오르고 있습니다


func setup(rows: Array) -> void:
	_sheet = load(PUFF)
	for row: Array in rows:
		_vents.append({"at": Vector2(row[0], row[1]), "size": row[2] if row.size() > 2 else 1.0, "id": row[3] if row.size() > 3 else "", "tint": Color(row[4]) if row.size() > 4 else Color.WHITE,
			"from": -INF, "to": INF, "seed": _vents.size() * 131})


## 처음 모습으로. cold 에 적힌 이름의 굴뚝만 꺼져 있습니다(맵 json 의 cold).
func reset(cold: Array) -> void:
	for vent in _vents:
		power(vent.id, 0.0 if cold.has(vent.id) else 1.0, true)


## 그 이름의 굴뚝을 피우거나(1) 끕니다(0). now 이면 이미 오르던 것처럼, 또는 오르던 것까지 바로 바꿉니다.
func power(id: String, much: float, now := false) -> void:
	for vent in _vents:
		if vent.id != id:
			continue
		var on: bool = vent.to == INF
		if much > 0.0 and (not on or now):
			vent.from = -INF if now else _t
			vent.to = INF
		elif much <= 0.0 and (on or now):
			vent.to = -INF if now else _t


## 그 이름의 굴뚝에서 연기가 나고 있는지.
func burning(id: String) -> bool:
	return _vents.any(func(vent: Dictionary) -> bool: return vent.id == id and vent.to == INF)


## seen 은 지금 화면에 보이는 자리(Fight.shown)이고, 굴뚝을 적은 좌표와 같은 좌표입니다.
func step(dt: float, seen: Rect2) -> void:
	_t += dt
	var near := seen.grow(REACH)
	for vent in _vents:
		vent.seen = near.has_point(vent.at)
	visible = _vents.any(func(vent: Dictionary) -> bool: return vent.seen)
	if visible:
		queue_redraw()


func _draw() -> void:
	for vent in _vents:
		if not vent.get("seen", true):
			continue
		var size: float = vent.size
		var newest := int(_t / EVERY)
		for n in range(newest - int(LIFE / EVERY), newest + 1):      # 오래된 것부터 그려, 갓 나온 덩이가 앞에 옵니다
			var born := n * EVERY
			var x := (_t - born) / LIFE
			if x < 0.0 or x >= 1.0 or born < vent.from or born > vent.to:
				continue
			var dice := hash(n * 7919 + int(vent.seed))
			var luck := float(dice % 1000) / 1000.0
			var up := RISE * lerpf(0.85, 1.12, luck) * LIFE * x * (0.6 + 0.4 * size)
			var side := (WIND * LIFE * x * x * 1.7 + sin(born * 0.9 + up * 0.03) * 5.0 * x + (luck - 0.5) * 9.0 * x) * size
			var at: Vector2 = (vent.at + Vector2(side, -up)).round()
			var stage := clampi(int((1.0 + 8.0 * pow(x, 0.62) + luck) * size), 0, STAGES - 1)
			var tint: Color = vent.tint
			tint.a = 0.86 * (1.0 - smoothstep(THIN, 1.0, x)) * minf(x * 14.0, 1.0)
			draw_texture_rect_region(_sheet, Rect2(at - Vector2.ONE * CELL * 0.5, Vector2.ONE * CELL), Rect2(stage * CELL, dice / 1000 % KINDS * CELL, CELL, CELL), tint)
