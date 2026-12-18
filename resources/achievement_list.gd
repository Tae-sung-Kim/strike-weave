class_name AchievementList
extends Resource
# 업적 목록(순서 = 업적 창 순서).

@export var items: Array[AchievementData] = []


func find(id: StringName) -> AchievementData:
	for a in items:
		if a.id == id:
			return a
	return null
