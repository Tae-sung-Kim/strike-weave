class_name WaveSchedule
extends RefCounted
# 순수 함수: 웨이브 정의를 스폰 순서로 바꾼다.


## 종류를 번갈아 섞은 스폰 순서. 예: A×3, B×1 → A, B, A, A. 빈 항목과 count ≤ 0은 건너뛴다.
static func build(wave: WaveData) -> Array[EnemyData]:
	var order: Array[EnemyData] = []
	var left: Array[int] = []
	for entry in wave.entries:
		left.append(maxi(0, entry.count) if entry != null and entry.enemy != null else 0)
	var remaining: bool = true
	while remaining:
		remaining = false
		for i in left.size():
			if left[i] > 0:
				order.append(wave.entries[i].enemy)
				left[i] -= 1
				remaining = remaining or left[i] > 0
	return order
