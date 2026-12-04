class_name GameSettings
extends RefCounted
# 설정 적용: 전체 화면, 전체 음량(Master 버스). 값은 SaveManager가 들고, 여기서는 엔진에 넣기만 한다.
# 흔들림·히트스톱은 쓰는 쪽(ArenaCamera)이 SaveManager.get_setting으로 읽는다.

const MASTER_BUS: int = 0


static func apply(settings: Dictionary) -> void:
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
	# 같은 모드를 다시 넣으면 창이 깜빡일 수 있어 바뀔 때만.
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	var volume: float = settings["volume"]
	AudioServer.set_bus_mute(MASTER_BUS, volume <= 0.0)
	AudioServer.set_bus_volume_db(MASTER_BUS, linear_to_db(maxf(volume, 0.0001)))
