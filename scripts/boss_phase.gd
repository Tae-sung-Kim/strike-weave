class_name BossPhase
extends RefCounted
# 순수 함수: 체력 비율 → 단계, 단계 → 속도 배율.


## 체력 비율(0~1)이 thresholds(예: [0.5, 0.25]) 이하로 내려간 개수 = 단계(0부터).
static func phase(hp_ratio: float, thresholds: PackedFloat32Array) -> int:
	var count: int = 0
	for t in thresholds:
		if hp_ratio <= t:
			count += 1
	return count


## 단계마다 (1 + step)배. 0단계 = 1.0.
static func speed_scale(phase_index: int, step: float) -> float:
	return pow(1.0 + step, phase_index)
