class_name StageGen
extends RefCounted
# 순수 함수: 단계 번호(1부터) → 그 단계의 웨이브 구성, 강함, 첫 클리어 보너스. 같은 단계는 항상 같은 결과(무작위 없음).


static func is_boss(stage: int, spec: StageSpec) -> bool:
	return spec.boss_every > 0 and stage > 0 and stage % spec.boss_every == 0


## 테마 단계인가(보스 단계가 아니고, 그 단계에 나올 수 있는 테마가 있을 때).
static func is_theme(stage: int, spec: StageSpec) -> bool:
	return spec.theme_every > 0 and stage % spec.theme_every == 0 and not is_boss(stage, spec) and theme_for(stage, spec) != null


## 단계 이하 중 가장 늦게 시작한 구간. 구간이 없으면 null.
static func band_for(stage: int, spec: StageSpec) -> StageBand:
	var found: StageBand = null
	for band in spec.bands:
		if band != null and band.from_stage <= stage and (found == null or band.from_stage >= found.from_stage):
			found = band
	return found


## 이 단계에 쓸 테마(나올 수 있는 테마를 차례로 돌려 쓴다). 없으면 null.
static func theme_for(stage: int, spec: StageSpec) -> StageTheme:
	if spec.theme_every <= 0:
		return null
	var eligible: Array[StageTheme] = []
	for t in spec.themes:
		if t != null and t.min_stage <= stage and (t.max_stage <= 0 or stage <= t.max_stage):
			eligible.append(t)
	if eligible.is_empty():
		return null
	return eligible[(stage / spec.theme_every - 1) % eligible.size()]


## 적 강함 배율(1단계 1.0).
static func power(stage: int, spec: StageSpec) -> float:
	var n: float = float(maxi(0, stage - 1))
	return 1.0 + spec.power_linear * n + spec.power_quad * n * n


## 처음 클리어한 단계에 한 번 주는 보너스.
static func first_clear_bonus(stage: int, spec: StageSpec) -> int:
	return spec.first_clear_base + spec.first_clear_per_stage * maxi(0, stage)


## 단계 제한 시간: 적이 다 나오는 시간 + 여유, 최대 time_limit(StageSpec 설명).
static func time_for(entries: Array[WaveEntry], spec: StageSpec) -> float:
	if spec.time_limit <= 0.0 or spec.time_margin <= 0.0:
		return spec.time_limit
	var count: int = 0
	for e in entries:
		count += e.count
	return minf(spec.time_limit, count * spec.spawn_interval + spec.time_margin)


## 이 단계의 웨이브. 보스 단계는 boss_source의 보스 웨이브를 돌려 쓰고, 그 밖에는 구간(또는 테마) 구성에 마릿수 증가를 곱한다.
static func make(stage: int, spec: StageSpec) -> WaveData:
	if is_boss(stage, spec) and spec.boss_source != null and not spec.boss_source.waves.is_empty():
		var bosses: Array[WaveData] = spec.boss_source.waves
		return bosses[(stage / spec.boss_every - 1) % bosses.size()]
	var band: StageBand = band_for(stage, spec)
	var source: Array[WaveEntry] = band.entries if band != null else []
	var theme_scale: float = 1.0
	if is_theme(stage, spec):
		source = theme_for(stage, spec).entries
		theme_scale = band.theme_scale if band != null else 1.0
	var growth_from: int = band.from_stage if band != null else 1
	var factor: float = minf(spec.count_cap, (1.0 + spec.count_growth * maxi(0, stage - growth_from)) * theme_scale)
	var wave: WaveData = WaveData.new()
	var entries: Array[WaveEntry] = []
	for e in source:
		if e == null or e.enemy == null:
			continue
		var entry: WaveEntry = WaveEntry.new()
		entry.enemy = e.enemy
		entry.count = maxi(1, roundi(e.count * factor))
		entries.append(entry)
	wave.entries = entries
	wave.spawn_interval = spec.spawn_interval
	wave.max_alive = mini(spec.max_alive_cap, spec.max_alive_base + stage / maxi(1, spec.max_alive_step))
	wave.time_limit = time_for(entries, spec)
	return wave


## 메인 화면 뒤 실루엣: 단계 모드는 start 단계부터 처음 만날 보스, 보스 러시는 최종 보스(단계 모드 = 다음 보스 단계, 그 밖(보스 러시) = 마지막 보스). 없으면 null.
static func next_boss(mode: GameMode, start: int) -> EnemyData:
	var spec: StageSpec = mode.stage_spec
	if spec != null:
		if spec.boss_every <= 0:
			return null
		return boss_of(make(ceili(float(maxi(1, start)) / spec.boss_every) * spec.boss_every, spec))
	for i in range(mode.waves.size() - 1, -1, -1):
		var boss: EnemyData = boss_of(mode.waves[i])
		if boss != null:
			return boss
	return null


static func boss_of(wave: WaveData) -> EnemyData:
	for entry in wave.entries:
		if entry.enemy != null and entry.enemy.is_boss:
			return entry.enemy
	return null
