class_name QuestDialog
extends ModalPanel
# 책임: 판 시작 전에 의뢰를 하나 고르거나 건너뛰는 창. 고르면 chosen(의뢰 id, RunQuests.SKIP, 메뉴에서만 BACK). RunManager가 연다(게임은 멈춰 있다).

signal chosen(id: String)

## 고르지 않고 메뉴로 돌아간다(다음에 시작할 때 같은 의뢰를 다시 묻는다).
const BACK: String = ""

@export var card_size: Vector2 = Vector2(300, 40)

var _cards: VBoxContainer = VBoxContainer.new()
var _first: Label = Label.new()
var _skip: Button = Button.new()
var _back: Button = Button.new()


func _build_content() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	title.text = "QUEST_TITLE"  # 키 그대로(자동 번역)
	_first.text = "QUEST_FIRST"
	_first.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_first)
	var hint: Label = Label.new()
	hint.text = "QUEST_HINT"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate.a = 0.75
	box.add_child(hint)
	_cards.add_theme_constant_override("separation", 6)
	box.add_child(_cards)
	_skip.text = "QUEST_SKIP"
	_back.text = "QUEST_BACK"
	button_row([_skip, _back])
	_skip.pressed.connect(_choose.bind(RunQuests.SKIP))
	_back.pressed.connect(_choose.bind(BACK))


## can_go_back = 메뉴 위에서 열었나. 판이 이미 끝난 아레나 위에서는 돌아갈 화면이 없어 Esc가 건너뛰기다.
func open(offers: Array, run: RunData, can_go_back: bool) -> void:
	_back.visible = can_go_back
	# 의뢰를 아직 하나도 못 깬 사람에게만 무엇인지 알려 준다.
	_first.visible = SaveManager.data["achievements"]["stats"].get(AchievementRules.QUESTS_DONE, 0.0) < 1.0
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	for o: Dictionary in offers:
		var card: Button = Button.new()
		card.custom_minimum_size = card_size
		var q: QuestData = RunQuests.LIST.find(o["id"])
		card.text = "%s  ·  %s\n%s" % [tr("QUEST_LEVEL_%d" % q.level), RunQuests.label_of(q, o.get("from", 0)), tr("QUEST_REWARD") % reward_text(o["reward"], run)]
		card.pressed.connect(_choose.bind(o["id"]))
		_cards.add_child(card)
	_trap_focus()
	show()
	(_cards.get_child(0) as Button).grab_focus()


## 보상 키(RunQuests)를 화면에 보일 이름으로.
static func reward_text(key: String, run: RunData) -> String:
	var amount: int = RunQuests.currency_of(key)
	if amount > 0:
		return TranslationServer.translate("MENU_CURRENCY") % NumberFormat.group(amount)
	return StageClearScreen.item_text(RunQuests.find_reward(key, run))

## 키보드·패드 포커스가 뒤 화면의 단추로 새지 않게 위아래로만 돈다.
func _trap_focus() -> void:
	var buttons: Array[Node] = _cards.get_children()
	buttons.append(_skip)
	if _back.visible:
		buttons.append(_back)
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
		_choose(BACK if _back.visible else RunQuests.SKIP)
