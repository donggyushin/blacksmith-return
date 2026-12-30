extends Node
## 플레이 쇼츠(tools/promo/play.py)의 싸움을 맡은 손입니다. story.gd 가 표에 play 가 있으면 주인공을 이것에 맡깁니다.
## 예고를 모두 읽는 능숙한 사람처럼 싸우고, 장마다 누가 어디에서 무엇을 하는지와 그때 난 소리를 적어 둡니다(trace.json).
## play.py 가 그것을 읽어 볼 만한 토막을 고르고, 칼이 닿는 순간을 곡의 박에 맞추고, 카메라를 사람에게 붙입니다.
## 싸움은 seed 하나로 모두 정해지므로, 창 없이 여러 판을 해 보고(tools/promo/play.sh) 마음에 드는 판만 찍습니다.
##   hand   누구와 싸우는지: flail 철퇴를 든 우두머리, gang 도적들, jelly 슬라임과 고블린, none 아무것도 하지 않음(keys 만)
##   from   싸우기 시작하는 때(초)
##   keys   때맞춰 누를 것 [[초, "swap"], [초, "roll", x, y], ...]. x, y 는 그쪽으로 가며 누르는 것입니다. 지금 할 수 없는 동작이면 게임이 잠깐(HERO.buffer) 기억해 두었다가 합니다
##   ways   그동안은 싸우지 않고 시키는 대로 움직입니다 [[시작, 끝, x, y[, 빠르기]], ...]. 그 자리로 걸어가고, 빠르기는 0~1 입니다
##   fire   이때까지는 대검이 다 달아오르지 않게 둡니다. 곡이 터지는 자리에서 불을 풀기 위해서입니다
##   hud    체력과 우두머리의 막대를 투명한 바탕에 따로 그려, 장마다 h00000.webp 로 둡니다. 다가가고 물러나는 카메라와 상관없이 화면에 붙여 두려는 것입니다

const HUD_SIZE := Vector2i(1280, 720)      # 게임의 화면 틀이 놓이는 본디 크기
const BOTS := {"flail": "flail", "gang": "kiln", "jelly": "monsters"}

var world: Fight
var plan := {}
var _bot: Node
var _time := 0.0
var _rows: Array = []
var _heard: Array = []
var _voice := 0
var _ids := {}             # 적마다의 짧은 번호
var _glass: SubViewport


func _ready() -> void:
	_voice = Sound.get("_next")
	if plan.get("hud", false):
		_glass = SubViewport.new()
		_glass.size = HUD_SIZE
		_glass.transparent_bg = true
		_glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_glass)
		world.hud.custom_viewport = _glass
		var face: Control = world.hud.get("_face")
		face.set_anchors_preset(Control.PRESET_TOP_LEFT)
		face.size = Vector2(HUD_SIZE)


func think(dt: float, time: float) -> Vector2:
	_time = time
	var hero := world.hero
	if time < float(plan.get("fire", 0.0)):
		hero.heat = minf(hero.heat, 0.985)
	var keys: Array = plan.get("keys", [])
	while not keys.is_empty() and keys[0][0] <= time:
		var key: Array = keys.pop_front()
		hero.press(key[1])
		if key.size() > 3:
			return Vector2(key[2], key[3]).normalized()
	for way: Array in plan.get("ways", []):
		if time >= way[0] and time < way[1]:
			var to := Vector2(way[2], way[3]) - hero.position
			return to.normalized() * (float(way[4]) if way.size() > 4 else 1.0) if to.length() > 14.0 else Vector2.ZERO
	if time < float(plan.get("from", 0.0)) or not BOTS.has(plan.get("hand", "none")):
		return Vector2.ZERO
	return _fight(dt)


func _fight(dt: float) -> Vector2:
	if _bot == null:
		_bot = load("res://tests/%s.gd" % BOTS[plan.hand]).new()
		_bot.set("world", world)
		if plan.hand == "gang":
			_bot.set("_alone", true)      # 동행을 부르지 않는 봇
	_bot.set("_tap", _bot.get("_tap") - dt)
	if not world.fighting or world.over or not world.hero.alive():
		return Vector2.ZERO
	match plan.hand:
		"flail":
			var boss := world.chief()
			return _bot.call("_play", boss) if boss != null and boss.alive() else Vector2.ZERO
		"gang":
			return _bot.call("_battle", dt)
	return _bot.call("_fight", dt)


func _exit_tree() -> void:
	if _bot:
		_bot.free()


# --- 적어 두기 ---

## 이 장의 모습과, 지난 장 뒤에 난 소리. 세상이 한 걸음 움직인 뒤에 부릅니다.
func note(time: float) -> void:
	var hero := world.hero
	var foes := []
	for foe: Bandit in world.foes:
		var id := foe.get_instance_id()
		if not _ids.has(id):
			_ids[id] = _ids.size()
		var row := [_ids[id], foe.kind, roundf(foe.position.x), roundf(foe.position.y), roundf(foe.air), foe.state, snappedf(foe.t, 0.001), foe.hp]
		if foe is Chief:
			row.append((foe as Chief).move)
		if foe is FlailChief:
			var ball := (foe as FlailChief).ball
			row.append_array([roundf(ball.x), roundf(ball.y), roundf((foe as FlailChief).lift)])
		elif foe is WildSlime:
			row.append_array([(foe as WildSlime).size, (foe as WildSlime).color])
		foes.append(row)
	_rows.append([snappedf(time, 0.0001), snappedf(hero.position.x, 0.1), snappedf(hero.position.y, 0.1), roundf(hero.air), hero.state, hero.stage, snappedf(hero.t, 0.001), hero.get("_struck"), hero.hp,
			snappedf(hero.heat, 0.001), snappedf(hero.ablaze, 0.001), hero.held, snappedf(hero.safe, 0.001), world.halted(), foes])
	var voices: Array = Sound.get("_voices")
	while _voice != int(Sound.get("_next")):
		var one: AudioStreamPlayer = voices[_voice]
		_heard.append([snappedf(time, 0.0001), one.stream.resource_path.get_file().get_basename(), snappedf(one.volume_db, 0.01), snappedf(one.pitch_scale, 0.0001)])
		_voice = (_voice + 1) % voices.size()


## 화면 틀만 그린 장.
func glass() -> Image:
	return _glass.get_texture().get_image() if _glass else null


func write(path: String) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify({"rows": _rows, "heard": _heard}))
