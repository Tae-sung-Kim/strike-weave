class_name SkillHub
extends Node
# 책임: 스킬 관련 세 창(장착 / 강화·조합 / 룬)을 탭 하나로 묶는다. 창마다 제목 띠 아래에 같은 탭 줄을 붙이고,
# 탭을 누르면 지금 창을 닫고 다른 창을 연다. 닫기·Esc로 나가면 closed를 한 번 보낸다(탭 전환 중의 닫힘은 무시).

signal closed

const TAB_KEYS: Array[String] = ["SKILL_HUB_EQUIP", "SKILL_HUB_LAB", "SKILL_HUB_RUNES"]

## 탭 순서대로의 창(open(), close(), closed 신호를 가진 CanvasLayer).
var screens: Array[CanvasLayer] = []
var current: int = -1
var _tabs: Array[ListTabs] = []
var _switching: bool = false


## 창 세 개를 받아 탭 줄을 붙인다(창들의 _ready 뒤에 부른다).
func setup(list: Array[CanvasLayer], font_size: int) -> void:
	screens = list
	for i in screens.size():
		var tabs: ListTabs = ListTabs.new()
		tabs.setup(TAB_KEYS, font_size)
		tabs.changed.connect(show_tab)
		var panel: Node = screens[i].get_node("Root/Panel")
		panel.add_child(tabs)
		panel.move_child(tabs, 1)
		_tabs.append(tabs)
		screens[i].closed.connect(_on_screen_closed)


func open(index: int = 0) -> void:
	current = -1
	show_tab(index)


## index 탭으로 바꾼다. 장착 창은 바뀐 게 있으면 적용(저장)한 뒤 넘어가고, 저장에 실패해 창이 남으면 바꾸지 않는다.
func show_tab(index: int) -> void:
	if index == current:
		return
	if current >= 0:
		_switching = true
		var screen: CanvasLayer = screens[current]
		if screen.has_method("leave"):
			screen.leave()
		else:
			screen.close()
		_switching = false
		if screen.visible:
			_tabs[current].select(current)
			return
	current = index
	_tabs[index].select(index)
	screens[index].open()


func _on_screen_closed() -> void:
	if not _switching:
		current = -1
		closed.emit()
