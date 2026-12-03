extends GutTest
# WaveSchedule: 웨이브 정의 → 스폰 순서.

var a: EnemyData
var b: EnemyData


func before_each() -> void:
	a = EnemyData.new()
	a.id = &"a"
	b = EnemyData.new()
	b.id = &"b"


func _wave(pairs: Array) -> WaveData:
	var w: WaveData = WaveData.new()
	for p in pairs:
		var e: WaveEntry = WaveEntry.new()
		e.enemy = p[0]
		e.count = p[1]
		w.entries.append(e)
	return w


func test_total_count() -> void:
	assert_eq(WaveSchedule.build(_wave([[a, 5], [b, 3]])).size(), 8)


func test_interleaves_kinds() -> void:
	var ids: Array = WaveSchedule.build(_wave([[a, 3], [b, 1]])).map(func(d: EnemyData) -> StringName: return d.id)
	assert_eq(ids, [&"a", &"b", &"a", &"a"])


func test_empty_wave() -> void:
	assert_eq(WaveSchedule.build(WaveData.new()).size(), 0)


func test_skips_bad_entries() -> void:
	var w: WaveData = _wave([[a, 0], [b, -2], [null, 3], [a, 2]])
	w.entries.append(null)
	assert_eq(WaveSchedule.build(w).size(), 2)
