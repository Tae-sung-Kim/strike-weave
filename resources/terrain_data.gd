class_name TerrainData
extends Resource
# 속성 지형 한 종류(불·물·번개 바닥). 그 위에서 공격하는 쪽의 같은 속성 공격은 세지고 반대 속성 공격은 약해진다(플레이어·적 모두).

## 지형 속성 이름표(ElementData.tag와 같다: fire, water, lightning).
@export var tag: StringName
## 이 지형에서 약해지는 반대 속성 이름표(비우면 없음).
@export var opposite: StringName
## 같은 속성 공격 배율, 반대 속성 공격 배율.
@export var boost: float = 1.3
@export var penalty: float = 0.7
## 바닥에 칠하는 색(반투명).
@export var color: Color = Color(1, 1, 1, 0.2)
