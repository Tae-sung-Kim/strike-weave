extends SceneTree
# 악보(data/music/library.tres) → assets/audio/music/<id>.wav. .claude/music.sh가 부른다. 인자 = 곡 id.


func _init() -> void:
	var library: MusicLibrary = load("res://data/music/library.tres")
	for song in library.songs:
		if OS.get_cmdline_user_args().has(String(song.id)):
			var error: Error = MusicSynth.build(song).save_to_wav("res://assets/audio/music/%s.wav" % song.id)
			print(song.id, " ", error_string(error))
	quit()
