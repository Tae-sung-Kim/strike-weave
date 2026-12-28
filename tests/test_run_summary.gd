extends GutTest
# 판 요약: 최고 배율·최다 반응·스킬별 대미지를 세고, 총 대미지에서 스킬을 뺀 나머지를 한 줄로 묶는다.

var _panel: RunSummary


func before_each() -> void:
	_panel = add_child_autofree(RunSummary.new())


func _texts() -> Array:
	return _panel._list.get_children().filter(func(n: Node) -> bool: return n is HBoxContainer).map(func(r: Node) -> String: return r.get_child(0).text + "=" + r.get_child(1).text)


func test_counts_and_sorts_by_damage() -> void:
	var slash: SkillData = load("res://data/skills/slash.tres")
	var thrust: SkillData = load("res://data/skills/thrust.tres")
	for m in [1.5, 2.7, 0.7]:
		Events.combo_landed.emit(m, Vector2.ZERO)
	for id in ["REACTION_MELT", "REACTION_STEAM", "REACTION_STEAM"]:
		Events.reaction_seen.emit(id)
	Events.enemy_hurt.emit(1000)
	Events.skill_damage_dealt.emit(200, false, slash)
	Events.skill_damage_dealt.emit(300, false, thrust)
	# 강화된 복사본도 같은 스킬로 합친다.
	Events.skill_damage_dealt.emit(200, true, slash.duplicate())
	_panel.refresh()
	assert_eq(_texts(), [
		tr("SUMMARY_BEST_COMBO") + "=×2.7", tr("SUMMARY_TOTAL") + "=1,000",
		tr("SUMMARY_TOP_REACTION") + "=" + tr("REACTION_STEAM") + " ×2",
		slash.title() + "=400 · 40%", thrust.title() + "=300 · 30%", tr("SUMMARY_OTHER") + "=300 · 30%"])


func test_empty_run_does_not_break() -> void:
	_panel.refresh()
	assert_eq(_texts(), [tr("SUMMARY_TOTAL") + "=0"])


func test_status_damage_reaches_the_total() -> void:
	var enemy: Enemy = load("res://scenes/enemies/enemy.tscn").instantiate()
	enemy.data = load("res://data/enemies/tank.tres")
	add_child_autofree(enemy)
	enemy.lose_hp(3)
	assert_eq(_panel.total, 3, "출혈·독처럼 체력만 깎는 대미지도 센다")
