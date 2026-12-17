class_name AccessoryBonus
extends RefCounted
# 순수 함수: 장신구 보유·장착과 능력치 합산. owned = {id: 레벨}, equipped = {부위 키: id}.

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

## 세이브 `equipped_accessories`의 부위 키(AccessoryData.Slot 순서).
const KEYS: Array[String] = ["earring", "ring", "bracelet"]


static func slot_key(slot: AccessoryData.Slot) -> String:
	return KEYS[slot]


## 장착한 장신구들의 stat 값 합.
static func total(accessories: Array[AccessoryData], owned: Dictionary, equipped: Dictionary, stat: StringName) -> float:
	var sum: float = 0.0
	for acc in accessories:
		if acc == null or acc.stat != stat:
			continue
		if String(equipped.get(slot_key(acc.slot), "")) == String(acc.id):
			sum += acc.value_at(int(owned.get(String(acc.id), 0)))
	return sum


## 얻었다: 레벨 +1(최대 레벨까지, 처음이면 1). 그 부위가 비어 있으면 자동 장착. 새 레벨을 돌려준다.
static func gain(owned: Dictionary, equipped: Dictionary, acc: AccessoryData) -> int:
	var level: int = mini(int(owned.get(String(acc.id), 0)) + 1, maxi(1, acc.max_level()))
	owned[String(acc.id)] = level
	var key: String = slot_key(acc.slot)
	if String(equipped.get(key, "")) == "":
		equipped[key] = String(acc.id)
	return level


## 목록에서 id에 해당하는 장신구(없으면 null).
static func find(accessories: Array[AccessoryData], id: String) -> AccessoryData:
	for acc in accessories:
		if acc != null and String(acc.id) == id:
			return acc
	return null


## 능력치 한 줄 글자(예: "이동 속도 +4.5%"). 번역 키 ACC_STAT_<종류>.
static func describe(acc: AccessoryData, level: int) -> String:
	var value: float = acc.value_at(level)
	var shown: String = String.num(value, 2) if acc.stat == CHAIN_TIME else String.num(value * 100.0, 1)
	return TranslationServer.translate("ACC_STAT_" + String(acc.stat).to_upper()) % shown


## 장착한 장신구를 캐릭터에 입힐 도형(LookData)으로. 부위마다 모양이 정해져 있고 색은 장신구 색.
## 귀걸이 = 얼굴 양옆, 반지 = 오른쪽 몸통, 팔찌 = 왼쪽 몸통의 작은 도형.
static func looks(accessories: Array[AccessoryData], owned: Dictionary, equipped: Dictionary) -> Array[LookData]:
	var out: Array[LookData] = []
	for key in KEYS:
		var acc: AccessoryData = find(accessories, String(equipped.get(key, "")))
		if acc == null or not owned.has(String(acc.id)):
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
