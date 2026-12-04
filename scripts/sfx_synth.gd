class_name SfxSynth
extends RefCounted
# 책임: SfxData → AudioStreamWAV(16비트 모노). 순수 함수. 노이즈는 시드 고정이라 매번 같은 소리.
# layer가 있으면 같은 방식으로 만든 파형을 더해 섞는다(길이는 긴 쪽).

const MIX_RATE: int = 22050
## 소리 시작 때 딱 소리가 나지 않게 올라오는 시간(초).
const ATTACK: float = 0.005
## 겹치기 깊이 한도(서로를 layer로 가리켜도 멈추게).
const MAX_LAYERS: int = 4


static func build(data: SfxData) -> AudioStreamWAV:
	var mixed: PackedFloat32Array = PackedFloat32Array()
	var layer: SfxData = data
	for depth in MAX_LAYERS:
		if layer == null:
			break
		var samples: PackedFloat32Array = _samples(layer)
		if samples.size() > mixed.size():
			mixed.resize(samples.size())
		for i in samples.size():
			mixed[i] += samples[i]
		layer = layer.layer
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(mixed.size() * 2)
	for i in mixed.size():
		bytes.encode_s16(i * 2, int(clampf(mixed[i], -1.0, 1.0) * 32767.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream


## 한 겹의 파형(-volume ~ volume). 시작·끝 샘플은 0.
static func _samples(data: SfxData) -> PackedFloat32Array:
	var count: int = maxi(int(data.duration * MIX_RATE), 1)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var phase: float = 0.0
	var noise: float = 0.0
	for i in count:
		var t: float = float(i) / count
		var prev_phase: float = phase
		phase = fmod(phase + _freq_at(data, t) / MIX_RATE, 1.0)
		var sample: float
		match data.wave:
			SfxData.Wave.SINE:
				sample = sin(phase * TAU)
			SfxData.Wave.NOISE:
				if phase < prev_phase or i == 0:
					noise = rng.randf_range(-1.0, 1.0)
				sample = noise
			_:
				sample = 1.0 if phase < 0.5 else -1.0
		var attack: float = minf(float(i) / (ATTACK * MIX_RATE), 1.0)
		# 끝 샘플이 정확히 0이 되게 남은 비율로 줄인다.
		var envelope: float = attack * (1.0 - float(i) / (count - 1)) if count > 1 else 0.0
		out[i] = sample * envelope * data.volume
	return out


static func _freq_at(data: SfxData, t: float) -> float:
	if data.steps >= 2:
		t = floorf(t * data.steps) / (data.steps - 1)
	return lerpf(data.freq_start, data.freq_end, minf(t, 1.0))
