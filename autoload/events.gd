# 책임: 씬 사이 전역 이벤트 시그널 허브. 로직은 두지 않고 시그널 선언만 한다.
extends Node

signal enemy_died(enemy_id: StringName)
signal wave_cleared(wave_index: int)
signal run_ended(victory: bool)
signal player_health_changed(current: int, max_hp: int)
signal player_died()
## 스킬 칸 구성이 정해지거나 바뀌었다(빈 칸은 null).
signal skill_slots_changed(skills: Array[SkillData])
## 스킬 칸 index의 스킬을 썼다. 남은 쿨타임은 받는 쪽이 센다(매 프레임 알리지 않는다).
signal skill_used(index: int, cooldown: float)
