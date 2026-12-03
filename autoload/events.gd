# 책임: 씬 사이 전역 이벤트 시그널 허브. 로직은 두지 않고 시그널 선언만 한다.
extends Node

signal enemy_died(enemy_id: StringName)
signal wave_cleared(wave_index: int)
signal run_ended(victory: bool)
signal player_health_changed(current: int, max_hp: int)
signal player_died()
