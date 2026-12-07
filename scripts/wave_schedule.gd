class_name WaveSchedule
extends RefCounted
# 순수 함수: 웨이브 정의를 스폰 순서로 바꾼다.


## 종류를 번갈아 섞은 스폰 순서. 예: A×3, B×1 → A, B, A, A. 빈 항목과 count ≤ 0은 건너뛴다.
## extra_ratio(도전 단계)만큼 항목마다 수를 늘린다(반올림, 보스 웨이브는 그대로).
static func build(wave: WaveData, extra_ratio: float = 0.0) -> Array[EnemyData]:
	var order: Array[EnemyData] = []
	var left: Array[int] = []
	for entry in wave.entries:
		var count: int = 0
		if entry != null and entry.enemy != null:
			count = maxi(0, entry.count if wave.is_boss_wave else roundi(entry.count * (1.0 + maxf(0.0, extra_ratio))))
		left.append(count)
	var remaining: bool = true
	while remaining:
		remaining = false
		for i in left.size():
			if left[i] > 0:
				order.append(wave.entries[i].enemy)
				left[i] -= 1
				remaining = remaining or left[i] > 0
	return order
