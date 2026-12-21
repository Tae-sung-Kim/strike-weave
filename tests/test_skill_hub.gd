extends GutTest
# 스킬 탭 묶음: 탭을 바꾸면 한 창만 보이고, 나갈 때만 closed를 한 번 보낸다.

var _hub: SkillHub
var _screens: Array[CanvasLayer] = []
var _closed: int = 0


func before_each() -> void:
	_screens.clear()
	_closed = 0
	for path in ["res://scenes/ui/equip_screen.tscn", "res://scenes/ui/skill_screen.tscn", "res://scenes/ui/rune_screen.tscn"]:
		var s: CanvasLayer = (load(path) as PackedScene).instantiate() as CanvasLayer
		add_child_autofree(s)
		_screens.append(s)
	_hub = SkillHub.new()
	add_child_autofree(_hub)
	_hub.setup(_screens, 10)
	_hub.closed.connect(func() -> void: _closed += 1)


func _visible() -> Array:
	return _screens.map(func(s: CanvasLayer) -> bool: return s.visible)


func test_switching_tabs_shows_one_screen() -> void:
	_hub.open(0)
	assert_eq(_visible(), [true, false, false])
	_hub.show_tab(2)
	assert_eq(_visible(), [false, false, true])
	_hub.show_tab(1)
	assert_eq(_visible(), [false, true, false])
	assert_eq(_closed, 0, "탭 전환은 나가는 게 아니다")


func test_closing_emits_once() -> void:
	_hub.open(0)
	_hub.show_tab(1)
	_screens[1].close()
	assert_eq(_closed, 1)
	assert_eq(_visible(), [false, false, false])
	assert_eq(_hub.current, -1)


func test_every_screen_gets_tabs_under_banner() -> void:
	for s in _screens:
		assert_true(s.get_node("Root/Panel").get_child(1) is ListTabs)
