class_name MusicSynth
extends RefCounted
# 책임: MusicData(악보) → AudioStreamWAV(16비트 모노). 순수 함수, 같은 악보면 늘 같은 소리. 개발 때만 쓴다(.claude/music.sh).
# 곡 끝을 넘어가는 울림은 곡 앞에 더해, 되풀이할 때 이음매가 끊기지 않는다.

const MIX_RATE: int = 22050
const STEPS: int = 16
const BARS_PER_SECTION: int = 4
const TABLE_SIZE: int = 2048
## 이보다 높은 배음은 넣지 않는다(잡음 방지). 부드럽게 깎기 시작하는 높이(Hz).
const MAX_HARMONIC_HZ: float = 9000.0
const SOFT_HZ: float = 2200.0
## 곡마다 크기를 맞추는 평균 세기(RMS).
const TARGET_RMS: float = 0.13


static func bars(song: MusicData) -> int:
	return song.sections.size() * BARS_PER_SECTION


## 글자 하나의 음 번호. 쉼·늘이기는 -1.
static func degree(c: String) -> int:
	return -1 if c == "." or c == "-" else c.hex_to_int() if c.is_valid_hex_number() else c.unicode_at(0) - 87


static func midi(song: MusicData, deg: int) -> int:
	return song.root + song.scale[posmod(deg, 7)] + 12 * floori(deg / 7.0)


static func build(song: MusicData) -> AudioStreamWAV:
	var step: float = 60.0 / song.bpm / 4.0 * MIX_RATE
	var count: int = roundi(bars(song) * STEPS * step)
	var dry: PackedFloat32Array = _silence(count)
	# 가락·분산화음은 메아리를 넣으려고 따로 모은다.
	var wet: PackedFloat32Array = _silence(count)
	var melody_bar: int = 0
	for bar in bars(song):
		var layers: String = song.sections[bar / BARS_PER_SECTION]
		var chord: int = song.chords[bar % song.chords.size()]
		var at: float = bar * STEPS * step
		if layers.contains("p"):
			for k in [0, 2, 4]:
				# 화음을 한 옥타브 안에 모아 마디 사이가 부드럽게 이어진다.
				_note(dry, at, STEPS * step, midi(song, (chord + k) % 7), MusicData.Wave.SAW, song.pad_volume, true)
		if layers.contains("b"):
			_line(dry, song, song.bass, at, step, (chord if chord < 4 else chord - 7) - 7, song.bass_wave, song.bass_volume)
		if layers.contains("a"):
			_line(wet, song, song.arp, at, step, chord, song.arp_wave, song.arp_volume)
		if layers.contains("m"):
			_line(wet, song, song.melody[melody_bar % song.melody.size()], at, step, 7, song.lead_wave, song.lead_volume)
			melody_bar += 1
		if layers.contains("d"):
			_drums(dry, song, at, step)
	var echo: int = roundi(step * 3.0)
	for i in count:
		dry[i] += wet[i] + 0.3 * wet[posmod(i - echo, count)] + 0.12 * wet[posmod(i - echo * 2, count)]
	return _to_wav(dry)


static func _silence(count: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	return out


static func _line(out: PackedFloat32Array, song: MusicData, text: String, at: float, step: float, base: int, wave: MusicData.Wave, volume: float) -> void:
	for i in STEPS:
		var deg: int = degree(text[i])
		if deg < 0:
			continue
		var length: int = 1
		while i + length < STEPS and text[i + length] == "-":
			length += 1
		_note(out, at + i * step, length * step, midi(song, base + deg), wave, volume, false)


## 음 하나를 더한다. soft = 천천히 커지고 천천히 사라짐(화음 깔기).
static func _note(out: PackedFloat32Array, at: float, length: float, note: int, wave: MusicData.Wave, volume: float, soft: bool) -> void:
	var freq: float = 440.0 * pow(2.0, (note - 69) / 12.0)
	var table: PackedFloat32Array = _table(wave, freq)
	var attack: float = MIX_RATE * (0.25 if soft else 0.006)
	var release: float = MIX_RATE * (0.35 if soft else 0.07)
	var decay: float = 0.0 if soft else 1.6 / MIX_RATE
	var start: int = roundi(at)
	var count: int = out.size()
	# 아주 조금 어긋난 두 소리를 겹쳐 도톰하게.
	var step_a: float = freq * TABLE_SIZE / MIX_RATE
	var step_b: float = step_a * 1.004
	for i in int(length + release):
		var env: float = minf(i / attack, 1.0) * (0.45 + 0.55 * exp(-i * decay)) * clampf((length + release - i) / release, 0.0, 1.0)
		out[(start + i) % count] += (table[int(i * step_a) % TABLE_SIZE] + table[int(i * step_b) % TABLE_SIZE]) * 0.5 * env * volume


## 한 주기 파형. 높은 배음을 빼서 거친 소리가 나지 않게 한다.
static func _table(wave: MusicData.Wave, freq: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(TABLE_SIZE)
	var top: int = 1 if wave == MusicData.Wave.SINE else maxi(1, int(MAX_HARMONIC_HZ / freq))
	for k in range(1, top + 1):
		if wave != MusicData.Wave.SAW and k % 2 == 0:
			continue
		var amp: float = 1.0 / (k * k) if wave == MusicData.Wave.TRIANGLE else 0.7 / k
		amp /= 1.0 + pow(k * freq / SOFT_HZ, 2.0)
		if wave == MusicData.Wave.SINE:
			amp = 1.0
		for i in TABLE_SIZE:
			out[i] += amp * sin(TAU * k * i / TABLE_SIZE)
	return out


static func _drums(out: PackedFloat32Array, song: MusicData, at: float, step: float) -> void:
	for i in STEPS:
		var start: int = roundi(at + i * step)
		if song.kick[i] == "x":
			_hit(out, start, 0.42 if song.deep_kick else 0.2, 95.0 if song.deep_kick else 130.0, 42.0, 0.03, song.drum_volume)
		if song.snare[i] == "x":
			_hit(out, start, 0.16, 210.0, 160.0, 0.6, song.drum_volume * 0.6)
		if song.hat[i] == "x":
			_hit(out, start, 0.045, 0.0, 0.0, 1.0, song.drum_volume * (0.22 if i % 4 == 0 else 0.14))


## 북 한 번: 내려가는 낮은 소리와 잡음을 noise 비율로 섞는다.
static func _hit(out: PackedFloat32Array, start: int, time: float, from: float, to: float, noise: float, volume: float) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var length: int = int(time * MIX_RATE)
	var phase: float = 0.0
	var last: float = 0.0
	for i in length:
		var t: float = float(i) / length
		phase += (to + (from - to) * exp(-t * 7.0)) / MIX_RATE
		var white: float = rng.randf_range(-1.0, 1.0)
		# 앞 값과의 차이만 써서 낮은 웅웅거림을 뺀 잡음.
		var hiss: float = (white - last) * 0.5
		last = white
		var env: float = minf(i / 30.0, 1.0) * (1.0 - t) * (1.0 - t)
		out[(start + i) % out.size()] += (sin(phase * TAU) * (1.0 - noise) + hiss * noise) * env * volume


## 크기를 맞추고(튀는 곳은 tanh로 눌러 깨지지 않게) 16비트로 바꾼다.
static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var sum: float = 0.0
	for s in samples:
		sum += s * s
	var gain: float = TARGET_RMS / maxf(sqrt(sum / samples.size()), 0.0001)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(tanh(samples[i] * gain) * 32767.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = bytes
	return stream
