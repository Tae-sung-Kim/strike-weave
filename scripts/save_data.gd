class_name SaveData
extends RefCounted
# 순수 함수: 세이브 JSON ↔ Dictionary, 버전 변환. 파일 접근은 SaveManager만 한다.
# 구조를 바꾸면 VERSION을 올리고 migrate()에 이전 버전 변환을 한 단계 추가한다.

const VERSION: int = 3


static func defaults() -> Dictionary:
	return {"version": VERSION, "currency": 0, "weapon_levels": {}, "unlocked_skills": []}


## JSON 문자열 → Dictionary. 깨졌거나 최상위가 객체가 아니면 null.
static func parse(text: String) -> Variant:
	# JSON.parse_string은 깨진 입력에 엔진 오류를 찍는다. 인스턴스 parse는 오류 코드만 돌려준다.
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		return null
	return json.data if json.data is Dictionary else null


## 옛 버전을 지금 버전으로 올리고 값 타입을 정리한다. 모르는 키는 그대로 둔다(원본은 바꾸지 않음).
static func migrate(data: Dictionary) -> Dictionary:
	var out: Dictionary = data.duplicate(true)
	# v0(version 없음) → v1: currency가 생겼다.
	out["currency"] = _non_negative_int(out.get("currency", 0))
	# v1 → v2: weapon_levels(무기 id → 강화 단계)가 생겼다. 이후 변환은 여기 아래에 버전 순서대로 붙인다.
	var levels: Dictionary = {}
	var raw: Variant = out.get("weapon_levels", {})
	if raw is Dictionary:
		for id in raw:
			levels[str(id)] = _non_negative_int(raw[id])
	out["weapon_levels"] = levels
	# v2 → v3: unlocked_skills(해금한 스킬 id 목록). 문자열만, 중복 없이.
	var unlocked: Array = []
	var raw_unlocked: Variant = out.get("unlocked_skills", [])
	if raw_unlocked is Array:
		for id in raw_unlocked:
			if id is String and not unlocked.has(id):
				unlocked.append(id)
	out["unlocked_skills"] = unlocked
	out["version"] = VERSION
	return out


static func stringify(data: Dictionary) -> String:
	return JSON.stringify(data, "\t")


## JSON 숫자는 float로 읽힌다. 숫자가 아니거나 음수면 0.
static func _non_negative_int(value: Variant) -> int:
	if value is int or value is float:
		return maxi(0, int(value))
	return 0
