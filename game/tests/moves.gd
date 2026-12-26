extends Node
## 주인공의 공격 네 단과 구르기, 맞기, 쓰러지기를 여덟 방향으로 해 보고, 주인공 둘레만 잘라 동작마다 한 장에 모읍니다.
##   ./game/tests/godot.sh --behind --path game --fixed-fps 60 -- --moves --shots=폴더
## --great 를 더하면 대검을 들고 대검의 네 단과 불 풀기(release)로 합니다. --heat=0.5 는 그만큼 달아오른 대검, --ablaze 는 불타는 대검의 모습입니다.
## 줄은 S SE E NE N NW W SW, 칸은 프레임 순서(STEP 프레임마다 하나)입니다.

const STEP := 3
var VIEW := Vector2i(440, 360) if "--great" in OS.get_cmdline_user_args() else Vector2i(300, 260)
var ACTS := ["stand", "sweep", "sweep_back", "overhead", "slam", "release", "roll", "hurt", "down"] if "--great" in OS.get_cmdline_user_args() else ["atk1", "atk2", "atk3", "atk4", "roll", "hurt", "down"]
const SPAN := {"stand": 24, "release": 36, "sweep": 51, "sweep_back": 48, "overhead": 54, "slam": 63, "atk1": 21, "atk2": 21, "atk3": 24, "atk4": 36, "roll": 24, "hurt": 18, "down": 42}

var world: Fight
var _shots := ""
var _act := 0
var _way := 0
var _frame := -1
var _sheet: Image
var _spot := Vector2.ZERO
var _heat := -1.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--heat="):
			_heat = float(arg.trim_prefix("--heat="))
		elif arg.begins_with("--only="):      # 한 동작만
			ACTS = [arg.trim_prefix("--only=")]


func think(_dt: float) -> Vector2:
	var hero := world.hero
	world.coach.visible = false
	if _spot == Vector2.ZERO:
		_spot = hero.position
	var id: String = ACTS[_act]
	var facing := Vector2.from_angle(PI / 2.0 - _way * PI / 4.0)
	if _heat >= 0.0:
		hero.heat = _heat
	if "--ablaze" in OS.get_cmdline_user_args():
		hero.ablaze = 5.0
	if _frame < 0:
		hero.position = _spot
		hero.hp = Rules.HERO.hp
		hero.safe = 0.0
		hero.slide = Vector2.ZERO
		hero.facing = facing
		hero._roll_wait = 0.0
		hero.enter("idle")
		if _sheet == null:
			_sheet = Image.create(int(SPAN[id] / float(STEP)) * VIEW.x, 8 * VIEW.y, false, Image.FORMAT_RGB8)
		match id:
			"stand": pass
			"release":
				hero.ablaze = 0.0
				hero.heat = 1.0
				hero.press("skill_1")
			"roll": hero.press("roll")
			"hurt": hero.take(1.0, -facing)
			"down": hero.take(999.0, -facing)
			"sweep", "sweep_back", "overhead", "slam":
				hero.stage = ["sweep", "sweep_back", "overhead", "slam"].find(id) - 1
				hero._grace = 1.0 if hero.stage >= 0 else 0.0
				hero.press("attack")
			_:
				hero.stage = int(id.right(1)) - 2
				hero._grace = 1.0 if hero.stage >= 0 else 0.0
				hero.press("attack")
	elif _frame % STEP == 0 and _shots != "":
		RenderingServer.force_draw(false)
		var image := get_viewport().get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		var at := Vector2i(hero.get_global_transform_with_canvas().origin) - Vector2i(VIEW.x / 2, VIEW.y - 110 if VIEW.x > 300 else 190)
		_sheet.blit_rect(image, Rect2i(at, VIEW), Vector2i(int(_frame / float(STEP)) * VIEW.x, _way * VIEW.y))
	_frame += 1
	if _frame >= SPAN[id]:
		_frame = -1
		_way += 1
		if _way == 8:
			_way = 0
			if _shots != "":
				_sheet.save_png(_shots.path_join(id + ".png"))
			_sheet = null
			_act += 1
			if _act == ACTS.size():
				print("MOVES OK")
				get_tree().quit()
				_act = 0
	return Vector2.ZERO
