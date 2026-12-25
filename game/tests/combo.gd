extends Node
## 대검의 네 단을 이어 치며, 단마다 둘레의 졸개 가운데 누가 맞는지 봅니다(돌며 베기는 모두, 나머지는 앞쪽만).
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --map=den --great --combo --shots=폴더

const FAR := 120.0      # 졸개를 세우는 거리(땅 위)
const SPOT := Vector2(950, 1010)

var world: Fight
var _shots := ""
var _hit := {}
var _done: Array[int] = []
var _frame := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")


func think(_dt: float) -> Vector2:
	var hero := world.hero
	_frame += 1
	if _frame == 1:
		world._seen[world.fight] = true      # 노닥거리는 연출을 건너뜁니다
		hero.position = SPOT
	hero.hp = Rules.HERO.hp
	hero.safe = 1.0
	for i in world.foes.size():
		var foe := world.foes[i]
		if foe.hp < 9000.0 and foe.hp > 5000.0:
			_hit[i] = true
		# 맞은 졸개는 그 단이 끝날 때까지 날아가게 두고, 다음 단이 시작되면 제자리에 다시 세웁니다
		if not _hit.has(i):
			foe.awake = true
			foe.hp = 9000.0
			foe.slide = Vector2.ZERO
			foe.enter("idle")
			foe.position = hero.position + Rules.screen(Vector2.from_angle(PI / 2.0 + TAU * i / world.foes.size())) * FAR
	if hero.state == "attack" and hero._struck and hero.t < hero.blows[hero.stage].hit + 0.05 and _done.size() == hero.stage:
		_done.append(_hit.size())
		_shot("%d_hit" % (hero.stage + 1))
	if hero.state == "attack" and hero._struck and hero.t > hero.blows[hero.stage].next - 0.05:
		_shot("%d_after" % (hero.stage + 1))
		_hit.clear()
		for foe in world.foes:
			foe.hp = 9000.0
	if _done.size() == 4 and hero.t > hero.blows[3].next - 0.03:
		var all := world.foes.size()
		var good := _done[2] == all and _done[0] > 0 and _done[0] < all and _done[1] > 0 and _done[1] < all and _done[3] > 0 and _done[3] < all
		print("COMBO %s 단마다 맞은 수 %s / %d" % ["OK" if good else "FAIL", _done, all])
		get_tree().quit(0 if good else 1)
	hero.facing = Vector2.DOWN if hero.state == "idle" else hero.facing
	if _frame > 2:
		hero.press("attack")
	return Vector2.ZERO


func _shot(id: String) -> void:
	if _shots == "" or FileAccess.file_exists(_shots.path_join(id + ".png")):
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_shots.path_join(id + ".png"))
