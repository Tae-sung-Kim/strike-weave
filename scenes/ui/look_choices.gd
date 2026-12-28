class_name LookChoices
extends VBoxContainer
# 책임: 외형 창 오른쪽의 부위별 선택지 줄(제목 + 버튼 묶음). 부위마다 하나만 눌린다. 누르면 chosen.
# 업적 보상은 달성 전엔 잠그고, 안 산 판매 외형은 "이름 · 값"으로 보인다. 고른 성별 전용이 아닌 것은 숨긴다.

signal chosen(look: LookData)

## 부위 제목 번역 키(LookData.Slot 순서).
@export var slot_titles: Array[String] = ["LOOK_SLOT_GENDER", "LOOK_SLOT_HAIR", "LOOK_SLOT_ACCESSORY", "LOOK_SLOT_HEADGEAR", "LOOK_SLOT_FACE", "LOOK_SLOT_CLOAK", "LOOK_SLOT_GLOVES", "LOOK_SLOT_SHOES", "LOOK_SLOT_WEAPON_SKIN", "LOOK_SLOT_OUTFIT"]
@export var choice_size: Vector2 = Vector2(64, 18)
@export var selected_color: Color = Color(0.3, 0.26, 0.12)
@export var selected_border: Color = Color(1, 0.86, 0.5)
@export var title_color: Color = Color(1, 0.86, 0.5)
@export var group_gap: float = 6.0

## 부위마다 선택지 버튼(LookData.Slot 순서, 선택지가 없는 부위는 빈 목록).
var choices: Array[Array] = []


## 부위 순서(LookSelect.ORDER)대로 줄을 만든다. 아직 외형이 없는 부위는 줄을 만들지 않는다.
func build(looks: Array[LookData]) -> void:
	add_theme_constant_override("separation", 3)
	for slot in slot_titles.size():
		choices.append([] as Array[Button])
	for slot in LookSelect.ORDER:
		var options: Array[LookData] = LookSelect.of_slot(looks, slot as LookData.Slot)
		if options.is_empty():
			continue
		# 묶음 사이 여백(첫 묶음 제외)으로 부위가 덩어리로 나뉘어 보이게.
		if get_child_count() > 0:
			var gap: Control = Control.new()
			gap.custom_minimum_size.y = group_gap
			add_child(gap)
		var title: Label = Label.new()
		title.text = slot_titles[slot]  # 키 그대로 두면 언어를 바꿀 때 자동 번역
		title.add_theme_color_override("font_color", title_color)
		add_child(title)
		var flow: HFlowContainer = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 4)
		flow.add_theme_constant_override("v_separation", 3)
		add_child(flow)
		var group: ButtonGroup = ButtonGroup.new()
		var buttons: Array[Button] = []
		for look in options:
			var button: Button = _make_choice(look, group)
			flow.add_child(button)
			buttons.append(button)
		choices[slot] = buttons


## 업적 보상 외형은 달성해야 고를 수 있다(잠긴 것은 눌리지 않고, 올려 두면 어느 업적인지 보인다).
## 판매 외형은 안 샀어도 골라 미리 볼 수 있고, 구매 버튼으로 산다.
func lock() -> void:
	for buttons in choices:
		for b: Button in buttons:
			var look: LookData = b.get_meta("look")
			var ach: AchievementData = Achievements.LIST.find(look.achievement)
			b.disabled = ach != null and not Achievements.is_done(look.achievement)
			if ach != null:
				b.tooltip_text = tr("ACH_LOOK_LOCKED") % tr(ach.display_name)
			elif needs_buying(look):
				b.tooltip_text = tr("LOOK_FOR_SALE") % NumberFormat.group(look.price)
			else:
				b.tooltip_text = ""


## 고르는 중인 값(pending: 부위 키 → id)을 눌린 상태로, 글자 번역·값 표시·성별 숨김을 새로 한다.
func refresh(looks: Array[LookData], pending: Dictionary) -> void:
	var gender: String = String(LookSelect.pick(looks, LookData.Slot.GENDER, String(pending.get("gender", ""))).id)
	for slot in choices.size():
		var selected: LookData = LookSelect.pick(looks, slot as LookData.Slot, String(pending.get(LookSelect.KEYS[slot], "")))
		for button: Button in choices[slot]:
			var look: LookData = button.get_meta("look")
			button.text = tr("LOOK_PRICE_TAG") % [tr(look.display_name), NumberFormat.group(look.price)] if needs_buying(look) else tr(look.display_name)
			button.set_pressed_no_signal(look == selected)
			button.visible = LookSelect.fits_gender(look, gender)


## 첫 버튼(포커스 시작점). 없으면 null.
func first() -> Button:
	return choices[0][0] if not choices.is_empty() and not choices[0].is_empty() else null


static func needs_buying(look: LookData) -> bool:
	return LookSelect.for_sale(look) and not SaveManager.owned_look_ids().has(String(look.id))


func _make_choice(look: LookData, group: ButtonGroup) -> Button:
	var button: Button = Button.new()
	button.text = look.display_name
	button.custom_minimum_size = choice_size
	button.toggle_mode = true
	button.button_group = group
	button.set_meta("look", look)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = selected_color
	style.border_color = selected_border
	style.set_border_width_all(2)
	style.set_content_margin_all(2)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("hover_pressed", style)
	button.pressed.connect(func() -> void: chosen.emit(look))
	return button
