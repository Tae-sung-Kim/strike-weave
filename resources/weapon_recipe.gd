class_name WeaponRecipe
extends Resource
# 무기 합성 레시피: 재료 무기 a·b(소모되지 않음) + 재화 → 결과 무기 해금. 결과 무기는 재료로 쓸 수 없다(1단계만).

@export var a: WeaponData
@export var b: WeaponData
@export var result: WeaponData
## 재료 무기 둘 다 이 강화 단계 이상이어야 한다.
@export var min_level: int = 5
## 재료 무기가 둘 다 이만큼 단계를 클리어해야 한다(열린 단계 - 1).
@export var min_stage: int = 10
@export var cost: int = 3000
## 합성 성공 확률(0~1). 실패하면 재화만 잃고 재료 무기는 그대로다.
@export_range(0.0, 1.0) var success_rate: float = 1.0
