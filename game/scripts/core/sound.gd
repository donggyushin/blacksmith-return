extends Node
## 효과음과 배경음악. 같은 소리가 겹쳐도 끊기지 않게 여러 개의 재생기를 돌려 쓰고, 음높이를 조금씩 바꿉니다.

const DIR := "res://assets/sfx/%s.ogg"
const VOICES := 14

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func play(id: String, volume_db := 0.0, vary := 0.06) -> void:
	if not _streams.has(id):
		_streams[id] = load(DIR % id)
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[id]
	voice.volume_db = volume_db
	voice.pitch_scale = randf_range(1.0 - vary, 1.0 + vary)
	voice.play()


var _loop: AudioStreamPlayer


## 이어지는 소리 하나(불타는 소리)를 되풀이합니다. 파일이 끝나면 처음부터 다시 틉니다.
func loop(id: String, volume_db := 0.0) -> void:
	stop_loop()
	_loop = AudioStreamPlayer.new()
	var stream: AudioStreamOggVorbis = load(DIR % id).duplicate()
	stream.loop = true
	_loop.stream = stream
	_loop.volume_db = volume_db
	add_child(_loop)
	_loop.play()


func stop_loop(sec := 0.0) -> void:
	if _loop == null:
		return
	var old := _loop
	_loop = null
	if sec <= 0.0:
		old.queue_free()
		return
	var tween := create_tween()
	tween.tween_property(old, "volume_db", -50.0, sec)
	tween.tween_callback(old.queue_free)


const MUSIC := "res://assets/music/%s.ogg"
const QUIET := -9.0          # 가방이나 멈춤 화면을 연 동안 음악을 낮추는 정도(dB)

## 지금 흐르는 배경음악의 이름. 없으면 "".
var music_id := ""
var _music: AudioStreamPlayer
var _music_db := 0.0
var _duck := 0.0
var _soft := 0.0
var _soft_want := 0.0


## id 는 assets/music 의 이름, 또는 mp3 파일의 절대 경로(후보를 들어 볼 때).
## back 은 끝까지 튼 뒤 돌아갈 자리(초). tools/sound/loop_bgm.py 가 만든 파일은 겹친 길이를 넣습니다.
## 배경음악을 되풀이해 틉니다. 이미 흐르는 곡이면 처음으로 돌리지 않고, 다른 곡이면 서서히 바꿉니다.
func music(id: String, volume_db := 0.0, back := 0.0, sec := 2.5) -> void:
	if id == music_id:
		return
	stop_music(sec)
	music_id = id
	if id == "":
		return
	_music = AudioStreamPlayer.new()
	_music.process_mode = Node.PROCESS_MODE_ALWAYS       # 멈춤 화면에서도 끊기지 않게
	var stream: AudioStream = AudioStreamMP3.load_from_file(id) if id.is_absolute_path() else load(MUSIC % id).duplicate()
	stream.set("loop", true)
	stream.set("loop_offset", back)
	_music.stream = stream
	_music.volume_db = -60.0
	_music_db = volume_db
	add_child(_music)
	_music.play()
	_music.create_tween().tween_method(_fade_in.bind(_music), 0.0, 1.0, sec)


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
	var want := QUIET if get_tree().paused else 0.0
	if _music and not is_equal_approx(_duck, want):
		var before := _duck
		_duck = move_toward(_duck, want, delta * 40.0)
		_music.volume_db += _duck - before
	if _music and not is_equal_approx(_soft, _soft_want):
		var was := _soft
		_soft = move_toward(_soft, _soft_want, delta * 9.0)
		_music.volume_db += _soft - was


## 대화의 한 대목에서 배경음악을 db 만큼 낮춥니다(음수). 0 을 주면 천천히 돌아옵니다.
func soften(db: float) -> void:
	_soft_want = db


## 그 이름의 효과음이 있는지.
func has(id: String) -> bool:
	return ResourceLoader.exists(DIR % id)
