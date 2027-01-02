class_name PassCamp
extends Node2D
## 셋이 잠든 곰의 등에 기대어 보내는 저녁과 밤, 그 이튿날 새벽(북쪽 길의 다섯째 날. 맵 blizzard_pass). 대사와 차례와 자리는 tools/art/blizzard_pass_camp.py 의 표에 있고, 표의 일 "camp <이름>" 을 blizzard_pass.gd 가 act 로 넘깁니다:
##   eat               저녁. 셋이 컵을 들고 곰에게 기대앉습니다
##   afar              카메라가 불에서 멀어집니다. 불과 냄비의 소리도 멀어집니다
##   ball back         모루가 벌떡 일어나 달려가 눈뭉치를 꺼내 들고, 플레이어가 공격 키를 누르면 눈 위에 내려놓습니다 / 돌아와 도로 앉습니다
##   crack             저만치서 장작이 탁 튑니다
##   stars             밤. 셋이 담요 하나를 덮고 기댑니다. 곰의 뒤로 별이 가득합니다
##   pose 누구 동작 장  그 그림의 그 장으로 멈춰 둡니다. 여럿이면 이어 적습니다: "pose hero lean 1 reed lean 1"
##   glasses           리드가 안경을 벗습니다
##   hush              곡이 잦아들고 곰의 숨소리만 남습니다
##   dawn slip keep    새벽. 모루만 먼저 깨어 / 담요에서 빠져나와 / 눈뭉치를 도로 챙깁니다
##   bloom             밤새 봉오리가 모두 벌어져 있습니다(모루가 고갯마루에 있는 동안 바뀜)
##   lamps 수 초       얼음 위의 불빛이 그 수가 될 때까지, 그 초에 걸쳐 하나씩 켜집니다. 켜질 때마다 여린 음이 하나씩 울립니다(NOTES). 기다리지 않습니다
##   tuck rub rise     리드가 담요를 끌어 올리고 / 토비가 눈을 비비고(그림이 달라 조금 올려 앉힘) / 둘이 일어나 짐을 멥니다
##   pluck letter      토비가 꽃 한 송이를 따서 편지 사이에 끼우고 / 품에 안습니다
##   leave             꿀단지와 담요를 곰에게 두고, 모루는 돌 틈의 대검을 뽑아 듭니다
##   shoulder answer   토비가 짐을 고쳐 멥니다 / 모루의 인사에 곰이 길게 숨을 내쉽니다
##   hike              셋이 느긋하게 걷습니다. 모루는 대검을 멘 채 걷는 그림을 씁니다(figure.gd 의 easy)
##   sunrise           호수 너머로 해가 뜨고, 첫 햇살이 눈밭을 쓸고 지나갑니다(first_light.gd)
##   onto 초           걷던 셋이 흐려지고, 그 초만큼 걸어간 셋이 얼음 위의 길에 조그맣게 드러나 계속 걸어갑니다(lake.gd 의 trek)
##
## 셋이 기대어 있는 동안의 곰은 여기서 그립니다(_paint_bear). 누운 그림을 그물로 나누어, 배는 땅에 붙인 채 옆구리와 등만 숨에 부풀립니다. 기댄 셋과 담요도 등이 닿은 자리의 털과 똑같이 오르내립니다(_swell).
## 땅을 비스듬히 내려다보는 그림에는 하늘이 없어서, 밤에만 곰의 바로 뒤에 하늘 한 장을 세웁니다(_sky): 눈밭의 끝, 그 너머의 산, 별. 더 북쪽의 벼랑은 그 뒤에 가려집니다.

## 이 장면들이 처음 쓰는 시트(rehearsal.gd 가 쓰기 조금 전에 읽음)
const SHEETS := {
	"camp eat": ["hero_bare/cup", "reed/cup", "priest/sit"], "camp ball": ["hero_bare/run", "hero_bare/kneel", "hero_bare/hold", "hero_bare/set_r"], "camp pose hero lean 0": ["hero_bare/lean"],
	"camp stars": ["hero_bare/lean", "reed/lean", "priest/lean"],
	"camp dawn": ["hero_bare/lean", "reed/lean", "priest/lean"], "camp slip": ["hero_bare/kneel", "hero_bare/set_r"], "camp rub": ["priest/wipe"], "camp pose priest glance 0": ["priest/glance"], "camp rise": ["priest/pick", "reed/yawn"], "camp letter": ["priest/mail"],
	"camp hike": ["hero_great/hike", "reed/hike"],
}
const WHO := ["hero", "reed", "priest"]
const PERIOD := 4.4          # 곰의 숨 한 번(초). 숨소리의 길이와 같습니다
const DEEP := {"eat": 2.5, "stars": 7.0, "dawn": 5.0}      # 숨이 옆구리를 위아래로 미는 거리. 밤에는 깊이 잠들어 크게 부풉니다. 새벽에는 조작이 돌아와 있어, 6px 넘게 밀리면 틀(town.gd)이 둘을 제자리로 걸려 보냅니다
const BACK := Vector2(0, -64)          # 앉은 사람의 발에서 곰에게 닿은 등까지
const KNOTS := [[14, 40, 65, 90, 115, 140, 165, 190, 215, 240, 265, 290, 314], [84, 130, 175, 205, 222, 232, 240, 248, 256, 264, 272]]      # 곰의 그림을 나누는 그물의 세로줄과 가로줄(그림의 점). 땅에 가까울수록 촘촘합니다
const CUPS := {"cup": Vector2(-8, -68), "sit": Vector2(0, -62)}      # 컵을 든 동작 → 김이 오르는 자리(발에서)
const LIFT := {"starry": Color(1.5, 1.36, 1.18), "blue": Color(1.24, 1.16, 1.06)}      # 밤과 새벽의 눈밭은 곰보다 밝아서, 곰의 털과 담요를 그대로 두면 까맣게 묻힙니다(하늘빛의 이름 → 밝히는 만큼)
const SKIN := {"starry": Color(1.2, 1.1, 1.0), "blue": Color(1.32, 1.14, 0.96)}      # 푸른 빛 속에서는 사람의 살갗이 잿빛이 되어, 곰의 곁에서는 셋의 몸도 조금 덥힙니다
const PETAL := {"blue": Color(1.66, 1.3, 1.0)}      # 노란 꽃잎도 푸른 빛 속에서는 풀빛이 되어, 꽃만 노랗게 둡니다
const SILENT := -60.0
const BREATHS := {"eat": -24.0, "stars": -17.0, "hush": -8.0, "dawn": -13.0}      # 곰의 숨소리의 크기
const FADES := [260.0, 1500.0]         # 새벽에는 곰에게서 멀어질수록 숨소리가 작아집니다: 작아지기 시작하는 거리와, 들리지 않는 거리
const NOSE := Vector2(-284, -36)       # 누운 곰의 코. 내쉴 때마다 하얀 입김이 오릅니다
const FAR_FIRE := [-22.0, -26.0]       # 멀리서 들리는 불과 냄비
const SPAN := 1240.0         # 하늘 한 장의 반 너비. 가장 멀리 물러난 카메라보다 넓습니다
const TALL := 1040.0         # 그 높이. 밤이 열릴 때 16:10 화면은 눈밭의 끝에서 1016 위까지 봅니다
const PEAKS := {"art": "frost_far.webp", "from": 190.0, "foot": 150.0, "down": 22.0}      # 눈밭 너머의 산: 그림, 그림에서 하늘의 왼쪽 끝에 오는 칸, 산의 발치가 있는 줄, 그 줄을 눈밭의 끝보다 이만큼 아래에 묻음
const SNOW := Color(0.84, 0.85, 0.94)
const TUCK := 9.0            # 리드가 담요를 끌어 올리는 만큼
const PERK := 6.0            # 그러면 밑자락이 들려서, 눈을 비비며 앉은 토비의 신발이 보이지 않게 이만큼 올려 앉힙니다
const SPENT := 15.0          # 손에 쥔 눈뭉치의 한가운데에서, 땅에 놓였을 때의 발치까지
const SLEEP := {"reed": 4, "priest": 1}      # 잠든 얼굴의 장(lean)
const NOTES := [0, 1, 2, 3, 4, 1, 0, 5, 2, 4, 3, 1, 0, 2, 5, 4, 0]      # 불빛마다의 음(ice_light_0~5. D 장조의 다섯 음). 첫 둘은 고요 속에서 울려, 으뜸음과 그 다섯째 음입니다
const CHIMES := [-20.0, -24.0]         # 그 크기: 고요할 때와, 곡이 흐를 때
const WIDE := [1750.0, 1050.0, -24.0]  # 새벽에 고갯마루로 올라갈수록 넓은 호수의 바람이 여리게 들립니다: 들리기 시작하는 줄, 가장 크게 들리는 줄, 그 크기
const LANE := "lake"
const TREKS := 60.0          # 얼음 위의 셋이 걷는 시간. 이야기가 끝날 때까지 멈추지 않을 만큼 넉넉합니다

var stage: Stage
var world: Fight
var town: Town
var _bear: BearScene
var _rules := {}
var _seats := {}                       # 곰에게 기댄 사람 → 숨을 따라 오르내리는 한가운데의 자리
var _deep := 0.0                       # 지금 숨의 깊이
var _hump := Node2D.new()              # 숨 쉬는 곰
var _fur: ImageTexture
var _knots := PackedVector2Array()
var _spots := PackedVector2Array()
var _weave := PackedInt32Array()
var _warmth := Color.WHITE             # 셋의 몸을 덥힌 빛깔(SKIN)
var _petal := Color.WHITE              # 꽃의 빛깔(PETAL)
var _quilts := {}                      # 함께 덮은 담요: 셋이 덮은 것과, 모루가 일어난 뒤 둘이 덮은 것
var _quilt: Prop                       # 지금 덮고 있는 것. 없으면 null
var _quilt_at := Vector2.ZERO
var _flower := {}                      # 토비의 곁에 핀 꽃의 모습들(봉오리, 세 송이, 한 송이를 딴 뒤)
var _buds: Array = []                  # 둘레의 꽃 [봉오리, 핀 꽃]
var _jar: Prop                         # 곰에게 두고 가는 꿀단지
var _walls := {}                       # 보이지 않게 막는 자리들: 누운 곰의 몸(bear), 담요를 덮고 자는 둘(nest), 두고 온 꿀단지(jar)
var _kindling: Tween                   # 얼음 위의 불빛을 하나씩 켜는 중
var _first := FirstLight.new()         # 마지막 아침의 첫 햇살
var _cup: Prop                         # 모루가 땅에 내려놓은 컵
var _balls := {}                       # 눈 위의 눈뭉치: 맨것과, 귀를 꽂은 것
var _hand := Sprite2D.new()            # 모루의 손에 쥔 눈뭉치
var _asking := false                   # 공격 키를 누르기를 기다리는 중
var _pressed := false
var _air := Node2D.new()               # 컵의 김과 곰의 입김
var _mist: Array[Dictionary] = []      # 곰의 입김 {"at", "way", "t"}
var _sky := Node2D.new()
var _low := 0.0                        # 하늘의 자리에서 눈밭의 끝까지
var _gone: Array[Prop] = []            # 하늘 앞에 떠 보여서 감춘 마른 풀
var _eating := false
var _loud := SILENT
var _near := false                     # 숨소리가 카메라의 자리에 따라 크고 작아지는지(새벽부터)
var _part := 0.0                       # 곰의 이번 숨이 지나간 몫(0~1)
var _t := 0.0


func setup(of: Stage, bear: BearScene) -> void:
	stage = of
	world = of.world
	town = of.town
	_bear = bear
	_rules = world._data.town.camp
	var layer := world.people_layer()
	layer.add_child(self)
	_cup = of._hidden("cup", Fight._point(_rules.cup))
	for kind: String in ["snowball_bare", "snowball_ears"]:
		_balls[kind] = of._hidden(kind, Fight._point(_rules.ball))
	for kind: String in ["lean_blanket", "lean_blanket_two"]:
		_quilts[kind] = of._hidden(kind, Vector2.ZERO)
	_quilts.lean_blanket.z_index = 1      # 셋보다 늘 앞입니다
	for kind: String in ["ice_bud_c", "ice_bloom_c", "ice_bloom_b"]:
		_flower[kind] = of._hidden(kind, Fight._point(_rules.flower))
	for prop in world.props:
		if prop.kind.begins_with("ice_bud_"):
			_buds.append([prop, of._hidden(prop.kind.replace("bud", "bloom"), prop.position)])
	_jar = of._hidden("jar_down_1", Fight._point(_rules.jar))
	for kind: String in _rules.walls:
		_walls[kind] = []
		for row: Array in _rules.walls[kind]:
			var wall := of._hidden("cup", Vector2(row[0], row[1]))      # 늘 감춰 두므로 그림은 아무 작은 것이나 됩니다
			wall.radius = 0.0
			_walls[kind].append(wall)
			world.props.append(wall)
	_hand.texture = load(Prop.DIR % "snowball.png")
	_hand.region_enabled = true
	_hand.region_rect = Rect2(0, 0, 28, 28)
	_hand.z_index = 1
	_hand.visible = false
	layer.add_child(_hand)
	_air.z_index = 2
	_air.material = CanvasItemMaterial.new()
	_air.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_air.draw.connect(_paint_air)
	layer.add_child(_air)
	_hang_sky(layer)
	_stuff_bear()
	var trees: Array[Prop] = []
	for row: Array in _rules.trees:
		trees.append(of._hidden(row[0], Vector2(row[1], row[2])))
	_first.setup(world, trees)


## 맵에 들어섰을 때와, 처음부터 다시 하거나 이어 할 때. 저녁과 밤과 새벽의 첫 장면은 어둠 속에서 저마다 다 놓고 시작하므로 거두기만 하고, 조작이 돌아온 새벽부터는 그때의 모습으로 놓습니다.
func enter() -> void:
	var woken := town.did("dawn")
	_seats.clear()
	_mist.clear()
	_eating = false
	_near = woken
	_loud = SILENT
	_deep = DEEP.dawn if woken else DEEP.eat
	world.breath.warm = []
	_cover("")
	_hand.visible = false
	_asking = false
	_cup.visible = false
	_take_bear(town.did("supper"))
	_raise_sky(false)
	_put_ball("snowball_ears" if town.did("supper") and not woken else "")
	_bloom(town.did("glimmer"))
	_set_flower("" if not town.did("supper") else "ice_bud_c" if not town.did("glimmer") else "ice_bloom_c" if not town.did("wake") else "ice_bloom_b")
	_jar.visible = town.did("wake")
	_block([] if not woken else ["bear", "jar"] if town.did("wake") else ["bear", "nest"])
	_blow(woken)
	_first.clear()
	world.breeze.glitter = 0.0
	world.vista.trek = -1.0
	world.vista.lamps = 2 if town.did("glimmer") else 0
	for id: String in WHO:
		town.who(id).modulate.a = 1.0
	_saunter(false)
	if town.did("night"):
		world.hero.heat = 0.0      # 밤을 지낸 대검은 식어 있습니다
	if woken and not town.did("wake"):
		_sleep()
	_light(1.0)
	_air.queue_redraw()


## 장면 id 가 끝났습니다(blizzard_pass.gd).
func finished(id: String) -> void:
	match id:
		"dawn":      # 조작이 돌아옵니다. 둘은 아직 자고, 곰의 몸과 자는 둘은 밟고 지나가지 못합니다
			_block(["bear", "nest"])
			_sleep()
		"wake":      # 뒤의 구역이 읽을 것: 곰에게 두고 온 것과 한 약속, 편지 사이의 꽃
			_block(["bear", "jar"])
			town.story().bear = {"keeps": ["blanket", "honey_jar"], "promise": "spring"}
			town.story().letter = "ice_bloom"


func act(what: String, run: int) -> bool:
	var words := what.split(" ")
	match words[0]:
		"eat":
			_eating = true
			_set_flower("ice_bud_c")
			for id: String in ["hero", "reed"]:
				_pose(id, "cup", 0)
			_lean("eat")
		"afar":
			var far := stage.later()
			far.tween_method(func(x: float) -> void:
				Sound.level("fire", lerpf(Campsite._loud(town.camp.size), FAR_FIRE[0], x))
				Sound.level("pot", lerpf(-15.0, FAR_FIRE[1], x)), 0.0, 1.0, 3.0)
		"ball":
			return await _set_ball(run)
		"back":
			stage.fade_out(world.hero)
			_pose("hero", "cup", 0)
			stage.fade_in(world.hero)
			_settle("hero")
		"crack":
			Sound.play("fire_pop", 2.0, 0.0)
			town.camp.feed()
			Sound.level("fire", FAR_FIRE[0])
		"stars":
			_eating = false
			for id: String in WHO:
				_pose(id, "lean", 0)
			_cover("lean_blanket")
			_raise_sky(true)
			_lean("stars")
		"pose":
			for i in range(1, words.size(), 3):
				_pose(words[i], words[i + 1], int(words[i + 2]))
		"glasses":
			_pose("reed", "lean", 3)
			Sound.play("map_pin", -17.0, 0.0)
		"hush":
			Sound.stop_music(5.0)
			stage.later().tween_property(self, "_loud", BREATHS.hush, 5.0)
		"dawn":
			_eating = false
			_raise_sky(false)
			_put_ball("snowball_ears")
			_pose("hero", "lean", 2)
			for id: String in SLEEP:
				_pose(id, "lean", SLEEP[id])
			_cover("lean_blanket")
			_lean("dawn")
			_near = true
			_blow(true)
			world.hero.heat = 0.0
		"slip":
			_get_up("hero")
			_cover("lean_blanket_two")
			_pose("hero", "kneel", 4)
		"keep":
			return await _keep_ball(run)
		"bloom":
			_bloom(true)
			_set_flower("ice_bloom_c")
		"lamps":
			_kindle(int(words[1]), float(words[2]))
		"tuck":
			_pose("reed", "lean", SLEEP.reed)
			Sound.play("cloth_wipe", -9.0)
			stage.later().tween_method(func(x: float) -> void: _quilt.nudge(Vector2(0, roundf(-TUCK * x)) + _sunk(_quilt)), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
		"rub":
			var toby := town.who("priest")
			stage.fade_out(toby)
			_pose("priest", "wipe", 1)
			_seats.priest += Vector2(0, -PERK)
			stage.fade_in(toby)
			return await stage.play_frames("priest", "wipe", [1, 2, 3, 4, 5, 6, 7, 8, 9, 1, 0], 0.14, run)
		"rise":
			for id: String in SLEEP:
				_get_up(id)
			_cover("")
			_pose("priest", "pick", 0)
			stage._flow("reed", "yawn", [0, 1, 1, 1, 0, 2, 2, 0], 0.36)
		"pluck":
			if not await town.wait(0.5, run, true):
				return false
			_set_flower("ice_bloom_b")
			Sound.play("snow_step_2", -16.0, 0.0)
			if not await town.wait(0.55, run, true):
				return false
			stage.fade_out(town.who("priest"))
			_pose("priest", "pick", 1)
			stage.fade_in(town.who("priest"))
			Sound.play("page_turn", -11.0)
		"letter":
			stage.fade_out(town.who("priest"))
			_pose("priest", "mail", 2)
			stage.fade_in(town.who("priest"))
		"leave":
			_jar.visible = true
			stage.sword(false)      # 돌 틈에 꽂혀 밤을 난 대검을 뽑아 듭니다. 어두운 동안이라 뽑는 모습은 보이지 않습니다
		"shoulder":
			town.folk.priest.leap(town.folk.priest.position, Callable(), 12.0, 0.24)
			Sound.play("cloth_wipe", -6.0)
		"answer":
			Sound.play("bear_breath", BREATHS.hush, 0.0)
			_puff(14, 1.5)
		"hike":
			_saunter(true)
		"sunrise":
			_first.rise(stage.later)
		"onto":
			for id: String in WHO:      # 걸으면서 흐려집니다. 눈 위의 발자국은 그대로 남습니다
				stage.later(town.who(id)).tween_property(town.who(id), "modulate:a", 0.0, Lake.MEET)
			stage.later().tween_property(world.vista, "trek", float(words[1]) + TREKS, TREKS).from(float(words[1]))
	return true


## 마지막 그림에서만 느긋하게 걷는 그림을 씁니다. 다른 장면의 느린 걸음은 그대로 둡니다.
func _saunter(on: bool) -> void:
	for id: String in ["hero", "reed"]:
		town.who(id).figure.ambles = on
		town.who(id).figure.easy = "hike" if on else "amble"


func step(dt: float) -> void:
	_t += dt
	if not _hump.visible:
		return
	_hump.queue_redraw()
	_air.queue_redraw()
	_light(1.0 - exp(-1.4 * dt))
	for id: String in _seats:
		town.who(id).position = _seats[id] + _swell(_seats[id] + BACK - _bear.position)
	if _quilt:
		_quilt.position = _quilt_at + _swell(_quilt_at + BACK - _bear.position)
	_cup.visible = _eating and world.hero.figure.shown[0] != "cup"
	var was := _part
	_part = fposmod(_t / PERIOD + 0.25, 1.0)      # 앞의 반은 들이쉬고 뒤의 반은 내쉽니다
	if _near:
		_loud = lerpf(BREATHS.dawn, SILENT, pow(smoothstep(FADES[0], FADES[1], world.eye().distance_to(_bear.position)), 0.7))
		Sound.level(LANE, lerpf(SILENT, WIDE[2], sqrt(smoothstep(WIDE[0], WIDE[1], world.eye().y))))
	if _part < was and _loud > SILENT + 6.0:
		Sound.play("bear_breath", _loud, 0.0)
	if was < 0.5 and _part >= 0.5:
		_puff(6, 1.0)
	for one in _mist:
		one.t += dt
	_mist = _mist.filter(func(one: Dictionary) -> bool: return one.t < 2.2)


## 곰의 코에서 오르는 하얀 입김.
func _puff(many: int, big: float) -> void:
	for i in many:
		_mist.append({"at": _bear.position + NOSE + Vector2(randf_range(-6, 6), randf_range(-4, 4)), "way": Vector2(randf_range(-26, -12), randf_range(-14, -4)) * big, "t": -0.22 * i / big, "big": big})


## 곰의 털과 담요, 셋의 몸, 핀 꽃을 그때의 하늘빛에 맞춰 much(0~1)만큼 밝힙니다.
func _light(much: float) -> void:
	_hump.modulate = _hump.modulate.lerp(LIFT.get(world.daylight.hour, Color.WHITE), much)
	for kind: String in _quilts:
		_quilts[kind].modulate = _hump.modulate
	_warmth = _warmth.lerp(SKIN.get(world.daylight.hour, Color.WHITE), much)
	for id: String in WHO:
		town.who(id).modulate = Color(_warmth, town.who(id).modulate.a)
	_petal = _petal.lerp(PETAL.get(world.daylight.hour, Color.WHITE), much)
	for one: Prop in _flower.values() + _buds.map(func(pair: Array) -> Prop: return pair[1]):
		one.modulate = _petal


# --- 잠든 곰 ---

## 숨 쉬는 곰의 그물을 짭니다. 코에 덮은 담요도 한 장에 겹쳐 둡니다.
func _stuff_bear() -> void:
	var image := Figure.cut(Figure.sheet("bear", "side"), Rect2i(0, 0, 320, 320))
	image.blend_rect(Figure.cut(Figure.sheet("bear", "cloth"), Rect2i(320, 0, 320, 320)), Rect2i(0, 0, 320, 320), Vector2i.ZERO)
	_fur = ImageTexture.create_from_image(image)
	var wide: int = KNOTS[0].size()
	for y: int in KNOTS[1]:
		for x: int in KNOTS[0]:
			_knots.append((Vector2(x, y) - BearScene.FOOT - Vector2(32, 32)) * BearScene.ZOOM)
			_spots.append(Vector2(x, y) / 320.0)
	for i in _knots.size() - wide:
		if i % wide < wide - 1:
			_weave.append_array([i, i + 1, i + wide, i + 1, i + wide + 1, i + wide])
	_hump.draw.connect(_paint_bear)
	_bear.add_child(_hump)
	_bear.move_child(_hump, 0)


func _paint_bear() -> void:
	var points := PackedVector2Array()
	for spot in _knots:
		points.append(spot + _swell(spot))
	RenderingServer.canvas_item_add_triangle_array(_hump.get_canvas_item(), _weave, points, PackedColorArray([Color.WHITE]), _spots, PackedInt32Array(), PackedFloat32Array(), _fur.get_rid())
	for id: String in _seats:      # 등이 묻힌 데의 털이 눌려 어둡습니다
		for r: float in [34.0, 46.0, 56.0]:
			Breath.cloud(_hump, town.who(id).position - _bear.position + BACK, r, Color(0.24, 0.07, 0.05, 0.11))


## 곰을 넘겨받거나 돌려줍니다. bear_scene.gd 의 것은 통째로만 늘었다 줄었다 해서, 셋이 기댄 데는 꼼짝하지 않기 때문입니다.
func _take_bear(on: bool) -> void:
	_hump.visible = on
	for one: Figure in [_bear._body, _bear._cloth]:
		one.modulate.a = 0.0 if on else 1.0


## 털 위의 한 점(곰의 자리에서 잰 것)이 지금 숨에 밀려난 만큼. 땅에 닿은 배와 머리와 뒷발은 그대로이고, 숨은 머리 쪽에서 꼬리 쪽으로 물결처럼 지나갑니다.
func _swell(at: Vector2) -> Vector2:
	var side := clampf(at.x / 300.0, -1.0, 1.0)
	var high := smoothstep(0.0, 36.0, 40.0 - 34.0 * side * side - at.y) * (1.0 + 0.5 * clampf(-at.y / 300.0, 0.0, 1.0))
	return Vector2(0.35 * side, -1.0) * _deep * (1.0 - side * side) * high * sin((_t - 0.2 * side) * TAU / PERIOD)


# --- 기댄 셋 ---

## 지금 있는 자리에서, 곰의 숨을 따라 오르내리기 시작합니다.
func _lean(how: String) -> void:
	_deep = DEEP[how]
	_loud = BREATHS[how]
	_take_bear(true)
	_light(1.0)
	for id: String in WHO:
		_settle(id)


func _settle(id: String) -> void:
	_seats[id] = town.who(id).position
	if not town.who(id) in world.breath.warm:
		world.breath.warm.append(town.who(id))      # 곰의 등이 따뜻해서 하나도 춥지 않습니다


func _get_up(id: String) -> void:
	_seats.erase(id)
	world.breath.warm.erase(town.who(id))


## 모루가 일어난 뒤에도 둘은 담요 하나를 덮고 잡니다. 틀(town.gd)이 사람을 제자리에 세운 바로 뒤에 불러, 잠든 장으로 도로 붙들어 둡니다.
func _sleep() -> void:
	for id: String in SLEEP:
		_pose(id, "lean", SLEEP[id])
		if not _seats.has(id):
			_settle(id)
	_cover("lean_blanket_two")


## 담요를 덮거나("lean_blanket" 셋, "lean_blanket_two" 둘) 거둡니다("").
func _cover(kind: String) -> void:
	for one: String in _quilts:
		_quilts[one].visible = one == kind
	_quilt = _quilts.get(kind)
	if _quilt:
		_quilt_at = Fight._point(_rules.bed) - _sunk(_quilt)
		_quilt.position = _quilt_at
		_quilt.nudge(_sunk(_quilt))


## 둘의 담요는 늘 앞에 오게 하지 않고 조금 앞에 놓은 뒤 그림만 그만큼 올립니다. 그래야 그 앞에 선 모루가 담요에 가리지 않습니다.
func _sunk(quilt: Prop) -> Vector2:
	return Vector2.ZERO if quilt.z_index > 0 else Vector2(0, -7)


## 보이지 않게 막는 자리 가운데 kinds 만 사람을 막습니다. 막는 넓이만 바꿉니다: 부서진 것(broken)으로 꺼 두면, 맵을 다시 시작할 때 Fight._mend 가 되살리며 그림까지 드러냅니다.
func _block(kinds: Array) -> void:
	for kind: String in _walls:
		for i in _walls[kind].size():
			_walls[kind][i].radius = _rules.walls[kind][i][2] if kind in kinds else 0.0
	world._patched = false
	world.refit()


## 넓은 호수의 바람을 틀거나(크기는 step 이 정함) 그칩니다.
func _blow(on: bool) -> void:
	if on:
		Sound.loop("wind_hush", SILENT, LANE)
	else:
		Sound.stop_loop(0.0, LANE)


func _exit_tree() -> void:
	Sound.stop_loop(0.6, LANE)      # 되풀이하는 소리는 맵이 바뀌어도 흐릅니다


## 앞모습뿐인 그림들이라, 앞을 보게 한 다음 그 장으로 멈춰 둡니다.
func _pose(id: String, what: String, frame: int) -> void:
	town.who(id).facing = Vector2.DOWN
	stage.hold_frame(id, what, frame)


## 컵의 김과 곰의 입김.
func _paint_air() -> void:
	var tint := Color(1.0, 0.95, 0.92).lerp(Color(0.66, 0.74, 0.98), world.breeze.night)
	if _eating:
		for id: String in _seats:
			var one := town.who(id)
			if CUPS.has(one.figure.shown[0]):
				var from: Vector2 = one.position + CUPS[one.figure.shown[0]] + Vector2(36.0 * one.facing.x, 0)
				for i in 12:      # 얼굴을 비켜 왼쪽으로 흘러가는 가는 김
					var x := fposmod(_t * 0.34 + i / 12.0 + from.x * 0.013, 1.0)
					var at := from + Vector2(-20.0 * x + 5.0 * sin(x * 6.0 - _t * 1.4 + from.x) * sqrt(x), -46.0 * x)
					_air.draw_rect(Rect2((at * 0.5).round() * 2.0 - Vector2(1, 0), Vector2(4, 2) if i % 3 == 0 else Vector2(2, 2)), Color(tint, 0.55 * sin(PI * minf(x * 1.1 + 0.05, 1.0))))
	for one in _mist:
		if one.t > 0.0:
			var x: float = one.t / 2.2
			Breath.cloud(_air, one.at + one.way * one.t, one.big * (6.0 + 2.0 * roundf(6.0 * sqrt(x))), Color(tint, 0.30 * (1.0 - x) * minf(x * 6.0, 1.0)))


# --- 눈뭉치 ---

func _put_ball(kind: String) -> void:
	for one: String in _balls:
		_balls[one].visible = one == kind


## 모루가 벌떡 일어납니다. 불에서도 곰에서도 먼 눈 위까지 달려가 눈뭉치를 꺼내 들고 기다립니다. 공격 키를 누르면 내려놓고, 잎 두 장을 도로 꽂아 줍니다.
func _set_ball(run: int) -> bool:
	world.dialog.close()
	var hero := world.hero
	if not await town.wait(0.5, run, true):
		return false
	_get_up("hero")
	town.act_out("hero", "")
	hero.hop(22.0, 0.24)
	Sound.play("bowl_down", -11.0)
	if not await town.wait(0.36, run, true):
		return false
	town.send("hero", Fight._point(_rules.kneel), Vector2.DOWN)
	town._stride = 1.0
	town.look(Fight._point(_rules.ball) + Vector2(150, -90), 1.5, 1.0)
	if not await town.until(town.arrived, 6.0, run):
		return false
	hero.facing = Vector2.DOWN
	town.look(Fight._point(_rules.ball) + Vector2(-20, -34), 1.2, 2.5)
	if not await stage.play_frames("hero", "kneel", range(0, 5), 0.07, run):
		return false
	Sound.play("cloth_wipe", -8.0)      # 가방에서 꺼냅니다
	if not await town.wait(0.45, run, true):
		return false
	stage.fade_out(hero)
	stage.hold_frame("hero", "hold", 0)
	if not await town.wait(0.3, run, true) or not await _ask("lay_ball", run):
		return false
	_hand.visible = true
	if not await _reach(range(0, SnowCamp.TOUCH + 1), 0.12, run):
		return false
	_hand.visible = false
	_put_ball("snowball_bare")
	Sound.play("snow_step_2", -9.0, 0.0)
	if not await town.wait(0.35, run, true) or not await _reach([2, 1, 0], 0.1, run):
		return false
	Sound.play("cloth_wipe", -13.0)
	if not await town.wait(0.3, run, true) or not await _reach(range(0, SnowCamp.TOUCH + 1), 0.11, run):
		return false
	_put_ball("snowball_ears")
	Sound.play("snow_step_4", -12.0, 0.0)
	return await town.wait(0.45, run, true) and await stage.play_frames("hero", "set_r", range(SnowCamp.TOUCH, 8), 0.07, run)


## 눈뭉치를 귀를 꽂은 채로 들어 올려 가방에 넣고 일어섭니다.
func _keep_ball(run: int) -> bool:
	var ball: Prop = _balls.snowball_ears
	var hero := world.hero
	if not await town.wait(0.7, run, true):
		return false
	for i in SnowCamp.TOUCH + 1:
		stage.hold_frame("hero", "set_r", i)
		if not await town.wait(0.13, run, true):
			return false
	if not await town.wait(0.3, run, true):
		return false
	ball.z_index = 1
	Sound.play("snow_step_3", -12.0, 0.0)
	for i: int in [2, 1, 0]:
		stage.hold_frame("hero", "set_r", i)
		ball.position = hero.position + SnowCamp.GRIP[i] + Vector2(0, SPENT)
		if not await town.wait(0.16, run, true):
			break
	var whole := await town.wait(0.55, run, true)
	ball.z_index = 0
	ball.position = Fight._point(_rules.ball)
	if not whole:
		return false
	_put_ball("")
	Sound.play("cloth_wipe", -8.0)
	if not await town.wait(0.4, run, true) or not await stage.play_frames("hero", "kneel", [3, 2, 1, 0], 0.08, run):
		return false
	town.act_out("hero", "")
	return true


## 안내 what 을 띄워 놓고 공격 키를 기다립니다. 누르지 않고 끝나는 것은 도중에 맵을 처음부터 다시 열었을 때뿐이고, 그때도 안내를 거둡니다.
func _ask(what: String, run: int) -> bool:
	_asking = true
	_pressed = false
	world.coach.ask(what)
	while not _pressed and await town._frame(run):
		pass
	_asking = false
	world.coach.ask("")
	if _pressed:
		world.coach.did(what)
	return _pressed


func key(action: String) -> bool:
	if not _asking or action != "attack":
		return false
	_pressed = true
	return true


## 오른손을 뻗거나 거둡니다. 쥐고 있는 눈뭉치가 손을 따라갑니다.
func _reach(frames: Array, sec: float, run: int) -> bool:
	for i: int in frames:
		stage.hold_frame("hero", "set_r", i)
		_hand.position = world.hero.position + SnowCamp.GRIP[i]
		if not await town.wait(sec, run, true):
			_hand.visible = false
			return false
	return true


# --- 꽃과 불빛 ---

## 둘레의 얼음새꽃이 봉오리인지, 모두 피었는지.
func _bloom(on: bool) -> void:
	for pair: Array in _buds:
		pair[0].visible = not on
		pair[1].visible = on


## 토비의 곁에 핀 꽃.
func _set_flower(kind: String) -> void:
	for one: String in _flower:
		_flower[one].visible = one == kind


## 얼음 위의 불빛이 to 개가 될 때까지 sec 초에 걸쳐 하나씩 켭니다. 사람이 일어나는 것이라 사이가 고르지 않습니다.
func _kindle(to: int, sec: float) -> void:
	if _kindling:
		_kindling.kill()
	var from: int = world.vista.lamps
	var gaps := range(from, to).map(func(i: int) -> float: return 0.5 + fposmod(i * 0.618, 1.0))
	var whole: float = gaps.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	_kindling = stage.later()
	for i in range(from, to):
		_kindling.tween_callback(func() -> void:
			world.vista.lamps = i + 1
			Sound.play("ice_light_%d" % NOTES[i], CHIMES[1 if Sound.music_playing() else 0], 0.0))
		_kindling.tween_interval(maxf(sec * gaps[i - from] / whole, 0.01))


# --- 밤하늘 ---

func _hang_sky(layer: Node2D) -> void:
	_sky.position = Vector2(_rules.sky[0], _rules.sky[1])
	_low = _rules.sky[2]
	_sky.visible = false
	var hour: Array = Horizon.HOURS.starry
	var ink := ShaderMaterial.new()
	ink.shader = Horizon.SKY
	for i in 4:
		ink.set_shader_parameter(["top", "mid", "low", "glow"][i], Color(hour[i]))
	ink.set_shader_parameter("low_at", _low - 30.0)
	ink.set_shader_parameter("span", 620.0)
	ink.set_shader_parameter("slide", 758.0)      # 은하수가 카메라가 내려오는 길을 비스듬히 가로지릅니다
	ink.set_shader_parameter("sun", Vector2(0, 9000))
	ink.set_shader_parameter("stars", 1.0)
	_sky.material = ink
	_sky.draw.connect(func() -> void: _sky.draw_colored_polygon(_above(_low - TALL), Color.WHITE))
	var peaks := Node2D.new()
	peaks.material = ShaderMaterial.new()
	peaks.material.shader = Horizon.PAINT
	peaks.material.set_shader_parameter("lit", Color(hour[4]))
	peaks.material.set_shader_parameter("dim", Color(hour[5]))
	var art: Texture2D = load(Horizon.DIR % PEAKS.art)
	var top: float = _low + PEAKS.down - PEAKS.foot
	peaks.draw.connect(func() -> void:
		var points := _above(top)
		var spots := PackedVector2Array()
		for at in points:
			spots.append((at + Vector2(SPAN + PEAKS.from, -top)) / art.get_size())
		peaks.draw_colored_polygon(points, Color.WHITE, spots, art))
	_sky.add_child(peaks)
	var bank := Node2D.new()      # 눈밭의 끝. 마른 풀이 하늘에 바로 닿지 않게 눈 둔덕이 가로지릅니다
	bank.draw.connect(func() -> void:
		for x in range(-int(SPAN), int(SPAN), 2):
			var y := _edge(x)
			var deep := 30.0 + 10.0 * sin(x * 0.021) + 2.0 * roundf(3.0 * sin(x * 0.17) + 2.0 * sin(x * 0.53))
			bank.draw_rect(Rect2(x, y, 2, deep), SNOW)
			bank.draw_rect(Rect2(x, y, 2, 2), Color(1.25, 1.25, 1.3)))
	_sky.add_child(bank)
	layer.add_child(_sky)


## 눈밭의 끝. 완만하게 오르내립니다.
func _edge(x: float) -> float:
	return _low + 2.0 * roundf(5.0 * sin(x * 0.0041 + 0.8) + 2.0 * sin(x * 0.0137))


## top 부터 눈밭의 끝까지의 넓이.
func _above(top: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-SPAN, top), Vector2(SPAN, top)])
	for x in range(int(SPAN), -int(SPAN) - 1, -20):
		out.append(Vector2(x, _edge(x) + 2.0))
	return out


func _raise_sky(on: bool) -> void:
	_sky.visible = on
	for prop in _gone:
		prop.visible = not prop.broken
	_gone.clear()
	if not on:
		return
	var box := Rect2(_sky.position + Vector2(-SPAN, 0), Vector2(SPAN * 2.0, _low))
	for prop: Prop in world.props:      # 눈밭의 끝보다 뒤에 선 것은 하늘에 떠 보입니다. 곰의 바로 뒤에 선 전나무만은 곰에 발치가 가려 그대로 둡니다
		if prop.visible and box.has_point(prop.position) and not prop.kind.begins_with("fir_"):
			prop.visible = false
			_gone.append(prop)
