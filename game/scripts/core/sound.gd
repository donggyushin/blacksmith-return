extends Node
## 효과음과 배경음악. 같은 소리가 겹쳐도 끊기지 않게 여러 개의 재생기를 돌려 쓰고, 음높이를 조금씩 바꿉니다.

const DIR := "res://assets/sfx/%s.ogg"
const VOICES := 14
## 소리의 갈래마다 지나는 bus. 설정 창(ui/settings.gd)이 갈래의 크기를 바꿉니다.
const BUSES := {"all": "Master", "music": "Music", "effects": "Effects"}
const STEPS := 10             # 크기의 단계. 0 은 소리 없음, 10 은 만든 그대로의 크기입니다
const FILE := "user://settings.cfg"
const TEST_FILE := "user://settings_test.cfg"      # 시험(소리 없는 Dummy)은 플레이어의 설정을 읽지도 고치지도 않습니다

## 갈래마다 지금의 크기(0~STEPS).
var levels := {"all": STEPS, "music": STEPS, "effects": STEPS}
## 설정 창이 열려 있는지. 그동안은 멈춤 화면에서도 음악을 낮추지 않아, 고른 크기 그대로 들립니다.
var tuning := false

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id: String in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, id)
	# 큰 소리와 곡이 한꺼번에 겹치면(더미가 무너질 때 등) 넘쳐서 찢어지므로, 맨 끝에서 넘치는 순간만 눌러 줍니다
	var guard := AudioEffectHardLimiter.new()
	guard.ceiling_db = -0.8
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Master"), guard)
	if not _testing():
		load_levels()
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = "Effects"
		add_child(voice)
		_voices.append(voice)


func _testing() -> bool:
	return AudioServer.get_driver_name() == "Dummy"


func set_level(kind: String, level: int) -> void:
	levels[kind] = clampi(level, 0, STEPS)
	var bus := AudioServer.get_bus_index(BUSES[kind])
	AudioServer.set_bus_mute(bus, levels[kind] == 0)
	# 귀는 크기를 곱으로 느끼므로, 제곱하여 단계마다 고르게 줄어드는 것처럼 들리게 합니다
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(pow(float(levels[kind]) / STEPS, 2.0), 0.0001)))


func load_levels() -> void:
	var file := ConfigFile.new()
	file.load(TEST_FILE if _testing() else FILE)       # 파일이 없으면 모두 처음 값입니다
	for kind: String in levels:
		var level: Variant = file.get_value("sound", kind, STEPS)
		set_level(kind, level if level is int else STEPS)


func save_levels() -> void:
	var path := TEST_FILE if _testing() else FILE
	var file := ConfigFile.new()
	file.load(path)
	for kind: String in levels:
		file.set_value("sound", kind, levels[kind])
	if file.save(path) != OK:
		push_warning("설정을 저장하지 못했습니다: " + path)


## from 은 소리의 앞을 이만큼(초) 건너뛰고 틉니다. 우지끈하다가 쿵 하는 소리에서 쿵만 쓸 때처럼 적습니다.
func play(id: String, volume_db := 0.0, vary := 0.06, from := 0.0) -> void:
	if not _streams.has(id):
		_streams[id] = load(DIR % id)
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[id]
	voice.volume_db = volume_db
	voice.pitch_scale = randf_range(1.0 - vary, 1.0 + vary)
	voice.play(from)


var _loops := {}             # 갈래의 이름 → 되풀이하는 재생기


## 이어지는 소리(불타는 소리)를 되풀이합니다. 파일이 끝나면 처음부터 다시 틉니다.
## 갈래(lane)마다 하나씩 흐릅니다. 모닥불과 풀벌레처럼 함께 들려야 하는 소리에만 갈래의 이름을 따로 적습니다.
## from 은 play 와 같습니다. halts 를 켜면 멈춤 화면에서 함께 멎습니다(움직이는 동안만 나는 소리).
## once 를 켜면 한 번만 흐릅니다. 도중에 그칠 수 있어야 하는 긴 목소리에 씁니다. play 로 틀면 그칠 수 없고, 그 뒤에 다른 소리가 VOICES 번 나면 잘립니다.
func loop(id: String, volume_db := 0.0, lane := "", from := 0.0, halts := false, once := false) -> void:
	stop_loop(0.0, lane)
	var player := AudioStreamPlayer.new()
	player.bus = "Effects"
	var stream: AudioStreamOggVorbis = load(DIR % id).duplicate()
	stream.loop = not once
	player.stream = stream
	player.volume_db = volume_db
	if halts:
		player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.play(from)
	_loops[lane] = player


## 갈래에 흐르는 소리의 크기를 바꿉니다. 다가갈수록 커지는 소리(물레방아)에 씁니다.
func level(lane: String, volume_db: float) -> void:
	if _loops.has(lane):
		_loops[lane].volume_db = volume_db


## 갈래에 흐르던 소리를 sec 초에 걸쳐 멈춥니다.
func stop_loop(sec := 0.0, lane := "") -> void:
	if not _loops.has(lane):
		return
	var old: AudioStreamPlayer = _loops[lane]
	_loops.erase(lane)
	if sec <= 0.0:
		old.queue_free()
		return
	var tween := create_tween()
	tween.tween_property(old, "volume_db", -50.0, sec)
	tween.tween_callback(old.queue_free)


const MUSIC := "res://assets/music/%s.ogg"
const QUIET := -9.0          # 가방이나 멈춤 화면을 연 동안 음악을 낮추는 정도(dB)
const LATELY := 4            # 요즈음 틀었거나 곧 틀 곡을 몇 개까지 들고 있을지

## 지금 흐르는 배경음악의 이름. 없으면 "".
var music_id := ""
var _music: AudioStreamPlayer
var _lately: Array[AudioStream] = []      # 놓아 버리면, 장면이나 싸움이 끝나 맵의 곡으로 돌아갈 때마다 파일을 다시 읽느라 그 한 장이 10ms 넘게 길어집니다
var _music_db := 0.0
var _duck := 0.0
var _soft := 0.0
var _soft_want := 0.0


## id 는 assets/music 의 이름, 또는 mp3 파일의 절대 경로(후보를 들어 볼 때).
## back 은 끝까지 튼 뒤 돌아갈 자리(초). tools/sound/loop_bgm.py 가 만든 파일은 겹친 길이를 넣습니다.
## 배경음악을 되풀이해 틉니다. 이미 흐르는 곡이면 처음으로 돌리지 않고, 다른 곡이면 서서히 바꿉니다.
## from 을 적으면 곡의 그 자리(초)에서 시작합니다. 같은 곡의 다른 대목으로 넘어갈 때도 적습니다(해돋이의 곡).
func music(id: String, volume_db := 0.0, back := 0.0, sec := 2.5, from := 0.0) -> void:
	if id == music_id and from <= 0.0:
		return
	stop_music(sec)
	music_id = id
	if id == "":
		return
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.process_mode = Node.PROCESS_MODE_ALWAYS       # 멈춤 화면에서도 끊기지 않게
	var stream: AudioStream
	if id.is_absolute_path():
		stream = AudioStreamMP3.load_from_file(id)
	else:
		var file: AudioStream = load(MUSIC % id)
		_hold(file)
		stream = file.duplicate()
	stream.set("loop", true)
	stream.set("loop_offset", back)
	_music.stream = stream
	_music.volume_db = -60.0
	_music_db = volume_db
	add_child(_music)
	_music.play(from)
	_music.create_tween().tween_method(_fade_in.bind(_music), 0.0, 1.0, sec)


## 곧 틀 곡을 뒤에서 읽어 둡니다. 그러면 music 이 그 순간에 파일을 읽지 않습니다. 다 됐으면 true 이고, 그때까지 매 프레임 부릅니다.
func prepare(id: String) -> bool:
	var path := MUSIC % id
	match ResourceLoader.load_threaded_get_status(path):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:      # 아직 시키지 않았습니다
			if _lately.any(func(file: AudioStream) -> bool: return file.resource_path == path):
				return true
			return ResourceLoader.load_threaded_request(path) != OK
	var file := ResourceLoader.load_threaded_get(path) as AudioStream
	if file:
		_hold(file)
	return true


func _hold(file: AudioStream) -> void:
	_lately.erase(file)
	_lately.push_front(file)
	_lately.resize(mini(_lately.size(), LATELY))


func stop_music(sec := 2.5) -> void:
	music_id = ""
	if _music == null:
		return
	var old := _music
	_music = null
	var tween := old.create_tween()
	tween.tween_property(old, "volume_linear", 0.0, sec)
	tween.tween_callback(old.queue_free)


func music_playing() -> bool:
	return _music != null and _music.playing


func _fade_in(x: float, player: AudioStreamPlayer) -> void:
	player.volume_db = _music_db + linear_to_db(maxf(x, 0.001)) + _duck + _soft


func _process(delta: float) -> void:
	var want := QUIET if get_tree().paused and not tuning else 0.0
	if _music and not is_equal_approx(_duck, want):
		var before := _duck
		_duck = move_toward(_duck, want, delta * 40.0)
		_music.volume_db += _duck - before
	if _music and not is_equal_approx(_soft, _soft_want):
		var was := _soft
		_soft = move_toward(_soft, _soft_want, delta * 9.0)
		_music.volume_db += _soft - was


## 대화의 한 대목에서 배경음악을 db 만큼 낮춥니다(음수). 0 을 주면 천천히 돌아옵니다. at_once 면 천천히가 아니라 그 순간에 바뀝니다(모두 뚝 끊기는 자리).
func soften(db: float, at_once := false) -> void:
	_soft_want = db
	if at_once:
		if _music:
			_music.volume_db += db - _soft
		_soft = db


## 배경음악과 이어지는 소리(loop)를 그 순간에 모두 멎게 합니다. still(false) 면 멎은 데서부터 다시 흐릅니다. 한 번 나는 소리(play)는 그대로 들려, 고요한 가운데 숟가락 하나 떨어지는 소리에 씁니다.
func still(on: bool) -> void:
	for player: AudioStreamPlayer in _loops.values() + ([_music] if _music else []):
		player.stream_paused = on


## 그 이름의 효과음이 있는지.
func has(id: String) -> bool:
	return ResourceLoader.exists(DIR % id)
