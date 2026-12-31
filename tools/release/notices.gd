extends SceneTree
## 엔진(Godot)과 엔진이 함께 쓰는 부품의 저작권 글을 한 파일로 적습니다. 게임을 나눠 줄 때 함께 넣어야 합니다(windows.sh 가 부름).
##   godot --headless --path game --script <이 파일> -- <적을 파일>


func _init() -> void:
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	out.store_line("Godot Engine %s\nhttps://godotengine.org/license\n\n%s" % [Engine.get_version_info().string, Engine.get_license_text()])
	out.store_line("\n\n================ Third-party components used by Godot Engine ================\n")
	for one: Dictionary in Engine.get_copyright_info():
		out.store_line("- %s" % one.name)
		for part: Dictionary in one.parts:
			for line: String in part.copyright:
				out.store_line("    (c) %s" % line)
			out.store_line("    License: %s" % part.license)
		out.store_line("")
	var texts := Engine.get_license_info()
	for id: String in texts:
		out.store_line("\n================ License: %s ================\n\n%s" % [id, texts[id]])
	out.close()
	quit()
