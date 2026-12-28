class_name MenuDecor
extends RefCounted
# 책임: 메인 화면의 배치·꾸밈·방향키 연결(시작 버튼 색, 재화 알약, 줄 바탕띠, 버튼 줄 나누기, 포커스 이웃). 무엇을 보일지는 MainMenu(m)가 정하고, 설정값도 MainMenu가 가진다.

var m: MainMenu
var stripes: Array[Panel] = []
## 각성 규칙 한 줄(보스 러시·무한에서만 단계 줄 자리에 보인다).
var rules_label: Label
## 단계 줄 때문에 움직이는 노드들의 처음 세로 위치(노드 → [top, bottom]).
var _row_bases: Dictionary = {}
var _currency_chip: Panel
var _top_bar: MenuTopBar


func _init(menu: MainMenu) -> void:
	m = menu


func setup() -> void:
	_style_start_button()
	_decorate()
	_remember_row_bases()


## 시작 버튼을 금빛으로 눈에 띄게 한다(모양은 코드로, 글자는 번역 키 그대로).
func _style_start_button() -> void:
	var gold: Color = Color(0.85, 0.68, 0.3)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.set_corner_radius_all(5)
		style.set_border_width_all(2)
		style.border_width_bottom = 4
		style.border_color = gold if state != "pressed" else gold.darkened(0.3)
		style.bg_color = Color(0.36, 0.26, 0.1) if state == "normal" else Color(0.5, 0.37, 0.14) if state != "pressed" else Color(0.28, 0.2, 0.08)
		if state == "focus":
			style.bg_color = Color(0.46, 0.34, 0.13)
			style.border_color = Color(1, 0.85, 0.45)
		# 잠긴 모드: 회색으로 눌리지 않는 것을 보인다.
		if state == "disabled":
			style.bg_color = Color(0.16, 0.16, 0.19)
			style.border_color = Color(0.32, 0.32, 0.36)
		m.start_button.add_theme_stylebox_override(state, style)
	m.start_button.add_theme_color_override("font_color", Color(1, 0.93, 0.7))
	m.start_button.add_theme_color_override("font_hover_color", Color(1, 1, 0.85))


## 메인 화면 꾸밈(코드): 재화 알약, 모드·난이도·단계 줄 바탕띠, 시작 버튼 아래 구분선.
func _decorate() -> void:
	_currency_chip = _pill(Color(0.1, 0.09, 0.07, 0.85), Color(0.7, 0.55, 0.25, 0.8))
	m.add_child(_currency_chip)
	m.move_child(_currency_chip, m.currency_label.get_index())
	for label: Label in [m.mode_label, m.tier_label, m.stage_label]:
		var stripe: Panel = _pill(Color(0, 0, 0, 0.32), Color(1, 1, 1, 0.07), 5, 1)
		stripe.position = Vector2(m.mode_prev.position.x - 2.0, label.position.y - 1.0)
		stripe.size = Vector2(m.mode_next.position.x + m.mode_next.size.x - m.mode_prev.position.x + 4.0, label.size.y + 2.0)
		m.get_node("Buttons").add_child(stripe)
		m.get_node("Buttons").move_child(stripe, m.get_node("Buttons/Card").get_index() + 1)
		stripes.append(stripe)
	rules_label = Label.new()
	rules_label.position = m.stage_title.position
	rules_label.size = Vector2(m.stage_next.position.x + m.stage_next.size.x - m.stage_title.position.x, m.stage_title.size.y)
	rules_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rules_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rules_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_label.add_theme_font_size_override("font_size", m.rules_font_size)
	rules_label.add_theme_color_override("font_color", m.rules_color)
	rules_label.visible = false
	m.get_node("Buttons").add_child(rules_label)
	fit_currency_chip()


func _pill(fill: Color, border: Color, radius: int = 9, border_width: int = 1) -> Panel:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	var panel: Panel = Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", style)
	return panel


## 재화 글자(캐릭터 받침대 아래) 뒤에 알약 바탕을 글자 폭에 맞춘다.
func fit_currency_chip() -> void:
	if _currency_chip == null:
		return
	var text_size: Vector2 = m.currency_label.get_minimum_size()
	m.currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var center: float = m.currency_label.position.x + m.currency_label.size.x / 2.0
	_currency_chip.position = Vector2(center - text_size.x / 2.0 - 14.0, m.currency_label.position.y - 4.0)
	_currency_chip.size = Vector2(text_size.x + 28.0, text_size.y + 8.0)


func _remember_row_bases() -> void:
	for n in [m.get_node("Buttons/Backdrop"), m.get_node("Buttons/Card"), m.weapon_button, m.look_button, m.skills_button]:
		_row_bases[n] = [n.offset_top, n.offset_bottom]


## 단계 줄이 없는 모드에서는 비는 자리만큼 카드 아래쪽·아래 버튼·바깥 틀을 끌어올린다.
func shift_rows(shift: float) -> void:
	for n: Control in _row_bases:
		var base: Array = _row_bases[n]
		var is_frame: bool = n.name == "Backdrop" or n.name == "Card"
		n.offset_bottom = base[1] + shift
		if not is_frame:
			n.offset_top = base[0] + shift


## 준비 메뉴 한 줄(무기·외형·스킬)을 패널 폭에 똑같이 나눠 채운다.
func layout_row() -> void:
	for row: Array in [[m.weapon_button, m.look_button, m.skills_button] as Array]:
		var w: float = (m.row_width - m.row_gap * (row.size() - 1)) / row.size()
		for i in row.size():
			row[i].offset_left = i * (w + m.row_gap)
			row[i].offset_right = row[i].offset_left + w


## 오른쪽 위 버튼(가이드·업적·기록·설정·종료)을 화면 오른쪽 끝에 붙여 늘어놓는다(영어로 글자가 길어져도 제목과 겹치지 않게).
func layout_top() -> void:
	var top: Array[Button] = [m.guide_button, m.achievements_button, m.records_button, m.settings_button, m.quit_button]
	if _top_bar == null:
		_top_bar = MenuTopBar.new()
		_top_bar.font_size = m.top_font_size
		m.guide_button.get_parent().add_child(_top_bar)
		m.guide_button.get_parent().move_child(_top_bar, m.guide_button.get_index())
		_top_bar.style_buttons(top)
	var origin: float = m.guide_button.get_parent().global_position.x
	_top_bar.arrange(top, m.get_viewport_rect().size.x - m.top_margin - origin, top.find(m.settings_button))


## label 자리에 겹치는 투명 버튼. 좌우 키를 받으면 step(-1/+1)을 부른다(마우스는 통과).
func make_row_focus(label: Label, step: Callable) -> Button:
	var button: Button = Button.new()
	button.flat = true
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.position = label.position
	button.size = label.size
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("ui_left"):
			step.call(-1)
			button.accept_event()
		elif event.is_action_pressed("ui_right"):
			step.call(1)
			button.accept_event())
	label.get_parent().add_child(button)
	return button


## 방향키 이웃 연결: 줄마다 한 칸씩 위아래로, 줄 안에서는 좌우로. 끝에서 반대편 끝으로 이어진다(순환). 꺼졌거나 숨은 버튼은 뺀다.
func link_rows(all: Array) -> void:
	var rows: Array = []
	for row in all:
		var live: Array = row.filter(func(b: Button) -> bool: return not b.disabled and b.visible)
		if not live.is_empty():
			rows.append(live)
	for r in rows.size():
		for i in rows[r].size():
			var b: Button = rows[r][i]
			var up: Array = rows[posmod(r - 1, rows.size())]
			var down: Array = rows[posmod(r + 1, rows.size())]
			b.focus_neighbor_top = (up[mini(i, up.size() - 1)] as Button).get_path()
			b.focus_neighbor_bottom = (down[mini(i, down.size() - 1)] as Button).get_path()
			b.focus_neighbor_left = (rows[r][posmod(i - 1, rows[r].size())] as Button).get_path()
			b.focus_neighbor_right = (rows[r][posmod(i + 1, rows[r].size())] as Button).get_path()
