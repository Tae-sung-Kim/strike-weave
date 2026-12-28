extends GutTest
# 배경 음악: 악보 형식, 소리 파일, 곡 고르기, 설정 저장.

const LIBRARY: MusicLibrary = preload("res://data/music/library.tres")


func after_each() -> void:
	Music.stop()
	GameSettings.apply(SaveManager.data["settings"])


func test_scores_are_well_formed() -> void:
	assert_eq(LIBRARY.of_kind(MusicData.Kind.MENU).size(), 1)
	assert_eq(LIBRARY.of_kind(MusicData.Kind.BATTLE).size(), 4)
	assert_eq(LIBRARY.of_kind(MusicData.Kind.BOSS).size(), 3)
	for song in LIBRARY.songs:
		for line in Array(song.melody) + [song.bass, song.arp, song.kick, song.snare, song.hat]:
			assert_eq(line.length(), MusicSynth.STEPS, "%s: 한 마디 16칸 %s" % [song.id, line])
		var bar: int = 0
		for line in song.melody:
			# 센 박(첫 칸, 가운데 칸)의 가락은 그 마디 화음에 들어 있는 음이라야 어긋나게 들리지 않는다.
			var chord: int = song.chords[bar % song.chords.size()]
			for i in [0, 8]:
				var deg: int = MusicSynth.degree(line[i])
				if deg >= 0:
					assert_has([0, 2, 4], posmod(deg - chord, 7), "%s %d번째 마디 %d칸" % [song.id, bar + 1, i])
			bar += 1


func test_files_loop_and_match_score_length() -> void:
	for song in LIBRARY.songs:
		var stream: AudioStreamWAV = load(Music.FILE % song.id)
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, song.id)
		assert_almost_eq(stream.get_length(), MusicSynth.bars(song) * 240.0 / song.bpm, 0.01, song.id)


func test_synth_is_loud_enough_without_clipping() -> void:
	var song: MusicData = LIBRARY.songs[1].duplicate()
	song.sections = ["bdm"]
	var data: PackedByteArray = MusicSynth.build(song).data
	var peak: int = 0
	var clipped: int = 0
	for i in range(0, data.size(), 2):
		var s: int = absi(data.decode_s16(i))
		peak = maxi(peak, s)
		clipped += int(s >= 32700)
	assert_gt(peak, 8000)
	assert_eq(clipped, 0)
	assert_lt(absi(data.decode_s16(0) - data.decode_s16(data.size() - 2)), 3000, "이음매가 튀지 않음")


func test_song_changes_only_when_needed() -> void:
	var normal: WaveData = WaveData.new()
	var boss: WaveData = WaveData.new()
	boss.is_boss_wave = true
	Music.play(MusicData.Kind.MENU)
	assert_eq(Music.current.kind, MusicData.Kind.MENU)
	Events.wave_started.emit(0, 3, normal)
	var first: MusicData = Music.current
	assert_eq(first.kind, MusicData.Kind.BATTLE)
	Events.wave_started.emit(1, 3, normal)
	assert_eq(Music.current, first, "전투가 이어지면 그대로")
	Events.wave_started.emit(2, 3, boss)
	var boss_song: MusicData = Music.current
	assert_eq(boss_song.kind, MusicData.Kind.BOSS)
	Events.wave_started.emit(3, 3, boss)
	assert_ne(Music.current, boss_song, "다음 보스는 다른 곡")
	Events.wave_started.emit(4, 3, normal)
	assert_ne(Music.current, first, "보스 뒤에는 다른 전투 곡")
	Events.run_ended.emit(true)
	assert_null(Music.current)


func test_settings_mute_each_bus() -> void:
	var settings: Dictionary = SaveData.DEFAULT_SETTINGS.duplicate(true)
	settings["fullscreen"] = false
	settings["music_on"] = false
	GameSettings.apply(settings)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")))
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")))
	settings["music_on"] = true
	settings["sfx_on"] = false
	GameSettings.apply(settings)
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")))
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")))


func test_old_save_gets_sound_on() -> void:
	var out: Dictionary = SaveData.migrate({"version": 37, "settings": {"volume": 0.8}})["settings"]
	assert_true(out["music_on"])
	assert_true(out["sfx_on"])
	assert_eq(out["music_volume"], 0.5)


func test_retry_from_pause_restores_volume() -> void:
	var wave: WaveData = WaveData.new()
	Events.wave_started.emit(0, 3, wave)
	Events.pause_changed.emit(true)
	await wait_seconds(0.3)
	assert_almost_eq(Music._players[0].volume_linear, Music.PAUSE_LEVEL, 0.01)
	# 일시정지에서 다시 하기: 멈춤 풀림 알림 없이 새 판이 시작된다.
	Events.wave_started.emit(0, 3, wave)
	await wait_seconds(0.3)
	assert_almost_eq(Music._players[0].volume_linear, 1.0, 0.01)


## 배경음은 곡이 작아 두 배로 키우고, 전체 음량까지 끝까지 올려도 깨지지 않게 Master에 제한기가 있다.
func test_music_is_boosted_and_limited() -> void:
	var settings: Dictionary = SaveData.DEFAULT_SETTINGS.duplicate(true)
	settings["music_volume"] = 1.0
	GameSettings.apply(settings)
	assert_almost_eq(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Music")), GameSettings.MUSIC_GAIN, 0.01)
	assert_true(AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter)
	GameSettings.apply(SaveManager.data["settings"])


func test_sfx_volume_setting() -> void:
	var data: Dictionary = SaveManager.data
	SaveManager.data = SaveData.defaults()
	assert_eq(SaveData.migrate({"version": 41, "settings": {"volume": 0.8}})["settings"]["sfx_volume"], 1.0, "옛 세이브는 지금까지와 같은 크기")
	var menu: SettingsMenu = load("res://scenes/ui/settings_menu.tscn").instantiate()
	add_child_autofree(menu)
	menu.open()
	menu._sliders[2].value = 50.0
	assert_eq(SaveManager.get_setting("sfx_volume"), 0.5)
	Feel._process(0.0)
	assert_almost_eq(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"SFX")), 0.5 * Feel.config.sfx_volume, 0.01)
	menu._sound_checks[0].button_pressed = false
	assert_true(SaveManager.get_setting("muted"), "전체 소리를 끄면 음소거")
	menu._sound_checks[0].button_pressed = true
	SaveManager.data = data
	Feel._process(0.0)
