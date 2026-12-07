class_name Loot
extends RefCounted
# 순수 함수: 적이 죽을 때 떨어뜨릴 아이템을 정한다. 상태(가방·칸)는 부르는 쪽(RunManager)이 가진다.


## 떨어뜨릴 아이템(SkillData 원본 또는 ElementData). 없으면 null.
## skills = 줄 수 있는 스킬(해금됨), owned_ids = 칸·가방에 이미 있는 스킬 id(다시 주지 않는다).
static func roll(chance: float, skills: Array[SkillData], owned_ids: Dictionary, runes: Array[ElementData], rune_ratio: float, rng: RandomNumberGenerator) -> Resource:
	if chance <= 0.0 or rng.randf() >= chance:
		return null
	var fresh: Array[SkillData] = []
	for s in skills:
		if s != null and not owned_ids.has(s.id):
			fresh.append(s)
	var want_rune: bool = rng.randf() < rune_ratio
	if (want_rune or fresh.is_empty()) and not runes.is_empty():
		return runes[rng.randi_range(0, runes.size() - 1)]
	if fresh.is_empty():
		return null
	return fresh[rng.randi_range(0, fresh.size() - 1)]
