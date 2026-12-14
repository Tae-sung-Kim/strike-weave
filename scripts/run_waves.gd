class_name RunWaves
extends RefCounted
# 순수 함수: 모드가 정하는 웨이브 목록과 끝 판정.


## 이번 판 웨이브 목록: 모드가 정했으면 그것, 아니면 일반 웨이브.
static func list(mode: GameMode, run: RunData) -> Array[WaveData]:
	return mode.waves if not mode.waves.is_empty() else run.waves


## index번째 웨이브. 무한 모드는 그때그때 만든다(보스 제외한 일반 웨이브를 순환).
static func wave_at(mode: GameMode, run: RunData, index: int) -> WaveData:
	if mode.stage_spec != null:
		return StageGen.make(index + 1, mode.stage_spec)
	if not mode.endless:
		return list(mode, run)[index]
	var normal: Array[WaveData] = []
	for w in run.waves:
		if not w.is_boss_wave:
			normal.append(w)
	return EndlessWave.make(index, normal, mode)


## 이 웨이브를 클리어하면 판이 이기고 끝나는가(무한 모드는 없음).
static func is_last(mode: GameMode, run: RunData, index: int) -> bool:
	return not mode.open_ended() and index >= list(mode, run).size() - 1
