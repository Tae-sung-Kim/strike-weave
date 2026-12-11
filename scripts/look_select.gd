class_name LookSelect
extends RefCounted
# 순수 함수: 외형 고르기. 저장된 id가 목록에 있으면 그것, 없으면 첫 외형. 목록이 비면 null.


static func pick(looks: Array[LookData], selected_id: String) -> LookData:
	for look in looks:
		if look != null and String(look.id) == selected_id:
			return look
	return looks[0] if not looks.is_empty() else null


## 현재 외형에서 step(-1/+1)만큼 옮긴 외형(양 끝은 반대편으로 이어진다). 목록이 비면 null.
static func shifted(looks: Array[LookData], current_id: String, step: int) -> LookData:
	if looks.is_empty():
		return null
	var index: int = looks.find(pick(looks, current_id))
	return looks[posmod(index + step, looks.size())]
