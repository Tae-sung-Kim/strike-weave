extends GutTest


func test_heal_rounds_up_and_caps_ratio() -> void:
	assert_eq(LifeSteal.heal(40, 0.02, 0.05, 100, 0.01, 10.0), 1, "0.8 → 올림 1")
	assert_eq(LifeSteal.heal(1000, 0.10, 0.05, 10000, 1.0, 10000.0), 50, "합계는 5%에서 자름")
	assert_eq(LifeSteal.heal(0, 0.02, 0.05, 100, 0.01, 10.0), 0)
	assert_eq(LifeSteal.heal(100, 0.0, 0.05, 100, 0.01, 10.0), 0)


func test_heal_caps_per_enemy_and_boss() -> void:
	assert_eq(LifeSteal.heal(1000, 0.05, 0.05, 135, 0.01, 10.0), 1, "한 마리당 최대 체력 1%(반올림: 체력 135도 100과 같다)")
	assert_eq(LifeSteal.heal(1000, 0.05, 0.05, 135, 0.03, 10.0), 4, "보스는 3%")


## 10초 내내 여러 마리를 때려도 흡혈 수치에 비례해서만 찬다.
func test_heal_speed_follows_ratio() -> void:
	var healed: Dictionary = {}
	for ratio: float in [0.01, 0.05]:
		var room: float = 0.0
		healed[ratio] = 0
		for i in 600:
			room = LifeSteal.refill(room, ratio, 0.05, 100, 0.2, 5.0, 1.0 / 60.0)
			for enemy in 5:
				var gain: int = LifeSteal.heal(1000, ratio, 0.05, 100, 0.01, room)
				room -= gain
				healed[ratio] += gain
	assert_between(healed[0.01], 1, 2)
	assert_between(healed[0.05], 9, 10)


func test_refill_stops_at_store() -> void:
	assert_almost_eq(LifeSteal.refill(0.0, 0.05, 0.05, 100, 0.2, 5.0, 99.0), 5.0, 0.001)
	assert_almost_eq(LifeSteal.refill(0.0, 0.01, 0.05, 100, 0.05, 5.0, 999.0), 1.0, 0.001, "낮아도 1은 모인다")


func test_affix_exists_with_low_weight() -> void:
	var a: AccessoryAffix = AccessoryItems.find_affix(AccessoryBonus.RULES, AccessoryBonus.LIFE_STEAL, &"")
	assert_not_null(a)
	assert_lt(a.weight, 1.0)
	assert_almost_eq(a.value_max, 0.03, 0.0001)


func test_zero_weight_affix_never_rolls() -> void:
	var rules: AccessoryRules = AccessoryRules.new()
	var never: AccessoryAffix = AccessoryAffix.new()
	never.stat = &"never"
	never.weight = 0.0
	var always: AccessoryAffix = AccessoryAffix.new()
	always.stat = &"damage"
	rules.affixes = [never, always] as Array[AccessoryAffix]
	rules.drop_options_min = 1
	rules.drop_options_max = 1
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var def: AccessoryData = AccessoryData.new()
	for i in 50:
		assert_eq(AccessoryItems.roll(def, rules, rng, false)["opts"][0]["stat"], "damage")


func test_player_health_steals_only_from_skills() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	var h: PlayerHealth = player.get_node("Hurtbox") as PlayerHealth
	h.life_steal = 0.05
	h._hp = 10
	h._steal_room = 5.0
	Events.damage_dealt.emit(100, Vector2.ZERO, 1.0, false)
	assert_eq(h._hp, 10, "평타·반응 튀김은 흡혈 없음(스킬 신호만 받음)")
	Events.skill_damage_dealt.emit(100, false, null)
	assert_gt(h._hp, 10, "스킬 대미지로 회복")


func test_total_text_caps_life_steal() -> void:
	var items: Array = []
	var worn: Dictionary = {}
	for i in 3:
		items.append({"uid": i + 1, "id": "", "roll": 0.0, "opts": [{"stat": "life_steal", "element": "", "roll": 1.0}]})
	worn = {"earring": 1, "ring": 2, "bracelet": 3}
	var texts: PackedStringArray = AccessoryBonus.total_texts([] as Array[AccessoryData], items, worn)
	assert_eq(texts.size(), 1)
	assert_true(texts[0].contains("5"), "3%% × 3 = 9%%가 아니라 상한 5%%로 표시: %s" % texts[0])
