class_name ComboTable
extends Resource
# 순서 콤보 규칙 표와 공통 설정. 밸런스는 이 .tres만 고친다.

@export var rules: Array[ComboRule] = []
## 앞 스킬이 맞은 뒤 이 시간(초) 안에 다음 스킬이 맞아야 콤보.
@export var chain_time: float = 3.0
## 최종 배율(순서 콤보 × 속성 상성)을 이 범위로 자른다.
@export var min_multiplier: float = 0.5
@export var max_multiplier: float = 3.0
## 속성 상성: from_tag = 공격 태그, to_tag = 적 속성. 같은 속성·무속성은 규칙이 없으니 1.0.
@export var affinity_rules: Array[ComboRule] = []
## 속성 반응(적 상태 + 공격 속성 → 배율·상태 지우기·주변 퍼짐).
@export var reactions: Array[ReactionRule] = []
