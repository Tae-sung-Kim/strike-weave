class_name RuneRecipe
extends Resource
# 룬 합성 하나: 보관함의 룬 a와 b를 소비해(같은 룬이면 둘) 새 룬 result를 영구 해금(드랍 풀에 들어감). 실패해도 재료와 재화는 사라진다.

@export var a: ElementData
@export var b: ElementData
@export var result: ElementData
## 재화 비용.
@export var cost: int = 100
## 성공 확률(0~1). 지금은 항상 성공(1), 나중에 데이터만 낮춘다.
@export_range(0.0, 1.0) var success_rate: float = 1.0
