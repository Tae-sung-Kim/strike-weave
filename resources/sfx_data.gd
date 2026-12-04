class_name SfxData
extends Resource
# 효과음 하나. streams(소리 파일)가 있으면 그중 하나를 무작위로 내고, 비어 있으면 아래 값으로 SfxSynth가 만든 소리를 낸다.

enum Wave { SQUARE, SINE, NOISE }

## Sfx.play(id)로 부르는 이름.
@export var id: StringName
## 소리 파일(assets/audio/sfx). 여럿이면 낼 때마다 무작위로 하나. 비우면 코드로 만든 소리.
@export var streams: Array[AudioStream] = []
## 소리 파일 음량 배율(1 = 파일 그대로).
@export var file_volume: float = 0.7

@export_group("Synth")
@export var wave: Wave = Wave.SQUARE
## 시작 → 끝 주파수(Hz). 노이즈는 값이 바뀌는 빠르기.
@export var freq_start: float = 440.0
@export var freq_end: float = 440.0
## 0 = 매끄럽게 미끄러짐, 2 이상 = 그만큼의 음으로 끊어 오름·내림(아르페지오).
@export var steps: int = 0
@export var duration: float = 0.1
@export_range(0.0, 1.0) var volume: float = 0.5
@export_group("")
## 재생할 때 피치를 ±이만큼 무작위로 흔든다.
@export var pitch_jitter: float = 0.05
## 같은 소리를 이 시간(초) 안에 다시 부르면 무시한다(적이 한꺼번에 죽을 때).
@export var min_interval: float = 0.04
## 함께 섞을 소리(예: 칼 = 노이즈 휙 + 높은 금속음). 겹친 소리의 id·간격·흔들림은 쓰지 않는다.
@export var layer: SfxData
