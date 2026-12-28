class_name MusicData
extends Resource
# 배경 음악 한 곡의 악보. MusicSynth가 이 값으로 assets/audio/music/<id>.wav를 만든다(.claude/music.sh).
# 한 마디 = 16칸 글자열. '.' = 쉼, '-' = 앞 음 늘이기, 0~9·a~z = 음계의 몇 번째 음(a = 10). 7이면 한 옥타브 위.

enum Kind { MENU, BATTLE, BOSS }
enum Wave { SINE, TRIANGLE, PULSE, SAW }

@export var id: StringName
@export var kind: Kind = Kind.BATTLE
@export var bpm: float = 120.0
## 으뜸음(MIDI 번호, 60 = 가운데 도).
@export var root: int = 52
## 음계(으뜸음에서 반음 몇 개 위인지 7개).
@export var scale: PackedInt32Array = [0, 2, 3, 5, 7, 8, 10]
## 마디마다 화음의 밑음(음계 번호 0~6). 끝나면 처음부터 되풀이.
@export var chords: PackedInt32Array = [0]
## 4마디 묶음마다 나오는 악기: p 화음 깔기, b 베이스, a 분산화음, m 가락, d 북.
@export var sections: PackedStringArray = []
## 가락(마디마다 한 줄, 으뜸음 한 옥타브 위 기준). m이 있는 마디에서만 앞으로 나아간다.
@export var melody: PackedStringArray = []
## 베이스·분산화음은 마디 화음의 밑음 기준이고 모든 마디에 되풀이.
@export var bass: String = "................"
@export var arp: String = "................"
## 북(x = 침).
@export var kick: String = "................"
@export var snare: String = "................"
@export var hat: String = "................"
@export_group("Tone")
@export var lead_wave: Wave = Wave.TRIANGLE
@export var bass_wave: Wave = Wave.TRIANGLE
@export var arp_wave: Wave = Wave.TRIANGLE
@export var pad_volume: float = 0.1
@export var bass_volume: float = 0.4
@export var arp_volume: float = 0.14
@export var lead_volume: float = 0.3
@export var drum_volume: float = 0.6
## 큰북을 더 낮고 길게(보스).
@export var deep_kick: bool = false
