extends Node
## 싸움을 건너뛰고 끝 장면만 봅니다. 사진은 0.2초마다 찍고, 끝나면 ENDING OK 를 적습니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --ending --shots=폴더

var world: Fight
var _shots := ""
var _time := 0.0
var _next := 0.0
var _begun := false


func _ready() -> void:
	seed(3)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func think(dt: float) -> Vector2:
	if not _begun:
		_begun = true
		for foe: Bandit in world.foes.duplicate():
			world.remove(foe)
		world.hero.position = Vector2(960, 900)
		world.over = true
		world.ending.play()
	_time += dt
	if _shots != "" and _time > _next and world.ending.beat not in ["quiet", "walk"]:
		_next = _time + 0.2
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(_shots.path_join("%05d_%s.jpg" % [int(_time * 100.0), world.ending.beat]), 0.9)
	if world.ending.beat == "title":
		print("ENDING OK %.1f" % _time)
		get_tree().quit(0)
	return Vector2.ZERO
