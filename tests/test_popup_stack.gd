extends GutTest
# 떠오르는 글자: 같은 자리에 연달아 뜨면 위로 쌓고(모두 띄운다), 대미지 숫자 끄기 설정.


func test_second_popup_is_pushed_up() -> void:
	var popups: ComboPopups = ComboPopups.new()
	add_child_autofree(popups)
	Events.reaction_triggered.emit("빙결", Vector2(100, 100), Color.WHITE)
	Events.reaction_triggered.emit("먼지", Vector2(100, 100), Color.WHITE)
	var ys: Array[float] = []
	for c in popups.get_children():
		ys.append((c as Label).position.y)
	assert_eq(ys.size(), 2)
	assert_lt(ys[1], ys[0] - 1.0)


func test_far_popup_is_not_moved() -> void:
	var popups: ComboPopups = ComboPopups.new()
	add_child_autofree(popups)
	Events.reaction_triggered.emit("빙결", Vector2(100, 100), Color.WHITE)
	Events.reaction_triggered.emit("먼지", Vector2(400, 100), Color.WHITE)
	var kids: Array[Node] = popups.get_children()
	assert_eq((kids[0] as Label).position.y, (kids[1] as Label).position.y)


func test_same_text_nearby_all_shown_and_stacked() -> void:
	var popups: ComboPopups = ComboPopups.new()
	add_child_autofree(popups)
	for i in 5:
		Events.combo_landed.emit(1.5, Vector2(100 + i * 10, 100))
	assert_eq(popups._active.size(), 5, "여러 마리가 한꺼번에 맞아도 글자는 모두 띄운다")


func test_damage_numbers_respect_setting() -> void:
	var orig: Variant = SaveManager.get_setting("damage_numbers")
	var numbers: DamageNumbers = DamageNumbers.new()
	add_child_autofree(numbers)
	SaveManager.data["settings"]["damage_numbers"] = false
	Events.damage_dealt.emit(10, Vector2.ZERO, 1.0, true)
	assert_eq(numbers._labels.active, 0, "끄면 일반 숫자 없음")
	Events.damage_dealt.emit(10, Vector2.ZERO, 1.5, true)
	assert_eq(numbers._labels.active, 1, "콤보 숫자는 남는다")
	SaveManager.data["settings"]["damage_numbers"] = true
	for i in 40:
		Events.damage_dealt.emit(10, Vector2.ZERO, 1.0, true)
	assert_eq(numbers._labels.active, 41, "켜면 같은 자리여도 모두 띄운다")
	SaveManager.data["settings"]["damage_numbers"] = orig
