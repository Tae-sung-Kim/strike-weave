class_name ElementFx
extends Resource
# 무기 강화 단계별 속성 이펙트의 양(그림만, 대미지·판정과 무관). 배열은 모두 from_level과 같은 순서·길이다.

## 이 강화 단계부터 같은 자리의 값을 쓴다(오름차순, 첫 값은 0).
@export var from_level: PackedInt32Array = [0]
## 베기 진하기.
@export var slash_alpha: PackedFloat32Array = [1.0]
## 맞은 자리 파티클 개수 배율.
@export var hit_density: PackedFloat32Array = [1.0]
## 바닥 자국 크기(0 = 안 남김), 진하기, 남는 시간 배율.
@export var mark_size: PackedFloat32Array = [1.0]
@export var mark_alpha: PackedFloat32Array = [1.0]
@export var mark_hold: PackedFloat32Array = [1.0]
## 이 단계부터 베기에서 속성 색 조각이 튄다.
@export var shards_from: int = 20
@export var shards: PackedScene
## "스킬 연출 줄이기"를 켜면 이 단계의 양을 넘지 않는다.
@export var reduced_max_level: int = 10


## level에 쓸 배열 자리.
func tier(level: int) -> int:
	var found: int = 0
	for i in from_level.size():
		if level >= from_level[i]:
			found = i
	return found
