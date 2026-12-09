# 책임: 효과음 재생. 소리 파일이 없는 SfxData만 시작할 때 SfxSynth로 한 번 만들고, 재생기 몇 개를 돌려 쓴다.
# 버튼은 씬에 들어올 때 자동으로 마우스 올림·키보드 선택(ui_hover)과 누름(ui_click) 소리를 붙인다.
# 판 진행·플레이어 소리는 Events 시그널로 낸다. 스킬(쓸 때·맞힐 때·막을 때)과 적 사망은 데이터의 소리 id로 SkillCaster·Enemy가 부른다.
extends Node

const LIBRARY: SfxLibrary = preload("res://data/sfx/library.tres")
## 동시에 날 수 있는 소리 수.
const VOICES: int = 8
## 효과음 버스(default_bus_layout.tres). 볼륨은 FeelConfig.sfx_volume이 조절한다.
const BUS: StringName = &"SFX"
## 콤보 소리: 배율 1 초과분만큼 피치를 올린다(×2 → 1 + 이 값).
const COMBO_PITCH_PER_MULTIPLIER: float = 0.5

var _streams: Dictionary = {}
var _data: Dictionary = {}
var _last_played: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


const SFX_META: StringName = &"sfx_connected"


func _ready() -> void:
	# 레벨업 선택·결과 화면(멈춤 중)에도 소리가 나야 한다.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for data in LIBRARY.sounds:
		if data.streams.is_empty():
			_streams[data.id] = SfxSynth.build(data)
		_data[data.id] = data
	for i in VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = BUS
		add_child(player)
		_players.append(player)
	Events.player_hurt.connect(func(_amount: int) -> void: play(&"player_hurt"))
	Events.combo_landed.connect(_on_combo_landed)
	# 콤보 강화: 단계가 높을수록 높은 소리.
	Events.combo_boosted.connect(func(_chain: int, level: int) -> void: play(&"level_up", 1.0 + 0.25 * level))
	# 처치한 타격(FINISHER)은 타격음 위에 저음을 겹친다.
	Events.hit_landed.connect(func(strength: int, _killed: bool) -> void:
		if strength == SkillData.HitStrength.FINISHER:
			play(&"hit_finisher"))
	Events.dodge_used.connect(func(_cooldown: float) -> void: play(&"dodge"))
	Events.level_up_offered.connect(func(_c: Array, _t: PackedStringArray, _s: Array) -> void: play(&"level_up"))
	Events.wave_started.connect(func(_i: int, _total: int, _wave: WaveData) -> void: play(&"wave_start"))
	get_tree().node_added.connect(_on_node_added)
	Events.run_ended.connect(func(victory: bool) -> void: play(&"victory" if victory else &"defeat"))


## id 소리를 낸다. 없는 id이거나 min_interval 안에 다시 부르면 무시한다.
func play(id: StringName, pitch: float = 1.0) -> void:
	var data: SfxData = _data.get(id)
	if data == null:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_played.get(id, -INF) < data.min_interval:
		return
	_last_played[id] = now
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	if data.streams.is_empty():
		player.stream = _streams[id]
		player.volume_db = 0.0
	else:
		player.stream = data.streams.pick_random()
		player.volume_db = linear_to_db(data.file_volume)
	player.pitch_scale = pitch * (1.0 + randf_range(-data.pitch_jitter, data.pitch_jitter))
	player.play()


func _on_combo_landed(multiplier: float, _at: Vector2) -> void:
	if multiplier > 1.0:
		play(&"combo", 1.0 + (multiplier - 1.0) * COMBO_PITCH_PER_MULTIPLIER)


func _on_node_added(node: Node) -> void:
	var button: BaseButton = node as BaseButton
	if button == null or button.has_meta(SFX_META):
		return
	# 노드를 옮기면(reparent) node_added가 또 와서 중복 연결 오류가 나므로 한 번만 연결한다.
	button.set_meta(SFX_META, true)
	button.mouse_entered.connect(_on_button_hovered.bind(button))
	button.focus_entered.connect(_on_button_hovered.bind(button))
	button.pressed.connect(play.bind(&"ui_click"))


func _on_button_hovered(button: BaseButton) -> void:
	if not button.disabled:
		play(&"ui_hover")
