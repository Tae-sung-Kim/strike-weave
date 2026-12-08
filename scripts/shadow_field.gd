class_name ShadowField
extends RefCounted
# 책임: 이번 판 맵의 그림자들과 빗나감 판정(난수 포함). Arena가 만들어 플레이어 체력·적 풀에 넣어 준다. 계산은 ShadowZone.

var centers: Array[Vector2] = []
var radius: float = 0.0
var miss_chance: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(shadow_centers: Array[Vector2] = [], shadow_radius: float = 0.0, chance: float = 0.0) -> void:
	centers = shadow_centers
	radius = shadow_radius
	miss_chance = chance
	_rng.randomize()


func covers(point: Vector2) -> bool:
	return ShadowZone.covers(point, centers, radius)


## point에 있는 대상을 향한 공격이 빗나가는가. 부를 때마다 한 번 굴린다.
func roll_miss(point: Vector2) -> bool:
	return ShadowZone.missed(covers(point), miss_chance, _rng.randf())


## 그림자들을 새로 정한다(같은 객체를 쥔 쪽이 그대로 새 값을 본다).
func set_zones(shadow_centers: Array[Vector2], shadow_radius: float, chance: float) -> void:
	centers = shadow_centers
	radius = shadow_radius
	miss_chance = chance
