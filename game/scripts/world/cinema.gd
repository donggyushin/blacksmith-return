class_name Cinema
extends CanvasLayer
## 영화 같은 연출의 공통. 화면 위아래를 검은 띠로 덮고 화면 틀(hud)을 숨깁니다. 끝 장면(ending.gd)도 이 띠를 씁니다.
## show_foes 는 카메라가 적을 비추고 주인공에게 돌아오는 연출이고, overhear 는 거기에 적의 잡담과 주인공의 대사를 더한 것입니다.
## 그동안(busy) 조작과 적이 멈춥니다.

const BAR := 76.0
const OPEN := 0.5         # 띠가 닫히고 열리는 시간
const GO := 1.5           # 적에게 가는 시간
const STAY := 2.0         # 적을 비추는 시간
const BACK := 1.1         # 돌아오는 시간. 갈 때보다 빨라야 기다리는 느낌이 적습니다
const CLOSE_UP := 1.15    # 비추는 동안 다가가는 크기

var world: Fight
var busy := false
## busy 인 동안의 카메라 자리와 크기.
var eye := Vector2.ZERO
var zoom := 1.0

var _run := 0
var _skip := false
var _bars: Array[ColorRect] = []
var _tall := 0.0
var _tweens: Array[Tween] = []


func _ready() -> void:
	layer = 4
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		add_child(bar)
		_bars.append(bar)
	_set_bars(0.0)


func open(sec := OPEN) -> void:
	world.hud.visible = false
	_tween().tween_method(_set_bars, _tall, BAR, sec).set_trans(Tween.TRANS_CUBIC)


func close(sec := OPEN) -> void:
	var lift := _tween()
	lift.tween_method(_set_bars, _tall, 0.0, sec).set_trans(Tween.TRANS_CUBIC)
	lift.tween_callback(world.hud.show)      # 띠가 다 걷힌 뒤에 나와야 띠에 가려 보이지 않습니다


## 도중이라도 바로 끝내고 처음 모습으로 돌립니다.
func stop() -> void:
	_run += 1
	for tween in _tweens:
		tween.kill()
	_tweens.clear()
	_set_bars(0.0)
	busy = false
	zoom = 1.0
	world.hud.visible = true


## from 에서 at 으로 갔다가 back 으로 돌아옵니다. 좌표는 모두 카메라의 가운데입니다.
func show_foes(from: Vector2, at: Vector2, back: Vector2) -> void:
	_run += 1
	var run := _run
	busy = true
	eye = from
	for foe in world.foes:
		foe.hold_still(GO + STAY + BACK + 1.0)
	zoom = 1.0
	open()
	if not await _wait(0.35, run):
		return
	_tween().tween_property(self, "eye", at, GO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# 카메라가 닿을 즈음 한 명이 주위를 둘러봅니다. 다른 한 명은 앞을 지킵니다.
	if not await _wait(GO - 0.3, run):
		return
	world.foes[0].look_around()
	if not await _wait(0.3, run):
		return
	_tween().tween_property(self, "zoom", CLOSE_UP, STAY).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not await _wait(STAY, run):
		return
	var home := _tween().set_parallel()
	home.tween_property(self, "eye", back, BACK).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	home.tween_property(self, "zoom", 1.0, BACK).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _wait(BACK, run):
		return
	busy = false
	close(0.35)


## 적들이 노닥거리는 모습을 비추고, 그들이 주인공을 알아차리면 주인공에게 돌아와 대사를 합니다. 끝나면 싸움이 시작됩니다.
## scene 은 맵 json 의 싸움에 적힌 것입니다: look, chat [[몇 번째 적, 말, 초, 다 함께 웃는지]], notice [[몇 번째 적, 말, 초]],
## reply [[주인공의 말, 초, 보는 쪽 [x, y]]].
func overhear(scene: Dictionary, from: Vector2, back: Vector2) -> void:
	_run += 1
	var run := _run
	var foes := world.foes.duplicate()
	busy = true
	eye = from
	zoom = 1.0
	open()
	if not await _wait(0.35, run):
		return
	var go := _tween().set_parallel()
	go.tween_property(self, "eye", Vector2(scene.look[0], scene.look[1]), GO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	go.tween_property(self, "zoom", 1.25, GO + 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _wait(GO - 0.2, run):
		return
	for line: Array in scene.chat:
		for i in foes.size():
			foes[i].act("laugh" if line[3] else ("talk" if i == int(line[0]) else "rest"))
		if not await _line(foes[line[0]], line[1], line[2], run):
			return
	for foe: Bandit in foes:
		foe.act("rest")
	for line: Array in scene.notice:
		foes[line[0]].rise(world.hero.position)
		if line == scene.notice[-1]:
			for foe: Bandit in foes:
				foe.rise(world.hero.position)
			Sound.play("warn", -2.0)
			world.play_fight_music()
		if not await _line(foes[line[0]], line[1], line[2], run):
			return
	var home := _tween().set_parallel()
	home.tween_property(self, "eye", back, BACK).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	home.tween_property(self, "zoom", 1.35, BACK).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _wait(BACK, run):
		return
	for line: Array in scene.reply:
		world.hero.facing = Vector2(line[2][0], line[2][1]).normalized()
		if not await _line(world.hero, line[0], line[1], run):
			return
	_tween().tween_property(self, "zoom", 1.0, 0.3).set_trans(Tween.TRANS_SINE)
	if not await _wait(0.3, run):
		return
	world.speech.clear()
	busy = false
	for foe: Bandit in foes:
		foe.awake = true
	close(0.35)


## 맨손으로 들켰을 때, 동행이 달려와 끼어들어 둘러댑니다. foe 는 알아본 보초이고, lines 는 [["guard" 또는 "guest", 말, 초], ...] 입니다.
func vouch(foe: Bandit, lines: Array, from: Vector2) -> void:
	_run += 1
	var run := _run
	var hero := world.hero
	var guest := world.guest
	busy = true
	eye = from
	zoom = 1.0
	open(0.3)
	guest.dash(world.beside_hero(foe), Rules.EXCUSE.rush)
	var middle := (hero.position + foe.position) * 0.5 + Vector2(0, -60)
	var near := _tween().set_parallel()
	near.tween_property(self, "eye", middle, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	near.tween_property(self, "zoom", 1.2, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _wait(0.55, run):
		return
	for line: Array in lines:
		if line[0] == "guest":
			var left := 3.0
			while guest.dashing() and left > 0.0:      # 곁에 다 와서 말합니다
				await get_tree().process_frame
				if run != _run:
					return
				if not get_tree().paused:
					left -= get_process_delta_time()
			guest.facing = (foe.position - guest.position).normalized()
			foe.facing = (guest.position - foe.position).normalized()
		if not await _line(guest if line[0] == "guest" else foe, line[1], line[2], run):
			return
	world.speech.clear()
	_tween().tween_property(self, "zoom", 1.0, 0.3).set_trans(Tween.TRANS_SINE)
	if not await _wait(0.3, run):
		return
	busy = false
	close(0.3)
	world.vouched(foe)


## 지금 하는 말을 넘깁니다.
func skip() -> void:
	_skip = true


func _line(who: Node2D, text: String, sec: float, run: int) -> bool:
	world.speech.clear()
	world.speech.say(who, text, 0.0, sec)
	_skip = false
	var left := sec + 0.1
	while left > 0.0 and not _skip:
		await get_tree().process_frame
		if run != _run:
			return false
		if not get_tree().paused:
			left -= get_process_delta_time()
	return true


func _set_bars(tall: float) -> void:
	_tall = tall
	world.speech.bar = tall
	world.dialog.bar = tall
	_bars[0].offset_bottom = tall
	_bars[1].offset_top = -tall
	visible = tall > 0.0


func _tween() -> Tween:
	var tween := create_tween()
	_tweens.append(tween)
	return tween


## sec 초를 기다립니다. 멈춤 화면에서는 함께 멈춥니다. 그 사이 끝났으면 false.
func _wait(sec: float, run: int) -> bool:
	await get_tree().create_timer(sec, false).timeout
	return run == _run
