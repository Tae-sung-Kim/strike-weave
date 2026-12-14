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
