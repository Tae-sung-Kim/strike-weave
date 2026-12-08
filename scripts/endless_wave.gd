class_name EndlessWave
extends RefCounted
# 순수 함수: 무한 웨이브 모드의 웨이브 만들기와 깊이에 따른 강함·보상.


## index(0부터)번째가 보스 웨이브인가.
static func is_boss(index: int, every: int) -> bool:
	return every > 0 and (index + 1) % every == 0


## index번째 웨이브. 보스 웨이브면 보스 목록을 차례로, 아니면 일반 웨이브를 순환하며 적 수·동시 수를 키운 복사본.
static func make(index: int, normal: Array[WaveData], mode: GameMode) -> WaveData:
	if is_boss(index, mode.endless_boss_every) and mode.endless_boss_source != null and not mode.endless_boss_source.waves.is_empty():
		var bosses: Array[WaveData] = mode.endless_boss_source.waves
		return bosses[((index + 1) / mode.endless_boss_every - 1) % bosses.size()]
	var base: WaveData = normal[index % normal.size()]
	var wave: WaveData = base.duplicate()
	var entries: Array[WaveEntry] = []
	for e in base.entries:
		if e == null or e.enemy == null:
			continue
		var entry: WaveEntry = WaveEntry.new()
		entry.enemy = e.enemy
		entry.count = maxi(1, roundi(e.count * (1.0 + mode.endless_count_growth * index)))
		entries.append(entry)
	wave.entries = entries
	wave.max_alive = mini(mode.endless_max_alive_cap, base.max_alive + index / 3)
	wave.time_limit = 0.0
	return wave


## 적 체력·대미지 배율(첫 웨이브 1.0).
static func power(index: int, growth: float) -> float:
	return 1.0 + maxf(0.0, growth) * maxi(0, index)


## 클리어한 웨이브 수 cleared 중 start를 넘은 만큼 깊이 1, 2, 3…에 step을 곱해 더한 보상.
static func depth_bonus(cleared: int, start: int, step: int) -> int:
	var n: int = maxi(0, cleared - start)
	return step * n * (n + 1) / 2
