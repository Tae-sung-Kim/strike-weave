class_name BossPick
extends RefCounted
# 순수 함수: 마지막 웨이브에 나올 보스를 고른다. 도전 단계가 높을수록 다른 보스(alternatives)가 나올 확률(alt_chance)이 높다.


## alt_chance 확률로 alternatives 중 하나, 아니면(또는 후보가 없으면) main.
static func pick(main: EnemyData, alternatives: Array[EnemyData], alt_chance: float, rng: RandomNumberGenerator) -> EnemyData:
	if alternatives.is_empty() or rng.randf() >= alt_chance:
		return main
	return alternatives[rng.randi_range(0, alternatives.size() - 1)]
