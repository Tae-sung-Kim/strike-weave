class_name AwakenBoss
extends RefCounted
# 순수 함수: 각성 단계에 따라 보스 웨이브의 보스를 속성 변종으로 바꿀 지역(속성)을 정한다. 무작위가 아니라 단계·웨이브 번호로 정해서 메인 화면 미리보기와 실제 판이 같다.
# 섞임 구간(mixed_from 이상): 웨이브 절반(단계마다 홀짝이 바뀜)이 변종. 전부 구간(full_from 이상): 모든 보스가 변종. 속성은 (웨이브 + 단계) 순서로 돌아 단계마다 조합이 바뀐다.


## null이면 기본 보스 그대로.
static func zone_for(mode: GameMode, tier: int, wave_index: int, zones: Array[RoomZone]) -> RoomZone:
	if zones.is_empty() or mode.awaken_mixed_from <= 0 or tier < mode.awaken_mixed_from:
		return null
	var full: bool = mode.awaken_full_from > 0 and tier >= mode.awaken_full_from
	if not full and (wave_index + tier) % 2 == 1:
		return null
	return zones[(wave_index + tier) % zones.size()]


## 높은 각성: 보스 복사본의 이동을 ratio만큼 빠르게, 공격 준비·쉬는 시간을 ratio만큼 짧게(공격 데이터도 복사해 원본은 그대로).
static func hasten(boss: EnemyData, ratio: float) -> EnemyData:
	var copy: EnemyData = boss.duplicate()
	copy.move_speed = boss.move_speed * (1.0 + ratio)
	if boss.attack != null:
		copy.attack = _quick(boss.attack, ratio)
	var cycle: Array[EnemyAttack] = []
	for a in boss.attack_cycle:
		cycle.append(_quick(a, ratio))
	copy.attack_cycle = cycle
	return copy


static func _quick(attack: EnemyAttack, ratio: float) -> EnemyAttack:
	var a: EnemyAttack = attack.duplicate()
	a.windup_time = attack.windup_time * (1.0 - ratio)
	a.recover_time = attack.recover_time * (1.0 - ratio)
	return a
