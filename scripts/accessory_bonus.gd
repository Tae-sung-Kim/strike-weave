class_name AccessoryBonus
extends RefCounted
# 순수 함수: 장신구 능력치 합산·글자·겉모습. items = 세이브 낱개 배열(AccessoryItems), equipped = {부위 키: uid}.

const MOVE: StringName = &"move"
const ATTACK_SPEED: StringName = &"attack_speed"
## 대미지 배율에 더하는 비율(0.05 = +5%).
const DAMAGE: StringName = &"damage"
## 최대 체력에 더하는 비율.
const MAX_HP: StringName = &"max_hp"
## 콤보 제한 시간에 더하는 초.
const CHAIN_TIME: StringName = &"chain_time"
## 회피 쿨타임을 줄이는 비율.
const DODGE_CD: StringName = &"dodge_cooldown"
## 보스에게 주는 대미지에 더하는 비율(보스 전리품).
const BOSS_DAMAGE: StringName = &"boss_damage"
## 보스에게 받는 대미지를 줄이는 비율(보스 전리품).
const BOSS_GUARD: StringName = &"boss_guard"
## 보스를 잡을 때 최대 체력의 이 비율만큼 회복(보스 전리품).
const BOSS_HEAL: StringName = &"boss_heal"
## 흡혈: 스킬 대미지의 이 비율만큼 회복(LifeSteal, 상한은 rules).
const LIFE_STEAL: StringName = &"life_steal"

## 세이브 `equipped_accessories`의 부위 키(AccessoryData.Slot 순서).
const KEYS: Array[String] = ["earring", "ring", "bracelet"]


static func slot_key(slot: AccessoryData.Slot) -> String:
	return KEYS[slot]


## 수치 규칙(추가 옵션 범위 등).
const RULES: AccessoryRules = preload("res://data/accessories/rules.tres")
## 속성 스킬 대미지 옵션(element 칸에 속성 id).
const ELEMENT_DAMAGE: StringName = &"element_damage"


## 장착한 낱개들(부위 순서). items = 세이브 낱개 배열, equipped = {부위 키: uid}.
static func worn_items(items: Array, equipped: Dictionary) -> Array:
	var out: Array = []
	for key in KEYS:
		var it: Dictionary = AccessoryItems.find(items, int(equipped.get(key, 0)))
		if not it.is_empty():
			out.append(it)
	return out


## 장착한 장신구들의 stat 값 합(기본 능력치 + 추가 옵션).
static func total(accessories: Array[AccessoryData], items: Array, equipped: Dictionary, stat: StringName) -> float:
	var sum: float = 0.0
	for it in worn_items(items, equipped):
		var acc: AccessoryData = find(accessories, it["id"])
		if acc != null and acc.stat == stat:
			sum += acc.value_of(it["roll"])
		for o in it["opts"]:
			if StringName(o["stat"]) == stat:
				sum += AccessoryItems.option_value(o, RULES)
	return sum


## 장착한 속성 대미지 옵션 합 {속성 id: 비율}.
static func element_bonus(items: Array, equipped: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for it in worn_items(items, equipped):
		for o in it["opts"]:
			if StringName(o["stat"]) == ELEMENT_DAMAGE:
				var e: StringName = StringName(o["element"])
				out[e] = float(out.get(e, 0.0)) + AccessoryItems.option_value(o, RULES)
	return out


## 목록에서 id에 해당하는 장신구(없으면 null).
static func find(accessories: Array[AccessoryData], id: String) -> AccessoryData:
	for acc in accessories:
		if acc != null and String(acc.id) == id:
			return acc
	return null


## 능력치 한 줄 글자(예: "이동 속도 +4.5%"). 번역 키 ACC_STAT_<종류>. 속성 대미지는 ACC_STAT_ELEMENT_DAMAGE(속성 이름, 값).
static func stat_text(stat: StringName, value: float, element: StringName = &"") -> String:
	return _stat_format(stat, value_text(stat, value), element)


## 범위 글자(예: "대미지 +3.0~12.0%", 가이드용).
static func range_text(stat: StringName, low: float, high: float, element: StringName = &"") -> String:
	return _stat_format(stat, value_text(stat, low) + "~" + value_text(stat, high), element)


## 수치만(콤보 시간은 초, 나머지는 %).
static func value_text(stat: StringName, value: float) -> String:
	return String.num(value, 2) if stat == CHAIN_TIME else String.num(value * 100.0, 1)


static func _stat_format(stat: StringName, shown: String, element: StringName) -> String:
	if stat == ELEMENT_DAMAGE:
		return TranslationServer.translate("ACC_STAT_ELEMENT_DAMAGE") % [TranslationServer.translate("ELEMENT_" + String(element).to_upper()), shown]
	return TranslationServer.translate("ACC_STAT_" + String(stat).to_upper()) % shown


## 낱개의 기본 능력치 글자.
static func describe(acc: AccessoryData, item: Dictionary) -> String:
	return stat_text(acc.stat, acc.value_of(item["roll"]))


## 낱개의 추가 옵션 글자들.
static func option_texts(item: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for o in item["opts"]:
		out.append(stat_text(StringName(o["stat"]), AccessoryItems.option_value(o, RULES), StringName(o["element"])))
	return out


## 장착한 장신구 효과를 같은 능력치(속성 대미지는 속성마다)끼리 더한 글자들. 처음 나온 순서대로. 게임도 더해서 쓴다(total·element_bonus).
static func total_texts(accessories: Array[AccessoryData], items: Array, equipped: Dictionary) -> PackedStringArray:
	var sums: Dictionary = {}
	for it in worn_items(items, equipped):
		var acc: AccessoryData = find(accessories, it["id"])
		if acc != null:
			_add_sum(sums, acc.stat, &"", acc.value_of(it["roll"]))
		for o in it["opts"]:
			_add_sum(sums, StringName(o["stat"]), StringName(o["element"]), AccessoryItems.option_value(o, RULES))
	var out: PackedStringArray = []
	for key: Array in sums:
		# 흡혈은 합계 상한까지만 실제로 쓰이므로 보이는 값도 자른다.
		var value: float = minf(sums[key], RULES.life_steal_cap) if key[0] == LIFE_STEAL else sums[key]
		out.append(stat_text(key[0], value, key[1]))
	return out


static func _add_sum(sums: Dictionary, stat: StringName, element: StringName, value: float) -> void:
	var key: Array = [stat, element if stat == ELEMENT_DAMAGE else &""]
	sums[key] = float(sums.get(key, 0.0)) + value


## 목록 한 줄: "이름 · 기본 능력치 · 옵션1 · 옵션2".
static func item_text(acc: AccessoryData, item: Dictionary) -> String:
	var parts: PackedStringArray = [acc.label_text(), describe(acc, item)]
	parts.append_array(option_texts(item))
	return " · ".join(parts)


## 장착한 장신구를 캐릭터에 입힐 도형(LookData)으로. 부위마다 모양이 정해져 있고 색은 장신구 색.
## 귀걸이 = 얼굴 양옆, 반지 = 오른쪽 몸통, 팔찌 = 왼쪽 몸통의 작은 도형.
static func looks(accessories: Array[AccessoryData], items: Array, equipped: Dictionary) -> Array[LookData]:
	var out: Array[LookData] = []
	for it in worn_items(items, equipped):
		var acc: AccessoryData = find(accessories, it["id"])
		if acc == null:
			continue
		var look: LookData = LookData.new()
		look.slot = LookData.Slot.ACCESSORY
		var shapes: Array[PackedVector2Array] = _shapes(acc.slot)
		look.front_polygons = shapes
		var colors: PackedColorArray = PackedColorArray()
		for i in shapes.size():
			colors.append(acc.color)
		look.front_colors = colors
		out.append(look)
	return out


static func _shapes(slot: AccessoryData.Slot) -> Array[PackedVector2Array]:
	match slot:
		AccessoryData.Slot.EARRING:
			return [PackedVector2Array([Vector2(-4.2, 0.6), Vector2(-3.2, 0.6), Vector2(-3.7, 2.4)]), PackedVector2Array([Vector2(4.2, 0.6), Vector2(3.2, 0.6), Vector2(3.7, 2.4)])]
		AccessoryData.Slot.RING:
			return [PackedVector2Array([Vector2(5.4, 4.0), Vector2(6.4, 5.0), Vector2(5.4, 6.0), Vector2(4.4, 5.0)])]
		_:
			return [PackedVector2Array([Vector2(-6.6, 4.2), Vector2(-4.2, 4.2), Vector2(-4.2, 5.4), Vector2(-6.6, 5.4)])]
