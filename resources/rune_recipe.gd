class_name RuneRecipe
extends Resource
# 룬 합성 하나: 보관함의 룬 a를 count_a개, b를 count_b개 소비해(같은 룬이면 합쳐서) 새 룬 result를 1개 만든다. 실패해도 재료와 재화는 사라진다.

@export var a: ElementData
@export var b: ElementData
## 재료로 쓰는 개수(합성 룬을 귀하게 하려면 늘린다).
@export_range(1, 99) var count_a: int = 1
@export_range(1, 99) var count_b: int = 1
@export var result: ElementData
## 재화 비용.
@export var cost: int = 100
## 성공 확률(0~1). 낮을수록 합성 룬이 귀해진다.
@export_range(0.0, 1.0) var success_rate: float = 1.0
