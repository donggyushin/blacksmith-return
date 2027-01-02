class_name Cheer
extends Node2D
## 신이 난 곰(actors/bear.gd 의 merry)의 머리 옆에서 피어오르는 음표. 신이 난 동안에는 더 빨리 달리고 벼르는 시간도 짧으므로, 그것을 눈으로 알 수 있게 합니다.

const RISE := 96.0       # 떠오르는 높이와
const LAP := 1.3         # 거기까지 걸리는 시간
const CELL := 6          # 음표의 한 칸(px)
const EDGE := 2          # 둘레의 어두운 선
const INK := Color(0.16, 0.08, 0.10, 0.9)
const WARM := Color("ffb25c")
const LIGHT := Color("ffe0a0")      # 맨 윗줄
## 음표 둘. # 이 칠하는 칸입니다.
const NOTES := [
	["..##.", "..#.#", "..#.#", "..#..", "###..", "###.."],
	[".#####", ".#...#", ".#...#", "##..##", "##..##"],
]

var _arts: Array[ImageTexture] = []
var _t := 0.0
var _show := 0.0


func _init() -> void:
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	visible = false
	for rows: Array in NOTES:      # 한 장으로 그려 두어야 흐려질 때 칸과 칸이 겹친 자리가 비치지 않습니다
		var image := Image.create_empty((rows[0] as String).length() * CELL + EDGE * 2, rows.size() * CELL + EDGE * 2, false, Image.FORMAT_RGBA8)
		for more: int in [EDGE, 0]:
			for y in rows.size():
				for x in (rows[y] as String).length():
					if rows[y][x] == "#":
						image.fill_rect(Rect2i(EDGE + x * CELL, EDGE + y * CELL, CELL, CELL).grow(more), INK if more > 0 else (LIGHT if y == 0 else WARM))
		_arts.append(ImageTexture.create_from_image(image))


## at 은 표시를 둘 자리(발에서 잰 것)입니다. on 을 끄면 떠오르던 것까지 흐려지며 사라집니다.
func follow(on: bool, at: Vector2, dt: float) -> void:
	_show = move_toward(_show, 1.0 if on else 0.0, dt * 4.0)
	_t = _t + dt if _show > 0.0 else 0.0
	visible = _show > 0.0
	if on:
		position = at
	if visible:
		queue_redraw()


func _draw() -> void:
	for i in 2:
		var turn := _t / LAP + i * 0.5
		if turn < 1.0 and i > 0:      # 처음에는 하나씩 피어오릅니다
			continue
		var x := fposmod(turn, 1.0)
		var spot := (Vector2(14.0 * sin(x * 8.0 + i * 2.0) + 26.0 * i, -RISE * x) / 2.0).round() * 2.0
		draw_texture(_arts[(int(turn) + i) % _arts.size()], spot, Color(1, 1, 1, _show * smoothstep(0.0, 0.12, x) * (1.0 - smoothstep(0.7, 1.0, x))))
