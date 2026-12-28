class_name QuestDialog
extends ModalPanel
# 책임: 판 시작 전에 의뢰를 하나 고르거나 건너뛰는 창. 고르면 chosen(의뢰 id 또는 RunQuests.SKIP). RunManager가 연다(게임은 멈춰 있다).

signal chosen(id: String)

@export var card_size: Vector2 = Vector2(300, 40)

var _cards: VBoxContainer = VBoxContainer.new()
var _skip: Button = Button.new()


func _build_content() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	title.text = "QUEST_TITLE"  # 키 그대로(자동 번역)
	var hint: Label = Label.new()
	hint.text = "QUEST_HINT"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate.a = 0.75
	box.add_child(hint)
	_cards.add_theme_constant_override("separation", 6)
	box.add_child(_cards)
	_skip.text = "QUEST_SKIP"
	button_row([_skip])
	_skip.pressed.connect(_choose.bind(RunQuests.SKIP))


func open(offers: Array, run: RunData) -> void:
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	for o: Dictionary in offers:
		var card: Button = Button.new()
		card.custom_minimum_size = card_size
		card.text = "%s\n%s" % [RunQuests.LIST.find(o["id"]).label(), tr("QUEST_REWARD") % StageClearScreen.item_text(RunQuests.find_reward(o["reward"], run))]
		card.pressed.connect(_choose.bind(o["id"]))
		_cards.add_child(card)
	_trap_focus()
	show()
	(_cards.get_child(0) as Button).grab_focus()


## 키보드·패드 포커스가 뒤 화면의 단추로 새지 않게 위아래로만 돈다.
func _trap_focus() -> void:
	var buttons: Array[Node] = _cards.get_children()
	buttons.append(_skip)
	for i in buttons.size():
		var b: Button = buttons[i]
		b.focus_neighbor_top = b.get_path_to(buttons[i - 1])
		b.focus_neighbor_bottom = b.get_path_to(buttons[(i + 1) % buttons.size()])
		b.focus_previous = b.focus_neighbor_top
		b.focus_next = b.focus_neighbor_bottom
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)


func _choose(id: String) -> void:
	if not visible:
		return
	hide()
	chosen.emit(id)


## _input으로 받는다: 아레나 위에 떠 있을 때 숨은 일시정지 메뉴가 Esc를 먼저 가져가지 않게.
func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_choose(RunQuests.SKIP)
