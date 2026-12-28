extends Node
# 책임: 지금 쓰는 FeelConfig 보관(Feel.config), 값이 바뀌면 효과음 버스 음량에 반영, 디버그 조정 패널 생성(디버그 빌드에서만). 값은 data/feel/default_feel.tres.

const CONFIG_PATH: String = "res://data/feel/default_feel.tres"
const PANEL_SCENE: String = "res://scenes/ui/debug_feel_panel.tscn"

var config: FeelConfig = load(CONFIG_PATH)
var _applied_sfx: float = -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.is_debug_build():
		add_child((load(PANEL_SCENE) as PackedScene).instantiate())


func _process(_delta: float) -> void:
	var volume: float = config.sfx_volume * SaveManager.get_setting("sfx_volume")
	if not is_equal_approx(volume, _applied_sfx):
		_applied_sfx = volume
		var bus: int = AudioServer.get_bus_index(Sfx.BUS)
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(_applied_sfx, 0.0001)))
