extends Node
## 효과음. 같은 소리가 겹쳐도 끊기지 않게 여러 개의 재생기를 돌려 쓰고, 음높이를 조금씩 바꿉니다.

const DIR := "res://assets/sfx/%s.ogg"
const VOICES := 14

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}


func _ready() -> void:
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
