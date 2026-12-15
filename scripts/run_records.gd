class_name RunRecords
extends RefCounted
# 순수 함수: 판 기록(로컬 기록판). 모드마다 상위 MAX_PER_MODE판만 남긴다. 온라인 순위는 만들지 않는다(CLAUDE.md).

const MAX_PER_MODE: int = 10


## 기록 한 줄. progress = 도달 단계(단계 모드) 또는 지나온 웨이브 수.
static func make(weapon: String, tier: int, progress: int, kills: int, victory: bool, date: String) -> Dictionary:
	return {"weapon": weapon, "tier": maxi(0, tier), "progress": maxi(0, progress), "kills": maxi(0, kills), "victory": victory, "date": date}


## a가 b보다 위인가: 도달이 더 높은 쪽, 같으면 처치가 더 많은 쪽. 완전히 같으면 false(먼저 깬 기록이 위).
static func better(a: Dictionary, b: Dictionary) -> bool:
	if a["progress"] != b["progress"]:
		return a["progress"] > b["progress"]
	return a["kills"] > b["kills"]


## list(위에서 아래 순서)에 entry를 넣은 새 목록과 순위(0부터, 상위에 못 들면 -1). 원본 list는 바꾸지 않는다.
static func insert(list: Array, entry: Dictionary, max_count: int = MAX_PER_MODE) -> Dictionary:
	var out: Array = list.duplicate(true)
	var at: int = out.size()
	for i in out.size():
		if better(entry, out[i]):
			at = i
			break
	if at >= max_count:
		return {"list": out, "rank": -1}
	out.insert(at, entry.duplicate(true))
	if out.size() > max_count:
		out.resize(max_count)
	return {"list": out, "rank": at}


## 세이브에서 읽은 값을 정리한다(모드 키 → 기록 목록). 깨진 줄은 버리고, 정렬·개수 제한을 다시 맞춘다.
static func clean(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not raw is Dictionary:
		return out
	for mode in raw:
		var list: Array = []
		if mode is String and raw[mode] is Array:
			for e in raw[mode]:
				if e is Dictionary:
					var entry: Dictionary = make(str(e.get("weapon", "")), _int(e.get("tier")), _int(e.get("progress")), _int(e.get("kills")), e.get("victory") == true, str(e.get("date", "")))
					list = insert(list, entry)["list"]
			out[mode] = list
	return out


static func _int(value: Variant) -> int:
	return maxi(0, int(value)) if value is int or value is float else 0
