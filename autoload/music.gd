extends Node
# 책임: 배경 음악 고르기와 재생. 메뉴 곡은 MainMenu가 부르고, 판 안의 곡은 Events로 바꾼다. 곡 목록은 data/music/library.tres, 켜기·음량은 GameSettings(Music 버스).
# 전투 곡은 보스가 나올 때까지 이어지고, 보스 웨이브마다 새 보스 곡, 그 뒤에는 다른 전투 곡. 같은 종류에서 바로 앞 곡은 다시 고르지 않는다.

const LIBRARY: MusicLibrary = preload("res://data/music/library.tres")
const BUS: StringName = &"Music"
const FILE: String = "res://assets/audio/music/%s.wav"
## 곡이 바뀔 때 겹치는 시간, 일시정지로 작아지는 시간(초)과 크기.
const FADE_TIME: float = 1.0
const PAUSE_FADE_TIME: float = 0.2
const PAUSE_LEVEL: float = 0.35

## 지금 나오는 곡(없으면 null).
var current: MusicData
## 종류 → 마지막으로 고른 곡.
var _last: Dictionary = {}
## 번갈아 쓰는 재생기 둘(0번이 지금 곡).
var _players: Array[AudioStreamPlayer] = []
var _tweens: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = BUS
		add_child(player)
		_players.append(player)
	Events.wave_started.connect(_on_wave_started)
	Events.pause_changed.connect(func(paused: bool) -> void:
		if current != null:
			_fade(_players[0], PAUSE_LEVEL if paused else 1.0, PAUSE_FADE_TIME))
	# 승리·패배 소리가 잘 들리게 멈춘다. 다음 판은 새 곡으로 시작한다.
	Events.run_ended.connect(func(_victory: bool) -> void: stop())


func play(kind: MusicData.Kind) -> void:
	if current != null and current.kind == kind and kind != MusicData.Kind.BOSS:
		# 일시정지에서 다시 하기로 오면 풀림 알림이 없어 여기서 크기를 되돌린다.
		_fade(_players[0], 1.0, PAUSE_FADE_TIME)
		return
	var song: MusicData = pick(kind)
	if song == null:
		return
	stop()
	current = song
	_last[kind] = song
	_players.reverse()
	_players[0].stream = load(FILE % song.id)
	_players[0].volume_linear = 0.0
	_players[0].play()
	_fade(_players[0], 1.0, FADE_TIME)


func stop() -> void:
	current = null
	_fade(_players[0], 0.0, FADE_TIME)


## 이 종류에서 바로 앞에 나온 곡을 뺀 무작위 한 곡(하나뿐이면 그 곡).
func pick(kind: MusicData.Kind) -> MusicData:
	var songs: Array[MusicData] = LIBRARY.of_kind(kind)
	if songs.size() > 1:
		songs.erase(_last.get(kind))
	return songs.pick_random()


func _on_wave_started(_index: int, _total: int, wave: WaveData) -> void:
	play(MusicData.Kind.BOSS if wave != null and wave.is_boss_wave else MusicData.Kind.BATTLE)


## 음량을 바꾼다. 0이 되면 재생을 멈춘다.
func _fade(player: AudioStreamPlayer, level: float, time: float) -> void:
	if _tweens.has(player):
		_tweens[player].kill()
	var tween: Tween = create_tween()
	_tweens[player] = tween
	tween.tween_property(player, "volume_linear", level, time)
	if level <= 0.0:
		tween.tween_callback(player.stop)
