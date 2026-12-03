class_name WaveData
extends Resource
# 웨이브 정의. enemies는 스폰 목록(EnemyData 참조).

@export var enemies: Array[EnemyData] = []
@export var duration: float = 0.0
@export var is_boss_wave: bool = false
