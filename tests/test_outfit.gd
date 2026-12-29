extends GutTest
# 무기별 옷: 모든 무기에 옷이 있고, 합성 무기는 자기 계열 옷을 base로 입는다. 적용하면 색이 바뀌고 다른 옷으로 바꾸면 되돌아온다.

const WEAPONS: Array[String] = ["default", "staff", "bow", "battle_mage", "scepter", "sniper"]

var _orig_path: String
var _orig_data: Dictionary


# 플레이어 씬이 저장된 무기 강화·외형으로 장식을 입으므로, 사용자의 실제 세이브와 무관하게 기본 세이브로 돌린다.
func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data
	SaveManager.data = SaveData.defaults()
	SaveManager.save_path = "user://test_outfit.json"


func after_each() -> void:
	DirAccess.remove_absolute("user://test_outfit.json")
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func _weapon(id: String) -> WeaponData:
	return load("res://data/weapons/%s.tres" % id)


func test_every_weapon_has_outfit() -> void:
	for id in WEAPONS:
		assert_not_null(_weapon(id).outfit, id)


func test_fused_outfits_wear_family_outfit_first() -> void:
	var pairs: Dictionary = {"battle_mage": "default", "scepter": "staff", "sniper": "bow"}
	for fused in pairs:
		var chain: Array[OutfitData] = _weapon(fused).outfit.chain()
		assert_eq(chain.size(), 2, fused)
		assert_eq(chain[0], _weapon(pairs[fused]).outfit, fused)


func test_chain_stops_on_cycle() -> void:
	var a: OutfitData = OutfitData.new()
	var b: OutfitData = OutfitData.new()
	a.base = b
	b.base = a
	assert_eq(a.chain().size(), 2)


func test_extras_have_matching_colors() -> void:
	for id in WEAPONS:
		var o: OutfitData = _weapon(id).outfit
		for part in o.chain():
			assert_eq(part.extra_colors.size(), part.extra_polygons.size(), id)


func test_apply_changes_and_restores() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	var outfit: PlayerOutfit = player.get_node("PlayerOutfit")
	var body: Polygon2D = player.get_node("Visual/Body")
	outfit.apply(_weapon("staff").outfit)
	var staff_color: Color = body.color
	var staff_poly: PackedVector2Array = body.polygon
	outfit.apply(_weapon("default").outfit)
	assert_ne(body.color, staff_color, "검 옷은 색이 다르다")
	assert_ne(body.polygon, staff_poly, "검 옷은 윤곽이 다르다")
	outfit.apply(_weapon("staff").outfit)
	assert_eq(body.color, staff_color, "지팡이 옷으로 되돌아온다")
	assert_eq(body.polygon, staff_poly)
	outfit.apply(_weapon("sniper").outfit)
	var shown: int = 0
	for child in body.get_children() + body.get_node("Head").get_children():
		if child is Polygon2D and child.visible and not child.name in ["Outline", "FootL", "FootR", "Cloak", "HoodRim", "HoodTip", "Face", "Scarf", "ScarfTail", "OffHand", "BlushL", "BlushR", "Mouth"]:
			shown += 1
	assert_eq(shown, 4, "활 장식 2 + 석궁 포인트 2")
	outfit.apply(_weapon("staff").outfit)
	for child in body.get_children() + body.get_node("Head").get_children():
		if child is Polygon2D and not child.name in ["Outline", "FootL", "FootR", "Cloak", "HoodRim", "HoodTip", "Face", "Scarf", "ScarfTail", "OffHand", "BlushL", "BlushR", "Mouth"]:
			assert_false(child.visible, "지팡이 옷은 장식 없음")


func test_level_tiers_steps() -> void:
	assert_eq(LevelTiers.step(0), 0)
	assert_eq(LevelTiers.step(1), 0)
	assert_eq(LevelTiers.step(2), 1)
	assert_eq(LevelTiers.step(5), 2)
	assert_eq(LevelTiers.step(14), 6)
	assert_eq(LevelTiers.step(15), 7)
	assert_eq(LevelTiers.step(18), 8)
	assert_eq(LevelTiers.step(20), 9)


func test_level_tiers_match_weapon_visual_steps() -> void:
	var v: WeaponVisual = WeaponVisual.new()
	var expected: Array[int] = [v.color_from, v.glow_from, v.trail_from, v.sparks_from, v.max_look_from, v.big_from, v.legend_from, v.star_from, v.prism_from]
	assert_eq(LevelTiers.STEPS, expected)
	v.free()


func test_outfit_tiers_show_more_with_level() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	var tiers: OutfitTiers = player.get_node("OutfitTiers")
	var outfit: OutfitData = _weapon("staff").outfit
	tiers.apply(0, outfit)
	assert_false(tiers._hem.visible)
	tiers.apply(2, outfit)
	assert_true(tiers._hem.visible)
	assert_false(tiers._gem.visible)
	tiers.apply(6, outfit)
	assert_true(tiers._gem.visible and tiers._lining.visible)
	assert_false(tiers._halo.visible)
	tiers.apply(15, outfit)
	assert_true(tiers._halo.visible and tiers._rim.visible and tiers._motes.emitting)
	tiers.apply(0, outfit)
	assert_false(tiers._halo.visible or tiers._motes.emitting, "0강이면 모두 꺼진다")


func test_glow_color_follows_last_outfit_with_color() -> void:
	assert_eq(_weapon("scepter").outfit.glow(), Color(0.4, 1, 0.85, 1))
	assert_eq(_weapon("staff").outfit.glow(), Color(0.6, 0.8, 1, 1))


func test_look_select_pick_and_shift() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var g: LookData.Slot = LookData.Slot.GENDER
	var h: LookData.Slot = LookData.Slot.HAIR
	var a: LookData.Slot = LookData.Slot.ACCESSORY
	assert_eq(run.looks.size(), 72, "의상 5 + 새 외형 14 포함")
	assert_eq(LookSelect.of_slot(run.looks, g).size(), 2)
	assert_eq(LookSelect.of_slot(run.looks, h).size(), 10)
	assert_eq(LookSelect.of_slot(run.looks, a).size(), 15, "없음 + 여성 4 + 남성 3 + 업적 3 + 얼굴 장식 4")
	assert_eq(LookSelect.of_slot(run.looks, LookData.Slot.HEADGEAR).size(), 9, "기본 모자 + 8")
	assert_eq(LookSelect.of_slot(run.looks, LookData.Slot.FACE).size(), 0, "얼굴 칸은 장식 칸에 합침")
	assert_eq(LookSelect.pick(run.looks, LookData.Slot.HEADGEAR, "").id, &"headgear_none", "머리쓰개 기본은 무기 모자")
	assert_eq(LookSelect.pick(run.looks, g, "").id, &"male", "비면 그 부위 첫 항목")
	assert_eq(LookSelect.pick(run.looks, g, "female").id, &"female")
	assert_eq(LookSelect.pick(run.looks, h, "female").id, &"short_hair", "다른 부위 id는 무시")
	var parts: Array[LookData] = LookSelect.parts(run.looks, {"gender": "female", "hair": "long_hair", "accessory": "eyepatch"})
	assert_eq([parts[0].id, parts[1].id, parts[2].id], [&"female", &"long_hair", &"eyepatch"])
	assert_eq(LookSelect.parts(run.looks, {}).size(), 9, "빈 선택도 부위(얼굴 빼고 9칸)마다 첫 항목")

func test_looks_have_matching_colors_and_name_keys() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for look in run.looks:
		assert_eq(look.extra_colors.size(), look.extra_polygons.size(), String(look.id))
		assert_true(look.display_name.begins_with("LOOK_"))


func test_apply_look_adds_hair_under_outfit_extras() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	var outfit: PlayerOutfit = player.get_node("PlayerOutfit")
	var run: RunData = load("res://data/waves/run_default.tres")
	var body: Polygon2D = player.get_node("Visual/Body")
	outfit.apply(_weapon("staff").outfit, LookSelect.parts(run.looks, {"hair": "short_hair", "accessory": "none"}))
	var short_shown: int = _shown_extras(body)
	outfit.apply(_weapon("staff").outfit, LookSelect.parts(run.looks, {"hair": "twin_tails", "accessory": "ribbon"}))
	assert_gt(_shown_extras(body), short_shown, "양갈래+리본은 머리카락·리본이 더 많다")
	outfit.apply(_weapon("staff").outfit, [])
	assert_eq(_shown_extras(body), 0)


func _shown_extras(body: Polygon2D) -> int:
	var count: int = 0
	# 머리카락·모자 장식은 머리(Head) 아래, 몸 장식은 몸 아래에 있다.
	for child in body.get_children() + body.get_node("Head").get_children():
		if child is Polygon2D and child.visible and child.name.begins_with("@Polygon2D"):
			count += 1
	return count


func test_looks_have_front_shapes_that_differ() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for look in run.looks:
		assert_eq(look.front_colors.size(), look.front_polygons.size(), String(look.id))
		# 얼굴·머리 쪽 외형만(몸에 걸치는 망토·장갑·신발·무기 모양과 "없음"은 빼고).
		if look.slot in [LookData.Slot.GENDER, LookData.Slot.HAIR, LookData.Slot.ACCESSORY, LookData.Slot.HEADGEAR, LookData.Slot.FACE] and not [&"none", &"ribbon", &"headgear_none", &"face_none"].has(look.id):
			assert_gt(look.front_polygons.size(), 0, "%s는 얼굴 앞 도형이 있다" % look.id)
	assert_ne(run.looks[0].front_polygons.size(), run.looks[1].front_polygons.size(), "남성·여성 얼굴이 다르다")


func test_look_cost_counts_unowned_for_sale_only() -> void:
	var pin: LookData = load("res://data/looks/hairpin.tres")
	var crown: LookData = load("res://data/looks/crown.tres")
	var hair: LookData = load("res://data/looks/short_hair.tres")
	var worn: Array[LookData] = [hair, pin, crown]
	assert_eq(LookSelect.cost(worn, []), pin.price, "업적 보상·무료는 값 없음")
	assert_eq(LookSelect.cost(worn, ["hairpin"]), 0, "산 것은 값 없음")


func test_headgear_replaces_weapon_hat() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	var outfit: PlayerOutfit = player.get_node("PlayerOutfit")
	var head: Node = player.get_node("Visual/Body/Head")
	var run: RunData = load("res://data/waves/run_default.tres")
	outfit.apply(_weapon("default").outfit, LookSelect.parts(run.looks, {"headgear": "crown"}))
	assert_false(head.get_node("HoodTip").visible, "머리쓰개를 쓰면 기본 모자를 벗는다")
	assert_true(head.get_node("HairCap").visible, "정수리 머리카락")
	outfit.apply(_weapon("default").outfit, LookSelect.parts(run.looks, {}))
	assert_true(head.get_node("HoodTip").visible, "기본 모자로 돌아온다")
	assert_false(head.get_node("HairCap").visible)


func test_fit_gender_drops_other_gender_looks() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var out: Dictionary = LookSelect.fit_gender(run.looks, {"gender": "male", "accessory": "ribbon", "hair": "long_hair"})
	assert_eq([out["accessory"], out["hair"]], ["", "long_hair"], "남성의 여성 전용 리본은 기본, 공용 머리는 그대로")
	assert_eq(LookSelect.fit_gender(run.looks, {"gender": "female", "accessory": "ribbon"})["accessory"], "ribbon")


func test_costume_covers_weapon_outfit_and_comes_off() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	var outfit: PlayerOutfit = player.get_node("PlayerOutfit")
	var body: Polygon2D = player.get_node("Visual/Body")
	var costume: LookData = load("res://data/looks/outfit_noble.tres")
	outfit.apply(_weapon("default").outfit)
	var weapon_color: Color = body.color
	outfit.apply(_weapon("default").outfit, [costume] as Array[LookData])
	assert_eq(body.color, costume.outfit.robe_color, "의상 색이 무기 옷을 덮는다")
	assert_eq(body.polygon, costume.outfit.body_polygon)
	outfit.apply(_weapon("default").outfit, [load("res://data/looks/outfit_default.tres")] as Array[LookData])
	assert_eq(body.color, weapon_color, "무기 옷을 고르면 되돌아온다")


func test_level_18_and_20_add_orbit_and_wings() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	var tiers: OutfitTiers = player.get_node("OutfitTiers")
	var shown: Array = []
	for level in [15, 18, 20, 0]:
		tiers.apply(level, _weapon("default").outfit)
		shown.append([tiers._orbit.visible, tiers._wings.visible])
	assert_eq(shown, [[false, false], [true, false], [true, true], [false, false]])


func test_level_12_adds_sigil_that_10_does_not_have() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	var tiers: OutfitTiers = player.get_node("OutfitTiers")
	tiers.apply(10, _weapon("default").outfit)
	assert_false(tiers._sigil.visible)
	tiers.apply(12, _weapon("default").outfit)
	assert_true(tiers._sigil.visible)


func test_back_glow_surrounds_every_weapon_shape() -> void:
	for id in ["default", "bow", "staff", "sniper", "scepter", "battle_mage"]:
		var player: Node = load("res://scenes/player/player.tscn").instantiate()
		add_child_autofree(player)
		var visual: WeaponVisual = player.get_node("WeaponVisual")
		visual.apply_shape(_weapon(id))
		visual.apply(10)
		var blade: Rect2 = WeaponVisual._bounds(visual.blade.polygon)
		var glow: Rect2 = WeaponVisual._bounds(visual._back_glow.polygon)
		assert_almost_eq(glow.get_center(), blade.get_center(), Vector2(1.5, 1.5), "%s 빛이 무기 가운데와 맞는다" % id)
		assert_true(glow.encloses(blade), "%s 빛이 무기를 감싼다" % id)
		assert_eq(visual._tips().size(), 2 if id in ["bow", "sniper"] else 1, id)


func test_hair_stays_under_weapon_hat() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	var outfit: PlayerOutfit = player.get_node("PlayerOutfit")
	var run: RunData = load("res://data/waves/run_default.tres")
	for hair in LookSelect.of_slot(run.looks, LookData.Slot.HAIR):
		outfit.apply(_weapon("default").outfit, LookSelect.parts(run.looks, {"hair": String(hair.id)}))
		assert_gte(_front_top(outfit), PlayerOutfit.HAT_EDGE_Y - 0.001, "%s: 모자 위로 솟지 않는다" % hair.id)
	outfit.apply(_weapon("default").outfit, LookSelect.parts(run.looks, {"hair": "bun", "headgear": "headband"}))
	assert_lt(_front_top(outfit), -7.0, "모자를 벗으면 올림머리가 다시 보인다")


func _front_top(outfit: PlayerOutfit) -> float:
	var top: float = INF
	for front in outfit._fronts:
		if front.visible:
			for p in front.polygon:
				top = minf(top, p.y)
	return top
