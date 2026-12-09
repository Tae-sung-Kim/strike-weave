extends GutTest
# SfxSynth: 길이·형식, 끝이 0으로 사라짐, 노이즈 시드 고정, 사인파 주파수, 라이브러리 전부 만들어짐.


func _data(wave: SfxData.Wave, freq: float, duration: float) -> SfxData:
	var d: SfxData = SfxData.new()
	d.wave = wave
	d.freq_start = freq
	d.freq_end = freq
	d.duration = duration
	d.volume = 1.0
	return d


func _sample(stream: AudioStreamWAV, i: int) -> int:
	return stream.data.decode_s16(i * 2)


func test_length_and_format() -> void:
	var s: AudioStreamWAV = SfxSynth.build(_data(SfxData.Wave.SQUARE, 440.0, 0.1))
	assert_eq(s.format, AudioStreamWAV.FORMAT_16_BITS)
	assert_false(s.stereo)
	assert_eq(s.data.size(), int(0.1 * SfxSynth.MIX_RATE) * 2)


func test_fades_to_zero() -> void:
	var s: AudioStreamWAV = SfxSynth.build(_data(SfxData.Wave.SQUARE, 440.0, 0.1))
	var last: int = s.data.size() / 2 - 1
	assert_eq(_sample(s, last), 0, "끝은 0")
	assert_eq(_sample(s, 0), 0, "시작도 0(딱 소리 없음)")
	assert_gt(absi(_sample(s, 200)), 10000, "중간은 크게")


func test_noise_deterministic() -> void:
	var d: SfxData = _data(SfxData.Wave.NOISE, 4000.0, 0.05)
	assert_eq(SfxSynth.build(d).data, SfxSynth.build(d).data)


func test_sine_frequency() -> void:
	# 441Hz 0.1초 → 부호가 바뀌는 횟수 ≈ 2 × 44.1
	var s: AudioStreamWAV = SfxSynth.build(_data(SfxData.Wave.SINE, 441.0, 0.1))
	var crossings: int = 0
	for i in range(1, s.data.size() / 2):
		var was_negative: bool = _sample(s, i - 1) < 0
		if was_negative != (_sample(s, i) < 0):
			crossings += 1
	assert_almost_eq(crossings, 88, 3)


func test_steps_hold_notes() -> void:
	var d: SfxData = _data(SfxData.Wave.SQUARE, 100.0, 1.0)
	d.freq_end = 300.0
	d.steps = 3
	assert_eq(SfxSynth._freq_at(d, 0.1), 100.0)
	assert_eq(SfxSynth._freq_at(d, 0.5), 200.0)
	assert_eq(SfxSynth._freq_at(d, 0.9), 300.0)


func test_layer_mixed_and_longer_wins() -> void:
	var base: SfxData = _data(SfxData.Wave.SQUARE, 440.0, 0.05)
	base.volume = 0.3
	var layer: SfxData = _data(SfxData.Wave.SQUARE, 440.0, 0.1)
	layer.volume = 0.3
	base.layer = layer
	var s: AudioStreamWAV = SfxSynth.build(base)
	assert_eq(s.data.size(), int(0.1 * SfxSynth.MIX_RATE) * 2, "긴 쪽 길이")
	var alone: int = SfxSynth.build(layer).data.decode_s16(200)
	assert_gt(absi(_sample(s, 200)), absi(alone), "겹치면 더 커짐")


func test_layer_loop_stops() -> void:
	var a: SfxData = _data(SfxData.Wave.SINE, 440.0, 0.05)
	var b: SfxData = _data(SfxData.Wave.SINE, 880.0, 0.05)
	a.layer = b
	b.layer = a
	assert_gt(SfxSynth.build(a).data.size(), 0, "서로 가리켜도 멈춤")


func test_library_builds() -> void:
	var lib: SfxLibrary = load("res://data/sfx/library.tres")
	var ids: Array = []
	for d in lib.sounds:
		assert_gt(SfxSynth.build(d).data.size(), 0)
		assert_does_not_have(ids, d.id, "id 중복 없음")
		ids.append(d.id)
	for id in [&"swing", &"hit", &"combo", &"enemy_die", &"player_hurt", &"dodge", &"level_up", &"wave_start", &"victory", &"defeat"]:
		assert_has(ids, id)


## 스킬·적 데이터가 가리키는 소리 id가 모두 라이브러리에 있다(오타 방지). 빈 id = 소리 없음.
func test_data_sfx_ids_exist() -> void:
	var lib: SfxLibrary = load("res://data/sfx/library.tres")
	var ids: Array = []
	for d in lib.sounds:
		ids.append(d.id)
	var used: Array = []
	for file in DirAccess.get_files_at("res://data/skills"):
		if not file.trim_suffix(".remap").ends_with(".tres"):
			continue
		var res: Resource = load("res://data/skills/" + file.trim_suffix(".remap"))
		if res is SkillData:
			used.append_array([res.cast_sfx, res.hit_sfx])
	for file in DirAccess.get_files_at("res://data/enemies"):
		if not file.trim_suffix(".remap").ends_with(".tres"):
			continue
		var res: Resource = load("res://data/enemies/" + file.trim_suffix(".remap"))
		if res is EnemyData:
			used.append(res.death_sfx)
	assert_gt(used.size(), 10)
	for id in used:
		if id != &"":
			assert_has(ids, id)


## 파일을 연결한 소리는 파일이 모두 불러와지고 짧다(효과음).
## 파일 없이 SfxSynth로 만드는 소리(외부 에셋 없이 만든 것).
const SYNTH_ONLY: Array[StringName] = [&"hit_finisher"]


func test_library_files_load() -> void:
	var lib: SfxLibrary = load("res://data/sfx/library.tres")
	var with_files: int = 0
	var synth_only: int = 0
	for d in lib.sounds:
		if d.streams.is_empty():
			# 파일 없이 코드로 만든 소리는 목록에 이름을 적어 둔 것만 허용한다(실수로 파일을 빼먹은 것과 구분).
			assert_true(SYNTH_ONLY.has(d.id), "%s: 파일 없음" % d.id)
			synth_only += 1
			continue
		with_files += 1
		for stream in d.streams:
			assert_not_null(stream, "%s: 파일" % d.id)
			if stream != null:
				assert_between(stream.get_length(), 0.01, 3.0, "%s: 길이" % d.id)
	assert_eq(with_files + synth_only, lib.sounds.size(), "모든 소리가 파일 또는 허용된 합성음")
