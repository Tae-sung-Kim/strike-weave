extends Node
# 책임: 지금 쓰는 FeelConfig 보관(Feel.config)과 디버그 조정 패널 생성(디버그 빌드에서만). 값은 data/feel/default_feel.tres.

const CONFIG_PATH: String = "res://data/feel/default_feel.tres"
const PANEL_SCENE: String = "res://scenes/ui/debug_feel_panel.tscn"

var config: FeelConfig = load(CONFIG_PATH)


func _ready() -> void:
	if OS.is_debug_build():
		add_child((load(PANEL_SCENE) as PackedScene).instantiate())
