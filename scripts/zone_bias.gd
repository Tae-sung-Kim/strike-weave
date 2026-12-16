class_name ZoneBias
extends RefCounted
# 순수 함수: 속성 지역이 룬 드랍과 적 구성을 한쪽으로 기울인다.


## 지역 속성 룬을 weight배 가중한 드랍 풀(복사본을 더한다). 속성이 비었거나 weight ≤ 1이면 그대로.
static func rune_pool(runes: Array[ElementData], element: StringName, weight: int) -> Array[ElementData]:
	var out: Array[ElementData] = runes.duplicate()
	if element == &"":
		return out
	for r in runes:
		if r != null and r.id == element:
			for i in maxi(0, weight - 1):
				out.append(r)
	return out


## 스폰 순서에서 지역과 다른 속성의 적을, 같은 웨이브에 있는 지역 속성 적으로 swap_chance만큼 바꾼다. 속성 없는 적(일반 적)은 건드리지 않는다.
static func bias_queue(queue: Array[EnemyData], wave: WaveData, element: StringName, swap_chance: float, rng: RandomNumberGenerator) -> Array[EnemyData]:
	var out: Array[EnemyData] = queue.duplicate()
	if element == &"" or swap_chance <= 0.0:
		return out
	var native: Array[EnemyData] = []
	for e in wave.entries:
		if e != null and e.enemy != null and e.enemy.element == element:
			native.append(e.enemy)
	if native.is_empty():
		return out
	for i in out.size():
		var el: StringName = out[i].element
		if el != &"" and el != element and rng.randf() < swap_chance:
			out[i] = native[rng.randi_range(0, native.size() - 1)]
	return out


## data가 이 지역 속성의 적인가(속성 있는 일반·엘리트 적만, 보스는 제외).
static func is_native(data: EnemyData, zone: RoomZone) -> bool:
	return zone != null and zone.element != &"" and data.element == zone.element and not data.is_boss


## 속성 지역의 보스는 그 지역 속성을 띤다(복사본: 속성·색을 입히고 지역의 전용 공격을 돌림에 더한다. 원본 .tres는 그대로). 지역이 없거나 속성이 없는 지역, 이미 속성이 있는 보스는 그대로 돌려준다.
static func boss_variant(boss: EnemyData, zone: RoomZone, tint_mix: float = 0.45) -> EnemyData:
	if boss == null or zone == null or zone.element == &"" or boss.element != &"" or not boss.is_boss:
		return boss
	var copy: EnemyData = boss.duplicate()
	copy.element = zone.element
	copy.tint = boss.tint.lerp(zone.color, tint_mix)
	if zone.boss_attack != null:
		var cycle: Array[EnemyAttack] = boss.attack_cycle.duplicate()
		if cycle.is_empty() and boss.attack != null:
			cycle.append(boss.attack)
		cycle.append(zone.boss_attack)
		cycle.append_array(zone.boss_attacks_extra)
		copy.attack_cycle = cycle
	return copy
