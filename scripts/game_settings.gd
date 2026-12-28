class_name GameSettings
extends RefCounted
# 설정 적용: 전체 화면, 음량(Master·Music·SFX 버스), 언어(TranslationServer). 값은 SaveManager가 들고, 여기서는 엔진에 넣기만 한다.
# 흔들림·히트스톱은 쓰는 쪽(ArenaCamera)이 SaveManager.get_setting으로 읽는다.

const MASTER_BUS: int = 0
## 고를 수 있는 언어. "" = OS 언어(번역이 없으면 project.godot의 fallback, 영어). 번역은 translations/strings.csv.
const LANGUAGES: PackedStringArray = ["", "ko", "en"]


## 배경음 곡이 효과음보다 작게 만들어져 있어 이만큼 키운다(2.0 = 약 +6dB). 전체 음량까지 끝까지 올렸을 때 깨지는 것은 Master의 HardLimiter가 막는다.
const MUSIC_GAIN: float = 2.0


static func apply(settings: Dictionary) -> void:
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
	# 같은 모드를 다시 넣으면 창이 깜빡일 수 있어 바뀔 때만.
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	var volume: float = settings["volume"]
	AudioServer.set_bus_mute(MASTER_BUS, volume <= 0.0 or settings["muted"])
	AudioServer.set_bus_volume_db(MASTER_BUS, linear_to_db(maxf(volume, 0.0001)))
	var music: int = AudioServer.get_bus_index(&"Music")
	AudioServer.set_bus_mute(music, settings["music_volume"] <= 0.0 or not settings["music_on"])
	AudioServer.set_bus_volume_db(music, linear_to_db(maxf(settings["music_volume"] * MUSIC_GAIN, 0.0001)))
	# 효과음 음량(sfx_volume)은 Feel이 FeelConfig 값과 곱해 넣고 여기서는 켜고 끄기만.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"SFX"), not settings["sfx_on"])
	Keybinds.apply(settings["keybinds"])
	Padbinds.apply(settings["padbinds"])
	var language: String = settings["language"]
	TranslationServer.set_locale(language if language != "" else OS.get_locale_language())
