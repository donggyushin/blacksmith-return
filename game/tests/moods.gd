extends Node
## 초상화의 표정(story/moods.gd)과 그림(story/faces.gd)이 빠짐없이 맞는지 봅니다. 맵의 표만 읽으므로 아무 맵에서나 됩니다.
##   ./game/tests/godot.sh --headless --path game --fixed-fps 60 -- --map=den --moods
## - 표에 적은 말이 모두 맵 json 에 있는 말인지. 대사를 고치고 표를 그대로 두면, 그 말은 조용히 평소의 얼굴로 나옵니다
## - 한 말에 표정을 둘 적지 않았는지
## - 사람마다, 차림마다 표정의 그림이 다 있고, 크기가 같고, 밉맵이 있는지. 밉맵이 없으면 줄여 그릴 때 선이 자글거립니다(.import 의 mipmaps/generate)

var world: Fight


func _ready() -> void:
	var said := {}
	for file in DirAccess.get_files_at("res://assets/map"):
		if file.ends_with(".json"):
			_gather(JSON.parse_string(FileAccess.get_file_as_string("res://assets/map/" + file)), said)
	var wrong := []
	var many := 0
	for who: String in Moods.SAID:
		var seen := {}
		for mood: String in Moods.SAID[who]:
			if not mood in _moods(who) or mood == Faces.CALM:
				wrong.append("%s: 모르는 표정 '%s'" % [who, mood])
			for text: String in Moods.SAID[who][mood]:
				many += 1
				if not said.get(who, {}).has(text):
					wrong.append("%s 의 말이 맵에 없습니다: '%s'" % [who, text])
				if seen.has(text):
					wrong.append("%s 의 말에 표정이 둘입니다: '%s'" % [who, text])
				seen[text] = true
	var pictures := 0
	for who: String in Faces.HEAD.keys() + Faces.LOOKS:
		for mood: String in _moods(who):
			var at := Faces.PATH % [who, mood]
			var art: Texture2D = load(at) if ResourceLoader.exists(at) else null
			if art == null:
				wrong.append("그림이 없습니다: %s" % at)
			elif Vector2i(art.get_size()) != Faces.SIZE:
				wrong.append("그림의 크기가 다릅니다: %s %s" % [at, art.get_size()])
			elif not art.get_image().has_mipmaps():
				wrong.append("그림에 밉맵이 없습니다: %s" % at)
			else:
				pictures += 1
	for one: String in wrong:
		print("MOODS ", one)
	print("MOODS %s 표정을 적은 말 %d개, 그림 %d장" % ["FAIL" if wrong else "OK", many, pictures])
	get_tree().quit(1 if wrong else 0)


func _moods(who: String) -> Array:
	return Faces.MOODS + Faces.MORE.get(who, [])


## 맵의 표에 있는 대사를 모두 모읍니다: [누가, 말, ...] 로 적힌 것이면 어디에 있든.
func _gather(from: Variant, said: Dictionary) -> void:
	if from is Dictionary:
		for key: String in from:
			_gather(from[key], said)
	elif from is Array:
		if from.size() > 1 and from[0] is String and from[1] is String and Names.WHO.has(Names.key(from[0])):
			said.get_or_add(Names.key(from[0]), {})[from[1]] = true
		for one: Variant in from:
			_gather(one, said)
