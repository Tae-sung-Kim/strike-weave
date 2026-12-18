extends GutTest
# 떠오르는 글자 정리: 같은 자리에 연달아 뜨면 위로 쌓고, 가까운 같은 글자는 하나로, 개수 한도, 대미지 숫자 끄기.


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


func test_same_text_nearby_is_merged_and_count_is_capped() -> void:
	var popups: ComboPopups = ComboPopups.new()
	add_child_autofree(popups)
	for i in 5:
		Events.combo_landed.emit(1.5, Vector2(100 + i * 10, 100))
	assert_eq(popups._active.size(), 1, "범위 공격으로 가까이 여럿 맞아도 같은 배율 글자는 하나")
	for i in 30:
		Events.combo_landed.emit(1.5, Vector2(i * 200, 100))
	assert_eq(popups._active.size(), popups.max_active, "한도를 넘으면 건너뜀")


func test_damage_numbers_respect_setting_and_cap() -> void:
	var orig: Variant = SaveManager.get_setting("damage_numbers")
	var numbers: DamageNumbers = DamageNumbers.new()
	add_child_autofree(numbers)
	SaveManager.data["settings"]["damage_numbers"] = false
	Events.damage_dealt.emit(10, Vector2.ZERO, 1.0, true)
	assert_eq(numbers._labels.active, 0, "끄면 일반 숫자 없음")
	Events.damage_dealt.emit(10, Vector2.ZERO, 1.5, true)
	assert_eq(numbers._labels.active, 1, "콤보 숫자는 남는다")
	SaveManager.data["settings"]["damage_numbers"] = true
	Events.damage_dealt.emit(10, Vector2(3, 3), 1.0, true)
	assert_eq(numbers._labels.active, 1, "바로 옆에 떠 있으면 일반 숫자는 건너뜀")
	for i in 100:
		Events.damage_dealt.emit(10, Vector2(100 + i * 60, 0), 1.0, true)
	assert_eq(numbers._labels.active, numbers.max_active, "일반 숫자는 한도까지만")
	SaveManager.data["settings"]["damage_numbers"] = orig
